# frozen_string_literal: true

RSpec.describe Astronoby::RiseTransitSetCrossing do
  it "tells which crossing it is" do
    instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1, 5, 50, 23))

    crossing = described_class.new(instant: instant, kind: :rising)

    expect(crossing.instant).to eq(instant)
    expect(crossing.kind).to eq(:rising)
    expect(crossing).to be_rising
    expect(crossing).not_to be_transit
    expect(crossing).not_to be_setting
  end

  it "is a transit or a setting for those kinds" do
    instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1, 11, 40, 15))

    transit = described_class.new(instant: instant, kind: :transit)
    setting = described_class.new(instant: instant, kind: :setting)

    expect(transit).to be_transit
    expect(setting).to be_setting
    expect(setting).not_to be_rising
  end
end
