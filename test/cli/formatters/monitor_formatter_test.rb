# frozen_string_literal: true

require "test_helper"

class MonitorFormatterTest < Minitest::Test
  def setup
    super
    @monitor = Exa::Resources::Monitor.new(
      id: "mon_123",
      object: "monitor",
      status: "enabled",
      webset_id: "ws_abc",
      cadence: {"cron" => "0 0 * * *", "timezone" => "America/New_York"},
      behavior: {"type" => "search", "config" => {"query" => "AI startups", "count" => 50}},
      created_at: "2025-01-01T00:00:00Z",
      updated_at: "2025-01-01T01:00:00Z"
    )
  end

  def test_formats_monitor_as_json
    output = Exa::CLI::Formatters::MonitorFormatter.format(@monitor, "json")
    result = JSON.parse(output)

    assert_equal "mon_123", result["id"]
    assert_equal "monitor", result["object"]
    assert_equal "enabled", result["status"]
    assert_equal "ws_abc", result["webset_id"]
  end

  def test_formats_monitor_as_pretty
    output = Exa::CLI::Formatters::MonitorFormatter.format(@monitor, "pretty")

    # Verify it's NOT JSON (should not be parseable as JSON)
    assert_raises(JSON::ParserError) { JSON.parse(output) }

    # Verify presence of key fields in human-readable format
    assert_includes output, "mon_123"
    assert_includes output, "enabled"
    assert_includes output, "ws_abc"
    assert_includes output, "AI startups"

    # Verify it has structured formatting with aligned labels
    assert_includes output, "Monitor ID:"
    assert_includes output, "Status:"
  end

  def test_formats_monitor_as_text
    output = Exa::CLI::Formatters::MonitorFormatter.format(@monitor, "text")

    assert_includes output, "mon_123"
    assert_includes output, "enabled"
    assert_includes output, "ws_abc"
  end

  def test_formats_collection_as_json
    collection = Exa::Resources::MonitorCollection.new(
      data: [
        Exa::Resources::Monitor.from_response({"id" => "mon_1", "status" => "enabled", "websetId" => "ws_1"}),
        Exa::Resources::Monitor.from_response({"id" => "mon_2", "status" => "disabled", "websetId" => "ws_2"})
      ],
      has_more: true,
      next_cursor: "cursor_abc"
    )

    output = Exa::CLI::Formatters::MonitorFormatter.format_collection(collection, "json")
    result = JSON.parse(output)

    assert_equal 2, result["data"].length
    assert_equal true, result["has_more"]
    assert_equal "cursor_abc", result["next_cursor"]
    assert_equal "ws_1", result["data"][0]["webset_id"]
  end

  def test_formats_collection_as_pretty
    collection = Exa::Resources::MonitorCollection.new(
      data: [
        Exa::Resources::Monitor.from_response(
          "id" => "mon_1",
          "status" => "enabled",
          "websetId" => "ws_1",
          "cadence" => {"cron" => "0 9 * * 1", "timezone" => "America/New_York"},
          "behavior" => {"type" => "search", "config" => {"query" => "Series A climate tech startups", "count" => 10}},
          "createdAt" => "2026-01-01T00:00:00Z",
          "updatedAt" => "2026-01-02T00:00:00Z"
        )
      ],
      has_more: false
    )

    output = Exa::CLI::Formatters::MonitorFormatter.format_collection(collection, "pretty")

    # Verify it's NOT JSON (should not be parseable as JSON)
    assert_raises(JSON::ParserError) { JSON.parse(output) }

    # Verify presence of key fields in human-readable format
    assert_includes output, "mon_1"
    assert_includes output, "enabled"
    assert_includes output, "1 items"

    # Verify it has structured formatting
    assert_includes output, "Monitor ID:"
    assert_includes output, "Webset ID:     ws_1"
    assert_includes output, "Cron:          0 9 * * 1"
    assert_includes output, "Timezone:      America/New_York"
    assert_includes output, "Query:         Series A climate tech startups"
    assert_includes output, "Created:       2026-01-01T00:00:00Z"
    assert_includes output, "Updated:       2026-01-02T00:00:00Z"
  end

  def test_formats_collection_as_text
    collection = Exa::Resources::MonitorCollection.new(
      data: [
        Exa::Resources::Monitor.from_response({"id" => "mon_1", "status" => "enabled", "websetId" => "ws_1"}),
        Exa::Resources::Monitor.from_response({"id" => "mon_2", "status" => "disabled", "websetId" => "ws_2"})
      ],
      has_more: false
    )

    output = Exa::CLI::Formatters::MonitorFormatter.format_collection(collection, "text")

    assert_includes output, "mon_1"
    assert_includes output, "mon_2"
    assert_includes output, "enabled"
    assert_includes output, "disabled"
    assert_includes output, "  Webset: ws_1"
  end

  def test_toon_format_returns_toon_string
    output = Exa::CLI::Formatters::MonitorFormatter.format(@monitor, "toon")

    assert_instance_of String, output
    assert_includes output, "mon_123"

    # TOON should be more compact than JSON
    json_output = Exa::CLI::Formatters::MonitorFormatter.format(@monitor, "json")
    assert output.length < json_output.length
  end

  def test_format_collection_toon_format_returns_toon_string
    collection = Exa::Resources::MonitorCollection.new(
      data: [
        Exa::Resources::Monitor.from_response({"id" => "mon_1", "status" => "enabled", "websetId" => "ws_1"}),
        Exa::Resources::Monitor.from_response({"id" => "mon_2", "status" => "disabled", "websetId" => "ws_2"})
      ],
      has_more: false
    )

    output = Exa::CLI::Formatters::MonitorFormatter.format_collection(collection, "toon")

    assert_instance_of String, output
    assert_includes output, "mon_1"

    # TOON should be more compact than JSON
    json_output = Exa::CLI::Formatters::MonitorFormatter.format_collection(collection, "json")
    assert output.length < json_output.length
  end
end
