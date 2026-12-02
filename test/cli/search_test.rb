# frozen_string_literal: true

require "test_helper"
require "exa/cli/search_parser"
require "minitest/mock"
require "tempfile"

class Exa::CLI::SearchTest < Minitest::Test
  def test_requires_query_argument
    # Test that command errors if no query provided
    error = assert_raises(ArgumentError) do
      parse_search_args([])
    end
    assert_includes error.message.downcase, "query"
  end

  def test_parses_query_from_argv
    args = parse_search_args(["ruby programming"])
    assert_equal "ruby programming", args[:query]
  end

  def test_parses_num_results_flag
    args = parse_search_args(["test query", "--num-results", "10"])
    assert_equal 10, args[:num_results]
  end

  def test_rejects_num_results_that_is_not_a_number
    _stdout, stderr = capture_io do
      error = assert_raises(SystemExit) do
        parse_search_args(["AI/ML infrastructure startups", "--num-results", "abc"])
      end
      assert_equal 1, error.status
    end

    assert_equal "Error: --num-results must be a number (got \"abc\")\n", stderr
  end

  def test_parses_type_flag
    %w[auto lite deep-lite neural fast deep deep-reasoning instant].each do |type|
      args = parse_search_args(["test query", "--type", type])
      assert_equal type, args[:type], "Failed to parse type: #{type}"
    end
  end

  def test_rejects_invalid_search_type
    %w[keyword invalid bogus].each do |type|
      error = assert_raises(ArgumentError) do
        parse_search_args(["test query", "--type", type])
      end
      assert_includes error.message.downcase, "--type"
    end
  end

  def test_parses_include_domains_flag
    args = parse_search_args(["test query", "--include-domains", "example.com,test.org"])
    assert_equal ["example.com", "test.org"], args[:include_domains]
  end

  def test_parses_exclude_domains_flag
    args = parse_search_args(["test query", "--exclude-domains", "spam.com,bad.org"])
    assert_equal ["spam.com", "bad.org"], args[:exclude_domains]
  end

  def test_outputs_json_by_default
    args = parse_search_args(["test query"])
    assert_equal "json", args[:output_format]
  end

  def test_outputs_pretty_format
    args = parse_search_args(["test query", "--output-format", "pretty"])
    assert_equal "pretty", args[:output_format]
  end

  def test_parses_category_people_flag
    args = parse_search_args(["John Smith software engineer", "--category", "people"])
    assert_equal "people", args[:category]
  end

  def test_parses_category_company_flag
    args = parse_search_args(["Anthropic AI safety", "--category", "company"])
    assert_equal "company", args[:category]
  end

  def test_parses_all_valid_categories
    valid_categories = ["company", "publication", "news", "personal site", "people", "financial report"]
    valid_categories.each do |category|
      args = parse_search_args(["test query", "--category", category])
      assert_equal category, args[:category], "Failed to parse category: #{category}"
    end
  end

  def test_rejects_invalid_category
    error = assert_raises(ArgumentError) do
      parse_search_args(["test query", "--category", "invalid"])
    end
    assert_includes error.message.downcase, "category"
  end

  def test_rejects_pdf_category
    error = assert_raises(ArgumentError) do
      parse_search_args(["test query", "--category", "pdf"])
    end
    assert_includes error.message.downcase, "category"
  end

  def test_rejects_obsolete_linkedin_profile_category
    error = assert_raises(ArgumentError) do
      parse_search_args(["test query", "--category", "linkedin profile"])
    end
    assert_includes error.message.downcase, "category"
  end

  # The search parser rejects --category github, which is not in the
  # spec's category list.
  def test_rejects_category_github
    error = assert_raises(ArgumentError) do
      parse_search_args(["Ruby HTTP client libraries", "--category", "github"])
    end
    assert_includes error.message.downcase, "category"
  end

  def test_parses_highlights_flag
    args = parse_search_args(["test query", "--highlights"])
    assert_equal true, args[:highlights]
  end

  def test_parses_highlights_options
    args = parse_search_args(["test query", "--highlights", "--highlights-max-characters", "500",
                              "--highlights-num-sentences", "3", "--highlights-per-url", "2",
                              "--highlights-query", "key points"])
    assert_equal true, args[:highlights]
    assert_equal 500, args[:highlights_max_characters]
    assert_equal 3, args[:highlights_num_sentences]
    assert_equal 2, args[:highlights_per_url]
    assert_equal "key points", args[:highlights_query]
  end

  def test_parses_livecrawl_flag
    args = parse_search_args(["test query", "--livecrawl"])
    assert_equal true, args[:livecrawl]
  end

  def test_parses_livecrawl_timeout_flag
    args = parse_search_args(["test query", "--livecrawl-timeout", "5000"])
    assert_equal 5000, args[:livecrawl_timeout]
  end

  def test_parses_max_age_hours_flag
    args = parse_search_args(["test query", "--max-age-hours", "24"])
    assert_equal 24, args[:max_age_hours]
  end

  def test_parses_additional_queries_repeatable
    args = parse_search_args(["test query", "--additional-queries", "Rails framework",
                              "--additional-queries", "Ruby gems"])
    assert_equal ["Rails framework", "Ruby gems"], args[:additional_queries]
  end

  def test_parses_output_schema_json_string
    args = parse_search_args(["test query", "--output-schema", '{"type":"object"}'])
    assert_equal({ "type" => "object" }, args[:output_schema])
  end

  def test_parses_user_location_flag
    args = parse_search_args(["test query", "--user-location", "US"])
    assert_equal "US", args[:user_location]
  end

  def test_parses_system_prompt_flag
    args = parse_search_args(["test query", "--system-prompt", "You are a helpful assistant"])
    assert_equal "You are a helpful assistant", args[:system_prompt]
  end

  def test_parses_moderation_flag
    args = parse_search_args(["test query", "--moderation"])
    assert_equal true, args[:moderation]
  end

  def test_parses_text_verbosity_flag
    args = parse_search_args(["test query", "--text-verbosity", "compact"])
    assert_equal "compact", args[:text_verbosity]
  end

  def test_rejects_invalid_text_verbosity
    error = assert_raises(ArgumentError) do
      parse_search_args(["test query", "--text-verbosity", "verbose"])
    end
    assert_includes error.message.downcase, "verbosity"
  end

  def test_handles_api_error_gracefully
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 500, body: { error: "Internal Server Error" }.to_json)

    # This test will be implemented when we have the actual command
    # For now, just verify WebMock is set up
    assert true
  end

  def test_parses_objective_flag
    args = parse_search_args(["climate startups", "--objective", "Find primary sources"])
    assert_equal "Find primary sources", args[:objective]
  end

  def test_parses_user_identifier_flag
    args = parse_search_args(["climate startups", "--user-identifier", "user_42"])
    assert_equal "user_42", args[:user_identifier]
  end

  def test_parses_compliance_flag
    args = parse_search_args(["climate startups", "--compliance", "hipaa"])
    assert_equal "hipaa", args[:compliance]
  end

  def test_rejects_unknown_compliance_value
    error = assert_raises(ArgumentError) do
      parse_search_args(["climate startups", "--compliance", "gdpr"])
    end
    assert_includes error.message.downcase, "compliance"
  end

  def test_parses_snapshot_as_of_flag
    args = parse_search_args(["climate startups", "--snapshot-as-of", "2026-01-01T00:00:00Z"])
    assert_equal "2026-01-01T00:00:00Z", args[:snapshot_as_of]
  end

  def test_parses_user_location_json_object
    args = parse_search_args(["coffee near me", "--user-location", '{"country":"US","latitude":37.77,"longitude":-122.42}'])
    assert_equal({ "country" => "US", "latitude" => 37.77, "longitude" => -122.42 }, args[:user_location])
  end

  def test_parses_user_location_from_file
    Tempfile.create(["location", ".json"]) do |file|
      file.write('{"country":"GB"}')
      file.flush
      args = parse_search_args(["coffee near me", "--user-location", "@#{file.path}"])
      assert_equal({ "country" => "GB" }, args[:user_location])
    end
  end

  def test_exe_rejects_invalid_user_location_json_with_one_line
    stub_request(:post, "https://api.exa.ai/search")

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "AI infrastructure startups", "--user-location", "{bad", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal 1, stderr.lines.count
    assert_match(/\AError: --user-location is not valid JSON/, stderr)
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  DECISIONS_JSON = '{"decision_prompt":"Answer about Mailgun, the email API company.",' \
                   '"questions":{"sells_to_businesses":{"type":"noul","instructions":"Does Mailgun sell mainly to businesses?"},' \
                   '"status":{"type":"choice","instructions":"What is Mailgun status today?",' \
                   '"criteria":{"operating":"Still operating","shut_down":"Shut down"}}}}'

  DECISION_ANSWERS = {
    "sells_to_businesses" => { "type" => "noul", "noul" => 0.87 },
    "status" => { "type" => "choice", "choice" => "acquired", "probabilities" => { "acquired" => 0.9 }, "confidence" => 0.9 },
    "developer_focus" => { "type" => "score", "score" => 2.0, "legend" => { "2" => "strong" }, "confidence" => 0.8 },
    "founding_year" => { "type" => "refusal" }
  }.freeze

  def test_exe_sends_decisions_from_inline_json_unchanged
    posted_body = stub_search_with_decisions

    run_exe_in_process("exa-ai-search", "Mailgun (https://www.mailgun.com) company", "--api-key", "test_key",
                       "--decisions", DECISIONS_JSON)

    assert_equal "Answer about Mailgun, the email API company.", posted_body.call.dig("decisions", "decisionPrompt")
    assert_equal %w[sells_to_businesses status], posted_body.call.dig("decisions", "questions").keys
    assert_equal({ "operating" => "Still operating", "shut_down" => "Shut down" },
                 posted_body.call.dig("decisions", "questions", "status", "criteria"))
  end

  def test_exe_reads_decisions_from_file
    posted_body = stub_search_with_decisions

    Tempfile.create(["decisions", ".json"]) do |file|
      file.write(DECISIONS_JSON)
      file.flush
      run_exe_in_process("exa-ai-search", "Mailgun (https://www.mailgun.com) company", "--api-key", "test_key",
                         "--decisions", "@#{file.path}")
    end

    assert_equal JSON.parse(DECISIONS_JSON)["questions"], posted_body.call.dig("decisions", "questions")
  end

  def test_exe_pretty_and_text_output_show_each_decision_answer
    stub_search_with_decisions
    expected = ["Decisions:", "  sells_to_businesses: noul 0.87", "  status: acquired (confidence 0.9)",
                "  developer_focus: score 2.0 (confidence 0.8)", "  founding_year: refusal"].join("\n")

    %w[pretty text].each do |format|
      stdout, = run_exe_in_process("exa-ai-search", "Mailgun (https://www.mailgun.com) company", "--api-key", "test_key",
                                   "--decisions", DECISIONS_JSON, "--output-format", format)

      assert_includes stdout, expected, format
    end
  end

  def test_exe_json_output_keeps_decisions
    stub_search_with_decisions

    stdout, = run_exe_in_process("exa-ai-search", "Mailgun (https://www.mailgun.com) company", "--api-key", "test_key",
                                 "--decisions", DECISIONS_JSON, "--output-format", "json")

    assert_equal({ "answers" => DECISION_ANSWERS }, JSON.parse(stdout)["decisions"])
  end

  def test_exe_rejects_bad_or_missing_decisions_without_a_request
    stub_request(:post, "https://api.exa.ai/search")

    [["--decisions", "{bad"], ["--decisions"], ["--decisions", "@/nonexistent/decisions.json"]].each do |flags|
      _stdout, stderr, exit_status = run_exe_in_process(
        "exa-ai-search", "Mailgun (https://www.mailgun.com) company", "--api-key", "test_key", *flags
      )

      assert_equal 1, exit_status, flags.inspect
      assert_match(/\AError: --decisions/, stderr)
    end
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_help_lists_new_flags
    output = `bundle exec exe/exa-ai-search --help`

    %w[--objective --user-identifier --compliance --snapshot-as-of].each do |flag|
      assert_includes output, flag
    end
  end

  def test_help_marks_livecrawl_deprecated
    output = `bundle exec exe/exa-ai-search --help`

    assert_includes output, "Deprecated: use --max-age-hours 0 --livecrawl-timeout 5000"
  end

  def test_exe_sends_new_flags_in_request_body
    posted_body = nil
    stub_request(:post, "https://api.exa.ai/search")
      .with { |request| posted_body = JSON.parse(request.body) }
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    run_exe_in_process(
      "exa-ai-search", "coffee near me", "--api-key", "test_key",
      "--objective", "Find primary sources", "--user-identifier", "user_42",
      "--compliance", "hipaa", "--snapshot-as-of", "2026-01-01T00:00:00Z",
      "--user-location", '{"country":"US"}'
    )

    assert_equal "Find primary sources", posted_body["objective"]
    assert_equal "user_42", posted_body["userIdentifier"]
    assert_equal "hipaa", posted_body["compliance"]
    assert_equal "2026-01-01T00:00:00Z", posted_body.dig("contents", "snapshotAsOf")
    assert_equal({ "country" => "US" }, posted_body["userLocation"])
  end

  def test_exe_prints_warnings_to_stderr
    warnings = [{ "code" => "PARAM_IGNORED", "path" => "contents.livecrawl", "message" => "livecrawl is ignored for lite search" }]
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [], warnings: warnings }.to_json, headers: { "Content-Type" => "application/json" })

    stdout, stderr = run_exe_in_process("exa-ai-search", "coffee near me", "--api-key", "test_key", "--output-format", "json")

    assert_includes stderr, "Warning: livecrawl is ignored for lite search (contents.livecrawl)"
    refute_includes stdout, "Warning:"
  end

  def test_print_request_writes_the_sent_body_to_stderr
    sent_body = nil
    stub_request(:post, "https://api.exa.ai/search")
      .with { |request| sent_body = request.body }
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--num-results", "2", "--text",
      "--text-max-characters", "500", "--print-request", "--api-key", "test_key"
    )

    assert_nil exit_status
    assert_equal 1, stderr.lines.count
    assert_equal sent_body, stderr.chomp
    assert_equal({ "maxCharacters" => 500 }, JSON.parse(stderr).dig("contents", "text"))
    assert_equal [], JSON.parse(stdout)["results"]
    refute_includes stderr, "test_key"
    refute_includes stderr, "x-api-key"
    refute_includes sent_body, "print"
  end

  def test_without_print_request_stderr_is_empty
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    _stdout, stderr = run_exe_in_process("exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key")

    assert_empty stderr
  end

  def test_print_request_with_help_prints_only_help
    stub_request(:post, "https://api.exa.ai/search")

    stdout, stderr, exit_status = run_exe_in_process("exa-ai-search", "--print-request", "--help")

    assert_equal 0, exit_status
    assert_includes stdout, "Usage: exa-ai search"
    assert_empty stderr
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_print_request_with_unknown_flag_prints_only_the_error
    stub_request(:post, "https://api.exa.ai/search")

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--print-request", "--bogus", "--api-key", "test_key"
    )

    refute_equal 0, exit_status
    assert_equal "Error: unknown option --bogus\n", stderr
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_help_mentions_print_request
    stdout, = run_exe_in_process("exa-ai-search", "--help")

    assert_includes stdout, "--print-request"
  end

  def test_user_location_without_value_stops_with_one_error_line
    _stdout, stderr = capture_io do
      error = assert_raises(SystemExit) do
        parse_search_args(["coffee shops open late in Brooklyn", "--user-location"])
      end
      assert_equal 1, error.status
    end

    assert_equal "Error: --user-location needs a value\n", stderr
  end

  def test_free_text_value_that_starts_with_dashes_and_has_whitespace_is_kept
    args = parse_search_args(["AI/ML infrastructure startups", "--objective", "--seed stage only, no public companies"])

    assert_equal "--seed stage only, no public companies", args[:objective]
  end

  def test_exe_sends_the_same_body_for_every_contents_flag
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

    _stdout, stderr, _exit_status = run_exe_in_process(
      "exa-ai-search", "AI/ML infrastructure startups with Series A funding", "--api-key", "test_key", "--print-request",
      "--text", "--text-max-characters", "100", "--include-html-tags", "--text-verbosity", "compact",
      "--summary", "--summary-query", "Name the founders", "--summary-schema", '{"type":"object"}',
      "--context", "--context-max-characters", "50",
      "--subpages", "1", "--subpage-target", "about", "--subpage-target", "careers",
      "--links", "2", "--image-links", "3",
      "--highlights", "--highlights-query", "funding rounds", "--highlights-max-characters", "10",
      "--highlights-num-sentences", "2", "--highlights-per-url", "4",
      "--livecrawl", "--livecrawl-timeout", "1000", "--max-age-hours", "0", "--snapshot-as-of", "2024-01-01"
    )

    expected_body = '{"query":"AI/ML infrastructure startups with Series A funding","type":"auto",' \
                    '"contents":{"snapshotAsOf":"2024-01-01",' \
                    '"text":{"maxCharacters":100,"includeHtmlTags":true,"verbosity":"compact"},' \
                    '"summary":{"query":"Name the founders","schema":{"type":"object"}},' \
                    '"context":{"maxCharacters":50},"subpages":1,"subpageTarget":["about","careers"],' \
                    '"extras":{"links":2,"imageLinks":3},' \
                    '"highlights":{"maxCharacters":10,"numSentences":2,"highlightsPerUrl":4,"query":"funding rounds"},' \
                    '"maxAgeHours":0,"livecrawlTimeout":1000}}'
    warned_flags = %w[--context --context-max-characters --subpages --subpage-target
                      --highlights-num-sentences --highlights-per-url --livecrawl]
    assert_equal warned_flags, stderr.lines[0...-1].map { |line| line[/\AWarning: (--[a-z-]+) is deprecated; /, 1] }
    assert_equal expected_body, stderr.lines.last.chomp
  end

  {
    "--text-max-characters" => ["3000", { "text" => { "maxCharacters" => 3000 } }],
    "--text-verbosity" => ["compact", { "text" => { "verbosity" => "compact" } }],
    "--include-html-tags" => [nil, { "text" => { "includeHtmlTags" => true } }],
    "--summary-query" => ["Name the founders", { "summary" => { "query" => "Name the founders" } }],
    "--summary-schema" => ['{"type":"object"}', { "summary" => { "schema" => { "type" => "object" } } }],
    "--context-max-characters" => ["500", { "context" => { "maxCharacters" => 500 } }],
    "--highlights-max-characters" => ["300", { "highlights" => { "maxCharacters" => 300 } }],
    "--highlights-num-sentences" => ["2", { "highlights" => { "numSentences" => 2 } }],
    "--highlights-per-url" => ["4", { "highlights" => { "highlightsPerUrl" => 4 } }],
    "--highlights-query" => ["funding rounds", { "highlights" => { "query" => "funding rounds" } }]
  }.each do |flag, (value, expected_contents)|
    flag_name = flag.delete_prefix("--").tr("-", "_")

    define_method("test_exe_sends_#{flag_name}_without_its_parent_flag") do
      posted_body = nil
      stub_request(:post, "https://api.exa.ai/search")
        .with { |request| posted_body = JSON.parse(request.body) }
        .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

      run_exe_in_process(
        "exa-ai-search", "AI/ML infrastructure startups with Series A funding", "--api-key", "test_key",
        *[flag, value].compact
      )

      assert_equal expected_contents, posted_body["contents"]
    end
  end

  # --api-key and --output-format must stop when their value is missing or
  # is the next flag, instead of taking that flag as the value.
  {
    "missing" => [],
    "another_flag" => ["--print-request"]
  }.each do |case_name, after_flag|
    %w[--api-key --output-format].each do |flag|
      define_method("test_exe_stops_when_#{flag.delete_prefix('--').tr('-', '_')}_value_is_#{case_name}") do
        stub_request(:post, "https://api.exa.ai/search")
          .to_return(status: 200, body: { results: [] }.to_json, headers: { "Content-Type" => "application/json" })

        stdout, stderr, exit_status = run_exe_in_process(
          "exa-ai-search", "AI/ML infrastructure startups with Series A funding", flag, *after_flag
        )

        assert_equal 1, exit_status
        assert_empty stdout
        assert_equal 1, stderr.lines.count
        assert_match(/\AError: #{flag} needs a value/, stderr)
        assert_not_requested :post, "https://api.exa.ai/search"
      end
    end
  end

  LIVECRAWL_WARNING = "--livecrawl is deprecated; use --max-age-hours 0 --livecrawl-timeout 5000"

  def test_exe_warns_on_a_deprecated_flag_and_still_sends_the_request
    stub_search_with_results

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key", "--livecrawl"
    )

    assert_nil exit_status
    assert_equal "Warning: #{LIVECRAWL_WARNING}\n", stderr
    assert_requested :post, "https://api.exa.ai/search"
  end

  def test_exe_prints_the_deprecation_warning_before_the_printed_request_body
    stub_search_with_results

    _stdout, stderr, = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key", "--livecrawl", "--print-request"
    )

    assert_equal 2, stderr.lines.count
    assert_equal "Warning: #{LIVECRAWL_WARNING}\n", stderr.lines[0]
    assert_equal({ "maxAgeHours" => 0, "livecrawlTimeout" => 5000 }, JSON.parse(stderr.lines[1])["contents"])
  end

  def test_exe_prints_the_reason_for_a_deprecated_flag_with_no_replacement
    stub_search_with_results

    _stdout, stderr, = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key", "--start-crawl-date", "2024-01-01"
    )

    assert_equal "Warning: --start-crawl-date is deprecated; the API ignores it and returns a warning\n", stderr
  end

  def test_exe_with_strict_stops_on_a_deprecated_flag_before_reading_the_api_key
    stub_search_with_results

    Exa::CLI::Base.stub(:resolve_api_key, ->(_) { raise "the API key must not be read" }) do
      stdout, stderr, exit_status = run_exe_in_process(
        "exa-ai-search", "venture-backed SaaS companies", "--livecrawl", "--strict"
      )

      assert_equal 1, exit_status
      assert_empty stdout
      assert_equal "Error: #{LIVECRAWL_WARNING}\n", stderr
    end
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_exe_with_strict_before_the_deprecated_flag_also_stops
    stub_search_with_results

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--strict", "--livecrawl", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal "Error: #{LIVECRAWL_WARNING}\n", stderr
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_exe_with_strict_lists_every_deprecated_flag
    stub_search_with_results

    _stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--strict", "--highlights",
      "--highlights-num-sentences", "2", "--include-text", "funding", "--api-key", "test_key"
    )

    assert_equal 1, exit_status
    assert_equal [
      "Error: --highlights-num-sentences is deprecated; use --highlights-max-characters\n",
      "Error: --include-text is deprecated\n"
    ], stderr.lines
    assert_not_requested :post, "https://api.exa.ai/search"
  end

  def test_exe_prints_one_warning_per_deprecated_flag_even_when_a_flag_repeats
    stub_search_with_results

    _stdout, stderr, = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key",
      "--exclude-text", "acquired", "--livecrawl", "--exclude-text", "bankrupt"
    )

    assert_equal [
      "Warning: --exclude-text is deprecated\n",
      "Warning: #{LIVECRAWL_WARNING}\n"
    ], stderr.lines
  end

  def test_exe_with_strict_and_no_deprecated_flag_changes_nothing
    stub_search_with_results

    stdout, stderr, exit_status = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key", "--strict", "--max-age-hours", "0"
    )

    assert_nil exit_status
    assert_empty stderr
    assert_equal "https://www.salesforce.com", JSON.parse(stdout)["results"].first["url"]
    assert_requested :post, "https://api.exa.ai/search"
  end

  %w[json pretty text toon].each do |output_format|
    define_method("test_exe_stdout_is_the_same_with_a_deprecation_warning_in_#{output_format}_format") do
      stub_search_with_results

      deprecated_stdout, deprecated_stderr, = run_exe_in_process(
        "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key",
        "--output-format", output_format, "--livecrawl"
      )
      replacement_stdout, = run_exe_in_process(
        "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key",
        "--output-format", output_format, "--max-age-hours", "0", "--livecrawl-timeout", "5000"
      )

      assert_equal "Warning: #{LIVECRAWL_WARNING}\n", deprecated_stderr
      refute_empty deprecated_stdout
      assert_equal replacement_stdout, deprecated_stdout
    end
  end

  def test_exe_prints_both_the_deprecation_warning_and_the_api_warning
    api_warnings = [{ "code" => "PARAM_IGNORED", "path" => "startCrawlDate", "message" => "startCrawlDate is ignored" }]
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { results: [], warnings: api_warnings }.to_json,
                 headers: { "Content-Type" => "application/json" })

    _stdout, stderr, = run_exe_in_process(
      "exa-ai-search", "venture-backed SaaS companies", "--api-key", "test_key", "--start-crawl-date", "2024-01-01"
    )

    assert_equal [
      "Warning: --start-crawl-date is deprecated; the API ignores it and returns a warning\n",
      "Warning: startCrawlDate is ignored (startCrawlDate)\n"
    ], stderr.lines
  end

  private

  # Stubs /search to return one result, so each output format has
  # something to print.
  def stub_search_with_results
    results = [{ "id" => "https://www.salesforce.com", "url" => "https://www.salesforce.com",
                 "title" => "Salesforce: The #1 AI CRM", "score" => 0.9 }]
    stub_request(:post, "https://api.exa.ai/search")
      .to_return(status: 200, body: { requestId: "req_1", results: results }.to_json,
                 headers: { "Content-Type" => "application/json" })
  end

  # Stubs a search that answers four decision questions and returns a
  # lambda that gives the parsed request body the CLI sent.
  def stub_search_with_decisions
    posted_body = nil
    stub_request(:post, "https://api.exa.ai/search")
      .with { |request| posted_body = JSON.parse(request.body) }
      .to_return(status: 200, body: { requestId: "req_1", results: [], decisions: { answers: DECISION_ANSWERS } }.to_json,
                 headers: { "Content-Type" => "application/json" })
    -> { posted_body }
  end

  # Helper method to parse command-line arguments
  # Uses the real SearchParser implementation to avoid code duplication
  def parse_search_args(argv)
    Exa::CLI::SearchParser.parse(argv)
  end
end
