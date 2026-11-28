# Shell

The rules of [CODING.md](CODING.md) in their form in POSIX shell, the same in every project with
shell scripts, each with what checks it. It is read with CODING.md, whose sections it follows; what
is not named here holds as CODING.md says. The project names in its `AGENTS.md` what this document
leaves to it: a silencing of ShellCheck for a whole file.

A shell script is a file whose first line is `#!/bin/sh`, written for any POSIX `sh` and `awk`,
checked by ShellCheck 0.11 or later - the codes of its findings change between its versions, and a
silencing names one - and laid out by shfmt 3.7 or later. A script of another shell, such as Bash,
is not one; its rules are the project's, named in its `AGENTS.md`.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The layout of the code and the linter | `scripts/check-shell.sh` | yes, on the shell scripts the commit adds or changes |

The project names it in the table of checks of its `AGENTS.md`, beside the tests of its scripts, if
it has any. The part of the hook `.githooks/pre-commit.d/40-shell` runs it. The script runs
ShellCheck and shfmt on the shell scripts: without files, on every one git tracks; given files, on
those of them that are shell scripts. A link is passed over, so that a script reached through a
link is checked once, at its source.

### The configuration

ShellCheck runs with its defaults. A project may turn on optional checks of its own in a
`.shellcheckrc` at its top, which ShellCheck finds from the directory of a script upwards; it never
disables one there.

shfmt runs with the options `-ln posix -i 4 -ci -bn`, which `scripts/check-shell.sh` gives it, so
that an `.editorconfig` of the project, which shfmt reads only without them, does not change them:
the layout is the same in every project, and a project does not set it. shfmt with these options
and `-w` lays a script out.

### What the checks hold

*   **Silenced on the command, with the reason.** Where ShellCheck is wrong for a case, the case is
    silenced on that command alone, by `# shellcheck disable=<code> # <reason>` before it. A
    silencing for a whole file stands before its first command, and only where the `AGENTS.md` of
    the project names it with its reason.
*   **Code is laid out by shfmt:** indented by four spaces, the patterns of a `case` one level
    in, and a line broken before `&&`, `||` or `|`, which begins the next line. shfmt keeps no
    width of lines: where a command does not fit, the author breaks it by `\`. shfmt keeps the
    break, indents the line that goes on by one level, and puts the `then` or `do` of a condition
    so broken at the end of its last line.
*   **What ShellCheck does not see.** The program of `awk` inside a script is a string to it, and
    the options and the patterns of the tools a script calls are words: whether a script is
    portable, and whether it checks a value whole
    ([Patterns of a whole value](#patterns-of-a-whole-value)), is the reviewer's to judge.

## Comments and documentation

*   **Module docs.** Every script begins, after its first line, with a comment whose first sentence
    names its responsibility, followed by how it is called and what it does in detail.
*   **Functions.** Every function, of the shell or of a program of `awk`, has a comment that says
    what it does, but a test, whose name says what it shows.
*   **Comments** are `#`, and wrapped as CODING.md says, which `scripts/wrapping.sh` checks.

## Code structure

### Visibility

Visibility does not apply: a script has no interface beyond its arguments, its output and its exit
status, which its comment describes.

### Patterns of a whole value

A value is checked whole, as [CODING.md](CODING.md#patterns-of-a-whole-value) asks, by `case`,
whose pattern matches the whole word: `case $module in '' | *[!a-z0-9-]*) fail …;; esac`. Not by
`grep`, nor by `awk` on its input, which check line by line: `printf '%s\n' "$value"` piped to
`grep -qE '^[a-z]+$'` passes a value of the two lines `abc` and `../x`, whose first line matches,
and so does `grep -x`.

## Portability

Scripts run with any POSIX `sh` and `awk` - dash, bash, busybox, the BSDs and macOS: no bashisms,
no options of GNU tools alone. ShellCheck reports the bashisms of the shell itself. `sed -i` is not
used; a file is rewritten through a temporary one. Alternatives, and repetitions by `+` and `?`, in
a pattern of grep are written in an extended regular expression, `grep -E 'store|main'`: POSIX
does not define `\|`, `\+` and `\?` in a basic one, and where a grep does not know them, the
pattern finds nothing it is meant to - and a check of `! grep -q`, that something is not reported,
passes whatever is found.

## Paths

Paths are passed on whole, as [CODING.md](CODING.md#checks) says: by NUL to `xargs -0`, or read
from git with `core.quotePath=false` and split at line breaks alone, never split at white space. A
script that splits a variable into words on purpose sets `-f` beside `-eu`, so that no word is
taken as a pattern of file names.

## Error handling

*   **Errors end the script.** Every script begins with `set -eu`. A failure that is expected is
    told apart by `if`, `||` or the exit status, and named on standard error, beginning with what
    it is about - the program, or the file at fault (`release: …`, `versions.txt: …`).
*   **Where `set -e` does not hold.** A function called as the condition of `if`, `while`, `&&` or
    `||`, or after `!`, runs with `-e` turned off throughout: a command that fails in it does not
    end it. A function whose failures are to end it is called as a command of its own, or in a
    subshell that sets `-e` again.
*   **A check names its findings.** A script that checks names every finding with its file -
    `file:line: what` where it has a line - on standard error, and fails if there is one. The one
    exception is the layout: shfmt shows a script laid out otherwise as a diff, which names its
    file and its lines in its own form.

## Logging

Logging does not apply: a script prints what it did on standard output, and what it found and what
failed on standard error - a finding is why a check fails -, and nothing else.

## Testing

A test of shell code is a function named after what it shows, as a sentence:
`an_update_refuses_while_a_managed_file_is_edited`.
