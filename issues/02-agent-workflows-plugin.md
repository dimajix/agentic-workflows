# 02 — Turn the project template into the plugin agent-workflows

**Status:** done
**Type:** feature
**Priority:** high
**Area:** Tooling and process
**Summary:** The rules of how we work together exist only as a template that is copied once into a new project, so they cannot be kept in step across projects, and the file-based issues come with every project whether it wants them or not.

## The problem

This repository is a project template: a new project starts as a copy of it and fills in the places
marked `TODO (issue 01)`. From then on, the copy is on its own. A rule improved in one project
reaches no other, and the template itself does not learn from the projects made from it. Three
kinds of content are mixed in the same files:

*   **The rules that hold for every project** - the goal, the design principles, the workflow, how
    we work together, and the coding rules written for any language.
*   **What only one project can say** - what it is, its parts, the commands of its checks, rules of
    its own.
*   **The file-based issues** - `issues/`, its README, `generate.sh` and the part of the hook that
    runs it -, woven into `AGENTS.md` at several places, although a project may well keep its
    issues elsewhere or keep none.

The coding guidelines mix a fourth: rules that are the same for every project in one language -
its error types, its logging library, how visibility is narrowed, where tests live -, which today
every project would write again.

## Why it matters

The rules are the part of a project that improves fastest, through the corrections of every review
([WORKFLOW.md](../dev/agent-workflows/WORKFLOW.md#corrections-become-rules)). As long as each
project holds a copy nobody keeps in step, every improvement is made once and lost everywhere else.

## Considerations

**Where the shared rules live.** Three options were weighed:

1.  In the personal configuration of Claude Code (`~/.claude/CLAUDE.md` importing a central copy).
    The simplest, but Claude-only and per person: colleagues, other agents and CI never see the
    rules.
2.  Delivered by a Claude Code plugin alone. Shared and versioned, but still Claude-only, and a
    plugin cannot supply persistent instructions: a `CLAUDE.md` in a plugin is not loaded, and a
    SessionStart hook is capped at 10,000 characters, less than `AGENTS.md` alone.
3.  **Copied into every project and kept in step from one source** - chosen. Every project stays
    readable on its own, by every agent and every person, at the price of copies that can drift;
    the drift is caught by a tool, not by care.

**Who owns which file.** Every file in a project is owned either by the project or by
agent-workflows: a *managed file* is written by agent-workflows, overwritten by every update and
never edited in the project. Ownership is by whole files, not by marked sections inside a file,
so that an update is a copy and a check is a comparison, without merging. A first draft made
`AGENTS.md` managed and composed it from a core and an issues part; it was rejected, because
project-specific rules then have no place in it, and `AGENTS.md` is by convention where every agent
looks for exactly those. `AGENTS.md` therefore belongs to the project and refers to the managed
documents; Claude Code gets them through an import in the managed `CLAUDE.md`, other agents by
following the reference, as they already do for the coding guidelines.

**The coding rules, in three layers.** The general rules (managed), the rules of a language
(managed, one *language module* per language, chosen per project), and the rules of the project
(owned by the project, in its `AGENTS.md` until they outgrow it). A language module is the document
of the rules of its language, the scripts that check those of them no linter checks, and the
configuration of its linter where the project's configuration can extend it - a `ruff.toml` that
the project's `pyproject.toml` extends; what a project has to keep in a file of its own, such as
`[tool.mypy]` in `pyproject.toml`, `[workspace.lints]` in `Cargo.toml` or `clippy.toml`, the
document names.

**Documentation by purpose.** `docs/` holds what the users of the product read, and is created
only once there is something to say; `dev/` holds what is needed to work on the code - the
architecture, the rules -, as detailed as an agent needs it. Other names were weighed: `agents/`
excludes the people who develop too and collides with code in projects that build agents; a hidden
`.agents/` is skipped by ripgrep, and so by the searches of agents; `internals/` and `design/` fit
the architecture but not the rules.

**The mechanics belong in a script.** Copying the managed files, recording them and finding a
managed file edited in a project is done by a script, `agent-workflows install` and
`agent-workflows update`, which a person can run without Claude Code. A manifest in the project
records the modules chosen and a hash of every managed file; the pre-commit hook
compares the hashes, so that an edit to a managed file is refused for every agent and every person.
A correction to a managed file is made in agent-workflows, not in the project.

**One skill, no issues skill.** The skill `agent-workflows:setup` holds the interview with the
maintainer - the questions of [01](01-initial-project-setup.md) -, writes the files the project
owns from the answers, and leaves everything mechanical to the script. A skill on keeping issues
would only repeat `issues/README.md`, which already serves every agent.

## The new shape of a project

| Managed | Owned by the project |
|---|---|
| `dev/agent-workflows/WORKFLOW.md` - goal, principles, workflow, working together | `AGENTS.md` - the entry point for agents, the checks, the rules of the project |
| `dev/agent-workflows/CODING.md` - the general coding rules | `README.md` - the entry point for people |
| A language module: `dev/agent-workflows/<language>.md`, its configuration and checks, such as `ruff.toml` and `.githooks/pre-commit.d/40-python` | `dev/ARCHITECTURE.md`, the configuration of the project, such as `pyproject.toml` |
| `CLAUDE.md`, `scripts/wrapping.sh`, `scripts/managed-files.sh`, `.githooks/pre-commit` and its parts `10-managed-files` and `80-wrapping`, `.claude/agents/reviewer.md` | `.githooks/pre-commit.d/50-checks` - the checks of the project no module brings; the links `.cursorrules` and `.clinerules` |
| Module issues: `issues/README.md`, `issues/generate.sh`, `.githooks/pre-commit.d/20-issues` | `issues/<number>-<slug>.md`, `issues/areas`, `docs/` |

This repository is a project under these rules itself: its own managed files are links to their
sources, so that none can fall behind them.

## Steps

Each reviewed and committed on its own, on the branch `issue-02-agent-workflows-plugin`:

1.  **Split the rules in place**, without changing what they say: `AGENTS.md` into the part of the
    project and `WORKFLOW.md`, the coding guidelines into the general rules and the rules of the
    project, the parts on issues separable, the documents moved to `dev/`.
2.  **The general rules brought up to date** with the projects they were taken from: the language
    of a project, the newer `scripts/wrapping.sh` - docstrings, the hooks and the files of git,
    dashes further in -, and the rules of `CODING.md` the projects have refined.
3.  **The sources and the script**: the managed files under one directory, `install` and `update`,
    the manifest, its check in the hook; this repository's own copies written by the script.
4.  **The skill, the templates of the files a project owns, and the manifests of the plugin and
    its marketplace.**
5.  **The language modules Python and Rust**, taken from the projects the rules come from.
6.  **This repository as a project of its own**: its README with how to install the plugin, its
    architecture, its checks.

## Done when

- A new project set up with `agent-workflows:setup` has its managed files, its own `AGENTS.md`
  and, if chosen, the issues and a language module, and its checks pass.
- `agent-workflows update` brings the managed files of a project to the current version, and
  refuses when one of them was edited in the project.
- A commit that edits a managed file is refused by the hook of the project.
- This repository's own managed files are links to their sources, and its checks pass.

## History

- **2026-11-11** — Opened after discussing with the maintainer how the template could become
  something every project keeps in step with; the options and the decisions above are the outcome
  of that discussion. The step for a language module Python follows once its rules are at hand.
- **2026-11-11** — Step 1: the rules split in place. `AGENTS.md` became the part of the project -
  its documents, issues, checks and rules of its own -, the rules for every project moved to
  `dev/agent-workflows/WORKFLOW.md` and `CODING.md`, the architecture to `dev/`. The documents that
  are to be managed speak of the issues of a project only in general and defer to its `AGENTS.md`;
  the rules for issues kept as files are in `issues/README.md`, and summed up in the `AGENTS.md` of
  a project that keeps them. Beyond moving rules, the step writes down what this issue decided: the
  split of the documents into `dev/` and `docs/` by purpose, and that a rule of `CODING.md` which
  does not apply is named as such in `AGENTS.md`, since `CODING.md` can no longer be cut down per
  project.
- **2026-11-11** — The maintainer gave the coding guidelines of a Python project and of a Rust
  project (Caelumora), and the newer `wrapping.sh` of the Python project. Two decisions follow: the
  language of every project is English, a rule for every project; and a language module brings the
  scripts and the configuration of its linter with its document. A step for the general rules is
  inserted before the sources, and the language modules are one step for both languages.
- **2026-11-11** — Step 2: the general rules brought up to date. `WORKFLOW.md` states that every
  project is written in English. `scripts/wrapping.sh` is the one of the Python project -
  docstrings, the hooks and the files of git, `README.md`, a dash further in -, with every language
  it knows the comment markers of in its lists, since it is the same in every project; a docstring
  after a header with a comment, such as `# noqa`, is checked now too, which the Python project's
  version missed. `CODING.md` follows it, and takes refinements that hold for every language,
  whichever project made them: an error of a library is translated where the library is called,
  keeping its cause (both projects); a long function is also one of many branches (the Python
  project); an interface that answers a generic error after all is named as an exception (the Rust
  project).
- **2026-11-11** — Step 2, continued with the maintainer's consent: two rules of the Python project
  become general - no test skips itself, and a message names a file path only where only who runs
  the program on their own machine reads it, which the Rust project allows for the errors of
  reading its configuration as well. From the Rust project's `wrapping.sh`, a line beginning with
  `-,` or `--all` counts as beginning with a dash too, a line of dashes alone does not.
- **2026-11-11** — Step 3: the sources and the script. The managed files lie in `managed/`, one
  directory per module laid out as in a project, `core` among them; `bin/agent-workflows install`
  and `update` copy them and record them in `.agent-workflows`, with the hash `git hash-object`
  gives each - no version, which nothing would read. The check of the hashes is
  `scripts/managed-files.sh`, a managed file, which the hook runs and `update` asks before it
  writes. The hook runs its parts in `.githooks/pre-commit.d`, each owned by agent-workflows, a
  module or the project, so that a project adds its checks without editing a managed file. Decided
  with the maintainer and changed above: this repository links its managed files instead of
  copying them, since a copy can fall behind its source unnoticed; `install` and `update` are tried
  in the projects of `tests/agent-workflows.sh`. Claude Code resolves the imports of a linked
  `CLAUDE.md` from where the link points, as a test showed, so `CLAUDE.md` is the one link the other
  way round. `issues/generate.sh` now takes a project without issues, which a fresh install is.
- **2026-11-11** — Step 3, after its review: `bin/agent-workflows` writes every file into a
  temporary directory first, so that a failure leaves the project as it was; it takes a module by
  its name alone, refuses one given twice, refuses to run in agent-workflows itself, and replaces a
  file of the project only where what it held is committed. The hook fails on a part that is not
  executable instead of passing over it. The areas of issues, which were kept in the managed
  `issues/generate.sh`, are the project's, decided with the maintainer: `issues/areas` lists them,
  and without it the areas are those the template had. A module is not added to a project later
  until a project needs it.
- **2026-11-11** — Step 4: the skill `agent-workflows:setup`, invoked by the maintainer alone, for a
  new project - the questions of [01](01-initial-project-setup.md) as its interview - and for an
  existing one, where it puts a plan before the maintainer before anything is installed; its
  templates are the files this repository owned as a template, and an example of the hook part
  `50-checks`, marked `TODO (setup)`. The marketplace `dimajix` offers the plugin, which sets no
  `version`, so that every commit is one. Loaded with `--plugin-dir`, the plugin brings
  the skill and puts `agent-workflows` on the path. Installed from git - from the branch of this
  issue, pushed for it -, the plugin keeps the link `managed/core/CLAUDE.md`, and its
  `agent-workflows install` writes the whole `CLAUDE.md` into a project.
- **2026-11-11** — Step 5, the module `python`, from the Python project's guidelines and
  configuration: `dev/agent-workflows/python.md` gives the rules of `CODING.md` their form in
  Python, with their lints; `dev/agent-workflows/ruff.toml` holds the settings of ruff, which the
  `pyproject.toml` of the project extends; `.githooks/pre-commit.d/40-python` runs the formatter,
  the linter and mypy by `uv run --locked`. Decided with the maintainer: the settings of ruff lie
  beside the documents, since a `ruff.toml` at the top would take the place of `pyproject.toml`;
  ruff reads the patterns of `per-file-ignores` from the directory of the file, so the exception of
  the tests leads out of it (`../../**/tests/**`), as a test showed; mypy reads no other file, so
  its strict settings are lines `python.md` asks of every `pyproject.toml`; `banned-api` cannot be
  extended, so a project that bans an API of its own repeats the bans of `ruff.toml`; the module
  expects uv. What was the Python project's alone - its package of commands, its database, its
  generated documents - stays out, and the entry point of a program takes the place of its commands.
  After the review, with the maintainer: `typing.Protocol` stays banned for every type, so that
  there is one way to state what an object offers, and a function may be called by its module as
  `CODING.md` allows, not only one of the standard library.
- **2026-11-11** — Step 5, the module `rust`, from the guidelines of Caelumora, its `clippy.toml`,
  its `[workspace.lints]` and its scripts: `dev/agent-workflows/rust.md` gives the rules of
  `CODING.md` their form in Rust, with the lints and scripts that check them, and the lints the
  `Cargo.toml` of the workspace holds, and every crate takes, since cargo reads them from no other
  file; `scripts/import-blocks.sh` and `scripts/tuple-bindings.sh` check the order of the imports
  and the length of a tuple binding; `.githooks/pre-commit.d/40-rust` runs rustfmt and clippy with
  `-D warnings`, and the scripts on the Rust files of a commit. What was Caelumora's alone - its
  crates, kernel, managers, REST errors, turns, its stored data and its helpers - stays out. After
  the review, with the maintainer: `clippy.toml` is the project's, its lines named by `rust.md`,
  since clippy reads one file and extends none, and a managed one would leave a project no setting
  of its own - a configuration is managed only where the project's can extend it; a function that
  was longer before its lint was turned on is silenced in the form that is noticed once it is
  shorter, a rule `CODING.md` now states for every language; and `missing_docs` is among the lints,
  as `D` is for Python. Then, from Caelumora's `rustfmt.toml` and hook: `rustfmt.toml` is the
  project's as `clippy.toml` is, with `use_small_heuristics = "Max"`, so that code fills the width
  comments are wrapped to; `40-rust` runs rustfmt and clippy each on what it reads, as Caelumora's
  hook does, whose checks of its crates stay its own.
- **2026-11-11** — Step 6: this repository as a project of its own. `README.md` says what
  agent-workflows is and how it is installed - the marketplace `dimajix` added from its git URL, the
  plugin installed from it, which a test with the pushed branch confirmed, its program keeping the
  link `managed/core/CLAUDE.md` -, and how it is used without Claude Code; `AGENTS.md` names its
  checks and its rules, those of POSIX shell among them; `dev/ARCHITECTURE.md` draws its concepts,
  how they work together and its principles. Decided with the maintainer: the license is Apache-2.0;
  ShellCheck is the linter of its code, run by `scripts/shellcheck.sh` and the part of the hook
  `50-checks`; `claude plugin validate .` is a check, outside the hook. ShellCheck found that the
  parts of the hook and the scripts split the paths they pass on at white space, and that git quotes
  a path with a letter beyond ASCII: a file with a space went unchecked, one with an umlaut failed
  the hook. They now pass paths separated by NUL, or read them with `core.quotePath=false` and split
  them at line breaks alone, as `CODING.md` now says for the parts of every project.
- **2026-11-11** — After the review of step 6, with the maintainer: every check prints its findings
  on standard error, as `scripts/managed-files.sh` and `issues/generate.sh` did -
  `scripts/wrapping.sh`, the two scripts of the module `rust` and `scripts/shellcheck.sh` printed
  them on standard output; a finding is why a check fails. The two scripts of `rust` keep choosing
  their files with the same lines for now; the six functions of awk without a comment are issue
  [03](03-awk-functions-without-comments.md), opened on `main`.
- **2026-11-11** — Done: the maintainer set up a new project with `/agent-workflows:setup`, from the
  plugin installed from the branch of this issue, and it went through.
