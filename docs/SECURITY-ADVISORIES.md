# Security Advisory Procedure

This document describes how the repository maintainer handles private
vulnerability reports and GitHub Security Advisories. Reporters should follow
[.github/SECURITY.md](../.github/SECURITY.md).

## Private vulnerability reporting

GitHub Private Vulnerability Reporting is enabled for
`daviduhden/wip-openbsd-src`. Reports submitted through
<https://github.com/daviduhden/wip-openbsd-src/security/advisories/new> create
a private vulnerability report in `Triage` status with a discussion visible
to the reporter and repository maintainers. After triage, the maintainer can
accept the report and open it as a draft repository security advisory to
prepare and fix the issue privately.

Keep vulnerability details out of public issues, pull requests, commit
messages, build logs, CI artifacts, and public documentation. Do not include
real secrets in a report, a draft advisory, a failing test, or a CI log. If a
credential is exposed, record only its location and metadata, revoke it with
the issuing service, and replace it through the approved secret channel.

## Maintainer workflow

1. **Triage privately.** Review the private report in the repository's
   Security and quality view, confirm reproducibility and scope, and note the
   affected component, OpenBSD target, and commit or branch. Accept the report
   and open it as a draft repository advisory when confirmed. Keep discussion
   in the private report, draft advisory, or their private temporary fork.
2. **Prepare the fix privately.** Use a temporary private fork from the
   advisory to develop the patch. Add or update regression tests where
   feasible, and run the relevant host tests and static checks. For OpenBSD
   runtime or sandbox behavior, record what was actually verified on a
   disposable OpenBSD system rather than inferring it from static review.
3. **Identify affected and fixed revisions.** Record every affected component
   and revision range, and the first fixed commit or release tag. This
   repository does not currently publish tags or releases, so use commit SHAs
   and the `main` branch until a release process exists.
4. **Coordinate disclosure.** Agree with the reporter on disclosure timing.
   Do not publish before a fix or documented mitigation is available unless
   coordinated with the reporter. Do not include reporter identity or credit
   without consent.
5. **Request a CVE only when appropriate and authorized.** GitHub is a CVE
   Numbering Authority and can reserve a CVE through the advisory form. A CVE
   request is a maintainer decision made explicitly for the specific advisory;
   no workflow or automated process requests one. Do not request a CVE if
   another CNA covers the affected component or if a CVE is not warranted.
6. **Merge and publish the fix.** Merge the tested fix to `main`, then update
   relevant component documentation or any existing changelog files so they
   agree with the advisory. Avoid publishing exploit details or secrets in the
   public patch.
7. **Publish the advisory.** Publish the repository security advisory with:
   - affected versions or commit ranges;
   - fixed versions, tags, or commit SHAs;
   - severity, CWE, and CVSS details when justified;
   - impact, mitigation, and credit (with consent);
   - references to the fixing commit and any related documentation.

   Published advisories appear at
   <https://github.com/daviduhden/wip-openbsd-src/security/advisories>. GitHub
   may add reviewed advisories to the GitHub Advisory Database.
8. **Keep records consistent.** Ensure the advisory, fixed commit or tag, and
   any existing component changelog or release notes describe the same issue
   and versions. If a published advisory needs correction, edit the advisory
   and note the correction rather than opening a public issue with sensitive
   details.

## Sensitive data handling

- Do not paste secrets, tokens, private keys, or personal data into advisories,
  issues, pull requests, or logs. Redact values and report only locations.
- Do not attach crash dumps or CI logs that contain environment variables or
  credentials. Review artifacts before sharing them.
- Use GitHub Actions secrets for automation credentials; never commit them.
  Prefer short-lived, least-privilege credentials where supported.
- Do not rewrite Git history or dismiss existing alerts to hide a report.
  Revoke exposed credentials first, then replace them.

## Administrative prerequisites

The native GitHub features used by this procedure are:

- GitHub Private Vulnerability Reporting (enabled).
- Repository security advisories (available when private reporting is
  enabled).
- Secret scanning and push protection (enabled).

These settings are repository-level and are not changed by files in this
repository. See [GITHUB-SECURITY.md](GITHUB-SECURITY.md) for verification
commands and administrative instructions.
