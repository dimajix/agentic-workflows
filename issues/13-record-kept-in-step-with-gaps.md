# 13 — bin/agent-workflows keeps the record in step with the files with three gaps

**Status:** open
**Type:** bug
**Priority:** low
**Area:** Tooling and process
**Summary:** bin/agent-workflows keeps the record of a project's managed files in step with the files with three gaps, each in a rare case: a write that fails part way leaves new files beside the old record, the record is read by two parsers that differ, and a recorded path is given to grep where a leading dash would make it an option.

## The problem

The review of issue 11 found three gaps around the change, in how `bin/agent-workflows` writes the
managed files and the record `.agent-workflows`, and reads them back.

**A write is not rolled back.** `write` writes every file into the temporary directory
`mktemp -d` makes, then moves them into the project one by one (`mv "$stage/files/$path" "$path"`)
and the record last (`mv "$stage/record" .agent-workflows`). The temporary directory lies where the
system keeps them - `/tmp`, an overlay here, while the repository lies on NFS -, so `mv` copies
across file systems and can fail part way, on a full disk for one. New files then lie beside the
old record: `scripts/managed-files.sh` reports them as edited here, every later update refuses, and
so does the pre-commit hook, every commit; the project is repaired by hand alone. CODING.md asks an
operation that fails part way to set back what it stored ("Rolling back").

**The record is read twice.** `recorded` in `bin/agent-workflows` reads the paths by
`sed -n 's/^file [0-9a-f]* //p'`, `scripts/managed-files.sh` by `read -r kind hash path`. `read`
strips white space at the ends of a path, sed keeps it; since issue 11, the update hands the paths
read by one to the other, which compares them as strings. A managed path ending in a space would be
checked by neither when paths are given. None of the managed files has such a name.

**A recorded path is a pattern of grep.** `write` asks whether a file is managed already by
`grep -qxF "$path"`, without `-e`; a path beginning with `-` would be read as options. The other
calls of grep on paths in `bin/agent-workflows` give `-e` since issue 11. None of the managed files
has such a name.

## Why it matters

The first gap breaks a project where it happens, and needs a full disk or a failing network file
system in the middle of an update; the other two need a managed file of an unusual name, which none
has. Each is rare. They are kept together since all three are about one thing, the record kept in
step with the files, and a change to one touches the code of the others.

## Considerations

*   **Rolling back, by renaming.** The temporary directory is made inside the project, under
    `.git/`, which git neither tracks nor shows: `mv` within one file system is a rename, which
    either happens or does not. A failure part way through the renames is then all but impossible,
    though not ruled out.
*   **Rolling back, by keeping the old files.** `write` moves each replaced file aside before it
    moves the new one in, and moves them back on a failure: rolled back in every case, at the cost
    of more code in the one program every project depends on.
*   **The record first.** Writing the record before the files makes a failure leave old files beside
    a new record, which the next update writes anew - but `scripts/managed-files.sh` reports them as
    edited, and the update refuses to start. It moves the problem, and does not solve it.
*   **One parser of the record.** `scripts/managed-files.sh` and `recorded` read the record the
    same way, by one form that keeps the path whole - `sed` in both, or a reading by `read` that
    keeps white space (`IFS=` for the last field is not enough, since `read` splits the fields by
    it). Or the record names its limit: no managed path ends in white space, which a test of the
    sources of `managed/` holds.
*   **`-e` before the path**, as the other calls of grep in `bin/agent-workflows` give it.

## Done when

An update that fails part way leaves the project as it was, or as close as the chosen way allows,
and a test shows it; the paths of the record are read the same way wherever they are read, or the
limit is named and held by a test; no path is given to grep without `-e`.

## History

**2026-11-23.** Opened at the maintainer's request, from the review of step 2 of issue 11, which
found the three gaps in the code around the change.
