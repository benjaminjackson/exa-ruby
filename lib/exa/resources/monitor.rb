module Exa
  module Resources
    # Represents a webset monitor that automates updates on a schedule
    Monitor = Struct.new(
      :id,
      :object,
      :status,
      :webset_id,
      :cadence,
      :behavior,
      :last_run,
      :next_run_at,
      :metadata,
      :created_at,
      :updated_at,
      keyword_init: true
    ) do
      def initialize(**)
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
          cadence: body["cadence"],
          behavior: body["behavior"],
          last_run: body["lastRun"],
          next_run_at: body["nextRunAt"],
          metadata: body["metadata"],
          created_at: body["createdAt"],
          updated_at: body["updatedAt"]
        )
      end

      def freeze
        super
        cadence.freeze if cadence
        behavior.freeze if behavior
        self
      end

      def enabled?
        status == "enabled"
      end

      def disabled?
        status == "disabled"
      end

      def to_h
        {
          id: id,
          object: object,
          status: status,
          webset_id: webset_id,
          cadence: cadence,
          behavior: behavior,
          last_run: last_run,
          next_run_at: next_run_at,
          metadata: metadata,
          created_at: created_at,
          updated_at: updated_at
        }.compact
      end
    end
  end
end
