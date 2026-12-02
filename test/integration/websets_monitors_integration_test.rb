# frozen_string_literal: true

require "test_helper"

# Websets monitors (create_monitor and the rest), not search monitors.
# The test never triggers a run, so list_monitor_runs is expected to be empty.
class WebsetsMonitorsIntegrationTest < Minitest::Test
  include WebsetsCleanupHelper

  def setup
    skip_unless_integration_enabled
    super
    @api_key = ENV.fetch("EXA_API_KEY", "test_key_for_vcr")
  end

  def teardown
    super
    Exa.reset
  end

  def test_monitor_lifecycle
    VCR.use_cassette("websets_monitors_lifecycle") do
      client = Exa::Client.new(api_key: @api_key)
      webset = create_test_webset(client, search: { query: "Series A AI infrastructure startups", count: 1 })

      created = client.create_monitor(
        webset_id: webset.id,
        cadence: { cron: "0 9 * * 1", timezone: "America/New_York" },
        behavior: { type: "search", config: { query: "New Series A AI infrastructure startups", count: 1 } },
        metadata: { "purpose" => "integration_test" }
      )

      assert_instance_of Exa::Resources::Monitor, created
      assert created.enabled?
      refute_nil created.next_run_at
      assert_equal({ "purpose" => "integration_test" }, created.metadata)

      fetched = client.get_monitor(id: created.id)
      assert_equal webset.id, fetched.webset_id

      updated = client.update_monitor(id: created.id, status: "disabled")
      assert updated.disabled?

      runs = client.list_monitor_runs(monitor_id: created.id)
      assert_instance_of Exa::Resources::MonitorRunCollection, runs

      deleted = client.delete_monitor(id: created.id)
      assert_equal created.id, deleted.id
    end
  end
end
