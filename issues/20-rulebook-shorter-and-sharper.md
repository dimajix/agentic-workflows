# 20 — The rulebook costs more context than it needs and lacks rules a Rust project added

**Status:** open
**Type:** feature
**Priority:** medium
**Area:** Tooling and process
**Summary:** The rules an agent reads before its work (WORKFLOW.md, CODING.md and the document of a language module, about 14,700 tokens for Rust) say at length what can be said shorter, keep to no budget, and lack rules of design, of comments and of Rust, and the scripts that check them, that a neighbouring Rust project added to its own rulebook.

## The problem

A Rust project of the maintainer, not set up by agent-workflows, keeps its own rulebook: an
`AGENTS.md`, coding guidelines, a catalogue of patterns, its architecture and its reviewer. It
began from the rules of agent-workflows and went further in two directions:

*   **Shorter.** Its rules are terse, follow the form of comments, and are held to a budget of
    23,000 tokens (characters / 4) by a script in its pre-commit hook. Its `AGENTS.md` holds the
    goal, the principles, the workflow and the rules of working together in 4,900 tokens, a table
    of 24 documents included. Here, WORKFLOW.md alone has 5,500 tokens, and CLAUDE.md loads it in
    every session.
*   **Sharper.** It has principles of design, rules of comments and rules of Rust that the
    documents here lack, and scripts that check some of them: the width of code that rustfmt
    leaves to its author, the visibility of members, issue numbers in comments, and the size of
    types.

Measured by characters / 4: the managed rulebook of a Rust project here (CLAUDE.md, WORKFLOW.md,
CODING.md, rust.md and the reviewer) has 14,700 tokens before any line of the project's own; one
with PHP, Twig and TypeScript has 20,900.

The cost is attention more than space: every rule more makes another one more likely to be
missed, and WORKFLOW.md says itself that the rules of code "are the ones most often missed".

## Considerations

The other project mixes rules for every project with rules of its own. Each of its rules was
sorted into one place here: WORKFLOW.md or CODING.md, a module's document, or the other project
alone. Where it contradicted a rule here, the maintainer decided.

### The form of the rules

*   **A section "The rulebook" in WORKFLOW.md**, which takes up "Corrections become rules": a new
    rule replaces, sharpens or merges an existing one where it can; a rule a tool checks is stated
    in one line, with the tool; rules are terse and give no examples the code shows anyway; a rule
    that only a document states is moved, not dropped, when the document is shortened.
*   **Plain sentences**, a rule of CODING.md for comments and for documents alike: one statement
    per sentence, main clause first, no asides between dashes (` - … -`), a list instead of a chain
    of semicolons. WORKFLOW.md has 50 lines with ` - ` and CODING.md 32; the other project's
    `AGENTS.md` has none. Every managed document is rewritten to it, one document per step.
*   **What a tool does moves to the tool.** The description of how `scripts/wrapping.sh` reads
    comments and dashes (CODING.md, "Comments and documentation") and the rules of passing paths
    to a check (CODING.md, "Checks") are needed by who writes a script, not by every reader of
    CODING.md: they go into the heads of the scripts, and CODING.md keeps the rule and names the
    tool.

### The budget

*   **One number over everything is cut wrong.** The other project counts its architecture and its
    patterns in the same budget as its rules, so that a growing project squeezes its rules out. It
    counts its reviewer, which is loaded in the reviewer's context, not in the worker's, and does
    not count the documents on a subject, which are read as well.
*   **Not a condition of the pre-commit hook in a project.** A project never edits a managed file,
    so a budget exceeded by `agent-workflows update` could not be fixed there, and every commit of
    every project would be refused. A budget exceeded is also not fixed in the lines a commit
    changes, as every other check of the hook is, but by cutting or merging another rule: a
    judgement for the review, not for the moment of committing.
*   **Decided:** agent-workflows checks a limit for each managed document in its own pre-commit
    hook, where the commit that grows a document can make up for it. The limits are set after the
    documents are shortened, at their size then with a small margin, and are only ever lowered,
    as the silenced long functions of CODING.md only get fewer. A project is shown the size of its
    rulebook by a script that refuses nothing; it gets a limit of its own only once one sets one.

### Principles of WORKFLOW.md

*   **Concepts need a reason:** a new concept protects something (a trust boundary, concurrency,
    persistence) or opens something (an extension point); otherwise it is a method or a value of an
    existing one. A rule that needs an exception points to a cut that is wrong. It takes up
    "Simpler means fewer" of "Existing cuts are not fixed".
*   **Names follow concepts** replaces "Concepts are named" and the part on names of "A clear and
    consistent public API": one name for one concept in several modules is fine, one name for two
    is not; what is measured on the scale of an existing concept takes its type; a type is named by
    a noun; finding no name for a concept says it is probably none. A project names its fixed
    conventions of names in its own documents.
