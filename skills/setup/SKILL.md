---
name: setup
description: >-
  Sets a project up with agent-workflows - the rules of how we work, the scripts and hook parts that
  check them, and the modules the project chooses: a new project from an interview with the
  maintainer, an existing one from a plan of what becomes of its rules, documents and checks, and
  one set up already that adds or removes a module from a plan of what the module brings, or writes
  a file of its own whose template came later.
disable-model-invocation: true
---

# Setting a project up with agent-workflows

You set up the project of the current repository with agent-workflows: its *managed files* - the
rules every project shares, and the scripts and parts of the pre-commit hook that check them -,
which the program `agent-workflows` writes, and the files the project owns, which you write from
the maintainer's answers. Work with the maintainer as the rules you are setting up describe: read
`${CLAUDE_PLUGIN_ROOT}/managed/core/dev/agent-workflows/WORKFLOW.md` first, and follow it from the
start - questions laid out with their options and a recommendation, decisions waited for, nothing
committed unless the maintainer agrees.

## What you have

*   **The program** `agent-workflows`, on the path of the Bash tool, or at
    `${CLAUDE_PLUGIN_ROOT}/bin/agent-workflows`. Its header says what it does and what it refuses;
    read it before you run it.
*   **The modules**, the directories of `${CLAUDE_PLUGIN_ROOT}/managed/` other than `core`, each
    laid out as its files lie in a project: list them, and read the files of a module to tell the
    maintainer what it brings. `issues` keeps the issues as files in the repository, as its
    `issues/README.md` describes; `python` brings the rules of Python, the settings of ruff and the
    part of the hook that runs the formatter, the linter and the type checker, as its
    `dev/agent-workflows/python.md` describes; `rust` the rules of Rust, the scripts that check the
    width of the code, the imports, the tuple bindings and the reach of members, one that lists the
    large types for the review, and the part of the hook that runs the checks with rustfmt and
    clippy, as its `dev/agent-workflows/rust.md` describes; `go` the rules of Go, and the part of
    the hook that runs golangci-lint, as its `dev/agent-workflows/go.md` describes; `shell` the
    rules of POSIX shell scripts, and the script and the part of the hook that run ShellCheck and
    shfmt on them, as its `dev/agent-workflows/shell.md` describes - beside another language module
    too, for the scripts of a project in another language; `typescript` the rules of TypeScript and
    of the HTML and CSS beside it, the settings of the compiler, of ESLint and of Prettier, and the
    part of the hook that runs them with the type checker, as its
    `dev/agent-workflows/typescript.md` describes; `php` the rules of PHP, the settings of
    PHP_CodeSniffer and of PHPStan with a rule on the end of a pattern, and the part of the hook
    that runs them, as its `dev/agent-workflows/php.md` describes; `twig`, beside `php`, the rules
    of the templates of Twig, the settings of Twig-CS-Fixer with a rule on the length of a line, and
    the part of the hook that runs it, as its `dev/agent-workflows/twig.md` describes.
*   **The templates** of the files the project owns, in
    `${CLAUDE_PLUGIN_ROOT}/skills/setup/templates/`: `AGENTS.md`, `README.md`,
    `dev/ARCHITECTURE.md`, `dev/PATTERNS.md` and `.githooks/pre-commit.d/50-checks`, and an example
    of a `dev/PATTERNS.md` in `${CLAUDE_PLUGIN_ROOT}/skills/setup/examples/PATTERNS.md`, which shows
    the form and is not copied. Every place they leave to the project carries the marker
    `TODO (setup)`. Some parts belong to the module `issues`, and are left out without it: in
    `AGENTS.md`, the row on issues in "Documentation", the section "Issues" and the rows "The issue
    overviews" and "Comments name no issue" in "Checks"; in `README.md`, the entry of
    `issues/INDEX.md`; in `dev/ARCHITECTURE.md`, the entry of `issues/`, the issue overviews in the
    entry of `.githooks/`, and the line of `issues/README.md` under "Documents". The document of
    each language module is named in three places, left out without one: in `AGENTS.md`, the row on
    any code in "Documentation" and "Rules of this project"; in `dev/ARCHITECTURE.md`, its line
    under "Documents".

## Which case it is

