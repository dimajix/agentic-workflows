# TODO (setup): Project name

> **TODO (setup):** Describe the project here: what it is, what it is for and for whom, its main
> features, how to build, test and run it, and its license.

## Documentation

- **[dev/ARCHITECTURE.md](dev/ARCHITECTURE.md)**: The overall picture for working on the code: the
  parts of the project and how they work together. The patterns of the design are in
  [dev/PATTERNS.md](dev/PATTERNS.md), the detailed documents in [dev/](dev/).
- **[AGENTS.md](AGENTS.md)**: The entry point for coding agents; how we work together is in
  [dev/agent-workflows/WORKFLOW.md](dev/agent-workflows/WORKFLOW.md), for agents and contributors
  alike.
- **[issues/INDEX.md](issues/INDEX.md)**: Every issue, one line each, by area;
  [issues/OPEN.md](issues/OPEN.md) those still open. The reasoning is in
  `issues/<number>-<slug>.md`, how issues are kept in [issues/README.md](issues/README.md).

## Getting Started

### Prerequisites

TODO (setup): the language, its tools and their versions.

### Building the Project

TODO (setup): the command that builds the project.

### Running Tests

TODO (setup): the command that runs the tests.

### Working on the Repository

The pre-commit hook in `.githooks` checks every commit (see [AGENTS.md](AGENTS.md#checks)). Enable
it once per clone:

```bash
git config core.hooksPath .githooks
```

The rules of how we work, and the scripts and hook parts that check them, are managed files of
agent-workflows ([WORKFLOW.md](dev/agent-workflows/WORKFLOW.md)). `agent-workflows update` brings
them up to date - from the plugin of agent-workflows in Claude Code, or from a clone of its
repository, as `bin/agent-workflows update`.

## License

TODO (setup): the license of the project.
