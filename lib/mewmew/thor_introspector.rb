# frozen_string_literal: true

require "stringio"

begin
  require "mcp"
rescue LoadError
  raise LoadError, "MCP gem is required. Add 'mcp' to your Gemfile."
end

module Mewmew
  # Introspects Thor CLI classes and extracts command information
  class ThorIntrospector
    attr_reader :thor_class

    def initialize(thor_class)
      @thor_class = thor_class
      validate_thor_class!
    end

    # Get all commands from the Thor class
    def commands
      @commands ||= thor_class.commands.reject { |name, _| %w[help mcp].include?(name) }
    end

      # Convert Thor commands to MCP tools
  def to_mcp_tools
    commands.map do |name, command|
      create_tool_class(name, command, thor_class)
    end
  end

  private

  def create_tool_class(command_name, thor_command, thor_class)
    # Dynamically create a tool class that inherits from MCP::Tool
    Class.new(MCP::Tool) do
      # Set the tool metadata
      tool_name command_name
      description thor_command.description || "Execute the #{command_name} command"

      # Build input schema from method signature and options
      schema_properties = {}
      schema_required = []

      # Handle command arguments from method signature
      method = thor_class.instance_method(command_name.to_sym)
      method.parameters.each do |param_type, param_name|
        case param_type
        when :req
          schema_properties[param_name] = {
            type: "string",
            description: "#{param_name.to_s.capitalize} argument"
          }
          schema_required << param_name.to_s
        when :opt
          schema_properties[param_name] = {
            type: "string",
            description: "#{param_name.to_s.capitalize} argument (optional)"
          }
        when :rest
          schema_properties[param_name] = {
            type: "array",
            items: { type: "string" },
            description: "Additional #{param_name.to_s.capitalize} arguments"
          }
        end
      end

      # Handle command options
      if thor_command.options
        thor_command.options.each do |option_name, option|
          next if option_name == :help

          schema = {
            description: option.description || "#{option.name.to_s.gsub('_', ' ').capitalize} option"
          }

          case option.type
          when :boolean
            schema[:type] = "boolean"
            schema[:default] = option.default if !option.default.nil?
          when :numeric
            schema[:type] = "number"
            schema[:default] = option.default if !option.default.nil?
          when :array
            schema[:type] = "array"
            schema[:items] = { type: "string" }
            schema[:default] = option.default if option.default
          else
            schema[:type] = "string"
            schema[:default] = option.default if option.default
          end

          schema_properties[option_name] = schema
        end
      end

      input_schema(properties: schema_properties, required: schema_required)

      # Define the class method to execute the command
      define_singleton_method :call do |server_context: nil, **args|
        begin
          # Create a new instance of the Thor class
          thor_instance = thor_class.new

          # Extract arguments and options
          method = thor_class.instance_method(command_name.to_sym)
          arg_names = method.parameters
            .select { |type, _| [:req, :opt].include?(type) }
            .map { |_, name| name }

          command_args = []
          options = {}

          args.each do |key, value|
            key_sym = key.to_sym
            if arg_names.include?(key_sym)
              arg_index = arg_names.index(key_sym)
              command_args[arg_index] = value
            else
              options[key_sym] = value
            end
          end

          # Fill in missing arguments with nil
          command_args.fill(nil, command_args.length, arg_names.length - command_args.length) if arg_names.any?

          # Set up Thor instance with options
          thor_instance.options = thor_instance.options.merge(options) if options.any?

          # Capture output
          original_stdout = $stdout
          stdout_capture = StringIO.new

          # Only capture stdout, leave stderr for debug output
          $stdout = stdout_capture

          begin
            thor_instance.send(command_name, *command_args.compact)

            stdout_content = stdout_capture.string
            output = stdout_content.empty? ? "Command executed successfully" : stdout_content
          ensure
            $stdout = original_stdout
          end

          MCP::Tool::Response.new([{
            type: "text",
            text: output
          }])
        rescue => e
          MCP::Tool::Response.new([{
            type: "text",
            text: "Error executing command '#{command_name}': #{e.message}"
          }], true)
        end
      end
    end
  end

    private

    def validate_thor_class!
      # Check if the class inherits from any Thor-like class
      unless thor_like_class?(thor_class)
        raise Error, "Class must inherit from Thor or a Thor-like class. Got: #{thor_class} with superclass: #{thor_class.superclass}"
      end
    end

    def thor_like_class?(klass)
      return false unless klass.is_a?(Class)

      # Check the inheritance chain for Thor-like classes
      current_class = klass
      while current_class && current_class != Object
        parent = current_class.superclass
        if parent && (parent.name == "Thor" || parent.name&.end_with?("::Thor"))
          return true
        end
        current_class = parent
      end

      false
    end
  end
end
