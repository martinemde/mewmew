#!/bin/bash
# Test runner for MCP integration tests

set -e

echo "🧪 MCP Integration Test Runner"
echo "=============================="

# Change to project root
cd "$(dirname "$0")/.."

echo "📍 Working directory: $(pwd)"

# Ensure bundle is available
echo "📦 Checking bundle..."
if ! command -v bundle &> /dev/null; then
    echo "❌ Bundle not found. Please install bundler."
    exit 1
fi

# Install dependencies
echo "📥 Installing dependencies..."
bundle install --quiet

# Run smoke test first
echo ""
echo "🔥 Running smoke test..."
bundle exec ruby test/smoke_test.rb

# Run full integration tests
echo ""
echo "🚀 Running full integration tests..."
bundle exec ruby test/integration_test.rb

echo ""
echo "✨ All tests completed successfully!"
