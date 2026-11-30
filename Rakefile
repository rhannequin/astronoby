# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "standard/rake"

import "accuracy/accuracy.rake" if File.exist?("accuracy/accuracy.rake")

task default: %i[spec standard]
