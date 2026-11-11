#!/bin/sh
# Runs ShellCheck, the linter of this repository's code, on its shell scripts: the files whose first
# line is `#!/bin/sh` (AGENTS.md, "Checks").
#
#   scripts/shellcheck.sh [file...]
#
# Without files, it checks every shell script git tracks; with files, those of them that are shell
# scripts. A link is passed over, so that a script reached through the links into managed/ is
# checked once, at its source. What ShellCheck finds is printed on standard error, and the script
# fails if there is anything.
set -eu

found=0

# Runs ShellCheck on `$1` if it is a shell script, and notes what it finds.
check() {
    if [ -f "$1" ] && [ ! -L "$1" ] && [ "$(head -n 1 "$1")" = '#!/bin/sh' ]; then
        shellcheck "$1" >&2 || found=1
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
