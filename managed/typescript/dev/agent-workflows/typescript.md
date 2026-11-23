# TypeScript

The rules of [CODING.md](CODING.md) in their form in TypeScript, and of the HTML and CSS beside it,
the same in every TypeScript project, each with the lint that checks it. It is read with CODING.md,
whose sections it follows; what is not named here holds as CODING.md says. The project names in its
`AGENTS.md` what this document leaves to it: where its code runs - in a browser, in Node, or
both -, its entry points, its logging library, the error classes of its interfaces, the interfaces
that answer an error class they name none of after all.

A project in TypeScript is one npm package at the top of the repository, of `"type": "module"`,
with Node 22 from 22.22.2, 24 from 24.15, or 26 and later, the versions `eslint-plugin-jsdoc` and
Vitest declare. Its packages and tools are development dependencies of its `package.json`, their
versions in `package-lock.json`: TypeScript 6.0, ESLint 10 with typescript-eslint 8, `@eslint/js`,
`eslint-plugin-jsdoc` and `@eslint-community/eslint-plugin-eslint-comments`, Prettier 3, Vitest 5,
and `@types/node` where the code runs in Node - the settings below are tried with TypeScript 6.0.3,
ESLint 10.15, typescript-eslint 8.73, Prettier 3.10 and Vitest 5.1. TypeScript 7 is not used yet:
typescript-eslint, whose lints read the types, supports TypeScript up to 6.0.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The tests | `npx vitest run` | no - they are run before every report |
| The layout of the code | `npx prettier --check '**/*.{ts,js,css,html}'` | yes, when code, a page, a style sheet or a configuration is part of the commit |
| The linter | `npx eslint` | yes, when code, a page, a style sheet or a configuration is part of the commit |
| The types | `npx tsc --noEmit` | yes, when code, a page, a style sheet or a configuration is part of the commit |

The project names these in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-typescript` runs the formatter, the linter and the type checker by
`npx --no`, which runs the version the project installed and fails where there is none.

### The configuration

The settings of the compiler and of ESLint are in two managed files, each extended by a file of
the project, which its tool reads: [tsconfig.json](tsconfig.json) by the `tsconfig.json` of the
project, and [eslint.js](eslint.js) by its `eslint.config.js`. `eslint.js` is not named as the file
ESLint looks for, from the directory of each file upwards, so that ESLint does not take it for the
configuration of the files beside it. The project's files hold at least, `tsconfig.json`:

```json
{
  "extends": "./dev/agent-workflows/tsconfig.json",
  "compilerOptions": {
    "target": "es2023",
    "module": "nodenext",
    "lib": ["es2023"],
    "types": ["node"]
  },
  "include": ["src"]
}
```

`eslint.config.js`, with the entry points of the project in place of `src/main.ts`:

```js
/**
 * The settings of ESLint for the project, which extend those of agent-workflows.
 *
 * @module
 */
import { defineConfig } from "eslint/config";

import shared from "./dev/agent-workflows/eslint.js";

export default defineConfig(shared, {
  // The entry points, as typescript.md says.
  files: ["src/main.ts"],
  rules: { "no-console": "off", "no-restricted-properties": "off" },
});
```

The settings of Prettier are no configuration of the project: the layout is the same in every
project, and `prettier.config.js` at its top is a managed file, which the project extends by no file
of its own - no `.prettierrc`, no key `prettier` in `package.json`.

*   **The project adds, and never removes.** A setting, a rule or an exception of its own is added
    after the shared ones; none of these is left out, turned off or weakened, but for the entry
    points. An exception names its files, its rules and the reason in a comment above it.
    `no-restricted-syntax`, `no-restricted-properties` and `no-restricted-imports` cannot be
    extended: a project that restricts something of its own repeats every restriction of
    `eslint.js` beside it.
*   **Where the code runs** is the project's: `target`, `module`, `lib` and `types` of its
    `tsconfig.json` - `"module": "nodenext"` and `"types": ["node"]` for Node, as above,
    `"module": "preserve"` and `"lib": ["es2023", "dom"]` for a browser, its code bundled by a tool
    of the project, and whether the compiler writes JavaScript at all.
*   **`include` names every directory of code and of tests.** The type checker checks only what it
    names, and ESLint refuses a TypeScript file it does not name, as one "not found by the project
    service".
*   **The code is TypeScript.** JavaScript is written only in the configuration files at the top,
    such as `eslint.config.js`, which ESLint checks without a `tsconfig.json`; a `.js` file
    anywhere else it refuses, as one not found.
*   **What is built is ignored**: the output of the compiler or of a bundler, such as `dist/`, is
    in `.gitignore`, which Prettier follows, and in a `globalIgnores` of `eslint.config.js`, since
    ESLint does not follow `.gitignore`.
*   **The entry points** - the modules a page loads first, or that Node runs - are excepted from
    `no-console` and `no-restricted-properties`: they alone end the program, set up the log, and
    write to standard output and standard error - the output of the program and the messages users
    see ([Logging](#logging)). The exception lifts every ban of those two rules there: an entry
    point logs by the logger even so.
*   **Dependencies** are in `package.json`, their versions in `package-lock.json`, which `npm ci`
    installs as they are.

### What the checks hold

*   **Code is laid out by Prettier**, TypeScript, HTML and CSS alike: within 100 characters, by
    two spaces, with double quotes. Prettier breaks no string literal, so a line with one may be
    longer, and leaves comments as they are written, whose layout is the author's;
    `scripts/wrapping.sh` checks them. Prettier takes an `.editorconfig` only for what its
    configuration leaves open, and `prettier.config.js` leaves nothing open that one could change.
*   **Silenced with the reason, and noticed once no longer needed.** A lint wrong for a case is
    silenced on the line before the one it fires on, by
    `// eslint-disable-next-line <rule> -- <reason>`, in no other form
    (`eslint-comments/no-use`, `eslint-comments/require-description`); ESLint reports one that is
    no longer needed. A finding of the type checker is silenced by
    `// @ts-expect-error <reason>`, never by `@ts-ignore` (`ban-ts-comment`), and the type checker
    reports one that is no longer needed.