Look at the repository first. A repository without code, documents of its own or rules for agents is
a **new project**; anything else - an `AGENTS.md`, a `CLAUDE.md`, coding guidelines, documents,
scripts that check rules, a pre-commit hook, issues, or code alone - makes it an **existing
project**, even a small one. If `.agent-workflows` exists, it is a **project set up already**: to
add or remove a module, or to write a file of its own whose template came later, follow its section
below; to bring it the current managed files, point to `agent-workflows update` instead. If the
directory is no git repository yet, it is a new project: ask the maintainer, and make one with
`git init`.

The setup is a piece of work like any other, on a branch of its own as `WORKFLOW.md` says - in a
repository without a commit, it is the first commit on `main`.

## A new project

1.  **The interview.** Ask the maintainer, each question with its options and a recommendation:
    *   **The project**: its name, what it is for and for whom, its main features.
    *   **The language and the layout**: the language or languages, the build tool, and the parts
        of the repository - packages, modules, crates - with what each owns. Where the domain is
        known already, its concepts under their names.
    *   **The modules**: whether it keeps its issues as files (`issues`), and the module of each
        of its languages, if there is one - `shell` for its shell scripts, and `twig` for its
        templates of Twig, too.
    *   **The checks**, as far as the modules of its languages do not bring them: the commands that
        build the project, run the tests, the formatter and the linter, and the configuration of
        the formatter and the linter - which lints are turned on to check rules of `CODING.md`.
    *   **The rules of the language**, if no module brings them: each rule of
        `${CLAUDE_PLUGIN_ROOT}/managed/core/dev/agent-workflows/CODING.md` that depends on the
        language, in its form there.
    *   **The areas of its issues**, with the module `issues`: the subjects its issues fall into,
        in the order of their sections, if they are not those
        `${CLAUDE_PLUGIN_ROOT}/managed/issues/issues/README.md` names.
    *   **The license.**
2.  **Install.** Run `agent-workflows install` with the modules chosen.
3.  **The files the project owns.**
    *   `AGENTS.md`, `README.md`, `dev/ARCHITECTURE.md` and `dev/PATTERNS.md`, from the templates
        and the answers, the last in the form of the example. A section of a template with nothing
        to say yet is left out rather than kept empty.
    *   With each language module, what its section "The configuration" asks of the files of the
        project: with `python`, the lines of `pyproject.toml`; with `rust`, the lints of the
        `Cargo.toml` of the workspace, `[lints] workspace = true` in that of every crate,
        `clippy.toml` and `rustfmt.toml`; with `go`, `.golangci.yml`, with the path of the module
        in it; with `typescript`, `package.json` with its development dependencies, then installed
        by `npm install`, and `tsconfig.json` and `eslint.config.js`, with the entry points of the
        project in the exception of `eslint.config.js`; with `php`, `composer.json` with its
        development dependencies, the platform of its server and the plugin it allows, then
        installed by `composer install`, and `phpcs.xml`, `phpstan.neon` and `phpunit.xml`, with
        the entry points of the project in the exception of `phpstan.neon`; with `twig`, Twig and
        Twig-CS-Fixer in that `composer.json`, and `.twig-cs-fixer.php`.
    *   `.githooks/pre-commit.d/50-checks`, if the project has checks of its own for the hook -
        those of a language without a module, or of the project alone -, executable, since the hook
        refuses a part that is not; and the configuration of the formatter and the linter, if no
        module brings it.
    *   The links `.cursorrules` and `.clinerules` to `AGENTS.md`, for Cursor and Cline.
    *   With the module `issues`: `issues/areas`, if the areas differ from the default ones; then
        run `issues/generate.sh`, which writes `issues/INDEX.md` and `issues/OPEN.md`.
    *   A `.gitignore` for the build output of the language, and the files of the license.

    No document is written beyond these: one comes once a subject outgrows its section in
    `dev/ARCHITECTURE.md`.
4.  **Verify.** `git grep --untracked -n "TODO (setup)"` finds nothing; `scripts/managed-files.sh`,
    `scripts/wrapping.sh` on every file written, and every check `AGENTS.md` names, pass.
5.  **Report**, as step 9 of the workflow in `WORKFLOW.md` describes, and wait for the
    maintainer's review before anything is committed.

## An existing project

An existing project has rules, documents and checks of its own, and much of it will be replaced by
the managed files. Nothing is installed or rewritten before the maintainer has agreed to a plan.

1.  **The inventory.** Read what the project has: its `AGENTS.md`, `CLAUDE.md` and other files of
    rules for agents, its coding guidelines, its documents, its scripts that check rules, its
    pre-commit hook, its issues, and its code, its build and its checks.
