# Lanes Bot - TheTrainline Scraper

A Ruby application that searches for train trips on TheTrainline and returns structured trip data. The bot reads from a local HTML fixture file and extracts journey information including departure/arrival times, durations, changeovers, and fare details.

## Overview

This bot provides a simple interface to search for train journeys by:

- **From**: Departure station (exact string)
- **To**: Arrival station (exact string)
- **Departure At**: Ruby `DateTime` object specifying the desired departure time

The bot returns an array of segment hashes, each containing detailed trip information and available fares.

## Installation

### Prerequisites

- Ruby 3.0 or higher
- Bundler gem

### Setup

1. Clone the repository:

```bash
git clone <repository-url>
cd lanes-bot
```

2. Install dependencies:

```bash
bundle install
```

## Usage

### Basic Example

The bot reads from a static HTML fixture file (`search_result_page.html`) and extracts journey information.

**Start IRB with the lib directory in the load path:**

```bash
irb -I lib
```

Then in IRB:

```ruby
# Add lib to load path (if not using -I flag)
$LOAD_PATH.unshift(File.expand_path("lib", Dir.pwd))

# Require the bot
require "bot/thetrainline"

# Define your search parameters
from = "London"                                    # Departure station
to = "Paris"                                       # Arrival station
departure_at = DateTime.new(2025, 4, 26, 10, 0, 0) # Desired departure time

# Search for available train journeys
segments = Bot::Thetrainline.find(from, to, departure_at)

# Process the results
if segments.empty?
  puts "No journeys found"
else
  puts "Found #{segments.length} journey(s):\n\n"

  segments.each_with_index do |segment, index|
    puts "Journey #{index + 1}:"
    puts "  From: #{segment[:departure_station]}"
    puts "  To: #{segment[:arrival_station]}"
    puts "  Departure: #{segment[:departure_at]}"
    puts "  Arrival: #{segment[:arrival_at]}"
    puts "  Duration: #{segment[:duration_in_minutes]} minutes (#{segment[:duration_in_minutes] / 60}h #{segment[:duration_in_minutes] % 60}m)"
    puts "  Changeovers: #{segment[:changeovers]}"
    puts "  Available fares:"

    segment[:fares].each do |fare|
      price = fare[:price_in_cents] / 100.0
      puts "    - #{fare[:name]}: #{price} #{fare[:currency]}"
    end
    puts "\n"
  end
end
```

**Example Output:**

```
Found 3 journey(s):

Journey 1:
  From: London
  To: Paris
  Departure: 2025-12-14T05:27:00+01:00
  Arrival: 2025-12-14T14:06:00+01:00
  Duration: 519 minutes (8h 39m)
  Changeovers: 2
  Available fares:
    - Standard: 149.99 EUR
    - First Class: 179.99 EUR

Journey 2:
  ...
```

**Note:** The bot currently reads from a static HTML fixture file. The `from` and `to` parameters are used for fallback values in the output, but the actual journey data comes from the fixture file.

### Using a Custom HTML File

You can provide a custom HTML file path for testing or using different fixture data:

```ruby
custom_html_path = "/path/to/your/search_result_page.html"
segments = Bot::Thetrainline.find(from, to, departure_at, html_file_path: custom_html_path)
```

## API Reference

### `Bot::Thetrainline.find(from, to, departure_at, html_file_path: nil)`

Searches for train trips and returns an array of segment hashes.

**Parameters:**

- `from` (String, required): Departure station name (exact string)
- `to` (String, required): Arrival station name (exact string)
- `departure_at` (DateTime, required): Desired departure time as a Ruby `DateTime` object
- `html_file_path` (String, optional): Path to HTML fixture file. Defaults to `search_result_page.html` in the project root.

**Returns:**

- `Array<Hash>`: Array of segment hashes, each containing:
  - `:departure_station` (String): Departure station name
  - `:departure_at` (DateTime): Departure date and time
  - `:arrival_station` (String): Arrival station name
  - `:arrival_at` (DateTime): Arrival date and time
  - `:service_agencies` (Array<String>): Service agencies (default: `["thetrainline"]`)
  - `:duration_in_minutes` (Integer): Journey duration in minutes
  - `:changeovers` (Integer): Number of train changes required
  - `:products` (Array<String>): Product types (default: `["train"]`)
  - `:fares` (Array<Hash>): Available fare options, each containing:
    - `:name` (String): Fare name (e.g., "Standard", "First Class")
    - `:price_in_cents` (Integer): Price in cents
    - `:currency` (String): Currency code (e.g., "EUR", "GBP")

