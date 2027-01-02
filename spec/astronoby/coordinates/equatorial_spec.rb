# frozen_string_literal: true

RSpec.describe Astronoby::Coordinates::Equatorial do
  describe "::zero" do
    it "returns a new instance with zero angles" do
      coordinates = described_class.zero

      expect(coordinates.right_ascension).to eq(Astronoby::Angle.zero)
      expect(coordinates.declination).to eq(Astronoby::Angle.zero)
    end
  end

  describe "::from_position_vector" do
    it "returns a new instance with the right ascension and declination" do
      position = Astronoby::Vector[
        Astronoby::Distance.from_kilometers(1),
        Astronoby::Distance.from_kilometers(1),
        Astronoby::Distance.from_kilometers(1)
      ]

      coordinates = described_class.from_position_vector(position)

      expect(coordinates.right_ascension.str(:hms)).to eq("3h 0m 0.0s")
      expect(coordinates.declination.str(:dms)).to eq("+35° 15′ 51.8029″")
    end

    it "gives the direction of each equatorial axis" do
      one = Astronoby::Distance.from_au(1)
      zero = Astronoby::Distance.zero

      toward_equinox = described_class
        .from_position_vector(Astronoby::Vector[one, zero, zero])
      toward_six_hours = described_class
        .from_position_vector(Astronoby::Vector[zero, one, zero])
      toward_eighteen_hours = described_class
        .from_position_vector(Astronoby::Vector[zero, -one, zero])

      expect(toward_equinox.right_ascension.hours).to eq(0)
      expect(toward_six_hours.right_ascension.hours).to be_within(1e-12).of(6)
      expect(toward_eighteen_hours.right_ascension.hours)
        .to be_within(1e-12).of(18)
    end

    context "when the distance is null" do
      it "returns a new instance with zero angles" do
        position = Astronoby::Vector[
          Astronoby::Distance.zero,
          Astronoby::Distance.zero,
          Astronoby::Distance.zero
        ]

        coordinates = described_class.from_position_vector(position)

        expect(coordinates.right_ascension).to eq(Astronoby::Angle.zero)
        expect(coordinates.declination).to eq(Astronoby::Angle.zero)
      end
    end
  end

  describe "#compute_hour_angle" do
    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 24 - Converting between right ascension and hour angle
    it "converts right ascension to hour angle" do
      longitude = Astronoby::Angle.from_degrees(-64)
      time = Time.new(1980, 4, 22, 14, 36, 51.67, "-04:00")
      right_ascension = Astronoby::Angle.from_hms(18, 32, 21)
      declination = Astronoby::Angle.zero

      coordinates = described_class.new(
        right_ascension: right_ascension,
        declination: declination,
        epoch: Astronoby::JulianDate.from_time(time)
      )
      hour_angle = coordinates.compute_hour_angle(
        time: time,
        longitude: longitude
      )

      expect(hour_angle.str(:hms)).to eq "9h 52m 23.3682s"
    end

    it "leaves the Time it is given as it is" do
      time = Time.new(1980, 4, 22, 14, 36, 51.67, "-04:00").freeze
      coordinates = described_class.new(
        right_ascension: Astronoby::Angle.from_hms(18, 32, 21),
        declination: Astronoby::Angle.zero
      )

      coordinates.compute_hour_angle(
        time: time,
        longitude: Astronoby::Angle.from_degrees(-64)
      )

      expect(time.utc_offset).to eq(-4 * 3600)
    end
  end

  describe "#to_horizontal" do
    it "returns a new instance of Astronoby::Coordinates::Horizontal" do
      time = Time.now
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(50),
        longitude: Astronoby::Angle.zero
      )

      expect(
        described_class.new(
          right_ascension: Astronoby::Angle.from_dms(23, 59, 59),
          declination: Astronoby::Angle.from_dms(89, 59, 59)
        ).to_horizontal(time: time, observer: observer)
      ).to be_an_instance_of(Astronoby::Coordinates::Horizontal)
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 5 - Stars in the Nighttime Sky
    context "with real life arguments (book example)" do
      it "computes properly" do
        time = Time.new(2016, 1, 21, 21, 30, 0, "-05:00")
        observer = Astronoby::Observer.new(
          latitude: Astronoby::Angle.from_degrees(38),
          longitude: Astronoby::Angle.from_degrees(-78)
        )

        horizontal_coordinates = described_class.new(
          right_ascension: Astronoby::Angle.from_hms(17, 43, 54),
          declination: Astronoby::Angle.from_dms(-22, 10, 0)
        ).to_horizontal(time: time, observer: observer)

        expect(horizontal_coordinates.altitude.str(:dms)).to(
          eq("-73° 27′ 19.2231″")
        )
        expect(horizontal_coordinates.azimuth.str(:dms)).to(
          eq("+341° 33′ 22.4333″")
        )
      end
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 5 - Stars in the Nighttime Sky
    context "with real life arguments (book example)" do
      it "computes properly" do
        time = Time.new(2016, 1, 21, 21, 45, 0, "-05:00")
        observer = Astronoby::Observer.new(
          latitude: Astronoby::Angle.from_degrees(38),
          longitude: Astronoby::Angle.from_degrees(-78)
        )

        horizontal_coordinates = described_class.new(
          right_ascension: Astronoby::Angle.from_hms(5, 54, 58),
          declination: Astronoby::Angle.from_dms(7, 29, 54)
        ).to_horizontal(time: time, observer: observer)

        expect(horizontal_coordinates.altitude.str(:dms)).to(
          eq("+59° 13′ 0.3948″")
        )
        expect(horizontal_coordinates.azimuth.str(:dms)).to(
          eq("+171° 5′ 0.9471″")
        )
      end
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 5 - Stars in the Nighttime Sky
    context "with real life arguments (book example)" do
      it "computes properly" do
        time = Time.new(2015, 12, 1, 9, 0, 0, "-08:00")
        observer = Astronoby::Observer.new(
          latitude: Astronoby::Angle.from_degrees(45),
          longitude: Astronoby::Angle.from_degrees(-100)
        )

        horizontal_coordinates = described_class.new(
          right_ascension: Astronoby::Angle.from_hms(6, 0, 0),
          declination: Astronoby::Angle.from_degrees(-60)
        ).to_horizontal(time: time, observer: observer)

        expect(horizontal_coordinates.altitude.str(:dms)).to(
          eq("-59° 41′ 58.7214″")
        )
        expect(horizontal_coordinates.azimuth.str(:dms)).to(
          eq("+224° 15′ 26.6575″")
        )
      end
    end

    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 25 - Equatorial to horizon coordinate conversion
    context "with real life arguments (book example)" do
      it "computes properly" do
        time = Time.new(2015, 12, 1, 9, 0, 0, "-08:00")
        observer = Astronoby::Observer.new(
          latitude: Astronoby::Angle.from_degrees(52),
          longitude: Astronoby::Angle.zero
        )

        horizontal_coordinates = described_class.new(
          declination: Astronoby::Angle.from_dms(23, 13, 10),
          right_ascension: nil,
          hour_angle: Astronoby::Angle.from_hms(5, 51, 44)
        ).to_horizontal(time: time, observer: observer)

        expect(horizontal_coordinates.altitude.str(:dms)).to(
          eq("+19° 20′ 3.6428″")
        )
        expect(horizontal_coordinates.azimuth.str(:dms)).to(
          eq("+283° 16′ 15.6982″")
        )
      end
    end
  end

  describe "#to_horizontal" do
    it "gives an azimuth of 180° plus the hour angle at the north pole" do
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(90),
        longitude: Astronoby::Angle.zero
      )

      horizontal = described_class.new(
        right_ascension: Astronoby::Angle.zero,
        declination: Astronoby::Angle.from_degrees(20),
        hour_angle: Astronoby::Angle.from_degrees(45)
      ).to_horizontal(time: Time.utc(2025, 1, 1), observer: observer)

      expect(horizontal.azimuth.degrees).to be_within(1e-9).of(225)
      expect(horizontal.altitude.degrees).to be_within(1e-9).of(20)
    end

    it "gives an altitude of 90° at the zenith" do
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(-88.2),
        longitude: Astronoby::Angle.zero
      )

      horizontal = described_class.new(
        right_ascension: Astronoby::Angle.zero,
        declination: Astronoby::Angle.from_degrees(-88.2),
        hour_angle: Astronoby::Angle.zero
      ).to_horizontal(time: Time.utc(2025, 1, 1), observer: observer)

      expect(horizontal.altitude.degrees).to be_within(1e-6).of(90)
    end
  end

  describe "#to_ecliptic" do
    it "puts the equinox at the origin of the ecliptic" do
      instant = Astronoby::Instant
        .from_terrestrial_time(Astronoby::JulianDate::J2000)

      ecliptic = described_class.zero.to_ecliptic(instant: instant)

      expect(ecliptic.longitude.degrees).to eq(0)
      expect(ecliptic.latitude.degrees).to eq(0)
    end

    it "puts the celestial pole at a longitude of 90° and a latitude of 90° minus the obliquity" do
      instant = Astronoby::Instant
        .from_terrestrial_time(Astronoby::JulianDate::J2000)
      obliquity = Astronoby::MeanObliquity.at(instant)

      ecliptic = described_class.new(
        right_ascension: Astronoby::Angle.from_hours(3),
        declination: Astronoby::Angle.from_degrees(90)
      ).to_ecliptic(instant: instant)

      expect(ecliptic.longitude.degrees).to be_within(1e-9).of(90)
      expect(ecliptic.latitude.degrees)
        .to be_within(1e-9).of(90 - obliquity.degrees)
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 4 - Orbits and Coordinate Systems
    context "with real life arguments (book example)" do
      it "computes properly" do
        right_ascension = Astronoby::Angle.from_hms(11, 10, 13)
        declination = Astronoby::Angle.from_dms(30, 5, 40)
        instant = Astronoby::Instant
          .from_terrestrial_time(Astronoby::JulianDate::J2000)

        ecliptic_coordinates = described_class.new(
          right_ascension: right_ascension,
          declination: declination
        ).to_ecliptic(instant: instant)

        expect(ecliptic_coordinates.latitude.str(:dms)).to(
          eq("+22° 41′ 53.8929″")
        )
        expect(ecliptic_coordinates.longitude.str(:dms)).to(
          eq("+156° 19′ 8.9596″")
        )
      end
    end

    # Source:
    #  Title: Astronomical Algorithms
    #  Author: Jean Meeus
    #  Edition: 2nd edition
    #  Chapter: 13 - Transformation of coordinates
    context "with real life arguments (book example)" do
      it "computes properly" do
        right_ascension = Astronoby::Angle.from_hms(7, 45, 18.946)
        declination = Astronoby::Angle.from_dms(28, 1, 34.26)
        instant = Astronoby::Instant
          .from_terrestrial_time(Astronoby::JulianDate::J2000)

        ecliptic_coordinates = described_class.new(
          right_ascension: right_ascension,
          declination: declination
        ).to_ecliptic(instant: instant)

        expect(ecliptic_coordinates.latitude.str(:dms)).to(
          eq("+6° 41′ 3.0508″")
        )
        expect(ecliptic_coordinates.longitude.str(:dms)).to(
          eq("+113° 12′ 56.2672″")
        )
      end
    end

    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 28 - Equatorial to ecliptic coordinate conversion
    context "with real life arguments (book example)" do
      it "computes properly" do
        right_ascension = Astronoby::Angle.from_hms(9, 34, 53.32)
        declination = Astronoby::Angle.from_dms(19, 32, 6.01)
        instant = Astronoby::Instant.from_time(Time.utc(2009, 7, 6, 0, 0, 0))

        ecliptic_coordinates = described_class.new(
          right_ascension: right_ascension,
          declination: declination
        ).to_ecliptic(instant: instant)

        expect(ecliptic_coordinates.latitude.str(:dms)).to(
          eq("+4° 52′ 31.0228″")
        )
        expect(ecliptic_coordinates.longitude.str(:dms)).to(
          eq("+139° 41′ 9.9842″")
        )
      end
    end
  end
end
