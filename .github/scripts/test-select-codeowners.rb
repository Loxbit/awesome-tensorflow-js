require 'minitest/autorun'
require 'open3'
require 'tmpdir'

class SelectCodeownersTest < Minitest::Test
  SCRIPT = File.expand_path('select-codeowners.rb', __dir__)

  def setup
    @dir = Dir.mktmpdir('codeowners-test')
    fake_gh = File.join(@dir, 'gh')
    File.write(fake_gh, <<~'RUBY')
      #!/usr/bin/env ruby
      require 'json'
      path = ARGV.last
      scenario = ENV.fetch('OWNER_TEST_SCENARIO')
      abort 'Missing API access' if scenario == 'api_denied' && path.include?('memberships/')
      result = case path
               when 'repos/Loxbit/example'
                 {owner: {login: 'Loxbit'}, archived: scenario == 'archived'}
               when 'orgs/Loxbit/teams/githubtest/members?per_page=100'
                 abort 'Pagination not enabled' unless ARGV.include?('--paginate') && ARGV.include?('--slurp')
                 [[{login: 'alice', type: 'User'}, {login: 'bob', type: 'User'}],
                  [{login: 'robot', type: 'Bot'}, {login: 'carol', type: 'User'}]]
               when %r{orgs/Loxbit/memberships/}
                 {state: path.end_with?('/carol') ? 'pending' : 'active'}
               when %r{repos/Loxbit/example/collaborators/.*/permission}
                 {permission: path.include?('/alice/') && scenario != 'no_write' ? 'write' : 'read'}
               else
                 abort 'Unexpected route'
               end
      puts JSON.generate(result)
    RUBY
    File.chmod(0o755, fake_gh)
  end

  def teardown
    require 'fileutils'
    FileUtils.remove_entry(@dir)
  end

  def run_selector(scenario, *args)
    env = { 'PATH' => "#{@dir}:#{ENV.fetch('PATH')}", 'OWNER_TEST_SCENARIO' => scenario }
    Open3.capture3(env, RbConfig.ruby, SCRIPT, *args)
  end

  def test_selects_only_active_human_members_with_write_access_across_pages
    output, error, status = run_selector('ok', '--repository', 'example')
    assert status.success?, error
    assert_equal '* @alice', output.lines.last.strip
    refute_match(/bob|robot|carol/, output)
  end

  def test_inaccessible_membership_fails_without_partial_output
    output, error, status = run_selector('api_denied', '--repository', 'example')
    refute status.success?
    assert_empty output
    assert_match(/check authentication and permissions/, error)
  end

  def test_no_eligible_members_and_archived_repositories_fail
    %w[no_write archived].each do |scenario|
      output, _error, status = run_selector(scenario, '--repository', 'example')
      refute status.success?, scenario
      assert_empty output
    end
  end

  def test_rejects_invalid_repository_names
    output, _error, status = run_selector('ok', '--repository', '../elsewhere')
    refute status.success?
    assert_empty output
  end
end
