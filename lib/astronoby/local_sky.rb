# frozen_string_literal: true

module Astronoby
  # The sky as seen by one observer: everything that depends on where they
  # stand. Each method returns an {Astronoby::Events::Series}, read with
  # +on+, +between+ or +from+.
  #
  # @example
  #   local_sky = sky.over(observer)
  #   local_sky.passes(sky.saturn).on(date)
  #   local_sky.rise_transit_set(sky.moon).on(date)
  #   local_sky.risings(sky.moon).from(instant).first(3)
  class LocalSky
    WINDOW_IN_DAYS = 1
    HORIZON_IN_DAYS = 366

    TWILIGHT_ALTITUDES = {
      civil: Angle.from_degrees(-6),
      nautical: Angle.from_degrees(-12),
      astronomical: Angle.from_degrees(-18)
    }.freeze

    UNREACHABLE_MARGIN = Angle.from_degrees(1)
    HORIZON_EVENT_PADDING_IN_DAYS = 0.55

    # @return [Astronoby::Observer]
    attr_reader :observer

    # @api private
    def initialize(sky:, observer:)
      @sky = sky
      @observer = observer
    end

    # @param target [Astronoby::Sky::Target, Astronoby::Sky::TargetPoint,
    #   Astronoby::DeepSkyObject, Class] what crosses the altitude, its centre
    #   unless a limb is given
    # @param altitude [Astronoby::Altitude] the altitude to cross
    # @return [Astronoby::Events::Series] of Astronoby::AltitudeCrossing
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if altitude is not an Astronoby::Altitude, or the
    #   target cannot be observed
    def crossings(target, altitude)
      unless altitude.is_a?(Altitude)
        raise ArgumentError,
          "Expected an Astronoby::Altitude, such as " \
          "Astronoby::Altitude.true(degrees: -6), got #{altitude.inspect}"
      end

      body, reference = body_and_reference(target)
      calculator = AltitudeCrossingCalculator.new(
        body: body,
        observer: @observer,
        ephem: @sky.ephem,
        refraction: altitude.apparent?,
        reference: reference
      )
      series(time_of: :instant.to_proc) do |start_instant, end_instant|
        next [] if unreachable?(body, altitude.angle, start_instant)

        calculator
          .search_between(start_instant, end_instant)
          .crossings([altitude.angle])
          .first
      end
    end

    # Upper and lower culminations of the target: its highest and lowest
    # points as it crosses the meridian, with its altitude at each.
    #
    # @param target [Astronoby::Sky::Target, Astronoby::Sky::TargetPoint,
    #   Astronoby::DeepSkyObject, Class] whose altitude is given, its centre
    #   unless a limb is given
    # @param refraction [Boolean] whether the altitude includes atmospheric
    #   refraction, which is held at its value at -1° below that altitude, so
    #   a refracted altitude far below the horizon has no physical meaning
    # @return [Astronoby::Events::Series] of Astronoby::AltitudeExtreme
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target cannot be observed
    def culminations(target, refraction: false)
      body, reference = body_and_reference(target)
      calculator = AltitudeCrossingCalculator.new(
        body: body,
        observer: @observer,
        ephem: @sky.ephem,
        refraction: refraction,
        reference: reference
      )
      series(time_of: :instant.to_proc) do |start_instant, end_instant|
        calculator.search_between(start_instant, end_instant).extremes
      end
    end

    # Each passage of the target across the meridian, dated by its transit,
    # with the rising before it and the setting after it. Rising and setting
    # follow each body's standard horizon: the Sun's and the Moon's upper
    # limb, refraction included. For the events of a calendar day, each dated
    # by its own instant, see {#rise_transit_set}.
    #
    # @param target [Astronoby::Sky::Target, Astronoby::DeepSkyObject,
    #   Class]
    # @return [Astronoby::Events::Series] of Astronoby::Pass
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target is a limb or cannot be observed
    def passes(target)
      calculator, altitude = horizon_search(horizon_body(target))

      series(time_of: :transit.to_proc) do |start_instant, end_instant|
        calculator
          .search_between(start_instant, end_instant)
          .horizon_events(
            altitude.angle,
            start_instant.tt.to_f,
            end_instant.tt.to_f,
            [:rising, :setting]
          )
          .map do |rising, transit, setting|
            Pass.new(rising: rising, transit: transit, setting: setting)
          end
      end
    end

    # Risings, transits and settings of the target found in one search, each
    # dated by its own instant, so that +on(date)+ gives the day's crossings
    # whichever passage they belong to. Rising and setting follow each body's
    # standard horizon, as in {#passes}.
    #
    # @param target [Astronoby::Sky::Target, Astronoby::DeepSkyObject,
    #   Class]
    # @return [Astronoby::Events::Series] of Astronoby::RiseTransitSetCrossing
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target is a limb or cannot be observed
    def rise_transit_set(target)
      body = horizon_body(target)
      calculator, altitude = horizon_search(body)

      series(time_of: :instant.to_proc) do |start_instant, end_instant|
        search = calculator.search_between(start_instant, end_instant)
        if unreachable?(body, altitude.angle, start_instant)
          next search.transits.map do |instant|
            RiseTransitSetCrossing.new(instant: instant, kind: :transit)
          end
        end

        first_tt = start_instant.tt.to_f
        last_tt = end_instant.tt.to_f
        search
          .horizon_events(
            altitude.angle,
            first_tt - HORIZON_EVENT_PADDING_IN_DAYS,
            last_tt + HORIZON_EVENT_PADDING_IN_DAYS,
            [:rising, :setting],
            edges: true,
            rising_from_tt: first_tt,
            setting_until_tt: last_tt
          )
          .flat_map do |instants|
            instants.zip([:rising, :transit, :setting]).filter_map do |instant, kind|
              instant && RiseTransitSetCrossing.new(instant: instant, kind: kind)
            end
          end
      end
    end

    # @param target [Astronoby::Sky::Target, Astronoby::DeepSkyObject,
    #   Class]
    # @return [Astronoby::Events::Series] of Astronoby::Instant
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target is a limb or cannot be observed
    def risings(target)
      horizon_events(target, :rising)
    end

    # @param target [Astronoby::Sky::Target, Astronoby::DeepSkyObject,
    #   Class]
    # @return [Astronoby::Events::Series] of Astronoby::Instant
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target is a limb or cannot be observed
    def transits(target)
      horizon_events(target, :transit)
    end

    # @param target [Astronoby::Sky::Target, Astronoby::DeepSkyObject,
    #   Class]
    # @return [Astronoby::Events::Series] of Astronoby::Instant
    # @raise [Astronoby::UnsupportedEventError] for Earth, on which the
    #   observer stands
    # @raise [ArgumentError] if the target is a limb or cannot be observed
    def settings(target)
      horizon_events(target, :setting)
    end

    # Civil, nautical and astronomical dawns and dusks: the Sun's centre
    # crossing 6°, 12° and 18° below the horizon, without refraction.
    #
    # @return [Astronoby::Events::Series] of Astronoby::TwilightCrossing
    def twilights
      calculator = AltitudeCrossingCalculator.new(
        body: Sun,
        observer: @observer,
        ephem: @sky.ephem
      )
      series(time_of: :instant.to_proc) do |start_instant, end_instant|
        found = calculator
          .search_between(start_instant, end_instant)
          .crossings(TWILIGHT_ALTITUDES.values)
        TWILIGHT_ALTITUDES.keys.zip(found).flat_map do |kind, crossings|
          crossings.map do |crossing|
            TwilightCrossing.new(
              instant: crossing.instant,
              direction: crossing.direction,
              kind: kind,
              grazing: crossing.grazing?
            )
          end
        end
      end
    end

    def inspect
      "#<#{self.class} #{@observer.latitude.str(:dms)} " \
        "#{@observer.longitude.str(:dms)}>"
    end

    private

    def body_and_reference(target)
      target = @sky[target] if target.is_a?(Class)

      body, reference = case target
      when Sky::TargetPoint then [target.target.body, target.reference]
      when Sky::Target then [target.body, :center]
      when DeepSkyObject then [target, :center]
      else
        raise ArgumentError,
          "Expected a target of the sky, a Solar System body class or a " \
          "deep-sky object, got #{target.inspect}"
      end

      if body == Earth
        raise UnsupportedEventError,
          "The observer stands on Earth and cannot observe it"
      end

      [body, reference]
    end

    def horizon_body(target)
      body, reference = body_and_reference(target)
      unless reference == :center
        raise ArgumentError,
          "Risings, transits and settings follow each body's standard " \
          "horizon; use crossings for a limb"
      end

      body
    end

    def horizon_events(target, event_type)
      body = horizon_body(target)
      calculator, altitude = horizon_search(body)

      series(time_of: :itself.to_proc) do |start_instant, end_instant|
        search = calculator.search_between(start_instant, end_instant)
        next search.transits if event_type == :transit
        next [] if unreachable?(body, altitude.angle, start_instant)

        first_tt = start_instant.tt.to_f
        last_tt = end_instant.tt.to_f
        if event_type == :rising
          last_tt += HORIZON_EVENT_PADDING_IN_DAYS
        else
          first_tt -= HORIZON_EVENT_PADDING_IN_DAYS
        end

        search
          .horizon_events(altitude.angle, first_tt, last_tt, [event_type], edges: true)
          .filter_map { |rising, _, setting| (event_type == :rising) ? rising : setting }
      end
    end

    def horizon_search(body)
      reference, altitude = if body == Sun
        [:center, Altitude.true(degrees: Horizon::SUN_ANGLE.degrees)]
      elsif body == Moon
        [:upper_limb, Altitude.true(degrees: Horizon::REFRACTION_ANGLE.degrees)]
      else
        [:center, Altitude.true(degrees: Horizon::REFRACTION_ANGLE.degrees)]
      end

      calculator = AltitudeCrossingCalculator.new(
        body: body,
        observer: @observer,
        ephem: @sky.ephem,
        reference: reference
      )
      [calculator, altitude]
    end

    def unreachable?(body, altitude, instant)
      return false unless body.is_a?(DeepSkyObject)

      declination = body.at(instant).apparent.equatorial.declination.radians
      latitude = @observer.latitude.radians
      highest = Math::PI / 2 - (latitude - declination).abs
      lowest = (latitude + declination).abs - Math::PI / 2
      margin = UNREACHABLE_MARGIN.radians

      altitude.radians > highest + margin || altitude.radians < lowest - margin
    end

    def series(time_of:, &search)
      Events::Series.new(
        window: WINDOW_IN_DAYS,
        horizon: HORIZON_IN_DAYS,
        time_of: time_of,
        coverage: @sky.ephem.coverage,
        &search
      )
    end
  end
end
