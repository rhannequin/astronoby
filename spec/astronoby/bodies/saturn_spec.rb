# frozen_string_literal: true

RSpec.describe Astronoby::Saturn do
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
      planet = described_class.new(instant: instant, ephem: ephem)

      geometric = planet.geometric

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
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      geometric = planet.geometric

      expect(geometric.position.to_a.map(&:km).map(&:round))
        .to eq([1425287156, -107081762, -105619617])
      # IMCCE:    1425287177 -107081757 -105619619
      # Skyfield: 1425287156 -107081762 -105619617

      expect(geometric.equatorial.right_ascension.str(:hms))
        .to eq("23h 42m 48.8262s")
      # IMCCE:    23h 42m 48.8263s
      # Skyfield: 23h 42m 48.83s

      expect(geometric.equatorial.declination.str(:dms))
        .to eq("-4° 13′ 34.4574″")
      # IMCCE:    -4° 13′ 34.458″
      # Skyfield: -4° 13′ 34.5″

      expect(geometric.ecliptic.latitude.str(:dms))
        .to eq("-2° 10′ 18.0316″")
      # IMCCE:    -2° 10′ 18.032″
      # Skyfield: -2° 10′ 18.1″

      expect(geometric.ecliptic.longitude.str(:dms))
        .to eq("+354° 22′ 47.1818″")
      # IMCCE:    +354° 22′ 47.182″
      # Skyfield: +354° 44′ 7.3″

      expect(geometric.distance.au)
        .to eq(9.580357829247028)
      # IMCCE:    9.580357970998
      # Skyfield: 9.580357829243903
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      geometric = planet.geometric

      expect(geometric.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([410.67304, 8873.99334, 3647.70519])
      # IMCCE:    410.67305 8873.99334 3647.70521
      # Skyfield: 410.673037 8873.99334 3647.70519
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
      planet = described_class.new(instant: instant, ephem: ephem)

      astrometric = planet.astrometric

      expect(astrometric).to be_a(Astronoby::Astrometric)
      expect(astrometric.equatorial).to be_a(Astronoby::Coordinates::Equatorial)
      expect(astrometric.distance).to be_a(Astronoby::Distance)
    end

    it "computes the correct position" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      astrometric = planet.astrometric

      expect(astrometric.equatorial.right_ascension.str(:hms))
        .to eq("0h 3m 50.3692s")
      # IMCCE:    0h 3m 50.3693s
      # Skyfield: 0h 3m 50.37s

      expect(astrometric.equatorial.declination.str(:dms))
        .to eq("-1° 52′ 50.7216″")
      # IMCCE:    -1° 52′ 50.722″
      # Skyfield: -1° 52′ 50.7″

      expect(astrometric.ecliptic.latitude.str(:dms))
        .to eq("-2° 6′ 26.3398″")
      # IMCCE:    -2° 6′ 26.340″
      # Skyfield: -2° 6′ 25.3″

      expect(astrometric.ecliptic.longitude.str(:dms))
        .to eq("+0° 7′ 56.1076″")
      # IMCCE:    +0° 7′ 56.108″
      # Skyfield: +0° 29′ 16.2″

      expect(astrometric.distance.au)
        .to eq(9.878564617430335)
      # IMCCE:    9.878564573683
      # Skyfield: 9.878564617268683
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      astrometric = planet.astrometric

      expect(astrometric.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([-27194.09962, 18131.5833, 7660.22549])
      # IMCCE:    -27194.10006 18131.58209 7660.22501
      # Skyfield: -27194.09962 18131.5833  7660.22549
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
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      mean_of_date = planet.mean_of_date

      expect(mean_of_date.equatorial.right_ascension.str(:hms))
        .to eq("0h 5m 8.9047s")
      # IMCCE:  0h 5m 8.9047s

      expect(mean_of_date.equatorial.declination.str(:dms))
        .to eq("-1° 44′ 18.9965″")
      # IMCCE:  -1° 44′ 18.997″

      expect(mean_of_date.ecliptic.latitude.str(:dms))
        .to eq("-2° 6′ 25.3683″")
      # IMCCE:  -2° 6′ 25.369″

      expect(mean_of_date.ecliptic.longitude.str(:dms))
        .to eq("+0° 29′ 21.2503″")
      # IMCCE:  +0° 29′ 21.251″

      # Note: mean of date distance doesn't really make sense
      # Prefer astrometric.distance
      expect(mean_of_date.distance.au)
        .to eq(9.878579101805823)
      # IMCCE: 9.878579058059
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      mean_of_date = planet.mean_of_date

      expect(mean_of_date.velocity.to_a.map(&:mps).map { _1.round(5) })
        .to eq([-27315.85339, 17976.7107, 7592.94996])
      # IMCCE:  -27315.85388  17976.70941 7592.94947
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
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent = planet.apparent

      expect(apparent.equatorial.right_ascension.str(:hms))
        .to eq("0h 5m 8.1636s")
      # IMCCE:    0h 5m 8.1636s
      # Skyfield: 0h 5m 8.16s

      expect(apparent.equatorial.declination.str(:dms))
        .to eq("-1° 44′ 22.8501″")
      # IMCCE:    -1° 44′ 22.850″
      # Skyfield: -1° 44′ 22.9″

      expect(apparent.ecliptic.latitude.str(:dms))
        .to eq("-2° 6′ 24.5557″")
      # IMCCE:    -2° 6′ 24.557″
      # Skyfield: -2° 6′ 24.6″

      expect(apparent.ecliptic.longitude.str(:dms))
        .to eq("+0° 29′ 9.1984″")
      # IMCCE:    +0° 29′ 9.197″
      # Skyfield: +0° 29′ 9.2″

      # Note: apparent distance doesn't really make sense
      # Prefer astrometric.distance
      expect(apparent.distance.au)
        .to eq(9.878564617430339)
      # IMCCE:    9.878564573683
      # Skyfield: 9.878564617268687
    end

    it "computes the correct velocity" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent = planet.apparent

      expect(apparent.velocity.to_a.map(&:mps).map(&:round))
        .to eq([-27316, 17976, 7594])
      # IMCCE:  -27313, 17975, 7593
    end

    context "with cache enabled" do
      it "returns the right apparent position with acceptable precision" do
        Astronoby.configuration.cache_enabled = false
        ephem = test_ephem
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
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      observer = Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(48.8575),
        longitude: Astronoby::Angle.from_degrees(2.3514)
      )
      planet = described_class.new(instant: instant, ephem: ephem)

      topocentric = planet.observed_by(observer)

      aggregate_failures do
        expect(topocentric.equatorial.right_ascension.str(:hms))
          .to eq("0h 5m 8.1959s")
        # IMCCE:      0h 5m 8.1960s
        # Horizons:   0h 5m 8.192788s
        # Stellarium: 0h 5m 8.21s
        # Skyfield:   0h 5m 8.20s

        expect(topocentric.equatorial.declination.str(:dms))
          .to eq("-1° 44′ 23.505″")
        # IMCCE:      -1° 44′ 23.505″
        # Horizons:   -1° 44′ 23.50701″
        # Stellarium: -1° 44′ 23.5″
        # Skyfield:   -1° 44′ 23.5″

        expect(topocentric.horizontal.azimuth.str(:dms))
          .to eq("+76° 26′ 43.7439″")
        # IMCCE:      +76° 26′ 43.440″
        # Horizons:   +76° 26′ 44.2263″
        # Stellarium: +76° 26′ 43.2″
        # Skyfield:   +76° 26′ 44.0″

        expect(topocentric.horizontal.altitude.str(:dms))
          .to eq("-13° 50′ 8.1271″")
        # IMCCE:      -13° 50′ 8.520″
        # Horizons:   -13° 50′ 7.7396″
        # Stellarium: -13° 50′ 8.6″
        # Skyfield:   -13° 50′ 7.9″
      end
    end
  end

  describe "#phase_angle" do
    it "returns the phase angle for 2025-07-14" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      phase_angle = planet.phase_angle

      expect(phase_angle.str(:dms)).to eq "+5° 44′ 6.4816″"
      # IMCCE:    +5° 44′ 6.4816″
      # Horizons: +5° 43′ 59.52″
      # Skyfield: +5° 43′ 53.3″
    end
  end

  describe "#illuminated_fraction" do
    it "returns the illuminated fraction for 2025-07-14" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      illuminated_fraction = planet.illuminated_fraction

      expect(illuminated_fraction.round(4)).to eq 0.9975
      # Skyfield: 0.9975
    end
  end

  describe "#apparent_magnitude" do
    it "returns the apparent magnitude for 2025-07-14" do
      time = Time.utc(2025, 7, 14)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent_magnitude = planet.apparent_magnitude

      expect(apparent_magnitude.round(2)).to eq(0.89)
      # Opale:      0.89
      # Horizons:   0.893
      # Stellarium: 0.89
      # Skyfield:   0.89
    end

    it "returns the apparent magnitude for 2025-06-19" do
      time = Time.utc(2025, 6, 19)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent_magnitude = planet.apparent_magnitude

      expect(apparent_magnitude.round(2)).to eq(1.01)
      # Opale:      1.01
      # Horizons:   1.011
      # Stellarium: 1.01
      # Skyfield:   1.01
    end

    it "includes the rings, open by 26° on 2032-12-30" do
      time = Time.utc(2032, 12, 30)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem_inpop_2000_2050
      planet = described_class.new(instant: instant, ephem: ephem)

      apparent_magnitude = planet.apparent_magnitude

      expect(apparent_magnitude.round(2)).to eq(-0.45)
      # Opale: -0.45
    end
  end

  describe "#angular_diameter" do
    it "returns the angular diameter for 2025-06-01" do
      time = Time.utc(2025, 6, 1)
      instant = Astronoby::Instant.from_time(time)
      ephem = test_ephem
      planet = described_class.new(instant: instant, ephem: ephem)

      angular_diameter = planet.angular_diameter

      expect(angular_diameter.str(:dms))
        .to eq("+0° 0′ 16.8237″")
      # IMCCE:    +0° 0′ 16.8237″
      # Horizons: +0° 0′ 16.8237″
      # Skyfield: +0° 0′ 16.8237″
    end
  end
end
