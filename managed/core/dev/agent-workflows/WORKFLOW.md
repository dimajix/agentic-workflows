# Workflow

How we work together, the same in every project. How code is written is in [CODING.md](CODING.md).
What holds for one project alone is in its [AGENTS.md](../../AGENTS.md).

The files `.agent-workflows` lists are *managed files*: the documents of `dev/agent-workflows/`,
`CLAUDE.md`, the reviewer, the scripts and parts of the hook that check the rules and measure the
rulebook, and the files of the modules a project chose. A managed file, the same in every project,
is changed in agent-workflows alone and brought into a project by `agent-workflows update`; the
pre-commit hook refuses a commit while one differs from what agent-workflows wrote
(`scripts/managed-files.sh`).

## The goal

The code has the least complexity it can, and every change leaves it better. We minimise complexity,
not effort: the size of a diff, the number of files touched or the time a solution takes is never
the argument for it. Say what a solution costs, and choose it by what the code looks like
afterwards. A change is done when the code around it reads as if it had been designed with the
change in mind.

## Documentation

`dev/` holds what working on the code needs: the overall picture, the concepts, the rules and their
reasons, starting with [ARCHITECTURE.md](../ARCHITECTURE.md) and the patterns of
[PATTERNS.md](../PATTERNS.md). `docs/` holds what the users of the product read, once there is
something to tell them. `README.md` is the entry point for people, `AGENTS.md` the one for agents.

Before you change something, read the document on its subject; the table in `AGENTS.md` says which.
A subject that outgrows its section in ARCHITECTURE.md gets a document of its own, in the same
change with its row in that table and its line in the list of documents of ARCHITECTURE.md.

A project that keeps issues says in its `AGENTS.md` where and how. Work that an issue covers starts
from the issue: it often records why an obvious approach was rejected.

## Design principles

*   **The interface comes first.** A new type, trait or feature, and a change of a public interface,
    starts with the interface: the public methods, their signatures and a one-line doc comment each,
    put before the maintainer before any body is written. The interface states one concept,
    described in one sentence without "and also", or the concept is not clear yet. Many similar
    methods that differ only in a kind or a flag hide a generic method or a missing concept.
*   **Follow the pattern, or change it.** Build the new thing by the entry of PATTERNS.md it
    follows, the same way as the closest thing the codebase has: construction, naming,
    configuration, errors, place. A piece no entry covers, or a pattern that does not fit, goes
    before the maintainer with a proposed entry, or a change of the pattern for all its uses; never
    add a variant beside it. A pattern decided becomes its entry. Where two implementations of one
    thing differ without a reason, propose aligning them, in whichever direction is better. A
    deliberate difference states its reason.
*   **Concepts need a reason.** A new concept protects something (a trust boundary, concurrency,
    persistence) or opens something (an extension point). Otherwise it is a method or a value of an
    existing one. A rule that needs an exception points to a cut that is wrong. Simpler means fewer:
    concepts a reader must know, special cases (`if kind == …`), parameters passed on only to be
    passed on, ways of doing the same thing.
*   **Existing cuts are not fixed.** Which type or module owns what, and what a concept is called,
    may be questioned whenever a simpler design shows. A change that fits only by bending the code
    gets the refactoring proposed first, as an architecture decision with its cost. Awkward glue
    (one object making another act for it, a parameter that works around missing ownership) means
    that something sits on the wrong object.
*   **Names follow concepts.** Every concept has one name: its type in the code, its word in the
    documents. One name may stand for one concept in several modules, never for two concepts. A
    concept that exists only as a convention or a sequence of calls gets a name, and what is
    measured on the scale of an existing one takes its type. A type is named by a noun; a concept
    that finds no name is probably none. A changed meaning renames the concept everywhere in the
    same change; the issues keep the names as they were. A project names its conventions of names in
    its PATTERNS.md.
