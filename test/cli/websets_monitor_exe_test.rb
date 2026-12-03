# frozen_string_literal: true

require "test_helper"

# Runs the Websets monitor commands in the test process with a WebMock stub,
# so each test checks that the command calls the client with the arguments
# it expects and sends one request to the monitor URL.
class Exa::CLI::WebsetsMonitorExeTest < Minitest::Test
  MONITOR_URL = "https://api.exa.ai/websets/v0/monitors/mon_1"

  def monitor_response
    {
      status: 200,
      body: {
        id: "mon_1", object: "monitor", status: "enabled", websetId: "ws_1",
        cadence: { cron: "0 0 * * *", timezone: "UTC" },
        behavior: { type: "search", config: { query: "AI infrastructure startups", count: 25 } }
      }.to_json,
      headers: { "Content-Type" => "application/json" }
    }
  end

  def test_monitor_update_sends_patch_with_behavior_count
    stub_request(:patch, MONITOR_URL).to_return(monitor_response)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-update", "mon_1", "--behavior-type", "search",
      "--query", "AI infrastructure startups", "--count", "25", "--api-key", "test_key"
    )

    assert_nil exit_status, stderr
    expected_body = { "behavior" => { "type" => "search", "config" => { "query" => "AI infrastructure startups", "count" => 25 } } }
    assert_requested(:patch, MONITOR_URL, times: 1) do |request|
      assert_equal expected_body, JSON.parse(request.body)
    end
  end

  def test_monitor_get_sends_get_to_monitor_url
    stub_request(:get, MONITOR_URL).to_return(monitor_response)

    _stdout, stderr, exit_status = run_exe_in_process("exa-ai-monitor-get", "mon_1", "--api-key", "test_key")

    assert_nil exit_status, stderr
    assert_requested(:get, MONITOR_URL, times: 1)
  end

  def test_monitor_delete_sends_delete_to_monitor_url
    stub_request(:delete, MONITOR_URL).to_return(monitor_response)

    _stdout, stderr, exit_status = run_exe_in_process("exa-ai-monitor-delete", "mon_1", "--api-key", "test_key")

    assert_nil exit_status, stderr
    assert_requested(:delete, MONITOR_URL, times: 1)
  end

  def test_monitor_create_sends_behavior_with_config_as_the_spec_defines_it
    stub_request(:post, "https://api.exa.ai/websets/v0/monitors").to_return(monitor_response)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-create", "ws_1", "--cron", "0 9 * * 1", "--timezone", "America/New_York",
      "--query", "New Series A AI infrastructure startups", "--count", "10", "--behavior-mode", "override",
      "--api-key", "test_key"
    )

    assert_nil exit_status, stderr
    expected_body = {
      "websetId" => "ws_1",
      "cadence" => { "cron" => "0 9 * * 1", "timezone" => "America/New_York" },
      "behavior" => {
        "type" => "search",
        "config" => { "query" => "New Series A AI infrastructure startups", "count" => 10, "behavior" => "override" }
      }
    }
    assert_requested(:post, "https://api.exa.ai/websets/v0/monitors", times: 1) do |request|
      assert_equal expected_body, JSON.parse(request.body)
    end
  end

  def test_monitor_create_refuses_the_refresh_behavior_type
    stub_request(:any, /api\.exa\.ai/)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-create", "ws_1", "--cron", "0 9 * * 1", "--timezone", "UTC",
      "--count", "10", "--behavior-type", "refresh", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal "Error: --behavior-type must be one of: search\n", stderr
    assert_not_requested :any, /api\.exa\.ai/
  end

  def test_monitor_create_needs_count
    stub_request(:any, /api\.exa\.ai/)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-create", "ws_1", "--cron", "0 9 * * 1", "--timezone", "UTC", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_match(/\AError: --count is required/, stderr)
    assert_not_requested :any, /api\.exa\.ai/
  end

  def test_monitor_update_needs_count_when_only_query_is_given
    stub_request(:any, /api\.exa\.ai/)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-update", "mon_1", "--query", "AI infrastructure startups", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal "Error: --query and --count are required when you change the behavior\n", stderr
    assert_not_requested :any, /api\.exa\.ai/
  end


  def test_monitor_update_needs_query_when_only_count_is_given
    stub_request(:any, /api\.exa\.ai/)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-update", "mon_1", "--count", "25", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal "Error: --query and --count are required when you change the behavior\n", stderr
    assert_not_requested :any, /api\.exa\.ai/
  end

  def test_monitor_update_shows_status_validation_error_and_sends_no_request
    stub_request(:patch, MONITOR_URL)

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-monitor-update", "mon_1", "--status", "paused", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_includes stderr, "Error: status must be one of: enabled, disabled"
    refute_includes stderr, "Unexpected error"
    assert_not_requested :patch, MONITOR_URL
  end
end
