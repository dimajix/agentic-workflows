# Go

The rules of [CODING.md](CODING.md) in their form in Go, the same in every Go project, each with the
lint that checks it. It is read with CODING.md, whose sections it follows; what is not named here
holds as CODING.md says. The project names in its `AGENTS.md` what this document leaves to it: its
packages, its programs, the error values and types of its interfaces, the interfaces that answer
errors they name none of after all, the version of golangci-lint it is checked with.

A project in Go is one Go module at the top of the repository, with Go 1.21 or later, whose
`log/slog` the rules below write. Its code is laid out and checked by golangci-lint 2 - the
settings below are tried with 2.11 -, installed as its binary, as golangci-lint recommends, not as
a tool of the module: `go tool` would build it with the local version of Go.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The tests | `go test ./...` | no - they are run before every report |
| The layout of the code and the linter | `golangci-lint run` | yes, when code or its configuration is part of the commit |

The project names these in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-go` runs golangci-lint, which runs the formatters with the linters: a
file laid out otherwise is a finding of its formatter, and `golangci-lint fmt` lays it out.

### The configuration

The formatters and the linters are set in `.golangci.yml` at the top of the repository, a file of
the project: golangci-lint reads one file, which extends no other. It holds at least, with the path
of the module in place of `<module>`:

```yaml
version: "2"

