# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [07](07-tests-count-by-seq.md) | in progress | low | refactoring | tests/agent-workflows.sh makes its repeated lines with `$(seq …)`, which is no POSIX tool, and splits its output into words without `set -f`, against the rules "Portability" and "Paths" of shell.md. |
