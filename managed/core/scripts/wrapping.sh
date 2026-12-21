#!/bin/sh
# Finds lines of prose wrapped against the rules of dev/agent-workflows/CODING.md, "Comments and
# documentation": longer than 100 characters, or beginning with a dash that goes on with the
# sentence of the line before.
#
#   wrapping.sh [file...]
#
# It checks the files the rules cover: the Markdown documents in dev/, docs/, issues/, skills/ and
# .claude/agents/, AGENTS.md, CLAUDE.md and README.md, and the comments of the source files that
# `comments.sh` names. It passes over a file of others, which .gitattributes marks by
# `linguist-vendored`. In agent-workflows, the sources of the managed files in managed/<module>/
# and the templates of a skill in skills/<skill>/templates/ are checked as the files they become.
#
# Without files, it checks what is changed against HEAD: the lines added or changed, and untracked
# files whole. It reads their paths from git, which quotes a path holding a line break, a double
# quote or a backslash, and passes over such a path. With files, it checks those of them the rules
# cover, whole, and passes over the others.
#
# In a Markdown document every line counts, in a source file the lines of its comments and
# docstrings, as `comments.awk` reads them. Characters are counted, not bytes. A line is not too
# long where it may not be wrapped: a heading, a table row, a line in a code block, a field line
# such as `**Summary:**`, and a line that has no space to break at within its first 100 characters
# outside a link. A link is not broken, not even in its text.
#
# A line that begins with a dash goes on with the sentence of the line before, where four things
# hold: that line belongs to the same comment, its prose begins where the dash stands or further
# left (after the list marker, if it is a list item), it is no heading or table row, and it does not
# end in `.`, `:`, `?`, `!` or `**`. Otherwise the dash begins a list item. A dash is `- `, and also
# `-,` and `--all`, but not a line of dashes alone.
#
# Every line found is printed on standard error as `file:line: 112 characters` or
# `file:line: begins with a dash`, and the script fails if there is one.
set -eu

max=100
here=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source-path=SCRIPTDIR source=comments.sh
. "$here/comments.sh"
checked=$(mktemp)
trap 'rm -f "$checked"' EXIT

