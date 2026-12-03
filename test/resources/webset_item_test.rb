# frozen_string_literal: true

require "test_helper"

module Exa
  module Resources
    class WebsetItemTest < Minitest::Test
      def api_body
        {
          "id" => "witem_01jq8m3kx7",
          "object" => "webset_item",
          "source" => "search",
          "sourceId" => "wsearch_01jq8m2a4b",
          "sourceEntityId" => "ent_anthropic",
          "scopeId" => "wscope_01jq8m2c9d",
          "websetId" => "webset_01jq8m1z0y",
          "properties" => {
            "type" => "company",
            "url" => "https://www.anthropic.com",
            "description" => "AI safety company building reliable, interpretable AI systems",
            "company" => { "name" => "Anthropic", "location" => "San Francisco, CA" }
          },
          "evaluations" => [{ "criterion" => "Series A or later AI infrastructure company", "satisfied" => "yes" }],
          "enrichments" => [{ "enrichmentId" => "wenrich_01", "format" => "number", "result" => ["1000"] }],
          "createdAt" => "2025-03-01T12:00:00Z",
          "updatedAt" => "2025-03-01T12:05:00Z"
        }
      end

      def test_from_response_maps_every_key
        item = WebsetItem.from_response(api_body)

        assert_equal "witem_01jq8m3kx7", item.id
        assert_equal "webset_item", item.object
        assert_equal "search", item.source
        assert_equal "wsearch_01jq8m2a4b", item.source_id
        assert_equal "ent_anthropic", item.source_entity_id
        assert_equal "wscope_01jq8m2c9d", item.scope_id
        assert_equal "webset_01jq8m1z0y", item.webset_id
        assert_equal api_body["properties"], item.properties
        assert_equal api_body["evaluations"], item.evaluations
        assert_equal api_body["enrichments"], item.enrichments
        assert_equal "2025-03-01T12:00:00Z", item.created_at
        assert_equal "2025-03-01T12:05:00Z", item.updated_at
      end

      def test_is_frozen
        assert WebsetItem.from_response(api_body).frozen?
      end

      def test_requires_id
        assert_raises(ArgumentError) { WebsetItem.new }
      end

      def test_to_h_drops_nil_values
        item = WebsetItem.new(id: "witem_01jq8m3kx7", properties: { "type" => "company" })

        assert_equal({ id: "witem_01jq8m3kx7", properties: { "type" => "company" } }, item.to_h)
      end

      def test_to_h_keeps_nested_values_unchanged
        hash = WebsetItem.from_response(api_body).to_h

        assert_equal "webset_01jq8m1z0y", hash[:webset_id]
        assert_equal api_body["properties"], hash[:properties]
        assert_equal "Anthropic", hash[:properties]["company"]["name"]
      end
    end
  end
end
