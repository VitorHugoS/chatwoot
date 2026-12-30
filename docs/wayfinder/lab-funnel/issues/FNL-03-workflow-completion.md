# FNL-03: Complete the approved conversation workflow

Type: product and technical grooming
Status: open
Blocked by: none (current POC is the baseline)

## Objective

Extend the six-stage board into the complete approved lab workflow while keeping Chatwoot's conversation labels, status, team, and assignee as the source of truth and reconciling automatic and manual state changes safely.

## Current evidence

- The POC implements the six approved stage columns and manual native-state transitions only. See [the POC architecture](../../../lab-funnel-poc/architecture.md) and the POC commit recorded in the parent map.
- `09-chatwoot-manual-action-reconciliation.md` remains open: it asks how UI actions converge with stage, status, team, and assignee, including retries and human races.
- The source tracker ticket `11-manual-quote-recovery-timer.md` remains open, but this fork's grooming decision now defines explicit operator confirmation after a complete public quote as the event; implementing and validating that behavior remains open.
- Source tickets `16-missing-stage-label-fail-safe.md` and `19-missing-label-alert.md` do not create a routine patient-flow decision in the fork: the canonical catalog is account-wide and idempotently provisioned. A missing record is repaired on access; a database/provisioning failure follows standard application error handling.
- `20-open-without-agent.md` has a resolved CE v4.21.0 research answer: synchronous queue transitions must avoid redundant `toggle_status(open)`, disable inbox/team auto-assignment, and reread assignment/state. The fork POC currently fails closed if assignment settings permit auto-assignment, but its UI/runtime cannot yet prove the live configuration or every race.
- `22-account-labels.md` is resolved: reuse existing account labels and create only missing ones idempotently. The POC follows this for its six labels.
- Existing taxonomy and lifecycle decisions are recorded in source issues 02-07, 10, 12, 14, 17, and 18. They must be implemented rather than re-decided unless grooming exposes a concrete conflict.
- The source ticket 27 confirms the CE personal-filter limitation; it remains an explicit operational boundary for the native sidebar, even though the fork adds a shared board.

## Scope

- Reconcile manual assignment, unassignment, public human reply, resolution, reopening, quote completion, and stage labels with agreed pause/resume behavior.
- Add the accepted timer behavior and one private internal follow-up where specified; automated patient messages remain disallowed by the prior decision.
- Keep canonical label provisioning idempotent and fail a stage operation without partial conversation changes if the database cannot complete it.
- Keep one canonical six-stage account-level label catalog shared by every funnel agent; the fork creates or reuses the labels before reads and transitions.
- Define legacy conversations with no stage label and ensure they are not guessed into a stage.
- Preserve the exact six-stage taxonomy. Keep an explicit distinction between account-level labels and per-user native saved filters.
- Validate all automatic behavior in synthetic CE v4.21.0/fork runtime before any live service change.

## Accepted decisions

- **Shared category catalog:** the six funnel categories and their canonical labels are account-level and identical for every agent. They are not personal filters, and agents cannot create alternate spellings or per-user variants. The fork idempotently creates or reuses the canonical labels before reading or changing a stage. A provisioning failure must fail closed without applying a partial conversation transition.
- **Missing-label handling:** a missing canonical label is repaired by the idempotent account-level provisioning step on the next funnel read or stage transition. It is not a manual-review category and does not generate a per-conversation private alert. A database or persistent provisioning error fails the operation through standard application error handling, without a partial state change; add a dedicated Operations alert only if synthetic/runtime evidence shows standard monitoring is insufficient.
- **Initial conversation reset:** on the one-time cutover, reset active conversations to the standard **Autoatendimento** stage and clear individual agent assignments so the bot can resume. Preserve conversation IDs, contacts, and complete message history. Keep conversations already `resolved` resolved; do not reopen them during migration. This is a workflow-state migration only, not conversation deletion.
- **Single transition path:** for the lab workflow, agents change conversation stage, status, stage label, and assignment through the funnel transition path only. Hide or disable the independent inbox controls that mutate these fields. If the conversation view offers stage buttons or a menu, those actions call the same transition service and expose only permitted targets; they must not implement a second transition path. Implementation must also prevent ordinary agent API/UI actions from bypassing this rule.
- **Conversation transition control:** the conversation view uses one **Mover para…** menu, populated only with states permitted from the current stage. It calls the same transition service as the Kanban board.
- **Manual quote recovery timer:** after an attendant successfully sends a complete quote as a public message, an explicit operator confirmation that moves the conversation to **Orçamento enviado** is the authoritative event that starts or restarts the recovery timer. Private notes, partial replies, and delivery retries alone do not count. Reprocessing the same confirmation must be idempotent and must not restart the timer or duplicate the follow-up note. This follows the answer to the first grooming question on 2026-12-30.

## Dependencies

- `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/09-chatwoot-manual-action-reconciliation.md`
- `.../issues/11-manual-quote-recovery-timer.md`
- `.../issues/16-missing-stage-label-fail-safe.md`
- `.../issues/19-missing-label-alert.md`
- `.../issues/20-open-without-agent.md` (resolved research prerequisite)
- `.../issues/22-account-labels.md` (resolved label provisioning prerequisite)
- `FNL-02` for message origin, delivery, and human takeover events; `FNL-01` for consistent agent/team setup.

## Open questions


## Ready-to-groom exit criteria

- All remaining open questions are answered with explicit behavior for repeated events, partial failures, and human assignment races.
- Each implemented transition uses a single active stage label, preserves unrelated labels, and rereads Chatwoot state after mutation.
- Automated patient output remains prohibited unless a future decision explicitly changes that rule.
- Migration, missing-label recovery, and no-agent queue behavior have synthetic acceptance scenarios and documented stop conditions.
