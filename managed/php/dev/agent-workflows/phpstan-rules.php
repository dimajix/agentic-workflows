<?php

declare(strict_types=1);

// The rules of PHPStan that agent-workflows brings, which phpstan.neon includes, as php.md
// describes: each class is loaded here, not by PSR-4, since a managed file cannot add to the
// autoload of the project's composer.json, and PHPStan needs it before it loads any bootstrap file.

use AgentWorkflows\PHPStan\PatternEndRule;

require_once __DIR__ . '/PatternEndRule.php';

return ['rules' => [PatternEndRule::class]];
