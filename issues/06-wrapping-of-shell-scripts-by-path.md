# 06 — The wrapping check chooses shell scripts by their path, not by their first line

**Status:** done
**Type:** bug
**Priority:** low
**Area:** Tooling and process
**Summary:** scripts/wrapping.sh passes over the comments of a shell script without an extension outside bin/ and .githooks/, and of one named such as `x.bash`, which scripts/check-shell.sh checks as shell scripts by their first line.

## The problem

`scripts/check-shell.sh` takes a file for a shell script by its first line, `#!/bin/sh`, as
`shell.md` defines one. `scripts/wrapping.sh` chooses the files whose comments it checks by their
paths: an extension of its lists (`sh` among them, `bash` not), a hook in `.githooks/`, a program
without an extension in `bin/`. So the two checks of one script disagree on what a shell script is,
and `shell.md` has to name the paths `wrapping.sh` knows ("Comments and documentation").

Tried with a comment line of 127 characters in three files whose first line is `#!/bin/sh`: in
`y.sh` it is found; in `run`, outside `bin/`, and in `x.bash` it is not, and the check passes. No
script of this repository falls in the gap today; a project's `tools/release` or `scripts/x.bash`
would.

Found in the work on [05](05-shell-language-module.md), which defined a shell script by its first
line.

## Options

*   **By the first line.** A file of no style known by its extension whose first line begins with
    `#!` has the comments of `#`, which the shells, Python, Perl and Ruby share. The rules for
    `.githooks/` and `bin/` go, since their scripts begin with `#!` too, and `shell.md` says only
    that `wrapping.sh` checks the comments of a shell script. It reads the first line of a file
    whose path alone does not decide, in the choice of the files and in the awk program; a script
    with `#!` of a language of other comments, such as Node, keeps its comments unchecked, as one
    outside `bin/` has them unchecked today.
*   **More paths.** `bash` joins the extensions of `#`. A script without an extension outside
    `bin/` and `.githooks/` stays unchecked, and `shell.md` keeps naming the paths.
*   **Nothing.** The gap stays, named in `shell.md` as it is.

Recommended: by the first line - one rule replaces two paths, and both checks then take a shell
script for what `shell.md` says it is.

## Done when

`scripts/wrapping.sh` checks the comments of every file `scripts/check-shell.sh` takes for a shell
script, a test shows it for a script without an extension outside `bin/` and for one named
`x.bash`, and `shell.md` names no paths for it.

## History

**2026-11-11.** Opened at the maintainer's request, from a finding of the work on issue 05.

**2026-11-11.** By the first line, as the maintainer decided: `scripts/wrapping.sh` takes a file
that neither its path nor its extension decides for a script if its first line begins with `#!`,
and checks its comments as those of `#`; the paths of `.githooks/` and `bin/` are gone from it, and
from `CODING.md` and `shell.md`. Since the first line is read now, the check without files
decides once for all changed lines of a file. A test tries a script outside `bin/`, tracked, by the
line it changes, one named `x.bash`, one in `bin/` and a hook, a script given from its directory,
and a file without `#!`, which is passed over.

**2026-11-11.** Done. `scripts/wrapping.sh` and `scripts/check-shell.sh` take the same files for
shell scripts, and no document names paths for the scripts whose comments are checked.
