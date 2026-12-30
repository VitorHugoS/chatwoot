# Wayfinder: Lab conversation funnel

## Goal

Prepare incremental grooming for the next fork work in three tracks: Chatwoot user provisioning, message consistency across Chatwoot/Hermes/WhatsApp, and the workflow gaps left after the six-stage Kanban POC. The current POC is a UI and synchronous native-state transition slice; it is not the complete workflow.

## Current baseline

- Fork base: Chatwoot CE v4.21.0; POC commit `1dcfd20ee4ec8f501ba80c121d47d46c60482e96` on `poc/lab-funnel-v1`.
- The six-stage board is part of the Chatwoot dashboard. Conversation labels, status, team, and assignee remain the source of truth.
- The current slice implements listing and explicit drag/drop transitions. It does not implement message mirroring/relay, timer jobs, response-driven classification, assignment reconciliation, or onboarding.
- The inbound SQLite queue contract and current local Hermes bridge implementation boundary are documented in [FNL-02](issues/FNL-02-message-consistency.md); that implementation remains in the separate lab checkout, not this fork.
- The synthetic runtime check reached Rails inside the container, but host/browser port forwarding was unavailable. See [the POC architecture](../../lab-funnel-poc/architecture.md).
- ClickAgent/ChatKanban was rejected for this POC. Do not reopen it as the default architecture; any later proposal would need a new explicit product decision and security/licensing evidence.

## Tracks

| ID | Track | Status | Depends on |
| --- | --- | --- | --- |
| FNL-01 | Provision and standardize Chatwoot users | open | FNL-03, source issues 15 and 27 |
| FNL-02 | Keep messages consistent across the bridge | open | FNL-03, source issues 08, 09, 17, 23-26 |
| FNL-03 | Complete the approved conversation workflow | open | Current POC; source issues 09, 11, 16, 19, 20, 22 |

## Decision and evidence rules

- Each ticket keeps product choices as explicit questions; implementation should wait until its decisions and dependencies are resolved.
- Keep Chatwoot conversation state authoritative. Do not add a parallel stage/message database without a separately reviewed decision.
- Keep one canonical account-level catalog of six funnel labels, shared identically by all agents. The fork provisions or reuses these labels idempotently; personal saved filters are optional views and never define category names or visibility in the shared board.
- The saved-filter API runs as `Current.user`. A central administrator token cannot create personal filters for other users. Do not collect or persist personal access tokens as a provisioning shortcut. CE v4.21.0 research found no supported first-login hook or sidecar for personal filter creation; the supported V1 path in the existing research is agent self-service in the Chatwoot UI.
- Use isolated synthetic data for validation. Do not use live patient or conversation content as fixtures.

## Accepted decisions

