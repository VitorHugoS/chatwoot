# FNL-01: Provision and standardize Chatwoot users

Type: product and technical grooming
Status: open
Blocked by: FNL-03 (shared onboarding and stage permissions)

## Objective

Define a repeatable, least-privilege lifecycle for creating and maintaining Chatwoot agents who work the lab funnel, including their account membership, Operações team membership, WhatsApp inbox access, and personal saved filters.

## Current evidence

- Source tickets `15-provision-stage-labels-and-folders.md` and `27-first-login-folder-provisioning.md` found that CE v4.21.0 has no supported first-login extension or sidecar to create `custom_filters` as another agent. The saved-filter endpoints scope reads/writes to `Current.user`.
- Administrative API paths can invite an agent and provision account/team/inbox membership. Personal filters still require the agent's own UI session under the currently researched CE behavior.
- `22-account-labels.md` accepts idempotent account-level label provisioning. Those shared labels are different from per-user saved filters.
- The current funnel POC creates/reuses account labels on access. It does not create users, invite agents, assign teams/inboxes, or provision personal filters.

## Scope

- Determine the authoritative request and ownership for create, invite, role change, team/inbox membership, disablement, and removal.
- Define a standard Operações role and least-privilege account permissions for funnel agents and administrators.
- Decide the supported onboarding steps for six personal folders, including who verifies new agents completed them.
- Keep Chatwoot native users and memberships as the only user record in this track. Any external identity sync requires a separate proposal.
- Carry the restriction on personal filters and tokens into operator documentation; do not store individual API tokens or browser-session cookies.

## Dependencies

- `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/15-provision-stage-labels-and-folders.md`
- `.../issues/21-saved-filter-payload.md`
- `.../issues/22-account-labels.md`
- `.../issues/27-first-login-folder-provisioning.md`
- `FNL-03` must settle which native team/inbox/permissions the workflow requires.

## Open questions

1. What is the approved source and owner for agent lifecycle requests: an administrator using Chatwoot, an operational checklist, or a named external identity system?
2. Which role and permission set should a standard funnel agent receive, and which role may change workflow labels, assignments, and account configuration?
3. Given the CE limitation, should onboarding require each agent to create and verify their own six saved filters in the Chatwoot UI, or should a future fork-level authenticated feature be explored as a separate product decision?
4. What should happen when an agent changes team/inbox, is deactivated, or leaves while conversations remain assigned?

## Ready-to-groom exit criteria

- The user lifecycle owner, role mapping, and deactivation behavior are decided.
- Onboarding documents the exact supported personal-filter step and makes clear that an admin token cannot provision another user's folders.
- Any fork-level authentication change is a separate scoped ticket with a security review; this ticket does not assume token collection or direct database writes.
