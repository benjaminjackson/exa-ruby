# frozen_string_literal: true

require "test_helper"

module Exa
  module Services
    module Websets
      class ListImportsTest < Minitest::Test
        def setup
          super
          @connection = Exa::Connection.build(api_key: "test_key")
        end

        def test_initialize_with_connection_and_params
          service = ListImports.new(@connection, limit: 10)

          assert_instance_of ListImports, service
        end

        def test_call_gets_imports_list_endpoint
          stub_request(:get, "https://api.exa.ai/websets/v0/imports")
            .to_return(
              status: 200,
              body: {
                data: [],
                hasMore: false,
                nextCursor: nil
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = ListImports.new(@connection)
          service.call

          assert_requested :get, "https://api.exa.ai/websets/v0/imports"
        end

        def test_call_returns_import_collection_object
          stub_request(:get, "https://api.exa.ai/websets/v0/imports")
            .to_return(
              status: 200,
              body: {
                data: [
                  {
                    id: "import_123",
                    object: "import",
                    status: "pending",
                    format: "csv",
                    entity: { type: "company" },
                    title: "Test Import",
                    count: 50,
                    createdAt: "2023-11-07T05:31:56Z",
                    updatedAt: "2023-11-07T05:31:56Z"
                  }
                ],
                hasMore: true,
                nextCursor: "cursor_xyz"
              }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = ListImports.new(@connection)
          result = service.call

          assert_instance_of Exa::Resources::ImportCollection, result
          assert_equal 1, result.data.length
          assert_equal true, result.has_more
          assert_equal "cursor_xyz", result.next_cursor
          assert result.data.all? { |import| import.is_a?(Exa::Resources::Import) }
          assert_equal "2023-11-07T05:31:56Z", result.data.first.created_at
          assert_equal [result.data.first.to_h], result.to_h[:data]
        end

        def test_call_sends_pagination_parameters
          stub_request(:get, "https://api.exa.ai/websets/v0/imports")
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

          service = ListImports.new(@connection, cursor: "next_page", limit: 20)
          service.call

          assert_requested :get, "https://api.exa.ai/websets/v0/imports",
                           query: hash_including("cursor" => "next_page", "limit" => "20")
        end

        def test_call_raises_unauthorized_on_401
          stub_request(:get, "https://api.exa.ai/websets/v0/imports")
            .to_return(
              status: 401,
              body: { error: "Invalid API key" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = ListImports.new(@connection)

          assert_raises(Exa::Unauthorized) do
            service.call
          end
        end

        def test_call_raises_server_error_on_500
          stub_request(:get, "https://api.exa.ai/websets/v0/imports")
            .to_return(
              status: 500,
              body: { error: "Internal server error" }.to_json,
              headers: { "Content-Type" => "application/json" }
            )

          service = ListImports.new(@connection)

          assert_raises(Exa::InternalServerError) do
            service.call
          end
        end
      end
    end
  end
end
