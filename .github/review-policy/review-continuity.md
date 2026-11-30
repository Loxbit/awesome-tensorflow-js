<!-- coderabbit-ai-generated:v1 -->

# Loxbit review continuity after a CodeRabbit trial

Use GitHub code owner approval and independent CI as the permanent merge requirements. CodeRabbit can review while coverage is available. The approval rules remain in force when the trial ends. No automation needs to detect the billing change. See [CodeRabbit plans](https://docs.coderabbit.ai/management/plans) for Free and open source coverage.

## Scope and plan requirements

| Repository scope | GitHub Free for organizations | GitHub Team or Enterprise |
| --- | --- | --- |
| Existing public repositories | Configure a branch ruleset in each repository. | Use a shared organization branch ruleset. |
| Private repositories | The plan does not support enforced code owner review for private organization repositories. | Include them in the organization ruleset and install CODEOWNERS. |
| Future repositories | Use the repository template and require onboarding before accepting contributions. Public branch protection must still be configured per repository. | An organization ruleset targeting **All repositories** follows new repositories and their default branches. Use onboarding to seed CODEOWNERS before opening the repository to contributions. |

GitHub rulesets do not create CODEOWNERS files. Required code owner approval only applies to files with a designated owner. A repository with no CODEOWNERS can still meet a one-approval rule without a code owner's approval. See [GitHub's organization ruleset guide](https://docs.github.com/en/organizations/managing-organization-settings/creating-rulesets-for-repositories-in-your-organization) and [code owner documentation](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners).

## Baseline and onboarding

1. For each active repository, add or review CODEOWNERS on its default branch and other protected base branches. Keep existing path owners and place the catch-all before more specific rules. Use the [owner selector](code-owners.md) to propose active people who already have write access. Where GitHub confirms a visible team itself has explicit write access, use that team in CODEOWNERS so membership changes take effect without rewriting files. Keep at least two eligible human reviewers to handle absences and pull requests from an owner.
2. In each supported repository, require a pull request, at least one approval, and review from code owners in branch rulesets. Preserve independent CI, existing security controls, and any stricter repository rules. Keep automatic bot approval disabled where it could satisfy the independent reviewer requirement.
3. On a supported organization plan, use [owner-continuity-ruleset.json](owner-continuity-ruleset.json) as the organization baseline. It targets all repositories and their default branches. The payload starts disabled and defines no bypass actors or required statuses. An organization administrator can use the [ruleset API](https://docs.github.com/en/rest/orgs/rules#create-an-organization-repository-ruleset) to create it. Pilot with a public and a private repository before activating the organization-wide scope. Add protected release branches where they accept pull requests; the baseline targets default branches only.
4. Create new repositories from a Loxbit template with CODEOWNERS and independent CI. Verify that the owners can review in the new repository and that its rules are active; template contents do not copy repository settings or grant access. Use the same onboarding check for blank, imported, and transferred repositories. If complete onboarding is required, restrict who can create repositories and have the provisioning team handle creation and verification. See [repository creation permissions](https://docs.github.com/en/organizations/managing-organization-settings/restricting-repository-creation-in-your-organization).

## Trial expiry or loss of coverage

Before the trial ends, check every applicable branch rule for required CodeRabbit statuses. For any required CodeRabbit security check, first add and verify an equivalent independent security check. Then remove the CodeRabbit requirement from the rule that owns it. Preserve all other checks, review requirements, and bypass settings. Confirm on a pull request that a missing CodeRabbit result does not block merging, missing owner approval does, and independent CI still gates the merge. If CodeRabbit resumes, it can provide additional feedback while the human review gate stays active.

CODEOWNERS supplies accountable human review. It does not supply CodeRabbit's risk rating, automated scanning, or security findings. Require independent scanning where the repository's security policy calls for it, and provide maintainers with a review checklist for permissions, secrets, dependencies, and sensitive changes.

## Check readiness

Run the GitHub-only audit with repository and organization read access, from a private terminal. No CodeRabbit account or API key is required.

```sh
ruby .github/scripts/audit-owner-continuity.rb --repository awesome-tensorflow-js
ruby .github/scripts/audit-owner-continuity.rb
```

The audit checks visible active repositories' default branches for a readable CODEOWNERS with an owned catch-all, errors reported by GitHub, effective ruleset approval requirements, and required statuses named for CodeRabbit. It exits nonzero if the inventory is incomplete or any check fails. Check classic branch protection, bypass permissions, custom-named checks supplied by CodeRabbit, actual reviewer access, and non-default protected branches separately. An audit pass does not prove every changed path will request an appropriate reviewer.