#!/usr/bin/env ruby

require 'json'
require 'open3'
require 'optparse'

options = { organization: 'Loxbit', team: 'githubtest' }
parser = OptionParser.new do |p|
  p.banner = 'Usage: ruby .github/scripts/select-codeowners.rb --repository NAME [--team SLUG]'
  p.on('--repository NAME', 'Loxbit repository name') { |value| options[:repository] = value }
  p.on('--team SLUG', 'Loxbit team slug (default: githubtest)') { |value| options[:team] = value }
  p.on('-h', '--help', 'Show usage') { puts p; exit 0 }
end

begin
  parser.parse!
  raise OptionParser::InvalidArgument, 'unexpected positional arguments' unless ARGV.empty?
  %i[repository team].each do |name|
    value = options[name]
    raise OptionParser::InvalidArgument, "invalid #{name}" unless value&.match?(/\A[A-Za-z0-9][A-Za-z0-9_.-]{0,99}\z/)
  end
rescue OptionParser::ParseError => e
  warn "#{e.message}\n#{parser}"
  exit 1
end

def github_json(path, paginate: false)
  args = ['gh', 'api', '--hostname', 'github.com']
  args.concat(['--paginate', '--slurp']) if paginate
  output, _error, status = Open3.capture3(*args, path)
  raise "GitHub could not read #{path}; check authentication and permissions" unless status.success?

  data = JSON.parse(output)
  paginate ? data.flatten(1) : data
end

begin
  organization = options.fetch(:organization)
  repository = options.fetch(:repository)
  team = options.fetch(:team)
  repo = github_json("repos/#{organization}/#{repository}")
  raise 'Repository does not belong to Loxbit' unless repo.fetch('owner').fetch('login').casecmp?(organization)
  raise 'Archived repositories are not supported' if repo.fetch('archived')

  members = github_json("orgs/#{organization}/teams/#{team}/members?per_page=100", paginate: true)
  raise 'Invalid team membership response' unless members.is_a?(Array)

  owners = members.filter_map do |member|
    next unless member.fetch('type') == 'User'

    login = member.fetch('login')
    raise 'Invalid GitHub username in membership response' unless login.match?(/\A[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?\z/)

    membership = github_json("orgs/#{organization}/memberships/#{login}")
    next unless membership.fetch('state') == 'active'

    permission = github_json("repos/#{organization}/#{repository}/collaborators/#{login}/permission")
    next unless %w[write maintain admin].include?(permission.fetch('permission'))

    login
  end.uniq { |login| login.downcase }.sort_by(&:downcase)
  raise 'No active team members with repository write access were found' if owners.empty?

  puts '# Loxbit code owners: active team members with repository write access.'
  puts '# Regenerate and review when membership or repository access changes.'
  puts "* #{owners.map { |login| "@#{login}" }.join(' ')}"
rescue KeyError, TypeError, JSON::ParserError, SystemCallError, RuntimeError => e
  warn "Code owner selection failed: #{e.message}"
  exit 1
end
