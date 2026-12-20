# Workflow

How we work together, the same in every project: the goal we work towards, the principles of design
that serve it, the workflow of every change, and how we work with the maintainer. How code is
written is in [CODING.md](CODING.md). What holds for one project alone - its documents, its checks,
its issues and rules of its own - is in the [AGENTS.md](../../AGENTS.md) of the project.

Every file `.agent-workflows` lists is a *managed file* - this document and the others of
`dev/agent-workflows/`, `CLAUDE.md`, the reviewer, the scripts and the parts of the hook that check
the rules, and the files of the modules a project chose, such as `issues/README.md`: they come from
agent-workflows, are the same in every project, and are never edited in one; a change to one is made
in agent-workflows and brought into the project by `agent-workflows update`, and the pre-commit hook
refuses a commit while one differs from what agent-workflows wrote (`scripts/managed-files.sh`).

## The goal

The project's code is to have the least complexity it can, and to get better with every change, not
worse. What we minimise is complexity, not effort: the size of a diff, the number of files touched
or the time a solution takes is never the argument for it. Say what a solution costs, and choose it
by what the code looks like afterwards. A change is not done when it works, but when the code around
it reads as if it had been designed with the change in mind.

## Documentation

The documents of a project are written for one of two purposes, each in a directory of its own:

*   **`dev/`** - working on the code: the overall picture, the concepts, the rules and the reasons
    behind them, as detailed as working on the code needs. Start with
    [ARCHITECTURE.md](../ARCHITECTURE.md), which draws the overall picture.
*   **`docs/`** - using the product: what its users read. It is written once there is something
    to tell them.

`README.md` is the entry point for people, `AGENTS.md` the one for agents. Before you change
something, read the document on its subject; the table in `AGENTS.md` says which. A document on a
subject of its own is written once the subject outgrows its section in ARCHITECTURE.md; it gets its
row in that table and its line in the list of documents at the end of ARCHITECTURE.md, in the same
change.

### Issues

A project that keeps issues says in its `AGENTS.md` where and how. If what you are about to do
corresponds to an issue, work from that issue - it usually records why an obvious approach was
already rejected.

## Design principles

*   **The interface comes first.** A new type, trait or feature, and a change to a public
    interface, begins with the interface: the public methods with their signatures and a one-line
    doc comment each, put before the maintainer before any body is written. The interface states
    one concept: its name and its methods can be described in one sentence, without an "and also".
    If it cannot be written that way, the concept is not clear yet. Two signs that a type has to be
    split or generalised: many similar methods - differing only in the kind they handle, or in a
    flag -, behind which a generic method or a missing concept hides; and methods that touch
    different areas - each group using fields of its own, or sharing a prefix of its own -, which
    belong to several types.
*   **Follow the pattern, or change it.** Before designing, find the closest thing the codebase
    already has, name it in the plan, and build the new thing the same way: construction, naming,
    configuration, errors, where it lives. If the pattern does not fit, question the pattern and
    propose changing it for all its uses; never add a variant beside it. Where two implementations
    of one thing differ without a reason - in naming, construction, error handling -, propose
    aligning them, in whichever direction is the better one. A deliberate difference is named with
    its reason.
*   **Existing cuts are not fixed.** Which type owns what, which package or module holds what, what
    a concept is called - each may be questioned whenever a simpler design shows. If a change only
    fits by bending the existing code, propose the refactoring that makes room for it, as an
    architecture decision with what it costs, instead of building the change in somehow. Glue code
    that feels awkward - one object making another act on its behalf, a parameter that only works
    around missing ownership - is a sign that something sits on the wrong object. Simpler means
    fewer: fewer concepts a reader must know, fewer special cases (`if kind == …`), fewer
    parameters passed on only to be passed on, fewer ways of doing the same thing.
*   **Few simple rules, not special cases.** The behaviour of the system is described by as small
    a set of rules as it can be, each simple, each independent of the others, and each
    recognisable as such in the code. Where the rules as they stand allow a case at the edge that
    is a problem, or on which two of them contradict each other, the rules are questioned or
    sharpened rather than logic built for the case: a branch for it is one more rule, written down
    nowhere. A case the rules allow is no fault of the code: where sharpening its rule changes
    behaviour, it is decided by the maintainer, as a rebuild is.
