#!/bin/sh
# Checks every managed document against its limit: the documents of the rulebook in
# managed/<module>/dev/agent-workflows/, and the other Markdown documents of managed/, such as the
# reviewer and CLAUDE.md. Their sizes are those `scripts/rules-size.sh` shows. A limit is the size
# of its document with a small margin, and it is only ever lowered, so that a change that grows a
# document makes up for it there. A document without a limit fails too, so that a new one gets its
# limit in the change that adds it.
#
#   scripts/document-limits.sh
#
# Every document over its limit, or without one, is printed on standard error, and the script fails
# if there is one.
set -eu

cd "$(git rev-parse --show-toplevel)"

# The limits, a document a line: its limit in tokens, then its path.
limits='
1250 managed/core/.claude/agents/reviewer.md
100 managed/core/CLAUDE.md
3550 managed/core/dev/agent-workflows/CODING.md
4600 managed/core/dev/agent-workflows/WORKFLOW.md
3150 managed/go/dev/agent-workflows/go.md
1600 managed/issues/issues/README.md
4000 managed/php/dev/agent-workflows/php.md
2500 managed/python/dev/agent-workflows/python.md
3500 managed/rust/dev/agent-workflows/rust.md
1550 managed/shell/dev/agent-workflows/shell.md
1850 managed/twig/dev/agent-workflows/twig.md
3850 managed/typescript/dev/agent-workflows/typescript.md
'

found=0
sizes=$(git ls-files -z 'managed/*.md' | xargs -0 scripts/rules-size.sh | sed '$d')
while read -r tokens file; do
    limit=$(printf '%s\n' "$limits" | awk -v file="$file" '$2 == file { print $1 }')
    if [ -z "$limit" ]; then
        echo "$file: no limit, $tokens tokens" >&2
        found=1
    elif [ "$tokens" -gt "$limit" ]; then
        echo "$file: $tokens tokens, over its limit of $limit" >&2
        found=1
    fi
done <<SIZES
$sizes
SIZES
exit "$found"
