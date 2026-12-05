# frozen_string_literal: true

module Astronoby
  # Greenwich Apparent Sidereal Time (GAST). Derived from GMST by applying
  # the equation of the equinoxes, see {EquationOfTheEquinoxes}.
  class GreenwichApparentSiderealTime < GreenwichSiderealTime
    # Creates GAST from UTC by computing GMST and applying the equation
    # of the equinoxes.
    #
    # @param utc [Time] the UTC time
    # @return [Astronoby::GreenwichApparentSiderealTime]
    def self.from_utc(utc)
      Astronoby.cache.fetch(CacheKey.generate_for_utc(:gast, utc)) do
        gmst = GreenwichMeanSiderealTime.from_utc(utc)
        equation_of_the_equinoxes =
          EquationOfTheEquinoxes.at(Instant.from_time(utc))
        gast_time = normalize_time(gmst.time + equation_of_the_equinoxes.hours)

        new(date: gmst.date, time: gast_time)
      end
    end

    # @param date [Date] the calendar date
    # @param time [Numeric] GAST in hours
    def initialize(date:, time:)
      super(date: date, time: time, type: APPARENT)
    end
  end
end
