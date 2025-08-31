# frozen_string_literal: true

require_relative "lib/mewmew/version"

Gem::Specification.new do |spec|
  spec.name = "mewmew"
  spec.version = Mewmew::VERSION
  spec.authors = ["Martin Emde"]
  spec.email = ["me@martinemde.com"]

  spec.summary = "Make any thor command an MCP"
  spec.description = "Load any Thor CLI directly as a StdIO MCP server"
  spec.homepage = "https://github.com/martinemde/mewmew"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/martinemde/mewmew"
  spec.metadata["changelog_uri"] = "https://github.com/martinemde/mewmew/blob/main/CHANGELOG.md"

  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .github/ .standard.yml])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "mcp"
  spec.add_dependency "thor"
end
