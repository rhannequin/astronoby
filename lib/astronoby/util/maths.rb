# frozen_string_literal: true

module Astronoby
  module Util
    module Maths
      module_function

      def dot_product(a, b)
        a.zip(b).sum { |x, y| x * y }
      end

      def cross_product(a, b)
        [
          a[1] * b[2] - a[2] * b[1],
          a[2] * b[0] - a[0] * b[2],
          a[0] * b[1] - a[1] * b[0]
        ]
      end

      # Creates an array of evenly spaced values between start and stop.
      # @param start [Numeric] The starting value of the sequence
      # @param stop [Numeric] The end value of the sequence
      # @param num [Integer] Number of samples to generate. Default is 50
      # @param endpoint [Boolean] If true, stop is the last sample. Otherwise,
      #   it is not included. Default is true
      # @return [Array<Numeric>] Array of evenly spaced values
      # @raise [ArgumentError] If num is less than 1
      def linspace(start, stop, num = 50, endpoint = true)
        raise ArgumentError, "Number of samples must be at least 1" if num < 1
        return [start] if num == 1

        step = if endpoint
          (stop - start) / (num - 1).to_f
        else
          (stop - start) / num.to_f
        end

        result = Array.new(num)
        current = start

        (num - 1).times do |i|
          result[i] = current
          current += step
        end

        result[num - 1] = endpoint ? stop : current
        result
      end
    end
  end
end