linters:
  # The linters of golangci-lint's standard set stay on: errcheck, govet, ineffassign, staticcheck
  # and unused.
  enable:
    - errorlint
    - exhaustive
    - forbidigo
    - funlen
    - gochecknoglobals
    - gochecknoinits
    - gochecksumtype
    - gocyclo
    - nolintlint
    - revive
    - sloglint
    - testpackage
    - wrapcheck
  settings:
    # Functions that do more than one thing are split: by their length and by their branches.
    funlen:
      lines: 100
      statements: 50
    gocyclo:
      min-complexity: 10
    # A silencing names its linter and its reason, and is reported once no longer needed.
    nolintlint:
      require-explanation: true
      require-specific: true
    # Nothing is printed to log, and only the programs end, write their output and set up the log.
    forbidigo:
      analyze-types: true
      forbid:
        - pattern: ^fmt\.Print
        - pattern: ^print(ln)?$
        - pattern: ^log\.
          pkg: ^log$
        - pattern: ^os\.(Exit|Stdout|Stderr)$
    # A type switch over the states of an interface names every one, a default case or not.
    gochecksumtype:
      default-signifies-exhaustive: false
    # A logger is held, a message is constant, and what varies goes into its attributes.
    sloglint:
      no-global: all
      context: scope
      static-msg: true
    # Every test is in a package of its own, export_test.go included.
    testpackage:
      skip-regexp: ^$
    # The errors of the project's own packages are already its own.
    wrapcheck:
      ignore-package-globs:
        - <module>
        - <module>/*
  exclusions:
    rules:
      # The programs, as go.md says.
      - path: ^cmd/
        linters:
          - forbidigo

formatters:
  # gci keeps the imports in two blocks, by its default: the standard library, then the others.
  enable:
    - gci
    - gofmt
    - golines
  settings:
    # Code is kept within 100 characters, a tab counted as one, as scripts/wrapping.sh counts.
    golines:
      max-len: 100
      tab-len: 1
```

*   **The project adds, and never removes.** A linter or a setting of its own is added to this
    file; none of the above is left out, disabled or weakened, and `linters.default` stays the
    standard set. An exclusion of its own names its path, its linters and the reason in a comment
    above it.
*   **The programs** are the packages `main` under `cmd/<name>/`, the one place excepted from
    `forbidigo`: they alone end the program, set up the log and write to standard output and
    standard error - the output of the program and the messages users see ([Logging](#logging)).
    The exception lifts every ban of `forbidigo` there: a program prints nothing to log even so.
*   **Dependencies** are in `go.mod` and `go.sum`, kept by `go mod tidy`.

### What the checks hold

*   **Code is laid out by gofmt, gci and golines.** golines keeps code within 100 characters, a tab
    counted as one character as `scripts/wrapping.sh` counts it, but breaks no string literal: a
    line with one may be longer. It leaves comments as they are written, and their layout is the
    author's; `scripts/wrapping.sh` checks them.
*   **Silenced with the reason, and noticed once no longer needed.** A lint wrong for a case is
    silenced with `//nolint:<linter> // <reason>`, at the end of the line it is reported on, or on
    a line of its own at the end of the doc comment of a declaration, for all of it; `nolintlint`
    reports one without its linter or its reason, and one that is no longer needed.
*   **Long functions** are reported by their length, more than 100 lines or 50 statements
    (`funlen`), and by their branches (`gocyclo`); one that was longer before the lint was turned on
    carries `//nolint:funlen,gocyclo // <reason>`, of the linters that fire, as CODING.md describes.
*   **Not every finding at once.** golangci-lint shows one finding of each line, and three of one
    text; `golangci-lint run --max-same-issues 0` shows all of one text, and the next finding of a
    line shows once the first is fixed.
*   **What lints do not see.** `unused` finds what is not exported and not used; not an exported
    name that only its own package uses.

## Comments and documentation

*   **Doc comments** are `//` comments directly above every exported name, beginning with the name:
    `// Load reads the document of id.` What it returns and which errors it answers are said in
    its sentences, since Go has no sections for them.
*   **Internal comments** are `//`.
*   **Module docs** are the comment of the package, above its `package` clause in one of its files -
    `doc.go`, where it is long -, beginning `// Package store` for a library, and for a program
    with its name: `// Shop runs the shop.`
*   **What revive reports:** an exported name without a doc comment, or one that does not begin
    with the name (`exported`), and a package without its comment (`package-comments`); not a name
    that is not exported.

## Code structure

### Imports

What another package offers is written with the name of its package, `store.New(…)`,
`store.Document`: Go has no other way but dot imports, and its package says where it comes from,
the form CODING.md allows. Dot imports are not used (revive: `dot-imports`). A package is renamed
on import only where two packages of one name meet in one file: `mathrand "math/rand"` beside
`crypto/rand`. The imports stand in two blocks, the standard library first, the others after it,
each sorted (gci).

### Visibility

A name is unexported by default; exported only where another package uses it. A package that only
the module itself uses is under `internal/`, so that no other module can import it.

### Small return values

A function that returns two values close to its callers returns them both, `(Document, error)` or
`(int, int)`, and its callers name them where they take them.

### States are types

States that carry nothing are a type of their own with a constant each, `type State int` and
`iota`; `exhaustive` reports a `switch` over it that misses one. States that carry something are a
type each, joined by an interface with an unexported method, which is marked `//sumtype:decl` in its
doc comment; `gochecksumtype` reports a type switch over it that misses one, and needs the mark to
know it. Either reports a switch that misses one even where it has a `default` case, so that a
state added later is not taken by it unnoticed.

### Services are held, not fetched

*   **Constructor injection.** A constructor `New…` takes the services and keeps them as fields,
    as an interface where the implementation is chosen at run time. None sits in a variable of its
    package, and no `init` sets one up (`gochecknoglobals`, `gochecknoinits`); an error value made
    by `errors.New` is the variable of a package allowed.
*   **The logger is a service.** A type that logs takes a `*slog.Logger` and keeps it, as any
    other service ([Logging](#logging)).

## Error handling

### Types of errors

*   **An interface between parts** answers the error values (`var ErrNotFound = errors.New(…)`)
    and error types (`type RefusedError struct`) of its package, which its doc comments name: the
    signature says `error`, and these are the contract. A caller tells them apart by `errors.Is`
    and `errors.As`, never by `==` or a type assertion (`errorlint`), so that a wrapped error is
    found.
*   **An error of another package** is wrapped where it is returned, into an error of the
    package or with `fmt.Errorf("loading %s: %w", id, err)`, keeping its cause (`wrapcheck`);
    the errors of the project's own packages are passed on as they are.
*   **No error is dropped:** errcheck reports a call whose error is not checked.
*   **Ending the program** is for broken invariants alone, by `panic`; an expected failure is an
    error. `os.Exit` is called in the programs alone (`forbidigo`).

### What users see

What users may see of an error is the message of an error type or value of the project,
`err.Error()`, decided by whoever defines it. A program shows users that message of the errors it
names, by `errors.As` and `errors.Is`, and of any other error that it failed unexpectedly; the whole
chain goes to the log at `Debug`.

## Concurrency

A function that blocks, waits or calls out takes a `context.Context` as its first parameter, `ctx`
(revive: `context-as-argument`), and passes it on. A goroutine is started by whoever waits for its
end.

## Logging

*   **Setup:** every package logs through `log/slog`, by the `*slog.Logger` its type holds; never
    by `fmt.Print…`, `print` or the package `log`, and not by the functions of `slog` itself,
    which log by a global logger (`forbidigo`, sloglint: `no-global`). Only the programs make a
    logger and its handler, in one place, and hand it to the constructors.
*   **The output of a program** - what it is run for, and the messages its users see - is written
    by the program alone, with `fmt.Fprintln(os.Stdout, …)` or `fmt.Fprintln(os.Stderr, …)`,
    whose error is handled as any other (errcheck); no other package names `os.Stdout` or
    `os.Stderr` (`forbidigo`).
*   **Levels:** `Error`, `Warn`, `Info` and `Debug`, as CODING.md describes them. slog has no level
    below `Debug`, so what CODING.md logs at trace is logged at `Debug` as well.
*   **Content:** the message is constant, and what varies goes into its attributes:
    `logger.InfoContext(ctx, "document saved", "id", id)` (sloglint: `static-msg`). Where a context
    is at hand, the method of the level that takes it is called (sloglint: `context`), so that the
    handler can add the ids the context carries.

## Testing

*   **Where tests live:** in `<file>_test.go` beside the code, in the package `<name>_test`, so
    that they use what the package offers its callers (`testpackage`). There is no
    `export_test.go`, which would open the package for its tests. A program's package `main`,
    which `testpackage` leaves out, holds nothing worth a test beside its wiring.
*   **Shared fixtures** are in a package of their own beside the package whose things they build,
    `<name>test` - `storetest`, as `net/http/httptest` -, which no code but tests imports.
*   **Naming:** a test is named after what it shows, as a sentence after the `Test` Go asks for:
    `TestADocumentSavedTwiceKeepsBothVersions`; the cases of a table are named the same way, in
    `t.Run("a document saved twice keeps both versions", …)`.
*   **Assertions** use the standard library alone, and say what was expected:
    `t.Errorf("Larger(1, 2) = %d, want 2", got)`, and `t.Fatalf` where the test cannot go on. A
    helper of tests calls `t.Helper()` first, so that a failure names the line of the test.
