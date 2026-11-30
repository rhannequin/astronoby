# frozen_string_literal: true

require_relative "../lib/astronoby"

require_relative "opale"
require_relative "layers"
require_relative "fixture"
require_relative "comparison"
require_relative "report"

module Accuracy
  EPHEMERIS_PATH = File.expand_path(
    "../spec/support/data/inpop19a.bsp",
    __dir__
  )

  def self.layers(names = nil)
    return LAYERS if names.nil? || names.empty?

    names.map do |name|
      LAYERS.find { _1.name == name } or raise "Unknown layer: #{name}"
    end
  end
end
