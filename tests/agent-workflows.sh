#!/bin/sh
# Tests `bin/agent-workflows` and what it installs: each test makes a project of its own, a new git
# repository in a temporary directory, and runs the program in it as a project would. A test that
# changes a source works on a copy of agent-workflows, never on this repository.
#
#   tests/agent-workflows.sh
#
# Every test is printed as `ok - <name>` or `FAILED - <name>: <what>`, and the script fails if one
# failed.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0

# A new project at `$work/$1`, with one commit, made the current directory.
project() {
    mkdir "$work/$1"
    cd "$work/$1"
    git init -q
    git config user.name test
    git config user.email test@example.com
    echo "# A project" >README.md
    git add README.md
    git commit -q --no-verify -m start
}

# A copy of agent-workflows at `$work/$1`, its links resolved, whose sources a test may change.
copy() {
    mkdir "$work/$1"
    cp -RL "$repo/bin" "$repo/managed" "$work/$1/"
}

# Runs the test `$1`, the function of that name, in a subshell of its own, where every command that
# fails ends it: not as the condition of an `if`, which would turn `set -e` off for all of it.
run() {
    set +e
    (
        set -e
        "$1"
    ) >"$work/output" 2>&1
    status=$?
    set -e
    if [ "$status" = 0 ]; then
        echo "ok - $1"
    else
        echo "FAILED - $1: $(cat "$work/output")"
        failed=1
    fi
}

# Fails with the message `$1`.
fail() {
    echo "$1"
    exit 1
}

an_install_writes_core_and_records_it() {
    project core
    "$repo/bin/agent-workflows" install >/dev/null
    for path in CLAUDE.md dev/agent-workflows/WORKFLOW.md scripts/wrapping.sh \
        .githooks/pre-commit; do
        [ -f "$path" ] || fail "$path is missing"
    done
    [ ! -e issues/README.md ] || fail "issues came without being chosen"
    grep -q "^file [0-9a-f]* dev/agent-workflows/CODING.md$" .agent-workflows \
        || fail "CODING.md is not recorded"
    ! grep -q "^module" .agent-workflows || fail "a module is recorded"
    [ "$(git config core.hooksPath)" = .githooks ] || fail "the hooks are not enabled"
    [ -x scripts/wrapping.sh ] || fail "scripts/wrapping.sh is not executable"
    cmp -s CLAUDE.md "$repo/CLAUDE.md" || fail "CLAUDE.md is not the one of agent-workflows"
    scripts/managed-files.sh || fail "the files just written count as edited"
}

an_install_with_issues_brings_them() {
    project issues
    "$repo/bin/agent-workflows" install issues >/dev/null
    [ -f issues/README.md ] && [ -x issues/generate.sh ] || fail "the issues are missing"
    [ -x .githooks/pre-commit.d/20-issues ] || fail "the hook part of the issues is missing"
    grep -qx "module issues" .agent-workflows || fail "the module is not recorded"
}

an_unknown_module_is_refused() {
    project unknown
    ! "$repo/bin/agent-workflows" install nonsense 2>/dev/null || fail "nonsense was installed"
    [ ! -e .agent-workflows ] || fail "something was recorded"
}

a_second_install_is_refused() {
    project twice
    "$repo/bin/agent-workflows" install >/dev/null
    ! "$repo/bin/agent-workflows" install 2>/dev/null || fail "the second install ran"
}

an_update_without_changes_changes_nothing() {
    project unchanged
    "$repo/bin/agent-workflows" install issues >/dev/null
    cp .agent-workflows "$work/recorded"
    output=$("$repo/bin/agent-workflows" update)
    [ -z "$output" ] || fail "it named: $output"
    cmp -s .agent-workflows "$work/recorded" || fail "the record changed"
}

an_update_brings_a_changed_source_and_deletes_what_is_gone() {
    copy changed
    project follows
    "$work/changed/bin/agent-workflows" install >/dev/null
    echo "A rule added." >>"$work/changed/managed/core/dev/agent-workflows/CODING.md"
    rm "$work/changed/managed/core/.githooks/pre-commit.d/80-wrapping"
    output=$("$work/changed/bin/agent-workflows" update)
    echo "$output" | grep -qx "agent-workflows: wrote dev/agent-workflows/CODING.md" \
        || fail "CODING.md is not named: $output"
    echo "$output" | grep -qx "agent-workflows: deleted .githooks/pre-commit.d/80-wrapping" \
        || fail "80-wrapping is not named: $output"
    [ "$(echo "$output" | wc -l)" = 2 ] || fail "more was named: $output"
    tail -n 1 dev/agent-workflows/CODING.md | grep -qx "A rule added." || fail "CODING.md is old"
    [ ! -e .githooks/pre-commit.d/80-wrapping ] || fail "80-wrapping was not deleted"
    ! grep -q 80-wrapping .agent-workflows || fail "80-wrapping is still recorded"
    scripts/managed-files.sh || fail "the files just updated count as edited"
}

