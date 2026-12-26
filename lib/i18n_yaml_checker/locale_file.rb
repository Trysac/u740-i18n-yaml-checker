# frozen_string_literal: true

require "psych"
require "yaml"

module I18nYamlChecker
  # Reads one YAML locale file into flat keys that remember their line and placeholders.
  class LocaleFile
    # One translation key: where it is written and the placeholders its text uses.
    Entry = Data.define(:file, :line, :placeholders)

    # The CLDR plural categories; a mapping with only these keys is one translation.
    PLURAL_KEYS = %w[zero one two few many other].freeze
    # Matches `%{name}` and `%<name>`, but not the escaped `%%{name}`.
    PLACEHOLDER = /(?<!%)%(?:\{(\w+)\}|<(\w+)>)/

    # @param path [String] path of the YAML file, used as given in every message.
    def initialize(path)
      @path = path
    end

    # @return [Hash{String => Hash{String => Entry}}] the entries of each locale by dotted key.
    # @raise [Error] if the file is not safe, valid YAML with one mapping per locale.
    def entries
      root = parse
      raise Error, "#{@path}: expected a mapping at top level" unless root.is_a?(Psych::Nodes::Mapping)

      check_duplicates(root)
      pairs(root).to_h { |key, value| [key.value, locale_entries(key, value)] }
    end

    private

    # The safe load comes first: it refuses object tags and aliases before anything else reads the file.
    def parse
      content = File.read(@path, encoding: "BOM|UTF-8")
      YAML.safe_load(content, permitted_classes: [Symbol], aliases: false, filename: @path)
      # Psych.parse returns false, not nil, for an empty file.
      (Psych.parse(content, filename: @path) || nil)&.root
    rescue Psych::Exception => e
      raise Error, "#{@path}: #{e.message.delete_prefix("(#{@path}): ")}"
    end

    def pairs(mapping)
      list = mapping.children.each_slice(2).to_a
      odd = list.map(&:first).find { |key| !key.is_a?(Psych::Nodes::Scalar) }
      raise Error, "#{@path}:#{odd.start_line + 1}: only plain text keys are supported" if odd

      list
    end

    def check_duplicates(node)
      if node.is_a?(Psych::Nodes::Mapping)
        first_lines = {}
        pairs(node).map(&:first).each { |key| check_key(key, first_lines) }
      end
      (node.children || []).each { |child| check_duplicates(child) }
    end

    def check_key(key, first_lines)
      line = key.start_line + 1
      first = first_lines[key.value]
      raise Error, "Duplicate key '#{key.value}' in #{@path} at lines #{first} and #{line}" if first

      first_lines[key.value] = line
    end

    def locale_entries(key, value)
      return flatten(value) if value.is_a?(Psych::Nodes::Mapping)
      return {} if value.is_a?(Psych::Nodes::Scalar) && value.value.empty?

      raise Error, "#{@path}:#{key.start_line + 1}: expected a mapping under locale '#{key.value}'"
    end

    def flatten(mapping, prefix = "", result = {})
      pairs(mapping).each do |key, value|
        name = "#{prefix}#{key.value}"
        if value.is_a?(Psych::Nodes::Mapping) && !plural_group?(value)
          flatten(value, "#{name}.", result)
        else
          result[name] = Entry.new(file: @path, line: key.start_line + 1, placeholders: placeholders(value))
        end
      end
      result
    end

    # `other` is the one category every language has; Japanese, for example, has no `one`.
    def plural_group?(mapping)
      keys = pairs(mapping).map { |key, _value| key.value }
      keys.include?("other") && (keys - PLURAL_KEYS).empty?
    end

    def placeholders(node)
      texts = node.is_a?(Psych::Nodes::Scalar) ? [node.value] : scalars(node)
      texts.flat_map { |text| text.scan(PLACEHOLDER).flatten.compact }.uniq.sort
    end

    def scalars(node)
      node.children.flat_map { |child| child.is_a?(Psych::Nodes::Scalar) ? [child.value] : scalars(child) }
    end
  end
end
