<?php

declare(strict_types=1);

namespace AgentWorkflows\Twig;

use TwigCsFixer\Rules\AbstractRule;
use TwigCsFixer\Token\Token;
use TwigCsFixer\Token\Tokens;

/**
 * The rule of Twig-CS-Fixer that reports a line of a template longer than 100 characters, as
 * twig.md describes. It counts characters, not bytes, and every line, those of a comment too. A
 * line is reported at its end, where it is silenced by the name of the rule, `LineLength`; a line
 * that ends inside a token of several lines, a string, is reported where that token begins.
 */
final class LineLengthRule extends AbstractRule
{
    private const int LIMIT = 100;

    private const array ENDS = Token::EOL_TOKENS + [Token::EOF_TYPE => Token::EOF_TYPE];

    protected function process(int $tokenIndex, Tokens $tokens): void
    {
        $token = $tokens->get($tokenIndex);
        if ($token->isMatching(self::ENDS)) {
            $this->check($this->lengthBefore($tokenIndex, $tokens), $token);
            return;
        }
        $lines = explode("\n", $token->getValue());
        $last = count($lines) - 1;
        foreach ($lines as $number => $line) {
            if ($number === $last) {
                break;
            }
            $before = $number === 0 ? $this->lengthBefore($tokenIndex, $tokens) : 0;
            $this->check($before + mb_strlen($line), $token);
        }
    }

    /**
     * The characters of the line of the token at `$tokenIndex` before it.
     */
    private function lengthBefore(int $tokenIndex, Tokens $tokens): int
    {
        $length = 0;
        for ($index = $tokenIndex - 1; $index >= 0; $index--) {
            $token = $tokens->get($index);
            if ($token->isMatching(Token::EOL_TOKENS)) {
                break;
            }
            $value = $token->getValue();
            $break = mb_strrpos($value, "\n");
            if ($break !== false) {
                return $length + mb_strlen($value) - $break - 1;
            }
            $length += mb_strlen($value);
        }
        return $length;
    }

    /**
     * Reports at `$token` a line of `$length` characters, if it is longer than the limit.
     */
    private function check(int $length, Token $token): void
    {
        if ($length > self::LIMIT) {
            $this->addError(
                sprintf('The line holds %d characters, more than %d.', $length, self::LIMIT),
                $token,
            );
        }
    }
}
