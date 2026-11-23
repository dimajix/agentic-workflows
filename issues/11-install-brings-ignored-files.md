# 11 — An install from a clone brings the files git ignores in managed/

**Status:** done
**Type:** bug
**Priority:** high
**Area:** Tooling and process
**Summary:** bin/agent-workflows takes every file of a module's directory as a managed file, also those git ignores, so an install from a clone with a cache in managed/ writes it into the project and records it, and every other clone of the project then refuses every commit.

## The problem

`files_of` in `bin/agent-workflows` lists the files of a module by
`find . \( -type f -o -type l \)` in its directory of `managed/`. It takes what lies there, not
what agent-workflows holds: a file that git ignores is taken as one of the module's managed files.

Such files are there: ruff, run in `managed/python/dev/agent-workflows/`, left its cache
`.ruff_cache/` with a `.gitignore` and a `CACHEDIR.TAG`. `bin/agent-workflows install python`, run
from this clone, writes both into the project and records them in its `.agent-workflows`:

```
agent-workflows: wrote dev/agent-workflows/.ruff_cache/.gitignore
agent-workflows: wrote dev/agent-workflows/.ruff_cache/CACHEDIR.TAG
```

The `.gitignore` of the cache ignores every file beside it, itself included, so neither is
committed. In every other clone of the project, both are missing, and `scripts/managed-files.sh`
reports them - the pre-commit hook refuses every commit:

```
dev/agent-workflows/.ruff_cache/.gitignore: missing
dev/agent-workflows/.ruff_cache/CACHEDIR.TAG: missing
```

## Why it matters

How it arises: a project set up from a clone of agent-workflows - as README.md describes for use
without Claude Code -, after any tool left a file in `managed/` that git ignores: a cache, a file
of an editor, a build. Nothing at the install says so, and the project breaks only in the next
clone, for everyone but who installed it. An install by the plugin is not affected: Claude Code
copies the plugin from its clone of the marketplace into `~/.claude/plugins/cache/`, without the
files git ignores - and without `.git`. The tests install from this clone too, and their projects
get the cache.

## Considerations

*   **The files git tracks, where agent-workflows is a clone.** `files_of` lists `git ls-files`
    of the module's directory where agent-workflows is a work tree of git, and every file, as now,
    where it is not: the plugin's copy has no `.git`, and holds only what git held. The managed
    files are then what agent-workflows holds, in either case; a file added in a clone but not yet
    committed is brought only once it is added.
*   **Leaving out what git ignores.** `find`, without what `git check-ignore` names, where
    agent-workflows is a clone: brings a new file before it is added, which the tests of a change
    to a module need while it is not committed.
*   **Only the files git tracks.** Breaks the install by the plugin, whose copy has no `.git`.
*   **Deleting the cache.** Fixes this clone and not the next one.

Recommendation: leaving out what git ignores, which keeps a new file of a module working in the
tests before it is committed, and a test that a file git ignores in `managed/` is not installed.

## Done when

`bin/agent-workflows` installs and updates no file of a module that git ignores, from a clone, and
every file from a copy without `.git`, as the plugin's is; a test makes an ignored file in the
`managed/` of a clone and finds it neither written nor recorded.

## History

**2026-11-23.** Opened at the maintainer's request, found while building the module of TypeScript
(issue 08). Tried: an install of `python` from this clone writes and records the two files of
`.ruff_cache/`, and a clone of the project made after it refuses every commit.

**2026-11-23.** Done, as recommended, on the branch `issue-11-install-brings-ignored-files`.
`bin/agent-workflows` tells a clone by a `.git` of its own - a directory, or the file of a
worktree -, and leaves out of the files of a module what `git check-ignore` names there; from a
copy without `.git`, it takes every file, as before, also where the copy lies in another repository,
whose rules are not its own. A file of a module not yet committed is brought, so that the tests of a
change to a module run before it is committed. Where git cannot tell the files it ignores, the
program ends with an error and writes nothing: its callers take the files of a module as a command
of their own, where before a failure on the left of a pipeline would have left a module without
files, and an update would have deleted them in the project. The tests show that a clone brings
neither the cache nor its record but the new file, that a copy without `.git` inside another
repository brings the cache, and that an update from a clone deletes a cache an earlier install
recorded.

A project that recorded such files keeps them in its `.agent-workflows` until an update of the clone
that installed them, where they lie: the update deletes them and their lines, as files no module
brings any more. In another clone of the project, where they are missing, the update refuses, as
`scripts/managed-files.sh` does.

**2026-11-23.** Step 2, as the maintainer decided: an update lets a recorded file be missing that
no module brings any more, since it deletes it anyway, so that a project that recorded such files
is freed in every clone, not only in the one that installed them. `scripts/managed-files.sh` takes
the paths it checks, every managed file where it is given none; the update gives it every recorded
path but those missing that no module brings, and runs the script of agent-workflows, which it
brings, not the copy in the project, which may be one from before. An edited file is still
refused, one deleted anyway too, and so is a missing file a module still brings. A file missing
already is not named as deleted.
