---
name: openbsd-source-security
description: Audit OpenBSD code for memory-safety, parsing, path-traversal, privilege, and sandbox defects. Use when reviewing pax archive handling, FVWM X11 property parsing, pledge/unveil staging, setuid/permission restoration, integer overflow, TOCTOU, or attacker-controlled on-disk and X11 input.
---

# OpenBSD source security

## When to use

Use for security review of archive extraction, parsers, filesystem code, X11
property handling, privileged operations, and pledge/unveil policy.

Do not use to claim that a process is fully isolated, or to add a sandbox
policy without understanding the program's full lifecycle.

## Objective

Find and fix reachable defects while preserving legitimate functionality, and
state precisely what was verified statically versus at runtime on OpenBSD.

## Threat model checklist

- **Inputs:** archive members, extended headers, cpio headers, file lists,
  command-line options, config files, X11 properties, on-disk filesystem
  metadata, environment variables (`TMPDIR`, `HOME`, `DISPLAY`).
- **Trust boundary:** unprivileged user vs. root; same-UID module vs.
  controller; X client vs. window manager; untrusted archive vs. extracting
  user.
- **Assets:** files outside the extraction directory, setuid/setgid bits,
  owned files, the X11 connection, the execution helper, kernel memory.

## Procedure

1. **Map the lifecycle.** For each process: who starts it, what it opens before
   the sandbox, what it needs later, and whether it forks/execs.
2. **Trace untrusted data.** Follow the buffer from read to use. Check length,
   type, format, and termination before indexing or casting.
3. **Check arithmetic.** Every size computation, offset, and multiplication.
   Prefer `<stdckdint.h>` where the file uses it; otherwise explicit range
   checks. Watch signed/unsigned conversions and `off_t`/`size_t` truncation.
4. **Check memory and descriptors.** Use-after-free, double-close, leaks on
   error paths, `O_CLOEXEC`, `closefrom(3)`, partial allocation cleanup.
5. **Check filesystem operations.** Absolute paths, `..`, symlinks, hardlinks,
   device nodes, `AT_SYMLINK_NOFOLLOW`, `O_EXCL`, `O_NOFOLLOW`, directory
   identity checks, `umask`, setuid/setgid clearing.
6. **Check race windows.** `lstat` then `open`, `access` then `open`, temp-file
   name reuse, and directory replacement. Use `openat(2)`/`fstatat(2)` where
   the component does.
7. **Check `pledge`/`unveil` staging.**
   - Build the minimum promise set for each mode and stage.
   - Call `pledge` only after all lazy library loads and file opens that need
     broader access.
   - Lock `unveil` with `unveil(NULL, NULL)` only after every path is known.
   - Remember that `execve(2)` clears the unveil view regardless of
     execpromises.
   - Do not add `proc exec` to a launcher that deliberately leaves the child
     unsandboxed.
8. **Check privilege separation claims.** A same-UID helper with no sandbox is
   not a privilege boundary. A controller that can ask it to execute arbitrary
   commands is still fully exposed.
9. **Write a regression test** or a precise manual procedure. Do not claim
   runtime enforcement without OpenBSD.

## Repository-specific facts

### pax

- Default `rmleadslash = 1`: leading `/` and leading `..` components are
  removed. `-P` disables this for pax; `tar -P` has different semantics.
- For filename-based removals after `lstat(2)`/`stat(2)` identity checks,
  use `unlinkat(AT_FDCWD, ...)` with `AT_REMOVEDIR` for directories and
  preserve the checked device/inode before replacement of placeholder nodes.
- Symlinks with absolute or `..` targets are deferred as `O_EXCL` placeholders
  and replaced after extraction with dev/ino verification.
- `pmode` restoration must not restore setuid/setgid unless the chown succeeded
  and `-p` requested it.
- The `unveil(".", "rwc")` view is the backstop for extraction. Do not remove it
  without replacing the path checks.
- Compressed modes are deliberately unpledged because a later volume may need
  another compressor. Do not describe pax as unconditionally sandboxed.
- `APPND` needs `cpath` when `-u` uses a scratch file.

### fvwm

