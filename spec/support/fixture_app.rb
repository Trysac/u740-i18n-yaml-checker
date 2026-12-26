# frozen_string_literal: true

require "fileutils"
require "tmpdir"

# Writes a small application to a temporary folder and runs the example inside it.
module FixtureApp
  def self.included(group)
    group.around do |example|
      Dir.mktmpdir { |dir| Dir.chdir(dir) { example.run } }
    end
  end

  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def locale(name, text)
    write("config/locales/#{name}", text)
  end

  # @return [String] a named placeholder as the locale files write it.
  def slot(name)
    "%{#{name}}"
  end

  def check(source: "app", ignore: [])
    FileUtils.mkdir_p("app")
    I18nYamlChecker.check(locales: "config/locales", source: source, ignore: ignore)
  end
end
