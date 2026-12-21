# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Bugs

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [18](18-npm-crashes-on-an-older-vitest.md) | open | high | bug | npm before 11.6, which Node 22 brings, crashes without a lockfile on any Vitest that is not its newest release, so the test `the_settings_of_typescript_hold_in_a_project`, which installs Vitest 5.1.1 that way, fails since Vitest 5.1.2 was published, and fails with an empty message. |
| [21](21-twig-pin-blocked-by-advisories.md) | open | high | bug | The tests pin `twig/twig` 3.31.1, which four security advisories published on 2026-12-21 affect, and Composer refuses to install a version an advisory affects, so the test `the_settings_of_twig_hold_in_a_project` fails since that day. |
| [13](13-record-kept-in-step-with-gaps.md) | open | low | bug | bin/agent-workflows keeps the record of a project's managed files in step with the files with three gaps, each in a rare case: a write that fails part way leaves new files beside the old record, the record is read by two parsers that differ, and a recorded path is given to grep where a leading dash would make it an option. |

## Features

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [15](15-modules-that-need-another.md) | open | medium | feature | bin/agent-workflows knows no module that needs another: the module `twig` of issue 14 needs `php`, whose document its own links and whose rules its rule keeps, yet `agent-workflows install twig` alone succeeds and leaves the link broken. |

## Tooling and process

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [20](20-rulebook-shorter-and-sharper.md) | open | medium | feature | The rules an agent reads before its work (WORKFLOW.md, CODING.md and the document of a language module, about 14,700 tokens for Rust) say at length what can be said shorter, keep to no budget, and lack rules of design, of comments and of Rust, and the scripts that check them, that a neighbouring Rust project added to its own rulebook. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [12](12-wrapping-of-html-and-xml-comments.md) | open | low | feature | scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check. |
