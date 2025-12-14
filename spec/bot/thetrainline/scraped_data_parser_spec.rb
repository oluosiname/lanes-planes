# frozen_string_literal: true

require "spec_helper"
require "date"
require "json"

require "bot/thetrainline/scraped_data_parser"

RSpec.describe(Bot::Thetrainline::ScrapedDataParser) do
  let(:parser) { described_class.new }
  let(:from) { "London" }
  let(:to) { "Paris" }

  describe "#parse" do
    context "with valid scraped data containing journeys" do
      let(:raw_data) do
        {
          initial_search: {
            "params" => {
              "request" => {
                "transitDefinitions" => [
                  {
                    "origin" => "urn:trainline:generic:loc:182gb",
                    "destination" => "urn:trainline:generic:loc:4916",
                  },
                ],
              },
            },
          },
          entities: {
            "entities" => {
              "journeySearches" => {
                "search_abc123" => {
                  "id" => "search_abc123",
                  "journeys" => ["journey_1", "journey_2"],
                  "status" => "success",
                },
              },
              "journeys" => {
                "journey_1" => {
                  "id" => "journey_1",
                  "departureStation" => "London",
                  "arrivalStation" => "Paris",
                  "departureTime" => "2025-12-05T20:00:00+01:00",
                  "arrivalTime" => "2025-12-05T23:30:00+01:00",
                  "duration" => 210,
                  "changeovers" => 0,
                  "products" => ["train"],
                  "fares" => [
                    {
                      "name" => "Standard",
                      "priceId" => "39gbp",
                    },
                  ],
                },
                "journey_2" => {
                  "id" => "journey_2",
                  "departureStation" => "London",
                  "arrivalStation" => "Paris",
                  "departureTime" => "2025-12-05T21:00:00+01:00",
                  "arrivalTime" => "2025-12-06T00:30:00+01:00",
                  "duration" => 210,
                  "changeovers" => 0,
                  "products" => ["train"],
                  "fares" => [
                    {
                      "name" => "Standard",
                      "priceId" => "52.1gbp",
                    },
                  ],
                },
              },
              "prices" => {
                "39gbp" => {
                  "id" => "39gbp",
                  "amount" => 46.93,
                  "currencyCode" => "EUR",
                },
                "52.1gbp" => {
                  "id" => "52.1gbp",
                  "amount" => 52.10,
                  "currencyCode" => "EUR",
                },
              },
            },
          },
          html: "<html>...</html>",
        }
      end

      it "returns an array of segments" do
        result = parser.parse(raw_data, from: from, to: to)
        expect(result).to(be_an(Array))
        expect(result).not_to(be_empty)
      end

      it "returns segments with required keys" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        required_keys = [
          :departure_station,
          :departure_at,
          :arrival_station,
          :arrival_at,
          :service_agencies,
          :duration_in_minutes,
          :changeovers,
          :products,
          :fares,
        ]

        required_keys.each do |key|
          expect(segment).to(have_key(key), "Segment missing required key: #{key}")
        end
      end

      it "maps station names correctly" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        expect(segment[:departure_station]).to(eq("London"))
        expect(segment[:arrival_station]).to(eq("Paris"))
      end

      it "parses DateTime objects correctly" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        expect(segment[:departure_at]).to(be_a(DateTime))
        expect(segment[:arrival_at]).to(be_a(DateTime))
      end

      it "maps duration and changeovers correctly" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        expect(segment[:duration_in_minutes]).to(eq(210))
        expect(segment[:changeovers]).to(eq(0))
      end

      it "maps fares with prices from redux state" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first
        fare = segment[:fares].first

        expect(fare[:name]).to(eq("Standard"))
        expect(fare[:price_in_cents]).to(eq(4693)) # 46.93 EUR * 100
        expect(fare[:currency]).to(eq("EUR"))
      end

      it "returns multiple segments for multiple journeys" do
        result = parser.parse(raw_data, from: from, to: to)
        expect(result.length).to(eq(2))
      end
    end

    context "with journeys using legs for station data" do
      let(:raw_data) do
        {
          entities: {
            "entities" => {
              "journeySearches" => {
                "search_123" => {
                  "journeys" => ["journey_1"],
                },
              },
              "journeys" => {
                "journey_1" => {
                  "id" => "journey_1",
                  "legs" => [
                    {
                      "departureStation" => "London St Pancras",
                      "arrivalStation" => "Paris Nord",
                      "departureTime" => "2025-12-05T20:00:00+01:00",
                      "arrivalTime" => "2025-12-05T23:30:00+01:00",
                    },
                  ],
                  "duration" => 210,
                  "changeovers" => 0,
                  "fares" => [
                    {
                      "name" => "Standard",
                      "price" => {
                        "amount" => 50.0,
                        "currency" => "GBP",
                      },
                    },
                  ],
                },
              },
            },
          },
        }
      end

      it "extracts station names from legs" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        expect(segment[:departure_station]).to(eq("London St Pancras"))
        expect(segment[:arrival_station]).to(eq("Paris Nord"))
      end

      it "extracts times from legs" do
        result = parser.parse(raw_data, from: from, to: to)
        segment = result.first

        expect(segment[:departure_at]).to(be_a(DateTime))
        expect(segment[:arrival_at]).to(be_a(DateTime))
      end
    end

    context "with empty raw data" do
      it "returns empty array" do
        result = parser.parse({}, from: from, to: to)
        expect(result).to(eq([]))
      end
    end

    context "with no journeys in entities" do
      let(:raw_data) do
        {
          entities: {
            "entities" => {
              "journeySearches" => {},
              "journeys" => {},
            },
          },
        }
      end

      it "returns empty array" do
        result = parser.parse(raw_data, from: from, to: to)
        expect(result).to(eq([]))
      end
    end
  end
end
