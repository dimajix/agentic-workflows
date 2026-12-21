# agent-workflows

How we work together with coding agents, the same in every project: the rules - the goal, the
principles of design, the workflow of every change, the rules of code -, the scripts and the parts
of a pre-commit hook that check them, and a Claude Code plugin that sets a project up with them.
The rules are copied into every project, so that every agent and every person reads them there -
Claude Code, Cursor, Cline, Codex -, and kept in step from this repository.

What a project takes from here is its *managed files*: they are written by the program
`agent-workflows`, recorded in the project's `.agent-workflows`, and never edited in the project -
the pre-commit hook refuses a commit that changes one. Everything else in the project is its own,
above all its `AGENTS.md`, which says what holds for this project alone. Besides `core`, which every
project has, a project chooses modules:

*   **`issues`** - the issues as files in the repository, with overviews generated from them, and
    the check that no comment names an issue.
*   **`python`** - the rules of Python, the settings of ruff, and the part of the hook that runs
    ruff and mypy by uv.
*   **`rust`** - the rules of Rust, the scripts that check the width of the code, the imports, the
    tuple bindings and the reach of members, one that lists the large types for the review, and the
    part of the hook that runs the checks with rustfmt and clippy.
*   **`go`** - the rules of Go, and the part of the hook that runs golangci-lint.
*   **`shell`** - the rules of POSIX shell scripts, and the script and the part of the hook that
    run ShellCheck and shfmt on them.
*   **`typescript`** - the rules of TypeScript and of the HTML and CSS beside it, the settings of
    the compiler, of ESLint and of Prettier, and the part of the hook that runs them.
*   **`php`** - the rules of PHP, the settings of PHP_CodeSniffer and of PHPStan with a rule on
    the end of a pattern, and the part of the hook that runs them.
*   **`twig`** - beside `php`, the rules of the templates of Twig, the settings of Twig-CS-Fixer
    with a rule on the length of a line, and the part of the hook that runs it.

## Documentation

- **[dev/ARCHITECTURE.md](dev/ARCHITECTURE.md)**: The overall picture for working on the repository:
  its parts, its concepts and how they work together. The patterns of its design are in
  [dev/PATTERNS.md](dev/PATTERNS.md).
- **[AGENTS.md](AGENTS.md)**: The entry point for coding agents; how we work together is in
  [dev/agent-workflows/WORKFLOW.md](dev/agent-workflows/WORKFLOW.md), for agents and contributors
  alike.
- **[CHANGELOG.md](CHANGELOG.md)**: What changed in agent-workflows, by the day it reached `main`,
  newest first.
- **[issues/INDEX.md](issues/INDEX.md)**: Every issue, one line each, by area;
  [issues/OPEN.md](issues/OPEN.md) those still open. The reasoning is in
  `issues/<number>-<slug>.md`, how issues are kept in [issues/README.md](issues/README.md).

## Using it

### With Claude Code

Add the marketplace `dimajix` and install the plugin from it, once per machine:

```bash
claude plugin marketplace add https://github.com/dimajix/agentic-workflows.git
claude plugin install agent-workflows@dimajix
```

Then, in the repository of a project, new or existing, run the skill `/agent-workflows:setup`. For a
new project it asks about the project and writes its files from the answers; for an existing one it
first puts a plan before you of what becomes of its rules, documents and checks. In a project set up
already, the skill adds or removes a module, after a plan of what the module brings to the project's
own files, or writes a file of the project whose template came later, such as `dev/PATTERNS.md`.
While the plugin is enabled, the program `agent-workflows` is on the path of Claude Code's Bash
tool.

To bring a project the current rules, update the plugin:

```bash
claude plugin marketplace update dimajix
claude plugin update agent-workflows@dimajix
```

and then, in Claude Code in the project, have its managed files updated by `agent-workflows update`,
which is on the path of the Bash tool there.

### Without Claude Code

The program works on its own. Clone this repository, and run it in the repository of a project,
with the modules the project chooses:

```bash
path/to/agent-workflows/bin/agent-workflows install issues python
```

It writes the managed files, records them and enables the hooks. The files the project owns are then
written by hand: `AGENTS.md`, `README.md`, `dev/ARCHITECTURE.md`, `dev/PATTERNS.md` and
`.githooks/pre-commit.d/50-checks` from the templates in
[skills/setup/templates/](skills/setup/templates/), `dev/PATTERNS.md` in the form of
[the example](skills/setup/examples/PATTERNS.md), and what the document of a language module asks of
the project's own configuration, such as the lines of `pyproject.toml`. Later,
`bin/agent-workflows update` of a current clone brings the project the current managed files.

A module is added to a project that is set up by `bin/agent-workflows add <module>...`, and removed
by `bin/agent-workflows remove <module>...`; both bring the other managed files up to date as well.
What the document of the module asks of the project's own files is then written by hand, and
removed by hand when the module is removed.

## Working on the repository

### Prerequisites

*   A POSIX shell, `awk` and git, which the program, the scripts and the hooks need.
*   [ShellCheck](https://www.shellcheck.net/) 0.11 or later, the linter of the shell scripts, and
    [shfmt](https://github.com/mvdan/sh) 3.7 or later, which lays them out.
*   For the tests: [uv](https://docs.astral.sh/uv/), which runs ruff for the module `python`,
    cargo with clippy, of Rust 1.85 or later, for the module `rust`, Go 1.21 or later with
    [golangci-lint](https://golangci-lint.run/) 2.11 or later for the module `go`, and
    [Node](https://nodejs.org/) 22 from 22.22.2, 24 from 24.15, or 26 and later, with npm, which
    installs the tools of the module `typescript`, and [PHP](https://www.php.net/) 8.4 or later
    with [Composer](https://getcomposer.org/), which installs those of the modules `php` and
    `twig`.
*   For validating the plugin: Claude Code.

### Running the checks

```bash
tests/agent-workflows.sh
scripts/check-shell.sh
claude plugin validate .
```

The other checks, and which of them the pre-commit hook runs, are listed in
[AGENTS.md](AGENTS.md#checks). Enable the hook once per clone:

```bash
git config core.hooksPath .githooks
```

## License

agent-workflows is licensed under the [Apache License 2.0](LICENSE).
