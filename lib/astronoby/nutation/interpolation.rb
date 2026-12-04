# frozen_string_literal: true

module Astronoby
  class Nutation
    # The IAU 2006/2000A nutation interpolated between dates half a day apart,
    # with a Lagrange polynomial on 8 nodes. Between 1900 and 2100 it stays
    # within 0.1 microarcseconds of the full series.
    #
    # A node costs as much as the full series, so the nodes around a date are
    # only evaluated when a single one is missing, or once 8 dates have been
    # read within 8 nodes. Until then, the full series is used. Dates read once
    # or far apart cost as much as the full series, and dates read close
    # together, as in a search or a time series, are interpolated.
    #
    # The nodes and the counts of dates read are kept in Hashes shared by the
    # process, each emptied when it holds 8,192 entries. A date can then give
    # slightly different angles from one process to another, depending on the
    # dates read before it, see {Nutation.reset}.
    module Interpolation
      SPACING = 0.5

      OFFSETS = (-3..4).to_a.freeze

      DENOMINATORS = OFFSETS.map do |offset|
        (OFFSETS - [offset]).reduce(1.0) do |product, other|
          product * (offset - other)
        end
      end.freeze

      MAXIMUM_SIZE = 8_192

      SPAN_SHIFT = 3

      READS_BEFORE_EVALUATING = 8

      @nodes = {}
      @reads = {}

      class << self
        # @param julian_date [Float] the Julian Date in TT, in days
        # @return [Array(Float, Float)] the nutation in longitude and in
        #   obliquity, in radians
        def angles(julian_date)
          if julian_date.finite? && worth_interpolating?(julian_date)
            interpolate(julian_date)
          else
            IAU2006A.angles(julian_date)
          end
        end

        # @return [void]
        def reset
          @nodes.clear
          @reads.clear
        end

        private

        def worth_interpolating?(julian_date)
          index = (julian_date / SPACING).floor
          missing = 0
          OFFSETS.each do |offset|
            missing += 1 unless @nodes.key?(index + offset)
          end
          return true if missing <= 1

          span = index >> SPAN_SHIFT
          reads = @reads.fetch(span, 0) + 1
          return true if reads >= READS_BEFORE_EVALUATING

          @reads.clear if @reads.size >= MAXIMUM_SIZE
          @reads[span] = reads
          false
        end

        # The weight of each node is the product of the distances to the
        # other nodes, built from the products before and after it.
        def interpolate(julian_date)
          position = julian_date / SPACING
          index = position.floor
          x = position - index

          before1 = x + 3
          before2 = before1 * (x + 2)
          before3 = before2 * (x + 1)
          before4 = before3 * x
          before5 = before4 * (x - 1)
          before6 = before5 * (x - 2)
          before7 = before6 * (x - 3)

          after = x - 4
          dpsi, deps = weigh(index + 4, before7 / DENOMINATORS[7], 0.0, 0.0)
          dpsi, deps = weigh(
            index + 3, before6 * after / DENOMINATORS[6], dpsi, deps
          )
          after *= x - 3
          dpsi, deps = weigh(
            index + 2, before5 * after / DENOMINATORS[5], dpsi, deps
          )
          after *= x - 2
          dpsi, deps = weigh(
            index + 1, before4 * after / DENOMINATORS[4], dpsi, deps
          )
          after *= x - 1
          dpsi, deps = weigh(
            index, before3 * after / DENOMINATORS[3], dpsi, deps
          )
          after *= x
          dpsi, deps = weigh(
            index - 1, before2 * after / DENOMINATORS[2], dpsi, deps
          )
          after *= x + 1
          dpsi, deps = weigh(
            index - 2, before1 * after / DENOMINATORS[1], dpsi, deps
          )
          after *= x + 2
          weigh(index - 3, after / DENOMINATORS[0], dpsi, deps)
        end

        def weigh(index, weight, dpsi, deps)
          node = @nodes.fetch(index) do
            @nodes.clear if @nodes.size >= MAXIMUM_SIZE
            @nodes[index] = IAU2006A.angles(index * SPACING)
          end
          [dpsi + node[0] * weight, deps + node[1] * weight]
        end
      end
    end
  end
end
