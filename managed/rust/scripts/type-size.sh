#!/bin/sh
# Lists the types with more than about 25 methods, for the review of the principle "A large type
# orchestrates its parts" (dev/agent-workflows/WORKFLOW.md). The number is a pointer, not a limit,
# so the script refuses nothing.
#
#   type-size.sh [--all]
#
# It counts the methods of the inherent `impl` blocks of a type over every Rust file of the
# repository, those git does not track yet too, by the name of the type. Code of tests is left out:
# an item guarded by a `cfg` that names `test`, a file under a directory `tests/` or `benches/`, and
# a file or directory `testing`. A path that git quotes, one that holds a line break, a double quote
# or a backslash, is passed over. Without arguments, it lists the types an `impl` of which lies in a
# Rust file changed against HEAD or not tracked yet. With `--all`, it lists every type over the
# number. Any other argument is named on standard error, and the script fails.
#
# Every type is printed on standard output as its number of methods and its name, the largest
# first.
set -eu

threshold=25
cd "$(git rev-parse --show-toplevel)"
all=no
changed=
case "${1:-}" in
    '') ;;
    --all) all=yes ;;
    *)
        echo "type-size.sh: $1 is no argument of it" >&2
        exit 1
        ;;
esac
if [ "$all" = no ]; then
    # Before the first commit, HEAD is the empty tree.
    base=$(git rev-parse --verify --quiet HEAD || git hash-object -t tree /dev/null)
    changed=$(
        git -c core.quotePath=false diff "$base" --name-only -- '*.rs'
        git -c core.quotePath=false ls-files --others --exclude-standard -- '*.rs'
    )
fi
export changed

# The files are read by awk itself, from the list on its standard input, so that every count
# comes from one run, however many files there are. The files changed reach awk by the environment,
# which takes a path as it is.
git -c core.quotePath=false ls-files --cached --others --exclude-standard -- '*.rs' \
    | grep -E -v -e '^"' -e '(^|/)(tests|benches)/' -e '(^|/)testing(/|\.rs$)' \
    | LC_ALL=C awk -v threshold="$threshold" -v all="$all" '
# The name of the type an `impl` header implements inherently, or "" for one of a trait. The
# generics after `impl` are stepped over by counting their brackets, since they may nest.
function inherent(line,    depth, i, c, name) {
    sub(/^impl/, "", line)
    if (substr(line, 1, 1) == "<") {
        depth = 0
        for (i = 1; i <= length(line); i++) {
            c = substr(line, i, 1)
            if (c == "<") depth++
            else if (c == ">" && substr(line, i - 1, 1) != "-" && --depth == 0) break
        }
        line = substr(line, i + 1)
    }
    if (line ~ / for /) return ""
    sub(/^ +/, "", line)
    if (!match(line, /^[A-Za-z_][A-Za-z0-9_:]*/)) return ""
    name = substr(line, 1, RLENGTH)
    sub(/.*::/, "", name)
    return name
}

BEGIN {
    n = split(ENVIRON["changed"], list, "\n")
    for (i = 1; i <= n; i++) touched[list[i]] = 1
    # A method: a function one level inside the `impl`.
    method = "^    (pub(\\([^)]*\\))? )?((const|async|unsafe|extern( \"[^\"]*\")?) )*fn "
}
{
    file = $0
    owner = ""
    header = ""
    guarded = 0
    while ((getline line < file) > 0) {
        sub(/\r$/, "", line)
        if (line ~ /^#\[cfg\((.*[(, ])?test[,)]/) { guarded = 1; continue }
        if (line ~ /^#/ || line ~ /^\/\//) continue
        # A guarded item begins at the first line after its guard that begins with a letter, past
        # the lines of attributes rustfmt breaks. Nothing in it is counted, since only the header of
        # an `impl` gives the methods below it an owner.
        if (guarded && line ~ /^[A-Za-z_]/) {
            guarded = 0
            owner = ""
            continue
        }
        # The header of an `impl` runs from its first line to its `{` or its `where`, since rustfmt
        # may break it before ` for Type`.
        if (line ~ /^impl[ <]/) header = line
        else if (header != "" && line !~ /^where/) header = header " " line
        if (header != "") {
            if (line ~ /[{}]$/ || line ~ /^where/) {
                owner = inherent(header)
                if (owner != "" && file in touched) shown[owner] = 1
                header = ""
            }
            continue
        }
        if (line ~ /^[^ ]/ && line !~ /^(where|\{)/) owner = ""
        if (owner != "" && line ~ method) count[owner]++
    }
    close(file)
}
END {
    for (t in count)
        if (count[t] > threshold && (all == "yes" || t in shown)) printf "%4d  %s\n", count[t], t
}
' | sort -rn
