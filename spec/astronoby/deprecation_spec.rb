# frozen_string_literal: true

RSpec.describe Astronoby::Deprecation, :deprecations do
  describe "::warn" do
    it "warns once per entry point, at the caller's line" do
      owner = Class.new

      expect {
        2.times do
          described_class.warn(owner, :call, uplevel: 0) do
            ["Old#call", "sky.new_call"]
          end
        end
      }.to output(
        "#{__FILE__}:#{__LINE__ - 5}: warning: Old#call is deprecated and " \
        "will be removed in Astronoby 0.14.0, use Astronoby::Sky instead: " \
        "sky.new_call\n"
      ).to_stderr
    end

    it "names another replacement than Sky" do
      owner = Class.new

      expect {
        described_class.warn(owner, :call, instead: "Old.new_call") do
          ["Old.call", "Old.new_call(argument)"]
        end
      }.to output(
        /use Old\.new_call instead: Old\.new_call\(argument\)\n\z/
      ).to_stderr
    end

    it "says when there is no replacement" do
      owner = Class.new

      expect {
        described_class.warn(owner, :call) { ["Old.call", nil] }
      }.to output(
        /Old\.call is deprecated and will be removed in Astronoby 0\.14\.0, with no replacement\n\z/
      ).to_stderr
    end

    it "warns again for another entry point of the same owner" do
      owner = Class.new

      expect {
        described_class.warn(owner, :first) { ["Old#first", "sky.first"] }
        described_class.warn(owner, :second) { ["Old#second", "sky.second"] }
      }.to output(/Old#first.*\n.*Old#second/).to_stderr
    end

    it "tags the warning as deprecated when Ruby shows deprecation warnings" do
      owner = Class.new
      allow(Warning).to receive(:warn)
      shown = Warning[:deprecated]

      begin
        Warning[:deprecated] = true
        described_class.warn(owner, :call) { ["Old#call", "sky.call"] }
      ensure
        Warning[:deprecated] = shown
      end

      expect(Warning).to have_received(:warn)
        .with(/Old#call is deprecated/, category: :deprecated)
    end

    it "warns without a category when Ruby hides deprecation warnings" do
      owner = Class.new
      allow(Warning).to receive(:warn)
      shown = Warning[:deprecated]

      begin
        Warning[:deprecated] = false
        described_class.warn(owner, :call) { ["Old#call", "sky.call"] }
      ensure
        Warning[:deprecated] = shown
      end

      expect(Warning).to have_received(:warn)
        .with(/Old#call is deprecated/, category: nil)
    end

    it "stays silent inside another deprecated call" do
      owner = Class.new

      expect {
        described_class.nested do
          described_class.warn(owner, :call) { ["Old#call", "sky.call"] }
        end
      }.not_to output.to_stderr
    end
  end
end
