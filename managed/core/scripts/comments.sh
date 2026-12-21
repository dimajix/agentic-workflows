#!/bin/sh
# Which files of a repository have comments the rules cover, and how their comments are read. It is
# sourced by a script that reads them, never run. The script sets `here` to its own directory
# before, and sourcing sets `top` to the top of the repository.

top=$(cd "$(git rev-parse --show-toplevel)" && pwd -P)

# The extensions of the source files whose comments are read, by their comment markers: `//`,
# `///` and `//!`; also `/*`, `/**` and the `*` that begins every further line of a block; `#`; and
# the docstrings, by `"""`. The scripts are the same in every project, so the lists name every
# language whose markers they know, more than any one project has. A language a project needs is
# added here, for all of them.
slash='rs go'
block='c h cc cpp hpp cs java kt scala swift js jsx mjs ts tsx css php'
hash='py sh awk rb toml yml yaml properties neon'
quotes='py'

# The path of the file that the path `$1` becomes in a project, relative to the top of the
# repository. In agent-workflows, a source of a managed file in managed/<module>/ and a template of
# a skill in skills/<skill>/templates/ become files of a project; every other path stays as it is.
becomes() {
    case "$1" in
        managed/*/*) becomes "${1#managed/*/}" ;;
        skills/*/templates/*) becomes "${1#skills/*/templates/}" ;;
        *) printf '%s\n' "$1" ;;
    esac
}

# The path of the file `$1`, given from the current directory, relative to the top of the
# repository. It fails where the directory of the file is none.
from_top() {
    dir=$(cd "$(dirname "$1")" && pwd -P) || return
    set -- "${dir#"$top"}/$(basename "$1")"
    printf '%s\n' "${1#/}"
}

# Whether the path `$1`, relative to the top of the repository, is of a file of others, taken as
# its project publishes it and never rewrapped. It is so where .gitattributes marks the path, or
# the path it becomes, by `linguist-vendored`. As for GitHub's Linguist, every value but `false`
# marks it, and `-linguist-vendored` does not.
is_vendored() {
    marked "$1" || marked "$(becomes "$1")"
}

# Whether .gitattributes marks the path `$1` by `linguist-vendored`.
marked() {
    case "$(git -C "$top" check-attr linguist-vendored -- "$1")" in
        *": linguist-vendored: unspecified" | *": linguist-vendored: unset") return 1 ;;
        *": linguist-vendored: false") return 1 ;;
        *": linguist-vendored: "*) return 0 ;;
    esac
    return 1
}

# Whether the file `$2`, whose path relative to the top of the repository is `$1`, is a source file
# whose comments the rules cover: one with an extension of the lists above, the .gitattributes and
# the .gitignore at the top, or any other file whose first line begins with `#!`. A Markdown
# document is none.
has_comments() {
    set -- "$(becomes "$1")" "$2"
    case "$1" in
        .gitattributes | .gitignore) return 0 ;;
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

# Runs awk with `comments.awk` loaded and the lists above given to it, with the arguments that
# follow. It runs in the C locale, in which every awk counts bytes alike, and `comments.awk` makes
# them characters.
comments_awk() {
    LC_ALL=C awk -v slash="$slash" -v block="$block" -v hash="$hash" -v quotes="$quotes" \
        -f "${here:?}/comments.awk" "$@"
}
