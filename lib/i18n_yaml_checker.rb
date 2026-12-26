# frozen_string_literal: true

require_relative "trysac/i18n_yaml_checker/version"
require_relative "i18n_yaml_checker/error"
require_relative "i18n_yaml_checker/result"
require_relative "i18n_yaml_checker/locale_file"
require_relative "i18n_yaml_checker/source_scanner"
require_relative "i18n_yaml_checker/checker"

# Finds missing, unused and inconsistent translation keys in Ruby i18n YAML locale files.
module I18nYamlChecker
  # Runs the checker on the given directories and returns a Result.
  # @param locales [String] path to the directory of YAML locale files.
  # @param source [String] path to the directory of source files.
  # @param ignore [Array<String>] wildcard patterns for keys to ignore.
  # @return [Result] the result containing problems and notes.
  def self.check(locales:, source:, ignore: [])
    Checker.new(locales: locales, source: source, ignore: ignore).check
  end
end
