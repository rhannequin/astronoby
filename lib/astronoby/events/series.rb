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
      def initialize(window:, horizon:, time_of:, coverage: nil, &search)
        @window = window
        @horizon = horizon
        @first_tt, @last_tt = coverage
        @time_of = time_of
        @search = search
      end

      # @param start_time [Astronoby::Instant, Time] start of the range
      # @param end_time [Astronoby::Instant, Time] end of the range, included
      # @return [Array] the events in the range, sorted by time
      # @raise [Astronoby::UnsupportedFormatError] if a time is neither an
      #   Instant nor a Time
      def between(start_time, end_time)
        events_in(
          Instant.from(start_time),
          Instant.from(end_time),
          include_end: true
        )
      end

      # @param date [Date] the civil day
      # @param utc_offset [String, Integer] UTC offset of the civil day, as a
      #   String such as "+02:00" or an Integer in seconds such as 7200
      # @return [Array] the events from midnight to the next midnight, sorted
      #   by time
      # @raise [Astronoby::UnsupportedFormatError] if date is not a Date
      def on(date, utc_offset: 0)
        unless date.is_a?(Date)
          raise UnsupportedFormatError, "Expected a Date, got #{date.inspect}"
        end

        following = date.next_day
        events_in(
          midnight(date, utc_offset),
          midnight(following, utc_offset),
          include_end: false
        )
      end

      # Searches one window at a time, as the events are asked for. Stops at
      # the end of the ephemeris or after the horizon: a year for a local sky,
      # a hundred years for the events seen from the centre of the Earth.
      #
      # @param start_time [Astronoby::Instant, Time] start of the search
      # @return [Enumerator::Lazy] the events from that time on, an event
      #   found within 10 ms before it included
      # @raise [Astronoby::UnsupportedFormatError] if start_time is neither an
      #   Instant nor a Time
      # @raise [::Ephem::OutOfRangeError] if the ephemeris does not cover the
      #   start of the search
      def from(start_time)
        start_tt = Instant.from(start_time).tt
        limit = start_tt + @horizon
        if @last_tt
          if start_tt > @last_tt
            raise ::Ephem::OutOfRangeError.new(
              "The ephemeris ends before #{Instant.from(start_time).to_time}",
              [start_tt]
            )
          end
          limit = [limit, @last_tt].min
        end

        Enumerator.new do |yielder|
          window_start = start_tt
          last_yielded_tt = nil
          while window_start < limit
            window_end = [window_start + @window, limit].min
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
          end
        end.lazy
      end

      def inspect
        "#<#{self.class}>"
      end

      private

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

      def midnight(date, utc_offset)
        Instant.from_time(
          Time.new(date.year, date.month, date.day, 0, 0, 0, utc_offset)
        )
      end
    end
  end
end
