# frozen_string_literal: true

require "iers"

module Astronoby
  module DeltaT
    class << self
      # @param instant [Numeric, Time, Date, DateTime] a Julian Date, or a date
      #   and time. Any time scale will do.
      # @return [Numeric] ΔT in seconds
      # @raise [Astronoby::IncompatibleArgumentsError] if the instant is not a
      #   Numeric, Time, Date or DateTime
      def at(instant)
        case instant
        when Numeric
          return last_measured_delta_t if after_last_measured?(instant)

          IERS::DeltaT.at(jd: instant).delta_t
        when ::Time, ::Date, ::DateTime
          IERS::DeltaT.at(instant).delta_t
        else
          raise IncompatibleArgumentsError,
            "Expected a Numeric, Time, Date or DateTime object, got #{instant.class}"
        end
      rescue IERS::OutOfRangeError => error
        outside_available_range(error)
      end

      private

      MODIFIED_JULIAN_DATE_OFFSET = 2_400_000.5
      private_constant :MODIFIED_JULIAN_DATE_OFFSET

      def after_last_measured?(julian_date)
        last_measured = IERS::Data.finals_entries.last
        !last_measured.nil? &&
          julian_date - MODIFIED_JULIAN_DATE_OFFSET > last_measured.mjd
      end

      def last_measured_delta_t
        last_measured = IERS::Data.finals_entries.last
        unless @last_measured.equal?(last_measured)
          @last_measured_delta_t =
            IERS::DeltaT.at(mjd: last_measured.mjd).delta_t
          @last_measured = last_measured
        end
        @last_measured_delta_t
      end

      def outside_available_range(error)
        last_measured = IERS::Data.finals_entries.last
        return 0 if last_measured.nil?
        return 0 if error.requested_mjd.nil?
        return 0 if error.requested_mjd < last_measured.mjd

        IERS::DeltaT.at(mjd: last_measured.mjd).delta_t
      end
    end
  end
end
