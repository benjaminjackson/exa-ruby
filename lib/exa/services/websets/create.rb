# frozen_string_literal: true

require_relative "create_validator"
require_relative "../websets_parameter_converter"

module Exa
  module Services
    module Websets
      class Create
        def initialize(connection, **params)
          @connection = connection
          @params = params
        end

        def call
          # Validate parameters before making the API call
          CreateValidator.validate!(@params)

          # Convert Ruby snake_case params to API camelCase
          converted_params = WebsetsParameterConverter.convert(@params)

          response = @connection.post("/websets/v0/websets", converted_params)
          Resources::Webset.from_response(response.body)
        end
      end
    end
  end
end
