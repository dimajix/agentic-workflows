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
# or later with golangci-lint 2.11 or later for those of the module go, and ShellCheck 0.11 or later
# with shfmt 3.7 or later for the module shell.
ruff=ruff@0.14.3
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
    uvx --quiet "$ruff" check --output-format concise . >"$work/lints" || true
    grep -q "^src/shop/store.py:.* TID251 " "$work/lints" \
        || fail "a ban of ruff.toml does not hold: $(cat "$work/lints")"
    ! grep -q "^src/shop/cli.py:" "$work/lints" \
        || fail "the exception of the entry point does not hold: $(cat "$work/lints")"
    ! grep -q "^tests/" "$work/lints" \
        || fail "the exception of the tests does not hold: $(cat "$work/lints")"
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
    for path in scripts/import-blocks.sh scripts/tuple-bindings.sh \
        .githooks/pre-commit.d/40-rust; do
        [ -x "$path" ] || fail "$path is missing or not executable"
    done
    grep -qx "module rust" .agent-workflows || fail "the module is not recorded"
}

# The block of TOML number `$1` of `rust.md`: 1 is what it asks of the `Cargo.toml` of a workspace,
# 2 what it asks of `clippy.toml`, 3 what it asks of `rustfmt.toml`.
toml_of_rust() {
    awk -v wanted="$1" '/^```toml$/ { n++; inside = n == wanted; next } /^```$/ { inside = 0 }
        inside' "$repo/managed/rust/dev/agent-workflows/rust.md"
}

the_settings_of_rust_hold_in_a_project() {
    project settings
    "$repo/bin/agent-workflows" install rust >/dev/null
    mkdir -p shop/src shop/tests shop/examples
    {
        printf '[workspace]\nmembers = ["shop"]\nresolver = "3"\n\n'
        toml_of_rust 1
    } >Cargo.toml
    toml_of_rust 2 >clippy.toml
    toml_of_rust 3 >rustfmt.toml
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
RUST
    cargo fmt --all --check >"$work/layout" 2>&1 \
        || fail "rustfmt lays out otherwise: $(cat "$work/layout")"
    CARGO_TARGET_DIR="$work/target" cargo clippy --offline --workspace --all-targets --quiet \
        --message-format short >"$work/lints" 2>&1 || true
    grep -q "shop/src/lib.rs:5:.*absolute_paths\|shop/src/lib.rs:5:.*bringing this path" \
        "$work/lints" || fail "a path of three segments goes unreported: $(cat "$work/lints")"
    grep -q "shop/src/lib.rs:8:.*missing documentation" "$work/lints" \
        || fail "a public function without a doc comment goes unreported: $(cat "$work/lints")"
    grep -q "shop/tests/it.rs:1:.*missing documentation for the crate" "$work/lints" \
        || fail "an integration test without //! goes unreported: $(cat "$work/lints")"
    ! grep -q "shop/src/lib.rs:\(1[2-9]\|2[0-9]\):" "$work/lints" \
        || fail "the test may not unwrap, print or call by its module: $(cat "$work/lints")"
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

# The configuration of golangci-lint that `go.md` asks of a project, for the module
# `example.com/shop`.
yaml_of_go() {
    awk '/^```yaml$/ { inside = 1; next } /^```$/ { inside = 0 } inside' \
        "$repo/managed/go/dev/agent-workflows/go.md" | sed 's|<module>|example.com/shop|'
}

the_settings_of_go_hold_in_a_project() {
    project golangci
    "$repo/bin/agent-workflows" install go >/dev/null
    yaml_of_go >.golangci.yml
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
        "bans.go:15:.*global logger.*(sloglint)" \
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
    ! grep -v "^store/layout.go:" "$work/lints" | grep -q "(golines)\|(gci)\|(gofmt)" \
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
run a_path_with_a_space_or_an_umlaut_is_checked_whole
run the_wrapping_check_takes_a_script_by_its_first_line
run a_commit_that_only_deletes_calls_no_check_without_paths
run an_install_with_python_brings_it
run the_ruff_settings_of_python_hold_in_a_project
run the_hook_part_of_python_runs_the_tools_when_code_is_committed
run an_install_with_rust_brings_it
run the_settings_of_rust_hold_in_a_project
run the_hook_part_of_rust_runs_the_tools_and_the_scripts
run an_install_with_go_brings_it
run the_settings_of_go_hold_in_a_project
run the_hook_part_of_go_runs_the_linter_when_code_is_committed
run an_install_with_shell_brings_it
run the_check_of_shell_takes_the_shell_scripts_alone
run the_layout_of_shell_scripts_is_that_of_shell_md
run the_hook_part_of_shell_refuses_a_script_with_a_finding
exit "$failed"
