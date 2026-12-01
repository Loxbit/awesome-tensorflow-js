require 'base64'
require 'json'
require 'open3'
require 'optparse'
require 'uri'

ORG = 'Loxbit'.freeze
OWNER_PATHS = %w[.github/CODEOWNERS CODEOWNERS docs/CODEOWNERS].freeze

class GitHubReadError < StandardError; end

def github(path, paginate: false, allow_missing: false)
  args = %w[gh api --hostname github.com]
  args += %w[--paginate --slurp] if paginate
  output, error, status = Open3.capture3(*args, path)
  return nil if !status.success? && allow_missing && error.match?(/\(HTTP 404\)/)
  raise GitHubReadError, "Cannot read #{path}; check GitHub access" unless status.success?

  result = JSON.parse(output)
  paginate ? result.flatten(1) : result
end

def continuity_issues(repo)
  name = repo.fetch('full_name')
  branch = URI.encode_www_form_component(repo.fetch('default_branch'))
  paths = OWNER_PATHS.lazy.map do |path|
    github("repos/#{name}/contents/#{path}?ref=#{branch}", allow_missing: true)
  end
  file = paths.find { |candidate| candidate }
  issues = []
  if !file
    issues << 'no readable CODEOWNERS on the default branch'
  elsif file['type'] != 'file' || file['encoding'] != 'base64'
    issues << 'CODEOWNERS is not a regular, readable file'
  else
    content = Base64.strict_decode64(file.fetch('content').delete("\r\n"))
    entries = content.each_line.map do |line|
      line.strip.split(/(?<!\\)\s+/).take_while { |field| !field.start_with?('#') }
    end
    last_default = entries.reverse.find { |fields| fields.first == '*' }
    issues << 'CODEOWNERS has no owned catch-all rule' unless last_default && last_default.size > 1
    issues << 'CODEOWNERS contains ownerless patterns' if entries.any? { |fields| fields.size == 1 }
    errors = github("repos/#{name}/codeowners/errors?ref=#{branch}").fetch('errors')
    issues << "GitHub reports #{errors.size} CODEOWNERS error(s)" unless errors.empty?
  end

  rules = github("repos/#{name}/rules/branches/#{branch}", paginate: true)
  review = rules.select { |rule| rule.fetch('type') == 'pull_request' }.map { |rule| rule.fetch('parameters') }
  unless review.any? { |rule| rule['require_code_owner_review'] == true } &&
         review.any? { |rule| rule.fetch('required_approving_review_count', 0).positive? }
    issues << 'active rulesets do not require code owner review and an approval'
  end
  checks = rules.select { |rule| rule.fetch('type') == 'required_status_checks' }.flat_map do |rule|
    rule.fetch('parameters').fetch('required_status_checks')
  end
  issues << 'active rulesets require a CodeRabbit status check' if checks.any? do |check|
    check.fetch('context').match?(/code[\s_-]*rabbit/i)
  end
  issues
end

options = {}
parser = OptionParser.new do |p|
  p.banner = 'Usage: ruby .github/scripts/audit-owner-continuity.rb [--repository NAME]'
  p.on('--repository NAME', 'Check one repository instead of the organization inventory') do |name|
    raise OptionParser::InvalidArgument, name unless name.match?(/\A[A-Za-z0-9][A-Za-z0-9_.-]{0,99}\z/)

    options[:repository] = name
  end
end

begin
  parser.parse!
  raise OptionParser::InvalidArgument, 'unexpected positional arguments' unless ARGV.empty?

  complete = true
  if options[:repository]
    repos = [github("repos/#{ORG}/#{options.fetch(:repository)}")]
  else
    org = github("orgs/#{ORG}")
    repos = github("orgs/#{ORG}/repos?type=all&per_page=100", paginate: true)
    public_count = repos.count { |repo| repo.fetch('visibility') == 'public' }
    complete = public_count == org['public_repos'] && repos.size - public_count == org['total_private_repos']
    warn 'Loxbit inventory is incomplete. Authenticate with access to all repositories and organization counts.' unless complete
  end

  active = repos.reject { |repo| repo.fetch('archived') }
  abort 'No active repositories available to audit' if active.empty?

  failures = active.count do |repo|
    name = repo.fetch('full_name')
    raise GitHubReadError, 'Inventory includes a repository outside Loxbit' unless name.split('/').first.casecmp?(ORG)

    problems = continuity_issues(repo)
    puts "#{name}: #{problems.empty? ? 'default branch ruleset checks passed' : problems.join('; ')}"
    !problems.empty?
  rescue GitHubReadError => e
    warn "#{name}: #{e.message}"
    true
  end

  exit(1) unless complete && failures.zero?
rescue OptionParser::ParseError, GitHubReadError, KeyError, TypeError, ArgumentError, JSON::ParserError, SystemCallError => e
  abort "Owner continuity audit could not complete: #{e.message}"
end
