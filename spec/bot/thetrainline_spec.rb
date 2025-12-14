# frozen_string_literal: true

require "spec_helper"
require "date"

require "bot/thetrainline"

RSpec.describe(Bot::Thetrainline) do
  describe ".find" do
    let(:from) { "London" }
    let(:to) { "Paris" }
    let(:departure_at) { DateTime.new(2025, 4, 26, 10, 0, 0) }

    context "with valid inputs" do
      it "returns an array" do
        result = described_class.find(from, to, departure_at)
        expect(result).to(be_an(Array))
      end

      it "returns non-empty array for known routes" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)
      end

      it "returns segments with required keys" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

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

      it "returns DateTime objects for departure_at and arrival_at" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:departure_at]).to(be_a(DateTime))
        expect(segment[:arrival_at]).to(be_a(DateTime))
      end

      it "returns arrival_at after departure_at" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:arrival_at]).to(be > segment[:departure_at])
      end

      it "returns fares array with required fields" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:fares]).to(be_an(Array))
        expect(segment[:fares]).not_to(be_empty)

        fare = segment[:fares].first
        required_fare_keys = [:name, :price_in_cents, :currency]
        required_fare_keys.each do |key|
          expect(fare).to(have_key(key), "Fare missing required key: #{key}")
        end
      end

      it "returns service_agencies as an array" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:service_agencies]).to(be_an(Array))
      end

      it "returns products as an array" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:products]).to(be_an(Array))
      end

      it "returns duration_in_minutes as an integer" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:duration_in_minutes]).to(be_a(Integer))
        expect(segment[:duration_in_minutes]).to(be_positive)
      end

      it "returns changeovers as an integer" do
        result = described_class.find(from, to, departure_at)
        expect(result).not_to(be_empty)

        segment = result.first
        expect(segment[:changeovers]).to(be_a(Integer))
        expect(segment[:changeovers]).to(be >= 0)
      end
    end

    context "with different routes" do
      it "returns results from fixture file (same data for all routes since using static fixture)" do
        result1 = described_class.find("London", "Paris", departure_at)
        result2 = described_class.find("Paris", "London", departure_at)
        result3 = described_class.find("London", "Manchester", departure_at)

        # All routes return data from the same fixture file
        expect(result1).not_to(be_empty)
        expect(result2).not_to(be_empty)
        expect(result3).not_to(be_empty)
      end
    end

    context "with different departure times" do
      it "returns segments starting from the departure time" do
        morning = DateTime.new(2025, 4, 26, 8, 0, 0)
        evening = DateTime.new(2025, 4, 26, 18, 0, 0)

        morning_results = described_class.find(from, to, morning)
        evening_results = described_class.find(from, to, evening)

        expect(morning_results).not_to(be_empty)
        expect(evening_results).not_to(be_empty)

        # First segment should start at or after the requested departure time
        first_morning = morning_results.first[:departure_at]
        first_evening = evening_results.first[:departure_at]

        expect(first_morning).to(be >= morning)
        expect(first_evening).to(be >= evening)
      end
    end

    context "with custom HTML file path" do
      let(:custom_html_path) { File.join(__dir__, "../../search_result_page.html") }

      it "uses the provided HTML file path" do
        result = described_class.find(from, to, departure_at, html_file_path: custom_html_path)
        expect(result).not_to(be_empty)
        expect(result.first).to(have_key(:departure_station))
      end
    end

    context "edge cases" do
      it "handles same station for from and to" do
        result = described_class.find("London", "London", departure_at)
        expect(result).to(be_an(Array))
        # May return empty array or same-station segments
      end

      it "handles very early departure time" do
        early = Time.new(2025, 4, 26, 0, 0, 0)
        result = described_class.find(from, to, early)
        expect(result).to(be_an(Array))
      end

      it "handles very late departure time" do
        late = Time.new(2025, 4, 26, 23, 59, 0)
        result = described_class.find(from, to, late)
        expect(result).to(be_an(Array))
      end
    end
  end
end
