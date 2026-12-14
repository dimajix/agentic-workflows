# 19 — scripts/wrapping.sh checks the comments of vendored files

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Tooling and process
**Summary:** scripts/wrapping.sh checks every file with an extension it knows, also one a project marks `linguist-vendored` in its .gitattributes, so a library kept in the repository as it was published fails the check and the pre-commit hook refuses its commit.

## The problem

`scripts/wrapping.sh` decides by the path alone whether the rules cover a file: a Markdown document
in the directories it names, a source file whose extension it knows, a file whose first line begins
with `#!`. A project that keeps a library of someone else in its repository - a JavaScript library
under `lib/`, as it was published - has its comments checked as if they were the project's own. Such
a file is marked `linguist-vendored` in `.gitattributes` where the project tells git and its hosts
that it is not its own code; the script does not read the attribute.

Tried in a repository with `lib/** linguist-vendored` in its `.gitattributes`: `lib/jquery.js` with
a comment of 146 characters fails the script both as an untracked file without arguments and given
as an argument, so the pre-commit hook, which gives it the files of a commit, refuses the commit.

## Why it matters

The rules of CODING.md are the rules of the project's code. A vendored file is not rewrapped by the
project - it is replaced by the next release of the library -, so the check finds what nobody is to
fix, and the only way past it is to commit without the hook.

## Considerations

*   **The attribute `linguist-vendored`.** The script asks git for it (`git check-attr`) and passes
    over a file that has it set, in both of its ways of finding files. It is the attribute such a
    file already carries in many projects, for the statistics of languages and the diffs of their
    host, so no project marks a file twice. A file marked `linguist-vendored=false` or
    `-linguist-vendored` stays checked, as it does for the hosts.
*   **An attribute of its own,** such as `-wrapping`. It would say exactly what it does, but would
    be a second name for what `linguist-vendored` already says, set beside it in every project.
*   **`linguist-generated` too.** Generated files are not written by hand either; but some of them
    are generated from prose that is - `issues/INDEX.md` from the summaries of the issues -, and
    their wrapping is the one place a line too long shows. Left out until a project needs it.
*   **CODING.md.** It names the files `scripts/wrapping.sh` checks; it would name the exception, and
    the head of the script with it.

## Done when

`scripts/wrapping.sh` passes over a file marked `linguist-vendored`, given as an argument and found
without arguments, and checks one marked `linguist-vendored=false` or `-linguist-vendored`;
CODING.md and the comment at the head of the script say so; the tests try an unwrapped `.js` file
marked vendored, which passes both ways, the same file without the attribute, which fails, and the
file with the attribute unset, which fails; `scripts/check-shell.sh` passes for the script.

## History

**2026-12-14.** Opened at the maintainer's request. Tried: an unwrapped `.js` file under a path
marked `linguist-vendored` fails the script with and without arguments.

**2026-12-14.** Done, as the maintainer's task asked, which came from a project that serves
`public/assets/vendor/jsQR.js` as it is published and could not commit it: `scripts/wrapping.sh`
asks git for `linguist-vendored` (`git check-attr`) and passes over a file that has it, given as an
argument and found without arguments, also before its first commit, since git reads the
`.gitattributes` of the working tree. As for GitHub's Linguist, every value but `false` marks a
file, and `-linguist-vendored` does not. A source in `managed/` or a template of a skill is passed
over where either its own path or that of the file it becomes is marked: asking the first path too
keeps one `case` in the script, and holds for a project with a directory `managed/` of its own.
CODING.md says how a project marks such files. `linguist-generated` stays checked.
