# frozen_string_literal: true

RSpec.describe "Deprecated entry points", :deprecations do
  include TestEphemHelper

  def instant
    Astronoby::Instant.from_time(Time.utc(2025, 10, 1))
  end

  def paris
    Astronoby::Observer.new(
      latitude: Astronoby::Angle.from_degrees(48.836614),
      longitude: Astronoby::Angle.from_degrees(2.336675)
    )
  end

  def vega
    Astronoby::DeepSkyObject.new(
      equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
        right_ascension: Astronoby::Angle.from_hms(18, 36, 56.33635),
        declination: Astronoby::Angle.from_dms(38, 47, 1.2802)
      )
    )
  end

  def deprecation(subject, replacement, instead: "Astronoby::Sky")
    /\A#{Regexp.escape(__FILE__)}:\d+: warning: #{Regexp.escape(subject)} is deprecated and will be removed in Astronoby 0\.14\.0, use #{Regexp.escape(instead)} instead: #{Regexp.escape(replacement)}\n\z/
  end

  it "warns on a body built at an instant" do
    ephem = test_ephem

    expect { Astronoby::Mars.at(instant, ephem: ephem) }.to output(
      deprecation("Astronoby::Mars.at(instant, ephem:)", "sky.mars.at(instant)")
    ).to_stderr
  end

  it "warns on a topocentric frame built from the apparent frame" do
    moon = Astronoby::Sky.new(test_ephem).moon.at(instant)

    expect {
      Astronoby::Topocentric.build_from_apparent(
        apparent: moon.apparent,
        observer: paris,
        instant: instant,
        target_body: Astronoby::Moon
      )
    }.to output(
      deprecation(
        "Astronoby::Topocentric.build_from_apparent",
        "body.observed_by(observer)",
        instead: "Astronoby::Topocentric.build_from_astrometric"
      )
    ).to_stderr
  end

  it "warns on a body built with new" do
    ephem = test_ephem

    expect { Astronoby::Moon.new(ephem: ephem, instant: instant) }.to output(
      deprecation(
        "Astronoby::Moon.new(ephem:, instant:)",
        "sky.moon.at(instant)"
      )
    ).to_stderr
  end

  it "warns on a deep-sky object observed with an ephemeris only" do
    ephem = test_ephem

    expect { vega.at(instant) }.not_to output.to_stderr
    expect { vega.at(instant, ephem: ephem) }.to output(
      deprecation(
        "Astronoby::DeepSkyObject#at(instant, ephem:)",
        "sky[deep_sky_object].at(instant)"
      )
    ).to_stderr
  end

  it "warns once on rise, transit and set events" do
    ephem = test_ephem

    expect {
      Astronoby::Mars.rise_transit_set_events(
        observer: paris,
        ephem: ephem,
        date: Date.new(2025, 10, 1)
      )
    }.to output(
      deprecation(
        "Astronoby::Mars.rise_transit_set_events",
        "sky.over(observer).rise_transit_set(sky.mars)"
      )
    ).to_stderr
  end

  it "warns on conjunctions, oppositions and greatest elongations" do
    ephem = test_ephem
    start_time = Time.utc(2025, 1, 1)
    end_time = Time.utc(2025, 2, 1)

    expect {
      Astronoby::Mars.conjunction_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation("Astronoby::Mars.conjunction_events", "sky.mars.conjunctions")
    ).to_stderr
    expect {
      Astronoby::Mars.opposition_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation("Astronoby::Mars.opposition_events", "sky.mars.oppositions")
    ).to_stderr
    expect {
      Astronoby::Venus.greatest_elongation_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation(
        "Astronoby::Venus.greatest_elongation_events",
        "sky.venus.greatest_elongations"
      )
    ).to_stderr
  end

  it "does not warn before raising for an unsupported event" do
    ephem = test_ephem

    expect {
      expect {
        Astronoby::Moon.conjunction_events(
          ephem: ephem,
          start_time: Time.utc(2025, 1, 1),
          end_time: Time.utc(2025, 2, 1)
        )
      }.to raise_error(Astronoby::UnsupportedEventError)
    }.not_to output.to_stderr
  end

  it "warns on the Moon's apsides and eclipses" do
    ephem = test_ephem
    start_time = Time.utc(2025, 1, 1)
    end_time = Time.utc(2025, 2, 1)

    expect {
      Astronoby::Moon.apoapsis_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation("Astronoby::Moon.apoapsis_events", "sky.moon.apogees")
    ).to_stderr
    expect {
      Astronoby::Moon.periapsis_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation("Astronoby::Moon.periapsis_events", "sky.moon.perigees")
    ).to_stderr
    expect {
      Astronoby::Moon.eclipse_events(
        ephem: ephem,
        start_time: start_time,
        end_time: end_time
      )
    }.to output(
      deprecation("Astronoby::Moon.eclipse_events", "sky.moon.eclipses")
    ).to_stderr
  end

  it "warns once on twilight events" do
    ephem = test_ephem

    expect {
      Astronoby::Sun.twilight_events(
        observer: paris,
        ephem: ephem,
        date: Date.new(2025, 10, 1)
      )
    }.to output(
      deprecation(
        "Astronoby::Sun.twilight_events",
        "sky.over(observer).twilights"
      )
    ).to_stderr
  end

  it "warns once on equinoxes and solstices" do
    ephem = test_ephem

    expect { Astronoby::Sun.june_solstice(2025, ephem: ephem) }.to output(
      deprecation(
        "Astronoby::Sun.june_solstice",
        "sky.seasons.in(year).june_solstice"
      )
    ).to_stderr
    expect { Astronoby::EquinoxSolstice.march_equinox(2025, ephem) }.to output(
      deprecation(
        "Astronoby::EquinoxSolstice.march_equinox",
        "sky.seasons.in(year).march_equinox"
      )
    ).to_stderr
  end

  it "warns on the rise, transit and set calculator's methods" do
    calculator = Astronoby::RiseTransitSetCalculator.new(
      body: Astronoby::Sun,
      observer: paris,
      ephem: test_ephem
    )

    expect { calculator.event_on(Date.new(2025, 10, 1)) }.to output(
      deprecation(
        "Astronoby::RiseTransitSetCalculator#event_on",
        "sky.over(observer).rise_transit_set(target)"
      )
    ).to_stderr
    expect { calculator.events_on(Date.new(2025, 10, 1)) }.to output(
      deprecation(
        "Astronoby::RiseTransitSetCalculator#events_on",
        "sky.over(observer).rise_transit_set(target)"
      )
    ).to_stderr
    expect {
      calculator.events_between(Time.utc(2025, 10, 1), Time.utc(2025, 10, 2))
    }.to output(
      deprecation(
        "Astronoby::RiseTransitSetCalculator#events_between",
        "sky.over(observer).rise_transit_set(target)"
      )
    ).to_stderr
  end

  it "warns on the twilight calculator" do
    ephem = test_ephem

    expect {
      Astronoby::TwilightCalculator.new(observer: paris, ephem: ephem)
    }.to output(
      deprecation(
        "Astronoby::TwilightCalculator",
        "sky.over(observer).twilights"
      )
    ).to_stderr
  end

  it "warns on the altitude crossing calculator's methods" do
    calculator = Astronoby::AltitudeCrossingCalculator.new(
      body: Astronoby::Sun,
      observer: paris,
      ephem: test_ephem
    )
    start_time = Time.utc(2025, 10, 1)
    end_time = Time.utc(2025, 10, 2)
    altitude = Astronoby::Angle.from_degrees(-6)

    expect {
      calculator.crossings_between(start_time, end_time, altitude: altitude)
    }.to output(
      deprecation(
        "Astronoby::AltitudeCrossingCalculator#crossings_between",
        "sky.over(observer).crossings"
      )
    ).to_stderr
    expect {
      calculator.multiple_crossings_between(
        start_time,
        end_time,
        altitudes: [altitude]
      )
    }.to output(
      deprecation(
        "Astronoby::AltitudeCrossingCalculator#multiple_crossings_between",
        "sky.over(observer).crossings"
      )
    ).to_stderr
    expect {
      calculator.crossing_on(
        Date.new(2025, 10, 1),
        altitude: altitude,
        direction: :setting
      )
    }.to output(
      deprecation(
        "Astronoby::AltitudeCrossingCalculator#crossing_on",
        "sky.over(observer).crossings"
      )
    ).to_stderr
    expect { calculator.extremes_between(start_time, end_time) }.to output(
      deprecation(
        "Astronoby::AltitudeCrossingCalculator#extremes_between",
        "sky.over(observer).culminations"
      )
    ).to_stderr
  end

  it "warns on the geocentric calculators' methods" do
    ephem = test_ephem
    start_time = Time.utc(2025, 1, 1)
    end_time = Time.utc(2025, 2, 1)
    conjunctions = Astronoby::ConjunctionOppositionCalculator
      .new(body: Astronoby::Mars, ephem: ephem)
    apsides = Astronoby::ExtremumCalculator.new(
      body: Astronoby::Moon,
      primary_body: Astronoby::Earth,
      ephem: ephem
    )

    expect {
      conjunctions.conjunction_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ConjunctionOppositionCalculator#conjunction_events_between",
        "sky.mars.conjunctions"
      )
    ).to_stderr
    expect {
      conjunctions.opposition_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ConjunctionOppositionCalculator#opposition_events_between",
        "sky.mars.oppositions"
      )
    ).to_stderr
    expect {
      Astronoby::GreatestElongationCalculator
        .new(body: Astronoby::Venus, ephem: ephem)
        .greatest_elongation_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::GreatestElongationCalculator" \
          "#greatest_elongation_events_between",
        "sky.venus.greatest_elongations"
      )
    ).to_stderr
    expect {
      Astronoby::LunarEclipseCalculator
        .new(ephem: ephem)
        .events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::LunarEclipseCalculator#events_between",
        "sky.moon.eclipses"
      )
    ).to_stderr
    expect {
      apsides.apoapsis_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ExtremumCalculator#apoapsis_events_between",
        "sky.moon.apogees"
      )
    ).to_stderr
    expect {
      apsides.periapsis_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ExtremumCalculator#periapsis_events_between",
        "sky.moon.perigees"
      )
    ).to_stderr
  end

  it "warns on a planet's apsides with the planet's series" do
    ephem = test_ephem
    start_time = Time.utc(2025, 1, 1)
    end_time = Time.utc(2025, 2, 1)
    apsides = Astronoby::ExtremumCalculator.new(
      body: Astronoby::Earth,
      primary_body: Astronoby::Sun,
      ephem: ephem
    )

    expect {
      apsides.periapsis_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ExtremumCalculator#periapsis_events_between",
        "sky.earth.perihelia"
      )
    ).to_stderr
    expect {
      apsides.apoapsis_events_between(start_time, end_time)
    }.to output(
      deprecation(
        "Astronoby::ExtremumCalculator#apoapsis_events_between",
        "sky.earth.aphelia"
      )
    ).to_stderr
  end

  it "warns on a planet's extrema with the series of their type" do
    ephem = test_ephem
    apsides = Astronoby::ExtremumCalculator.new(
      body: Astronoby::Mars,
      primary_body: Astronoby::Sun,
      ephem: ephem
    )
    start_jd = Astronoby::Instant.from_time(Time.utc(2025, 1, 1)).tt
    end_jd = Astronoby::Instant.from_time(Time.utc(2025, 2, 1)).tt

    expect {
      apsides.find_extrema(start_jd, end_jd, type: :minimum)
    }.to output(
      deprecation(
        "Astronoby::ExtremumCalculator#find_extrema",
        "sky.mars.perihelia"
      )
    ).to_stderr
  end

  it "warns without a replacement for other pairs of bodies" do
    ephem = test_ephem
    apsides = Astronoby::ExtremumCalculator.new(
      body: Astronoby::Mars,
      primary_body: Astronoby::Earth,
      ephem: ephem
    )

    expect {
      apsides.periapsis_events_between(Time.utc(2025, 1, 1), Time.utc(2025, 1, 2))
    }.to output(
      /ExtremumCalculator#periapsis_events_between is deprecated and will be removed in Astronoby \d+\.\d+\.\d+, with no replacement\n\z/
    ).to_stderr
  end

  it "warns on an equinox or solstice time" do
    ephem = test_ephem

    expect {
      Astronoby::EquinoxSolstice
        .new(2025, Astronoby::EquinoxSolstice::JUNE_SOLSTICE, ephem)
        .time
    }.to output(
      deprecation("Astronoby::EquinoxSolstice#time", "sky.seasons.in(year)")
    ).to_stderr
  end

  it "warns once on a time for a zenith angle" do
    calculator = Astronoby::TwilightCalculator.new(
      observer: paris,
      ephem: test_ephem
    )

    expect {
      calculator.time_for_zenith_angle(
        date: Date.new(2025, 10, 1),
        period_of_the_day: :morning,
        zenith_angle: Astronoby::Angle.from_degrees(96)
      )
    }.not_to output.to_stderr
  end

  it "names the parent body of a body subclass" do
    ephem = test_ephem
    red_planet = Class.new(Astronoby::Mars)

    expect { red_planet.at(instant, ephem: ephem) }
      .to output(/use Astronoby::Sky instead: sky\.mars\.at\(instant\)/)
      .to_stderr
  end

  it "does not warn through the sky" do
    sky = Astronoby::Sky.new(test_ephem)
    local_sky = sky.over(paris)
    date = Date.new(2025, 10, 1)
    start_time = Time.utc(2025, 1, 1)
    end_time = Time.utc(2025, 3, 1)

    expect {
      sky.mars.at(instant).apparent
      sky[vega].at(instant).apparent
      local_sky.passes(sky.moon).on(date)
      local_sky.risings(sky[vega]).on(date)
      local_sky.crossings(sky.sun, Astronoby::Altitude.true(degrees: -6)).on(date)
      local_sky.culminations(sky.sun).on(date)
      local_sky.twilights.on(date)
      sky.mars.conjunctions.between(start_time, end_time)
      sky.venus.greatest_elongations.between(start_time, end_time)
      sky.moon.eclipses.between(start_time, end_time)
      sky.moon.phases.between(start_time, end_time)
      sky.moon.apogees.between(start_time, end_time)
      sky.seasons.in(2025)
    }.not_to output.to_stderr
  end
end