**Example Return Value:**

```ruby
[
  {
    departure_station: "London",
    departure_at: #<DateTime: 2025-12-14T05:27:00+01:00>,
    arrival_station: "Paris",
    arrival_at: #<DateTime: 2025-12-14T14:06:00+01:00>,
    service_agencies: ["thetrainline"],
    duration_in_minutes: 519,
    changeovers: 2,
    products: ["train"],
    fares: [
      { name: "Standard", price_in_cents: 14999, currency: "EUR" },
      { name: "First Class", price_in_cents: 17999, currency: "EUR" }
    ]
  }
]
```

## How to Run

### Interactive Ruby Session

Start IRB with the lib directory in the load path:

```bash
irb -I lib
```

Then require the bot:

```ruby
require "bot/thetrainline"

from = "London"
to = "Paris"
departure_at = DateTime.new(2025, 4, 26, 10, 0, 0)

segments = Bot::Thetrainline.find(from, to, departure_at)
puts segments.inspect

segments.each do |segment|
  puts "\n=== Journey ==="
  puts "From: #{segment[:departure_station]}"
  puts "To: #{segment[:arrival_station]}"
  puts "Departure: #{segment[:departure_at]}"
  puts "Arrival: #{segment[:arrival_at]}"
  puts "Duration: #{segment[:duration_in_minutes]} minutes"
  puts "Changeovers: #{segment[:changeovers]}"
  puts "\nFares:"
  segment[:fares].each do |fare|
    price = fare[:price_in_cents] / 100.0
    puts "  - #{fare[:name]}: #{price} #{fare[:currency]}"
  end
end
```

## Testing

The project uses RSpec for behavior-driven testing. Tests focus on public interfaces and behavior rather than implementation details.

### Running Tests

Run all tests:

```bash
bundle exec rspec
```

Run tests with documentation format:

```bash
bundle exec rspec --format documentation
```

Run a specific test file:

```bash
bundle exec rspec spec/bot/thetrainline_spec.rb
```

Run tests matching a pattern:

```bash
bundle exec rspec --example "returns segments"
```

### Test Structure

- `spec/bot/thetrainline_spec.rb`: Main integration tests for `Bot::Thetrainline.find`
- `spec/bot/thetrainline/searcher_spec.rb`: Tests for `Searcher` class
- `spec/bot/thetrainline/html_data_extractor_spec.rb`: Tests for `HtmlDataExtractor` class
- `spec/bot/thetrainline/scraped_data_parser_spec.rb`: Tests for `ScrapedDataParser` class

### Test Fixtures

The project uses `search_result_page.html` in the project root as the primary fixture file. This file contains a static HTML structure representing a TheTrainline search results page with `data-test` attributes for reliable DOM extraction.

## Code Style

The project uses RuboCop with the Shopify style guide for code quality and consistency.

### Running RuboCop

Check for style violations:

```bash
bundle exec rubocop
```

Auto-correct violations where possible:

```bash
bundle exec rubocop -a
```

### Running Both Tests and Linting

The default Rake task runs both RuboCop and RSpec:

```bash
bundle exec rake
```

## Project Structure

```
lanes-bot/
├── lib/
│   └── bot/
│       └── thetrainline/
│           ├── html_data_extractor.rb    # DOM extraction logic
│           ├── scraped_data_parser.rb     # Data transformation
│           ├── searcher.rb                # HTML file reading
│           └── thetrainline.rb            # Main entry point
├── spec/
│   ├── bot/
│   │   └── thetrainline/
│   │       ├── html_data_extractor_spec.rb
│   │       ├── scraped_data_parser_spec.rb
│   │       ├── searcher_spec.rb
│   │       └── thetrainline_spec.rb
│   ├── fixtures/                           # Test fixtures
│   ├── support/                            # Test support files
│   └── spec_helper.rb                      # RSpec configuration
├── search_result_page.html                 # Primary HTML fixture
├── Gemfile                                 # Dependencies
├── Gemfile.lock                            # Locked dependencies
├── Rakefile                                # Rake tasks
└── README.md                               # This file
```

## Dependencies

- **nokogiri** (~> 1.15): HTML parsing and DOM manipulation
- **rspec** (~> 3.12): Testing framework
- **rubocop** (~> 1.57): Code style checker
- **rubocop-rspec** (~> 2.25): RSpec-specific RuboCop rules
- **rubocop-shopify** (~> 2.14): Shopify Ruby style guide
- **httparty** (~> 0.21): HTTP client (for future live scraping)
- **pry** (~> 0.15): Interactive debugging
