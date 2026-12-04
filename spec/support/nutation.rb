# frozen_string_literal: true

# Nutation keeps the angles it has computed, and interpolates between nodes
# once dates are read close together, for the whole process. Emptying them
# before each example makes its results independent of the examples run
# before it.
RSpec.configure do |config|
  config.before do
    Astronoby::Nutation.instance_variable_get(:@memos).each_value(&:clear)
    Astronoby::Nutation::Interpolation.instance_variable_get(:@nodes).clear
    Astronoby::Nutation::Interpolation.instance_variable_get(:@reads).clear
  end
end
