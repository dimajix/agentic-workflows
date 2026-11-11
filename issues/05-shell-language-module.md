# 05 — A language module for POSIX shell

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** The rules of shell scripts are kept as rules of this project alone in its AGENTS.md, with ShellCheck run by its own 50-checks, so no other project's scripts get them, and this repository does not use a module of its own for its own code.

## The problem

The code of this repository is POSIX shell with `awk`, and has no language module: the rules of
`CODING.md` take their form for it in "Rules of this project" of `AGENTS.md` - portable to any POSIX
`sh` and `awk`, `set -eu`, a comment at the top of every script and on every function, findings on
standard error, paths passed whole, ShellCheck silenced only on a command and with its reason -,
and `scripts/shellcheck.sh` is run by the project's own part of the hook, `50-checks`.

Two things follow:

*   **Other projects do without them.** Almost every project has scripts beside its main
    language - to build, to release, to check. Their rules would be written again in every
    `AGENTS.md`, and their linter run by every `50-checks` again.
*   **This repository is the exception to its own pattern.** Rules that hold for every project in
    one language belong in a language module (issue 02); here they stand in the `AGENTS.md` of one
    project, while the modules of Python, Rust and Go (issue 04) are kept in `managed/`.

## Why it matters

A rule improved for the scripts of one project reaches the others only through agent-workflows, for
the reason issue 02 gives for every shared rule. And the rules of this repository's own code are
the ones it tries most often: as a module, they would be tried on every change of agent-workflows
itself.

## Considerations

**What the module holds.** Most of it exists: the rules of "Rules of this project" that are about
shell, as its document `dev/agent-workflows/shell.md`, following the sections of `CODING.md` as the
other documents of language modules do; `scripts/shellcheck.sh`, as a managed file; and the call of
it, moved from `50-checks` into a managed part of the hook, `40-shell`. `scripts/wrapping.sh`
already checks comments that begin with `#`. A project combines it with another language module, as
`bin/agent-workflows install rust shell` already can.

**What stays in this repository's `AGENTS.md`.** The rules that are not about shell: that a managed
file is changed in `managed/`, that what a project keeps is named in the document of its module, and
that the tests try what a project gets. This repository then installs the module as it uses `core`:
by links to its sources.

**POSIX `sh` alone, or Bash as well.** `scripts/shellcheck.sh` checks only the files whose first
line is `#!/bin/sh`. Bash would need rules of its own beside those of POSIX - which of its features
are used, and which not -, and its scripts are not portable, which is the core of the rules today.
Recommendation: POSIX `sh` alone; a project with Bash scripts names their rules in its `AGENTS.md`.

**A formatter.** `AGENTS.md` says today that there is no formatter for POSIX shell in use. `shfmt`
is one, and lays out POSIX `sh` with `-ln posix`; `CODING.md` asks code to be laid out by the
formatter. Tried with `shfmt -ln posix -i 4 -d` on the 17 scripts of this repository, it would
change six of them, and two of its changes conflict with the rules as they are:

*   It joins `then` to a condition that was broken before it, making a line of 102 characters in
    `40-python`: shfmt has no width of lines, so the width of 100 characters would stay the
    author's.
*   It sets the patterns of a `case` at the indentation of `case` itself, where the scripts indent
    them by one level; `-ci` keeps them indented, and with it four scripts would still change.

Recommendation: try `shfmt` with the options that keep the rules (`-ci`, and how it breaks long
lines) before deciding on it; without it, the layout stays the author's, and the module says so.

**Issue 03.** The rule that every function has a comment is narrowed today to the functions of the
shell; issue 03 widens it to those of `awk`. It moves into `shell.md` with the module, so that issue
03 changes it there.

## Done when

The module `shell` is in `managed/shell/`: its document `dev/agent-workflows/shell.md`,
`scripts/shellcheck.sh`, and the part of the hook `.githooks/pre-commit.d/40-shell`. This repository
uses it by links, and its `AGENTS.md` keeps only the rules of this project alone; its `50-checks`
no longer runs ShellCheck. `bin/agent-workflows` installs it, the skill `setup` offers it,
`README.md` and `dev/ARCHITECTURE.md` name it, and the tests try its part of the hook and ShellCheck
in a project of their own.

## History

**2026-11-11.** Opened at the maintainer's request, after the module of Go (issue 04), with the
recommendations above: POSIX `sh` alone, and `shfmt` tried before it is decided on.

**2026-11-11.** Step 1, without a formatter: the module `shell` holds `shell.md`, with the rules of
"Rules of this project" that are about shell, `scripts/shellcheck.sh` and the part of the hook
`40-shell`, which took the place of this repository's `50-checks`, whose one check it was; this
repository links them, and its `AGENTS.md` keeps the one silencing of ShellCheck for a whole file
and the rules of this project alone. Three rules are new in `shell.md`: `-f` for every script that
splits a variable into words on purpose, where `set -euf` was a rule of `bin/agent-workflows`
alone; a `.shellcheckrc` turns checks on and never off, as a project adds to the configuration of
the other modules and never removes; and a function called as a condition runs without `set -e`,
which the tests' `run` already works around. The skill `setup` and its templates now take a
language module for each language of a project, `shell` beside another.

ShellCheck fails with an error of encoding, instead of naming its finding, on a path beyond ASCII
where no locale of UTF-8 is installed; the check fails even so, and the tests name paths with a
space but within ASCII.

**2026-11-11.** Step 2, the formatter, as the maintainer decided: `scripts/shellcheck.sh` became
`scripts/check-shell.sh`, which runs ShellCheck and shfmt on the same shell scripts, so that the
choice of the files is made once. shfmt runs with `-i 4 -ci -bn`, which keep the layout the
scripts had - four spaces, the patterns of a `case` indented, `&&`, `||` and `|` at the start of a
line -; `-ln posix` was left out, since shfmt takes `#!/bin/sh` for POSIX by itself. Three places
changed: shfmt puts each command of a `case` pattern on a line of its own in `wrapping.sh`, and the
two lines where it would have joined `then` or `do` to a long condition, past 100 characters, are
broken by `\` instead, which shfmt keeps. Tried with shfmt 3.7.

**2026-11-11.** After the review of step 2, as the maintainer decided. The entry above counts three
places; four changed, since shfmt joined the `do` of a second loop of the tests to its last line,
which fit. `-ln posix` is given to shfmt again: shfmt takes the language from a name such as
`x.bash` before the first line, while `scripts/check-shell.sh` chooses the scripts by the first
line alone. ShellCheck reports with `-f gcc`, `file:line:column: level: what`, as `shell.md` asks
of a check; shfmt's diff is named there as the one exception, since its only other form, `-l`,
names no line. The options of shfmt are named once in `shell.md`, and `dev/ARCHITECTURE.md` names
them as a setting no project changes, rather than a configuration.

**2026-11-11.** Done. The module `shell` is in `managed/shell/` with its document, the script
`scripts/check-shell.sh`, which runs ShellCheck and shfmt, and its part of the hook; this
repository uses it for its own scripts, and the tests try the script, the layout and the hook.
