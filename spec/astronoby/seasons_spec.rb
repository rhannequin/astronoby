# frozen_string_literal: true

RSpec.describe Astronoby::Seasons do
  include TestEphemHelper

  describe "#in" do
    it "leaves out what the ephemeris does not cover" do
      sky = Astronoby::Sky.new(test_ephem)

      year = sky.seasons.in(2026)

      expect(year.march_equinox).to be_nil
      expect(year.to_a).to eq([])
    end

    it "returns no season for a year the ephemeris does not cover" do
      sky = Astronoby::Sky.new(test_ephem)

      year = sky.seasons.in(2030)

      expect(year.to_a).to eq([])
    end

    it "returns the equinoxes and solstices of the year" do
      sky = Astronoby::Sky.new(test_ephem)

      year = sky.seasons.in(2025)

      expect(year.march_equinox.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 3, 20, 9, 1, 28.93))
      # IMCCE:    2025-03-20T09:01:29Z
      # Skyfield: 2025-03-20T09:01:28.93Z
      expect(year.june_solstice.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 6, 21, 2, 42, 15.68))
      # IMCCE:    2025-06-21T02:42:16Z
      # Skyfield: 2025-06-21T02:42:15.68Z
      expect(year.september_equinox.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 9, 22, 18, 19, 20.50))
      # IMCCE:    2025-09-22T18:19:21Z
      # Skyfield: 2025-09-22T18:19:20.49Z
      expect(year.december_solstice.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 12, 21, 15, 3, 5.14))
      # IMCCE:    2025-12-21T15:03:05Z
      # Skyfield: 2025-12-21T15:03:05.13Z
      expect(year.to_a.map(&:kind)).to eq(Astronoby::SeasonStart::KINDS)
    end

    it "matches Skyfield within a millisecond with IAU 2006/2000A" do
      Astronoby.configuration.nutation_model = :iau2006a
      sky = Astronoby::Sky.new(test_ephem)

      year = sky.seasons.in(2025)

      # Skyfield 1.54, apparent ecliptic longitude solved to 1 µs
      expect(year.to_a.map { |season| season.instant.to_time }).to match([
        be_within(0.001).of(Time.utc(2025, 3, 20, 9, 1, 28.9344)),
        be_within(0.001).of(Time.utc(2025, 6, 21, 2, 42, 15.6807)),
        be_within(0.001).of(Time.utc(2025, 9, 22, 18, 19, 20.5029)),
        be_within(0.001).of(Time.utc(2025, 12, 21, 15, 3, 5.1525))
      ])
    end

    it "finds them with geometric positions rounded by the cache" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.configuration.cache_precision(:geometric, 5)
      sky = Astronoby::Sky.new(test_ephem)

      year = sky.seasons.in(2025)

      expect(year.june_solstice.instant.to_time)
        .to be_within(1).of(Time.utc(2025, 6, 21, 2, 42, 15.68))
    end

    it "agrees with the Sun's apparent longitude" do
      ephem = test_ephem
      sky = Astronoby::Sky.new(ephem)

      solstice = sky.seasons.in(2025).june_solstice
      longitude = Astronoby::Sun
        .new(ephem: ephem, instant: solstice.instant)
        .apparent.ecliptic.longitude

      expect(longitude.degrees).to be_within(1e-6).of(90)
    end
  end

  describe "#between" do
    it "raises for a range the ephemeris does not cover" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.seasons.between(Time.utc(2030, 1, 1), Time.utc(2031, 1, 1)) }
        .to raise_error(::Ephem::OutOfRangeError, /ends before 2030-01-01/)
    end

    it "returns the equinoxes and solstices in the range" do
      sky = Astronoby::Sky.new(test_ephem)

      starts = sky.seasons.between(Time.utc(2025, 5, 1), Time.utc(2025, 10, 1))

      expect(starts.map(&:kind)).to eq([:june_solstice, :september_equinox])
    end

    it "returns the ones the ephemeris covers" do
      sky = Astronoby::Sky.new(test_ephem)

      starts = sky.seasons.between(Time.utc(2025, 11, 1), Time.utc(2026, 7, 1))

      expect(starts.map(&:kind)).to eq([:december_solstice])
    end

    it "reads dates as civil days in the given offset" do
      sky = Astronoby::Sky.new(test_ephem)

      starts = sky.seasons.between(
        Date.new(2025, 6, 20),
        Date.new(2025, 6, 20),
        utc_offset: "-03:00"
      )

      expect(starts.map(&:kind)).to eq([:june_solstice])
    end
  end

  describe "#on" do
    it "returns the equinox or solstice of the day" do
      sky = Astronoby::Sky.new(test_ephem)

      starts = sky.seasons.on(Date.new(2025, 3, 20))

      expect(starts.map(&:kind)).to eq([:march_equinox])
    end
  end

  describe "#from" do
    it "returns the next equinoxes and solstices" do
      sky = Astronoby::Sky.new(test_ephem)

      starts = sky.seasons
        .from(Astronoby::Instant.from_time(Time.utc(2025, 7, 1)))
        .first(2)

      expect(starts.map(&:kind)).to eq([:september_equinox, :december_solstice])
    end

    it "starts at midnight of a date in the given offset" do
      sky = Astronoby::Sky.new(test_ephem)

      start = sky.seasons.from(Date.new(2025, 6, 21), utc_offset: "-03:00").first

      expect(start.kind).to eq(:september_equinox)
    end
  end
end
