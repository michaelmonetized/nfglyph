import { readFileSync, realpathSync, statSync } from "node:fs";
import { dirname, join, resolve } from "node:path";

export const VERSION = "0.1.1";
export const MAX_DATA_BYTES = 25 * 1024 * 1024;

const CONTROL_CHAR_RE = /[\x00-\x1f\x7f-\x9f]/;
const HEX_CODE_RE = /^[0-9a-fA-F]{1,6}$/;
const EXPLICIT_HEX_QUERY_RE = /^u\+([0-9a-f]+)$/i;
const BARE_HEX_QUERY_RE = /^[0-9a-f]+$/i;

export interface Glyph {
  name: string;
  char: string;
  code: string;
  cp: number;
}

export interface FuzzyMatchResult {
  match: boolean;
  score: number;
}

export interface CliParseResult {
  action: "run" | "version" | "help" | "error";
  message?: string;
}

export interface ClipboardProcess {
  stdin: {
    write(chunk: string): unknown;
    end(): unknown;
  };
  exited: Promise<number>;
}

export interface ClipboardDeps {
  commands?: readonly (readonly string[])[];
  which?: (bin: string) => string | null;
  spawn?: (
    cmd: string[],
    opts: { stdin: "pipe"; stdout: "ignore"; stderr: "ignore" },
  ) => ClipboardProcess;
}

export const DEFAULT_CLIPBOARD_COMMANDS: readonly (readonly string[])[] = [
  ["pbcopy"],
  ["wl-copy"],
  ["xclip", "-selection", "clipboard"],
  ["xsel", "--clipboard", "--input"],
];

export function parseCliArgs(argv: readonly string[]): CliParseResult {
  let sawHelp = false;
  let sawVersion = false;

  for (const arg of argv) {
    if (arg === "-h" || arg === "--help") {
      sawHelp = true;
    } else if (arg === "-V" || arg === "--version") {
      sawVersion = true;
    } else {
      return {
        action: "error",
        message: `nfglyph: unknown argument: ${arg} (try --help)`,
      };
    }
  }

  if (sawHelp) return { action: "help" };
  if (sawVersion) return { action: "version" };
  return { action: "run" };
}

export function resolveDataPath(argv1: string, envDataPath?: string): string {
  if (envDataPath !== undefined) {
    if (envDataPath.includes("\0")) {
      throw new Error("NFGLYPH_DATA contains a NUL byte");
    }
    const trimmed = envDataPath.trim();
    if (trimmed.length > 0) {
      try {
        return realpathSync(trimmed);
      } catch {
        throw new Error(`Glyph data not found at NFGLYPH_DATA=${trimmed}`);
      }
    }
  }

  if (argv1.includes("\0")) {
    throw new Error("Entrypoint path contains a NUL byte");
  }

  let realEntry: string;
  try {
    realEntry = realpathSync(argv1);
  } catch {
    realEntry = resolve(argv1);
  }

  return join(dirname(realEntry), ".nfglyph-data", "glyphs.json");
}

export function readValidatedDataFile(
  dataPath: string,
  maxBytes: number = MAX_DATA_BYTES,
): unknown {
  if (dataPath.includes("\0")) {
    throw new Error("Glyph data path contains a NUL byte");
  }

  let resolved: string;
  try {
    resolved = realpathSync(dataPath);
  } catch {
    throw new Error(
      `Glyph data not found at ${dataPath} (set NFGLYPH_DATA or keep .nfglyph-data/glyphs.json beside nfglyph)`,
    );
  }

  const st = statSync(resolved);
  if (!st.isFile()) {
    throw new Error(`Glyph data path is not a regular file: ${resolved}`);
  }
  if (st.size > maxBytes) {
    throw new Error(
      `Glyph data file exceeds ${maxBytes} byte limit (${st.size} bytes): ${resolved}`,
    );
  }

  try {
    return JSON.parse(readFileSync(resolved, "utf-8"));
  } catch (err) {
    const detail = err instanceof Error ? err.message : String(err);
    throw new Error(`Failed to parse glyph data JSON at ${resolved}: ${detail}`);
  }
}

