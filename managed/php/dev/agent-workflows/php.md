# PHP

The rules of [CODING.md](CODING.md) in their form in PHP, the same in every PHP project, each with
the sniff or the rule that checks it. It is read with CODING.md, whose sections it follows; what is
not named here holds as CODING.md says. The project names in its `AGENTS.md` what this document
leaves to it: its entry points, the implementation of the logger they make, the exception classes
of its interfaces, the interfaces that answer an exception class they name none of after all.

A project in PHP is one Composer package at the top of the repository, with PHP 8.4 or later. Its
tools are development dependencies of its `composer.json`, their versions in `composer.lock`:
PHP_CodeSniffer 4 with the Slevomat Coding Standard 8, PHPStan 2 with `phpstan-strict-rules` and
`phpstan-disallowed-calls`, and PHPUnit 13; `psr/log` 3 is a dependency of the code. The settings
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
`.githooks/pre-commit.d/40-php` runs PHP_CodeSniffer and PHPStan, by the versions Composer
installed in `vendor/`; `vendor/bin/phpcbf` lays out what PHP_CodeSniffer finds laid out otherwise.

### The configuration

The rules of PHP_CodeSniffer and the settings of PHPStan are in two managed files, each extended by
a file of the project, which its tool reads: [phpcs.xml](phpcs.xml) by the `phpcs.xml` of the
project, and [phpstan.neon](phpstan.neon) by its `phpstan.neon`. The project's files hold at least,
`phpcs.xml`:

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

*   **The project adds, and never removes.** A rule of its own is added to its `phpcs.xml` after
    the reference, a setting to its `phpstan.neon`; no rule of the managed files is excluded or
    weakened, and `level` stays `max`. An entry of `ignoreErrors` of its own names its path, its
    identifier and the reason in a comment above it.
