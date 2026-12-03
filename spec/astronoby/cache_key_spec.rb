# frozen_string_literal: true

RSpec.describe Astronoby::CacheKey do
  include TestEphemHelper

  describe "::generate_for_ephem" do
    it "returns nil when the cache is disabled" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))

      key = described_class.generate_for_ephem(:geometric, instant, test_ephem)

      expect(key).to be_nil
    end

    it "returns the same key for the same ephemeris" do
      Astronoby.configuration.cache_enabled = true
      instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))
      ephem = test_ephem

      first_key = described_class.generate_for_ephem(:geometric, instant, ephem)
      second_key = described_class.generate_for_ephem(:geometric, instant, ephem)

      expect(first_key).to eq second_key
    end

    it "returns different keys for two ephemerides" do
      Astronoby.configuration.cache_enabled = true
      instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))

      first_key =
        described_class.generate_for_ephem(:geometric, instant, test_ephem)
      second_key =
        described_class.generate_for_ephem(:geometric, instant, test_ephem)

      expect(first_key).not_to eq second_key
    end

    it "does not hold the ephemeris" do
      Astronoby.configuration.cache_enabled = true
      instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))
      ephem = test_ephem

      key = described_class.generate_for_ephem(:geometric, instant, ephem)

      expect(key).to all(satisfy { |component| !component.equal?(ephem) })
    end
  end
end
