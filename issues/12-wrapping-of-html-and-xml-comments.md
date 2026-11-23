# 12 — scripts/wrapping.sh does not check the comments of HTML and XML

**Status:** open
**Type:** feature
**Priority:** low
**Area:** Tooling and process
**Summary:** scripts/wrapping.sh knows no comment of the form `<!-- … -->` and passes over HTML and XML files whole, so their comments are wrapped at 100 characters by hand alone, against CODING.md, which has a tool check every rule a tool can check.

## The problem

CODING.md asks comments to wrap at 100 characters, without a line of prose that begins with a dash,
and has `scripts/wrapping.sh` find the lines that break either. The script knows comments by the
marker that begins each of their lines: `//`, `/*` and `*`, `#`, and the docstrings of Python. The
comments of HTML and XML, `<!-- … -->`, have a marker at their beginning alone, and the lines inside
one begin with nothing; the script lists neither `html` nor `xml`, and passes over such a file
whole. A page with a comment of 130 characters passes it.

Two modules bring such files now: `typescript.md` names the pages of a project and says that the
script does not know their comments, and the module `php` manages `phpcs.xml`, whose comments are
wrapped by hand.

## Why it matters

A rule that a tool could check is checked by hand, in the files of the projects with the modules of
TypeScript and PHP, and in a managed file of agent-workflows itself.

## Considerations

*   **A style of comments of its own.** The awk of the script follows a comment from `<!--` to
    `-->`, as it follows a docstring from `"""` to `"""`, and counts every line between as prose
    whose indentation is that of the first. A comment on one line with code before it stays
    unchecked, as a comment after code is in every language.
*   **The dash.** XML forbids `--` inside a comment, and a line beginning with `- ` reads as a list
    item there as anywhere; the rule holds as for the other comments.
*   **Which files.** `.html` and `.xml`, and the configurations of XML the modules bring, such as
    `phpunit.xml` and `phpcs.xml`; a template of a framework is not a module's.
*   **Leaving it.** The comments of pages are few; the documents of the modules would go on saying
    that the script does not know them.

## Done when

`scripts/wrapping.sh` checks the comments of `.html` and `.xml` files, from `<!--` to `-->`, as
CODING.md describes for the other comments; `typescript.md` no longer says that it does not, and a
test tries a long line and a dash in such a comment.

## History

**2026-11-23.** Opened at the maintainer's request, after the modules of TypeScript (issue 08) and
PHP (issue 09). Tried: a page and an XML file with a comment of 130 characters pass the script.
