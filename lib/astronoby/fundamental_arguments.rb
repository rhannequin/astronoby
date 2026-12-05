# frozen_string_literal: true

module Astronoby
  # The fundamental arguments of the nutation and of the complementary terms
  # of the equation of the equinoxes, in radians, for t in Julian centuries of
  # TT since J2000.
  #
  # Source:
  #  IERS Conventions (2010), section 5.7, equations 5.43 and 5.44
  #  https://www.iers.org/IERS/EN/Publications/TechnicalNotes/tn36.html
  module FundamentalArguments
    ARCSECONDS_PER_TURN = 1_296_000.0
    RADIANS_PER_ARCSECOND = Math::PI / 648_000
    TAU = 2 * Math::PI

    class << self
      # The Delaunay arguments l, l', F, D and Ω from Simon et al. (1994),
      # Astronomy & Astrophysics 282, 663, as in the IERS Conventions (2010),
      # equation 5.43, and SOFA iau_FAL03, iau_FALP03, iau_FAF03, iau_FAD03
      # and iau_FAOM03.
      #
      # @param t [Float] Julian centuries of TT since J2000
      # @return [Array(Float, Float, Float, Float, Float)] the arguments, in
      #   radians
      def delaunay(t)
        [
          polynomial(t, 485868.249036, 1717915923.2178, 31.8792, 0.051635,
            -0.00024470),
          polynomial(t, 1287104.793048, 129596581.0481, -0.5532, 0.000136,
            -0.00001149),
          polynomial(t, 335779.526232, 1739527262.8478, -12.7512, -0.001037,
            0.00000417),
          polynomial(t, 1072260.703692, 1602961601.2090, -6.3706, 0.006593,
            -0.00003169),
          polynomial(t, 450160.398036, -6962890.5431, 7.4722, 0.007702,
            -0.00005939)
        ]
      end

      # The mean longitude of Venus, IERS Conventions (2010), equation 5.44,
      # as in SOFA iau_FAVE03.
      #
      # @param t [Float] Julian centuries of TT since J2000
      # @return [Float] the argument, in radians
      def venus(t)
        (3.176146697 + 1021.3285546211 * t) % TAU
      end

      # The mean longitude of the Earth, IERS Conventions (2010), equation
      # 5.44, as in SOFA iau_FAE03.
      #
      # @param t [Float] Julian centuries of TT since J2000
      # @return [Float] the argument, in radians
      def earth(t)
        (1.753470314 + 628.3075849991 * t) % TAU
      end

      # The general accumulated precession in longitude, IERS Conventions
      # (2010), equation 5.44, as in SOFA iau_FAPA03.
      #
      # @param t [Float] Julian centuries of TT since J2000
      # @return [Float] the argument, in radians
      def general_precession(t)
        (0.024381750 + 0.00000538691 * t) * t
      end

      private

      def polynomial(t, c0, c1, c2, c3, c4)
        arcseconds = c0 + t * (c1 + t * (c2 + t * (c3 + t * c4)))
        (arcseconds % ARCSECONDS_PER_TURN) * RADIANS_PER_ARCSECOND
      end
    end
  end
end
