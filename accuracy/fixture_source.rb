# frozen_string_literal: true

module Accuracy
  class FixtureSource < Data.define(:api, :library, :retrieved)
    LINE =
      /\A# Opale API (?<api>\S+), library (?<library>\S+), retrieved (?<retrieved>\S+)/

    def self.read(path)
      line = File.foreach(path).find { LINE.match?(_1) }
      raise "No Opale source line in #{path}" unless line

      match = LINE.match(line)
      new(api: match[:api], library: match[:library], retrieved: match[:retrieved])
    end
  end
end
