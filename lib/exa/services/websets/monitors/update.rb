# frozen_string_literal: true

module Exa
  module Services
    module Websets
      module Monitors
        class Update
          def initialize(connection, id:, **params)
            @connection = connection
            @id = id
            @params = params
          end

          VALID_STATUSES = %w[enabled disabled].freeze

          def call
            if @params.key?(:status) && !VALID_STATUSES.include?(@params[:status])
              raise ArgumentError, "status must be one of: #{VALID_STATUSES.join(', ')}"
            end

            response = @connection.patch("/websets/v0/monitors/#{@id}", @params)
            body = response.body

            Resources::Monitor.new(
              id: body["id"],
              object: body["object"],
              status: body["status"],
              webset_id: body["websetId"],
              cadence: body["cadence"],
              behavior: body["behavior"],
              last_run: body["lastRun"],
              next_run_at: body["nextRunAt"],
              metadata: body["metadata"],
              created_at: body["createdAt"],
              updated_at: body["updatedAt"]
            )
          end
        end
      end
    end
  end
end