- User onboarding is initiated by an administrator in an admin-only fork flow, backed by native Chatwoot users. External identity-provider synchronization is out of scope for V1. See [FNL-01](issues/FNL-01-user-provisioning.md).
- Standard funnel agents use the native Chatwoot Agent role with account, Operações team, and WhatsApp inbox access. Administrators manage users and workflow configuration; agents change conversation state through the funnel only. See [FNL-01](issues/FNL-01-user-provisioning.md).
- V1 has no personal saved filters; all agents use the shared funnel board and canonical categories. See [FNL-01](issues/FNL-01-user-provisioning.md).
- When an agent leaves or is deactivated, their active conversations move to Operações in Aguardando atendimento, lose individual assignment, and keep Hermes paused until a new agent assumes or Operations releases them through the funnel. See [FNL-01](issues/FNL-01-user-provisioning.md).
- The same transfer applies when an active agent loses Operações membership or WhatsApp inbox access while conversations remain assigned. See [FNL-01](issues/FNL-01-user-provisioning.md).
- The six stage categories and labels are account-level and identical for all funnel agents. The fork creates or reuses the canonical labels before stage reads and transitions, and fails a transition without partial updates if label provisioning fails. See [FNL-03](issues/FNL-03-workflow-completion.md).
- A missing canonical label is repaired automatically on funnel access. It does not create a new patient category or a manual-review case; persistent database/provisioning errors use standard application error handling. See [FNL-03](issues/FNL-03-workflow-completion.md).
- The one-time cutover resets active conversations to Autoatendimento and clears individual agent assignments so the bot can resume, while preserving IDs, contacts, and message history. Conversations already `resolved` stay closed and are not reopened by the migration. See [FNL-03](issues/FNL-03-workflow-completion.md).
- Agents change stage, status, labels, and assignment only through the shared funnel transition path. Independent inbox controls are disabled; any conversation-view action calls the same service and exposes only permitted states. Server-side enforcement must prevent bypass through ordinary agent actions. See [FNL-03](issues/FNL-03-workflow-completion.md).
- Conversation view offers one **Mover para…** menu with only permitted target states for the current stage; it calls the same transition service as the board. See [FNL-03](issues/FNL-03-workflow-completion.md).
- An ambiguous WhatsApp send timeout is not retried automatically. The conversation moves to Aguardando atendimento, receives one private uncertainty note, and Hermes pauses for human review. See [FNL-02](issues/FNL-02-message-consistency.md).
- A public human reply cancels any Hermes reply that has not started sending. If a send is already in flight with uncertain delivery, use the no-retry manual-review path; never queue that bot reply after the human message. See [FNL-02](issues/FNL-02-message-consistency.md).
- The message ledger stores only IDs, origin, timestamps, state, and sanitized error classes; it stores no message body, phone number, credentials, or raw provider payload. Resolved records expire after 30 days; unresolved failures expire 30 days after manual resolution. See [FNL-02](issues/FNL-02-message-consistency.md).
- A new exact WhatsApp route automatically provisions/reuses its contact and Chatwoot conversation and stores the route link; only technical creation/link failures enter error handling. A new number is never a manual-review case by itself. See [FNL-02](issues/FNL-02-message-consistency.md).
- Transient provisioning/link failures get up to three retries after the initial attempt, waiting 1/5/15 seconds; authentication/configuration errors fail fast. Exhaustion on an existing conversation routes to Aguardando atendimento with a private note. For first-conversation failure, keep the original event in the SQLite pending queue and create the card in Aguardando atendimento with an internal note once Chatwoot accepts. See [FNL-02](issues/FNL-02-message-consistency.md).
- Use the existing Hermes bridge SQLite state file as a separate pending-inbound queue; retain event payload only while pending, delete it after Chatwoot confirms the write, and keep retry exhaustion from dropping it. Keep the 30-day metadata ledger separate. See [FNL-02](issues/FNL-02-message-consistency.md).
- After an attendant sends a complete public quote, an explicit operator confirmation moving the conversation to **Orçamento enviado** starts or restarts recovery. Private notes, partial messages, and delivery retries alone do not. Replaying the same confirmation is idempotent. See [FNL-03](issues/FNL-03-workflow-completion.md).

## Source evidence

The following issue names refer to the read-only tracker at `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/`:

- User and personal-filter lifecycle: `15-provision-stage-labels-and-folders.md`, `21-saved-filter-payload.md`, `22-account-labels.md`, `27-first-login-folder-provisioning.md`.
- Message/handoff behavior: `08-human-entry-and-paused-bot.md`, `09-chatwoot-manual-action-reconciliation.md`, `10-snoozed-replies-and-folder-visibility.md`, `11-manual-quote-recovery-timer.md`, `17-paused-bot-response.md`, `18-nonquote-return.md`, `23-unassigned-human-reply.md`, `24-hermes-media-tool-boundary.md`, `25-enforce-text-only-ingress.md`, `26-text-with-attachment-policy.md`.
- Stage and failure safety: `02-stage-taxonomy.md`, `07-resolved-and-reopen.md`, `14-resolved-cleanup-and-nonquote-return.md`, `16-missing-stage-label-fail-safe.md`, `19-missing-label-alert.md`, `20-open-without-agent.md`, `22-account-labels.md`.
- ClickAgent rejection evidence: `28-clickagent-shared-funnel-test-plan.md`, `29-run-clickagent-synthetic-test.md`, `30-independent-clickagent-hypothesis-test.md`.

## Out of scope for this grooming set

- Expanding the current UI into a general-purpose workflow builder.
- Any deployment or change to the live lab stack.
- Choosing a separate inbox product or service as a second source of truth.
