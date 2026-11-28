# Python

The rules of [CODING.md](CODING.md) in their form in Python, the same in every Python project, each
with the lint that checks it. It is read with CODING.md, whose sections it follows; what is not
named here holds as CODING.md says. The project names in its `AGENTS.md` what this document leaves
to it: its entry point, its exception classes, an interface that answers a generic exception after
all, its tests beyond `tests/`.

A project in Python uses Python 3.12 or later, whose `type` statements the rules below write, and
manages its packages and tools by uv: `ruff` and `mypy` are among its development dependencies,
`pytest` 9 or later, which reads `[tool.pytest]`, their versions in `uv.lock`.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The tests | `uv run pytest` | no - they are run before every report |
| The layout of the code | `uv run ruff format --check` | yes, when code or its configuration is part of the commit |
| The linter | `uv run ruff check` | yes, when code or its configuration is part of the commit |
| The types | `uv run mypy` | yes, when code or its configuration is part of the commit |

The project names these in the table of checks of its `AGENTS.md`. The part of the hook
`.githooks/pre-commit.d/40-python` runs the formatter, the linter and the type checker by
`uv run --locked`, which also refuses a `uv.lock` that no longer fits the `pyproject.toml` files.

### The configuration

The settings of ruff are in [ruff.toml](ruff.toml), a managed file, which the `pyproject.toml` of
the project extends; those of mypy are in the `pyproject.toml` itself, since mypy reads no other
file. Its `pyproject.toml` holds at least:

```toml
[tool.ruff]
extend = "dev/agent-workflows/ruff.toml"
src = ["src"]

[tool.ruff.lint.extend-per-file-ignores]
"src/<package>/<entry point>.py" = ["TID251"]  # the entry point, as python.md says

[tool.mypy]
strict = true
enable_error_code = ["ignore-without-code"]
files = ["src", "tests"]

[tool.pytest]
testpaths = ["tests"]
```

*   **The project adds, and never replaces.** Lints of its own are turned on by `extend-select`,
    exceptions made by `extend-per-file-ignores`, which keep those of `ruff.toml`; `select` and
    `per-file-ignores` would replace them. `banned-api` cannot be extended: a project that bans an
    API of its own repeats every ban of `ruff.toml` beside it.
