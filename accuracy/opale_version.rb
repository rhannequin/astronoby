# frozen_string_literal: true

require_relative "opale"
require_relative "fixture_source"

module Accuracy
  class OpaleVersion
    FIXTURES = File.expand_path("fixtures/*.csv", __dir__)

    Version = Data.define(:api, :library)

    Result = Data.define(:fixtures, :current) do
      def library_changed?
        fixtures.map(&:library).uniq != [current.library]
      end

      def title
        "Opale library #{current.library} differs from the fixtures"
      end

      def body
        <<~MARKDOWN
          Opale now runs library #{current.library} with API #{current.api}. The fixtures in `accuracy/fixtures/` were retrieved with:

          #{fixtures.uniq.map { "- library #{_1.library}, API #{_1.api}" }.join("\n")}

          The library computes the reference values, so the fixtures may no longer match what Opale returns. Fetch them again with `bundle exec rake accuracy:fetch`, then compare with `bundle exec rake accuracy:compare` and update the tolerances and `docs/accuracy.md` if the results move.
        MARKDOWN
      end

      def as_json
        versions = {current: current.to_h, fixtures: fixtures.uniq.map(&:to_h)}
        return {library_changed: false, **versions} unless library_changed?

        {library_changed: true, **versions, title: title, body: body}
      end
    end

    def initialize(opale: Opale.new, paths: Dir[FIXTURES])
      @opale = opale
      @paths = paths
    end

    def check
      raise "No fixtures in #{File.dirname(FIXTURES)}" if @paths.empty?

      status = @opale.status
      Result.new(
        fixtures: @paths.sort.map { fixture_version(_1) },
        current: Version.new(
          api: status.fetch("apiVersion"),
          library: status.fetch("libraryVersion")
        )
      )
    end

    private

    def fixture_version(path)
      source = FixtureSource.read(path)
      Version.new(api: source.api, library: source.library)
    end
  end
end
