<?php

declare(strict_types=1);

namespace AgentWorkflows\PHPStan;

use PhpParser\Node;
use PhpParser\Node\Arg;
use PhpParser\Node\Expr\FuncCall;
use PhpParser\Node\Name;
use PHPStan\Analyser\Scope;
use PHPStan\Rules\IdentifierRuleError;
use PHPStan\Rules\Rule;
use PHPStan\Rules\RuleErrorBuilder;
use PHPStan\Type\Type;

/**
 * The rule of PHPStan that reports a pattern whose end can match before a line break, as php.md
 * describes in "Patterns of a whole value": a `$` that is an anchor in a pattern without the
 * modifiers `D` and `m`, or a `\Z`. It looks at the patterns of the functions `preg_*` that PHPStan
 * knows the value of as constant strings - literals, constants, and what is joined of them -, the
 * values of an array of patterns, and the keys of `preg_replace_callback_array`; a pattern with a
 * part that is no constant it does not see. A pattern it cannot read - without delimiters, or with
 * a modifier that is no letter - it leaves to the check of PHPStan for invalid patterns. It reads a
 * pattern itself, since the classes with which PHPStan reads patterns are no part of its API.
 *
 * @implements Rule<FuncCall>
 */
final class PatternEndRule implements Rule
{
    /** The functions that take a pattern, or an array of patterns, as their argument `pattern`. */
    private const array PATTERNS = [
        'preg_filter',
        'preg_grep',
        'preg_match',
        'preg_match_all',
        'preg_replace',
        'preg_replace_callback',
        'preg_split',
    ];

    /** The function that takes the patterns as the keys of its argument `pattern`. */
    private const string KEYS = 'preg_replace_callback_array';

    /** The closing delimiter of each opening one that differs from it. */
    private const array CLOSING = ['(' => ')', '[' => ']', '{' => '}', '<' => '>'];

    /**
     * The node this rule looks at: a call of a function.
     */
    public function getNodeType(): string
    {
        return FuncCall::class;
    }

    /**
     * Reports each pattern of the call `$node` whose end can match before a line break.
     *
     * @return list<IdentifierRuleError>
     */
    public function processNode(Node $node, Scope $scope): array
    {
        if (!$node->name instanceof Name) {
            return [];
        }
        $function = $node->name->toLowerString();
        $keys = $function === self::KEYS;
        if (!$keys && !in_array($function, self::PATTERNS, true)) {
            return [];
        }
        $argument = $this->pattern($node->getArgs());
        if ($argument === null) {
            return [];
        }
        $errors = [];
        foreach ($this->patterns($scope->getType($argument->value), $keys) as $pattern) {
            if ($this->endsBeforeLineBreak($pattern)) {
                $errors[] = RuleErrorBuilder::message(sprintf(
                    'The pattern %s can match its end before a line break: end it in $ with the '
                    . 'modifier D, or in \z, as php.md says.',
                    $pattern,
                ))->identifier('regexp.endOfValue')->build();
            }
        }
        return $errors;
    }

    /**
     * The argument `pattern` of `$arguments`: the one of that name, or else the first, unless it
     * is unpacked.
     *
     * @param array<Arg> $arguments
     */
    private function pattern(array $arguments): ?Arg
    {
        foreach ($arguments as $argument) {
            if ($argument->name?->toString() === 'pattern') {
                return $argument;
            }
        }
        $first = $arguments[0] ?? null;
        return $first !== null && $first->name === null && !$first->unpack ? $first : null;
    }

    /**
     * The patterns of `$type` known as constant strings: its own, those of the values of an array,
     * or, if `$keys`, those of its keys.
     *
     * @return list<string>
     */
    private function patterns(Type $type, bool $keys): array
    {
        $types = [$type];
        foreach ($type->getConstantArrays() as $array) {
            $types = [...$types, ...($keys ? $array->getKeyTypes() : $array->getValueTypes())];
        }
        $patterns = [];
        foreach ($types as $part) {
            foreach ($part->getConstantStrings() as $string) {
                $patterns[] = $string->getValue();
            }
        }
        return $patterns;
    }

