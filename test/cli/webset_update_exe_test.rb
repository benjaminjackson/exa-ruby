# frozen_string_literal: true

require "test_helper"

# update_webset raises ArgumentError for params the Websets spec refuses;
# the command must show that message as a plain error, not "Unexpected error".
class Exa::CLI::WebsetUpdateExeTest < Minitest::Test
  def test_non_string_metadata_shows_validation_error_and_sends_no_request
    stub_request(:post, "https://api.exa.ai/websets/v0/websets/webset_1")

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-webset-update", "webset_1", "--metadata", '{"tags":["important"]}', "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_includes stderr, "Error: metadata values must be Strings"
    refute_includes stderr, "Unexpected error"
    assert_not_requested :post, "https://api.exa.ai/websets/v0/websets/webset_1"
  end
end
