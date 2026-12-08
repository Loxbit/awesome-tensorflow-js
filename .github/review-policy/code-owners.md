<!-- coderabbit-ai-generated:v1 -->

# Loxbit code ownership

GitHub automatically requests reviews from the people listed in [CODEOWNERS](../CODEOWNERS) for matching changes in ready pull requests. The file applies after it is added to the pull request's base branch. The existing Loxbit `githubtest` team is the source of the selected owners for this repository. Each listed owner was an active organization member with repository write access when the file was generated. Ownership does not change a person's organization role or repository permissions.

## Select owners for a repository

An authorized operator can generate a proposed CODEOWNERS file for an active Loxbit repository. Authenticate `gh` with access to the repository, team membership, organization membership, and collaborator permissions. The selector uses the `githubtest` team by default; pass `--team TEAM-SLUG` to use another existing Loxbit team. It selects all active human team members with verified write, maintain, or admin access and sorts them by username. It fails without producing a file if access cannot be verified or no owner qualifies.

```sh
ruby .github/scripts/select-codeowners.rb --repository REPOSITORY-NAME > /tmp/loxbit-CODEOWNERS
cat /tmp/loxbit-CODEOWNERS
```

Review the output and current ownership rules before adding it to the target repository. If there is no existing CODEOWNERS file in `.github/`, the repository root, or `docs/`, add the proposal as `.github/CODEOWNERS` through the normal pull request process. If a file already exists, merge the proposed owners into its existing rules instead of replacing it: GitHub uses the last matching pattern, so a new catch-all can override more specific rules. Check the file on each protected base branch. Do not redirect the selector directly into an existing CODEOWNERS file; a failed command can truncate it.

This is a snapshot of membership and access, not a continuously synchronized list. Rerun the selector and review changes when team membership, repository access, or responsibilities change. GitHub does not automatically request an author to review their own pull request; maintainers should select another eligible reviewer when needed.

## Require owner approval

CODEOWNERS requests reviews; it does not itself block merging. An administrator can separately enable required code owner review in a protected branch rule or ruleset, after verifying the available owners and GitHub plan. Preserve existing CI, human approval, and bypass requirements. For full organization coverage, repeat the procedure for each accessible repository and its relevant base branches; a CODEOWNERS file in this repository does not govern other repositories. See GitHub's [code owner documentation](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners) for availability, review behavior, and syntax.