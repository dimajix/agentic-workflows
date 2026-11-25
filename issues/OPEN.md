# Open Issues

The issues that are `open` or `in progress`: the bugs first, then by area, those of priority
`low` last; within a section by priority, then by number. Generated from the field lines of the
issue files by `issues/generate.sh`, like [INDEX.md](INDEX.md) - never edit it by hand.

## Bugs

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [13](13-record-kept-in-step-with-gaps.md) | open | low | bug | bin/agent-workflows keeps the record of a project's managed files in step with the files with three gaps, each in a rare case: a write that fails part way leaves new files beside the old record, the record is read by two parsers that differ, and a recorded path is given to grep where a leading dash would make it an option. |

## Features

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [15](15-modules-that-need-another.md) | open | medium | feature | bin/agent-workflows knows no module that needs another: the module `twig` of issue 14 needs `php`, whose document its own links and whose rules its rule keeps, yet `agent-workflows install twig` alone succeeds and leaves the link broken. |
| [16](16-adding-a-module-to-a-project.md) | in progress | medium | feature | A project that has its managed files cannot choose another module: `agent-workflows install twig` refuses since `.agent-workflows` exists, `update` takes no modules, the skill `setup` sends a project that is set up to `update`, and no document says how a module is added. |

## Low priority

| No. | Status | Priority | Type | Issue |
|---|---|---|---|---|
| [12](12-wrapping-of-html-and-xml-comments.md) | open | low | feature | scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check. |
