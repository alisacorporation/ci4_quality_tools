#!/bin/bash

# CodeIgniter 4 Quality Tools Setup Script
# This is the ONLY script you need to run
# It creates all config files automatically

set -e

echo "======================================"
echo "CI4 Quality Tools Setup"
echo "======================================"
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PROJECT_NAME="$1"

if [ -z "$PROJECT_NAME" ]; then
  echo "Usage: ./setup.sh <project-name>"
  exit 1
fi

composer create-project codeigniter4/appstarter "$PROJECT_NAME"

cd "$PROJECT_NAME"

if [ ! -f "composer.json" ]; then
    echo "Error: composer.json not found!"
    exit 1
fi

echo -e "${BLUE}Step 1: Configuring Composer...${NC}"
composer config --no-plugins allow-plugins.phpstan/extension-installer true
composer config --no-plugins allow-plugins.psalm/plugin true
echo -e "${GREEN}✓ Done${NC}"
echo ""

echo -e "${BLUE}Step 2: Installing tools (this may take a few minutes)...${NC}"
echo ""
echo "Composer will auto-select compatible versions for PHP 8.5"
echo ""

composer require --dev \
    "friendsofphp/php-cs-fixer" \
    "phpstan/phpstan" \
    "phpstan/extension-installer" \
    "codeigniter/phpstan-codeigniter" \
    "phpstan/phpstan-strict-rules" \
    "phpstan/phpstan-deprecation-rules" \
    "rector/rector" \
    "vimeo/psalm" \
    "psalm/plugin-phpunit"

echo ""

git init
git add .
git commit -m 'init'

echo ""
echo -e "${BLUE}Step 3: Creating config files...${NC}"

# PHPStan bootstrap
cat > phpstan-bootstrap.php << 'BOOTSTRAP'
<?php

declare(strict_types=1);

// Define CI4 environment
defined('ENVIRONMENT') || define('ENVIRONMENT', 'testing');

defined('APPPATH') || define('APPPATH', __DIR__ . '/app/');
defined('SYSTEMPATH') || define('SYSTEMPATH', __DIR__ . '/vendor/codeigniter4/framework/system/');
defined('ROOTPATH') || define('ROOTPATH', __DIR__ . '/');
defined('FCPATH') || define('FCPATH', __DIR__ . '/public/');
defined('WRITEPATH') || define('WRITEPATH', __DIR__ . '/writable/');
defined('HOMEPATH') || define('HOMEPATH', ROOTPATH);

require_once __DIR__ . '/vendor/autoload.php';

// Load CI4 Common functions (view, service, helper, etc.)
if (file_exists(SYSTEMPATH . 'Common.php')) {
    require_once SYSTEMPATH . 'Common.php';
}

// Load Test helpers
if (file_exists(SYSTEMPATH . 'Test/bootstrap.php')) {
    require_once SYSTEMPATH . 'Test/bootstrap.php';
}

// Load custom helpers
$helpers = glob(APPPATH . 'Helpers/*.php') ?: [];
foreach ($helpers as $helper) {
    require_once $helper;
}
BOOTSTRAP

echo "  ✓ phpstan-bootstrap.php"

# Psalm bootstrap (same as PHPStan)
cat > psalm-autoload.php << 'PSALMBOOT'
<?php

declare(strict_types=1);

defined('ENVIRONMENT') || define('ENVIRONMENT', 'testing');
defined('APP_NAMESPACE') || define('APP_NAMESPACE', 'App');
defined('CI_DEBUG') || define('CI_DEBUG', 1);

defined('APPPATH') || define('APPPATH', __DIR__ . '/app/');
defined('SYSTEMPATH') || define('SYSTEMPATH', __DIR__ . '/vendor/codeigniter4/framework/system/');
defined('ROOTPATH') || define('ROOTPATH', __DIR__ . '/');
defined('FCPATH') || define('FCPATH', __DIR__ . '/public/');
defined('WRITEPATH') || define('WRITEPATH', __DIR__ . '/writable/');
defined('HOMEPATH') || define('HOMEPATH', ROOTPATH);