*   **Methods are generic, callers specialise:** the owner offers what holds of its concept, the
    caller composes what only its case needs, and a second caller with the same need makes the
    owner's method more general, never a second one. It sharpens "extend the owner rather than
    computing it at the caller".
*   **Reachability is decided:** at a trust boundary the interface is the list of what is granted;
    inside it, a broad interface is fine; what can be derived from what is granted is derived by
    the owner, not granted again. It replaces the rest of "A clear and consistent public API".
*   **A large type orchestrates its parts:** parts are cut by their data, not their code, and a part
    testable without its orchestrator is cut well; a type of more than about 25 methods is looked
    at, a pointer and no limit. It sharpens the sign of methods that touch different areas.
*   **Nothing without a user:** a test is no user. A public method only tests call belongs to the
    interface of its concept and stays, or moves to what the type offers tests.
*   **Restructure, then extend, or rebuild** merges "Refactor, then extend" and "Rebuild what no
    longer carries"; the prototype kept in the repository stays as written here.
*   **Few simple rules, not special cases**, sharpened: a case that does harm is answered by a rule
    that keeps it from arising; documenting it and holding it by a test is the answer only where it
    does no harm. A rule is visible in the code as a check of its own, named for what it requires,
    on the type whose data it reads, its doc comment stating the rule.
*   **Findings:** a subject is larger than the work once it would make more diff than the work
    itself.
*   **The plan names the entry of PATTERNS.md** that each new piece follows; a piece that follows
    none is an architecture question (below).

### Rules of CODING.md

*   **Comments say what holds:** no issue numbers, no history ("was", "no longer", "now"), no
    callers, no use case; a reason where the code would look wrong without it. It joins "Rules for
    every change", checked by a script of the module `issues` (below).
*   **Doc comments** (decided): the first sentence stands alone, then only what the signature does
    not say; a parameter or a return value only where its name and type do not say it. This
    replaces "its parameters, its return value and its errors". python.md, php.md and
    typescript.md change with it; whether ruff's `D417` holds against it is to be tried.
*   **A doc comment longer than its code** is a sign that its concept is not clear.
*   **A match is no multiplexer:** a dispatch on a name or a kind to functions different in
    themselves becomes a type or an implementation per case.
*   **Test names** are the statement the test checks, in at most about ten words.
*   **Imports** (decided): they stay at the top of the module, also for a single use, against the
    other project, which allows them at the start of the one function that uses them. rust.md says
    `scripts/import-blocks.sh` checks "the imports of a function too", which contradicts CODING.md
    already, and is corrected.

### Rules of rust.md

*   **Members:** an item carries its reach; a member (method, field) is `pub`, its type's interface,
    or private, never a reach of its own. A type's `impl` stays in its module; a type with
    invariants of its own has a module of its own. Checked by `scripts/member-visibility.sh`.
*   **What only tests use** stands in an `impl` block of its own, guarded like a `testing` module;
    no method of the type's own `impl` is guarded for tests.
*   **A dependency only a feature uses** is `optional`, part of that feature.
*   **A crate-private trait with a public blanket implementation** is `pub` in a `pub(crate)`
    module, not a sealed trait with exceptions of the lints.
