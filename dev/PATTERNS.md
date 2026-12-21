# Patterns

The patterns agent-workflows is built by, one rule each, with what it rules out and where it is
described. A plan names the entry each new piece follows. A piece that follows none is an
architecture question, and the pattern decided becomes its entry here.

## Where to start

| To ... | use |
|---|---|
| bring a new file into every project, or into those of a module | [Every file has one owner](#every-file-has-one-owner), [A managed file here is a link](#a-managed-file-here-is-a-link) |
| set up a tool of a language | [A configuration is managed only where it is extended](#a-configuration-is-managed-only-where-it-is-extended) |
| check a rule in a project | [A check is a script](#a-check-is-a-script), [A part of the hook has one owner](#a-part-of-the-hook-has-one-owner) |
| share what two checks read | [A reader shared by its checks](#a-reader-shared-by-its-checks) |
| change how a project is installed or updated | [The mechanics are a program](#the-mechanics-are-a-program) |
| test it | [Tried in a project of its own](#tried-in-a-project-of-its-own) |
| write any code | the [design principles](agent-workflows/WORKFLOW.md#design-principles), [CODING.md](agent-workflows/CODING.md) and [shell.md](agent-workflows/shell.md) |

## Files

### Every file has one owner

A file is managed or the project's, whole. A project adds to the rules in its own files
(`AGENTS.md`, its documents, `50-checks`), never in a managed one.
**Not:** a section of a file owned apart; a managed file edited in a project.
[ARCHITECTURE.md](ARCHITECTURE.md#the-domain)

### A configuration is managed only where it is extended

The configuration of a tool is managed only where the project's own can extend it. A setting no
project is to change is no configuration: a managed script or file gives it.
**Not:** a managed configuration a project cannot extend; a managed setting a project changes.
[ARCHITECTURE.md](ARCHITECTURE.md#the-domain)

### A managed file here is a link

In this repository a managed file is a link to its source in `managed/<module>/`. `CLAUDE.md` is
the one link the other way.
**Not:** a copy that can fall behind its source.
[ARCHITECTURE.md](ARCHITECTURE.md#the-repository)

## Checks

### A check is a script

A rule a tool can check is checked by a script whose head says what it checks, how it is called,
and what it prints. It names each finding on standard error as `file:line: …`, and fails if there
is one.
**Not:** a rule checked by hand; a check that refuses what no rule asks.
[CODING.md](agent-workflows/CODING.md#checks),
[shell.md](agent-workflows/shell.md#comments-and-documentation),
[shell.md](agent-workflows/shell.md#error-handling)

### A part of the hook has one owner

Each part of the pre-commit hook belongs to one module or to the project: `10-managed-files` and
`80-wrapping` to `core`, `20-issues` and `30-issue-references` to `issues`, `40-<language>` to its
module, `50-checks` to the project. A part that hands paths to a check passes them whole, separated
by NUL.
**Not:** a part that runs the checks of two owners; a path split at white space.
[The head of the hook](../.githooks/pre-commit),
[CODING.md](agent-workflows/CODING.md#checks)

### A reader shared by its checks

What two checks read alike is a file of its own that both load: a library a script sources
(`comments.sh`), or a program awk loads with `-f` (`comments.awk`, `rust-text.awk`).
**Not:** a reader copied into a second check.
[WORKFLOW.md](agent-workflows/WORKFLOW.md#design-principles)

## Programs

### The mechanics are a program

Installing, updating and checking is done by shell scripts that run without Claude Code. The skill
holds only what needs the maintainer.
**Not:** a step of the mechanics left to an agent.
[ARCHITECTURE.md](ARCHITECTURE.md#how-it-works)

### Every commit is a version

The plugin names no version, and the manifest records hashes, not versions.
**Not:** a version number to raise.
[ARCHITECTURE.md](ARCHITECTURE.md#how-it-works)

## Tests

### Tried in a project of its own

Every test makes a project of its own and tries there what a project gets: `bin/agent-workflows`,
the hook and its parts, and the settings the documents of the modules name, with the tools they are
written for.
**Not:** a test of a script in this repository's own tree; a test that skips itself without a tool.
[ARCHITECTURE.md](ARCHITECTURE.md#the-repository), [AGENTS.md](../AGENTS.md#checks)
