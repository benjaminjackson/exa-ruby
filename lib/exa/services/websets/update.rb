# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class Update
        def initialize(connection, id:, **params)
          @connection = connection
          @id = id
          @params = params
        end

        def call
          response = @connection.post("/websets/v0/websets/#{@id}", @params)
          Resources::Webset.from_response(response.body)
        end
      end
    end
  end
end
