# frozen_string_literal: true

require "csv"
require "time"

module Accuracy
  class Fixture
    DIRECTORY = File.join(__dir__, "fixtures")
    GEOCENTRIC_HEADERS = %w[body date x_km y_km z_km].freeze
    TOPOCENTRIC_HEADERS =
      %w[body latitude longitude elevation_m date x_km y_km z_km].freeze

    Entry = Data.define(:body, :observer, :date, :position)

    def self.path_for(layer)
      File.join(DIRECTORY, "#{layer.fixture}.csv")
    end

    def self.fetch(layer, opale: Opale.new, out: $stdout)
      status = opale.status
      urls = []
      rows = []

      layer.bodies.each do |body|
        (layer.observers || [nil]).each do |observer|
          layer.samplings.each do |sampling|
            response = opale.positions(
              body: body.naif_id,
              observer: observer&.to_opale || layer.opale_observer,
              places: layer.places,
              frame: layer.frame,
              timescale: layer.timescale,
              sampling: sampling
            )
            out.puts response.url
            urls << response.url
            response.rows.each do |row|
              rows << [
                body.name,
                *observer&.deconstruct,
                row.date,
                row.x,
                row.y,
                row.z
              ]
            end
          end
        end
      end

      write(layer, status: status, urls: urls, rows: rows)
    end

    def self.write(layer, status:, urls:, rows:)
      headers = layer.topocentric? ? TOPOCENTRIC_HEADERS : GEOCENTRIC_HEADERS
      lines = [
        "# Source: #{Opale::SOURCE}",
        "# Opale /v1/positions, layer #{layer.name}: " \
          "places=#{layer.places}, frame=#{layer.frame}, " \
          "timescale=#{layer.timescale}, theory=#{Opale::THEORY}",
        "# Opale API #{status.fetch("apiVersion")}, " \
          "library #{status.fetch("libraryVersion")}, " \
          "retrieved #{Time.now.utc.iso8601}",
        *urls.map { |url| "# #{url}" },
        headers.to_csv,
        *rows.map(&:to_csv)
      ]

      path = path_for(layer)
      temporary_path = "#{path}.tmp"
      File.write(temporary_path, lines.map(&:chomp).join("\n") + "\n")
      File.rename(temporary_path, path)
    end

    def self.read(layer)
      CSV.foreach(path_for(layer), headers: true, skip_lines: /\A#/).map do |row|
        observer = if layer.topocentric?
          Observer.new(
            latitude: Float(row["latitude"]),
            longitude: Float(row["longitude"]),
            elevation: Float(row["elevation_m"])
          )
        end

        Entry.new(
          body: row["body"],
          observer: observer,
          date: row["date"],
          position: [row["x_km"], row["y_km"], row["z_km"]].map { Float(_1) }
        )
      end
    end
  end
end
