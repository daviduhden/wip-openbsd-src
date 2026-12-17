# Contributing

All contributions are welcome, including those created or assisted by artificial intelligence (AI).

**The use of AI is explicitly permitted**, without any requirement to disclose its use.

All changes must be appropriately tested and verified before submission, regardless of whether they were produced manually or with AI assistance.

Contributors are responsible for ensuring that their changes work as intended and do not introduce regressions.

## Plan the change

Read [AGENTS.md](AGENTS.md), [SKILLS.md](SKILLS.md) and
[SECURITY.md](SECURITY.md). See the [architecture decisions](docs/consolidation.md)
for the boundaries between the controller, operator socket and public commands.
Describe the existing behavior, the intended result and any compatibility
or recovery implications. Keep unrelated changes separate.

For static-only work, report what you inspected and which checks remain
pending. Obtain explicit authorization before invoking GHC or Cabal, running
project or dependency code, starting services or changing the host. A
static review alone cannot qualify a build for deployment.

## Choose regression coverage

| Change | Review and verification |
|---|---|
| Configuration or credentials | Compare both TOML examples, CLI validation, daemon startup checks and the installed service profile. Include refused inputs and permission failures. |
| Socket or CLI | Check UTF-8 byte lengths, wrong versions, truncated requests, stale IDs, lost acknowledgements and text and JSON output. Update the manual. |
| Contact, group or public command | Exercise admission limits, delayed or invalidated messages, the selected chat, loss of role and an uncertain send after reservation. Review the integration fixture and read-only SQL against the prepared schemas. |
| Persistence | Check both stores together, registry and markers, interrupted operations and stopped-service restore. Document any migration, permission or backup change. |
| Transport or dependencies | Review both selected master commits, native gitlinks and patches. Test issuance and peer-selected relays independently. Recheck network behavior under proxy loss. |
| Packaging | Run the staged install test and review the service, AppArmor, nftables and OpenBSD paths on their targets. |

Use the [build instructions](INSTALL.md) and [manual validation matrix](docs/validation.md)
for authorized checks. Each preparation resolves both upstream branches
again. Retain the source record with the solver plan and identify which
inputs each result covers. The hosted workflows are manual only. A hosted
integration build still requires a separate private-relay run.

## Prepare review evidence

Update one maintenance guide with a concrete decision or review technique.
After authorization, use `python3 scripts/validate-agent-knowledge.py --scope worktree`
or the [range procedure](SKILLS.md#reviewing-knowledge-changes) for a series
of commits. Check the substance of the guidance in the actual diff.

Summarize affected components, risks, rollback limits, exact platforms,
checks performed and outstanding failures. Keep all test identities disposable
and all relays private. Public example URIs are invalid fixtures. Exclude
credentials, messages, live databases, invitation URIs and raw upstream
diagnostics from review material. Report suspected security problems
privately as described in [SECURITY.md](SECURITY.md).
