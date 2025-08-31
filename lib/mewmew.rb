# frozen_string_literal: true

require_relative "mewmew/version"
require_relative "mewmew/thor_introspector"
require_relative "mewmew/mcp_integration"

module Mewmew
  class Error < StandardError; end

  class << self
    # Convert a Thor CLI class to MCP tools and start a server
    def serve_cli(thor_class, **server_options)
      McpIntegration.new(thor_class, **server_options).serve
    end

    # Get MCP tools for a Thor CLI class without starting server
    def tools_for_cli(thor_class)
      ThorIntrospector.new(thor_class).to_mcp_tools
    end
  end
end
