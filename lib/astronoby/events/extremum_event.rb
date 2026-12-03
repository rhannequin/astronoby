# frozen_string_literal: true

module Astronoby
  # An extremum of the distance between two bodies, such as a perihelion or
  # an apogee
  class ExtremumEvent
    # @return [Astronoby::Instant] when the event occurs
    attr_reader :instant

    # @return [Astronoby::Distance] the geometric distance between the bodies
    attr_reader :distance

    # @param instant [Astronoby::Instant] When the event occurs
    # @param distance [Astronoby::Distance] The extreme distance
    def initialize(instant, distance)
      @instant = instant
      @distance = distance
    end

    # @return [Astronoby::Distance] the geometric distance between the bodies
    # @deprecated Use {#distance} instead
    def value
      Deprecation.warn(
        self.class,
        :value,
        instead: "Astronoby::ExtremumEvent#distance"
      ) do
        ["Astronoby::ExtremumEvent#value", "event.distance"]
      end
      @distance
    end
  end
end
