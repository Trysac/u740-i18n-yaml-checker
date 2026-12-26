# Architecture

## Overview

The gem is a Rake-task and library utility for checking Ruby i18n YAML locale files. It compares keys across locale files, scans `.rb` and `.erb` source code for used keys, and reports missing, unused and placeholder-inconsistent translations with file and line. It installs no program and starts no application.

## Components

- `I18nYamlChecker::Checker` - core logic: loads locale files, parses YAML safely, flattens keys, scans source and computes problems.
- `I18nYamlChecker::Result` - immutable result object with sorted problems and notes; serializable to deterministic JSON.
- `I18nYamlChecker::Error` - base error class.
- `I18nYamlChecker::Tasks` - Rake task definition (`i18n:check`).
- `I18nYamlChecker.check` - public entry point returning a `Result`.

## YAML parsing

YAML is parsed with `Psych::AST` for duplicate detection and line numbers, then `YAML.safe_load` with `permitted_classes: []` and `aliases: false` to prevent object injection. Duplicate keys are detected by traversing the AST and raising `Error` with both line numbers where available. Errors include the file name and, where known, the line.

## Key flattening

Locale files have top-level keys representing locales. Under each locale, nested hashes are flattened into dot-separated keys. Plural groups (hashes containing `other` and only the plural categories `zero`, `one`, `two`, `few`, `many`, `other`) are treated as single keys; placeholders from all plural variants are merged. Files are read in name order and the later file wins when the same key is defined twice for one locale.

## Source scanning

Source files (`.rb` and `.erb`) are scanned as text for translation calls: `t('...')`, `translate('...')`, `I18n.t('...')` and `I18n.translate('...')`, with or without parentheses and with or without a receiver. String arguments are unescaped. Dynamic keys with `#{...}` contribute a prefix that marks all matching keys as used and are reported as notes. Lazy lookups in ERB views under `app/views/` are resolved using the file path; lazy lookups elsewhere are reported as notes.

## Problem generation

- **Missing**: For each locale (except the reference, usually `en`), keys present in the reference but absent in the locale are reported.
- **Unused**: Keys not found in source and not under a dynamic prefix are reported per locale with file and line.
- **Placeholders**: Placeholders (`%{name}`) are compared between the reference and each locale.

Problems and notes are sorted for deterministic output. `Result#to_json` gives identical bytes on repeated runs.

## Decisions

- Use `YAML.safe_load` to prevent code execution.
- Treat plural groups as single keys to avoid false "missing" reports for individual plural variants.
- Support ignore patterns with simple wildcard matching.
- Prefer `en` as the reference locale for placeholder comparison.
- Read source as text; a call inside a comment counts as a use.
