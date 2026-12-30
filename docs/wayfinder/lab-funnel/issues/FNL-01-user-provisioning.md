# FNL-01: Provision and standardize Chatwoot users

Type: product and technical grooming
Status: open
Blocked by: FNL-03 (shared onboarding and stage permissions)

## Objective

Define a repeatable, least-privilege lifecycle for creating and maintaining Chatwoot agents who work the lab funnel, including their account membership, Operações team membership, and WhatsApp inbox access. The fork's shared board and canonical account-level stage labels are identical for all agents.

## Current evidence

- Source tickets `15-provision-stage-labels-and-folders.md` and `27-first-login-folder-provisioning.md` found that CE v4.21.0 has no supported first-login extension or sidecar to create `custom_filters` as another agent. The saved-filter endpoints scope reads/writes to `Current.user`.
- Administrative API paths can invite an agent and provision account/team/inbox membership. Personal filters still require the agent's own UI session under the currently researched CE behavior.
- `22-account-labels.md` accepts idempotent account-level label provisioning. Those shared labels are different from per-user saved filters.
- The funnel stage taxonomy is a single account-level catalog. Per-user saved filters are optional views and cannot define, rename, or vary the categories seen in the shared board.
- The current funnel POC creates/reuses account labels on access. It does not create users, invite agents, assign teams/inboxes, or provision personal filters.

## Scope

- Determine the authoritative request and ownership for create, invite, role change, team/inbox membership, disablement, and removal.
- Define a standard Operações role and least-privilege account permissions for funnel agents and administrators.
- Restrict ordinary agents to changing stage, status, and assignment through the funnel transition path; account-level label and workflow configuration stays with an authorized administrator.
- Decide whether onboarding offers optional personal saved views in addition to the shared board; these views do not define the funnel categories.
- Keep Chatwoot native users and memberships as the only user record in this track. Any external identity sync requires a separate proposal.
- Carry the restriction on personal filters and tokens into operator documentation; do not store individual API tokens or browser-session cookies.

## Dependencies

- `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/15-provision-stage-labels-and-folders.md`
- `.../issues/21-saved-filter-payload.md`
- `.../issues/22-account-labels.md`
- `.../issues/27-first-login-folder-provisioning.md`
- `FNL-03` must settle which native team/inbox/permissions the workflow requires.

## Open questions

## Accepted decisions

- **Onboarding owner and source:** a Chatwoot administrator initiates user onboarding through an admin-only flow in the fork. V1 uses Chatwoot native users; external identity-provider synchronization is out of scope.
- **Standard funnel agent:** use the native Chatwoot Agent role with account membership, Operações team membership, and WhatsApp inbox access. Agents change conversation state only through the funnel; designated administrators manage users and account-level workflow configuration.

## Open questions

1. Are personal saved filters needed as optional shortcuts alongside the shared board, and if so, who verifies them? They must not be required to receive the same funnel categories.
2. What should happen when an agent changes team/inbox, is deactivated, or leaves while conversations remain assigned?

## Ready-to-groom exit criteria

- The user lifecycle owner, role mapping, and deactivation behavior are decided.
- Onboarding documents the shared canonical stage labels and, if personal filters remain useful, treats them as optional views; it makes clear that an admin token cannot provision another user's filters.
- Any fork-level authentication change is a separate scoped ticket with a security review; this ticket does not assume token collection or direct database writes.
