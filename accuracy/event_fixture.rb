# frozen_string_literal: true

require "csv"
require "time"

module Accuracy
  class EventFixture
    HEADERS = %w[body latitude longitude elevation_m event date].freeze

    Entry = Data.define(:body, :observer, :event, :time)

    def self.path_for(event_set)
      File.join(Fixture::DIRECTORY, "#{event_set.name}.csv")
    end

    def self.fetch(event_set, opale: Opale.new, out: $stdout)
      status = opale.status
      cache = ResponseCache.new(event_set.name, status: status)
      urls = []
      rows = []

      event_set.bodies.each do |body|
        (event_set.observers || [nil]).each do |observer|
          event_set.requests.call(body, observer).each do |path, query|
            response = cache.read(path, query) ||
              opale.phenomena(path, query)
            events = event_set.parse.call(response.body)
            cache.write(path, query, response)
            out.puts response.url
            urls << response.url
            events.each do |event, date|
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

      write(
        event_set,
        status: status,
        retrieved_at: cache.started_at,
        urls: urls,
        rows: rows
      )
      cache.clear
    end

    def self.normalize(date)
      date.sub(/:(\d)(\.\d+)?\z/) { ":0#{$1}#{$2}" }
    end

    def self.write(event_set, status:, retrieved_at:, urls:, rows:)
      lines = [
        "# Source: #{Opale::SOURCE}",
        "# Opale /v1/phenomena/#{event_set.endpoint}, " \
          "event set #{event_set.name}, timescale=UTC",
        "# Opale API #{status.fetch("apiVersion")}, " \
          "library #{status.fetch("libraryVersion")}, " \
          "retrieved #{retrieved_at.iso8601}",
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
