// Add-in tool: functions.json from the JSDoc, manifest check, and the build.
// Standard library only. Commands: functions-json [--check], check-manifest, build <out>.
import { spawnSync } from "node:child_process";
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const args = process.argv.slice(2);
const rootAt = args.indexOf("--root");
let root = resolve(dirname(fileURLToPath(import.meta.url)), "..", "..");
if (rootAt >= 0) {
  root = resolve(args[rootAt + 1] ?? ".");
  args.splice(rootAt, 2);
}
const BASE_URL = "https://localhost:3000/";
const WASM_NAME = "ricemath_numconv_wasm.wasm";
const WASM_BUILT = join("target", "wasm32-unknown-unknown", "release", WASM_NAME);
// The files (below the build folder) that the manifest may name.
const OUTPUT = new Set([
  "excel/src/functions.html",
  "excel/src/register.js",
  "excel/generated/functions.json",
  "excel/src/" + WASM_NAME,
]);

function fail(message) {
  process.stderr.write("addin: " + message + "\n");
  process.exit(1);
}

function typeOf(tsType) {
  return tsType.trim() === "number" ? "number" : "string";
}

/** Parses the @customfunction blocks of excel/src/*.ts. */
function parseFunctions() {
  const dir = join(root, "excel", "src");
  const out = [];
  for (const file of readdirSync(dir)
    .filter((f) => f.endsWith(".ts"))
    .sort()) {
    const text = readFileSync(join(dir, file), "utf8");
    const re =
      /\/\*\*((?:(?!\*\/)[\s\S])*?@customfunction[\s\S]*?)\*\/\s*export function (\w+)\(([^)]*)\)\s*:\s*(\w+)/g;
    for (const m of text.matchAll(re)) {
      const lines = m[1].split("\n").map((l) => l.replace(/^\s*\*? ?/, "").trimEnd());
      let id = "";
      let seenTag = false;
      const description = [];
      const params = new Map();
      for (const line of lines) {
        const cf = /^@customfunction\s+(\S+)/.exec(line);
        const pm = /^@param\s+(\w+)\s*(.*)$/.exec(line);
        if (cf) {
          id = cf[1];
          seenTag = true;
        } else if (pm) {
          params.set(pm[1], pm[2]);
          seenTag = true;
        } else if (line.startsWith("@")) {
          seenTag = true;
        } else if (line !== "" && !seenTag) {
          description.push(line);
        }
      }
      if (id === "") fail(m[2] + ": no @customfunction id");
      if (description.length === 0) fail(id + ": the block has no description");
      const parameters = [];
      const declared = m[3]
        .split(",")
        .map((s) => s.trim())
        .filter((s) => s !== "");
      for (const p of declared) {
        const [name, type] = p.split(":");
        const doc = params.get(name.trim());
        if (doc === undefined || doc === "") fail(id + ": @param " + name.trim() + " has no text");
        parameters.push({
          name: name.trim(),
          description: doc,
          type: typeOf(type),
          dimensionality: "scalar",
        });
      }
      out.push({
        id,
        name: id,
        description: description.join(" "),
        parameters,
        result: { type: typeOf(m[4]), dimensionality: "scalar" },
      });
    }
  }
  return out;
}

function functionsJson() {
  const check = args.includes("--check");
  const funcs = parseFunctions();
  const text = JSON.stringify({ functions: funcs }, null, 2) + "\n";
  const path = join(root, "excel", "generated", "functions.json");
  if (check) {
    const have = existsSync(path) ? readFileSync(path, "utf8") : "";
    if (have === text) return;
    const a = have.split("\n");
    const b = text.split("\n");
    let i = 0;
    while (i < b.length && a[i] === b[i]) i++;
    let name = "unknown";
    for (let j = Math.min(i, b.length - 1); j >= 0; j--) {
      const hit = /"id": "(\w+)"/.exec(b[j]);
      if (hit) {
        name = hit[1];
        break;
      }
    }
    fail(
      "functions.json differs at line " +
        (i + 1) +
        " (function " +
        name +
        "): have " +
        JSON.stringify(a[i]) +
        ", want " +
        JSON.stringify(b[i]),
    );
  }
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, text);
}

