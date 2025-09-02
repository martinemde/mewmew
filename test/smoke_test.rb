#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"

puts "🔥 MCP Smoke Test"
puts "=" * 30

# Test 1: Basic server startup and tools list
puts "\n1. Testing basic server startup..."

stdout, stderr, status = Open3.capture3(
  "npx", "@modelcontextprotocol/inspector",
  "--cli", "./examples/mcp_server.sh",
  "--method", "tools/list"
)

if status.success?
  begin
    data = JSON.parse(stdout)
    tools = data["tools"]
    puts "✅ Server started successfully"
    puts "✅ Found #{tools.length} tools: #{tools.map { |t| t['name'] }.join(', ')}"
  rescue JSON::ParserError => e
    puts "❌ JSON parse error: #{e.message}"
    puts "Raw output: #{stdout}"
    exit 1
  end
else
  puts "❌ Server failed to start"
  puts "stderr: #{stderr}"
  puts "stdout: #{stdout}"
  exit 1
end

# Test 2: Simple tool call
puts "\n2. Testing simple tool call..."

stdout, stderr, status = Open3.capture3(
  "npx", "@modelcontextprotocol/inspector",
  "--cli", "./examples/mcp_server.sh",
  "--method", "tools/call",
  "--tool-name", "hammer"
)

if status.success?
  begin
    data = JSON.parse(stdout)
    content = data["content"]
    if content && content[0] && content[0]["text"]
      puts "✅ Tool call successful"
      puts "✅ Response: #{content[0]['text'].strip[0..100]}..."
    else
      puts "❌ No content in response"
      exit 1
    end
  rescue JSON::ParserError => e
    puts "❌ JSON parse error: #{e.message}"
    exit 1
  end
else
  puts "❌ Tool call failed"
  puts "stderr: #{stderr}"
  exit 1
end

puts "\n🎉 Smoke test passed! Ready for full integration tests."
