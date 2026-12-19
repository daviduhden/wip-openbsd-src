# GitHub Security Configuration

This document records how `daviduhden/wip-openbsd-src` uses GitHub security
features and how the maintainer can verify or complete the settings that are
not stored in the repository. Repository configuration is versioned in Git;
settings below marked as administrative must be changed in GitHub by an
authorized maintainer.

## Code and dependency inventory

The repository contains C sources for `pax`, `fvwm`, `ext4fs`, the imported
OpenBSD `libc` subset, and `stdckdint`; shell and Perl tooling; BSD make build
files; and GitHub Actions workflows. There are no npm, Cargo, Go, pip,
Bundler, Composer, NuGet, Maven, Gradle, or container manifests or lock files.

Therefore:

- The only Dependabot ecosystem present is `github-actions`.
- The dependency graph and SBOM describe the repository's GitHub Actions
  dependency and repository root; there are no package-manager dependencies
  to submit through the Dependency Submission API.
- Vendored OpenBSD, FVWM, and libc sources are maintained in-tree, not as
  package dependencies. Do not add synthetic manifests to force dependency
  scanning.
- The project has one maintained branch (`main`), no tags or releases, and
  no release artifacts. SBOM publication, artifact attestations, build
  provenance, OIDC publishing, and artifact checksums are not applicable
  until a release process produces verifiable artifacts.

## Versioned security files

| Path | Purpose |
| --- | --- |
| `.github/SECURITY.md` | Security policy, scope, private reporting channel, and coordinated disclosure |
| `.github/ISSUE_TEMPLATE/config.yml` | Links security reports to GitHub Private Vulnerability Reporting and disables blank public issues |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | Structured non-security bug reports with a security warning |
| `.github/ISSUE_TEMPLATE/feature_request.yml` | Structured non-security feature requests with a security warning |
| `.github/dependabot.yml` | Weekly GitHub Actions version updates with minor/patch grouping and a limit of three open version-update pull requests |
| `.github/workflows/dependency-review.yml` | Reviews dependency changes on pull requests; fails on high or critical vulnerabilities and does not enforce an undefined license policy |
| `.github/workflows/shell-analysis.yml` | Runs ShellCheck on tracked shell scripts and uploads SARIF to code scanning under the `shellcheck` category |
| `.github/workflows/agent-knowledge-validation.yml` | Existing manual validation workflow, with an explicit timeout |
| `scripts/shellcheck-to-sarif.pl` | Converts ShellCheck JSON output to SARIF 2.1.0 |
| `docs/SECURITY-ADVISORIES.md` | Maintainer procedure for private advisories, fixes, CVE requests, and publication |

## Security features and current state

The following state was verified read-only through the GitHub API on
2026-12-19. Recheck with the commands in the next section; configuration in
this repository cannot enable or verify remote features by itself.

