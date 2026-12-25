import { createRequire } from "node:module";
import { homedir } from "node:os";
import { join } from "node:path";

const prefix =
  process.env["RICEMATH_JS_TOOLS"] ?? join(homedir(), ".local/share/ricemath-js-tools");
const require = createRequire(join(prefix, "noop.js"));
const tseslint = require("typescript-eslint");
const ts = require("typescript");
const here = new URL(".", import.meta.url).pathname;

// One program for the sources and the tests; the test types come from the tool prefix.
const program = ts.createProgram(
  [
    join(here, "src/engine.ts"),
    join(here, "src/functions.ts"),
    join(here, "src/register.ts"),
    join(here, "examples/example.ts"),
    join(here, "tests/addin.test.ts"),
    join(here, "tests/dispatch.test.ts"),
    join(here, "tests/docs.test.ts"),
    join(here, "tests/fractions.test.ts"),
    join(here, "tests/replay.test.ts"),
    join(here, "tests/lib/fixtures.ts"),
  ],
  {
    strict: true,
    noEmit: true,
    erasableSyntaxOnly: true,
    allowImportingTsExtensions: true,
    verbatimModuleSyntax: true,
    noUncheckedIndexedAccess: true,
    skipLibCheck: true,
    target: ts.ScriptTarget.ES2022,
    module: ts.ModuleKind.NodeNext,
    moduleResolution: ts.ModuleResolutionKind.NodeNext,
    types: ["node"],
    typeRoots: [join(prefix, "node_modules/@types")],
  },
);

export default tseslint.config(
  ...tseslint.configs.strictTypeChecked,
  ...tseslint.configs.stylisticTypeChecked,
  {
    files: ["**/*.ts"],
    languageOptions: { parserOptions: { programs: [program] } },
    rules: {
      "no-warning-comments": "error",
      "@typescript-eslint/explicit-function-return-type": "error",
      "max-lines-per-function": ["error", 80],
      complexity: ["error", 20],
    },
  },
);
