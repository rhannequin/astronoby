# frozen_string_literal: true

module Astronoby
  # Applies relativistic aberration corrections to an astrometric position based
  # on observer velocity.
  class Aberration
    # Source:
    #  Title: Explanatory Supplement to the Astronomical Almanac
    #  Authors: Sean E. Urban and P. Kenneth Seidelmann
    #  Edition: University Science Books
    #  Chapter: 7.2.3 - Aberration

    LIGHT_SPEED = Astronoby::Velocity.light_speed.mps

    # Initializes the aberration correction with position and observer velocity.
    #
    # @param astrometric_position [Astronoby::Vector<Astronoby::Distance>] The
    #   astrometric position vector.
    # @param observer_velocity [Astronoby::Vector<Astronoby::Velocity>] The
    #   velocity vector of the observer.
    def initialize(astrometric_position:, observer_velocity:)
      @position = astrometric_position
      @velocity = observer_velocity
    end

    # Computes the aberration-corrected position.
    #
    # @return [Astronoby::Vector<Astronoby::Distance>] The corrected position
    #   vector.
    def corrected_position
      Distance.vector_from_meters(
        self.class.corrected_meters(
          @position.map(&:meters).to_a,
          @velocity.map(&:mps).to_a
        )
      )
    end

    # @api private
    # @param position [Array<Float>] astrometric position in metres
    # @param velocity [Array<Float>] observer velocity in metres per second
    # @return [Array<Float>] corrected position in metres
    def self.corrected_meters(position, velocity)
      distance = Math.sqrt(Util::Maths.dot_product(position, position))
      speed = Math.sqrt(Util::Maths.dot_product(velocity, velocity))
      beta = speed / LIGHT_SPEED
      projected_velocity = beta * Util::Maths.dot_product(position, velocity) /
        [distance * speed, 1e-20].max
      lorentz_factor_inverse = Math.sqrt(1.0 - beta**2)
      velocity_factor =
        (1.0 + projected_velocity /
          (1.0 + Math.sqrt(1.0 - projected_velocity**2))) *
        (distance / LIGHT_SPEED)
      normalization_factor = 1.0 + projected_velocity

      Array.new(3) do |i|
        (position[i] * lorentz_factor_inverse + velocity_factor * velocity[i]) /
          normalization_factor
      end
    end
  end
end