*   **The width of code** (decided): rust.md says a line with a string literal "may be longer",
    against CODING.md, which has the author lay out within 100 characters what the formatter
    leaves as written. rustfmt leaves three things: comments, the inside of a macro call it cannot
    parse, and a statement around a string literal it cannot fit. The last two are broken by hand
    as rustfmt would; a line is longer only by a literal that fits at its indent in no way. Checked
    by `scripts/code-width.sh`, which asks rustfmt which lines are its own. Breaking long literals
    by `\` or `concat!` was rejected: it changes the strings, and a message is no longer found
    whole by grep.
*   **`matches!` in a closure** of a block is broken inside the block, since rustfmt removes the
    block and joins the line.

### PATTERNS.md

*   **Decided:** every project has a `dev/PATTERNS.md` of its own, the patterns it is built by, one
    rule each with what it rules out and where it is described. The setup skill writes it from a
    template, `skills/setup/templates/dev/PATTERNS.md`, in the form of the other project's: where
    to start, the layers (left out where a project has none), and the entries in groups, each a
    rule, its `**Not:**` and a link.
*   **An example in a file of its own**, `skills/setup/examples/PATTERNS.md`, read by the skill and
    not copied into a project. Decided: a shortened excerpt of the other project's, about eight
    entries over its groups, without its links to issues and the names of its crates, since the
    plugin is published.
*   **One place for each decision.** The section "Principles" of the template of ARCHITECTURE.md
    holds "the decisions the design repeats", which are the entries of PATTERNS.md; it is dropped,
    and ARCHITECTURE.md keeps the overall picture. The other project keeps both and says "where an
    entry and its document differ, the document holds", a copy kept in step by hand. Here an entry
    is its rule, its `Not` and a link; the reasons stand only in the document on the subject.
*   **agent-workflows has one too:** the four principles of `dev/ARCHITECTURE.md` move into a
    `dev/PATTERNS.md`, with the patterns this repository follows, such as one part of the hook per
    owner and a managed file that is a link to its source.
*   **References:** WORKFLOW.md ("Documentation", the steps "Read" and "Plan"), the templates of
    AGENTS.md (a row on any design) and of ARCHITECTURE.md (its list of documents), the reviewer
    (it reads PATTERNS.md and checks that the change follows the entry named), and SKILL.md.
*   **A project set up already** has no PATTERNS.md after `agent-workflows update`, which writes no
    file of the project. WORKFLOW.md makes no exception for it: without one, every new piece is an
    architecture question, which is right. The line in CHANGELOG.md says to write it with the
    setup skill.

### The scripts

The other project's scripts are the starting point; none fits as it is. Every script here follows
the rules of CODING.md on paths, writes what it finds on standard error, passes
`scripts/check-shell.sh`, and gets its tests in `tests/agent-workflows.sh`. Every new check reads
the working tree, as every part of the hook here does, not the index, as two of the other
project's do.

*   **`scripts/rust-text.awk`** (module `rust`) reads a Rust file as one text and steps over its
    comments and literals. It is the reader that `tuple-bindings.sh` holds inline today, taken out
    unchanged but for counting `size` as it reads; `import-blocks.sh` is looked at for it too.
*   **A reader of comments** is taken out of `scripts/wrapping.sh` (decided, over making
    `wrapping.sh` check everything about the prose of comments): which lines of which language are
    comments, and which lines a change adds. Wrapping and what a comment may say are two rules, and
    a script checks one.
*   **A check of issue numbers in comments** (module `issues`), on that reader, for every language
    `wrapping.sh` knows, where the other project's knows `//` in Rust and TypeScript alone. It
    finds a reference as the module writes it (`Issue 07`, a link to `issues/07-…`). It checks the
    files the hook gives it whole, as `wrapping.sh` does: taking an old reference out of a comment
    is a small fix that belongs to the commit touching the file. Whether it reads the reason of
    `#[expect(…, reason = "…")]`, which is no comment to `wrapping.sh`, is decided in its step. Its
    part of the hook belongs to the module.
*   **`scripts/code-width.sh`** (module `rust`) in `40-rust`, after `cargo fmt --check`, which it
    takes for granted. To be fixed: it splits paths by spaces (ShellCheck `SC2046`); it hands the
    paths of files to the shell inside single quotes, so a file with a quote in its name breaks out
    of them, which is avoided by comparing copies in temporary files alone; it reads the edition
    from `Cargo.toml` and gives rustfmt an empty one where there is none; its head has a line break
    in the middle of a sentence. It checks the files it is given whole, as `tuple-bindings.sh`
    does.
*   **`scripts/member-visibility.sh`** (module `rust`) in `40-rust`. It checks only the lines
    changed against `HEAD`, a deliberate difference from the others that its head names: an old
    `pub(crate)` member is not fixed mechanically, since `pub` widens the crate's interface and
    private may break its callers, which is a question of design for a change of its own. To be
    fixed: paths split by spaces and renamed files split at `:` (read by `-z` instead); new files
    not yet added are not checked. A tuple struct on one line is not seen, named in its head.
*   **`scripts/type-size.sh`** (module `rust`) lists the types over about 25 methods and refuses
    nothing; the reviewer runs it, which `reviewer.md` then allows. To be fixed: `#[cfg(test)]` at
    the start of a line passes over the rest of its file, so that the `impl` of another type after
    a guarded block, where the rule of tests puts it, is not counted; an `impl` with nested
    generics (`impl<T: Into<String>> …`) is not recognised and silently not counted; it passes over
    paths of the other project's; it splits paths by spaces. Whether Python, Go, PHP and TypeScript
    have a lint for this is left open.
*   **A script that shows the size of the rulebook** to a project, and the check of the limits in
    the hook of agent-workflows (above).

### Not taken

The other project's rules on its own kernel, managers, specs, conditions, running objects,
policies, errors in a turn, its REST interface, its spans, its test kernel, `arc_swap`, the
monthly raise of versions, stored data without compatibility, the names of its remotes, the use
of an IDE's MCP server for renames, and its checks of its crates, its features and its public
interface: they hold for that project alone.

### Kept, though the other project lacks them

