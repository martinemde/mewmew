# frozen_string_literal: true

begin
  require "mcp"
  require "mcp/server/transports/stdio_transport"
rescue LoadError
  raise LoadError, "MCP gem is required. Add 'mcp' to your Gemfile."
end

module Mewmew
  # Integrates Thor CLI with MCP server
  class McpIntegration
    attr_reader :thor_class, :server_options

    def initialize(thor_class, **server_options)
      @thor_class = thor_class
      @server_options = server_options
    end

    # Start the MCP stdio server
    def serve
      server = create_server
      transport = MCP::Server::Transports::StdioTransport.new(server)

      # Trap signals for graceful shutdown
      %w[INT TERM].each do |signal|
        Signal.trap(signal) do
          warn "\nShutting down MCP server..."
          transport.close
          exit(0)
        end
      end

      transport.open
    end

    # Create an MCP server with Thor tools
    def create_server
      tools = ThorIntrospector.new(thor_class).to_mcp_tools

      MCP::Server.new(
        name: server_name,
        version: server_version,
        tools: tools,
        **server_options
      )
    end

    private

    def server_name
      server_options[:name] || thor_class_name.downcase
    end

    def server_version
      server_options[:version] || "1.0.0"
    end

    def thor_class_name
      thor_class.name&.split("::")&.last || "ThorCLI"
    end
  end

  # Module to be included in Thor classes to add MCP functionality
  module ThorMcpExtension
    def self.included(base)
      base.extend(ClassMethods)
      # Automatically add the MCP command with default options
      base.add_mcp_command
    end

    module ClassMethods
      # Add the mcp command to the Thor class
      def add_mcp_command(**server_options)
        desc "mcp", "Start MCP (Model Context Protocol) server to expose CLI commands as tools"
        define_method :mcp do
          Mewmew.serve_cli(self.class, **server_options)
        end
      end
    end
  end
end
