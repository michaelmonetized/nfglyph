import { afterEach, describe, expect, test } from "bun:test";
import { spawn, spawnSync } from "node:child_process";
import {
  chmodSync,
  mkdirSync,
  mkdtempSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import {
  VERSION,
  clampSelection,
  copyToClipboard,
  filterGlyphs,
  fuzzyMatch,
  loadGlyphs,
  parseCliArgs,
  parseGlyphData,
  resolveDataPath,
  shouldQuit,
  type Glyph,
} from "../lib/core.ts";

const REPO_ROOT = join(import.meta.dir, "..");
const BIN_PATH = join(REPO_ROOT, "nfglyph");
const REAL_DATA_PATH = join(REPO_ROOT, ".nfglyph-data", "glyphs.json");

const tempDirs: string[] = [];

afterEach(() => {
  for (const dir of tempDirs.splice(0)) {
    rmSync(dir, { recursive: true, force: true });
  }
});

function makeTempDir(prefix: string): string {
  const dir = mkdtempSync(join(tmpdir(), prefix));
  tempDirs.push(dir);
  return dir;
}

const SAMPLE_GLYPHS: Glyph[] = parseGlyphData({
  METADATA: { version: "test" },
  "pl-left_hard_divider": { char: "\ue0b0", code: "e0b0" },
  "pl-right_hard_divider": { char: "\ue0b2", code: "e0b2" },
  "fa-face": { char: "\uf118", code: "f118" },
  "fa-address_book": { char: "\uf2b9", code: "f2b9" },
  "uni-square_root": { char: "\u221a", code: "221a" },
  "uni-dead_key": { char: "\u0300", code: "0300" },
  "uni-extra_e0b_name": { char: "\u0041", code: "0041" },
  "uni-hex_fa_sub": { char: "\u1fa0", code: "1fa0" },
});

describe("nfglyph core logic", () => {
  test("parseCliArgs handles version, help, run, and unknown flags", () => {
    expect(parseCliArgs([])).toEqual({ action: "run" });
    expect(parseCliArgs(["--version"])).toEqual({ action: "version" });
    expect(parseCliArgs(["-V"])).toEqual({ action: "version" });
    expect(parseCliArgs(["--help"])).toEqual({ action: "help" });
    expect(parseCliArgs(["-h"])).toEqual({ action: "help" });
    expect(parseCliArgs(["--nope"]).action).toBe("error");
  });

  test("parseGlyphData sorts deterministically, skips METADATA, and rejects control/invalid entries", () => {
    const parsed = parseGlyphData({
      METADATA: { ignored: true },
      "z-item": { char: "Z", code: "005a" },
      "a-space": { char: " ", code: "0020" },
      "bad-esc-name\x1b[31m": { char: "X", code: "0058" },
      "bad-esc-char": { char: "\x1b[2J", code: "0059" },
      "bad-c1-char": { char: "\x9b", code: "009b" },
      "bad-code": { char: "Q", code: "zzzz" },
      "empty-char": { char: "", code: "0041" },
    });

    expect(parsed.map((g) => g.name)).toEqual(["a-space", "z-item"]);
    expect(parsed[0].cp).toBe(0x20);
    expect(() => parseGlyphData([])).toThrow();
    expect(() => parseGlyphData(null)).toThrow();
  });

  test("fuzzyMatch scores prefix and consecutive matches higher", () => {
    const exactPrefix = fuzzyMatch("fa", "fa-face");
    const scattered = fuzzyMatch("fa", "uni-foo-bar");
    expect(exactPrefix.match).toBe(true);
    expect(scattered.match).toBe(true);
    expect(exactPrefix.score).toBeGreaterThan(scattered.score);
    expect(fuzzyMatch("zzz", "fa-face")).toEqual({ match: false, score: 0 });
    expect(fuzzyMatch("FA", "fa-face")).toEqual(fuzzyMatch("fa", "fa-face"));
  });

  test("filterGlyphs implements 4-tier hex + fuzzy name ranking", () => {
    // Explicit u+<hex>: hex only
    const explicit = filterGlyphs(SAMPLE_GLYPHS, "u+e0b0");
    expect(explicit.map((g) => g.name)).toEqual(["pl-left_hard_divider"]);

    // Exact bare hex: exact codepoint first
    const exactHex = filterGlyphs(SAMPLE_GLYPHS, "e0b0");
    expect(exactHex[0].name).toBe("pl-left_hard_divider");

    // Digit-bearing bare hex prefix: hex prefix beats weak fuzzy name matches
    const hexPrefix = filterGlyphs(SAMPLE_GLYPHS, "e0b");
    expect(hexPrefix.slice(0, 2).map((g) => g.code)).toEqual(["e0b0", "e0b2"]);

    // Alpha-only bare hex (/fa, /face, /dead): name matches rank ahead of hex substrings
    const faHits = filterGlyphs(SAMPLE_GLYPHS, "fa");
    expect(faHits[0].name.startsWith("fa-")).toBe(true);
    expect(faHits.some((g) => g.name === "uni-hex_fa_sub")).toBe(true);

    const deadHits = filterGlyphs(SAMPLE_GLYPHS, "dead");
    expect(deadHits.map((g) => g.name)).toEqual(["uni-dead_key"]);

    // Non-hex name search
    const sqHits = filterGlyphs(SAMPLE_GLYPHS, "square");
    expect(sqHits.map((g) => g.name)).toEqual(["uni-square_root"]);
  });

  test("shouldQuit allows q/Q in search mode while keeping Ctrl-c and normal-mode quit sequences", () => {
    expect(shouldQuit("q", false)).toBe(true);
    expect(shouldQuit("Q", false)).toBe(true);
    expect(shouldQuit("\x1b[113u", false)).toBe(true);
    expect(shouldQuit("\x1b[27;1;81~", false)).toBe(true);
    expect(shouldQuit("\x03", false)).toBe(true);

    expect(shouldQuit("q", true)).toBe(false);
    expect(shouldQuit("Q", true)).toBe(false);
    expect(shouldQuit("\x1b[113u", true)).toBe(false);
    expect(shouldQuit("\x03", true)).toBe(true);
  });

  test("clampSelection handles empty and out-of-bounds indices safely", () => {
    expect(clampSelection(-1, 0)).toBe(0);
    expect(clampSelection(5, 0)).toBe(0);
    expect(clampSelection(-3, 4)).toBe(0);
    expect(clampSelection(99, 4)).toBe(3);
    expect(clampSelection(2, 4)).toBe(2);
  });

  test("resolveDataPath & loadGlyphs validate symlinks, NUL bytes, non-regular files, and size cap", () => {
    const dir = makeTempDir("nfglyph-data-");
    const linkDir = makeTempDir("nfglyph-bin-");
    const fakeData = join(dir, ".nfglyph-data", "glyphs.json");
    mkdirSync(join(dir, ".nfglyph-data"), { recursive: true });
    writeFileSync(fakeData, JSON.stringify({ "a-icon": { char: "A", code: "0041" } }));
    const fakeEntry = join(dir, "nfglyph");
    writeFileSync(fakeEntry, "#!/usr/bin/env bun\n");
    const symEntry = join(linkDir, "nfglyph");
    symlinkSync(fakeEntry, symEntry);

    // Symlink resolves to real repo .nfglyph-data/glyphs.json
    expect(resolveDataPath(symEntry)).toBe(fakeData);
    // Whitespace NFGLYPH_DATA treated as unset
    expect(resolveDataPath(symEntry, "   ")).toBe(fakeData);
    // NUL byte rejected
    expect(() => resolveDataPath(symEntry, `${fakeData}\0bad`)).toThrow("NUL");
    // Directory rejected (non-regular file)
    expect(() => loadGlyphs(symEntry, dir)).toThrow("not a regular file");
    // Size cap enforced
    expect(() => loadGlyphs(symEntry, fakeData, 10)).toThrow("byte limit");
    // Missing NFGLYPH_DATA rejected cleanly
    expect(() => loadGlyphs(symEntry, join(dir, "nope.json"))).toThrow("not found");
  });

  test("copyToClipboard ignores stdout/stderr (tmux popup fix) and falls back on non-zero exit", async () => {
    const calls: Array<{ cmd: string[]; stdout: string; stderr: string; written: string }> = [];
    const ok = await copyToClipboard("\ue0b0", {
      commands: [["wl-copy"], ["xclip", "-selection", "clipboard"]],
      which: (bin) => `/usr/bin/${bin}`,
      spawn: (cmd, opts) => {
        let written = "";
        const entry = { cmd, stdout: opts.stdout, stderr: opts.stderr, written: "" };
        calls.push(entry);
        const exitCode = cmd[0].endsWith("wl-copy") ? 1 : 0;
        return {
          stdin: {
            write(chunk: string) {
              written += chunk;
            },
            end() {
              entry.written = written;
            },
          },
          exited: Promise.resolve(exitCode),
        };
      },
    });

    expect(ok).toBe(true);
    expect(calls.length).toBe(2);
    expect(calls[0]).toEqual({
      cmd: ["/usr/bin/wl-copy"],
      stdout: "ignore",
      stderr: "ignore",
      written: "\ue0b0",
    });
    expect(calls[1]).toEqual({
      cmd: ["/usr/bin/xclip", "-selection", "clipboard"],
      stdout: "ignore",
      stderr: "ignore",
      written: "\ue0b0",
    });
  });

  test("real bundled .nfglyph-data/glyphs.json loads cleanly with expected glyphs", () => {
    const glyphs = loadGlyphs(BIN_PATH);
    expect(glyphs.length).toBe(50174);
    expect(filterGlyphs(glyphs, "e0b0")[0]?.name).toBe("pl-left_hard_divider");
    expect(filterGlyphs(glyphs, "fa")[0]?.name.startsWith("fa-")).toBe(true);
    expect(resolveDataPath(BIN_PATH)).toBe(REAL_DATA_PATH);
    // Compacted catalog preserves clean enumerable shape and valid scalar codepoints.
    expect(Object.keys(glyphs[0]).sort()).toEqual(["char", "code", "cp", "name"]);
    for (const g of glyphs) {
      expect(g.cp).toBeGreaterThan(0);
      expect(g.cp).toBeLessThanOrEqual(0x10ffff);
      expect(g.cp < 0xd800 || g.cp > 0xdfff).toBe(true);
    }
  });

  test("lowercase cache invalidates on glyph mutation and ignores untrusted fields", () => {
    const parsed = parseGlyphData({
      "Alpha-Icon": { char: "A", code: "0041" },
      "Beta-Icon": { char: "B", code: "0042" },
    });
    expect(filterGlyphs(parsed, "alpha").map((g) => g.name)).toEqual(["Alpha-Icon"]);
    expect(filterGlyphs(parsed, "u+0041").map((g) => g.name)).toEqual(["Alpha-Icon"]);

    // Mutate name & code in place — cache must refresh instead of returning stale hits.
    parsed[0].name = "Gamma-Icon";
    parsed[0].code = "00FF";
    expect(filterGlyphs(parsed, "alpha")).toEqual([]);
    expect(filterGlyphs(parsed, "gamma").map((g) => g.name)).toEqual(["Gamma-Icon"]);
    expect(filterGlyphs(parsed, "u+0041")).toEqual([]);
    expect(filterGlyphs(parsed, "u+00ff").map((g) => g.name)).toEqual(["Gamma-Icon"]);

    // Hand-crafted Glyph objects without internal cache still search case-insensitively.
    const manual: Glyph[] = [
      { name: "UPPER-Case", char: "U", code: "E0B0", cp: 0xe0b0 },
    ];
    expect(filterGlyphs(manual, "upper").map((g) => g.name)).toEqual(["UPPER-Case"]);
    expect(filterGlyphs(manual, "u+e0b0").map((g) => g.name)).toEqual(["UPPER-Case"]);
    expect(filterGlyphs(manual, "e0b0").map((g) => g.name)).toEqual(["UPPER-Case"]);
  });

  test("handles prototype keys, invalid codepoints, non-plain roots, Unicode case-folding, and special-char queries", () => {
    // Prototype-key JSON parsing: __proto__ ignored, constructor/toString handled safely.
    const rawWithProto = JSON.parse(
      '{"__proto__":{"char":"P","code":"0050"},"constructor":{"char":"C","code":"0043"},"toString":{"char":"T","code":"0054"},"bad-zero":{"char":"Z","code":"0000"},"bad-surr":{"char":"S","code":"d800"},"bad-high":{"char":"H","code":"110000"}}',
    );
    const parsed = parseGlyphData(rawWithProto);
    expect(parsed.map((g) => g.name)).toEqual(["constructor", "toString"]);
    expect(filterGlyphs(parsed, "__proto__")).toEqual([]);
    expect(filterGlyphs(parsed, "constructor").map((g) => g.name)).toEqual(["constructor"]);
    expect(filterGlyphs(parsed, "tostring").map((g) => g.name)).toEqual(["toString"]);
    expect(filterGlyphs(parsed, "hasOwnProperty")).toEqual([]);

    // Inherited properties on entry objects must not spoof own char/code.
    const inheritedEntry = Object.create({ char: "X", code: "0058" });
    expect(parseGlyphData({ "spoofed-entry": inheritedEntry })).toEqual([]);
    expect(() => parseGlyphData(new Date())).toThrow("plain object");
    expect(() => parseGlyphData(new Map())).toThrow("plain object");

    // Empty, whitespace, regex-metacharacter, partial hex, and Unicode queries.
    expect(filterGlyphs(SAMPLE_GLYPHS, "")).toEqual(SAMPLE_GLYPHS);
    expect(filterGlyphs(SAMPLE_GLYPHS, "   ")).toEqual([]);
    expect(filterGlyphs(SAMPLE_GLYPHS, ".*+?^${}()|[]\\")).toEqual([]);
    expect(filterGlyphs(SAMPLE_GLYPHS, "u+")).toEqual([]);
    expect(filterGlyphs(SAMPLE_GLYPHS, "u+zzzz")).toEqual([]);
    const unicodeGlyphs = parseGlyphData({
      "uni-café": { char: "\u00e9", code: "00e9" },
      "uni-Σigma": { char: "\u03a3", code: "03a3" },
    });
    expect(filterGlyphs(unicodeGlyphs, "CAFÉ").map((g) => g.name)).toEqual(["uni-café"]);
    expect(filterGlyphs(unicodeGlyphs, "σigma").map((g) => g.name)).toEqual(["uni-Σigma"]);
  });

  test("rejects corrupted/truncated JSON, symlinked data files, and FIFOs without hanging", () => {
    const dir = makeTempDir("nfglyph-bad-data-");
    const fakeEntry = join(dir, "nfglyph");
    writeFileSync(fakeEntry, "#!/usr/bin/env bun\n");
    mkdirSync(join(dir, ".nfglyph-data"), { recursive: true });

    // Corrupted / truncated JSON
    const truncPath = join(dir, "truncated.json");
    writeFileSync(truncPath, '{"fa-face":{"char":"a","code":"0061"');
    expect(() => loadGlyphs(fakeEntry, truncPath)).toThrow("Failed to parse glyph data JSON");

    // Symlinked NFGLYPH_DATA rejected
    const realJson = join(dir, "real.json");
    writeFileSync(realJson, '{"a":{"char":"a","code":"0061"}}');
    const symEnvData = join(dir, "link.json");
    symlinkSync(realJson, symEnvData);
    expect(() => loadGlyphs(fakeEntry, symEnvData)).toThrow("Refusing symlinked glyph data file");

    // Symlinked bundled .nfglyph-data/glyphs.json rejected
    const bundledSym = join(dir, ".nfglyph-data", "glyphs.json");
    symlinkSync(realJson, bundledSym);
    expect(() => loadGlyphs(fakeEntry)).toThrow("Refusing symlinked glyph data file");

    // Symlinked .nfglyph-data directory rejected
    const symDirCase = makeTempDir("nfglyph-symdir-");
    const symDirEntry = join(symDirCase, "nfglyph");
    writeFileSync(symDirEntry, "#!/usr/bin/env bun\n");
    const outsideDataDir = makeTempDir("nfglyph-outside-");
    writeFileSync(join(outsideDataDir, "glyphs.json"), '{"a":{"char":"a","code":"0061"}}');
    symlinkSync(outsideDataDir, join(symDirCase, ".nfglyph-data"));
    expect(() => loadGlyphs(symDirEntry)).toThrow("Refusing symlinked glyph data directory");

    // Invalid maxBytes bounds rejected
    expect(() => loadGlyphs(fakeEntry, realJson, -1)).toThrow("Invalid maxBytes limit");
    expect(() => loadGlyphs(fakeEntry, realJson, Number.NaN)).toThrow("Invalid maxBytes limit");
    expect(() => loadGlyphs(fakeEntry, realJson, Number.POSITIVE_INFINITY)).toThrow(
      "Invalid maxBytes limit",
    );

    // FIFO rejected immediately without blocking
    const fifoPath = join(dir, "pipe.json");
    expect(spawnSync("mkfifo", [fifoPath]).status).toBe(0);
    expect(() => loadGlyphs(fakeEntry, fifoPath)).toThrow("not a regular file");
  });
});

describe("nfglyph CLI subprocess behavior", () => {
  test("handles --version, -V, --help, unknown flags, and symlinked invocation from another cwd", () => {
    const ver = spawnSync(BIN_PATH, ["--version"], { encoding: "utf8" });
    expect(ver.status).toBe(0);
    expect(ver.stdout.trim()).toBe(VERSION);

    const shortVer = spawnSync(BIN_PATH, ["-V"], { encoding: "utf8" });
    expect(shortVer.status).toBe(0);
    expect(shortVer.stdout.trim()).toBe(VERSION);

    const help = spawnSync(BIN_PATH, ["--help"], { encoding: "utf8" });
    expect(help.status).toBe(0);
    expect(help.stdout).toContain("Usage: nfglyph");

    const bad = spawnSync(BIN_PATH, ["--unknown-flag"], { encoding: "utf8" });
    expect(bad.status).toBe(2);

    // Run through a symlink from a different cwd WITHOUT NFGLYPH_DATA to prove
    // both ./lib/core.ts import resolution and realpath .nfglyph-data lookup.
    const symDir = makeTempDir("nfglyph-sym-");
    const otherCwd = makeTempDir("nfglyph-cwd-");
    const symBin = join(symDir, "nfglyph");
    symlinkSync(BIN_PATH, symBin);
    const cleanEnv = { ...process.env };
    delete cleanEnv.NFGLYPH_DATA;

    const symRes = spawnSync(symBin, ["--version"], {
      encoding: "utf8",
      cwd: otherCwd,
      env: cleanEnv,
    });
    expect(symRes.status).toBe(0);
    expect(symRes.stdout.trim()).toBe(VERSION);
  });

  test("exits cleanly on q without closing stdin and allows q inside search mode", async () => {
    const fixtureDir = makeTempDir("nfglyph-tty-");
    const fixtureData = join(fixtureDir, "glyphs.json");
    writeFileSync(
      fixtureData,
      JSON.stringify({
        "uni-square": { char: "\u25a1", code: "25a1" },
        "pl-left_hard_divider": { char: "\ue0b0", code: "e0b0" },
      }),
    );

    const runInteractive = (keys: string[], delayMs: number): Promise<{ code: number | null; out: string }> =>
      new Promise((resolvePromise, rejectPromise) => {
        const child = spawn(BIN_PATH, [], {
          cwd: fixtureDir,
          env: { ...process.env, NFGLYPH_DATA: fixtureData, TERM: "xterm-256color" },
          stdio: ["pipe", "pipe", "pipe"],
        });
        let out = "";
        let sent = false;
        const timer = setTimeout(() => {
          child.kill("SIGKILL");
          rejectPromise(new Error("nfglyph timed out waiting for exit"));
        }, 5000);

        child.stdout.on("data", (chunk: Buffer) => {
          out += chunk.toString("utf8");
          if (!sent && out.includes("glyphs - press / to search")) {
            sent = true;
            // Send keys sequentially WITHOUT closing stdin to exercise shouldQuit
            let idx = 0;
            const sendNext = () => {
              if (idx >= keys.length || child.killed) return;
              child.stdin.write(keys[idx++]);
              if (idx < keys.length) setTimeout(sendNext, delayMs);
            };
            sendNext();
          }
        });

        child.on("error", (err) => {
          clearTimeout(timer);
          rejectPromise(err);
        });
        child.on("exit", (code) => {
          clearTimeout(timer);
          resolvePromise({ code, out });
        });
      });

    // 1. Normal mode: pressing 'q' exits 0 without EOF and restores cursor/main buffer
    const normalExit = await runInteractive(["q"], 20);
    expect(normalExit.code).toBe(0);
    expect(normalExit.out).toContain("\x1b[?25h\x1b[?1049l");

    // 2. Search mode: '/' then 'q' MUST stay alive and show '/q_', then Ctrl-c exits 0
    const searchExit = await runInteractive(["/", "q", "\x03"], 40);
    expect(searchExit.code).toBe(0);
    expect(searchExit.out).toContain("/q_");
    expect(searchExit.out).toContain("\x1b[?25h\x1b[?1049l");

    // 3. Symlinked binary from a different cwd WITHOUT NFGLYPH_DATA loads real
    //    .nfglyph-data/glyphs.json and exits cleanly on 'q'.
    const symDir = makeTempDir("nfglyph-sym-run-");
    const otherCwd = makeTempDir("nfglyph-cwd-run-");
    const symBin = join(symDir, "nfglyph");
    symlinkSync(BIN_PATH, symBin);
    const cleanEnv = { ...process.env, TERM: "xterm-256color" };
    delete cleanEnv.NFGLYPH_DATA;

    const symInteractive = await new Promise<{ code: number | null; out: string }>(
      (resolvePromise, rejectPromise) => {
        const child = spawn(symBin, [], {
          cwd: otherCwd,
          env: cleanEnv,
          stdio: ["pipe", "pipe", "pipe"],
        });
        let out = "";
        let sent = false;
        const timer = setTimeout(() => {
          child.kill("SIGKILL");
          rejectPromise(new Error("symlinked nfglyph timed out"));
        }, 8000);
        child.stdout.on("data", (chunk: Buffer) => {
          out += chunk.toString("utf8");
          if (!sent && out.includes("glyphs - press / to search")) {
            sent = true;
            child.stdin.write("q");
          }
        });
        child.on("error", (err) => {
          clearTimeout(timer);
          rejectPromise(err);
        });
        child.on("exit", (code) => {
          clearTimeout(timer);
          resolvePromise({ code, out });
        });
      },
    );
    expect(symInteractive.code).toBe(0);
    expect(symInteractive.out).toContain("50174 glyphs - press / to search");
    expect(symInteractive.out).toContain("\x1b[?25h\x1b[?1049l");

    // 4. SIGHUP triggers clean terminal restoration and exit 0
    const sighupExit = await new Promise<{ code: number | null; out: string }>(
      (resolvePromise, rejectPromise) => {
        const child = spawn(BIN_PATH, [], {
          cwd: fixtureDir,
          env: { ...process.env, NFGLYPH_DATA: fixtureData, TERM: "xterm-256color" },
          stdio: ["pipe", "pipe", "pipe"],
        });
        let out = "";
        let signaled = false;
        const timer = setTimeout(() => {
          child.kill("SIGKILL");
          rejectPromise(new Error("nfglyph timed out waiting for SIGHUP exit"));
        }, 5000);
        child.stdout.on("data", (chunk: Buffer) => {
          out += chunk.toString("utf8");
          if (!signaled && out.includes("glyphs - press / to search")) {
            signaled = true;
            child.kill("SIGHUP");
          }
        });
        child.on("error", (err) => {
          clearTimeout(timer);
          rejectPromise(err);
        });
        child.on("exit", (code) => {
          clearTimeout(timer);
          resolvePromise({ code, out });
        });
      },
    );
    expect(sighupExit.code).toBe(0);
    expect(sighupExit.out).toContain("\x1b[?25h\x1b[?1049l");

    // 5. Tiny terminal via stub tput (cols=3, lines=2) clamps safely and truncates footer without negative slice
    const tinyBin = makeTempDir("nfglyph-tput-");
    const stubTput = join(tinyBin, "tput");
    writeFileSync(
      stubTput,
      '#!/usr/bin/env bash\nif [[ "$1" == "cols" ]]; then echo 3; else echo 2; fi\n',
    );
    chmodSync(stubTput, 0o755);
    const tinyExit = await new Promise<{ code: number | null; out: string }>(
      (resolvePromise, rejectPromise) => {
        const child = spawn(BIN_PATH, [], {
          cwd: fixtureDir,
          env: {
            ...process.env,
            PATH: `${tinyBin}:${process.env.PATH ?? "/usr/bin:/bin"}`,
            NFGLYPH_DATA: fixtureData,
            TERM: "xterm-256color",
          },
          stdio: ["pipe", "pipe", "pipe"],
        });
        let out = "";
        let sent = false;
        const timer = setTimeout(() => {
          child.kill("SIGKILL");
          rejectPromise(new Error("tiny-terminal nfglyph timed out"));
        }, 5000);
        child.stdout.on("data", (chunk: Buffer) => {
          out += chunk.toString("utf8");
          if (!sent && out.includes("glyphs - press / to search")) {
            sent = true;
            child.stdin.write("q");
          }
        });
        child.on("error", (err) => {
          clearTimeout(timer);
          rejectPromise(err);
        });
        child.on("exit", (code) => {
          clearTimeout(timer);
          resolvePromise({ code, out });
        });
      },
    );
    expect(tinyExit.code).toBe(0);
    expect(tinyExit.out).toContain("...");
    expect(tinyExit.out).not.toContain("pl-left_hard_divider");
    expect(tinyExit.out).toContain("\x1b[?25h\x1b[?1049l");
  });
});