2.  **The plan.** Put before the maintainer, for each of them, what becomes of it:
    *   **A rule** is covered by a managed document - then it goes, and where its wording differs,
        say how -, or holds for every project and is missing there - then it is a finding for
        agent-workflows, proposed as a change to it, and stays in the project's `AGENTS.md` until
        agent-workflows has it -, or belongs to the language - into the module of the language, or
        into the rules of the project while there is none -, or holds for this project alone - into
        its `AGENTS.md`, or a document in `dev/`.
    *   **A document** is for working on the code, into `dev/`, or for the users of the product,
        into `docs/`. The decisions its design repeats become the entries of `dev/PATTERNS.md`.
    *   **A script or a part of the hook** is replaced by a managed one - where it differs, say how:
        an improvement belongs into agent-workflows -, or checks something of the project alone and
        becomes a part of the hook of its own, such as `50-checks`.
    *   **The issues**, with the module `issues`: each converted to the fields of its
        `issues/README.md`, keeping its number, and the areas they fall into listed in
        `issues/areas`.
    *   **The modules**: those that fit what the project has.
    *   **What the inventory does not answer** of the questions of step 1 of a new project - the
        description of the project, the commands of its checks, its license -: asked as there.
3.  **Commit what is open.** `agent-workflows install` replaces a file of the project only where
    what it held is committed; ask the maintainer to commit or set aside what is open.
4.  **Install and rebuild,** once the plan is agreed: run `agent-workflows install` with the modules
    chosen, then write the files the project owns by the plan, as step 3 of a new project
    describes.
5.  **Verify and report** as for a new project, naming every rule that went to agent-workflows as a
    finding, and every difference of a replaced script.

## A project set up already

A project set up already changes its modules: it adds one, for a language it takes up or one that
came after it was set up, or removes one. It also writes a file of its own whose template came after
it was set up, such as `dev/PATTERNS.md`, as step 3 of a new project writes it, from what the
project has in place of answers. Its entries come from the decisions its design repeats, among them
the section "Principles" of its `dev/ARCHITECTURE.md`, which goes; the rows and lines the templates
now have for the file are added to `AGENTS.md`, `README.md` and `dev/ARCHITECTURE.md`. Nothing is
added or removed before the maintainer has agreed to a plan.

1.  **The plan.** Read its `.agent-workflows`, `AGENTS.md`, `README.md` and `dev/ARCHITECTURE.md`,
    and what it keeps of its own for the language of the module, and put before the maintainer
    what the change brings:
    *   **The managed files** of the module, which the program writes or deletes; it brings the
        managed files of the other modules up to date as well.
    *   **What the project kept in place of the module**, for a language module added to a
        language the project has: its rules in "Rules of this project", its checks in
        `.githooks/pre-commit.d/50-checks`, and the configuration of its formatter and linter - each
        goes where the module covers it, or stays where it holds for this project alone, as step 2
        of an existing project weighs a rule or a script. For a language module removed while its
        language stays, the reverse: what of its rules and checks the project keeps of its own.
    *   **The files the project owns**: what step 3 of a new project writes for the module - what
        its section "The configuration" asks of them, such as the development dependencies, and
        with `issues` its areas and overviews -, written for a module added, removed for one
        removed, where nothing else of the project needs it. Dependencies added or removed are
        taken into the lock file of the project, not only installed from it, since
        `composer install` and `npm ci` install the lock as it is: by `composer require` and
        `composer remove`, or `npm install` and `npm uninstall`, with `--dev` or `--save-dev` for
        the development dependencies.
    *   **The documents**: every place "What you have" lists for the module or its document, in
        `AGENTS.md`, `README.md` and `dev/ARCHITECTURE.md`, and the rows of its checks in
        `AGENTS.md`, named as the "TODO (setup)" in "Checks" of the template of `AGENTS.md` says -
        each by its language where two would have the same name, which can rename rows there
        already.
    *   **With `issues` removed**, the issues themselves: ask the maintainer whether their files
        stay as they are, without the overviews and the hook part that kept them, or move
        elsewhere.
    *   **A module chosen beside another**, such as `twig` beside `php`: it is added only with the
        other or after it, and the other is removed only together with it. The program does not
        check this yet (issue 15 of agent-workflows); the plan does.
2.  **Commit what is open**, as for an existing project.
3.  **Add or remove,** once the plan is agreed: run `agent-workflows add` or
    `agent-workflows remove` with the modules, then write or remove the files the project owns by
    the plan.
4.  **Verify and report** as for a new project.
