import { createRequire } from "node:module";
import { homedir } from "node:os";
import { join } from "node:path";

const prefix =
  process.env["RICEMATH_JS_TOOLS"] ?? join(homedir(), ".local/share/ricemath-js-tools");
const require = createRequire(join(prefix, "noop.js"));
const tseslint = require("typescript-eslint");
const here = new URL(".", import.meta.url).pathname;

export default tseslint.config(
  ...tseslint.configs.strictTypeChecked,
  ...tseslint.configs.stylisticTypeChecked,
  {
    files: ["src/**/*.ts", "tests/**/*.ts"],
    languageOptions: {
      parserOptions: {
        projectService: {
          allowDefaultProject: ["tests/*.ts"],
          maximumDefaultProjectFileMatchCount_THIS_WILL_SLOW_DOWN_LINTING: 6,
        },
        tsconfigRootDir: here,
      },
    },
    rules: {
      "no-warning-comments": "error",
      "@typescript-eslint/explicit-function-return-type": "error",
      "max-lines-per-function": ["error", 80],
      complexity: ["error", 20],
    },
  },
);
