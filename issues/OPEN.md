# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Features

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [05](05-shell-language-module.md) | in progress | medium | feature | The rules of shell scripts are kept as rules of this project alone in its AGENTS.md, with ShellCheck run by its own 50-checks, so no other project's scripts get them, and this repository does not use a module of its own for its own code. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [03](03-awk-functions-without-comments.md) | open | low | refactoring | Six functions in the awk programs of the managed scripts have no comment that says what they do, while every function of the shell around them has one. |
