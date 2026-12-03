# frozen_string_literal: true

module Exa
  module Services
    module Websets
      module Monitors
        module Runs
          class Get
            def initialize(connection, monitor_id:, id:, **params)
              @connection = connection
              @monitor_id = monitor_id
              @id = id
              @params = params
            end

            def call
              response = @connection.get("/websets/v0/monitors/#{@monitor_id}/runs/#{@id}", @params)
              Resources::MonitorRun.from_response(response.body)
            end
          end
        end
      end
    end
  end
end