- The controller is unpledged and holds the X11 connection.
- `fvwm_exec` is unpledged, unveiled, and runs as the same user; it is not a
  privilege boundary.
- Modules are pledged after `XOpenDisplay`; a lazy Xlib load after `pledge` can
  abort the process (the `c0b4b4e` bug class).
- X11 properties are untrusted even from the same session. Check
  `actual_format`, `actual_type`, and `nitems` before casting.
- `FvwmM4` interpolates `TMPDIR`/`-outfile` into a shell command; reject unsafe
  characters or quote correctly.  Also reject unsafe shell characters in
  `-m4-program` and `-m4-options` before constructing `popen(3)` commands.

### ext4fs

- All on-disk counts (`eh_entries`, `eh_max`, `reclen`, `namlen`, inode size)
  must be validated against block/inode capacity before indexing.
- Journal replay must validate descriptor tags before use.
- Journal scan, journal-data reads, target-block reads, and target writes must
  fail the replay on I/O errors. Treating an I/O failure as end-of-log or
  skipping the block can cause the caller to clear `RECOVER` and discard an
  incomplete committed transaction.
- Before indexing a group descriptor for the resize inode, validate that the
  filesystem geometry contains that inode group. Failure to read the resize
  inode metadata or its indirect block must not permit reconstruction of a
  `BLOCK_UNINIT` bitmap that omits reserved blocks.
- Derive block-group counts in a wide type and reject values that cannot fit
  the in-memory count and allocation size before narrowing or allocating.
- Count descriptor data blocks against a single traversal of the ring in
  each recovery pass. Move to the next sequence only at a commit, and
  compare revoke sequences by their unsigned distance from the first
  sequence. Keep coverage for transactions spanning descriptors and
  crossing the sequence and physical ring boundaries.
- In checksum modes v2/v3, verify commit and journal superblock CRC32C and
  update the latter when clearing the journal. In checksum v1 mode,
  accumulate CRC32 over descriptors and data until the commit. If the
  journal is already clean, complete the pending filesystem superblock
  update while preserving
  metadata written by replay.
- Widen shifts through `u_int64_t` where the on-disk field is unsigned.

### GitHub security and Actions supply chain

Repository workflows:

- `.github/workflows/agent-knowledge-validation.yml`: manual validation only
  (`workflow_dispatch`), `contents: read`, and a job timeout.
- `.github/workflows/dependency-review.yml`: runs on `pull_request` targeting
  `main` because Dependency Review requires that event; `contents: read` only.
- `.github/workflows/shell-analysis.yml`: runs ShellCheck on tracked shell
  scripts and uploads SARIF for `pull_request`, `push` to `main`, and manual
  dispatch. The job grants `security-events: write` only where uploading SARIF
  requires it. Do not switch it to `pull_request_target`.

Keep validation workflows manual-only. Security workflows may use only the
event triggers their feature requires, and must not add `pull_request_target`
or expose repository secrets to fork code.

All external actions are pinned by full commit SHA with the reviewed release
in a trailing comment. Current verified pins (2026-12-19):

| Action | Release | Commit SHA |
| --- | --- | --- |
| `actions/checkout` | `v7.0.1` | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| `actions/dependency-review-action` | `v5.0.1` | `bbc44d14a204704ccc493733616cd1e93a0321ec` |
| `github/codeql-action/upload-sarif` | `v4.39.7` | `536ab0cf61cdc964bbc218ac93b5274e7c297b2c` |

Review a pin update as a supply-chain change: confirm the stable release and
its immutable commit, replace the SHA and version comment together, and do
not alter unrelated triggers, permissions, job names, concurrency, or step
behavior. `.github/dependabot.yml` updates the `github-actions` ecosystem
weekly; minor and patch version updates are grouped, major updates remain
separate, and the open version-update limit is three. Dependabot updates the
SHA and adjacent version comment together. Dependabot alerts do not cover
SHA-pinned actions, so review version-update pull requests and published
action advisories explicitly. Never unpin an action to obtain alerts.

