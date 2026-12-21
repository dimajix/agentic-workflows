#!/bin/sh
# Shows the size of documents in tokens, estimated as characters / 4: by default the rulebook of the
# project (dev/agent-workflows/WORKFLOW.md, "The rulebook"), which is the documents of
# dev/agent-workflows/ and AGENTS.md. It refuses nothing. A rulebook that grows is weighed in the
# review, where a new rule replaces, sharpens or merges an existing one.
#
#   rules-size.sh [--at revision] [file...]
#
# It prints each document with its size, and the sum. Given a revision, such as the base a change
# is compared with, it prints each size at that revision too, and the difference. A document is
# compared with what git keeps at its path, or at the path a link there points to. Without files,
# the rulebook is the documents of either side, so that one added or deleted counts too. Characters
# are counted, not bytes, the same in every locale.
set -eu

revision=
if [ "${1:-}" = --at ]; then
    revision=${2:?rules-size.sh: --at takes a revision}
    shift 2
    if ! git rev-parse --verify --quiet "$revision^{commit}" >/dev/null; then
        echo "rules-size.sh: $revision is no revision" >&2
        exit 1
    fi
fi

# The size of the text on the standard input in tokens. Each UTF-8 sequence counts as one
# character, as in the other scripts that count characters.
tokens() {
    LC_ALL=C awk '{ gsub(/[\300-\367][\200-\277]*/, "x"); n += length($0) + 1 }
        END { print int(n / 4) }'
}

# The text of the document `$1` at the revision, or nothing where it has none there.
text_at() {
    object=$(printf '%s:%s\n' "$revision" "$1" | git cat-file --batch-check --follow-symlinks)
    case "$object" in
        *" blob "*) git cat-file blob "${object%% *}" ;;
    esac
}

if [ $# -eq 0 ]; then
    cd "$(git rev-parse --show-toplevel)"
    files=$({
        for file in dev/agent-workflows/*.md AGENTS.md; do
            if [ -f "$file" ]; then echo "$file"; fi
        done
        if [ -n "$revision" ]; then
            git -c core.quotePath=false ls-tree --name-only "$revision" -- dev/agent-workflows/ \
                AGENTS.md | grep -E '^(dev/agent-workflows/[^/]*\.md|AGENTS\.md)$' || true
        fi
    } | sort -u)
    set --
    while IFS= read -r file; do
        if [ -n "$file" ]; then set -- "$@" "$file"; fi
    done <<LIST
$files
LIST
fi

now_total=0
then_total=0
for file in "$@"; do
    now=0
    if [ -f "$file" ]; then now=$(tokens <"$file"); fi
    now_total=$((now_total + now))
    if [ -z "$revision" ]; then
        printf '%6d  %s\n' "$now" "$file"
        continue
    fi
    before=$(text_at "$file" | tokens)
    then_total=$((then_total + before))
    printf '%6d %6d %+6d  %s\n' "$before" "$now" $((now - before)) "$file"
done
if [ -z "$revision" ]; then
    printf '%6d  in all\n' "$now_total"
else
    printf '%6d %6d %+6d  in all, at %s and now\n' "$then_total" "$now_total" \
        $((now_total - then_total)) "$revision"
fi