*   **Few simple rules, not special cases.** The behaviour of the system is described by as few
    rules as it can be, each simple and independent of the others. A rule is a check of its own in
    the code, named for what it requires, on the type whose data it reads, its doc comment stating
    the rule. Where a case at the edge does harm, or two rules contradict each other, the rules are
    questioned or sharpened so that the case cannot arise. Logic built for the case is one more
    rule, written down nowhere, and a case the rules allow is no fault of the code. Where the case
    does no harm, documenting it and holding it by a test stands beside refactoring and beside
    sharpening the rule, and the one after which the code is simpler is chosen. Where sharpening a
    rule changes behaviour, the maintainer decides.
*   **One owner per concern.** Every package, module and type is described in one sentence, a
    module's in its [module docs](CODING.md#comments-and-documentation). A change whose description
    needs "and also" puts something on the wrong object. The data, rules and checks of one subject
    live in one place, not where their callers happen to be; [ARCHITECTURE.md](../ARCHITECTURE.md)
    draws which part owns what.
*   **Methods are generic, callers specialise.** The owner offers what holds of its concept, and a
    method says what it does to its concept, not what a caller needs it for. A caller that lacks
    something of the concept extends the owner, and composes itself only what its case needs. A
    second caller with the same need makes the owner's method more general, never a second one.
*   **Reachability is decided.** At a trust boundary the interface is the list of what is granted,
    and nothing it hands out reaches past it. Inside a boundary a broad interface is fine. What can
    be derived from what is granted is derived by the owner, not granted again. Only what is used
    from outside is visible, at the narrowest visibility the language offers.
*   **A large type orchestrates its parts.** Groups of methods on data of their own, or with a
    prefix of their own, are cut out as parts that own their data. The orchestrator builds the
    parts, hands each what it needs and decides the order. A part is cut by its data, not its code,
    and one testable without its orchestrator is cut well. A type of more than about 25 methods is
    looked at; the number is a pointer, not a limit.
*   **Few generic types, not many helpers.** A type or trait needs a responsibility of its own. One
    that only bundles parameters, wraps one call or serves one call site belongs to an existing
    type. Before adding a trait, a parameter or a field, check whether an existing one generalises
    or is meant for it, and before a family of near-identical types, whether one generic type would
    do. One already passed where it is needed beats a more capable one that has to be passed there
    first.
*   **No repeated logic.** The rules and checks of one concern live in one place, as *One owner per
    concern* says. Other logic that must agree everywhere (a second `match` over the same kinds, a
    copied check) moves to one place by its third use at the latest: a method of its type, a shared
    function or a generic. Before that, and for any other code of the same shape, it moves only
    where the call reads better than the copy: its name says what it does, so that a reader need not
    read its body, and it takes no parameter that only covers the differences of its callers. A
    short block plain at a glance stays, aligned with its copies.
*   **Nothing without a user.** No parameter, option, method or trait without a caller today. A
    generic mechanism is welcome, a setting nobody sets is not. A test is no user: a public method
    that only tests call belongs to the interface of its concept and stays, or moves to what the
    type offers tests. Code a change leaves unused is deleted by that change.
*   **Restructure, then extend, or rebuild.** A refactoring that prepares a feature is a step of its
    own, without behaviour changes, so that both are reviewed separately. Code that no longer
    carries what is asked of it (every feature bends it, its rules cut across its structure, its
    faults follow from its shape) is rebuilt rather than renovated where a clear improvement is
    expected. A rebuild is an architecture question. It fixes the faults it finds, in steps each
    reviewed on its own, naming the behaviour it changes and holding it by tests. No step rebuilds a
    fault for a later one to fix. A prototype may validate the design before the decision; it is
    kept in the repository apart from the code base, built on the rebuild's branch and merged like
    any other work.

## Workflow

1.  **Read** the rules of code in full before any work on code, also when you believe you know them:
    [CODING.md](CODING.md), the document of the project's language module beside it, and the rules
    of the project in its `AGENTS.md`: the rules most often missed. Then read PATTERNS.md and the
    documents on the subject of the work, and look for an issue covering it.
