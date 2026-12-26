# frozen_string_literal: true

require "json"

module I18nYamlChecker
  # Immutable result of a check. Contains sorted problem and note strings.
  # `to_json` produces deterministic output.
  class Result
    # @return [Array<String>] sorted list of problems found.
    attr_reader :problems

    # @return [Array<String>] sorted list of informational notes.
    attr_reader :notes

    # @param problems [Array<String>] problems, will be sorted.
    # @param notes [Array<String>] notes, will be sorted.
    def initialize(problems: [], notes: [])
      @problems = problems.sort.freeze
      @notes = notes.sort.freeze
      freeze
    end

    # @return [Boolean] true if no problems were found.
    def ok?
      problems.empty?
    end

    # Returns a JSON representation with stable ordering.
    # @return [String] JSON string.
    def to_json(*_args)
      JSON.generate(ok: ok?, problems: problems, notes: notes)
    end
  end
end