# Whether the rules cover the file `$2`, whose path relative to the top of the repository is `$1`:
# a Markdown document of the places the rules name, or a source file with comments, but never a
# file of others.
is_covered() {
    if is_vendored "$1"; then return 1; fi
    case "$(becomes "$1")" in
        dev/*.md | docs/*.md | issues/*.md | skills/*.md | .claude/agents/*.md) return 0 ;;
        AGENTS.md | CLAUDE.md | README.md) return 0 ;;
    esac
    has_comments "$1" "$2"
}

# The entries `file:…` read whose file the rules cover, decided once for the entries of a file,
# which come together.
covered_only() {
    last=
    while IFS= read -r entry; do
        if [ "${entry%:*}" != "$last" ]; then
            last=${entry%:*}
            covered=no
            if is_covered "$last" "$last"; then covered=yes; fi
        fi
        if [ "$covered" = yes ]; then echo "$entry"; fi
    done
}

# What is checked: `file:line` for one line, `file:*` for a whole file.
if [ $# -eq 0 ]; then
    cd "$top"
    # A path with a space ends in a tab in the header of a diff, which is not part of it. The prefix
    # is given, since a setting of git may change or drop it, and no program of the user's for diffs
    # takes the place of git's own.
    git -c core.quotePath=false diff -U0 --no-color --no-ext-diff --no-textconv --dst-prefix=b/ \
        HEAD | awk '
        /^\+\+\+ / {
            file = substr($0, 7); sub(/\t$/, "", file)
            if ($2 == "/dev/null") file = ""
            next
        }
        /^@@/ && file != "" {
            match($0, /\+[0-9]+(,[0-9]+)?/)
            n = split(substr($0, RSTART + 1, RLENGTH - 1), range, ",")
            count = n > 1 ? range[2] : 1
            for (i = 0; i < count; i++) print file ":" range[1] + i
        }' | covered_only >"$checked"
    git -c core.quotePath=false ls-files --others --exclude-standard | sed 's/$/:*/' \
        | covered_only >>"$checked"
else
    for file in "$@"; do
        relative=$(from_top "$file")
        if is_covered "$relative" "$file"; then echo "$file:*"; fi
    done >"$checked"
fi
[ -s "$checked" ] || exit 0
files=$(sed 's/:[^:]*$//' "$checked" | sort -u)
set --
while IFS= read -r file; do
    if [ -n "$file" ]; then set -- "$@" "$file"; fi
done <<EOF
$files
EOF

# What is particular to wrapping follows on the standard input as a program file (`-f -`), after
# `comments.awk`.
comments_awk -v max="$max" -f - "$checked" "$@" >&2 <<'EOF'
# Whether `text`, the prose of a line after its indentation and list marker, ends in the middle of
# a sentence: it is no heading or table row, and does not end a sentence, introduce a list or end a
# title in bold.
function goes_on(text) {
    return text !~ /^($|#|\|)/ && text !~ /([.:?!]|\*\*)[ \t]*$/
}

FILENAME == ARGV[1] { checked[$0] = 1; next }
FNR == 1 { begin_file(); fence = 0; prior = ""; prior_comment = "" }
{
    # Where a comment ends, so does a code block left open in it.
    if (!prose($0)) { fence = 0; prior = prior_comment = ""; next }

    # What a line begins with that is no place to break: its indentation, a comment marker, a list
    # marker. Where its list marker and its prose begin is counted from the comment marker.
    text = substr(line, mark + 1)
    sub(/^[ \t]+/, "", text)
    lead = length(line) - length(text)
    indent = lead - mark
    dash = text ~ /^-/ && text !~ /^-+$/
    if (match(text, /^([*+-]|[0-9]+\.)[ \t]+/)) {
        lead += RLENGTH
        text = substr(text, RLENGTH + 1)
    }

    # Code blocks and the line before are followed through the whole file, also where only some
    # lines are checked.
    if (text ~ /^(```|~~~)/) { fence = !fence; prior = prior_comment = ""; next }
    before = prior
    before_comment = prior_comment
    before_column = prior_column
    prior = fence ? "" : text
    prior_comment = comment
    prior_column = lead - mark
    if (!((FILENAME ":*") in checked) && !((FILENAME ":" FNR) in checked)) next
    if (fence) next

    # A dash where the prose of the line before begins, or further in - as the hanging indent of an
    # entry under `Args:` -, goes on with its sentence: to a renderer of Markdown, it begins a list.
    # A dash left of it is the next item of the list the line before is in.
    if (dash && comment == before_comment && indent >= before_column && goes_on(before)) {
        printf "%s:%d: begins with a dash\n", FILENAME, FNR
        found = 1
    }

    if (text ~ /^#/ || text ~ /^\|/ || text ~ /^\*\*[A-Za-z]+:\*\*/) next
    if (length(line) <= max) next

    # A link is not broken: the spaces in it are no place to break.
    rest = line
    line = ""
    while (match(rest, /\[[^]]*\]\([^)]*\)/)) {
        link = substr(rest, RSTART, RLENGTH)
        gsub(/ /, "_", link)
        line = line substr(rest, 1, RSTART - 1) link
        rest = substr(rest, RSTART + RLENGTH)
    }
    line = line rest

    # A line is too long only if it could be broken: at a space after its lead that leaves at most
    # max characters before it.
    for (i = lead + 1; i <= max + 1; i++) {
        if (substr(line, i, 1) == " ") {
            printf "%s:%d: %d characters\n", FILENAME, FNR, length(line)
            found = 1
            next
        }
    }
}
END { exit found }
EOF
