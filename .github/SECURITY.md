# Security Policy

## Supported versions

This repository is a development tree and does not publish tagged releases or
binary distributions. Security fixes are prepared on the current `main`
branch. The supported build targets are the OpenBSD 7.9 and 8.0 base systems
described in [README.md](../README.md); older revisions, branches, and forks
are not maintained unless a security advisory says otherwise. No backports to
older revisions are promised.

## Scope

Security reports are welcome for all code and tooling maintained in this
repository, including:

- `pax/` (pax, tar, and cpio), including archive parsing, extraction, path
  sanitization, metadata handling, and pledge/unveil policy.
- `fvwm/`, including the controller, modules, `fvwm_exec`, `xpmroot`, and
  configuration parsing.
- `ext4fs/`, including the kernel filesystem code, journal replay, metadata
  checksums, and `mount_ext4fs`.
- `libc/` and `stdckdint/`, including the contributed headers, wrappers, and
  regression tests.
- Build, synchronization, validation, and GitHub Actions tooling in the
  repository root, `scripts/`, and `.github/`.

Problems in an unmodified upstream OpenBSD component may also affect the
OpenBSD base system. Report them privately here first so the maintainer can
coordinate with upstream as needed.

The following are generally out of scope for this repository: vulnerabilities
in the OpenBSD base system or Xenocara that are unrelated to these
components, third-party services, or issues that require a compromised local
account or an already fully privileged attacker. If you are unsure, report
privately.

## Reporting a vulnerability

Use GitHub Private Vulnerability Reporting, which is enabled for this
repository:

1. Open <https://github.com/daviduhden/wip-openbsd-src/security/advisories/new>.
2. Submit a private vulnerability report with the details listed below.
3. The report is visible only to you and the repository maintainers. Use the
   private advisory discussion for follow-up and for sharing patches or proof
   of concept.

Do not report security vulnerabilities through public GitHub issues, pull
requests, discussions, commit messages, or CI logs. If the private reporting
page is unavailable, open a minimal public issue asking for a private channel
without including vulnerability details, reproduction steps, or secrets.

No project-maintained security email address or bug bounty program is
published in this repository. The maintainer handles reports on a best-effort
basis and does not guarantee a specific response time, fix deadline, or
reward.

## What to include

A useful private report should describe:

- The affected component, file path, and commit or branch you tested.
- The affected OpenBSD release and architecture, compiler version, and build
  configuration.
- A summary of the vulnerability and its security impact.
- Reproduction steps or a minimal proof of concept, and the observed result.
- The attacker model and prerequisites needed to trigger the issue.
- Any suggested fix or mitigation, if you have one.
- Whether you plan to publish a write-up, and any disclosure constraints.

Remove real credentials, tokens, private keys, and unrelated personal data
from reports and logs. If a credential was exposed in the repository, report
its location privately without reproducing the secret value, revoke it through
the service that issued it, and replace it through an appropriate secret
store.

## Coordinated disclosure

The maintainer will review the report privately, confirm or reject the
affected scope, and coordinate a fix and disclosure with the reporter through
the private GitHub security advisory. Please keep the details private until a
fix or mitigation is available and the advisory is published, or until the
maintainer and reporter agree on another coordinated disclosure date. Do not
open a public issue or publish details while a fix is being prepared.

## Evaluation and resolution

1. The maintainer triages the private report and confirms whether the issue
   is reproducible and in scope.
2. If confirmed, the maintainer creates or updates a repository security
   advisory, prepares and tests a fix in a temporary private fork, and
   identifies affected and fixed revisions.
3. The maintainer merges and publishes the fix, updates relevant component
   documentation or changelogs, and publishes the security advisory with
   affected and fixed versions or commits when appropriate.
4. The maintainer may request a CVE identifier through GitHub Security
   Advisories when appropriate and authorized. CVE requests are not made
   automatically.
5. Credit is included in the published advisory only with the reporter's
   consent.

The maintainer follows the procedure in
[docs/SECURITY-ADVISORIES.md](../docs/SECURITY-ADVISORIES.md).

## Published advisories

Published repository security advisories are listed at
<https://github.com/daviduhden/wip-openbsd-src/security/advisories>. Reviewed
advisories may also appear in the GitHub Advisory Database at
<https://github.com/advisories>.

## External dependencies

This repository has no package-manager runtime dependencies. It builds
against the OpenBSD base system, the compiler toolchain, and, for FVWM, the
Xenocara/X11 development files. Imported OpenBSD and FVWM sources are
maintained in-tree and are not fetched as package dependencies. GitHub Actions
used by repository workflows are pinned to full commit SHAs and kept current
through GitHub Dependabot. For vulnerabilities in external toolchains or
upstream projects, also contact the relevant upstream maintainer; report
issues in this repository's integration privately first.

See [docs/GITHUB-SECURITY.md](../docs/GITHUB-SECURITY.md) for the repository's
GitHub security configuration and maintainer procedures.
