# 14 — A module for the Twig templates of a PHP project

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** The templates of Twig in a PHP project have no rules and no check: neither their layout nor their length of line is checked, the module `php` names no template, and a line of 130 characters passes every part of the hook.

## The problem

The module `php` (issue [09](09-php-language-module.md)) gives the rules of `CODING.md` their form
in PHP, and its tools check `.php` files alone. A PHP project that renders its pages with Twig keeps
them in `.twig` files, which no tool of the module reads: PHP_CodeSniffer checks the lines of code
within 100 characters, but a template of 130 passes, and so does one laid out in any way, one that
calls `dump()`, or one that prints a value unescaped by `|raw`. Issue
[12](12-wrapping-of-html-and-xml-comments.md) said of the files of templates that "a template of a
framework is not a module's", and issue 09 that the module of PHP starts from no framework; Twig is
a library of its own, used beside many frameworks and without one, and its templates are written in
PHP projects alone.

## Why it matters

The templates of a PHP project are as much its code as its classes: a rule on the length of a line
that a tool checks in one and nobody in the other is a rule checked by hand, against `CODING.md`,
which has a tool check every rule a tool can check.

## Considerations

**Where it lives.** A section of `php.md`, as `typescript.md` has sections on HTML and CSS, would
bring the tool and its configuration into every PHP project, those without templates too; a module
`twig` of its own, chosen beside `php` as `shell` is beside `rust`, brings them where there are
templates.

**The tool.** Twig-CS-Fixer (`vincentlanglet/twig-cs-fixer`) is a development dependency of
Composer, as PHP_CodeSniffer is: it lays out the templates by its standard `TwigCsFixer` and fixes
what it finds (`twig-cs-fixer fix`), fails on a template Twig cannot read, and passes a function or
a filter of a framework it does not know, such as `path()`. Its configuration is a PHP file,
`.twig-cs-fixer.php`, which may `require` a managed one and add the directories of the project.
djLint and a plugin of Prettier lay out Twig too, but need Python or Node beside PHP.

**The length of a line.** Twig-CS-Fixer has no rule on it. Two ways:

*   A rule of its own, a class beside the managed configuration, which loads it: one tool, one
    command, and a line silenced as any other rule of the tool is,
    `{# twig-cs-fixer-disable-line LineLength #}`. It is the first managed file in PHP, and it
    depends on the interface Twig-CS-Fixer offers its rules.
*   A script, as the module `rust` has for what its tools do not check, which counts characters as
    `scripts/wrapping.sh` does: independent of Twig-CS-Fixer, but without a way to silence a line
    that cannot be broken.

**Further rules.** `dump()`, the counterpart of `var_dump`, is banned by `ForbiddenFunctionRule`;
`|raw`, which prints a value unescaped, by `ForbiddenFilterRule`, silenced with its reason where the
value is safe. That a template only shows what the code hands it, and computes nothing, no tool
checks.

**Comments.** `scripts/wrapping.sh` does not know the comments of Twig, `{# … #}`, which have a
marker at their beginning alone, as those of HTML and XML (issue 12). The rule on the length of a
line counts the lines of a comment too; a line of prose that begins with a dash stays unchecked.

## Done when

The module `twig` is in `managed/twig/`: its document `dev/agent-workflows/twig.md`, the managed
configuration of Twig-CS-Fixer with its rule on the length of a line, and the part of the hook
`.githooks/pre-commit.d/40-twig`. `bin/agent-workflows` installs it, the skill `setup` offers it,
`README.md` and `dev/ARCHITECTURE.md` name it, and the tests try its hook and its settings with the
tools in a project of their own.

## History

**2026-11-24.** Opened at the maintainer's request, who asked for rules for the templates of Twig,
above all a check of the length of a line. The maintainer decided: a module `twig` of its own; the
length of a line checked by a rule of Twig-CS-Fixer of its own; `dump()` banned, `|raw` only with
its reason, and no logic in a template, as recommended. Tried with Twig-CS-Fixer 4.1.2 and Twig
3.31.1, for a platform of PHP 8.4.1: a managed configuration that the project's requires, the rule
counting characters, not bytes, and its silencing by its name.

**2026-11-24.** Built on the branch `issue-14-twig-module`, tried with Twig-CS-Fixer 4.1.2, Twig
3.31.1 and `symfony/twig-bridge` 8.1.10, for a platform of PHP 8.4.1. Trying the tool decided what
the considerations left open, and added to them:

*   **The project's `.twig-cs-fixer.php` returns the managed configuration**, `return require …`,
    and adds to it; Twig-CS-Fixer finds the templates itself, so the project names no paths.
*   **`LineLength` counts the characters of a line from the tokens of Twig-CS-Fixer**, whose
    positions count bytes. A string of several lines is one token: a line that ends inside it is
    reported where the string begins, and the line it ends on counts from its last line break.
*   **The silencing takes its reason after `--`**: Twig-CS-Fixer takes every word before it for
    the name of a rule.
*   **`dump` is banned as a function and as the tag of Symfony** (`ForbiddenBlockRule`), which
    Twig-CS-Fixer knows only where `symfony/twig-bridge` is installed; a tag it does not know fails
    the check, a function or a filter passes.
*   **The cache of Twig-CS-Fixer is turned off**: its signature knows a rule by its class and its
    configuration alone, so a template that passed would stay passing after an update changed
    `LineLengthRule`.
*   **The rule is loaded by the managed configuration**, not by PSR-4, since a managed file cannot
    add to the `autoload` of the project; the tests hold it and the configurations to php.md.
*   **`{% autoescape false %}` is left to the reviewer**: `ForbiddenBlockRule` would report every
    `{% autoescape %}`, the one that chooses another strategy too.

Still open, for the maintainer: `twig` is the first module that needs another, `php`, whose
document it links; `bin/agent-workflows install twig` alone succeeds and leaves that link broken.

**2026-11-24.** After the review, as the maintainer decided: `{% autoescape %}` is reported by
`ForbiddenBlockRule`, as `|raw` is, and silenced with its reason where a part of a template needs
another strategy; that a module needs another becomes an issue of its own,
[15](15-modules-that-need-another.md).

**2026-11-24.** Done. The module `twig` is in `managed/twig/` with its document, the configuration
of Twig-CS-Fixer with the rule on the length of a line, and its part of the hook. The tests try,
with the tools in a project of their own, every rule the configuration adds and the layout of the
standard by one finding, the silencing, a tag no package brings, the rule and the configurations
against php.md, and that the templates within the rules pass.
