#!/bin/sh
# Finds members that a change gives a reach of their own, against the rule of
# dev/agent-workflows/rust.md, "Visibility": a method or a field is `pub`, the interface of its
# type, or private, and its type decides how far it reaches.
#
#   member-visibility.sh [file...]
#
# Unlike the other checks, it checks only the lines changed against HEAD: the lines a change adds,
# and every line of a file git does not track yet. A member written before is left alone, since
# making it `pub` widens the interface of its crate and making it private may break its callers,
# which is a question of design for a change of its own. Without files, it checks every Rust file
# changed against HEAD. With files, it checks those of them that are changed Rust files, and passes
# over the others without naming them: a file unchanged has nothing to check, as a file that is not
# Rust has none. A path that git quotes, one that holds a line break, a double quote or a backslash,
# is passed over. Every path is printed from the top of the repository, since the lines changed are
# read from git, which names them so.
#
# A member is a line one level inside an `impl` or a `struct`, as rustfmt indents it, beginning with
# `pub(crate)`, `pub(super)`, `pub(self)` or `pub(in …)`. A tuple struct on one line is not seen.
# Every member found is printed on standard error as `file:line: pub(crate) on a member`, and the
# script fails if there is one.
set -eu

top=$(cd "$(git rev-parse --show-toplevel)" && pwd -P)
checked=$(mktemp)
trap 'rm -f "$checked" "$checked.wanted"' EXIT

# What is checked, relative to the top of the repository: `file:line` for a line a change adds,
# `file:*` for a file git does not track. A path with a space ends in a tab in the header of a
# diff, which is not part of it. The prefix is given, since a setting of git may change or drop it.
# Before the first commit, HEAD is the empty tree.
cd "$top"
base=$(git rev-parse --verify --quiet HEAD || git hash-object -t tree /dev/null)
{
    git -c core.quotePath=false diff --no-ext-diff --no-textconv -M -U0 --no-color \
        --dst-prefix=b/ "$base" -- '*.rs' | awk '
        /^\+\+\+ / {
            file = substr($0, 7); sub(/\t$/, "", file)
            if ($2 == "/dev/null" || file ~ /^"/) file = ""
            next
        }
        /^@@/ && file != "" {
            match($0, /\+[0-9]+(,[0-9]+)?/)
            n = split(substr($0, RSTART + 1, RLENGTH - 1), range, ",")
            count = n > 1 ? range[2] : 1
            for (i = 0; i < count; i++) print file ":" range[1] + i
        }'
    git -c core.quotePath=false ls-files --others --exclude-standard -- '*.rs' \
        | sed '/^"/d; s/$/:*/'
} >"$checked"
cd - >/dev/null

# With files, only what is checked of them, their paths made relative to the top.
if [ $# -gt 0 ]; then
    for file in "$@"; do
        dir=$(cd "$(dirname "$file")" && pwd -P)
        relative=${dir#"$top"}/$(basename "$file")
        echo "${relative#/}"
    done | awk -v checked="$checked" '
        { wanted[$0] = 1 }
        END {
            while ((getline entry < checked) > 0) {
                file = entry
                sub(/:[^:]*$/, "", file)
                if (file in wanted) print entry
            }
        }' >"$checked.wanted"
    mv "$checked.wanted" "$checked"
fi
[ -s "$checked" ] || exit 0
cd "$top"
files=$(sed 's/:[^:]*$//' "$checked" | sort -u)
set --
while IFS= read -r file; do
    if [ -n "$file" ]; then set -- "$@" "$file"; fi
done <<EOF
$files
EOF

# `open[indent]` is what the item at that indent opens: "member" for an `impl` or a `struct`, whose
# lines one level further in are members, "other" for any other item.
LC_ALL=C awk '
FILENAME == ARGV[1] { checked[$0] = 1; next }
FNR == 1 { split("", open) }
{
    line = $0
    sub(/\r$/, "", line)
    match(line, /^ */)
    indent = RLENGTH
    text = substr(line, indent + 1)
    item = text
    sub(/^pub(\([^)]*\))? /, "", item)
    if (text ~ /^\}/) { open[indent] = ""; next }
    if (item ~ /^(unsafe )?impl[ <]/ || item ~ /^(struct|union) /) { open[indent] = "member"; next }
    if (item ~ /^((const|async|unsafe|extern|default) )*(fn|mod|enum|trait|type|static|const) /) {
        open[indent] = "other"
    }
    if (open[indent - 4] != "member") next
    if (!((FILENAME ":" FNR) in checked) && !((FILENAME ":*") in checked)) next
    if (match(text, /^pub\((crate|super|self|in [^)]*)\) /)) {
        printf "%s:%d: %s on a member\n", FILENAME, FNR, substr(text, 1, RLENGTH - 1)
        found = 1
    }
}
END { exit found }
' "$checked" "$@" >&2
