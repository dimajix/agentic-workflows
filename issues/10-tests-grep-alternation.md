# 10 — The tests tell alternatives apart by `\|`, which POSIX does not define

**Status:** done
**Type:** bug
**Priority:** medium
**Area:** Testing
**Summary:** tests/agent-workflows.sh writes alternatives in a basic regular expression of grep with a bar after a backslash, which POSIX leaves undefined, so on a grep that does not take it for an alternative the checks that clean code stays clean pass whatever is found.

## The problem

Eight checks of `tests/agent-workflows.sh` give grep a basic regular expression with `\|` between
alternatives: lines 430 and 436 in the settings of Rust, 736 in those of Go, 1255, 1257 and 1265 in
those of TypeScript, and 1788 and 1803 in those of PHP. GNU grep takes `\|` for an alternative;
POSIX leaves it undefined in a basic regular expression, and `shell.md` asks scripts to run with any
POSIX `sh` and its tools, with no options of GNU tools alone ("Portability").

Seven of the eight are negative, `! grep -q "^src/\(store\|main\)" …`: they show that the code
within the rules is not reported. On a grep that reads `\|` otherwise, the pattern finds nothing,
and the check passes whatever the tools reported.

## Why it matters

A check that cannot fail is worse than none: it reads as if something were checked. The negative
checks are the ones that hold that a setting does not report what it should leave alone - that the
exception of an entry point holds, that the managed configuration is not reported.

## Considerations

*   **`grep -E` with `|`.** An extended regular expression defines `|` and `( )`; the eight
    patterns are rewritten in it, and the groups lose their backslashes. It is the smallest change,
    and the one `shell.md` already allows.
*   **One grep per alternative.** Portable as well, but turns one line into several, and a negative
    check into a loop.
*   **A check of the rule.** `scripts/check-shell.sh` runs ShellCheck, which does not report `\|`
    inside a pattern. A rule missed twice gets a tool (WORKFLOW.md, "Corrections become rules"); for
    once, `shell.md` may name it.

Recommendation: `grep -E` throughout the tests, and a line in `shell.md` under "Portability" that
alternatives are written in an extended regular expression.

## Done when

No grep of `tests/agent-workflows.sh` is given `\|`; its alternatives are written with `grep -E`,
and the tests pass.

## History

**2026-11-23.** Opened at the maintainer's request, from the review of the module of PHP (issue 09),
which found the pattern in the tests of the modules of Rust, Go, TypeScript and PHP.

**2026-11-23.** Done, as recommended, on the branch `issue-10-tests-grep-alternation`. The eight
patterns, at other lines by now, are written with `grep -E`, their groups without backslashes and
the parentheses of the findings of golangci-lint escaped; each new pattern was tried on lines it is
to match and lines it is not. `shell.md` says under "Portability" that alternatives, and
repetitions by `+` and `?`, are written in an extended regular expression, and why, and names the
patterns of the tools a script calls among what ShellCheck does not see. No other script of
agent-workflows gives grep or sed `\|`, `\+` or `\?`; those in the programs of awk escape a
character of an extended expression already.