an_update_refuses_while_a_managed_file_is_edited() {
    project edited
    "$repo/bin/agent-workflows" install >/dev/null
    echo "A rule of my own." >>dev/agent-workflows/WORKFLOW.md
    ! "$repo/bin/agent-workflows" update 2>"$work/refusal" || fail "the update ran"
    grep -q "dev/agent-workflows/WORKFLOW.md: edited here" "$work/refusal" \
        || fail "the file is not named"
    tail -n 1 dev/agent-workflows/WORKFLOW.md | grep -qx "A rule of my own." \
        || fail "the edit was overwritten"
}

the_hook_refuses_a_commit_while_a_managed_file_is_edited() {
    project hooked
    "$repo/bin/agent-workflows" install issues >/dev/null
    git add -A
    git commit -q -m "agent-workflows installed" || fail "the first commit was refused"
    echo "A rule of my own." >>dev/agent-workflows/CODING.md
    git add -A
    ! git commit -q -m "a rule of my own" 2>"$work/refusal" || fail "the commit went through"
    grep -q "dev/agent-workflows/CODING.md: edited here" "$work/refusal" \
        || fail "the commit was refused for another reason: $(cat "$work/refusal")"
}

a_module_must_be_named_as_one() {
    project names
    for module in ../bin . core core/dev issues/issues; do
        ! "$repo/bin/agent-workflows" install "$module" 2>"$work/refusal" \
            || fail "$module was installed"
        grep -q "there is no module $module to choose" "$work/refusal" \
            || fail "$module was refused for another reason: $(cat "$work/refusal")"
    done
    ! "$repo/bin/agent-workflows" install issues issues 2>"$work/refusal" || fail "issues twice"
    grep -q "the module issues is given twice" "$work/refusal" || fail "$(cat "$work/refusal")"
    [ -z "$(git status --porcelain)" ] || fail "something was written: $(git status --porcelain)"
}

two_modules_may_not_bring_the_same_file() {
    copy clashing
    mkdir -p "$work/clashing/managed/clash/issues"
    echo "Another README." >"$work/clashing/managed/clash/issues/README.md"
    project clash
    ! "$work/clashing/bin/agent-workflows" install issues clash 2>"$work/refusal" \
        || fail "both were installed"
    grep -q "more than one module brings issues/README.md" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
}

an_install_refuses_to_run_in_agent_workflows_itself() {
    copy itself
    cd "$work/itself"
    git init -q
    ! bin/agent-workflows install 2>"$work/refusal" || fail "it installed into itself"
    grep -q "run this in a project" "$work/refusal" || fail "$(cat "$work/refusal")"
}

an_install_from_a_subdirectory_writes_at_the_top() {
    project deep
    mkdir -p src/inner
    cd src/inner
    "$repo/bin/agent-workflows" install >/dev/null
    cd ../..
    [ -f dev/agent-workflows/WORKFLOW.md ] && [ -f .agent-workflows ] || fail "not at the top"
    [ ! -e src/inner/dev ] || fail "something was written into the subdirectory"
}

an_install_replaces_a_committed_file_and_names_it() {
    project adopting
    mkdir -p scripts
    echo "an older wrapping.sh" >scripts/wrapping.sh
    git add scripts/wrapping.sh
    git commit -q --no-verify -m "an older wrapping.sh"
    output=$("$repo/bin/agent-workflows" install)
    echo "$output" | grep -qx "agent-workflows: wrote scripts/wrapping.sh" || fail "not named"
    cmp -s scripts/wrapping.sh "$repo/managed/core/scripts/wrapping.sh" || fail "not replaced"
}

