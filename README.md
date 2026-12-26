# i18n-yaml-checker

[![CI](https://github.com/Trysac/u740-i18n-yaml-checker/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/u740-i18n-yaml-checker/actions/workflows/ci.yml)

Finds missing, unused and inconsistent translation keys in Ruby i18n YAML locale files, with file and line for each problem. It compares locale files with each other and scans `.rb` and `.erb` source files for translation calls, without starting the application. It was tested on fixture folders, not on a running application.

## Installation

Since the gem is not yet published, install it directly from the repository:

```bash
gem build library.gemspec
gem install ./u740-i18n-yaml-checker-*.gem
```

Or add it to your Gemfile with a path:

```ruby
gem 'u740-i18n-yaml-checker', path: 'path/to/u740-i18n-yaml-checker', require: 'i18n_yaml_checker'
```

## Usage

### Rake task

Add to your `Rakefile`:

```ruby
require 'i18n_yaml_checker/tasks'
I18nYamlChecker::Tasks.new(locales: 'config/locales', source: 'app')
```

Then run `rake i18n:check`. It prints `no problems found` when clean, otherwise lists each problem and exits with status 1. Notes are printed as `note: ...` and do not fail the task. The gem installs no executable program.

### Programmatic API

```ruby
require 'i18n_yaml_checker'

result = I18nYamlChecker.check(locales: 'config/locales', source: 'app', ignore: ['devise.*'])
result.ok?        # true or false
result.problems   # array of human-readable problem strings
result.notes      # array of notes, including dynamic key patterns
result.to_json    # deterministic JSON; identical bytes on repeated runs
```

Options are `locales` (directory of YAML locale files), `source` (directory scanned for uses) and optional `ignore` (array of wildcard patterns). Keys matching an ignore pattern are excluded from all checks. `I18nYamlChecker::Error` is raised for YAML aliases, object tags and duplicate keys; the message includes the file name and, where known, the line.

Limits: the source is read as text, not compiled or executed; a call inside a comment therefore counts as a use. Lazy lookups such as `t('.title')` are resolved only in ERB views under `app/views`, using the file path (`app/views/users/show.html.erb` makes `users.show.title`); a lazy key outside a view is reported as a note. Dynamic keys such as `t("status.#{name}")` mark every key under `status.` as used and are reported as a note; a key with no fixed prefix, such as `t("#{name}")`, marks nothing as used and is reported as a note. Files are read in name order and, when two files define the same key for one locale, the later file wins. A hash with `other` and only plural categories (`zero`, `one`, `two`, `few`, `many`, `other`) is treated as one key. The checker does not translate text, edit locale files or read `.rb` locale files.

### Ignore patterns

Keys matching wildcard patterns (for example `devise.*`) are excluded from all checks.

### Which calls count as a use

`t` and `translate` with a literal key count, with or without parentheses and with or without a receiver: `t('a.b')`, `t("a.b")`, `t 'a.b'`, `I18n.t('a.b')`, `I18n.translate('a.b')` and `helpers.t('a.b')`. The source is read as text, so a call inside a comment also counts.

### Lazy lookup

In ERB views under `app/views`, the lazy form `t('.title')` resolves to the full key based on the file path. In `app/views/users/show.html.erb`, `t('.title')` becomes `users.show.title`. A lazy key outside a view cannot be resolved and is reported as a note.

### Dynamic keys

Keys built with string interpolation such as `t("status.#{name}")` mark every key under the prefix `status.` as used and are reported as a note. A key with no fixed start, such as `t("#{name}")`, marks nothing as used and is also reported as a note.

### Plural groups

A hash that has `other` and only plural categories (`zero`, `one`, `two`, `few`, `many`, `other`) is treated as a single key, because languages need different categories. Placeholders from all plural variants are merged.

### Several files for one locale

Files are read in name order. When two files define the same key for the same locale, the later file wins, as in the `i18n` gem.

### Safety

YAML files are parsed with `YAML.safe_load` using `permitted_classes: []` and `aliases: false`. Aliases, object tags and duplicate keys raise `I18nYamlChecker::Error` with the file and, where it is known, the line. The tool reads files only and loads no web framework. See [docs/SECURITY.md](docs/SECURITY.md) for the threat model.

## How to verify

Run the test suite:

```bash
bundle install
bundle exec rspec
```

Run the full quality gate:

```bash
ruby scripts/check.rb
```

The README examples were checked against fixture folders, not against a running application.

## Development

After checking out the repo, run `bundle install` to install dependencies. Then run the specs with `bundle exec rspec`.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE).
