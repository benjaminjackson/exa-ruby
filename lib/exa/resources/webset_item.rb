# frozen_string_literal: true

module Exa
  module Resources
    # Represents one item in a webset: a web entity (company, person, article,
    # research paper or custom) found by a search or import.
    #
    # properties, evaluations and enrichments stay as the API returns them.
    class WebsetItem < Struct.new(
      :id,
      :object,
      :source,
      :source_id,
      :source_entity_id,
      :scope_id,
      :webset_id,
      :properties,
      :evaluations,
      :enrichments,
      :created_at,
      :updated_at,
      keyword_init: true
    )
      def initialize(
        id:,
        object: nil,
        source: nil,
        source_id: nil,
        source_entity_id: nil,
        scope_id: nil,
        webset_id: nil,
        properties: nil,
        evaluations: nil,
        enrichments: nil,
        created_at: nil,
        updated_at: nil
      )
        super
        freeze
      end

      # Build from a raw API response body (camelCase keys).
      def self.from_response(body)
        new(
          id: body["id"],
          object: body["object"],
          source: body["source"],
          source_id: body["sourceId"],
          source_entity_id: body["sourceEntityId"],
          scope_id: body["scopeId"],
          webset_id: body["websetId"],
          properties: body["properties"],
          evaluations: body["evaluations"],
          enrichments: body["enrichments"],
          created_at: body["createdAt"],
          updated_at: body["updatedAt"]
        )
      end

      def to_h
        {
          id: id,
          object: object,
          source: source,
          source_id: source_id,
          source_entity_id: source_entity_id,
          scope_id: scope_id,
          webset_id: webset_id,
          properties: properties,
          evaluations: evaluations,
          enrichments: enrichments,
          created_at: created_at,
          updated_at: updated_at
        }.compact
      end
    end
  end
end
