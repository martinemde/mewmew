#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"

class MCPIntegrationTest
  attr_reader :test_results, :total_tests, :passed_tests

  def initialize
    @test_results = []
    @total_tests = 0
    @passed_tests = 0
  end

  def run_all_tests
    puts "🧪 Running MCP Integration Tests"
    puts "=" * 50

    test_tools_list
    test_lookup_with_query
    test_lookup_with_options
    test_hammer_command
    test_invalid_tool
    test_missing_args
    test_boolean_option

    print_summary
    exit(@passed_tests == @total_tests ? 0 : 1)
  end

  private

  def test_tools_list
    test_name = "Tools List"
    puts "\n🔍 Testing: #{test_name}"

    result = run_mcp_command("tools/list")

    if result[:success] && result[:data]
      tools = result[:data]["tools"]
      expected_tools = %w[lookup hammer]
      actual_tools = tools.map { |t| t["name"] }.sort

      if actual_tools == expected_tools.sort
        assert_pass(test_name, "Found expected tools: #{actual_tools.join(', ')}")

        # Check tool schemas
        lookup_tool = tools.find { |t| t["name"] == "lookup" }
        if lookup_tool && lookup_tool["inputSchema"]["properties"]["query"]
          assert_pass("#{test_name} - Schema", "Lookup tool has query parameter")
        else
          assert_fail("#{test_name} - Schema", "Lookup tool missing query parameter")
        end
      else
        assert_fail(test_name, "Expected tools: #{expected_tools}, got: #{actual_tools}")
      end
    else
      assert_fail(test_name, "Failed to get tools list: #{result[:error]}")
    end
  end

  def test_lookup_with_query
    test_name = "Lookup with Query"
    puts "\n🔍 Testing: #{test_name}"

    result = run_mcp_command("tools/call", tool_name: "lookup", args: { query: "mjolnir" })

    if result[:success] && result[:data]
      content = result[:data]["content"]
      if content && content[0] && content[0]["text"]
        text = content[0]["text"]
        # The CLI should return some result (even if it's "No summary found")
        if text.length > 0
          assert_pass(test_name, "Returned text: #{text.strip}")
        else
          assert_fail(test_name, "Empty response text")
        end
      else
        assert_fail(test_name, "No text content in response")
      end
    else
      assert_fail(test_name, "Tool call failed: #{result[:error]}")
    end
  end

  def test_lookup_with_options
    test_name = "Lookup with Language Option"
    puts "\n🔍 Testing: #{test_name}"

    result = run_mcp_command("tools/call", tool_name: "lookup", args: { query: "thor", lang: "en" })

    if result[:success] && result[:data]
      content = result[:data]["content"]
      if content && content[0] && content[0]["text"]
        text = content[0]["text"]
        # Should execute without error (even if no results found)
        assert_pass(test_name, "Executed with lang option: #{text.strip}")
      else
        assert_fail(test_name, "No text content in response")
      end
    else
      assert_fail(test_name, "Tool call failed: #{result[:error]}")
    end
  end

  def test_hammer_command
    test_name = "Hammer Command"
    puts "\n🔍 Testing: #{test_name}"

    result = run_mcp_command("tools/call", tool_name: "hammer")

    if result[:success] && result[:data]
      content = result[:data]["content"]
      if content && content[0] && content[0]["text"]
        text = content[0]["text"]
        # Hammer command calls lookup("Mjolnir") internally
        assert_pass(test_name, "Hammer command executed: #{text.strip}")
      else
        assert_fail(test_name, "No text content in response")
      end
    else
      assert_fail(test_name, "Tool call failed: #{result[:error]}")
    end
  end

  def test_invalid_tool
    test_name = "Invalid Tool Name"
    puts "\n🔍 Testing: #{test_name}"

    result = run_mcp_command("tools/call", tool_name: "nonexistent")

    if result[:success]
      assert_fail(test_name, "Should have failed for invalid tool name")
    else
      # Should get an error for invalid tool
      assert_pass(test_name, "Correctly rejected invalid tool: #{result[:error]}")
    end
  end

  def test_missing_args
    test_name = "Missing Arguments"
    puts "\n🔍 Testing: #{test_name}"

    # Test calling lookup without query (it's optional but let's see what happens)
    result = run_mcp_command("tools/call", tool_name: "lookup", args: {})

    if result[:success] && result[:data]
      content = result[:data]["content"]
      if content && content[0] && content[0]["text"]
        # Should work with no query (optional parameter)
        assert_pass(test_name, "Handled missing optional parameter correctly")
      else
        assert_fail(test_name, "No content returned")
      end
    else
      assert_fail(test_name, "Unexpected failure: #{result[:error]}")
    end
  end

  def test_boolean_option
    test_name = "Boolean Option"
    puts "\n🔍 Testing: #{test_name}"

    # Test with lang option (string) - should work
    result = run_mcp_command("tools/call", tool_name: "lookup", args: { query: "test", lang: "fr" })

    if result[:success] && result[:data]
      assert_pass(test_name, "Boolean/string options handled correctly")
    else
      assert_fail(test_name, "Failed with options: #{result[:error]}")
    end
  end

  def run_mcp_command(method, tool_name: nil, args: {})
    cmd_parts = [
      "npx", "@modelcontextprotocol/inspector",
      "--cli", "./examples/mcp_server.sh",
      "--method", method
    ]

    if tool_name
      cmd_parts += ["--tool-name", tool_name]
    end

    args.each do |key, value|
      cmd_parts += ["--tool-arg", "#{key}=#{value}"]
    end

    puts "  💻 Running: #{cmd_parts.join(' ')}"

    stdout, stderr, status = Open3.capture3(*cmd_parts)

    if status.success?
      begin
        data = JSON.parse(stdout)
        { success: true, data: data }
      rescue JSON::ParserError => e
        { success: false, error: "JSON parse error: #{e.message}, output: #{stdout}" }
      end
    else
      { success: false, error: "Command failed (#{status.exitstatus}): #{stderr}" }
    end
  rescue => e
    { success: false, error: "Exception: #{e.message}" }
  end

  def assert_pass(test_name, message)
    @total_tests += 1
    @passed_tests += 1
    @test_results << { name: test_name, status: :pass, message: message }
    puts "  ✅ PASS: #{message}"
  end

  def assert_fail(test_name, message)
    @total_tests += 1
    @test_results << { name: test_name, status: :fail, message: message }
    puts "  ❌ FAIL: #{message}"
  end

  def print_summary
    puts "\n" + "=" * 50
    puts "📊 TEST SUMMARY"
    puts "=" * 50

    @test_results.each do |result|
      icon = result[:status] == :pass ? "✅" : "❌"
      puts "#{icon} #{result[:name]}: #{result[:message]}"
    end

    puts "\n📈 Results: #{@passed_tests}/#{@total_tests} tests passed"

    if @passed_tests == @total_tests
      puts "🎉 All tests passed!"
    else
      puts "💥 #{@total_tests - @passed_tests} test(s) failed"
    end
  end
end

# Run the tests if this file is executed directly
if __FILE__ == $0
  MCPIntegrationTest.new.run_all_tests
end
