# frozen_string_literal: true

RSpec.describe Astronoby::Topocentric do
  include TestEphemHelper

  describe "::build_from_astrometric" do
    it "matches the light time iterated from the observer" do
      time = Time.utc(2025, 3, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_moon
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(90),
        longitude: Astronoby::Angle.zero
      )
      moon = Astronoby::Moon.new(instant: instant, ephem: ephem)
      earth_position = moon.earth_geometric.position.map(&:m)
      observer_position = observer.earth_fixed_rotation_matrix_for(instant) *
        observer.geocentric_position.map(&:m)
      light_speed = Astronoby::Velocity.light_speed.mps
      moon_position_at = lambda do |light_time|
        Astronoby::Moon.new(
          instant: Astronoby::Instant.from_terrestrial_time(
            instant.tt - Rational(light_time) / 86_400
          ),
          ephem: ephem
        ).geometric.position.map(&:m)
      end
      light_time = 0.0
      5.times do
        light_time = (
          moon_position_at.call(light_time) - earth_position - observer_position
        ).r / light_speed
      end
      expected = moon_position_at.call(light_time) - earth_position -
        observer_position

      topocentric = described_class.build_from_astrometric(
        instant: instant,
        target_astrometric: moon.astrometric,
        observer: observer,
        target_body: Astronoby::Moon,
        target_barycentric_velocity:
          moon.astrometric.velocity + moon.earth_geometric.velocity,
        precession_matrix: Matrix.identity(3),
        nutation_matrix: Matrix.identity(3)
      )

      expect((topocentric.position.map(&:m) - expected).r).to be < 0.05
    end

    it "keeps the light time precise for a distant target" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(90),
        longitude: Astronoby::Angle.zero
      )
      astrometric = instance_double(
        Astronoby::Astrometric,
        position: Astronoby::Distance.vector_from_meters(
          [2.182e20, 0.0, 2.182e20]
        ),
        velocity: Astronoby::Velocity.vector_from_mps([0.0, 0.0, 0.0])
      )
      observer_position = observer.earth_fixed_rotation_matrix_for(instant) *
        observer.geocentric_position.map(&:m)
      light_time_change = (observer_position[0] + observer_position[2]) /
        Math.sqrt(2) / Astronoby::Velocity.light_speed.mps

      topocentric = described_class.build_from_astrometric(
        instant: instant,
        target_astrometric: astrometric,
        observer: observer,
        target_body: nil,
        target_barycentric_velocity:
          Astronoby::Velocity.vector_from_mps([0.0, 30_000.0, 0.0]),
        precession_matrix: Matrix.identity(3),
        nutation_matrix: Matrix.identity(3)
      )

      expect(topocentric.position.y.m)
        .to be_within(0.05)
        .of(-observer_position[1] + 30_000.0 * light_time_change)
    end
  end
end
