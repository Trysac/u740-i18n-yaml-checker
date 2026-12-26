# frozen_string_literal: true

module I18nYamlChecker
  # Compares the locale files with each other and with the keys the source files use.
  class Checker
    # @param locales [String] path to directory containing YAML locale files.
    # @param source [String] path to directory containing source files (.rb and .erb).
    # @param ignore [Array<String>] wildcard patterns for keys to ignore (e.g. "devise.*").
    def initialize(locales:, source:, ignore: [])
      @locales = locales
      @source = source
      @ignore = ignore.map { |pattern| /\A#{Regexp.escape(pattern).gsub('\*') { ".*" }}\z/ }
    end

    # Runs the check and returns a Result.
    # @return [Result]
    # @raise [Error] if a directory is missing or a locale file cannot be read safely.
    def check
      data = load_locales
      scanner = SourceScanner.new(@source)
      problems = missing(data) + unused(data, scanner) + placeholders(data)
      Result.new(problems: problems, notes: scanner.notes.to_a)
    end

    private

    # Files are read in name order and a later file replaces a key of an earlier one, as i18n does.
    def load_locales
      files = Dir.glob("**/*.{yml,yaml}", base: @locales).sort
      raise Error, "No YAML files found in #{@locales}" if files.empty?

      data = {}
      files.each do |name|
        LocaleFile.new(File.join(@locales, name)).entries.each do |locale, entries|
          (data[locale] ||= {}).merge!(entries.reject { |key, _entry| ignored?(key) })
        end
      end
      data
    end

    def ignored?(key)
      @ignore.any? { |pattern| pattern.match?(key) }
    end

    # `en` when it exists, otherwise the first locale by name; the others follow by name.
    def ordered_locales(data)
      data.keys.sort_by { |locale| [locale == "en" ? 0 : 1, locale] }
    end

    def missing(data)
      order = ordered_locales(data)
      data.values.flat_map(&:keys).uniq.flat_map do |key|
        with_key, without_key = order.partition { |locale| data[locale].key?(key) }
        without_key.map { |locale| "missing #{locale}.#{key} (defined in #{with_key.first})" }
      end
    end

    def unused(data, scanner)
      data.flat_map do |locale, entries|
        entries.reject { |key, _entry| scanner.used?(key) }
               .map { |key, entry| "unused #{locale}.#{key} #{entry.file}:#{entry.line}" }
      end
    end

    def placeholders(data)
      reference, *others = ordered_locales(data)
      return [] unless reference

      others.flat_map do |locale|
        data[locale].filter_map do |key, entry|
          expected = data[reference][key]
          difference = expected && difference(expected.placeholders, entry.placeholders)
          "placeholders #{locale}.#{key}: #{difference}" if difference
        end
      end
    end

    def difference(expected, actual)
      parts = { "missing" => expected - actual, "extra" => actual - expected }
      parts = parts.reject { |_label, names| names.empty? }
      parts.map { |label, names| "#{label} #{names.join(", ")}" }.join(", ") unless parts.empty?
    end
  end
end
