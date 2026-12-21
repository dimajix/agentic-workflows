# Coding Guidelines

The general rules for code, the same in every project and written for any language. A rule that
depends on the language takes its form in the document of the project's *language module* beside
this one, such as `python.md`, or in its `AGENTS.md` for a language without a module. The
`AGENTS.md` of a project names its language, its own rules and the commands of its
[checks](#checks). A rule of one subject lives with the document on it. The principles of design are
in [WORKFLOW.md](WORKFLOW.md#design-principles).

## Rules for every change

The rules most often missed. Every change is checked against them, rule by rule, before it is
reported.

*   What you use is imported at the top of the module and written by its name, also for a single use
    and in a test ([Imports](#imports)).
*   Every module begins with its description, whose first sentence names its responsibility
    ([Comments and documentation](#comments-and-documentation)).
*   Errors are handled or passed on, never ignored, and an expected failure never ends the program
    ([Error handling](#error-handling)).
*   An interface between parts answers an error type of its own, not a generic one
    ([Types of errors](#types-of-errors)).
*   Error messages name what failed, never a secret value, and a file path only where nobody but who
    runs the program reads them ([Messages name what failed](#messages-name-what-failed)).
*   Log through the project's logging library, never by printing; message content only at the most
    detailed level, credentials never ([Logging](#logging)).
*   A type takes the services it uses when it is made and keeps them
    ([Services are held, not fetched](#services-are-held-not-fetched)).
*   Prose in comments and Markdown wraps at 100 characters, and no line of it starts with a dash
    (`scripts/wrapping.sh`).
*   Comments say what holds, never an issue number or history
    ([Comments and documentation](#comments-and-documentation)).
*   A change comes with its tests, which use what the code offers its callers ([Testing](#testing)).
*   Every [check](#checks) passes.

## Checks

A rule a tool can check is checked by one, and never by hand. Every check passes before a change is
reported. The `AGENTS.md` of a project names its checks (the tests, the formatter, the linter, the
wrapping of prose and any of its own), each with its command and whether the pre-commit hook runs
it.

The pre-commit hook in `.githooks` runs once a clone enables it, as the head of
`.githooks/pre-commit` says. Each of its checks is an executable part of its own in
`.githooks/pre-commit.d`, run in the order of the names. The parts of agent-workflows and its
modules are managed files (`40-python`); a project adds its own (`50-checks`). Paths reach a check
whole, never split at white space: a part of the hook passes them separated by NUL, and a script
that lists paths itself reads them from git with `core.quotePath=false`.

*   **The formatter lays out the code,** with the settings of its configuration file, never by hand.
    What it leaves as written is laid out by the author within 100 characters, as the formatter
    would.
*   **The linter stays silent.** A lint wrong for a case is silenced on that item alone, with the
    reason, in the form that is noticed once the lint no longer fires, where the language offers one
    (`#[expect(…, reason = "…")]` in Rust).
*   **The configuration of the linter turns on the lints** that check rules of this document, and
    the rule names its lint.
*   **A long function is split, not silenced:** a function longer than a screen, or of many
    branches, does more than one thing. Only a function that was over the limit before the project
    took up the lint is silenced, grows no further, and loses its silencing once it is under the
    limit. These silencings are the list of what is still to be simplified, and it only gets
    shorter.

## Comments and documentation

*   **Doc comments** document the public interface (types, functions, methods). Their first sentence
    says what it does and stands alone, and what follows says only what the signature does not: a
    parameter, a return value or an error where its name and type do not say it. A doc comment
    longer than its code says that its concept is not clear.
*   **Internal comments** say *why* something is done where the code would look wrong without it,
    not what it does.
*   **Comments say what holds:** no issue number, no history, no caller and no use case.
*   **Module docs:** every module begins with its description. Its first sentence names the module's
    one responsibility, without "and also" ([one owner per concern](WORKFLOW.md#design-principles));
    details follow. A change after which that sentence no longer holds is a
    [finding](WORKFLOW.md#findings). A module without such a sentence gets it when its content
    changes anyway; a mechanical change across many modules (a lint's fix, a rename) does not count.
*   **Plain sentences,** in comments as in documents: one statement per sentence, its main clause
    first, where only a condition may go before it. No aside between dashes, and a list in place of
    a chain of semicolons.
*   **Consistency:** mirror the comment frequency and style of the module you edit.
*   **Prose wraps at 100 characters,** in comments and in the Markdown documents that
    `scripts/wrapping.sh` names. Headings, table rows, code blocks and links that do not fit stay on
    one line; a field line such as `**Status:**` keeps a line of its own. Older comments are
    rewrapped only when they are changed anyway.
*   **No line of prose starts with a dash,** in comments as in Markdown: a renderer and a reader
    take it for a list item, and the sentence breaks apart. Wrap so that the dash ends the line
    before.
*   **`scripts/wrapping.sh` alone checks both,** in the Markdown documents and the comments of the
    source files it knows, never another tool: other tools count bytes or know no exceptions. Its
    head and that of `scripts/comments.awk` say what it reads as a list and as a comment.
*   **A file of others,** taken as its project publishes it, is never rewrapped. It is marked
    `linguist-vendored` in `.gitattributes` (`public/assets/vendor/** linguist-vendored`), and
    `scripts/wrapping.sh` passes over it.

### What goes where

What is known about the code has three places, each kept by whoever changes what it describes:

*   **The documents in `dev/`** explain what the code does not show: the concepts and their owners,
    the rules (invariants, orders, who checks what, what is never done and why), and how the parts
    fit together. They name a type or method where a reader needs the name to find the code, not
    what it does in detail. They say what holds, not how it came to be, and are read before every
    piece of work on their subject, so every line of them costs every reader.
*   **Doc comments and module docs** hold what one type, function or module does in detail: its
    variants, fields, steps and their order, errors and constants. They change and are reviewed with
    the code.
*   **Issues** hold how something came to be: the options weighed and why one was chosen. A document
    links an issue only where a rule would otherwise look wrong or arbitrary and the issue says why.

A change updates the document on its subject where it changes a concept, a rule or how the parts fit
together, and only the doc comments where it changes how something is done; a rule it states is kept
as [the rulebook](WORKFLOW.md#the-rulebook) says.

## Code structure

### Imports

A type, function or module used by name is imported at the top of the module and written by its
name, not its path, also when that touches the import block for a single use. A function may be
called by its module where the module says where it comes from (`time.sleep`, `strings.Cut`). Two
things of one name in one module are told apart by their modules, or one is renamed on import.

### Small return values

A function that returns two values, called from a few places close to it (in its module or
package, not a public interface), returns a tuple or several values, not a type made for it, which
is one more name to read and keep. A type is worth it once the value has a meaning of its own: it
has methods, travels further than its caller, is stored or serialized, has more than two parts, or
has parts of one type that could be swapped unnoticed.

### States are types

Fields that make sense only in certain combinations (a field set exactly when another has a certain
value) become one type whose variants hold what belongs to them: an enum, a sum type, a class per
state. A state that cannot be represented needs no check at its callers. A boolean parameter that
switches a function between two behaviours becomes two functions, or an enum that names the
behaviours. A `match` is no multiplexer: one that dispatches on a name or a kind to functions
different in themselves becomes a type or an implementation per case.

### Services are held, not fetched

A type takes the services it works with (stores, clients, the configuration it reads) when it is
made, and keeps them as fields:

*   **Constructor injection.** None is fetched again at every use, and none sits in a global, which
    would hide the dependency and tie every test to one instance.
*   **It holds what it uses:** the services themselves, not an object that reaches all of them.
    Services that go together travel as a small context of exactly those.
*   **Nothing beside its owner.** A service is not passed into a function beside an object that
    holds it; the function becomes a method of that object, or takes the object.

### Patterns of a whole value

A regular expression that checks a whole value (a slug, a name, a number written as text) is
anchored at the beginning of the value and at its very end, never at a line break. A value that
passes with a line break carries it on into a path, a header or a query. Where a language's `$`
matches before a final line break, or a tool checks its input line by line, the document of the
language module names the form the rule takes.

## Error handling

Errors carry what failed, and only what may be shown goes to users.

### Types of errors

*   **An interface between parts** (a trait, an abstract class, an interface type) answers an error
    type of its own: its implementers are not fixed, and its caller has to tell the errors apart.
    The type is the contract of what the caller can distinguish, such as what may be shown, a
    refusal, a failure of a backend.
*   **An error of a library** is translated where the library is called, into the error type of the
    interface, keeping its cause.
*   **A generic error type,** or one that wraps any error, is used only where errors are gathered
    and passed on (at the top of a program or a task, which logs them), not at the boundary to
    implementations of others. An interface that answers one after all, since its only caller is the
    top of a program or of a task and logs its errors whole, is named as an exception where the rule
    takes its form for the project. So "its caller only logs it" is no excuse for the next one.
*   **An expected failure** never ends the program and is never dropped silently: it is passed on or
    handled. Ending the program is for broken invariants alone.

### Messages name what failed

*   An error of configuration names the setting and where it is set.
*   An error of a remote system names the endpoint, without credentials, query or fragment, and the
    chain of its causes.
*   Messages never contain a secret value: they may be shown to users and are logged.
*   Messages name no file path, which tells others than who runs the program about its machine.
    Where only who runs the program on their own machine reads a message (a tool run there, the
    errors of reading the configuration at startup), it names the file that failed. The project
    names in its `AGENTS.md` where it does so.

### What users see

What users may see of an error is decided by whoever defines the error type, in one place each, not
by each caller. Anything else stays in the log.

### Rolling back

An operation that stored something and then fails part of the way is rolled back: what it stored is
set back, and its caller gets the error. What cannot be set back is logged.

## Logging

*   **One library:** every part logs through one logging library, and nothing prints to standard
    output or standard error to log. Libraries never configure where logs go; the program does, in
    one place.
*   **Levels:** `error` only for failures that abort an operation, `warn` for degraded but
    continuing operation, `info` for lifecycle transitions (starting, stopping, creating, deleting),
    `debug` for per-event detail. What happens once per request or store operation is `debug` at
    most, anything more frequent `trace`.
*   **Content:** the content of messages, documents and requests only at the most detailed level;
    ids, kinds and sizes at `debug` and above; credentials, tokens and cookies never. Ids that tie
    records together belong in the context of a record (a span, a structured field), not in every
    message.

## Testing

A test uses what the code offers its callers. One that needs an internal (a field or method made
visible for it, beyond what a module offers for tests) shows a wrong cut: it is a
[finding](WORKFLOW.md#findings), and no visibility is widened for it.

*   **Shared fixtures,** used by the tests of several modules, live in one place, offered by the
    module whose things they build and named apart from its own interface. A test builds what it
    needs as the code does, from defaults, and writes only what it differs in.
*   **Naming:** a test is named after what it shows, as a sentence of about ten words at most:
    `a_document_saved_twice_keeps_both_versions`.
*   **Assertions** say what was expected, in their message where the assertion alone does not.
*   **No test skips itself.** A test that needs something outside the code (a database, a service,
    an environment) expects it there and fails without it: a test that skips itself hides that
    nothing was checked.
