# frozen_string_literal: true

RSpec.describe Dry::CLI::ExitError do
  # Force styling on, so that any styled text turned into a String would carry escape sequences.
  around do |example|
    Dry::CLI::Style.enabled = true
    Dry::CLI::Style.color_level = :ansi16
    example.run
  ensure
    Dry::CLI::Style.enabled = nil
    Dry::CLI::Style.color_level = nil
  end

  let(:text) { Dry::CLI::Style.bold.red["deploy failed"] }

  it "keeps a String message as it is" do
    error = described_class.new("config.yml not found")

    expect(error.message).to eq "config.yml not found"
    expect(error.styled_message).to eq "config.yml not found"
  end

  it "gives a plain #message and keeps the styled text for #styled_message" do
    error = described_class.new(text)

    expect(error.message).to eq "deploy failed"
    expect(error.styled_message).to be text
  end

  it "gives a subclass's own #message from #styled_message" do
    error_class = Class.new(described_class) do
      def initialize = super("ignored")
      def message = "overridden"
    end

    expect(error_class.new.styled_message).to eq "overridden"
  end

  describe "#exception" do
    subject(:error) { described_class.new(Dry::CLI::Style.red["deploy failed:\n\nlong output"]) }

    it "returns the error itself when given no message" do
      expect(error.exception).to be error
    end

    it "drops the old styled text when given a plain message" do
      expect(error.exception("deploy failed").styled_message).to eq "deploy failed"
    end

    it "handles new styled text just as #initialize does" do
      copy = error.exception(text)

      expect(copy.message).to eq "deploy failed"
      expect(copy.styled_message).to be text
    end
  end
end
