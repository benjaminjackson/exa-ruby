# frozen_string_literal: true

require_relative "create_validator"

module Exa
  module Services
    module Websets
      class Update
        ALLOWED_KEYS = %i[title metadata].freeze

        def initialize(connection, id:, **params)
          @connection = connection
          @id = id
          @params = params
        end

        def call
          validate!
          response = @connection.post("/websets/v0/websets/#{@id}", @params)
          Resources::Webset.from_response(response.body)
        end

        private

        # The API's UpdateWebsetRequest takes only title and metadata, so refuse
        # anything else before a request is sent.
        def validate!
          unknown = @params.keys - ALLOWED_KEYS
          unless unknown.empty?
            message = "update_webset accepts only title and metadata, not #{unknown.join(', ')}"
            message += "; externalId cannot be changed after creation" if (unknown & %i[external_id externalId]).any?
            raise ArgumentError, message
          end
          CreateValidator.validate_title!(@params[:title]) if @params.key?(:title)
          CreateValidator.validate_metadata!(@params[:metadata]) unless @params[:metadata].nil?
        end
      end
    end
  end
end
