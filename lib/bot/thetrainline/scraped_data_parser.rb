# frozen_string_literal: true

require "date"

module Bot
  module Thetrainline
    class ScrapedDataParser
      def parse(raw_data, from:, to:)
        return [] if raw_data.empty?

        entities = raw_data["entities"] || raw_data[:entities] || {}

        journeys = extract_journeys_from_entities(entities)
        return map_to_segments(journeys, from, to, entities) unless journeys.empty?

        []
      end

      private

      def extract_journeys_from_entities(entities)
        return [] if entities.empty?

        entities_data = entities["entities"] || entities
        journey_searches = entities_data.dig("journeySearches") || {}
        journeys_hash = entities_data.dig("journeys") || {}

        journey_ids = journey_searches.values.flat_map { |search| search["journeys"] || [] }

        journey_ids.map { |id| journeys_hash[id] }.compact
      end

      def map_to_segments(journeys, default_from, default_to, entities = {})
        journeys.map do |journey|
          map_journey_to_segment(journey, default_from, default_to, entities)
        end
      end

      def map_journey_to_segment(journey, default_from, default_to, entities = {})
        departure_station = journey["departureStation"] || journey.dig("legs", 0, "departureStation") || default_from
        arrival_station = journey["arrivalStation"] || journey.dig("legs", -1, "arrivalStation") || default_to
        departure_time = parse_datetime(journey["departureTime"] || journey.dig("legs", 0, "departureTime"))
        arrival_time = parse_datetime(journey["arrivalTime"] || journey.dig("legs", -1, "arrivalTime"))
        duration = journey["duration"] || calculate_duration(departure_time, arrival_time)
        changeovers = journey["changeovers"] || journey["changes"] || 0
        fares = extract_fares(journey["fares"] || [], journey, entities)

        {
          departure_station: departure_station,
          departure_at: departure_time,
          arrival_station: arrival_station,
          arrival_at: arrival_time,
          service_agencies: ["thetrainline"],
          duration_in_minutes: duration,
          changeovers: changeovers,
          products: ["train"],
          fares: fares,
        }
      end

      def extract_fares(fares_data, journey, entities)
        return [] if fares_data.nil? || fares_data.empty?

        entities ||= {}
        entities_data = entities["entities"] || entities
        prices = entities_data.dig("prices") || {}

        fares_data.map do |fare|
          price_id = fare["priceId"]
          price_data = prices[price_id] || fare["price"]

          {
            name: fare["name"] || fare["type"] || "Standard",
            price_in_cents: extract_price_in_cents(price_data, fare),
            currency: extract_currency(price_data, fare),
          }
        end
      end

      def extract_price_in_cents(price_data, fare)
        if price_data.is_a?(Hash)
          amount = price_data["amount"] || (price_data["amountInCents"] / 100.0)
          (amount.to_f * 100).to_i
        else
          fare["priceInCents"]
        end
      end

      def extract_currency(price_data, fare)
        if price_data.is_a?(Hash)
          price_data["currency"] || price_data["currencyCode"]
        else
          fare["currency"]
        end
      end

      def parse_datetime(time_string)
        return DateTime.now if time_string.nil?

        DateTime.parse(time_string)
      rescue ArgumentError
        DateTime.now
      end

      def calculate_duration(departure_time, arrival_time)
        return 0 unless departure_time && arrival_time

        ((arrival_time - departure_time) * 24 * 60).to_i
      end
    end
  end
end
