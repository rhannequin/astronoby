# frozen_string_literal: true

module Astronoby
  # Represents the Sun. Provides twilight events, equinox/solstice
  # calculations, and equation of time.
  class Sun < SolarSystemBody
    EQUATORIAL_RADIUS = Distance.from_meters(695_700_000)
    ABSOLUTE_MAGNITUDE = -26.74

    # @param _ephem_source [Symbol] the ephemeris source type
    # @return [Array<Array>] ephemeris segment identifiers
    def self.ephemeris_segments(_ephem_source)
      [[SOLAR_SYSTEM_BARYCENTER, SUN]]
    end

    # @return [Float] absolute magnitude
    def self.absolute_magnitude
      ABSOLUTE_MAGNITUDE
    end

    # @param observer [Astronoby::Observer] Observer for whom to calculate
    #   twilight events
    # @param ephem [::Ephem::SPK] Ephemeris data source
    # @param date [Date] Date for which to calculate twilight events (optional)
    # @param start_time [Time] Start time for twilight event calculation
    #   (optional)
    # @param end_time [Time] End time for twilight event calculation (optional)
    # @param utc_offset [String] UTC offset for the given date (e.g., "+02:00")
    # @return [Astronoby::TwilightEvent, Array<Astronoby::TwilightEvent>]
    #   Twilight events for the given date or time range.
    # @deprecated Use {Astronoby::LocalSky#twilights} instead
    def self.twilight_events(
      observer:,
      ephem:,
      date: nil,
      start_time: nil,
      end_time: nil,
      utc_offset: 0
    )
      Deprecation.warn(self, :twilight_events) do
        ["Astronoby::Sun.twilight_events", "sky.over(observer).twilights"]
      end
      Deprecation.nested do
        calculator = TwilightCalculator.new(observer: observer, ephem: ephem)
        if date
          calculator.event_on(date, utc_offset: utc_offset)
        else
          calculator.events_between(start_time, end_time)
        end
      end
    end

    # @param year [Integer] Year for which to calculate equinoxes and solstices
    # @param ephem [::Ephem::SPK] Ephemeris data source
    # @return [Time] Time of the March equinox for the given year.
    # @deprecated Use {Astronoby::Seasons#in} instead
    def self.march_equinox(year, ephem:)
      Deprecation.warn(self, :march_equinox) do
        ["Astronoby::Sun.march_equinox", "sky.seasons.in(year).march_equinox"]
      end
      Deprecation.nested { EquinoxSolstice.march_equinox(year, ephem) }
    end

    # @param year [Integer] Year for which to calculate equinoxes and solstices
    # @param ephem [::Ephem::SPK] Ephemeris data source
    # @return [Time] Time of the June solstice for the given year.
    # @deprecated Use {Astronoby::Seasons#in} instead
    def self.june_solstice(year, ephem:)
      Deprecation.warn(self, :june_solstice) do
        ["Astronoby::Sun.june_solstice", "sky.seasons.in(year).june_solstice"]
      end
      Deprecation.nested { EquinoxSolstice.june_solstice(year, ephem) }
    end

    # @param year [Integer] Year for which to calculate equinoxes and solstices
    # @param ephem [::Ephem::SPK] Ephemeris data source
    # @return [Time] Time of the September equinox for the given year.
    # @deprecated Use {Astronoby::Seasons#in} instead
    def self.september_equinox(year, ephem:)
      Deprecation.warn(self, :september_equinox) do
        [
          "Astronoby::Sun.september_equinox",
          "sky.seasons.in(year).september_equinox"
        ]
      end
      Deprecation.nested { EquinoxSolstice.september_equinox(year, ephem) }
    end

    # @param year [Integer] Year for which to calculate equinoxes and solstices
    # @param ephem [::Ephem::SPK] Ephemeris data source
    # @return [Time] Time of the December solstice for the given year.
    # @deprecated Use {Astronoby::Seasons#in} instead
    def self.december_solstice(year, ephem:)
      Deprecation.warn(self, :december_solstice) do
        [
          "Astronoby::Sun.december_solstice",
          "sky.seasons.in(year).december_solstice"
        ]
      end
      Deprecation.nested { EquinoxSolstice.december_solstice(year, ephem) }
    end

    # Source:
    #  Title: Explanatory Supplement to the Astronomical Almanac
    #  Authors: Sean E. Urban and P. Kenneth Seidelmann
    #  Edition: University Science Books
    #  Chapter: 10.3 - Phases and Magnitudes
    # Apparent magnitude of the body, as seen from Earth.
    # @return [Float] Apparent magnitude of the body.
    def apparent_magnitude
      @apparent_magnitude ||=
        self.class.absolute_magnitude + 5 * Math.log10(astrometric.distance.au)
    end

    # Source:
    #  Title: Astronomical Algorithms
    #  Author: Jean Meeus
    #  Edition: 2nd edition
    #  Chapter: 28 - Equation of Time

    # @return [Astronoby::Duration] Equation of time
    def equation_of_time
      right_ascension = apparent.equatorial.right_ascension
      t = (@instant.julian_date - JulianDate::J2000) / Constants::DAYS_PER_JULIAN_MILLENIA
      l0 = (280.4664567 +
        360_007.6982779 * t +
        0.03032028 * t**2 +
        t**3 / 49_931 -
        t**4 / 15_300 -
        t**5 / 2_000_000) % Constants::DEGREES_PER_CIRCLE
      nutation = Nutation.new(instant: instant).nutation_in_longitude
      obliquity = TrueObliquity.at(@instant)

      degrees = l0 -
        Constants::EQUATION_OF_TIME_CONSTANT -
        right_ascension.degrees +
        nutation.degrees * obliquity.cos
      half_circle = Constants::DEGREES_PER_CIRCLE / 2
      degrees = (degrees + half_circle) % Constants::DEGREES_PER_CIRCLE -
        half_circle

      seconds = (
        Angle.from_degrees(degrees).hours * Constants::SECONDS_PER_HOUR
      ).round
      Duration.from_seconds(seconds)
    end

    # @return [nil] the Sun has no phase angle as seen from Earth
    def phase_angle
      nil
    end

    # @return [Boolean] always false; the Sun has no primary body
    def approaching_primary?
      false
    end

    # @return [Boolean] always false; the Sun has no primary body
    def receding_from_primary?
      false
    end

    private

    def primary_body_geometric
      nil
    end
  end
end
