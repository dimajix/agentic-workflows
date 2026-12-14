#!/bin/sh
# Finds lines of prose wrapped against the rules of dev/agent-workflows/CODING.md, "Comments and
# documentation": longer than 100 characters, or beginning with a dash that goes on with the
# sentence of the line before.
#
#   wrapping.sh [file...]
#
# It checks the files the rules cover - the Markdown documents in dev/, docs/, issues/, skills/ and
# .claude/agents/, AGENTS.md, CLAUDE.md and README.md, the comments of the source files whose
# comment markers it knows, by their extensions below, and those of every other file whose first
# line begins with `#!`, by the marker `#`, of .gitattributes and of .gitignore - but a file that
# .gitattributes marks by `linguist-vendored`, a file of others taken as its project publishes it.
# In agent-workflows, the sources of the managed files, in managed/<module>/, and the templates of a
# skill, in skills/<skill>/templates/, are checked as the files they become, and passed over where
# .gitattributes marks either path.
# Without files, it checks what is changed against HEAD: the lines added or changed, and untracked
# files whole; it reads their paths from git, which quotes a path holding a line break, a double
# quote or a backslash, and such a path is not checked. With files, it checks those of them the
# rules cover, whole, and passes over the others.
#
# In a Markdown document every line counts; in a source file only the lines that begin with a
# comment marker, and the lines of a docstring, since the formatter keeps the code; a comment after
# code is not checked. A docstring begins a line with `"""` followed by its text - its summary, as
# ruff checks (`D212`) -, right after the header of a definition, a comment after it allowed, or at
# the top of its module; a line with `"""` ends it. Characters are counted, not bytes. A line is not
# too long where it may not be wrapped: a heading, a table row, a line in a code block, a field line
# such as `**Summary:**`, and a line that has no space to break at within its first 100 characters
# outside a link - a link is not broken, not even in its text. A line that begins with a dash -
# `- `, or `-,` and `--all` as much, but for a line of dashes alone - goes on with the sentence of
# the line before where that line belongs to the same comment, its prose begins where the dash
# stands or further left - after the list marker, if it is a list item -, is no heading or table
# row, and does not end in `.`, `:`, `?`, `!` or `**`; otherwise the dash begins a list item. Every
# line found is printed on standard error as `file:line: 112 characters` or
# `file:line: begins with a dash`, and the script fails if there is one.
set -eu

max=100

# The extensions of the source files whose comments are checked, by their comment markers: `//`,
# `///` and `//!`; also `/*`, `/**` and the `*` that begins every further line of a block; `#`; and
# the docstrings, by `"""`. The script is the same in every project, so its lists name every
# language it knows the markers of, more than any one project has; a language a project needs is
# added here, for all of them.
slash='rs go'
block='c h cc cpp hpp cs java kt scala swift js jsx mjs ts tsx css php'
hash='py sh rb toml yml yaml properties neon'
quotes='py'

top=$(cd "$(git rev-parse --show-toplevel)" && pwd -P)
checked=$(mktemp)
trap 'rm -f "$checked"' EXIT

# Whether the path `$1`, relative to the top of the repository, is of a file of others, as
# .gitattributes marks it by `linguist-vendored`: taken as its project publishes it, and never
# rewrapped. As for GitHub's Linguist, every value but `false` marks it, and `-linguist-vendored`
# does not.
is_vendored() {
    case "$(git -C "$top" check-attr linguist-vendored -- "$1")" in
        *": linguist-vendored: unspecified" | *": linguist-vendored: unset") return 1 ;;
        *": linguist-vendored: false") return 1 ;;
        *": linguist-vendored: "*) return 0 ;;
    esac
    return 1
}

