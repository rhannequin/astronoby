# frozen_string_literal: true

module Accuracy
  class EventComparison
    class EmptyComparisonError < StandardError; end

    WINDOW = 3600

    ORDER = [
      *SEASON_NAMES.values,
      *PHASE_NAMES.values,
      *ECLIPSE_CONTACTS,
      *RTS_EVENTS
    ].freeze

    Unmatched = Data.define(:time, :observer)

    Result = Data.define(
      :body,
      :event,
      :differences,
      :missing,
      :extra,
      :tolerance
    ) do
      def count
        differences.size
      end

      def statistics
        Comparison::Statistics.from(differences) if differences.any?
      end

      def bias
        differences.sum / differences.size if differences.any?
      end

      def within_tolerance?
        missing.empty? && extra.empty? &&
          differences.all? { _1.abs <= tolerance }
      end
    end

    def initialize(event_set, sky:)
      @event_set = event_set
      @sky = sky
    end

    def results
      references = EventFixture.read(@event_set).group_by(&:body)

      @event_set.bodies.flat_map do |body|
        results = Hash.new do |hash, event|
          hash[event] = Result.new(
            body: body.name,
            event: event,
            differences: [],
            missing: [],
            extra: [],
            tolerance: @event_set.tolerance_for(event, body.name)
          )
        end

        (@event_set.observers || [nil]).each do |observer|
          expected = references.fetch(body.name, [])
            .select { _1.observer == observer }
            .group_by(&:event)
            .transform_values { |entries| entries.map(&:time) }
          found = @event_set.events
            .call(@sky, body, observer)
            .group_by(&:first)
            .transform_values { |pairs| pairs.map { _2.to_time.utc } }

          (expected.keys | found.keys).each do |event|
            match(
              results[event],
              expected.fetch(event, []),
              found.fetch(event, []),
              observer
            )
          end
        end

        ensure_not_empty!(body, results)
        results.values.sort_by do |result|
          [ORDER.index(result.event) || ORDER.size, result.event]
        end
      end
    end

    private

    def ensure_not_empty!(body, results)
      return if results.any?

      raise EmptyComparisonError,
        "Neither #{EventFixture.path_for(@event_set)} nor Astronoby has " \
        "any #{@event_set.name} event for #{body.name}, so there is nothing " \
        "to compare. Run rake accuracy:fetch[#{@event_set.name}]."
    end

    def match(result, expected, found, observer)
      remaining = found.sort

      expected.sort.each do |time|
        nearest = remaining.min_by { (_1 - time).abs }
        if nearest && (nearest - time).abs <= WINDOW
          result.differences << nearest - time
          remaining.delete_at(remaining.index(nearest))
        else
          result.missing << Unmatched.new(time: time, observer: observer)
        end
      end

      result.extra.concat(
        remaining.map { Unmatched.new(time: _1, observer: observer) }
      )
    end
  end
end
