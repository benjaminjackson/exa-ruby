# frozen_string_literal: true

require "test_helper"

class ImportFormatterTest < Minitest::Test
  def setup
    super
    @collection = Exa::Resources::ImportCollection.new(
      data: [
        Exa::Resources::Import.from_response(
          "id" => "import_1", "object" => "import", "status" => "completed", "format" => "csv",
          "entity" => { "type" => "company" }, "title" => "Series A AI startups", "count" => 42,
          "createdAt" => "2025-01-01T00:00:00Z", "updatedAt" => "2025-01-01T01:00:00Z"
        ),
        Exa::Resources::Import.from_response(
          "id" => "import_2", "object" => "import", "status" => "failed",
          "failedReason" => "invalid_format"
        )
      ],
      has_more: true,
      next_cursor: "cursor_xyz"
    )
  end

  def test_formats_collection_as_pretty
    output = Exa::CLI::Formatters::ImportFormatter.format_collection(@collection, "pretty")

    assert_includes output, "Imports (2 items)"
    assert_includes output, "Import ID:     import_1"
    assert_includes output, "Title:         Series A AI startups"
    assert_includes output, "Format:        csv"
    assert_includes output, "Entity Type:   company"
    assert_includes output, "Count:         42"
    assert_includes output, "Created:       2025-01-01T00:00:00Z"
    assert_includes output, "Updated:       2025-01-01T01:00:00Z"
    assert_includes output, "Failed Reason: invalid_format"
    assert_includes output, "Next Cursor:   cursor_xyz"
  end

  def test_formats_collection_as_text
    output = Exa::CLI::Formatters::ImportFormatter.format_collection(@collection, "text")

    assert_includes output, "Imports (2 items):"
    assert_includes output, "  import_1"
    assert_includes output, "  Status: completed"
    assert_includes output, "  Title: Series A AI startups"
    assert_includes output, "  Count: 42"
    assert_includes output, "  import_2"
  end

  def test_formats_collection_as_json_with_snake_case_keys
    output = Exa::CLI::Formatters::ImportFormatter.format_collection(@collection, "json")
    result = JSON.parse(output)

    assert_equal 2, result["data"].length
    assert_equal "2025-01-01T00:00:00Z", result["data"][0]["created_at"]
    assert_equal "invalid_format", result["data"][1]["failed_reason"]
    assert_equal true, result["has_more"]
    assert_equal "cursor_xyz", result["next_cursor"]
  end
end
