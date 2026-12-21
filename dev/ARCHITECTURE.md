# Architecture: agent-workflows

This document draws the overall picture of agent-workflows: its concepts and how its parts work
together. The patterns its design follows are in [PATTERNS.md](PATTERNS.md), and the list at the
end names the documents that hold the details.

agent-workflows brings the same rules of how we work together into every project, and keeps them in
step there: as files in the project, which every agent and every person reads, written by a program
from one source, and checked by the project's own pre-commit hook.

## The domain

*   **A managed file** is a file of a project that agent-workflows writes: the same in every
    project that has it, never edited there, and changed in agent-workflows alone. Every other file
    of a project is the project's own. Ownership is by whole files, never by sections of one, so
    that an update is a copy and a check is a comparison.
*   **A module** is a set of managed files a project has or not, laid out in `managed/<module>/` as
    they lie in the project - in a clone of agent-workflows, without the files git ignores there,
    such as a cache a tool left. `core` is the module every project has: the documents of
    `dev/agent-workflows/`, `CLAUDE.md`, the reviewer, the hook and its parts that check the managed
    files and the wrapping, and the script that shows the size of the rulebook. A project chooses
    the others.
*   **A language module** - `python`, `rust`, `go`, `shell`, `typescript`, `php`, `twig` - is a
    module that gives the rules of `CODING.md` their form in one language: its document
    `dev/agent-workflows/<language>.md`, the scripts that run its tools or check what they do not,
    a rule of its tool where the tool takes rules of its own, such as the length of a line of
    `twig` or the end of a pattern of `php`, the configuration of its tools where the project's
    own can extend it, and the part of the hook that runs them. What the project has to keep in a
    file of its own, its document names. A project chooses one for each of its languages, such as
    `shell` for the scripts beside `rust` for the code, or `twig` for the templates beside `php`;
    the languages a module's files are written in beside its own - the HTML and CSS of
    `typescript`, the PHP of the rule of `twig` - its document names.
*   **A configuration** of a tool is managed only where the project's own can extend it:
    `ruff.toml`, which `pyproject.toml` extends, the settings of the compiler and of ESLint of
    `typescript`, which the project's `tsconfig.json` and `eslint.config.js` extend, those of
    PHP_CodeSniffer and of PHPStan of `php`, which its `phpcs.xml` and `phpstan.neon` extend, and
    that of Twig-CS-Fixer of `twig`, which its `.twig-cs-fixer.php` extends. The settings of mypy,
    the lints of `Cargo.toml`, `clippy.toml`, `rustfmt.toml`, `.golangci.yml` and `phpunit.xml` are
    the project's, since their tools read no other file, and the document of the module names what
    they hold at least. A setting no project is to change is no configuration at all: the options of
    shfmt are given by `scripts/check-shell.sh`, and the settings of Prettier by a managed
    `prettier.config.js`, so that the layout of shell scripts and of TypeScript is the same in every
    project.
*   **The manifest** `.agent-workflows` at the top of a project records its modules and, for every
    managed file, its path and its hash as `git hash-object` gives it.
*   **A part of the hook** is an executable file in `.githooks/pre-commit.d/`, run by the pre-commit
    hook in the order of their names; each is owned by one module or by the project -
    `10-managed-files` and `80-wrapping` by `core`, `20-issues` and `30-issue-references` by
    `issues`, `40-python`, `40-rust`, `40-go`, `40-shell`, `40-typescript`, `40-php` and `40-twig`
    by their modules, `50-checks` by the project.

## How it works

Installing, updating and checking is done by shell scripts that run without Claude Code, so that
they run the same every time, in every project and for every agent, and the tests can try them. The
skill holds only what needs the maintainer.

*   **Setting up.** The skill `setup` asks the maintainer about a new project, or puts a plan before
    them for an existing one; then `bin/agent-workflows install <module>...` writes the managed
    files of `core` and the modules chosen, records them in the manifest and enables the hooks, and
    the skill writes the files the project owns from its templates and the answers.
*   **Updating.** `bin/agent-workflows update` writes the managed files of the modules recorded
    anew, deletes those no module brings any more, and records them again - after the
    `scripts/managed-files.sh` of agent-workflows has found none of them edited, so that no change
    made in the project is overwritten, and none missing that a module still brings; one no module
    brings any more may be missing, since the update deletes it anyway.
*   **Adding and removing a module.** `bin/agent-workflows add <module>...` and
    `remove <module>...` update a project that is set up, with the modules given added to those
    recorded or taken from them: the files of a module taken are deleted, and those of the others
    are brought up to date as well, since a module that comes may need the current `core`. What the
    project keeps of its own for the module, its document names, and the skill `setup` writes it,
    or removes it, from a plan.
*   **Versions.** The plugin names no version, so that a project is brought the state of the commit
    the plugin was updated to, and the manifest records hashes, not versions.
