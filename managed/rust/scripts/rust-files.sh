#!/bin/sh
# Which Rust files a script checks. It is sourced by the script at its top, with the arguments of
# the script as the positional parameters, and sets them to the files chosen. Without files, they
# are the Rust files of the repository, and the script goes on from its top. A path that git
# quotes, one that holds a line break, a double quote or a backslash, is passed over. With files,
# they are those of them that are Rust files, and any other is named on standard error. Where no
# file is chosen, the script ends there without a finding.

if [ $# -eq 0 ]; then
    cd "$(git rev-parse --show-toplevel)" || exit
    files=$(git -c core.quotePath=false ls-files -- '*.rs')
    set --
    while IFS= read -r file; do
        case "$file" in
            '' | '"'*) ;;
            *) set -- "$@" "$file" ;;
        esac
    done <<EOF
$files
EOF
else
    for file in "$@"; do
        shift
        case "$file" in
            *.rs) set -- "$@" "$file" ;;
            *) echo "${0##*/}: $file is no Rust file" >&2 ;;
        esac
    done
fi
[ $# -gt 0 ] || exit 0
