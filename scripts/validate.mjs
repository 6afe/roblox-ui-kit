#!/usr/bin/env node
// Structural validation for roblox-ui-kit, runnable anywhere Node runs
// (CI has no Roblox Studio): required files, manifest parsing, and a
// Luau block-balance smoke check per source file.
import { readFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
let failures = 0;

function check(name, condition, detail = "") {
  if (condition) {
    console.log(`ok - ${name}`);
  } else {
    failures += 1;
    console.error(`FAIL - ${name}${detail ? `: ${detail}` : ""}`);
  }
}

const requiredFiles = [
  "wally.toml",
  "default.project.json",
  "src/init.luau",
  "src/Theme.luau",
  "src/Scale.luau",
  "src/Components.luau",
  "src/Animate.luau",
  "examples/Example.client.luau",
  "tests/run.luau",
  "README.md",
  "README.ar.md",
  "LICENSE",
  "CHANGELOG.md",
  "CONTRIBUTING.md",
  ".github/workflows/ci.yml",
];
for (const file of requiredFiles) {
  check(`exists ${file}`, existsSync(join(root, file)));
}

// wally.toml: minimal parse of the fields we depend on.
const wally = readFileSync(join(root, "wally.toml"), "utf8");
check("wally name", /name\s*=\s*"6afe\/roblox-ui-kit"/.test(wally));
check("wally version 1.0.0", /version\s*=\s*"1\.0\.0"/.test(wally));
check("wally realm shared", /realm\s*=\s*"shared"/.test(wally));

// Rojo project parses and maps src into ReplicatedStorage.
try {
  const project = JSON.parse(readFileSync(join(root, "default.project.json"), "utf8"));
  check("project.json parses", true);
  check(
    "project maps src to ReplicatedStorage",
    project.tree?.ReplicatedStorage?.["roblox-ui-kit"]?.$path === "src",
  );
} catch (error) {
  check("project.json parses", false, error.message);
}

// init exports the public API and version.
const init = readFileSync(join(root, "src/init.luau"), "utf8");
for (const name of ["Theme", "Scale", "Components", "Animate"]) {
  check(`init exports ${name}`, new RegExp(`\\b${name}\\s*=`).test(init));
}
check('init version is "1.0.0"', /version\s*=\s*"1\.0\.0"/.test(init));

// Luau block-balance smoke check: strip comments and strings, then the
// block openers (function / statement-if / for / while) must match `end`
// count. Inline if-expressions (`if x then a else b`) need no `end`, so
// only `if` at the start of a line counts as a block opener. elseif/else
// do not open blocks; this codebase avoids standalone `do` and
// repeat/until so the count is exact.
function stripCommentsAndStrings(source) {
  return source
    .replace(/--\[\[[\s\S]*?\]\]/g, " ")
    .replace(/--[^\n]*/g, " ")
    .replace(/`(?:\\.|[^`\\])*`/g, '""')
    .replace(/"(?:\\.|[^"\\])*"/g, '""')
    .replace(/'(?:\\.|[^'\\])*'/g, "''");
}

const luauFiles = [
  "src/init.luau",
  "src/Theme.luau",
  "src/Scale.luau",
  "src/Components.luau",
  "src/Animate.luau",
  "examples/Example.client.luau",
  "tests/run.luau",
];
for (const file of luauFiles) {
  const source = stripCommentsAndStrings(readFileSync(join(root, file), "utf8"));
  const count = (word) => (source.match(new RegExp(`\\b${word}\\b`, "g")) ?? []).length;
  const statementIfs = (source.match(/^\s*if\b/gm) ?? []).length;
  const openers = count("function") + statementIfs + count("for") + count("while");
  const ends = count("end");
  check(`${file} blocks balanced`, openers === ends, `openers=${openers} end=${ends}`);
  check(`${file} has no tabs/spaces mix at line starts`, !/^ +\S/m.test(readFileSync(join(root, file), "utf8")));
}

// README documents both install paths.
const readme = readFileSync(join(root, "README.md"), "utf8");
check("README documents Wally install", /wally/i.test(readme));
check("README documents Rojo install", /rojo/i.test(readme));

if (failures > 0) {
  console.error(`\n${failures} validation failure(s)`);
  process.exit(1);
}
console.log("\nAll validations passed.");
