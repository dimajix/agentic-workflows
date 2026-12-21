#!/bin/sh
# Checks the shell scripts of the repository - the files whose first line is `#!/bin/sh` - with
# their tools: ShellCheck stays silent on them, and shfmt lays them out as they are written
# (dev/agent-workflows/shell.md, "Checks").
#
#   scripts/check-shell.sh [file...]
#
# Without files, it checks every shell script git tracks; with files, those of them that are shell
# scripts. A link is passed over, so that a script reached through a link is checked once, at its
# source. What ShellCheck finds, as `file:line:column: level: what`, and how shfmt would lay a
# script out otherwise, as a diff, is printed on standard error, and the script fails if there is
# anything. ShellCheck follows what a script sources (`-x`), so that a script is checked with the
# functions and variables it takes from another. shfmt is told the language, since it would take it
# from a name such as `x.bash` before the first line, by which the scripts are chosen.
set -eu

found=0

# Checks `$1` if it is a shell script, and notes what is found.
check() {
    if [ -f "$1" ] && [ ! -L "$1" ] && [ "$(head -n 1 "$1")" = '#!/bin/sh' ]; then
        shellcheck -x -f gcc "$1" >&2 || found=1
        shfmt -ln posix -i 4 -ci -bn -d "$1" >&2 || found=1
    fi
}

if [ $# -eq 0 ]; then
    cd "$(git rev-parse --show-toplevel)"
    files=$(git -c core.quotePath=false ls-files)
    while IFS= read -r file; do
        check "$file"
    done <<EOF
$files
EOF
else
    for file in "$@"; do
        check "$file"
    done
fi
exit "$found"
