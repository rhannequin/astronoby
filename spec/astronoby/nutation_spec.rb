# frozen_string_literal: true

RSpec.describe Astronoby::Nutation do
  describe "::matrix_for" do
    it "returns a matrix of 3x3" do
      time = Time.utc(2025, 8, 1)
      instant = Astronoby::Instant.from_time(time)

      matrix = described_class.matrix_for(instant)

      expect(matrix.row_size).to eq(3)
      expect(matrix.column_size).to eq(3)
    end
  end

  describe "#nutation_in_longitude" do
    it "returns the right value for 2025-08-01" do
      time = Time.utc(2025, 8, 1)
      instant = Astronoby::Instant.from_time(time)
      nutation = described_class.new(instant: instant)

      nutation_in_longitude = nutation.nutation_in_longitude

      expect(nutation_in_longitude.str(:dms))
        .to eq("+0° 0′ 3.8211″")
      # Skyfield: +0° 0′ 3.8213″
    end

    it "returns the right value for 2050-01-01" do
      time = Time.utc(2050, 1, 1)
      instant = Astronoby::Instant.from_time(time)
      nutation = described_class.new(instant: instant)

      nutation_in_longitude = nutation.nutation_in_longitude

      expect(nutation_in_longitude.str(:dms))
        .to eq("+0° 0′ 15.1714″")
      # Skyfield: +0° 0′ 15.1714″
    end

    context "with cache enabled" do
      it "returns the right value for longitude with acceptable precision" do
        Astronoby.configuration.cache_enabled = true
        time = Time.utc(2025, 5, 26, 10, 0, 0)
        instant = Astronoby::Instant.from_time(time)
        rounding = Astronoby.configuration.cache_precision(:nutation)
        rounded_instant = Astronoby::Instant.from_terrestrial_time(
          instant.tt.round(rounding)
        )
        precision = Astronoby::Angle.from_degree_arcseconds(0.001)

        nutation = described_class.new(instant: instant)
        rounded_nutation = described_class.new(instant: rounded_instant)

        aggregate_failures do
          expect(rounded_nutation.nutation_in_longitude.degrees).to(
            be_within(precision.degrees).of(
              nutation.nutation_in_longitude.degrees
            )
          )
        end
      end
    end
  end

  describe "#nutation_in_obliquity" do
    it "returns the right value for 2025-08-01" do
      time = Time.utc(2025, 8, 1)
      instant = Astronoby::Instant.from_time(time)
      nutation = described_class.new(instant: instant)

      nutation_in_obliquity = nutation.nutation_in_obliquity

      expect(nutation_in_obliquity.str(:dms))
        .to eq("+0° 0′ 8.9109″")
      # Skyfield: +0° 0′ 8.9108″
    end

    it "returns the right value for 2050-01-01" do
      time = Time.utc(2050, 1, 1)
      instant = Astronoby::Instant.from_time(time)
      nutation = described_class.new(instant: instant)

      nutation_in_obliquity = nutation.nutation_in_obliquity

      expect(nutation_in_obliquity.str(:dms))
        .to eq("-0° 0′ 5.3301″")
      # Skyfield: -0° 0′ 5.3297″
    end

    context "with cache enabled" do
      it "returns the right value for obliquity with acceptable precision" do
        Astronoby.configuration.cache_enabled = true
        time = Time.utc(2025, 5, 26, 10, 0, 0)
        instant = Astronoby::Instant.from_time(time)
        rounding = Astronoby.configuration.cache_precision(:nutation)
        rounded_instant = Astronoby::Instant.from_terrestrial_time(
          instant.tt.round(rounding)
        )
        precision = Astronoby::Angle.from_degree_arcseconds(0.001)

        nutation = described_class.new(instant: instant)
        rounded_nutation = described_class.new(instant: rounded_instant)

        aggregate_failures do
          expect(rounded_nutation.nutation_in_obliquity.degrees).to(
            be_within(precision.degrees).of(
              nutation.nutation_in_obliquity.degrees
            )
          )
        end

        Astronoby.reset_configuration!
      end
    end
  end

  describe "::angles" do
    it "matches ERFA nut06a with IAU 2006/2000A" do
      # ERFA 2.0.1: nut06a
      expected = {
        2451545.0 => [-6.754425598969513e-05, -2.7970831192374137e-05],
        2460887.5 => [1.8774042560899927e-05, 4.330759478768409e-05],
        2415020.5 => [8.452092340677671e-05, -1.1102991495414476e-05],
        2488069.5 => [1.5942613711149338e-05, 4.152098077602092e-05]
      }

      expected.each do |julian_date, (dpsi, deps)|
        angles = described_class.angles(julian_date, :iau2006a)

        expect(angles[0]).to be_within(1e-15).of(dpsi)
        expect(angles[1]).to be_within(1e-15).of(deps)
      end
    end

    it "matches ERFA nut00b with IAU 2000B" do
      # ERFA 2.0.1: nut00b
      expected = {
        2451545.0 => [-6.754261253992235e-05, -2.7970923310985653e-05],
        2460887.5 => [1.8773822447324618e-05, 4.330764098842728e-05],
        2415020.5 => [8.451870269689317e-05, -1.1103153586825114e-05],
        2488069.5 => [1.594957642398022e-05, 4.151855368104876e-05]
      }

      expected.each do |julian_date, (dpsi, deps)|
        angles = described_class.angles(julian_date, :iau2000b)

        expect(angles[0]).to be_within(1e-15).of(dpsi)
        expect(angles[1]).to be_within(1e-15).of(deps)
      end
    end

    it "interpolates dates read close together within 0.1 microarcseconds" do
      julian_dates = Array.new(48) { |hour| 2460887.5 + hour / 24.0 }
      tolerance = Astronoby::Angle.from_degree_arcseconds(1e-7).radians

      julian_dates.each do |julian_date|
        angles = described_class.angles(julian_date, :iau2006a)
        series = described_class::IAU2006A.angles(julian_date)

        expect(angles[0]).to be_within(tolerance).of(series[0])
        expect(angles[1]).to be_within(tolerance).of(series[1])
      end
      expect(
        described_class::Interpolation.instance_variable_get(:@nodes)
      ).not_to be_empty
    end
  end

  context "with the IAU 2006/2000A model" do
    it "returns the IAU 2006/2000A angles" do
      Astronoby.configuration.nutation_model = :iau2006a
      instant = Astronoby::Instant.from_time(Time.utc(2025, 8, 1))
      nutation = described_class.new(instant: instant)

      aggregate_failures do
        expect(nutation.nutation_in_longitude.str(:dms))
          .to eq("+0° 0′ 3.8213″")
        # Skyfield: +0° 0′ 3.8213″
        expect(nutation.nutation_in_obliquity.str(:dms))
          .to eq("+0° 0′ 8.9108″")
        # Skyfield: +0° 0′ 8.9108″
      end
    end
  end
end
