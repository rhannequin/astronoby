# frozen_string_literal: true

require "date"

module Accuracy
  class IlluminationComparison
    Result = Data.define(
      :body,
      :count,
      :phase_angle,
      :illuminated_fraction,
      :tolerance
    ) do
      def within_tolerance?
        phase_angle.max <= tolerance.fetch(:phase_angle_mas) &&
          illuminated_fraction.max <= tolerance.fetch(:illuminated_fraction)
      end
    end

    def initialize(check, sky:)
      @check = check
      @sky = sky
    end

    def results
      entries_by_body = IlluminationFixture.read(@check).group_by(&:body)

      @check.bodies.map do |body|
        entries = entries_by_body.fetch(body.name, [])
        ensure_complete!(body, entries)

        angles = []
        fractions = []
        entries.each do |entry|
          instant = Astronoby::Instant
            .from_terrestrial_time(DateTime.iso8601(entry.date).ajd)
          ours = @sky.public_send(body.sky_name).at(instant)
          angles << (ours.phase_angle.degrees - entry.phase_angle) * 3_600_000
          fractions << ours.illuminated_fraction - entry.illuminated_fraction
        end

        Result.new(
          body: body.name,
          count: entries.size,
          phase_angle: Comparison::Statistics.from(angles),
          illuminated_fraction: Comparison::Statistics.from(fractions),
          tolerance: @check.tolerance_for(body.name)
        )
      end
    end

    private

    def ensure_complete!(body, entries)
      return if entries.size == @check.samples_per_body

      raise Comparison::IncompleteFixtureError,
        "#{IlluminationFixture.path_for(@check)} has #{entries.size} rows " \
        "for #{body.name}, expected #{@check.samples_per_body}. " \
        "Run rake accuracy:fetch[#{@check.name}]."
    end
  end
end
