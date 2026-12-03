# frozen_string_literal: true

require "test_helper"

module Exa
  module Services
    module Websets
      class ListTest < Minitest::Test
        def setup
          super
          @connection = Exa::Connection.build(api_key: "test_key")
        end

        def test_initialize_with_connection_and_params
          service = List.new(@connection, limit: 10)

          assert_instance_of List, service
        end

        def test_call_gets_websets_list_endpoint
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .to_return(
              status: 200,
              body: {
                data: [],
                hasMore: false,
                nextCursor: nil
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = List.new(@connection)
          service.call

          assert_requested :get, "https://api.exa.ai/websets/v0/websets"
        end

        def test_call_returns_webset_collection_object
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .to_return(
              status: 200,
              body: {
                data: [
                  { id: "ws_123", object: "webset", status: "idle", externalId: "ext_1", createdAt: "2025-01-01T00:00:00Z" }
                ],
                hasMore: true,
                nextCursor: "cursor_abc"
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = List.new(@connection)
          result = service.call

          assert_instance_of Exa::Resources::WebsetCollection, result
          assert_equal 1, result.data.length
          assert_equal true, result.has_more
          assert_equal "cursor_abc", result.next_cursor
          assert result.data.all? { |webset| webset.is_a?(Exa::Resources::Webset) }
          assert_equal "ext_1", result.data.first.external_id
          assert_equal "2025-01-01T00:00:00Z", result.data.first.created_at
        end

        def test_call_sends_pagination_parameters
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .with(query: hash_including("cursor" => "next_page", "limit" => "20"))
            .to_return(
              status: 200,
              body: {
                data: [],
                hasMore: false,
                nextCursor: nil
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = List.new(@connection, cursor: "next_page", limit: 20)
          service.call

          assert_requested :get, "https://api.exa.ai/websets/v0/websets",
                           query: hash_including("cursor" => "next_page", "limit" => "20")
        end

        def test_call_raises_unauthorized_on_401
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .to_return(
              status: 401,
              body: { error: "Invalid API key" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = List.new(@connection)

          assert_raises(Exa::Unauthorized) do
            service.call
          end
        end

        def test_call_raises_server_error_on_500
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .to_return(
              status: 500,
              body: { error: "Internal server error" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = List.new(@connection)

          assert_raises(Exa::InternalServerError) do
            service.call
          end
        end

        def test_call_sends_the_search_query_parameter
          stub_request(:get, "https://api.exa.ai/websets/v0/websets")
            .with(query: { search: "fintech" })
            .to_return(status: 200, body: { data: [], hasMore: false }.to_json, headers: { "Content-Type" => "application/json" })

          List.new(@connection, search: "fintech").call

          assert_requested :get, "https://api.exa.ai/websets/v0/websets?search=fintech"
        end
      end
    end
  end
end
