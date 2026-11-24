<?php

declare(strict_types=1);

// The configuration of Twig-CS-Fixer every project with templates of Twig shares, which the
// .twig-cs-fixer.php of the project returns, extended, as twig.md describes: the templates laid out
// by the standard of Twig-CS-Fixer, within 100 characters, without dump() as a function or a tag,
// and with |raw and {% autoescape %} only where silenced. Without a cache, which knows a rule by
// its class alone and would keep a template that passed passing after an update changed a rule
// here.

use AgentWorkflows\Twig\LineLengthRule;
use TwigCsFixer\Config\Config;
use TwigCsFixer\Rules\Node\ForbiddenBlockRule;
use TwigCsFixer\Rules\Node\ForbiddenFilterRule;
use TwigCsFixer\Rules\Node\ForbiddenFunctionRule;
use TwigCsFixer\Ruleset\Ruleset;
use TwigCsFixer\Standard\TwigCsFixer;

require_once __DIR__ . '/LineLengthRule.php';

$ruleset = new Ruleset();
$ruleset->addStandard(new TwigCsFixer());
$ruleset->addRule(new LineLengthRule());
$ruleset->addRule(new ForbiddenFunctionRule(['dump']));
$ruleset->addRule(new ForbiddenBlockRule(['dump', 'autoescape']));
$ruleset->addRule(new ForbiddenFilterRule(['raw']));

$config = new Config('agent-workflows');
$config->setRuleset($ruleset);
$config->allowNonFixableRules();
$config->setCacheFile(null);

return $config;