*   **Checking.** On every commit the hook runs its parts: `10-managed-files` refuses a commit while
    a managed file differs from its hash in the manifest, the others check the rules a tool can
    check.

## The repository

*   **`dev/`** - the documents for working on the code: this one, PATTERNS.md, the rules of
    [agent-workflows/](agent-workflows/), and one document per subject that outgrew its section
    here (see the list below).
*   **`issues/`** - the issues, one file each, and the overviews generated from them (see
    [issues/README.md](../issues/README.md)).
*   **`managed/`** - the sources of the managed files, one directory per module, laid out as the
    files lie in a project: `core`, which every project has, and the modules a project chooses -
    `issues`, and a *language module* for each language, `python`, `rust`, `go`, `shell`,
    `typescript`, `php` and `twig`.
*   **`bin/agent-workflows`** - the program that installs the managed files of `core` and the
    modules chosen into a project, records them in its `.agent-workflows`, and updates them, also
    with a module added or removed.
*   **`skills/setup/`** - the skill `agent-workflows:setup`, with which the maintainer sets a
    project up: an interview for a new project, a plan for an existing one or for adding or
    removing a module in one set up already, or writing a file of its own whose template came
    later. In `templates/` are the files a project owns, each place left to the project marked
    `TODO (setup)`, and in `examples/` an example of `dev/PATTERNS.md`, which shows its form.
*   **`.claude-plugin/`** - the manifests that make this repository the plugin `agent-workflows`
    and the marketplace `dimajix` that offers it; Claude Code puts `bin/` on the path of its Bash
    tool while the plugin is enabled.
*   **`tests/`** - the tests of `bin/agent-workflows` and of what the modules bring, each in a
    project of its own made for it. What is tried is what a project gets, installed as a project
    installs it, and not the sources in this repository, whose links a project never sees.
*   **`scripts/`** - the tools that check the rules, such as `scripts/wrapping.sh` and
    `scripts/check-shell.sh`, the readers two of them share, such as `comments.sh` and
    `comments.awk`, and `scripts/document-limits.sh`, the check of this repository alone
    that every managed document keeps its limit in tokens, run by the part `50-checks` of the hook.
*   **`.githooks/`** - the pre-commit hook, which runs its parts in `.githooks/pre-commit.d`: the
    checks above, and keeping the issue overviews up to date. The hook is enabled per clone with
    `git config core.hooksPath .githooks`.
*   **`.claude/agents/`** - the agents Claude Code is given for the workflow of
    [WORKFLOW.md](agent-workflows/WORKFLOW.md#workflow), such as the `reviewer`.
*   **`AGENTS.md`** - the entry point for agents: what holds for this project, and where the rules
    for every project are; `CLAUDE.md` points Claude Code to it and to
    [WORKFLOW.md](agent-workflows/WORKFLOW.md), and the links `.cursorrules` and `.clinerules`
    point Cursor and Cline to it.

This repository is the source of the managed files, and uses them itself, as a project with the
modules `issues` and `shell`. It does not copy them, as a project does, but links them:
`dev/agent-workflows/`, the scripts, the hooks, the reviewer and the files of `issues/` that are
managed are links into `managed/`, but for `scripts/document-limits.sh` and `50-checks`, which are
its own, so that a change to a source is the change to the file, and no copy can fall behind.
`CLAUDE.md` is the one link the other way: Claude Code resolves the imports of a linked `CLAUDE.md`
from where the link points, so the file lies at the top and `managed/core/CLAUDE.md` links to it.
This repository has no `.agent-workflows`; `bin/agent-workflows` is tried out in the projects its
tests make.

## Documents

*   [PATTERNS.md](PATTERNS.md) - the patterns the design follows, one rule each, with what it rules
    out.
*   [agent-workflows/WORKFLOW.md](agent-workflows/WORKFLOW.md) - how we work together: the goal,
    the principles of design, the workflow of every change, decisions, findings, the rulebook,
    branches and commits.
*   [agent-workflows/CODING.md](agent-workflows/CODING.md) - coding style, error handling, logging,
    tests, and what the checks of a project are for.
*   [issues/README.md](../issues/README.md) - how the issues are kept: their fields, the overviews
    generated from them, and how one is opened.
*   [agent-workflows/shell.md](agent-workflows/shell.md) - the rules of shell scripts, which the
    code of this repository keeps.
*   [python.md](../managed/python/dev/agent-workflows/python.md),
    [rust.md](../managed/rust/dev/agent-workflows/rust.md),
    [go.md](../managed/go/dev/agent-workflows/go.md),
    [typescript.md](../managed/typescript/dev/agent-workflows/typescript.md),
    [php.md](../managed/php/dev/agent-workflows/php.md) and
    [twig.md](../managed/twig/dev/agent-workflows/twig.md) - the rules of the other language
    modules, which this repository does not use itself.
*   [skills/setup/SKILL.md](../skills/setup/SKILL.md) - how a project is set up, new or existing.
