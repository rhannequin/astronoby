# frozen_string_literal: true

require "date"
require "horologium"

module Astronoby
  # Represents a specific instant in time using Terrestrial Time (TT) as its
  # internal representation. This class provides conversions between different
  # time scales commonly used in astronomy:
  # - Terrestrial Time (TT)
  # - International Atomic Time (TAI)
  # - Barycentric Dynamical Time (TDB)
  # - Coordinated Universal Time (UTC)
  # - Greenwich Mean Sidereal Time (GMST)
  #
  # TAI and TDB are delegated to the horologium gem, which owns the scales
  # that convert by definition or by model. UT1 is not: it rests on
  # observations of the rotation of the Earth, and comes from
  # {Astronoby::DeltaT}. UTC differs from TT by the leap seconds, from
  # {Astronoby::LeapSeconds}.
  #
  # @example Create an instant from the current time
  #   instant = Astronoby::Instant.from_time(Time.now)
  #   instant.tai  # Get International Atomic Time
  #
  # @example Create an instant from Terrestrial Time
  #   instant = Astronoby::Instant.from_terrestrial_time(2460000.5)
  #
  class Instant
    include Comparable

    # The adjustment value to align our noon-based Julian Date with the
    # midnight-based epoch required by Ruby's `DateTime.jd` constructor.
    # Our internal time values are standard astronomical Julian Dates, which
    # start at noon. `DateTime.jd` expects a day that starts at the preceding
    # midnight. This constant adds 0.5 days (12 hours) to make the conversion.
    # It is a Rational so that it keeps a Rational Julian Date exact, where a
    # Float would round it to about 40 microseconds.
    DATETIME_JD_EPOCH_ADJUSTMENT = Rational(1, 2)

    # Astronoby pins the precision it asks horologium for rather than reading
    # horologium's global default, so a host application configuring
    # horologium for itself cannot change what Astronoby computes.
    #
    # Exact rather than standard: standard would round the Julian Date into a
    # two-part float on the way in, and TAI is a fixed offset from TT, so
    # there is nothing to round it for. It is also the cheaper of the two
    # here, having no conversion to make in either direction.
    PRECISION = :exact

    # Exact, unlike {Constants::SECONDS_PER_DAY}, so that a Rational Julian
    # Date stays Rational.
    SECONDS_PER_DAY = 86_400

    # The first UTC Julian Date, 1961-01-01. A UTC time before it is read as
    # UT1.
    FIRST_UTC_JULIAN_DATE = Rational("2437300.5")

    TT_MINUS_TAI = Horologium::Scales::TT::SECONDS_AHEAD_OF_TAI
    private_constant :SECONDS_PER_DAY, :FIRST_UTC_JULIAN_DATE, :TT_MINUS_TAI

    class << self
      # Returns an Instant as it is and converts a Time, for methods that
      # accept either.
      #
      # @param time [Astronoby::Instant, Time] an instant or a Time object
      # @return [Astronoby::Instant] the instant
      # @raise [Astronoby::UnsupportedFormatError] if time is neither an
      #   Instant nor a Time
      def from(time)
        case time
        when Instant then time
        when Time then from_time(time)
        else
          raise UnsupportedFormatError,
            "Expected an Astronoby::Instant or a Time, got #{time.inspect}"
        end
      end

      # Creates a new Instant from a Terrestrial Time value
      #
      # @param terrestrial_time [Numeric] the Terrestrial Time as a Julian Date
      # @return [Astronoby::Instant] a new Instant object
      # @raise [Astronoby::UnsupportedFormatError] if terrestrial_time is not
      #   numeric
      def from_terrestrial_time(terrestrial_time)
        new(terrestrial_time)
      end

      # Creates a new Instant from a Time object
      #
      # @param time [Time] a Time object to convert
      # @return [Astronoby::Instant] a new Instant object
      def from_time(time)
        from_utc_julian_date(time.getutc.to_datetime.ajd)
      end

      # Creates a new Instant from a Julian Date in UTC
      #
      # The Julian Date counts 86,400 seconds a day, as Time#to_datetime.ajd
      # does, including on a day that ends in a leap second, where ERFA and
      # horologium spread the extra second over the day instead.
      #
      # Before 1961, when UTC did not run yet, the Julian Date is read as
      # UT1 and ΔT is added instead of TT - UTC.
      #
      # @param julian_date [Numeric] the Julian Date in UTC
      # @return [Astronoby::Instant] a new Instant object
      # @raise [Astronoby::IncompatibleArgumentsError] if julian_date is not
      #   numeric
      def from_utc_julian_date(julian_date)
        unless julian_date.is_a?(Numeric)
          raise IncompatibleArgumentsError,
            "Expected a Numeric, got #{julian_date.class}"
        end

        from_terrestrial_time(
          julian_date +
            (TT_MINUS_TAI + LeapSeconds.at(julian_date)) / SECONDS_PER_DAY
        )
      rescue IERS::OutOfRangeError
        from_terrestrial_time(
          julian_date + Rational(DeltaT.at(julian_date), SECONDS_PER_DAY)
        )
      end
    end

    # @return [Numeric] the Terrestrial Time as a Julian Date
    attr_reader :terrestrial_time
    alias_method :tt, :terrestrial_time
    alias_method :julian_date, :terrestrial_time

    # Initialize a new Instant
    #
    # @param terrestrial_time [Numeric] the Terrestrial Time as Julian Date
    # @raise [Astronoby::UnsupportedFormatError] if terrestrial_time is not
    #   numeric
    def initialize(terrestrial_time)
      unless terrestrial_time.is_a?(Numeric)
        raise UnsupportedFormatError, "terrestrial_time must be a Numeric"
      end

      @terrestrial_time = terrestrial_time
      @memo = {}
      freeze
    end

    # Calculate the time difference between two Instant objects
    #
    # @param other [Astronoby::Instant] another Instant to compare with
    # @return [Numeric] the difference in days
    def diff(other)
      @terrestrial_time - other.terrestrial_time
    end

    # Convert to DateTime (UTC)
    #
    # @return [DateTime] the UTC time as DateTime
    def to_datetime
      @memo[:to_datetime] ||= DateTime.jd(
        utc_julian_date + DATETIME_JD_EPOCH_ADJUSTMENT
      )
    end

    # Convert to Date (UTC)
    #
    # @return [Date] the UTC date
    def to_date
      to_datetime.to_date
    end

    # Convert to Time (UTC)
    #
    # @return [Time] the UTC time
    def to_time
      @memo[:to_time] ||= to_datetime.to_time.utc
    end

    # Get the ΔT (Delta T) value for this instant
    # ΔT is the difference between TT and UT1
    #
    # @return [Numeric] Delta T in seconds
    def delta_t
      @memo[:delta_t] ||= DeltaT.at(@terrestrial_time)
    end

    # Get the Greenwich Mean Sidereal Time
    #
    # @return [Numeric] the sidereal time in hours
    def gmst
      @memo[:gmst] ||= GreenwichMeanSiderealTime.from_utc(to_time).time
    end

    # Get the Greenwich Apparent Sidereal Time
    #
    # @return [Numeric] the sidereal time in hours
    def gast
      model = Astronoby.configuration.nutation_model
      (@memo[:gast] ||= {})[model] ||=
        GreenwichApparentSiderealTime.from_utc(to_time).time
    end

    # Get the Local Mean Sidereal Time
    #
    # @param longitude [Astronoby::Angle] the observer's longitude
    # @return [Numeric] the sidereal time in hours
    def lmst(longitude:)
      LocalMeanSiderealTime.from_utc(to_time, longitude: longitude).time
    end

    # Get the Local Apparent Sidereal Time
    #
    # @param longitude [Astronoby::Angle] the observer's longitude
    # @return [Numeric] the sidereal time in hours
    def last(longitude:)
      LocalApparentSiderealTime.from_utc(to_time, longitude: longitude).time
    end

    # Get the International Atomic Time (TAI)
    #
    # Read as a Rational rather than a Float. A Julian Date is around 2.46
    # million, so a single Float rounds to about 47 microseconds of the day,
    # which would coarsen an instant that TT carries exactly.
    #
    # @return [Rational] TAI as Julian Date
    def tai
      @memo[:tai] ||= scale_free_instant
        .as(:julian_date, scale: :tai, as: :rational)
    end

    # Get the Barycentric Dynamical Time (TDB)
    #
    # TDB - TT comes from the Fairhead and Bretagnon series ERFA uses. It
    # peaks around 1.7 milliseconds, so a Float Julian Date would quantise
    # most of the correction away; see {#tai} on the shape.
    #
    # @return [Rational] TDB as Julian Date
    def tdb
      @memo[:tdb] ||= scale_free_instant
        .as(:julian_date, scale: :tdb, as: :rational)
    end

    # Get TDB as a Julian Date split in two Floats, the time argument
    # ephemeris kernels expect
    #
    # A single Float Julian Date resolves about 40 microseconds, in which
    # Mercury moves about 2 metres. The whole day and its fraction, each a
    # Float, keep that precision. TDB - TT comes from the series {#tdb}
    # evaluates, with its slow part interpolated by horologium, within a
    # nanosecond of the full series. It is about 50 times faster for instants
    # read close together, and costs about as much as the full series for an
    # instant read alone. Whether a date is interpolated depends on the dates
    # read before it in the process, so the same instant can differ by up to
    # 0.3 nanoseconds from one process to another, which moves positions by
    # micrometres at most.
    #
    # @api private
    # @return [Array<Float>] the whole Julian Date and its fraction of a day
    def tdb_parts
      @memo[:tdb_parts] ||= begin
        whole = @terrestrial_time.floor
        fraction = (@terrestrial_time - whole).to_f +
          Horologium::Data::BarycentricModel.tdb_minus_tt(
            @terrestrial_time.to_f,
            interpolated: true
          ) / SECONDS_PER_DAY
        [whole.to_f, fraction].freeze
      end
    end

    # Get the instant a given time earlier, such as when light left a body
    #
    # Light time is an interval of coordinate time, so it is taken from TDB
    # directly: the retarded instant reads the ephemeris at TDB minus the
    # delay, with the precision of {#tdb_parts}, without converting a new
    # instant from TT. Its Terrestrial Time is a Float, which resolves about
    # 40 microseconds: only {#tdb_parts} keeps the full precision, so read
    # the ephemeris and other precise times of the retarded instant from it.
    #
    # @api private
    # @param seconds [Numeric] the delay in seconds
    # @return [Astronoby::Instant] the retarded instant
    def retarded_by(seconds)
      days = seconds.to_f / SECONDS_PER_DAY
      whole, fraction = tdb_parts
      self.class.from_terrestrial_time(@terrestrial_time - days).tap do |retarded|
        retarded.preset_tdb_parts([whole, fraction - days].freeze)
      end
    end

    # Get the offset between TT and UTC for this instant
    #
    # Before 1961, when UTC did not run yet, this is ΔT, TT - UT1.
    #
    # @return [Rational] the offset in days
    def utc_offset
      @memo[:utc_offset] ||= begin
        tt_minus_utc(utc_julian_date)
      rescue IERS::OutOfRangeError
        Rational(DeltaT.at(utc_julian_date), SECONDS_PER_DAY)
      end
    end

    # Get the Julian Date in Coordinated Universal Time (UTC)
    #
    # TT - UTC is read at UTC, which is what is being looked for, so it is
    # read once at a first guess and again at the result, which settles it
    # on either side of a leap second. A Terrestrial Time inside a leap
    # second has no Time to map to, and lands on the second after it.
    #
    # Before 1961, when UTC did not run yet, this is UT1, TT - ΔT, with ΔT
    # read the same way since it is read at UT1 when going the other way.
    # ΔT and TT - UTC do not meet on 1961-01-01, which leaves 27 milliseconds
    # of TT that no UTC time maps to; it is read as the first UTC
    # instant.
    #
    # @return [Numeric] UTC as Julian Date, a Rational when Terrestrial Time
    #   is one
    def utc_julian_date
      @memo[:utc_julian_date] ||= begin
        guess = @terrestrial_time - tt_minus_utc(@terrestrial_time)
        @terrestrial_time - tt_minus_utc(guess)
      rescue IERS::OutOfRangeError
        guess = @terrestrial_time - Rational(delta_t, SECONDS_PER_DAY)
        universal_time =
          @terrestrial_time - Rational(DeltaT.at(guess), SECONDS_PER_DAY)
        [universal_time, FIRST_UTC_JULIAN_DATE].min
      end
    end

    # Calculate hash value for the instant
    #
    # @return [Integer] hash value
    def hash
      [@terrestrial_time.to_f, self.class].hash
    end

    # Compare this instant with another
    #
    # @param other [Astronoby::Instant] another instant to compare with
    # @return [Integer, nil] -1, 0, 1 for less than, equal to, greater than;
    #   nil if other is not an Instant
    def <=>(other)
      return unless other.is_a?(self.class)

      @terrestrial_time <=> other.terrestrial_time
    end
    alias_method :eql?, :==

    protected

    def preset_tdb_parts(parts)
      @memo[:tdb_parts] = parts
    end

    private

    # @param utc_julian_date [Numeric] the Julian Date in UTC
    # @return [Rational] TT - UTC in days, 32.184 seconds plus the leap seconds
    # @raise [IERS::OutOfRangeError] before 1961
    def tt_minus_utc(utc_julian_date)
      (TT_MINUS_TAI + LeapSeconds.at(utc_julian_date)) / SECONDS_PER_DAY
    end

    # The instant as horologium holds it: a point on the timeline with no
    # scale of its own. Building it costs more than reading a Julian Date back
    # out of it, so it is built on the first scale conversion that needs it
    # and never on the paths that only want TT.
    #
    # @return [Horologium::Instant]
    def scale_free_instant
      @memo[:scale_free_instant] ||= Horologium::Instant.from_julian_date(
        @terrestrial_time,
        scale: :tt,
        precision: PRECISION
      )
    end
  end
end
