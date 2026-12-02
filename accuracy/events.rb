# frozen_string_literal: true

require "date"

module Accuracy
  # A family of events, compared with one Opale phenomena endpoint.
  #
  # `requests` takes a Body and an Observer (nil for a geocentric set) and
  # returns the Opale requests, as pairs of path and query. `parse` takes an
  # Opale response and returns pairs of event name and date. `events` takes
  # the Astronoby::Sky, a Body and an Observer and returns pairs of the same
  # event names and Astronoby::Instant, over the span the requests cover.
  #
  # `tolerance` is the largest difference the comparison accepts, in
  # seconds. `tolerances` overrides it for single event names or bodies.
  EventSet = Data.define(
    :name,
    :description,
    :endpoint,
    :bodies,
    :observers,
    :tolerance,
    :tolerances,
    :requests,
    :parse,
    :events
  ) do
    def topocentric?
      !observers.nil?
    end

    def tolerance_for(event_name, body_name)
      tolerances.fetch(event_name) { tolerances.fetch(body_name, tolerance) }
    end
  end

  # Geocentric events are compared over whole UTC years, from 1973, as the
  # UTC layers are, after UTC moved to whole leap seconds in 1972, to 2099,
  # as Opale refuses the equinoxes of 2100, which reach into 2101.
  EVENTS_START = Time.utc(1973)
  EVENTS_END = Time.utc(2100)
  EVENT_YEARS = (EVENTS_START.year...EVENTS_END.year)

  # Opale searches at most 36525 days per request.
  EVENT_INTERVALS = [EVENTS_START.to_date, Date.new(2073), EVENTS_END.to_date]
    .each_cons(2)
    .map { |first, last| [first.strftime("%FT%T"), (last - first).to_i] }
    .freeze

  # Rise, transit and set are compared where UT1 is measured, as the
  # topocentric layers are. Opale takes close to a second per date and steps
  # at most 100 days, so each sampling is one request of 30 dates.
  RTS_SAMPLINGS = [
    Sampling.new(date: "1973-01-02", step: 100, nbd: 30),
    Sampling.new(date: "1989-06-07", step: 100, nbd: 30),
    Sampling.new(date: "2005-11-10", step: 100, nbd: 30),
    Sampling.new(date: "2025-01-01", step: 19, nbd: 30)
  ].freeze

  # Opale rises and sets the centre of the Sun and of the Moon at a true
  # altitude of -36'36", the horizontal refraction of Radau's tables.
  RTS_HORIZON = Astronoby::Altitude.true(degrees: -36.6 / 60)

  SEASON_NAMES = {
    march_equinox: "VernalEquinox",
    june_solstice: "SummerSolstice",
    september_equinox: "AutumnalEquinox",
    december_solstice: "WinterSolstice"
  }.freeze

  PHASE_NAMES = {
    new_moon: "NewMoon",
    first_quarter: "FirstQuarter",
    full_moon: "FullMoon",
    last_quarter: "LastQuarter"
  }.freeze

  ECLIPSE_CONTACTS = %w[P1 U1 U2 greatest U3 U4 P2].freeze

  RTS_EVENTS = %w[
    rise upperTransit set
    civilDawn civilDusk nauticalDawn nauticalDusk
    astronomicalDawn astronomicalDusk
  ].freeze

  INTERVAL_QUERY = lambda do |date, nbd|
    {calendar: "gregorian", date: date, nbd: nbd, timescale: "UTC"}
  end

  DATA_EVENTS = lambda do |key|
    lambda do |response|
      response.fetch("response").fetch("data").map do |event|
        [event.fetch(key), event.fetch("date")]
      end
    end
  end

  def self.between_events(series)
    series.between(EVENTS_START, EVENTS_END)
  end

  def self.rts_dates
    RTS_SAMPLINGS.flat_map do |sampling|
      first = Date.iso8601(sampling.date)
      Array.new(sampling.nbd) { |index| first + index * sampling.step }
    end
  end

  def self.rts_events(sky, body, observer)
    target = sky.public_send(body.sky_name)
    local = sky.over(observer.to_astronoby)

    rts_dates.flat_map do |date|
      crossings = local.crossings(target.center, RTS_HORIZON).on(date).map do
        [(_1.direction == :rising) ? "rise" : "set", _1.instant]
      end
      transits = local.transits(target).on(date).map do
        ["upperTransit", _1]
      end
      twilights = if body == SUN
        local.twilights.on(date).map do
          moment = _1.dawn? ? "Dawn" : "Dusk"
          ["#{_1.kind}#{moment}", _1.instant]
        end
      end

      [*crossings, *transits, *twilights]
    end
  end

  def self.lunar_eclipse_events(sky)
    between_events(sky.moon.eclipses).flat_map do |eclipse|
      phases = [eclipse.penumbral, eclipse.partial, eclipse.total]
      starts = phases.map { _1&.starting_instant }
      ends = phases.map { _1&.ending_instant }.reverse

      ECLIPSE_CONTACTS
        .zip([*starts, eclipse.instant, *ends])
        .reject { |_name, instant| instant.nil? }
    end
  end

  EVENT_SETS = [
    EventSet.new(
      name: "seasons",
      description: "Equinoxes and solstices",
      endpoint: "equinoxessolstices",
      bodies: [SUN],
      observers: nil,
      tolerance: 0.75,
      tolerances: {},
      requests: lambda do |_body, _observer|
        [[
          "equinoxessolstices/399",
          {
            year: EVENT_YEARS.first,
            nbd: EVENT_YEARS.size,
            calendar: "gregorian",
            timescale: "UTC"
          }
        ]]
      end,
      parse: DATA_EVENTS.call("phenomena"),
      events: lambda do |sky, _body, _observer|
        between_events(sky.seasons).map do
          [SEASON_NAMES.fetch(_1.kind), _1.instant]
        end
      end
    ),
    EventSet.new(
      name: "moon_phases",
      description: "Moon phases",
      endpoint: "moonphases",
      bodies: [MOON],
      observers: nil,
      tolerance: 2.5,
      tolerances: {},
      requests: lambda do |_body, _observer|
        EVENT_YEARS.map do |year|
          [
            "moonphases",
            {year: year, calendar: "gregorian", timescale: "UTC"}
          ]
        end
      end,
      parse: DATA_EVENTS.call("moonPhase"),
      events: lambda do |sky, _body, _observer|
        between_events(sky.moon.phases).map do
          [PHASE_NAMES.fetch(_1.phase), _1.instant]
        end
      end
    ),
    EventSet.new(
      name: "greatest_elongations",
      description: "Greatest elongations",
      endpoint: "elongations",
      bodies: PLANETS.first(2),
      observers: nil,
      tolerance: 0.4,
      tolerances: {},
      requests: lambda do |body, _observer|
        EVENT_INTERVALS.map do |date, nbd|
          [
            "elongations",
            {
              body: body.naif_id,
              reference: SUN.naif_id,
              observer: EARTH.naif_id,
              extrema: "max",
              **INTERVAL_QUERY.call(date, nbd)
            }
          ]
        end
      end,
      parse: DATA_EVENTS.call("phenomena"),
      events: lambda do |sky, body, _observer|
        target = sky.public_send(body.sky_name)
        between_events(target.greatest_elongations).map do |elongation|
          side = elongation.eastern? ? "East" : "West"
          ["#{side}MaximalElongation", elongation.instant]
        end
      end
    ),
    EventSet.new(
      name: "oppositions",
      description: "Oppositions",
      endpoint: "oppositions",
      bodies: PLANETS.drop(2),
      observers: nil,
      tolerance: 0.15,
      tolerances: {},
      requests: lambda do |body, _observer|
        EVENT_INTERVALS.map do |date, nbd|
          ["oppositions/#{body.naif_id}", INTERVAL_QUERY.call(date, nbd)]
        end
      end,
      parse: lambda do |response|
        response.fetch("response").fetch("data").map do
          ["Opposition", _1.fetch("date")]
        end
      end,
      events: lambda do |sky, body, _observer|
        target = sky.public_send(body.sky_name)
        between_events(target.oppositions).map do
          ["Opposition", _1.instant]
        end
      end
    ),
    EventSet.new(
      name: "lunar_apsides",
      description: "Perigees and apogees of the Moon",
      endpoint: "distances",
      bodies: [MOON],
      observers: nil,
      tolerance: 0.1,
      tolerances: {},
      requests: lambda do |_body, _observer|
        EVENT_INTERVALS.map do |date, nbd|
          [
            "distances",
            {
              bodies: [EARTH.naif_id, MOON.naif_id].join(","),
              "distance-unit": "Km",
              **INTERVAL_QUERY.call(date, nbd)
            }
          ]
        end
      end,
      parse: DATA_EVENTS.call("phenomena"),
      events: lambda do |sky, _body, _observer|
        perigees = between_events(sky.moon.perigees).map do
          ["MinimalDistance", _1.instant]
        end
        apogees = between_events(sky.moon.apogees).map do
          ["MaximalDistance", _1.instant]
        end
        perigees + apogees
      end
    ),
    EventSet.new(
      name: "planetary_apsides",
      description: "Perihelia and aphelia of the planets",
      endpoint: "distances",
      bodies: [EARTH, *PLANETS],
      observers: nil,
      tolerance: 0.1,
      tolerances: {
        "Earth" => 0.8,
        "Venus" => 0.8,
        "Mars" => 0.9,
        "Jupiter" => 4,
        "Saturn" => 9,
        "Uranus" => 23,
        "Neptune" => 28
      },
      requests: lambda do |body, _observer|
        EVENT_INTERVALS.map do |date, nbd|
          [
            "distances",
            {
              bodies: [SUN.naif_id, body.naif_id].join(","),
              "distance-unit": "Km",
              **INTERVAL_QUERY.call(date, nbd)
            }
          ]
        end
      end,
      parse: DATA_EVENTS.call("phenomena"),
      events: lambda do |sky, body, _observer|
        target = sky.public_send(body.sky_name)
        perihelia = between_events(target.perihelia).map do
          ["MinimalDistance", _1.instant]
        end
        aphelia = between_events(target.aphelia).map do
          ["MaximalDistance", _1.instant]
        end
        perihelia + aphelia
      end
    ),
    EventSet.new(
      name: "lunar_eclipses",
      description: "Contacts of lunar eclipses",
      endpoint: "eclipses",
      bodies: [MOON],
      observers: nil,
      tolerance: 1,
      tolerances: {
        "P1" => 2,
        "U1" => 1.25,
        "U2" => 1.25,
        "U3" => 1.5,
        "U4" => 1.5,
        "P2" => 2
      },
      requests: lambda do |_body, _observer|
        EVENT_YEARS.each_slice(10).map do |years|
          [
            "eclipses/#{MOON.naif_id}/gregorian,#{years.first}",
            {nbd: years.size}
          ]
        end
      end,
      parse: lambda do |response|
        response.fetch("response").fetch("lunareclipse").flat_map do |eclipse|
          eclipse.fetch("events").slice(*ECLIPSE_CONTACTS).map do |name, event|
            [name, event.fetch("date")]
          end
        end
      end,
      events: ->(sky, _body, _observer) { lunar_eclipse_events(sky) }
    ),
    EventSet.new(
      name: "rise_transit_set",
      description: "Rise, transit, set and twilights",
      endpoint: "rts",
      bodies: [SUN, MOON],
      observers: OBSERVERS,
      tolerance: 0.7,
      tolerances: {},
      requests: lambda do |body, observer|
        RTS_SAMPLINGS.map do |sampling|
          [
            "rts/#{body.naif_id}/gregorian,#{sampling.date}/" \
              "#{observer.to_opale}",
            {
              step: sampling.step,
              nbd: sampling.nbd,
              twilight: true,
              timescale: "UTC"
            }
          ]
        end
      end,
      parse: lambda do |response|
        days = response.fetch("response").fetch("data").first.values.first
        days.flat_map do |day|
          RTS_EVENTS.flat_map do |name|
            Array(day[name]).map { [name, _1.fetch("date")] }
          end
        end
      end,
      events: ->(sky, body, observer) { rts_events(sky, body, observer) }
    )
  ].freeze
end
