# Workflow

How we work together, the same in every project: the goal, the principles of design, the workflow of
every change, and how we work with the maintainer. How code is written is in [CODING.md](CODING.md).
What holds for one project alone is in its [AGENTS.md](../../AGENTS.md).

The files `.agent-workflows` lists are *managed files*: the documents of `dev/agent-workflows/`,
`CLAUDE.md`, the reviewer, the scripts and parts of the hook that check the rules and measure the
rulebook, and the files of the modules a project chose. They come from agent-workflows and are the
same in every project. A managed file is changed in agent-workflows alone and brought into a project
by `agent-workflows update`; the pre-commit hook refuses a commit while one differs from what
agent-workflows wrote (`scripts/managed-files.sh`).

## The goal

The code has the least complexity it can, and every change leaves it better. We minimise complexity,
not effort: the size of a diff, the number of files touched or the time a solution takes is never
the argument for it. Say what a solution costs, and choose it by what the code looks like
afterwards. A change is done when the code around it reads as if it had been designed with the
change in mind.

## Documentation

`dev/` holds what working on the code needs: the overall picture, the concepts, the rules and their
reasons, starting with [ARCHITECTURE.md](../ARCHITECTURE.md). `docs/` holds what the users of the
product read, once there is something to tell them. `README.md` is the entry point for people,
`AGENTS.md` the one for agents.

Before you change something, read the document on its subject; the table in `AGENTS.md` says which.
A subject that outgrows its section in ARCHITECTURE.md gets a document of its own, with its row in
that table and its line in the list of documents of ARCHITECTURE.md, in the same change.

A project that keeps issues says in its `AGENTS.md` where and how. Work that an issue covers starts
from the issue: it often records why an obvious approach was rejected.

## Design principles

*   **The interface comes first.** A new type, trait or feature, and a change of a public interface,
    starts with the interface: the public methods, their signatures and a one-line doc comment each,
    put before the maintainer before any body is written. The interface states one concept,
    described in one sentence without "and also"; if that sentence cannot be written, the concept is
    not clear yet. Many similar methods that differ only in a kind or a flag hide a generic method
    or a missing concept. Groups of methods that each use fields of their own, or share a prefix of
    their own, belong to several types.
*   **Follow the pattern, or change it.** Find the closest thing the codebase has, name it in the
    plan, and build the new thing the same way: construction, naming, configuration, errors, place.
    If the pattern does not fit, propose changing it for all its uses; never add a variant beside
    it. Where two implementations of one thing differ without a reason, propose aligning them, in
    whichever direction is better. A deliberate difference states its reason.
*   **Existing cuts are not fixed.** Which type or module owns what, and what a concept is called,
    may be questioned whenever a simpler design shows. A change that fits only by bending the code
    gets the refactoring proposed first, as an architecture decision with its cost. Awkward glue
    (one object making another act for it, a parameter that works around missing ownership) means
    that something sits on the wrong object. Simpler means fewer: concepts a reader must know,
    special cases (`if kind == …`), parameters passed on only to be passed on, ways of doing the
    same thing.
*   **Few simple rules, not special cases.** The behaviour of the system is described by as few
    rules as it can be, each simple, independent of the others and recognisable in the code. Where
    the rules allow a case at the edge that is a problem, or two of them contradict each other, the
    rules are questioned or sharpened instead of logic built for the case: such a branch is one more
    rule, written down nowhere. A case the rules allow is no fault of the code; where sharpening its
    rule changes behaviour, the maintainer decides.
*   **Rebuild what no longer carries.** Code that no longer carries what is asked of it (every
    feature bends it, its rules cut across its structure, its faults follow from its shape) is
    better rebuilt than renovated where a clear improvement is expected. A rebuild is a refactoring
    that may change behaviour: it fixes the faults it finds. It is decided as an architecture
    question and carried out in steps, each reviewed on its own, naming the behaviour it changes and
    holding it by tests. No step rebuilds a fault for a later one to fix. A prototype may validate
    the design before the decision; it is kept in the repository apart from the code base, built on
    the rebuild's branch and merged like any other work.
*   **Concepts are named.** Every concept has one name: its type in the code, its word in the
    documents. A concept that exists only as a convention or a sequence of calls gets a name. A
    changed meaning renames the concept everywhere in the same change, but not in the issues, which
    keep the names as they were.
*   **One owner per concern.** Every package, module and type is described in one sentence; a
    module's is the first sentence of its module docs. A change whose description needs "and also"
    puts something on the wrong object. The data, rules and checks of one subject live in one place,
    not where their callers happen to be; [ARCHITECTURE.md](../ARCHITECTURE.md) draws which part
    owns what. A caller that needs what an owner does not offer extends the owner instead of
    computing it itself.
