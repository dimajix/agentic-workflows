# PHP

The rules of [CODING.md](CODING.md) in their form in PHP, the same in every PHP project, each with
the sniff or the rule that checks it. It is read with CODING.md and follows its sections; what it
does not name holds as CODING.md says. The project names in its `AGENTS.md` what this document
leaves to it: its entry points, the implementation of the logger they make, the exception classes of
its interfaces, and the interfaces that answer no exception class of their own after all.

A project in PHP is one Composer package at the top of the repository, with PHP 8.4 or later. Its
tools are development dependencies of its `composer.json`, their versions in `composer.lock`:
PHP_CodeSniffer 4 with the Slevomat Coding Standard 8, PHPStan 2 with `phpstan-strict-rules` and
`phpstan-disallowed-calls`, and PHPUnit 13. `psr/log` 3 is a dependency of the code. The settings
below are tried with PHP 8.5 for a platform of 8.4.1, PHP_CodeSniffer 4.0.4, the Slevomat Coding
Standard 8.31.3, PHPStan 2.3.7, `phpstan-strict-rules` 2.1.2, `phpstan-disallowed-calls` 4.15.1 and
PHPUnit 13.4.8.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The tests | `vendor/bin/phpunit` | no - they are run before every report |
| The layout of the code and its style | `vendor/bin/phpcs` | yes, when code, the packages or a configuration is part of the commit |
| The static analysis | `vendor/bin/phpstan analyse` | yes, when code, the packages or a configuration is part of the commit |

The project names these in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-php` runs PHP_CodeSniffer and PHPStan, by the versions Composer installed
in `vendor/`.

### The configuration

The rules of PHP_CodeSniffer and the settings of PHPStan are in two managed files,
[phpcs.xml](phpcs.xml) and [phpstan.neon](phpstan.neon). Each is extended by the project's file of
the same name, which its tool reads. The project's files hold at least, `phpcs.xml`:

```xml
<?xml version="1.0"?>
<ruleset name="project">
    <rule ref="dev/agent-workflows/phpcs.xml"/>
    <file>bin</file>
    <file>src</file>
    <file>tests</file>
</ruleset>
```

`phpstan.neon`, with the entry points of the project in place of `bin/shop.php`:

```neon
includes:
    - dev/agent-workflows/phpstan.neon

parameters:
    paths:
        - bin
        - src
        - tests
    ignoreErrors:
        # The entry points, as php.md says.
        -
            identifier: disallowed.entryPoint
            path: bin/shop.php
```

and `phpunit.xml`, a file of the project alone, since PHPUnit reads one file, which extends no
other:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<phpunit xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:noNamespaceSchemaLocation="vendor/phpunit/phpunit/phpunit.xsd"
         bootstrap="vendor/autoload.php"
         failOnDeprecation="true"
         failOnNotice="true"
         failOnRisky="true"
         failOnWarning="true"
         beStrictAboutOutputDuringTests="true">
    <testsuites>
        <testsuite name="project">
            <directory>tests</directory>
        </testsuite>
    </testsuites>
</phpunit>
```

*   **The project adds, and never removes.** Its own rules go into its `phpcs.xml` after the
    reference, its own settings into its `phpstan.neon`. No rule of the managed files is excluded or
    weakened, and `level` stays `max`. An entry of `ignoreErrors` of its own names its path, its
    identifier and the reason in a comment above it.
