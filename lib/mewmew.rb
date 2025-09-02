# frozen_string_literal: true

require_relative "mewmew/version"
require_relative "mewmew/thor_introspector"
require_relative "mewmew/mcp_integration"

module Mewmew
  class Error < StandardError; end

  # Auto-detect Thor classes and include MCP functionality
  def self.included(base)
    # Check if the base class is a Thor class by looking for Thor inheritance
    if thor_class?(base)
      base.include(Mewmew::ThorMcpExtension)
    end
  end

  class << self
    # Convert a Thor CLI class to MCP tools and start a server
    def serve_cli(thor_class, **server_options)
      McpIntegration.new(thor_class, **server_options).serve
    end

    # Get MCP tools for a Thor CLI class without starting server
    def tools_for_cli(thor_class)
      ThorIntrospector.new(thor_class).to_mcp_tools
    end

    private

    # Check if a class is a Thor class
    def thor_class?(klass)
      # Check if it's a subclass of Thor or includes Thor::Base
      return true if defined?(::Thor) && klass <= ::Thor
      return true if defined?(::Thor::Base) && klass.include?(::Thor::Base)
      false
    rescue
      false
    end
  end
end