an_install_refuses_to_replace_what_is_not_committed() {
    project uncommitted
    echo "a CLAUDE.md of its own" >CLAUDE.md
    ! "$repo/bin/agent-workflows" install 2>"$work/refusal" || fail "it was replaced"
    grep -qx "CLAUDE.md" "$work/refusal" || fail "the file is not named: $(cat "$work/refusal")"
    grep -qx "a CLAUDE.md of its own" CLAUDE.md || fail "the file changed"
    [ ! -e .agent-workflows ] && [ ! -e dev ] || fail "something was written"
}

an_update_takes_no_arguments_and_needs_an_install() {
    project premature
    ! "$repo/bin/agent-workflows" update 2>"$work/refusal" || fail "it updated nothing"
    grep -q "install them first" "$work/refusal" || fail "$(cat "$work/refusal")"
    "$repo/bin/agent-workflows" install >/dev/null
    ! "$repo/bin/agent-workflows" update issues 2>"$work/refusal" || fail "it took a module"
    grep -q "update takes no arguments" "$work/refusal" || fail "$(cat "$work/refusal")"
}

the_hook_runs_the_parts_of_the_project_in_order_and_stops_at_a_failure() {
    project parts
    "$repo/bin/agent-workflows" install >/dev/null
    git add -A
    git commit -q -m "agent-workflows installed"
    printf '#!/bin/sh\necho 50 >>"%s/ran"\n' "$work" >.githooks/pre-commit.d/50-checks
    printf '#!/bin/sh\necho 60 >>"%s/ran"\nexit 1\n' "$work" >.githooks/pre-commit.d/60-fails
    printf '#!/bin/sh\necho 70 >>"%s/ran"\n' "$work" >.githooks/pre-commit.d/70-after
    chmod +x .githooks/pre-commit.d/*
    git add -A
    ! git commit -q -m "parts of its own" 2>/dev/null || fail "the commit went through"
    [ "$(cat "$work/ran")" = "$(printf '50\n60')" ] || fail "the parts ran as: $(cat "$work/ran")"
}

the_hook_refuses_a_part_that_is_not_executable() {
    project lazy
    "$repo/bin/agent-workflows" install >/dev/null
    git add -A
    git commit -q -m "agent-workflows installed"
    printf '#!/bin/sh\nexit 0\n' >.githooks/pre-commit.d/50-checks
    git add -A
    ! git commit -q -m "a part not executable" 2>"$work/refusal" || fail "the commit went through"
    grep -q "50-checks is not executable" "$work/refusal" || fail "$(cat "$work/refusal")"
}

the_areas_of_issues_are_the_projects() {
    project areas
    "$repo/bin/agent-workflows" install issues >/dev/null
    printf 'Engine\nPlugins\n' >issues/areas
    printf '# 01 \342\200\224 A first issue\n\n' >issues/01-first.md
    printf '**Status:** open\n**Type:** bug\n' >>issues/01-first.md
    printf '**Priority:** high\n**Area:** Plugins\n**Summary:** It fails.\n' >>issues/01-first.md
    git add -A
    git commit -q -m "an issue in an area of the project" || fail "the commit was refused"
    grep -qx "## Plugins" issues/INDEX.md || fail "INDEX.md has no section Plugins"
    sed 's/Plugins$/Features/' issues/01-first.md >"$work/issue"
    cp "$work/issue" issues/01-first.md
    git add -A
    ! git commit -q -m "an area the project does not have" 2>"$work/refusal" \
        || fail "the commit went through"
    grep -q "unknown area .Features." "$work/refusal" || fail "$(cat "$work/refusal")"
}

run an_install_writes_core_and_records_it
run an_install_with_issues_brings_them
run an_unknown_module_is_refused
run a_second_install_is_refused
run an_update_without_changes_changes_nothing
run an_update_brings_a_changed_source_and_deletes_what_is_gone
run an_update_refuses_while_a_managed_file_is_edited
run the_hook_refuses_a_commit_while_a_managed_file_is_edited
run a_module_must_be_named_as_one
run two_modules_may_not_bring_the_same_file
run an_install_refuses_to_run_in_agent_workflows_itself
run an_install_from_a_subdirectory_writes_at_the_top
run an_install_replaces_a_committed_file_and_names_it
run an_install_refuses_to_replace_what_is_not_committed
run an_update_takes_no_arguments_and_needs_an_install
run the_hook_runs_the_parts_of_the_project_in_order_and_stops_at_a_failure
run the_hook_refuses_a_part_that_is_not_executable
run the_areas_of_issues_are_the_projects
exit "$failed"
