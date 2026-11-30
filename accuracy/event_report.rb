# frozen_string_literal: true

module Accuracy
  class EventReport
    def initialize(event_set, results, out: $stdout)
      @event_set = event_set
      @results = results
      @out = out
    end

    def print
      @out.puts "#{@event_set.name}: #{@event_set.description} " \
        "(Opale /v1/phenomena/#{@event_set.endpoint}, timescale=UTC)"
      @out.puts "  body     event                      n |   max s   rms s" \
        "   p99 s  mean s | missing extra"
      @results.each { |result| @out.puts row(result) }
      @results.each do |result|
        unmatched(result, :missing).each { @out.puts _1 }
        unmatched(result, :extra).each { @out.puts _1 }
      end
      @out.puts
    end

    private

    def row(result)
      statistics = result.statistics
      line = format(
        "  %-8s %-21s %6d | %7.2f %7.2f %7.2f %+7.2f | %7d %5d",
        result.body,
        result.event,
        result.count,
        statistics&.max || 0,
        statistics&.rms || 0,
        statistics&.p99 || 0,
        result.bias || 0,
        result.missing.size,
        result.extra.size
      )
      result.within_tolerance? ? line : "#{line}  over tolerance"
    end

    def unmatched(result, kind)
      result.public_send(kind).map do |unmatched|
        place = unmatched.observer && " (#{unmatched.observer.to_opale})"
        "  #{kind}: #{result.body} #{result.event} " \
          "#{unmatched.time.utc.iso8601(1)}#{place}"
      end
    end
  end
end