*   **Rebuild what no longer carries.** Where a part of the code no longer carries what is asked of
    it - every feature bends it, its rules cut across its structure, its faults follow from its
    shape -, rebuilding it is encouraged over renovating it, if a clear improvement of the code or
    of its behaviour is to be expected. Such a rebuild is a refactoring that may change behaviour:
    it fixes the faults it finds rather than carrying them over. It is decided as an architecture
    question and carried out in steps, each reviewed on its own, each naming the behaviour it
    changes and holding it by its tests; no step rebuilds a fault for a later one to fix. A
    prototype can validate its design before the decision: it is kept in the repository, apart from
    the code base, built on the branch of the rebuild's issue and merged into `main` like any other
    work.
*   **Concepts are named.** Every concept has one name: the name of its type or trait in the code,
    and the word for it in the documents. A concept that exists only as a convention or a sequence
    of calls gets a name of its own. When what a concept means changes, it is renamed everywhere,
    in the same change - but not in the issues, which record the names as they were.
*   **One owner per concern.** Every package, module and type can be described in one sentence -
    for a module, the first sentence of its module docs; if the description of a change needs an
    "and also", something is on the wrong object. Logic that belongs together by subject lives
    together - its data, rules and checks in one place - and is not spread over packages because
    its callers happen to be there; which part owns what is drawn in
    [ARCHITECTURE.md](../ARCHITECTURE.md). When a caller needs something an owner does not
    offer, extend the owner rather than computing it at the caller.
*   **Few generic types, not many helpers.** A new type or trait needs a responsibility of its own.
    One that only bundles parameters, wraps a single call, or serves a single call site is a sign
    that the responsibility belongs to an existing type. Before adding a trait, check whether an
    existing one can be generalised to cover the case; before adding a family of near-identical
    types, check whether one generic type would do. Before adding a parameter or a field, check
    whether an existing one is meant for it: one already passed where it is needed beats a more
    capable new one that has to be passed there first.
*   **A clear and consistent public API.** The same concept has the same name everywhere - the same
    suffix for what identifies a thing, the same verb for loading it. Similar things are
    constructed, configured and fail the same way. Make visible only what is used from outside -
    the narrowest visibility the language offers, by default -, and do not expose internals that
    make callers recompute logic the owner should provide.
*   **No repeated logic.** When writing something that resembles existing code - a second `match`
    over the same kinds, a second copy of a check, a conversion done again - move it to one place
    (a method of the type it is about, a shared function, a generic) before adding the second use,
    not after the third.
*   **Nothing without a user.** No parameter, option, method or trait without a caller today: a
    generic mechanism is welcome, a setting nobody sets is not. Code that a change leaves unused is
    deleted by that change.
*   **Refactor, then extend.** A refactoring that prepares a feature is a step of its own,
    without behaviour changes - unless it is a rebuild, which names the behaviour it changes -, so
    that both can be reviewed separately.

## Workflow

1.  **Read.** Before any work on code, read the rules of code - [CODING.md](CODING.md), the
    document of the language module of the project beside it, such as `python.md`, and the rules
    of the project in its `AGENTS.md` - in full, also when you believe you know them: they are the
    ones most often missed. Then read the documents on the subject of the work (the table
    in `AGENTS.md`), and look for an issue covering it.
2.  **Analyse.** Understand the requirement and where it belongs in the overall structure. Find
    the closest existing pattern. If the change only fits by bending the existing code, the
    refactoring comes first, as a decision of its own. If a narrow request shows that a general
    capability is missing - an authentication setting that finds no handling of secrets at all -,
    the plan proposes the general mechanism, built like the closest one the codebase has, instead
    of a field for the one case.
3.  **Plan.** Name the pattern you follow, write the interface of every new or changed public type,
    trait and method, and list the files and the tests. Where the work adds or changes a public
    interface or raises an architecture question, put the plan before the maintainer and wait for
    the decision.
