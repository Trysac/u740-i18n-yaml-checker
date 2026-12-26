# frozen_string_literal: true

module I18nYamlChecker
  # Finds the translation keys that `.rb` and `.erb` files use.
  class SourceScanner
    # A `t` with a receiver counts too: Rails code calls `helpers.t` and `view_context.t`.
    CALL = /(?:\bI18n\.(?:translate|t)|(?<![\w@$:])t)(?:\s*\(\s*|[ \t]+)("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')/m
    # Matches the Ruby code of an ERB tag, skipping comments and escaped tags.
    ERB_CODE = /<%(?![%#])(.*?)%>/m
    # Matches an unescaped `#{` inside a double-quoted key.
    INTERPOLATION = /(?<!\\)\#\{/

    # @return [Set<String>] one line per dynamic or unresolved key.
    attr_reader :notes

    # @param source [String] path of the directory with the `.rb` and `.erb` files.
    # @raise [Error] if the directory does not exist.
    def initialize(source)
      raise Error, "Source directory not found: #{source}" unless File.directory?(source)

      @keys = Set.new
      @prefixes = Set.new
      @notes = Set.new
      Dir.glob("**/*.{rb,erb}", base: source).each { |name| scan(File.join(source, name)) }
    end

    # A key is used by its own name, by a parent that returns the whole branch, by one of its plural
    # forms, or by a dynamic key with a matching start.
    # @param key [String] the dotted key without its locale.
    # @return [Boolean]
    def used?(key)
      names = key.split(".")
      return true if (1..names.size).any? { |size| @keys.include?(names.first(size).join(".")) }

      LocaleFile::PLURAL_KEYS.any? { |form| @keys.include?("#{key}.#{form}") } ||
        @prefixes.any? { |prefix| key.start_with?(prefix) }
    end

    private

    def scan(path)
      return unless File.file?(path)

      text = File.read(path, encoding: "BOM|UTF-8").scrub
      text = text.scan(ERB_CODE).join("\n") if path.end_with?(".erb")
      text.scan(CALL) { |(literal)| record(literal, path) }
    end

    def record(literal, path)
      fixed, dynamic = read_literal(literal)
      key = fixed.start_with?(".") ? resolve_lazy(fixed, path) : fixed
      if key.nil?
        @notes << "lazy key '#{fixed}' in #{path} is not in a view and was not checked"
      elsif dynamic
        record_dynamic(key, path)
      else
        @keys << key
      end
    end

    def record_dynamic(prefix, path)
      if prefix.empty?
        @notes << "dynamic key without a fixed start in #{path}: the keys it uses are not known"
      else
        @prefixes << prefix
        @notes << "dynamic key pattern: #{prefix}* (marks keys under prefix as used)"
      end
    end

    # @return [Array(String, Boolean)] the fixed start of the key and whether more text follows at run time.
    def read_literal(literal)
      body = literal[1..-2]
      fixed = literal.start_with?('"') ? body.split(INTERPOLATION, 2).first.to_s : body
      [fixed.gsub(/\\(.)/m, '\1'), fixed != body || fixed.end_with?(".")]
    end

    # Rails builds the scope from the view's path, without the underscore of a partial.
    def resolve_lazy(key, path)
      full = File.expand_path(path)
      view = full[%r{/app/views/(.+)\z}, 1] || full[%r{/views/(.+)\z}, 1]
      return nil unless view && path.end_with?(".erb")

      folder, name = File.split(view)
      parts = folder == "." ? [] : folder.split("/")
      [*parts, name.split(".").first.delete_prefix("_")].join(".") + key
    end
  end
end
