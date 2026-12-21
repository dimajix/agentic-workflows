# Python

The rules of [CODING.md](CODING.md) in their form in Python, the same in every Python project, each
with the lint that checks it. It is read with CODING.md and follows its sections; what it does not
name holds as CODING.md says. The project names in its `AGENTS.md` what this document leaves to it:
its entry point, its exception classes, an interface that answers a generic exception after all, and
its tests beyond `tests/`.

A project in Python uses Python 3.12 or later, for the `type` statements below. It manages its
packages and tools by uv: its development dependencies include `ruff`, `mypy` and `pytest` 9 or
later, which reads `[tool.pytest]`, with their versions in `uv.lock`.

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

The settings of ruff are in the managed file [ruff.toml](ruff.toml), which the project's
`pyproject.toml` extends. Those of mypy are in the `pyproject.toml` itself, since mypy reads no
other file. The `pyproject.toml` holds at least:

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

*   **The project adds, and never replaces.** It turns on lints of its own by `extend-select` and
    makes exceptions by `extend-per-file-ignores`, which keep those of `ruff.toml`; `select` and
    `per-file-ignores` would replace them. `banned-api` cannot be extended: a project that bans an
    API of its own repeats every ban of `ruff.toml` beside it.
*   **mypy is strict.** `strict = true` and `enable_error_code = ["ignore-without-code"]` are never
    left out or weakened, not for a module either. `files` names every directory of code and of
    tests, and `testpaths` of pytest every directory of tests ([Testing](#testing)).
*   **The entry point,** the module whose function the command line runs, is the one module excepted
    from `TID251`. It alone ends the program, sets up where logs go, and writes the output of the
    program and the messages users see to `sys.stdout` and `sys.stderr`
    ([Error handling](#error-handling), [Logging](#logging)). The exception lifts every ban of
    `TID251` there, `typing.Protocol` among them: the entry point keeps the rules of the other bans
    without a lint, and defines no interface.

### What the checks hold

*   **Silenced with its code and the reason,** on the line of the finding:
    `# noqa: <code>  # <reason>` for ruff, `# type: ignore[<code>]  # <reason>` for mypy. Both
    report a silencing without its code (`PGH004`, `ignore-without-code`) and one that is no longer
    needed (`RUF100`, mypy's strict mode).
*   **Types are checked strictly** by mypy: every function is annotated, no untyped function is
    called, and no function returns `Any` where it declares a type.
*   **Long functions** are reported by ruff, by their branches (`C901`) and by their length
    (`PLR0915`). One that was over the limit before the project took up the lint carries
    `# noqa: C901, PLR0915  # <reason>`, of the codes that fire, as CODING.md describes.

## Comments and documentation

*   **Docstrings** are the doc comments, in the Google convention: what the signature does not say
    of a parameter under `Args:`, of the return value under `Returns:`, and the exceptions under
    `Raises:`. Ruff's `D417`, which asks for every parameter once one is described, is off. The
    summary stands on the line of the opening quotes, `"""Reads …` (`D212`), and further lines begin
    where the quotes do: `scripts/wrapping.sh` knows a docstring by that form. Ruff checks that
    docstrings are there and their form (`D`).
*   **Module docs** are the docstring of the module, and of its package in `__init__.py`. Ruff
    reports one missing in a public module (`D100`, `D104`), not in one whose name or package begins
    with an underscore.

## Code structure

### Imports

Imports are absolute, never relative to the module (`from .store import …`):
`from shop.store import Store`, then `Store`. A function may be called by its module where the
module says where it comes from, as CODING.md allows: `json.loads`, `pytest.raises`. Ruff checks
that imports stand at the top (`PLC0415`), their order (`I`) and that none is relative (`TID252`).

### Visibility

A function, class or constant used only inside its module, and an attribute used only inside its
class, begins with an underscore. A name without one is part of what the module or the class offers
its callers. A test uses only names without one. Ruff reports an attribute with an underscore used
outside its class (`SLF001`). It does not yet report a name with an underscore imported from another
module, since its lint for that (`PLC2701`) is not stable.

### Interfaces between parts

An interface between parts is an abstract class (`abc.ABC`) with abstract methods, and its
implementations derive from it. So they say what they implement, and mypy refuses to make an object
of one that lacks a method. Ruff reports an abstract class without an abstract method, and an empty
method in one that is not marked abstract (`B024`, `B027`). `typing.Protocol` is not used, not for
other types either, so that there is one way to state what an object offers (`TID251`). A callback
is typed by `collections.abc.Callable`.

### Small return values

A function that returns two values close to its callers returns a tuple.

### States are types

States that carry nothing are an `enum.Enum`. States that carry something are a frozen dataclass
each, joined in a union (`type Answer = Accepted | Refused`) and told apart by `match`.

### Services are held, not fetched

`__init__` takes the services and keeps them as attributes; none sits in a variable of its module.

### Patterns of a whole value

A pattern that checks a whole value is matched by `re.fullmatch`, or by the method `fullmatch` of a
compiled pattern, which match the whole string whatever the pattern and its flags. `re.match` and
`re.search` with `$` do not, since `$` matches before a line break at the end of the string as well:
`re.match(r"^[a-z]+$", "abc\n")` matches. Where a pattern has to end on its own, its end is `\Z`,
which in Python is the end of the string, unlike `\Z` of PHP.

## Error handling

### Types of errors

*   **An interface between parts** answers an exception class of its own, derived from `Exception`
    and defined beside the interface (`StoreError` for `Store`). The class and its subclasses are
    the contract.
*   **An exception of a library** is translated where the library is called, keeping its cause:
    `raise StoreError("…") from error`.
*   **`except Exception`** is written only where errors are gathered and passed on (in the entry
    point, or at the top of a task, which logs them), not at the boundary to implementations of
    others. Ruff reports it unless the handler raises again or logs the traceback (`BLE001`).
*   **No exception is passed over** by `pass` or `continue`, of whatever class (`S110`, `S112`).
    `sys.exit` and `signal.raise_signal` are called in the entry point alone (`TID251`).

### What users see

What users may see of an error is the message of an exception class of the project, `str(error)`.
The entry point shows users that message for the classes it names, and for any other exception that
the program failed unexpectedly. The traceback goes to the log at `debug`.

## Logging

*   **Setup:** every module logs through `logging` of the standard library, by a logger of its own
    name, `_logger = logging.getLogger(__name__)`. Nothing is printed to log, neither by `print` nor
    to `sys.stdout` or `sys.stderr` (`T20`, `TID251`). The entry point writes the output of the
    program by `sys.stdout.write`, since `print` stays reported there. Only the entry point
    configures where logs go: `logging.basicConfig` and `logging.config` are reported anywhere else
    (`TID251`).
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
    functions of a test module (tests, fixtures, helpers) need no docstring, but the module does
    (`D103` is off in every directory `tests/`).
*   **Assertions** say what was expected in their message, `assert …, "…"`, where the assertion
    alone does not.
