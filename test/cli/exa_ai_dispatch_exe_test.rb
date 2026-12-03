# frozen_string_literal: true

require "test_helper"

# Checks that exe/exa-ai sends each webset-* command to the executable of the
# same name. exe/exa-ai hands off with exec, which would replace the test
# process, so these tests catch the exec call and check its arguments instead.
class Exa::CLI::ExaAiDispatchExeTest < Minitest::Test
  EXE_DIR = File.expand_path("../../exe", __dir__)

  # Raised in place of a real exec. It is not a StandardError, so no rescue
  # in an executable can swallow it.
  class ExecCaught < Exception
    attr_reader :args

    def initialize(args)
      @args = args
      super("exec #{args.inspect}")
    end
  end

  # Prepended to Kernel so it runs before Kernel#exec. It only catches exec
  # while a test in this file has set the thread-local flag; at all other
  # times it calls the real exec.
  module CatchExec
    private

    def exec(*args)
      raise ExecCaught.new(args) if Thread.current[:exa_ai_catch_exec]

      super
    end
  end

  Kernel.prepend(CatchExec)

  def test_every_webset_branch_has_an_executable_of_the_same_name
    branch_names = webset_branch_names
    executable_names = Dir[File.join(EXE_DIR, "exa-ai-webset-*")].map { |path| File.basename(path).delete_prefix("exa-ai-") }

    refute_empty branch_names
    assert_equal executable_names.sort, branch_names.sort
  end

  def test_each_webset_branch_execs_the_executable_of_the_same_name
    webset_branch_names.each do |command|
      expected_path = File.join(EXE_DIR, "exa-ai-#{command}")

      assert_equal [expected_path, "--help"], exec_args_for(command, "--help"), "exa-ai #{command} execs the wrong file"
      assert File.executable?(expected_path), "#{expected_path} is not executable"
    end
  end

  private

  # Reads the names of the webset-* commands from the when branches in exe/exa-ai.
  def webset_branch_names
    File.read(File.join(EXE_DIR, "exa-ai")).scan(/when "(webset-[\w-]+)"/).flatten
  end

  # Runs exe/exa-ai in-process with the given arguments and returns the
  # arguments it passed to exec. Fails the test if it never called exec.
  def exec_args_for(*argv)
    Thread.current[:exa_ai_catch_exec] = true
    run_exe_in_process("exa-ai", *argv)
    flunk "exa-ai #{argv.join(' ')} did not exec"
  rescue ExecCaught => e
    e.args
  ensure
    Thread.current[:exa_ai_catch_exec] = nil
  end
end
