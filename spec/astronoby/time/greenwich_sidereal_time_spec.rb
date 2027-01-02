# frozen_string_literal: true

RSpec.describe Astronoby::GreenwichSiderealTime do
  describe "::from_utc" do
    context "when type is :mean (default)" do
      # Source:
      #  Title: Practical Astronomy with your Calculator or Spreadsheet
      #  Authors: Peter Duffett-Smith and Jonathan Zwart
      #  Edition: Cambridge University Press
      #  Chapter: 12 - Conversion of UT to Greenwich sidereal time (GST)
      it "computes the GMST for 1980-04-22" do
        utc = Time.utc(1980, 4, 22, 14, 36, 51.67)

        gmst = described_class.from_utc(utc)
        minute = (gmst.time - gmst.time.to_i) * 60
        second = (minute - minute.to_i) * 60

        expect(gmst.time.to_i).to eq(4)
        expect(minute.to_i).to eq(40)
        expect(second.ceil(4)).to eq(5.5945)
        expect(gmst.type).to eq(:mean)
        expect(gmst).to be_mean
        expect(gmst).not_to be_apparent
        # Skyfield: 4h 40m 5.5947s
      end

      # Source:
      #  Title: Astronomical Algorithms
      #  Author: Jean Meeus
      #  Edition: 2nd edition
      #  Chapter: 12 - Sidereal Time at Greenwich
      it "computes the GMST for 1987-04-10" do
        utc = Time.utc(1987, 4, 10, 0, 0, 0)

        gmst = described_class.from_utc(utc)
        minute = (gmst.time - gmst.time.to_i) * 60
        second = (minute - minute.to_i) * 60

        expect(gmst.time.to_i).to eq(13)
        expect(minute.to_i).to eq(10)
        expect(second.ceil(4)).to eq(46.0783)
        expect(gmst.type).to eq(:mean)
        # Skyfield: 13h 10m 46.0782s
      end

      # Source:
      #  Title: Calculs astronomiques à l'usage des amateurs
      #  Author: Jean Meeus
      #  Edition: Société Astronomique de France
      #  Chapter: 7 - Temps Sidéral à Greenwich
      it "computes the GMST for 2014-04-10" do
        utc = Time.utc(2014, 4, 10, 19, 21, 0)

        gmst = described_class.from_utc(utc)
        minute = (gmst.time - gmst.time.to_i) * 60
        second = (minute - minute.to_i) * 60

        expect(gmst.time.to_i).to eq(8)
        expect(minute.to_i).to eq(36)
        expect(second.ceil(4)).to eq(45.9087)
        expect(gmst.type).to eq(:mean)
        # Skyfield: 8h 36m 45.9086s
      end

      it "gives the same GMST and date for a time in another time zone" do
        utc = Time.utc(2025, 3, 1, 1, 0, 0)

        gmst = described_class.from_utc(utc.getlocal("-10:00"))

        expect(gmst.time).to eq(described_class.from_utc(utc).time)
        expect(gmst.date).to eq(Date.new(2025, 3, 1))
      end

      context "when the date is outside the IERS EOP data range" do
        it "falls back to the polynomial formula" do
          utc = Time.utc(1962, 7, 24, 0, 0, 0)

          gmst = described_class.from_utc(utc)

          expect(gmst.time.to_i).to eq(20)
          expect(gmst.type).to eq(:mean)
        end

        it "gives the same GMST for a time in another time zone" do
          utc = Time.utc(2035, 3, 1, 1, 0, 0)

          gmst = described_class.from_utc(utc.getlocal("+10:00"))

          expect(gmst.time).to eq(described_class.from_utc(utc).time)
        end

        it "stays under 24 hours" do
          utc = Time.utc(2035, 9, 21, 23, 59, 30)

          gmst = described_class.from_utc(utc)

          expect(gmst.time).to be_between(0, 0.1)
        end

        it "does not step at the end of the IERS EOP data" do
          modified_julian_date_epoch = Time.utc(1858, 11, 17)
          last_entry = modified_julian_date_epoch +
            IERS::Data.eop_entries.last.mjd * 86400

          last_covered = described_class.from_utc(last_entry).time
          first_uncovered = described_class.from_utc(last_entry + 1).time

          sidereal_seconds = ((first_uncovered - last_covered) % 24) * 3600
          expect(sidereal_seconds).to be_within(0.01).of(1.0027)
        end
      end
    end

    context "when type is :apparent" do
      it "computes the GAST for 1987-04-10" do
        utc = Time.utc(1987, 4, 10, 0, 0, 0)

        gast = described_class.from_utc(utc, type: :apparent)
        minute = (gast.time - gast.time.to_i) * 60
        second = (minute - minute.to_i) * 60

        expect(gast.time.to_i).to eq(13)
        expect(minute.to_i).to eq(10)
        expect(second.ceil(4)).to eq(45.8471)
        expect(gast.type).to eq(:apparent)
        # Skyfield: 13h 10m 45.8470s
      end

      it "computes the GAST for 2014-04-10" do
        utc = Time.utc(2014, 4, 10, 19, 21, 0)

        gast = described_class.from_utc(utc, type: :apparent)
        minute = (gast.time - gast.time.to_i) * 60
        second = (minute - minute.to_i) * 60

        expect(gast.time.to_i).to eq(8)
        expect(minute.to_i).to eq(36)
        expect(second.ceil(4)).to eq(46.3934)
        expect(gast.type).to eq(:apparent)
        # Skyfield: 8h 36m 46.3933s
      end

      # ERFA gst06a, with UT1 from the same IERS series
      {
        Time.utc(1980, 3, 1, 6) => 16.613273959008186,
        Time.utc(2025, 6, 15, 12) => 5.601658541772879
      }.each do |utc, expected|
        it "matches ERFA with the IAU 2006/2000A nutation on #{utc}" do
          Astronoby.configuration.nutation_model = :iau2006a
          tolerance = Astronoby::Angle.from_degree_arcseconds(0.00001).hours

          gast = described_class.from_utc(utc, type: :apparent)

          expect(gast.time).to be_within(tolerance).of(expected)
        ensure
          Astronoby.configuration.nutation_model = :iau2000b
        end
      end
    end

    context "with invalid type" do
      it "raises an error" do
        utc = Time.utc(2014, 4, 10, 19, 21, 0)

        expect { described_class.from_utc(utc, type: :invalid) }
          .to raise_error(
            ArgumentError,
            "Invalid type: invalid. Must be one of [:mean, :apparent]"
          )
      end
    end
  end

  describe "caching" do
    it "returns the same GMST from the cache when enabled" do
      Astronoby.configuration.cache_enabled = true
      utc = Time.utc(2025, 5, 26, 10, 0, 0)

      first = described_class.from_utc(utc)
      second = described_class.from_utc(utc)

      expect(second).to equal(first)
    end

    it "returns the same GAST from the cache when enabled" do
      Astronoby.configuration.cache_enabled = true
      utc = Time.utc(2025, 5, 26, 10, 0, 0)

      first = described_class.from_utc(utc, type: :apparent)
      second = described_class.from_utc(utc, type: :apparent)

      expect(second).to equal(first)
    end

    it "does not share a GMST entry between two instants a fraction of a second apart" do
      Astronoby.configuration.cache_enabled = true
      utc = Time.utc(2025, 5, 26, 10, 0, 0)

      first = described_class.from_utc(utc)
      second = described_class.from_utc(utc + 0.1)

      expect(second.time).not_to eq(first.time)
    end

    it "does not share a GAST entry between two instants a fraction of a second apart" do
      Astronoby.configuration.cache_enabled = true
      utc = Time.utc(2025, 5, 26, 10, 0, 0)

      first = described_class.from_utc(utc, type: :apparent)
      second = described_class.from_utc(utc + 0.1, type: :apparent)

      expect(second.time).not_to eq(first.time)
    end

    it "gives the same values with and without the cache" do
      utc = Time.utc(2025, 5, 26, 10, 0, 0)
      without_cache = described_class.from_utc(utc, type: :apparent)

      Astronoby.configuration.cache_enabled = true
      with_cache = described_class.from_utc(utc, type: :apparent)

      expect(with_cache.time).to eq(without_cache.time)
    end

    it "does not cache anything when disabled" do
      utc = Time.utc(2025, 5, 26, 10, 0, 0)

      described_class.from_utc(utc, type: :apparent)

      expect(Astronoby::Cache.instance.size).to eq(0)
    end
  end

  describe "#to_utc" do
    context "for mean sidereal time" do
      # Source:
      #  Title: Practical Astronomy with your Calculator or Spreadsheet
      #  Authors: Peter Duffett-Smith and Jonathan Zwart
      #  Edition: Cambridge University Press
      #  Chapter: 13 - Conversion of GST to UT
      it "returns the universal coordinates time for 1980-04-22" do
        date = Date.new(1980, 4, 22)
        time = 4 + 40 / 60.0 + 5.23 / 3600.0
        gst = described_class.new(date: date, time: time, type: :mean)

        utc = gst.to_utc

        expect(utc).to eq Time.utc(1980, 4, 22, 14, 36, 52)
      end
    end

    context "for apparent sidereal time" do
      it "raises an error" do
        date = Date.new(1980, 4, 22)
        time = 4

        gast = described_class.new(date: date, time: time, type: :apparent)

        expect { gast.to_utc }
          .to raise_error(
            NotImplementedError,
            "UTC conversion only supported for mean sidereal time"
          )
      end
    end
  end
end
