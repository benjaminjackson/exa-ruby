# frozen_string_literal: true

require "test_helper"

# Checks that WebsetsCleanupHelper deletes tracked resources through the
# client, also in CLI test classes (which define run_command).
class WebsetsCleanupHelperTest < Minitest::Test
  BASE_URL = "https://api.exa.ai/websets/v0"
  JSON_HEADERS = { "Content-Type" => "application/json" }.freeze

  # A stand-in for a CLI integration test class: it includes the helper
  # and defines run_command, which the helper once used to pick the CLI.
  class FakeCliTest < Minitest::Test
    include WebsetsCleanupHelper

    def initialize(api_key)
      super("fake_cli_test")
      @api_key = api_key
    end

    def run_command(_command)
      raise "cleanup must not run CLI commands"
    end
  end

  def test_cleanup_goes_through_the_client_in_cli_test_classes
    cancel_tracked_search = stub_request(:post, "#{BASE_URL}/websets/ws_1/searches/search_1/cancel")
      .to_return(status: 200, body: { id: "search_1", status: "canceled" }.to_json, headers: JSON_HEADERS)
    delete_import = stub_request(:delete, "#{BASE_URL}/imports/import_1")
      .to_return(status: 200, body: { id: "import_1" }.to_json, headers: JSON_HEADERS)
    delete_enrichment = stub_request(:delete, "#{BASE_URL}/websets/ws_1/enrichments/enrich_1")
      .to_return(status: 200, body: { id: "enrich_1" }.to_json, headers: JSON_HEADERS)
    get_webset = stub_request(:get, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 200, body: { id: "ws_1", searches: [] }.to_json, headers: JSON_HEADERS)
    delete_webset = stub_request(:delete, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 200, body: { id: "ws_1" }.to_json, headers: JSON_HEADERS)

    fake_test = FakeCliTest.new("fake_key_for_cleanup_helper_test")
    fake_test.setup
    fake_test.track_webset("ws_1")
    fake_test.track_search("ws_1", "search_1")
    fake_test.track_enrichment("ws_1", "enrich_1")
    fake_test.track_import("import_1")
    # Call the cleanup directly: Minitest::Test#teardown also runs WebMock.reset!,
    # which would clear the request log before the assertions below.
    fake_test.send(:cleanup_resources)

    assert_requested cancel_tracked_search
    assert_requested delete_import
    assert_requested delete_enrichment
    assert_requested get_webset
    assert_requested delete_webset
  end

  def test_cleanup_in_cli_runs_uses_stubs_and_blocks_network_again_afterwards
    saved_flag = ENV["RUN_CLI_INTEGRATION_TESTS"]
    ENV["RUN_CLI_INTEGRATION_TESTS"] = "true"
    delete_webset = stub_request(:delete, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 200, body: { id: "ws_1" }.to_json, headers: JSON_HEADERS)
    get_webset = stub_request(:get, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 200, body: { id: "ws_1", searches: [] }.to_json, headers: JSON_HEADERS)

    fake_test = FakeCliTest.new("fake_key_for_cleanup_helper_test")
    fake_test.setup
    fake_test.track_webset("ws_1")
    fake_test.send(:cleanup_resources)

    assert_requested get_webset
    assert_requested delete_webset
    # VCR makes WebMock allow every request while VCR is on, and blocks them
    # itself, so check both: VCR is on again and WebMock blocks real requests.
    assert VCR.turned_on?
    refute WebMock::Config.instance.allow_net_connect
  ensure
    ENV["RUN_CLI_INTEGRATION_TESTS"] = saved_flag
  end

  # A failed cleanup request prints a warning that names the resource and its ID.
  def test_cleanup_warns_with_resource_and_id_when_a_request_fails
    stub_request(:get, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 200, body: { id: "ws_1", searches: [] }.to_json, headers: JSON_HEADERS)
    stub_request(:delete, "#{BASE_URL}/websets/ws_1")
      .to_return(status: 500, body: { error: "Internal server error" }.to_json, headers: JSON_HEADERS)

    fake_test = FakeCliTest.new("fake_key_for_cleanup_helper_test")
    fake_test.setup
    fake_test.track_webset("ws_1")
    _stdout, stderr = capture_io { fake_test.send(:cleanup_resources) }

    assert_includes stderr, "Cleanup failed for webset ws_1"
  end

  # A 404 means the resource is already gone, so cleanup prints nothing.
  def test_cleanup_does_not_warn_when_the_resource_is_already_gone
    stub_request(:delete, "#{BASE_URL}/imports/import_1")
      .to_return(status: 404, body: { error: "Not found" }.to_json, headers: JSON_HEADERS)

    fake_test = FakeCliTest.new("fake_key_for_cleanup_helper_test")
    fake_test.setup
    fake_test.track_import("import_1")
    _stdout, stderr = capture_io { fake_test.send(:cleanup_resources) }

    assert_empty stderr
  end
end