| Feature | State | Notes |
| --- | --- | --- |
| Security Policy | Pushed to `main`; pending UI confirmation | `.github/SECURITY.md` and issue template links are on `main`; confirm rendering in the GitHub Security tab |
| Private Vulnerability Reporting | Enabled and verified | `GET /repos/daviduhden/wip-openbsd-src/private-vulnerability-reporting` returned `{"enabled":true}` |
| Security Advisories | Available | Private reporting is enabled; no published advisories at audit time |
| Dependabot alerts | Enabled and verified | `GET .../vulnerability-alerts` returned `204`; zero alerts at audit time |
| Dependabot security updates | Enabled and verified | Repository `security_and_analysis.dependabot_security_updates` is `enabled` |
| Dependabot version updates | Enabled and verified | `.github/dependabot.yml` for `github-actions`; the Dependabot Updates run for `cf97126` succeeded |
| Dependency graph | Enabled and verified | Public repository graph is enabled; SBOM API lists `actions/checkout` and the repository |
| Dependency Review | Configured; pending pull request run | `.github/workflows/dependency-review.yml` is active; no pull request has triggered it yet |
| Code Scanning | Enabled and verified | 44 historical alerts, all dismissed; no open alerts at audit time |
| CodeQL | Enabled and verified | Default setup is `configured` for `actions` and `c-cpp`, default query suite, weekly schedule |
| SARIF integration | Enabled and verified | ShellCheck workflow run for `cf97126` succeeded and uploaded a `shellcheck` analysis with zero findings |
| Secret scanning | Enabled and verified | Repository `security_and_analysis.secret_scanning` is `enabled`; zero alerts at audit time |
| Push protection | Enabled and verified | Repository `security_and_analysis.secret_scanning_push_protection` is `enabled` |
| Non-provider secret patterns | Disabled | Requires maintainer decision and plan verification |
| Secret validity checks | Disabled | Repository setting is disabled; partner-pattern validity checks may require GitHub Secret Protection for organization-owned repositories |
| GitHub Actions hardening | Partially configured | Workflows use minimal permissions, SHA pins, comments, timeouts, concurrency, and no persisted credentials; repository-level SHA pinning enforcement is still disabled |
| Artifact attestations | Not applicable | No release artifacts or publishing workflow |
| SBOM | Not applicable for release artifacts | Dependency graph SBOM exists; no release SBOM is published |
| Repository rulesets | Not configured | No rulesets at audit time |
| Branch protection | Not configured | `main` is not protected by branch protection rules |

## Important compatibility notes

### CodeQL default setup

CodeQL default setup is already enabled remotely for `actions` and `c-cpp`.
Do not add an advanced CodeQL workflow or `.github/codeql/codeql-config.yml`:
that would conflict with default setup. Keep using default setup unless the
maintainer intentionally switches to advanced setup and updates this document.
GitHub-managed dynamic workflows shown by the Actions API (CodeQL, GitHub
Advanced Security, and GitHub Agentic Autofix) are remote configuration, not
files in this repository.

### Dependabot and SHA-pinned actions

Workflows pin actions to full commit SHAs. Dependabot version updates support
this format and preserve the trailing release comment, so version updates keep
the pins current. Dependabot alerts for GitHub Actions are generated only for
actions referenced by semantic version, not SHA, so an action vulnerability
may require reviewing Dependabot version-update pull requests or GitHub
advisories manually. Do not downgrade workflows to mutable tags to obtain
alerts.

### Dependency Review scope

Dependency Review reports dependency changes visible in the GitHub dependency
graph. Because the repository has no package manifests, its practical scope is
GitHub Actions and any future package ecosystem added to the repository. The
workflow uses `pull_request` rather than `pull_request_target`, requests only
`contents: read`, and disables license checks because the project has not
defined a license policy for dependencies.

### Shell and Perl analysis

CodeQL officially covers C/C++ and GitHub Actions here, not shell or Perl.
ShellCheck is maintained, available in Ubuntu repositories, and currently
passes on all tracked shell scripts. Its results are uploaded as a separate
SARIF category so they do not overlap CodeQL diagnostics. Perl scripts are
repository validation and FVWM utility scripts; Perl::Critic is not installed
in the standard runner and its general style policies are not a focused
security gate, so it remains an explicit manual check rather than a CI SARIF
integration. Makefile validation remains in `validate-make.sh`.

## Administrative steps

These commands are provided for the repository maintainer and were not run
during the audit. They require repository administration permissions.

### Require full-length SHA pins for actions

Every current workflow action is already pinned by SHA, and all are authored
by GitHub (`actions` or `github` organizations). Requiring SHA pinning
prevents future workflows from introducing mutable tags:

```sh
gh api --method PUT repos/daviduhden/wip-openbsd-src/actions/permissions \
  -F enabled=true -f allowed_actions=all -F sha_pinning_required=true
```

Optionally restrict actions to GitHub-owned actions instead of allowing all
Marketplace actions. The current workflows only use `actions/checkout`,
`actions/dependency-review-action`, and `github/codeql-action`:

