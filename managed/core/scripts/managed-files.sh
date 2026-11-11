#!/bin/sh
# Finds the files agent-workflows manages in this repository that differ from what it wrote. A
# managed file is the same in every project: it is changed in agent-workflows and brought into the
# project by `agent-workflows update`, never edited here.
#
#   managed-files.sh
#
# The managed files are those `.agent-workflows` at the top of the repository records, each on a
# line `file <hash> <path>`, its hash as `git hash-object` gives it; without `.agent-workflows`,
# there is nothing to check. Every file found is printed on stderr as `path: edited here` or
# `path: missing`, and the script fails if there is one.
set -eu

cd "$(git rev-parse --show-toplevel)"
[ -f .agent-workflows ] || exit 0

found=0
while read -r kind hash path; do
    [ "$kind" = file ] || continue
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
