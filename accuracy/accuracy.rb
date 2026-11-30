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

module Accuracy
  EPHEMERIS_PATH = File.expand_path(
    "../spec/support/data/inpop19a.bsp",
    __dir__
  )

  CHECKS = [*LAYERS, *EVENT_SETS].freeze

  def self.checks(names = nil)
    return CHECKS if names.nil? || names.empty?

    names.map do |name|
      CHECKS.find { _1.name == name } or
        raise "Unknown layer or event set: #{name}. " \
          "Known: #{CHECKS.map(&:name).join(", ")}"
    end
  end

  def self.fetch(check)
    case check
    when Layer then Fixture.fetch(check)
    when EventSet then EventFixture.fetch(check)
    end
  end

  def self.compare(check, sky:)
    case check
    when Layer
      results = Comparison.new(check, sky: sky).results
      Report.new(check, results).print
    when EventSet
      results = EventComparison.new(check, sky: sky).results
      EventReport.new(check, results).print
    end
    results.all?(&:within_tolerance?)
  end
end
