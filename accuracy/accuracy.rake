# frozen_string_literal: true

namespace :accuracy do
  desc "Download reference positions and events from Opale, for all " \
    "layers or the given ones (rake accuracy:fetch[apparent,moon_phases])"
  task :fetch do |_task, args|
    require_relative "accuracy"

    Accuracy.checks(args.extras).each do |check|
      puts "Fetching #{check.name}..."
      Accuracy.fetch(check)
    end
  end

  desc "Compare Astronoby with the Opale fixtures, and fail when a layer or " \
    "an event set goes over its tolerance " \
    "(rake accuracy:compare[apparent,moon_phases])"
  task :compare do |_task, args|
    require_relative "accuracy"

    FileUtils.rm_f(Accuracy::JsonReport::PATH)
    checks = Accuracy.checks(args.extras)
    sky = Astronoby::Sky.load(Accuracy::EPHEMERIS_PATH)
    report = Accuracy::JsonReport.new(expected: Accuracy::CHECKS.map(&:name))
    failed = []
    errors = []

    begin
      checks.each do |check|
        results = Accuracy.compare(check, sky: sky)
        report.add(check, results)
        failed << check unless results.all?(&:within_tolerance?)
      rescue => error
        report.add_error(check, error)
        errors << error
        warn "#{check.name} raised #{error.class}: #{error.message}"
      end
    ensure
      interrupted = $!
      begin
        puts "Report written to #{report.write}"
      rescue
        raise unless interrupted

        warn "Could not write the report: #{$!.message}"
      end
    end

    warn "Over tolerance: #{failed.map(&:name).join(", ")}" if failed.any?
    raise errors.first if errors.any?
    abort if failed.any?
  end
end
