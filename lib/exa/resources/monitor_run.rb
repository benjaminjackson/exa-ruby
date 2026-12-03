module Exa
  module Resources
    # Represents a monitor run execution
    MonitorRun = Struct.new(
      :id,
      :object,
      :monitor_id,
      :status,
      :type,
      :created_at,
      :updated_at,
      :completed_at,
      :failed_at,
      :failed_reason,
      :canceled_at,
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
          monitor_id: body["monitorId"],
          status: body["status"],
          type: body["type"],
          created_at: body["createdAt"],
          updated_at: body["updatedAt"],
          completed_at: body["completedAt"],
          failed_at: body["failedAt"],
          failed_reason: body["failedReason"],
          canceled_at: body["canceledAt"]
        )
      end

      def freeze
        super
        self
      end

      def created?
        status == "created"
      end

      def canceled?
        status == "canceled"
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

      def to_h
        {
          id: id,
          object: object,
          monitor_id: monitor_id,
          status: status,
          type: type,
          created_at: created_at,
          updated_at: updated_at,
          completed_at: completed_at,
          failed_at: failed_at,
          failed_reason: failed_reason,
          canceled_at: canceled_at
        }.compact
      end
    end
  end
end
