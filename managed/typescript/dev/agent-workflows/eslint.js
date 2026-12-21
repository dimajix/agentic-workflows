/**
 * The settings of ESLint every TypeScript project shares, which the eslint.config.js of the project
 * extends, as typescript.md describes.
 *
 * A project adds rules and exceptions of its own after these; `no-restricted-syntax`,
 * `no-restricted-properties` and `no-restricted-imports` set again replace those below, and repeat
 * them beside its own.
 *
 * @module
 */
import { fileURLToPath } from "node:url";

import js from "@eslint/js";
import comments from "@eslint-community/eslint-plugin-eslint-comments/configs";
import jsdoc from "eslint-plugin-jsdoc";
import { defineConfig, globalIgnores } from "eslint/config";
import tseslint from "typescript-eslint";

// Tests stand at the top of their file, not in a describe.
const testImports = {
  paths: [
    {
      name: "vitest",
      importNames: ["describe"],
      message: "Tests stand at the top of their file, without describe.",
    },
  ],
};

export default defineConfig(
  // The managed files are not the project's to change, so no rule it adds is to hold them.
  globalIgnores(["dev/agent-workflows/"]),
  js.configs.recommended,
  tseslint.configs.strictTypeChecked,
  comments.recommended,
  {
    languageOptions: {
      parserOptions: {
        // The configuration files at the top are checked without a tsconfig.json of their own.
        projectService: { allowDefaultProject: ["*.js"] },
        tsconfigRootDir: fileURLToPath(new URL("../..", import.meta.url)),
      },
    },
    // A silencing is reported once it is no longer needed.
    linterOptions: {
      reportUnusedDisableDirectives: "error",
    },
    plugins: { jsdoc },
    rules: {
      // Checks: a lint is silenced on the line it fires on, with the reason.
      "@eslint-community/eslint-comments/require-description": "error",
      "@eslint-community/eslint-comments/no-use": [
        "error",
        { allow: ["eslint-disable-next-line"] },
      ],
      // Checks: functions that do more than one thing are split, by their length and branches.
      "max-lines-per-function": ["error", { max: 100 }],
      "max-statements": ["error", 50],
      complexity: ["error", 10],
      // Comments and documentation: module docs, and doc comments on what a module exports.
      "jsdoc/require-file-overview": [
        "error",
        {
          tags: { module: { mustExist: true, initialCommentsOnly: true, preventDuplicates: true } },
        },
      ],
      "jsdoc/require-jsdoc": [
        "error",
        {
          publicOnly: true,
          require: { ClassDeclaration: true, FunctionDeclaration: true, MethodDefinition: true },
          contexts: [
            "TSInterfaceDeclaration",
            "TSTypeAliasDeclaration",
            "TSMethodSignature",
            "TSPropertySignature",
          ],
        },
      ],
      "jsdoc/require-description": ["error", { contexts: ["any"] }],
      // A parameter is described where its name and type do not say enough, never by a wrong name.
      "jsdoc/check-param-names": ["error", { disableMissingParamChecks: true }],
      "jsdoc/no-types": "error",
      // Imports: a type is imported as one.
      "@typescript-eslint/consistent-type-imports": "error",
      // States are types: a switch over a union names every state, a default case or not.
      "@typescript-eslint/switch-exhaustiveness-check": [
        "error",
        { considerDefaultExhaustiveForUnions: false, requireDefaultForNonUnion: false },
      ],
      // Error handling: the cause is kept.
      "preserve-caught-error": ["error", { requireCatchParameter: true }],
      // Logging: nothing is printed to log, and only the entry points end the program and write
      // its output.
      "no-console": "error",
      "no-restricted-properties": [
        "error",
        { object: "process", property: "exit", message: "Only an entry point ends the program." },
        { object: "process", property: "stdout", message: "Only an entry point writes output." },
        { object: "process", property: "stderr", message: "Only an entry point writes output." },
      ],
      "no-restricted-syntax": [
        "error",
        // Imports: at the top of the module, where the language allows them further down too.
        {
          selector: "Program > :not(ImportDeclaration) ~ ImportDeclaration",
          message: "Imports stand at the top of the module.",
        },
        // Error handling: an empty catch drops its error; no-empty lets one with a comment pass.
        {
          selector: "CatchClause > BlockStatement[body.length=0]",
          message: "An error is handled or passed on, never dropped.",
        },
        // Services are held, not fetched: no module keeps them in a variable of its own.
        {
          selector: ":matches(Program, ExportNamedDeclaration) > VariableDeclaration[kind='let']",
          message: "A module keeps no state: services are held by the types that use them.",
        },
        // Visibility: private at run time, not by what only the compiler checks.
        {
          selector: "[accessibility='private']",
          message: "What only its class uses is private by #, not by the keyword private.",
        },
      ],
      // Testing: only tests use the shared fixtures of a module.
      "no-restricted-imports": [
        "error",
        {
          ...testImports,
          patterns: [
            {
              group: ["**/*.testing.js", "**/*.testing.ts"],
              message: "Only tests use the shared fixtures of a module.",
            },
          ],
        },
      ],
    },
  },
  {
    files: ["**/*.test.ts", "**/*.testing.ts"],
    rules: { "no-restricted-imports": ["error", testImports] },
  },
);
