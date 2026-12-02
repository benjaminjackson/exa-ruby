# frozen_string_literal: true

require "test_helper"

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
end
