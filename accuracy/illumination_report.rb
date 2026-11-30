# frozen_string_literal: true

module Accuracy
  class IlluminationReport
    def initialize(check, results, out: $stdout)
      @check = check
      @results = results
      @out = out
    end

    def print
      @out.puts "#{@check.name}: #{@check.description} " \
        "(places=apparent, frame=GCRF, timescale=TT)"
      @out.puts "  body          n |    max mas    rms mas    p99 mas |" \
        "  max fraction  rms fraction"
      @results.each { |result| @out.puts row(result) }
      @out.puts
    end

    private

    def row(result)
      line = format(
        "  %-8s %6d | %10.3f %10.3f %10.3f | %13.5f %13.5f",
        result.body,
        result.count,
        result.phase_angle.max,
        result.phase_angle.rms,
        result.phase_angle.p99,
        result.illuminated_fraction.max,
        result.illuminated_fraction.rms
      )
      result.within_tolerance? ? line : "#{line}  over tolerance"
    end
  end
end
