require 'json'
require 'net/http'
require 'open3'
require 'uri'
require_relative 'validate-review-policy'

ORG = 'Loxbit'.freeze
APPROVALS_DISABLED_REPO = 'loxbit/awesome-tensorflow-js'.freeze

def github(path, *options)
  output, status = Open3.capture2('gh', 'api', '--hostname', 'github.com', *options, path)
  abort 'GitHub inventory request failed; check your gh authentication and repository access.' unless status.success?

  JSON.parse(output)
end

class CodeRabbitCatalog
  def initialize(key, region, workspace_key)
    @key = key
    @host = { 'us' => 'https://api.coderabbit.ai', 'eu' => 'https://api.eu.coderabbit.ai' }.fetch(region)
    @scope = workspace_key ? { org_name: ORG } : {}
  end

  def get(path, **query)
    uri = URI("#{@host}/v1/#{path}")
    uri.query = URI.encode_www_form(@scope.merge(query))
    request = Net::HTTP::Get.new(uri, 'x-coderabbitai-api-key' => @key, 'Accept' => 'application/json')
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 20) do |http|
      http.request(request)
    end
    raise "CodeRabbit API returned HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end

  def installed
    ids = {}
    seen = []
    query = { limit: 100 }
    loop do
      page = get('repositories', **query)
      page.fetch('data').each do |repo|
        name = repo.fetch('full_name').downcase
        next unless name.start_with?("#{ORG.downcase}/")

        id = repo.fetch('id')
        raise 'Invalid repository ID in the CodeRabbit inventory' unless id.match?(/\A[1-9]\d*\z/)

        ids[name] = id
      end
      cursor = page.fetch('next_cursor')
      return ids unless cursor
      raise 'CodeRabbit returned a repeated pagination cursor' if seen.include?(cursor)

      seen << cursor
      query[:cursor] = cursor
    end
  end
end

if ARGV.include?('--help')
  puts 'Usage: ruby .github/scripts/audit-review-policy.rb [--eu] [--workspace-key]'
  exit
end
abort 'Unrecognized option; see --help' unless (ARGV - %w[--eu --workspace-key]).empty?
key = ENV['CODERABBIT_API_KEY']
abort 'Set CODERABBIT_API_KEY to a key with configuration read access.' if key.nil? || key.empty?

begin
  organization = github("orgs/#{ORG}")
  repos = github("orgs/#{ORG}/repos?type=all&per_page=100", '--paginate', '--slurp').flatten(1)
  public_repos, other_repos = repos.partition { |repo| repo.fetch('visibility') == 'public' }
  inventory_complete = organization['public_repos'] == public_repos.size &&
                       organization['total_private_repos'] == other_repos.size
  unless inventory_complete
    warn 'GitHub inventory is incomplete or changed during the audit. Verify access to all public and non-public repositories.'
  end

  catalog = CodeRabbitCatalog.new(key, ARGV.include?('--eu') ? 'eu' : 'us', ARGV.include?('--workspace-key'))
  installed = catalog.installed
  policy = ReviewPolicy.global_overrides
  active_repos = repos.reject { |repo| repo.fetch('archived') }
  abort 'No active repositories available to audit.' if active_repos.empty?

  failures = active_repos.count do |repo|
    name = repo.fetch('full_name')
    id = installed[name.downcase]
    label = "#{name} (#{repo.fetch('visibility')})"
    if !id
      warn "#{label}: missing from the accessible CodeRabbit installation"
      next true
    end

    result = catalog.get("repositories/#{id}/configuration/effective")
    unless result.fetch('complete') == true
      warn "#{label}: effective review configuration unavailable"
      next true
    end

    config = YAML.safe_load(result.fetch('yaml'))
    differences = ReviewPolicy.differences(policy, config) + ReviewPolicy.coverage_exclusions(config)
    if name.downcase == APPROVALS_DISABLED_REPO
      differences += ReviewPolicy.differences({ 'reviews' => { 'auto_approvals' => { 'enabled' => false } } }, config)
    end
    if differences.empty?
      puts "#{label}: policy matches"
      false
    else
      warn "#{label}: policy differs at #{differences.uniq.join(', ')}"
      true
    end
  end
  puts "Audited #{active_repos.size} active Loxbit repositories; #{failures} require attention."
  exit(1) if failures.positive? || !inventory_complete
rescue KeyError, TypeError, JSON::ParserError, Psych::Exception, SystemCallError, IOError,
       Timeout::Error, OpenSSL::SSL::SSLError, SocketError, RuntimeError => e
  # Do not print raw response data, which can include private configuration.
  warn "Audit could not complete: #{e.instance_of?(RuntimeError) ? e.message : e.class}"
  exit(1)
end