export function parseGlyphData(raw: unknown): Glyph[] {
  if (typeof raw !== "object" || raw === null || Array.isArray(raw)) {
    throw new Error("Glyph data JSON root must be a plain object");
  }

  const glyphs: Glyph[] = [];
  for (const [name, info] of Object.entries(raw as Record<string, unknown>)) {
    if (name === "METADATA") continue;
    if (!name || CONTROL_CHAR_RE.test(name)) continue;
    if (typeof info !== "object" || info === null || Array.isArray(info)) continue;

    const { char, code } = info as { char?: unknown; code?: unknown };
    if (typeof char !== "string" || char.length === 0 || CONTROL_CHAR_RE.test(char)) continue;
    if (typeof code !== "string" || !HEX_CODE_RE.test(code)) continue;

    glyphs.push({
      name,
      char,
      code,
      cp: parseInt(code, 16),
    });
  }

  glyphs.sort((a, b) => (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
  return glyphs;
}

export function loadGlyphs(
  argv1: string,
  envDataPath?: string,
  maxBytes: number = MAX_DATA_BYTES,
): Glyph[] {
  const dataPath = resolveDataPath(argv1, envDataPath);
  const raw = readValidatedDataFile(dataPath, maxBytes);
  return parseGlyphData(raw);
}

// Simple fuzzy match - checks if all query chars appear in order
export function fuzzyMatch(query: string, target: string): FuzzyMatchResult {
  const q = query.toLowerCase();
  const t = target.toLowerCase();

  if (q.length === 0) return { match: true, score: 0 };

  let qi = 0;
  let score = 0;
  let lastMatchIdx = -1;

  for (let ti = 0; ti < t.length && qi < q.length; ti++) {
    if (t[ti] === q[qi]) {
      // Bonus for consecutive matches
      if (lastMatchIdx === ti - 1) score += 10;
      // Bonus for word boundary matches
      if (ti === 0 || t[ti - 1] === "_" || t[ti - 1] === "-") score += 5;
      score += 1;
      lastMatchIdx = ti;
      qi++;
    }
  }

  if (qi === q.length) {
    // Bonus for shorter targets (more precise match)
    score += Math.max(0, 50 - t.length);
    // Bonus for exact prefix match
    if (t.startsWith(q)) score += 20;
    return { match: true, score };
  }

  return { match: false, score: 0 };
}

export function filterGlyphs(allGlyphs: readonly Glyph[], query: string): Glyph[] {
  if (!query) {
    return [...allGlyphs];
  }

  const q = query.toLowerCase();

  // Explicit u+<hex> search: strictly hex codepoint matches (exact > prefix > substring).
  const explicitHex = q.match(EXPLICIT_HEX_QUERY_RE);
  if (explicitHex) {
    const searchCode = explicitHex[1].toLowerCase();
    const exact: Glyph[] = [];
    const prefix: Glyph[] = [];
    const substr: Glyph[] = [];
    for (const g of allGlyphs) {
      const code = g.code.toLowerCase();
      if (code === searchCode) exact.push(g);
      else if (code.startsWith(searchCode)) prefix.push(g);
      else if (code.includes(searchCode)) substr.push(g);
    }
    return [...exact, ...prefix, ...substr];
  }

  // Bare hex string: 4-tier deduplicated ranking so /e0b0 and /e0b prioritize
  // codepoints while /fa, /face, /dead surface matching glyph names first.
  if (BARE_HEX_QUERY_RE.test(q)) {
    const seen = new Set<Glyph>();
    const results: Glyph[] = [];
    const add = (g: Glyph) => {
      if (!seen.has(g)) {
        seen.add(g);
        results.push(g);
      }
    };

    const hexPrefix: Glyph[] = [];
    const hexSubstr: Glyph[] = [];
    const hasDigit = /[0-9]/.test(q);

    for (const g of allGlyphs) {
      const code = g.code.toLowerCase();
      if (code === q) add(g);
      else if (code.startsWith(q)) hexPrefix.push(g);
      else if (code.includes(q)) hexSubstr.push(g);
    }

    if (hasDigit) {
      for (const g of hexPrefix) add(g);
    }

    const nameScored = allGlyphs
      .map((g) => ({ glyph: g, ...fuzzyMatch(q, g.name) }))
      .filter((r) => r.match)
      .sort((a, b) => b.score - a.score);
    for (const r of nameScored) add(r.glyph);

    if (!hasDigit) {
      for (const g of hexPrefix) add(g);
    }
    for (const g of hexSubstr) add(g);

    return results;
  }

  return allGlyphs
    .map((g) => ({ glyph: g, ...fuzzyMatch(q, g.name) }))
    .filter((r) => r.match)
    .sort((a, b) => b.score - a.score)
    .map((r) => r.glyph);
}

export function wantsQuit(input: string): boolean {
  return (
    input === "q" ||
    input === "Q" ||
    input === "\x03" ||
    input === "\x1b[113u" ||
    input === "\x1b[113;1u" ||
    input === "\x1b[81u" ||
    input === "\x1b[81;1u" ||
    input === "\x1b[27;1;113~" ||
    input === "\x1b[27;1;81~"
  );
}

export function shouldQuit(input: string, searchMode: boolean): boolean {
  if (input === "\x03") return true;
  if (searchMode) return false;
  return wantsQuit(input);
}

export function clampSelection(selected: number, length: number): number {
  if (length <= 0) return 0;
  return Math.max(0, Math.min(selected, length - 1));
}

export async function copyToClipboard(text: string, deps: ClipboardDeps = {}): Promise<boolean> {
  const commands = deps.commands ?? DEFAULT_CLIPBOARD_COMMANDS;
  const whichFn = deps.which ?? ((bin: string) => Bun.which(bin));
  const spawnFn =
    deps.spawn ??
    ((cmd: string[], opts: { stdin: "pipe"; stdout: "ignore"; stderr: "ignore" }) =>
      Bun.spawn(cmd, opts));

  for (const cmd of commands) {
    try {
      const bin = whichFn(cmd[0]);
      if (!bin) continue;

      // stdout and stderr must not be the popup tty. wl-copy forks a
      // clipboard daemon that inherits them, and tmux will not close the
      // popup until every fd on that tty is gone.
      const proc = spawnFn([bin, ...cmd.slice(1)], {
        stdin: "pipe",
        stdout: "ignore",
        stderr: "ignore",
      });
      proc.stdin.write(text);
      proc.stdin.end();
      const exitCode = await proc.exited;
      if (exitCode === 0) {
        return true;
      }
    } catch {
      // Continue to the next clipboard tool if this one fails
    }
  }
  return false;
}
