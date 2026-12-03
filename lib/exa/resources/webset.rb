# frozen_string_literal: true

module Exa
  module Resources
    # Represents a webset from the Exa API
    #
    # A webset is a collection of web entities (companies, people, etc.)
    # discovered through searches, imports, and enrichments.
    class Webset < Struct.new(
      :id,
      :object,
      :status,
      :external_id,
      :title,
      :searches,
      :imports,
      :enrichments,
      :monitors,
      :excludes,
      :metadata,
      :created_at,
      :updated_at,
      :items,
      :dashboard_url,
      keyword_init: true
    )
      def initialize(
        id:,
        object:,
        status:,
        external_id: nil,
        title: nil,
        searches: nil,
        imports: nil,
        enrichments: nil,
        monitors: nil,
        excludes: nil,
        metadata: nil,
        created_at: nil,
        updated_at: nil,
        items: nil,
        dashboard_url: nil
      )
        super
        freeze
      end

      # Build from a raw API response body (camelCase keys).
      def self.from_response(body)
        new(
          id: body["id"],
          object: body["object"],
          status: body["status"],
          dashboard_url: body["dashboardUrl"],
          external_id: body["externalId"],
          title: body["title"],
          searches: body["searches"],
          imports: body["imports"],
          enrichments: body["enrichments"],
          monitors: body["monitors"],
          excludes: body["excludes"],
          metadata: body["metadata"],
          created_at: body["createdAt"],
          updated_at: body["updatedAt"],
          items: body["items"]&.map { |item| WebsetItem.from_response(item) }
        )
      end

      def idle?
        status == "idle"
      end

      def pending?
        status == "pending"
      end

      def running?
        status == "running"
      end

      def paused?
        status == "paused"
      end

      def to_h
        {
          id: id,
          object: object,
          status: status,
          external_id: external_id,
          title: title,
          searches: searches,
          imports: imports,
          enrichments: enrichments,
          monitors: monitors,
          excludes: excludes,
          metadata: metadata,
          created_at: created_at,
          updated_at: updated_at,
          items: items&.map(&:to_h),
          dashboard_url: dashboard_url
        }.compact
      end
    end
  end
end
