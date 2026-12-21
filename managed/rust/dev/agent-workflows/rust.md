# Rust

The rules of [CODING.md](CODING.md) in their form in Rust, the same in every Rust project, each with
the lint or the script that checks it. It is read with CODING.md and follows its sections; what it
does not name holds as CODING.md says. The project names in its `AGENTS.md` what this document
leaves to it: its crates, its error types, the traits that answer a generic error after all, and its
programs, which install the subscriber of the log and write their output.

A project in Rust is a cargo workspace of one crate or of several. Its code is laid out by rustfmt
and checked by clippy, with Rust 1.81 or later, for the `#[expect]` the rules below write.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The tests | `cargo test --workspace` | no - they are run before every report |
| The layout of the code | `cargo fmt --all --check` | yes, when code or its configuration is part of the commit |
| The linter | `cargo clippy --workspace --all-targets --quiet -- -D warnings` | yes, when code or its configuration is part of the commit |
| The order of the imports | `scripts/import-blocks.sh` | yes, on the Rust files the commit adds or changes |
| The tuple bindings | `scripts/tuple-bindings.sh` | yes, on the Rust files the commit adds or changes |

The project names these in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-rust` runs them. `-D warnings` turns the warnings of the lints below into
errors, so that a commit with one is refused.

### The configuration

The configuration is three files of the project at the top of the workspace. Its `Cargo.toml` turns
the lints on, `clippy.toml` sets them, and `rustfmt.toml` sets rustfmt. They are the project's own
files, since cargo reads the lints from no other file, and clippy and rustfmt read one file each,
which extends no other. The `Cargo.toml` of the workspace holds at least:

```toml
[workspace.lints.rust]
# Nothing `pub` that its crate's root cannot reach: `pub(crate)` by default.
unreachable_pub = "warn"
# Every public item and every crate is documented.
missing_docs = "warn"

[workspace.lints.clippy]
# Cloning an Arc or Rc says so: Arc::clone(&value).
clone_on_ref_ptr = "warn"
# Rules of rust.md a lint checks, and no debugging output or unfinished code; clippy.toml allows
# unwrapping and printing in tests.
unwrap_used = "warn"
expect_used = "warn"
print_stdout = "warn"
print_stderr = "warn"
dbg_macro = "warn"
todo = "warn"
allow_attributes = "warn"
allow_attributes_without_reason = "warn"
# No function longer than 100 lines.
too_many_lines = "warn"
# Imported by name, or a function called by its module; never a longer path. clippy.toml allows two
# segments.
absolute_paths = "warn"
```

and `clippy.toml` holds at least:

```toml
# Tests may unwrap, expect and print: a test that fails on them fails as it should.
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-print-in-tests = true

# A path of two segments - a function called by its module, `time::sleep` after `use tokio::time;` -
# is what the import rule allows; a longer one is imported (rust.md, "Imports").
absolute-paths-max-segments = 2
```

and `rustfmt.toml` holds at least:

```toml
# A call, a literal or a chain stays on one line as long as it fits within the width of 100
# characters, as wide as comments are wrapped, rather than within a smaller width of its own.
use_small_heuristics = "Max"
```

*   **The project adds, and never removes.** A lint or a setting of its own is added to these files.
    None of the above is left out, set to `allow` or weakened, and `max_width` of rustfmt stays at
    100. No crate has a `clippy.toml` or a `rustfmt.toml` of its own, which would take the place of
    the one at the top for it.
*   **Every crate takes the lints of the workspace** by `[lints] workspace = true` in its
    `Cargo.toml`. A crate without it builds as well, but escapes the lints. It takes `version`,
    `edition` and `license` from `[workspace.package]` the same way (`version.workspace = true`),
    and states none of them itself.
*   **Dependencies are declared once,** in `[workspace.dependencies]`, a dependency on another crate
    of the workspace too. Each is declared there with its version, with `default-features = false`
    if any crate needs it, and with the features every crate using it needs. A crate names it with
    `workspace = true` and adds only its own features and `optional`. A version is raised there, for
    all crates at once.

### What the checks hold

*   **Code is laid out by rustfmt.** rustfmt keeps code within 100 characters but breaks no string
    literal, so a line with one may be longer. It leaves comments as written, and the inside of a
    macro call it cannot parse, such as `matches!` with a guard, `tokio::select!` or a
    `macro_rules!` of the project: their layout is the author's, as CODING.md says.
*   **Silenced with the reason.** A lint wrong for a case is silenced on the item by
    `#[expect(clippy::…, reason = "…")]`, never by `allow` (`allow_attributes`,
    `allow_attributes_without_reason`).
