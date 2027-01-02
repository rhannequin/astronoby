# frozen_string_literal: true

module Astronoby
  class Configuration
    DEFAULT_PRECISIONS = {
      geometric: 9,        # 8.64e-5 seconds
      nutation: 2,         # 864 seconds
      precession: 2,       # 864 seconds
      rise_transit_set: 9  # 8.64e-5 seconds
    }.freeze

    attr_accessor :cache_enabled
    attr_reader :cache_precisions, :nutation_model

    def initialize
      @cache_enabled = false
      @cache_precisions = DEFAULT_PRECISIONS.dup
      @cache_instance = nil
      @nutation_model = :iau2000b
    end

    # Choose the nutation model: +:iau2000b+, the default, or +:iau2006a+,
    # within 0.001 milliarcseconds of ERFA. Between 1900 and 2100, IAU 2000B
    # is within 2.8 milliarcseconds of IAU 2006/2000A in longitude and 1.2 in
    # obliquity, and a position at an isolated instant takes up to about three
    # times as long with IAU 2006/2000A.
    #
    # Changing the model empties the cache. Objects already computed, such as
    # positions, keep the values of the model they were computed with.
    #
    # @param model [Symbol] +:iau2000b+ or +:iau2006a+
    # @return [Symbol] the model
    # @raise [Astronoby::UnsupportedFormatError] for another model
    def nutation_model=(model)
      unless Nutation::MODELS.include?(model)
        raise UnsupportedFormatError,
          "Unsupported nutation model: #{model.inspect}, expected one of " \
          "#{Nutation::MODELS.map(&:inspect).join(", ")}"
      end

      Cache.instance.clear unless model == @nutation_model
      @nutation_model = model
    end

    # Configure cache precision for specific calculation types
    # @param type [Symbol] The calculation type
    # @param precision [Integer] Decimal places of a day the terrestrial time
    #   is rounded to
    # @return [Integer] the precision for the given type
    def cache_precision(type, precision = nil)
      if precision.nil?
        @cache_precisions[type] || DEFAULT_PRECISIONS[:geometric]
      else
        @cache_precisions[type] = precision
      end
    end

    # Set all cache precisions at once
    # @param precisions [Hash] Hash of calculation type to precision in rounding
    #   of terrestrial time
    # @return [void]
    def cache_precisions=(precisions)
      @cache_precisions = DEFAULT_PRECISIONS.merge(precisions)
    end

    # Get the cache instance (singleton or null cache)
    # @return [Astronoby::Cache, Astronoby::NullCache] the cache instance
    def cache
      if cache_enabled?
        Cache.instance
      else
        NullCache.instance
      end
    end

    def cache_enabled?
      @cache_enabled
    end

    # Reset cache instance (useful for testing or configuration changes)
    # @return [void]
    def reset_cache!
      Cache.instance.clear
    end
  end

  class << self
    # Global configuration instance
    # @return [Astronoby::Configuration] the global configuration instance
    def configuration
      @configuration ||= Configuration.new
    end

    # Configuration block for setup
    # @example
    #   Astronoby.configure do |config|
    #     config.cache_enabled = false
    #     config.cache_precision(:geometric, 9)
    #   end
    def configure
      yield(configuration)
      configuration.reset_cache!
    end

    # Quick access to cache
    # @return [Astronoby::Cache, Astronoby::NullCache] the cache instance
    def cache
      configuration.cache
    end

    # Reset configuration to defaults and empty the cache
    # @return [void]
    def reset_configuration!
      @configuration = Configuration.new
      Cache.instance.clear
    end
  end
end