CodeQL default setup is enabled remotely for `actions` and `c-cpp`; do not add
an advanced CodeQL workflow or `.github/codeql/codeql-config.yml` at the same
time. ShellCheck results are converted by `scripts/shellcheck-to-sarif.pl`
and uploaded under the `shellcheck` category. Keep `license-check: false` in
Dependency Review unless the project adopts an explicit dependency license
policy; no package manifests exist here.

Security reporting uses GitHub Private Vulnerability Reporting, enabled
remotely. `.github/SECURITY.md`, `.github/ISSUE_TEMPLATE/`, and
`docs/SECURITY-ADVISORIES.md` must keep public issue warnings, private report
link, and advisory procedure aligned. Secret scanning and push protection are
enabled remotely; never commit credentials, use Actions secrets, and do not
rewrite history or dismiss alerts to hide a leak. `.gitignore` excludes local
environment and key files. Non-provider secret patterns and validity checks
are administrative settings documented in `docs/GITHUB-SECURITY.md`;
partner-pattern validity checks may require an organization-owned repository
with GitHub Secret Protection, so verify plan availability before enabling
them.

Validate statically with `actionlint .github/workflows/*.yml`, `yamllint` on
tracked YAML configurations (using the repository `.yamllint.yml`),
`perl -c scripts/shellcheck-to-sarif.pl`, and `git diff`; never treat a static
pass as a workflow run, remote SARIF upload, or runtime proof of the action's
behavior. Read-only remote verification commands and pending administrative
steps are in `docs/GITHUB-SECURITY.md`.

## Verification on OpenBSD

```sh
# Syscall and path audit
ktrace -di ./pax -xf archive.tar
kdump -d ktrace.out

# Sandbox violations
lastcomm | grep -E ' p | U '

# W^X and mapping failures
ktrace -di ./fvwm
```

Static review cannot prove that a promise set is sufficient. Record the
limitation explicitly.

## Validation and acceptance

- The defect is reachable from a named input or state.
- The fix does not remove a documented feature.
- Error paths preserve `errno` and free/close correctly.
- A regression test or a precise manual reproduction exists.
- Sandbox claims are labeled "static" or "runtime-verified on OpenBSD".
- No partial restriction is presented as complete isolation.

## Common problems and diagnosis

| Symptom | Likely cause |
|---|---|
| SIGABRT after pledge | Missing promise, or lazy `dlopen`/`mmap(PROT_EXEC)` after pledge |
| `ENOENT` after unveil | Path opened after the lock but never unveiled |
| Setuid bit restored unexpectedly | `pmode` path did not verify chown success |
| Extraction escapes the tree | `-P`, hardlink target, or pre-existing symlink |
| Heap over-read on X property | Missing `format`/`nitems` check |
| Truncated archive accepted | Record length checked after use |

## References

- `pledge(2)`: <https://man.openbsd.org/pledge.2>
- `unveil(2)`: <https://man.openbsd.org/unveil.2>
- `style(9)`: <https://man.openbsd.org/style.9>
- OpenBSD security: <https://www.openbsd.org/security.html>
- `ktrace(1)`, `kdump(1)`, `lastcomm(1)`
- `.github/SECURITY.md`, `docs/SECURITY-ADVISORIES.md`,
  `docs/GITHUB-SECURITY.md`
- GitHub secure use reference: <https://docs.github.com/en/actions/reference/security/secure-use>

## Maintenance & Continuous Learning

Whenever this skill is used to change the repository, review this skill after
the implementation. Correct procedures that proved wrong, update commands,
paths, configuration and examples, incorporate reusable findings, and remove
outdated assumptions. Review the applicable root and nested `AGENTS.md` files,
specialized agents and related skills; update only the knowledge affected by
the work. Validate local references and run
`perl scripts/validate-agent-knowledge.pl --scope worktree` plus the
applicable project checks. For committed comparisons, use the documented
`--scope range --base BASE_REF --head HEAD_REF` command. The canonical validator
is read-only and is required even when a task restricts execution of project
scripts; this does not authorize running installers or changing the host.
Report checks actually performed. A structural pass does not prove semantic
relevance, and a task is incomplete until synchronization is validated.
