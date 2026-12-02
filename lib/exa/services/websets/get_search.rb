# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class GetSearch
        def initialize(connection, webset_id:, id:)
          @connection = connection
          @webset_id = webset_id
          @id = id
        end

        def call
          response = @connection.get(
            "/websets/v0/websets/#{@webset_id}/searches/#{@id}"
          )
          Resources::WebsetSearch.from_response(response.body)
        end
      end
    end
  end
end
