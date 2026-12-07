# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "time"

module Accuracy
  class JsonReport
    SCHEMA_VERSION = 1
    PATH = File.expand_path("../tmp/accuracy/report.json", __dir__)
    ROOT = File.expand_path("..", __dir__)
    DEPENDENCIES = %w[ephem iers horologium].freeze
    FIXTURE_SOURCE =
      /\A# Opale API (?<api>\S+), library (?<library>\S+), retrieved (?<retrieved>\S+)/

    def initialize(expected:, generated_at: Time.now.utc)
      @expected = expected.sort
      @generated_at = generated_at
      @checks = []
    end

    def add(check, results)
      @checks << {
        name: check.name,
        description: check.description,
        reference: reference_for(check),
        configuration: configuration_for(check),
        within_tolerance: results.all?(&:within_tolerance?),
        results: results.map { result_for(check, _1) }
      }
    end

    def add_error(check, error)
      @checks << {
        name: check.name,
        description: check.description,
        error: "#{error.class}: #{error.message}"
      }
    end

    def to_h
      {
        schema_version: SCHEMA_VERSION,
        generated_at: @generated_at.iso8601,
        complete: complete?,
        subject: {
          name: "astronoby",
          version: Astronoby::VERSION,
          commit: commit,
          dirty: dirty?,
          ruby: RUBY_VERSION,
          dependencies: DEPENDENCIES.to_h do |name|
            [name, Gem.loaded_specs[name]&.version&.to_s]
          end
        },
        ephemeris: {
          name: File.basename(EPHEMERIS_PATH, ".bsp"),
          path: relative(EPHEMERIS_PATH)
        },
        reference: {
          name: "Opale",
          url: "https://opale.imcce.fr/",
          theory: Opale::THEORY,
          credit: Opale::SOURCE
        },
        checks: @checks
      }
    end

    def write(path = PATH)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, JSON.pretty_generate(to_h) + "\n")
      path
    end

    private

    def reference_for(check)
      path, endpoint = case check
      when Layer
        [Fixture.path_for(check), "/v1/positions"]
      when IlluminationCheck
        [IlluminationFixture.path_for(check), "/v1/positions"]
      when EventSet
        [EventFixture.path_for(check), "/v1/phenomena/#{check.endpoint}"]
      end

      {endpoint: endpoint, fixture: relative(path), **fixture_source(path)}
    end

    def configuration_for(check)
      case check
      when Layer
        {
          places: check.places,
          frame: check.frame,
          timescale: check.timescale,
          nutation_model: check.nutation_model.to_s
        }
      when IlluminationCheck
        {places: "apparent", frame: "GCRF", timescale: "TT"}
      when EventSet
        {timescale: "UTC"}
      end
    end

    def result_for(check, result)
      case check
      when Layer then layer_result(result)
      when IlluminationCheck then illumination_result(result)
      when EventSet then event_result(result)
      end
    end

    def layer_result(result)
      {
        body: result.body,
        count: result.count,
        within_tolerance: result.within_tolerance?,
        quantities: {
          angle: quantity(
            "mas",
            result.angle,
            result.tolerance.fetch(:angle_mas)
          ),
          range: quantity("m", result.range, result.tolerance.fetch(:range_m))
        },
        exclusions: result.exclusions.map do |exclusion|
          {
            date: exclusion.date,
            observer: exclusion.observer&.to_h,
            angle_mas: significant(exclusion.angle)
          }
        end
      }
    end

    def illumination_result(result)
      {
        body: result.body,
        count: result.count,
        within_tolerance: result.within_tolerance?,
        quantities: {
          phase_angle: quantity(
            "mas",
            result.phase_angle,
            result.tolerance.fetch(:phase_angle_mas)
          ),
          illuminated_fraction: quantity(
            "1",
            result.illuminated_fraction,
            result.tolerance.fetch(:illuminated_fraction)
          )
        }
      }
    end

    def event_result(result)
      {
        body: result.body,
        event: result.event,
        count: result.count,
        within_tolerance: result.within_tolerance?,
        quantities: {
          time: quantity(
            "s",
            result.statistics,
            result.tolerance,
            mean: result.bias
          )
        },
        missing: result.missing.map { unmatched(_1) },
        extra: result.extra.map { unmatched(_1) }
      }
    end

    def quantity(unit, statistics, tolerance, **extra)
      {
        unit: unit,
        max: significant(statistics&.max),
        rms: significant(statistics&.rms),
        p99: significant(statistics&.p99),
        **extra.transform_values { significant(_1) },
        tolerance: tolerance
      }
    end

    def unmatched(unmatched)
      {
        time: unmatched.time.utc.iso8601(1),
        observer: unmatched.observer&.to_h
      }
    end

    def significant(value)
      Float(format("%.6g", value)) if value&.finite?
    end

    def complete?
      @checks.map { _1[:name] }.sort == @expected &&
        @checks.none? { _1.key?(:error) }
    end

    def fixture_source(path)
      line = File.foreach(path).find { FIXTURE_SOURCE.match?(_1) }
      match = line && FIXTURE_SOURCE.match(line)
      raise "No Opale source line in #{relative(path)}" unless match

      {
        api_version: match[:api],
        library_version: match[:library],
        retrieved_at: match[:retrieved]
      }
    end

    def commit
      ENV.fetch("ACCURACY_COMMIT") { git("rev-parse", "HEAD")&.strip }
    end

    def dirty?
      status = git("status", "--porcelain")
      status && !status.empty?
    end

    def git(*arguments)
      output, status = Open3.capture2(
        "git", *arguments,
        chdir: ROOT,
        err: File::NULL
      )
      output if status.success?
    rescue SystemCallError
      nil
    end

    def relative(path)
      path.delete_prefix("#{ROOT}/")
    end
  end
end
