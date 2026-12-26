# frozen_string_literal: true

require "rake"
require "rake/tasklib"
require_relative "../i18n_yaml_checker"

module I18nYamlChecker
  # Defines the `i18n:check` Rake task.
  class Tasks < ::Rake::TaskLib
    # @param locales [String] path to locale directory.
    # @param source [String] path to source directory.
    # @param ignore [Array<String>] wildcard patterns for keys to ignore.
    def initialize(locales: "config/locales", source: "app", ignore: [])
      super()
      @locales = locales
      @source = source
      @ignore = ignore
      define
    end

    private

    def define
      namespace :i18n do
        desc "Check i18n YAML files for missing, unused and inconsistent keys"
        task(:check) { check }
      end
    end

    def check
      result = I18nYamlChecker.check(locales: @locales, source: @source, ignore: @ignore)
      result.notes.each { |note| puts "note: #{note}" }
      puts(result.ok? ? "no problems found" : result.problems)
      exit 1 unless result.ok?
    end
  end
end
