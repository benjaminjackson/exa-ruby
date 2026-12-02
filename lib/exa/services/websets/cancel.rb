# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class Cancel
        def initialize(connection, id:)
          @connection = connection
          @id = id
        end

        def call
          response = @connection.post("/websets/v0/websets/#{@id}/cancel", {})
          Resources::Webset.from_response(response.body)
        end
      end
    end
  end
end
