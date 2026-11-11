# 04 — A language module for Go

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** A project in Go has no language module: the rules of CODING.md have no form in Go, and no part of the hook runs its formatter and linter.

## The problem

agent-workflows has language modules for Python and Rust (issue 02): a document that gives each
rule of `CODING.md` its form in the language, with the lint that checks it, the managed
configuration where the project's own can extend it, and a part of the pre-commit hook that runs
the formatter and the linter. A project in Go has none of this. Its `AGENTS.md` would have to write
the rules of Go itself, as every other Go project would again, and the checks of its hook would be
its own `50-checks`.

## Why it matters

The rules that are the same for every project in one language belong in one place, kept in step
from here, for the reason issue 02 gives for every shared rule: a rule improved in one project
reaches the others only through agent-workflows.

## Considerations

**The tools.** `gofmt` lays out the code; `go vet` and the linters gathered by golangci-lint
(staticcheck, revive and many more) check it. golangci-lint v2 runs both: `golangci-lint fmt` the
formatters, `golangci-lint run` the linters, in one configuration file. It is the closest to what
ruff is for Python and clippy for Rust, and the module is built on it.

**Whose configuration.** golangci-lint reads one file, `.golangci.yml` (or `.yaml`, `.toml`,
`.json`), found from the directory of the first path it analyses upwards; its documentation names
no option by which one file extends another. By the principle of issue 02 - a configuration is
managed only where the project's own can extend it -, `.golangci.yml` is the project's, and the
document of the module names the lines it holds at least, as `rust.md` does for `clippy.toml`.

**How golangci-lint is installed.** Its documentation recommends the binary and advises against
`go install` and `go tool`, since these build it with the local version of Go. The other way would
pin its version in `go.mod` as a tool (`go tool golangci-lint`), as uv pins ruff in `uv.lock`.
The module follows the recommendation unless the maintainer decides otherwise; the hook then
expects `golangci-lint` on the path, as `40-rust` expects cargo.

**The rules in Go.** A first mapping of the sections of `CODING.md`, each with the lint that would
check it, to be tried with the tools:

*   **Long functions:** `funlen`, and `gocognit` for branches; silenced by
    `//nolint:funlen // <reason>`, which `nolintlint` requires to name its linter and its reason,
    and reports once no longer needed.
*   **Doc comments and module docs:** the doc comments of godoc, beginning with the name they
    document, and a package comment for every package (`revive`: `exported`, `package-comments`).
    `scripts/wrapping.sh` already knows the comments of `.go` files.
*   **Imports:** a package is imported and its functions called by it, as CODING.md allows
    (`fmt.Println`); no dot imports; renamed only where two packages share a name. The order and
    the groups by `gofmt` and `goimports` or `gci`.
*   **Visibility:** unexported by default; `internal/` for what only the module uses.
*   **States are types:** Go has no sum types: an enum of constants checked by `exhaustive`, and
    states that carry something as a sealed interface told apart by a type switch
    (`gochecksumtype`).
*   **Services are held, not fetched:** a constructor `New…` takes them as fields; no variables of
    a package and no `init` (`gochecknoglobals`, `gochecknoinits`).
*   **Errors:** an interface answers error values and types of its package; an error of another
    package is wrapped with `%w` where it is returned (`wrapcheck`), compared by `errors.Is` and
    `errors.As` (`errorlint`), and never dropped (`errcheck`); no `panic` for an expected failure.
*   **Logging:** `log/slog`, never `fmt.Print…` or `log` to log, and `os.Exit` in `main` alone
    (`forbidigo`, `sloglint`).
*   **Testing:** tests beside the code in `_test.go`, in the package `<name>_test`, so that they
    use what the package offers its callers (`testpackage`); shared fixtures in a package of their
    own, as `net/http/httptest` is.

Still open, beyond the installation:

*   **Is there a Go project to start from?** The modules of Python and Rust were written from the
    configurations of projects in use; one of Go would be the first source to weigh.
*   **The width of the code.** `gofmt` does not limit the length of a line. Either the formatter
    `golines` keeps code within 100 characters, or the lint `lll` reports a longer line, or the
    width of code stays the author's.
*   **Assertions:** the standard library alone (`t.Errorf("got …, want …")`), or a library such as
    testify.
*   **The tests of this repository** try what a project gets with the tools it is written for, so
    they need Go and golangci-lint where they run.

## Done when

The module `go` is in `managed/go/`: its document `dev/agent-workflows/go.md`, which follows the
sections of `CODING.md` as `rust.md` does and names the lines `.golangci.yml` holds at least, and
the part of the hook `.githooks/pre-commit.d/40-go`. `bin/agent-workflows` installs it, the skill
`setup` offers it, `README.md` and `dev/ARCHITECTURE.md` name it, and the tests try its hook and
its settings with Go and golangci-lint in a project of their own.

## History

**2026-11-11.** Opened at the maintainer's request, after the modules of Python and Rust (issue 02).

**2026-11-11.** The maintainer decided: there is no Go project to start from; golangci-lint is
installed as its binary; `golines` keeps code within 100 characters; assertions use the standard
library alone. Built on the branch `issue-04-go-language-module`, tried with Go 1.26 and
golangci-lint 2.11.3. Trying the tools changed the first mapping in five points:

*   `golines` counts a tab as one character (`tab-len: 1`), as `scripts/wrapping.sh` counts it;
    by its default, a line of code indented by tabs would be held to a width other than its
    comments.
*   `testpackage` skips no file (`skip-regexp: ^$`): by its default it lets `export_test.go` open
    a package for its tests.
*   `wrapcheck` passes over the errors of the project's own packages (`ignore-package-globs`): by
    its default it asks for an error of an interface of the same package to be wrapped again.
*   `gochecksumtype` reports a type switch that misses a state even with a `default` case
    (`default-signifies-exhaustive: false`), as `exhaustive` does by its default.
*   The imports are kept in their two blocks by `gci`, not by `goimports`, which only sorts within
    the blocks as they are written and leaves the standard library split over several.

`gocyclo` counts the branches rather than `gocognit`, since it counts as `C901` of ruff does, with
its limit of 10; `funlen` counts the statements with the limit of `PLR0915`, 50, and the lines with
that of Rust, 100.

**2026-11-11.** Done. The module `go` is in `managed/go/` with its document and its part of the
hook, and the tests try every linter and setting of it. `CODING.md` calls `strings.Cut` by its
module where it called `fmt.Println`, which `go.md` bans.
