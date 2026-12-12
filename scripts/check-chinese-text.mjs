#!/usr/bin/env node
// Repository-wide Chinese-text guard for OmniBot.
//
// Phase 1 of the redesign translates user-facing Chinese to English. The
// repository still contains legitimate Chinese: the zh localization bundle,
// localized documentation, third-party protocol strings, provider catalogs and
// model names. Deleting those would break the Chinese locale and the
// compatibility surface, so they are documented exceptions instead.
//
// The guard works on a checked-in baseline:
//   * a file that has no baseline entry and contains Han characters fails;
//   * a file that grows beyond its baseline count fails;
//   * allowlisted paths never fail but are still reported.
//
// Usage:
//   node scripts/check-chinese-text.mjs            # verify
//   node scripts/check-chinese-text.mjs --update   # refresh the baseline
//   node scripts/check-chinese-text.mjs --report   # print every match
import { readFile, readdir, stat, writeFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import path from "node:path";
import process from "node:process";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const BASELINE_PATH = path.join(ROOT, "scripts/chinese-text-baseline.json");
const ALLOWLIST_PATH = path.join(ROOT, "scripts/chinese-text-allowlist.json");

const SKIP_DIRS = new Set([
  ".git",
  "node_modules",
  "build",
  "dist",
  ".dart_tool",
  ".gradle",
  ".idea",
  "out",
  "target",
  "Pods",
  "__pycache__",
  ".arena",
  ".playwright-cli",
]);

const TEXT_EXTENSIONS = new Set([
  ".kt", ".kts", ".java", ".dart", ".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs",
  ".xml", ".json", ".yaml", ".yml", ".toml", ".gradle", ".properties", ".md",
  ".html", ".css", ".scss", ".sh", ".py", ".rb", ".txt", ".arb", ".pro", ".cmake",
  ".frag", ".glsl", ".sql", ".conf", ".proto",
]);

const HAN = /\p{Script=Han}/u;

/** Directories allowed to keep Chinese, with the compatibility reason. */
export function defaultAllowlist() {
  return [
    {
      pattern: "ui/lib/l10n/app_zh.arb",
      reason: "Simplified Chinese localization bundle for the zh locale.",
    },
    {
      pattern: "ui/lib/l10n/generated/**",
      reason: "Generated zh localization classes.",
    },
    {
      pattern: "ui/lib/l10n/app_en.arb",
      reason: "English bundle; any Han text is a demo example of a source string.",
    },
    {
      pattern: "README.zh-CN.md",
      reason: "Chinese README, intentionally localized.",
    },
    {
      pattern: "**/*.zh-CN.md",
      reason: "Chinese documentation.",
    },
    {
      pattern: "webchat/tests/**",
      reason: "Tests may keep multilingual fixtures once translated; guard reports them.",
    },
  ];
}

export function isTextFile(file) {
  return TEXT_EXTENSIONS.has(path.extname(file).toLowerCase());
}

export function countHan(text) {
  let count = 0;
  for (const line of text.split("\n")) {
    if (HAN.test(line)) count += 1;
  }
  return count;
}

function globToRegExp(pattern) {
  const escaped = pattern
    .replace(/[.+^${}()|[\]\\]/g, "\\$&")
    .replace(/\*\*/g, "\u0000")
    .replace(/\*/g, "[^/]*")
    .replace(/\u0000/g, ".*");
  return new RegExp(`^${escaped}$`);
}

export function matchAllowlist(file, allowlist) {
  return allowlist.find((entry) => globToRegExp(entry.pattern).test(file));
}

export async function walk(dir, files = []) {
  const entries = await readdir(dir, { withFileTypes: true });
  for (const entry of entries) {
    if (entry.name.startsWith(".") && entry.name !== ".github") {
      if (SKIP_DIRS.has(entry.name)) continue;
    }
    const absolute = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (SKIP_DIRS.has(entry.name)) continue;
      await walk(absolute, files);
    } else if (entry.isFile() && isTextFile(entry.name)) {
      files.push(path.relative(ROOT, absolute).split(path.sep).join("/"));
    }
  }
  return files;
}

async function scan() {
  const files = await walk(ROOT);
  const results = new Map();
  for (const file of files) {
    if (file === "scripts/chinese-text-baseline.json") continue;
    let text;
    try {
      text = await readFile(path.join(ROOT, file), "utf8");
    } catch {
      continue;
    }
    const count = countHan(text);
    if (count > 0) results.set(file, count);
  }
  return results;
}

async function main() {
  const args = new Set(process.argv.slice(2));
  const allowlist = existsSync(ALLOWLIST_PATH)
    ? JSON.parse(await readFile(ALLOWLIST_PATH, "utf8"))
    : defaultAllowlist();
  const results = await scan();

  if (args.has("--update")) {
    const sorted = Object.fromEntries([...results.entries()].sort());
    await writeFile(BASELINE_PATH, `${JSON.stringify(sorted, null, 2)}\n`);
    console.log(`Baseline written: ${results.size} files contain Han characters.`);
    return;
  }

  const baseline = existsSync(BASELINE_PATH)
    ? JSON.parse(await readFile(BASELINE_PATH, "utf8"))
    : {};

  const failures = [];
  let allowed = 0;
  const byArea = new Map();
  for (const [file, count] of [...results.entries()].sort()) {
    const area = file.split("/").slice(0, 2).join("/");
    byArea.set(area, (byArea.get(area) ?? 0) + count);
    const entry = matchAllowlist(file, allowlist);
    if (entry) {
      allowed += 1;
      continue;
    }
    const previous = baseline[file] ?? 0;
    if (count > previous) failures.push({ file, count, previous });
  }

  console.log(`Files with Han characters: ${results.size} (allowlisted: ${allowed})`);
  console.log("Top areas by matching lines:");
  for (const [area, count] of [...byArea.entries()].sort((a, b) => b[1] - a[1]).slice(0, 8)) {
    console.log(`  ${String(count).padStart(5)}  ${area}`);
  }

  if (args.has("--report")) {
    for (const [file, count] of [...results.entries()].sort()) {
      const entry = matchAllowlist(file, allowlist);
      console.log(`${String(count).padStart(5)}  ${file}${entry ? "  [allowed]" : ""}`);
    }
  }

  if (failures.length > 0) {
    console.error("\nNew or expanded Chinese text outside the documented allowlist:");
    for (const failure of failures) {
      console.error(
        `  ${failure.file}: ${failure.count} matching lines (baseline ${failure.previous})`,
      );
    }
    console.error(
      "\nTranslate the text to English, or add a justified allowlist entry in " +
        "scripts/chinese-text-allowlist.json. Run --update only after review.",
    );
    process.exit(1);
  }
  console.log("\nNo unapproved Chinese text detected.");
}

const isMain = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  await main();
}
