# frozen_string_literal: true

RSpec.describe Astronoby::GreatestElongationCalculator do
  include TestEphemHelper

  describe "#greatest_elongation_events_between" do
    it "accepts instants" do
      calculator = described_class.new(body: Astronoby::Venus, ephem: test_ephem)

      from_instants = calculator.greatest_elongation_events_between(
        Astronoby::Instant.from_time(Time.utc(2025, 1, 1)),
        Astronoby::Instant.from_time(Time.utc(2025, 2, 1))
      )
      from_times = calculator.greatest_elongation_events_between(
        Time.utc(2025, 1, 1),
        Time.utc(2025, 2, 1)
      )

      expect(from_instants.map(&:instant)).to eq(from_times.map(&:instant))
    end

    it "searches up to the end of the ephemeris" do
      ephem = Astronoby::Ephem.new(test_ephem_inpop_full)
      calculator = described_class.new(body: Astronoby::Mercury, ephem: ephem)
      coverage_end = ephem.coverage.last

      events = calculator.greatest_elongation_events_between(
        Astronoby::Instant.from_terrestrial_time(coverage_end - 40),
        Astronoby::Instant.from_terrestrial_time(coverage_end)
      )

      expect(events.map { _1.instant.to_time.to_date })
        .to eq([Date.new(2102, 5, 28)])
    end

    it "finds Venus' 2025 morning and evening elongations" do
      ephem = test_ephem_inpop_2000_2050
      calculator = described_class.new(body: Astronoby::Venus, ephem: ephem)

      events = calculator.greatest_elongation_events_between(
        Time.utc(2025, 1, 1),
        Time.utc(2026, 1, 1)
      )

      expect(events.size).to eq(2)

      expect(events.first).to be_a(Astronoby::GreatestElongation)
      expect(events.first).to be_eastern
      expect(events.first.instant.to_time.round)
        .to eq(Time.utc(2025, 1, 10, 5, 1, 19))
      # IMCCE: 2025-01-10T05:01:19.0Z
      expect(events.first.angle.degrees.round(6)).to eq(47.166842)
      # IMCCE: 47.166842°

      expect(events.last).to be_western
      expect(events.last.instant.to_time.round)
        .to eq(Time.utc(2025, 6, 1, 3, 28, 39))
      # IMCCE: 2025-06-01T03:28:38.9Z
      expect(events.last.angle.degrees.round(6)).to eq(45.884625)
      # IMCCE: 45.884625°
    end

    it "finds Mercury's six 2025 greatest elongations, alternating sides" do
      ephem = test_ephem_inpop_2000_2050
      calculator = described_class.new(body: Astronoby::Mercury, ephem: ephem)

      events = calculator.greatest_elongation_events_between(
        Time.utc(2025, 1, 1),
        Time.utc(2026, 1, 1)
      )

      expect(
        events.map { |event| [event.instant.to_time.round, event.direction] }
      ).to eq(
        [
          [Time.utc(2025, 3, 8, 6, 9, 18), :eastern],
          [Time.utc(2025, 4, 21, 18, 49, 8), :western],
          [Time.utc(2025, 7, 4, 4, 38, 47), :eastern],
          [Time.utc(2025, 8, 19, 9, 48, 6), :western],
          [Time.utc(2025, 10, 29, 22, 2, 13), :eastern],
          [Time.utc(2025, 12, 7, 21, 2, 54), :western]
        ]
      )
      # IMCCE: 2025-03-08T06:09:18.5Z, 2025-04-21T18:49:07.8Z,
      #   2025-07-04T04:38:46.7Z, 2025-08-19T09:48:06.0Z,
      #   2025-10-29T22:02:13.2Z, 2025-12-07T21:02:53.8Z

      expect(events.map { |event| event.angle.degrees.round(6) }).to eq(
        [18.247792, 27.390859, 25.933044, 18.583737, 23.882251, 20.729832]
      )
      # IMCCE: the same angles
    end
  end
end
