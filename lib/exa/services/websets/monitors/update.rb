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
            Resources::Monitor.from_response(response.body)
          end
        end
      end
    end
  end
end
