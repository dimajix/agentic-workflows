#!/bin/sh
# Finds references to issues in comments, against the rule of dev/agent-workflows/CODING.md,
# "Comments and documentation": a comment says what holds, and how something came to be belongs to
# its issue. A reference is the word `issue` or `issues`, followed by a number with or without `#`,
# or a path into issues/ that begins with a number and a dash, as the module names its files. A
# link to the issues of another tracker has no dash there and is no reference.
#
# It reads the comments as `scripts/comments.awk` reads them for the wrapping of prose, so that a
# comment is the same thing to both checks. A comment after code on its line is not read, nor the
# reason of a silenced lint, such as `reason = "…"` in Rust.
#
#   issue-references.sh [file...]
#
# It checks the source files that `scripts/comments.sh` names, and passes over a file of others. A
# Markdown document, which may link an issue, is none of them. Without files, it checks the files
# changed against HEAD and the untracked ones, and passes over a path that git quotes, one holding
# a line break, a double quote or a backslash. With files, it checks those of them that have
# comments. Each file is checked whole: a reference taken out of a comment is a small fix of the
# commit that touches the file.
#
# The first reference of every line is printed on standard error as `file:line: ` followed by the
# reference, and the script fails if there is one.
set -eu

here=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source-path=SCRIPTDIR source-path=SCRIPTDIR/../../core/scripts source=comments.sh
. "$here/comments.sh"

if [ $# -eq 0 ]; then
    cd "$top"
    files=$({
        git -c core.quotePath=false diff --name-only --diff-filter=ACMR HEAD
        git -c core.quotePath=false ls-files --others --exclude-standard
    })
    set --
    while IFS= read -r file; do
        case "$file" in
            '' | '"'*) ;;
            *) set -- "$@" "$file" ;;
        esac
    done <<FILES
$files
FILES
fi

for file in "$@"; do
    shift
    relative=$(from_top "$file")
    if ! is_vendored "$relative" && has_comments "$relative" "$file"; then set -- "$@" "$file"; fi
done
[ $# -gt 0 ] || exit 0

comments_awk -f - "$@" >&2 <<'EOF'
FNR == 1 { begin_file() }
prose($0) {
    text = substr(line, mark + 1)
    if (match(text, /(^|[^A-Za-z])([Ii]ssues?[ \t]+#?[0-9]+|issues\/[0-9]+-)/)) {
        reference = substr(text, RSTART, RLENGTH)
        sub(/^[^A-Za-z]/, "", reference)
        printf "%s:%d: %s\n", FILENAME, FNR, reference
        found = 1
    }
}
END { exit found }
EOF
