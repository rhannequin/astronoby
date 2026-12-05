# frozen_string_literal: true

require "astronoby/nutation/iau2006a_terms"

module Astronoby
  class Nutation
    # The IAU 2000A nutation, 678 lunisolar and 687 planetary terms, adjusted
    # for the IAU 2006 precession as in SOFA iau_NUT06A.
    #
    # Source:
    #  IERS Conventions (2010), section 5.6.2
    #  https://www.iers.org/IERS/EN/Publications/TechnicalNotes/tn36.html
    module IAU2006A
      RADIANS_PER_ARCSECOND = Math::PI / 648_000
      RADIANS_PER_UNIT = RADIANS_PER_ARCSECOND / 1e7
      TAU = 2 * Math::PI

      class << self
        # @param julian_date [Float] the Julian Date in TT, in days
        # @return [Array(Float, Float)] the nutation in longitude and in
        #   obliquity, in radians
        def angles(julian_date)
          t = (julian_date - JulianDate::J2000) /
            Constants::DAYS_PER_JULIAN_CENTURY
          dpsi, deps = lunisolar(t)
          planetary_dpsi, planetary_deps = planetary(t)

          # Wallace & Capitaine (2006), Astronomy & Astrophysics 459, 981,
          # as in SOFA iau_NUT06A
          factor = -2.7774e-6 * t
          [
            (dpsi + planetary_dpsi) * RADIANS_PER_UNIT *
              (1 + 0.4697e-6 + factor),
            (deps + planetary_deps) * RADIANS_PER_UNIT * (1 + factor)
          ]
        end

        private

        # The Delaunay arguments, see {FundamentalArguments.delaunay}. SOFA
        # iau_NUT00A rounds l' and D to their MHB2000 values, 1287104.79305″
        # and 1072260.70369″, which changes the nutation by less than
        # 0.0001 microarcseconds.
        def lunisolar(t)
          l, lp, f, d, om = FundamentalArguments.delaunay(t)

          dpsi = 0.0
          deps = 0.0
          i = LUNISOLAR_TERMS.size - 1
          while i >= 0
            term = LUNISOLAR_TERMS[i]
            argument = term[0] * l + term[1] * lp + term[2] * f +
              term[3] * d + term[4] * om
            sine = Math.sin(argument)
            cosine = Math.cos(argument)
            dpsi += (term[5] + term[6] * t) * sine + term[7] * cosine
            deps += (term[8] + term[9] * t) * cosine + term[10] * sine
            i -= 1
          end
          [dpsi, deps]
        end

        # The arguments of the planetary terms, in radians, as SOFA iau_NUT00A
        # computes them: l, F, D, Ω and Neptune from Mathews, Herring &
        # Buffett (2002), and Mercury to Uranus and the general precession
        # in longitude from the IERS Conventions (2010), equation 5.44.
        def planetary(t)
          l = (2.35555598 + 8328.6914269554 * t) % TAU
          f = (1.627905234 + 8433.466158131 * t) % TAU
          d = (5.198466741 + 7771.3771468121 * t) % TAU
          om = (2.18243920 - 33.757045 * t) % TAU
          mercury = (4.402608842 + 2608.7903141574 * t) % TAU
          venus = FundamentalArguments.venus(t)
          earth = FundamentalArguments.earth(t)
          mars = (6.203480913 + 334.0612426700 * t) % TAU
          jupiter = (0.599546497 + 52.9690962641 * t) % TAU
          saturn = (0.874016757 + 21.3299104960 * t) % TAU
          uranus = (5.481293872 + 7.4781598567 * t) % TAU
          neptune = (5.321159000 + 3.8127774000 * t) % TAU
          precession = FundamentalArguments.general_precession(t)

          dpsi = 0.0
          deps = 0.0
          i = PLANETARY_TERMS.size - 1
          while i >= 0
            term = PLANETARY_TERMS[i]
            argument = term[0] * l + term[1] * f + term[2] * d +
              term[3] * om + term[4] * mercury + term[5] * venus +
              term[6] * earth + term[7] * mars + term[8] * jupiter +
              term[9] * saturn + term[10] * uranus + term[11] * neptune +
              term[12] * precession
            sine = Math.sin(argument)
            cosine = Math.cos(argument)
            dpsi += term[13] * sine + term[14] * cosine
            deps += term[15] * sine + term[16] * cosine
            i -= 1
          end
          [dpsi, deps]
        end
      end
    end
  end
end