require_once __DIR__ . '/vendor/autoload.php';

if (file_exists(SYSTEMPATH . 'Common.php')) {
    require_once SYSTEMPATH . 'Common.php';
}

$helpers = glob(APPPATH . 'Helpers/*.php') ?: [];
foreach ($helpers as $helper) {
    require_once $helper;
}
PSALMBOOT

echo "  ✓ psalm-autoload.php"

# PHPStan config
cat > phpstan.neon << 'PHPSTAN'
includes:
    - phpstan-baseline.neon

parameters:
    level: max
    tmpDir: build/phpstan
    paths:
        - app
        - tests
    bootstrapFiles:
        - phpstan-bootstrap.php
    excludePaths:
        - app/Views/*
        - writable/*
    codeigniter:
        additionalConfigNamespaces:
            - App\Config
        additionalModelNamespaces:
            - App\Models
    universalObjectCratesClasses:
        - CodeIgniter\Entity
        - CodeIgniter\Entity\Entity
    scanDirectories:
        - vendor/codeigniter4/framework/system/Helpers
    dynamicConstantNames:
        - APP_NAMESPACE
        - CI_DEBUG
        - ENVIRONMENT
    reportUnmatchedIgnoredErrors: false
    phpVersion: 80308
PHPSTAN

echo "parameters:" > phpstan-baseline.neon
echo "  ✓ phpstan.neon"

# PHP-CS-Fixer
cat > .php-cs-fixer.php << 'FIXER'
<?php

declare(strict_types=1);

use PhpCsFixer\Config;
use PhpCsFixer\Finder;

$finder = Finder::create()
    ->in([__DIR__ . '/app', __DIR__ . '/tests'])
    ->exclude(['Views', 'writable'])
    ->name('*.php');

return (new Config())
    ->setRiskyAllowed(true)
    ->setRules([
        '@PSR12' => true,
        '@PHP8x3Migration' => true,
        'declare_strict_types' => true,
        'array_syntax' => ['syntax' => 'short'],
        'ordered_imports' => ['imports_order' => ['class', 'function', 'const']],
        'no_unused_imports' => true,
        'strict_comparison' => true,
        'strict_param' => true,
        'single_quote' => true,
    ])
    ->setIndent('    ')
    ->setFinder($finder);
FIXER

echo "  ✓ .php-cs-fixer.php"

# Rector
cat > rector.php << 'RECTOR'
<?php

declare(strict_types=1);

use Rector\CodeQuality\Rector\ClassMethod\LocallyCalledStaticMethodToNonStaticRector;
use Rector\Config\RectorConfig;
use Rector\DeadCode\Rector\ClassMethod\RemoveUnusedPromotedPropertyRector;
use Rector\Php55\Rector\String_\StringClassNameToClassConstantRector;
use Rector\Php80\Rector\Class_\ClassPropertyAssignToConstructorPromotionRector;
use Rector\Php83\Rector\ClassMethod\AddOverrideAttributeToOverriddenMethodsRector;
use Rector\Set\ValueObject\LevelSetList;
use Rector\Set\ValueObject\SetList;
use Rector\TypeDeclaration\Rector\Property\TypedPropertyFromAssignsRector;

return RectorConfig::configure()
    ->withPaths([__DIR__ . '/app', __DIR__ . '/tests'])
    ->withSkip([
        __DIR__ . '/app/Views',
        __DIR__ . '/writable',

        // Skip CI4-specific patterns
        StringClassNameToClassConstantRector::class, // May load view files
        RemoveUnusedPromotedPropertyRector::class,   // Can break CI4 patterns
        LocallyCalledStaticMethodToNonStaticRector::class, // CI4 uses static helpers
    ])
    ->withPreparedSets(
        deadCode: true,
        codeQuality: true,
        codingStyle: true,
        typeDeclarations: true,
        privatization: true,
        earlyReturn: true
    )
    ->withSets([
        SetList::TYPE_DECLARATION,
        SetList::EARLY_RETURN,
        LevelSetList::UP_TO_PHP_83,
    ])
    ->withRules([
        ClassPropertyAssignToConstructorPromotionRector::class,
        AddOverrideAttributeToOverriddenMethodsRector::class,
        TypedPropertyFromAssignsRector::class,
    ])
    ->withImportNames(removeUnusedImports: true)
    ->withParallel();
RECTOR

echo "  ✓ rector.php"

# Psalm
cat > psalm.xml << 'PSALM'
<?xml version="1.0"?>
<psalm
    autoloader="psalm-autoload.php"
    errorLevel="4"
    phpVersion="8.3"
    resolveFromConfigFile="true"
    cacheDirectory="build/psalm"
    errorBaseline="psalm-baseline.xml"
    findUnusedBaselineEntry="false"
    findUnusedCode="false">
    <projectFiles>
        <directory name="app"/>
        <directory name="tests"/>
        <ignoreFiles>
            <directory name="app/Views"/>
            <directory name="vendor"/>
            <directory name="writable"/>
        </ignoreFiles>
    </projectFiles>
    <plugins>
        <pluginClass class="Psalm\PhpUnitPlugin\Plugin"/>
    </plugins>
</psalm>
PSALM

cat > psalm-baseline.xml << 'PSALMBASELINE'
<?xml version="1.0" encoding="UTF-8"?>
<files psalm-version="6.14.3">
</files>
PSALMBASELINE

echo "  ✓ psalm.xml"

# Makefile
cat > Makefile << 'MAKEFILE'
.PHONY: help fix lint analyze phpstan rector-dry rector-fix clean

MEMORY=2G

help:
	@echo "Available commands:"
	@echo "  make fix         - Fix code style"
	@echo "  make lint        - Check code style"
	@echo "  make analyze     - Run PHPStan + Psalm"
	@echo "  make rector-dry  - Preview refactorings"
	@echo "  make rector-fix  - Apply refactorings"
	@echo "  make clean       - Clear caches"

fix:
	./vendor/bin/php-cs-fixer fix --verbose

lint:
	./vendor/bin/php-cs-fixer fix --dry-run --diff

analyze:
	./vendor/bin/phpstan analyse --memory-limit=$(MEMORY)
	./vendor/bin/psalm

phpstan:
	./vendor/bin/phpstan analyse --memory-limit=$(MEMORY)

rector-dry:
	./vendor/bin/rector process --dry-run --memory-limit=$(MEMORY)

rector-fix:
	./vendor/bin/rector process --memory-limit=$(MEMORY)

clean:
	rm -rf .php-cs-fixer.cache
	./vendor/bin/phpstan clear-result-cache
	./vendor/bin/psalm --clear-cache
MAKEFILE

echo "  ✓ Makefile"
echo ""

mkdir -p build/phpstan build/psalm

echo -e "${BLUE}Step 5: Generating baseline...${NC}"
./vendor/bin/phpstan analyse --memory-limit=2G --generate-baseline 2>&1 || true
./vendor/bin/psalm --set-baseline=psalm-baseline.xml
echo -e "${GREEN}✓ Done${NC}"

echo ""

git add .
git commit -m "chore: configure code quality tools

- PHPStan level max with CI4 extension
- PHP-CS-Fixer with PSR-12 + PHP 8.3 rules
- Rector for automated refactoring
- Psalm for additional static analysis
- Makefile for easy commands (make fix, make analyze)
"

echo ""

echo "======================================"
echo -e "${GREEN}Setup Complete!${NC}"
echo "======================================"
echo ""
echo "Quick start:"
echo "  make help    - Show all commands"
echo "  make fix     - Fix code style"
echo "  make analyze - Check for errors"
echo ""
