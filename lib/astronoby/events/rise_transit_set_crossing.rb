# frozen_string_literal: true

module Astronoby
  # A rising or setting of a body across the observer's standard horizon, or
  # its transit across the meridian.
  class RiseTransitSetCrossing
    # @return [Astronoby::Instant] when the crossing happens, unrounded
    attr_reader :instant

    # @return [Symbol] +:rising+, +:transit+ or +:setting+
    attr_reader :kind

    # @param instant [Astronoby::Instant] when the crossing happens
    # @param kind [Symbol] +:rising+, +:transit+ or +:setting+
    def initialize(instant:, kind:)
      @instant = instant
      @kind = kind
    end

    # @return [Boolean] true when the body rises above the horizon
    def rising?
      @kind == :rising
    end

    # @return [Boolean] true when the body crosses the meridian
    def transit?
      @kind == :transit
    end

    # @return [Boolean] true when the body sets below the horizon
    def setting?
      @kind == :setting
    end
  end
end
