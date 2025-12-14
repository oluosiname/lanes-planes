# frozen_string_literal: true

require "nokogiri"
require "json"
require "date"
require_relative "html_data_extractor"

module Bot
  module Thetrainline
    class Searcher
      DEFAULT_FIXTURE_PATH = File.join(__dir__, "../../../search_result_page.html")

      def initialize(html_file_path: nil)
        @html_file_path = html_file_path || DEFAULT_FIXTURE_PATH
        @extractor = HtmlDataExtractor.new
      end

      def search(from, to, departure_at)
        return {} unless File.exist?(@html_file_path)

        doc = Nokogiri::HTML(File.read(@html_file_path))
        @extractor.extract(doc)
      rescue StandardError
        {}
      end
    end
  end
end
