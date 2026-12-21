#!/bin/sh
# Finds tuple bindings that do not fit on one line, against the rule of
# dev/agent-workflows/rust.md, "Small return values": a `let` that binds several values by a tuple
# made on the spot, such as `let (a, b) = (x, y);`, stays on one line of at most 100 characters,
# the indentation counted.
#
#   tuple-bindings.sh [file...]
#
# It chooses its files as `rust-files.sh` describes.
#
# A binding is a `let` at the beginning of its line whose pattern is a tuple. After a type, if one
# is given, follow a tuple of two parts or more and a `;`, on as many lines as it takes. Comments
# and string literals, raw ones too, are stepped over. A `let … else` matches a pattern instead, and
# is left alone. Whether the values belong together is no script's to judge: only the length is
# checked. Characters are counted, not bytes.
#
# Every binding found is printed on standard error as `file:line: 112 characters` or
# `file:line: across 3 lines`, and the script fails if there is one.
set -eu

max=100
here=$(cd "$(dirname "$0")" && pwd -P)

# shellcheck source-path=SCRIPTDIR source=rust-files.sh
. "$here/rust-files.sh"

# Each file is read as `rust-text.awk` beside this script describes, which calls `check`. What is
# particular to tuple bindings follows on the standard input as a second program file (`-f -`): once
# awk is given one with `-f`, it takes no program as an argument.
LC_ALL=C awk -v max="$max" -f "$here/rust-text.awk" -f - "$@" >&2 <<'EOF'
# The position of the first character from `p` on that is neither white space nor in a comment.
function skip(p,    q) {
    while (p <= size) {
        if (substr(text, p, 1) ~ /[ \t\n]/) { p++; continue }
        if (substr(text, p, 2) !~ /^\/[\/*]/) break
        p = literal(p)
    }
    return p
}

# The position of the bracket that closes the one at `p`, or 0 if the text ends before it.
# `parts` is set to whether a comma between them, outside a nested bracket, is followed by another
# part. The comma of a tuple of one is followed by the closing bracket.
function closing(p,    depth, c, q) {
    depth = 0
    parts = 0
    while (p <= size) {
        q = literal(p)
        if (q != p) { p = q; continue }
        c = substr(text, p, 1)
        if (c ~ /[([{]/) depth++
        else if (c ~ /[])}]/) { if (--depth == 0) return p }
        else if (c == "," && depth == 1 && substr(text, skip(p + 1), 1) !~ /[])}]/) parts = 1
        p++
    }
    return 0
}

# Whether the `=` at `p` assigns: it is no part of `==`, `=>`, `!=`, `<=` or `>=`.
function alone(p) {
    return substr(text, p + 1, 1) !~ /[=>]/ && substr(text, p - 1, 1) !~ /[!<>=]/
}

# The position of the `=` that ends the type of a binding, from `p` on, or 0.
function assignment(p,    depth, c, q) {
    depth = 0
    while (p <= size) {
        q = literal(p)
        if (q != p) { p = q; continue }
        c = substr(text, p, 1)
        if (c ~ /[([{]/) depth++
        else if (c ~ /[])}]/) depth--
        else if (c == ";" && depth == 0) return 0
        else if (c == "=" && depth == 0 && alone(p)) return p
        p++
    }
    return 0
}

# How many lines the tuple binding beginning at line `n` takes, or 0 if no tuple binding begins
# there.
function binding(n,    p, q, r, taken) {
    p = start[n] + index(lines[n], "let (") + 3
    q = closing(p)
    if (!q) return 0
    r = skip(q + 1)
    if (substr(text, r, 1) == ":") r = assignment(r + 1)
    else if (substr(text, r, 1) != "=" || !alone(r)) r = 0
    if (!r) return 0
    p = skip(r + 1)
    if (substr(text, p, 1) != "(") return 0
    q = closing(p)
    if (!q || !parts) return 0
    r = skip(q + 1)
    if (substr(text, r, 1) != ";") return 0
    for (taken = 1; n + taken <= count && start[n + taken] <= r; taken++);
    return taken
}

# Names the tuple bindings of the file read that take more than one line, or more than `max`
# characters on one, and notes that there is one.
function check(    n, taken) {
    for (n = 1; n <= count; n++) {
        if (lines[n] !~ /^[ \t]*let \(/) continue
        taken = binding(n)
        if (taken > 1) {
            printf "%s:%d: across %d lines\n", file, n, taken
            found = 1
        } else if (taken == 1 && length(lines[n]) > max) {
            printf "%s:%d: %d characters\n", file, n, length(lines[n])
            found = 1
        }
    }
}
EOF
