# frozen_string_literal: true

RSpec.describe Astronoby::SolarSystemBody do
  include TestEphemHelper

  describe "::geometric" do
    it "returns a Geometric position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)

      geometric = build_planet.geometric(instant: instant, ephem: ephem)

      expect(geometric).to be_a(Astronoby::Geometric)
    end

    it "returns a Geometric position with the correct position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Astronoby::Vector[1, 2, 3],
        velocity: Astronoby::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)

      geometric = build_planet.geometric(instant: instant, ephem: ephem)

      expect(geometric.position)
        .to eq(
          Astronoby::Vector[
            Astronoby::Distance.from_kilometers(1),
            Astronoby::Distance.from_kilometers(2),
            Astronoby::Distance.from_kilometers(3)
          ]
        )
      expect(geometric.velocity)
        .to eq(
          Astronoby::Vector[
            Astronoby::Velocity.from_kilometers_per_day(4),
            Astronoby::Velocity.from_kilometers_per_day(5),
            Astronoby::Velocity.from_kilometers_per_day(6)
          ]
        )
    end

    it "returns a Geometric position with the correct instant" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Astronoby::Vector[1, 2, 3],
        velocity: Astronoby::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)

      geometric = build_planet.geometric(instant: instant, ephem: ephem)

      expect(geometric.instant).to eq(instant)
    end

    context "when the planet has multiple segments" do
      it "returns a Geometric position with the correct position" do
        time = Time.utc(2025, 2, 7, 12)
        instant = Astronoby::Instant.from_time(time)
        state1 = double(
          position: Astronoby::Vector[1, 2, 3],
          velocity: Astronoby::Vector[4, 5, 6]
        )
        state2 = double(
          position: Astronoby::Vector[7, 8, 9],
          velocity: Astronoby::Vector[10, 11, 12]
        )
        segment1 = double(state_at: state1)
        segment2 = double(state_at: state2)
        ephem = double
        allow(ephem).to receive(:[]).with(0).and_return(segment1)
        allow(ephem).to receive(:[]).with(1).and_return(segment2)
        allow(ephem).to receive(:type).and_return(::Ephem::SPK::JPL_DE)

        geometric = build_planet_with_multiple_segments.geometric(
          instant: instant,
          ephem: ephem
        )

        expect(geometric.position)
          .to eq(
            Astronoby::Vector[
              Astronoby::Distance.from_kilometers(8),
              Astronoby::Distance.from_kilometers(10),
              Astronoby::Distance.from_kilometers(12)
            ]
          )
        expect(geometric.velocity)
          .to eq(
            Astronoby::Vector[
              Astronoby::Velocity.from_kilometers_per_day(14),
              Astronoby::Velocity.from_kilometers_per_day(16),
              Astronoby::Velocity.from_kilometers_per_day(18)
            ]
          )
      end
    end

    context "when the planet doesn't implement #ephemeris_segments" do
      it "raises NotImplementedError" do
        time = Time.utc(2025, 2, 7, 12)
        instant = Astronoby::Instant.from_time(time)
        ephem = double(type: ::Ephem::SPK::JPL_DE)

        expect do
          build_planet_with_no_segments
            .geometric(instant: instant, ephem: ephem)
        end.to raise_error(NotImplementedError)
      end
    end

    context "when caching is enabled" do
      it "keeps the positions of each ephemeris apart" do
        Astronoby.configuration.cache_enabled = true
        instant = Astronoby::Instant.from_time(Time.utc(2025, 6, 1))
        de440s = test_ephem
        inpop19a = test_ephem_inpop

        de440s_mars = Astronoby::Mars.geometric(ephem: de440s, instant: instant)
        inpop19a_mars =
          Astronoby::Mars.geometric(ephem: inpop19a, instant: instant)
        Astronoby.configuration.cache_enabled = false
        uncached_inpop19a_mars =
          Astronoby::Mars.geometric(ephem: inpop19a, instant: instant)

        expect(inpop19a_mars.position).to eq uncached_inpop19a_mars.position
        expect(inpop19a_mars.position).not_to eq de440s_mars.position
      end

      it "raises when the ephemeris does not cover an instant another cached" do
        Astronoby.configuration.cache_enabled = true
        instant = Astronoby::Instant.from_time(Time.utc(2040, 1, 1))
        covering_ephem = test_ephem_inpop_2000_2050
        ephem_ending_in_2026 = test_ephem_inpop
        Astronoby::Mars.geometric(ephem: covering_ephem, instant: instant)

        expect do
          Astronoby::Mars.geometric(ephem: ephem_ending_in_2026, instant: instant)
        end.to raise_error(Ephem::OutOfRangeError)
      end

      it "returns the position at the requested instant" do
        Astronoby.configuration.cache_enabled = true
        ephem = test_ephem
        first_instant =
          Astronoby::Instant.from_terrestrial_time(Rational("2460827.5"))
        second_instant = Astronoby::Instant.from_terrestrial_time(
          Rational("2460827.5000000001")
        )
        Astronoby::Mars.geometric(ephem: ephem, instant: first_instant)

        geometric =
          Astronoby::Mars.geometric(ephem: ephem, instant: second_instant)

        expect(geometric.instant).to eq second_instant
      end
    end
  end

  describe "planetary phenomena availability" do
    it "raises when requesting oppositions for an inferior planet" do
      expect do
        Astronoby::Mercury.opposition_events(
          ephem: double,
          start_time: Time.utc(2025, 1, 1),
          end_time: Time.utc(2026, 1, 1)
        )
      end.to raise_error(Astronoby::UnsupportedEventError)
    end

    it "raises when requesting greatest elongations for a superior planet" do
      expect do
        Astronoby::Mars.greatest_elongation_events(
          ephem: double,
          start_time: Time.utc(2025, 1, 1),
          end_time: Time.utc(2026, 1, 1)
        )
      end.to raise_error(Astronoby::UnsupportedEventError)
    end

    it "raises when requesting conjunctions for a non-planet" do
      expect do
        Astronoby::Sun.conjunction_events(
          ephem: double,
          start_time: Time.utc(2025, 1, 1),
          end_time: Time.utc(2026, 1, 1)
        )
      end.to raise_error(Astronoby::UnsupportedEventError)
    end
  end

  def build_planet
    @planet ||=
      Class.new(described_class) do
        def self.ephemeris_segments(_ephem_source)
          [0]
        end
      end
  end

  def build_planet_with_multiple_segments
    Class.new(described_class) do
      def self.ephemeris_segments(_ephem_source)
        [[0], [1]]
      end
    end
  end

  def build_planet_with_no_segments
    Class.new(described_class) do
    end
  end
end
