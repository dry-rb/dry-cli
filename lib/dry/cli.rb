# frozen_string_literal: true

# Dry
#
# @since 0.1.0
module Dry
  # General purpose Command Line Interface (CLI) framework for Ruby
  #
  # @since 0.1.0
  class CLI
    require "dry/cli/version"
    require "dry/cli/errors"
    require "dry/cli/namespace"
    require "dry/cli/ansi"
    require "dry/cli/style"
    require "dry/cli/stream"
    require "dry/cli/style_mixin"
    require "dry/cli/command"
    require "dry/cli/registry"
    require "dry/cli/parser"
    require "dry/cli/usage"
    require "dry/cli/spell_checker"
    require "dry/cli/banner"
    require "dry/cli/inflector"
    require "dry/cli/dispatch"

    autoload :Spinner, "dry/cli/spinner"

    # Check if command
    #
    # @param command [Object] the command to check
    #
    # @return [Boolean] true if instance of `Dry::CLI::Command`
    #
    # @since 0.1.0
    # @api private
    def self.command?(command)
      inherits?(command, Command)
    end

    # Check if namespace
    #
    # @param namespace [Object] the namespace to check
    #
    # @return [Boolean] true if instance of `Dry::CLI::Namespace`
    #
    # @since 1.1.1
    # @api private
    def self.namespace?(namespace)
      inherits?(namespace, Namespace)
    end

    # Check if `obj` inherits from `klass`
    #
    # @param obj [Object] object to check
    # @param klass [Object] class that should be inherited
    #
    # @return [Boolean] true if `obj` inherits from `klass`
    #
    # @since 1.1.1
    # @api private
    def self.inherits?(obj, klass)
      case obj
      when Class
        obj.ancestors.include?(klass)
      else
        obj.is_a?(klass)
      end
    end

    # Returns the keyword args from `kwargs` that `callable` can accept, based on the params it
    # declares.
    #
    # A callable declaring a keyword splat param (`**`) or a positional param gets every keyword
    # arg. Any other callable gets only the keyword args that match its keyword params.
    #
    # Dry CLI uses this to call each command's `#call` and callbacks with only the keyword args that
    # they accept. Use this yourself if you wrap a command's `#call`, to ensure that you only pass
    # on the keyword args that the next `#call` accepts.
    #
    # @example
    #   class Deploy < Dry::CLI::Command
    #     def call(target:, force: false) = ...
    #   end
    #
    #   kwargs = {target: "production", env: "test"}
    #
    #   Dry::CLI.accepted_kwargs(Deploy.new.method(:call), kwargs)
    #   # => {target: "production"}
    #
    #   Dry::CLI.accepted_kwargs(proc { |**opts| opts }, kwargs)
    #   # => {target: "production", env: "test"}
    #
    # @param callable [Method, Proc] the method or proc to be called
    # @param kwargs [Hash] the keyword args to choose from
    #
    # @return [Hash] the keyword args that `callable` can accept
    #
    # @since 2.0.0
    # @api public
    def self.accepted_kwargs(callable, kwargs)
      Dispatch.accepted_kwargs(callable, kwargs)
    end

    # Create a new instance
    #
    # @param command_or_registry [Dry::CLI::Registry, Dry::CLI::Command]
    #   a registry or singular command
    # @param &block [Block] a configuration block for registry
    #
    # @return [Dry::CLI] the new instance
    # @since 0.1.0
    def initialize(command_or_registry = nil, &block)
      @kommand = command_or_registry if command?(command_or_registry)

      @registry =
        if block_given?
          anonymous_registry(&block)
        else
          command_or_registry
        end
    end

    # Invoke the CLI
    #
    # A command (or a before/after callback) can stop the CLI with an exit code by throwing `:exit`:
    #
    # ```
    # def call(**)
    #   stderr.puts "Something went wrong"
    #   throw :exit, 1
    # end
    # ```
    #
    # The CLI catches the throw and calls `exit` with the given code. A bare `throw :exit` exits
    # with 0. The CLI also exits this way after printing help (0) and after an error such as an
    # unknown option or command (1).
    #
    # A command can also raise {ExitError} (or a subclass). The CLI prints the error's
    # {ExitError#styled_message} to stderr, with no backtrace, then calls `exit` with the error's
    # `exit_code`.
    #
    # When nothing throws `:exit` or raises {ExitError}, the CLI returns normally and does not call
    # `exit`.
    #
    # @param arguments [Array<string>] the command line arguments (defaults to `ARGV`)
    # @param stderr [IO] the error output (defaults to `$stderr`)
    # @param stdin [IO] the standard input (defaults to `$stdin`)
    # @param stdout [IO] the standard output (defaults to `$stdout`)
    # @param exit [#call] called with the exit code when the CLI exits (defaults to `Kernel#exit`)
    #
    # @example Checking the exit code in a test
    #   exit_code = nil
    #   cli.call(arguments: ["foo", "--unknown"], exit: ->(code) { exit_code = code })
    #   exit_code # => 1
    #
    # @since 0.1.0
    def call(
      arguments: ARGV,
      stderr: $stderr,
      stdin: $stdin,
      stdout: $stdout,
      exit: Kernel.method(:exit)
    )
      @stderr, @stdin, @stdout, @exit = Stream.for(stderr), stdin, Stream.for(stdout), exit

      code = catch(:exit) do
        return kommand ? perform_command(arguments) : perform_registry(arguments)
      rescue ExitError => exception
        begin
          @stderr.puts(exception.styled_message)
        rescue Errno::EPIPE
          # Exit with the error's code even when stderr is closed
        end
        exception.exit_code
      end

      # Ensure a bare `throw :exit` (which gives a nil code) becomes a success.
      @exit.call(code.nil? ? 0 : code)
    rescue SignalException => exception
      signal_exception(exception)
    rescue Errno::EPIPE
      # no op
    end

    private

    # @since 0.6.0
    # @api private
    attr_reader :registry

    # @since 0.6.0
    # @api private
    attr_reader :kommand

    # @api private
    attr_reader :stderr

    # @api private
    attr_reader :stdin

    # @api private
    attr_reader :stdout

    # Invoke the CLI if singular command passed
    #
    # @param arguments [Array<string>] the command line arguments
    #
    # @since 0.6.0
    # @api private
    def perform_command(arguments)
      command, args = parse(kommand, arguments, [])
      command.call(**Dispatch.command_accepted_kwargs(command, args))
    end

    # Invoke the CLI if registry passed
    #
    # @param arguments [Array<string>] the command line arguments
    #
    # @since 0.6.0
    # @api private
    def perform_registry(arguments)
      result = registry.get(arguments)
      return spell_checker(result, arguments) unless result.found?

      command, args = parse(result.command, result.arguments, result.names)
      return stdout.puts(Usage.call(result)) unless command.respond_to?(:call)

      result.before_callbacks.run(command, **args)
      command.call(**Dispatch.command_accepted_kwargs(command, args))
      result.after_callbacks.run(command, **args)
    end

    # Parse arguments for a command.
    #
    # When the arguments include `--help` or `-h`, it prints the command's help to stdout and exits
    # with 0. When the arguments are invalid (such as an unknown option or a missing required
    # argument), it prints the error to stderr and exits with 1.
    #
    # @param command [Dry::CLI::Command, Class] the command to parse arguments for
    # @param arguments [Array<String>] the command line arguments for the command
    # @param names [Array<String>] the names used to find the command, for the program name
    #
    # @return [Array<Dry:CLI::Command, Array>] returns an array where the
    #   first element is a command and the second one is the list of arguments
    #
    # @since 0.6.0
    # @api private
    def parse(command, arguments, names)
      prog_name = ProgramName.call(names)

      result = Parser.call(command, arguments)

      return help(command, prog_name, long: result.long_help?) if result.help?

      return error(result, command, prog_name) if result.error?

      [build_command(command), result.arguments]
    end

    # @since 0.6.0
    # @api private
    def build_command(command)
      unless command.is_a?(Class)
        return command unless command.is_a?(Command)

        return command.with_streams(stderr:, stdin:, stdout:)
      end

      return command.new(stderr:, stdin:, stdout:) if CLI.command?(command)

      command.new
    end

    # @since 0.6.0
    # @api private
    def help(command, prog_name, long: false)
      stdout.puts Banner.call(command, prog_name, long: long)
      throw :exit, 0
    end

    # Prints an input error to stderr and exits with 1.
    #
    # Prints each of the result's errors after an `Error:` label, then a blank line, then the
    # command's usage line and where to get help. The label is bold red when stderr can show color:
    #
    #   Error: missing required argument DEST
    #
    #   Usage: foo copy SRC DEST --token=VALUE
    #   Run "foo copy --help" for more information.
    #
    # @since 0.6.0
    # @api private
    def error(result, command, prog_name)
      result.errors.each { |message| stderr.puts(error_message(message)) }
      stderr.puts
      stderr.puts(Parser.short_usage(command, prog_name))
      stderr.puts(%(Run "#{prog_name} --help" for more information.))
      throw :exit, 1
    end

    # Lists the commands under the given result.
    #
    # When no more arguments were given (such as `foo db` for a prefix with no command), or when
    # the next one is `--help` or `-h`, this lists the commands on stdout, as for a namespace.
    # Otherwise, the next argument is an unknown command or option, so this prints an error and the
    # commands to stderr, and exits with 1.
    #
    # @api private
    def spell_checker(result, arguments)
      next_argument = arguments[result.names.length]
      return stdout.puts(Usage.call(result)) if next_argument.nil? || HELP_FLAGS.include?(next_argument)

      stderr.puts(error_message(SpellChecker.call(result, arguments)), "")
      stderr.puts Usage.call(result)
      throw :exit, 1
    end

    # The arguments that ask for help.
    #
    # @api private
    HELP_FLAGS = %w[--help -h].freeze
    private_constant :HELP_FLAGS

    # The label printed before each input error.
    #
    # @api private
    ERROR_LABEL = Style.bold.red["Error:"]
    private_constant :ERROR_LABEL

    # Returns the given message after an `Error:` label, as styled text.
    #
    # The label comes first, so the text stays styled until it's written. The stream it's written
    # to then shows the label in color, or as plain text if it can't show color.
    #
    # @api private
    def error_message(message)
      ERROR_LABEL + " " + message
    end

    # Handles Exit codes for signals
    # Fatal error signal "n". Say 130 = 128 + 2 (SIGINT) or 137 = 128 + 9 (SIGKILL)
    #
    # @since 0.7.0
    # @api private
    def signal_exception(exception)
      @exit.call(128 + exception.signo)
    end

    # Check if command
    #
    # @param command [Object] the command to check
    #
    # @return [Boolean] true if instance of `Dry::CLI::Command`
    #
    # @since 0.1.0
    # @api private
    #
    # @see .command?
    def command?(command)
      CLI.command?(command)
    end

    # Generates registry in runtime
    #
    # @param &block [Block] configuration for the registry
    #
    # @return [Module] module extended with registry abilities and configured with a block
    #
    # @since 0.4.0
    # @api private
    def anonymous_registry(&block)
      registry = Module.new { extend(Dry::CLI::Registry) }
      if block.arity.zero?
        registry.instance_eval(&block)
      else
        yield(registry)
      end
      registry
    end
  end

  # Create a new instance
  #
  # @param registry_or_command [Dry::CLI::Registry, Dry::CLI::Command]
  #   a registry or singular command
  # @param &block [Block] a configuration block for registry
  #
  # @return [Dry::CLI] the new instance
  # @since 0.4.0
  def self.CLI(registry_or_command = nil, &block)
    CLI.new(registry_or_command, &block)
  end
end
