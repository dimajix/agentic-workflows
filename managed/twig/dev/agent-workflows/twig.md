# Twig

The rules of [CODING.md](CODING.md) in their form in the templates of Twig, the same in every PHP
project that renders pages with Twig, each with the rule that checks it. The module `twig` is chosen
beside the module `php`, whose document [php.md](php.md) holds the PHP code that renders the
templates to its rules. This document is read with both, and follows the sections of CODING.md only
where a template has something of them. A template has no errors, services, logs or tests of its
own: the PHP code that renders it computes and tests what it shows.

Twig-CS-Fixer 4, `vincentlanglet/twig-cs-fixer`, is a development dependency in the project's
`composer.json`, its version in `composer.lock`. Twig 3, `twig/twig`, is a dependency of the code.
The settings below are tried with Twig-CS-Fixer 4.1.2, Twig 3.31.1 and `symfony/twig-bridge` 8.1.10,
for a platform of PHP 8.4.1.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The layout of the templates and their rules | `vendor/bin/twig-cs-fixer lint` | yes, when a template, the packages or a configuration is part of the commit |

The project names it in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-twig` runs Twig-CS-Fixer by the version Composer installed in `vendor/`.
`vendor/bin/twig-cs-fixer fix` lays out what it finds laid out otherwise.

### The configuration

The rules of Twig-CS-Fixer are in a managed file, [twig-cs-fixer.php](twig-cs-fixer.php). The
project's `.twig-cs-fixer.php`, the file the tool reads, returns it, and holds at least:

```php
<?php

declare(strict_types=1);

// The configuration of Twig-CS-Fixer, as twig.md describes it.
return require __DIR__ . '/dev/agent-workflows/twig-cs-fixer.php';
```

*   **The project adds, and never removes.** A rule of its own is added to the ruleset of the
    configuration the managed file returns, `$config->getRuleset()->addRule(…)`, before the
    project's file returns it. No rule of the managed file is removed or overridden.
*   **The templates** are every `.twig` file below the top of the project, those git ignores too,
    except in `vendor/`, `node_modules/` and directories whose names begin with a dot. Twig-CS-Fixer
    finds them on its own and is given no paths.
*   **The tags of a framework** are known to Twig-CS-Fixer where the package that brings them is
    installed, such as `symfony/twig-bridge` for the tags `trans` and `form_theme` of Symfony. A
    template with a tag it does not know fails the check, as it would fail to render. A tag of the
    project itself is added by `$config->addTokenParser(…)`. A function, filter or test it does not
    know passes, such as `path()`: the tests of the PHP code find a misspelled name when they render
    the template.
*   **No cache.** The managed file turns off the cache of Twig-CS-Fixer. The cache tells the rules
    by their classes alone, so it would keep a template passing after an update changed a rule.
*   **The rule on the length of a line** is a class of agent-workflows,
    [LineLengthRule.php](LineLengthRule.php). The managed configuration loads it itself, not by
    PSR-4, since a managed file cannot add to the `autoload` of the project's `composer.json`. It is
    kept to the rules of php.md, and lies outside the paths that the project's `phpcs.xml` and
    `phpstan.neon` name.

### What the checks hold

*   **Templates are laid out by the standard `TwigCsFixer`** of Twig-CS-Fixer: indented by spaces,
    not tabs, one space inside `{{ … }}` and `{% … %}` and around an operator, strings in single
    quotes, no blank space at the end of a line and no two blank lines, variables in `snake_case`. A
    template Twig cannot read fails the check.
*   **A line holds 100 characters at most** (`LineLength`), counted as characters, not bytes. This
    holds for the lines of a comment too, since `scripts/wrapping.sh` does not know the comments of
    Twig. A long line is broken where HTML allows it, between attributes or words. Only a line that
    cannot be broken, such as an address in an attribute, is silenced. A line that ends inside a
    string of several lines is reported where the string begins, and silenced on the line before it.
*   **Silenced with the reason.** A finding wrong for a case is silenced by
    `{# twig-cs-fixer-disable-line <Rule> -- <reason> #}` at the end of its line, or by
    `{# twig-cs-fixer-disable-next-line <Rule> -- <reason> #}` on the line before. It is never
    silenced by `twig-cs-fixer-disable` for the whole file. The rule is named as Twig-CS-Fixer
    reports it, such as `LineLength` or `ForbiddenFilter`. The reason follows `--`, since every word
    before it is taken for the name of a rule. Twig-CS-Fixer reports neither a silencing without its
    reason nor one no longer needed; the reviewer does.
*   **What the tools do not see:** logic in a template
    ([What a template holds](#what-a-template-holds)), a template without the comment that begins
    it, and a pattern of `matches` that can end before a line break
    ([Patterns of a whole value](#patterns-of-a-whole-value)). No tool finds them.

## Comments and documentation

*   **Comments** are `{# … #}`, which do not reach the page. `<!-- … -->` is written only where the
    browser is meant to receive it. `LineLength` checks their length; the reviewer finds a line of
    prose that begins with a dash.
*   **Module docs.** Every template begins with a comment whose first sentence says what it shows,
    before `{% extends %}`: `{# The page of a document: its title, its body and its versions. #}`.

## Code structure

### What a template holds

A template shows what the code hands it, and decides nothing but how to show it. It loops over a
list it was given, chooses between parts by a value it was given, and formats a value by a filter.
What goes beyond that belongs in the PHP code: a computation, a query, a rule of the domain, a value
that two templates compute alike. There it is typed, checked by PHPStan and tested, and it reaches
the template as a value. No tool checks this; the reviewer does.

### Patterns of a whole value

A pattern of the operator `matches` checks a whole value, as
[CODING.md](CODING.md#patterns-of-a-whole-value) asks, in the form of
[php.md](php.md#patterns-of-a-whole-value). `matches` calls `preg_match`, so the pattern ends in `$`
with the modifier `D`, `'/^[a-z]+$/D'`, or in `\z`, and has no modifier `m`.

### Output is escaped

Twig escapes every value it prints, by the strategy of the template. `|raw` prints a value unescaped
and is reported (`ForbiddenFilter`). Where a value is safe, being HTML the code built and escaped
itself, `|raw` is silenced with the reason, which names where it was escaped. `{% autoescape %}`
turns escaping off for a part of a template or chooses another strategy, and is reported
(`ForbiddenBlock`). Where a part needs another strategy, such as `{% autoescape 'js' %}` for a
script, it is silenced with the reason. Escaping is never turned off by `{% autoescape false %}`.

## Logging

Nothing is printed to log. `dump()` is reported (`ForbiddenFunction`), and so is the tag
`{% dump %}` of Symfony (`ForbiddenBlock`), as `var_dump` is in PHP.
