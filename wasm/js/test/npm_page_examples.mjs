// Starts each Node example of wasm/js/README.md as a user would: pack the package with
// `npm pack` (offline), unpack it to node_modules/@ricemath/numconv/ of an empty folder,
// write each example there, run it with node, and compare its output with the output block
// that follows it on the page. An example for web pages (the line before it names a browser
// or a web page) is not started; the count of such examples is printed.
// Usage: node npm_page_examples.mjs <numconv.wasm>
import { readFileSync, writeFileSync, mkdtempSync, mkdirSync, copyFileSync, cpSync, rmSync, readdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const here = new URL(".", import.meta.url);
const pageFile = fileURLToPath(new URL("../README.md", here));
const wasmSource = process.argv[2];
if (!wasmSource) {
  console.error("usage: node npm_page_examples.mjs <numconv.wasm>");
  process.exit(2);
}

// Read the page: each ```js block, its preceding line, and the ```text block after it.
function readExamples(text) {
  const lines = text.split("\n");
  const examples = [];
  let previous = "";
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].trim() === "```js") {
      const code = [];
      let j = i + 1;
      while (j < lines.length && lines[j].trim() !== "```") code.push(lines[j++]);
      // The output block is the next ```text block, before any other code block.
      let k = j + 1;
      while (k < lines.length && lines[k].trim() !== "```text" && !lines[k].trim().startsWith("```js")) k++;
      let output = null;
      if (lines[k] !== undefined && lines[k].trim() === "```text") {
        const out = [];
        let m = k + 1;
        while (m < lines.length && lines[m].trim() !== "```") out.push(lines[m++]);
        output = out.join("\n");
      }
      examples.push({ code: code.join("\n") + "\n", output, before: previous });
      i = j;
      continue;
    }
    if (lines[i].trim() !== "") previous = lines[i];
  }
  return examples;
}

const examples = readExamples(readFileSync(pageFile, "utf8"));
const webOnly = examples.filter((e) => /browser|web page/i.test(e.before));
const runnable = examples.filter((e) => !/browser|web page/i.test(e.before));
console.log(`examples on the page: ${examples.length}; web-page examples not started: ${webOnly.length}`);
if (runnable.length < 2) {
  console.error("FAIL: fewer than two Node examples found on the page");
  process.exit(1);
}

const work = mkdtempSync(join(tmpdir(), "numconv-npm-page-"));
const env = {
  ...process.env,
  npm_config_cache: join(work, "npm-cache"),
  npm_config_update_notifier: "false",
  npm_config_fund: "false",
};
try {
  // 1. Pack the package in a temporary copy (the repository gets no generated file).
  const src = join(work, "package-src");
  mkdirSync(src);
  const manifest = JSON.parse(readFileSync(new URL("../package.json", here), "utf8"));
  // Use the package file list so new runtime modules and type files are tested too.
  for (const name of ["package.json", ...manifest.files]) {
    if (name === "numconv.wasm") continue;
    const source = ["LICENSE-MIT", "LICENSE-APACHE", "NOTICE"].includes(name)
      ? new URL(`../../../${name}`, here)
      : new URL(`../${name}`, here);
    copyFileSync(fileURLToPath(source), join(src, name));
  }
  copyFileSync(wasmSource, join(src, "numconv.wasm"));
  const tgzDir = join(work, "tgz");
  mkdirSync(tgzDir);
  const pack = spawnSync("npm", ["pack", "--offline", "--json", "--pack-destination", tgzDir], {
    cwd: src,
    encoding: "utf8",
    env,
  });
  if (pack.status !== 0) {
    console.error(`FAIL: npm pack exited ${pack.status}\n${pack.stderr}`);
    process.exit(1);
  }
  const tarball = join(tgzDir, JSON.parse(pack.stdout)[0].filename);

  // 2. Unpack into node_modules/@ricemath/numconv/ of an empty folder.
  const unpack = join(work, "unpack");
  mkdirSync(unpack);
  const tar = spawnSync("tar", ["-xzf", tarball, "-C", unpack]);
  if (tar.status !== 0) {
    console.error("FAIL: tar could not unpack the package");
    process.exit(1);
  }
  const project = join(work, "project");
  mkdirSync(join(project, "node_modules", "@ricemath", "numconv"), { recursive: true });
  cpSync(join(unpack, "package"), join(project, "node_modules", "@ricemath", "numconv"), { recursive: true });
  if (readdirSync(project).join(",") !== "node_modules") throw new Error("project folder is not empty");

  // 3. Write each runnable example and compare its output with the page.
  let failures = 0;
  runnable.forEach((example, n) => {
    const file = join(project, `example-${n + 1}.mjs`);
    writeFileSync(file, example.code);
    const run = spawnSync(process.execPath, [file], { cwd: project, encoding: "utf8", env });
    const want = (example.output ?? "").trimEnd();
    const got = (run.stdout ?? "").trimEnd();
    if (run.status !== 0 || example.output === null || got !== want) {
      failures++;
      console.error(`FAIL: example ${n + 1} (status ${run.status})`);
      console.error(run.stderr);
      console.error(`--- page\n${want}\n--- got\n${got}`);
    } else {
      console.log(`ok: example ${n + 1} output matches the page`);
    }
  });
  if (failures > 0) {
    console.error(`FAIL: ${failures} example(s) do not run as written after npm install`);
    process.exitCode = 1;
  } else {
    console.log(`npm page examples: ${runnable.length} run as written`);
  }
} finally {
  rmSync(work, { recursive: true, force: true });
}
