# frozen_string_literal: true

module Astronoby
  # The equation of the equinoxes, the difference between apparent and mean
  # sidereal time: the nutation in longitude projected on the equator,
  # Δψ cos εA, plus the complementary terms, as in the IERS Conventions (2010),
  # equation 5.30, and SOFA iau_EE06A.
  #
  # Source:
  #  IERS Conventions (2010), section 5.5.7, table 5.2e
  #  https://www.iers.org/IERS/EN/Publications/TechnicalNotes/tn36.html
  module EquationOfTheEquinoxes
    RADIANS_PER_ARCSECOND = Math::PI / 648_000
    RADIANS_PER_MICROARCSECOND = RADIANS_PER_ARCSECOND / 1e6

    # Multipliers of l, l', F, D and Ω, then the coefficients of the sine and
    # of the cosine, in microarcseconds, from table 5.2e of the IERS
    # Conventions (2010) and SOFA iau_EECT00, for the terms that depend on the
    # Delaunay arguments only.
    LUNISOLAR_TERMS = [
      [0, 0, 0, 0, 1, 2640.96, -0.39],
      [0, 0, 0, 0, 2, 63.52, -0.02],
      [0, 0, 2, -2, 3, 11.75, 0.01],
      [0, 0, 2, -2, 1, 11.21, 0.01],
      [0, 0, 2, -2, 2, -4.55, 0.0],
      [0, 0, 2, 0, 3, 2.02, 0.0],
      [0, 0, 2, 0, 1, 1.98, 0.0],
      [0, 0, 0, 0, 3, -1.72, 0.0],
      [0, 1, 0, 0, 1, -1.41, -0.01],
      [0, 1, 0, 0, -1, -1.26, -0.01],
      [1, 0, 0, 0, -1, -0.63, 0.0],
      [1, 0, 0, 0, 1, -0.63, 0.0],
      [0, 1, 2, -2, 3, 0.46, 0.0],
      [0, 1, 2, -2, 1, 0.45, 0.0],
      [0, 0, 4, -4, 4, 0.36, 0.0],
      [0, 0, 2, 0, 0, 0.32, 0.0],
      [0, 0, 2, 0, 2, 0.28, 0.0],
      [1, 0, 2, 0, 3, 0.27, 0.0],
      [1, 0, 2, 0, 1, 0.26, 0.0],
      [0, 0, 2, -2, 0, -0.21, 0.0],
      [0, 1, -2, 2, -3, 0.19, 0.0],
      [0, 1, -2, 2, -1, 0.18, 0.0],
      [0, 0, 0, 2, 0, 0.15, 0.0],
      [2, 0, -2, 0, -1, -0.14, 0.0],
      [1, 0, 0, -2, 1, 0.14, 0.0],
      [0, 1, 2, -2, 2, -0.14, 0.0],
      [1, 0, 0, -2, -1, 0.14, 0.0],
      [0, 0, 4, -2, 4, 0.13, 0.0],
      [0, 0, 2, -2, 4, -0.11, 0.0],
      [1, 0, -2, 0, -3, 0.11, 0.0],
      [1, 0, -2, 0, -1, 0.11, 0.0]
    ].map { |term| term.map(&:to_f).freeze }.freeze

    # The two terms that also depend on the mean longitudes of Venus and of
    # the Earth and on the general precession in longitude, with their
    # multipliers after those of l, l', F, D and Ω.
    PLANETARY_TERMS = [
      [0, 0, 1, -1, 1, -8, 12, 0, -0.24, -0.12],
      [0, 0, 0, 0, 0, 8, -13, -1, -0.10, 0.05]
    ].map { |term| term.map(&:to_f).freeze }.freeze

    # The only term proportional to time, in microarcseconds per Julian
    # century: -0.87 sin Ω.
    SECULAR_SINE_OF_NODE = -0.87

    # The complementary terms are evaluated at the date rounded to this many
    # days, 8.6 ms, where they change by less than 1e-7 microarcseconds. The
    # dates of one instant read through its UTC time, as the sidereal time
    # does, then share the same terms.
    DATE_PRECISION = 1e-7

    # The last date and its complementary terms, kept together in a frozen
    # Array so that threads never read the terms of another date. Placing an
    # observer and computing an hour angle read the same date one after the
    # other.
    @last = [nil, nil].freeze

    class << self
      # @param instant [Astronoby::Instant] the time instant
      # @return [Astronoby::Angle] the equation of the equinoxes
      def at(instant)
        nutation = Nutation.new(instant: instant)
        Angle.from_radians(
          nutation.nutation_in_longitude.radians *
            MeanObliquity.at(instant).cos +
            complementary_terms(instant.tt.to_f)
        )
      end

      # @param julian_date [Float] the Julian Date in TT, in days
      # @return [Float] the complementary terms, in radians
      def complementary_terms(julian_date)
        date = (julian_date / DATE_PRECISION).round * DATE_PRECISION
        last_date, last_terms = @last
        return last_terms if date == last_date

        terms = compute_complementary_terms(date)
        @last = [date, terms].freeze
        terms
      end

      private

      def compute_complementary_terms(julian_date)
        t = (julian_date - JulianDate::J2000) /
          Constants::DAYS_PER_JULIAN_CENTURY
        l, lp, f, d, om = FundamentalArguments.delaunay(t)
        venus = FundamentalArguments.venus(t)
        earth = FundamentalArguments.earth(t)
        precession = FundamentalArguments.general_precession(t)

        sum = 0.0
        i = LUNISOLAR_TERMS.size - 1
        while i >= 0
          term = LUNISOLAR_TERMS[i]
          argument = term[0] * l + term[1] * lp + term[2] * f + term[3] * d +
            term[4] * om
          sum += term[5] * Math.sin(argument)
          sum += term[6] * Math.cos(argument) unless term[6] == 0.0
          i -= 1
        end
        PLANETARY_TERMS.each do |term|
          argument = term[0] * l + term[1] * lp + term[2] * f + term[3] * d +
            term[4] * om + term[5] * venus + term[6] * earth +
            term[7] * precession
          sum += term[8] * Math.sin(argument) + term[9] * Math.cos(argument)
        end
        sum += SECULAR_SINE_OF_NODE * t * Math.sin(om)

        sum * RADIANS_PER_MICROARCSECOND
      end
    end
  end
end
