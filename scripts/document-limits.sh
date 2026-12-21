#!/bin/sh
# Checks every managed document against its limit: the documents of the rulebook in
# managed/<module>/dev/agent-workflows/, and the other Markdown documents of managed/, such as the
# reviewer and CLAUDE.md. Their sizes are those `scripts/rules-size.sh` shows. A limit is the size
# of its document with a margin of about a tenth. It presses a change that grows a document to make
# up for it there, and the maintainer raises it where a rule finds no room otherwise. A document
# without a limit fails too, so that a new one gets its limit in the change that adds it.
#
#   scripts/document-limits.sh
#
# Every document over its limit, or without one, is printed on standard error, and the script fails
# if there is one.
set -eu

cd "$(git rev-parse --show-toplevel)"

# The limits, a document a line: its limit in tokens, then its path.
limits='
1400 managed/core/.claude/agents/reviewer.md
100 managed/core/CLAUDE.md
3900 managed/core/dev/agent-workflows/CODING.md
5000 managed/core/dev/agent-workflows/WORKFLOW.md
3250 managed/go/dev/agent-workflows/go.md
1700 managed/issues/issues/README.md
4150 managed/php/dev/agent-workflows/php.md
2600 managed/python/dev/agent-workflows/python.md
3650 managed/rust/dev/agent-workflows/rust.md
1650 managed/shell/dev/agent-workflows/shell.md
1950 managed/twig/dev/agent-workflows/twig.md
4000 managed/typescript/dev/agent-workflows/typescript.md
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
