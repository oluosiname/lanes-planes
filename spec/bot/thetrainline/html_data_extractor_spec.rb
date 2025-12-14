# frozen_string_literal: true

require "spec_helper"

require "bot/thetrainline/html_data_extractor"

RSpec.describe(Bot::Thetrainline::HtmlDataExtractor) do
  let(:extractor) { described_class.new }
  let(:html_file_path) { File.join(__dir__, "../../../search_result_page.html") }
  let(:html) { File.read(html_file_path) }
  let(:doc) { Nokogiri::HTML(html) }

  describe "#extract" do
    it "returns a hash with entities key" do
      result = extractor.extract(doc)

      expect(result).to(be_a(Hash))
      expect(result).to(have_key("entities"))
    end

    it "extracts journey data with correct structure" do
      result = extractor.extract(doc)

      expect(result["entities"]).to(have_key("journeySearches"))
      expect(result["entities"]).to(have_key("journeys"))
      expect(result["entities"]).to(have_key("prices"))
    end

    it "extracts multiple journeys from fixture" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]

      expect(journeys).to(be_a(Hash))
      expect(journeys.keys.length).to(be > 0)
      expect(journeys.keys).to(all(match(/^journey_\d+$/)))
    end

    it "extracts journey times when present" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]

      journeys_with_times = journeys.values.select { |j| j["departureTime"] && j["arrivalTime"] }
      expect(journeys_with_times.length).to(be > 0)

      journey = journeys_with_times.first
      expect(journey["departureTime"]).to(match(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/))
      expect(journey["arrivalTime"]).to(match(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/))
    end

    it "extracts duration from journey details" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]

      journeys_with_duration = journeys.values.select { |j| j["duration"] }
      expect(journeys_with_duration.length).to(be > 0)

      journey = journeys_with_duration.first
      expect(journey["duration"]).to(be_a(Integer))
      expect(journey["duration"]).to(be > 0)
    end

    it "extracts changeovers from journey details" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]

      journeys.each_value do |journey|
        expect(journey["changeovers"]).to(be_a(Integer))
        expect(journey["changeovers"]).to(be >= 0)
      end
    end

    it "extracts fares for journeys" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]

      journeys.each_value do |journey|
        expect(journey["fares"]).to(be_an(Array))
        journey["fares"].each do |fare|
          expect(fare).to(have_key("name"))
          expect(fare).to(have_key("priceId"))
          expect(fare["name"]).to(be_a(String))
          expect(fare["priceId"]).to(be_a(String))
        end
      end
    end

    it "extracts prices for available fares" do
      result = extractor.extract(doc)
      journeys = result["entities"]["journeys"]
      prices = result["entities"]["prices"]

      journeys.each_value do |journey|
        journey["fares"].each do |fare|
          price_data = prices[fare["priceId"]]
          if price_data
            expect(price_data).to(have_key("id"))
            expect(price_data).to(have_key("amount"))
            expect(price_data).to(have_key("currencyCode"))
            expect(price_data["amount"]).to(be_a(Numeric))
            expect(price_data["amount"]).to(be > 0)
            expect(price_data["currencyCode"]).to(be_a(String))
          end
        end
      end
    end

    it "creates journey search entry" do
      result = extractor.extract(doc)
      journey_search = result["entities"]["journeySearches"]["default_search"]

      expect(journey_search["id"]).to(eq("default_search"))
      expect(journey_search["journeys"]).to(be_an(Array))
      expect(journey_search["status"]).to(eq("success"))
      expect(journey_search["journeys"].length).to(eq(result["entities"]["journeys"].keys.length))
    end

    context "with empty HTML" do
      let(:empty_html) { "<!DOCTYPE html><html><body></body></html>" }
      let(:empty_doc) { Nokogiri::HTML(empty_html) }

      it "returns empty journey and price data" do
        result = extractor.extract(empty_doc)

        expect(result["entities"]["journeys"]).to(be_empty)
        expect(result["entities"]["prices"]).to(be_empty)
      end
    end
  end
end
