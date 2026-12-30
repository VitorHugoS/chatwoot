# FNL-03: Complete the approved conversation workflow

Type: product and technical grooming
Status: open
Blocked by: none (current POC is the baseline)

## Objective

Extend the six-stage board into the complete approved lab workflow while keeping Chatwoot's conversation labels, status, team, and assignee as the source of truth and reconciling automatic and manual state changes safely.

## Current evidence

- The POC implements the six approved stage columns and manual native-state transitions only. See [the POC architecture](../../../lab-funnel-poc/architecture.md) and the POC commit recorded in the parent map.
- `09-chatwoot-manual-action-reconciliation.md` remains open: it asks how UI actions converge with stage, status, team, and assignee, including retries and human races.
- `11-manual-quote-recovery-timer.md` remains open: it asks what proves a complete manually sent quote and starts/restarts recovery without treating a note, partial response, or repeated event as a new cycle.
- `16-missing-stage-label-fail-safe.md` and `19-missing-label-alert.md` remain open: behavior and alerting when a required account label is missing are undecided.
- `20-open-without-agent.md` has a resolved CE v4.21.0 research answer: synchronous queue transitions must avoid redundant `toggle_status(open)`, disable inbox/team auto-assignment, and reread assignment/state. The fork POC currently fails closed if assignment settings permit auto-assignment, but its UI/runtime cannot yet prove the live configuration or every race.
- `22-account-labels.md` is resolved: reuse existing account labels and create only missing ones idempotently. The POC follows this for its six labels.
- Existing taxonomy and lifecycle decisions are recorded in source issues 02-07, 10, 12, 14, 17, and 18. They must be implemented rather than re-decided unless grooming exposes a concrete conflict.
- The source ticket 27 confirms the CE personal-filter limitation; it remains an explicit operational boundary for the native sidebar, even though the fork adds a shared board.

## Scope

- Reconcile manual assignment, unassignment, public human reply, resolution, reopening, quote completion, and stage labels with agreed pause/resume behavior.
- Add the accepted timer behavior and one private internal follow-up where specified; automated patient messages remain disallowed by the prior decision.
- Define missing-label failure, one-time internal alert, and safe recovery after an administrator fixes account configuration.
- Define legacy conversations with no stage label and ensure they are not guessed into a stage.
- Preserve the exact six-stage taxonomy. Keep an explicit distinction between account-level labels and per-user native saved filters.
- Validate all automatic behavior in synthetic CE v4.21.0/fork runtime before any live service change.

## Dependencies

- `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/09-chatwoot-manual-action-reconciliation.md`
- `.../issues/11-manual-quote-recovery-timer.md`
- `.../issues/16-missing-stage-label-fail-safe.md`
- `.../issues/19-missing-label-alert.md`
- `.../issues/20-open-without-agent.md` (resolved research prerequisite)
- `.../issues/22-account-labels.md` (resolved label provisioning prerequisite)
- `FNL-02` for message origin, delivery, and human takeover events; `FNL-01` for consistent agent/team setup.

## Open questions

1. What exact event is authoritative for a manually sent complete quote and for each timer start/restart, especially after retries or private notes?
2. If a required label is absent, should the bridge pause all automation for that conversation or only refuse the transition that needs that label? What event resumes it after repair?
3. Where and how should the team receive one deduplicated internal configuration alert without exposing any detail to the patient?
4. What should happen to existing conversations with no stage label: remain outside the board for manual classification, or receive a separately designed migration/onboarding flow?
5. Which manual state changes should be reconciled automatically, and which should be treated as an intentional operator override requiring no correction?

## Ready-to-groom exit criteria

- Questions 1-5 are answered with explicit behavior for repeated events, partial failures, and human assignment races.
- Each implemented transition uses a single active stage label, preserves unrelated labels, and rereads Chatwoot state after mutation.
- Automated patient output remains prohibited unless a future decision explicitly changes that rule.
- Migration, missing-label recovery, and no-agent queue behavior have synthetic acceptance scenarios and documented stop conditions.
