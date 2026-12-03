# frozen_string_literal: true

module Astronoby
  # Equinoxes and solstices, read like an {Astronoby::Events::Series} with
  # +on+, +between+ and +from+, or a year at a time with {#in}.
  class Seasons
    # The equinoxes and solstices of one year.
    class Year
      # @return [Astronoby::SeasonStart, nil] nil when the ephemeris does not
      #   cover it
      attr_reader :march_equinox, :june_solstice, :september_equinox,
        :december_solstice

      # @api private
      def initialize(march_equinox: nil, june_solstice: nil,
        september_equinox: nil, december_solstice: nil)
        @march_equinox = march_equinox
        @june_solstice = june_solstice
        @september_equinox = september_equinox
        @december_solstice = december_solstice
      end

      # @return [Array<Astronoby::SeasonStart>] the ones the ephemeris covers,
      #   in order
      def to_a
        [march_equinox, june_solstice, september_equinox, december_solstice]
          .compact
      end
    end

    WINDOW_IN_DAYS = 365.25
    HORIZON_IN_DAYS = 100 * 365.25

    # @api private
    def initialize(ephem:)
      @coverage = ephem.coverage
      @series = Events::Series.new(
        window: WINDOW_IN_DAYS,
        horizon: HORIZON_IN_DAYS,
        time_of: :instant.to_proc,
        coverage: ephem.coverage
      ) do |start_instant, end_instant|
        SeasonCalculator
          .new(ephem: ephem)
          .season_starts_between(start_instant, end_instant)
      end
    end

    # @param year [Integer]
    # @return [Astronoby::Seasons::Year] the equinoxes and solstices of the
    #   year, in UTC, nil for those the ephemeris does not cover
    def in(year)
      first_tt, last_tt = @coverage
      start_tt = [Instant.from_time(Time.utc(year)).tt, first_tt].max
      end_tt = [Instant.from_time(Time.utc(year + 1)).tt, last_tt].min
      return Year.new if start_tt > end_tt

      starts = between(
        Instant.from_terrestrial_time(start_tt),
        Instant.from_terrestrial_time(end_tt)
      )
      Year.new(**starts.to_h { |start| [start.kind, start] })
    end

    # @see Astronoby::Events::Series#between
    def between(start_time, end_time, utc_offset: 0)
      @series.between(start_time, end_time, utc_offset: utc_offset)
    end

    # @see Astronoby::Events::Series#on
    def on(date, utc_offset: 0)
      @series.on(date, utc_offset: utc_offset)
    end

    # @see Astronoby::Events::Series#from
    def from(start_time, utc_offset: 0)
      @series.from(start_time, utc_offset: utc_offset)
    end

    def inspect
      "#<#{self.class}>"
    end
  end
end
