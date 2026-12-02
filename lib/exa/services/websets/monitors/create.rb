# frozen_string_literal: true

module Exa
  module Services
    module Websets
      module Monitors
        class Create
          def initialize(connection, webset_id:, cadence:, behavior:, **params)
            @connection = connection
            @webset_id = webset_id
            @cadence = cadence
            @behavior = behavior
            @params = params
          end

          def call
            response = @connection.post(
              "/websets/v0/monitors",
              {
                websetId: @webset_id,
                cadence: @cadence,
                behavior: @behavior
              }.merge(@params)
            )
            Resources::Monitor.from_response(response.body)
          end
        end
      end
    end
  end
end
