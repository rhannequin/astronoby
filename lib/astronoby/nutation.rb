# frozen_string_literal: true

require "astronoby/nutation/iau2000b"
require "astronoby/nutation/interpolation"

module Astronoby
  # Computes nutation, by default with the IAU 2000B model, or with
  # IAU 2006/2000A when {Configuration#nutation_model} is +:iau2006a+. Provides
  # both the nutation matrix and the individual nutation angles (in
  # longitude and obliquity).
  class Nutation
    autoload :IAU2006A, "astronoby/nutation/iau2006a"

    MODELS = %i[iau2000b iau2006a].freeze

    MEMO_MAXIMUM_SIZE = 8_192

    @memos = MODELS.to_h { |model| [model, {}] }

    class << self
      # @param instant [Astronoby::Instant] The time instant
      # @return [Matrix] The nutation matrix
      def matrix_for(instant)
        new(instant: instant).matrix
      end

      # Forgets the angles computed and the interpolation nodes. With IAU
      # 2006/2000A, whether a date is interpolated depends on the dates read
      # before it in the process, which moves its angles by up to about
      # 0.05 microarcseconds. Tests comparing exact values can call this first.
      #
      # @return [void]
      def reset
        @memos.each_value(&:clear)
        Interpolation.reset
      end

      # The nutation angles of a model, kept for each date read so that the
      # same instant is computed once.
      #
      # @param julian_date [Float] the Julian Date in TT, in days
      # @param model [Symbol] one of {MODELS}
      # @return [Array(Float, Float)] the nutation in longitude and in
      #   obliquity, in radians
      def angles(julian_date, model)
        memo = @memos.fetch(model)
        memo.fetch(julian_date) do
          memo.clear if memo.size >= MEMO_MAXIMUM_SIZE
          memo[julian_date] = case model
          when :iau2006a then Interpolation.angles(julian_date)
          when :iau2000b then IAU2000B.angles(julian_date)
          end.freeze
        end
      end
    end

    # @param instant [Astronoby::Instant] The time instant
    def initialize(instant:)
      @instant = instant
    end

    # @return [Matrix] The nutation matrix
    def matrix
      mean_obliquity = MeanObliquity.at(@instant)
      true_obliquity = mean_obliquity + nutation_in_obliquity
      build_nutation_matrix(
        mean_obliquity: mean_obliquity,
        true_obliquity: true_obliquity,
        psi: nutation_in_longitude
      )
    end

    # @return [Astronoby::Angle] Nutation angle in longitude
    def nutation_in_longitude
      angles.first
    end

    # @return [Astronoby::Angle] Nutation angle in obliquity
    def nutation_in_obliquity
      angles.last
    end

    private

    def angles
      @angles ||= begin
        model = Astronoby.configuration.nutation_model
        key = CacheKey.generate(:nutation, @instant, model)
        Astronoby.cache.fetch(key) do
          dpsi, deps = self.class.angles(@instant.tt.to_f, model)
          [Angle.from_radians(dpsi), Angle.from_radians(deps)]
        end
      end
    end

    def build_nutation_matrix(mean_obliquity:, true_obliquity:, psi:)
      cobm = mean_obliquity.cos
      sobm = mean_obliquity.sin
      cobt = true_obliquity.cos
      sobt = true_obliquity.sin
      cpsi = psi.cos
      spsi = psi.sin

      Matrix[
        [cpsi, -spsi * cobm, -spsi * sobm],
        [
          spsi * cobt,
          cpsi * cobm * cobt + sobm * sobt,
          cpsi * sobm * cobt - cobm * sobt
        ],
        [
          spsi * sobt,
          cpsi * cobm * sobt - sobm * cobt,
          cpsi * sobm * sobt + cobm * cobt
        ]
      ]
    end
  end
end
