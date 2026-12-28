import {
  closeSync,
  constants,
  fstatSync,
  lstatSync,
  openSync,
  readSync,
  realpathSync,
} from "node:fs";
import { basename, dirname, join, resolve } from "node:path";

export const VERSION = "0.1.1";
export const MAX_DATA_BYTES = 25 * 1024 * 1024;

const CONTROL_CHAR_RE = /[\x00-\x1f\x7f-\x9f]/;
const HEX_CODE_RE = /^[0-9a-fA-F]{1,6}$/;
const EXPLICIT_HEX_QUERY_RE = /^u\+([0-9a-f]+)$/i;
const BARE_HEX_QUERY_RE = /^[0-9a-f]+$/i;
const GLYPH_CACHE = Symbol("nfglyph.lowerCache");

interface GlyphLowerCache {
  nameSrc: string;
  nameLower: string;
  codeSrc: string;
  codeLower: string;
}

interface CachedGlyph extends Glyph {
  [GLYPH_CACHE]?: GlyphLowerCache;
}

export interface Glyph {
  name: string;
  char: string;
  code: string;
  cp: number;
}

function lowerKey(value: string): string {
  const lower = value.toLowerCase();
  return lower === value ? value : lower;
}

function attachLowerCache(glyph: CachedGlyph): GlyphLowerCache {
  const cache: GlyphLowerCache = {
    nameSrc: glyph.name,
    nameLower: lowerKey(glyph.name),
    codeSrc: glyph.code,
    codeLower: lowerKey(glyph.code),
  };
  if (Object.isExtensible(glyph)) {
    Object.defineProperty(glyph, GLYPH_CACHE, {
      value: cache,
      enumerable: false,
      writable: true,
      configurable: true,
    });
  }
  return cache;
}

function glyphNameKey(glyph: Glyph): string {
  const cached = (glyph as CachedGlyph)[GLYPH_CACHE];
  if (cached !== undefined && cached.nameSrc === glyph.name) {
    return cached.nameLower;
  }
  const lower = lowerKey(glyph.name);
  if (cached !== undefined) {
    cached.nameSrc = glyph.name;
    cached.nameLower = lower;
  }
  return lower;
}

