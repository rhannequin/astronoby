# frozen_string_literal: true

RSpec.describe Astronoby::EquationOfTheEquinoxes do
  describe "::complementary_terms" do
    # ERFA eect00
    {
      2433282.5 => 2.795334633457338e-09,
      2451545.0 => 1.021330096302465e-08,
      2460676.5 => 3.051847355292327e-10,
      2488069.5 => -2.1502918416231496e-09
    }.each do |julian_date, expected|
      it "matches ERFA for JD #{julian_date}" do
        complementary_terms = described_class.complementary_terms(julian_date)

        expect(complementary_terms).to be_within(1e-17).of(expected)
      end
    end

    it "returns the terms of each date when dates alternate" do
      first = described_class.complementary_terms(2451545.0)
      second = described_class.complementary_terms(2460676.5)

      aggregate_failures do
        expect(described_class.complementary_terms(2451545.0)).to eq(first)
        expect(described_class.complementary_terms(2460676.5)).to eq(second)
        expect(first).not_to eq(second)
      end
    end
  end

  describe "::at" do
    # ERFA nut00b Δψ times cos obl06, plus eect00
    {
      2451545.0 => -6.19589276003902e-05,
      2460676.5 => 8.807053704346042e-07
    }.each do |julian_date, expected|
      it "matches ERFA with the IAU 2000B nutation for JD #{julian_date}" do
        instant = Astronoby::Instant.from_terrestrial_time(julian_date)

        equation_of_the_equinoxes = described_class.at(instant)

        expect(equation_of_the_equinoxes.radians)
          .to be_within(1e-15).of(expected)
      end
    end

    # ERFA nut06a Δψ times cos obl06, plus eect00
    {
      2433282.5 => -1.4689293993986891e-05,
      2451545.0 => -6.196043543620975e-05,
      2460676.5 => 8.783145972138479e-07,
      2488069.5 => 1.4626352644095843e-05
    }.each do |julian_date, expected|
      it "matches ERFA with the IAU 2006/2000A nutation for JD #{julian_date}" do
        Astronoby.configuration.nutation_model = :iau2006a
        instant = Astronoby::Instant.from_terrestrial_time(julian_date)

        equation_of_the_equinoxes = described_class.at(instant)

        expect(equation_of_the_equinoxes.radians)
          .to be_within(1e-15).of(expected)
      ensure
        Astronoby.configuration.nutation_model = :iau2000b
      end
    end
  end
end
