<!-- coderabbit-ai-generated:v1 -->

# Coordinated review and fix verification

GitHub is the source of truth for the pull request, findings, verification, and merge decision. CodeRabbit and Copilot provide advisory reviews. Notion AI may summarize approved notes and track follow-up work. Code owners decide whether the change is ready, using the evidence from independent CI. See [review continuity](review-continuity.md) for the process when a provider is unavailable.

## Review workflow

1. **Define the task.** In the pull request, record the problem, intended outcome, affected scope, and verification plan. New resource contributions still follow the one-resource rule.
2. **Review the applicable areas.** The existing pull request workflow publishes an advisory packet tailored to the changed paths. It always covers intent, correctness, verification, and recurrence. It adds content, accessibility, security, privacy, automation, compatibility, reliability, and rollout checks as applicable. The packet is a checklist; it does not run tests or attest that a reviewer covered every area.
3. **Consolidate findings.** A human reviewer links confirmed findings in GitHub, groups duplicates, separates missing evidence from defects, and records impact. Treat CodeRabbit, Copilot, and other bots as evidence sources. An AI comment does not count as approval.
4. **Verify the fix.** Record the root cause, the change that addresses it, a regression check, and the result for the latest commit. Use the narrowest repeatable verification available. For a documentation fix, that can be rendering or checking the changed link instead of adding an application test. An AI suggested fix receives normal code owner review and independent CI.
5. **Track what remains.** Link unresolved findings to GitHub issues with an owner and next review date. Notion AI can summarize those assignments, decisions, and evidence with the prompt below. Only close a finding after verified evidence or a documented maintainer decision.

## Use the packet locally

From a Git checkout with both commits available:

```sh
ruby .github/scripts/review-packet.rb --base origin/master --head HEAD
ruby .github/scripts/review-packet.rb --base origin/master --head HEAD --format notion
```

Use the actual base branch for another repository. The GitHub packet includes the reviewed commit and a path count. The Notion prompt contains only the selected review topics and blank fields; the script does not export file names, diffs, commit IDs, or pull request comments or call any vendor. Use the latter prompt with approved notes in an authorized workspace. Review the resulting summary before using it for decisions.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:d10cc725ff73656bff7e0b54642ed58c6d6d6d291463ab8d149950ff66a24ca2 -->

## Turn on each provider

Awesome TensorFlowJS is a fork. Notion documents that its GitHub connector does not support forked repositories. Use the local prompt and approved notes for this repository.

<!-- /coderabbit-ai-generated:v1 -->

| Participant | Setup and role |
| --- | --- |
| CodeRabbit | Use the existing [review policy](review-policy.md) and organization settings if eligible. Its review and scanners add evidence; code owners retain approval. |
| GitHub Copilot | Use the [repository instructions](../copilot-instructions.md). With eligible licensing and settings, request a pilot review and then optionally enable **Automatically request Copilot code review** in a ruleset. Start with ready PRs and verify consumption before enabling reviews on every push. See [GitHub's configuration guide](https://docs.github.com/en/copilot/how-tos/copilot-on-github/set-up-copilot/configure-code-review). |
| Notion AI | Start with the local prompt and a small set of approved notes. If an owner authorizes direct access, use the [Notion GitHub connector](https://www.notion.com/help/notion-ai-connector-for-github) on explicitly selected repositories. Notion documents a Business or Enterprise workspace and owner setup, and individual authentication for private repository access. Check the workspace's sharing rules before enabling it. |
| Code owners and CI | Follow the [onboarding and continuity guide](review-continuity.md) in each repository. Test a pull request with only human review and independent CI before enabling optional reviewers. |

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:ef66205ebac8621fcdb44ca8b7947922928cc6cc8e9a3198a65527d13dd4e72b -->

If Copilot's Adaptive review effort is available, pilot it with the maximum set to Balanced and confirm spending with the organization owner. Keep **Allow Copilot to approve pull requests** and **Allow Copilot approvals to count toward merge requirements** off. Custom instructions guide reviewers; GitHub can read them from the pull request head, so they do not enforce policy.

For new repositories, copy the instructions, pull request template, packet generator, and CI step during onboarding.

<!-- /coderabbit-ai-generated:v1 -->

Adapt the repository-specific contribution rules, base branch, and verification commands. Enable each service separately after its scoped pilot; copying the files does not grant permissions or enable a paid feature.