2.  **Analyse** where the requirement belongs in the overall structure. A narrow request that shows
    a general capability missing gets the general mechanism proposed, built like the closest one the
    codebase has, not a field for the one case.
3.  **Plan:** the entry of PATTERNS.md each new piece follows, the interface of what is new or
    changed, the files and the tests. A plan that adds or changes a public interface, has a piece
    that follows no entry, or raises another architecture question goes before the maintainer; wait
    for the decision.
4.  **Implement** the change completely, its tests included, and what you find around it as
    [Findings](#findings) says; nothing else beside it.
5.  **Document** what the change changes: a concept, a rule or how the parts fit together in `dev/`
    or `README.md`, what users see in `docs/`, the detail of a type or method in its doc comments
    ([What goes where](CODING.md#what-goes-where)). A factual claim in a document or an issue is
    verified against the code or the data before it is written.
6.  **Self-review** the whole diff as a reviewer would. Can it be simpler: is every new type,
    trait, method and parameter needed, or could an existing one take its place? Where did
    complexity grow (a special case, a parameter passed through, a second way of doing something),
    and can it be taken back? Can every type and module the change touches still be described in
    one sentence, and did one get a method that does not fit it? Does it keep every principle
    above, the pattern of the plan, the interface agreed, and the
    [checklist of CODING.md](CODING.md#rules-for-every-change), the document of the language module
    and the rules of `AGENTS.md`, rule by rule against the diff?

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
    (yours and the reviewer's), and what has to be done beyond it, such as stored data to migrate or
    a configuration to adjust. State exactly what was verified and what not: tests not run, untested
    target systems, a UI not checked in a browser. Then wait for the maintainer's review.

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
is too complex, on the wrong object, repeated against *No repeated logic* or misnamed, a typo, a
document that no longer holds. How depends on its size:

*   **A small fix** (a typo, a wrong sentence, a misleading local name) goes into the change,
    without a commit of its own.
*   **A refactoring around the change** that leaves every cut where it is (repeated logic moved
    into one function, a copied check replaced by a call) is made in the work, without behaviour
    changes, and committed on its own before the change that builds on it.
*   **An architecture question or a larger subject** is not fixed here: what needs a decision of the
    maintainer, changes a public interface the work does not otherwise touch, or is a subject the
    review of the work would no longer cover or that would make more diff than the work itself. It
    goes into the summary under *Findings*, with its place (`file:line`), what is wrong and the
    change you propose. The maintainer decides whether it becomes a step before the work, an issue,
    or nothing.

A fault found around the change, behaviour that is wrong, is fixed along the way where the fix is
small, with a test that holds the corrected behaviour, in a commit of its own; otherwise it is a
finding for the maintainer. In between, ask rather than guess. The summary lists *Fixed along the
way*, so that nothing changes unseen.

A finding about a rare case says how it arises (which actions, in which order) and how likely it
is, and is answered as [Few simple rules](#design-principles) says.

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
    examples the code shows anyway. Shortening a document never drops or softens a rule: one that
    only the document states is moved, and one that loses its meaning in fewer words keeps them.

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

*   **Markdown prose takes targeted edits.** A script may rewrap one paragraph of prose at a time,
    never a list, a table or a code block, never across files; then run `scripts/wrapping.sh` and
    read the diff. A change of a few words is edited by hand, so that the diff shows it.
*   **`pkill -f` can kill your own shell** when its pattern is in the current command line: kill the
    exact PID.
*   **Long runs go to the background** (the test suite, a commit through the hook), so that the
    next steps can be discussed meanwhile; the working tree stays untouched until they end.

### Larger work in a fork

A step that reads or changes many files is considered for a subagent forked from your conversation,
where your coding agent offers one (in Claude Code, `Agent` with `subagent_type: "fork"`). The fork
inherits the plan, the interface and the decisions, and its context fills with the files instead of
yours. It takes at most one step under the same rules, and reports what it changed, verified, fixed
and found, and what it did not verify. Its diff is read as your own work before anything builds on
it. The record, the report and the review with fresh eyes stay yours, since a fork has seen the
work.
