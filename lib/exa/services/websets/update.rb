# frozen_string_literal: true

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
          @params.each_key do |key|
            next if ALLOWED_KEYS.include?(key)

            raise ArgumentError, "update_webset accepts only title and metadata, not #{key}; externalId cannot be changed after creation"
          end
          validate_title!(@params[:title]) if @params.key?(:title)
          validate_metadata!(@params[:metadata]) unless @params[:metadata].nil?
        end

        def validate_title!(title)
          raise ArgumentError, "title must be a non-empty String" unless title.is_a?(String) && !title.empty?
        end

        def validate_metadata!(metadata)
          raise ArgumentError, "metadata must be a Hash" unless metadata.is_a?(Hash)

          metadata.each do |key, value|
            raise ArgumentError, "metadata key '#{key}' cannot exceed 250 characters" if key.to_s.length > 250
            raise ArgumentError, "metadata values must be Strings" unless value.is_a?(String)
            raise ArgumentError, "metadata value for '#{key}' cannot exceed 1000 characters" if value.length > 1000
          end
        end
      end
    end
  end
end
