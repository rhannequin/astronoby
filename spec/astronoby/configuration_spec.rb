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

  describe "::reset_configuration!" do
    it "empties the cache" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.cache.fetch([:anything]) { 1 }

      Astronoby.reset_configuration!

      expect(Astronoby::Cache.instance.size).to eq(0)
    end
  end

  describe "::configure" do
    it "empties the cache when it disables it" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.cache.fetch([:anything]) { 1 }

      Astronoby.configure { |config| config.cache_enabled = false }

      expect(Astronoby::Cache.instance.size).to eq(0)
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

    it "empties the cache when the model changes" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.cache[:key] = :value

      Astronoby.configuration.nutation_model = :iau2006a

      expect(Astronoby.cache[:key]).to be_nil
    end

    it "keeps the cache when the model is set to the same one" do
      Astronoby.configuration.cache_enabled = true
      Astronoby.cache[:key] = :value

      Astronoby.configuration.nutation_model = :iau2000b

      expect(Astronoby.cache[:key]).to eq(:value)
    end

    it "gives an instant the sidereal time of the current model" do
      instant = Astronoby::Instant.from_time(Time.utc(2025, 8, 1))
      iau2000b = instant.gast

      Astronoby.configuration.nutation_model = :iau2006a

      expect(instant.gast).not_to eq(iau2000b)
    end

    it "raises an error for an unsupported model" do
      configuration = described_class.new

      expect { configuration.nutation_model = :iau1980 }
        .to raise_error(Astronoby::UnsupportedFormatError, /iau1980/)
    end
  end
end
