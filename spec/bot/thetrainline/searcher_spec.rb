# frozen_string_literal: true

require "spec_helper"
require "date"
require "json"

require "bot/thetrainline/searcher"

RSpec.describe(Bot::Thetrainline::Searcher) do
  let(:searcher) { described_class.new }
  let(:from) { "London" }
  let(:to) { "Paris" }
  let(:departure_at) { DateTime.new(2025, 12, 5, 19, 45, 23) }

  describe "#search" do
    it "returns raw scraped data hash from fixture file" do
      result = searcher.search(from, to, departure_at)
      expect(result).to(be_a(Hash))
      expect(result).to(have_key("entities"))
    end

    it "extracts entities data from fixture" do
      result = searcher.search(from, to, departure_at)

      expect(result).to(have_key("entities"))
      expect(result.dig("entities", "journeys")).to(be_a(Hash))
      expect(result.dig("entities", "prices")).to(be_a(Hash))
    end

    it "extracts journey data from entities" do
      result = searcher.search(from, to, departure_at)

      journeys = result.dig("entities", "journeys")
      expect(journeys).to(be_a(Hash))
      expect(journeys.keys.length).to(be > 0)
    end

    context "with custom HTML file path" do
      let(:custom_html_path) { File.join(__dir__, "../../../search_result_page.html") }
      let(:custom_searcher) { described_class.new(html_file_path: custom_html_path) }

      it "uses the provided HTML file path" do
        result = custom_searcher.search(from, to, departure_at)
        expect(result).to(be_a(Hash))
        expect(result).to(have_key("entities"))
      end

      it "returns empty hash when custom file does not exist" do
        non_existent_searcher = described_class.new(html_file_path: "/nonexistent/file.html")
        result = non_existent_searcher.search(from, to, departure_at)
        expect(result).to(eq({}))
      end
    end
  end
end
