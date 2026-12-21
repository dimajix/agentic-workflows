#!/bin/sh
# Finds lines of Rust code longer than 100 characters that rustfmt leaves to their author, against
# the rule of dev/agent-workflows/rust.md, "What the checks hold": what rustfmt leaves as written,
# the inside of a macro call it cannot parse and a statement around a string literal it cannot fit,
# is broken by hand within 100 characters, as rustfmt would break it.
#
#   code-width.sh [file...]
#
# It chooses its files as `rust-files.sh` describes, and takes them to be laid out by rustfmt
# already, as the pre-commit hook makes sure before.
#
# A line is looked at if it is longer than 100 characters and has a space to break at in its code:
# past its indent, outside a comment and a literal, and not before a comment that ends the line,
# which a break would move to a line of its own. A comment line is left to `scripts/wrapping.sh`,
# and a line of a single word cannot be broken. A line a string runs on is looked at only where
# breaking it at each such space brings every part within 100 characters at its indent. A string
# longer than that is left as it stands, and with it its line.
#
# Whose a line is, rustfmt is asked. In a copy of the file, the line is broken at every such space,
# and rustfmt lays out the copy. A line rustfmt puts back together is its own, such as the long
# name of a test, and stays. A line it leaves broken is the author's. rustfmt runs with the edition
# of the `Cargo.toml` at the top of the repository and with its `rustfmt.toml`, where it has them.
# Characters are counted, not bytes.
#
# Every line found is printed on standard error as `file:line: 112 characters`, and the script fails
# if there is one. A file rustfmt cannot read, or whose layout cannot be compared, is named as
# `file: not read by rustfmt` or `file: not compared`.
set -eu

max=100
here=$(cd "$(dirname "$0")" && pwd -P)

# shellcheck source-path=SCRIPTDIR source=rust-files.sh
. "$here/rust-files.sh"

# What rustfmt is called with, and the copies it reads and writes, which awk passes to the shell by
# these names alone, so that no path of a file reaches a command line.
top=$(git rev-parse --show-toplevel)
edition=$(sed -n 's/^edition *= *"\([0-9]*\)".*/\1/p' "$top/Cargo.toml" 2>/dev/null | head -n 1)
config=
if [ -f "$top/rustfmt.toml" ]; then config=$top/rustfmt.toml; fi
original=$(mktemp)
probe=$(mktemp)
formatted=$(mktemp)
trap 'rm -f "$original" "$probe" "$formatted"' EXIT
export edition config original probe formatted

