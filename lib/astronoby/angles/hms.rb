# frozen_string_literal: true

module Astronoby
  # Represents an angle in hours, minutes, seconds (HMS) notation.
  class Hms
    # @return [String] "+" or "-"
    attr_reader :sign

    # @return [Integer] hours component
    attr_reader :hours

    # @return [Integer] minutes component
    attr_reader :minutes

    # @return [Float] seconds component
    attr_reader :seconds

    # @param hours [Integer] hours component
    # @param minutes [Integer] minutes component
    # @param seconds [Float] seconds component
    # @param sign [String] "+" or "-"
    def initialize(hours, minutes, seconds, sign: "+")
      @sign = sign
      @hours = hours
      @minutes = minutes
      @seconds = seconds
    end

    # Formats the angle with the seconds rounded to the given precision.
    # A rounding that reaches 60s carries into the minutes and hours, so
    # 23h 59m 59.99996s is formatted as "24h 0m 0.0s" at 4 decimals.
    #
    # @param precision [Integer] decimal places for the seconds component
    # @return [String] the formatted HMS string (e.g., "12h 30m 45.0s"), with
    #   a leading "-" for a negative angle
    def format(precision: 4)
      rounded_seconds = seconds.round(precision)
      if rounded_seconds < Constants::SECONDS_PER_MINUTE
        return "#{prefix}#{hours}h #{minutes}m #{rounded_seconds}s"
      end

      rounded_seconds =
        (rounded_seconds - Constants::SECONDS_PER_MINUTE).round(precision)
      rounded_minutes = minutes + 1
      rounded_hours = hours
      if rounded_minutes >= Constants::MINUTES_PER_HOUR
        rounded_minutes -= Constants::MINUTES_PER_HOUR.to_i
        rounded_hours += 1
      end

      "#{prefix}#{rounded_hours}h #{rounded_minutes}m #{rounded_seconds}s"
    end

    private

    def prefix
      (sign == "-") ? "-" : ""
    end
  end
end
