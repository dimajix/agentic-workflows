# 17 — A pattern that checks a whole value lets a line break at its end pass

**Status:** done
**Type:** feature
**Priority:** medium
**Area:** Features
**Summary:** A regular expression that is to check a whole value - a slug, a name, a number written as text - passes a value with a line break at its end where `$` also matches before it, as in PHP and Python, and no document names the rule and no tool checks it.

## The problem

In PHP, `preg_match('/^[a-z]+$/', "abc\n")` is `1`: without the modifier `D`, `$` matches before a
line break at the end of the subject as well, and so does `\Z`; only `$` with `D`, or `\z`, is the
end of the subject. With the modifier `m`, `^` and `$` match at every line break, and `D` does
nothing. A pattern that checks a whole value so lets a value with a line break at its end pass,
which goes on into a path, a header or a query.

In a PHP project, six patterns that checked a whole value - the slug of an event, the names of
migrations and of routes, the path a route builds its pattern from, a field of a form, a number,
the name of an account - had no `D`, three had it. No document named the rule, and no tool checked
it. By WORKFLOW.md, "Corrections become rules", a rule missed more than once is checked by a tool.

The other languages, tried with the versions at hand:

*   **Python** has the same trap: `re.match(r"^[a-z]+$", "abc\n")` matches. There `\Z` is the end of
    the subject, the opposite of PHP, and `re.fullmatch` checks the whole value. ruff 0.14.3 has no
    rule on it.
*   **Shell** has one of its own: `grep` and `awk` check their input line by line, so that
    `printf '%s\n' "$value" | grep -qE '^[a-z]+$'` passes `"abc\n../x"`, whose first line matches.
    `case`, and awk on a variable given by `-v`, check the whole value.
*   **Twig**: the operator `matches` calls `preg_match`, `"abc\n" matches '/^[a-z]+$/'` is true.
*   **Go**, **Rust** (`regex` 1.13.2) and **JavaScript**: without `m`, `$` matches at the end of
    the subject alone; they have no trap.

## Considerations

**Where the rule is written.** In php.md alone, as asked first; or in CODING.md, as a rule for
every language, with its form in the document of each module that has the trap - php.md, python.md,
shell.md and twig.md -, as CODING.md does with its other rules.

**What a tool can tell.** No tool knows whether a pattern checks a whole value. It sees whether a
`$` can match before a line break: one outside a character class and not escaped, in a pattern
without `D` and without `m`, or a `\Z`. Either every such pattern is reported - `D` costs nothing
where the subject has no line break at its end, and a pattern that means the end before a line
break is silenced with the reason -, or only those that begin with `^` as well, which comes closer
to "a whole value" but passes `/\.php$/` checked against the name of a file.

**How PHP checks it.** Three ways were weighed:

*   **A rule of PHPStan**, a managed class, as `LineLengthRule.php` is one of Twig-CS-Fixer. It
    sees every pattern PHPStan knows the value of as a constant string - a literal, a constant of
    any class, a local variable, the branches of a ternary, and what is joined of them by `.` or
    `sprintf` -, in the calls of `preg_match`, `preg_match_all`, `preg_replace`,
    `preg_replace_callback`, `preg_split`, `preg_grep` and `preg_filter`, arrays of them too, and
    the keys of `preg_replace_callback_array`. It is silenced as every finding of PHPStan is, by
    `// @phpstan-ignore <identifier> (<reason>)`, which PHPStan reports without its reason and
    once no longer needed. It does not see a pattern joined of a part that is no constant - a
    variable, `preg_quote` of one, a string with a variable in it -, one passed as a parameter, one
    handed to a library or a framework and never to a `preg_*` of the project, nor one with `m`. A
    constant used in several calls is reported at each.
*   **A script in the hook**, as `scripts/tuple-bindings.sh` of `rust`: it reads the text alone,
    cannot tell a pattern from another string nor see a constant, and would need a third way of
    silencing, of which none reports one no longer needed.
*   **Phan**, whose plugin `PregRegexCheckerPlugin` reports this: a second static analysis beside
    PHPStan for one rule.

Tried with PHPStan 2.3.7: a rule listed by `bootstrapFiles` is not found - PHPStan builds its
configuration before it loads them -; a configuration in PHP, which the managed `phpstan.neon`
includes and which loads the class itself, works; and a changed rule takes effect without the
result cache cleared - a file that passed before fails after the change.

**Tools for Python and shell** are not part of this issue: the rule was missed in PHP; where it is
missed in another language, its tool is a finding of its own.

## Done when

CODING.md names the rule, and php.md, python.md, shell.md and twig.md give its form; PHPStan
reports a pattern of PHP whose end can match before a line break, by a managed rule that is
silenced as every finding of PHPStan is, and the tests try it in a project of its own.

## History

**2026-11-28.** Opened at the maintainer's request, from a PHP project where the rule was missed
six times. The plan agreed with the maintainer: the rule in CODING.md, with its form in php.md,
python.md, shell.md and twig.md; a rule of PHPStan, `AgentWorkflows\PHPStan\PatternEndRule`, of
the identifier `regexp.endOfValue`, that reports every pattern whose end can match before a line
break - not only those that begin with `^` -, loaded by a configuration in PHP that the managed
`phpstan.neon` includes. Two steps, each reviewed and committed on its own:

1.  The rule in CODING.md and in the documents of the modules.
2.  The rule of PHPStan, its tests, and php.md naming its identifier.

**2026-11-28.** Done in the two steps of the plan. CODING.md names the rule, and php.md, python.md,
shell.md and twig.md give its form; in PHP every `$` without `m` takes `D`, and `\Z` is not used.
`PatternEndRule.php` reads the patterns itself, since the classes with which PHPStan reads them are
no part of its API: escapes, character classes, quoted parts `\Q…\E`, comments, and the options
`(?m)` and `(?x)` - an option `(?m)` it takes for the whole pattern, though PCRE limits it to its
group. `phpstan-rules.php` loads it, and the managed `phpstan.neon` includes that. The tests try
what it reports and what not in a project, and keep the class and its configuration to php.md.
Banning `matches` in templates, and a line of the rule among the "Rules for every change" of
CODING.md, were raised and are left to the maintainer.