*   **The entry points** are the scripts that are run: `bin/<name>.php` for a command,
    `public/index.php` for the web. They are excepted from the bans of `phpstan.neon`, which all
    have the identifier `disallowed.entryPoint`. They alone print, end the program, and write to
    standard output and standard error ([Logging](#logging)). The exception lifts every ban there,
    but an entry point logs by the logger even so.
*   **The directories of code and of tests** are named in all three files: none of the three tools
    finds one on its own.
*   **The version of PHP** of the server, such as `"8.4.1"`, is set in `composer.json` as
    `config.platform.php`, beside `"php": ">=8.4"` in `require`. Composer then chooses the packages
    for it, whatever version runs locally. PHPStan checks the code against it and reports a function
    of a later version as not found.
*   **Dependencies** are in `composer.json`, their versions in `composer.lock`, which
    `composer install` installs as they are. The classes are loaded by PSR-4: those of `src/` by
    `autoload`, those of `tests/` by `autoload-dev`. PHP_CodeSniffer finds the Slevomat Coding
    Standard by the plugin `dealerdirect/phpcodesniffer-composer-installer`, which `composer.json`
    allows in `config.allow-plugins`.
*   **The rule of PHPStan that agent-workflows brings,** [PatternEndRule.php](PatternEndRule.php),
    is loaded by [phpstan-rules.php](phpstan-rules.php), which `phpstan.neon` includes and whose
    head says why. The class is kept to the rules of this document, and lies outside the paths that
    the project's `phpcs.xml` and `phpstan.neon` name.

### What the checks hold

*   **Code is laid out by PSR-12**, which `vendor/bin/phpcbf` lays out where PHP_CodeSniffer finds
    it otherwise. Every file begins with `declare(strict_types=1);` (`DeclareStrictTypes`).
    PHP_CodeSniffer reports a line of code longer than 100 characters, one with a string literal
    too, which is then split. It counts no comment: `scripts/wrapping.sh` checks those.
*   **Silenced with the reason, and noticed once no longer needed.** A finding of PHPStan wrong for
    a case is silenced by `// @phpstan-ignore <identifier> (<reason>)` on its line or the line
    before. PHPStan reports one without its reason and one no longer needed. A finding of
    PHP_CodeSniffer is silenced by `// phpcs:ignore <sniff>.<code> -- <reason>` on the line before,
    or at the end of the line where a doc comment stands before it, never by `phpcs:disable` or
    `phpcs:ignoreFile`. PHP_CodeSniffer reports neither a silencing without its reason nor one no
    longer needed, so the reviewer does.
*   **Long functions** are reported by their length, more than 100 lines between their braces
    (`FunctionLength`), and by their branches (`Generic.Metrics.CyclomaticComplexity`). One that was
    over the limit before the project took up the sniff, as CODING.md describes, carries
    `// phpcs:ignore` of the codes that fire at the end of the line that declares it, which keeps
    its doc comment directly above it. That line may be longer than 100 characters by its silencing
    alone: PHP_CodeSniffer offers no other place for it, and neither it nor `scripts/wrapping.sh`
    counts a comment after code.
*   **What the tools do not see.** No tool finds an exception thrown in a `catch` without the one it
    caught as its previous, a `catch` of `Throwable` below the top of a program, an exception thrown
    by a library whose doc comments do not name it, a service held in a static property, a public
    method that only its own class uses, nor a pattern of a whole value with `m`
    ([Patterns of a whole value](#patterns-of-a-whole-value)). PHPStan does find a private method no
    one uses.

## Comments and documentation

*   **Doc comments** are `/** … */` directly above every class, interface, trait and enum and every
    public method: what it does, what its signature does not say, and its errors under `@throws`
    ([Types of errors](#types-of-errors)). Its parameters and its return value are typed in the
    code. A type the code cannot say is given in the doc comment, such as
    `@param list<int> $values`, and PHPStan checks it.
*   **Internal comments** are `//`, never `#` (`PEAR.Commenting.InlineComment`).
*   **Module docs.** Every file holds one class, interface, trait or enum, as PSR-4 loads it, and
    its doc comment is the module docs. An entry point begins with a comment that says what it runs,
    after `declare`.
*   **What PHP_CodeSniffer reports:** a class, interface, trait or enum without its doc comment
    (`PEAR.Commenting.ClassComment`), and a public method without one outside a test class
    `<Class>Test.php` (`Squiz.Commenting.FunctionComment`). It does not report a method that is not
    public.

## Code structure

### Imports

A class is imported by `use` at the top of the file and written by its name, a class of PHP itself
too (`use RuntimeException;`). It is not written by its namespace imported, as `Log\LoggerInterface`
after `use Psr\Log;` (`ReferenceUsedNamesOnly`). A class of the same namespace is not imported
(`UseFromSameNamespace`). A function or constant of PHP is written by its own name, without a
backslash: `strlen($text)`. Each `use` imports one name, sorted (`DisallowGroupUse`,
`AlphabeticallySortedUses`), and none that is not used (`UnusedUses`). A name is renamed on import
(`use … as …`) only where two of one name meet in one file.

### Visibility

Properties, methods and constants are private by default. They are public only where another class
uses them, protected only where a class derived from it does. A class is `final` unless it is made
to be derived from.

### Small return values

A function close to its callers that returns two values returns an array of them. Its doc comment
gives the shape, `@return array{Document, int}`, which PHPStan checks. Its callers take it apart
where they take it: `[$document, $version] = $store->latest($id);`.

### States are types

States that carry nothing are an `enum`, and a `match` over it names every case: PHPStan reports one
that misses a case. States that carry something are a `final readonly class` each, implementing one
interface, and told apart by `instanceof`. PHPStan does not report a state missed there.

### Services are held, not fetched

*   **Constructor injection.** The constructor keeps the services in promoted properties:
    `public function __construct(private readonly Store $store)`. None is fetched from a global, by
    `global` (`Squiz.PHP.GlobalKeyword`) or `$GLOBALS` (`phpstan-disallowed-calls`), from a static
    property or from a singleton.
*   **The logger is a service.** A class that logs takes a `LoggerInterface` and keeps it, as any
    other service ([Logging](#logging)).

### Patterns of a whole value

A pattern that checks a whole value ends in `$` with the modifier `D` (`'/^[a-z]+$/D'`) or in `\z`,
and has no modifier `m`. Without `D`, `$` matches before a line break at the end of the subject as
well, and so does `\Z`. With `m`, `^` and `$` match at every line break, so one line of the value
passes for all of it, and `D` does nothing.

Every other pattern without `m` that has a `$` takes `D` as well. It costs nothing, and `$` then
means the end of the subject wherever it is read. `\Z` is not used. A `$` meant to match before a
line break at the end, as `\Z` does, is written `(?=\n?\z)`, which says so.

PHPStan reports a pattern whose end can match before a line break (`regexp.endOfValue`): one with a
`\Z`, and one with a `$` that is an anchor (neither escaped nor in a character class) and neither
`D` nor `m`. It takes an option `(?m)` for the whole pattern, though it holds in its group alone. It
sees the patterns of the functions `preg_*` whose value it knows as a constant string, in an array
of patterns too, and in the keys of `preg_replace_callback_array`. A constant string is a literal, a
constant, or what is joined of them by `.` or `sprintf`. It does not see a pattern with a part that
is no constant, one passed as a parameter, nor one handed to a library and never to a `preg_*` of
the project, such as the pattern of a route. It reports a constant at each call that uses it.

## Error handling

### Types of errors

*   **An interface between parts** answers an exception class of its own, derived from
    `RuntimeException` and defined beside it, such as `StoreException` for `Store`. Its doc comments
    name the class under `@throws`. The class and its subclasses are the contract.
*   **Every method names what it throws** under `@throws`, and nothing it does not throw: PHPStan
    reports either (`missingType.checkedException`, `throws.unusedType`). What it throws includes
    what the methods it calls throw and it does not catch. A caller so either catches an exception,
    translating it, or names it in turn. No one names a `LogicException` or an `Error`, which mark a
    broken invariant, nor what a test throws, since every assertion of PHPUnit throws.
*   **An exception of a library** is translated where the library is called, keeping it as the
    previous: `throw new StoreException('…', previous: $error);`.
*   **`catch (Throwable $error)`** is written only where errors are gathered and passed on: in an
    entry point, or at the top of a task, which logs them. It is not written at the boundary to
    implementations of others.
*   **No error is dropped:** PHP_CodeSniffer reports an empty `catch`, one that holds only a comment
    too (`Generic.CodeAnalysis.EmptyStatement`), and one that can never be reached (`DeadCatch`).
*   **Ending the program** is for the entry points alone: `exit` and `die` are reported anywhere
    else (`disallowed.entryPoint`).

### What users see

What users may see of an error is the message of an exception class of the project,
`$error->getMessage()`. The entry point shows users that message for the classes it names, and for
any other error that the program failed unexpectedly. The error, with the chain of its previous
ones, goes to the log at debug.

## Logging

*   **Setup:** every class logs through PSR-3, by the `Psr\Log\LoggerInterface` it holds. Only the
    entry points make the logger, of the implementation the project names in its `AGENTS.md`, and
    say where its records go. Nothing is printed to log: `echo`, `print`, `printf`, `vprintf`,
    `print_r`, `var_dump`, `var_export` and `error_log` are reported outside the entry points
    (`disallowed.entryPoint`).
*   **The output of a program** is written by the entry point alone: what the program is run for,
    the response of a page, and the messages its users see. A command writes it by
    `fwrite(STDOUT, …)` and `fwrite(STDERR, …)`, the web by `echo`. No other file names `STDOUT` or
    `STDERR` (`disallowed.entryPoint`).
*   **Levels:** `error`, `warning`, `info` and `debug`, as CODING.md describes them, and none of
    PSR-3 above `error`. What CODING.md logs at trace is logged at `debug` as well, since PSR-3 has
    no level below it.
*   **Content:** the message is constant, and what varies goes into its context:
    `$this->logger->info('document saved', ['id' => $id]);`.

## Testing

*   **Where tests live:** in `tests/`, beside `src/` and laid out as it is, one class `<Class>Test`
    derived from `TestCase` for each class, run by PHPUnit. `phpunit.xml` fails a run with a
    warning, a notice, a deprecation or a risky test, and a test that prints is risky.
*   **Shared fixtures** are a class `<Thing>Fixtures` in `tests/` beside the tests that share it,
    with static methods that build what they need, such as `StoreFixtures::document('a')`. It is
    loaded by `autoload-dev`, which only the tests use.
*   **Naming:** a test is named after what it shows, as a sentence after the `test` PHPUnit asks
    for: `testADocumentSavedTwiceKeepsBothVersions`. The name is its description: the methods of a
    test need no doc comment, the class does.
*   **Assertions** are `self::assertSame(…)` and its kin, with a message as their last argument
    where the assertion alone does not say what was expected.
