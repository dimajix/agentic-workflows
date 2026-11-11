# 07 — The tests count by `seq`, which POSIX does not have, and split its output unguarded

**Status:** done
**Type:** refactoring
**Priority:** low
**Area:** Testing
**Summary:** tests/agent-workflows.sh makes its repeated lines with `$(seq …)`, which is no POSIX tool, and splits its output into words without `set -f`, against the rules "Portability" and "Paths" of shell.md.

## The problem

`tests/agent-workflows.sh` makes the lines a test repeats - the statements and branches of Go
functions over the limits of their linters, the words of a line too long - by counting with
`$(seq …)`, in seven places: lines 575, 576, 578, 581 and 665, in the tests of the module `go`, and
lines 852 and 912, in the tests of the wrapping check (as of the merge of issue 06). That breaks two
rules of `shell.md`:

*   **"Portability"**: scripts run with any POSIX `sh` and `awk`. `seq` is no POSIX tool; GNU, the
    BSDs, macOS and busybox have it, but it is not required of a system.
*   **"Paths"**: a script that splits a variable into words on purpose sets `-f` beside `-eu`. The
    output of `$(seq …)` is split unquoted, and the script sets `set -eu` alone. No number is taken
    for a pattern, so nothing goes wrong today; the rule is broken even so.

Found in the review of issue 06, whose new test makes its line by `awk` instead.

## Options

*   **By `awk`.** Each place prints its lines from a loop of `awk`, as the test of issue 06 does -
    `awk 'BEGIN { for (i = 1; i <= 20; i++) printf "\t_ = []int{\n\t\t%d,\n\t}\n", i }'` -, so
    that nothing is split and no tool beyond POSIX is called.
*   **By a loop of the shell.** `i=1; while [ "$i" -le 20 ]; do …; i=$((i + 1)); done` in each
    place: POSIX, but three lines where there is one now, seven times.
*   **`set -f` and `seq`.** The file sets `-f` beside `-eu`, which keeps the rule "Paths", but not
    "Portability".

Recommended: by `awk` - one line each, as now, and the same way the newest test does it.

## Done when

`tests/agent-workflows.sh` calls no `seq` and splits no output of a command into words, and every
test passes as before.

## History

**2026-11-11.** Opened at the maintainer's request, from a finding of the review of issue 06.

**2026-11-11.** By `awk`, as the maintainer decided: the seven places print their lines from a loop
of `awk`, counting from 1 as `seq` did, and the test of issue 06 counts the same way; each prints
what it printed before, byte for byte. `tests/agent-workflows.sh` calls no `seq` any more, and
splits no output of a command into words. The comment on the Go function `Sized` counted 85 lines
and 45 statements, where 84 and 44 are generated; it says so now.

**2026-11-11.** Done. The tests call no tool beyond POSIX to make their lines, and split nothing
into words.
