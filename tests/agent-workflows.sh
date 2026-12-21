#!/bin/sh
# Tests `bin/agent-workflows` and what it installs: each test makes a project of its own, a new git
# repository in a temporary directory, and runs the program in it as a project would. A test that
# changes a source works on a copy of agent-workflows, never on this repository.
#
#   tests/agent-workflows.sh
#
# Every test is printed as `ok - <name>` or `FAILED - <name>: <what>`, and the script fails if one
# failed.
# shellcheck disable=SC2329 # every test is a function that `run` calls by its name
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd -P)
# The ruff the settings of the module python are tried with, run by uv, which the tests expect, as
# they expect cargo with clippy, of Rust 1.85 or later, for the settings of the module rust, Go 1.21
# or later with golangci-lint 2.11 or later for those of the module go, ShellCheck 0.11 or later
# with shfmt 3.7 or later for the module shell, Node 22 from 22.22.2, 24 from 24.15, or 26 and
# later, with npm 11.6 or later for the module typescript, whose tools npm installs in the versions
# below, and PHP 8.4 or later with Composer for the modules php and twig, whose tools Composer
# installs in theirs. Node 24 and 26 bring such an npm, Node 22 does not: an earlier npm crashes,
# without a lockfile, on a Vitest that is not the newest.
ruff=ruff@0.14.3
eslint=10.15.0
eslint_comments=4.8.1
eslint_js=10.0.1
eslint_jsdoc=65.5.3
prettier=3.10.1
types_node=24.10.1
typescript=6.0.3
typescript_eslint=8.73.0
vitest=5.1.1
php_codesniffer=4.0.4
phpstan=2.3.7
phpstan_disallowed_calls=4.15.1
phpstan_strict_rules=2.1.2
phpunit=13.4.8
psr_log=3.0.2
slevomat=8.31.3
twig=3.32.1
twig_bridge=8.1.10
twig_cs_fixer=4.1.2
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

# A copy of agent-workflows at `$work/$1`, its links resolved, whose sources a test may change. It
# has no .git, as the plugin's copy, but holds what this clone holds, the files git ignores too.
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

