# frozen_string_literal: true

module Astronoby
  module Events
    # The events of one phenomenon over time, read with #on, #between or
    # #from. Nothing is searched until one of them is called.
    class Series
      SEARCH_PADDING_IN_DAYS = 1.0 / Constants::SECONDS_PER_DAY
      SAME_EVENT_IN_DAYS = 0.01 / Constants::SECONDS_PER_DAY
      private_constant :SEARCH_PADDING_IN_DAYS, :SAME_EVENT_IN_DAYS

      # @api private
      def initialize(
        window:,
        horizon:,
        time_of:,
        first_window: window,
        coverage: nil,
        &search
      )
        @window = window
        @first_window = first_window
        @horizon = horizon
        @first_tt, @last_tt = coverage
        @time_of = time_of
        @search = search
      end

      # A date stands for its whole civil day: a start date for its midnight,
      # an end date up to the next midnight.
      #
      # The part of the range the ephemeris does not cover is left out.
      #
      # @param start_time [Astronoby::Instant, Time, Date] start of the range
      # @param end_time [Astronoby::Instant, Time, Date] end of the range,
      #   included
      # @param utc_offset [String, Integer] UTC offset of the civil days given
      #   as dates, as a String such as "+02:00" or an Integer in seconds such
      #   as 7200
      # @return [Array] the events in the range, sorted by time
      # @raise [Astronoby::UnsupportedFormatError] if a time is neither an
      #   Instant, a Time nor a Date
      # @raise [Astronoby::IncompatibleArgumentsError] if the range ends
      #   before it starts
      # @raise [::Ephem::OutOfRangeError] if the ephemeris covers no part of
      #   the range
      def between(start_time, end_time, utc_offset: 0)
        start_instant = instant_from(start_time, utc_offset)
        include_end = !civil_day?(end_time)
        end_instant = if include_end
          instant_from(end_time, utc_offset)
        else
          midnight(end_time.next_day, utc_offset)
        end
        if end_instant < start_instant
          raise IncompatibleArgumentsError,
            "The end of the range must not be before its start"
        end

        events_in(
          *covered(start_instant, end_instant),
          include_end: include_end
        )
      end

      # @param date [Date] the civil day
      # @param utc_offset [String, Integer] UTC offset of the civil day, as a
      #   String such as "+02:00" or an Integer in seconds such as 7200
      # @return [Array] the events from midnight to the next midnight, sorted
      #   by time
      # @raise [Astronoby::UnsupportedFormatError] if date is not a Date
      # @raise [::Ephem::OutOfRangeError] if the ephemeris covers no part of
      #   the day
      def on(date, utc_offset: 0)
        unless civil_day?(date)
          raise UnsupportedFormatError, "Expected a Date, got #{date.inspect}"
        end

        between(date, date, utc_offset: utc_offset)
      end

      # Searches one window at a time, as the events are asked for, starting
      # with a short window when the first event is usually close and doubling
      # it at each step. Stops at the end of the ephemeris or after the
      # horizon: a year for a local sky, a hundred years for the events seen
      # from the centre of the Earth.
      #
      # @param start_time [Astronoby::Instant, Time, Date] start of the
      #   search, midnight for a date
      # @param utc_offset [String, Integer] UTC offset of the midnight of a
      #   date, as a String such as "+02:00" or an Integer in seconds such as
      #   7200
      # @return [Enumerator::Lazy] the events from that time on, an event
      #   found within 10 ms before it included
      # @raise [Astronoby::UnsupportedFormatError] if start_time is neither an
      #   Instant, a Time nor a Date
      # @raise [::Ephem::OutOfRangeError] if the ephemeris does not cover the
      #   start of the search
      def from(start_time, utc_offset: 0)
        start_instant = instant_from(start_time, utc_offset)
        start_tt = start_instant.tt
        limit = start_tt + @horizon
        if @first_tt && start_tt < @first_tt
          raise ::Ephem::OutOfRangeError.new(
            "The ephemeris starts after #{start_instant.to_time}",
            [start_tt]
          )
        end
        if @last_tt
          if start_tt > @last_tt
            raise ::Ephem::OutOfRangeError.new(
              "The ephemeris ends before #{start_instant.to_time}",
              [start_tt]
            )
          end
          limit = [limit, @last_tt].min
        end

        Enumerator.new do |yielder|
          window_start = start_tt
          window = @first_window
          last_yielded_tt = nil
          while window_start < limit
            window_end = [window_start + window, limit].min
            begin
              events = events_in(
                Instant.from_terrestrial_time(window_start),
                Instant.from_terrestrial_time(window_end),
                include_end: false,
                tolerance: SAME_EVENT_IN_DAYS
              )
            rescue ::Ephem::OutOfRangeError
              raise if window_start == start_tt

              break
            end
            events.each do |event|
              event_tt = @time_of.call(event).tt
              next if last_yielded_tt &&
                event_tt - last_yielded_tt < SAME_EVENT_IN_DAYS

              last_yielded_tt = event_tt
              yielder << event
            end
            window_start = window_end
            window = [window * 2, @window].min
          end
        end.lazy
      end

      def inspect
        "#<#{self.class}>"
      end

      private

      def covered(start_instant, end_instant)
        if @first_tt && end_instant.tt < @first_tt
          raise ::Ephem::OutOfRangeError.new(
            "The ephemeris starts after #{end_instant.to_time}",
            [start_instant.tt, end_instant.tt]
          )
        end

        if @last_tt && start_instant.tt > @last_tt
          raise ::Ephem::OutOfRangeError.new(
            "The ephemeris ends before #{start_instant.to_time}",
            [start_instant.tt, end_instant.tt]
          )
        end

        [
          clamped(start_instant, :max, @first_tt),
          clamped(end_instant, :min, @last_tt)
        ]
      end

      def clamped(instant, bound, limit_tt)
        return instant unless limit_tt

        tt = [instant.tt, limit_tt].public_send(bound)
        (tt == instant.tt) ? instant : Instant.from_terrestrial_time(tt)
      end

      def events_in(start_instant, end_instant, include_end:, tolerance: 0)
        first_tt = start_instant.tt - tolerance
        last_tt = end_instant.tt
        @search
          .call(padded(start_instant), end_instant)
          .map { |event| [@time_of.call(event), event] }
          .select do |instant, _|
            instant.tt >= first_tt &&
              (include_end ? instant.tt <= last_tt : instant.tt < last_tt)
          end
          .sort_by(&:first)
          .map(&:last)
      end

      def padded(start_instant)
        start_tt = start_instant.tt
        return start_instant if @first_tt && start_tt <= @first_tt

        padded_tt = start_tt - SEARCH_PADDING_IN_DAYS
        padded_tt = [padded_tt, @first_tt].max if @first_tt
        Instant.from_terrestrial_time(padded_tt)
      end

      def instant_from(time, utc_offset)
        case time
        when Instant, Time then Instant.from(time)
        else
          unless civil_day?(time)
            raise UnsupportedFormatError,
              "Expected an Astronoby::Instant, a Time or a Date, " \
              "got #{time.inspect}"
          end

          midnight(time, utc_offset)
        end
      end

      def civil_day?(time)
        time.is_a?(Date) && !time.is_a?(DateTime)
      end

      def midnight(date, utc_offset)
        Instant.from_time(
          Time.new(date.year, date.month, date.day, 0, 0, 0, utc_offset)
        )
      end
    end
  end
end
