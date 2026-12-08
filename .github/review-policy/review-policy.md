<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:a46e6f8c2aa303d44dc536ce4c32c75918996a6acf8de56c69b629ede25fda64 -->

# Loxbit automated review policy

Use the [coordinated review guide](review-collaboration.md) to work with CodeRabbit, Copilot, Notion AI, and code owners.

<!-- /coderabbit-ai-generated:v1 -->

Loxbit uses CodeRabbit to review ready pull requests on every target branch and after each push. Review findings must state the evidence, impact, and recommended remediation. The security review covers applicable source code, infrastructure, dependencies, secrets, and CI permissions. Credible security findings are reported at every severity. The README badges identify this policy; they do not report a scan result or certify a repository.

## Risk and approval

| Pull request assessment | Policy |
| --- | --- |
| Merge risk and security architecture risk are both **Minimal** on the latest commit | The pull request is reviewed. It is eligible for bot approval only in an opted-in repository and after CodeRabbit approval requirements are met. |
| Either assessment is **Low**, **Moderate**, **High**, or **Critical** | The pull request is reviewed. Resolve the findings or route the change to a human maintainer; CodeRabbit cannot approve it under this policy. |
| Either assessment is missing or stale, or the review is skipped | No bot approval. Route the change to a human maintainer. |

The security architecture assessment requires eligible CodeRabbit Security coverage and only runs on qualifying pull requests. Most routine changes may have no security architecture rating and therefore remain ineligible for bot approval. **Awesome TensorFlowJS keeps bot approvals disabled at every risk level**. Existing CI and maintainer approval requirements still apply. A withheld bot approval does not itself prevent a GitHub merge; configure the required reviews, checks, and bypass permissions in GitHub rulesets.

## Organization rollout

1. A Loxbit administrator should configure the [CodeRabbit GitHub App](https://docs.coderabbit.ai/platforms/github-com#choose-repository-access) for **All repositories**. This covers existing and future public and private repositories owned by Loxbit. Confirm that private repositories and their contributors have the necessary review access under the organization's plan.
2. In CodeRabbit, go to **Review > Review settings > Organization defaults > Global overrides**. Merge the keys in [global-overrides.yaml](global-overrides.yaml) into the existing overrides and save. If the organization uses workspace settings, apply the policy in the corresponding [workspace override editor](https://docs.coderabbit.ai/configuration/global-overrides) with workspace administrator approval. Review the resulting scope before saving. The CodeRabbit API can read Global overrides but cannot write them.
3. Compare effective settings in one public and one private repository, including a repository with an existing configuration, using the audit below and the [effective configuration guide](https://docs.coderabbit.ai/configuration/guides/check-effective-configuration). Remove conflicting PR title, author, label, or file exclusions where full review coverage is required. Global overrides merge arrays and cannot erase repository exclusions. Where available, pin configuration to the protected default branch and disallow configuration changes from trusted PRs.
4. For repositories that explicitly opt in to bot approval, merge [minimal-approval-opt-in.yaml](minimal-approval-opt-in.yaml) into their review settings. Check for the deprecated `request_changes_workflow` key and remove it if present. Keep bot approvals off in Awesome TensorFlowJS. Test the policy on a ready pull request and verify that a non-Minimal or unassessed change receives no bot approval. For already open pull requests, an authorized reviewer can request `@coderabbitai full review` as needed.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:20916bc48fbddb557fa72443f2d9daf3e2e7056c6e5afd458be1135473cae515 -->

## Review continuity

Follow the [trial expiry and repository onboarding guide](review-continuity.md) to keep human approval and independent CI in place when CodeRabbit coverage changes.

## Security review

<!-- /coderabbit-ai-generated:v1 -->

The policy enables applicable secret, source, infrastructure, and GitHub Actions scanners for PR reviews. For a dedicated merge gate on licensed repositories, enable **Publish CodeRabbit Security check** under **Security > Repositories > Settings**. Select **Trivial and above** so only **Info**, the lowest Security finding severity, is advisory. This finding severity is separate from the Minimal approval risk rating. Confirm the check appears on a pilot pull request before requiring **CodeRabbit Security** from the CodeRabbit App in a GitHub ruleset. Keep existing CI and human review requirements. Follow the [CodeRabbit Security check guide](https://docs.coderabbit.ai/security/pull-request-check) for merge queue limitations.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:59c134880587f58750804264277e9d2f12743e1c1807afbc12bf77399f5fc5b7 -->

## Code ownership

See the [code ownership guide](code-owners.md) for selecting existing team members and enabling GitHub review requests.

## Verification scripts

<!-- /coderabbit-ai-generated:v1 -->

```sh
ruby .github/scripts/validate-review-policy.rb
ruby .github/scripts/audit-review-policy.rb
```

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:dd9e37534d35be75feb36ac314f870456b03b2b6ac72e82ce28c00a2bcc50cbf -->

The validator also runs in repository CI. The audit is read only. Run it with `gh` authenticated to an account that can list all Loxbit repositories and organization counts, and provide a [CodeRabbit API key](https://docs.coderabbit.ai/api/authentication) with configuration read access through the `CODERABBIT_API_KEY` environment variable. Use `--eu` for the EU API region and `--workspace-key` for a workspace API token. The audit checks active repositories of both visibilities and exits nonzero for missing access, incomplete inventory, or policy drift. The audit compares effective settings with the global overrides and separately requires `reviews.auto_approvals.enabled` to be false for Awesome TensorFlowJS. Matching the global overrides alone does not verify that repository setting. Confirm the override source, rulesets, and actual check publication separately. Run it from a private terminal because it lists accessible repository names. Re-run after changing the policy or onboarding repositories.

<!-- /coderabbit-ai-generated:v1 -->