# Whether the rules cover the file `$2`, whose path - or that of the file it becomes - is `$1`,
# relative to the top of the repository.
is_covered() {
    if is_vendored "$1"; then return 1; fi
    case "$1" in
        managed/*/*)
            is_covered "${1#managed/*/}" "$2"
            return
            ;;
        skills/*/templates/*)
            is_covered "${1#skills/*/templates/}" "$2"
            return
            ;;
        dev/*.md | docs/*.md | issues/*.md | skills/*.md | .claude/agents/*.md) return 0 ;;
        AGENTS.md | CLAUDE.md | README.md | .gitattributes | .gitignore) return 0 ;;
        *.md) return 1 ;;
    esac
    case "${1##*/}" in
        *.*)
            case " $slash $block $hash $quotes " in
                *" ${1##*.} "*) return 0 ;;
            esac
            ;;
    esac
    [ -f "$2" ] && head -n 1 "$2" | grep -q '^#!'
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
    # A path with a space ends in a tab in the header of a diff, which is not part of it; the
    # prefix is given, since a setting of git may change or drop it.
    git -c core.quotePath=false diff -U0 --no-color --dst-prefix=b/ HEAD | awk '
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
        dir=$(cd "$(dirname "$file")" && pwd -P)
        relative=${dir#"$top"}/$(basename "$file")
        if is_covered "${relative#/}" "$file"; then echo "$file:*"; fi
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

# In the C locale every awk counts bytes; each UTF-8 sequence is replaced by one character before
# anything is counted, so that lengths and positions are characters.
LC_ALL=C awk -v max="$max" -v slash="$slash" -v block="$block" -v hash="$hash" -v quotes="$quotes" '
BEGIN {
    # The comment markers a line of a source file begins with, by the style of its language.
    marker["slash"] = "^[ \t]*//[/!]?"
    marker["block"] = "^[ \t]*(//|/[*][*]?|[*])"
    marker["hash"] = "^[ \t]*#+"
    n = split(slash, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "slash"
    n = split(block, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "block"
    n = split(hash, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "hash"
    n = split(quotes, list, " "); for (i = 1; i <= n; i++) quoted[list[i]] = 1
}

# The extension of `file`.
function extension(file) {
    sub(/.*\./, "", file)
    return file
}

# The style of the comments of `file`, or "" for a Markdown document. Every other file of no
# extension known, a script chosen by its first line `#!` or a file of git, has the comments of `#`.
function style(file) {
    if (file ~ /\.md$/) return ""
    if (extension(file) in style_of) return style_of[extension(file)]
    return "hash"
}

# Where the prose of `line` begins: sets `mark`, the length of the comment marker before it, and
# `comment`, which tells the comments of a file apart. In a Markdown document every line is prose.
# The marker of a block is `*` on every line, so that its lines are one comment; that of a
# docstring is its opening quotes on its first line, and their indentation on every further line,
# so that its prose begins in the same column on all of them. Returns 0 for a line without prose:
# code, and a line that only closes a docstring. Follows `code`, the last line of code before, by
# which a docstring is told apart from another string.
function prose(line) {
    mark = 0
    comment = ""
    if (in_doc) {
        mark = doc_indent
        comment = "\"\"\""
        if (line ~ /"""/) { in_doc = 0; code = "\"\"\"" }
        return line !~ /^[ \t]*"""[ \t]*$/
    }
    if (docstrings && code ~ /(^|:)[ \t]*(#.*)?$/ && match(line, /^[ \t]*[rR]?"""[^ \t),.;#\]}]/)) {
        mark = RLENGTH - 1
        match(line, /^[ \t]*/)
        doc_indent = RLENGTH
        in_doc = substr(line, mark + 1) !~ /"""/
        if (!in_doc) code = "\"\"\""
        comment = "\"\"\""
        return 1
    }
    if (comments == "") return 1
    if (!match(line, marker[comments])) {
        if (line ~ /[^ \t]/) code = line
        return 0
    }
    mark = RLENGTH
    comment = substr(line, 1, mark)
    gsub(/[ \t]/, "", comment)
    sub(/^\/\*\*?$/, "*", comment)
    return 1
}

# Whether `text`, the prose of a line after its indentation and list marker, ends in the middle of
# a sentence: it is no heading or table row, and does not end a sentence, introduce a list or end a
# title in bold.
function goes_on(text) {
    return text !~ /^($|#|\|)/ && text !~ /([.:?!]|\*\*)[ \t]*$/
}

FILENAME == ARGV[1] { checked[$0] = 1; next }
FNR == 1 {
    fence = 0; prior = ""; prior_comment = ""; comments = style(FILENAME)
    language = extension(FILENAME)
    docstrings = language in quoted
    in_doc = 0
    code = ""
}
{
    line = $0
    sub(/\r$/, "", line)
    gsub(/[\300-\367][\200-\277]*/, "x", line)

    # Where a comment ends, so does a code block left open in it.
    if (!prose(line)) { fence = 0; prior = prior_comment = ""; next }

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
' "$checked" "$@" >&2
