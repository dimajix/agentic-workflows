#!/bin/sh
# Finds a module whose declarations and imports do not stand in their order, against the rule of
# dev/agent-workflows/rust.md, "Imports": a module's `mod` declarations come first, then its
# re-exports (`pub use`), then its private imports in one block, which rustfmt sorts.
#
#   import-blocks.sh [file...]
#
# It chooses its files as `rust-files.sh` describes. A module is told by the indentation rustfmt
# gives its items: the imports of one level belong together until a line less indented ends the
# module, or the function, they stand in. A private import that follows another of its level with
# anything but attributes between them begins a group of its own, such as after a blank line, a
# comment or another item. A re-export or a module declared without a body (`mod name;`) that
# follows a private import of its level stands after the imports.
#
# Every line found is printed on standard error as `file:line: the imports are split`,
# `file:line: a re-export after the imports` or `file:line: a module declared after the imports`,
# and the script fails if there is one.
set -eu

here=$(cd "$(dirname "$0")" && pwd -P)

# shellcheck source-path=SCRIPTDIR source=rust-files.sh
. "$here/rust-files.sh"

# Per level of indentation, `imported` is whether a private import stands there, `apart` whether
# something else has followed it since; `level` is the level of the last line that is not blank.
# An import or an attribute that rustfmt breaks over several lines ends where `rest` matches.
LC_ALL=C awk '
# Names `message` as a finding at the line being read, and notes that there is one.
function report(message) {
    printf "%s:%d: %s\n", FILENAME, FNR, message
    found = 1
}

FNR == 1 { split("", imported); split("", apart); level = 0; rest = "" }

{ sub(/\r$/, ""); sub(/[ \t]*\/\/.*$/, "") }

rest != "" { if ($0 ~ rest) rest = ""; next }

/^[ \t]*$/ { apart[level] = 1; next }

{
    match($0, /^[ \t]*/)
    for (n = RLENGTH + 1; n <= level; n++) { imported[n] = 0; apart[n] = 0 }
    level = RLENGTH
}

/^[ \t]*#\[/ { if ($0 ~ /\($/) rest = "^[ \t]*\\)+]$"; next }

/^[ \t]*(pub(\([^)]*\))? )?use / {
    if ($0 ~ /^[ \t]*pub/) {
        if (imported[level]) report("a re-export after the imports")
    } else {
        if (imported[level] && apart[level]) report("the imports are split")
        imported[level] = 1
        apart[level] = 0
    }
    if ($0 !~ /;$/) rest = ";$"
    next
}

/^[ \t]*(pub(\([^)]*\))? )?mod [A-Za-z0-9_]+;$/ {
    if (imported[level]) report("a module declared after the imports")
}

{ apart[level] = 1 }

END { exit found }
' "$@" >&2
