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

    class RetryableError < StandardError; end

    RETRYABLE_ERRORS = [
      RetryableError,
      JSON::ParserError,
      Timeout::Error,
      SystemCallError,
      SocketError,
      EOFError,
      OpenSSL::SSL::SSLError
    ].freeze

    Response = Data.define(:url, :rows)
    Row = Data.define(:date, :x, :y, :z)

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
        sampling: sampling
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

    private

    def positions_url(body:, observer:, places:, frame:, timescale:, sampling:)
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
        quantities: "cart",
        "distance-unit": "Km",
        extraprecision: EXTRA_PRECISION,
        format: "json"
      )
      URI("#{BASE_URL}/v1/positions/#{body}?#{query}")
    end

    def get(uri)
      attempt = 1
      begin
        response = Net::HTTP.get_response(uri)
        if response.is_a?(Net::HTTPServerError) ||
            response.is_a?(Net::HTTPTooManyRequests)
          raise RetryableError, "Opale answered #{response.code} for #{uri}"
        end
        unless response.is_a?(Net::HTTPSuccess)
          raise "Opale answered #{response.code} for #{uri}: #{response.body}"
        end

        JSON.parse(response.body)
      rescue *RETRYABLE_ERRORS
        raise if attempt == ATTEMPTS

        sleep PAUSE * 2**(attempt - 1)
        attempt += 1
        retry
      end
    end
  end
end
