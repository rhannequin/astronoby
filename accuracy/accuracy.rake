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

    sky = Astronoby::Sky.load(Accuracy::EPHEMERIS_PATH)
    failed = Accuracy.checks(args.extras).reject do |check|
      Accuracy.compare(check, sky: sky)
    end

    abort "Over tolerance: #{failed.map(&:name).join(", ")}" if failed.any?
  end
end
