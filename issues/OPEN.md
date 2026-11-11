# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Bugs

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [06](06-wrapping-of-shell-scripts-by-path.md) | in progress | low | bug | scripts/wrapping.sh passes over the comments of a shell script without an extension outside bin/ and .githooks/, and of one named such as `x.bash`, which scripts/check-shell.sh checks as shell scripts by their first line. |
