# frozen_string_literal: true

require "date"
require "time"

module Accuracy
  class Comparison
    class IncompleteFixtureError < StandardError; end
    class InvalidExclusionError < StandardError; end

    Statistics = Data.define(:max, :rms, :p99) do
      def self.from(values)
        sorted = values.map(&:abs).sort
        new(
          max: sorted.last,
          rms: Math.sqrt(sorted.sum { _1**2 } / sorted.size),
          p99: sorted[((sorted.size - 1) * 0.99).round]
        )
      end
    end

    Exclusion = Data.define(:date, :observer, :angle)

    Result = Data.define(
      :body,
      :count,
      :angle,
      :range,
      :tolerance,
      :exclusions
    ) do
      def within_tolerance?
        angle.max <= tolerance.fetch(:angle_mas) &&
          range.max <= tolerance.fetch(:range_m)
      end
    end

    def initialize(layer, sky:)
      @layer = layer
      @sky = sky
    end

    def results
      entries_by_body = Fixture.read(@layer).group_by(&:body)

      @layer.bodies.map do |body|
        entries = entries_by_body.fetch(body.name, [])
        ensure_complete!(body, entries)
        ensure_exclusions_match!(body, entries)

        angles = []
        ranges = []
        exclusions = []

        entries.each do |entry|
          ours = position_for(body, entry).map(&:km)
          reference = entry.position
          angle = angle_between(ours, reference).degree_milliarcseconds

          if @layer.excluded?(body.name, entry.date)
            exclusions << Exclusion.new(
              date: entry.date,
              observer: entry.observer,
              angle: angle
            )
          else
            angles << angle
            ranges << (norm(ours) - norm(reference)) * 1000
          end
        end

        Result.new(
          body: body.name,
          count: angles.size,
          angle: Statistics.from(angles),
          range: Statistics.from(ranges),
          tolerance: @layer.tolerance_for(body.name),
          exclusions: exclusions
        )
      end
    end

    private

    def ensure_complete!(body, entries)
      return if entries.size == @layer.samples_per_body

      raise IncompleteFixtureError,
        "#{Fixture.path_for(@layer)} has #{entries.size} rows for " \
        "#{body.name}, expected #{@layer.samples_per_body}. " \
        "Run rake accuracy:fetch[#{@layer.name}]."
    end

    def ensure_exclusions_match!(body, entries)
      excluded_dates = @layer.excluded.fetch(body.name, [])
      fixture_dates = entries.map(&:date)

      missing = excluded_dates - fixture_dates
      if missing.any?
        raise InvalidExclusionError,
          "#{@layer.name} excludes #{body.name} on #{missing.join(", ")}, " \
          "but #{Fixture.path_for(@layer)} has no sample at that date."
      end

      if (fixture_dates - excluded_dates).empty?
        raise InvalidExclusionError,
          "#{@layer.name} excludes every #{body.name} sample, so there is " \
          "nothing left to compare."
      end
    end

    def position_for(body, entry)
      instant = instant_for(entry.date)
      astronoby_body = @sky.public_send(body.sky_name).at(instant)
      @layer.position.call(astronoby_body, entry.observer&.to_astronoby)
    end

    def instant_for(date)
      case @layer.timescale
      when "TT"
        Astronoby::Instant.from_terrestrial_time(DateTime.iso8601(date).ajd)
      when "UTC"
        Astronoby::Instant.from_time(Time.iso8601("#{date}Z"))
      else
        raise ArgumentError, "Unsupported timescale: #{@layer.timescale}"
      end
    end

    def angle_between(a, b)
      cross = [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0]
      ]
      Astronoby::Angle.from_radians(
        Math.atan2(norm(cross), a.zip(b).sum { |u, v| u * v })
      )
    end

    def norm(vector)
      Math.sqrt(vector.sum { _1**2 })
    end
  end
end
