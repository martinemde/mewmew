# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "standard/rake"

desc "Run integration tests"
task :test do
  puts "🧪 Running MCP Integration Tests"
  puts "=" * 50

  # Run smoke test first
  puts "\n🔥 Running smoke test..."
  sh "bundle exec ruby test/smoke_test.rb"

  # Run full integration tests
  puts "\n🚀 Running full integration tests..."
  sh "bundle exec ruby test/integration_test.rb"

  puts "\n✨ All tests completed successfully!"
end

task default: %i[spec standard test]
