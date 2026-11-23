# 08 — A language module for TypeScript, with its HTML and CSS

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** A project in TypeScript has no language module: the rules of CODING.md have no form in TypeScript, and no part of the hook lays out its code, its HTML and its CSS or runs its linter and type checker.

## The problem

agent-workflows has language modules for Python, Rust, Go and POSIX shell (issues 02, 04 and 05). A
project in TypeScript - a web front end with its HTML and CSS, or a program run by Node - has none:
its `AGENTS.md` would have to write the rules of TypeScript itself, as every other such project
would again, and the template of `AGENTS.md` even names TypeScript as the example of a language
without a module, whose formatter and linter a project runs by its own `50-checks`.

## Why it matters

The rules that are the same for every project in one language belong in one place, kept in step
from here, for the reason issue 02 gives for every shared rule: a rule improved in one project
reaches the others only through agent-workflows.

## Considerations

**One module or several.** HTML and CSS are written beside TypeScript in the same projects, but
have no rules of their own on errors, logging, services or tests: what holds for them is their
layout, and where the code that uses them lives. One module `typescript`, whose document has
sections on HTML and CSS, keeps a module a language with its rules; modules of their own for HTML
and CSS would hold little beyond the settings of a formatter.

**The tools.** Two ways were weighed:

*   ESLint with typescript-eslint, which reads the types and so checks rules no other linter does
    (a `switch` that misses a state, a promise not awaited), Prettier, which lays out TypeScript,
    CSS and HTML alike, and `tsc --noEmit` for the types. ESLint has lints for most rules of
    `CODING.md` - the length and the branches of a function, printing to the console, a silencing
    without its reason or no longer needed.
*   Biome, one binary that lays out and lints TypeScript and CSS, with `tsc` for the types: fewer
    tools, but no lints that read the types, and fewer of the rules.

**Whose configuration.** By the principle of issue 02, a configuration is managed only where the
project's own can extend it. Whether `tsconfig.json` (`extends`), the flat configuration of ESLint
(a module the project's imports) and that of Prettier can each extend a managed file is to be tried
with the tools.

**Where it runs.** In a browser and in Node, which differ in where the output of a program goes and
how it ends; the rules of logging and of the output of a program are to hold for both.

**`scripts/wrapping.sh`** already knows the comments of `.ts`, `.tsx`, `.js` and `.css`; HTML has
comments of its own, `<!-- -->`, which it does not know.

Still open: the test runner, the package manager, and whether CSS gets a linter beside its
formatter.

## Done when

The module `typescript` is in `managed/typescript/`: its document
`dev/agent-workflows/typescript.md`, which follows the sections of `CODING.md` as the other
documents of language modules do, with sections on HTML and CSS, the managed configuration where
the project's own can extend it, and the part of the hook `.githooks/pre-commit.d/40-typescript`.
`bin/agent-workflows` installs it, the skill `setup` offers it, `README.md` and
`dev/ARCHITECTURE.md` name it, and the tests try its hook and its settings with the tools in a
project of their own.

## History

**2026-11-23.** Opened at the maintainer's request, beside the module of PHP (issue 09). The
maintainer decided: there is no project in TypeScript to start from, and none of a framework; one
module `typescript`, with HTML and CSS in its document; ESLint with typescript-eslint, Prettier and
`tsc`, Vitest for the tests and npm for the packages, as recommended; no linter of CSS for now; the
rules hold in a browser and in Node.

**2026-11-23.** Built on the branch `issue-08-typescript-language-module`, tried with Node 22.23,
TypeScript 6.0.3, ESLint 10.15, typescript-eslint 8.73, Prettier 3.10 and Vitest 5.1. Trying the
tools decided what the considerations left open, and added to them:

*   **TypeScript 6.0, not 7.** typescript-eslint supports TypeScript below 6.1 alone, and its lints
    that read the types are the reason for ESLint.
*   **The compiler and ESLint are configured by managed files the project extends**:
    `tsconfig.json` by `extends`, `eslint.js` by an import in `eslint.config.js`. `eslint.js` is not
    named as the file ESLint looks for, from the directory of each file upwards, so that it is not
    taken for the configuration of the files beside it; ESLint ignores `dev/agent-workflows/`.
*   **The settings of Prettier are no configuration of the project**, but a managed
    `prettier.config.js` at its top, as the options of shfmt are given by `scripts/check-shell.sh`.
    A setting a project added would lay out the managed files of the module otherwise than they
    are, and the check would refuse every commit for files the project cannot change. Prettier is
    given every setting an `.editorconfig` could change: it takes from one what its configuration
    leaves open, and an `.editorconfig` with tabs changed the layout of every file.
*   **A module is imported by the name of its file**, `./store.ts`, which
    `rewriteRelativeImportExtensions` allows whether the compiler writes JavaScript or not, and
    turns into `./store.js` where it does.
*   **Imports stand at the top** by a selector of `no-restricted-syntax`: the language allows an
    import after other statements of a module.
*   **Module docs end in `@module`**, required by `jsdoc/require-file-overview` and given a text by
    `jsdoc/require-description`; TypeDoc takes a text after the tag for the name of the module.
*   **`erasableSyntaxOnly`** refuses `enum` and parameter properties, so that states are unions of
    strings and services are fields, and the code runs where the types are only stripped.
*   **Tests stand at the top of their file**, since a `describe` is one function of all of them,
    past `max-lines-per-function`; the shared fixtures are `<module>.testing.ts`, which only tests
    import.
*   **The logging library is the project's**, named in its `AGENTS.md`: TypeScript has none of its
    own, and a browser and Node differ in where records go.
*   `preserve-caught-error` knows only the error classes of JavaScript, so an error class of the
    project thrown in a `catch` without its cause goes unreported; `typescript.md` names it.

**2026-11-23.** Done. The module `typescript` is in `managed/typescript/` with its document, the
configurations of the compiler, of ESLint and of Prettier and its part of the hook, and the tests
try every rule `eslint.js` turns on beyond the shared sets, the layout and the types with the tools
in a project of their own, and that the code within the rules passes all of them. The tests take
the blocks of code of a document by one function, `block_of`, where the modules of Rust and Go had
one each. The template of `AGENTS.md` and of
`50-checks` name Java as the example of a language without a module, where they named TypeScript.
