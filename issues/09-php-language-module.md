# 09 — A language module for PHP

**Status:** open
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** A project in PHP has no language module: the rules of CODING.md have no form in PHP, and no part of the hook runs its code style checker and its static analysis.

## The problem

agent-workflows has language modules for Python, Rust, Go and POSIX shell (issues 02, 04 and 05),
and one for TypeScript is opened beside this one (issue 08). A project in PHP has none: its
`AGENTS.md` would have to write the rules of PHP itself, as every other PHP project would again,
and the checks of its hook would be its own `50-checks`.

## Why it matters

The rules that are the same for every project in one language belong in one place, kept in step
from here, for the reason issue 02 gives for every shared rule: a rule improved in one project
reaches the others only through agent-workflows.

## Considerations

**The tools.** Composer keeps the packages and the tools of a project, their versions in
`composer.lock`, as uv keeps ruff in `uv.lock`. Two pairs were weighed:

*   PHP_CodeSniffer with the Slevomat Coding Standard, on PSR-12: it lays out the code (`phpcbf`)
    and checks rules of `CODING.md` the layout does not - names imported rather than written by
    their path, the length and the complexity of a function -, and PHPStan at its highest level,
    with its strict rules, and with a list of calls no code but the entry point makes (`echo`,
    `exit`, `var_dump`).
*   PHP-CS-Fixer, which lays out the code but checks fewer of the rules, and Psalm in place of
    PHPStan.

**Whose configuration.** By the principle of issue 02, a configuration is managed only where the
project's own can extend it. Whether `phpcs.xml` (a `<rule ref>` to a managed ruleset) and
`phpstan.neon` (`includes`) can each extend a managed file is to be tried with the tools.

**The rules in PHP.** PHP 8.2 or later, whose enums and readonly classes the rules of states and
services can be written with; PSR-3 `LoggerInterface` as the logging library a type holds;
PHPUnit for the tests.

**`scripts/wrapping.sh`** does not know `.php`. PHP has the comments `//`, `/* */` and `/** */` of
the languages it knows as of the style `block`, and `#` beside them.

**The tests of this repository** try what a project gets with the tools it is written for, so they
need PHP and Composer where they run.

## Done when

The module `php` is in `managed/php/`: its document `dev/agent-workflows/php.md`, which follows the
sections of `CODING.md` as the other documents of language modules do, the managed configuration
where the project's own can extend it, and the part of the hook `.githooks/pre-commit.d/40-php`.
`bin/agent-workflows` installs it, the skill `setup` offers it, `README.md` and
`dev/ARCHITECTURE.md` name it, `scripts/wrapping.sh` checks the comments of `.php` files, and the
tests try its hook and its settings with the tools in a project of their own.

## History

**2026-11-23.** Opened at the maintainer's request, beside the module of TypeScript (issue 08). The
maintainer decided: there is no project in PHP to start from, and none of a framework; PHP 8.2 or
later, Composer, PHP_CodeSniffer with the Slevomat Coding Standard, PHPStan at its highest level
with its strict rules and a list of banned calls, PHPUnit and PSR-3, as recommended.
