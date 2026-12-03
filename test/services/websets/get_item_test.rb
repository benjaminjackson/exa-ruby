# frozen_string_literal: true

require "test_helper"

module Exa
  module Services
    module Websets
      class GetItemTest < Minitest::Test
        def setup
          super
          @connection = Exa::Connection.build(api_key: "test_key")
        end

        def test_initialize_with_connection_webset_id_and_item_id
          service = GetItem.new(@connection, webset_id: "ws_123", id: "item_456")

          assert_instance_of GetItem, service
        end

        def test_call_gets_item_by_id
          stub_request(:get, "https://api.exa.ai/websets/v0/websets/ws_123/items/item_456")
            .to_return(
              status: 200,
              body: {
                id: "item_456",
                object: "webset.item",
                url: "https://example.com",
                title: "Example Company",
                createdAt: "2024-01-15T10:30:00Z"
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = GetItem.new(@connection, webset_id: "ws_123", id: "item_456")
          service.call

          assert_requested :get, "https://api.exa.ai/websets/v0/websets/ws_123/items/item_456"
        end

        def test_call_returns_webset_item
          stub_request(:get, "https://api.exa.ai/websets/v0/websets/ws_123/items/item_789")
            .to_return(
              status: 200,
              body: {
                id: "item_789",
                object: "webset_item",
                source: "search",
                sourceId: "wsearch_01jq8m2a4b",
                websetId: "ws_123",
                properties: {
                  type: "company",
                  url: "https://www.anthropic.com",
                  description: "AI safety company building reliable, interpretable AI systems",
                  company: { name: "Anthropic" }
                },
                createdAt: "2025-03-01T12:00:00Z",
                updatedAt: "2025-03-01T12:05:00Z"
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )
        
          service = GetItem.new(@connection, webset_id: "ws_123", id: "item_789")
          result = service.call
        
          assert_instance_of Exa::Resources::WebsetItem, result
          assert_equal "item_789", result.id
          assert_equal "ws_123", result.webset_id
          assert_equal "https://www.anthropic.com", result.properties["url"]
          assert_equal "Anthropic", result.properties["company"]["name"]
        end

        def test_call_raises_not_found_on_404
          stub_request(:get, "https://api.exa.ai/websets/v0/websets/ws_123/items/nonexistent")
            .to_return(
              status: 404,
              body: { error: "Item not found" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = GetItem.new(@connection, webset_id: "ws_123", id: "nonexistent")

          assert_raises(Exa::NotFound) do
            service.call
          end
        end

        def test_call_raises_unauthorized_on_401
          stub_request(:get, "https://api.exa.ai/websets/v0/websets/ws_123/items/item_456")
            .to_return(
              status: 401,
              body: { error: "Invalid API key" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = GetItem.new(@connection, webset_id: "ws_123", id: "item_456")

          assert_raises(Exa::Unauthorized) do
            service.call
          end
        end
      end
    end
  end
end
