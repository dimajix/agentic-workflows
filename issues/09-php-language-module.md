# 09 — A language module for PHP

**Status:** done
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

**2026-11-23.** The maintainer decided PHP 8.4 or later, the version of the server the code is
developed for, where 8.2 was decided before. Built on the branch `issue-09-php-language-module`,
tried with PHP 8.5.13 for a platform of 8.4.1, Composer 2.11, PHP_CodeSniffer 4.0.4, the Slevomat
Coding Standard 8.31.3, PHPStan 2.3.7, `phpstan-strict-rules` 2.1.2, `phpstan-disallowed-calls`
4.15.1 and PHPUnit 13.4.8. Trying the tools decided what the considerations left open, and added
to them:

*   **The version of PHP is the platform of `composer.json`**, `config.platform.php`: Composer
    chooses the packages for it whatever version runs locally - PHPUnit 13 needs 8.4.1 -, and
    PHPStan checks the code against it, reporting `array_first` of PHP 8.5 as not found.
*   **Both configurations are managed** and extended by the project's: `phpcs.xml` by a
    `<rule ref>`, `phpstan.neon` by `includes`, whose paths into `vendor/` are relative to the
    managed file. `phpunit.xml` is the project's, which `php.md` names.
*   **What only an entry point does** - printing, ending the program, writing to `STDOUT` and
    `STDERR` - is banned by `phpstan-disallowed-calls` under one identifier,
    `disallowed.entryPoint`, so that one entry of `ignoreErrors` excepts an entry point.
*   **The doc comments** are required by `PEAR.Commenting.ClassComment.Missing`, since the sniff of
    Squiz knows classes alone, not interfaces, traits and enums, and by
    `Squiz.Commenting.FunctionComment.Missing`, whose property `minimumVisibility` takes effect only
    set on the sniff; its other messages, which ask for a tag of every parameter, are not taken.
    The methods of tests need none.
*   **`FunctionLength` counts the lines between the braces** of a function, and a long function is
    silenced at the end of the line that declares it: a `phpcs:ignore` on a line of its own between
    the doc comment and the function parts them, and the doc comment counts as missing.
*   **PHP_CodeSniffer reports no silencing without its reason, nor one no longer needed**; PHPStan
    reports both (`reportIgnoresWithoutComments`, `reportUnmatchedIgnoredErrors`). `php.md` leaves
    the former to the reviewer.
*   **`scripts/wrapping.sh` knows the comments of `.php`**, of the style `block` - `#` is banned by
    `PEAR.Commenting.InlineComment` -, and those of `.neon`, of the style `hash`.
*   **The methods of tests are told apart by the file**, `*Test.php`: a sniff matches its
    exclusions against the whole path, and one of `*/tests/*` dropped the sniff for every file of a
    project cloned below a directory of that name.
*   **A class written by an imported namespace** passes `ReferenceUsedNamesOnly` by its default,
    and is reported with `allowPartialUses` off; **`$GLOBALS`**, which `Squiz.PHP.GlobalKeyword`
    even recommends, is banned by `phpstan-disallowed-calls`.
*   **The silencing of a long function makes its line longer than 100 characters**: neither a
    `phpcs:ignore` on a line of its own nor `@phpcsSuppress` in the doc comment keeps the doc
    comment and silences the sniff, and neither tool counts a comment after code.

**2026-11-23.** After the review, as the maintainer decided: PHPStan checks that every method
names under `@throws` what it throws and does not catch, and nothing it does not throw
(`missingCheckedExceptionInThrows`, `tooWideThrowType`). A caller so either translates an
exception or names it in turn, up to the entry point. `LogicException` and `Error` are unchecked,
since they mark broken invariants, and the tests are excepted, since every assertion of PHPUnit
throws; the exception, whose path is relative to the managed file, is not reported unmatched in a
project without tests.

**2026-11-23.** Done. The module `php` is in `managed/php/` with its document, the configurations
of PHP_CodeSniffer and of PHPStan and its part of the hook. The tests try, with the tools in a
project of their own, every sniff `phpcs.xml` names and the layout of PSR-12 by one finding, the
bans of `phpstan.neon` by one of each kind and their exception for an entry point, its silencings
and its platform, and that the code within the rules passes all of them.
