import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";

// Reglas mínimas de docs/development/typescript-style-guide.md, sección 4.
const readabilityRules = {
  "no-restricted-syntax": [
    "error",
    {
      selector: "ArrowFunctionExpression",
      message: "Use named function declarations.",
    },
    {
      selector: "FunctionExpression",
      message: "Use named function declarations.",
    },
  ],
  "no-ternary": "error",
  "no-var": "error",
  "prefer-const": "error",
  "@typescript-eslint/no-explicit-any": "error",
  "@typescript-eslint/no-non-null-assertion": "error",
  "@typescript-eslint/ban-ts-comment": "error",
};

const eslintConfig = defineConfig([
  ...nextVitals,
  ...nextTs,
  {
    files: ["**/*.ts", "**/*.tsx"],
    rules: readabilityRules,
  },
  globalIgnores([
    // Archivos generados (los ignorados por defecto de eslint-config-next).
    ".next/**",
    "out/**",
    "build/**",
    "next-env.d.ts",
  ]),
]);

export default eslintConfig;
