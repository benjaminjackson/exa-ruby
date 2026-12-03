require "test_helper"

class MonitorRunTest < Minitest::Test
  def test_initializes_with_all_required_fields
    run = Exa::Resources::MonitorRun.new(
      id: "run_123",
      object: "monitor.run",
      monitor_id: "mon_456",
      status: "completed",
      created_at: "2025-01-15T10:00:00Z",
      updated_at: "2025-01-15T10:05:00Z",
      completed_at: "2025-01-15T10:05:00Z",
      failed_at: nil,
      failed_reason: nil
    )

    assert_equal "run_123", run.id
    assert_equal "monitor.run", run.object
    assert_equal "mon_456", run.monitor_id
    assert_equal "completed", run.status
    assert_equal "2025-01-15T10:00:00Z", run.created_at
    assert_equal "2025-01-15T10:05:00Z", run.updated_at
    assert_equal "2025-01-15T10:05:00Z", run.completed_at
    assert_nil run.failed_at
    assert_nil run.failed_reason
  end

  def test_running_returns_true_when_status_is_running
    run = Exa::Resources::MonitorRun.new(status: "running")
    assert run.running?
  end

  def test_running_returns_false_when_status_is_not_running
    run = Exa::Resources::MonitorRun.new(status: "completed")
    refute run.running?
  end

  def test_completed_returns_true_when_status_is_completed
    run = Exa::Resources::MonitorRun.new(status: "completed")
    assert run.completed?
  end

  def test_completed_returns_false_when_status_is_not_completed
    run = Exa::Resources::MonitorRun.new(status: "running")
    refute run.completed?
  end

  def test_failed_returns_true_when_status_is_failed
    run = Exa::Resources::MonitorRun.new(status: "failed")
    assert run.failed?
  end

  def test_failed_returns_false_when_status_is_not_failed
    run = Exa::Resources::MonitorRun.new(status: "completed")
    refute run.failed?
  end

  def test_to_h_returns_compact_hash_with_all_fields
    run = Exa::Resources::MonitorRun.new(
      id: "run_123",
      object: "monitor.run",
      monitor_id: "mon_456",
      status: "completed",
      created_at: "2025-01-15T10:00:00Z",
      updated_at: "2025-01-15T10:05:00Z",
      completed_at: "2025-01-15T10:05:00Z",
      failed_at: nil,
      failed_reason: nil
    )

    hash = run.to_h

    assert_equal "run_123", hash[:id]
    assert_equal "monitor.run", hash[:object]
    assert_equal "mon_456", hash[:monitor_id]
    assert_equal "completed", hash[:status]
    assert_equal "2025-01-15T10:00:00Z", hash[:created_at]
    assert_equal "2025-01-15T10:05:00Z", hash[:updated_at]
    assert_equal "2025-01-15T10:05:00Z", hash[:completed_at]
    refute_includes hash.keys, :failed_at
    refute_includes hash.keys, :failed_reason
  end

  # Every value of the spec's status enum has a helper that is true only for that value.
  def test_each_spec_status_has_a_helper
    %w[created running completed canceled failed].each do |status|
      resource = Exa::Resources::MonitorRun.new(status: status)

      %w[created running completed canceled failed].each do |other|
        assert_equal other == status, resource.public_send("#{other}?"), "#{other}? with status #{status}"
      end
    end
  end

  def test_keeps_type_and_canceled_at
    run = Exa::Resources::MonitorRun.new(status: "canceled", type: "refresh", canceled_at: "2026-12-02T10:00:00Z")

    assert_equal "refresh", run.to_h[:type]
    assert_equal "2026-12-02T10:00:00Z", run.to_h[:canceled_at]
  end

  def test_is_frozen_on_creation
    run = Exa::Resources::MonitorRun.new(id: "run_123", monitor_id: "mon_456", status: "running")

    assert run.frozen?
  end

  def test_from_response_maps_camel_case_keys
    run = Exa::Resources::MonitorRun.from_response(
      "id" => "run_1", "object" => "monitor_run", "monitorId" => "mon_1",
      "status" => "failed", "type" => "search",
      "createdAt" => "2025-01-01T00:00:00Z", "updatedAt" => "2025-01-01T01:00:00Z",
      "completedAt" => "2025-01-01T01:00:00Z", "failedAt" => "2025-01-01T02:00:00Z",
      "failedReason" => "timeout", "canceledAt" => "2025-01-01T03:00:00Z"
    )

    assert_equal "mon_1", run.monitor_id
    assert_equal "search", run.type
    assert_equal "2025-01-01T00:00:00Z", run.created_at
    assert_equal "2025-01-01T01:00:00Z", run.updated_at
    assert_equal "2025-01-01T01:00:00Z", run.completed_at
    assert_equal "2025-01-01T02:00:00Z", run.failed_at
    assert_equal "timeout", run.failed_reason
    assert_equal "2025-01-01T03:00:00Z", run.canceled_at
    assert run.frozen?
  end
end
