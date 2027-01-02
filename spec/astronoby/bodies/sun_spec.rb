# frozen_string_literal: true

RSpec.describe Astronoby::Sun do
  include TestEphemHelper

  describe "#geometric" do
    it "returns a Geometric position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)
      body = described_class.new(instant: instant, ephem: ephem)

      geometric = body.geometric

      expect(geometric).to be_a(Astronoby::Geometric)
      expect(geometric.position)
        .to eq(
          Astronoby::Vector[
            Astronoby::Distance.from_kilometers(1),
            Astronoby::Distance.from_kilometers(2),
            Astronoby::Distance.from_kilometers(3)
          ]
        )
      expect(geometric.velocity)
        .to eq(
          Astronoby::Vector[
            Astronoby::Velocity.from_kilometers_per_day(4),
            Astronoby::Velocity.from_kilometers_per_day(5),
            Astronoby::Velocity.from_kilometers_per_day(6)
          ]
        )
    end

    it "computes the correct position" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      body = described_class.new(instant: instant, ephem: ephem)

      geometric = body.geometric

      expect(geometric.position.to_a.map(&:km).map(&:round))
        .to eq([-559212, -764499, -307923])
      # IMCCE:    -559190 -764494 -307922
      # Skyfield: -559212 -764499 -307923

      expect(geometric.equatorial.right_ascension.str(:hms))
        .to eq("15h 35m 15.7136s")
      # IMCCE:    15h 35m 15.9231s
      # Skyfield: 15h 35m 15.71s

      expect(geometric.equatorial.declination.str(:dms))
        .to eq("-18° 0′ 31.6799″")
      # IMCCE:    -18° 0′ 32.520″
      # Skyfield: -18° 0′ 31.7″

      expect(geometric.ecliptic.latitude.str(:dms))
        .to eq("+1° 14′ 30.7986″")
      # IMCCE:    +1° 14′ 30.684″
      # Skyfield: +1° 14′ 20.2″

      expect(geometric.ecliptic.longitude.str(:dms))
        .to eq("+235° 50′ 1.5287″")
      # IMCCE:    +235° 50′ 4.632″
      # Skyfield: +236° 11′ 39.9″

      expect(geometric.distance.au)
        .to eq(0.006657772501944143)
      # IMCCE:    0.006657663235
      # Skyfield: 0.006657772501944235
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      body = described_class.new(instant: instant, ephem: ephem)

      geometric = body.geometric

      expect(geometric.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([12.78314, -1.1325, -0.75265])
      # IMCCE:    12.78314 -1.1325 -0.75264
      # Skyfield: 12.78314 -1.1325 -0.75265
    end
  end

  describe "#astrometric" do
    it "returns an Astrometric position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)
      body = described_class.new(instant: instant, ephem: ephem)

      astrometric = body.astrometric

      expect(astrometric).to be_a(Astronoby::Astrometric)
      expect(astrometric.equatorial).to be_a(Astronoby::Coordinates::Equatorial)
      expect(astrometric.distance).to be_a(Astronoby::Distance)
    end

    it "computes the correct position" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      body = described_class.new(instant: instant, ephem: ephem)

      astrometric = body.astrometric

      expect(astrometric.equatorial.right_ascension.str(:hms))
        .to eq("12h 28m 22.5355s")
      # IMCCE:    12h 28m 22.5367s
      # Skyfield: 12h 28m 22.54s

      expect(astrometric.equatorial.declination.str(:dms))
        .to eq("-3° 3′ 50.8603″")
      # IMCCE:    -3° 3′ 50.867″
      # Skyfield: -3° 3′ 50.9″

      expect(astrometric.ecliptic.latitude.str(:dms))
        .to eq("+0° 0′ 2.2276″")
      # IMCCE:    +0° 0′ 2.228″
      # Skyfield: -0° 0′ 0.5″

      expect(astrometric.ecliptic.longitude.str(:dms))
        .to eq("+187° 43′ 27.346″")
      # IMCCE:    +187° 43′ 27.364″
      # Skyfield: +187° 5′ 5.6″

      expect(astrometric.distance.au)
        .to eq(1.0012612429694292)
      # IMCCE:    1.001261241473
      # Skyfield: 1.0012612429694374
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      body = described_class.new(instant: instant, ephem: ephem)

      astrometric = body.astrometric

      expect(astrometric.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([4497.39441, -26976.70841, -11693.26605])
      # IMCCE:    4497.39698 -26976.70808 -11693.2659
      # Skyfield: 4497.39441 -26976.70841 -11693.26605
    end
  end

  describe "#mean_of_date" do
    it "returns a MeanOfDate position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)
      planet = described_class.new(instant: instant, ephem: ephem)

      mean_of_date = planet.mean_of_date

      expect(mean_of_date).to be_a(Astronoby::MeanOfDate)
      expect(mean_of_date.equatorial).to be_a(Astronoby::Coordinates::Equatorial)
      expect(mean_of_date.ecliptic).to be_a(Astronoby::Coordinates::Ecliptic)
      expect(mean_of_date.distance).to be_a(Astronoby::Distance)
    end

    it "computes the correct position" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      mean_of_date = planet.mean_of_date

      expect(mean_of_date.equatorial.right_ascension.str(:hms))
        .to eq("12h 29m 41.9506s")
      # IMCCE:  12h 29m 41.9518s

      expect(mean_of_date.equatorial.declination.str(:dms))
        .to eq("-3° 12′ 22.7195″")
      # IMCCE:  -3° 12′ 22.726″

      expect(mean_of_date.ecliptic.latitude.str(:dms))
        .to eq("-0° 0′ 0.4545″")
      # IMCCE:  -0° 0′ 0.454″

      expect(mean_of_date.ecliptic.longitude.str(:dms))
        .to eq("+188° 5′ 2.2487″")
      # IMCCE:  +188° 5′ 2.267″

      # Note: mean of date distance doesn't really make sense
      # Prefer astrometric.distance
      expect(mean_of_date.distance.au)
        .to eq(1.0012612012638695)
      # IMCCE: 1.001261199767
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      mean_of_date = planet.mean_of_date

      expect(mean_of_date.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([4681.88579, -26950.28231, -11681.78266])
      # IMCCE:  4681.88845  -26950.28194  -11681.78252
    end
  end

  describe "#apparent" do
    it "returns an Apparent position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent = planet.apparent

      expect(apparent).to be_a(Astronoby::Apparent)
      expect(apparent.equatorial).to be_a(Astronoby::Coordinates::Equatorial)
      expect(apparent.ecliptic).to be_a(Astronoby::Coordinates::Ecliptic)
      expect(apparent.distance).to be_a(Astronoby::Distance)
    end

    it "computes the correct position" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent = planet.apparent

      expect(apparent.equatorial.right_ascension.str(:hms))
        .to eq("12h 29m 40.8649s")
      # IMCCE:    12h 29m 40.8661s
      # Skyfield: 12h 29m 40.86s

      expect(apparent.equatorial.declination.str(:dms))
        .to eq("-3° 12′ 17.1718″")
      # IMCCE:    -3° 12′ 17.179″
      # Skyfield: -3° 12′ 17.2″

      expect(apparent.ecliptic.latitude.str(:dms))
        .to eq("-0° 0′ 0.4549″")
      # IMCCE:    -0° 0′ 0.449″
      # Skyfield: -0° 0′ 0.5″

      expect(apparent.ecliptic.longitude.str(:dms))
        .to eq("+188° 4′ 45.1189″")
      # IMCCE:    +188° 4′ 45.119″
      # Skyfield: +188° 4′ 45.1″

      # Note: apparent distance doesn't really make sense
      # Prefer astrometric.distance
      expect(apparent.distance.au)
        .to eq(1.0012612429694294)
      # IMCCE:    1.001261241473
      # Skyfield:  1.0012612429694372
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent = planet.apparent

      expect(apparent.velocity.to_a.map(&:mps).map(&:round))
        .to eq([4682, -26950, -11683])
      # IMCCE:  4682, -26950, -11683
    end

    context "with cache enabled" do
      it "returns the right apparent position with acceptable precision" do
        Astronoby.configuration.cache_enabled = false
        ephem = test_ephem_sun
        first_time = Time.utc(2025, 5, 26, 10, 46, 55)
        first_instant = Astronoby::Instant.from_time(first_time)
        second_time = Time.utc(2025, 5, 26, 10, 46, 56)
        second_instant = Astronoby::Instant.from_time(second_time)
        precision = Astronoby::Angle.from_degree_arcseconds(0.0001)

        _first_apparent = described_class
          .new(instant: first_instant, ephem: ephem)
          .apparent
        second_apparent = described_class
          .new(instant: second_instant, ephem: ephem)
          .apparent
        Astronoby.configuration.cache_enabled = true
        _first_apparent_with_cache = described_class
          .new(instant: first_instant, ephem: ephem)
          .apparent
        second_apparent_with_cache = described_class
          .new(instant: second_instant, ephem: ephem)
          .apparent

        aggregate_failures do
          expect(second_apparent.equatorial.right_ascension.degrees).to(
            be_within(precision.degrees).of(
              second_apparent_with_cache.equatorial.right_ascension.degrees
            )
          )
        end

        Astronoby.reset_configuration!
      end
    end
  end

  describe "#observed_by" do
    it "returns a Topocentric position" do
      time = Time.utc(2025, 2, 7, 12)
      instant = Astronoby::Instant.from_time(time)
      state = double(
        position: Ephem::Core::Vector[1, 2, 3],
        velocity: Ephem::Core::Vector[4, 5, 6]
      )
      segment = double(state_at: state)
      ephem = double(:[] => segment, :type => ::Ephem::SPK::JPL_DE)
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )
      planet = described_class.new(instant: instant, ephem: ephem)

      topocentric = planet.observed_by(observer)

      expect(topocentric).to be_a(Astronoby::Topocentric)
      expect(topocentric.equatorial).to be_a(Astronoby::Coordinates::Equatorial)
      expect(topocentric.ecliptic).to be_a(Astronoby::Coordinates::Ecliptic)
      expect(topocentric.horizontal).to be_a(Astronoby::Coordinates::Horizontal)
      expect(topocentric.distance).to be_a(Astronoby::Distance)
    end

    it "computes the correct position" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(1.364917),
        longitude: Astronoby::Angle.from_degrees(103.822872)
      )
      planet = described_class.new(instant: instant, ephem: ephem)

      topocentric = planet.observed_by(observer)

      aggregate_failures do
        expect(topocentric.equatorial.right_ascension.str(:hms))
          .to eq("12h 29m 41.4334s")
        # IMCCE:      12h 29m 41.4346s
        # Horizons:   12h 29m 41.430649s
        # Stellarium: 12h 29m 41.43s
        # Skyfield:   12h 29m 41.43s

        expect(topocentric.equatorial.declination.str(:dms))
          .to eq("-3° 12′ 17.5007″")
        # IMCCE:      -3° 12′ 17.508″
        # Horizons:   -3° 12′ 17.50513″
        # Stellarium: -3° 12′ 17.5″
        # Skyfield:   -3° 12′ 17.5″

        expect(topocentric.horizontal.azimuth.str(:dms))
          .to eq("+93° 44′ 20.1997″")
        # IMCCE:      +93° 44′ 20.040″
        # Horizons:   +93° 44′ 20.1653″
        # Stellarium: +93° 44′ 20.1″
        # Skyfield:   +93° 44′ 20.2″

        expect(topocentric.horizontal.altitude.str(:dms))
          .to eq("+16° 16′ 19.7082″")
        # IMCCE:      +16° 16′ 18.120″
        # Horizons:   +16° 16′ 18.804″
        # Stellarium: +16° 16′ 18.3″
        # Skyfield:   +16° 16′ 19.2″
      end
    end

    context "with refraction" do
      it "computes the correct position" do
        time = Time.utc(2025, 10, 1)
        instant = Astronoby::Instant.from_time(time)
        ephem = test_ephem_sun
        observer = Astronoby::Observer.new(
          latitude: Astronoby::Angle.from_degrees(1.364917),
          longitude: Astronoby::Angle.from_degrees(103.822872)
        )
        planet = described_class.new(instant: instant, ephem: ephem)

        topocentric = planet.observed_by(observer)
        horizontal = topocentric.horizontal(refraction: true)

        aggregate_failures do
          expect(horizontal).to be_refracted
          expect(horizontal.azimuth.str(:dms))
            .to eq("+93° 44′ 20.1997″")
          # Horizons:   +93° 44′ 20.1644″
          # Stellarium: +93° 44′ 20.2″
          # Skyfield:   +93° 44′ 20.2″

          expect(horizontal.altitude.str(:dms))
            .to eq("+16° 19′ 40.4832″")
          # Horizons:   +16° 19′ 42.1874″
          # Stellarium: +16° 19′ 39.8″
          # Skyfield:   +16° 19′ 39.3″
        end
      end
    end
  end

  describe "#angular_diameter" do
    it "returns an Angle" do
      time = Time.utc(2025, 1, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      expect(sun.angular_diameter).to be_a Astronoby::Angle
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.147
    it "computes and return the Sun's apparent diameter for 2015-02-15" do
      time = Time.utc(2015, 2, 15)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      expect(sun.angular_diameter.str(:dms))
        .to eq "+0° 32′ 22.4991″"
      # Result from the book: 0° 32′″
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.150
    it "computes and return the Sun's apparent diameter for 2015-08-09" do
      time = Time.utc(2015, 8, 9)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      expect(sun.angular_diameter.str(:dms))
        .to eq "+0° 31′ 32.0755″"
      # Result from the book: 0° 32′″
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.150
    it "computes and return the Sun's apparent diameter for 2010-05-06" do
      time = Time.utc(2010, 5, 6)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      expect(sun.angular_diameter.str(:dms))
        .to eq "+0° 31′ 41.9215″"
      # Result from the book: 0° 32′″
    end

    it "returns the angular diameter for 2025-10-01" do
      time = Time.utc(2025, 10, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      angular_diameter = sun.angular_diameter

      expect(angular_diameter.str(:dms))
        .to eq("+0° 31′ 56.0458″")
      # IMCCE:    +0° 31′ 56.0457″
      # Horizons: +0° 31′ 56.046″
      # Skyfield: +0° 31′ 56.8719″
    end
  end

  describe "#equation_of_time" do
    it "returns a Duration" do
      time = Time.utc(2025, 1, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time).to be_a Astronoby::Duration
    end

    it "keeps growing steadily once the Sun has passed the March equinox" do
      ephem = test_ephem_sun
      before_equinox = described_class.new(
        instant: Astronoby::Instant.from_time(Time.utc(2025, 3, 20, 6)),
        ephem: ephem
      )
      after_equinox = described_class.new(
        instant: Astronoby::Instant.from_time(Time.utc(2025, 3, 21)),
        ephem: ephem
      )
      two_days_later = described_class.new(
        instant: Astronoby::Instant.from_time(Time.utc(2025, 3, 22, 6)),
        ephem: ephem
      )

      expect(after_equinox.equation_of_time.seconds).to be_between(
        before_equinox.equation_of_time.seconds,
        two_days_later.equation_of_time.seconds
      )
    end

    # Source:
    #  Title: Practical Astronomy with your Calculator or Spreadsheet
    #  Authors: Peter Duffett-Smith and Jonathan Zwart
    #  Edition: Cambridge University Press
    #  Chapter: 51 - The equation of time, p.116
    it "returns the right value of 2010-07-27" do
      time = Time.utc(2010, 7, 27)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time.seconds).to eq(-392)
      # Value from Practical Astronomy: 392
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.148
    it "returns the right value of 2016-05-05" do
      time = Time.utc(2016, 5, 5)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time.seconds).to eq(199)
      # Value from Celestial Calculations: 199
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.150
    it "returns the right value of 2015-08-09" do
      time = Time.utc(2015, 8, 9)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time.seconds).to eq(-336)
      # Value from Celestial Calculations: 337
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.150
    it "returns the right value of 2010-05-06" do
      time = Time.utc(2010, 5, 6)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time.seconds).to eq(202)
      # Value from Celestial Calculations: 201
    end

    # Source:
    #  Title: Celestial Calculations
    #  Author: J. L. Lawrence
    #  Edition: MIT Press
    #  Chapter: 6 - The Sun, p.150
    it "returns the right value of 2020-01-01" do
      time = Time.utc(2020, 1, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      sun = described_class.new(instant: instant, ephem: ephem)

      equation_of_time = sun.equation_of_time

      expect(equation_of_time.seconds).to eq(-185)
      # Value from Celestial Calculations: 187
    end
  end

  describe "::rise_transit_set_events" do
    it "delegates to RiseTransitSetCalculator with a date" do
      ephem = test_ephem
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )
      date = Date.new(2025, 3, 14)

      events = described_class.rise_transit_set_events(
        observer: observer,
        date: date,
        ephem: ephem
      )

      expect(events).to be_a(Astronoby::RiseTransitSetEvents)
      expect(events.rising_times.first)
        .to eq Time.utc(2025, 3, 14, 6, 5, 50)
    end

    it "delegates to RiseTransitSetCalculator with a time range" do
      ephem = test_ephem
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.zero,
        longitude: Astronoby::Angle.zero
      )
      start_time = Time.utc(2025, 3, 14, 0, 0, 0)
      end_time = Time.utc(2025, 3, 14, 23, 59, 59)

      events = described_class.rise_transit_set_events(
        observer: observer,
        start_time: start_time,
        end_time: end_time,
        ephem: ephem
      )

      expect(events).to be_a(Astronoby::RiseTransitSetEvents)
      expect(events.rising_times.first)
        .to eq Time.utc(2025, 3, 14, 6, 5, 50)
    end
  end

  describe "::twilight_events" do
    it "delegates to TwilightCalculator with a date" do
      ephem = test_ephem_sun
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(48.8575),
        longitude: Astronoby::Angle.from_degrees(2.3514)
      )
      date = Date.new(2024, 3, 14)

      event = described_class.twilight_events(
        observer: observer,
        date: date,
        ephem: ephem
      )

      expect(event).to be_a(Astronoby::TwilightEvent)
      expect(event.morning_civil_twilight_time)
        .to eq Time.utc(2024, 3, 14, 5, 33, 55)
    end

    it "delegates to TwilightCalculator with a time range" do
      ephem = test_ephem_sun
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(48.8575),
        longitude: Astronoby::Angle.from_degrees(2.3514)
      )
      start_time = Time.utc(2024, 3, 14, 0, 0, 0)
      end_time = Time.utc(2024, 3, 14, 23, 59, 59)

      events = described_class.twilight_events(
        observer: observer,
        start_time: start_time,
        end_time: end_time,
        ephem: ephem
      )

      expect(events).to be_a(Astronoby::TwilightEvents)
    end
  end

  describe "::march_equinox" do
    it "delegates to EquinoxSolstice" do
      ephem = test_ephem_sun

      time = described_class.march_equinox(2025, ephem: ephem)

      expect(time).to be_a(Time)
      expect(time).to eq(Astronoby::EquinoxSolstice.march_equinox(2025, ephem))
    end
  end

  describe "::june_solstice" do
    it "delegates to EquinoxSolstice" do
      ephem = test_ephem_sun

      time = described_class.june_solstice(2025, ephem: ephem)

      expect(time).to be_a(Time)
      expect(time).to eq(Astronoby::EquinoxSolstice.june_solstice(2025, ephem))
    end
  end

  describe "::september_equinox" do
    it "delegates to EquinoxSolstice" do
      ephem = test_ephem_sun

      time = described_class.september_equinox(2025, ephem: ephem)

      expect(time).to be_a(Time)
      expect(time).to eq(
        Astronoby::EquinoxSolstice.september_equinox(2025, ephem)
      )
    end
  end

  describe "::december_solstice" do
    it "delegates to EquinoxSolstice" do
      ephem = test_ephem_sun

      time = described_class.december_solstice(2025, ephem: ephem)

      expect(time).to be_a(Time)
      expect(time).to eq(
        Astronoby::EquinoxSolstice.december_solstice(2025, ephem)
      )
    end
  end

  describe "#phase_angle" do
    it "returns nil" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      phase_angle = planet.phase_angle

      expect(phase_angle).to be_nil
    end
  end

  describe "#illuminated_fraction" do
    it "returns nil" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      illuminated_fraction = planet.illuminated_fraction

      expect(illuminated_fraction).to be_nil
    end
  end

  describe "#apparent_magnitude" do
    it "returns the apparent magnitude for 2025-07-14" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_sun
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent_magnitude = planet.apparent_magnitude

      expect(apparent_magnitude.round(2)).to eq(-26.7)
      # IMCCE:      -26.7
      # Horizons:   -26.707
      # Stellarium: -26.71
    end
  end
end
