# frozen_string_literal: true

RSpec.describe Astronoby::Sky::Target do
  include TestEphemHelper

  describe "#at" do
    it "returns the body at the instant" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
      ephem = test_ephem
      sky = Astronoby::Sky.new(ephem)

      mars = sky.mars.at(instant)

      expect(mars).to be_a(Astronoby::Mars)
      expect(mars.instant).to eq(instant)
      expect(mars.apparent.position.map(&:m).to_a).to eq(
        Astronoby::Mars.new(ephem: ephem, instant: instant)
          .apparent.position.map(&:m).to_a
      )
    end

    it "takes a Time as well as an instant" do
      time = Time.utc(2025, 10, 1)
      sky = Astronoby::Sky.new(test_ephem)

      mars = sky.mars.at(time)

      expect(mars.instant).to eq(Astronoby::Instant.from_time(time))
    end

    it "raises for anything but an instant or a Time" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.mars.at(Date.new(2025, 10, 1)) }.to raise_error(
        Astronoby::UnsupportedFormatError,
        /Expected an Astronoby::Instant or a Time/
      )
    end

    it "gives the Moon the sky's orientation kernel" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
      orientation = test_orientation
      sky = Astronoby::Sky.new(test_ephem, orientation: orientation)

      moon = sky.moon.at(instant)

      expect(moon.orientation).to be(orientation)
    end

    it "returns the deep-sky object's position seen from the sky's Earth" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
      ephem = test_ephem
      sky = Astronoby::Sky.new(ephem)
      vega = Astronoby::DeepSkyObject.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(18, 36, 56.33635),
          declination: Astronoby::Angle.from_dms(38, 47, 1.2802)
        ),
        parallax: Astronoby::Angle.from_degree_arcseconds(0.13023)
      )

      position = sky[vega].at(instant)

      expect(position).to be_a(Astronoby::DeepSkyObjectPosition)
      expect(position.apparent.position.map(&:m).to_a).to eq(
        vega.at(instant, ephem: ephem).apparent.position.map(&:m).to_a
      )
    end
  end

  describe "#center, #upper_limb and #lower_limb" do
    it "return the point of the target" do
      sky = Astronoby::Sky.new(test_ephem)

      points = [sky.moon.center, sky.moon.upper_limb, sky.moon.lower_limb]

      expect(points.map(&:target)).to all(be(sky.moon))
      expect(points.map(&:reference))
        .to eq([:center, :upper_limb, :lower_limb])
    end

    it "raises for the limb of a deep-sky object" do
      sky = Astronoby::Sky.new(test_ephem)
      vega = Astronoby::DeepSkyObject.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(18, 36, 56.33635),
          declination: Astronoby::Angle.from_dms(38, 47, 1.2802)
        )
      )

      expect { sky[vega].upper_limb }
        .to raise_error(ArgumentError, "A deep-sky object has no limb")
    end

    it "raises for the limbs of Earth, on which the observer stands" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.earth.lower_limb }.to raise_error(
        ArgumentError,
        "Earth has no limb for an observer standing on it"
      )
    end
  end

  describe "#oppositions" do
    it "returns the oppositions of a superior planet" do
      sky = Astronoby::Sky.new(test_ephem)

      oppositions = sky.mars.oppositions.between(
        Time.utc(2025, 1, 1),
        Time.utc(2026, 1, 1)
      )

      expect(oppositions.map { _1.instant.to_time.round })
        .to eq([Time.utc(2025, 1, 16, 2, 38, 35)])
    end

    it "raises for an inferior planet" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.venus.oppositions }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Venus has no oppositions with the Sun"
      )
    end
  end

  describe "#conjunctions" do
    it "returns the conjunctions of a planet" do
      sky = Astronoby::Sky.new(test_ephem)

      conjunction = sky.mercury.conjunctions
        .from(Astronoby::Instant.from_time(Time.utc(2025, 1, 2)))
        .first

      expect(conjunction).to be_superior
      expect(conjunction.instant.to_time.round)
        .to eq(Time.utc(2025, 2, 9, 12, 8, 6))
    end

    it "raises for the Moon" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.moon.conjunctions }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Moon has no conjunctions with the Sun"
      )
    end
  end

  describe "#greatest_elongations" do
    it "finds an elongation just after the start of the search" do
      sky = Astronoby::Sky.new(test_ephem)

      elongation = sky.venus.greatest_elongations
        .from(Astronoby::Instant.from_time(Time.utc(2025, 5, 31)))
        .first

      expect(elongation).to be_western
      expect(elongation.instant.to_time.round)
        .to eq(Time.utc(2025, 6, 1, 3, 28, 39))
    end

    it "returns the greatest elongations of an inferior planet" do
      sky = Astronoby::Sky.new(test_ephem)

      elongation = sky.venus.greatest_elongations
        .from(Astronoby::Instant.from_time(Time.utc(2025, 1, 2)))
        .first

      expect(elongation).to be_eastern
      expect(elongation.instant.to_time.round)
        .to eq(Time.utc(2025, 1, 10, 5, 1, 19))
      expect(elongation.angle.degrees).to be_within(0.01).of(47.17)
    end

    it "raises for a superior planet" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.mars.greatest_elongations }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Mars has no greatest elongations from the Sun"
      )
    end
  end

  describe "#eclipses" do
    it "returns the lunar eclipses" do
      sky = Astronoby::Sky.new(test_ephem)

      eclipses = sky.moon.eclipses.between(
        Time.utc(2025, 1, 1),
        Time.utc(2026, 1, 1)
      )

      expect(eclipses.map { [_1.kind, _1.instant.to_time.round] }).to eq(
        [
          [:total, Time.utc(2025, 3, 14, 6, 58, 47)],
          [:total, Time.utc(2025, 9, 7, 18, 11, 49)]
        ]
      )
    end

    it "raises for anything but the Moon" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.sun.eclipses }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only the Moon has eclipses"
      )
    end
  end

  describe "#apogees and #perigees" do
    it "return when the Moon is farthest from and closest to Earth" do
      sky = Astronoby::Sky.new(test_ephem)

      start_time = Time.utc(2025, 1, 1)
      end_time = Time.utc(2025, 2, 1)

      apogees = sky.moon.apogees.between(start_time, end_time)
      perigees = sky.moon.perigees.between(start_time, end_time)

      expect(apogees.size).to eq(1)
      expect(apogees.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 21, 4, 54, 7.51))
      expect(apogees.first.distance.km).to be_within(0.001).of(404298.089)
      expect(perigees.size).to eq(1)
      expect(perigees.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 8, 0, 1, 5.20))
      expect(perigees.first.distance.km).to be_within(0.001).of(370170.692)
      # IMCCE:    2025-01-21T04:54:07.5Z 404298.089 km,
      #           2025-01-08T00:01:05.2Z 370170.692 km
      # Skyfield, zero of the geometric radial velocity:
      #           2025-01-21T04:54:07.51Z, 2025-01-08T00:01:05.20Z
    end

    it "do not depend on the range searched" do
      sky = Astronoby::Sky.new(test_ephem)

      within_month = sky.moon.perigees
        .between(Time.utc(2025, 1, 1), Time.utc(2025, 2, 1))
      searched_from = sky.moon.perigees
        .from(Astronoby::Instant.from_time(Time.utc(2025, 1, 2)))
        .first

      expect(searched_from.instant).to eq(within_month.first.instant)
    end

    it "search a month first when read from a start" do
      sky = Astronoby::Sky.new(test_ephem)
      searched_days = []
      allow(Astronoby::ExtremumCalculator)
        .to receive(:new).and_wrap_original do |new, **options|
          calculator = new.call(**options)
          %i[apoapsis_events_between periapsis_events_between].each do |name|
            allow(calculator).to receive(name)
              .and_wrap_original do |search, start_instant, end_instant|
                searched_days << end_instant.tt - start_instant.tt
                search.call(start_instant, end_instant)
              end
          end
          calculator
        end
      start = Astronoby::Instant.from_time(Time.utc(2025, 3, 1))

      sky.moon.apogees.from(start).first
      sky.moon.perigees.from(start).first

      padding = 1.0 / Astronoby::Constants::SECONDS_PER_DAY
      expect(searched_days).to all(be_within(1e-6).of(35 + padding))
      expect(searched_days.size).to eq(2)
    end

    it "raise for anything but the Moon" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.sun.apogees }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only the Moon has apogees"
      )
      expect { sky.sun.perigees }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only the Moon has perigees"
      )
    end

    it "point a planet to its perihelia and aphelia" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.earth.perigees }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Earth has perihelia and aphelia, not perigees"
      )
      expect { sky.mars.apogees }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Mars has perihelia and aphelia, not apogees"
      )
    end
  end

  describe "#perihelia and #aphelia" do
    it "return when Earth is closest to and farthest from the Sun" do
      sky = Astronoby::Sky.new(test_ephem_inpop_2000_2050)

      start_time = Time.utc(2026, 1, 1)
      end_time = Time.utc(2027, 1, 1)

      perihelia = sky.earth.perihelia.between(start_time, end_time)
      aphelia = sky.earth.aphelia.between(start_time, end_time)

      expect(perihelia.size).to eq(1)
      expect(perihelia.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2026, 1, 3, 17, 15, 38.03))
      expect(perihelia.first.distance.km).to be_within(0.001).of(147099894.017)
      expect(aphelia.size).to eq(1)
      expect(aphelia.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2026, 7, 6, 17, 30, 38.74))
      expect(aphelia.first.distance.km).to be_within(0.001).of(152087774.325)
      # IMCCE:    2026-01-03T17:15:38.1Z 147099894.017 km,
      #           2026-07-06T17:30:39.0Z 152087774.325 km
      # Skyfield, zero of the geometric radial velocity:
      #           2026-01-03T17:15:38.03Z
    end

    it "return the apsides of an inner planet" do
      sky = Astronoby::Sky.new(test_ephem_inpop_2000_2050)

      start_time = Time.utc(2025, 1, 1)
      end_time = Time.utc(2025, 4, 1)

      perihelia = sky.mercury.perihelia.between(start_time, end_time)
      aphelia = sky.mercury.aphelia.between(start_time, end_time)

      expect(perihelia.size).to eq(1)
      expect(perihelia.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 3, 4, 13, 38, 57.50))
      expect(perihelia.first.distance.km).to be_within(0.001).of(46000815.576)
      expect(aphelia.size).to eq(1)
      expect(aphelia.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 19, 14, 0, 38.94))
      expect(aphelia.first.distance.km).to be_within(0.001).of(69817561.841)
      # IMCCE:    2025-03-04T13:38:57.5Z 46000815.576 km,
      #           2025-01-19T14:00:38.9Z 69817561.841 km
    end

    it "return the perihelia of a giant planet" do
      sky = Astronoby::Sky.new(test_ephem_inpop_2000_2050)

      perihelia = sky.jupiter.perihelia
        .between(Time.utc(2022, 1, 1), Time.utc(2024, 1, 1))

      expect(perihelia.size).to eq(1)
      expect(perihelia.first.instant.to_time)
        .to be_within(0.01).of(Time.utc(2023, 1, 20, 11, 41, 25.47))
      # IMCCE:    2023-01-20T11:41:26.6Z
      # Skyfield, zero of the geometric radial velocity:
      #           2023-01-20T11:41:25.47Z
    end

    it "find every extremum of the distance, as the Sun moves" do
      sky = Astronoby::Sky.new(test_ephem_inpop_full)

      start_time = Time.utc(2040, 1, 1)
      end_time = Time.utc(2052, 1, 1)

      perihelia = sky.neptune.perihelia.between(start_time, end_time)
      aphelia = sky.neptune.aphelia.between(start_time, end_time)

      expect(perihelia.map { _1.instant.to_time.round }).to eq([
        Time.utc(2042, 9, 3, 12, 24, 47),
        Time.utc(2050, 6, 29, 15, 35, 48)
      ])
      expect(aphelia.map { _1.instant.to_time.round }).to eq([
        Time.utc(2049, 11, 1, 3, 26, 14)
      ])
      # IMCCE:    2042-09-03T12:24:35.0Z, 2050-06-29T15:35:50.0Z,
      #           2049-11-01T03:25:50.7Z
      # Skyfield, zero of the geometric radial velocity:
      #           2042-09-03T12:24:47.00Z, 2050-06-29T15:35:48.13Z
    end

    it "find a perihelion next to the end of the ephemeris" do
      sky = Astronoby::Sky.new(test_ephem_inpop)

      perihelia = sky.earth.perihelia
        .between(Time.utc(2025, 12, 1), Time.utc(2026, 1, 4))

      expect(perihelia.map { _1.instant.to_time.round }).to eq([
        Time.utc(2026, 1, 3, 17, 15, 38)
      ])
      # IMCCE: 2026-01-03T17:15:38.1Z
    end

    it "do not depend on the range searched next to the start of the ephemeris" do
      sky = Astronoby::Sky.new(test_ephem_inpop_2000_2050)

      within_month = sky.earth.perihelia
        .between(Time.utc(2000, 1, 3), Time.utc(2000, 2, 1))
      within_two_years = sky.earth.perihelia
        .between(Time.utc(2000, 1, 3), Time.utc(2002, 1, 1))

      expect(within_month.size).to eq(1)
      expect(within_two_years.first.instant).to eq(within_month.first.instant)
    end

    it "do not depend on the range searched" do
      sky = Astronoby::Sky.new(test_ephem_inpop_2000_2050)

      within_year = sky.earth.perihelia
        .between(Time.utc(2026, 1, 1), Time.utc(2027, 1, 1))
      from_start = sky.earth.perihelia
        .from(Astronoby::Instant.from_time(Time.utc(2025, 6, 1)))
        .first

      expect(from_start.instant).to eq(within_year.first.instant)
    end

    it "raise for anything but a planet" do
      sky = Astronoby::Sky.new(test_ephem)
      vega = Astronoby::DeepSkyObject.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(18, 36, 56.336),
          declination: Astronoby::Angle.from_dms(38, 47, 1.28)
        )
      )

      expect { sky.moon.perihelia }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Astronoby::Moon has apogees and perigees, not perihelia"
      )
      expect { sky.sun.aphelia }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only planets have aphelia"
      )
      expect { sky[vega].perihelia }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only planets have perihelia"
      )
    end
  end

  describe "#phases" do
    it "returns the phases of the Moon from the ephemeris" do
      sky = Astronoby::Sky.new(test_ephem)

      phases = sky.moon.phases.between(Time.utc(2025, 1, 1), Time.utc(2025, 2, 1))

      expect(phases.map(&:phase))
        .to eq([:first_quarter, :full_moon, :last_quarter, :new_moon])
      expect(phases[0].instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 6, 23, 56, 17.65))
      expect(phases[1].instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 13, 22, 26, 54.54))
      expect(phases[2].instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 21, 20, 30, 47.47))
      expect(phases[3].instant.to_time)
        .to be_within(0.01).of(Time.utc(2025, 1, 29, 12, 35, 58.91))
      # IMCCE:    2025-01-06T23:56:18Z, 2025-01-13T22:26:55Z,
      #           2025-01-21T20:30:48Z, 2025-01-29T12:35:59Z
      # Skyfield: 2025-01-06T23:56:17.65Z, 2025-01-13T22:26:54.54Z,
      #           2025-01-21T20:30:47.46Z, 2025-01-29T12:35:58.90Z
    end

    it "raises for a range the ephemeris does not cover" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.moon.phases.between(Time.utc(2030, 1, 1), Time.utc(2030, 2, 1)) }
        .to raise_error(::Ephem::OutOfRangeError, /ends before 2030-01-01/)
    end

    it "finds them with geometric positions rounded by the cache" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.configuration.cache_precision(:geometric, 5)
      sky = Astronoby::Sky.new(test_ephem)

      phases = sky.moon.phases.between(Time.utc(2025, 1, 1), Time.utc(2025, 2, 1))

      expect(phases[1].instant.to_time)
        .to be_within(1).of(Time.utc(2025, 1, 13, 22, 26, 54.54))
    end

    it "agrees with the apparent longitudes of the Moon and the Sun" do
      ephem = test_ephem
      sky = Astronoby::Sky.new(ephem)

      full_moon = sky.moon.phases
        .from(Astronoby::Instant.from_time(Time.utc(2025, 1, 10)))
        .first
      moon = Astronoby::Moon.new(ephem: ephem, instant: full_moon.instant)
      sun = Astronoby::Sun.new(ephem: ephem, instant: full_moon.instant)
      difference = moon.apparent.ecliptic.longitude.degrees -
        sun.apparent.ecliptic.longitude.degrees

      expect(full_moon.phase).to eq(:full_moon)
      expect(difference % 360).to be_within(1e-6).of(180)
    end

    it "raises for anything but the Moon" do
      sky = Astronoby::Sky.new(test_ephem)

      expect { sky.mars.phases }.to raise_error(
        Astronoby::UnsupportedEventError,
        "Only the Moon has phases"
      )
    end
  end

  describe "#inspect" do
    it "names the body" do
      sky = Astronoby::Sky.new(test_ephem)

      expect(sky.saturn.inspect)
        .to eq("#<Astronoby::Sky::Target Astronoby::Saturn>")
    end

    it "shows a deep-sky object's coordinates" do
      sky = Astronoby::Sky.new(test_ephem)
      vega = Astronoby::DeepSkyObject.new(
        equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
          right_ascension: Astronoby::Angle.from_hms(18, 36, 56.3364),
          declination: Astronoby::Angle.from_dms(38, 47, 1.2802)
        )
      )

      expect(sky[vega].inspect).to eq(
        "#<Astronoby::Sky::Target 18h 36m 56.3364s +38° 47′ 1.2802″>"
      )
    end
  end
end
