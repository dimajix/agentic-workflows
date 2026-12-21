# 21 — Composer refuses the Twig the tests pin, and fails the test of twig

**Status:** done
**Type:** bug
**Priority:** high
**Area:** Testing
**Summary:** The tests pin `twig/twig` 3.31.1, which four security advisories published on 2026-12-21 affect, and Composer refuses to install a version an advisory affects, so the test `the_settings_of_twig_hold_in_a_project` fails since that day.

## The problem

The test `the_settings_of_twig_hold_in_a_project` writes a `composer.json` with the versions the
tests name, `twig/twig` 3.31.1 among them (`twig=3.31.1` in the head of
`tests/agent-workflows.sh`), and runs `composer install`. With Composer 2.11.3 it fails:

```
Root composer.json requires twig/twig 3.31.1 (exact version match: 3.31.1 or 3.31.1.0), found
twig/twig[v3.31.1] but these were not loaded, because they are affected by security advisories
("PKSA-f86z-x44d-xqqr", "PKSA-hw1r-dr9r-zdcm", "PKSA-z3tt-2wwq-j9dq", "PKSA-rgff-47cp-r7qy").
```

The test is reported as `FAILED - the_settings_of_twig_hold_in_a_project: Your requirements could
not be resolved to an installable set of packages.`

Tried on 2026-12-21:

*   **The advisories** are CVE-2026-156285 to CVE-2026-156288, of autoescaping in blocks of
    `embed` and in macros and of the sandbox, all reported on 2026-12-21 and all affecting Twig
    below 3.32.1.
*   **Twig 3.32.1 is not affected**: the `composer.json` of the test with `twig/twig` 3.32.1 and
    every other version unchanged resolves, Twig-CS-Fixer 4.1.2 and `symfony/twig-bridge` 8.1.10
    with it.
*   **Composer refuses by default** a version an advisory affects (`policy.advisories.block`), so
    any version the tests pin can stop installing on the day an advisory names it, without a change
    in this repository. npm, which installs the tools of `typescript`, warns and installs.

## Why it matters

A test that fails for a reason outside the change hides one that fails for the change, and the
rule of AGENTS.md is that every test passes before a change is reported. `twig.md` names the
versions its settings are tried with, Twig 3.31.1 among them, so it names a version no project
should install.

## Considerations

*   **Raise the pin to 3.32.1**, in the head of the tests and in the sentence of `twig.md` that
    names the versions tried, and run the test. The settings of `twig` are then tried with the
    version a project installs today. It fixes this case, not the next advisory.
*   **Let the test ignore the advisories** (`policy.advisories.ignore` in its `composer.json`). The
    test would pass, but try the settings with a version no project should use, and a
    `composer.json` the document does not ask for. Not proposed.
*   **A rule for the pins**, in the head of the tests: a version an advisory affects is raised to
    the next one that is not, in the change that finds it. Whether this needs a sentence, or is
    what raising a pin always means, is for the maintainer.

## Done when

The test of twig installs and passes with a Twig no advisory affects; `twig.md` names the versions
its settings are tried with as the tests pin them; the tests and the checks of AGENTS.md pass.

## History

**2026-12-21.** Opened at the maintainer's request, after the test of twig failed in the final run
of [20](20-rulebook-shorter-and-sharper.md). The cause and the version that resolves were tried on
the same day in a directory of their own.

**2026-12-21.** The pin raised to Twig 3.32.1 in the head of the tests and in `twig.md`; the test of
twig passes with it. No rule for the pins was added: raising a pin to a version an advisory does not
affect is what raising it means, and the failure names the advisories.
