# Issues — Index

Every issue, one line each, under its area and by number. Generated from the field lines of the
issue files by `issues/generate.sh` - never edit it by hand: change the issue file, and the
pre-commit hook (`.githooks/pre-commit`) or a run of the script brings this file up to date. How
issues are kept is described in [README.md](README.md); those open or in progress are listed in
[OPEN.md](OPEN.md).

## Features

| No. | Status | Issue |
|---|---|---|
| [04](04-go-language-module.md) | done | A project in Go has no language module: the rules of CODING.md have no form in Go, and no part of the hook runs its formatter and linter. |
| [05](05-shell-language-module.md) | done | The rules of shell scripts are kept as rules of this project alone in its AGENTS.md, with ShellCheck run by its own 50-checks, so no other project's scripts get them, and this repository does not use a module of its own for its own code. |
| [08](08-typescript-language-module.md) | done | A project in TypeScript has no language module: the rules of CODING.md have no form in TypeScript, and no part of the hook lays out its code, its HTML and its CSS or runs its linter and type checker. |
| [09](09-php-language-module.md) | done | A project in PHP has no language module: the rules of CODING.md have no form in PHP, and no part of the hook runs its code style checker and its static analysis. |
| [14](14-twig-module.md) | done | The templates of Twig in a PHP project have no rules and no check: neither their layout nor their length of line is checked, the module `php` names no template, and a line of 130 characters passes every part of the hook. |
| [15](15-modules-that-need-another.md) | open | bin/agent-workflows knows no module that needs another: the module `twig` of issue 14 needs `php`, whose document its own links and whose rules its rule keeps, yet `agent-workflows install twig` alone succeeds and leaves the link broken. |
| [16](16-adding-a-module-to-a-project.md) | done | A project that has its managed files cannot choose another module: `agent-workflows install twig` refuses since `.agent-workflows` exists, `update` takes no modules, the skill `setup` sends a project that is set up to `update`, and no document says how a module is added. |
| [17](17-pattern-of-a-whole-value.md) | done | A regular expression that is to check a whole value - a slug, a name, a number written as text - passes a value with a line break at its end where `$` also matches before it, as in PHP and Python, and no document names the rule and no tool checks it. |

## Code structure

| No. | Status | Issue |
|---|---|---|
| [03](03-awk-functions-without-comments.md) | done | Six functions in the awk programs of the managed scripts have no comment that says what they do, while every function of the shell around them has one. |

## Testing

| No. | Status | Issue |
|---|---|---|
| [07](07-tests-count-by-seq.md) | done | tests/agent-workflows.sh makes its repeated lines with `$(seq …)`, which is no POSIX tool, and splits its output into words without `set -f`, against the rules "Portability" and "Paths" of shell.md. |
| [10](10-tests-grep-alternation.md) | done | tests/agent-workflows.sh writes alternatives in a basic regular expression of grep with a bar after a backslash, which POSIX leaves undefined, so on a grep that does not take it for an alternative the checks that clean code stays clean pass whatever is found. |
| [18](18-npm-crashes-on-an-older-vitest.md) | done | npm before 11.6, which Node 22 brings, crashes without a lockfile on any Vitest that is not its newest release, so the test `the_settings_of_typescript_hold_in_a_project`, which installs Vitest 5.1.1 that way, fails since Vitest 5.1.2 was published, and fails with an empty message. |
| [21](21-twig-pin-blocked-by-advisories.md) | done | The tests pin `twig/twig` 3.31.1, which four security advisories published on 2026-12-21 affect, and Composer refuses to install a version an advisory affects, so the test `the_settings_of_twig_hold_in_a_project` fails since that day. |

## Tooling and process

| No. | Status | Issue |
|---|---|---|
| [01](01-initial-project-setup.md) | rejected | The repository is still the generic project template: its documents, checks and issue areas say nothing yet about this project, its language or its tools. |
| [02](02-agent-workflows-plugin.md) | done | The rules of how we work together exist only as a template that is copied once into a new project, so they cannot be kept in step across projects, and the file-based issues come with every project whether it wants them or not. |
| [06](06-wrapping-of-shell-scripts-by-path.md) | done | scripts/wrapping.sh passes over the comments of a shell script without an extension outside bin/ and .githooks/, and of one named such as `x.bash`, which scripts/check-shell.sh checks as shell scripts by their first line. |
| [11](11-install-brings-ignored-files.md) | done | bin/agent-workflows takes every file of a module's directory as a managed file, also those git ignores, so an install from a clone with a cache in managed/ writes it into the project and records it, and every other clone of the project then refuses every commit. |
| [12](12-wrapping-of-html-and-xml-comments.md) | open | scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check. |
| [13](13-record-kept-in-step-with-gaps.md) | open | bin/agent-workflows keeps the record of a project's managed files in step with the files with three gaps, each in a rare case: a write that fails part way leaves new files beside the old record, the record is read by two parsers that differ, and a recorded path is given to grep where a leading dash would make it an option. |
| [19](19-wrapping-of-vendored-files.md) | done | scripts/wrapping.sh checks every file with an extension it knows, also one a project marks `linguist-vendored` in its .gitattributes, so a library kept in the repository as it was published fails the check and the pre-commit hook refuses its commit. |
| [20](20-rulebook-shorter-and-sharper.md) | open | The rules an agent reads before its work (WORKFLOW.md, CODING.md and the document of a language module, about 14,700 tokens for Rust) say at length what can be said shorter, keep to no budget, and lack rules of design, of comments and of Rust, and the scripts that check them, that a neighbouring Rust project added to its own rulebook. |
| [22](22-type-size-misses-a-plain-cfg-test.md) | done | The `scripts/type-size.sh` of the module `rust` does not take `#[cfg(test)]` for a guard, so an `impl` at the top of a file that is guarded so is counted with the code, and a type lists the methods of its tests too. |
