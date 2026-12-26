# Security

## Threat model

Defended: untrusted YAML locale files passed to the checker. YAML is parsed with `YAML.safe_load` with `permitted_classes: []` and `aliases: false`, so object tags and aliases are rejected and no Ruby object is created from a tag. Duplicate keys are detected by traversing the Psych AST and raise `I18nYamlChecker::Error` with both line numbers where available. Parse errors, `Psych::DisallowedClass` and duplicate-key errors are caught and re-raised as `I18nYamlChecker::Error` including the file name and, where known, the line. Source files are read as text and are not evaluated or executed.

Not defended: denial of service from very large or deeply nested YAML files beyond the parser's own defaults; the checker adds no explicit file-size, nesting-depth or time limit. Path traversal and symlink attacks when the `locales` or `source` directories are attacker-controlled; paths are passed to file reads and no canonicalisation or symlink restriction is implemented beyond operating-system defaults. The checker reads only `.rb` and `.erb` source files and YAML locale files; it loads no web framework and makes no network requests. A translation call inside a comment counts as a use because source is read as text.

## Reporting a vulnerability

Please open a private security advisory on GitHub.
