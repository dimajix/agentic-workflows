# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Bugs

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [18](18-npm-crashes-on-an-older-vitest.md) | open | high | bug | npm before 11.6, which Node 22 brings, crashes without a lockfile on any Vitest that is not its newest release, so the test `the_settings_of_typescript_hold_in_a_project`, which installs Vitest 5.1.1 that way, fails since Vitest 5.1.2 was published, and fails with an empty message. |
| [13](13-record-kept-in-step-with-gaps.md) | open | low | bug | bin/agent-workflows keeps the record of a project's managed files in step with the files with three gaps, each in a rare case: a write that fails part way leaves new files beside the old record, the record is read by two parsers that differ, and a recorded path is given to grep where a leading dash would make it an option. |

## Features

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [15](15-modules-that-need-another.md) | open | medium | feature | bin/agent-workflows knows no module that needs another: the module `twig` of issue 14 needs `php`, whose document its own links and whose rules its rule keeps, yet `agent-workflows install twig` alone succeeds and leaves the link broken. |

## Tooling and process

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [19](19-wrapping-of-vendored-files.md) | open | medium | feature | scripts/wrapping.sh checks every file with an extension it knows, also one a project marks `linguist-vendored` in its .gitattributes, so a library kept in the repository as it was published fails the check and the pre-commit hook refuses its commit. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [12](12-wrapping-of-html-and-xml-comments.md) | open | low | feature | scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check. |
