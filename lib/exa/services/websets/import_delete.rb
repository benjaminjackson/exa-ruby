# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class DeleteImport
        def initialize(connection, id:)
          @connection = connection
          @id = id
        end

        def call
          response = @connection.delete("/websets/v0/imports/#{@id}")
          Resources::Import.from_response(response.body)
        end
      end
    end
  end
end
