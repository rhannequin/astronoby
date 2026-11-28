# frozen_string_literal: true

module Astronoby
  class StellarPropagation
    LIGHT_SPEED = Velocity.light_speed.aupd
    MAX_RELATIVISTIC_ITERATIONS = 100
    MINIMUM_PARALLAX_MILLIARCSECONDS = 1e-4
    MAXIMUM_SPEED_RATIO = 0.5

    # @return [Astronoby::Vector] Propagated position vector of
    #   Astronoby::Distance components
    def self.position_for(**kwargs)
      new(**kwargs).position
    end

    # @return [Astronoby::Vector<Astronoby::Velocity>] velocity of the star
    #   relative to the Earth, or to the solar system barycentre when no Earth
    #   geometric frame is given
    def self.velocity_vector_for(**kwargs)
      new(**kwargs).velocity_vector
    end

    # @return [Astronoby::Coordinates::Equatorial] Propagated equatorial
    #   coordinates
    def self.equatorial_coordinates_for(**kwargs)
      new(**kwargs).equatorial_coordinates
    end

    # @param instant [Astronoby::Instant] Instant of the observation
    # @param equatorial_coordinates [Astronoby::Coordinates::Equatorial]
    #   Equatorial coordinates at epoch J2000.0
    # @param proper_motion_ra [Astronoby::AngularVelocity] Proper motion in
    #   right ascension
    # @param proper_motion_dec [Astronoby::AngularVelocity] Proper motion in
    #   declination
    # @param parallax [Astronoby::Angle] Parallax angle
    # @param radial_velocity [Astronoby::Velocity] Radial velocity
    # @param earth_geometric [Astronoby::ReferenceFrame::Geometric, nil]
    #   Geometric reference frame of the Earth
    def initialize(
      instant:,
      equatorial_coordinates:,
      proper_motion_ra:,
      proper_motion_dec:,
      parallax:,
      radial_velocity:,
      earth_geometric: nil
    )
      @instant = instant
      @right_ascension = equatorial_coordinates.right_ascension
      @declination = equatorial_coordinates.declination
      @initial_epoch = equatorial_coordinates.epoch
      @proper_motion_ra = proper_motion_ra
      @proper_motion_dec = proper_motion_dec
      @parallax = parallax
      @radial_velocity = radial_velocity
      @earth_geometric = earth_geometric
    end

    # @return [Astronoby::Vector] Propagated position vector of
    #   Astronoby::Distance components
    def position
      @position ||= Distance.vector_from_meters(
        initial_position_vector +
        space_velocity.map(&:mps) * time_elapsed_seconds
      )
    end

    # @return [Astronoby::Vector<Astronoby::Velocity>] velocity of the star
    #   relative to the Earth, or to the solar system barycentre when no Earth
    #   geometric frame is given
    def velocity_vector
      @velocity_vector ||= if @earth_geometric
        space_velocity - @earth_geometric.velocity
      else
        space_velocity
      end
    end

    # @return [Astronoby::Coordinates::Equatorial] Propagated equatorial
    #   coordinates
    def equatorial_coordinates
      @equatorial_coordinates ||= begin
        right_ascension = Util::Trigonometry.adjustement_for_arctangent(
          position.y.m,
          position.x.m,
          Angle.atan(position.y.m / position.x.m)
        )
        declination = Angle.asin(position.z.m / position.magnitude.m)

        Coordinates::Equatorial.new(
          right_ascension: right_ascension,
          declination: declination,
          epoch: @instant.tt
        )
      end
    end

    # @return [Astronoby::Vector<Astronoby::Velocity>] velocity of the star
    #   relative to the solar system barycentre
    def barycentric_velocity
      space_velocity
    end

    private

    def distance
      @distance ||= Distance.from_parsecs(1000.0 / parallax_milliarcseconds)
    end

    def unit_position_vector
      @unit_position_vector ||= Vector[
        @right_ascension.cos * @declination.cos,
        @right_ascension.sin * @declination.cos,
        @declination.sin
      ]
    end

    def initial_position_vector
      @initial_position_vector ||= unit_position_vector * distance.meters
    end

    def space_velocity
      @space_velocity ||= inertial_space_velocity
    end

    def inertial_space_velocity
      right_ascension_speed = proper_motion_speed(@proper_motion_ra)
      declination_speed = proper_motion_speed(@proper_motion_dec)
      radial_beta = @radial_velocity.aupd / LIGHT_SPEED
      transverse_beta = Math.sqrt(
        right_ascension_speed**2 + declination_speed**2
      ) / LIGHT_SPEED
      if Math.sqrt(radial_beta**2 + transverse_beta**2) > MAXIMUM_SPEED_RATIO
        return Velocity.vector_from_mps([0.0, 0.0, 0.0])
      end

      doppler, correction = relativistic_terms(radial_beta, transverse_beta)
      right_ascension_speed *= doppler
      declination_speed *= doppler
      radial_speed = LIGHT_SPEED * (doppler * radial_beta + correction)
      sin_ra = @right_ascension.sin
      cos_ra = @right_ascension.cos
      sin_dec = @declination.sin
      cos_dec = @declination.cos

      Velocity.vector_from_astronomical_units_per_day([
        -right_ascension_speed * sin_ra -
          declination_speed * sin_dec * cos_ra +
          radial_speed * cos_dec * cos_ra,
        right_ascension_speed * cos_ra -
          declination_speed * sin_dec * sin_ra +
          radial_speed * cos_dec * sin_ra,
        declination_speed * cos_dec + radial_speed * sin_dec
      ])
    end

    def parallax_milliarcseconds
      @parallax_milliarcseconds ||= [
        @parallax.degree_milliarcseconds,
        MINIMUM_PARALLAX_MILLIARCSECONDS
      ].max
    end

    def proper_motion_speed(proper_motion)
      proper_motion.mas_per_year / (
        parallax_milliarcseconds * Constants::DAYS_PER_JULIAN_YEAR
      )
    end

    def relativistic_terms(radial_beta, transverse_beta)
      observed_radial_beta = radial_beta
      observed_transverse_beta = transverse_beta
      doppler = correction = 0.0
      previous_doppler = previous_correction = 0.0
      previous_doppler_step = previous_correction_step = 0.0

      MAX_RELATIVISTIC_ITERATIONS.times do |iteration|
        doppler = 1.0 + observed_radial_beta
        beta_squared =
          observed_radial_beta**2 + observed_transverse_beta**2
        correction = -beta_squared / (Math.sqrt(1.0 - beta_squared) + 1.0)
        observed_radial_beta = doppler * radial_beta + correction
        observed_transverse_beta = doppler * transverse_beta

        if iteration > 0
          doppler_step = (doppler - previous_doppler).abs
          correction_step = (correction - previous_correction).abs
          break if iteration > 1 &&
            doppler_step >= previous_doppler_step &&
            correction_step >= previous_correction_step
          previous_doppler_step = doppler_step
          previous_correction_step = correction_step
        end

        previous_doppler = doppler
        previous_correction = correction
      end

      [doppler, correction]
    end

    def time_elapsed_seconds
      @time_elapsed_seconds ||=
        (@instant.tt - @initial_epoch) * Constants::SECONDS_PER_DAY
    end
  end
end