    /**
     * Whether the end of `$pattern`, with its delimiters and modifiers, can match before a line
     * break: by a `\Z`, or by a `$` that is an anchor where neither `D` nor `m` is given.
     */
    private function endsBeforeLineBreak(string $pattern): bool
    {
        $pattern = ltrim($pattern);
        $opening = substr($pattern, 0, 1);
        if ($opening === '' || ctype_alnum($opening) || $opening === '\\') {
            return false;
        }
        $end = strrpos($pattern, self::CLOSING[$opening] ?? $opening);
        if ($end === false || $end === 0) {
            return false;
        }
        $modifiers = rtrim(substr($pattern, $end + 1));
        if ($modifiers !== '' && !ctype_alpha($modifiers)) {
            return false;
        }
        [$dollar, $endOfSubject, $multiline] = $this->anchors(
            substr($pattern, 1, $end - 1),
            str_contains($modifiers, 'x'),
        );
        $multiline = $multiline || str_contains($modifiers, 'm');
        return $endOfSubject || ($dollar && !$multiline && !str_contains($modifiers, 'D'));
    }

    /**
     * Whether `$body` holds a `$` that is an anchor, whether it holds a `\Z`, and whether an
     * option `(?m)` turns on `m` in it - anywhere, for the whole pattern, though PCRE limits it to
     * its group. It reads `$body` outside of escaped characters, character classes, quoted parts
     * `\Q…\E`, comments `(?#…)`, and, if `$extended` or once `(?x)` turns it on, comments `#…`.
     *
     * @return array{bool, bool, bool}
     */
    private function anchors(string $body, bool $extended): array
    {
        $dollar = false;
        $endOfSubject = false;
        $multiline = false;
        $length = strlen($body);
        for ($index = 0; $index < $length; $index++) {
            $character = $body[$index];
            if ($character === '$') {
                $dollar = true;
            } elseif ($character === '\\') {
                $endOfSubject = $endOfSubject || substr($body, $index, 2) === '\Z';
                $index = $this->escapeEnd($body, $index);
            } elseif ($character === '[') {
                $index = $this->classEnd($body, $index);
            } elseif ($character === '(') {
                [$index, $turnsOn, $extended] = $this->group($body, $index, $extended);
                $multiline = $multiline || $turnsOn;
            } elseif ($character === '#' && $extended) {
                $index = $this->after($body, "\n", $index);
            }
        }
        return [$dollar, $endOfSubject, $multiline];
    }

    /**
     * The index of the last character of the escape that begins with the backslash at `$index` of
     * `$body`: of the character after it, or of the `\E` that ends a quoted part `\Q…\E`.
     */
    private function escapeEnd(string $body, int $index): int
    {
        return ($body[$index + 1] ?? '') === 'Q' ? $this->after($body, '\E', $index) : $index + 1;
    }

    /**
     * What the parenthesis at `$index` of `$body` begins, where `$extended` holds before it: the
     * index to read on from - past a comment `(?#…)`, or past the options `(?im-sx)` or `(?i:` -,
     * whether those options turn on `m`, and whether `x` holds after them.
     *
     * @return array{int, bool, bool}
     */
    private function group(string $body, int $index, bool $extended): array
    {
        if (substr($body, $index, 3) === '(?#') {
            return [$this->after($body, ')', $index), false, $extended];
        }
        if (preg_match('/\(\?([a-zA-Z]*)(?:-([a-zA-Z]*))?[):]/A', $body, $match, 0, $index) !== 1) {
            return [$index, false, $extended];
        }
        $on = $match[1];
        $off = $match[2] ?? '';
        $extended = str_contains($on, 'x') || ($extended && !str_contains($off, 'x'));
        return [$index + strlen($match[0]) - 1, str_contains($on, 'm'), $extended];
    }

    /**
     * The index of the last character of the first `$text` in `$body` after `$index`, or the end
     * of `$body` if there is none.
     */
    private function after(string $body, string $text, int $index): int
    {
        $found = strpos($body, $text, $index + 1);
        return $found === false ? strlen($body) : $found + strlen($text) - 1;
    }

    /**
     * The index of the `]` that closes the character class opened at `$index` of `$body`, past a
     * `]` or `^]` at its beginning, which is a character of the class, an escape, a quoted part
     * `\Q…\E`, and a class of POSIX such as `[:alpha:]`; or the end of `$body` if it is not closed.
     */
    private function classEnd(string $body, int $index): int
    {
        $length = strlen($body);
        $index++;
        if (($body[$index] ?? '') === '^') {
            $index++;
        }
        if (($body[$index] ?? '') === ']') {
            $index++;
        }
        for (; $index < $length; $index++) {
            if ($body[$index] === '\\') {
                $index = $this->escapeEnd($body, $index);
            } elseif (preg_match('/\[:\^?[a-z]+:\]/A', $body, $match, 0, $index) === 1) {
                $index += strlen($match[0]) - 1;
            } elseif ($body[$index] === ']') {
                return $index;
            }
        }
        return $length;
    }
}
