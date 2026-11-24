# 15 — A module cannot say that it needs another

**Status:** open
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** bin/agent-workflows knows no module that needs another: the module `twig` of issue 14 needs `php`, whose document its own links and whose rules its rule keeps, yet `agent-workflows install twig` alone succeeds and leaves the link broken.

## The problem

Every module so far stands on its own: `core` is brought into every project, and each other module
brings files that need nothing beyond it. The module `twig` (issue [14](14-twig-module.md)) is the
first that needs another: it is chosen beside `php`, its document `twig.md` links `php.md` and
reads with it, and its rule on the length of a line is PHP code kept to the rules of `php.md`,
run by the tools Composer installs. Neither `dev/ARCHITECTURE.md` nor `bin/agent-workflows` knows
that one module needs another: `install twig` without `php` writes the module and records it, and
the project has a document that links a file it does not have, and rules that point to rules it
does not keep.

## Why it matters

A project set up by hand, without the skill `setup`, or one that removes `php` from its modules
later, ends with managed files that refer to managed files it lacks, and nothing tells it. The next
module of this kind - templates of another language, a framework beside its language - meets the
same gap.

## Considerations

*   **Where a module says what it needs.** Not in a file of `managed/<module>/`, which is copied
    into the project as a managed file. A file beside the directory, `managed/twig.needs`, or a
    list in `bin/agent-workflows` itself; the program, which already checks the names of modules
    (`check_modules`), would read it.
*   **What the program does with it.** Refuse `install` of a module without the modules it needs,
    naming them, rather than adding them unasked; `update` refuses a record whose modules lack one
    they need.
*   **The concept.** `dev/ARCHITECTURE.md` names it in "The domain", beside the module and the
    language module, and the skill `setup` offers a module only with what it needs.
*   **Leaving it.** `twig.md` says that it is chosen beside `php`, and the skill `setup` offers it
    so; the gap is left to a project set up by hand.

## Done when

A module can name the modules it needs, `twig` names `php`, and `bin/agent-workflows` refuses to
install or update a module without them; `dev/ARCHITECTURE.md` names the concept, and the tests try
the refusal.

## History

**2026-11-24.** Opened at the maintainer's request, from the review of issue 14: `install twig`
alone succeeds and leaves the link of `twig.md` to `php.md` broken.