*   **mypy is strict.** `strict = true` and `enable_error_code = ["ignore-without-code"]` are never
    left out or weakened, not for a module either; `files` names every directory of code and of
    tests, and `testpaths` of pytest every directory of tests ([Testing](#testing)).
*   **The entry point** - the module whose function the command line runs - is the one module
    excepted from `TID251`: it alone ends the program, sets up where logs go, and writes to
    `sys.stdout` and `sys.stderr` - the output of the program and the messages users see
    ([Error handling](#error-handling), [Logging](#logging)). The exception lifts every ban of
    `TID251` there, `typing.Protocol` among them: the entry point keeps the rules of the other bans
    without a lint, and defines no interface.

### What the checks hold

*   **Silenced with its code and the reason.** A lint wrong for a case is silenced on that line:
    `# noqa: <code>  # <reason>` for ruff, `# type: ignore[<code>]  # <reason>` for mypy. Both
    report a silencing without its code (`PGH004`, `ignore-without-code`) and one that is no longer
    needed (`RUF100`, mypy's strict mode).
*   **Types are checked strictly.** Every function is annotated, no untyped function is called, and
    no function returns `Any` where it declares a type.
*   **Long functions** are reported by ruff, by their branches (`C901`) and by their length
    (`PLR0915`); one that was longer before the lint was turned on carries
    `# noqa: C901, PLR0915  # <reason>`, of the codes that fire, which `RUF100` reports once no
    longer needed, as CODING.md describes.

## Comments and documentation

*   **Docstrings** are the doc comments: what a class, function or method does, in the Google
    convention, its parameters under `Args:`, its return value under `Returns:` and its exceptions
    under `Raises:`. The summary stands on the line of the opening quotes, `"""Reads …` (`D212`),
    and further lines begin where the quotes do: that is the form `scripts/wrapping.sh` knows a
    docstring by. Ruff checks that docstrings are there and their form (`D`).
*   **Module docs** are the docstring of the module, and of its package in `__init__.py`; ruff
    reports one missing in a public module (`D100`, `D104`), not in one whose name or package
    begins with an underscore.

## Code structure

### Imports

Imports are absolute, never relative to the module (`from .store import …`), and stand at the top
of the module: `from shop.store import Store`, then `Store`. A function may be called by its
module where the module says where it comes from, as CODING.md allows (`json.loads`,
`pytest.raises`). Ruff checks where imports stand (`PLC0415`), their order (`I`) and that none is
relative (`TID252`).

### Visibility

A function, class or constant used only inside its module, and an attribute used only inside its
class, begins with an underscore; a name without one is part of what the module or the class
offers its callers. A test uses only names without one. Ruff reports an attribute with an
underscore used outside its class (`SLF001`); a name with an underscore imported from another
module it does not report yet, since its lint for that (`PLC2701`) is not stable.

### Interfaces between parts

An interface between parts is an abstract class (`abc.ABC`) with abstract methods, and its
implementations derive from it: they say what they implement, and mypy refuses to make an object of
one that lacks a method. Ruff reports an abstract class without an abstract method, and an empty
method in one that is not marked abstract (`B024`, `B027`). `typing.Protocol` is not used, not for
other types either - a callback is typed by `collections.abc.Callable` -, so that there is one way
to state what an object offers; ruff reports it (`TID251`).

### Small return values

A function that returns two values close to its callers returns a tuple.

### States are types

States that carry nothing are an `enum.Enum`; states that carry something are a frozen dataclass
each, joined in a union (`type Answer = Accepted | Refused`) and told apart by `match`.

### Services are held, not fetched

`__init__` takes the services and keeps them as attributes; none sits in a variable of its module.

### Patterns of a whole value

A pattern that checks a whole value, as [CODING.md](CODING.md#patterns-of-a-whole-value) asks, is
matched by `re.fullmatch`, `re.fullmatch(r"[a-z]+", value)`, or by the method `fullmatch` of a
compiled pattern, which match the whole string whatever the pattern and its flags. `re.match` and
`re.search` with `$` do not: `$` matches before a line break at the end of the string as well, and
`re.match(r"^[a-z]+$", "abc\n")` matches. Where a pattern has to end on its own, its end is `\Z`,
which in Python is the end of the string - unlike `\Z` of PHP.

## Error handling

### Types of errors

*   An interface between parts answers an exception class of its own, derived from `Exception` and
    defined beside the interface - `StoreError` for `Store`. The class and its subclasses are the
    contract.
*   An exception of a library is translated where the library is called, keeping its cause:
    `raise StoreError("…") from error`.
*   `except Exception` is written only where errors are gathered and passed on - in the entry
    point, or at the top of a task, which logs them -, not at the boundary to implementations of
    others. Ruff reports it
    unless the handler raises again or logs the traceback (`BLE001`).
*   An exception is never passed over by `pass` or `continue`, of whatever class; ruff reports it
    (`S110`, `S112`). `sys.exit` and `signal.raise_signal` are called in the entry point alone,
    and reported everywhere else (`TID251`).

### What users see

What users may see of an error is the message of an exception class of the project, `str(error)`,
decided by whoever defines the class. The entry point shows users that message of the classes it
names, and of any other exception that the program failed unexpectedly; the traceback goes to the
log at `debug`.

## Logging

*   **Setup:** every module logs through `logging` of the standard library, by a logger of its own
    name, `_logger = logging.getLogger(__name__)`. Nothing is printed to log - not by `print`, nor
    to `sys.stdout` or `sys.stderr`; ruff reports either (`T20`, `TID251`). What the entry point
    writes as the output of the program goes to `sys.stdout.write`, since `print` stays reported
    there. Only the entry point configures where logs go; ruff reports `logging.basicConfig` and
    `logging.config` anywhere else (`TID251`).
*   **Levels:** `warning` is the name of warn. Python has no level below `debug`, so what CODING.md
    logs at trace is logged at `debug` as well.

## Testing

*   **Where tests live:** in `tests/` beside `src/`, run by pytest, one file `test_<module>.py` per
    module. A further directory of tests is added to `testpaths` of pytest and to `files` of mypy
    with its first test: neither tool finds it on its own, and a test that does not run checks
    nothing.
*   **Shared fixtures** are fixtures in the `conftest.py` of the directory whose tests share them.
*   **Naming:** a test is named after what it shows, as a sentence after the `test_` pytest asks
    for: `test_a_document_saved_twice_keeps_both_versions`. The name is its description: the
    functions of a test module - tests, fixtures, helpers - need no docstring (`D103` is off in
    every directory `tests/`), the module does.
*   **Assertions** say what was expected in their message, `assert …, "…"`, where the assertion
    alone does not.
