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
- Use the shared board as the only funnel view in V1; personal saved filters are not part of onboarding or the funnel workflow.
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
- **Shared funnel view:** V1 has no personal saved filters. All agents use the same shared board and canonical categories; personal filters do not participate in onboarding or workflow state.
- **Agent departure or deactivation:** move active conversations assigned to the departing/deactivated agent to the Operações team in **Aguardando atendimento**, remove the individual assignment, and keep Hermes paused until a new agent assumes the conversation or Operations explicitly releases it through the funnel.
- **Loss of team or inbox access:** if an active agent loses Operações team membership or WhatsApp inbox access while conversations remain assigned, apply the same transfer to **Aguardando atendimento**, clear individual assignment, and keep Hermes paused until a new agent assumes or Operations releases the conversation.

## Implementation follow-up

- Product decisions for ownership, source of identity, standard role, shared view, departure, and access removal are recorded above. The admin-only onboarding flow and synthetic acceptance scenarios remain unimplemented; keep this ticket open until those are delivered and verified.

## Ready-to-groom exit criteria

- The user lifecycle owner, role mapping, and deactivation behavior are decided.
- Onboarding provisions the same shared board and canonical stage labels for every agent; personal filters are not required or provisioned.
- Any fork-level authentication change is a separate scoped ticket with a security review; this ticket does not assume token collection or direct database writes.
