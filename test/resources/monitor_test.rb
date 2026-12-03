require "test_helper"

class MonitorTest < Minitest::Test
  def test_initializes_with_all_required_fields
    monitor = Exa::Resources::Monitor.new(
      id: "mon_123",
      object: "monitor",
      status: "active",
      webset_id: "ws_456",
      cadence: { cron: "0 0 * * *", timezone: "America/New_York" },
      behavior: { type: "search", query: "AI startups", count: 10 },
      created_at: "2025-01-15T10:00:00Z",
      updated_at: "2025-01-15T10:00:00Z"
    )

    assert_equal "mon_123", monitor.id
    assert_equal "monitor", monitor.object
    assert_equal "active", monitor.status
    assert_equal "ws_456", monitor.webset_id
    assert_equal({ cron: "0 0 * * *", timezone: "America/New_York" }, monitor.cadence)
    assert_equal({ type: "search", query: "AI startups", count: 10 }, monitor.behavior)
    assert_equal "2025-01-15T10:00:00Z", monitor.created_at
    assert_equal "2025-01-15T10:00:00Z", monitor.updated_at
  end

  def test_to_h_returns_compact_hash_with_all_fields
    monitor = Exa::Resources::Monitor.new(
      id: "mon_123",
      object: "monitor",
      status: "active",
      webset_id: "ws_456",
      cadence: { cron: "0 0 * * *", timezone: "America/New_York" },
      behavior: { type: "search", query: "AI startups", count: 10 },
      created_at: "2025-01-15T10:00:00Z",
      updated_at: "2025-01-15T10:00:00Z"
    )

    hash = monitor.to_h

    assert_equal "mon_123", hash[:id]
    assert_equal "monitor", hash[:object]
    assert_equal "active", hash[:status]
    assert_equal "ws_456", hash[:webset_id]
    assert_equal({ cron: "0 0 * * *", timezone: "America/New_York" }, hash[:cadence])
    assert_equal({ type: "search", query: "AI startups", count: 10 }, hash[:behavior])
    assert_equal "2025-01-15T10:00:00Z", hash[:created_at]
    assert_equal "2025-01-15T10:00:00Z", hash[:updated_at]
  end

  # Every value of the spec's status enum has a helper that is true only for that value.
  def test_each_spec_status_has_a_helper
    %w[enabled disabled].each do |status|
      resource = Exa::Resources::Monitor.new(status: status)

      %w[enabled disabled].each do |other|
        assert_equal other == status, resource.public_send("#{other}?"), "#{other}? with status #{status}"
      end
    end
  end

  def test_keeps_last_run_next_run_at_and_metadata
    monitor = Exa::Resources::Monitor.new(
      status: "enabled",
      last_run: { "id" => "mrun_1", "status" => "completed" },
      next_run_at: "2026-12-03T00:00:00Z",
      metadata: { "team" => "research" }
    )

    assert_equal "mrun_1", monitor.last_run["id"]
    assert_equal "2026-12-03T00:00:00Z", monitor.to_h[:next_run_at]
    assert_equal({ "team" => "research" }, monitor.to_h[:metadata])
  end

  def test_from_response_is_frozen_with_frozen_cadence
    monitor = Exa::Resources::Monitor.from_response(
      "id" => "mon_1", "status" => "enabled",
      "cadence" => { "cron" => "0 0 * * *", "timezone" => "UTC" },
      "behavior" => { "type" => "search" }
    )
    assert monitor.frozen?
    assert monitor.cadence.frozen?
    assert monitor.behavior.frozen?
    assert_raises(FrozenError) { monitor.status = "disabled" }
  end
end
