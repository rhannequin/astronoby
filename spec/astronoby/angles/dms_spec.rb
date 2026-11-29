# frozen_string_literal: true

RSpec.describe Astronoby::Dms do
  describe "#format" do
    it "formats properly" do
      dms = described_class.new("+", 10, 11, 12.5)

      expect(dms.format).to eq("+10° 11′ 12.5″")
    end

    it "rounds the arcseconds to the precision" do
      dms = described_class.new("+", 10, 11, 12.34567)

      expect(dms.format).to eq("+10° 11′ 12.3457″")
    end

    it "rounds the arcseconds of a negative angle symmetrically" do
      dms = described_class.new("-", 10, 11, 12.34567)

      expect(dms.format).to eq("-10° 11′ 12.3457″")
    end

    it "rounds the arcseconds to a custom precision" do
      dms = described_class.new("+", 10, 11, 12.5001)

      expect(dms.format(precision: 0)).to eq("+10° 11′ 13″")
    end

    it "carries a rounding to 60 arcseconds into the arcminutes" do
      dms = described_class.new("+", 10, 11, 59.99996)

      expect(dms.format).to eq("+10° 12′ 0.0″")
    end

    it "carries a rounding to 60 arcminutes into the degrees" do
      dms = described_class.new("+", 10, 59, 59.99996)

      expect(dms.format).to eq("+11° 0′ 0.0″")
    end

    it "carries a rounding to 60 arcseconds at a precision of 0" do
      dms = described_class.new("+", 10, 59, 59.6)

      expect(dms.format(precision: 0)).to eq("+11° 0′ 0″")
    end

    it "carries a negative angle away from zero" do
      dms = described_class.new("-", 10, 59, 59.99996)

      expect(dms.format).to eq("-11° 0′ 0.0″")
    end

    it "does not wrap a rounding to a full circle" do
      dms = described_class.new("+", 359, 59, 59.99996)

      expect(dms.format).to eq("+360° 0′ 0.0″")
    end

    it "keeps the sign of a negative angle rounding to zero" do
      dms = described_class.new("-", 0, 0, 0.00001)

      expect(dms.format).to eq("-0° 0′ 0.0″")
    end
  end
end