*   **Long functions** are reported by their length, more than 100 lines or 50 statements
    (`max-lines-per-function`, `max-statements`), and by their branches (`complexity`); one that
    was longer before the lint was turned on carries
    `// eslint-disable-next-line max-lines-per-function, complexity -- <reason>`, of the rules that
    fire, as CODING.md describes.
*   **What lints do not see.** No lint finds an exported name that only its own module uses, an
    error class of the project thrown in a `catch` without its cause - `preserve-caught-error`
    knows only the error classes of JavaScript -, or a module that keeps state in a `const`
    (`const cache = new Map()`).

## Comments and documentation

*   **Doc comments** are `/** … */` directly above every exported function, class, interface and
    type, every method of an exported class and every property of an exported interface: what it
    does, its parameters under `@param <name> - …`, its return value under `@returns` and its
    errors under `@throws`, where it has them. The types stand in the code, not in the tags.
*   **Internal comments** are `//`.
*   **Module docs** are the doc comment at the top of every file, ending in the tag `@module`; a
    text after the tag would rename the module for TypeDoc:

    ```ts
    /**
     * Keeps the documents of the shop.
     *
     * @module
     */
    ```
*   **What the plugin of doc comments reports:** a file without its module docs
    (`jsdoc/require-file-overview`), an exported name of the kinds above without a doc comment
    (`jsdoc/require-jsdoc`), a doc comment without its text (`jsdoc/require-description`), a
    `@param` of a name the function does not have (`jsdoc/check-param-names`), and a type in a tag
    (`jsdoc/no-types`); not a name that is not exported, nor a private member.

## Code structure

### Imports

Imports stand at the top of the module, before anything else (`no-restricted-syntax`), and name
what they import: `import { Store } from "./store.ts"`, then `Store`. A module of the project is
imported by the name of its file, `./store.ts`, which the compiler turns into the name of the
JavaScript it writes (`rewriteRelativeImportExtensions`). A type is imported as one,
`import type { Document } from "./store.ts"` (`consistent-type-imports`), which
`verbatimModuleSyntax` needs to drop it from what runs. A module of functions that says where they
come from may be imported as a whole and its functions called by it, as CODING.md allows:
`import * as path from "node:path"`, then `path.join(…)`. A name is renamed on import only where two
of one name meet in one module. `require` is not used (`no-require-imports`).

### Visibility

A name is not exported by default; exported only where another module uses it. A member that only
its class uses is private by `#`, which holds at run time, not by the keyword `private`, which the
compiler alone checks (`no-restricted-syntax`).

### Small return values

A function that returns two values close to its callers returns a tuple, its parts named in its
type, `[document: Document, version: number]`, and its callers take it apart where they take it.

### States are types

States that carry nothing are a union of strings, `type State = "draft" | "published"`; `enum` is
not used, which the type checker refuses (`erasableSyntaxOnly`). States that carry something are a
type each, joined in a union told apart by a field of their own,
`type Answer = { kind: "accepted"; id: string } | { kind: "refused"; reason: string }`, and a
`switch` over it names every state. The linter reports a `switch` that misses one even where it has
a `default` case (`switch-exhaustiveness-check`), so that a state added later is not taken by it
unnoticed.

