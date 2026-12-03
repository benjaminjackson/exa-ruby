# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class UpdateImport
        def initialize(connection, id:, **params)
          @connection = connection
          @id = id
          @params = params
        end

        def call
          response = @connection.patch("/websets/v0/imports/#{@id}", @params)
          Resources::Import.from_response(response.body)
        end
      end
    end
  end
end
