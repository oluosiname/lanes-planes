# frozen_string_literal: true

require_relative "thetrainline/searcher"
require_relative "thetrainline/scraped_data_parser"

module Bot
  module Thetrainline
    class << self
      def find(from, to, departure_at, html_file_path: nil)
        searcher = Searcher.new(html_file_path:)

        raw_data = searcher.search(from, to, departure_at)
      end
    end
  end
end