### Services are held, not fetched

*   **Constructor injection.** The constructor takes the services and keeps them in fields of its
    own, `readonly #store: Store`; parameter properties (`constructor(private store: Store)`) are
    not used, which the type checker refuses (`erasableSyntaxOnly`). None sits in a variable of its
    module (`no-restricted-syntax` for a `let`), and no module makes an instance for others to
    import.
*   **The logger is a service.** A type that logs takes the logger and keeps it, as any other
    service ([Logging](#logging)).

## Error handling

### Types of errors

*   **An interface between parts** - an `interface` or an abstract class - answers an error class
    of its own, derived from `Error` and defined beside it - `StoreError` for `Store` -, which its
    doc comments name under `@throws`. The class and its subclasses are the contract, told apart by
    `instanceof`.
*   **An error of a library** is translated where the library is called, keeping its cause:
    `throw new StoreError("…", { cause: error })`. `preserve-caught-error` reports an error of
    JavaScript's thrown in a `catch` without its cause.
*   **Only errors are thrown**, and a promise is rejected with one (`only-throw-error`,
    `prefer-promise-reject-errors`); what a `catch` takes is `unknown` until it is told apart.
*   **No error is dropped:** the linter reports an empty `catch` (`no-restricted-syntax`) and a
    promise neither awaited, returned nor handled (`no-floating-promises`, `no-misused-promises`).
*   **Ending the program** is for the entry points alone: `process.exit` is reported anywhere else
    (`no-restricted-properties`). A broken invariant throws an `Error` that nothing but the entry
    point catches.

### What users see

What users may see of an error is the message of an error class of the project, `error.message`,
decided by whoever defines the class. The entry point shows users that message of the classes it
names, and of any other error that the program failed unexpectedly; the error with the chain of its
causes goes to the log at debug.

## Asynchronous code

Every promise is awaited, returned, or handed to whoever waits for it (`no-floating-promises`), and
none is passed where a function that returns nothing is expected (`no-misused-promises`); a function
is `async` only where it awaits (`require-await`). An operation that can be cancelled takes an
`AbortSignal` in its options, `{ signal }`, and passes it on.

## Logging

*   **Setup:** TypeScript has no logging library of its own; the project names the one it logs
    through in its `AGENTS.md`. A type that logs takes a logger when it is made and keeps it; only
    the entry points make one and say where its records go. Nothing logs by `console`
    (`no-console`), but an entry point that hands it to a logger as where records go.
*   **The output of a program** - what it is run for, and the messages its users see - is written
    by the entry point alone: in Node by `process.stdout.write` and `process.stderr.write`, in a
    browser into the page. No other module names `process.stdout` or `process.stderr`
    (`no-restricted-properties`).
*   **Levels** are those CODING.md describes, by the names the logging library gives them.
*   **Content:** ids that tie records together are fields of a logger made for that context, not
    repeated in every message.

## Testing

*   **Where tests live:** in `<module>.test.ts` beside the module, run by Vitest, using what the
    module exports. What they use of Vitest is imported,
    `import { expect, test } from "vitest"`, not taken from globals.
*   **Tests stand at the top of their file**, which groups them: a `describe` would make one
    function of all of them, past the limit of its length, and is reported
    (`no-restricted-imports`).
*   **Shared fixtures** are in `<module>.testing.ts` beside the module whose things they build,
    `store.testing.ts`, which only tests and other fixtures import (`no-restricted-imports`).
*   **Naming:** a test is named after what it shows, as a sentence:
    `test("a document saved twice keeps both versions", …)`.
*   **Assertions** are `expect(…)`, with a message as its second argument where the assertion alone
    does not say what was expected: `expect(versions.length, "both versions are kept").toBe(2)`.

## HTML

*   **Pages are laid out by Prettier**, as the code is.
*   **Code and style live in files of their own.** A page loads its script,
    `<script type="module" src="…">`, and its style sheet, `<link rel="stylesheet" href="…">`; it
    holds no `<script>` or `<style>` of its own, nor attributes such as `onclick` or `style`, which
    the type checker and the linter do not see. No tool checks it; the reviewer does.
*   **Comments** are `<!-- … -->`, wrapped at 100 characters by the author: `scripts/wrapping.sh`
    does not know them.

## CSS

*   **Style sheets are laid out by Prettier**, as the code is. No linter checks them.
*   **Comments** are `/* … */`, wrapped as CODING.md says, which `scripts/wrapping.sh` checks.
