# frozen_string_literal: true

module Accuracy
  # Opale returns `nbd` dates from `date`, `step` apart. Steps are chosen not
  # to be commensurate with the day, the month or the year.
  Sampling = Data.define(:date, :step, :nbd)

  # A body, by the NAIF id Opale knows it under and the name of the
  # Astronoby::Sky target that reads the same ephemeris segment.
  Body = Data.define(:name, :naif_id) do
    def sky_name
      name.downcase.to_sym
    end
  end

  # A geodetic position on the WGS-84 ellipsoid.
  Observer = Data.define(:latitude, :longitude, :elevation) do
    def to_opale
      [latitude, longitude, elevation].join(",")
    end

    def to_astronoby
      Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(latitude),
        longitude: Astronoby::Angle.from_degrees(longitude),
        elevation: Astronoby::Distance.from_meters(elevation)
      )
    end
  end

  # One step of the reduction, compared with one Opale configuration.
  #
  # `position` takes the Astronoby body and the Astronoby observer (nil for a
  # geocentric layer), and returns the position vector in the frame Opale is
  # asked for.
  #
  # `tolerance` is the largest difference the comparison accepts, as an
  # angle in milliarcseconds and a range in metres. `tolerances` overrides it
  # for single bodies, whose known differences are an order of magnitude
  # apart. `excluded` lists, by body, the dates of samples left out of the
  # statistics, where a documented difference would otherwise hide the rest.
  #
  # `nutation_model` is the Astronoby nutation model the layer is computed
  # with, and `fixture` the name of the fixture it reads, its own by default.
  Layer = Data.define(
    :name,
    :description,
    :places,
    :frame,
    :timescale,
    :opale_observer,
    :bodies,
    :observers,
    :samplings,
    :tolerance,
    :tolerances,
    :excluded,
    :position,
    :nutation_model,
    :fixture
  ) do
    def initialize(nutation_model: :iau2000b, fixture: nil, **fields)
      super(
        nutation_model: nutation_model,
        fixture: fixture || fields.fetch(:name),
        **fields
      )
    end

    def topocentric?
      !observers.nil?
    end

    def tolerance_for(body_name)
      tolerances.fetch(body_name, tolerance)
    end

    def excluded?(body_name, date)
      excluded.fetch(body_name, []).include?(date)
    end

    def samples_per_body
      (observers || [nil]).size * samplings.sum(&:nbd)
    end
  end

  SUN = Body.new(name: "Sun", naif_id: 10)
  MOON = Body.new(name: "Moon", naif_id: 301)
  EARTH = Body.new(name: "Earth", naif_id: 399)
  PLANETS = [
    Body.new(name: "Mercury", naif_id: 1),
    Body.new(name: "Venus", naif_id: 2),
    Body.new(name: "Mars", naif_id: 4),
    Body.new(name: "Jupiter", naif_id: 5),
    Body.new(name: "Saturn", naif_id: 6),
    Body.new(name: "Uranus", naif_id: 7),
    Body.new(name: "Neptune", naif_id: 8)
  ].freeze
  OBSERVED_BODIES = [SUN, MOON, *PLANETS].freeze

  # Equator, mid-latitude north, mid-latitude south and high latitude north.
  OBSERVERS = [
    Observer.new(latitude: 0.0, longitude: 0.0, elevation: 0.0),
    Observer.new(latitude: 48.8566, longitude: 2.3522, elevation: 35.0),
    Observer.new(latitude: -33.8688, longitude: 151.2093, elevation: 58.0),
    Observer.new(latitude: 78.2232, longitude: 15.6267, elevation: 10.0)
  ].freeze

  # The span of the ephemeris file (1900 to 2100), and a denser sample
  # around today.
  TT_SAMPLINGS = [
    Sampling.new(date: "1900-01-02T00:00:00", step: "183.53D", nbd: 400),
    Sampling.new(date: "2024-01-01T00:00:00", step: "3.67D", nbd: 400)
  ].freeze

  # UTC is only compared where the IERS series Astronoby reads have measured
  # UT1, from 1973-01-02 to the end of the bundled C04 series (2026-10-31 in
  # iers 0.4.0), so that the comparison is not one of two predictions.
  UTC_SAMPLINGS = [
    Sampling.new(date: "1973-01-02T00:00:00", step: "128.33D", nbd: 150),
    Sampling.new(date: "2025-01-01T00:00:00", step: "3.07D", nbd: 195)
  ].freeze

  # Astronoby has no frame for a deflected and aberrated position still on the
  # ICRS axes, so the apparent position is rotated back by the transpose of
  # nutation * precession.
  APPARENT_GCRS = lambda do |body, _observer|
    instant = body.instant
    rotation = Astronoby::Nutation.matrix_for(instant) *
      Astronoby::Precession.matrix_for(instant)
    Astronoby::Distance.vector_from_meters(
      rotation.transpose * body.apparent.position.map(&:m)
    )
  end

  # Opale's local frame has its X axis to the east, Y to the north and Z to
  # the zenith.
  HORIZONTAL_ENU = lambda do |body, observer|
    topocentric = body.observed_by(observer)
    horizontal = topocentric.horizontal
    meters = topocentric.distance.m
    altitude = horizontal.altitude
    azimuth = horizontal.azimuth

    Astronoby::Distance.vector_from_meters([
      meters * altitude.cos * azimuth.sin,
      meters * altitude.cos * azimuth.cos,
      meters * altitude.sin
    ])
  end

  # Two UTC samples have a planet 0.14° to 0.17° from the centre of the Sun,
  # behind its disk, where Opale and Astronoby deflect light differently. They
  # are reported on their own and left out of the statistics.
  BEHIND_THE_SUN = {
    "Mercury" => ["2002-11-14T01:12:00.000000"],
    "Uranus" => ["2026-05-22T13:12:00.000000"]
  }.freeze

  LAYERS = [
    Layer.new(
      name: "geometric",
      description: "Ephemeris and chaining of segments",
      places: "geometric",
      frame: "BCRF",
      timescale: "TT",
      opale_observer: 0,
      bodies: [SUN, MOON, EARTH, *PLANETS],
      observers: nil,
      samplings: TT_SAMPLINGS,
      tolerance: {angle_mas: 0.01, range_m: 0.01},
      tolerances: {},
      excluded: {},
      position: ->(body, _observer) { body.geometric.position }
    ),
    Layer.new(
      name: "astrometric",
      description: "Light time",
      places: "astrometric",
      frame: "GCRF",
      timescale: "TT",
      opale_observer: 399,
      bodies: OBSERVED_BODIES,
      observers: nil,
      samplings: TT_SAMPLINGS,
      tolerance: {angle_mas: 0.02, range_m: 0.03},
      tolerances: {},
      excluded: {},
      position: ->(body, _observer) { body.astrometric.position }
    ),
    Layer.new(
      name: "apparent_gcrs",
      description: "Deflection and aberration",
      places: "apparent",
      frame: "GCRF",
      timescale: "TT",
      opale_observer: 399,
      bodies: OBSERVED_BODIES,
      observers: nil,
      samplings: TT_SAMPLINGS,
      tolerance: {angle_mas: 0.02, range_m: 0.03},
      tolerances: {},
      excluded: {},
      position: APPARENT_GCRS
    ),
    Layer.new(
      name: "apparent",
      description: "Precession and nutation",
      places: "apparent",
      frame: "TrueOfDate",
      timescale: "TT",
      opale_observer: 399,
      bodies: OBSERVED_BODIES,
      observers: nil,
      samplings: TT_SAMPLINGS,
      tolerance: {angle_mas: 8, range_m: 0.03},
      tolerances: {},
      excluded: {},
      position: ->(body, _observer) { body.apparent.position }
    ),
    Layer.new(
      name: "topocentric",
      description: "Parallax and UTC",
      places: "apparent",
      frame: "TrueOfDate",
      timescale: "UTC",
      opale_observer: nil,
      bodies: OBSERVED_BODIES,
      observers: OBSERVERS,
      samplings: UTC_SAMPLINGS,
      tolerance: {angle_mas: 3, range_m: 20},
      tolerances: {
        "Moon" => {angle_mas: 10, range_m: 20}
      },
      excluded: BEHIND_THE_SUN,
      position: ->(body, observer) {
        body.observed_by(observer).position
      }
    ),
    Layer.new(
      name: "horizontal",
      description: "Earth rotation",
      places: "apparent",
      frame: "LocalCelestiodeticENU",
      timescale: "UTC",
      opale_observer: nil,
      bodies: OBSERVED_BODIES,
      observers: OBSERVERS,
      samplings: UTC_SAMPLINGS,
      tolerance: {angle_mas: 1, range_m: 20},
      tolerances: {
        "Moon" => {angle_mas: 10, range_m: 20}
      },
      excluded: BEHIND_THE_SUN,
      position: HORIZONTAL_ENU
    )
  ].freeze

  # The apparent, topocentric and horizontal layers again, with the IAU
  # 2006/2000A nutation, against the same fixtures.
  IAU2006A_LAYERS = [
    Layer.new(
      **LAYERS.find { _1.name == "apparent" }.to_h,
      name: "apparent_iau2006a",
      description: "Precession and IAU 2006/2000A nutation",
      nutation_model: :iau2006a,
      fixture: "apparent",
      tolerance: {angle_mas: 6.6, range_m: 0.03}
    ),
    Layer.new(
      **LAYERS.find { _1.name == "topocentric" }.to_h,
      name: "topocentric_iau2006a",
      description: "Parallax and UTC, IAU 2006/2000A nutation",
      nutation_model: :iau2006a,
      fixture: "topocentric",
      tolerance: {angle_mas: 0.7, range_m: 20},
      tolerances: {
        "Moon" => {angle_mas: 10, range_m: 20}
      }
    ),
    Layer.new(
      **LAYERS.find { _1.name == "horizontal" }.to_h,
      name: "horizontal_iau2006a",
      description: "Earth rotation, IAU 2006/2000A nutation",
      nutation_model: :iau2006a,
      fixture: "horizontal",
      tolerance: {angle_mas: 0.3, range_m: 20},
      tolerances: {
        "Moon" => {angle_mas: 10, range_m: 20}
      }
    )
  ].freeze
end
