# frozen_string_literal: true

namespace :accuracy do
  desc "Download reference positions from Opale, for all layers or the " \
    "given ones (rake accuracy:fetch[apparent,horizontal])"
  task :fetch do |_task, args|
    require_relative "accuracy"

    Accuracy.layers(args.extras).each do |layer|
      puts "Fetching #{layer.name}..."
      Accuracy::Fixture.fetch(layer)
    end
  end

  desc "Compare Astronoby with the Opale fixtures, and fail when a layer " \
    "goes over its tolerance (rake accuracy:compare[apparent])"
  task :compare do |_task, args|
    require_relative "accuracy"

    sky = Astronoby::Sky.load(Accuracy::EPHEMERIS_PATH)
    failed = Accuracy.layers(args.extras).reject do |layer|
      results = Accuracy::Comparison.new(layer, sky: sky).results
      Accuracy::Report.new(layer, results).print
      results.all?(&:within_tolerance?)
    end

    abort "Over tolerance: #{failed.map(&:name).join(", ")}" if failed.any?
  end
end
