require 'yaml'

module ReviewPolicy
  DIR = File.expand_path('../review-policy', __dir__)
  RISK_LIMITS = { 'max_merge_risk' => 'minimal', 'max_security_risk' => 'minimal' }.freeze

  def self.global_overrides
    YAML.safe_load_file(File.join(DIR, 'global-overrides.yaml'))
  end

  # Effective settings can include additional repository rules and scanners.
  def self.differences(expected, actual, path = [])
    location = path.empty? ? 'configuration' : path.join('.')
    if expected.is_a?(Hash) && actual.is_a?(Hash)
      expected.flat_map { |key, value| differences(value, actual[key], path + [key]) }
    elsif location == 'reviews.auto_approvals.overrides' && actual.is_a?(Array)
      # A partial match might accept an entry limited to a team or excluding a path.
      (expected - actual).empty? ? [] : [location]
    elsif expected.is_a?(Array) && actual.is_a?(Array)
      expected.all? { |value| actual.any? { |entry| differences(value, entry).empty? } } ? [] : [location]
    else
      expected.eql?(actual) ? [] : [location]
    end
  end

  def self.coverage_exclusions(config)
    return [] unless config.is_a?(Hash)

    exclusions = %w[ignore_title_keywords ignore_usernames labels].map { |key| ['reviews', 'auto_review', key] }
    exclusions << ['reviews', 'path_filters']
    exclusions.filter_map { |path| path.join('.') unless [nil, []].include?(config.dig(*path)) }
  end

  def self.approval_guards
    RISK_LIMITS.merge(
      'approve_on_skipped_review' => false,
      'allow_author_approval' => false,
      'overrides' => [RISK_LIMITS.merge('paths' => ['**'])]
    )
  end
end

if $PROGRAM_NAME == __FILE__
  root = File.expand_path('../..', __dir__)
  config = YAML.safe_load_file(File.join(root, '.coderabbit.yaml'))
  overrides = ReviewPolicy.global_overrides
  opt_in = YAML.safe_load_file(File.join(ReviewPolicy::DIR, 'minimal-approval-opt-in.yaml'))
  approvals = overrides.fetch('reviews').fetch('auto_approvals')
  abort 'Global overrides must apply the Minimal guards without opting repositories into bot approvals' unless
    approvals == ReviewPolicy.approval_guards && !overrides.fetch('reviews').key?('request_changes_workflow')
  abort 'Opt-in must enable bot approval with the Minimal guards and no other changes' unless
    opt_in == { 'reviews' => { 'auto_approvals' => ReviewPolicy.approval_guards.merge('enabled' => true) } }

  # Preserve the existing repository CI and maintainer approval contract.
  requirements = {
    'reviews' => {
      'auto_review' => {
        'enabled' => true, 'auto_incremental_review' => true,
        'auto_pause_after_reviewed_commits' => 0, 'base_branches' => ['.*']
      },
      'auto_approvals' => { 'enabled' => false },
      'finishing_touches' => %w[autofix fix_ci resolve_merge_conflict].to_h { |key| [key, { 'enabled' => true }] }
    },
    'issue_enrichment' => {
      'auto_enrich' => { 'enabled' => true },
      'planning' => { 'enabled' => true, 'auto_planning' => { 'enabled' => true } },
      'labeling' => { 'auto_apply_labels' => false }
    }
  }
  failures = ReviewPolicy.differences(requirements, config) +
             ReviewPolicy.differences(overrides, config) + ReviewPolicy.coverage_exclusions(config)
  abort "Review policy failed: #{failures.uniq.join(', ')}" unless failures.empty?

  puts 'Loxbit review policy and repository safety gates: PASS'
end