*   **What lints do not see.** `unreachable_pub` checks only part of the rule of visibility. It does
    not find a `pub` item in a public module that only its own crate uses, nor a `pub(crate)` item
    that only its own module uses.
*   **Long functions.** `too_many_lines` warns of a function longer than 100 lines. One that was
    over the limit before the project took up the lint carries
    `#[expect(clippy::too_many_lines, reason = "…")]`, as CODING.md describes.
    `cognitive_complexity` is not on, since it counts what macros such as those of logging expand
    to, which differs with the features a build enables.

## Comments and documentation

*   **Doc comments** are `///`, on every public type, trait, function and method.
*   **Internal comments** are `//`.
*   **Module docs** are `//!` at the top of every module, and of every crate: a library, a program,
    an example, an integration test.
*   **`missing_docs`** reports an item its crate exports without a doc comment, and a crate without
    `//!`, but not an item of a module that is not public.
*   **A dash in a doc comment** is found by `scripts/wrapping.sh`, not by clippy, whose
    `doc_lazy_continuation` finds one only where a line follows it in the same paragraph.

## Code structure

### Imports

A type, trait or function used by name is imported with `use` and written by its name, as CODING.md
says: `impl Stored for Skill`, not `impl crate::store::Stored for Skill`. A path of two segments is
written where its first says where something comes from:

*   **A function or macro by its crate or module**, so that the call says where it lives:
    `tokio::spawn(…)`, `serde_json::json!(…)`, or `time::sleep(…)` after `use tokio::time;`.
*   **A type by its module where the module names its kind:** `fmt::Formatter` and `fmt::Display` in
    an implementation of `Display`, `mpsc::Sender` beside `broadcast::Sender`.
*   **Two items of one name in one module,** such as `sync::Mutex` beside tokio's `Mutex`: one is
    written by its module, or renamed on import. Two modules of one name are told apart by renaming
    one after where it comes from: `use std::fs as std_fs;` beside `tokio::fs`.
*   **The derive of `thiserror`**, `#[derive(Debug, thiserror::Error)]`, since an imported `Error`
    would stand beside `std::error::Error` and `anyhow::Error`, which many of the same modules use.

A longer path is written only where no import can serve: inside a `macro_rules!`, which expands in
other modules and writes `$crate::…`. Clippy reports a longer path (`absolute_paths`).

A module begins with its `mod` declarations, then its re-exports (`pub use`), then its private
imports, in a `mod tests` as at the top of a file. The private imports stand in one block without
blank lines, which rustfmt sorts. The re-exports are a block of their own, set apart by a blank
line, since rustfmt would sort them in among the imports. The imports are not grouped by origin:
rustfmt keeps groups only as they are written, the option that would keep them (`group_imports`) is
unstable, and an import added by a tool lands in its place only where there is one block for rustfmt
to sort. `scripts/import-blocks.sh` checks the order and the one block, in a function too.

### Visibility

An item is `pub(crate)` by default, or narrower. It is `pub` only where another crate uses it,
through its crate's root. Rust reports a `pub` item the root cannot reach (`unreachable_pub`).

### Small return values

A function close to its callers returns two values as a tuple, and the caller names the parts where
it takes them apart.

A tuple made on the spot to be taken apart again binds values that belong together: values of one
kind in one role (`let (alice, bob) = (UserId::new(), UserId::new());`), the parts of one thing, or
what is cloned to go into a closure together. It reads as one statement, so it stays on one line of
at most 100 characters, the indentation counted. Values of different kinds that merely begin at the
same place get a `let` each, as does every binding that does not fit on one line. The rule is not
about a `let … else` with a tuple on its right, which matches a pattern. `scripts/tuple-bindings.sh`
checks the length, and the reviewer judges whether the values belong together.

