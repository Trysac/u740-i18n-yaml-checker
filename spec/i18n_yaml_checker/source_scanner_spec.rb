# frozen_string_literal: true

require "spec_helper"
require "support/fixture_app"

RSpec.describe I18nYamlChecker::SourceScanner do
  include FixtureApp

  def scan(path, text)
    write(path, text)
    described_class.new("app")
  end

  ["t('a.b')", 't("a.b")', "I18n.t('a.b')", "I18n.translate('a.b')", "t 'a.b', count: 1", "t(\n  'a.b')"].each do |call|
    it "finds the key in #{call.inspect} in Ruby and ERB files" do
      expect(scan("app/a.rb", "x = #{call}\n").used?("a.b")).to be(true)
      expect(scan("app/b.erb", "<p><%= #{call} %></p>").used?("a.b")).to be(true)
    end
  end

  it "does not take other methods, ERB text or ERB comments for uses" do
    scan("app/a.rb", "format('a.b')\nset('a.b')\n")

    expect(scan("app/b.erb", "t('a.b') <%# t('a.b') %>").used?("a.b")).to be(false)
  end

  {
    "app/views/users/show.html.erb" => "users.show.title",
    "app/views/users/_form.turbo_stream.erb" => "users.form.title",
    "app/views/admin/users/index.html.erb" => "admin.users.index.title"
  }.each do |path, key|
    it "resolves the lazy form in #{path} to #{key}" do
      expect(scan(path, "<%= t('.title') %>").used?(key)).to be(true)
    end
  end

  it "notes a lazy key outside the views" do
    scanner = scan("app/controllers/users_controller.rb", "t('.done')\n")

    expect(scanner.notes.to_a)
      .to eq(["lazy key '.done' in app/controllers/users_controller.rb is not in a view and was not checked"])
  end

  it "marks every key under a dynamic key as used and adds a note" do
    scanner = scan("app/a.rb", "t(\"status.\#{name}\")\n")

    expect([scanner.used?("status.on"), scanner.used?("statuses")]).to eq([true, false])
    expect(scanner.notes.to_a).to eq(["dynamic key pattern: status.* (marks keys under prefix as used)"])
  end

  it "notes a dynamic key without a fixed start and marks nothing" do
    scanner = scan("app/a.rb", "t(\"\#{scope}.title\")\n")

    expect(scanner.used?("a.title")).to be(false)
    expect(scanner.notes.to_a).to eq(["dynamic key without a fixed start in app/a.rb: the keys it uses are not known"])
  end

  it "counts a parent key as a use of the keys below it" do
    scanner = scan("app/a.rb", "t('users')\n")

    expect([scanner.used?("users.show.title"), scanner.used?("users_list")]).to eq([true, false])
  end

  it "accepts a receiver, as in the Rails `helpers.t`" do
    expect(scan("app/a.rb", "helpers.t('a.b')\n").used?("a.b")).to be(true)
  end

  it "reads escaped quotes" do
    expect(scan("app/a.rb", "t('it\\'s')\n").used?("it's")).to be(true)
  end
end
