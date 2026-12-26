# frozen_string_literal: true

require "spec_helper"
require "open3"
require "i18n_yaml_checker/tasks"
require "support/fixture_app"

RSpec.describe I18nYamlChecker::Tasks do
  include FixtureApp

  before do
    locale("en.yml", "en:\n  greeting: Hello\n  farewell: Bye\n")
    write("app/a.rb", "t('greeting')\nt('farewell')\nt(\"status.\#{name}\")\n")
  end

  def invoke
    Rake.with_application do
      described_class.new(locales: "config/locales", source: "app")
      Rake::Task["i18n:check"].invoke
    end
  end

  it "defines `i18n:check`, which prints `no problems found` and the notes when clean" do
    expect { invoke }.to output(/\Anote: dynamic key pattern: status\.\*.*\nno problems found\n\z/).to_stdout
  end

  it "fails when there is a problem" do
    locale("es.yml", "es:\n  greeting: Hola\n")

    expect { expect { invoke }.to raise_error(SystemExit) { |error| expect(error.status).to eq(1) } }
      .to output(/missing es\.farewell/).to_stdout
  end

  it "runs `rake i18n:check` as a separate process with exit code 1" do
    locale("es.yml", "es:\n  greeting: Hola\n")
    File.write("Rakefile", "require 'i18n_yaml_checker/tasks'\nI18nYamlChecker::Tasks.new\n")
    library = File.expand_path("../../lib", __dir__)

    output, _errors, status = Open3.capture3({ "RUBYLIB" => library }, Gem.ruby, "-S", "rake", "i18n:check")

    expect(output).to include("missing es.farewell")
    expect(status.exitstatus).to eq(1)
  end
end
