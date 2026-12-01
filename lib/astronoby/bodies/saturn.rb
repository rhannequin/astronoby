# frozen_string_literal: true

module Astronoby
  # Represents Saturn.
  class Saturn < SolarSystemBody
    EQUATORIAL_RADIUS = Distance.from_meters(60_268_000)
    ABSOLUTE_MAGNITUDE = -8.914
    ORBITAL_PERIOD = 10759.22
    RINGS_PHASE_ANGLE_LIMIT = 6.5
    private_constant :RINGS_PHASE_ANGLE_LIMIT

    # @return [Boolean] true; Saturn is a superior planet
    def self.superior_planet?
      true
    end

    # @param _ephem_source [Symbol] the ephemeris source type
    # @return [Array<Array>] ephemeris segment identifiers
    def self.ephemeris_segments(_ephem_source)
      [[SOLAR_SYSTEM_BARYCENTER, SATURN_BARYCENTER]]
    end

    # @return [Float] absolute magnitude
    def self.absolute_magnitude
      ABSOLUTE_MAGNITUDE
    end

    private

    # Source:
    #  Title: Computing Apparent Planetary Magnitudes for The Astronomical
    #    Almanac (2018)
    #  Authors: Anthony Mallama and James L. Hilton
    def magnitude_correction_term
      alpha = phase_angle.degrees
      if alpha < RINGS_PHASE_ANGLE_LIMIT
        tilt = ring_tilt
        -1.825 * tilt.sin +
          0.026 * alpha -
          0.378 * tilt.sin * Math.exp(-2.25 * alpha)
      else
        -0.026 +
          2.446 * 10**-4 * alpha +
          2.672 * 10**-4 * alpha * alpha -
          1.505 * 10**-6 * alpha**3 +
          4.767 * 10**-9 * alpha**4
      end
    end

    def ring_tilt
      from_earth = saturnicentric_latitude(astrometric.position.map { -_1.m })
      from_sun = saturnicentric_latitude(sun_offset_from_body)
      product = from_earth * from_sun
      return Angle.zero unless product.positive?

      Angle.from_radians(Math.sqrt(product))
    end

    def saturnicentric_latitude(direction)
      centuries = (instant.tdb - JulianDate::J2000) /
        Constants::DAYS_PER_JULIAN_CENTURY
      right_ascension = Angle.from_degrees(40.589 - 0.036 * centuries)
      declination = Angle.from_degrees(83.537 - 0.004 * centuries)
      pole = [
        declination.cos * right_ascension.cos,
        declination.cos * right_ascension.sin,
        declination.sin
      ]
      vector = direction.to_a
      norm = Math.sqrt(Util::Maths.dot_product(vector, vector))
      Math.asin(Util::Maths.dot_product(pole, vector) / norm)
    end
  end
end