*   **Few generic types, not many helpers.** A type or trait needs a responsibility of its own. One
    that only bundles parameters, wraps one call or serves one call site belongs to an existing
    type. Before adding a trait, check whether an existing one generalises; before adding a family
    of near-identical types, whether one generic type would do; before adding a parameter or a
    field, whether an existing one is meant for it. One already passed where it is needed beats a
    more capable one that has to be passed there first.
*   **A clear and consistent public API.** The same concept has the same name everywhere: the same
    suffix for what identifies a thing, the same verb for loading it. Similar things are made,
    configured and fail alike. Only what is used from outside is visible, at the narrowest
    visibility the language offers, and no internal makes callers recompute what the owner should
    provide.
*   **No repeated logic.** Code that resembles existing code (a second `match` over the same kinds,
    a copied check, a conversion done again) moves to one place before the second use: a method of
    its type, a shared function or a generic.
*   **Nothing without a user.** No parameter, option, method or trait without a caller today. A
    generic mechanism is welcome, a setting nobody sets is not. Code a change leaves unused is
    deleted by that change.
*   **Refactor, then extend.** A refactoring that prepares a feature is a step of its own, without
    behaviour changes but those a rebuild names, so that both are reviewed separately.

## Workflow

1.  **Read** the rules of code in full before any work on code, also when you believe you know them:
    [CODING.md](CODING.md), the document of the project's language module beside it, and the rules
    of the project in its `AGENTS.md`. They are the rules most often missed. Then read the documents
    on the subject of the work, and look for an issue covering it.
2.  **Analyse** where the requirement belongs in the overall structure, and find the closest
    existing pattern. If the change fits only by bending the code, the refactoring comes first, as a
    decision of its own. A narrow request that shows a general capability missing gets the general
    mechanism proposed, built like the closest one the codebase has, not a field for the one case.
3.  **Plan:** the pattern you follow, the interface of every new or changed public type, trait and
    method, the files and the tests. A plan that adds or changes a public interface or raises an
    architecture question goes before the maintainer; wait for the decision.
