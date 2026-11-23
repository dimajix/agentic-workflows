#!/bin/sh
# Finds the files agent-workflows manages in this repository that differ from what it wrote. A
# managed file is the same in every project: it is changed in agent-workflows and brought into the
# project by `agent-workflows update`, never edited here.
#
#   managed-files.sh [path...]
#
# The managed files are those `.agent-workflows` at the top of the repository records, each on a
# line `file <hash> <path>`, its hash as `git hash-object` gives it; without `.agent-workflows`,
# there is nothing to check. Without paths, it checks every managed file; given paths, it checks
# those of them that are managed, as `agent-workflows update` does to pass over a file it deletes
# anyway. A path given is compared with the paths `.agent-workflows` records, relative to the top,
# not resolved as a path of the current directory, as `wrapping.sh` resolves one: the update gives
# the paths as it read them from there. Every file found is printed on stderr as `path: edited here`
# or `path: missing`, and the script fails if there is one.
set -eu

cd "$(git rev-parse --show-toplevel)"
[ -f .agent-workflows ] || exit 0

# Whether the path `$1` is to be checked: among the paths that follow it, or no path follows.
wanted() {
    candidate=$1
    shift
    [ "$#" -gt 0 ] || return 0
    for given; do
        [ "$given" != "$candidate" ] || return 0
    done
    return 1
}

found=0
while read -r kind hash path; do
    [ "$kind" = file ] || continue
    wanted "$path" "$@" || continue
    if [ ! -f "$path" ]; then
        echo "$path: missing" >&2
        found=1
    elif [ "$(git hash-object "$path")" != "$hash" ]; then
        echo "$path: edited here" >&2
        found=1
    fi
done <.agent-workflows
if [ "$found" = 1 ]; then
    echo "A managed file is changed in agent-workflows, and brought here by its update." >&2
fi
exit "$found"