"No test skips itself", "Patterns of a whole value" ([17](17-pattern-of-a-whole-value.md)),
"Written in English", "Consistency" of comments, and the rules for the parts of the hook, which are
shortened.

### Open

*   **The configuration in the documents of the modules.** The blocks of `Cargo.toml`,
    `clippy.toml` and `rustfmt.toml` in rust.md, and their like in the other modules, are needed
    when a project is set up, not in every piece of work. Moving them to a file of each module read
    by the setup skill is an architecture question, since the tests try the settings the documents
    of the modules name.

## Steps

Each step is reviewed and committed on its own.

1.  WORKFLOW.md: the section "The rulebook" and plain sentences, shortened to them, with no rule
    of design changed yet.
2.  CODING.md shortened the same way; what a tool does moves into the heads of its scripts.
3.  The documents of the modules and the reviewer, shortened, one each.
4.  The limits of the managed documents, set at their sizes, and their check in the hook of this
    repository; the script that shows a project the size of its rulebook.
5.  Refactoring: `scripts/rust-text.awk` out of `tuple-bindings.sh`.
6.  Refactoring: the reader of comments out of `scripts/wrapping.sh`.
7.  The principles of WORKFLOW.md and the rules of CODING.md above, with python.md, php.md and
    typescript.md on doc comments.
8.  The rules of rust.md, with `code-width.sh`, `member-visibility.sh` and `type-size.sh`.
9.  The check of issue numbers in comments in the module `issues`.
10. PATTERNS.md: the template, the example, the one of agent-workflows, and the references.

## Done when

Every step above is merged; every managed document keeps its limit; the scripts are managed files
of their modules, run by their parts of the hook as said above, and tried by the tests; the tests,
`scripts/check-shell.sh`, `claude plugin validate .` and the other checks of AGENTS.md pass; every
change to what a project gets has its line in CHANGELOG.md.

## History

**2026-12-20.** Opened at the maintainer's request, after comparing the rulebook here with that of
a neighbouring Rust project, its scripts, its pre-commit hook and its PATTERNS.md. The decisions
marked above were taken by the maintainer in that comparison.

**2026-12-21.** The steps carried out on the branch, each reviewed by the reviewer and committed on
its own, at the maintainer's request to carry out the whole issue and look at it before the merge.
What the steps decided beyond the description above:

*   **`unreachable_pub` is off.** It reports the `pub` method of a type that is `pub(crate)`, which
    the rule that a member is `pub` or private asks for; the maintainer decided for the rule of
    members. The test of the settings of Rust holds that such a method is not reported.
*   **The limits press, they do not cut.** Set first just above the sizes the shortening reached,
    they were raised by the maintainer to a margin of about a tenth, and the rule of AGENTS.md that
    they are only ever lowered became: a change that grows a document makes up for it there where
    it can, never by dropping or softening a rule, and the maintainer raises a limit where a rule
    finds no room. WORKFLOW.md says that shortening never drops or softens a rule.
*   **The reader of comments** shared is `scripts/comments.sh` with `scripts/comments.awk` of
    `core`, used by `wrapping.sh` and `issue-references.sh`. `member-visibility.sh` reads the lines
    a change adds by a reader of its own, like that of `wrapping.sh`, and parses the text of the
    diff for its paths rather than reading them separated by NUL. `import-blocks.sh` stays a reader
    of lines and does not use `rust-text.awk`.
*   **`issue-references.sh`** reads comments as `comments.awk` reads them for the wrapping, so that
    a comment is the same thing to both checks: it does not read a comment after code on its line,
    nor the reason of a silenced lint (`reason = "…"`). A path into `issues/` is a reference only
    with its number and a dash, so that a link to the issues of another tracker is none.
*   **`type-size.sh`** counts an `impl` after a block guarded by `cfg(test)` and one with nested
    generics, reads the paths whole, and passes over no paths of other projects. It takes
    `cfg(not(test))` for code of tests too.
*   **A sourced script sets no options.** shell.md says that `set -eu` begins every script that is
    run; a script another sources, such as `comments.sh`, is never run and would change the
    options of its caller. Its interface is its functions, its variables and the positional
    parameters it sets.
*   **The reviewer runs `scripts/rules-size.sh`,** besides `scripts/type-size.sh`, to weigh how
    much a change grows the rulebook, as "The rulebook" of WORKFLOW.md asks.
*   **Nothing lost in the shortening.** An agent that had not seen the work compared every rule of
    the managed documents on `main` with the branch. What it found softened was restored: the
    answers to a rare case that does no harm (refactoring beside documenting it, the simpler
    chosen), the questions of the self-review, the reason why every line of a document in `dev/`
    costs, and "called from a few places" of small return values.
*   **The configuration in the documents of the modules** stays open, as above.
