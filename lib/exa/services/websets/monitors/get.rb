# frozen_string_literal: true

module Exa
  module Services
    module Websets
      module Monitors
        class Get
          def initialize(connection, id:, **params)
            @connection = connection
            @id = id
            @params = params
          end

          def call
            response = @connection.get("/websets/v0/monitors/#{@id}", @params)
            Resources::Monitor.from_response(response.body)
          end
        end
      end
    end
  end
end
