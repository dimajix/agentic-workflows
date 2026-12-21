# 18 — npm before 11.6 crashes on a Vitest that is not the newest, and fails the test of typescript

**Status:** done
**Type:** bug
**Priority:** high
**Area:** Testing
**Summary:** npm before 11.6, which Node 22 brings, crashes without a lockfile on any Vitest that is not its newest release, so the test `the_settings_of_typescript_hold_in_a_project`, which installs Vitest 5.1.1 that way, fails since Vitest 5.1.2 was published, and fails with an empty message.

## The problem

The test `the_settings_of_typescript_hold_in_a_project` writes a `package.json` with the versions
the tests name - Vitest 5.1.1 among them - and runs `npm install --silent`, without a lockfile.
With npm 10.9.8, which Node 22.23.1 brings on the machine of the tests, the install crashes:

```
npm error Cannot read properties of null (reading 'edgesOut')
    at #loadPeerSet (.../@npmcli/arborist/lib/arborist/build-ideal-tree.js:1289:38)
```

`--silent` keeps the error from the output, and `set -e` ends the test at once: it is reported as
`FAILED - the_settings_of_typescript_hold_in_a_project:` with nothing after the colon.

Tried on 2026-11-28, in a directory of its own with the same `package.json`:

*   **Vitest alone is enough**: a `package.json` with `vitest` 5.1.1 and nothing else crashes; one
    with every package of the test but Vitest installs.
*   **The trigger is the release of Vitest 5.1.2**, on 2026-11-25 at 11:52:10 UTC: resolved with
    `--before=2026-11-25T11:52:00Z` the install passes, with `--before=2026-11-25T11:52:42Z` it
    crashes. No release of another package of the tree in that time, nor going back on any of
    them by `overrides`, changes it.
*   **Any Vitest that is not the newest crashes**: 5.1.1, 5.1.0, 5.0.0 and 4.1.0 alike; 5.1.2, the
    newest, installs, with every package of the test too. The next release of Vitest would break
    5.1.2 the same way.
*   **npm before 11.6.0 crashes**: every npm 10 up to 10.9.11, the newest, and npm 11.0.0 to
    11.5.2; npm 11.6.0, 11.6.1, 11.12.1, 11.21.3 and 12.2.3 install. Node 22.22.2 brings npm
    10.9.7, Node 24.15.0 npm 11.12.1, Node 26.13.1 npm 11.20.0.
*   **With a lockfile npm 10 does not crash**: from a `package-lock.json` that npm 11 wrote, npm
    10.9.8 runs `npm ci`, `npm install` and `npm install --save-dev prettier@3.10.1`.
*   **Not the cache**: an empty cache of its own crashes the same.

The cause is presumably an optional peer of Vitest whose own range of `vitest` - `^5.0.0` for
`@vitest/browser-webdriverio` - resolves to the newest release, which conflicts with the Vitest
asked for; npm before 11.6 crashes on that instead of resolving or refusing it. This is not tried
further.

## Why it matters

A test fails that no change of the code caused, and keeps failing whatever is changed, so that
"every check passes" cannot hold on a machine with Node 22 and its npm. A project is touched less:
it installs from its lockfile, as `typescript.md` asks, which npm 10 reads; only an install
without one - a new project that names a Vitest that is not the newest - crashes.

## Considerations

*   **npm 11.6 or later for the tests**, named in the prerequisites of `AGENTS.md` and of
    `tests/agent-workflows.sh`. It holds whatever Vitest releases next. Node 24 from 24.15 and
    Node 26 bring it; with Node 22, npm is updated on its own (`npm install -g npm@11`, which
    takes Node 22.9 or later). `typescript.md` could ask the same of a project, though one with a
    lockfile does not need it.
*   **Vitest 5.1.2 in the tests.** Passes today, and breaks again with the next release of Vitest.
*   **A lockfile for the test**, from which it installs by `npm ci`: the test no longer depends on
    what is published after it was written, as a project does not, nor on the version of npm. A
    lockfile is one more file to keep, written anew whenever a version of the tests changes; the
    tests of the other modules install without one too, and the same holds for them.
*   **The test shows what npm says**, in either case: its output goes into the message of the test
    instead of being kept back by `--silent`.

## Done when

The test `the_settings_of_typescript_hold_in_a_project` passes on a machine that meets the
prerequisites `AGENTS.md` names, whatever Vitest publishes after the tests were written, and a
failing install reports what npm says.

## History

**2026-11-28.** Opened at the maintainer's request, after the test failed in the work on issue
[17](17-pattern-of-a-whole-value.md) without any change of its own; narrowed down as above, with
npm 10.9.8, 10.9.11, 11.0.0 to 11.6.1, 11.12.1, 11.21.3 and 12.2.3, by `--before` and
`overrides`. The module `typescript` was built on 2026-11-23, tried with Node 22.23, when Vitest
5.1.1 was the newest; npm 10.9.8 was installed on the machine that morning, before the commit of
the module.

**2026-12-21.** Decided by the maintainer: the tests need npm 11.6 or later, named in the
prerequisites of `AGENTS.md` and in the head of `tests/agent-workflows.sh`, which also says that
Node 22 does not bring it. The test installs without `--silent` and fails with the version of npm
and what it says. Tried on the same day: with npm 10.9.9 of Node 22.23.4 the test fails with npm's
`edgesOut`; with npm 11.21.3, installed in a directory of its own and put first on the path, it
passes. `typescript.md` asks nothing more of a project, which installs from its lockfile.
Fixed along the way: once npm installed the tools, the test failed where it writes what tsc
reports, at `$work/types`, which the test of `type-size.sh` of issue
[20](20-rulebook-shorter-and-sharper.md) had made the directory of its project; that project is
named `type-size` now.
