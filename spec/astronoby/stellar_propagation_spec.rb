# frozen_string_literal: true

RSpec.describe Astronoby::StellarPropagation do
  include TestEphemHelper

  describe ".equatorial_coordinates_for" do
    it "returns propagated coordinates for Aldebaran on 1991-01-01" do
      time = Time.utc(1991, 1, 1)
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(4, 35, 55.23907),
        declination: Astronoby::Angle.from_dms(16, 30, 33.4885),
        epoch: Astronoby::JulianDate::J2000
      )
      proper_motion_ra = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(63.45)
      proper_motion_dec = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(-188.94)
      parallax = Astronoby::Angle.from_degree_arcseconds(48.94 / 1000.0)
      radial_velocity = Astronoby::Velocity.from_kilometers_per_second(54.398)
      instant = Astronoby::Instant.from_time(time)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: proper_motion_ra,
        proper_motion_dec: proper_motion_dec,
        parallax: parallax,
        radial_velocity: radial_velocity,
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.str(:hms))
        .to eq("4h 35m 55.1993s")
      # ERFA:       4h 35m 55.1994s (starpm)
      # Skyfield:   4h 35m 55.20s
      # Astropy:    4h 35m 55.1994s
      # Stellarium: 4h 35m 56.45s
      # SkySafari:  4h 35m 25.26

      expect(propagated_coordinates.declination.str(:dms))
        .to eq("+16° 30′ 35.1891″")
      # ERFA:       +16° 30′ 35.1891″ (starpm)
      # Skyfield:   +16° 30′ 35.2″
      # Astropy:    +16° 30′ 35.1890s″
      # Stellarium: +16° 30′ 36.8″
      # SkySafari:  +16° 29′ 34.4″
    end

    it "returns propagated coordinates for Arcturus on 2040-06-01" do
      time = Time.utc(2040, 6, 1)
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(14, 15, 39.67207),
        declination: Astronoby::Angle.from_dms(19, 10, 56.6730),
        epoch: Astronoby::JulianDate::J2000
      )
      proper_motion_ra = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(-1093.39)
      proper_motion_dec = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(-2000.06)
      parallax = Astronoby::Angle.from_degree_arcseconds(88.83 / 1000.0)
      radial_velocity = Astronoby::Velocity.from_kilometers_per_second(-5.229)
      instant = Astronoby::Instant.from_time(time)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: proper_motion_ra,
        proper_motion_dec: proper_motion_dec,
        parallax: parallax,
        radial_velocity: radial_velocity,
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.str(:hms))
        .to eq("14h 15m 36.5533s")
      # ERFA:       14h 15m 36.5533s (starpm)
      # Skyfield:   14h 15m 36.55s
      # Astropy:    14h 15m 36.5533s
      # Stellarium: 14h 15m 38.02s
      # SkySafari:  14h 17m 32.65s

      expect(propagated_coordinates.declination.str(:dms))
        .to eq("+19° 9′ 35.8378″")
      # ERFA:       +19° 9′ 35.8378″ (starpm)
      # Skyfield:   +19° 9′ 35.9″
      # Astropy:    +19° 9′ 35.8378″
      # Stellarium: +19° 9′ 29.2″
      # SkySafari:  +18° 59′ 49.5″
    end

    it "returns propagated coordinates for Barnard's star on 2080-01-01" do
      time = Time.utc(2080, 1, 1)
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(17, 57, 48.49803),
        declination: Astronoby::Angle.from_dms(4, 41, 36.2072),
        epoch: Astronoby::JulianDate::J2000
      )
      proper_motion_ra = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(-798.58)
      proper_motion_dec = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(10328.12)
      parallax = Astronoby::Angle.from_degree_arcseconds(548.31 / 1000.0)
      radial_velocity = Astronoby::Velocity.from_kilometers_per_second(-110.51)
      instant = Astronoby::Instant.from_time(time)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: proper_motion_ra,
        proper_motion_dec: proper_motion_dec,
        parallax: parallax,
        radial_velocity: radial_velocity,
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.str(:hms))
        .to eq("17h 57m 44.2019s")
      # ERFA: 17h 57m 44.20197s (starpm)

      expect(propagated_coordinates.declination.str(:dms))
        .to eq("+4° 55′ 26.5545″")
      # ERFA: +4° 55′ 26.55458″ (starpm)
    end

    it "returns the catalogue coordinates at the catalogue epoch" do
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(17, 57, 48.49803),
        declination: Astronoby::Angle.from_dms(4, 41, 36.2072),
        epoch: Astronoby::JulianDate::J2000
      )
      instant = Astronoby::Instant
        .from_terrestrial_time(Astronoby::JulianDate::J2000)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(-798.58),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(10328.12),
        parallax: Astronoby::Angle.from_degree_arcseconds(548.31 / 1000.0),
        radial_velocity: Astronoby::Velocity.from_kilometers_per_second(-110.51),
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.radians)
        .to be_within(1e-15).of(equatorial_coordinates.right_ascension.radians)
      expect(propagated_coordinates.declination.radians)
        .to be_within(1e-15).of(equatorial_coordinates.declination.radians)
    end

    it "keeps a star without parallax at its catalogue coordinates" do
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(17, 57, 48.49803),
        declination: Astronoby::Angle.from_dms(4, 41, 36.2072),
        epoch: Astronoby::JulianDate::J2000
      )
      instant = Astronoby::Instant.from_terrestrial_time(2466306.5)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(5),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(5),
        parallax: Astronoby::Angle.zero,
        radial_velocity: Astronoby::Velocity.from_kilometers_per_second(300),
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.radians)
        .to be_within(1e-15).of(equatorial_coordinates.right_ascension.radians)
      expect(propagated_coordinates.declination.radians)
        .to be_within(1e-15).of(equatorial_coordinates.declination.radians)
    end

    it "propagates a star at the minimum parallax like ERFA" do
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(17, 57, 48.49803),
        declination: Astronoby::Angle.from_dms(4, 41, 36.2072),
        epoch: Astronoby::JulianDate::J2000
      )
      instant = Astronoby::Instant.from_terrestrial_time(2561120.0)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(0.001),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(0.001),
        parallax: Astronoby::Angle.from_degree_arcseconds(-0.5 / 1000.0),
        radial_velocity: Astronoby::Velocity.from_kilometers_per_second(20),
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.radians)
        .to be_within(1e-15).of(4.702825888721695)
      # ERFA: 4.702825888721695 rad (starpm)

      expect(propagated_coordinates.declination.radians)
        .to be_within(1e-15).of(0.08191512554865552)
      # ERFA: 0.08191512554865552 rad (starpm)
    end

    it "propagates a star close to the speed limit like ERFA" do
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(17, 57, 48.49803),
        declination: Astronoby::Angle.from_dms(4, 41, 36.2072),
        epoch: Astronoby::JulianDate::J2000
      )
      instant = Astronoby::Instant.from_terrestrial_time(2466306.5)

      propagated_coordinates = described_class.equatorial_coordinates_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(-798.58),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(10328.12),
        parallax: Astronoby::Angle.from_degree_arcseconds(548.31 / 1000.0),
        radial_velocity: Astronoby::Velocity
          .from_kilometers_per_second(140_000),
        instant: instant
      )

      expect(propagated_coordinates.right_ascension.radians)
        .to be_within(1e-12).of(4.702780139855891)
      # ERFA: 4.702780139855891 rad (starpm)

      expect(propagated_coordinates.declination.radians)
        .to be_within(1e-12).of(0.08250476754174872)
      # ERFA: 0.08250476754174872 rad (starpm)
    end
  end

  describe ".velocity_vector_for" do
    it "returns velocity vector for Aldebaran on 1991-01-01" do
      time = Time.utc(1991, 1, 1)
      equatorial_coordinates = Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(4, 35, 55.23907),
        declination: Astronoby::Angle.from_dms(16, 30, 33.4885),
        epoch: Astronoby::JulianDate::J2000
      )
      proper_motion_ra = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(63.45)
      proper_motion_dec = Astronoby::AngularVelocity
        .from_milliarcseconds_per_year(-188.94)
      parallax = Astronoby::Angle.from_degree_arcseconds(48.94 / 1000.0)
      radial_velocity = Astronoby::Velocity.from_kilometers_per_second(54.398)
      instant = Astronoby::Instant.from_time(time)

      velocity = described_class.velocity_vector_for(
        equatorial_coordinates: equatorial_coordinates,
        proper_motion_ra: proper_motion_ra,
        proper_motion_dec: proper_motion_dec,
        parallax: parallax,
        radial_velocity: radial_velocity,
        instant: instant
      )

      expect(velocity.x.kmps.round(6)).to eq(14.836915)
      # ERFA: 14.836915 km/s (starpv)

      expect(velocity.y.kmps.round(6)).to eq(55.749014)
      # ERFA: 55.749014 km/s

      expect(velocity.z.kmps.round(6)).to eq(-2.090405)
      # ERFA: -2.090405 km/s
    end
  end

  describe "#velocity_vector" do
    it "is the star's velocity relative to the Earth" do
      ephem = test_ephem
      instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
      arguments = {
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(4, 35, 55.23907),
          declination: Astronoby::Angle.from_dms(16, 30, 33.4885),
          epoch: Astronoby::JulianDate::J2000
        ),
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(63.45),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(-188.94),
        parallax: Astronoby::Angle.from_degree_arcseconds(48.94 / 1000.0),
        radial_velocity: Astronoby::Velocity.from_kilometers_per_second(54.398),
        instant: instant
      }
      earth_geometric = Astronoby::Earth.geometric(ephem: ephem, instant: instant)
      propagation = described_class
        .new(**arguments, earth_geometric: earth_geometric)

      expected = propagation.barycentric_velocity.map(&:mps)
        .zip(earth_geometric.velocity.map(&:mps))
        .map { |star, earth| star - earth }

      expect(propagation.velocity_vector.map(&:mps).to_a).to eq(expected)
    end
  end

  describe "#barycentric_velocity" do
    it "does not depend on Earth's motion" do
      ephem = test_ephem
      instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
      arguments = {
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(4, 35, 55.23907),
          declination: Astronoby::Angle.from_dms(16, 30, 33.4885),
          epoch: Astronoby::JulianDate::J2000
        ),
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(63.45),
        proper_motion_dec: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(-188.94),
        parallax: Astronoby::Angle.from_degree_arcseconds(48.94 / 1000.0),
        radial_velocity: Astronoby::Velocity.from_kilometers_per_second(54.398),
        instant: instant
      }
      earth_geometric = Astronoby::Earth.geometric(ephem: ephem, instant: instant)

      without_earth = described_class.new(**arguments).barycentric_velocity
      with_earth = described_class
        .new(**arguments, earth_geometric: earth_geometric)
        .barycentric_velocity

      expect(with_earth.map(&:mps)).to eq(without_earth.map(&:mps))
      expect(without_earth.map(&:mps))
        .to eq(described_class.new(**arguments).velocity_vector.map(&:mps))
    end

    it "is zero for a star that does not move" do
      propagation = described_class.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_degrees(10),
          declination: Astronoby::Angle.from_degrees(10),
          epoch: Astronoby::JulianDate::J2000
        ),
        proper_motion_ra: Astronoby::AngularVelocity.zero,
        proper_motion_dec: Astronoby::AngularVelocity.zero,
        parallax: Astronoby::Angle.from_degree_arcseconds(0.1),
        radial_velocity: Astronoby::Velocity.zero,
        instant: Astronoby::Instant.from_time(Time.utc(2025, 1, 1))
      )

      expect(propagation.barycentric_velocity.map(&:mps).to_a)
        .to eq([0.0, 0.0, 0.0])
    end

    it "is zero when the catalogue data imply more than half the speed of light" do
      propagation = described_class.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_degrees(10),
          declination: Astronoby::Angle.from_degrees(10),
          epoch: Astronoby::JulianDate::J2000
        ),
        proper_motion_ra: Astronoby::AngularVelocity
          .from_milliarcseconds_per_year(1000),
        proper_motion_dec: Astronoby::AngularVelocity.zero,
        parallax: Astronoby::Angle.from_degree_arcseconds(0.01 / 1000.0),
        radial_velocity: Astronoby::Velocity.zero,
        instant: Astronoby::Instant.from_time(Time.utc(2025, 1, 1))
      )

      expect(propagation.barycentric_velocity.map(&:mps).to_a)
        .to eq([0.0, 0.0, 0.0])
    end
  end

  describe "#equatorial_coordinates" do
    it "keeps the catalogue direction of a star with a negative parallax" do
      propagation = described_class.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_degrees(10),
          declination: Astronoby::Angle.from_degrees(10),
          epoch: Astronoby::JulianDate::J2000
        ),
        proper_motion_ra: Astronoby::AngularVelocity.zero,
        proper_motion_dec: Astronoby::AngularVelocity.zero,
        parallax: Astronoby::Angle.from_degree_arcseconds(-0.05 / 1000.0),
        radial_velocity: Astronoby::Velocity.zero,
        instant: Astronoby::Instant.from_time(Time.utc(2025, 1, 1))
      )

      expect(propagation.equatorial_coordinates.right_ascension.degrees.round(9))
        .to eq(10.0)
      expect(propagation.equatorial_coordinates.declination.degrees.round(9))
        .to eq(10.0)
    end
  end
end
