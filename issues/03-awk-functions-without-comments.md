# 03 — Six awk functions of the managed scripts have no comment

**Status:** done
**Type:** refactoring
**Priority:** low
**Area:** Code structure
**Summary:** Six functions in the awk programs of the managed scripts have no comment that says what they do, while every function of the shell around them has one.

## The problem

The rules of this repository ask every function of the shell to have a comment that says what it
does (`AGENTS.md`, "Rules of this project", as of issue 02). The awk programs inside the managed
scripts follow it for most of their functions, but not for six:

*   `managed/issues/issues/generate.sh`: `fail`, `row`, `table` and `open_table`.
*   `managed/rust/scripts/import-blocks.sh`: `report`.
*   `managed/rust/scripts/tuple-bindings.sh`: `check`.

The paths are those after issue 02 is merged. The review of its step 6 found them; the rule was
narrowed to the functions of the shell there, so that it holds, and the functions of awk were left
to this issue.

## What is to be done

Each of the six gets its comment, as the others of its program have one; then the rule in
`AGENTS.md` is widened to the functions of awk as well.

## History

**2026-11-11.** The six functions have their comments. The rule they keep has moved since the
issue was opened: it is in `shell.md` of the module `shell` (issue 05), not in `AGENTS.md`, so it
is widened there, to the functions of a program of `awk`, and holds in every project with the
module.

**2026-11-11.** Done. Every function of the awk programs of the managed scripts has its comment,
and `shell.md` asks it of every one.
