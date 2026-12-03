# frozen_string_literal: true

require "test_helper"
require "json"
require "tempfile"
require "open3"

# Integration tests for Enrichments CLI commands
# Tests the actual CLI executables with real API calls
#
# NOTE: These tests make REAL API calls and cannot use VCR because VCR cannot
# intercept HTTP calls from external processes (CLI commands run via Open3).
#
# To run these tests:
# 1. Set EXA_API_KEY environment variable
# 2. Run: bundle exec rake test TEST=test/integration/enrichments_cli_integration_test.rb
#
# Tests are skipped in CI unless RUN_CLI_INTEGRATION_TESTS=true is set.
# Help and error handling tests run the command in-process with
# run_exe_in_process, so in the normal run VCR and WebMock block any request
# they send. With RUN_INTEGRATION_TESTS=true, test_helper.rb allows real
# connections outside a cassette, so a request from these tests would go live.
class EnrichmentsCLIIntegrationTest < Minitest::Test
  include WebsetsCleanupHelper

  def skip_unless_cli_integration_enabled
    skip "Set RUN_CLI_INTEGRATION_TESTS=true to run CLI integration tests" unless ENV["RUN_CLI_INTEGRATION_TESTS"] == "true"
  end

  def setup
    super

    # Check for API key before proceeding with CLI integration tests
    if ENV["RUN_CLI_INTEGRATION_TESTS"] == "true"
      if ENV["EXA_API_KEY"].nil? || ENV["EXA_API_KEY"].empty?
        flunk "EXA_API_KEY environment variable must be set to run CLI integration tests. " \
              "Set it with: export EXA_API_KEY=your_api_key"
      end
    end

    @api_key = ENV.fetch("EXA_API_KEY", "test_key_for_vcr")
    ENV["EXA_API_KEY"] = @api_key
  end

  def teardown
    super
    Exa.reset
  end

  # Helper to run a CLI command and return stdout, stderr, and status
  def run_command(command)
    stdout, stderr, status = Open3.capture3(command)
    [stdout, stderr, status]
  end

  # Helper to parse JSON output from a command
  def parse_json_output(stdout)
    return {} if stdout.nil? || stdout.strip.empty?
    JSON.parse(stdout)
  rescue JSON::ParserError => e
    puts "Failed to parse JSON: #{stdout.inspect}"
    raise
  end

  # Test enrichment-create command with basic text format
  def test_enrichment_create_text_format
    skip_unless_cli_integration_enabled

          # First create a webset
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Tech companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      # Create enrichment
      command = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                "--description 'Find company email' " \
                "--format text " \
                "--output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-create should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)
      track_enrichment(webset_id, result["id"])

      assert_includes result["id"], "enrich_"
      assert_equal "webset_enrichment", result["object"]
      assert_equal "text", result["format"]
    end


  # Test enrichment-create with options format
  def test_enrichment_create_options_format
    skip_unless_cli_integration_enabled

          # First create a webset
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Startups\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      # Create enrichment with options format
      options = [
        { label: "Small (1-10)" },
        { label: "Medium (11-50)" },
        { label: "Large (51+)" }
      ]

      command = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                "--description 'Company size category' " \
                "--format options " \
                "--options '#{JSON.generate(options)}' " \
                "--output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-create with options should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)
      track_enrichment(webset_id, result["id"])

      assert_equal "options", result["format"]
      assert_equal 3, result["options"].length
    end


  # Test enrichment-create with options from file
  def test_enrichment_create_options_from_file
    skip_unless_cli_integration_enabled

          # First create a webset
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"E-commerce companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      # Create temporary options file
      options_file = Tempfile.new(["options", ".json"])
      options = [
        { label: "Yes" },
        { label: "No" },
        { label: "Unknown" }
      ]
      options_file.write(JSON.generate(options))
      options_file.close

      # Create enrichment with options from file
      command = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                "--description 'Has mobile app?' " \
                "--format options " \
                "--options @#{options_file.path} " \
                "--output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-create with options file should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)
      track_enrichment(webset_id, result["id"])

      assert_equal "options", result["format"]
      assert_equal 3, result["options"].length

      options_file.unlink
    end


  # Test enrichment-get command
  def test_enrichment_get
    skip_unless_cli_integration_enabled

          # First create a webset and enrichment
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Healthcare companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      create_enrich_cmd = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                          "--description 'Find phone number' " \
                          "--format text " \
                          "--output-format json"
      enrich_stdout, enrich_stderr, enrich_status = run_command(create_enrich_cmd)
      assert enrich_status.success?, "enrichment-create failed: #{enrich_stderr}"

      enrichment = parse_json_output(enrich_stdout)
      refute_nil enrichment["id"], "enrichment-create returned no ID"
      enrichment_id = track_enrichment(webset_id, enrichment["id"])

      # Get the enrichment
      command = "bundle exec exe/exa-ai enrichment-get #{webset_id} #{enrichment_id} --output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-get should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)

      assert_equal enrichment_id, result["id"]
      assert_equal "webset_enrichment", result["object"]
    end


  # Test enrichment-list command
  def test_enrichment_list
    skip_unless_cli_integration_enabled

          # First create a webset with enrichments
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Fintech companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      # Create an enrichment
      create_enrich_cmd = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                          "--description 'Find headquarters location' " \
                          "--format text " \
                          "--output-format json"
      enrich_stdout, enrich_stderr, enrich_status = run_command(create_enrich_cmd)
      assert enrich_status.success?, "enrichment-create failed: #{enrich_stderr}"

      enrichment = parse_json_output(enrich_stdout)
      refute_nil enrichment["id"], "enrichment-create returned no ID"
      track_enrichment(webset_id, enrichment["id"])

      # List enrichments
      command = "bundle exec exe/exa-ai enrichment-list #{webset_id} --output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-list should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)

      # List response has data array
      assert result["data"].is_a?(Array)
      refute_empty result["data"]
    end


  # Test enrichment-update command
  def test_enrichment_update
    skip_unless_cli_integration_enabled

          # Create webset and enrichment
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Retail companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      create_enrich_cmd = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                          "--description 'Initial description' " \
                          "--format text " \
                          "--output-format json"
      enrich_stdout, enrich_stderr, enrich_status = run_command(create_enrich_cmd)
      assert enrich_status.success?, "enrichment-create failed: #{enrich_stderr}"

      enrichment = parse_json_output(enrich_stdout)
      refute_nil enrichment["id"], "enrichment-create returned no ID"
      enrichment_id = track_enrichment(webset_id, enrichment["id"])

      # Update the enrichment
      command = "bundle exec exe/exa-ai enrichment-update #{webset_id} #{enrichment_id} " \
                "--description 'Updated description' " \
                "--output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-update should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)

      assert_equal enrichment_id, result["id"]
      assert_equal "Updated description", result["description"]
    end


  # Test enrichment-delete command
  def test_enrichment_delete
    skip_unless_cli_integration_enabled

          # Create webset and enrichment
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Manufacturing companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      create_enrich_cmd = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                          "--description 'To be deleted' " \
                          "--format text " \
                          "--output-format json"
      enrich_stdout, enrich_stderr, enrich_status = run_command(create_enrich_cmd)
      assert enrich_status.success?, "enrichment-create failed: #{enrich_stderr}"

      enrichment = parse_json_output(enrich_stdout)
      refute_nil enrichment["id"], "enrichment-create returned no ID"
      enrichment_id = track_enrichment(webset_id, enrichment["id"])

      # Delete the enrichment (with --force to skip confirmation)
      command = "bundle exec exe/exa-ai enrichment-delete #{webset_id} #{enrichment_id} " \
                "--force --output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-delete should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)

      # API returns the enrichment object after deletion
      assert_equal enrichment_id, result["id"]
      assert_equal "webset_enrichment", result["object"]
    end


  # Test enrichment-cancel command
  def test_enrichment_cancel
    skip_unless_cli_integration_enabled

          # Create webset and enrichment
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"Education companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      create_enrich_cmd = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                          "--description 'To be cancelled' " \
                          "--format text " \
                          "--output-format json"
      enrich_stdout, enrich_stderr, enrich_status = run_command(create_enrich_cmd)
      assert enrich_status.success?, "enrichment-create failed: #{enrich_stderr}"

      enrichment = parse_json_output(enrich_stdout)
      refute_nil enrichment["id"], "enrichment-create returned no ID"
      enrichment_id = track_enrichment(webset_id, enrichment["id"])

      # Cancel the enrichment
      command = "bundle exec exe/exa-ai enrichment-cancel #{webset_id} #{enrichment_id} --output-format json"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-cancel should succeed. stderr: #{stderr}, stdout: #{stdout}"
      result = parse_json_output(stdout)

      assert_equal enrichment_id, result["id"]
      assert_includes ["cancelled", "idle", "pending", "running", "completed"], result["status"]
    end


  # Test enrichment-create with pretty output
  def test_enrichment_create_pretty_format
    skip_unless_cli_integration_enabled

          # Create webset
      create_ws_cmd = "bundle exec exe/exa-ai webset-create " \
                      "--search '{\"query\":\"AI companies\",\"count\":1}' " \
                      "--output-format json"
      ws_stdout, ws_stderr, ws_status = run_command(create_ws_cmd)
      assert ws_status.success?, "webset-create failed: #{ws_stderr}"

      webset = parse_json_output(ws_stdout)
      refute_nil webset["id"], "webset-create returned no ID"
      webset_id = track_webset(webset["id"])

      # Create enrichment with pretty format
      command = "bundle exec exe/exa-ai enrichment-create #{webset_id} " \
                "--description 'Find website URL' " \
                "--format url " \
                "--output-format pretty"

      stdout, stderr, status = run_command(command)

      assert status.success?, "enrichment-create with pretty format should succeed. stderr: #{stderr}, stdout: #{stdout}"
      # Pretty format outputs human-readable text, not JSON
      assert_includes stdout, "Enrichment ID:"
      assert_includes stdout, "Webset ID:"
      assert_includes stdout, "Status:"
      assert_includes stdout, "Description:"
      assert_includes stdout, "Format:"

      # Extract and track the enrichment ID from the pretty output
      enrichment_id = stdout.match(/Enrichment ID: (wenrich_\w+|enrich_\w+)/)[1]
      track_enrichment(webset_id, enrichment_id)
    end


  # Test error handling for invalid format
  # The exe turns any StandardError, VCR's blocked-request error included,
  # into exit 1, so each error test checks which validation rejected the command.
  def test_enrichment_create_invalid_format
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-create", "ws_test",
                                                     "--description", "Test",
                                                     "--format", "invalid_format",
                                                     "--output-format", "json")

    assert_equal 1, exit_status, "enrichment-create with invalid format should fail. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stderr, "Error: --format must be one of: #{Exa::Constants::Websets::ENRICHMENT_FORMATS.join(', ')}"
  end

  # Test error handling for missing description
  def test_enrichment_create_missing_description
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-create", "ws_test",
                                                     "--format", "text",
                                                     "--output-format", "json")

    assert_equal 1, exit_status, "enrichment-create without description should fail. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stderr, "Error: --description is required"
  end

  # Test error handling for options format without options
  def test_enrichment_create_options_without_options
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-create", "ws_test",
                                                     "--description", "Test",
                                                     "--format", "options",
                                                     "--output-format", "json")

    assert_equal 1, exit_status, "enrichment-create with options format but no options should fail. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stderr, "Error: --options is required when format is 'options'"
  end

  # Test help output for each command
  def test_enrichment_create_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-create", "--help")

    assert_equal 0, exit_status, "enrichment-create --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
    assert_includes stdout, "--description"
    assert_includes stdout, "--format"
    assert_includes stdout, "--options"
  end

  def test_enrichment_get_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-get", "--help")

    assert_equal 0, exit_status, "enrichment-get --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
    assert_includes stdout, "enrichment_id"
  end

  def test_enrichment_list_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-list", "--help")

    assert_equal 0, exit_status, "enrichment-list --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
  end

  def test_enrichment_update_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-update", "--help")

    assert_equal 0, exit_status, "enrichment-update --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
    assert_includes stdout, "enrichment_id"
    assert_includes stdout, "--description"
  end

  def test_enrichment_delete_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-delete", "--help")

    assert_equal 0, exit_status, "enrichment-delete --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
    assert_includes stdout, "enrichment_id"
    assert_includes stdout, "--force"
  end

  def test_enrichment_cancel_help
    stdout, stderr, exit_status = run_exe_in_process("exa-ai-enrichment-cancel", "--help")

    assert_equal 0, exit_status, "enrichment-cancel --help should succeed. stderr: #{stderr}, stdout: #{stdout}"
    assert_includes stdout, "Usage:"
    assert_includes stdout, "webset_id"
    assert_includes stdout, "enrichment_id"
  end
end
