# frozen_string_literal: true

require_relative "i18n_yaml_checker/version"
require_relative "i18n_yaml_checker/blank_input_error"
require_relative "i18n_yaml_checker/text"

# The namespace of the Trysac factory's Ruby libraries.
module Trysac
  # Finds missing, unused and inconsistent translation keys in Ruby i18n YAML locale files, with file and line for each problem
  module I18nYamlChecker
  end
end
