# frozen_string_literal: true

RSpec.describe Astronoby::Hms do
  describe "#format" do
    it "formats properly" do
      expect(described_class.new(10, 11, 12.5).format).to eq("10h 11m 12.5s")
    end

    it "rounds the seconds to the precision" do
      hms = described_class.new(10, 11, 12.34567)

      expect(hms.format).to eq("10h 11m 12.3457s")
    end

    it "rounds the seconds to a custom precision" do
      hms = described_class.new(10, 11, 12.5001)

      expect(hms.format(precision: 0)).to eq("10h 11m 13s")
    end

    it "carries a rounding to 60 seconds into the minutes" do
      hms = described_class.new(10, 11, 59.99996)

      expect(hms.format).to eq("10h 12m 0.0s")
    end

    it "carries a rounding to 60 minutes into the hours" do
      hms = described_class.new(10, 59, 59.99996)

      expect(hms.format).to eq("11h 0m 0.0s")
    end

    it "carries a rounding to 60 seconds at a precision of 0" do
      hms = described_class.new(10, 59, 59.6)

      expect(hms.format(precision: 0)).to eq("11h 0m 0s")
    end

    it "shows the sign of a negative angle" do
      hms = described_class.new(1, 30, 0.0, sign: "-")

      expect(hms.format).to eq("-1h 30m 0.0s")
    end

    it "does not wrap a rounding to a full circle" do
      hms = described_class.new(23, 59, 59.99996)

      expect(hms.format).to eq("24h 0m 0.0s")
    end
  end
end
