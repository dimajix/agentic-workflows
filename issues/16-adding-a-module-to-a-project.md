# 16 — A project that is set up cannot add a module

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** A project that has its managed files cannot choose another module: `agent-workflows install twig` refuses since `.agent-workflows` exists, `update` takes no modules, the skill `setup` sends a project that is set up to `update`, and no document says how a module is added.

## The problem

A project chooses its modules once, when it is set up: `agent-workflows install <module>...`
writes them and records them in `.agent-workflows`, and from then on `update` writes anew the
modules recorded. A module that comes later - such as `twig` of issue
[14](14-twig-module.md), for a PHP project set up before it existed - finds no way in:

*   `agent-workflows install twig` refuses: "this project has its managed files; update them
    instead".
*   `agent-workflows update twig` refuses: "update takes no arguments".
*   The skill `setup` says of a project with `.agent-workflows` that it is set up already, and
    points to `agent-workflows update`, which does not add a module.
*   Neither `README.md` nor `dev/ARCHITECTURE.md` says how a module is added.

What works is a way nobody names: adding the line `module twig` to `.agent-workflows` by hand and
running `agent-workflows update`, which writes the files of `twig` and records them. But the first
line of the manifest says it is written by agent-workflows, never by hand, and the program does not
check what was added beyond the name.

Adding the managed files is not all: the document of a module names what the project keeps in files
of its own - with `twig`, its `.twig-cs-fixer.php` and Twig-CS-Fixer among the packages Composer
installs -, and the project's `AGENTS.md` names the document of the module in its table and the
check in its table of checks. When a project is set up, the skill `setup` writes these; when a
module is added later, nothing does, and nothing says that they are needed.

## Why it matters

Every new module meets every project set up before it. The way that works today edits a file that
says it is never edited, and leaves the project's own part to whoever remembers it. Removing a
module, the reverse, has the same gap: a line removed from the manifest by hand, and the files the
project keeps for it left behind.

## Considerations

*   **In the program.** `install <module>...` in a project that is set up could add the modules
    given to those recorded, rather than refusing; or a command of its own, `add <module>...`, with
    `remove <module>...` beside it. Either checks the modules as `install` does (`check_modules`),
    over those recorded and those given together, and writes them as `update` does, after
    `scripts/managed-files.sh` found no managed file edited. Taking `install` keeps the program at
    two commands, but gives one command two meanings; a command of its own says what it does.
*   **In the skill `setup`.** A third case beside the new and the existing project: a project that
    is set up and wants a module - the skill runs the program, then writes from the module's
    document what the project keeps of its own, and adds the rows to its `AGENTS.md`. Or a skill of
    its own for it, if `setup` would grow too much.
*   **Documenting the way that works.** `README.md` and `dev/ARCHITECTURE.md` describe the edit of
    the manifest and the `update` after it; the program stays as it is. The cheapest, but it makes
    the edit by hand of a file written by the program the documented way.
*   **The modules a module needs** (issue [15](15-modules-that-need-another.md)): adding `twig`
    without `php`, or removing `php` while `twig` stays, is the case 15 refuses; whatever adds or
    removes a module goes through the same check.

## Done when

A module can be added to a project that is set up without editing `.agent-workflows` by hand, the
program checks the modules and the managed files as it does for `install` and `update`, the way is
described in `README.md` and `dev/ARCHITECTURE.md`, and what the project keeps of its own for the
module is written or named; the tests try adding a module to a project that has its managed files.
Whether removing a module is part of it is decided with the plan.

## History

**2026-11-25.** Opened at the maintainer's request, who wants to add the module `twig` to a project
set up before it existed. Tried in a project set up with `php`: `install twig` and `update twig`
refuse; adding `module twig` to `.agent-workflows` by hand and running `update` writes the files of
`twig` and records them.

**2026-11-25.** The plan agreed with the maintainer: a command `add <module>...` of its own, which
writes the managed files of the modules recorded and of those given, as `update` does, and records
them all; `remove <module>...` beside it, which does the same without those given and so deletes
their files; and a third case in the skill `setup`, a project set up already that adds or removes
a module, which runs the program and writes or removes what the project keeps of its own for the
module. Three steps, each reviewed and committed on its own:

1.  A refactoring without a change of behaviour: what `update` did beside writing - checking the
    modules and that no managed file is edited, and deleting what no module brings any more - goes
    into one function, `bring`, which `install` and `update` both call.
2.  The commands `add` and `remove`, with their tests, and `README.md` and `dev/ARCHITECTURE.md`.
3.  The third case of the skill `setup`.

**2026-11-25.** Done in the three steps of the plan. `bin/agent-workflows` has a function `bring`,
which checks the modules and the managed files recorded, writes and records the files, and deletes
those no module brings any more; `install`, `update`, and the new commands `add` and `remove` each
refuse what is theirs to refuse and call it. `add` refuses a module recorded already, `remove` one
not recorded, both a name that is no module. The skill `setup` has a third case, a project set up
already that adds or removes a module, from a plan of what the module brings to the project's own
files. `README.md` and `dev/ARCHITECTURE.md` describe both, and the tests try adding and removing.
