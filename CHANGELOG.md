# Changelog

What changed in agent-workflows, by the day it reached `main`, newest first. There are no versions:
every commit on `main` is one. Changes to the tests alone and the opening of issues are not listed.

## 2026-12-22

*   WORKFLOW.md: *No repeated logic* moves logic that must agree everywhere into one place by its
    third use at the latest, and other code of the same shape only where the call reads better than
    the copy; a short block plain at a glance stays, aligned with its copies.
*   WORKFLOW.md: long runs, such as the test suite or a commit through the hook, go to the
    background, and the working tree stays untouched until they end.

## 2026-12-21

*   `scripts/type-size.sh` of the module `rust` leaves out an `impl` guarded by a plain
    `#[cfg(test)]` ([issue 22](issues/22-type-size-misses-a-plain-cfg-test.md)).
*   `scripts/type-size.sh` of the module `rust` counts no method of an item guarded for tests, and
    every method after it, also after an item that ends in no `}` or an attribute broken over lines
    ([issue 22](issues/22-type-size-misses-a-plain-cfg-test.md)).
*   twig.md: the settings are tried with Twig 3.32.1, since security advisories affect every Twig
    before it ([issue 21](issues/21-twig-pin-blocked-by-advisories.md)).
*   WORKFLOW.md: a section *The rulebook*, which takes up *Corrections become rules*: a new rule
    replaces, sharpens or merges an existing one, and rules are terse. WORKFLOW.md itself is
    shortened by these rules ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   CODING.md: comments and documents are written in plain sentences, without asides between
    dashes ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   CODING.md is shortened by the rules of the rulebook. How `scripts/wrapping.sh` reads comments
    and lists is said in the heads of the scripts alone, how a part of the hook passes paths in the
    head of `.githooks/pre-commit` ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   The documents of the modules and the reviewer are rewritten in plain sentences, with no rule
    changed ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/rules-size.sh` shows the size of a project's rulebook, and how much a change grows it;
    the reviewer runs it ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   The module `rust` brings `scripts/rust-text.awk`, which reads Rust source for its checks
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/check-shell.sh` follows what a script sources, named by `# shellcheck source=…`;
    shell.md says how such a script is written ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/comments.sh` and `scripts/comments.awk` of core read the comments of source files for
    `scripts/wrapping.sh` ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/wrapping.sh` checks the comments of awk programs, `*.awk`
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   WORKFLOW.md: the principles *Concepts need a reason*, *Names follow concepts*, *Methods are
    generic, callers specialise*, *Reachability is decided* and *A large type orchestrates its
    parts*. A test is no user; a case that does harm is answered by a sharper rule; *Restructure,
    then extend, or rebuild* merges two principles
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   CODING.md: comments say what holds, without issue numbers or history; doc comments say only
    what the signature does not, for which ruff's `D417` is off and `jsdoc/check-param-names`
    allows a parameter left out; a `match` is no multiplexer; a test is named in about ten words
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   rust.md no longer says that `scripts/import-blocks.sh` checks imports in a function, which
    CODING.md does not allow ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   rust.md: a member is `pub` or private, an `impl` stays in its module, what only tests use stands
    in an `impl` of its own, a dependency only a feature uses is optional, and a line of code is
    longer than 100 characters only by a literal that fits in no way. `unreachable_pub` is off,
    since it reports the `pub` method of a type that is not `pub`: a project takes it out of its
    `Cargo.toml` ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/code-width.sh` and `scripts/member-visibility.sh` of the module `rust` check the width
    of code rustfmt leaves and the reach of members in the hook. A project adds their rows to the
    table of checks of its `AGENTS.md` ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/type-size.sh` of the module `rust` lists the types of more than about 25 methods, and
    the reviewer runs it ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/tuple-bindings.sh`, `scripts/import-blocks.sh` and `scripts/code-width.sh` choose their
    files by `scripts/rust-files.sh`, and shell.md says what a sourced script may set
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   The module `issues` brings `scripts/issue-references.sh` and its part of the hook,
    `30-issue-references`, which refuse a comment that names an issue
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   `scripts/wrapping.sh` checks what is changed also where git is set to show diffs by a program
    of its own (`diff.external`).
*   WORKFLOW.md: shortening a document never drops or softens a rule
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).
*   Every project has a `dev/PATTERNS.md` of its own: the patterns its design follows, one rule each,
    with what it rules out. WORKFLOW.md has a plan name the entry each new piece follows: a piece
    no entry covers goes before the maintainer, and a pattern decided becomes its entry. The
    reviewer checks it. The setup skill writes it from a template, in the form of an example, and
    the section "Principles" of the template of `dev/ARCHITECTURE.md` goes into it. A project set
    up already writes it with the setup skill
    ([issue 20](issues/20-rulebook-shorter-and-sharper.md)).

## 2026-12-20

*   WORKFLOW.md: every commit that belongs to an issue begins its subject with the issue's number,
    `Issue 19: …`.

## 2026-12-17

*   WORKFLOW.md: a new design principle, *Few simple rules, not special cases*.

## 2026-12-14

*   `scripts/wrapping.sh` passes over a file that `.gitattributes` marks by `linguist-vendored`, a
    file of others ([issue 19](issues/19-wrapping-of-vendored-files.md)).

## 2026-12-11

*   WORKFLOW.md: larger work is considered for a fork of the agent's conversation, one step at a
    time, to keep the agent's own context window small.

## 2026-12-07

*   WORKFLOW.md: what is found around a change is fixed in the work - small fixes in the change,
    refactorings and faults in commits of their own -, not only reported.

## 2026-12-04

*   WORKFLOW.md: a new design principle, *Rebuild what no longer carries*.
*   The plugin is installed from its public repository on GitHub.

## 2026-11-28

*   CODING.md and the modules: a pattern of a whole value is anchored at its very end; the module
    `php` checks it with a rule of PHPStan ([issue 17](issues/17-pattern-of-a-whole-value.md)).

## 2026-11-25

*   `agent-workflows add` and `remove`, and the skill `setup`, add a module to a project set up or
    remove one ([issue 16](issues/16-adding-a-module-to-a-project.md)).

## 2026-11-24

*   The module `twig`, beside `php` ([issue 14](issues/14-twig-module.md)).

## 2026-11-23

*   The module `typescript` ([issue 08](issues/08-typescript-language-module.md)).
*   The module `php` ([issue 09](issues/09-php-language-module.md)).
*   An install from a clone of agent-workflows no longer brings files git ignores
    ([issue 11](issues/11-install-brings-ignored-files.md)).
*   shell.md: alternatives in grep are written as extended expressions
    ([issue 10](issues/10-tests-grep-alternation.md)).

## 2026-11-19

*   WORKFLOW.md: lessons from a project's AGENTS.md become rules for every project.

## 2026-11-11

*   The plugin agent-workflows: managed files, the program `agent-workflows`, the skill `setup`,
    and the modules `python` and `rust` ([issue 02](issues/02-agent-workflows-plugin.md)).
*   The module `go` ([issue 04](issues/04-go-language-module.md)).
*   The module `shell` ([issue 05](issues/05-shell-language-module.md)).
*   shell.md: every awk function has its comment
    ([issue 03](issues/03-awk-functions-without-comments.md)).
*   `scripts/wrapping.sh` takes a script by its first line
    ([issue 06](issues/06-wrapping-of-shell-scripts-by-path.md)).

## 2026-11-10

*   The rules for git, editing, design checks and reporting.

## 2026-10-29

*   The project template: the rules, the documents, the issues and their checks.
