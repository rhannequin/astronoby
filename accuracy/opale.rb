# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"

module Accuracy
  class Opale
    BASE_URL = "https://opale.imcce.fr/api"
    SOURCE = "OPALE - Space Service of the Paris Observatory " \
      "(https://opale.imcce.fr/), released under the Licence Ouverte 2.0"
    THEORY = "INPOP19A"
    EXTRA_PRECISION = 3

    PAUSE = 1

    ATTEMPTS = 4

    READ_TIMEOUT = 120

    class RetryableError < StandardError; end

    RETRYABLE_ERRORS = [
      RetryableError,
      JSON::ParserError,
      Net::OpenTimeout,
      SystemCallError,
      SocketError,
      EOFError,
      OpenSSL::SSL::SSLError
    ].freeze

    Response = Data.define(:url, :rows)
    Row = Data.define(:date, :x, :y, :z)
    IlluminationRow = Data.define(:date, :illuminated_fraction, :phase_angle)
    PhenomenaResponse = Data.define(:url, :body)

    def status
      get(URI("#{BASE_URL}/status"))
    end

    def positions(body:, observer:, places:, frame:, timescale:, sampling:)
      url = positions_url(
        body: body,
        observer: observer,
        places: places,
        frame: frame,
        timescale: timescale,
        sampling: sampling,
        quantities: "cart"
      )
      rows = get(url).fetch("response").fetch("data").map do |row|
        Row.new(
          date: row.fetch("date"),
          x: row.fetch("cartX"),
          y: row.fetch("cartY"),
          z: row.fetch("cartZ")
        )
      end
      sleep PAUSE

      Response.new(url: url.to_s, rows: rows)
    end

    def illumination(body:, sampling:)
      url = positions_url(
        body: body,
        observer: 399,
        places: "apparent",
        frame: "GCRF",
        timescale: "TT",
        sampling: sampling,
        quantities: "il,phase"
      )
      rows = get(url).fetch("response").fetch("data").map do |row|
        IlluminationRow.new(
          date: row.fetch("date"),
          illuminated_fraction: row.fetch("illuminatedFraction"),
          phase_angle: row.fetch("phase")
        )
      end
      sleep PAUSE

      Response.new(url: url.to_s, rows: rows)
    end

    def phenomena(path, query = {})
      url = URI("#{BASE_URL}/v1/phenomena/#{path}")
      url.query = URI.encode_www_form(query) if query.any?
      body = get(url)
      sleep PAUSE

      PhenomenaResponse.new(url: url.to_s, body: body)
    end

    private

    def positions_url(
      body:,
      observer:,
      places:,
      frame:,
      timescale:,
      sampling:,
      quantities:
    )
      query = URI.encode_www_form(
        reference: "origin",
        observer: observer,
        date: sampling.date,
        step: sampling.step,
        nbd: sampling.nbd,
        timescale: timescale,
        theory: THEORY,
        places: places,
        frame: frame,
        quantities: quantities,
        "distance-unit": "Km",
        extraprecision: EXTRA_PRECISION,
        format: "json"
      )
      URI("#{BASE_URL}/v1/positions/#{body}?#{query}")
    end

    def get(uri)
      attempt = 1
      begin
        response = Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          read_timeout: READ_TIMEOUT
        ) { |http| http.request(Net::HTTP::Get.new(uri)) }
        if response.is_a?(Net::HTTPServerError) ||
            response.is_a?(Net::HTTPTooManyRequests)
          raise RetryableError, "Opale answered #{response.code} for #{uri}"
        end
        unless response.is_a?(Net::HTTPSuccess)
          raise "Opale answered #{response.code} for #{uri}: #{response.body}"
        end

        JSON.parse(response.body)
      rescue Net::ReadTimeout
        raise "Opale took more than #{READ_TIMEOUT} s to answer #{uri}. " \
          "It may still be computing, so the request is not sent again. " \
          "Ask for fewer dates per request."
      rescue *RETRYABLE_ERRORS
        raise if attempt == ATTEMPTS

        sleep PAUSE * 2**(attempt - 1)
        attempt += 1
        retry
      end
    end
  end
end
