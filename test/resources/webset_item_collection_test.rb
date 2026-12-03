# frozen_string_literal: true

require "test_helper"

module Exa
  module Resources
    class WebsetItemCollectionTest < Minitest::Test
      def test_to_h_returns_each_item_as_hash
        item = WebsetItem.new(
          id: "witem_01jq8m3kx7",
          webset_id: "webset_01jq8m1z0y",
          properties: { "type" => "company", "url" => "https://www.anthropic.com" }
        )
        collection = WebsetItemCollection.new(data: [item], has_more: true, next_cursor: "cursor_page2")

        hash = collection.to_h

        assert_equal [item.to_h], hash[:data]
        assert_equal true, hash[:has_more]
        assert_equal "cursor_page2", hash[:next_cursor]
      end
    end
  end
end
