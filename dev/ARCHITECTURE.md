# Architecture

This document draws the overall picture of the project - what the parts are, how they work
together, and the principles the design follows. Every section ends with the document that holds
the details, where there is one; the list at the end names them all.

> **TODO (issue 01):** Name the project in the heading and say in two or three sentences what it is.
> Fill in the sections marked below; a section with nothing to say yet is left out rather than kept
> empty.

## Parts

> **TODO (issue 01):** The packages, modules or crates of the project, one entry each: its name and,
> in one sentence, what it owns - the test of
> [one owner per concern](agent-workflows/WORKFLOW.md#design-principles). Which part depends on
> which.

## The domain

> **TODO (issue 01):** The concepts of the project, each under the one name it has in the code and
> in the documents ([concepts are named](agent-workflows/WORKFLOW.md#design-principles)), and how
> they relate to each other.

## How it works

> **TODO (issue 01):** How the parts work together - the way a request, a message or a piece of data
> travels through them, from where it enters to where it ends.

## Principles

The design repeats a few decisions; new code follows them.

> **TODO (issue 01):** The decisions the design repeats, one bold sentence each with its reason -
> who decides what, who writes which data, what is never done. They are added as they are made; at
> the start there may be none.

## The repository

*   **`dev/`** - the documents for working on the code: this one, the rules of
    [agent-workflows/](agent-workflows/), and one document per subject that outgrew its section
    here (see the list below).
*   **`issues/`** - the issues, one file each, and the overviews generated from them (see
    [issues/README.md](../issues/README.md)).
*   **`managed/`** - the sources of the managed files, one directory per module, laid out as the
    files lie in a project: `core`, which every project has, and the modules a project chooses -
    `issues`, and a *language module* for each language, `python` and `rust`.
*   **`bin/agent-workflows`** - the program that installs the managed files of `core` and the
    modules chosen into a project, records them in its `.agent-workflows`, and updates them.
*   **`skills/setup/`** - the skill `agent-workflows:setup`, with which the maintainer sets a
    project up: an interview for a new project, a plan for an existing one, and in `templates/` the
    files a project owns, each place left to the project marked `TODO (setup)`.
*   **`.claude-plugin/`** - the manifests that make this repository the plugin `agent-workflows`
    and the marketplace `dimajix` that offers it; Claude Code puts `bin/` on the path of its Bash
    tool while the plugin is enabled.
*   **`tests/`** - the tests of `bin/agent-workflows` and of what the modules bring, each in a
    project of its own made for it.
*   **`scripts/`** - the tools that check the rules of the documents, such as
    `scripts/wrapping.sh`.
*   **`.githooks/`** - the pre-commit hook, which runs its parts in `.githooks/pre-commit.d`: the
    checks above, and keeping the issue overviews up to date; enabled per clone with
    `git config core.hooksPath .githooks`.
*   **`.claude/agents/`** - the agents Claude Code is given for the workflow of
    [WORKFLOW.md](agent-workflows/WORKFLOW.md#workflow), such as the `reviewer`.
*   **`AGENTS.md`** - the entry point for agents: what holds for this project, and where the rules
    for every project are; `CLAUDE.md` points Claude Code to it and to
    [WORKFLOW.md](agent-workflows/WORKFLOW.md), and the links `.cursorrules` and `.clinerules`
    point Cursor and Cline to it.

This repository is the source of the managed files, and uses them itself, as a project with the
module `issues` and no language module. It does not copy them, as a project does, but links them:
`dev/agent-workflows/`, the scripts, the hooks, the reviewer and the files of `issues/` that are
managed are links into `managed/`, so that a change to a source is the change to the file, and no
copy can fall behind. `CLAUDE.md` is the one link the other way: Claude Code resolves the imports of
a linked `CLAUDE.md` from where the link points, so the file lies at the top and
`managed/core/CLAUDE.md` links to it. This repository has no `.agent-workflows`;
`bin/agent-workflows` is tried out in the projects its tests make.

## Documents

*   [agent-workflows/WORKFLOW.md](agent-workflows/WORKFLOW.md) - how we work together: the goal,
    the principles of design, the workflow of every change, decisions, findings, branches and
    commits.
*   [agent-workflows/CODING.md](agent-workflows/CODING.md) - coding style, error handling, logging,
    tests, and what the checks of a project are for.
*   [issues/README.md](../issues/README.md) - how the issues are kept: their fields, the overviews
    generated from them, and how one is opened.
