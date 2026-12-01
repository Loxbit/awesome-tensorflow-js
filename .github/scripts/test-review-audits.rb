require 'fileutils'
require 'minitest/autorun'
require 'open3'
require 'tmpdir'

class ReviewAuditsTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir('review-audits')
    fake_gh = File.join(@dir, 'gh')
    File.write(fake_gh, <<~'RUBY')
      #!/usr/bin/env ruby
      require 'base64'
      require 'json'

      path = ARGV.last
      paginated = ARGV.include?('--paginate')
      abort 'Expected --slurp with --paginate' if paginated && !ARGV.include?('--slurp')
      repo = {full_name: 'Loxbit/Awesome-TensorFlow-JS', visibility: 'public',
              default_branch: 'master', archived: false}
      rules_path = "repos/#{repo[:full_name]}/rules/branches/master"
      approval = {type: 'pull_request', parameters: {require_code_owner_review: true,
                                                    required_approving_review_count: 1}}
      status = {type: 'required_status_checks',
                parameters: {required_status_checks: [{context: 'CodeRabbit Security'}]}}
      result = case path
               when 'orgs/Loxbit'
                 {public_repos: 2, total_private_repos: 0}
               when 'orgs/Loxbit/repos?type=all&per_page=100'
                 [[repo, repo.merge(full_name: 'Loxbit/opted-in')]]
               when 'repos/Loxbit/awesome-tensorflow-js'
                 repo
               when %r{/contents/\.github/CODEOWNERS\?ref=master\z}
                 {type: 'file', encoding: 'base64', content: Base64.strict_encode64("* @alice\n")}
               when %r{/codeowners/errors\?ref=master\z}
                 {errors: []}
               when rules_path
                 first, second = case ENV.fetch('AUDIT_SCENARIO')
                                 when 'status_on_next_page' then [[approval], [status]]
                                 when 'approval_on_next_page' then [[{type: 'deletion'}], [approval]]
                                 when 'single_page' then [[approval], nil]
                                 else abort 'Unexpected branch rules scenario'
                                 end
                 next_url = "https://api.github.com/#{rules_path}?page=2"
                 pages = {path => [first, second && %(<#{next_url}>; rel="next")],
                          next_url => [second, nil]}
                 if paginated
                   bodies = []
                   while path
                     body, link = pages.fetch(path)
                     bodies << body
                     path = link&.match(/<([^>]+)>; rel="next"/)&.[](1)
                   end
                   bodies
                 else
                   first
                 end
               else
                 abort "Unexpected GitHub route: #{path}"
               end
      puts JSON.generate(result)
    RUBY
    File.chmod(0o755, fake_gh)
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def run_audit(scenario, *args)
    env = { 'PATH' => "#{@dir}:#{ENV.fetch('PATH')}", 'AUDIT_SCENARIO' => scenario,
            'CODERABBIT_API_KEY' => 'test-key' }
    Open3.capture3(env, RbConfig.ruby, *args)
  end

  def run_continuity(scenario)
    path = File.join(__dir__, 'audit-owner-continuity.rb')
    run_audit(scenario, path, '--repository', 'awesome-tensorflow-js')
  end

  def run_policy(scenario)
    path = File.join(__dir__, 'audit-review-policy.rb')
    run_audit(scenario, '-e', <<~'RUBY', path)
      require 'json'
      require 'net/http'
      require 'yaml'

      def (Net::HTTP).start(host, _port, **_options)
        raise "Unexpected host: #{host}" unless host == 'api.coderabbit.ai'

        http = Object.new
        def http.request(request)
          data = case request.uri.path
                 when '/v1/repositories'
                   {data: [{full_name: 'Loxbit/awesome-tensorflow-js', id: '1'},
                           {full_name: 'Loxbit/opted-in', id: '2'}], next_cursor: nil}
                 when %r{\A/v1/repositories/([12])/configuration/effective\z}
                   approvals_enabled = Regexp.last_match(1) == '2' || ENV.fetch('AUDIT_SCENARIO') == 'enabled'
                   config = ReviewPolicy.global_overrides
                   config.fetch('reviews').fetch('auto_approvals')['enabled'] = approvals_enabled
                   {complete: true, yaml: YAML.dump(config)}
                 else
                   raise "Unexpected CodeRabbit route: #{request.uri.path}"
                 end
          response = Net::HTTPOK.new('1.1', '200', 'OK')
          response.define_singleton_method(:body) { JSON.generate(data) }
          response
        end
        yield http
      end

      load ARGV.shift
    RUBY
  end

  def test_required_coderabbit_status_on_second_page_fails_continuity
    output, error, status = run_continuity('status_on_next_page')
    assert_equal 1, status.exitstatus, error
    assert_includes output, 'active rulesets require a CodeRabbit status check'
  end

  def test_approval_rule_on_second_page_passes_continuity
    assert_continuity_passes('approval_on_next_page')
  end

  def test_single_page_rules_pass_continuity
    assert_continuity_passes('single_page')
  end

  def assert_continuity_passes(scenario)
    output, error, status = run_continuity(scenario)
    assert status.success?, "#{output}#{error}"
    assert_includes output, 'default branch ruleset checks passed'
  end

  def test_enabled_approvals_fail_even_when_global_overrides_match
    output, error, status = run_policy('enabled')
    assert_equal 1, status.exitstatus
    assert_equal "Loxbit/Awesome-TensorFlow-JS (public): policy differs at reviews.auto_approvals.enabled\n", error
    assert_includes output, 'Loxbit/opted-in (public): policy matches'
  end

  def test_disabled_approvals_pass_and_other_repositories_can_opt_in
    output, error, status = run_policy('disabled')
    assert status.success?, error
    assert_includes output, 'Loxbit/Awesome-TensorFlow-JS (public): policy matches'
    assert_includes output, 'Loxbit/opted-in (public): policy matches'
  end
end
