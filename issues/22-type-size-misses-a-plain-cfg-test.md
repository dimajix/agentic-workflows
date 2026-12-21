# 22 — type-size.sh counts the methods of an impl guarded by a plain cfg(test)

**Status:** done
**Type:** bug
**Priority:** medium
**Area:** Tooling and process
**Summary:** The `scripts/type-size.sh` of the module `rust` does not take `#[cfg(test)]` for a guard, so an `impl` at the top of a file that is guarded so is counted with the code, and a type lists the methods of its tests too.

## The problem

`scripts/type-size.sh` leaves out code of tests, among it an item guarded by a `cfg` that names
`test`. It finds the guard by the pattern

```awk
/^#\[cfg\(.*[(, ]test[,)]/
```

The `(` after `cfg` is taken by `\(`, and `[(, ]` asks for one more character before `test`. A
plain `#[cfg(test)]` has none, so the pattern matches only a `cfg` that names `test` inside another
predicate, such as `#[cfg(all(test, feature = "x"))]`.

Tried on 2026-12-21: a file with

```rust
struct D;
#[cfg(test)]
impl D {
    pub fn t1(&self) {}
    // ... up to t30
}
```

is listed by `scripts/type-size.sh --all` as `  30  D`.

A `mod tests { … }` hides the fault: its line `mod tests {` ends the `impl` before it, and the
functions inside are indented by more than one level, so none is counted as a method. The test
`the_types_of_many_methods_are_listed_for_the_review` guards only such a module, and passes.

## Why it matters

The listing serves the review of the principle *A large type orchestrates its parts*. A type with
an `impl` of helpers for its tests is listed with more methods than it has, or listed at all, and
the review looks at a type that is not large.

## Considerations

*   **Make the character before `test` optional:** `/^#\[cfg\((.*[(, ])?test[,)]/`. It matches
    `#[cfg(test)]` and every form the pattern matched before, and nothing else.
*   **Take the version of a neighbouring project,** which matches `#[cfg(test)]` exactly. It knows
    no `cfg(all(test, …))`, no header broken by rustfmt, no nested generics and no file git does
    not track yet. Not proposed.
*   `#[cfg(not(test))]` names `test` too, and is left out as the head of the script says. Whether
    it should be is not part of this issue.

## Done when

An `impl` guarded by `#[cfg(test)]` is not counted, the test holds it, and the tests and the checks
of AGENTS.md pass.

## History

**2026-12-21.** Opened at the maintainer's request, found while comparing the script with the
version of a neighbouring project, whose fault (it stopped counting after the first block of tests)
this script does not have.

**2026-12-21.** The character before `test` made optional, as proposed. The test of `type-size.sh`
guards an `impl` of `Big` by `#[cfg(test)]`; it fails with the pattern before and passes with the
new one.

**2026-12-21.** The review found that a guarded item ended at the next `}` at the start of a line,
unless its first line ended in `;` or `}`. An item of several lines that ends otherwise, such as a
`const` of an array ending in `];`, a tuple struct ending in `);` or a `const` broken after `=`, ran
on through the `impl` after it, whose methods went uncounted. Before, only a `cfg(all(test, …))`
reached this; with the pattern fixed, every plain `#[cfg(test)]` does. At the maintainer's request,
fixed on this branch. A second review showed that a first fix, which ended the skip at the next
line beginning an item, took the `)]` of an attribute rustfmt breaks over lines for the first line
of the item, so that the guarded `impl` after it was counted, and that no skip is needed at all.
Now a guarded item begins at the first line after its guard that begins with a letter, and clears
the owner there: nothing in the item is counted, since only the header of an `impl` gives the
methods below it an owner. The test guards an `impl` behind a broken `#[expect(` and a `const` of
an array by `cfg(all(test, unix))`; it fails with the script before and passes with the new one.
