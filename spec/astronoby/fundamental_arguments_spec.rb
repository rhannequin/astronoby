# frozen_string_literal: true

RSpec.describe Astronoby::FundamentalArguments do
  tau = 2 * Math::PI
  t = 0.25

  describe "::delaunay" do
    it "matches ERFA fal03, falp03, faf03, fad03 and faom03" do
      expected = [
        4.794085160399308,
        6.235916072658593,
        5.127362541668211,
        0.25530583156951625,
        -6.256820027069237 % tau
      ]

      arguments = described_class.delaunay(t)

      arguments.zip(expected).each do |argument, value|
        expect(argument).to be_within(1e-12).of(value)
      end
    end
  end

  describe "::venus" do
    it "matches ERFA fave03" do
      expect(described_class.venus(t)).to be_within(1e-12).of(0.897687757911946)
    end
  end

  describe "::earth" do
    it "matches ERFA fae03" do
      expect(described_class.earth(t))
        .to be_within(1e-12).of(1.7507338842853315)
    end
  end

  describe "::general_precession" do
    it "matches ERFA fapa03" do
      expect(described_class.general_precession(t))
        .to be_within(1e-15).of(0.006095774181875)
    end
  end
end