4.  **Implement** the change completely, its tests included, and what you find around it as
    [Findings](#findings) says; nothing else beside it.
5.  **Document** what the change changes. A concept, a rule or how the parts fit together goes into
    the document on its subject in `dev/`, into `dev/ARCHITECTURE.md` or into `README.md`. What
    users see goes into `docs/`, the detail of a type or method into its doc comments
    ([What goes where](CODING.md#what-goes-where)). A factual claim in a document or an issue is
    verified against the code or the data before it is written.
6.  **Self-review** the whole diff as a reviewer would:
    *   Can it be simpler? Is every new type, trait, method and parameter needed, or could an
        existing one take its place?
    *   Where did complexity grow (a special case, a parameter passed through, a second way of doing
        something), and can it be taken back?
    *   Can every type and module the change touches still be described in one sentence, and did one
        of them get a method that does not fit it?
    *   Does it follow the pattern of the plan and the interface agreed?
    *   Does it keep the [checklist of CODING.md](CODING.md#rules-for-every-change), the document of
        the language module and the rules of `AGENTS.md`, rule by rule against the diff?

    Change what the answers call for. Then have the change reviewed by an agent that has not seen
    the work (in Claude Code the `reviewer` agent), told the issue, the pattern and the interface
    agreed. What it finds in the change is fixed, unless it is an architecture question for the
    maintainer; what it finds around the change is handled as your own findings. Its questions are
    answered or passed on to the maintainer.
7.  **Verify:** the tests and the other checks the project's `AGENTS.md` names
    ([CODING.md](CODING.md#checks)) all pass.
8.  **Record** in the issue what the change resolves or advances, as the project keeps its issues.
9.  **Report** the change and leave it in the working tree: what it changes, what the self-review
    simplified and what not, what was fixed along the way, the findings left to the maintainer
    (yours and the reviewer's), and what has to be done beyond it, such as stored data to delete or
    migrate, or a configuration to adjust. State exactly what was verified and what not: tests not
    run, untested target systems, a UI not checked in a browser. Then wait for the maintainer's
    review.

## Working together

### Decisions

Architecture questions are discussed before they are implemented: where a method lives, which object
owns a responsibility, how context reaches the code that needs it, new types or layers, a new or
changed public interface. Lay out the options with their trade-offs, recommend one, and wait for the
decision. Assess the maintainer's proposals honestly; do not just accept them. Before proposing a
design or a rename, check the issues and the documents for a decision already made, and say where
the proposal conflicts with one. Where a rule stands in the way of a clean solution, name the rule
and the problem instead of bending the solution around it.

### Findings

What is not clean is dealt with in the current work, not built around and not left for later: what
is too complex, on the wrong object, repeated or misnamed, a pattern kept in one place and not
another, a typo, a document that no longer holds. How depends on its size:

*   **A small fix** (a typo, a wrong sentence, a misleading local name) goes into the change,
    without a commit of its own.
*   **A refactoring around the change** that leaves every cut where it is (a repeated block moved
    into one function, a copied check replaced by a call) is made in the work, without behaviour
    changes, and committed on its own before the change that builds on it.
*   **An architecture question or a larger subject** is not fixed here: what needs a decision of the
    maintainer, changes a public interface the work does not otherwise touch, or is a subject the
    review of the work would no longer cover, such as aligning two implementations. It goes into the
    summary under *Findings*, with its place (`file:line`), what is wrong and the change you
    propose. The maintainer decides whether it becomes a step before the work, an issue, or nothing.

A fault found around the change, behaviour that is wrong, is fixed along the way where the fix is
small, with a test that holds the corrected behaviour, in a commit of its own; otherwise it is a
finding for the maintainer. In between, ask rather than guess. The summary lists *Fixed along the
way*, so that nothing changes unseen.

A finding about a rare case says how it arises (which actions, in which order) and how likely it is.
Documenting the behaviour and holding it by a test is an option beside refactoring and beside
sharpening the rule of the system's behaviour that allows the case; choose the one after which the
code is simpler.

### The rulebook

The rulebook is this document, CODING.md, the document of the project's language module and its
`AGENTS.md`. It is read before the work it governs, so every line of it costs every reader.

*   **Corrections become rules.** What the maintainer corrects and no document states yet becomes a
    rule, proposed in the same work: in a managed document of agent-workflows where it holds for
    every project, in `AGENTS.md` or a document in `dev/` where it holds for this one. Never into an
    agent's own memory outside the repository, which no other agent reads.
*   **A new rule replaces, sharpens or merges** an existing one where it can.
    `scripts/rules-size.sh` shows the size of the rulebook, and how much a change grows it.
*   **A rule missed twice is checked by a tool** (a lint, a test, a check of the pre-commit hook),
    not written more emphatically; propose the tool as a finding. A rule a tool checks is stated in
    one line, with its tool.
*   **Rules are terse,** in [plain sentences](CODING.md#comments-and-documentation), without
    examples the code shows anyway. A rule that only a document states is moved, not dropped, when
    the document is shortened.

### Branches and commits

*   **Every piece of work has a branch** from the current `main`, named after it, with the issue
    number if there is one (`issue-12-export-as-csv`); already on such a branch for the same work,
    keep it. On `main` directly happen only a change the maintainer explicitly asks for there and
    the opening of an issue where the project's way of keeping issues asks for it. Where a request
    leaves the branch open, confirm it before committing.
*   **Work of several steps** is reviewed and committed step by step: a step done and verified is
    reported, and you stop. It is committed after the maintainer reviewed and accepted it, one
    commit per step beside the refactorings along the way; then the next begins. Otherwise commit
    only when asked. Push only when asked, or where opening an issue asks for it.
*   **A commit message** is a short subject, a blank line, and the body. A commit that belongs to an
    issue (on its branch, its merge, the one that opens it) begins its subject with `Issue`, the
    number as the project writes it, and a colon: `Issue 07: Count by awk in the tests`. The merge
    says what the work brings, not the name of its branch:
    `Issue 07: Merge counting by awk in the tests`.
*   **Before amending or rewriting a commit,** check whether it was pushed
    (`git branch -r --contains <commit>`). A pushed commit is not rewritten without the maintainer's
    explicit approval.
*   **The remote** is used by its actual name (`git remote -v`); do not assume `origin`.
*   **Merging.** When the work is done, ask whether to merge it into `main`, and merge only after
    the maintainer agreed: `git fetch`, `git merge --ff-only @{upstream}` on `main`, then merge the
    branch. Resolve conflicts keeping the intent of both sides, or ask where it is not clear. After
    a resolved conflict, run the tests and the checks again before reporting the merge.

### Written in English

Code, comments, documents, issues and commit messages are written in English, whatever language the
conversation is held in.

### Editing and the shell

*   **Markdown prose takes targeted edits.** It wraps at
    [100 characters](CODING.md#comments-and-documentation), checked by `scripts/wrapping.sh`. A
    script may rewrap one paragraph of prose at a time, never a list, a table or a code block, never
    across files; then run `scripts/wrapping.sh` and read the diff. A change of a few words is
    edited by hand, so that the diff shows it.
*   **`pkill -f` can kill your own shell** when its pattern is in the current command line. Never
    use it so; kill the exact PID.

### Larger work in a fork

A step that reads or changes many files is considered for a subagent forked from your conversation,
where your coding agent offers one (in Claude Code, `Agent` with `subagent_type: "fork"`). The fork
inherits the plan, the interface and the decisions, and its context fills with the files instead of
yours. It takes at most one step, under the same rules, and reports what it changed, what it
verified and what not, what it fixed and what it found. Its diff is read as your own work before
anything builds on it. The record and the report stay yours, and so does the review with fresh eyes,
since a fork has seen the work.
