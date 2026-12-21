# Shell

The rules of [CODING.md](CODING.md) in their form in POSIX shell, the same in every project with
shell scripts, each with what checks it. It is read with CODING.md and follows its sections; what it
does not name holds as CODING.md says. The project names in its `AGENTS.md` what this document
leaves to it: a silencing of ShellCheck for a whole file.

A shell script is a file whose first line is `#!/bin/sh`, written for any POSIX `sh` and `awk`. It
is checked by ShellCheck 0.11 or later, since the codes of its findings change between its versions
and a silencing names one. It is laid out by shfmt 3.7 or later. A script of another shell, such as
Bash, is not a shell script here: its rules are the project's, named in its `AGENTS.md`.

## Checks

| Check | Command | In the pre-commit hook |
|---|---|---|
| The layout of the code and the linter | `scripts/check-shell.sh` | yes, on the shell scripts the commit adds or changes |

The project names it in the table of checks of its `AGENTS.md`, beside the tests of its scripts, if
it has any. The part of the hook `.githooks/pre-commit.d/40-shell` runs it.

### The configuration

ShellCheck runs with its defaults. A project may turn on optional checks of its own in a
`.shellcheckrc` at its top, which ShellCheck finds from the directory of a script upwards. It never
disables a check there.

shfmt runs with the options `-ln posix -i 4 -ci -bn`, which `scripts/check-shell.sh` gives it. The
layout is the same in every project, and a project does not set it: shfmt reads an `.editorconfig`
of the project only without these options. shfmt with these options and `-w` lays a script out.

### What the checks hold

*   **Silenced on the command, with the reason,** by `# shellcheck disable=<code> # <reason>` before
    it. A silencing for a whole file stands before its first command, and only where the project's
    `AGENTS.md` names it with its reason.
*   **Code is laid out by shfmt:** indented by four spaces, the patterns of a `case` one level in,
    and a line broken before `&&`, `||` or `|`. shfmt keeps no width of lines, so the author breaks
    a command that does not fit by `\`. shfmt keeps the break, indents the line that goes on by one
    level, and puts the `then` or `do` of a condition so broken at the end of its last line.
*   **What ShellCheck does not see** is the reviewer's to judge: whether a script is portable, and
    whether it checks a value whole ([Patterns of a whole value](#patterns-of-a-whole-value)). To
    ShellCheck, the program of `awk` inside a script is a string, and the options and the patterns
    of the tools a script calls are words.

## Comments and documentation

*   **Module docs** are the comment every script begins with after its first line. After the
    sentence that names its responsibility, it says how the script is called and what it does in
    detail.
*   **Functions.** Every function of the shell or of a program of `awk` has a comment that says what
    it does. A test needs none, since its name says what it shows.
*   **Comments** are `#`, and `scripts/wrapping.sh` checks their wrapping.

## Code structure

### Visibility

Visibility does not apply: a script has no interface beyond its arguments, its output and its exit
status, which its comment describes. A script sourced by another is the exception. Its interface is
what it defines or sets, such as functions, variables or the positional parameters, which its head
describes. It is never run, so it sets no options. The script that sources it names it by
`# shellcheck source=…`, which `scripts/check-shell.sh` follows.

### Patterns of a whole value

A value is checked whole by `case`, whose pattern matches the whole word:
`case $module in '' | *[!a-z0-9-]*) fail …;; esac`. It is never checked by `grep`, `grep -x` or
`awk` on its input, which check line by line, so that a value of several lines passes when one of
its lines matches.

## Portability

Scripts run with any POSIX `sh` and `awk`: dash, bash, busybox, the BSDs and macOS. They use no
bashisms and no options of GNU tools alone. ShellCheck reports the bashisms of the shell itself.
`sed -i` is not used: a file is rewritten through a temporary one. Alternatives, and repetitions by
`+` and `?`, in a pattern of grep are written in an extended regular expression (`grep -E`). POSIX
does not define `\|`, `\+` and `\?` in a basic one. Where a grep does not know them, the pattern
finds nothing it is meant to, and a check by `! grep -q` that something is not reported passes
whatever is found.

## Paths

Paths are passed on whole, as [CODING.md](CODING.md#checks) says: by NUL to `xargs -0`, or read from
git with `core.quotePath=false` and split at line breaks alone, never split at white space. A script
that splits a variable into words on purpose sets `-f` beside `-eu`, so that no word is taken as a
pattern of file names.

## Error handling

*   **Errors end the script.** Every script that is run begins with `set -eu`. A failure that is
    expected is told apart by `if`, `||` or the exit status. It is named on standard error,
    beginning with what it is about, the program or the file at fault (`release: …`,
    `versions.txt: …`).
*   **Where `set -e` does not hold.** A function called as the condition of `if`, `while`, `&&` or
    `||`, or after `!`, runs with `-e` turned off throughout, so a command that fails in it does not
    end it. A function whose failures are to end it is called as a command of its own, or in a
    subshell that sets `-e` again.
*   **A check names its findings.** A script that checks names every finding on standard error with
    its file, as `file:line: what` where it has a line, and fails if there is one. The one exception
    is the layout, which shfmt shows as a diff that names the file and its lines in its own form.

## Logging

Logging does not apply. A script prints what it did on standard output, and what it found and what
failed on standard error, since a finding is why a check fails. It prints nothing else.

## Testing

A test of shell code is a function named after what it shows, as a sentence:
`an_update_refuses_while_a_managed_file_is_edited`.
