# frozen_string_literal: true

module Astronoby
  # Represents an angle in degrees, arcminutes, arcseconds (DMS) notation.
  class Dms
    # @return [String] "+" or "-"
    attr_reader :sign

    # @return [Integer] degrees component
    attr_reader :degrees

    # @return [Integer] arcminutes component
    attr_reader :minutes

    # @return [Float] arcseconds component
    attr_reader :seconds

    # @param sign [String] "+" or "-"
    # @param degrees [Integer] degrees component
    # @param minutes [Integer] arcminutes component
    # @param seconds [Float] arcseconds component
    def initialize(sign, degrees, minutes, seconds)
      @sign = sign
      @degrees = degrees
      @minutes = minutes
      @seconds = seconds
    end

    # Formats the angle with the arcseconds rounded to the given precision.
    # A rounding that reaches 60″ carries into the arcminutes and degrees, so
    # 359° 59′ 59.99996″ is formatted as "+360° 0′ 0.0″" at 4 decimals. The
    # sign is the one of the angle, so a tiny negative angle is formatted as
    # "-0° 0′ 0.0″".
    #
    # @param precision [Integer] decimal places for the seconds component
    # @return [String] the formatted DMS string (e.g., "+45° 30′ 15.0″")
    def format(precision: 4)
      rounded_seconds = seconds.round(precision)
      if rounded_seconds < Constants::SECONDS_PER_MINUTE
        return "#{sign}#{degrees}° #{minutes}′ #{rounded_seconds}″"
      end

      rounded_seconds =
        (rounded_seconds - Constants::SECONDS_PER_MINUTE).round(precision)
      rounded_minutes = minutes + 1
      rounded_degrees = degrees
      if rounded_minutes >= Constants::ARCMINUTES_PER_DEGREE
        rounded_minutes -= Constants::ARCMINUTES_PER_DEGREE.to_i
        rounded_degrees += 1
      end

      "#{sign}#{rounded_degrees}° #{rounded_minutes}′ #{rounded_seconds}″"
    end
  end
end