# The block of code number `$3` in the language `$2` of the document of the language module `$1`:
# what the document asks of a file of the project.
block_of() {
    awk -v language="$2" -v wanted="$3" '
        $0 == "```" language { n++; inside = n == wanted; next } /^```$/ { inside = 0 }
        inside' "$repo/managed/$1/dev/agent-workflows/$1.md"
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

the_size_of_the_rulebook_is_shown_and_compared_with_a_revision() {
    project size
    "$repo/bin/agent-workflows" install >/dev/null
    mkdir docs
    printf '%s\n' "$(awk 'BEGIN { for (i = 0; i < 25; i++) printf "word " }')" >docs/agents.md
    ln -s docs/agents.md AGENTS.md
    git add -A
    git commit -q --no-verify -m install
    scripts/rules-size.sh >"$work/sizes"
    workflow=$(($(wc -m <dev/agent-workflows/WORKFLOW.md) / 4))
    grep -qx " *$workflow  dev/agent-workflows/WORKFLOW.md" "$work/sizes" \
        || fail "WORKFLOW.md is not shown with its size: $(cat "$work/sizes")"
    grep -qx " *31  AGENTS.md" "$work/sizes" \
        || fail "AGENTS.md is not shown by what its link points to: $(cat "$work/sizes")"
    printf 'more words\n' >>docs/agents.md
    git rm -q dev/agent-workflows/CODING.md
    scripts/rules-size.sh --at HEAD >"$work/sizes"
    grep -qx " *31 *34 *+3  AGENTS.md" "$work/sizes" \
        || fail "AGENTS.md is not compared through its link: $(cat "$work/sizes")"
    grep -qx " *[0-9]* *0 *-[0-9]*  dev/agent-workflows/CODING.md" "$work/sizes" \
        || fail "the deleted CODING.md is not compared: $(cat "$work/sizes")"
    grep -qx " *$workflow *$workflow *+0  dev/agent-workflows/WORKFLOW.md" "$work/sizes" \
        || fail "WORKFLOW.md is not compared: $(cat "$work/sizes")"
    grep -q " in all, at HEAD and now$" "$work/sizes" || fail "the sum is missing"
    ! scripts/rules-size.sh --at nothing 2>/dev/null || fail "an unknown revision passed"
}

the_limits_of_the_managed_documents_hold() {
    project limits
    mkdir -p scripts managed/core managed/extra
    cp "$repo/scripts/document-limits.sh" "$repo/managed/core/scripts/rules-size.sh" scripts/
    printf '# CLAUDE.md\n\nShort.\n' >managed/core/CLAUDE.md
    git add -A
    scripts/document-limits.sh || fail "a document within its limit was refused"
    awk 'BEGIN { for (i = 0; i < 100; i++) printf "word "; print "" }' >>managed/core/CLAUDE.md
    ! scripts/document-limits.sh 2>"$work/refusal" || fail "a document over its limit passed"
    grep -q "^managed/core/CLAUDE.md: [0-9]* tokens, over its limit of 100$" "$work/refusal" \
        || fail "the document over its limit is not named: $(cat "$work/refusal")"
    git checkout -q managed/core/CLAUDE.md
    echo "# New" >managed/extra/new.md
    git add managed/extra/new.md
    ! scripts/document-limits.sh 2>"$work/refusal" || fail "a document without a limit passed"
    grep -q "^managed/extra/new.md: no limit" "$work/refusal" \
        || fail "the document without a limit is not named: $(cat "$work/refusal")"
}

an_install_with_issues_brings_them() {
    project issues
    "$repo/bin/agent-workflows" install issues >/dev/null
    [ -f issues/README.md ] && [ -x issues/generate.sh ] || fail "the issues are missing"
    [ -x .githooks/pre-commit.d/20-issues ] || fail "the hook part of the issues is missing"
    [ -x scripts/issue-references.sh ] && [ -x .githooks/pre-commit.d/30-issue-references ] \
        || fail "the check of references to issues is missing"
    grep -qx "module issues" .agent-workflows || fail "the module is not recorded"
}

a_comment_naming_an_issue_is_refused() {
    project references
    "$repo/bin/agent-workflows" install issues >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir -p "sub dir" vendor
    printf '#!/bin/sh\n# Fixed as Issue 07 asked.\necho "issue 3"\n' >"sub dir/run me"
    printf '// See issues/12-export.md.\nfn main() {}\n' >main.rs
    printf 'def f():\n    """Returns it, as issue #4 asked."""\n' >shop.py
    printf '# Notes\n\nIssue 5 is linked here.\n' >notes.md
    (cd "sub dir" && ../scripts/issue-references.sh "run me" ../main.rs ../shop.py ../notes.md) \
        2>"$work/found" && fail "no reference was found"
    printf 'run me:2: Issue 07\n../main.rs:1: issues/12-\n../shop.py:2: issue #4\n' \
        | cmp -s - "$work/found" || fail "the references found differ: $(cat "$work/found")"
    # Neither a reason of a lint, nor a comment after code, nor a link to another tracker, nor a
    # file of others counts.
    {
        echo "// See github.com/owner/repo/issues/123."
        echo '#[expect(dead_code, reason = "issue 3")]'
        echo "fn kept() {} // issue 9"
    } >kept.rs
    printf '// Issue 8\n' >vendor/lib.js
    printf 'vendor/** linguist-vendored\n' >.gitattributes
    scripts/issue-references.sh kept.rs vendor/lib.js || fail "what is no reference was refused"
    # Without files, the changed and the untracked files are checked whole.
    git add -A
    git commit -q --no-verify -m files
    printf '# A changed line.\n' >>"sub dir/run me"
    printf '# Issue 6 of a new file.\n' >new.sh
    scripts/issue-references.sh 2>"$work/found" && fail "without files, nothing was found"
    printf 'sub dir/run me:2: Issue 07\nnew.sh:1: Issue 6\n' | cmp -s - "$work/found" \
        || fail "without files, the references found differ: $(cat "$work/found")"
    printf '// The main.\nfn main() {}\n' >main.rs
    git add main.rs
    printf '// Issue 10\n' >>main.rs
    ! git commit -q -m reference 2>"$work/refusal" || fail "a comment naming an issue was committed"
    grep -qxF "main.rs:3: Issue 10" "$work/refusal" || fail "$(cat "$work/refusal")"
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

# Leaves in the copy of agent-workflows at `$work/$1` a cache in the module issues, which ignores
# itself as the cache of ruff does, and a file of the module not yet committed.
leave_a_cache() {
    mkdir "$work/$1/managed/issues/cache"
    printf '*\n' >"$work/$1/managed/issues/cache/.gitignore"
    echo "Left by a tool." >"$work/$1/managed/issues/cache/state"
    echo "A rule not yet committed." >"$work/$1/managed/issues/issues/NEW.md"
}

a_clone_brings_no_file_git_ignores_and_a_copy_without_git_every_file() {
    copy cloned
    leave_a_cache cloned
    git init -q "$work/cloned"
    project ignoring
    "$work/cloned/bin/agent-workflows" install issues >/dev/null
    [ -f issues/NEW.md ] || fail "a file not yet committed is not brought"
    [ ! -e cache ] || fail "a file git ignores is brought"
    ! grep -q " cache/" .agent-workflows || fail "a file git ignores is recorded"
    # A copy without .git, as the plugin's is, holds only what git held, and brings it all - also
    # where it lies in another repository, whose rules are not its own.
    rm -rf "$work/cloned/.git"
    git init -q "$work/outer"
    mv "$work/cloned" "$work/outer/"
    project copied
    "$work/outer/cloned/bin/agent-workflows" install issues >/dev/null
    [ -f cache/state ] || fail "a copy without .git does not bring every file"
}

an_update_from_a_clone_deletes_the_files_git_ignores() {
    copy updating
    leave_a_cache updating
    project stale
    "$work/updating/bin/agent-workflows" install issues >/dev/null
    grep -q " cache/state$" .agent-workflows || fail "the copy without .git did not bring the cache"
    git init -q "$work/updating"
    output=$("$work/updating/bin/agent-workflows" update)
    for path in cache/.gitignore cache/state; do
        echo "$output" | grep -qxF "agent-workflows: deleted $path" \
            || fail "$path is not named as deleted: $output"
        [ ! -e "$path" ] || fail "$path was not deleted"
    done
    ! grep -q " cache/" .agent-workflows || fail "the cache is still recorded"
}

an_update_lets_a_file_be_missing_that_it_deletes_anyway() {
    copy leaving
    leave_a_cache leaving
    # The project gets a check that refuses whatever it is given, as an old one does; the update
    # runs that of agent-workflows.
    script=managed/core/scripts/managed-files.sh
    printf '#!/bin/sh\necho "refused by the old check" >&2\nexit 1\n' >"$work/leaving/$script"
    project elsewhere
    "$work/leaving/bin/agent-workflows" install issues >/dev/null
    git add -A
    git commit -q --no-verify -m install
    cp "$repo/$script" "$work/leaving/$script"
    git init -q "$work/leaving"
    # In another clone of the project the cache, which ignores itself, is missing.
    rm -r cache
    output=$("$work/leaving/bin/agent-workflows" update 2>&1) \
        || fail "the update refused a file it deletes anyway: $output"
    ! grep -q " cache/" .agent-workflows || fail "the cache is still recorded"
    ! echo "$output" | grep -q "deleted cache/" || fail "a missing file is named deleted: $output"
    # A file still brought must not be missing, nor one deleted anyway be edited.
    git checkout -q .agent-workflows scripts/managed-files.sh
    rm issues/README.md
    ! "$work/leaving/bin/agent-workflows" update 2>"$work/refusal" \
        || fail "the update went on without a file still brought"
    grep -q "^issues/README.md: missing$" "$work/refusal" || fail "$(cat "$work/refusal")"
    git checkout -q issues/README.md
    mkdir cache
    echo "Edited here." >cache/state
    ! "$work/leaving/bin/agent-workflows" update 2>"$work/refusal" \
        || fail "the update went on with a file edited here"
    grep -q "^cache/state: edited here$" "$work/refusal" || fail "$(cat "$work/refusal")"
    [ "$(cat cache/state)" = "Edited here." ] || fail "the edited file was overwritten or deleted"
}

the_check_of_managed_files_takes_the_paths_given() {
    project given
    "$repo/bin/agent-workflows" install >/dev/null
    echo "Edited here." >>dev/agent-workflows/CODING.md
    scripts/managed-files.sh dev/agent-workflows/WORKFLOW.md not/managed.md \
        || fail "a path not given is checked"
    ! scripts/managed-files.sh dev/agent-workflows/CODING.md 2>/dev/null \
        || fail "a path given is not checked"
    ! scripts/managed-files.sh 2>/dev/null || fail "without paths, not every file is checked"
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

an_add_brings_a_module_to_a_project_set_up() {
    project adding
    "$repo/bin/agent-workflows" install php >/dev/null
    output=$("$repo/bin/agent-workflows" add twig)
    echo "$output" | grep -qx "agent-workflows: wrote dev/agent-workflows/twig.md" \
        || fail "twig.md is not named: $output"
    [ -x .githooks/pre-commit.d/40-twig ] || fail "the hook part of twig is missing"
    [ "$(sed -n 's/^module //p' .agent-workflows | tr '\n' ' ')" = "php twig " ] \
        || fail "the modules recorded are: $(grep '^module' .agent-workflows)"
    grep -q "^file [0-9a-f]* dev/agent-workflows/twig.md$" .agent-workflows \
        || fail "twig.md is not recorded"
    scripts/managed-files.sh || fail "the files just added count as edited"
}

an_add_leaves_the_hooks_as_the_project_has_them() {
    project hooks-kept
    "$repo/bin/agent-workflows" install >/dev/null
    git config --unset core.hooksPath
    "$repo/bin/agent-workflows" add issues >/dev/null
    [ -z "$(git config core.hooksPath)" ] || fail "the hooks were enabled again"
}

an_add_refuses_a_module_that_brings_a_file_of_one_recorded() {
    copy clashing-later
    mkdir -p "$work/clashing-later/managed/clash/issues"
    echo "Another README." >"$work/clashing-later/managed/clash/issues/README.md"
    project clash-later
    "$work/clashing-later/bin/agent-workflows" install issues >/dev/null
    ! "$work/clashing-later/bin/agent-workflows" add clash 2>"$work/refusal" \
        || fail "clash was added"
    grep -q "more than one module brings issues/README.md" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
}

an_add_brings_the_other_modules_up_to_date_too() {
    copy current
    project behind
    "$work/current/bin/agent-workflows" install >/dev/null
    echo "A rule added." >>"$work/current/managed/core/dev/agent-workflows/CODING.md"
    "$work/current/bin/agent-workflows" add issues >/dev/null
    tail -n 1 dev/agent-workflows/CODING.md | grep -qx "A rule added." || fail "CODING.md is old"
}

an_add_refuses_a_module_unknown_or_chosen_already() {
    project chosen
    "$repo/bin/agent-workflows" install issues >/dev/null
    cp .agent-workflows "$work/recorded"
    ! "$repo/bin/agent-workflows" add issues 2>"$work/refusal" || fail "issues was added twice"
    grep -q "the module issues is chosen here already" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
    ! "$repo/bin/agent-workflows" add nonsense 2>"$work/refusal" || fail "nonsense was added"
    grep -q "there is no module nonsense to choose" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
    cmp -s .agent-workflows "$work/recorded" || fail "the record changed"
}

an_add_refuses_while_a_managed_file_is_edited() {
    project edited-before-adding
    "$repo/bin/agent-workflows" install >/dev/null
    echo "A rule of my own." >>dev/agent-workflows/WORKFLOW.md
    ! "$repo/bin/agent-workflows" add issues 2>"$work/refusal" || fail "issues was added"
    grep -q "dev/agent-workflows/WORKFLOW.md: edited here" "$work/refusal" \
        || fail "the file is not named"
    [ ! -e issues/README.md ] || fail "the files of issues were written"
    ! grep -q "^module issues$" .agent-workflows || fail "issues was recorded"
}

an_add_refuses_to_replace_what_is_not_committed() {
    project uncommitted-before-adding
    "$repo/bin/agent-workflows" install >/dev/null
    mkdir issues
    echo "issues of its own" >issues/README.md
    ! "$repo/bin/agent-workflows" add issues 2>"$work/refusal" || fail "it was replaced"
    grep -qx "issues/README.md" "$work/refusal" \
        || fail "the file is not named: $(cat "$work/refusal")"
    grep -qx "issues of its own" issues/README.md || fail "the file changed"
    ! grep -q "^module issues$" .agent-workflows || fail "issues was recorded"
}

a_remove_deletes_the_files_of_the_module() {
    project removing
    "$repo/bin/agent-workflows" install issues shell >/dev/null
    output=$("$repo/bin/agent-workflows" remove issues)
    for path in issues/README.md issues/generate.sh .githooks/pre-commit.d/20-issues; do
        [ ! -e "$path" ] || fail "$path is still there"
        echo "$output" | grep -qx "agent-workflows: deleted $path" \
            || fail "$path is not named: $output"
        ! grep -q " $path$" .agent-workflows || fail "$path is still recorded"
    done
    [ "$(sed -n 's/^module //p' .agent-workflows)" = shell ] \
        || fail "the modules recorded are: $(grep '^module' .agent-workflows)"
    [ -x scripts/check-shell.sh ] || fail "the files of shell went too"
    scripts/managed-files.sh || fail "the files left count as edited"
}

a_remove_takes_several_modules_and_keeps_the_others() {
    project removing-several
    "$repo/bin/agent-workflows" install issues shell python >/dev/null
    "$repo/bin/agent-workflows" remove issues python >/dev/null
    [ "$(sed -n 's/^module //p' .agent-workflows)" = shell ] \
        || fail "the modules recorded are: $(grep '^module' .agent-workflows)"
    [ ! -e issues/README.md ] && [ ! -e dev/agent-workflows/python.md ] \
        || fail "a file of a module removed is left"
    [ -x scripts/check-shell.sh ] || fail "the files of shell went too"
}

an_empty_name_is_no_module_to_add_or_remove() {
    project empty-name
    "$repo/bin/agent-workflows" install >/dev/null
    for command in add remove; do
        ! "$repo/bin/agent-workflows" "$command" "" 2>"$work/refusal" \
            || fail "$command took an empty name"
        grep -q "there is no module  to choose" "$work/refusal" || fail "$(cat "$work/refusal")"
    done
}

a_remove_may_take_every_module() {
    project removing-all
    "$repo/bin/agent-workflows" install issues >/dev/null
    "$repo/bin/agent-workflows" remove issues >/dev/null
    ! grep -q "^module" .agent-workflows || fail "a module is still recorded"
    [ -f dev/agent-workflows/WORKFLOW.md ] || fail "the files of core went too"
}

a_remove_refuses_a_module_not_chosen() {
    project not-chosen
    "$repo/bin/agent-workflows" install issues >/dev/null
    cp .agent-workflows "$work/recorded"
    ! "$repo/bin/agent-workflows" remove shell 2>"$work/refusal" || fail "shell was removed"
    grep -q "the module shell is not chosen here" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
    cmp -s .agent-workflows "$work/recorded" || fail "the record changed"
}

an_add_and_a_remove_take_modules_and_need_an_install() {
    project premature-choice
    for command in add remove; do
        ! "$repo/bin/agent-workflows" "$command" issues 2>"$work/refusal" \
            || fail "$command ran without an install"
        grep -q "install them first" "$work/refusal" || fail "$(cat "$work/refusal")"
    done
    "$repo/bin/agent-workflows" install >/dev/null
    for command in add remove; do
        ! "$repo/bin/agent-workflows" "$command" 2>"$work/refusal" \
            || fail "$command ran without a module"
        grep -q "$command takes the modules to $command" "$work/refusal" \
            || fail "$(cat "$work/refusal")"
    done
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

an_install_with_python_brings_it() {
    project python
    "$repo/bin/agent-workflows" install python >/dev/null
    for path in dev/agent-workflows/python.md dev/agent-workflows/ruff.toml; do
        [ -f "$path" ] || fail "$path is missing"
    done
    [ -x .githooks/pre-commit.d/40-python ] || fail "the hook part of python is missing"
    grep -qx "module python" .agent-workflows || fail "the module is not recorded"
}

the_ruff_settings_of_python_hold_in_a_project() {
    project ruff
    "$repo/bin/agent-workflows" install python >/dev/null
    mkdir -p src/shop tests
    cat >pyproject.toml <<'TOML'
[tool.ruff]
extend = "dev/agent-workflows/ruff.toml"
src = ["src"]

[tool.ruff.lint.extend-per-file-ignores]
"src/shop/cli.py" = ["TID251"]
TOML
    printf '"""Ends the program."""\n\nimport sys\n\n\ndef end() -> None:\n' >src/shop/store.py
    printf '    """Ends it."""\n    sys.exit(1)\n' >>src/shop/store.py
    cp src/shop/store.py src/shop/cli.py
    printf '"""Tests the store."""\n\n\ndef test_it_ends() -> None:\n    assert True\n' \
        >tests/test_store.py
    cat >src/shop/price.py <<'PY'
"""Prices things."""


def price(count: int, rate: float) -> float:
    """Returns the price of `count` pieces.

    Args:
        rate: the share of the price taken as tax, between 0 and 1.
    """
    return count * rate
PY
    uvx --quiet "$ruff" check --output-format concise . >"$work/lints" || true
    grep -q "^src/shop/store.py:.* TID251 " "$work/lints" \
        || fail "a ban of ruff.toml does not hold: $(cat "$work/lints")"
    ! grep -q "^src/shop/cli.py:" "$work/lints" \
        || fail "the exception of the entry point does not hold: $(cat "$work/lints")"
    ! grep -q "^tests/" "$work/lints" \
        || fail "the exception of the tests does not hold: $(cat "$work/lints")"
    ! grep -q "^src/shop/price.py:" "$work/lints" \
        || fail "a docstring of what the signature does not say is refused: $(cat "$work/lints")"
}

the_hook_part_of_python_runs_the_tools_when_code_is_committed() {
    project tools
    "$repo/bin/agent-workflows" install python >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir "$work/uv-stub"
    printf '#!/bin/sh\necho "$*" >>"%s/calls"\n' "$work" >"$work/uv-stub/uv"
    chmod +x "$work/uv-stub/uv"
    echo "More." >>README.md
    git add README.md
    PATH="$work/uv-stub:$PATH" git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the tools ran without code: $(cat "$work/calls")"
    printf '%s\n' "run --locked --quiet ruff format --check" "run --locked --quiet ruff check" \
        "run --locked --quiet mypy" >"$work/expected"
    for path in shop.py sub/pyproject.toml uv.lock; do
        mkdir -p "$(dirname "$path")"
        echo "# $path" >"$path"
        git add "$path"
        PATH="$work/uv-stub:$PATH" git commit -q -m "$path" \
            || fail "the commit of $path was refused"
        cmp -s "$work/calls" "$work/expected" \
            || fail "the tools ran for $path as: $(cat "$work/calls")"
        rm "$work/calls"
    done
}

an_install_with_rust_brings_it() {
    project rust
    "$repo/bin/agent-workflows" install rust >/dev/null
    [ -f dev/agent-workflows/rust.md ] || fail "rust.md is missing"
    [ ! -e clippy.toml ] || fail "clippy.toml, the project's, was written"
    for path in scripts/import-blocks.sh scripts/tuple-bindings.sh scripts/code-width.sh \
        scripts/member-visibility.sh scripts/type-size.sh .githooks/pre-commit.d/40-rust; do
        [ -x "$path" ] || fail "$path is missing or not executable"
    done
    [ -f scripts/rust-text.awk ] || fail "scripts/rust-text.awk is missing"
    [ -f scripts/rust-files.sh ] || fail "scripts/rust-files.sh is missing"
    grep -qx "module rust" .agent-workflows || fail "the module is not recorded"
}

the_tuple_bindings_are_read_past_literals_and_by_characters() {
    project bindings
    "$repo/bin/agent-workflows" install rust >/dev/null
    cat >a.rs <<'RUST'
fn f<'a>(x: &'a str) {
    let s = "let (a, b) =\n (1, 2);";
    let (a, b) = (')', "(");
    let (c, d) = (r#"("#, '\'');
    /* let (e, f) =
       (1, 2); */
    let (g, h) =
        (x, x);
}
RUST
    wide=$(awk 'BEGIN { for (i = 0; i < 70; i++) printf "ä" }')
    printf 'fn g() {\n    let (a, b) = ("%s", 123456);\n    let (c, d) = ("%s", 1234567);\n}\n' \
        "$wide" "$wide" >b.rs
    ! scripts/tuple-bindings.sh a.rs b.rs 2>"$work/found" || fail "no binding was found"
    printf 'a.rs:7: across 2 lines\nb.rs:3: 101 characters\n' | cmp -s - "$work/found" \
        || fail "the bindings found differ: $(cat "$work/found")"
}

the_width_of_code_is_checked_where_rustfmt_leaves_it() {
    project width
    "$repo/bin/agent-workflows" install rust >/dev/null
    printf '[package]\nname = "width"\nedition = "2021"\n' >Cargo.toml
    printf 'use_small_heuristics = "Max"\n' >rustfmt.toml
    words=$(awk 'BEGIN { for (i = 1; i <= 12; i++) printf "w%d => %d, ", i, i }')
    long=$(awk 'BEGIN { for (i = 0; i < 100; i++) printf "x" }')
    # A literal rustfmt cannot fit in a call broken its way, but that a break by hand fits.
    fits=$(awk 'BEGIN { for (i = 0; i < 86; i++) printf "y" }')
    name=a_test_whose_long_name_says_exactly_what_it_checks_in_very_many_words
    name=${name}_and_in_yet_more_words_as_well
    cat >"it's.rs" <<RUST
macro_rules! table {
    (\$(\$key:ident => \$value:expr),*) => {};
}

fn main() {
    table!(${words}w13 => 13);
    let s = "$long";
    if true {
        let x = join(1, "$fits");
    }
    // a comment longer than one hundred characters, which is left to the check of the wrapping
}

fn ${name}() {}
RUST
    # Laid out by rustfmt first, as the hook makes sure. The long name of the test stays its own.
    rustfmt --edition 2021 --config-path rustfmt.toml "it's.rs"
    awk '/^fn a_test/ && length($0) > 100 { found = 1 } END { exit !found }' "it's.rs" \
        || fail "rustfmt left no long line of its own: $(cat "it's.rs")"
    ! scripts/code-width.sh "it's.rs" 2>"$work/found" || fail "the macro call passed"
    awk '/table!\(w1|join\(1/ { printf "it'"'"'s.rs:%d: %d characters\n", NR, length($0) }' \
        "it's.rs" | cmp -s - "$work/found" || fail "the lines found differ: $(cat "$work/found")"
}

a_member_given_a_reach_of_its_own_is_found() {
    project members
    "$repo/bin/agent-workflows" install rust >/dev/null
    printf 'pub struct Store {\n    pub(crate) old: u32,\n}\n' >store.rs
    printf 'pub struct Moved {\n    pub(crate) a: u8,\n    pub(crate) b: u8,\n    c: u8,\n}\n' \
        >moved.rs
    git add store.rs moved.rs
    git commit -q --no-verify -m store
    # Renamed, with one line changed: only that line is checked.
    git mv moved.rs "re: named.rs"
    sed 's/^    c: u8,$/    pub(crate) c: u8,/' "re: named.rs" >"$work/named"
    cat "$work/named" >"re: named.rs"
    cat >store.rs <<'RUST'
pub struct Store {
    pub(crate) old: u32,
    pub(super) new: u32,
    open: u32,
}

impl Store {
    pub(crate) fn find(&self) {
        pub(crate) struct Inner;
    }
    pub fn load(&self) {}
}

mod inner {
    pub(crate) fn free() {}
}
RUST
    mkdir "sub dir"
    printf 'struct Fresh {\n    pub(in crate::x) a: u8,\n}\n' >"sub dir/fresh.rs"
    ! scripts/member-visibility.sh 2>"$work/found" || fail "no member was found"
    printf '%s\n' "re: named.rs:4: pub(crate) on a member" "store.rs:3: pub(super) on a member" \
        "store.rs:8: pub(crate) on a member" "sub dir/fresh.rs:2: pub(in crate::x) on a member" \
        | cmp -s - "$work/found" \
        || fail "the members found differ: $(cat "$work/found")"
    ! (cd "sub dir" && ../scripts/member-visibility.sh fresh.rs 2>"$work/found") \
        || fail "the member of a file given passed"
    grep -qxF "sub dir/fresh.rs:2: pub(in crate::x) on a member" "$work/found" \
        || fail "$(cat "$work/found")"
}

the_types_of_many_methods_are_listed_for_the_review() {
    project type-size
    "$repo/bin/agent-workflows" install rust >/dev/null
    mkdir -p "src/sub dir"
    {
        echo 'pub struct Big<T>(T);'
        echo 'impl<T: Into<String>> Big<T> {'
        awk 'BEGIN { for (i = 1; i <= 26; i++) printf "    pub fn m%d(&self) {}\n", i }'
        echo '}'
        echo '#[cfg(test)]'
        echo 'mod tests {'
        echo '    fn t() {}'
        echo '}'
        echo '#[cfg(test)]'
        echo 'impl<T> Big<T> {'
        echo '    fn helper(&self) {}'
        echo '}'
        # Nothing of a guarded item is counted, also behind an attribute broken by rustfmt, and what
        # follows it is, also after an item that ends in no `}`.
        echo '#[cfg(all(test, unix))]'
        echo '#[expect('
        echo '    clippy::unwrap_used,'
        echo '    reason = "test code"'
        echo ')]'
        echo 'impl<T> Big<T> {'
        echo '    fn cloned(&self) {}'
        echo '}'
        echo '#[cfg(all(test, unix))]'
        echo 'const SAMPLES: [u8; 2] = ['
        echo '    1,'
        echo '    2,'
        echo '];'
        echo 'struct Small;'
        echo 'impl Small {'
        awk 'BEGIN { for (i = 1; i <= 27; i++) printf "    fn s%d() {}\n", i }'
        echo '}'
        echo 'impl Clone for Small {'
        awk 'BEGIN { for (i = 1; i <= 26; i++) printf "    fn c%d(&self) {}\n", i }'
        echo '}'
    } >src/lib.rs
    # A header broken before ` for Big<T>` is of a trait, in a path with a space.
    {
        echo 'impl<T: Into<String> + Clone + Default + Send + Sync + std::fmt::Debug> Many'
        echo '    for Big<T>'
        echo '{'
        awk 'BEGIN { for (i = 1; i <= 26; i++) printf "    fn t%d(&self) {}\n", i }'
        echo '}'
    } >"src/sub dir/more.rs"
    scripts/type-size.sh >"$work/found" || fail "the listing failed"
    printf '  27  Small\n  26  Big\n' | cmp -s - "$work/found" \
        || fail "the types listed differ: $(cat "$work/found")"
    git add -A
    git commit -q --no-verify -m types
    scripts/type-size.sh >"$work/found"
    [ ! -s "$work/found" ] || fail "a type unchanged is listed: $(cat "$work/found")"
    scripts/type-size.sh --all >"$work/found"
    printf '  27  Small\n  26  Big\n' | cmp -s - "$work/found" \
        || fail "--all lists: $(cat "$work/found")"
    ! scripts/type-size.sh --none 2>"$work/found" || fail "an argument unknown passed"
    grep -qxF "type-size.sh: --none is no argument of it" "$work/found" \
        || fail "$(cat "$work/found")"
}

the_settings_of_rust_hold_in_a_project() {
    project settings
    "$repo/bin/agent-workflows" install rust >/dev/null
    mkdir -p shop/src shop/tests shop/examples
    # rust.md asks of the Cargo.toml of a workspace, of clippy.toml and of rustfmt.toml, in order.
    {
        printf '[workspace]\nmembers = ["shop"]\nresolver = "3"\n\n'
        block_of rust toml 1
    } >Cargo.toml
    block_of rust toml 2 >clippy.toml
    block_of rust toml 3 >rustfmt.toml
    printf '[package]\nname = "shop"\nedition = "2024"\n\n[lints]\nworkspace = true\n' \
        >shop/Cargo.toml
    cat >shop/src/lib.rs <<'RUST'
//! A shop.

/// The larger of two counts.
pub fn larger(a: u8, b: u8) -> u8 {
    std::cmp::max(a, b)
}

pub fn smaller(a: u8, b: u8) -> u8 {
    a.min(b)
}

#[cfg(test)]
mod tests {
    use std::cmp;

    #[test]
    fn the_larger_is_not_the_smaller() {
        let larger = super::larger(1, "2".parse().unwrap());
        println!("{larger}");
        assert_eq!(cmp::min(larger, 1), super::smaller(1, "1".parse().expect("a number")));
    }
}
RUST
    printf '#[test]\nfn the_larger_is_larger() {\n    assert_eq!(shop::larger(1, 2), 2);\n}\n' \
        >shop/tests/it.rs
    # A call of 70 characters, which rustfmt breaks by its defaults, and keeps on one line by
    # `use_small_heuristics = "Max"`.
    cat >shop/examples/sums.rs <<'RUST'
//! Sums.

fn sum(a: u32, b: u32, c: u32, d: u32) -> u32 {
    a + b + c + d
}

fn main() {
    sum(first_value_of_it(), second_value_of_it(), 3_000_000, 4_000_000);
}

fn first_value_of_it() -> u32 {
    1
}

fn second_value_of_it() -> u32 {
    2
}

mod count {
    //! A count, whose method is `pub` while the type is not.

    /// A count.
    pub(crate) struct Count(pub u32);

    impl Count {
        /// The count, doubled.
        pub fn doubled(&self) -> u32 {
            self.0 * 2
        }
    }
}
RUST
    cargo fmt --all --check >"$work/layout" 2>&1 \
        || fail "rustfmt lays out otherwise: $(cat "$work/layout")"
    CARGO_TARGET_DIR="$work/target" cargo clippy --offline --workspace --all-targets --quiet \
        --message-format short >"$work/lints" 2>&1 || true
    grep -Eq "shop/src/lib.rs:5:.*(absolute_paths|bringing this path)" \
        "$work/lints" || fail "a path of three segments goes unreported: $(cat "$work/lints")"
    grep -q "shop/src/lib.rs:8:.*missing documentation" "$work/lints" \
        || fail "a public function without a doc comment goes unreported: $(cat "$work/lints")"
    grep -q "shop/tests/it.rs:1:.*missing documentation for the crate" "$work/lints" \
        || fail "an integration test without //! goes unreported: $(cat "$work/lints")"
    ! grep -Eq "shop/src/lib.rs:(1[2-9]|2[0-9]):" "$work/lints" \
        || fail "the test may not unwrap, print or call by its module: $(cat "$work/lints")"
    ! grep -q "unreachable" "$work/lints" \
        || fail "a pub method of a type that is not pub is reported: $(cat "$work/lints")"
}

the_hook_part_of_rust_runs_the_tools_and_the_scripts() {
    project cargo
    "$repo/bin/agent-workflows" install rust >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir "$work/cargo-stub"
    printf '#!/bin/sh\necho "$*" >>"%s/calls"\n' "$work" >"$work/cargo-stub/cargo"
    chmod +x "$work/cargo-stub/cargo"
    echo "More." >>README.md
    git add README.md
    PATH="$work/cargo-stub:$PATH" git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the tools ran without code: $(cat "$work/calls")"
    printf 'use std::fmt;\n\nuse std::io;\n' >split.rs
    git add split.rs
    ! PATH="$work/cargo-stub:$PATH" git commit -q -m split 2>"$work/refusal" \
        || fail "a module of split imports was committed"
    grep -q "split.rs:3: the imports are split" "$work/refusal" || fail "$(cat "$work/refusal")"
    git rm -q --cached split.rs
    printf 'fn f() {\n    let (a, b) =\n        (1, 2);\n}\n' >long.rs
    git add long.rs
    ! PATH="$work/cargo-stub:$PATH" git commit -q -m long 2>"$work/refusal" \
        || fail "a tuple binding across lines was committed"
    grep -q "long.rs:2: across 2 lines" "$work/refusal" || fail "$(cat "$work/refusal")"
    git rm -q --cached long.rs
    mkdir "sub dir"
    printf 'use std::fmt;\n\nuse std::io;\n\nfn f() {\n    let (a, b) =\n        (1, 2);\n}\n' \
        >"sub dir/Übersicht.rs"
    git add "sub dir"
    ! PATH="$work/cargo-stub:$PATH" git commit -q -m spaced 2>"$work/refusal" \
        || fail "a tuple binding across lines in a path with a space was committed"
    grep -qxF "sub dir/Übersicht.rs:6: across 2 lines" "$work/refusal" \
        || fail "$(cat "$work/refusal")"
    scripts/tuple-bindings.sh 2>"$work/found" || true
    grep -qxF "sub dir/Übersicht.rs:6: across 2 lines" "$work/found" \
        || fail "without files, the path is not checked for bindings: $(cat "$work/found")"
    scripts/import-blocks.sh 2>"$work/found" || true
    grep -qxF "sub dir/Übersicht.rs:3: the imports are split" "$work/found" \
        || fail "without files, the path is not checked for imports: $(cat "$work/found")"
    git rm -q -r --cached "sub dir"
    rm -r "sub dir"
    words=$(awk 'BEGIN { for (i = 1; i <= 13; i++) printf "w%d => %d, ", i, i }')
    # shellcheck disable=SC2016 # the code is written, not run, here
    printf 'macro_rules! t {\n    ($($k:ident => $v:expr),*) => {};\n}\n\nfn f() {\n' >wide.rs
    printf '    t!(%sw14 => 14);\n}\n' "$words" >>wide.rs
    git add wide.rs
    ! PATH="$work/cargo-stub:$PATH" git commit -q -m wide 2>"$work/refusal" \
        || fail "a line too wide was committed"
    grep -q "^wide.rs:6: [0-9]* characters$" "$work/refusal" || fail "$(cat "$work/refusal")"
    git rm -q --cached wide.rs
    printf 'pub struct S {\n    pub(crate) a: u8,\n}\n' >member.rs
    git add member.rs
    ! PATH="$work/cargo-stub:$PATH" git commit -q -m member 2>"$work/refusal" \
        || fail "a member with a reach of its own was committed"
    grep -qxF "member.rs:2: pub(crate) on a member" "$work/refusal" || fail "$(cat "$work/refusal")"
    git rm -q --cached member.rs
    rm wide.rs member.rs
    rm -f "$work/calls"
    fmt="fmt --all --check"
    clippy="clippy --workspace --all-targets --quiet -- -D warnings"
    for path in shop.rs sub/Cargo.toml Cargo.lock clippy.toml rustfmt.toml; do
        case "$path" in
            *.rs) printf '%s\n' "$fmt" "$clippy" ;;
            rustfmt.toml) printf '%s\n' "$fmt" ;;
            *) printf '%s\n' "$clippy" ;;
        esac >"$work/expected"
        mkdir -p "$(dirname "$path")"
        echo "# $path" >"$path"
        git add "$path"
        PATH="$work/cargo-stub:$PATH" git commit -q -m "$path" \
            || fail "the commit of $path was refused"
        cmp -s "$work/calls" "$work/expected" \
            || fail "the tools ran for $path as: $(cat "$work/calls")"
        rm "$work/calls"
    done
}

an_install_with_go_brings_it() {
    project go
    "$repo/bin/agent-workflows" install go >/dev/null
    [ -f dev/agent-workflows/go.md ] || fail "go.md is missing"
    [ ! -e .golangci.yml ] || fail ".golangci.yml, the project's, was written"
    [ -x .githooks/pre-commit.d/40-go ] || fail "the hook part of go is missing"
    grep -qx "module go" .agent-workflows || fail "the module is not recorded"
}

the_settings_of_go_hold_in_a_project() {
    project golangci
    "$repo/bin/agent-workflows" install go >/dev/null
    # The configuration of golangci-lint that go.md asks of a project, for its module.
    block_of go yaml 1 | sed 's|<module>|example.com/shop|' >.golangci.yml
    mkdir -p store cmd/shop
    printf 'module example.com/shop\n\ngo 1.21\n' >go.mod
    # Line 16 is of 100 characters, its two tabs counted as one each, which golines keeps; by its
    # defaults, which count a tab as four, it breaks it.
    cat >store/store.go <<'GO'
// Package store keeps documents.
package store

import "fmt"

// Loader loads a document.
type Loader interface {
	// Load loads it.
	Load() error
}

// Load loads by loader, and passes its error on, as one of the project's own.
func Load(loader Loader, first, second string) error {
	if first != second {
		fmt.Println(first)
		_ = fmt.Sprintf("the documents %s and %s differ, and only one of them gets loaded", first, second)
	}
	return loader.Load()
}

func Unexplained() {}
GO
    cat >shop.go <<'GO'
// Package shop is the shop.
package shop

// Saver saves a document.
type Saver interface {
	// Save saves it.
	Save() error
}
GO
    cat >store/save.go <<'GO'
package store

import "example.com/shop"

// Save saves by saver, and passes its error on, as one of the project's own.
func Save(saver shop.Saver) error {
	return saver.Save()
}
GO
    cat >store/bans.go <<'GO'
package store

import (
	"context"
	"fmt"
	"log"
	"log/slog"
	"os"
)

// Bans does what only the programs may do, and logs as no one may.
func Bans(ctx context.Context, logger *slog.Logger, id string) {
	print(id)
	log.Printf("%s", id)
	slog.Info("global")
	logger.InfoContext(ctx, "loaded "+id)
	logger.Info("without its context", "id", id)
	logger.InfoContext(ctx, "with its context", "id", id)
	if _, err := fmt.Fprintln(os.Stdout, id); err != nil {
		os.Exit(1)
	}
}
GO
    # Sized, of 84 lines and 44 statements, is within the limits of funlen, and over its defaults;
    # Branchy, of eleven branches, is over the limit of gocyclo, and within its default.
    {
        printf 'package store\n\n// Sized is long.\nfunc Sized() {\n'
        awk 'BEGIN { for (i = 1; i <= 20; i++) printf "\t_ = []int{\n\t\t%d,\n\t}\n", i }'
        awk 'BEGIN { for (i = 1; i <= 24; i++) printf "\t_ = %d\n", i }'
        printf '}\n\n// Branchy branches.\nfunc Branchy(n int) int {\n'
        awk 'BEGIN {
            for (i = 1; i <= 11; i++) printf "\tif n == %d {\n\t\treturn %d\n\t}\n", i, i
        }'
        printf '\treturn n\n}\n\n// Unreasoned branches.\n'
        printf 'func Unreasoned(n int) int { //nolint:gocyclo\n'
        awk 'BEGIN {
            for (i = 1; i <= 11; i++) printf "\tif n == %d {\n\t\treturn %d\n\t}\n", i, i
        }'
        printf '\treturn n\n}\n\n// Unnamed prints.\n'
        printf 'func Unnamed() {\n\tprint(1) //nolint // on purpose\n}\n'
    } >store/limits.go
    cat >store/states.go <<'GO'
package store

// Answer is what a request gets.
//
//sumtype:decl
type Answer interface{ answer() }

// Accepted is an answer.
type Accepted struct{}

func (Accepted) answer() {}

// Refused is an answer.
type Refused struct{}

func (Refused) answer() {}

// Accepts tells whether the answer accepts.
func Accepts(answer Answer) bool {
	switch answer.(type) {
	case Accepted:
		return true
	default:
		return false
	}
}
GO
    cat >store/rules.go <<'GO'
package store

import (
	"errors"
	"strconv"
)

// ErrMissing is the error of what is not there.
var ErrMissing = errors.New("missing")

var count = 0

func init() {
	count++
}

// State is a state.
type State int

const (
	// Open is open.
	Open State = iota
	// Closed is closed.
	Closed
)

// Name names the state.
func Name(state State) string {
	switch state {
	case Open:
		return "open"
	default:
		return "other"
	}
}

// Parse parses text.
func Parse(text string) (int, error) {
	n, err := strconv.Atoi(text)
	if err == ErrMissing {
		return 0, nil
	}
	if err != nil {
		return 0, err
	}
	return n + count, nil
}
GO
    # Long, of 102 lines and 34 statements, is over the limit of funlen by its lines alone.
    {
        printf 'package store\n\n// Long is long.\nfunc Long() {\n'
        awk 'BEGIN { for (i = 1; i <= 34; i++) printf "\t_ = []int{\n\t\t%d,\n\t}\n", i }'
        printf '}\n'
    } >store/long.go
    printf 'package store\n\n// Branchiness is what tests see.\nconst Branchiness = 11\n' \
        >store/export_test.go
    # Laid out otherwise: the standard library split in two blocks, which gci joins, a slice that
    # gofmt simplifies, and a line of 101 characters, its tab counted as one, which golines breaks.
    {
        printf 'package store\n\nimport (\n\t"strings"\n\n\t"fmt"\n)\n\n'
        printf '// Upper uppers.\nfunc Upper() string { return strings.ToUpper(fmt.Sprint()) }\n\n'
        printf '// Whole is whole.\nfunc Whole(s []int) []int { return s[0:len(s)] }\n'
        printf '\n// Wide is wide.\nfunc Wide() string {\n'
        printf '\treturn fmt.Sprint("the first value of it", "the second value of it", %s)\n}\n' \
            '"the third item", "the fourth"'
    } >store/layout.go
    cat >cmd/shop/main.go <<'GO'
// Shop runs the shop.
package main

import (
	"fmt"
	"os"

	"example.com/shop/store"
)

func main() {
	fmt.Println("the shop", store.Accepts(store.Accepted{}))
	os.Exit(0)
}
GO
    # Every finding, where golangci-lint shows no more than three of one text by its defaults.
    GOTOOLCHAIN=local GOLANGCI_LINT_CACHE="$work/lint-cache" golangci-lint run \
        --max-same-issues 0 --max-issues-per-linter 0 --output.text.print-issued-lines=false \
        >"$work/lints" 2>&1 || true
    for expected in "store.go:15:.*(forbidigo)" "store.go:21:.*(revive)" \
        "bans.go:13:.*(forbidigo)" "bans.go:14:.*(forbidigo)" \
        "bans.go:15:.*logger should not be used.*(sloglint)" \
        "bans.go:16:.*should be a string literal.*(sloglint)" "bans.go:17:.*(sloglint)" \
        "bans.go:19:.*os.Stdout.*(forbidigo)" "bans.go:20:.*(forbidigo)" \
        "limits.go:92:.*(gocyclo)" "limits.go:130:.*explanation.*(nolintlint)" \
        "limits.go:169:.*specific linter.*(nolintlint)" "states.go:20:.*(gochecksumtype)" \
        "export_test.go:1:.*(testpackage)" "layout.go:4:.*(gci)" "layout.go:13:.*(gofmt)" \
        "rules.go:11:.*(gochecknoglobals)" "rules.go:13:.*(gochecknoinits)" \
        "rules.go:29:.*(exhaustive)" "rules.go:40:.*(errorlint)" "rules.go:44:.*(wrapcheck)" \
        "long.go:4:.*too long.*(funlen)" "layout.go:17:.*(golines)"; do
        grep -q "^store/$expected" "$work/lints" \
            || fail "store/$expected goes unreported: $(cat "$work/lints")"
    done
    ! grep -q "^store/bans.go:18:" "$work/lints" \
        || fail "logging with the context is reported: $(cat "$work/lints")"
    ! grep -q "^store/limits.go:4:" "$work/lints" \
        || fail "a function within the limits of funlen is reported: $(cat "$work/lints")"
    ! grep -v "^store/layout.go:" "$work/lints" | grep -Eq "\((golines|gci|gofmt)\)" \
        || fail "the layout is not what go.md says: $(cat "$work/lints")"
    ! grep -v "^store/rules.go:" "$work/lints" | grep -q "(wrapcheck)" \
        || fail "an error of the project's own packages must be wrapped: $(cat "$work/lints")"
    ! grep -q "^cmd/" "$work/lints" \
        || fail "the exception of the programs does not hold: $(cat "$work/lints")"
}

the_hook_part_of_go_runs_the_linter_when_code_is_committed() {
    project lint
    "$repo/bin/agent-workflows" install go >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir "$work/lint-stub"
    printf '#!/bin/sh\necho "$*" >>"%s/calls"\n' "$work" >"$work/lint-stub/golangci-lint"
    chmod +x "$work/lint-stub/golangci-lint"
    echo "More." >>README.md
    git add README.md
    PATH="$work/lint-stub:$PATH" git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the linter ran without code: $(cat "$work/calls")"
    mkdir sub
    echo "module example.com/other" >sub/go.mod
    git add sub/go.mod
    PATH="$work/lint-stub:$PATH" git commit -q -m other || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the linter ran for another module: $(cat "$work/calls")"
    echo run >"$work/expected"
    for path in shop.go go.mod go.sum .golangci.yml; do
        mkdir -p "$(dirname "$path")"
        echo "# $path" >"$path"
        git add "$path"
        PATH="$work/lint-stub:$PATH" git commit -q -m "$path" \
            || fail "the commit of $path was refused"
        cmp -s "$work/calls" "$work/expected" \
            || fail "the linter ran for $path as: $(cat "$work/calls" 2>/dev/null)"
        rm -f "$work/calls"
    done
}

an_install_with_shell_brings_it() {
    project shell
    "$repo/bin/agent-workflows" install shell >/dev/null
    [ -f dev/agent-workflows/shell.md ] || fail "shell.md is missing"
    for path in scripts/check-shell.sh .githooks/pre-commit.d/40-shell; do
        [ -x "$path" ] || fail "$path is missing or not executable"
    done
    grep -qx "module shell" .agent-workflows || fail "the module is not recorded"
}

the_check_of_shell_takes_the_shell_scripts_alone() {
    project shellscripts
    "$repo/bin/agent-workflows" install shell >/dev/null
    mkdir "sub dir"
    # shellcheck disable=SC2016 # the scripts are written, not run, here
    printf '#!/bin/sh\necho $1\n' >"sub dir/my script.sh"
    # shellcheck disable=SC2016 # the scripts are written, not run, here
    printf '#!/bin/bash\necho $1\n' >bash.sh
    ln -s "sub dir/my script.sh" link.sh
    git add -A
    scripts/check-shell.sh bash.sh link.sh >"$work/out" 2>&1 \
        || fail "what is no shell script, or a link, was checked: $(cat "$work/out")"
    ! scripts/check-shell.sh "sub dir/my script.sh" >"$work/out" 2>"$work/found" \
        || fail "a finding passed"
    [ ! -s "$work/out" ] || fail "a finding went to standard output: $(cat "$work/out")"
    grep -q "^sub dir/my script.sh:2:[0-9]*: .*SC2086" "$work/found" \
        || fail "the finding is not named by its file and line: $(cat "$work/found")"
    ! scripts/check-shell.sh >"$work/out" 2>"$work/found" || fail "without files, a finding passed"
    [ "$(grep -c "" "$work/found")" = 1 ] \
        || fail "without files, not the script alone was checked: $(cat "$work/found")"
    grep -q "^sub dir/my script.sh:2:[0-9]*: .*SC2086" "$work/found" \
        || fail "without files, the finding is not named by its path whole: $(cat "$work/found")"
}

the_layout_of_shell_scripts_is_that_of_shell_md() {
    project shfmt
    "$repo/bin/agent-workflows" install shell >/dev/null
    cat >right.sh <<'SH'
#!/bin/sh
if true \
    && true; then
    case "$1" in
        a) : ;;
    esac
fi
SH
    scripts/check-shell.sh right.sh 2>"$work/found" \
        || fail "a script laid out as shell.md says was refused: $(cat "$work/found")"
    printf '[*]\nindent_style = tab\n' >.editorconfig
    scripts/check-shell.sh right.sh 2>"$work/found" \
        || fail "the .editorconfig of the project changed the layout: $(cat "$work/found")"
    printf '#!/bin/sh\nif true; then\n  :\nfi\n' >indented.sh
    cat >case.sh <<'SH'
#!/bin/sh
case "$1" in
a) : ;;
esac
SH
    printf '#!/bin/sh\ntrue &&\n    true\n' >broken.sh
    # A shell script by its first line, which shfmt would take for Bash by its name.
    printf '#!/bin/sh\na=(1 2)\n' >array.bash
    ! scripts/check-shell.sh array.bash 2>"$work/found" || fail "an array in sh passed"
    grep -q "arrays are a bash" "$work/found" \
        || fail "shfmt did not take the script for POSIX sh: $(cat "$work/found")"
    for path in indented.sh case.sh broken.sh; do
        ! scripts/check-shell.sh "$path" 2>"$work/found" || fail "$path, laid out otherwise, passed"
        grep -q "^--- $path" "$work/found" || fail "the layout is not shown: $(cat "$work/found")"
    done
}

a_script_is_checked_with_what_it_sources() {
    project sourced
    "$repo/bin/agent-workflows" install shell >/dev/null
    # shellcheck disable=SC2016 # the script is written, not run, here
    printf '#!/bin/sh\n# A library.\ngreeting=hello\nshout() {\n    echo $1\n}\n' >lib.sh
    cat >main.sh <<'SH'
#!/bin/sh
set -eu
here=$(dirname "$0")
# shellcheck source=lib.sh
. "$here/lib.sh"
shout "$greeting"
SH
    scripts/check-shell.sh main.sh 2>"$work/found" \
        || fail "a script was checked without what it sources: $(cat "$work/found")"
    ! scripts/check-shell.sh lib.sh 2>"$work/found" || fail "the library with a finding passed"
    grep -q "^lib.sh:5:.*SC2086" "$work/found" || fail "$(cat "$work/found")"
}

the_hook_part_of_shell_refuses_a_script_with_a_finding() {
    project shellhook
    "$repo/bin/agent-workflows" install shell >/dev/null
    git add -A
    git commit -q --no-verify -m install
    echo "More." >>README.md
    git add README.md
    git commit -q -m prose || fail "a commit without scripts was refused"
    mkdir "sub dir"
    # shellcheck disable=SC2016 # the scripts are written, not run, here
    printf '#!/bin/sh\necho $1\n' >"sub dir/my script.sh"
    git add "sub dir"
    ! git commit -q -m finding 2>"$work/refusal" || fail "a script with a finding was committed"
    grep -q "SC2086" "$work/refusal" || fail "the finding is not named: $(cat "$work/refusal")"
    # shellcheck disable=SC2016 # the script is written, not run, here
    printf '#!/bin/sh\necho "$1"\n' >"sub dir/my script.sh"
    git add "sub dir"
    git commit -q -m fixed 2>"$work/refusal" || fail "$(cat "$work/refusal")"
}

an_install_with_typescript_brings_it() {
    project typescript
    "$repo/bin/agent-workflows" install typescript >/dev/null
    for path in dev/agent-workflows/typescript.md dev/agent-workflows/tsconfig.json \
        dev/agent-workflows/eslint.js prettier.config.js; do
        [ -f "$path" ] || fail "$path is missing"
    done
    [ -x .githooks/pre-commit.d/40-typescript ] || fail "the hook part of typescript is missing"
    grep -qx "module typescript" .agent-workflows || fail "the module is not recorded"
}

# A function `$1` of `$2` lines in all, its doc comment not counted, which holds one statement.
function_of_lines() {
    printf '/**\n * Is long.\n *\n * @returns the values\n */\n'
    printf 'export function %s(): Record<string, number> {\n  return {\n' "$1"
    awk -v n="$(($2 - 4))" 'BEGIN { for (i = 1; i <= n; i++) printf "    value%d: %d,\n", i, i }'
    printf '  };\n}\n'
}

# The sources of a project in TypeScript that keep the rules of typescript.md: a store, its shared
# fixtures, its test, and the entry point.
sources_of_typescript() {
    cat >src/store.ts <<'TS'
/**
 * Keeps the documents of the shop.
 *
 * @module
 */

/** A document of the shop. */
export interface Document {
  /** The id of the document. */
  readonly id: string;
}

/** The states of a document. */
export type State = "draft" | "published";

/** Fails to load a document. */
export class StoreError extends Error {}

/** Keeps documents. */
export class Store {
  readonly #documents = new Map<string, Document>();

  /**
   * Loads the document of `id`.
   *
   * @throws StoreError if there is none
   */
  load(id: string): Document {
    const document = this.#documents.get(id);
    if (document === undefined) {
      throw new StoreError(`no document ${id}`);
    }
    return document;
  }

  /** Saves `document`. */
  save(document: Document): void {
    if (this.#count() >= 1000) {
      throw new StoreError("the store is full");
    }
    this.#documents.set(document.id, document);
  }

  /**
   * Finds the documents whose ids begin with `prefix`.
   *
   * @param limit - the most documents found, or all of them where it is 0
   */
  find(prefix: string, limit: number): Document[] {
    const found = [...this.#documents.values()].filter((d) => d.id.startsWith(prefix));
    return limit === 0 ? found : found.slice(0, limit);
  }

  #count(): number {
    return this.#documents.size;
  }
}
TS
    cat >src/store.testing.ts <<'TS'
/**
 * The shared fixtures of the tests of the store.
 *
 * @module
 */
import type { Document } from "./store.ts";

/** A document of `id`. */
export function makeDocument(id: string): Document {
  return { id };
}
TS
    cat >src/store.test.ts <<'TS'
/**
 * Tests the store.
 *
 * @module
 */
import { expect, test } from "vitest";

import { Store } from "./store.ts";
import { makeDocument } from "./store.testing.ts";

test("a document saved is loaded again", () => {
  const store = new Store();
  store.save(makeDocument("a"));
  expect(store.load("a").id, "the document saved").toBe("a");
});
TS
    cat >src/main.ts <<'TS'
/**
 * Runs the shop.
 *
 * @module
 */
import { Store } from "./store.ts";

const store = new Store();
console.info("started");
process.stdout.write(`${store.load("a").id}\n`);
process.exit(0);
TS
}

# The sources of a project in TypeScript that break the rules of typescript.md, each where the
# settings test expects a finding, and its pages laid out otherwise.
breaches_of_typescript() {
    cat >src/rules.ts <<'TS'
/**
 * Breaks the rules.
 *
 * @module
 */
import { describe } from "vitest";

import { Store } from "./store.ts";
import type { State } from "./store.ts";
import { makeDocument } from "./store.testing.ts";

let counter = 0;

export function undocumented(): number {
  return counter++;
}

class Holder {
  private readonly store = new Store();

  /** Uses it. */
  use(): void {
    this.store.save(makeDocument("x"));
  }
}

/**
 * Names the state.
 *
 * @param state - the state
 * @returns its name
 */
export function name(state: State): string {
  switch (state) {
    case "draft":
      return "draft";
    default:
      return "other";
  }
}

/**
 * Drops errors and prints.
 *
 * @param bad - not a parameter
 */
export function bad(): void {
  try {
    new Holder().use();
  } catch {}
  console.log("x");
  process.exit(1);
  Promise.resolve(1);
  try {
    new Holder().use();
  } catch (error) {
    throw new Error(`failed: ${String(error)}`);
  }
  describe("x", () => {});
}

// eslint-disable-next-line no-console
console.log("silenced without a reason");

/* eslint-disable no-console -- for the whole file */

// eslint-disable-next-line no-console -- no longer needed
export const quiet = 1;
TS
    cat >src/kinds.ts <<'TS'
/**
 * Breaks the rules of imports, documentation and output.
 *
 * @module
 */
import { Document } from "./store.ts";
const before = 1;
import { Store } from "./store.ts";

/** A kind. */
export interface Kind {
  readonly name: string;
  /**
   * Names it.
   *
   * @param {string} prefix - what comes first
   * @returns the name
   */
  named(prefix: string): string;
}

export type Kinds = readonly Kind[];

/** Holds documents. */
export class Shelf {
  readonly #store = new Store();

  put(document: Document): void {
    this.#store.save(document);
  }
}

function hidden(): number {
  return before;
}

/** The total. */
export const total = hidden();
process.stdout.write("out");
process.stderr.write("err");
TS
    cat >src/types.ts <<'TS'
/**
 * Breaks the rules of the types.
 *
 * @module
 */

/** The states. */
export enum Old {
  A,
  B,
}

/** Holds a value. */
export class Held {
  /**
   * Holds `value`.
   *
   * @param value - the value
   */
  constructor(readonly value: number) {}

  /**
   * Doubles it.
   *
   * @returns the value twice
   */
  doubled(): number {
    // @ts-ignore a string is no number
    const a: number = "x";
    // @ts-expect-error no longer needed
    const b: number = 1;
    return this.value * 2 + a + b;
  }
}
TS
    printf '/** @module */\n\n/** One. */\nexport const one = 1;\n' >src/empty.ts
    printf '/** One. */\nexport const one = 1;\n' >src/bare.ts
    printf 'export const one = 1;\n' >src/plain.js
    # Of 100 lines, which max-lines-per-function allows, and of 101, which it reports.
    {
        printf '/**\n * Is long.\n *\n * @module\n */\n\n'
        function_of_lines fits 100
        echo
        function_of_lines long 101
    } >src/long.ts
    # Of 52 statements, and of 11 branches.
    {
        printf '/**\n * Does much.\n *\n * @module\n */\n\n'
        printf '/**\n * Pushes.\n *\n * @returns the values\n */\n'
        printf 'export function pushes(): number[] {\n  const values: number[] = [];\n'
        awk 'BEGIN { for (i = 1; i <= 50; i++) printf "  values.push(%d);\n", i }'
        printf '  return values;\n}\n\n'
        printf '/**\n * Branches.\n *\n * @param n - a number\n * @returns another\n */\n'
        printf 'export function branches(n: number): number {\n'
        awk 'BEGIN { for (i = 1; i <= 10; i++) printf "  if (n === %d) return %d;\n", i, i + 1 }'
        printf '  return 0;\n}\n'
    } >src/much.ts
    printf "/**\n * Is laid out otherwise.\n *\n * @module\n */\n\nexport const  x = 'x';\n" \
        >src/layout.ts
    mkdir web
    printf '<!doctype html>\n<html><body><p>A page</p></body></html>\n' >web/index.html
    printf 'p {\n  margin: 0;\n}\n' >web/shop.css
}

the_settings_of_typescript_hold_in_a_project() {
    project eslint
    "$repo/bin/agent-workflows" install typescript >/dev/null
    # typescript.md asks of tsconfig.json, then of eslint.config.js.
    block_of typescript json 1 >tsconfig.json
    block_of typescript js 1 >eslint.config.js
    cat >package.json <<JSON
{
  "name": "shop",
  "private": true,
  "type": "module",
  "devDependencies": {
    "@eslint-community/eslint-plugin-eslint-comments": "$eslint_comments",
    "@eslint/js": "$eslint_js",
    "@types/node": "$types_node",
    "eslint": "$eslint",
    "eslint-plugin-jsdoc": "$eslint_jsdoc",
    "prettier": "$prettier",
    "typescript": "$typescript",
    "typescript-eslint": "$typescript_eslint",
    "vitest": "$vitest"
  }
}
JSON
    echo "node_modules/" >.gitignore
    # Prettier takes what its configuration leaves open from an .editorconfig: these it may not.
    printf 'root = true\n\n[*]\nindent_style = tab\nmax_line_length = 80\nquote_type = single\n' \
        >.editorconfig
    npm install --no-audit --no-fund >"$work/install" 2>&1 \
        || fail "npm $(npm --version) did not install the tools: $(cat "$work/install")"
    mkdir src
    sources_of_typescript
    breaches_of_typescript

    npx --no -- prettier --check '**/*.{ts,js,css,html}' >"$work/layout" 2>&1 || true
    for expected in src/layout.ts web/index.html; do
        grep -q "^\[warn\] $expected$" "$work/layout" \
            || fail "$expected is not reported as laid out otherwise: $(cat "$work/layout")"
    done
    [ "$(grep -c '^\[warn\] [^ ]*$' "$work/layout")" = 2 ] \
        || fail "the layout is not what typescript.md says: $(cat "$work/layout")"

    # Each finding as `file:line: rule`, or `file:line: message` where it has no rule.
    cat >"$work/formatter.js" <<'JS'
import { relative } from "node:path";

export default (results) =>
  results
    .flatMap((result) =>
      result.messages.map(
        (message) =>
          `${relative(process.cwd(), result.filePath)}:${message.line}: ` +
          (message.ruleId ?? message.message),
      ),
    )
    .join("\n");
JS
    npx --no -- eslint --format "$work/formatter.js" >"$work/lints" 2>&1 || true
    for expected in "src/rules.ts:6: no-restricted-imports" \
        "src/rules.ts:10: no-restricted-imports" "src/rules.ts:12: no-restricted-syntax" \
        "src/rules.ts:14: jsdoc/require-jsdoc" "src/rules.ts:19: no-restricted-syntax" \
        "src/rules.ts:34: @typescript-eslint/switch-exhaustiveness-check" \
        "src/rules.ts:45: jsdoc/check-param-names" "src/rules.ts:50: no-restricted-syntax" \
        "src/rules.ts:51: no-console" "src/rules.ts:52: no-restricted-properties" \
        "src/rules.ts:53: @typescript-eslint/no-floating-promises" \
        "src/rules.ts:57: preserve-caught-error" \
        "src/rules.ts:62: @eslint-community/eslint-comments/require-description" \
        "src/rules.ts:65: @eslint-community/eslint-comments/no-use" \
        "src/rules.ts:67: Unused eslint-disable directive" \
        "src/kinds.ts:6: @typescript-eslint/consistent-type-imports" \
        "src/kinds.ts:8: no-restricted-syntax" "src/kinds.ts:12: jsdoc/require-jsdoc" \
        "src/kinds.ts:16: jsdoc/no-types" "src/kinds.ts:22: jsdoc/require-jsdoc" \
        "src/kinds.ts:28: jsdoc/require-jsdoc" "src/kinds.ts:39: no-restricted-properties" \
        "src/kinds.ts:40: no-restricted-properties" \
        "src/types.ts:28: @typescript-eslint/ban-ts-comment" \
        "src/empty.ts:1: jsdoc/require-description" "src/bare.ts:1: jsdoc/require-file-overview" \
        "src/plain.js:[^ ]*: .* was not found by the project service" \
        "src/long.ts:118: max-lines-per-function" "src/much.ts:12: max-statements" \
        "src/much.ts:73: complexity"; do
        grep -q "^$expected" "$work/lints" || fail "$expected goes unreported: $(cat "$work/lints")"
    done
    for unexpected in "src/long.ts:12:" "src/rules.ts:18: jsdoc" "src/kinds.ts:33: jsdoc"; do
        ! grep -q "^$unexpected" "$work/lints" \
            || fail "$unexpected is reported, within the rules: $(cat "$work/lints")"
    done
    ! grep -Eq "^src/(store|main)" "$work/lints" \
        || fail "the code within the rules is reported: $(cat "$work/lints")"
    ! grep -Eq "^(eslint|prettier).config.js" "$work/lints" \
        || fail "the configuration is reported: $(cat "$work/lints")"

    npx --no -- tsc --noEmit --pretty false >"$work/types" 2>&1 || true
    for expected in "src/types.ts(8,13): error TS1294" "src/types.ts(20,15): error TS1294" \
        "src/types.ts(30,5): error TS2578"; do
        grep -qF "$expected" "$work/types" || fail "$expected goes unreported: $(cat "$work/types")"
    done
    ! grep -Eq "^src/(store|main)" "$work/types" \
        || fail "the types within the rules are reported: $(cat "$work/types")"
    npx --no -- vitest run >"$work/tests" 2>&1 || fail "the test fails: $(cat "$work/tests")"
}

the_hook_part_of_typescript_runs_the_tools_when_code_is_committed() {
    project tsc
    "$repo/bin/agent-workflows" install typescript >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir "$work/npx-stub"
    printf '#!/bin/sh\necho "$*" >>"%s/calls"\n' "$work" >"$work/npx-stub/npx"
    chmod +x "$work/npx-stub/npx"
    echo "More." >>README.md
    git add README.md
    PATH="$work/npx-stub:$PATH" git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the tools ran without code: $(cat "$work/calls")"
    printf '%s\n' "--no -- prettier --check --log-level warn **/*.{ts,js,css,html}" \
        "--no -- eslint" "--no -- tsc --noEmit" >"$work/expected"
    for path in shop.ts eslint.config.js web/page.html web/shop.css package.json \
        package-lock.json sub/tsconfig.json; do
        mkdir -p "$(dirname "$path")"
        echo "// $path" >"$path"
        git add "$path"
        PATH="$work/npx-stub:$PATH" git commit -q -m "$path" \
            || fail "the commit of $path was refused"
        cmp -s "$work/calls" "$work/expected" \
            || fail "the tools ran for $path as: $(cat "$work/calls")"
        rm "$work/calls"
    done
}

an_install_with_php_brings_it() {
    project php
    "$repo/bin/agent-workflows" install php >/dev/null
    for path in php.md phpcs.xml phpstan.neon phpstan-rules.php PatternEndRule.php; do
        [ -f "dev/agent-workflows/$path" ] || fail "$path is missing"
    done
    [ -x .githooks/pre-commit.d/40-php ] || fail "the hook part of php is missing"
    grep -qx "module php" .agent-workflows || fail "the module is not recorded"
}

# A method `$1` of `$2` lines between its braces, ending its line of declaration in `$3`, which
# holds one statement.
method_of_lines() {
    printf '    /**\n     * Is long.\n     *\n     * @return list<int>\n     */\n'
    printf '    public function %s(): array%s\n    {\n        return [\n' "$1" "$3"
    awk -v n="$(($2 - 2))" 'BEGIN { for (i = 1; i <= n; i++) printf "            %d,\n", i }'
    printf '        ];\n    }\n'
}

# The sources of a project in PHP that keep the rules of php.md: a store with its document and its
# exception, the entry point, and a test with its shared fixtures.
sources_of_php() {
    cat >src/Store.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

/**
 * Keeps the documents of the shop.
 */
final class Store
{
    /** @var array<string, Document> */
    private array $documents = [];

    /**
     * Loads the document of `$id`.
     *
     * @throws StoreException if there is none
     */
    public function load(string $id): Document
    {
        return $this->documents[$id] ?? throw new StoreException("no document {$id}");
    }

    /**
     * Saves `$document`.
     */
    public function save(Document $document): void
    {
        $this->documents[$document->id] = $document;
    }

    private function count(): int
    {
        return count($this->documents);
    }

    /**
     * Whether the store holds nothing.
     */
    public function isEmpty(): bool
    {
        return $this->count() === 0;
    }
}
PHP
    cat >src/Document.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

/**
 * A document of the shop.
 */
final readonly class Document
{
    /**
     * Makes the document of `$id`.
     */
    public function __construct(public string $id)
    {
    }
}
PHP
    cat >src/StoreException.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use RuntimeException;

/**
 * Fails to load or save a document.
 */
final class StoreException extends RuntimeException
{
}
PHP
    cat >bin/shop.php <<'PHP'
<?php

declare(strict_types=1);

// Runs the shop.

require __DIR__ . '/../vendor/autoload.php';

use Shop\Store;

$store = new Store();
echo $store->isEmpty() ? 'empty' : 'full';
fwrite(STDERR, 'started');
exit(0);
PHP
    cat >tests/StoreFixtures.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop\Tests;

use Shop\Document;

/**
 * The shared fixtures of the tests of the store.
 */
final class StoreFixtures
{
    /**
     * A document of `$id`.
     */
    public static function document(string $id): Document
    {
        return new Document($id);
    }
}
PHP
    cat >tests/StoreTest.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop\Tests;

use PHPUnit\Framework\TestCase;
use Shop\Store;

/**
 * Tests the store.
 */
final class StoreTest extends TestCase
{
    public function testADocumentSavedIsLoadedAgain(): void
    {
        $store = new Store();
        $store->save(StoreFixtures::document('a'));
        self::assertSame('a', $store->load('a')->id, 'the document saved');
    }
}
PHP
}

# The sources of a project in PHP that break the rules of php.md, each where the settings test
# expects a finding.
breaches_of_php() {
    cat >src/Rules.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use Psr\Log\LoggerInterface;
use Exception;

class Rules
{
    public function undocumented(): int
    {
        return 1;
    }

    /**
     * Breaks rules.
     */
    public function bad(\DateTimeImmutable $when): string
    {
        global $config;
        # a comment of hash
        try {
            $this->undocumented();
        } catch (Exception $error) {
        }
        try {
            $this->undocumented();
        } catch (Exception) {
            // dropped on purpose
        }
        echo 'x';
        print_r([]);
        var_dump(1);
        fwrite(STDOUT, 'y');
        exit(1);
        return $when->format('Y');
    }

    private function hidden(): void
    {
    }
}
PHP
    cat >src/Catches.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use Exception;
use Throwable;

/**
 * Catches what it cannot.
 */
final class Catches
{
    /**
     * Runs.
     */
    public function run(): void
    {
        try {
            $this->run();
        } catch (Throwable $error) {
            throw new StoreException('failed', previous: $error);
        } catch (Exception $error) {
            throw new StoreException('failed', previous: $error);
        }
    }
}
PHP
    cat >src/Uses.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use Psr\Log\{LoggerInterface, LogLevel};
use Shop\Store;

/**
 * Imports otherwise, and is laid out otherwise.
 */
final class Uses
{
    /**
     * Makes a store.
     */
    public function make(LoggerInterface $logger): Store {
        $logger->log(LogLevel::INFO, 'made');
        return new Store();
    }
}
PHP
    cat >src/Throws.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use LogicException;

/**
 * Throws what it does not name, and names what it does not throw.
 */
final class Throws
{
    /**
     * Makes the object of `$store`.
     */
    public function __construct(private readonly Store $store)
    {
    }

    /**
     * The id of the document of `$id`.
     */
    public function idOf(string $id): string
    {
        return $this->store->load($id)->id;
    }

    /**
     * Names what it does not throw.
     *
     * @throws StoreException never
     */
    public function quiet(): int
    {
        return 1;
    }

    /**
     * Breaks an invariant, which needs no name.
     */
    public function broken(): never
    {
        throw new LogicException('broken');
    }
}
PHP
    cat >src/Partial.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

use Psr\Log;

/**
 * Imports a namespace, and fetches from a global.
 */
final class Partial
{
    /**
     * Logs.
     */
    public function log(Log\LoggerInterface $logger): void
    {
        $logger->info('logged');
        $GLOBALS['logged'] = true;
    }
}
PHP
    printf '<?php\n\ndeclare(strict_types=1);\n\nnamespace Shop;\n\ninterface Kinds\n{\n' \
        >src/Kinds.php
    printf '    public function name(): string;\n}\n' >>src/Kinds.php
    printf '<?php\n\ndeclare(strict_types=1);\n\nnamespace Shop;\n\nenum State: string\n{\n' \
        >src/State.php
    printf "    case Draft = 'draft';\n    case Published = 'published';\n}\n" >>src/State.php
    printf '<?php\n\nnamespace Shop;\n\n/**\n * Is loose.\n */\nfinal class Loose\n{\n}\n' \
        >src/Loose.php
    # A line of 101 characters.
    {
        printf '<?php\n\ndeclare(strict_types=1);\n\nnamespace Shop;\n\n/**\n * Is wide.\n */\n'
        printf 'final class Wide\n{\n    /**\n     * A text.\n     */\n'
        printf "    public const TEXT = '%s%s';\n}\n" \
            'a text that goes on and on, beyond the width of one hundred characters' ', on'
    } >src/Wide.php
    length=SlevomatCodingStandard.Functions.FunctionLength
    {
        printf '<?php\n\ndeclare(strict_types=1);\n\nnamespace Shop;\n\n/**\n * Is long.\n */\n'
        printf 'final class Long\n{\n'
        # Of 100 lines, which FunctionLength allows, of 101, which it reports, and of 101 again,
        # silenced at the end of its declaration.
        method_of_lines fits 100 ''
        echo
        method_of_lines long 101 ''
        echo
        method_of_lines older 101 \
            " // phpcs:ignore $length.FunctionLength -- older"
        # shellcheck disable=SC2016 # the code is written, not run, here
        printf '\n    /**\n     * Branches.\n     */\n    public function branches(int $n): int\n'
        printf '    {\n'
        awk 'BEGIN {
            for (i = 1; i <= 10; i++)
                printf "        if ($n === %d) {\n            return %d;\n        }\n", i, i + 1
        }'
        printf '        return 0;\n    }\n\n'
        cat <<'PHP'
    /**
     * Names the state.
     */
    public function name(State $state): string
    {
        return match ($state) {
            State::Draft => 'draft',
        };
    }

    /**
     * Silences without a reason.
     */
    public function silenced(): int
    {
        // @phpstan-ignore return.type
        return 'x';
    }

    /**
     * Silences what is not there.
     */
    public function needless(): int
    {
        return 1; // @phpstan-ignore return.type (no longer needed)
    }

    /**
     * Uses what PHP 8.5 brought, beyond the platform.
     *
     * @param list<int> $values
     */
    public function first(array $values): ?int
    {
        return array_first($values);
    }
}
PHP
    } >src/Long.php

    # Patterns whose end can match before a line break, from line 24 to 38 - on line 30 only the
    # second of the array -, then patterns within the rules, a silencing with its reason, and one
    # no longer needed, on line 53.
    cat >src/Patterns.php <<'PHP'
<?php

declare(strict_types=1);

namespace Shop;

/**
 * Checks values by patterns.
 */
final class Patterns
{
    private const string SLUG = '/^[a-z]+(?:-[a-z]+)*$/';

    private const string DIGITS = '\d+';

    /**
     * Matches `$value` by each pattern.
     *
     * @return list<mixed>
     */
    public function all(string $value): array
    {
        return [
            preg_match('/^[a-z]+$/', $value),
            preg_match(self::SLUG, $value),
            preg_match('#^' . self::DIGITS . '$#i', $value),
            preg_match(sprintf('/^%s$/', self::DIGITS), $value),
            preg_match('/^(a|b$)/', $value),
            preg_match('/^[a-z]+\Z/D', $value),
            preg_replace(['/a$/D', '/b$/'], '', $value),
            preg_replace_callback_array(['/a$/' => static fn (): string => ''], $value),
            preg_match(subject: $value, pattern: '{^x$}'),
            preg_match('/^ \d+ $ # the end /x', $value),
            preg_match('/^a#$/', $value),
            preg_match('/^\(?min\)?$/', $value),
            preg_match('/^[(?m)]+$/', $value),
            preg_match('/^\Q(?m)\E$/', $value),
            preg_match('/^[a[:b]$/', $value),
            preg_match('/^[a-z]+$/D', $value),
            preg_match('/^[a-z]+\z/', $value),
            preg_match('/^\d+$/m', $value),
            preg_match('/(?m)^\d+$/', $value),
            preg_match('/^\d+\$/', $value),
            preg_match('/^[$]+[^$][]$][[:alpha:]$][\Q]\E$]/', $value),
            preg_match('/^\Q$\E+\z/', $value),
            preg_match('/^\d+(?# ends in $ )\z/', $value),
            preg_match("/^ \\d+ # costs \$5\n\\z/x", $value),
            preg_match("/(?x)^ \\d+ # costs \$5\n\\z/", $value),
            preg_quote('a$/'),
            // @phpstan-ignore regexp.endOfValue (a line break at its end is allowed here)
            preg_match('/^[a-z]+$/', $value),
            // @phpstan-ignore regexp.endOfValue (no longer needed)
            preg_match('/^[a-z]+$/D', $value),
        ];
    }
}
PHP
}

the_settings_of_php_hold_in_a_project() {
    project phpstan
    "$repo/bin/agent-workflows" install php >/dev/null
    # php.md asks of phpcs.xml, of phpstan.neon, then of phpunit.xml.
    block_of php xml 1 >phpcs.xml
    block_of php neon 1 >phpstan.neon
    block_of php xml 2 >phpunit.xml
    cat >composer.json <<JSON
{
    "name": "example/shop",
    "type": "project",
    "require": {
        "php": ">=8.4",
        "psr/log": "$psr_log"
    },
    "require-dev": {
        "phpstan/phpstan": "$phpstan",
        "phpstan/phpstan-strict-rules": "$phpstan_strict_rules",
        "phpunit/phpunit": "$phpunit",
        "slevomat/coding-standard": "$slevomat",
        "spaze/phpstan-disallowed-calls": "$phpstan_disallowed_calls",
        "squizlabs/php_codesniffer": "$php_codesniffer"
    },
    "autoload": {
        "psr-4": { "Shop\\\\": "src/" }
    },
    "autoload-dev": {
        "psr-4": { "Shop\\\\Tests\\\\": "tests/" }
    },
    "config": {
        "platform": { "php": "8.4.1" },
        "allow-plugins": { "dealerdirect/phpcodesniffer-composer-installer": true }
    }
}
JSON
    echo "vendor/" >.gitignore
    composer install --quiet --no-interaction --no-progress
    mkdir bin src tests
    sources_of_php
    breaches_of_php

    vendor/bin/phpcs -q -s --report=emacs --basepath=. >"$work/sniffs" 2>&1 || true
    for expected in "src/Rules.php:7:.*(SlevomatCodingStandard.Namespaces.UnusedUses" \
        "src/Rules.php:8:.*(SlevomatCodingStandard.Namespaces.AlphabeticallySortedUses" \
        "src/Rules.php:10:.*(PEAR.Commenting.ClassComment.Missing)" \
        "src/Rules.php:12:.*(Squiz.Commenting.FunctionComment.Missing)" \
        "src/Rules.php:20:.*(SlevomatCodingStandard.Namespaces.ReferenceUsedNamesOnly" \
        "src/Rules.php:22:.*(Squiz.PHP.GlobalKeyword" \
        "src/Rules.php:23:.*(PEAR.Commenting.InlineComment" \
        "src/Rules.php:26:.*(Generic.CodeAnalysis.EmptyStatement" \
        "src/Rules.php:30:.*(Generic.CodeAnalysis.EmptyStatement" \
        "src/Wide.php:15:.*contains 101 characters (Generic.Files.LineLength" \
        "src/Catches.php:24:.*(SlevomatCodingStandard.Exceptions.DeadCatch" \
        "src/Uses.php:7:.*(SlevomatCodingStandard.Namespaces.DisallowGroupUse" \
        "src/Partial.php:17:.*(SlevomatCodingStandard.Namespaces.ReferenceUsedNamesOnly" \
        "src/Uses.php:8:.*(SlevomatCodingStandard.Namespaces.UseFromSameNamespace" \
        "src/Uses.php:18:.*(Squiz.Functions.MultiLineFunctionDeclaration.BraceOnSameLine" \
        "src/Kinds.php:7:.*(PEAR.Commenting.ClassComment.Missing)" \
        "src/Kinds.php:9:.*(Squiz.Commenting.FunctionComment.Missing)" \
        "src/State.php:7:.*(PEAR.Commenting.ClassComment.Missing)" \
        "src/Loose.php:1:.*(SlevomatCodingStandard.TypeHints.DeclareStrictTypes" \
        "src/Long.php:126:.*(SlevomatCodingStandard.Functions.FunctionLength" \
        "src/Long.php:344:.*(Generic.Metrics.CyclomaticComplexity"; do
        grep -q "^$expected" "$work/sniffs" \
            || fail "$expected goes unreported: $(cat "$work/sniffs")"
    done
    for unexpected in "src/Rules.php:41:" "src/Long.php:17:" "src/Long.php:236:"; do
        ! grep -q "^$unexpected" "$work/sniffs" \
            || fail "$unexpected is reported, within the rules: $(cat "$work/sniffs")"
    done
    ! grep -Eq "^(src/(Store|Document)|bin/|tests/)" "$work/sniffs" \
        || fail "the code within the rules is reported: $(cat "$work/sniffs")"

    vendor/bin/phpstan analyse --no-progress --error-format=raw >"$work/analysis" 2>&1 || true
    for expected in "src/Rules.php:33:.*disallowed.entryPoint" \
        "src/Rules.php:34:.*disallowed.entryPoint" "src/Rules.php:35:.*disallowed.entryPoint" \
        "src/Rules.php:36:.*disallowed.entryPoint" "src/Rules.php:37:.*disallowed.entryPoint" \
        "src/Rules.php:41:.*method.unused" "src/Partial.php:20:.*disallowed.variable" \
        "src/Throws.php:26:.*missingType.checkedException" "src/Throws.php:34:.*throws.unusedType" \
        "src/Long.php:.*match.unhandled" \
        "src/Long.php:.*ignore.noComment" "src/Long.php:.*ignore.unmatchedIdentifier" \
        "src/Long.php:.*array_first not found"; do
        grep -q "/$expected" "$work/analysis" \
            || fail "$expected goes unreported: $(cat "$work/analysis")"
    done
    ! grep -Eq "/(src/(Store|Document)|bin/|tests/)" "$work/analysis" \
        || fail "the code within the rules is reported: $(cat "$work/analysis")"
    ! grep -q "/src/Throws.php:4[0-9]:" "$work/analysis" \
        || fail "a broken invariant must be named: $(cat "$work/analysis")"
    for line in 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38; do
        grep -q "/src/Patterns.php:$line:.*regexp.endOfValue" "$work/analysis" \
            || fail "the pattern of line $line goes unreported: $(cat "$work/analysis")"
    done
    [ "$(grep -c "/src/Patterns.php:30:" "$work/analysis")" = 1 ] \
        || fail "a pattern of the array within the rules is reported: $(cat "$work/analysis")"
    grep -qF "/src/Patterns.php:30:The pattern /b\$/ " "$work/analysis" \
        || fail "the pattern of the array is not the one reported: $(cat "$work/analysis")"
    grep -q "/src/Patterns.php:53:.*ignore.unmatchedIdentifier" "$work/analysis" \
        || fail "a silencing no longer needed goes unreported: $(cat "$work/analysis")"
    ! grep -Eq "/src/Patterns.php:(39|4[0-9]|5[0-2]):" "$work/analysis" \
        || fail "a pattern within the rules is reported: $(cat "$work/analysis")"
    vendor/bin/phpunit >"$work/tests" 2>&1 || fail "the test fails: $(cat "$work/tests")"

    # The rule of PHPStan and its configuration are PHP code, kept to the rules of php.md.
    set -- dev/agent-workflows/PatternEndRule.php dev/agent-workflows/phpstan-rules.php
    vendor/bin/phpcs -q -s --standard=dev/agent-workflows/phpcs.xml "$@" >"$work/sniffs" 2>&1 \
        || fail "the PHP of php breaks php.md: $(cat "$work/sniffs")"
    vendor/bin/phpstan analyse --no-progress "$@" >"$work/analysis" 2>&1 \
        || fail "the PHP of php breaks php.md: $(cat "$work/analysis")"
}

the_hook_part_of_php_runs_the_tools_when_code_is_committed() {
    project phpcs
    "$repo/bin/agent-workflows" install php >/dev/null
    echo "vendor/" >.gitignore
    git add -A
    git commit -q --no-verify -m install
    mkdir -p vendor/bin
    for tool in phpcs phpstan; do
        printf '#!/bin/sh\necho "%s $*" >>"%s/calls"\n' "$tool" "$work" >"vendor/bin/$tool"
        chmod +x "vendor/bin/$tool"
    done
    echo "More." >>README.md
    git add README.md
    git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the tools ran without code: $(cat "$work/calls")"
    printf '%s\n' "phpcs -q" "phpstan analyse --no-progress" >"$work/expected"
    for path in src/Shop.php composer.json composer.lock phpcs.xml phpstan.neon sub/phpstan.neon; do
        mkdir -p "$(dirname "$path")"
        echo "// $path" >"$path"
        git add "$path"
        git commit -q -m "$path" || fail "the commit of $path was refused"
        cmp -s "$work/calls" "$work/expected" \
            || fail "the tools ran for $path as: $(cat "$work/calls")"
        rm "$work/calls"
    done
}

an_install_with_twig_brings_it() {
    project twig
    "$repo/bin/agent-workflows" install php twig >/dev/null
    for path in twig.md twig-cs-fixer.php LineLengthRule.php; do
        [ -f "dev/agent-workflows/$path" ] || fail "$path is missing"
    done
    [ -x .githooks/pre-commit.d/40-twig ] || fail "the hook part of twig is missing"
    grep -qx "module twig" .agent-workflows || fail "the module is not recorded"
}

# A line of `$1` characters, the letter `$2` repeated inside a paragraph.
line_of() {
    awk -v n="$(($1 - 7))" -v letter="$2" \
        'BEGIN { printf "<p>"; for (i = 1; i <= n; i++) printf "%s", letter; print "</p>" }'
}

# The templates of a project that keep the rules of twig.md, and one that breaks them, each rule on
# a line of its own, where the settings test expects it.
templates_of_twig() {
    mkdir -p templates/shop
    {
        cat <<'TWIG'
{# The page of a document: its title, its lines and a link back to the list. #}
{% extends 'base.html.twig' %}

{% block body %}
    <h1>{{ document.title|upper }}</h1>
    {% for line in document.lines %}
        <p>{{ line }}</p>
    {% endfor %}
    <a href="{{ path('documents', {page: 1}) }}">{% trans %}back{% endtrans %}</a>
    {# twig-cs-fixer-disable-next-line ForbiddenFilter -- escaped by Shop\Page #}
    {{ document.body|raw }}
    {# twig-cs-fixer-disable-next-line ForbiddenBlock -- the title goes into a script #}
    <script>{% autoescape 'js' %}const title = '{{ document.title }}';{% endautoescape %}</script>
TWIG
        line_of 100 ä
        echo "{% endblock %}"
    } >templates/shop/page.html.twig
    {
        echo "{# Breaks the rules. #}"
        echo "<p>{{title}}</p>"
        line_of 101 ä
        echo "{{ dump(title) }}"
        echo "{% dump title %}"
        echo "{{ title|raw }}{% autoescape false %}{{ title }}{% endautoescape %}"
        echo "$(line_of 101 a) {# twig-cs-fixer-disable-line LineLength -- an address #}"
        awk 'BEGIN { printf "{#"; for (i = 1; i <= 25; i++) printf " word"; print " #}" }'
        # A string of several lines: its first line too long, then two that together would be.
        awk -v quote="'" 'BEGIN { printf "{%% set intro = %s", quote
            for (i = 1; i <= 85; i++) printf "b"; print ""; print "end" quote " %}"
            printf "{%% set outro = %s", quote; for (i = 1; i <= 60; i++) printf "c"; print ""
            for (i = 1; i <= 60; i++) printf "c"; print quote " %}" }'
    } >templates/rules.html.twig
    printf '{# Uses a tag no package brings. #}\n{%% shop %%}\n' >templates/unknown.html.twig
}

the_settings_of_twig_hold_in_a_project() {
    project twigcs
    "$repo/bin/agent-workflows" install php twig >/dev/null
    # twig.md asks of .twig-cs-fixer.php; PHPStan is given the paths of twig alone.
    block_of twig php 1 >.twig-cs-fixer.php
    printf 'includes:\n    - dev/agent-workflows/phpstan.neon\n' >phpstan.neon
    cat >composer.json <<JSON
{
    "name": "example/shop",
    "type": "project",
    "require": {
        "php": ">=8.4",
        "twig/twig": "$twig"
    },
    "require-dev": {
        "phpstan/phpstan": "$phpstan",
        "phpstan/phpstan-strict-rules": "$phpstan_strict_rules",
        "slevomat/coding-standard": "$slevomat",
        "spaze/phpstan-disallowed-calls": "$phpstan_disallowed_calls",
        "squizlabs/php_codesniffer": "$php_codesniffer",
        "symfony/twig-bridge": "$twig_bridge",
        "vincentlanglet/twig-cs-fixer": "$twig_cs_fixer"
    },
    "config": {
        "platform": { "php": "8.4.1" },
        "allow-plugins": { "dealerdirect/phpcodesniffer-composer-installer": true }
    }
}
JSON
    echo "vendor/" >.gitignore
    composer install --quiet --no-interaction --no-progress
    templates_of_twig

    # The rule and the configurations are PHP code, kept to the rules of php.md.
    set -- dev/agent-workflows/LineLengthRule.php dev/agent-workflows/twig-cs-fixer.php \
        .twig-cs-fixer.php
    vendor/bin/phpcs -q -s --standard=dev/agent-workflows/phpcs.xml "$@" >"$work/sniffs" 2>&1 \
        || fail "the PHP of twig breaks php.md: $(cat "$work/sniffs")"
    vendor/bin/phpstan analyse --no-progress "$@" >"$work/analysis" 2>&1 \
        || fail "the PHP of twig breaks php.md: $(cat "$work/analysis")"

    vendor/bin/twig-cs-fixer lint --report github >"$work/findings" 2>&1 || true
    rules=./templates/rules.html.twig
    for expected in "$rules,line=2,col=4::Expecting 1 whitespace after \"{{\"" \
        "$rules,line=3,.*::The line holds 101 characters, more than 100." \
        "$rules,line=4::Function \"dump\" is not allowed." \
        "$rules,line=5::Block \"dump\" is not allowed." \
        "$rules,line=6::Filter \"raw\" is not allowed." \
        "$rules,line=6::Block \"autoescape\" is not allowed." \
        "$rules,line=8,.*::The line holds 130 characters, more than 100." \
        "$rules,line=9,.*::The line holds 101 characters, more than 100." \
        "./templates/unknown.html.twig,line=2::File is invalid: Unknown \"shop\" tag."; do
        grep -q "^::error file=$expected" "$work/findings" \
            || fail "$expected goes unreported: $(cat "$work/findings")"
    done
    ! grep -q "^::error file=$rules,line=7," "$work/findings" \
        || fail "a silenced line is reported: $(cat "$work/findings")"
    ! grep -Eq "^::error file=$rules,line=1[0-2]," "$work/findings" \
        || fail "a line within 100 characters is reported: $(cat "$work/findings")"
    ! grep -q "page.html.twig" "$work/findings" \
        || fail "the template within the rules is reported: $(cat "$work/findings")"
    [ ! -e .twig-cs-fixer.cache ] || fail "Twig-CS-Fixer keeps a cache"

    vendor/bin/twig-cs-fixer fix "$rules" >/dev/null 2>&1 || true
    grep -qxF "<p>{{ title }}</p>" "$rules" || fail "fix does not lay out: $(sed -n 2p "$rules")"
}

the_hook_part_of_twig_runs_the_tool_when_a_template_is_committed() {
    project twighook
    "$repo/bin/agent-workflows" install php twig >/dev/null
    echo "vendor/" >.gitignore
    git add -A
    git commit -q --no-verify -m install
    mkdir -p vendor/bin
    for tool in phpcs phpstan twig-cs-fixer; do
        printf '#!/bin/sh\necho "%s $*" >>"%s/calls"\n' "$tool" "$work" >"vendor/bin/$tool"
        chmod +x "vendor/bin/$tool"
    done
    echo "More." >>README.md
    git add README.md
    git commit -q -m prose || fail "the commit was refused"
    [ ! -e "$work/calls" ] || fail "the tool ran without a template: $(cat "$work/calls")"
    for path in templates/page.html.twig .twig-cs-fixer.php sub/.twig-cs-fixer.php composer.json \
        composer.lock; do
        mkdir -p "$(dirname "$path")"
        echo "{# $path #}" >"$path"
        git add "$path"
        git commit -q -m "$path" || fail "the commit of $path was refused"
        grep -qx "twig-cs-fixer lint" "$work/calls" \
            || fail "the tool did not run for $path: $(cat "$work/calls")"
        rm "$work/calls"
    done
}

a_path_with_a_space_or_an_umlaut_is_checked_whole() {
    project paths
    "$repo/bin/agent-workflows" install >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir docs
    long=$(awk 'BEGIN { for (i = 1; i <= 30; i++) printf "word " }')
    for path in "docs/my notes.md" "docs/Übersicht.md"; do
        printf '# Notes\n\n%s\n' "$long" >"$path"
        scripts/wrapping.sh 2>"$work/found" || true
        grep -qxF "$path:3: 150 characters" "$work/found" \
            || fail "an untracked $path is not checked: $(cat "$work/found")"
        git add "$path"
        ! git commit -q -m "$path" 2>"$work/refusal" || fail "$path was committed"
        grep -qxF "$path:3: 150 characters" "$work/refusal" || fail "$(cat "$work/refusal")"
        printf '# Notes\n\nShort.\n' >"$path"
        git add "$path"
        git commit -q -m "$path" || fail "the commit of $path was refused"
        printf '%s\n' "$long" >>"$path"
        scripts/wrapping.sh 2>"$work/found" || true
        grep -qxF "$path:4: 150 characters" "$work/found" \
            || fail "a change of $path is not checked: $(cat "$work/found")"
        git checkout -q -- "$path"
    done
}

the_wrapping_check_takes_a_script_by_its_first_line() {
    project scripts
    "$repo/bin/agent-workflows" install >/dev/null
    mkdir tools bin data
    printf '#!/bin/sh\n# Short.\n' >tools/release
    git add -A
    git commit -q --no-verify -m install
    # A tracked script is checked by the lines it changes, the others whole.
    long=$(awk 'BEGIN { printf "#"; for (i = 1; i <= 25; i++) printf " word"; print " " }')
    set -- tools/release x.bash bin/run .githooks/pre-commit.d/50-checks
    for path; do
        printf '#!/bin/sh\n%s\n' "$long" >"$path"
    done
    printf 'Notes.\n%s\n' "$long" >data/notes
    # A program of the user's for diffs changes nothing.
    git config diff.external true
    scripts/wrapping.sh 2>"$work/found" || true
    for path; do
        grep -qxF "$path:2: 127 characters" "$work/found" \
            || fail "$path is not checked: $(cat "$work/found")"
    done
    ! grep -q "^data/notes" "$work/found" \
        || fail "a file without #! is checked: $(cat "$work/found")"
    ! (cd tools && ../scripts/wrapping.sh release 2>/dev/null) \
        || fail "release, given in tools/, passed"
    scripts/wrapping.sh data/notes || fail "data/notes, given, is checked"
}

the_wrapping_check_knows_the_comments_of_php_neon_and_awk() {
    project comments
    "$repo/bin/agent-workflows" install >/dev/null
    long=$(awk 'BEGIN { for (i = 1; i <= 25; i++) printf " word"; print "" }')
    # shellcheck disable=SC2016 # the code is written, not run, here
    printf '<?php\n\n/**\n *%s\n */\n//%s\n$code = 1;\n' "$long" "$long" >shop.php
    printf '#%s\nparameters:\n' "$long" >phpstan.neon
    printf '#%s\nBEGIN { }\n' "$long" >check.awk
    scripts/wrapping.sh shop.php phpstan.neon check.awk 2>"$work/found" || true
    for expected in "shop.php:4: 127 characters" "shop.php:6: 127 characters" \
        "phpstan.neon:1: 126 characters" "check.awk:1: 126 characters"; do
        grep -qxF "$expected" "$work/found" || fail "$expected is not found: $(cat "$work/found")"
    done
}

the_wrapping_check_passes_over_files_marked_vendored() {
    project vendored
    "$repo/bin/agent-workflows" install >/dev/null
    git add -A
    git commit -q --no-verify -m install
    mkdir -p vendor lib
    long=$(awk 'BEGIN { printf "/*"; for (i = 1; i <= 25; i++) printf " word"; print " */" }')
    for path in vendor/qr.js lib/qr.js lib/own.js lib/kept.js; do
        printf '%s\nvar a = 1;\n' "$long" >"$path"
    done
    # Of the files under lib/, own.js and kept.js are the project's, marked otherwise after lib/**.
    printf '%s\n' 'vendor/** linguist-vendored' 'lib/** linguist-vendored=true' \
        'lib/own.js -linguist-vendored' 'lib/kept.js linguist-vendored=false' >.gitattributes
    scripts/wrapping.sh 2>"$work/found" || true
    for path in lib/own.js lib/kept.js; do
        grep -qxF "$path:1: 130 characters" "$work/found" \
            || fail "an untracked $path is not checked: $(cat "$work/found")"
    done
    ! grep -q "qr.js" "$work/found" || fail "a vendored file is checked: $(cat "$work/found")"
    scripts/wrapping.sh vendor/qr.js lib/qr.js || fail "vendored files, given, are checked"
    ! scripts/wrapping.sh lib/own.js 2>/dev/null || fail "lib/own.js, given, passed"
    ! scripts/wrapping.sh lib/kept.js 2>/dev/null || fail "lib/kept.js, given, passed"
    git add .gitattributes vendor/qr.js lib/qr.js
    git commit -q -m vendored 2>"$work/refusal" || fail "$(cat "$work/refusal")"
    : >.gitattributes
    ! scripts/wrapping.sh vendor/qr.js 2>/dev/null || fail "vendor/qr.js, no longer marked, passed"
}

a_commit_that_only_deletes_calls_no_check_without_paths() {
    project deletion
    "$repo/bin/agent-workflows" install rust shell >/dev/null
    mkdir docs "$work/deletion-stub"
    printf '#!/bin/sh\n' >"$work/deletion-stub/cargo"
    chmod +x "$work/deletion-stub/cargo"
    printf '# Notes\n\nShort.\n' >docs/notes.md
    # shellcheck disable=SC2016 # the script is written, not run, here
    printf '#!/bin/sh\necho $1\n' >unquoted.sh
    printf 'use std::fmt;\n\nuse std::io;\n' >split.rs
    echo "fn gone() {}" >gone.rs
    git add -A
    git commit -q --no-verify -m files
    # What a check would find if it were called without paths, and checked everything.
    awk 'BEGIN { for (i = 1; i <= 30; i++) printf "word "; print "" }' >>docs/notes.md
    git rm -q gone.rs
    PATH="$work/deletion-stub:$PATH" git commit -q -m deletion 2>"$work/refusal" \
        || fail "a commit that only deletes was refused: $(cat "$work/refusal")"
}

run an_install_writes_core_and_records_it
run the_size_of_the_rulebook_is_shown_and_compared_with_a_revision
run the_limits_of_the_managed_documents_hold
run an_install_with_issues_brings_them
run a_comment_naming_an_issue_is_refused
run an_unknown_module_is_refused
run a_second_install_is_refused
run an_update_without_changes_changes_nothing
run an_update_brings_a_changed_source_and_deletes_what_is_gone
run an_update_refuses_while_a_managed_file_is_edited
run the_hook_refuses_a_commit_while_a_managed_file_is_edited
run a_module_must_be_named_as_one
run two_modules_may_not_bring_the_same_file
run a_clone_brings_no_file_git_ignores_and_a_copy_without_git_every_file
run an_update_from_a_clone_deletes_the_files_git_ignores
run an_update_lets_a_file_be_missing_that_it_deletes_anyway
run the_check_of_managed_files_takes_the_paths_given
run an_install_refuses_to_run_in_agent_workflows_itself
run an_install_from_a_subdirectory_writes_at_the_top
run an_install_replaces_a_committed_file_and_names_it
run an_install_refuses_to_replace_what_is_not_committed
run an_update_takes_no_arguments_and_needs_an_install
run an_add_brings_a_module_to_a_project_set_up
run an_add_leaves_the_hooks_as_the_project_has_them
run an_add_refuses_a_module_that_brings_a_file_of_one_recorded
run an_add_brings_the_other_modules_up_to_date_too
run an_add_refuses_a_module_unknown_or_chosen_already
run an_add_refuses_while_a_managed_file_is_edited
run an_add_refuses_to_replace_what_is_not_committed
run a_remove_deletes_the_files_of_the_module
run a_remove_takes_several_modules_and_keeps_the_others
run an_empty_name_is_no_module_to_add_or_remove
run a_remove_may_take_every_module
run a_remove_refuses_a_module_not_chosen
run an_add_and_a_remove_take_modules_and_need_an_install
run the_hook_runs_the_parts_of_the_project_in_order_and_stops_at_a_failure
run the_hook_refuses_a_part_that_is_not_executable
run the_areas_of_issues_are_the_projects
run a_path_with_a_space_or_an_umlaut_is_checked_whole
run the_wrapping_check_takes_a_script_by_its_first_line
run the_wrapping_check_knows_the_comments_of_php_neon_and_awk
run the_wrapping_check_passes_over_files_marked_vendored
run a_commit_that_only_deletes_calls_no_check_without_paths
run an_install_with_python_brings_it
run the_ruff_settings_of_python_hold_in_a_project
run the_hook_part_of_python_runs_the_tools_when_code_is_committed
run an_install_with_rust_brings_it
run the_tuple_bindings_are_read_past_literals_and_by_characters
run the_width_of_code_is_checked_where_rustfmt_leaves_it
run a_member_given_a_reach_of_its_own_is_found
run the_types_of_many_methods_are_listed_for_the_review
run the_settings_of_rust_hold_in_a_project
run the_hook_part_of_rust_runs_the_tools_and_the_scripts
run an_install_with_go_brings_it
run the_settings_of_go_hold_in_a_project
run the_hook_part_of_go_runs_the_linter_when_code_is_committed
run an_install_with_shell_brings_it
run the_check_of_shell_takes_the_shell_scripts_alone
run the_layout_of_shell_scripts_is_that_of_shell_md
run a_script_is_checked_with_what_it_sources
run the_hook_part_of_shell_refuses_a_script_with_a_finding
run an_install_with_typescript_brings_it
run the_settings_of_typescript_hold_in_a_project
run the_hook_part_of_typescript_runs_the_tools_when_code_is_committed
run an_install_with_php_brings_it
run the_settings_of_php_hold_in_a_project
run the_hook_part_of_php_runs_the_tools_when_code_is_committed
run an_install_with_twig_brings_it
run the_settings_of_twig_hold_in_a_project
run the_hook_part_of_twig_runs_the_tool_when_a_template_is_committed
exit "$failed"