```sh
gh api --method PUT repos/daviduhden/wip-openbsd-src/actions/permissions \
  -F enabled=true -f allowed_actions=selected -F sha_pinning_required=true
gh api --method PUT \
  repos/daviduhden/wip-openbsd-src/actions/permissions/selected-actions \
  --input - <<'EOF'
{
  "github_owned_allowed": true,
  "verified_allowed": false,
  "patterns_allowed": []
}
EOF
```

Verify with:

```sh
gh api repos/daviduhden/wip-openbsd-src/actions/permissions
gh api repos/daviduhden/wip-openbsd-src/actions/permissions/workflow
```

Default workflow permissions are already `read`, and workflows cannot approve
pull requests.

### Enable secret scanning non-provider patterns if available

Standard secret scanning and push protection are already enabled. Non-provider
patterns (private keys, connection strings, and similar generic patterns) are
disabled. Enable them only if the repository's plan allows the feature:

```sh
gh api --method PATCH repos/daviduhden/wip-openbsd-src --input - <<'EOF'
{
  "security_and_analysis": {
    "secret_scanning_non_provider_patterns": {
      "status": "enabled"
    }
  }
}
EOF
```

Validity checks are disabled in this repository. Partner-pattern validity
checks may require GitHub Secret Protection for organization-owned
repositories; verify availability for this personal public repository in
settings before enabling. Do not configure custom secret scanning patterns
unless a repository-specific token format actually exists.

### Protect the main branch without blocking a single maintainer

No branch protection rules or repository rulesets are configured. For a
single-maintainer repository, avoid required approving reviews, which can
block legitimate emergency fixes. A minimal ruleset can prevent deletion and
force pushes to `main`:

```sh
gh api --method POST repos/daviduhden/wip-openbsd-src/rulesets --input - <<'EOF'
{
  "name": "Protect main",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": ["refs/heads/main"],
      "exclude": []
    }
  },
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"}
  ]
}
EOF
```

After the security workflows have run successfully on `main`, the maintainer
can optionally require their checks in the ruleset or branch settings. The
repository owner remains able to edit the ruleset or disable a check if a
workflow is unavailable. If tags and releases are introduced later, add a tag
ruleset for `refs/tags/v*` that prevents tag deletion and updates, and
re-evaluate artifact attestations, SBOM publication, and checksums at that
time.

### Alert notifications

Dependabot, code scanning, and secret scanning alerts are delivered through
GitHub notifications. Ensure the repository owner has security alert
notifications enabled in GitHub notification settings; this is an account
setting, not a repository file.

## Verification commands

Read-only checks that do not modify repository settings:

```sh
gh api repos/daviduhden/wip-openbsd-src/private-vulnerability-reporting
gh api repos/daviduhden/wip-openbsd-src/vulnerability-alerts -i
gh api repos/daviduhden/wip-openbsd-src/dependabot/alerts
gh api repos/daviduhden/wip-openbsd-src/code-scanning/default-setup
gh api repos/daviduhden/wip-openbsd-src/code-scanning/alerts
gh api repos/daviduhden/wip-openbsd-src/secret-scanning/alerts
gh api repos/daviduhden/wip-openbsd-src/actions/permissions
gh api repos/daviduhden/wip-openbsd-src/actions/permissions/workflow
gh api repos/daviduhden/wip-openbsd-src/rulesets
gh api repos/daviduhden/wip-openbsd-src/branches/main/protection
```

Local validation:

```sh
actionlint .github/workflows/*.yml
yamllint .github/dependabot.yml .github/workflows/*.yml \
  .github/ISSUE_TEMPLATE/*.yml
perl -c scripts/shellcheck-to-sarif.pl
prove tests/agent_knowledge_validator/test_validator.pl
perl scripts/validate-agent-knowledge.pl --scope worktree
```

`yamllint` reads the repository's `.yamllint.yml`, which keeps the existing
single-space action comment style and YAML 1.2 `on` keys while still checking
the rest of the default rules.

Never treat local validation as proof that a remote workflow run, SARIF
upload, or administrative setting succeeded.
