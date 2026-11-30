# frozen_string_literal: true

require "csv"
require "digest"
require "fileutils"
require "json"
require "time"

module Accuracy
  class EventFixture
    HEADERS = %w[body latitude longitude elevation_m event date].freeze
    CACHE_DIRECTORY = File.expand_path("../tmp/accuracy", __dir__)

    Entry = Data.define(:body, :observer, :event, :time)

    def self.path_for(event_set)
      File.join(Fixture::DIRECTORY, "#{event_set.name}.csv")
    end

    def self.fetch(event_set, opale: Opale.new, out: $stdout)
      status = opale.status
      urls = []
      rows = []

      event_set.bodies.each do |body|
        (event_set.observers || [nil]).each do |observer|
          event_set.requests.call(body, observer).each do |path, query|
            response = cached(event_set, path, query) do
              opale.phenomena(path, query)
            end
            out.puts response.url
            urls << response.url
            event_set.parse.call(response.body).each do |event, date|
              rows << [
                body.name,
                *(observer&.deconstruct || [nil, nil, nil]),
                event,
                normalize(date)
              ]
            end
          end
        end
      end

      write(event_set, status: status, urls: urls, rows: rows)
      FileUtils.rm_rf(cache_directory_for(event_set))
    end

    def self.cached(event_set, path, query)
      key = Digest::SHA256.hexdigest([path, query].to_json)
      file = File.join(cache_directory_for(event_set), "#{key}.json")
      if File.exist?(file)
        cached = JSON.parse(File.read(file))
        return Opale::PhenomenaResponse.new(
          url: cached.fetch("url"),
          body: cached.fetch("body")
        )
      end

      response = yield
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, JSON.generate(response.to_h))
      response
    end

    def self.cache_directory_for(event_set)
      File.join(CACHE_DIRECTORY, event_set.name)
    end

    def self.normalize(date)
      date.sub(/:(\d)(\.\d+)?\z/) { ":0#{$1}#{$2}" }
    end

    def self.write(event_set, status:, urls:, rows:)
      lines = [
        "# Source: #{Opale::SOURCE}",
        "# Opale /v1/phenomena/#{event_set.endpoint}, " \
          "event set #{event_set.name}, timescale=UTC",
        "# Opale API #{status.fetch("apiVersion")}, " \
          "library #{status.fetch("libraryVersion")}, " \
          "retrieved #{Time.now.utc.iso8601}",
        *urls.map { |url| "# #{url}" },
        HEADERS.to_csv,
        *rows.map(&:to_csv)
      ]

      path = path_for(event_set)
      temporary_path = "#{path}.tmp"
      File.write(temporary_path, lines.map(&:chomp).join("\n") + "\n")
      File.rename(temporary_path, path)
    end

    def self.read(event_set)
      CSV
        .foreach(path_for(event_set), headers: true, skip_lines: /\A#/)
        .map do |row|
          observer = if event_set.topocentric?
            Observer.new(
              latitude: Float(row["latitude"]),
              longitude: Float(row["longitude"]),
              elevation: Float(row["elevation_m"])
            )
          end

          Entry.new(
            body: row["body"],
            observer: observer,
            event: row["event"],
            time: Time.iso8601("#{row["date"]}Z")
          )
        end
    end
  end
end
