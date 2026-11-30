# frozen_string_literal: true

module Accuracy
  class Report
    def initialize(layer, results, out: $stdout)
      @layer = layer
      @results = results
      @out = out
    end

    def print
      @out.puts "#{@layer.name}: #{@layer.description} " \
        "(places=#{@layer.places}, frame=#{@layer.frame}, " \
        "timescale=#{@layer.timescale})"
      @out.puts "  body          n |    max mas    rms mas    p99 mas |" \
        "        max m        rms m        p99 m"
      @results.each { |result| @out.puts row(result) }
      @results.each do |result|
        result.exclusions.each do |exclusion|
          @out.puts excluded_row(result, exclusion)
        end
      end
      @out.puts
    end

    private

    def excluded_row(result, exclusion)
      observer = exclusion.observer && " (#{exclusion.observer.to_opale})"
      format(
        "  excluded: %s %s%s, %.3f mas",
        result.body,
        exclusion.date,
        observer,
        exclusion.angle
      )
    end

    def row(result)
      line = format(
        "  %-8s %6d | %10.3f %10.3f %10.3f | %12.3f %12.3f %12.3f",
        result.body,
        result.count,
        result.angle.max,
        result.angle.rms,
        result.angle.p99,
        result.range.max,
        result.range.rms,
        result.range.p99
      )
      result.within_tolerance? ? line : "#{line}  over tolerance"
    end
  end
end
