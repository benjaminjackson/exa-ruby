# frozen_string_literal: true

require "test_helper"
require "minitest/mock"

# The Websets spec requires neither search nor import on create, so the
# command sends a create request that has only a title.
class Exa::CLI::WebsetCreateExeTest < Minitest::Test
  def test_sends_a_create_request_without_search_or_import
    stub_request(:post, "https://api.exa.ai/websets/v0/websets")
      .with(body: { title: "Seed-stage climate tech companies" }.to_json)
      .to_return(
        status: 200,
        body: { id: "webset_1", object: "webset", status: "idle", dashboardUrl: "https://websets.exa.ai/webset_1" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-webset-create", "--title", "Seed-stage climate tech companies", "--api-key", "test_key"
    )

    assert_nil exit_status, stderr
    assert_requested :post, "https://api.exa.ai/websets/v0/websets"
  end

  def test_wait_stops_when_webset_is_paused
    stub_request(:post, "https://api.exa.ai/websets/v0/websets").to_return(
      status: 200,
      body: { id: "webset_1", object: "webset", status: "running" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )
    stub_request(:get, "https://api.exa.ai/websets/v0/websets/webset_1").to_return(
      status: 200,
      body: { id: "webset_1", object: "webset", status: "paused" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )

    stderr, exit_status = nil
    Exa::CLI::Polling.stub(:sleep, ->(_) { raise "polled again after a terminal status" }) do
      _stdout, stderr, exit_status = run_exe_in_process(
        "exa-ai-webset-create", "--title", "Seed-stage climate tech companies", "--wait", "--api-key", "test_key"
      )
    end

    assert_nil exit_status, stderr
    assert_includes stderr, "PAUSED"
    refute_includes stderr, "Unexpected error"
    assert_requested :get, "https://api.exa.ai/websets/v0/websets/webset_1", times: 1
  end

  def test_wait_stops_when_webset_is_idle
    stub_request(:post, "https://api.exa.ai/websets/v0/websets").to_return(
      status: 200,
      body: { id: "webset_1", object: "webset", status: "running" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )
    stub_request(:get, "https://api.exa.ai/websets/v0/websets/webset_1").to_return(
      status: 200,
      body: { id: "webset_1", object: "webset", status: "idle" }.to_json,
      headers: { "Content-Type" => "application/json" }
    )

    stderr, exit_status = nil
    Exa::CLI::Polling.stub(:sleep, ->(_) { raise "polled again after a terminal status" }) do
      _stdout, stderr, exit_status = run_exe_in_process(
        "exa-ai-webset-create", "--title", "Seed-stage climate tech companies", "--wait", "--api-key", "test_key"
      )
    end

    assert_nil exit_status, stderr
    assert_includes stderr, "IDLE"
    assert_requested :get, "https://api.exa.ai/websets/v0/websets/webset_1", times: 1
  end

  def test_non_string_metadata_shows_validation_error_and_sends_no_request
    stub_request(:post, "https://api.exa.ai/websets/v0/websets")

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-webset-create", "--title", "Seed-stage climate tech companies",
      "--metadata", '{"tags":["important"]}', "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_includes stderr, "Error: metadata values must be Strings"
    refute_includes stderr, "Unexpected error"
    assert_not_requested :post, "https://api.exa.ai/websets/v0/websets"
  end
end