function checkWellFormed(xml) {
  const stack = [];
  const re = /<(\/?)([A-Za-z][\w:.-]*)((?:[^>"']|"[^"]*"|'[^']*')*?)(\/?)>/g;
  const body = xml.replace(/<\?[\s\S]*?\?>/g, "").replace(/<!--[\s\S]*?-->/g, "");
  for (const m of body.matchAll(re)) {
    if (m[4] === "/") continue;
    if (m[1] === "") stack.push(m[2]);
    else if (stack.pop() !== m[2]) fail("manifest: unexpected closing tag " + m[2]);
  }
  if (stack.length > 0) fail("manifest: unclosed tag " + stack.pop());
}

function checkManifest() {
  const xml = readFileSync(join(root, "excel", "manifest.xml"), "utf8");
  checkWellFormed(xml);
  const id = /<Id>([^<]*)<\/Id>/.exec(xml);
  if (!id || !/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(id[1])) {
    fail("manifest: Id is not a GUID");
  }
  if (!/<bt:String id="Functions\.Namespace" DefaultValue="NUMCONV"\s*\/>/.test(xml)) {
    fail("manifest: namespace is not NUMCONV");
  }
  const pkg = JSON.parse(readFileSync(join(root, "excel", "package.json"), "utf8"));
  const version = /<Version>([^<]*)<\/Version>/.exec(xml);
  if (!version || version[1] !== pkg.version + ".0") {
    fail("manifest: Version is not " + pkg.version + ".0");
  }
  const urls = new Set([...xml.matchAll(/DefaultValue="(https?:\/\/[^"]*)"/g)].map((m) => m[1]));
  for (const url of urls) {
    const rel = url.startsWith(BASE_URL) ? url.slice(BASE_URL.length) : "";
    if (!OUTPUT.has(rel)) fail("manifest: " + url + " is not a file the build writes");
  }
}

function build() {
  const out = resolve(args[1] ?? fail("build needs an output folder"));
  functionsJson();
  mkdirSync(out, { recursive: true });
  const tsc = spawnSync(
    "tsc",
    [
      "-p",
      join(root, "excel", "tsconfig.json"),
      "--noEmit",
      "false",
      "--outDir",
      out,
      "--rootDir",
      root,
      "--allowImportingTsExtensions",
      "false",
    ],
    { stdio: "inherit" },
  );
  if (tsc.status !== 0) fail("tsc failed");
  const copy = (from, to) => {
    mkdirSync(dirname(join(out, to)), { recursive: true });
    copyFileSync(join(root, from), join(out, to));
  };
  copy(join("wasm", "js", "index.js"), join("wasm", "js", "index.js"));
  copy(join("wasm", "js", "package.json"), join("wasm", "js", "package.json"));
  copy(join("excel", "src", "functions.html"), join("excel", "src", "functions.html"));
  copy(join("excel", "generated", "functions.json"), join("excel", "generated", "functions.json"));
  copy(join("excel", "manifest.xml"), "manifest.xml");
  if (existsSync(join(root, WASM_BUILT))) {
    copy(WASM_BUILT, join("excel", "src", WASM_NAME));
  } else {
    process.stdout.write("addin: " + WASM_BUILT + " is not built; the module is not copied\n");
  }
  const needed = [
    "manifest.xml",
    "excel/src/functions.html",
    "excel/src/register.js",
    "excel/generated/functions.json",
  ];
  for (const rel of needed) {
    if (!existsSync(join(out, rel))) fail("build: " + rel + " is missing");
  }
}

const commands = { "functions-json": functionsJson, "check-manifest": checkManifest, build };
const run = commands[args[0]];
if (run === undefined)
  fail("usage: addin.mjs functions-json [--check] | check-manifest | build <out>");
run();
