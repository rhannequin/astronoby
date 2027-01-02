# frozen_string_literal: true

module Astronoby
  class Sky
    # A body of the sky, without an instant: a Solar System body read from the
    # sky's ephemeris, or a deep-sky object observed from the sky's Earth.
    class Target
      YEAR_IN_DAYS = 365.25
      MONTH_IN_DAYS = 31
      HORIZON_IN_DAYS = 100 * YEAR_IN_DAYS
      EXTREMUM_PADDING_IN_DAYS = 20
      LUNAR_APSIS_PADDING_IN_DAYS = 2
      APSIS_MIN_SAMPLES_PER_PERIOD = 60
      APSIS_MAX_SAMPLE_STEP_IN_DAYS = 30
      # @return [Class, Astronoby::DeepSkyObject] the body class, or the
      #   deep-sky object
      attr_reader :body

      # @api private
      def initialize(sky:, body:)
        @sky = sky
        @body = body
      end

      # @param instant [Astronoby::Instant, Time] the time instant
      # @return [Astronoby::SolarSystemBody, Astronoby::DeepSkyObjectPosition]
      #   the body at the instant
      # @raise [Astronoby::UnsupportedFormatError] if instant is neither an
      #   Instant nor a Time
      def at(instant)
        instant = Instant.from(instant)
        if @body.is_a?(DeepSkyObject)
          @body.position_at(instant, ephem: @sky.ephem)
        else
          @sky.snapshot_at(instant).body(@body)
        end
      end

      # @return [Astronoby::Sky::TargetPoint] the target's centre
      def center
        TargetPoint.new(target: self, reference: :center)
      end

      # @return [Astronoby::Sky::TargetPoint] the top edge of the target's
      #   disk, using its semi-diameter as seen by the observer
      # @raise [ArgumentError] for a deep-sky object, which has no known size,
      #   and for Earth
      def upper_limb
        limb(:upper_limb)
      end

      # @return [Astronoby::Sky::TargetPoint] the bottom edge of the target's
      #   disk, using its semi-diameter as seen by the observer
      # @raise [ArgumentError] for a deep-sky object, which has no known size,
      #   and for Earth
      def lower_limb
        limb(:lower_limb)
      end

      # @return [Astronoby::Events::Series] of Astronoby::Opposition
      # @raise [Astronoby::UnsupportedEventError] unless the target is a
      #   superior planet
      def oppositions
        unless solar_system_body? && @body.superior_planet?
          raise UnsupportedEventError, "#{name} has no oppositions with the Sun"
        end

        series(window: YEAR_IN_DAYS) do |start_instant, end_instant|
          Deprecation.nested do
            conjunction_opposition_calculator
              .opposition_events_between(start_instant, end_instant)
          end
        end
      end

      # @return [Astronoby::Events::Series] of Astronoby::Conjunction
      # @raise [Astronoby::UnsupportedEventError] unless the target is a planet
      def conjunctions
        unless solar_system_body? && @body.planet?
          raise UnsupportedEventError, "#{name} has no conjunctions with the Sun"
        end

        series(window: YEAR_IN_DAYS) do |start_instant, end_instant|
          Deprecation.nested do
            conjunction_opposition_calculator
              .conjunction_events_between(start_instant, end_instant)
          end
        end
      end

      # @return [Astronoby::Events::Series] of Astronoby::GreatestElongation
      # @raise [Astronoby::UnsupportedEventError] unless the target is an
      #   inferior planet
      def greatest_elongations
        unless solar_system_body? && @body.inferior_planet?
          raise UnsupportedEventError,
            "#{name} has no greatest elongations from the Sun"
        end

        series(window: YEAR_IN_DAYS) do |start_instant, end_instant|
          Deprecation.nested do
            GreatestElongationCalculator
              .new(body: @body, ephem: @sky.ephem)
              .greatest_elongation_events_between(
                *padded(start_instant, end_instant)
              )
          end
        end
      end

      # When the Moon is farthest from Earth, at its geometric distance.
      #
      # @return [Astronoby::Events::Series] of Astronoby::ExtremumEvent, with
      #   its distance
      # @raise [Astronoby::UnsupportedEventError] unless the target is the
      #   Moon
      def apogees
        lunar_apsides_only!("apogees")
        series(
          window: YEAR_IN_DAYS,
          first_window: MONTH_IN_DAYS
        ) do |start_instant, end_instant|
          Deprecation.nested do
            lunar_apsis_calculator.apoapsis_events_between(
              *padded(start_instant, end_instant, LUNAR_APSIS_PADDING_IN_DAYS)
            )
          end
        end
      end

      # When the Moon is closest to Earth, at its geometric distance.
      #
      # @return [Astronoby::Events::Series] of Astronoby::ExtremumEvent, with
      #   its distance
      # @raise [Astronoby::UnsupportedEventError] unless the target is the
      #   Moon
      def perigees
        lunar_apsides_only!("perigees")
        series(
          window: YEAR_IN_DAYS,
          first_window: MONTH_IN_DAYS
        ) do |start_instant, end_instant|
          Deprecation.nested do
            lunar_apsis_calculator.periapsis_events_between(
              *padded(start_instant, end_instant, LUNAR_APSIS_PADDING_IN_DAYS)
            )
          end
        end
      end

      # When the planet is closest to the Sun, at its geometric distance from
      # the Sun's centre.
      #
      # @return [Astronoby::Events::Series] of Astronoby::ExtremumEvent, with
      #   its distance
      # @raise [Astronoby::UnsupportedEventError] unless the target is a
      #   planet, Earth included
      def perihelia
        planet_only!("perihelia")
        series(window: @body::ORBITAL_PERIOD) do |start_instant, end_instant|
          Deprecation.nested do
            solar_apsis_calculator.periapsis_events_between(
              *padded(start_instant, end_instant, solar_apsis_padding)
            )
          end
        end
      end

      # When the planet is farthest from the Sun, at its geometric distance
      # from the Sun's centre.
      #
      # @return [Astronoby::Events::Series] of Astronoby::ExtremumEvent, with
      #   its distance
      # @raise [Astronoby::UnsupportedEventError] unless the target is a
      #   planet, Earth included
      def aphelia
        planet_only!("aphelia")
        series(window: @body::ORBITAL_PERIOD) do |start_instant, end_instant|
          Deprecation.nested do
            solar_apsis_calculator.apoapsis_events_between(
              *padded(start_instant, end_instant, solar_apsis_padding)
            )
          end
        end
      end

      # @return [Astronoby::Events::Series] of Astronoby::LunarEclipse
      # @raise [Astronoby::UnsupportedEventError] unless the target is the
      #   Moon
      def eclipses
        moon_only!("eclipses")
        series(window: YEAR_IN_DAYS) do |start_instant, end_instant|
          Deprecation.nested do
            LunarEclipseCalculator
              .new(ephem: @sky.ephem)
              .events_between(start_instant, end_instant)
          end
        end
      end

      # New moons, first quarters, full moons and last quarters: when the
      # difference between the Moon's and the Sun's apparent ecliptic
      # longitudes reaches 0°, 90°, 180° or 270°.
      #
      # @return [Astronoby::Events::Series] of Astronoby::MoonPhase
      # @raise [Astronoby::UnsupportedEventError] unless the target is the
      #   Moon
      def phases
        moon_only!("phases")
        series(window: MONTH_IN_DAYS) do |start_instant, end_instant|
          MoonPhaseCalculator
            .new(ephem: @sky.ephem)
            .phases_between(start_instant, end_instant)
        end
      end

      def inspect
        "#<#{self.class} #{description}>"
      end

      private

      def solar_system_body?
        !@body.is_a?(DeepSkyObject)
      end

      def name
        solar_system_body? ? @body.name : "A deep-sky object"
      end

      def moon_only!(events)
        return if @body == Moon

        raise UnsupportedEventError, "Only the Moon has #{events}"
      end

      def lunar_apsides_only!(events)
        if orbits_the_sun?
          raise UnsupportedEventError,
            "#{name} has perihelia and aphelia, not #{events}"
        end

        moon_only!(events)
      end

      def planet_only!(events)
        return if orbits_the_sun?

        if @body == Moon
          raise UnsupportedEventError,
            "#{name} has apogees and perigees, not #{events}"
        end

        raise UnsupportedEventError, "Only planets have #{events}"
      end

      def orbits_the_sun?
        solar_system_body? && (@body.planet? || @body == Earth)
      end

      def conjunction_opposition_calculator
        ConjunctionOppositionCalculator.new(body: @body, ephem: @sky.ephem)
      end

      def lunar_apsis_calculator
        ExtremumCalculator.new(
          body: Moon,
          primary_body: Earth,
          ephem: @sky.ephem
        )
      end

      def solar_apsis_calculator
        ExtremumCalculator.new(
          body: @body,
          primary_body: Sun,
          ephem: @sky.ephem,
          samples_per_period: solar_apsis_samples_per_period
        )
      end

      def solar_apsis_samples_per_period
        [
          APSIS_MIN_SAMPLES_PER_PERIOD,
          (@body::ORBITAL_PERIOD / APSIS_MAX_SAMPLE_STEP_IN_DAYS).ceil
        ].max
      end

      def solar_apsis_padding
        2 * @body::ORBITAL_PERIOD / solar_apsis_samples_per_period
      end

      def padded(start_instant, end_instant, padding = EXTREMUM_PADDING_IN_DAYS)
        first, last = @sky.ephem.coverage
        [
          Instant.from_terrestrial_time(
            [
              start_instant.tt - padding,
              first + GreatestElongationCalculator::RATE_STEP_IN_DAYS
            ].max
          ),
          Instant.from_terrestrial_time(
            [
              end_instant.tt + padding,
              last - GreatestElongationCalculator::RATE_STEP_IN_DAYS
            ].min
          )
        ]
      end

      def series(window:, first_window: window, &search)
        Events::Series.new(
          window: window,
          first_window: first_window,
          horizon: HORIZON_IN_DAYS,
          time_of: :instant.to_proc,
          coverage: @sky.ephem.coverage,
          &search
        )
      end

      def limb(reference)
        if @body == Earth
          raise ArgumentError, "Earth has no limb for an observer standing on it"
        end

        if @body.is_a?(DeepSkyObject)
          raise ArgumentError, "A deep-sky object has no limb"
        end

        TargetPoint.new(target: self, reference: reference)
      end

      def description
        return @body.name unless @body.is_a?(DeepSkyObject)

        coordinates = @body.equatorial_coordinates
        "#{coordinates.right_ascension.str(:hms)} " \
          "#{coordinates.declination.str(:dms)}"
      end
    end
  end
end