*   **The entry points** - the scripts that are run, `bin/<name>.php` for a command, or
    `public/index.php` for the web - are excepted from the bans of `phpstan.neon`, all of which
    have the identifier `disallowed.entryPoint`: they alone print, end the program, and write to
    standard output and standard error - the output of the program, the response of a page, and
    the messages users see ([Logging](#logging)). The exception lifts every ban there: an entry
    point logs by the logger even so.
*   **The directories of code and of tests** are named by `<file>` in `phpcs.xml`, by `paths` in
    `phpstan.neon` and by `<directory>` in `phpunit.xml`: none of the three finds one on its own.
*   **The version of PHP** the code runs with is set in `composer.json` as `config.platform.php`,
    the version of the server - `"8.4.1"` -, beside `"php": ">=8.4"` in `require`: Composer then
    chooses the packages for it whatever version runs locally, and PHPStan checks the code against
    it, reporting a function of a later version as not found.
*   **Dependencies** are in `composer.json`, their versions in `composer.lock`, which
    `composer install` installs as they are. The classes are loaded by PSR-4, those of `src/` by
    `autoload`, those of `tests/` by `autoload-dev`. PHP_CodeSniffer finds the Slevomat Coding
    Standard by the plugin `dealerdirect/phpcodesniffer-composer-installer`, which `composer.json`
    allows in `config.allow-plugins`.
*   **The rule of PHPStan that agent-workflows brings** is a class of its own,
    [PatternEndRule.php](PatternEndRule.php), which [phpstan-rules.php](phpstan-rules.php),
    included by `phpstan.neon`, loads and names to PHPStan: not by PSR-4, since a managed file
    cannot add to the `autoload` of the project's `composer.json`, nor by `bootstrapFiles`, which
    PHPStan loads only after it has made its rules. It is kept to the rules of this document, and
    lies outside the paths `phpcs.xml` and `phpstan.neon` of the project name.

### What the checks hold

*   **Code is laid out by PSR-12**, which `vendor/bin/phpcbf` lays out, every file beginning with
    `declare(strict_types=1);` (`DeclareStrictTypes`). PHP_CodeSniffer reports a line of code
    longer than 100 characters, one with a string literal too, which is split; it counts no
    comment, which `scripts/wrapping.sh` checks.
*   **Silenced with the reason, and noticed once no longer needed.** A finding of PHPStan wrong for
    a case is silenced by `// @phpstan-ignore <identifier> (<reason>)` on its line or the line
    before; PHPStan reports one without its reason and one no longer needed. A finding of
    PHP_CodeSniffer is silenced by `// phpcs:ignore <sniff>.<code> -- <reason>` on the line
    before, or at the end of the line where a doc comment stands before it, never by
    `phpcs:disable` or `phpcs:ignoreFile`. PHP_CodeSniffer reports neither a silencing without its
    reason nor one no longer needed: the reviewer does.
*   **Long functions** are reported by their length, more than 100 lines between their braces
    (`FunctionLength`), and by their branches (`Generic.Metrics.CyclomaticComplexity`); one that
    was longer before the sniff was turned on carries `// phpcs:ignore` of the codes that fire at
    the end of the line that declares it, which keeps its doc comment directly above it, as
    CODING.md describes. That line may be longer than 100 characters, by its silencing alone:
    PHP_CodeSniffer offers no other place for it, and neither it nor `scripts/wrapping.sh` counts a
    comment after code.
*   **What the tools do not see.** No tool finds an exception thrown in a `catch` without the one
    it caught as its previous, a `catch` of `Throwable` below the top of a program, an exception
    thrown by a library whose doc comments do not name it, a service held in a static property, a
    public method that only its own class uses, nor a pattern of a whole value with `m`
    ([Patterns of a whole value](#patterns-of-a-whole-value)); PHPStan finds a private method no
    one uses.

## Comments and documentation

*   **Doc comments** are `/** … */` directly above every class, interface, trait and enum and
    every public method: what it does, and its errors under `@throws`
    ([Types of errors](#types-of-errors)). Its parameters and its return value are typed in the
    code; a type the code cannot say is given in the doc comment, `@param list<int> $values`,
    `@return array<string, Document>`, and PHPStan checks it.
*   **Internal comments** are `//`; `#` is not used (`PEAR.Commenting.InlineComment`).
*   **Module docs.** Every file holds one class, interface, trait or enum, as PSR-4 loads it, and
    its doc comment is the module docs, whose first sentence names its responsibility. An entry
    point begins with a comment that says what it runs, after `declare`.
*   **What PHP_CodeSniffer reports:** a class, interface, trait or enum without its doc comment
    (`PEAR.Commenting.ClassComment`), and a public method without one
    (`Squiz.Commenting.FunctionComment`), but in a test class, `<Class>Test.php`; not a method
    that is not public.

## Code structure

### Imports

A class is imported by `use` at the top of the file and written by its name, `use Shop\Store;`,
then `Store` - a class of PHP itself too, `use RuntimeException;` -, not by its namespace
imported, `use Psr\Log;` then `Log\LoggerInterface` (`ReferenceUsedNamesOnly`); a class of the
same namespace is not imported (`UseFromSameNamespace`). A function or constant of PHP is written
by its own name, `strlen($text)`, without a backslash. One
name is imported by each `use`, sorted (`DisallowGroupUse`, `AlphabeticallySortedUses`), and none
that is not used (`UnusedUses`); a name is renamed on import, `use … as …`, only where two of one
name meet in one file.

### Visibility

Properties, methods and constants are private by default; public only where another class uses
them, protected only where a class derived from it does. A class is `final` unless it is made to be
derived from.

### Small return values

A function that returns two values close to its callers returns an array of them, its shape given
in its doc comment, `@return array{Document, int}`, which PHPStan checks; its callers take it apart
where they take it, `[$document, $version] = $store->latest($id);`.

### States are types

States that carry nothing are an `enum`, and a `match` over it names every case: PHPStan reports one
that misses a case. States that carry something are a `final readonly class` each, implementing one
interface, and told apart by `instanceof`; PHPStan does not report a state missed there.

### Services are held, not fetched

*   **Constructor injection.** The constructor takes the services and keeps them, by promoted
    properties: `public function __construct(private readonly Store $store)`. None is fetched from
    a global, by `global` (`Squiz.PHP.GlobalKeyword`) or `$GLOBALS` (`phpstan-disallowed-calls`),
    from a static property or from a singleton.
*   **The logger is a service.** A class that logs takes a `LoggerInterface` and keeps it, as any
    other service ([Logging](#logging)).

### Patterns of a whole value

A pattern that checks a whole value, as [CODING.md](CODING.md#patterns-of-a-whole-value) asks,
ends in `$` with the modifier `D`, `'/^[a-z]+$/D'`, or in `\z`, and has no modifier `m`. Without
`D`, `$` matches before a line break at the end of the subject as well, and so does `\Z`:
`preg_match('/^[a-z]+$/', "abc\n")` is `1`. With `m`, `^` and `$` match at every line break, so
that one line of the value passes for all of it, and `D` does nothing.

Every other pattern without `m` that has a `$` takes `D` as well, `'/\.php$/D'`: it costs nothing,
and `$` then means the end of the subject wherever it is read, whether the pattern checks a whole
value or not. `\Z` is not used: a `$` meant to match before a line break at the end, which is
what `\Z` does, is written `(?=\n?\z)`, which says so.

PHPStan reports a pattern whose end can match before a line break (`regexp.endOfValue`): one with
a `$` that is an anchor - neither escaped nor in a character class - and neither `D` nor `m`, and
one with a `\Z`. An option `(?m)` it takes for the whole pattern, though it holds in its group
alone. It sees the patterns of the functions `preg_*` whose value it knows as a constant
string - a literal, a constant, and what is joined of them by `.` or `sprintf` -, in an array of
patterns too, and in the keys of `preg_replace_callback_array`. It does not see a pattern with a
part that is no constant, one passed as a parameter, nor one handed to a library and never to a
`preg_*` of the project, such as the pattern of a route; a constant it reports at each call that
uses it.

## Error handling

### Types of errors

*   **An interface between parts** answers an exception class of its own, derived from
    `RuntimeException` and defined beside it - `StoreException` for `Store` -, which its doc
    comments name under `@throws`. The class and its subclasses are the contract.
*   **Every method names what it throws** under `@throws` - what it throws itself, and what the
    methods it calls throw and it does not catch -, and nothing it does not throw: PHPStan reports
    either (`missingType.checkedException`, `throws.unusedType`). A caller so either catches an
    exception, translating it, or names it in turn. A `LogicException` or an `Error`, which mark a
    broken invariant, is named by no one; nor is what a test throws, since every assertion of
    PHPUnit throws.
*   **An exception of a library** is translated where the library is called, keeping it as the
    previous: `throw new StoreException('…', previous: $error);`.
*   **`catch (Throwable $error)`** is written only where errors are gathered and passed on - in an
    entry point, or at the top of a task, which logs them -, not at the boundary to
    implementations of others.
*   **No error is dropped:** PHP_CodeSniffer reports an empty `catch`, one that holds only a
    comment too (`Generic.CodeAnalysis.EmptyStatement`), and one that can never be reached
    (`DeadCatch`).
*   **Ending the program** is for the entry points alone: `exit` and `die` are reported anywhere
    else (`disallowed.entryPoint`).

### What users see

What users may see of an error is the message of an exception class of the project,
`$error->getMessage()`, decided by whoever defines the class. The entry point shows users that
message of the classes it names, and of any other error that the program failed unexpectedly; the
error with the chain of its previous ones goes to the log at debug.

## Logging

*   **Setup:** every class logs through PSR-3, by the `Psr\Log\LoggerInterface` it holds; only the
    entry points make the logger, of the implementation the project names in its `AGENTS.md`, and
    say where its records go. Nothing is printed to log: `echo`, `print`, `printf`, `vprintf`,
    `print_r`, `var_dump`, `var_export` and `error_log` are reported outside the entry points
    (`disallowed.entryPoint`).
*   **The output of a program** - what it is run for, the response of a page, and the messages its
    users see - is written by the entry point alone: by `fwrite(STDOUT, …)` and
    `fwrite(STDERR, …)` for a command, by `echo` for the web. No other file names `STDOUT` or
    `STDERR` (`disallowed.entryPoint`).
*   **Levels:** `error`, `warning`, `info` and `debug`, as CODING.md describes them; the levels of
    PSR-3 above `error` are not used. PSR-3 has no level below `debug`, so what CODING.md logs at
    trace is logged at `debug` as well.
*   **Content:** the message is constant, and what varies goes into its context:
    `$this->logger->info('document saved', ['id' => $id]);`.

## Testing

*   **Where tests live:** in `tests/`, beside `src/` and laid out as it is, one class
    `<Class>Test` for each class, derived from `TestCase`, run by PHPUnit. `phpunit.xml` fails a
    run with a warning, a notice, a deprecation or a risky test, and a test that prints is risky.
*   **Shared fixtures** are a class `<Thing>Fixtures` in `tests/` beside the tests that share it,
    with static methods that build what they need, `StoreFixtures::document('a')`; it is loaded by
    `autoload-dev`, which only the tests use.
*   **Naming:** a test is named after what it shows, as a sentence after the `test` PHPUnit asks
    for: `testADocumentSavedTwiceKeepsBothVersions`. The name is its description: the methods of
    a test need no doc comment, the class does.
*   **Assertions** are `self::assertSame(…)` and its kin, with a message as their last argument
    where the assertion alone does not say what was expected.
