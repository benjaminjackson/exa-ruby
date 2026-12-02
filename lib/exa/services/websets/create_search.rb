# frozen_string_literal: true

require_relative "create_search_validator"
require_relative "../websets_parameter_converter"

module Exa
  module Services
    module Websets
      class CreateSearch
        def initialize(connection, webset_id:, **params)
          @connection = connection
          @webset_id = webset_id
          @params = params
        end

        def call
          CreateSearchValidator.validate!(@params)

          response = @connection.post(
            "/websets/v0/websets/#{@webset_id}/searches",
            WebsetsParameterConverter.convert(@params)
          )
          Resources::WebsetSearch.from_response(response.body)
        end
      end
    end
  end
end
