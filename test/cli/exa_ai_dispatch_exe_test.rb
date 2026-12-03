# frozen_string_literal: true

require "test_helper"

# Checks that exe/exa-ai sends each command to the executable of the same
# name. exe/exa-ai hands off with exec, which would replace the test process,
# so these tests read exe/exa-ai as text instead of running it.
class Exa::CLI::ExaAiDispatchExeTest < Minitest::Test
  EXE_DIR = File.expand_path("../../exe", __dir__)
  DISPATCHER_SOURCE = File.read(File.join(EXE_DIR, "exa-ai"))

  # Matches a when branch and the exec line under it, and captures the
  # command name and the name of the executable it execs.
  BRANCH_PATTERN = /when "([\w-]+)"\s*\n\s*exec File\.expand_path\("\.\.\/exa-ai-([\w-]+)", __FILE__\)/

  # Checks that the pattern found every exec line in exe/exa-ai, so a branch
  # written in another format cannot slip past the other tests.
  def test_branch_pattern_finds_every_exec_line
    exec_line_count = DISPATCHER_SOURCE.scan(/^\s*exec\b/).size

    refute_equal 0, exec_line_count
    assert_equal exec_line_count, command_and_target_pairs.size
  end

  # Checks that each command execs exe/exa-ai-<same name>, and that this
  # file exists and is executable.
  def test_each_command_execs_the_executable_of_the_same_name
    command_and_target_pairs.each do |command, target|
      target_path = File.join(EXE_DIR, "exa-ai-#{target}")

      assert_equal command, target, "exa-ai #{command} execs exa-ai-#{target}"
      assert File.executable?(target_path), "#{target_path} is missing or not executable"
    end
  end

  # Checks that the webset-* commands in exe/exa-ai and the exe/exa-ai-webset-*
  # files are the same set.
  def test_webset_commands_match_webset_executables
    webset_commands = command_and_target_pairs.map(&:first).grep(/\Awebset-/)
    webset_executables = Dir[File.join(EXE_DIR, "exa-ai-webset-*")].map { |path| File.basename(path).delete_prefix("exa-ai-") }

    refute_empty webset_commands
    assert_equal webset_executables.sort, webset_commands.sort
  end

  private

  # Returns [command, target] for each when branch in exe/exa-ai that execs
  # exe/exa-ai-<target>.
  def command_and_target_pairs
    DISPATCHER_SOURCE.scan(BRANCH_PATTERN)
  end
end
