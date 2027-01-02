# frozen_string_literal: true

require "iers"

module Astronoby
  # Greenwich Mean Sidereal Time (GMST). Computed from UTC using the IERS
  # Conventions 2010 ERA-based expression, with a polynomial fallback for
  # dates outside the IERS EOP data range, where UT1 is derived from ΔT.
  class GreenwichMeanSiderealTime < GreenwichSiderealTime
    JULIAN_CENTURIES_EXPONENTS = [
      6.697374558,
      2400.051336,
      0.000025862
    ].freeze

    SIDEREAL_MINUTE_IN_UT_MINUTE = 0.9972695663

    UT_TO_SIDEREAL_RATIO = 1.002737909

    UNIX_EPOCH_JULIAN_DATE = Rational("2440587.5")
    private_constant :UNIX_EPOCH_JULIAN_DATE

    # Creates GMST from UTC using the IERS Conventions 2010 ERA-based
    # expression.
    #
    # Source:
    #  Title: IERS Conventions (2010)
    #  Chapter: 5.5.7 - ERA based expressions for Greenwich Sidereal Time
    #
    # @param utc [Time] the time, in any time zone
    # @return [Astronoby::GreenwichMeanSiderealTime]
    def self.from_utc(utc)
      utc = utc.getutc unless utc.utc?
      Astronoby.cache.fetch(CacheKey.generate_for_utc(:gmst, utc)) do
        date = utc.to_date
        gmst_hours = begin
          gmst_radians = IERS::GMST.at(utc)
          gmst_radians * 12.0 / Math::PI
        rescue IERS::OutOfRangeError
          from_utc_polynomial(utc)
        end
        gmst_hours = normalize_time(gmst_hours)

        new(date: date, time: gmst_hours)
      end
    end

    # Polynomial fallback for dates outside the IERS EOP data range.
    #
    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 12 - Conversion of UT to Greenwich sidereal time (GST)
    #
    # @param utc [Time] the UTC time
    # @return [Numeric] GMST in hours
    def self.from_utc_polynomial(utc)
      utc = utc.getutc
      julian_day = utc.to_date.ajd
      t = (julian_day - JulianDate::J2000) / Constants::DAYS_PER_JULIAN_CENTURY
      t0 = (
        (JULIAN_CENTURIES_EXPONENTS[0] +
          (JULIAN_CENTURIES_EXPONENTS[1] * t) +
          (JULIAN_CENTURIES_EXPONENTS[2] * t * t)) % Constants::HOURS_PER_DAY
      ).abs

      ut_in_hours = utc.hour +
        utc.min / Constants::MINUTES_PER_HOUR +
        (utc.sec + utc.subsec + ut1_minus_utc(utc)) /
          Constants::SECONDS_PER_HOUR

      UT_TO_SIDEREAL_RATIO * ut_in_hours + t0
    end

    def self.ut1_minus_utc(utc)
      julian_date = utc.to_r / 86_400 + UNIX_EPOCH_JULIAN_DATE
      tt_minus_utc = Horologium::Scales::TT::SECONDS_AHEAD_OF_TAI +
        LeapSeconds.at(julian_date)
      tt_julian_date = julian_date.to_f +
        tt_minus_utc / Constants::SECONDS_PER_DAY
      tt_minus_utc - DeltaT.at(tt_julian_date)
    rescue IERS::OutOfRangeError
      0
    end
    private_class_method :ut1_minus_utc

    # @param date [Date] the calendar date
    # @param time [Numeric] GMST in hours
    def initialize(date:, time:)
      super(date: date, time: time, type: MEAN)
    end

    # Converts GMST back to UTC.
    #
    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 13 - Conversion of GST to UT
    #
    # @return [Time] the UTC time
    def to_utc
      date = @date
      julian_day = @date.ajd
      t = (julian_day - JulianDate::J2000) / Constants::DAYS_PER_JULIAN_CENTURY

      t0 = (
        (JULIAN_CENTURIES_EXPONENTS[0] +
          (JULIAN_CENTURIES_EXPONENTS[1] * t) +
          (JULIAN_CENTURIES_EXPONENTS[2] * t * t)) % Constants::HOURS_PER_DAY
      ).abs

      a = normalize_time(@time - t0)

      utc = SIDEREAL_MINUTE_IN_UT_MINUTE * a

      Util::Time.decimal_hour_to_time(date, 0, utc)
    end
  end
end