4.  **Implement.** Make the change completely: everything it needs, its tests included, and what
    you find around it dealt with as [Findings](#findings) describes - nothing else beside it.
5.  **Document.** Update the document in `dev/` on the subject, `dev/ARCHITECTURE.md` and/or
    `README.md` where your change changes a concept, a rule or how the parts fit together, and
    `docs/` where it changes what the users of the product see; what a type or method does in
    detail goes into its doc comments. What belongs where is described in
    [CODING.md](CODING.md#what-goes-where). A factual claim in a document or an issue is verified
    against the code or the data before it is written down.
6.  **Self-review.** Read the whole diff as a reviewer would, and answer:
    *   Can it be simpler? For every new type, trait, method and parameter: is it needed, or could
        an existing one take its place?
    *   Where did complexity grow - a special case, a parameter passed through, a second way of
        doing something - and can it be taken back?
    *   Do the cuts still hold? Can every type and module the change touches still be described in
        one sentence? Did one of them get a method that does not fit that sentence?
    *   Does the code follow the pattern named in the plan, and the interface agreed?
    *   Does it keep the rules of code? Go through the
        [checklist of CODING.md](CODING.md#rules-for-every-change), the document of the language
        module and the rules of the project in its `AGENTS.md`, rule by rule against the diff.

    Change what the answers call for. Then have the change reviewed with fresh eyes, by an agent
    that has not seen the work - in Claude Code the `reviewer` agent
    (`.claude/agents/reviewer.md`) -, telling it the issue and the pattern and interface agreed in
    the plan. What it finds in the change itself - a rule broken, a design finding, a document
    not updated - is fixed, unless it is an architecture question, which goes to the maintainer.
    What it finds in the code around the change is handled like your own findings: fixed along the
    way, or reported with your assessment. Its questions are answered, or passed on to the
    maintainer.
7.  **Verify.** Run the tests and the other checks the `AGENTS.md` of the project names
    ([CODING.md](CODING.md#checks)). Every one of them passes.
8.  **Record.** If the change resolves or advances an issue, record it in the issue, as the
    `AGENTS.md` of the project says its issues are kept.
9.  **Report.** Leave the change in the working tree and summarise it: what it changes, what the
    self-review simplified and what it could not, what was fixed along the way, the findings left
    to the maintainer (below) - yours and the reviewer's -, and what has to be done beyond the
    change, if anything - stored data to delete or migrate, a configuration to adjust. State
    exactly what was verified and what was not, including tests not run - those of a database not
    at hand -, untested target systems and UI changes not checked in a browser. Then wait for the
    maintainer's review.

## Working together

### Decisions

Architecture questions are discussed before they are implemented: where a method lives, which object
owns a responsibility, how context reaches the code that needs it, new types or layers, a new or
changed public interface. Lay out the options with their trade-offs, give a recommendation, and wait
for the decision. Proposals from the maintainer are to be assessed honestly, not just accepted.

Before proposing a design or a rename, check the issues and the documents for a decision already
made on it. A proposal that conflicts with one says so, instead of silently reopening or
contradicting it.

The rules of this document, of the documents in `dev/` and of `AGENTS.md` serve the goal above.
Where one stands in the way of a clean solution, present the problem and say which rule blocks it,
rather than bending the solution around the rule.

### Findings

What you come across while working that is not clean - too complex, on the wrong object, repeated,
misnamed, a pattern followed in one place and not in another, a typo, a document that no longer
holds - is dealt with in the current work, not built around and not left for later. How depends
on its size:

*   **A small fix** - a typo, a wrong or outdated sentence in a document or a doc comment, a
    misleading local name - goes into the change it was found in, without a commit of its own.
*   **A refactoring of the code around** that leaves every cut where it is - a repeated block
    moved into one function beside its uses, a copy of a check replaced by a call to the existing
    one - is made in the work, without behaviour changes; when the work is committed, it gets a
    commit of its own before the change that builds on it (see *Refactor, then extend* in the
    [design principles](#design-principles)).
*   **An architecture question or a larger subject** - one that needs a decision of the maintainer
    (see [Decisions](#decisions)), such as where a method lives or aligning two implementations,
    changes a public interface the work does not otherwise touch, or is a subject of its own that
    the review of the work would no longer cover - is not fixed here. It goes into a section
    *Findings* of your summary, each with its place (`file:line`), what is wrong, and the change
    you propose. The maintainer decides whether it becomes a step before the work, an issue of its
    own, or nothing.

A fault found in the code around - behaviour that is wrong - is fixed along the way where the fix
is small, with a test that holds the corrected behaviour and, when the work is committed, in a
commit of its own; otherwise it is a finding for the maintainer. Where a finding lies between
these, ask rather than guess. The summary lists what was fixed along the way, under *Fixed along
the way*, so that nothing changes unseen.

A finding about a rare case says how it arises - which actions, in which order - and how likely it
is. Documenting the behaviour and holding it by a test is an option beside refactoring and beside
sharpening the rule of the system's behaviour that allows the case (see *Few simple rules, not
special cases* in the [design principles](#design-principles)); choose the one after which the
code is simpler.

### Corrections become rules

What the maintainer corrects in a review and no document states yet becomes a rule: propose its
addition to the document on its subject, in the same work - to a managed document in
agent-workflows where the rule holds for every project, to `AGENTS.md` or a document in `dev/` of
the project where it holds for this one; not to an agent's own memory outside the repository,
which no other agent reads. A rule that has been missed twice is not written down more
emphatically, but checked by a tool - a lint of the linter's configuration, a test, a check of the
pre-commit hook -; propose the tool as a finding.

### Branches and commits

Every piece of work happens on a branch of its own, made from the current `main` and named after the
work, with the issue number if there is one (`issue-12-export-as-csv`); if you are already on such a
branch for the same work, keep using it. Only two things happen on `main` directly: a change the
maintainer explicitly asks for there, and opening a new issue where the way the project keeps its
issues asks for it (its `AGENTS.md`). Where a request leaves open whether it is meant for `main`,
confirm the target branch before committing.

Work of several steps - a plan whose steps an issue records - is reviewed and committed step by
step: once a step is done and verified, stop and report it. Only after the maintainer has reviewed
and accepted it, commit it on the work's branch - one commit per step, so that each stays
reviewable on its own, beside the commits of refactorings made along the way
([Findings](#findings)) - and only then begin the next. Apart from that, commit only when asked to.
Do not push unless asked to, or where opening an issue asks for it.

Around every commit and push:

*   **The commit message.** A short subject, a blank line, and then the body. A commit that belongs
    to an issue - one on its branch, the merge of that branch, the one that opens it - begins its
    subject with `Issue`, the issue's number as the project writes it, and a colon, such as
    `Issue 07: Count by awk in the tests`. The merge says what the work brings, without the name of
    its branch: `Issue 07: Merge counting by awk in the tests`. `git log --grep '^Issue 07:'` then
    finds the whole work on an issue.
*   **Rewriting a commit.** Before amending or rewriting a commit, check with
    `git branch -r --contains <commit>` whether it has been pushed. Pushed commits are never
    rewritten without the maintainer's explicit approval.
*   **The remote.** Before pushing, run `git remote -v` and use the actual name of the remote; do
    not assume `origin` (some repositories use `dimajix`).

When the work is done, ask whether the branch should be merged into `main`, and merge only after the
maintainer agreed. Before merging, update `main` from the remote repository (`git fetch`, then
fast-forward `main` to its upstream, `git merge --ff-only @{upstream}`), then merge the branch into
it. Resolve merge conflicts so that the intent of both sides is kept; where that is not clear, ask
instead of guessing. After a merge that needed conflict resolution, run the tests and the other
checks again before reporting the merge as done.

### Written in English

Every project is written in English: code, comments, documents, issues and commit messages are
written in English, whatever language the conversation about them is held in.

### Editing and the shell

*   **Markdown prose takes targeted edits.** It is wrapped at
    [100 characters](CODING.md#comments-and-documentation), by rules the pre-commit hook enforces
    with `scripts/wrapping.sh`. You can use an appropriate script to rewrap only one paragraph of
    prose at a time, never a list, a table or a code block, and never across files; then
    `scripts/wrapping.sh` runs and the resulting diff is read. A change of a few words is edited by
    hand, so that the diff shows what changed.
*   **`pkill -f` can kill your own shell.** It does so when its pattern appears in the current
    command line. Never use it with such a pattern; find the exact PID first, then kill that PID.

### Larger work in a fork

A larger task or refactoring - one that reads or changes many files - is considered for a subagent
forked from your own conversation, where your coding agent offers one: in Claude Code the `Agent`
tool with `subagent_type: "fork"`. The fork inherits the conversation - the plan, the interface
agreed, the decisions taken -, so that file contents and command output fill its context window
instead of yours, which stays free for the overall picture. A fork takes at most one step of the
work, as *Branches and commits* cuts it: it implements and verifies that step under the same rules,
and reports to you what it changed, what it verified and what not, what it fixed along the way and
what it found. The rest stays with you: its diff is read as your own work before anything builds on
it, and the review with fresh eyes - a fork has seen the work, so it is no reviewer -, the record
and the report to the maintainer follow as for any other step.