function glyphCodeKey(glyph: Glyph): string {
  const cached = (glyph as CachedGlyph)[GLYPH_CACHE];
  if (cached !== undefined && cached.codeSrc === glyph.code) {
    return cached.codeLower;
  }
  const lower = lowerKey(glyph.code);
  if (cached !== undefined) {
    cached.codeSrc = glyph.code;
    cached.codeLower = lower;
  }
  return lower;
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
      let lst;
      try {
        lst = lstatSync(trimmed);
      } catch {
        throw new Error(`Glyph data not found at NFGLYPH_DATA=${trimmed}`);
      }
      if (lst.isSymbolicLink()) {
        throw new Error(`Refusing symlinked glyph data file at NFGLYPH_DATA=${trimmed}`);
      }
      if (lst.isDirectory()) {
        throw new Error(`Glyph data path is not a regular file: ${trimmed}`);
      }
      const abs = resolve(trimmed);
      try {
        return join(realpathSync(dirname(abs)), basename(abs));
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

  const dataDir = join(dirname(realEntry), ".nfglyph-data");
  try {
    if (lstatSync(dataDir).isSymbolicLink()) {
      throw new Error(`Refusing symlinked glyph data directory: ${dataDir}`);
    }
  } catch (err) {
    if (err instanceof Error && err.message.startsWith("Refusing symlinked")) {
      throw err;
    }
  }

  return join(dataDir, "glyphs.json");
}

export function readValidatedDataFile(
  dataPath: string,
  maxBytes: number = MAX_DATA_BYTES,
): unknown {
  if (dataPath.includes("\0")) {
    throw new Error("Glyph data path contains a NUL byte");
  }
  if (!Number.isFinite(maxBytes) || maxBytes < 0) {
    throw new Error(`Invalid maxBytes limit: ${maxBytes}`);
  }

  let lst;
  try {
    lst = lstatSync(dataPath);
  } catch {
    throw new Error(
      `Glyph data not found at ${dataPath} (set NFGLYPH_DATA or keep .nfglyph-data/glyphs.json beside nfglyph)`,
    );
  }
  if (lst.isSymbolicLink()) {
    throw new Error(`Refusing symlinked glyph data file: ${dataPath}`);
  }

  const flags =
    constants.O_RDONLY |
    (constants.O_NOFOLLOW ?? 0) |
    (constants.O_NONBLOCK ?? 0) |
    (constants.O_CLOEXEC ?? 0);

  let fd: number;
  try {
    fd = openSync(dataPath, flags);
  } catch (err) {
    const code = (err as NodeJS.ErrnoException)?.code;
    if (code === "ELOOP") {
      throw new Error(`Refusing symlinked glyph data file: ${dataPath}`);
    }
    if (code === "EISDIR") {
      throw new Error(`Glyph data path is not a regular file: ${dataPath}`);
    }
    const detail = err instanceof Error ? err.message : String(err);
    throw new Error(`Unable to open glyph data file at ${dataPath}: ${detail}`);
  }

  let rawBytes: Buffer;
  try {
    const st = fstatSync(fd);
    if (!st.isFile()) {
      throw new Error(`Glyph data path is not a regular file: ${dataPath}`);
    }
    if (st.size > maxBytes) {
      throw new Error(
        `Glyph data file exceeds ${maxBytes} byte limit (${st.size} bytes): ${dataPath}`,
      );
    }

    const chunks: Buffer[] = [];
    let total = 0;
    const chunkBuf = Buffer.allocUnsafe(65536);
    while (true) {
      const n = readSync(fd, chunkBuf, 0, chunkBuf.length, null);
      if (n === 0) break;
      total += n;
      if (total > maxBytes) {
        throw new Error(
          `Glyph data file exceeds ${maxBytes} byte limit (${total} bytes): ${dataPath}`,
        );
      }
      chunks.push(Buffer.from(chunkBuf.subarray(0, n)));
    }
    rawBytes = Buffer.concat(chunks, total);
  } finally {
    closeSync(fd);
  }

  try {
    return JSON.parse(rawBytes.toString("utf-8"));
  } catch (err) {
    const detail = err instanceof Error ? err.message : String(err);
    throw new Error(`Failed to parse glyph data JSON at ${dataPath}: ${detail}`);
  }
}

export function parseGlyphData(raw: unknown): Glyph[] {
  if (typeof raw !== "object" || raw === null || Array.isArray(raw)) {
    throw new Error("Glyph data JSON root must be a plain object");
  }
  const proto = Object.getPrototypeOf(raw);
  if (proto !== Object.prototype && proto !== null) {
    throw new Error("Glyph data JSON root must be a plain object");
  }

  const glyphs: Glyph[] = [];
  for (const [name, info] of Object.entries(raw as Record<string, unknown>)) {
    if (name === "METADATA" || name === "__proto__") continue;
    if (!name || CONTROL_CHAR_RE.test(name)) continue;
    if (typeof info !== "object" || info === null || Array.isArray(info)) continue;
    if (!Object.hasOwn(info, "char") || !Object.hasOwn(info, "code")) continue;

    const { char, code } = info as { char?: unknown; code?: unknown };
    if (typeof char !== "string" || char.length === 0 || CONTROL_CHAR_RE.test(char)) continue;
    if (typeof code !== "string" || !HEX_CODE_RE.test(code)) continue;

    const cp = parseInt(code, 16);
    if (!Number.isInteger(cp) || cp <= 0 || cp > 0x10ffff || (cp >= 0xd800 && cp <= 0xdfff)) {
      continue;
    }

    const glyph: CachedGlyph = { name, char, code, cp };
    attachLowerCache(glyph);
    glyphs.push(glyph);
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

function fuzzyScorePrepared(q: string, t: string): number {
  const qLen = q.length;
  if (qLen === 0) return 0;

  if (qLen === 1) {
    const ti = t.indexOf(q);
    if (ti === -1) return -1;
    let score = 1;
    if (ti === 0 || t.charCodeAt(ti - 1) === 95 || t.charCodeAt(ti - 1) === 45) score += 5;
    score += Math.max(0, 50 - t.length);
    if (ti === 0) score += 20;
    return score;
  }

  let qi = 0;
  let score = 0;
  let lastMatchIdx = -1;
  const tLen = t.length;

  for (let ti = 0; ti < tLen && qi < qLen; ti++) {
    if (t.charCodeAt(ti) === q.charCodeAt(qi)) {
      if (lastMatchIdx === ti - 1) score += 10;
      if (ti === 0 || t.charCodeAt(ti - 1) === 95 || t.charCodeAt(ti - 1) === 45) score += 5;
      score += 1;
      lastMatchIdx = ti;
      qi++;
    }
  }

  if (qi === qLen) {
    score += Math.max(0, 50 - tLen);
    if (t.startsWith(q)) score += 20;
    return score;
  }

  return -1;
}

function scoreGlyphNames(allGlyphs: readonly Glyph[], q: string): Glyph[] {
  const matched: Glyph[] = [];
  const scores: number[] = [];
  for (let i = 0; i < allGlyphs.length; i++) {
    const glyph = allGlyphs[i];
    const score = fuzzyScorePrepared(q, glyphNameKey(glyph));
    if (score >= 0) {
      matched.push(glyph);
      scores.push(score);
    }
  }
  const order = new Array<number>(matched.length);
  for (let i = 0; i < matched.length; i++) order[i] = i;
  order.sort((a, b) => scores[b] - scores[a]);
  const ranked = new Array<Glyph>(matched.length);
  for (let i = 0; i < order.length; i++) ranked[i] = matched[order[i]];
  return ranked;
}

// Simple fuzzy match - checks if all query chars appear in order
export function fuzzyMatch(query: string, target: string): FuzzyMatchResult {
  const score = fuzzyScorePrepared(query.toLowerCase(), target.toLowerCase());
  if (score < 0) return { match: false, score: 0 };
  return { match: true, score };
}

export function filterGlyphs(allGlyphs: readonly Glyph[], query: string): Glyph[] {
  if (!query) {
    return [...allGlyphs];
  }

  const q = query.toLowerCase();

  // Explicit u+<hex> search: strictly hex codepoint matches (exact > prefix > substring).
  const explicitHex = q.match(EXPLICIT_HEX_QUERY_RE);
  if (explicitHex) {
    const searchCode = explicitHex[1];
    const exact: Glyph[] = [];
    const prefix: Glyph[] = [];
    const substr: Glyph[] = [];
    for (let i = 0; i < allGlyphs.length; i++) {
      const g = allGlyphs[i];
      const code = glyphCodeKey(g);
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

    for (let i = 0; i < allGlyphs.length; i++) {
      const g = allGlyphs[i];
      const code = glyphCodeKey(g);
      if (code === q) add(g);
      else if (code.startsWith(q)) hexPrefix.push(g);
      else if (code.includes(q)) hexSubstr.push(g);
    }

    if (hasDigit) {
      for (const g of hexPrefix) add(g);
    }

    for (const glyph of scoreGlyphNames(allGlyphs, q)) add(glyph);

    if (!hasDigit) {
      for (const g of hexPrefix) add(g);
    }
    for (const g of hexSubstr) add(g);

    return results;
  }

  return scoreGlyphNames(allGlyphs, q);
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
