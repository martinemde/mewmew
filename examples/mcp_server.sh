#!/bin/bash
cd "$(dirname "$0")/.."
exec bundle exec ruby examples/example_cli.rb mcp
