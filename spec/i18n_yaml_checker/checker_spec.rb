# frozen_string_literal: true

require "spec_helper"
require "support/fixture_app"

RSpec.describe I18nYamlChecker::Checker do
  include FixtureApp

  describe "missing keys" do
    before { write("app/a.rb", "t('greeting')\nt('farewell')\n") }

    it "names the locale that has the key" do
      locale("en.yml", "en:\n  greeting: Hello\n  farewell: Bye\n")
      locale("es.yml", "es:\n  greeting: Hola\n")

      expect(check.problems).to eq(["missing es.farewell (defined in en)"])
      expect(check.ok?).to be(false)
    end

    it "also checks the reference locale" do
      locale("en.yml", "en:\n  greeting: Hello\n")
      locale("es.yml", "es:\n  greeting: Hola\n  farewell: Adiós\n")

      expect(check.problems).to eq(["missing en.farewell (defined in es)"])
    end

    it "reports every key of a locale without translations" do
      locale("en.yml", "en:\n  greeting: Hello\n")
      locale("es.yml", "es:\n")

      expect(check.problems).to eq(["missing es.greeting (defined in en)"])
    end

    it "joins the files of one locale, with both extensions and in subfolders" do
      locale("en.yml", "en:\n  greeting: Hello\n")
      locale("more/en.yaml", "en:\n  farewell: Bye\n")
      locale("es.yml", "es:\n  greeting: Hola\n  farewell: Adiós\n")

      expect(check.problems).to be_empty
    end
  end

  describe "unused keys" do
    it "reports the file and the 1-based line" do
      locale("en.yml", "en:\n  greeting: Hello\n  # kept for the old site\n  old_key: Old\n")
      write("app/a.rb", "t('greeting')\n")

      expect(check.problems).to eq(["unused en.old_key config/locales/en.yml:4"])
    end

    it "gives each nested key its own line" do
      locale("en.yml", "en:\n  a:\n    title: A\n  b:\n    title: B\n")

      expect(check.problems).to eq(
        ["unused en.a.title config/locales/en.yml:3", "unused en.b.title config/locales/en.yml:5"]
      )
    end

    it "keeps keys that YAML would read as booleans as they are written" do
      locale("en.yml", "en:\n  answers:\n    no: No\n")

      expect(check.problems).to eq(["unused en.answers.no config/locales/en.yml:3"])
    end
  end

  describe "placeholders" do
    before { write("app/a.rb", "t('hello')\n") }

    # Placeholder names are reported as in: "Hello %{name}" vs "Hola %{nombre}".
    it "reports missing and extra names" do
      locale("en.yml", "en:\n  hello: \"Hello #{slot(:name)}\"\n")
      locale("es.yml", "es:\n  hello: \"Hola #{slot(:nombre)}\"\n")

      expect(check.problems).to eq(["placeholders es.hello: missing name, extra nombre"])
    end

    it "accepts another order, the format form and an escaped percent sign" do
      locale("en.yml", "en:\n  hello: \"#{slot(:a)} %<b>d\"\n")
      locale("es.yml", "es:\n  hello: \"%<b>d #{slot(:a)} %#{slot(:c)}\"\n")

      expect(check.problems).to be_empty
    end
  end

  describe "plural groups" do
    it "counts `one` and `other` as one key" do
      locale("en.yml", "en:\n  messages:\n    one: One\n    other: Many\n")
      locale("es.yml", "es:\n  greeting: Hola\n")
      write("app/a.rb", "t('greeting')\n")

      expect(check.problems).to include(
        "missing es.messages (defined in en)", "unused en.messages config/locales/en.yml:2"
      )
      expect(check.problems.grep(/messages\./)).to be_empty
    end

    it "matches languages with different plural forms" do
      locale("en.yml", "en:\n  messages:\n    one: One\n    other: Many\n")
      locale("ja.yml", "ja:\n  messages:\n    other: Many\n")
      write("app/a.rb", "t('messages.one')\n")

      expect(check.problems).to be_empty
    end
  end

  describe "ignored keys" do
    before { locale("en.yml", "en:\n  devise:\n    title: T\n  devised: D\n") }

    it "leaves out only the keys that match (ignore: ['devise.*'])" do
      expect(check(ignore: ["devise.*"]).problems).to eq(["unused en.devised config/locales/en.yml:4"])
    end

    it "leaves out everything with a single star" do
      expect(check(ignore: ["*"]).ok?).to be(true)
    end
  end

  describe "errors" do
    it "refuses a missing source folder" do
      locale("en.yml", "en:\n  a: A\n")

      expect { check(source: "nowhere") }.to raise_error(I18nYamlChecker::Error, /nowhere/)
    end

    it "refuses a folder without locale files" do
      expect { check }.to raise_error(I18nYamlChecker::Error, %r{config/locales})
    end
  end

  describe "result" do
    it "gives identical JSON bytes on two runs" do
      locale("en.yml", "en:\n  b: B\n  a: A\n")
      write("app/a.rb", "t(\"status.\#{name}\")\n")
      result = check
      first = result.to_json

      expect(result.to_json).to eq(first)
      expect(first).to include("unused en.a config/locales/en.yml:3")
    end
  end
end
