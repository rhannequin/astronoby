# frozen_string_literal: true

RSpec.describe Astronoby::Instant do
  describe ".new / .from_terrestrial_time" do
    it "creates an instance of Astronoby::Instant" do
      instant = described_class.new(2451545.0)

      expect(instant).to be_a(Astronoby::Instant)
    end

    it "creates an instance from a terrestrial time" do
      terrestrial_time = 2451545.0

      instant = described_class.new(terrestrial_time)

      expect(instant.terrestrial_time).to eq(terrestrial_time)
    end

    context "when the argument is not a Numeric" do
      it "raises an ArgumentError" do
        expect {
          described_class.new("2451545.0")
        }.to raise_error(
          Astronoby::UnsupportedFormatError,
          "terrestrial_time must be a Numeric"
        )
      end
    end
  end

  describe ".from" do
    it "returns an instant as it is" do
      instant = described_class.from_terrestrial_time(2451545.0)

      expect(described_class.from(instant)).to be(instant)
    end

    it "converts a Time" do
      time = Time.utc(2025, 10, 1, 12)

      expect(described_class.from(time)).to eq(described_class.from_time(time))
    end

    it "raises for anything else" do
      expect { described_class.from(Date.new(2025, 10, 1)) }.to raise_error(
        Astronoby::UnsupportedFormatError,
        "Expected an Astronoby::Instant or a Time, got #<Date: 2025-10-01 ((2460950j,0s,0n),+0s,2299161j)>"
      )
    end
  end

  describe ".from_time" do
    it "creates an instance of Astronoby::Instant" do
      instant = described_class.from_time(Time.now)

      expect(instant).to be_a(Astronoby::Instant)
    end

    it "leaves the Time it is given as it is" do
      time = Time.new(2025, 1, 1, 12, 0, 0, "+02:00").freeze

      instant = described_class.from_time(time)

      expect(instant.to_time).to eq(Time.utc(2025, 1, 1, 10))
      expect(time.utc_offset).to eq(7200)
    end

    it "adds TT - UTC, 32.184 seconds plus the leap seconds" do
      time = Time.utc(2025, 1, 1)

      instant = described_class.from_time(time)

      expect(instant.terrestrial_time.to_f).to eq(2460676.500800741)
      # Skyfield: 2460676.500800740905106
    end

    it "does not take UTC for UT1" do
      time = Time.utc(2005, 10, 3, 23, 31, 12)

      instant = described_class.from_time(time)

      expect((instant.terrestrial_time - time.to_datetime.ajd) * 86400)
        .to eq(Rational("64.184"))
      # IMCCE: 64.184 s, 32 leap seconds
    end

    it "adds delta-t = TT - UT1 before 1961, when UTC did not run yet" do
      time = Time.utc(1950, 1, 1)

      instant = described_class.from_time(time)

      expect(((instant.terrestrial_time - time.to_datetime.ajd) * 86400).to_f)
        .to eq(Astronoby::DeltaT.at(time))
    end

    it "handles time zones" do
      time = Time.new(2025, 1, 1, 0, 0, 0, "-05:00")

      instant = described_class.from_time(time)

      expect(instant.terrestrial_time.to_f).to eq(2460676.709134074)
      # Skyfield: 2460676.709134073927999
    end
  end

  describe ".from_utc_julian_date" do
    it "creates an instance of Astronoby::Instant" do
      instant = described_class.from_utc_julian_date(2451545.0)

      expect(instant).to be_a(Astronoby::Instant)
    end

    it "adds TT - UTC, 32.184 seconds plus the leap seconds" do
      time = Time.utc(2025, 1, 1)
      julian_date = Astronoby::JulianDate.from_time(time)

      instant = described_class.from_utc_julian_date(julian_date)

      expect(instant.terrestrial_time.to_f).to eq(2460676.500800741)
      # Skyfield: 2460676.500800740905106
    end

    it "raises an error when the Julian Date is not numeric" do
      expect { described_class.from_utc_julian_date("2460676.5") }
        .to raise_error(Astronoby::IncompatibleArgumentsError)
    end
  end

  describe "#diff" do
    it "returns the difference between two instances" do
      instant1 = described_class.new(2451545.0)
      instant2 = described_class.new(2451546.0)

      expect(instant1.diff(instant2)).to eq(-1.0)
    end
  end

  describe "#tai" do
    it "returns the International Atomic Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.tai.to_f).to eq(2460676.5004282407)
      # Skyfield: 2460676.500428240746260
    end

    it "sits exactly 32.184 seconds behind Terrestrial Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      offset = Rational(32_184, 1000) /
        Astronoby::Constants::SECONDS_PER_DAY.to_i

      expect(instant.tai).to eq(instant.tt.to_r - offset)
    end
  end

  describe "#tdb" do
    it "returns the Barycentric Dynamical Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.tdb.to_f).to eq(2460676.5008007395)
    end

    it "differs from Terrestrial Time by the relativistic correction" do
      instant = described_class.from_terrestrial_time(2460796)

      microseconds = ((instant.tdb - instant.tt) *
        Astronoby::Constants::SECONDS_PER_DAY * 1e6).to_f

      expect(microseconds).to be_within(0.000001).of(1471.088181)
      # ERFA eraDtdb(2460796.0, 0.0, 0, 0, 0, 0): +1471.088181 us
    end

    it "is read as a Rational, which a Float Julian Date cannot hold" do
      instant = described_class.from_terrestrial_time(2460796)

      expect(instant.tdb).to be_a(Rational)
    end
  end

  describe "#tdb_parts" do
    it "splits TDB in a whole Julian Date and a fraction, within a nanosecond" do
      instant = described_class.from_time(Time.utc(2025, 5, 1, 13, 27, 41))

      whole, fraction = instant.tdb_parts
      difference = (whole.to_r + fraction.to_r - instant.tdb) *
        Astronoby::Constants::SECONDS_PER_DAY.to_i

      expect(whole).to eq(whole.floor)
      expect(difference.abs).to be < 1e-9
    end
  end

  describe "#retarded_by" do
    it "reads the ephemeris the given seconds earlier in TDB" do
      instant = described_class.from_time(Time.utc(2025, 5, 1, 13, 27, 41))

      retarded = instant.retarded_by(1.25)
      difference = (
        instant.tdb_parts.sum(&:to_r) - retarded.tdb_parts.sum(&:to_r)
      ) * Astronoby::Constants::SECONDS_PER_DAY.to_i

      expect(difference).to be_within(1e-9).of(1.25)
    end

    it "keeps the instant unchanged for no delay" do
      instant = described_class.from_time(Time.utc(2025, 5, 1))

      expect(instant.retarded_by(0.0).tdb_parts).to eq(instant.tdb_parts)
    end
  end

  describe "#utc_offset" do
    it "returns the difference between the instance and the UTC time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.utc_offset).to eq(Rational("69.184") / 86400)
      # 32.184 s + 37 leap seconds
    end

    it "is exact when Terrestrial Time is a Float" do
      instant = described_class.from_terrestrial_time(2460796.0)

      expect(instant.utc_offset).to eq(Rational("69.184") / 86400)
    end

    it "returns delta-t before 1961, when UTC did not run yet" do
      time = Time.utc(1950, 1, 1)
      instant = described_class.from_time(time)

      expect((instant.utc_offset * 86400).to_f)
        .to eq(Astronoby::DeltaT.at(time))
    end
  end

  describe "#gmst" do
    it "returns the Greenwich Mean Sidereal Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.gmst).to eq(6.726649748028655)
      # Skyfield: 6.726649735919012
    end
  end

  describe "#gast" do
    it "returns the Greenwich Apparent Sidereal Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.gast).to eq(6.726653114097855)
      # Skyfield: 6.726653092855316
    end
  end

  describe "#lmst" do
    it "returns the Local Mean Sidereal Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))
      longitude = Astronoby::Angle.from_degrees(-74.0060)
      expect(instant.lmst(longitude: longitude)).to eq(1.7929164146953216)
      # Skyfield: 1.792916402585679
    end
  end

  describe "#last" do
    it "returns the Local Apparent Sidereal Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))
      longitude = Astronoby::Angle.from_degrees(-74.0060)

      expect(instant.last(longitude: longitude)).to eq(1.7929197807645219)
      # Skyfield: 1.792919759521983
    end
  end

  describe "#delta_t" do
    it "returns the difference delta-t = TT - UT" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant.delta_t).to eq(69.13767770353195)
      # USNO deltat.data: 69.1377
      # Skyfield: 69.138
    end
  end

  describe "#to_datetime" do
    it "returns a DateTime instance" do
      instant = described_class.new(2451545.0)

      expect(instant.to_datetime).to be_a(DateTime)
    end

    it "returns the correct DateTime" do
      instant = described_class.from_time(Time.utc(2025, 1, 1, 12, 0, 0))

      expect(instant.to_datetime).to eq(DateTime.new(2025, 1, 1, 12, 0, 0))
    end
  end

  describe "#to_date" do
    it "returns a Date instance" do
      instant = described_class.new(2451545.0)

      expect(instant.to_date).to be_a(Date)
    end

    it "returns the correct Date" do
      instant = described_class.from_time(Time.utc(2025, 1, 1, 12, 0, 0))

      expect(instant.to_date).to eq(Date.new(2025, 1, 1))
    end
  end

  describe "#to_time" do
    it "returns a Time instance" do
      instant = described_class.new(2451545.0)

      expect(instant.to_time).to be_a(Time)
    end

    it "returns the correct Time" do
      instant = described_class.from_time(Time.utc(2025, 1, 1, 12, 0, 0))

      expect(instant.to_time).to eq(Time.utc(2025, 1, 1, 12, 0, 0))
    end

    it "subtracts TT - UTC from Terrestrial Time" do
      instant = described_class.from_terrestrial_time(2453647.5r)

      expect(instant.to_time).to eq(Time.utc(2005, 10, 3, 23, 58, 55.816r))
    end

    it "returns the same Time before 1961, when UTC did not run yet" do
      time = Time.utc(1950, 1, 1, 12, 0, 0)
      instant = described_class.from_time(time)

      expect(instant.to_time).to eq(time)
    end

    it "returns the same Time on either side of a leap second" do
      before = Time.utc(2016, 12, 31, 23, 59, 59.5r)
      after = Time.utc(2017, 1, 1, 0, 0, 0.5r)

      before_instant = described_class.from_time(before)
      after_instant = described_class.from_time(after)

      expect(before_instant.to_time).to eq(before)
      expect(after_instant.to_time).to eq(after)
      expect(after_instant.terrestrial_time - before_instant.terrestrial_time)
        .to eq(Rational(2, 86400))
    end

    it "returns the same Time while UTC drifted, before 1972" do
      time = Time.utc(1966, 6, 1, 6, 0, 0)
      instant = described_class.from_time(time)

      expect(instant.to_time).to be_within(1e-9).of(time)
    end

    it "does not move a Float instant over a leap second midnight" do
      time = Time.utc(2016, 12, 31, 23, 59, 59.99999r)
      terrestrial_time = described_class.from_time(time).terrestrial_time.to_f
      instant = described_class.from_terrestrial_time(terrestrial_time)

      expect(instant.to_time).to be_within(0.0001).of(time)
    end

    it "returns the first UTC instant for a TT that no UTC time maps to" do
      terrestrial_time = Rational("2437300.5") + Rational("33.6") / 86400
      instant = described_class.from_terrestrial_time(terrestrial_time)

      expect(instant.to_time).to eq(Time.utc(1961, 1, 1))
    end
  end

  describe "equivalence (#==)" do
    it "returns true when the instant is equivalent" do
      instant1 = described_class.from_time(Time.utc(2025, 1, 1))
      instant2 = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant1).to eq instant2
    end

    it "returns false when the instant is not equivalent" do
      instant1 = described_class.from_time(Time.utc(2025, 1, 1))
      instant2 = described_class.from_time(Time.utc(2024, 1, 1))

      expect(instant1).not_to eq instant2
    end
  end

  describe "hash equality" do
    it "finds an instant built from an integer with one built from a float" do
      map = {described_class.from_terrestrial_time(2460796) => :instant}

      expect(map[described_class.from_terrestrial_time(2460796.0)])
        .to eq :instant
    end

    it "makes an instant foundable as a Hash key" do
      instant1 = described_class.from_time(Time.utc(2025, 1, 1))
      instant1_bis = described_class.from_time(Time.utc(2025, 1, 1))
      map = {instant1 => :instant}

      expect(map[instant1_bis]).to eq :instant
    end

    it "makes an instant foundable in a Set" do
      instant1 = described_class.from_time(Time.utc(2025, 1, 1))
      instant1_bis = described_class.from_time(Time.utc(2025, 1, 1))
      set = Set.new([instant1])

      expect(set.include?(instant1_bis)).to be true
    end
  end

  describe "comparison" do
    it "handles comparison of angles" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))
      same_instant = described_class.from_time(Time.utc(2025, 1, 1))
      future_instant = described_class.from_time(Time.utc(2025, 1, 2))
      past_instant = described_class.from_time(Time.utc(2024, 12, 31))

      expect(instant == same_instant).to be true
      expect(instant != same_instant).to be false
      expect(instant > same_instant).to be false
      expect(instant >= same_instant).to be true
      expect(instant < same_instant).to be false
      expect(instant <= same_instant).to be true

      expect(instant < future_instant).to be true
      expect(instant == future_instant).to be false
      expect(instant != future_instant).to be true
      expect(instant > future_instant).to be false

      expect(instant < past_instant).to be false
      expect(instant == past_instant).to be false
      expect(instant != past_instant).to be true
      expect(instant > past_instant).to be true
    end

    it "doesn't support comparison of angles with other types" do
      instant = described_class.from_time(Time.utc(2025, 1, 1))

      expect(instant <=> 10).to be_nil
    end
  end
end
