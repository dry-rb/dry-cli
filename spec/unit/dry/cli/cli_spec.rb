# frozen_string_literal: true

RSpec.describe "CLI" do
  context "when registry" do
    context "passing module" do
      include_examples "Commands", WithRegistry
      include_examples "Rendering", WithRegistry
      include_examples "Subcommands", WithRegistry
      include_examples "Inherited commands", WithBlock
      include_examples "Third-party gems", WithRegistry
      include_examples "External params", WithRegistry
    end

    context "passing block" do
      include_examples "Commands", WithBlock
      include_examples "Rendering", WithBlock
      include_examples "Subcommands", WithBlock
      include_examples "Inherited commands", WithBlock
      include_examples "Third-party gems", WithBlock
      include_examples "External params", WithBlock
    end

    context "passing block with no arguments" do
      include_examples "Commands", WithZeroArityBlock
      include_examples "Rendering", WithZeroArityBlock
      include_examples "Subcommands", WithZeroArityBlock
      include_examples "Inherited commands", WithZeroArityBlock
      include_examples "Third-party gems", WithZeroArityBlock
      include_examples "External params", WithZeroArityBlock
    end
  end

  context "optional argument with required values" do
    let(:cli) do
      Class.new(Dry::CLI::Command) do
        argument :first, required: true, values: %w[one two]
        argument :second, required: false, values: %w[one two]

        def call(first:, second: nil)
          puts "first: #{first}, second: #{second}"
        end
      end.then { Dry.CLI(_1) }
    end

    it "does not fail when optional argument is missing" do
      result = capture_output { cli.call(arguments: ["one"]) }
      expect(result).to eq("first: one, second: \n")
    end
  end

  context "with command" do
    let(:cli) { Dry.CLI(Baz::CLI) }
    let(:cmd) { File.basename($PROGRAM_NAME, File.extname($PROGRAM_NAME)) }

    it "shows help" do
      output = capture_output { cli.call(arguments: ["-h"]) }
      expected_output = <<~OUTPUT
        Command:
          rspec

        Usage:
          rspec MANDATORY_ARG [OPTIONAL_ARG]

        Description:
          Baz command line interface

        Arguments:
          MANDATORY_ARG                          # REQUIRED Mandatory argument
          OPTIONAL_ARG                           # Optional argument (has to have default value in call method)

        Options:
          --option-one=VALUE, -1 VALUE           # Option one
          --[no-]boolean-option, -b              # Option boolean
          --option-with-default=VALUE, -d VALUE  # Option default, default: "test"
          --help, -h                             # Print this help
      OUTPUT
      expect(output).to eq(expected_output)
    end

    it "with required_argument" do
      output = capture_output { cli.call(arguments: ["first_arg"]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test\"}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test\"}\n"
        )
      end
    end

    it "with optional_arg" do
      output = capture_output { cli.call(arguments: %w[first_arg opt_arg]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: opt_arg. " \
          "Options: {:option_with_default=>\"test\"}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: opt_arg. " \
          "Options: {option_with_default: \"test\"}\n"
        )
      end
    end

    it "with underscored option_one" do
      output = capture_output { cli.call(arguments: %w[first_arg --option_one=test2]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test\", :option_one=>\"test2\"}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test\", option_one: \"test2\"}\n"
        )
      end
    end

    it "with option_one alias" do
      output = capture_output { cli.call(arguments: %w[first_arg -1 test2]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test\", :option_one=>\"test2\"}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test\", option_one: \"test2\"}\n"
        )
      end
    end

    it "with underscored boolean_option" do
      output = capture_output { cli.call(arguments: %w[first_arg --boolean_option]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test\", :boolean_option=>true}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test\", boolean_option: true}\n"
        )
      end
    end

    it "with boolean_option alias" do
      output = capture_output { cli.call(arguments: %w[first_arg -b]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test\", :boolean_option=>true}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test\", boolean_option: true}\n"
        )
      end
    end

    it "with underscoreed option_with_default alias" do
      output = capture_output { cli.call(arguments: %w[first_arg --option_with_default=test3]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test3\"}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test3\"}\n"
        )
      end
    end

    it "with combination of aliases" do
      output = capture_output { cli.call(arguments: %w[first_arg -bd test3]) }

      if RUBY_VERSION < "3.4"
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {:option_with_default=>\"test3\", :boolean_option=>true}\n"
        )
      else
        expect(output).to eq(
          "mandatory_arg: first_arg. optional_arg: optional_arg. " \
          "Options: {option_with_default: \"test3\", boolean_option: true}\n"
        )
      end
    end
  end

  context "IO streams" do
    it "uses custom stdout for help output" do
      registry = Module.new do
        extend Dry::CLI::Registry
        register "foo", Class.new(Dry::CLI::Command) { desc "A foo command"; def call(*); end }
      end
      cli = Dry::CLI.new(registry)

      io = StringIO.new
      cli.call(arguments: ["foo", "--help"], stdout: io, exit: ->(_) {})
      expect(io.string).to include("A foo command")
    end

    it "uses custom stderr for error output" do
      registry = Module.new do
        extend Dry::CLI::Registry
        register "foo", Class.new(Dry::CLI::Command) { desc "A foo command"; def call(*); end }
      end
      cli = Dry::CLI.new(registry)

      io = StringIO.new
      cli.call(arguments: ["foo", "--unknown"], stderr: io, exit: ->(_) {})
      expect(io.string).to eq(<<~ERROR)
        Error: unknown option --unknown

        Usage: rspec foo
        Run "rspec foo --help" for more information.
      ERROR
    end

    it "passes stdin to command and writes to custom stdout" do
      command_class = Class.new(Dry::CLI::Command) do
        def call(**)
          stdout.puts stdin.gets
        end
      end
      cli = Dry.CLI(command_class)

      input = StringIO.new("hello\n")
      output = StringIO.new
      cli.call(arguments: [], stdin: input, stdout: output)
      expect(output.string).to eq("hello\n")
    end
  end

  context "exiting" do
    let(:exit_codes) { [] }
    let(:exit) { ->(code) { exit_codes << code } }
    let(:stdout) { StringIO.new }
    let(:stderr) { StringIO.new }

    def call_cli(cli, arguments)
      cli.call(arguments:, stdout:, stderr:, exit:)
    end

    it "exits with the code a command throws" do
      command = Class.new(Dry::CLI::Command) do
        def call(**)
          stdout.puts "before"
          throw :exit, 3
          stdout.puts "after" # rubocop:disable Lint/UnreachableCode
        end
      end

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq [3]
      expect(stdout.string).to eq "before\n"
    end

    it "exits with 0 when a command throws without a code" do
      command = Class.new(Dry::CLI::Command) { def call(**) = throw(:exit) }

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq [0]
    end

    it "does not exit when a command finishes normally" do
      command = Class.new(Dry::CLI::Command) { def call(**) = stdout.puts("done") }

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq []
      expect(stdout.string).to eq "done\n"
    end

    it "exits from a before callback without running the command or after callbacks" do
      command = Class.new(Dry::CLI::Command) { def call(**) = stdout.puts("command") }
      cli = Dry.CLI do |c|
        c.register "run", command
        c.before("run") { throw :exit, 2 }
        c.after("run") { stdout.puts "after" }
      end

      call_cli(cli, %w[run])

      expect(exit_codes).to eq [2]
      expect(stdout.string).to eq ""
    end

    it "exits with the code an after callback throws" do
      command = Class.new(Dry::CLI::Command) { def call(**) = stdout.puts("command") }
      cli = Dry.CLI do |c|
        c.register "run", command
        c.after("run") { throw :exit, 4 }
      end

      call_cli(cli, %w[run])

      expect(exit_codes).to eq [4]
      expect(stdout.string).to eq "command\n"
    end

    it "exits with 0 after printing help" do
      command = Class.new(Dry::CLI::Command) { desc "A command"; def call(**) = stdout.puts("ran") }

      call_cli(Dry.CLI(command), %w[--help])

      expect(exit_codes).to eq [0]
      expect(stdout.string).to include "A command"
      expect(stdout.string).not_to include "ran"
    end

    it "exits with 1 for an invalid option" do
      command = Class.new(Dry::CLI::Command) { def call(**) = stdout.puts("command") }

      call_cli(Dry.CLI(command), %w[--unknown])

      expect(exit_codes).to eq [1]
      expect(stderr.string).to include "unknown option"
      expect(stdout.string).to eq ""
    end

    it "exits with 1 for an unknown command" do
      cli = Dry.CLI { |c| c.register "run", Class.new(Dry::CLI::Command) { def call(**) = nil } }

      call_cli(cli, %w[rnu])

      expect(exit_codes).to eq [1]
      expect(stderr.string).to include "run"
    end

    it "exits with 128 plus the signal number when interrupted" do
      command = Class.new(Dry::CLI::Command) { def call(**) = raise(Interrupt) }

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq [130]
    end

    it "prints an ExitError's message and exits with 1" do
      command = Class.new(Dry::CLI::Command) do
        def call(**) = raise(Dry::CLI::ExitError, "config.yml not found")
      end

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq [1]
      expect(stderr.string).to eq "config.yml not found\n"
    end

    it "exits with an ExitError's own exit code" do
      command = Class.new(Dry::CLI::Command) do
        def call(**) = raise(Dry::CLI::ExitError.new("deploy failed", exit_code: 2))
      end

      call_cli(Dry.CLI(command), [])

      expect(exit_codes).to eq [2]
      expect(stderr.string).to eq "deploy failed\n"
    end

    it "handles subclasses of ExitError raised from a callback" do
      error_class = Class.new(Dry::CLI::ExitError)
      command = Class.new(Dry::CLI::Command) { def call(**) = stdout.puts("command") }
      cli = Dry.CLI do |c|
        c.register "run", command
        c.before("run") { raise error_class, "not allowed" }
      end

      call_cli(cli, %w[run])

      expect(exit_codes).to eq [1]
      expect(stderr.string).to eq "not allowed\n"
      expect(stdout.string).to eq ""
    end

    it "exits with 1 when an ExitError has no exit code" do
      nil_code_error = Class.new(Dry::CLI::ExitError) do
        def initialize(message) = super(message, exit_code: nil)
      end
      no_super_error = Class.new(Dry::CLI::ExitError) do
        def initialize = nil # rubocop:disable Lint/MissingSuper
        def message = "no super"
      end
      nil_code_command = Class.new(Dry::CLI::Command)
      nil_code_command.define_method(:call) { |**| raise nil_code_error, "nil code" }
      no_super_command = Class.new(Dry::CLI::Command)
      no_super_command.define_method(:call) { |**| raise no_super_error }

      call_cli(Dry.CLI(nil_code_command), [])
      call_cli(Dry.CLI(no_super_command), [])

      expect(exit_codes).to eq [1, 1]
      expect(stderr.string).to eq "nil code\nno super\n"
    end

    describe "styled ExitError messages" do
      let(:terminal) { StringIO.new.tap { |io| def io.tty? = true } }
      let(:command) do
        Class.new(Dry::CLI::Command) do
          def call(**) = raise(Dry::CLI::ExitError.new(style.bold.red["deploy failed"], exit_code: 2))
        end
      end

      around do |example|
        Dry::CLI::Style.color_level = :ansi16
        example.run
      ensure
        Dry::CLI::Style.color_level = nil
      end

      it "prints styled text to a stderr that is a terminal" do
        Dry.CLI(command).call(arguments: [], stdout:, stderr: terminal, exit:)

        expect(exit_codes).to eq [2]
        expect(terminal.string).to eq "\e[1;31mdeploy failed\e[0m\n"
      end

      it "prints plain text to a stderr that is not a terminal, even when stdout is one" do
        original_stdout = $stdout
        $stdout = terminal

        call_cli(Dry.CLI(command), [])

        expect(exit_codes).to eq [2]
        expect(stderr.string).to eq "deploy failed\n"
      ensure
        $stdout = original_stdout
      end
    end

    it "does not rescue other errors" do
      command = Class.new(Dry::CLI::Command) do
        def call(**) = raise(Dry::CLI::Error, "a bug")
      end

      expect { call_cli(Dry.CLI(command), []) }.to raise_error(Dry::CLI::Error, "a bug")
      expect(exit_codes).to eq []
    end

    it "returns the command's result when it finishes normally" do
      command = Class.new(Dry::CLI::Command) { def call(**) = :result }

      expect(call_cli(Dry.CLI(command), [])).to eq :result
    end

    it "passes false and true through to exit" do
      failing = Class.new(Dry::CLI::Command) { def call(**) = throw(:exit, false) }
      passing = Class.new(Dry::CLI::Command) { def call(**) = throw(:exit, true) }

      call_cli(Dry.CLI(failing), [])
      call_cli(Dry.CLI(passing), [])

      expect(exit_codes).to eq [false, true]
    end

    it "exits with an ExitError's code even when stderr is closed" do
      closed_stderr = Object.new.tap { |io| def io.puts(*) = raise(Errno::EPIPE) }
      command = Class.new(Dry::CLI::Command) do
        def call(**) = raise(Dry::CLI::ExitError.new("deploy failed", exit_code: 2))
      end

      Dry.CLI(command).call(arguments: [], stdout:, stderr: closed_stderr, exit:)

      expect(exit_codes).to eq [2]
    end

    it "exits through Kernel#exit by default" do
      command = Class.new(Dry::CLI::Command) { def call(**) = throw(:exit, 5) }

      expect { Dry.CLI(command).call(arguments: [], stdout:, stderr:) }
        .to raise_error(SystemExit) { |error| expect(error.status).to eq 5 }
    end
  end

  context "commands registered as instances" do
    let(:command) do
      Class.new(Dry::CLI::Command) do
        def call(**) = puts("wrote it")
      end
    end

    it "writes to the streams the CLI was given" do
      out = StringIO.new
      cli = Dry.CLI { |c| c.register "run", command.new }

      cli.call(arguments: %w[run], stdout: out, stderr: StringIO.new)

      expect(out.string).to eq "wrote it\n"
    end

    it "writes to the CLI's streams, even when built with a stream of its own" do
      cmd_stdout = StringIO.new
      cli_stdout = StringIO.new
      cli = Dry.CLI { |c| c.register "run", command.new(stdout: cmd_stdout) }

      cli.call(arguments: %w[run], stdout: cli_stdout, stderr: StringIO.new)

      expect(cli_stdout.string).to eq "wrote it\n"
      expect(cmd_stdout.string).to be_empty
    end

    it "leaves the registered command as it found it" do
      instance = command.new
      cli_stdout = StringIO.new
      cli = Dry.CLI { |c| c.register "run", instance }

      cli.call(arguments: %w[run], stdout: cli_stdout, stderr: StringIO.new)
      direct_stdout = capture_output { instance.call }

      # Had we set the streams on the registered command itself, this second call would have gone to
      # the CLI's stream too
      expect(direct_stdout).to eq "wrote it\n"
      expect(cli_stdout.string).to eq "wrote it\n"
    end

    it "uses the streams given for each run" do
      cli = Dry.CLI { |c| c.register "run", command.new }
      first_stdout = StringIO.new
      second_stdout = StringIO.new

      cli.call(arguments: %w[run], stdout: first_stdout, stderr: StringIO.new)
      cli.call(arguments: %w[run], stdout: second_stdout, stderr: StringIO.new)

      expect(first_stdout.string).to eq "wrote it\n"
      expect(second_stdout.string).to eq "wrote it\n"
    end
  end

  context "styling" do
    let(:command) do
      Class.new(Dry::CLI::Command) do
        def call(**)
          stdout.puts Dry::CLI::Style.green["done"]
          stderr.puts Dry::CLI::Style.bold.red["Uh oh"]
        end
      end
    end

    let(:terminal) { StringIO.new.tap { |io| def io.tty? = true } }
    let(:file) { StringIO.new }

    # Pin color_level so we can rely on which escape sequences to test for below.
    around do |example|
      Dry::CLI::Style.color_level = :ansi16
      example.run
      Dry::CLI::Style.color_level = nil
    end

    it "styles a terminal and leaves the stream redirected alongside it plain" do
      Dry.CLI(command).call(arguments: [], stdout: terminal, stderr: file)

      expect(terminal.string).to eq "\e[32mdone\e[0m\n"
      expect(file.string).to eq "Uh oh\n"
    end

    it "keeps color on the terminal when it is the other stream redirected" do
      Dry.CLI(command).call(arguments: [], stdout: file, stderr: terminal)

      expect(file.string).to eq "done\n"
      expect(terminal.string).to eq "\e[1;31mUh oh\e[0m\n"
    end

    it "styles nothing when neither stream is a terminal" do
      err = StringIO.new

      Dry.CLI(command).call(arguments: [], stdout: file, stderr: err)

      expect(file.string).to eq "done\n"
      expect(err.string).to eq "Uh oh\n"
    end
  end

  context "with required options" do
    let(:cli) { Dry.CLI(command_class) }
    let(:cmd) { File.basename($PROGRAM_NAME, File.extname($PROGRAM_NAME)) }

    let(:command_class) do
      Class.new(Dry::CLI::Command) do
        argument :name, required: true, desc: "Name"
        option :host, required: true, aliases: %w[H], desc: "Host"
        option :port, required: true, desc: "Port"
        option :env, required: true, default: "development", desc: "Env"

        def call(**params)
          puts params.map { |key, value| "#{key}=#{value}" }.sort.join(" ")
        end
      end
    end

    it "shows help, marking required options without defaults as required" do
      output = capture_output { cli.call(arguments: %w[--help]) }

      expect(output).to eq <<~OUTPUT
        Command:
          #{cmd}

        Usage:
          #{cmd} NAME

        Arguments:
          NAME                    # REQUIRED Name

        Options:
          --host=VALUE, -H VALUE  # REQUIRED Host
          --port=VALUE            # REQUIRED Port
          --env=VALUE             # Env, default: "development"
          --help, -h              # Print this help
      OUTPUT
    end

    it "accepts required options given by name or alias, and fills defaults" do
      output = capture_output { cli.call(arguments: %w[app -H example.com --port=80]) }

      expect(output).to eq("env=development host=example.com name=app port=80\n")
    end

    it "names a missing required option" do
      error = capture_error { cli.call(arguments: %w[app --host=example.com]) }

      expect(error).to eq(
        "Error: missing required option --port\n\n" \
        "Usage: #{cmd} NAME --host=VALUE --port=VALUE\n" \
        "Run \"#{cmd} --help\" for more information.\n"
      )
    end

    it "names several missing required options" do
      error = capture_error { cli.call(arguments: %w[app]) }

      expect(error).to eq(
        "Error: missing required options --host, --port\n\n" \
        "Usage: #{cmd} NAME --host=VALUE --port=VALUE\n" \
        "Run \"#{cmd} --help\" for more information.\n"
      )
    end

    it "names missing required options after missing arguments" do
      error = capture_error { cli.call(arguments: []) }

      expect(error).to eq(
        "Error: missing required argument NAME\n" \
        "Error: missing required options --host, --port\n\n" \
        "Usage: #{cmd} NAME --host=VALUE --port=VALUE\n" \
        "Run \"#{cmd} --help\" for more information.\n"
      )
    end

    it "does not mention given options when only arguments are missing" do
      error = capture_error { cli.call(arguments: %w[--host=example.com --port=80]) }

      expect(error).to eq(
        "Error: missing required argument NAME\n\n" \
        "Usage: #{cmd} NAME --host=VALUE --port=VALUE\n" \
        "Run \"#{cmd} --help\" for more information.\n"
      )
    end

    context "with a required boolean option" do
      let(:command_class) do
        Class.new(Dry::CLI::Command) do
          option :force, type: :boolean, required: true

          def call(force:)
            puts "force=#{force}"
          end
        end
      end

      it "accepts the negated form" do
        output = capture_output { cli.call(arguments: %w[--no-force]) }

        expect(output).to eq("force=false\n")
      end
    end

    it "shows required options in the usage line, before any subcommands" do
      command_class = Class.new(Dry::CLI::Command) do
        option :env, required: true, aliases: %w[e]

        def call(**); end
      end
      subcommand_class = Class.new(Dry::CLI::Command)

      cli = Dry::CLI.new do |c|
        c.register "deploy", command_class do |prefix|
          prefix.register "status", subcommand_class
        end
      end

      error = capture_error { cli.call(arguments: %w[deploy]) }

      expect(error).to eq(
        "Error: missing required option --env\n\n" \
        "Usage: rspec deploy --env=VALUE | rspec deploy SUBCOMMAND\n" \
        "Run \"rspec deploy --help\" for more information.\n"
      )
    end
  end

  context "with a required array argument" do
    let(:cli) { Dry.CLI(command_class) }

    let(:command_class) do
      Class.new(Dry::CLI::Command) do
        argument :task, required: true
        argument :dirs, type: :array, required: true

        def call(**params)
          puts params.map { |key, value| "#{key}=#{value.inspect}" }.sort.join(" ")
        end
      end
    end

    it "gives every remaining value to the array argument, leaving none in args" do
      output = capture_output { cli.call(arguments: %w[test lib spec]) }

      expect(output).to eq "dirs=[\"lib\", \"spec\"] task=\"test\"\n"
    end

    it "names the array argument when it gets no values" do
      stderr = StringIO.new
      exit_codes = []

      cli.call(arguments: %w[test], stderr:, exit: ->(code) { exit_codes << code })

      expect(stderr.string).to start_with "Error: missing required argument DIRS\n"
      expect(exit_codes).to eq [1]
    end
  end

  context "with an optional array argument with a default" do
    let(:cli) { Dry.CLI(command_class) }

    let(:command_class) do
      Class.new(Dry::CLI::Command) do
        argument :task
        argument :dirs, type: :array, default: %w[lib]

        def call(task: nil, dirs: nil, **)
          puts "task=#{task.inspect} dirs=#{dirs.inspect}"
        end
      end
    end

    it "uses the default when the arguments before it are given" do
      output = capture_output { cli.call(arguments: %w[test]) }

      expect(output).to eq "task=\"test\" dirs=[\"lib\"]\n"
    end
  end

  context "args" do
    let(:cli) { Dry.CLI(command_class) }

    def call_with(*arguments)
      capture_output { cli.call(arguments:) }
    end

    context "with required and optional arguments" do
      let(:command_class) do
        Class.new(Dry::CLI::Command) do
          argument :src, required: true
          argument :dest

          def call(src:, dest: nil, args: [])
            puts "src=#{src.inspect} dest=#{dest.inspect} args=#{args.inspect}"
          end
        end
      end

      it "leaves out the values given to optional arguments" do
        expect(call_with("a", "b", "c", "d")).to eq "src=\"a\" dest=\"b\" args=[\"c\", \"d\"]\n"
      end

      it "is empty when every value goes to an argument" do
        expect(call_with("a", "b")).to eq "src=\"a\" dest=\"b\" args=[]\n"
      end
    end

    context "with an optional array argument" do
      let(:command_class) do
        Class.new(Dry::CLI::Command) do
          argument :task
          argument :dirs, type: :array

          def call(task: nil, dirs: nil, args: [])
            puts "task=#{task.inspect} dirs=#{dirs.inspect} args=#{args.inspect}"
          end
        end
      end

      it "gives every remaining value to the array argument, leaving none in args" do
        expect(call_with("test", "lib", "spec")).to eq "task=\"test\" dirs=[\"lib\", \"spec\"] args=[]\n"
      end
    end
  end
end
