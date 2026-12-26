# Testing

## Running

```sh
bundle exec rspec        # the spec suite
ruby scripts/check.rb    # every gate, as CI and the factory run it
```

## Policy

- Line coverage of `lib/` (measured by SimpleCov) must stay at or above 80 %; the gate fails below it, and `# :nocov:` or `# simplecov:disable` comments in `lib/` fail it too.
- Specs exercise the public API. They assert every observable effect: returned values, raised errors (`raise_error`) and their messages.
- Each bug fix starts with a failing spec that reproduces it.
- Specs are deterministic: no network, no wall clock, no dependence on order (RSpec runs them in random order).

## Tiers

There is one test tier. The suite runs with `bundle exec rspec` locally and with `ruby scripts/check.rb` in CI; it uses no network and no remote service. No external-tool conformance tier or setup script exists.

## Layout

Specs live in `spec/`, mirroring `lib/`, and start with `require "spec_helper"`. Fixtures go in `spec/fixtures/`. The suite covers the public API `I18nYamlChecker.check` and the Result object, missing and unused keys with file and line, literal calls in `.rb` and `.erb`, lazy lookups in `app/views`, dynamic keys as notes, placeholder differences, plural groups, ignore patterns, safe YAML loading and duplicate-key errors, deterministic `to_json`, and the Rake task. The Rake-task spec starts `rake i18n:check` as a separate process with `Open3.capture3` on a fixture application and checks that its output contains `missing es.farewell` and its exit code is 1.
