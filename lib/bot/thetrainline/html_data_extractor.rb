# frozen_string_literal: true

require "nokogiri"
require "json"
require "date"

module Bot
  module Thetrainline
    class HtmlDataExtractor
      def extract(doc)
        extract_from_dom_structure(doc)
      end

      private

      def extract_from_dom_structure(doc)
        journeys = extract_journeys(doc)
        prices = extract_prices(doc, journeys)

        {
          "entities" => {
            "journeySearches" => {
              "default_search" => {
                "id" => "default_search",
                "journeys" => journeys.map { |j| j["id"] },
                "status" => "success",
              },
            },
            "journeys" => journeys.each_with_object({}) { |j, h| h[j["id"]] = j },
            "prices" => prices,
          },
        }
      end

      def extract_journeys(doc)
        journey_rows = doc.css('[data-test^="eu-journey-row-"][data-test$="-wrapper"]')

        journey_rows.map.with_index do |row, index|
          journey_id = "journey_#{index}"
          container = row.at_css('[data-test="eu-journey-row-' + index.to_s + '-container"]')
          next nil unless container

          times_section = container.at_css('[data-test="journey-times"]')
          time_elements = times_section&.css("time[datetime]") || []
          departure_time = time_elements.first&.[]("datetime")
          arrival_time = time_elements.last&.[]("datetime")

          details_link = container.at_css('[data-test="journey-details-link"]')
          details_text = details_link&.text || ""
          duration = parse_duration(details_text)
          changeovers = parse_changeovers(details_text)

          fares = extract_fares_for_journey(container, index, journey_id)

          {
            "id" => journey_id,
            "departureTime" => departure_time,
            "arrivalTime" => arrival_time,
            "duration" => duration,
            "changeovers" => changeovers,
            "fares" => fares,
          }
        end.compact
      end

      def parse_duration(text)
        match = text.match(/(\d+)h\s*(\d+)m/)
        return unless match

        (match[1].to_i * 60) + match[2].to_i
      end

      def parse_changeovers(text)
        match = text.match(/(\d+)\s*changes?/)
        return 0 unless match

        match[1].to_i
      end

      def extract_fares_for_journey(container, journey_index, journey_id)
        fares = []

        standard_price_elem = container.at_css('[data-test="eu-journey-row-' + journey_index.to_s + '-standard-ticket-price"]')
        if standard_price_elem
          price_id = "#{journey_id}_standard"
          fares << {
            "name" => "Standard",
            "priceId" => price_id,
          }
        end

        first_class_price_elem = container.at_css('[data-test="eu-journey-row-' + journey_index.to_s + '-first-class-ticket-price"]')
        if first_class_price_elem
          price_id = "#{journey_id}_first_class"
          fares << {
            "name" => "First Class",
            "priceId" => price_id,
          }
        end

        fares
      end

      def extract_prices(doc, journeys)
        prices = {}

        journeys.each do |journey|
          journey_index = journey["id"].split("_").last
          container = doc.at_css('[data-test="eu-journey-row-' + journey_index + '-container"]')
          next unless container

          journey["fares"].each do |fare|
            fare_type = fare["name"] == "First Class" ? "first-class" : "standard"
            price_elem = container.at_css('[data-test="eu-journey-row-' + journey_index + "-" + fare_type + '-ticket-price"]')

            if price_elem
              price_text = price_elem.text.strip
              price_match = price_text.match(/€([\d,]+\.?\d*)/)
              if price_match
                amount = price_match[1].gsub(",", "").to_f
                prices[fare["priceId"]] = {
                  "id" => fare["priceId"],
                  "amount" => amount,
                  "currencyCode" => "EUR",
                }
              end
            end
          end
        end

        prices
      end
    end
  end
end
