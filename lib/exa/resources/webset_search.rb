# frozen_string_literal: true

module Exa
  module Resources
    # Represents a search operation within a webset
    #
    # A search finds entities matching specific criteria and can either
    # override existing webset items or append to them.
    class WebsetSearch < Struct.new(
      :id,
      :object,
      :status,
      :webset_id,
      :query,
      :entity,
      :criteria,
      :count,
      :max_people_per_company,
      :behavior,
      :exclude,
      :scope,
      :progress,
      :recall,
      :metadata,
      :canceled_at,
      :canceled_reason,
      :created_at,
      :updated_at,
      keyword_init: true
    )
      def initialize(
        id:,
        object:,
        status:,
        webset_id: nil,
        query: nil,
        entity: nil,
        criteria: nil,
        count: nil,
        max_people_per_company: nil,
        behavior: nil,
        exclude: nil,
        scope: nil,
        progress: nil,
        recall: nil,
        metadata: nil,
        canceled_at: nil,
        canceled_reason: nil,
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
          status: body["status"],
          webset_id: body["websetId"],
          query: body["query"],
          entity: body["entity"],
          criteria: body["criteria"],
          count: body["count"],
          max_people_per_company: body["maxPeoplePerCompany"],
          behavior: body["behavior"],
          exclude: body["exclude"],
          scope: body["scope"],
          progress: body["progress"],
          recall: body["recall"],
          metadata: body["metadata"],
          canceled_at: body["canceledAt"],
          canceled_reason: body["canceledReason"],
          created_at: body["createdAt"],
          updated_at: body["updatedAt"]
        )
      end

      # Status helper methods
      def created?
        status == "created"
      end

      def pending?
        status == "pending"
      end

      def running?
        status == "running"
      end

      def completed?
        status == "completed"
      end

      def failed?
        status == "failed"
      end

      def canceled?
        status == "canceled"
      end

      def in_progress?
        created? || pending? || running?
      end

      # Behavior helper methods
      def override?
        behavior == "override"
      end

      def append?
        behavior == "append"
      end

      def to_h
        {
          id: id,
          object: object,
          status: status,
          webset_id: webset_id,
          query: query,
          entity: entity,
          criteria: criteria,
          count: count,
          max_people_per_company: max_people_per_company,
          behavior: behavior,
          exclude: exclude,
          scope: scope,
          progress: progress,
          recall: recall,
          metadata: metadata,
          canceled_at: canceled_at,
          canceled_reason: canceled_reason,
          created_at: created_at,
          updated_at: updated_at
        }.compact
      end
    end
  end
end
