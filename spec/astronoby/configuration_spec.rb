# frozen_string_literal: true

RSpec.describe Astronoby::Configuration do
  describe "cache configuration" do
    it "allows disabling cache" do
      Astronoby.reset_configuration!
      Astronoby.configuration.cache_enabled = false

      expect(Astronoby.cache).to be_a(Astronoby::NullCache)
    end

    it "allows configuring precision" do
      Astronoby.reset_configuration!
      Astronoby.configuration.cache_precision(:geometric, 3)

      expect(Astronoby.configuration.cache_precision(:geometric)).to eq(3)
    end

    it "maintains different precisions for different calculation types" do
      Astronoby.reset_configuration!
      Astronoby.configuration.cache_enabled = true
      instant = Astronoby::Instant.from_time(Time.now)
      key1 = Astronoby::CacheKey.generate(:geometric, instant)
      key2 = Astronoby::CacheKey.generate(:nutation, instant)

      expect(key1[1]).not_to eq(key2[1])
    end
  end

  describe "#nutation_model" do
    it "is IAU 2000B by default" do
      expect(described_class.new.nutation_model).to eq(:iau2000b)
    end

    it "can be set to IAU 2006/2000A" do
      configuration = described_class.new

      configuration.nutation_model = :iau2006a

      expect(configuration.nutation_model).to eq(:iau2006a)
    end

    it "raises an error for an unsupported model" do
      configuration = described_class.new

      expect { configuration.nutation_model = :iau1980 }
        .to raise_error(Astronoby::UnsupportedFormatError, /iau1980/)
    end
  end
end
