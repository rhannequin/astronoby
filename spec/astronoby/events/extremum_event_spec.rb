# frozen_string_literal: true

RSpec.describe Astronoby::ExtremumEvent do
  describe "#distance" do
    it "returns the extreme distance" do
      instant = Astronoby::Instant.from_time(Time.utc(2026, 1, 3))
      distance = Astronoby::Distance.from_kilometers(147_099_894)

      event = described_class.new(instant, distance)

      expect(event.distance).to eq(distance)
    end
  end

  describe "#value" do
    it "returns the same distance" do
      instant = Astronoby::Instant.from_time(Time.utc(2026, 1, 3))
      distance = Astronoby::Distance.from_kilometers(147_099_894)

      event = described_class.new(instant, distance)

      expect(event.value).to eq(event.distance)
    end

    it "warns that it is deprecated", :deprecations do
      instant = Astronoby::Instant.from_time(Time.utc(2026, 1, 3))
      distance = Astronoby::Distance.from_kilometers(147_099_894)
      event = described_class.new(instant, distance)

      expect { event.value }.to output(
        /Astronoby::ExtremumEvent#value is deprecated and will be removed in Astronoby 0\.14\.0, use Astronoby::ExtremumEvent#distance instead: event\.distance\n\z/
      ).to_stderr
    end
  end
end