# Each file is read as `rust-text.awk` beside this script describes, which calls `check`. What is
# particular to the width of code follows on the standard input as a second program file (`-f -`).
LC_ALL=C awk -v max="$max" -f "$here/rust-text.awk" -f - "$@" >&2 <<'EOF'
# Finds the comments, strings and character literals of the text, `literals` of them in order: each
# the characters from `from[i]` to before `to[i]`, and `comment[i]` set for a comment. Sets
# `quoted[n]` for a line that a string runs on.
function find_literals(    n, p, q, c, s) {
    literals = 0
    split("", quoted)
    start[count + 1] = size + 1
    n = 1
    p = 1
    while (p <= size) {
        while (start[n + 1] <= p) n++
        s = substr(lines[n], p - start[n] + 1)
        if (!match(s, /\/[\/*]|["'r]/)) {
            p = start[n + 1]
            continue
        }
        p += RSTART - 1
        q = literal(p)
        if (q == p) {
            p++
            continue
        }
        c = substr(text, p, 1)
        from[++literals] = p
        to[literals] = q
        comment[literals] = c == "/"
        for (; n <= count && start[n] < q; n++) if (c == "\"" || c == "r") quoted[n] = 1
        n--
        p = q
    }
}

# The spaces of line `n` to break it at, by their order among its spaces, such as `1 3 4`, or "" if
# it has none. They are the spaces in its code past its indent, outside a comment and a literal, and
# before its last character of code. Sets `widest` to the width of its widest part broken so, at its
# indent, which no break brings within the limit.
function breaks(n,    line, i, j, k, p, at, last, indent, from_) {
    line = lines[n]
    match(line, /^[ \t]*/)
    indent = RLENGTH
    last = 0
    i = 1
    for (j = indent + 1; j <= length(line); j++) {
        p = start[n] + j - 1
        while (i <= literals && to[i] <= p) i++
        if (i <= literals && from[i] <= p && comment[i]) continue
        if (substr(line, j, 1) != " ") last = j
    }
    at = ""
    k = 0
    i = 1
    from_ = indent + 1
    widest = 0
    for (j = 1; j < last; j++) {
        if (substr(line, j, 1) != " ") continue
        k++
        if (j <= indent) continue
        p = start[n] + j - 1
        while (i <= literals && to[i] <= p) i++
        if (i <= literals && from[i] <= p) continue
        at = at " " k
        if (j - from_ > widest) widest = j - from_
        from_ = j + 1
    }
    if (length(line) - from_ + 1 > widest) widest = length(line) - from_ + 1
    widest += indent
    return substr(at, 2)
}

# Writes the file as it stands to the copy `$original`, and to `$probe` with its line `n` broken
# where `cut[n]` names, each part at its indent.
function write_copies(    n, raw, indent, k, ordinals, chosen, part, out, original, probe) {
    original = ENVIRON["original"]
    probe = ENVIRON["probe"]
    printf "" > original
    printf "" > probe
    n = 0
    while ((getline raw < file) > 0) {
        n++
        print raw > original
        if (!(n in cut)) {
            print raw > probe
            continue
        }
        match(raw, /^[ \t]*/)
        indent = substr(raw, 1, RLENGTH)
        split("", chosen)
        split(cut[n], ordinals, " ")
        for (k in ordinals) chosen[ordinals[k]] = 1
        out = ""
        k = 0
        while (match(raw, / /)) {
            part = substr(raw, 1, RSTART - 1)
            raw = substr(raw, RSTART + 1)
            out = out part ((++k in chosen) ? "\n" indent : " ")
        }
        print out raw > probe
    }
    close(file)
    close(original)
    close(probe)
}

# Marks in `changed` the lines of the file that rustfmt does not lay out as they stand in it, and
# returns whether `diff` could compare them.
function compare(    command, row, range, ends, n) {
    split("", changed)
    command = "diff \"$original\" \"$formatted\""
    while ((command | getline row) > 0) {
        if (!match(row, /^[0-9]+(,[0-9]+)?[cd]/)) continue
        range = substr(row, 1, RLENGTH - 1)
        if (split(range, ends, ",") == 1) ends[2] = ends[1]
        for (n = ends[1]; n <= ends[2]; n++) changed[n] = 1
    }
    return close(command) <= 1
}

# Names the lines of the file read that are too wide and the author's, and notes that there is one.
function check(    n, at, any, rustfmt) {
    for (n = 1; n <= count; n++) if (length(lines[n]) > max) any = 1
    if (!any) return
    find_literals()
    split("", cut)
    any = 0
    for (n = 1; n <= count; n++) {
        if (length(lines[n]) <= max) continue
        at = breaks(n)
        # A line a string runs on is left as it is where a part of it stays too wide however it is
        # broken: a string longer than the line has room for.
        if ((n in quoted) && widest > max) continue
        if (at != "") { cut[n] = at; any = 1 }
    }
    if (!any) return
    write_copies()
    rustfmt = "rustfmt ${edition:+--edition \"$edition\"} ${config:+--config-path \"$config\"}"
    if (system(rustfmt " <\"$probe\" >\"$formatted\" 2>/dev/null") != 0) {
        printf "%s: not read by rustfmt\n", file
        found = 1
        return
    }
    if (!compare()) {
        printf "%s: not compared\n", file
        found = 1
        return
    }
    for (n = 1; n <= count; n++) {
        if ((n in cut) && (n in changed)) {
            printf "%s:%d: %d characters\n", file, n, length(lines[n])
            found = 1
        }
    }
}
EOF
