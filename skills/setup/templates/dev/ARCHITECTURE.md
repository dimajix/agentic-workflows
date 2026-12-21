# Architecture

This document draws the overall picture of the project - what the parts are, how they work
together, and the principles the design follows. Every section ends with the document that holds
the details, where there is one; the list at the end names them all.

> **TODO (setup):** Name the project in the heading and say in two or three sentences what it is.
> Fill in the sections marked below; a section with nothing to say yet is left out rather than kept
> empty.

## Parts

> **TODO (setup):** The packages, modules or crates of the project, one entry each: its name and,
> in one sentence, what it owns - the test of
> [one owner per concern](agent-workflows/WORKFLOW.md#design-principles). Which part depends on
> which.

## The domain

> **TODO (setup):** The concepts of the project, each under the one name it has in the code and
> in the documents ([names follow concepts](agent-workflows/WORKFLOW.md#design-principles)), and how
> they relate to each other.

## How it works

> **TODO (setup):** How the parts work together - the way a request, a message or a piece of data
> travels through them, from where it enters to where it ends.

## Principles

The design repeats a few decisions; new code follows them.

> **TODO (setup):** The decisions the design repeats, one bold sentence each with its reason -
> who decides what, who writes which data, what is never done. They are added as they are made; at
> the start there may be none.

## The repository

*   **`dev/`** - the documents for working on the code: this one, the rules of
    [agent-workflows/](agent-workflows/), and one document per subject that outgrew its section
    here (see the list below).
*   **`issues/`** - the issues, one file each, and the overviews generated from them (see
    [issues/README.md](../issues/README.md)).
*   **`scripts/`** - the tools that check the rules of the documents, such as
    `scripts/wrapping.sh`.
*   **`.githooks/`** - the pre-commit hook, which runs its parts in `.githooks/pre-commit.d`: the
    checks above, those of the code in the parts of the language modules or in `50-checks`, and
    keeping the issue overviews up to date; enabled per clone with
    `git config core.hooksPath .githooks`.
*   **`.claude/agents/`** - the agents Claude Code is given for the workflow of
    [WORKFLOW.md](agent-workflows/WORKFLOW.md#workflow), such as the `reviewer`.
*   **`AGENTS.md`** - the entry point for agents: what holds for this project, and where the rules
    for every project are; `CLAUDE.md` points Claude Code to it and to
    [WORKFLOW.md](agent-workflows/WORKFLOW.md), and the links `.cursorrules` and `.clinerules`
    point Cursor and Cline to it.
*   **`.agent-workflows`** - the record of the managed files and the modules chosen (see
    [WORKFLOW.md](agent-workflows/WORKFLOW.md)).

## Documents

*   [agent-workflows/WORKFLOW.md](agent-workflows/WORKFLOW.md) - how we work together: the goal,
    the principles of design, the workflow of every change, decisions, findings, the rulebook,
    branches and commits.
*   [agent-workflows/CODING.md](agent-workflows/CODING.md) - coding style, error handling, logging,
    tests, and what the checks of a project are for.
*   TODO (setup): for each language module, its document, such as
    [agent-workflows/python.md](agent-workflows/python.md) - the rules of CODING.md in their form
    in the language, and its checks.
*   [issues/README.md](../issues/README.md) - how the issues are kept: their fields, the overviews
    generated from them, and how one is opened.
