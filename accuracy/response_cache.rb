# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "time"

module Accuracy
  class ResponseCache
    DIRECTORY = File.expand_path("../tmp/accuracy", __dir__)
    MAX_AGE = 86_400

    attr_reader :started_at

    def initialize(name, status:, now: Time.now.utc)
      @directory = File.join(DIRECTORY, name)
      @versions = status.slice("apiVersion", "libraryVersion")
      @started_at = resume(now) || start(now)
    end

    def read(path, query)
      file = file_for(path, query)
      return unless File.exist?(file)

      cached = JSON.parse(File.read(file))
      Opale::PhenomenaResponse.new(
        url: cached.fetch("url"),
        body: cached.fetch("body")
      )
    end

    def write(path, query, response)
      File.write(file_for(path, query), JSON.generate(response.to_h))
    end

    def clear
      FileUtils.rm_rf(@directory)
    end

    private

    def manifest_path
      File.join(@directory, "manifest.json")
    end

    def resume(now)
      return unless File.exist?(manifest_path)

      manifest = JSON.parse(File.read(manifest_path))
      started_at = Time.iso8601(manifest.fetch("startedAt"))
      if manifest.fetch("versions") == @versions && now - started_at <= MAX_AGE
        started_at
      end
    end

    def start(now)
      clear
      FileUtils.mkdir_p(@directory)
      File.write(
        manifest_path,
        JSON.generate(startedAt: now.iso8601, versions: @versions)
      )
      now
    end

    def file_for(path, query)
      key = Digest::SHA256.hexdigest([path, query].to_json)
      File.join(@directory, "#{key}.json")
    end
  end
end
