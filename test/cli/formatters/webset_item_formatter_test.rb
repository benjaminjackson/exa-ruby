# frozen_string_literal: true

require "test_helper"

class WebsetItemFormatterTest < Minitest::Test
  Formatter = Exa::CLI::Formatters::WebsetItemFormatter

  def company_body
    {
      "id" => "witem_01jq8m3kx7",
      "object" => "webset_item",
      "source" => "search",
      "sourceId" => "wsearch_01jq8m2a4b",
      "websetId" => "webset_01jq8m1z0y",
      "properties" => {
        "type" => "company",
        "url" => "https://www.anthropic.com",
        "description" => "AI safety company building reliable, interpretable AI systems",
        "company" => { "name" => "Anthropic", "location" => "San Francisco, CA" }
      },
      "createdAt" => "2025-03-01T12:00:00Z",
      "updatedAt" => "2025-03-01T12:05:00Z"
    }
  end

  def company_item
    Exa::Resources::WebsetItem.from_response(company_body)
  end

  # One item per type, each keeping its title in a different part of properties
  def items_of_every_type
    [
      company_body,
      { "id" => "witem_person", "properties" => { "type" => "person", "url" => "https://www.linkedin.com/in/jensen-huang", "person" => { "name" => "Jensen Huang" } } },
      { "id" => "witem_article", "properties" => { "type" => "article", "url" => "https://techcrunch.com/2025/01/15/ai-infrastructure-series-a", "article" => { "title" => "AI infrastructure startups raise record Series A rounds" } } },
      { "id" => "witem_paper", "properties" => { "type" => "research_paper", "url" => "https://arxiv.org/abs/1706.03762", "researchPaper" => { "title" => "Attention Is All You Need" } } },
      { "id" => "witem_custom", "properties" => { "type" => "custom", "url" => "https://github.com/rails/rails", "custom" => { "title" => "Ruby on Rails" } } }
    ].map { |body| Exa::Resources::WebsetItem.from_response(body) }
  end

  def collection
    Exa::Resources::WebsetItemCollection.new(data: items_of_every_type, has_more: true, next_cursor: "cursor_page2")
  end

  def test_pretty_shows_url_title_and_description_from_properties
    output = Formatter.format(company_item, "pretty")

    assert_includes output, "Item ID:       witem_01jq8m3kx7"
    assert_includes output, "Type:          company"
    assert_includes output, "URL:           https://www.anthropic.com"
    assert_includes output, "Title:         Anthropic"
    assert_includes output, "Description:   AI safety company building reliable, interpretable AI systems"
    assert_includes output, "Created:       2025-03-01T12:00:00Z"
    refute_includes output, "Status:"
  end

  def test_text_shows_url_title_and_description_from_properties
    output = Formatter.format(company_item, "text")

    assert_includes output, "URL: https://www.anthropic.com"
    assert_includes output, "Title: Anthropic"
    assert_includes output, "Description: AI safety company building reliable, interpretable AI systems"
    refute_includes output, "Status:"
  end

  def test_json_uses_snake_case_keys
    result = JSON.parse(Formatter.format(company_item, "json"))

    assert_equal "webset_01jq8m1z0y", result["webset_id"]
    assert_equal "Anthropic", result["properties"]["company"]["name"]
  end

  def test_collection_pretty_shows_title_for_every_type
    output = Formatter.format_collection(collection, "pretty")

    ["Anthropic", "Jensen Huang", "AI infrastructure startups raise record Series A rounds",
     "Attention Is All You Need", "Ruby on Rails"].each do |title|
      assert_includes output, "Title:         #{title}"
    end
    assert_includes output, "URL:           https://arxiv.org/abs/1706.03762"
    assert_includes output, "Next Cursor:   cursor_page2"
    refute_includes output, "Status:"
  end

  def test_collection_text_shows_title_for_every_type
    output = Formatter.format_collection(collection, "text")

    ["Anthropic", "Jensen Huang", "AI infrastructure startups raise record Series A rounds",
     "Attention Is All You Need", "Ruby on Rails"].each do |title|
      assert_includes output, "Title: #{title}"
    end
    assert_includes output, "URL: https://github.com/rails/rails"
    assert_includes output, "More available (cursor: cursor_page2)"
  end

  def test_collection_json_returns_items_as_hashes
    result = JSON.parse(Formatter.format_collection(collection, "json"))

    assert_equal "webset_01jq8m1z0y", result["data"][0]["webset_id"]
  end

  def test_item_without_properties_does_not_raise
    item = Exa::Resources::WebsetItem.new(id: "witem_bare")

    assert_equal "Item ID:       witem_bare", Formatter.format(item, "pretty")
    assert_equal "Item: witem_bare", Formatter.format(item, "text")
  end

  def test_item_with_unknown_type_shows_no_title
    item = Exa::Resources::WebsetItem.from_response(
      "id" => "witem_other",
      "properties" => { "type" => "podcast_episode", "url" => "https://www.lennyspodcast.com/episodes" }
    )

    output = Formatter.format(item, "pretty")

    assert_includes output, "URL:           https://www.lennyspodcast.com/episodes"
    refute_includes output, "Title:"
  end
end
