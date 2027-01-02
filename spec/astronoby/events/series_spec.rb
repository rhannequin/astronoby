# frozen_string_literal: true

RSpec.describe Astronoby::Events::Series do
  def instant_at(time)
    Astronoby::Instant.from_time(time)
  end

  describe "#between" do
    it "returns the events in the range, ends included, sorted by time" do
      events = [
        instant_at(Time.utc(2025, 10, 3)),
        instant_at(Time.utc(2025, 10, 1)),
        instant_at(Time.utc(2025, 10, 5))
      ]
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        events
      end

      found = series.between(Time.utc(2025, 10, 1), instant_at(Time.utc(2025, 10, 3)))

      expect(found).to eq([events[1], events[0]])
    end

    it "covers whole civil days when given dates" do
      events = [
        instant_at(Time.utc(2025, 9, 30, 21, 59)),
        instant_at(Time.utc(2025, 9, 30, 22)),
        instant_at(Time.utc(2025, 10, 2, 21, 59)),
        instant_at(Time.utc(2025, 10, 2, 22))
      ]
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        events
      end

      found = series.between(
        Date.new(2025, 10, 1),
        Date.new(2025, 10, 2),
        utc_offset: "+02:00"
      )

      expect(found).to eq(events[1..2])
    end

    it "starts at midnight of a start date and includes an end time" do
      events = [
        instant_at(Time.utc(2025, 9, 30, 23, 59)),
        instant_at(Time.utc(2025, 10, 1)),
        instant_at(Time.utc(2025, 10, 1, 12))
      ]
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        events
      end

      found = series.between(Date.new(2025, 10, 1), Time.utc(2025, 10, 1, 12))

      expect(found).to eq(events[1..2])
    end

    it "includes a start time and ends at the next midnight of an end date" do
      events = [
        instant_at(Time.utc(2025, 10, 1, 11, 59)),
        instant_at(Time.utc(2025, 10, 1, 12)),
        instant_at(Time.utc(2025, 10, 1, 23, 59)),
        instant_at(Time.utc(2025, 10, 2))
      ]
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        events
      end

      found = series.between(Time.utc(2025, 10, 1, 12), Date.new(2025, 10, 1))

      expect(found).to eq(events[1..2])
    end

    it "searches only the part of the range the ephemeris covers" do
      start = instant_at(Time.utc(2025, 10, 1))
      searched = []
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt + 1, start.tt + 2]
      ) do |window_start, window_end|
        searched << [window_start.tt, window_end.tt]
        []
      end

      series.between(start, Time.utc(2025, 10, 5))

      expect(searched).to eq([[start.tt + 1, start.tt + 2]])
    end

    it "raises for a range that ends before the ephemeris starts" do
      start = instant_at(Time.utc(2025, 10, 1))
      finish = instant_at(Time.utc(2025, 10, 5))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [finish.tt + 1, finish.tt + 10]
      ) { [] }

      expect { series.between(start, finish) }
        .to raise_error(::Ephem::OutOfRangeError, /starts after 2025-10-05/) { |error|
          expect(error.out_of_range_times).to eq([start.tt, finish.tt])
        }
    end

    it "raises for a range that starts after the ephemeris ends" do
      start = instant_at(Time.utc(2025, 10, 1))
      finish = instant_at(Time.utc(2025, 10, 5))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt - 10, start.tt - 1]
      ) { [] }

      expect { series.between(start, finish) }
        .to raise_error(::Ephem::OutOfRangeError, /ends before 2025-10-01/) { |error|
          expect(error.out_of_range_times).to eq([start.tt, finish.tt])
        }
    end

    it "raises for a range that ends before it starts" do
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) { [] }

      expect { series.between(Time.utc(2025, 10, 5), Time.utc(2025, 10, 1)) }
        .to raise_error(
          Astronoby::IncompatibleArgumentsError,
          "The end of the range must not be before its start"
        )
    end

    it "raises for an end that is neither an Instant, a Time nor a Date" do
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) { [] }

      expect { series.between(Date.new(2025, 10, 1), "2025-10-02") }.to raise_error(
        Astronoby::UnsupportedFormatError,
        "Expected an Astronoby::Instant, a Time or a Date, got \"2025-10-02\""
      )
    end
  end

  describe "#on" do
    it "leaves out an event found just before midnight" do
      midnight = instant_at(Time.utc(2025, 10, 1))
      just_before = Astronoby::Instant.from_terrestrial_time(midnight.tt - 0.005 / 86400)
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        [just_before]
      end

      expect(series.on(Date.new(2025, 10, 1))).to be_empty
      expect(series.on(Date.new(2025, 9, 30))).to eq([just_before])
    end

    it "returns the events of the civil day in the given offset" do
      events = [
        instant_at(Time.utc(2025, 9, 30, 21, 59)),
        instant_at(Time.utc(2025, 9, 30, 22)),
        instant_at(Time.utc(2025, 10, 1, 21, 59)),
        instant_at(Time.utc(2025, 10, 1, 22))
      ]
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do
        events
      end

      found = series.on(Date.new(2025, 10, 1), utc_offset: "+02:00")

      expect(found).to eq(events[1..2])
    end

    it "raises for a day the ephemeris does not cover" do
      midnight = instant_at(Time.utc(2025, 10, 1))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [midnight.tt - 10, midnight.tt - 1]
      ) { [] }

      expect { series.on(Date.new(2025, 10, 1)) }
        .to raise_error(::Ephem::OutOfRangeError, /ends before 2025-10-01/)
    end

    it "raises for a day that is not a Date" do
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) { [] }

      expect { series.on(Time.utc(2025, 10, 1)) }
        .to raise_error(Astronoby::UnsupportedFormatError, "Expected a Date, got 2025-10-01 00:00:00 UTC")
    end
  end

  describe "#from" do
    it "searches one window at a time, only as far as asked" do
      windows = []
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do |start, finish|
        windows << [start, finish]
        [Astronoby::Instant.from_terrestrial_time(finish.tt - 0.5)]
      end
      start = instant_at(Time.utc(2025, 10, 1))

      found = series.from(start).first(2)

      expect(found.map(&:tt)).to eq([start.tt + 0.5, start.tt + 1.5])
      expect(windows.size).to eq(2)
    end

    it "starts a second before midnight of a date in the given offset" do
      starts = []
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do |start, _|
        starts << start
        []
      end

      series.from(Date.new(2025, 10, 1), utc_offset: "+02:00").first

      expect(starts.first.tt)
        .to be_within(1e-9).of(instant_at(Time.utc(2025, 9, 30, 21, 59, 59)).tt)
    end

    it "doubles a shorter first window up to the window" do
      windows = []
      padding = 1.0 / Astronoby::Constants::SECONDS_PER_DAY
      series = described_class.new(
        window: 1,
        first_window: 0.25,
        horizon: 3,
        time_of: :itself.to_proc
      ) do |window_start, window_end|
        windows << (window_end.tt - window_start.tt - padding).round(6)
        []
      end

      series.from(instant_at(Time.utc(2025, 10, 1))).to_a

      expect(windows).to eq([0.25, 0.5, 1, 1, 0.25])
    end

    it "stops after the horizon" do
      series = described_class.new(window: 1, horizon: 3, time_of: :itself.to_proc) do |start, _|
        [Astronoby::Instant.from_terrestrial_time(start.tt + 0.5)]
      end

      found = series.from(instant_at(Time.utc(2025, 10, 1))).to_a

      expect(found.size).to eq(3)
    end

    it "stops at the end of the ephemeris" do
      start = instant_at(Time.utc(2025, 10, 1))
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do |_, window_end|
        if window_end.tt > start.tt + 2
          raise ::Ephem::OutOfRangeError.new("out", [window_end.tt])
        end

        [Astronoby::Instant.from_terrestrial_time(window_end.tt - 0.5)]
      end

      found = series.from(start).to_a

      expect(found.size).to eq(2)
    end

    it "stops at the last time the ephemeris covers" do
      start = instant_at(Time.utc(2025, 10, 1))
      windows = []
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt - 10, start.tt + 2.5]
      ) do |_, window_end|
        windows << window_end.tt
        []
      end

      series.from(start).to_a

      expect(windows).to eq([start.tt + 1, start.tt + 2, start.tt + 2.5])
    end

    it "raises when the start is after the last time the ephemeris covers" do
      start = instant_at(Time.utc(2025, 10, 1))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt - 10, start.tt - 1]
      ) { [] }

      expect { series.from(start).first }
        .to raise_error(::Ephem::OutOfRangeError) { |error|
          expect(error.out_of_range_times).to eq([start.tt])
        }
    end

    it "raises when the start is before the first time the ephemeris covers" do
      start = instant_at(Time.utc(2025, 10, 1))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt + 1, start.tt + 10]
      ) { [] }

      expect { series.from(start) }
        .to raise_error(::Ephem::OutOfRangeError, /starts after 2025-10-01/) { |error|
          expect(error.out_of_range_times).to eq([start.tt])
        }
    end

    it "finds an event at the start of a window that the search finds slightly earlier" do
      start = instant_at(Time.utc(2025, 10, 1))
      event_tt = start.tt + 1
      series = described_class.new(window: 1, horizon: 3, time_of: :itself.to_proc) do |window_start, window_end|
        found_tt = (window_start.tt < event_tt) ? event_tt : event_tt - 1e-9
        (window_start.tt...window_end.tt).cover?(found_tt) ? [Astronoby::Instant.from_terrestrial_time(found_tt)] : []
      end

      found = series.from(start).to_a

      expect(found.size).to eq(1)
    end

    it "gives an event found twice across a window boundary once" do
      start = instant_at(Time.utc(2025, 10, 1))
      event_tt = start.tt + 1
      series = described_class.new(window: 1, horizon: 3, time_of: :itself.to_proc) do |window_start, _|
        found_tt = (window_start.tt < start.tt + 0.5) ? event_tt - 1e-9 : event_tt + 1e-9
        [Astronoby::Instant.from_terrestrial_time(found_tt)]
      end

      found = series.from(start).to_a

      expect(found.size).to eq(1)
    end

    it "starts each search a little before the window to find an event at its start" do
      start = instant_at(Time.utc(2025, 10, 1))
      searched_from = []
      series = described_class.new(window: 1, horizon: 1, time_of: :itself.to_proc) do |window_start, _|
        searched_from << window_start.tt
        []
      end

      series.from(start).to_a

      expect(searched_from).to eq([start.tt - 1.0 / 86400])
    end

    it "raises with the date when the start is after the last time the ephemeris covers" do
      start = instant_at(Time.utc(2025, 10, 1))
      series = described_class.new(
        window: 1,
        horizon: 10,
        time_of: :itself.to_proc,
        coverage: [start.tt - 10, start.tt - 1]
      ) { [] }

      expect { series.from(start).first }
        .to raise_error(::Ephem::OutOfRangeError, /ends before 2025-10-01/)
    end

    it "raises for a start that is neither an Instant, a Time nor a Date" do
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) { [] }

      expect { series.from("2025-10-01") }.to raise_error(
        Astronoby::UnsupportedFormatError,
        "Expected an Astronoby::Instant, a Time or a Date, got \"2025-10-01\""
      )
    end

    it "raises when the ephemeris does not cover the start" do
      series = described_class.new(window: 1, horizon: 10, time_of: :itself.to_proc) do |start, _|
        raise ::Ephem::OutOfRangeError.new("out", [start.tt])
      end

      expect { series.from(instant_at(Time.utc(2025, 10, 1))).first }
        .to raise_error(::Ephem::OutOfRangeError)
    end
  end
end
