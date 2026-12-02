# frozen_string_literal: true

require "test_helper"
require "open3"
require "tempfile"

# Every command other than search, get-contents and find-similar (those have
# their own tests) must stop with one "Error: <flag>" line, exit 1 and send
# no request when a flag that takes a value has no value, or gets another
# flag of the same command as its value. Each test reads the flags from the
# command's --help output; every flag not in the given list takes a value.
class Exa::CLI::FlagValuesExeTest < Minitest::Test
  RUN_ID = "run_01jq8x2m4k5n6p7r8s9t0v1w2x"
  MONITOR_ID = "mon_01jq8x2m4k5n6p7r8s9t0v1w2y"
  WEBSET_ID = "ws_01jq8x2m4k5n6p7r8s9t0v1w2a"
  SEARCH_ID = "wsearch_01jq8x2m4k5n6p7r8s9t0v1w2b"
  ITEM_ID = "witem_01jq8x2m4k5n6p7r8s9t0v1w2c"
  ENRICHMENT_ID = "wenrich_01jq8x2m4k5n6p7r8s9t0v1w2d"
  IMPORT_ID = "import_01jq8x2m4k5n6p7r8s9t0v1w2e"
  WEBSETS_MONITOR_ID = "mon_01jq8x2m4k5n6p7r8s9t0v1w2f"
  MONITOR_RUN_ID = "mrun_01jq8x2m4k5n6p7r8s9t0v1w2g"

  def test_answer_checks_every_flag_value
    assert_every_value_flag_checked(
      "exa-ai-answer", ["What is the latest valuation of SpaceX?"],
      %w[--stream --text --skip-citations --no-citations --help]
    )
  end

  def test_agent_run_create_checks_every_flag_value
    assert_every_value_flag_checked(
      "exa-ai-agent-run-create", ["--query", "Find Series A AI infrastructure startups in Europe"],
      %w[--wait --help]
    )
  end

  def test_agent_run_get_cancel_delete_and_stop_check_every_flag_value
    %w[get cancel delete stop].each do |action|
      assert_every_value_flag_checked("exa-ai-agent-run-#{action}", [RUN_ID], %w[--help])
    end
  end

  def test_agent_run_events_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-agent-run-events", [RUN_ID], %w[--help])
  end

  def test_agent_run_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-agent-run-list", [], %w[--help])
  end

  def test_context_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-context", ["React hooks for data fetching with suspense"], %w[--help])
  end

  def test_search_monitor_batch_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-search-monitor-batch", ["--action", "pause"], %w[--execute --help])
  end

  def test_search_monitor_create_checks_every_flag_value
    assert_every_value_flag_checked(
      "exa-ai-search-monitor-create",
      ["--query", "Series A funding rounds for AI infrastructure startups", "--webhook-url", "https://hooks.example.com/exa"],
      %w[--help]
    )
  end

  def test_search_monitor_get_delete_and_trigger_check_every_flag_value
    %w[get delete trigger].each do |action|
      assert_every_value_flag_checked("exa-ai-search-monitor-#{action}", [MONITOR_ID], %w[--help])
    end
  end

  def test_search_monitor_update_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-search-monitor-update", [MONITOR_ID], %w[--remove-trigger --help])
  end

  def test_search_monitor_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-search-monitor-list", [], %w[--help])
  end

  def test_search_monitor_runs_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-search-monitor-runs-list", [MONITOR_ID], %w[--help])
  end

  def test_search_monitor_runs_get_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-search-monitor-runs-get", [MONITOR_ID, RUN_ID], %w[--help])
  end

  def test_answer_keeps_a_system_prompt_that_starts_with_dashes_and_has_whitespace
    posted_body = nil
    stub_request(:post, "https://api.exa.ai/answer")
      .with { |request| posted_body = JSON.parse(request.body) }
      .to_return(status: 200, body: { answer: "About $350 billion", citations: [] }.to_json,
                 headers: { "Content-Type" => "application/json" })

    run_exe_in_process(
      "exa-ai-answer", "What is the latest valuation of SpaceX?",
      "--system-prompt", "--terse answers only", "--api-key", "test_key"
    )

    assert_equal "--terse answers only", posted_body["systemPrompt"]
  end

  def test_answer_stops_when_system_prompt_gets_the_short_help_flag
    assert_stops_before_request(
      "Error: --system-prompt needs a value (got the flag -h)\n",
      "exa-ai-answer", "What is the latest valuation of SpaceX?", "--system-prompt", "-h", "--api-key", "test_key"
    )
  end

  def test_search_monitor_create_stops_when_query_gets_the_short_help_flag
    assert_stops_before_request(
      "Error: --query needs a value (got the flag -h)\n",
      "exa-ai-search-monitor-create", "--query", "-h",
      "--webhook-url", "https://hooks.example.com/exa", "--api-key", "test_key"
    )
  end

  def test_answer_stops_at_an_unknown_option
    assert_stops_before_request(
      "Error: unknown option --bogus\n",
      "exa-ai-answer", "What is the latest valuation of SpaceX?", "--bogus", "--api-key", "test_key"
    )
  end

  def test_agent_run_create_stops_at_an_unknown_option
    assert_stops_before_request(
      "Error: unknown option --bogus\n",
      "exa-ai-agent-run-create", "--query", "Find Series A AI infrastructure startups in Europe",
      "--bogus", "--api-key", "test_key"
    )
  end

  def test_context_stops_at_an_unknown_option
    assert_stops_before_request(
      "Error: unknown option --bogus\n",
      "exa-ai-context", "React hooks for data fetching with suspense", "--bogus", "--api-key", "test_key"
    )
  end

  def test_agent_run_get_stops_at_a_leading_unknown_option
    assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-agent-run-get", "--bogus", "--api-key", "test_key")
  end

  def test_agent_run_cancel_stops_at_a_leading_unknown_option
    assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-agent-run-cancel", "--bogus", "--api-key", "test_key")
  end

  def test_agent_run_delete_stops_at_a_leading_unknown_option
    assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-agent-run-delete", "--bogus", "--api-key", "test_key")
  end

  def test_agent_run_stop_stops_at_a_leading_unknown_option
    assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-agent-run-stop", "--bogus", "--api-key", "test_key")
  end

  def test_webset_create_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-webset-create", [], %w[--wait --help])
  end

  def test_webset_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-webset-list", [], %w[--help])
  end

  def test_webset_get_and_cancel_check_every_flag_value
    %w[get cancel].each do |action|
      assert_every_value_flag_checked("exa-ai-webset-#{action}", [WEBSET_ID], %w[--help])
    end
  end

  def test_webset_update_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-webset-update", [WEBSET_ID], %w[--help])
  end

  def test_webset_delete_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-webset-delete", [WEBSET_ID], %w[--force --help])
  end

  def test_webset_search_create_checks_every_flag_value
    assert_every_value_flag_checked(
      "exa-ai-webset-search-create",
      [WEBSET_ID, "--query", "AI infrastructure startups with Series A funding", "--count", "25"],
      %w[--recall --help]
    )
  end

  def test_webset_search_get_and_cancel_check_every_flag_value
    %w[get cancel].each do |action|
      assert_every_value_flag_checked("exa-ai-webset-search-#{action}", [WEBSET_ID, SEARCH_ID], %w[--help])
    end
  end

  def test_webset_item_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-webset-item-list", [WEBSET_ID], %w[--help])
  end

  def test_webset_item_get_and_delete_check_every_flag_value
    %w[get delete].each do |action|
      assert_every_value_flag_checked("exa-ai-webset-item-#{action}", [WEBSET_ID, ITEM_ID], %w[--help])
    end
  end

  def test_enrichment_create_checks_every_flag_value
    assert_every_value_flag_checked(
      "exa-ai-enrichment-create",
      [WEBSET_ID, "--description", "Current headcount of the company", "--format", "text"],
      %w[--wait --help]
    )
  end

  def test_enrichment_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-enrichment-list", [WEBSET_ID], %w[--help])
  end

  def test_enrichment_get_cancel_and_update_check_every_flag_value
    %w[get cancel update].each do |action|
      assert_every_value_flag_checked("exa-ai-enrichment-#{action}", [WEBSET_ID, ENRICHMENT_ID], %w[--help])
    end
  end

  def test_enrichment_delete_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-enrichment-delete", [WEBSET_ID, ENRICHMENT_ID], %w[--force --help])
  end

  def test_import_create_checks_every_flag_value
    Tempfile.create(["companies", ".csv"]) do |csv_file|
      csv_file.write("name,website\nAcme AI,https://acme.example\n")
      csv_file.flush
      assert_every_value_flag_checked("exa-ai-import-create", [csv_file.path], %w[--quiet --help])
    end
  end

  def test_import_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-import-list", [], %w[--help])
  end

  def test_import_get_update_and_delete_check_every_flag_value
    %w[get update delete].each do |action|
      assert_every_value_flag_checked("exa-ai-import-#{action}", [IMPORT_ID], %w[--help])
    end
  end

  def test_monitor_create_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-monitor-create", [WEBSET_ID], %w[--help])
  end

  def test_monitor_list_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-monitor-list", [], %w[--help])
  end

  def test_monitor_get_update_delete_and_runs_list_check_every_flag_value
    %w[get update delete runs-list].each do |action|
      assert_every_value_flag_checked("exa-ai-monitor-#{action}", [WEBSETS_MONITOR_ID], %w[--help])
    end
  end

  def test_monitor_runs_get_checks_every_flag_value
    assert_every_value_flag_checked("exa-ai-monitor-runs-get", [WEBSETS_MONITOR_ID, MONITOR_RUN_ID], %w[--help])
  end

  def test_webset_list_reads_search_text
    stub_request(:get, "https://api.exa.ai/websets/v0/websets")
      .with(query: hash_including("search" => "AI infrastructure startups"))
      .to_return(status: 200, body: { data: [], hasMore: false }.to_json, headers: { "Content-Type" => "application/json" })

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-webset-list", "--search", "AI infrastructure startups", "--api-key", "test_key"
    )

    assert_nil exit_status, stderr
  end

  def test_monitor_update_stops_at_a_status_that_is_not_enabled_or_disabled
    assert_stops_before_request(
      "Error: --status must be enabled or disabled\n",
      "exa-ai-monitor-update", WEBSETS_MONITOR_ID, "--status", "paused", "--api-key", "test_key"
    )
  end

  def test_webset_search_create_stops_at_a_behavior_that_is_not_override_or_append
    assert_stops_before_request(
      "Error: --behavior must be override or append\n",
      "exa-ai-webset-search-create", WEBSET_ID, "--query", "AI infrastructure startups with Series A funding",
      "--count", "25", "--behavior", "replace", "--api-key", "test_key"
    )
  end

  ONE_ID_COMMANDS = %w[
    webset-get webset-update webset-delete webset-cancel webset-item-list
    webset-search-create enrichment-create enrichment-list import-get import-update import-delete import-create
    monitor-create monitor-get monitor-update monitor-delete monitor-runs-list
  ].freeze
  TWO_ID_COMMANDS = {
    "webset-search-get" => [WEBSET_ID, SEARCH_ID], "webset-search-cancel" => [WEBSET_ID, SEARCH_ID],
    "webset-item-get" => [WEBSET_ID, ITEM_ID], "webset-item-delete" => [WEBSET_ID, ITEM_ID],
    "enrichment-get" => [WEBSET_ID, ENRICHMENT_ID], "enrichment-update" => [WEBSET_ID, ENRICHMENT_ID],
    "enrichment-delete" => [WEBSET_ID, ENRICHMENT_ID], "enrichment-cancel" => [WEBSET_ID, ENRICHMENT_ID],
    "monitor-runs-get" => [WEBSETS_MONITOR_ID, MONITOR_RUN_ID]
  }.freeze

  ONE_ID_COMMANDS.each do |command|
    define_method("test_#{command.tr('-', '_')}_stops_at_a_leading_unknown_option") do
      assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-#{command}", "--bogus", "--api-key", "test_key")
    end
  end

  TWO_ID_COMMANDS.each do |command, (first_id, _second_id)|
    define_method("test_#{command.tr('-', '_')}_stops_at_a_leading_unknown_option") do
      assert_stops_before_request("Unknown option: --bogus\n", "exa-ai-#{command}", "--bogus", "--api-key", "test_key")
    end

    define_method("test_#{command.tr('-', '_')}_stops_at_an_unknown_option_in_place_of_the_second_id") do
      assert_stops_before_request(
        "Unknown option: --bogus\n", "exa-ai-#{command}", first_id, "--bogus", "--api-key", "test_key"
      )
    end
  end

  def test_webset_monitor_and_search_monitor_print_their_own_help
    websets_help, = run_exa_ai_subprocess("monitor-get", "--help")
    search_help, = run_exa_ai_subprocess("search-monitor-get", "--help")

    refute_equal websets_help, search_help
    assert_match(/^Usage: exa-ai monitor-get /, websets_help)
    assert_match(/^Usage: exa-ai search-monitor-get /, search_help)
  end

  private

  # Runs exe/exa-ai in a child process. Only for --help, which sends no
  # request: exe/exa-ai replaces itself with the command, so it cannot run in
  # this process.
  def run_exa_ai_subprocess(*argv)
    Open3.capture3("bundle", "exec", File.expand_path("../../exe/exa-ai", __dir__), *argv)
  end

  # Runs the command in this process with a stub for every Exa request, and
  # checks that it printed exactly expected_stderr, exited 1 and sent no
  # request.
  def assert_stops_before_request(expected_stderr, exe_name, *argv)
    stub_request(:any, /api\.exa\.ai/)
    stdout, stderr, exit_status = run_exe_in_process(exe_name, *argv)

    assert_equal 1, exit_status, stderr
    assert_equal expected_stderr, stderr
    assert_empty stdout
    assert_not_requested :any, /api\.exa\.ai/
  end

  # Runs each value-taking flag of the command, read from its --help, once
  # with no value, once with another flag of the command as its value and
  # once with the short help flag -h as its value, after base_argv and a
  # valid --api-key. --output-format stands in as the next flag, or --api-key
  # when --output-format is the flag under test.
  def assert_every_value_flag_checked(exe_name, base_argv, flags_without_value)
    help_text, = run_exe_in_process(exe_name, "--help")
    help_flags = help_text.scan(/^\s+(--[a-z][a-z-]*)/).flatten.uniq
    assert_includes help_flags, "--api-key", exe_name

    (help_flags - flags_without_value).each do |flag|
      next_flag = flag == "--output-format" ? "--api-key" : "--output-format"
      [[], [next_flag], ["-h"]].each do |rest|
        case_name = [exe_name, flag, *rest].join(" ")
        stub_request(:any, /api\.exa\.ai/)
        _stdout, stderr, exit_status = run_exe_in_process(exe_name, *base_argv, "--api-key", "test_key", flag, *rest)

        assert_equal 1, exit_status, "#{case_name}: #{stderr}"
        assert_equal 1, stderr.lines.size, "#{case_name}: #{stderr}"
        assert_match(/\AError: #{Regexp.escape(flag)}(?![\w-])/, stderr, case_name)
        assert_match(/\AError: #{Regexp.escape(flag)} needs a value/, stderr, case_name) if rest == ["-h"]
        assert_not_requested :any, /api\.exa\.ai/
      end
    end
  end
end
