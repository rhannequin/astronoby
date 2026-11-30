# frozen_string_literal: true

require "csv"
require "time"

module Accuracy
  class IlluminationFixture
    HEADERS = %w[body date illuminated_fraction phase_angle_deg].freeze

    Entry = Data.define(:body, :date, :illuminated_fraction, :phase_angle)

    def self.path_for(check)
      File.join(Fixture::DIRECTORY, "#{check.name}.csv")
    end

    def self.fetch(check, opale: Opale.new, out: $stdout)
      status = opale.status
      urls = []
      rows = []

      check.bodies.each do |body|
        check.samplings.each do |sampling|
          response = opale.illumination(body: body.naif_id, sampling: sampling)
          out.puts response.url
          urls << response.url
          response.rows.each do |row|
            rows << [
              body.name,
              row.date,
              row.illuminated_fraction,
              row.phase_angle
            ]
          end
        end
      end

      write(check, status: status, urls: urls, rows: rows)
    end

    def self.write(check, status:, urls:, rows:)
      lines = [
        "# Source: #{Opale::SOURCE}",
        "# Opale /v1/positions, #{check.name}: quantities=il,phase, " \
          "places=apparent, frame=GCRF, timescale=TT, theory=#{Opale::THEORY}",
        "# Opale API #{status.fetch("apiVersion")}, " \
          "library #{status.fetch("libraryVersion")}, " \
          "retrieved #{Time.now.utc.iso8601}",
        *urls.map { |url| "# #{url}" },
        HEADERS.to_csv,
        *rows.map(&:to_csv)
      ]

      path = path_for(check)
      temporary_path = "#{path}.tmp"
      File.write(temporary_path, lines.map(&:chomp).join("\n") + "\n")
      File.rename(temporary_path, path)
    end

    def self.read(check)
      CSV.foreach(path_for(check), headers: true, skip_lines: /\A#/).map do |row|
        Entry.new(
          body: row["body"],
          date: row["date"],
          illuminated_fraction: Float(row["illuminated_fraction"]),
          phase_angle: Float(row["phase_angle_deg"])
        )
      end
    end
  end
end
