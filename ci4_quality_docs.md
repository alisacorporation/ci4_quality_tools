# CodeIgniter 4 Quality Tools - Quick Guide

## 🚀 Setup (One Time)

```bash
chmod +x ci4_quality_setup.sh
./ci4_quality_setup.sh <project-name>
```

**Note:** This script creates a new CodeIgniter 4 project. Replace `<project-name>` with your desired project name.

**When asked about PHPUnit:** Press `1` or just Enter (keeps PHPUnit 10, no breaking changes)

**What the setup script does:**
- **Creates a new CodeIgniter 4 project** using `composer create-project` (does not modify existing projects)
- Installs quality tools: PHP-CS-Fixer, PHPStan, Rector, Psalm
- Configures all tools with CI4-specific settings
- Generates baselines to ignore existing issues
- Initializes git repository with initial commits
- Creates Makefile for easy commands

## 📋 Daily Commands

```bash
make help        # Show all commands
make fix         # Auto-fix code style
make lint        # Check style (no changes)
make analyze     # Run PHPStan + Psalm
make rector-dry  # Preview refactorings
make rector-fix  # Apply refactorings
make clean       # Clear caches
```

## 🎯 What Each Tool Does

**PHP-CS-Fixer** - Fixes code style (PSR-12, PHP 8.3)
```bash
make fix    # Auto-fixes spacing, imports, etc.
```

**PHPStan** - Finds type errors (level max)
```bash
make phpstan    # Catches bugs before runtime
```

**Rector** - Modernizes PHP code
```bash
make rector-dry    # See what would change
make rector-fix    # Apply changes
```

**Psalm** - Additional static analysis
```bash
./vendor/bin/psalm
```

## 📁 Config Files Created

- `phpstan.neon` - PHPStan configuration
- `phpstan-bootstrap.php` - Loads CI4 helpers
- `.php-cs-fixer.php` - Code style rules
- `rector.php` - Refactoring rules
- `psalm.xml` - Psalm configuration
- `psalm-baseline.xml` - Baseline for Psalm (generated automatically)
- `Makefile` - Simple commands
- `*-baseline.*` - Ignores existing issues (generated during setup)

## 🔧 Customization

### Change Memory Limit
Edit `Makefile`:
```makefile
MEMORY=4G    # Change from 2G to 4G
```

### Reduce PHPStan Strictness
Edit `phpstan.neon`:
```yaml
parameters:
    level: 8    # Instead of max
```

### Exclude Directories
Edit `phpstan.neon`:
```yaml
excludePaths:
    - app/Views/*
    - app/ThirdParty/*    # Add this
```

## 🐛 Common Issues

**"Plugin blocked"**
```bash
composer config --no-plugins allow-plugins.phpstan/extension-installer true
```

**PHPStan "Class not found"**
Add to `phpstan-bootstrap.php`:
```php
require_once APPPATH . 'Libraries/YourClass.php';
```

**Memory limit**
Already set to 2G in Makefile. Increase if needed (see above).

## 📊 Recommended Workflow

### First Time
```bash
./ci4_quality_setup.sh <project-name>    # Setup everything (creates project + configures tools)
cd <project-name>                        # Enter the new project directory
make fix                                 # Fix all style issues
git commit -m "style: Apply PSR-12"
```

### Daily Development
```bash
# Before committing
make lint        # Check style
make analyze     # Check types
```

### Monthly Refactoring
```bash
make rector-dry    # Review changes
make rector-fix    # Apply safe changes
make analyze       # Verify
```

## 🎓 Tool Versions

- PHP-CS-Fixer: ^3.92
- PHPStan: ^2.1 (level max)
- Rector: ^2.3
- Psalm: ^6.14
- PHPUnit: ^10.5.16
- PHP: 8.3+ (required for setup script)
- CodeIgniter: 4.x (latest)

### Additional Packages Installed

- `codeigniter/phpstan-codeigniter`: ^1.5
- `fakerphp/faker`: ^1.9
- `mikey179/vfsstream`: ^1.6
- `phpstan/extension-installer`: ^1.4
- `phpstan/phpstan-deprecation-rules`: ^2.0
- `phpstan/phpstan-strict-rules`: ^2.0
- `psalm/plugin-phpunit`: ^0.19.5

## 💡 Pro Tips

1. Run `make fix` before every commit
2. Baselines let you adopt tools gradually
3. Start with style fixes, then types
4. Review rector changes carefully
5. PHPUnit 10 works perfectly with all tools

## 🆘 Help

- PHPStan: https://phpstan.org/
- PHP-CS-Fixer: https://github.com/PHP-CS-Fixer/PHP-CS-Fixer
- Rector: https://getrector.com/
- CI4 Forum: https://forum.codeigniter.com/