# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Tooling and process

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [01](01-initial-project-setup.md) | open | high | feature | The repository is still the generic project template: its documents, checks and issue areas say nothing yet about this project, its language or its tools. |
| [02](02-agent-workflows-plugin.md) | open | high | feature | The rules of how we work together exist only as a template that is copied once into a new project, so they cannot be kept in step across projects, and the file-based issues come with every project whether it wants them or not. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [03](03-awk-functions-without-comments.md) | open | low | refactoring | Six functions in the awk programs of the managed scripts have no comment that says what they do, while every function of the shell around them has one. |