### States are types

States are an `enum` whose variants hold what belongs to them, and the compiler checks a `match`
over it.

### Services are held, not fetched

*   **Constructor injection.** `new` takes the services and stores them as fields, as
    `Arc<dyn Trait>` where the implementation is chosen at run time and the type lives in a task.
    None sits in a global (`static`, `OnceLock`).
*   **Accessors lend.** An accessor returns `&Arc<dyn …>` or `&dyn …`. Whoever keeps the service
    clones it.

### Cloning shared pointers

An `Arc` or `Rc` is cloned by `Arc::clone(&value)`, which says that only a reference count goes up,
never by `value.clone()`, which reads the same as a deep copy (`clone_on_ref_ptr`). From an accessor
that lends `&Arc<…>`, it is `Arc::clone(holder.store())`. A clone is made only where an owner is
needed: a field, a task, a value moved elsewhere. A call that only uses the value borrows it. An
`Arc<Concrete>` that becomes an `Arc<dyn Trait>` where it is passed names its type,
`Arc::<MemoryStore>::clone(&store)`, since the type cannot be inferred from the place it goes.

## Error handling

### Types of errors

*   A trait that is an interface between parts answers an error type of its own: an `enum` derived
    with `thiserror`, never `anyhow`, but for the traits the project's `AGENTS.md` names. The
    compiler makes every implementation translate into it. Context that `anyhow` would attach with
    `.context(…)` becomes a variant of the type.
*   An error of a library becomes a variant of the error type, its cause kept as its `#[source]` or
    `#[from]`.
*   `anyhow::Result` is the generic error type, used only where errors are gathered and passed on,
    as CODING.md says.
*   No `unwrap()` or `expect()` outside tests (`unwrap_used`, `expect_used`): an error is passed on
    with `?` or handled.

## Asynchronous code

A project that is asynchronous uses tokio. Its asynchronous code uses the primitives of tokio
(`Mutex`, `RwLock`, `mpsc`, …) rather than those of `std`, and is tested with `#[tokio::test]`. A
trait with asynchronous methods uses `#[async_trait]` where it has to be object-safe, or where the
code around it already does.

## Logging

*   **Setup:** every crate logs through `tracing`, never through `log` or `println!`. Clippy reports
    printing and `dbg!` (`print_stdout`, `print_stderr`, `dbg_macro`). Records of dependencies that
    still use `log` are forwarded into `tracing`. No crate but the programs installs a subscriber,
    and they do it in one place.
*   **The output of a program** is what it is run for and the messages its users see. The program
    alone writes it, with `writeln!` to `io::stdout().lock()` or `io::stderr().lock()`, which clippy
    does not report as printing. No library crate writes there.
*   **Levels:** `error!`, `warn!`, `info!`, `debug!` and `trace!`, as CODING.md describes them.
*   **Content:** ids that tie records together are fields of a span.

## Testing

*   **Unit tests** are in a `mod tests` at the bottom of the file, guarded by `#[cfg(test)]`.
    **Integration tests** are in the `tests/` directory of their crate, or in `examples/` where they
    serve as documentation.
*   **Shared fixtures** are in a `testing` module of the module whose things they build, such as
    `session::testing`. It is `#[cfg(test)] pub(crate)` while only the crate's own tests use it, and
    `#[cfg(any(test, feature = "test-support"))] pub` once the tests of another crate do. What it
    adds to a type for tests is named apart from the type's own interface, and widens nothing
    outside `test-support`. A test writes only what it differs in beside what the `testing` module
    makes: `Personality { kind, ..make_personality("remote") }`.
*   **Test code may unwrap, expect and print**, which `clippy.toml` allows in tests. Test code
    outside `#[cfg(test)]`, such as a `testing` module of `test-support` or the helpers of an
    integration test, says so at its top with
    `#![expect(clippy::unwrap_used, …, reason = "test code: …")]`. In `#[cfg(test)]`, the same
    attribute comes out unfulfilled.
*   **Assertions** are `assert!` and `assert_eq!`, with a message where the assertion alone does not
    say what was expected.
