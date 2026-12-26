# frozen_string_literal: true

require "spec_helper"
require "support/fixture_app"

RSpec.describe I18nYamlChecker::LocaleFile do
  include FixtureApp

  def entries(text)
    File.write("en.yml", text)
    described_class.new("en.yml").entries
  end

  it "raises an error with the file name and creates no object for a Ruby object tag" do
    allow(Object).to receive(:allocate).and_call_original

    expect { entries("en:\n  bad: !ruby/object:Object {}\n") }.to raise_error(I18nYamlChecker::Error, /en\.yml.*Object/)
    expect(Object).not_to have_received(:allocate)
  end

  it "reads YAML with YAML.safe_load" do
    allow(YAML).to receive(:safe_load).and_call_original

    entries("en:\n  a: A\n")

    expect(YAML).to have_received(:safe_load)
  end

  it "reports a duplicate key with both lines" do
    expect { entries("en:\n  a:\n    x: 1\n    y: 2\n    x: 3\n") }
      .to raise_error(I18nYamlChecker::Error, "Duplicate key 'x' in en.yml at lines 3 and 5")
  end

  it "refuses aliases" do
    expect { entries("en:\n  a: &a\n    x: 1\n  b: *a\n") }.to raise_error(I18nYamlChecker::Error, /en\.yml.*[Aa]lias/)
  end

  it "refuses invalid YAML and names the file once" do
    expect { entries("en: [\n") }.to raise_error(I18nYamlChecker::Error) { |error|
      expect(error.message.scan("en.yml").size).to eq(1)
    }
  end

  it "refuses a file that is not a mapping of locales" do
    ["", "- a\n", "en: text\n", "en:\n  ? [a, b]\n  : c\n"].each do |text|
      expect { entries(text) }.to raise_error(I18nYamlChecker::Error, /en\.yml/)
    end
  end

  it "collects the placeholders of lists and plural forms" do
    list = "  list:\n    - \"#{slot(:b)}\"\n    - \"#{slot(:a)}\"\n"
    plural = "  n:\n    one: One\n    other: \"#{slot(:count)}\"\n"
    found = entries("en:\n#{list}#{plural}")

    expect(found["en"].transform_values(&:placeholders)).to eq("list" => %w[a b], "n" => %w[count])
  end
end
