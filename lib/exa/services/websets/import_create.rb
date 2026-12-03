# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class CreateImport
        def initialize(connection, **params)
          @connection = connection
          @params = params
        end

        def call
          response = @connection.post(
            "/websets/v0/imports",
            @params
          )
          Resources::Import.from_response(response.body)
        end
      end
    end
  end
end
