# frozen_string_literal: true

module Exa
  module Services
    module Websets
      class Retrieve
        def initialize(connection, id:, **params)
          @connection = connection
          @id = id
          @params = normalize_params(params)
        end

        def call
          response = @connection.get("/websets/v0/websets/#{@id}", @params)
          Resources::Webset.from_response(response.body)
        end

        private

        def normalize_params(params)
          # Convert expand array to comma-separated string for API compatibility
          if params[:expand].is_a?(Array)
            params[:expand] = params[:expand].join(",")
          end
          params
        end
      end
    end
  end
end
