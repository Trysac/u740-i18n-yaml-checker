# Project record

## Objective

Finds missing, unused and inconsistent translation keys in Ruby i18n YAML locale files, with file and line for each problem. The checker compares locale files with each other and with source code without starting the application.

## Scope

In scope: comparing YAML locale files, scanning `.rb` and `.erb` source for uses, reporting missing, unused and placeholder-inconsistent keys with file and line, wildcard ignore patterns, plural groups, lazy lookups in ERB views under `app/views`, dynamic keys as notes, deterministic JSON from `I18nYamlChecker::Result`, and the Rake task `i18n:check` from `I18nYamlChecker::Tasks`. The public API is `I18nYamlChecker.check` in the module `I18nYamlChecker`, documented in [README.md](../README.md).

Out of scope: translating text, editing locale files, reading `.rb` locale files, starting or loading an application or web framework, and installing a command-line program. The utility works on files only and is tested on fixture folders, not on a running application. Registry publishing is prepared but not uploaded.

## Timeline

| Date | Event                                                 |
| ---- | ----------------------------------------------------- |
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Measured values only; a value that has not been measured stays "pending measurement".

| Metric                  | Value               |
| ----------------------- | ------------------- |
| Tokens (input / output) | 3281904 / 215241    |
| Hours (human)           | pending measurement |
| Cost (USD)              | 0.2705              |
