# frozen_string_literal: true

require_relative "../lib/astronoby"

require_relative "opale"
require_relative "layers"
require_relative "fixture"
require_relative "comparison"
require_relative "report"
require_relative "events"
require_relative "response_cache"
require_relative "event_fixture"
require_relative "event_comparison"
require_relative "event_report"
require_relative "illumination"
require_relative "illumination_fixture"
require_relative "illumination_comparison"
require_relative "illumination_report"
require_relative "json_report"

module Accuracy
  EPHEMERIS_PATH = File.expand_path(
    "../spec/support/data/inpop19a.bsp",
    __dir__
  )

  CHECKS = [*LAYERS, *IAU2006A_LAYERS, ILLUMINATION, *EVENT_SETS].freeze

  def self.checks(names = nil)
    return CHECKS if names.nil? || names.empty?

    names.map do |name|
      CHECKS.find { _1.name == name } or
        raise "Unknown check: #{name}. " \
          "Known: #{CHECKS.map(&:name).join(", ")}"
    end
  end

  def self.fetch(check)
    case check
    when Layer then Fixture.fetch(check) if check.fixture == check.name
    when IlluminationCheck then IlluminationFixture.fetch(check)
    when EventSet then EventFixture.fetch(check)
    end
  end

  def self.compare(check, sky:)
    case check
    when Layer
      results = with_nutation_model(check.nutation_model) do
        Comparison.new(check, sky: sky).results
      end
      Report.new(check, results).print
    when IlluminationCheck
      results = IlluminationComparison.new(check, sky: sky).results
      IlluminationReport.new(check, results).print
    when EventSet
      results = EventComparison.new(check, sky: sky).results
      EventReport.new(check, results).print
    end
    results
  end

  def self.with_nutation_model(model)
    previous = Astronoby.configuration.nutation_model
    Astronoby.configuration.nutation_model = model
    yield
  ensure
    Astronoby.configuration.nutation_model = previous
  end
end
