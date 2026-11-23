# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Bugs

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [11](11-install-brings-ignored-files.md) | open | high | bug | bin/agent-workflows takes every file of a module's directory as a managed file, also those git ignores, so an install from a clone with a cache in managed/ writes it into the project and records it, and every other clone of the project then refuses every commit. |
| [10](10-tests-grep-alternation.md) | open | medium | bug | tests/agent-workflows.sh writes alternatives in a basic regular expression of grep with a bar after a backslash, which POSIX leaves undefined, so on a grep that does not take it for an alternative the checks that clean code stays clean pass whatever is found. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [12](12-wrapping-of-html-and-xml-comments.md) | open | low | feature | scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check. |
