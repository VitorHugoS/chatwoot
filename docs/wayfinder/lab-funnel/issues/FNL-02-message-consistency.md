# FNL-02: Keep messages consistent across the bridge

Type: technical and product grooming
Status: open
Blocked by: FNL-03 (handoff and workflow state semantics)

## Objective

Specify and implement the message lifecycle that keeps patient WhatsApp messages, Hermes turns, Hermes replies, and human Chatwoot replies visible in one Chatwoot conversation while preventing loops, duplicate delivery, and bot/human misclassification.

## Current evidence

- The current fork POC has no Hermes bridge or message mirroring/relay path. The local lab bridge work is separate and is not included in this fork commit.
- The existing bridge already uses a SQLite state file configured by `CHATWOOT_BRIDGE_STATE` (default `.scratch/chatwoot-bridge.sqlite3`) for exact conversation links, claims, mirrored/relayed IDs, and polling cursors. The current file creation sets mode `0600`; there is not yet a pending-inbound queue table.
- The existing local bridge's normal path is automatic: on the first inbound for an exact WhatsApp route, it finds or creates the contact, ensures the exact contact/inbox source association, finds or creates a conversation, and persists the route link; subsequent messages reuse that exact link. See `lab-saobento/hermes/worklab/chatwoot.py` (`_route_conversation`). A new number is not a manual-review case.
- A missing link is possible only if Chatwoot/SQLite provisioning fails or state is lost. The current bridge returns `chatwoot-unavailable` and skips processing; durable recovery of that technical failure is still a fork implementation gap, not a normal patient workflow.
- Source issue `23-unassigned-human-reply.md` says a public agent reply is human takeover: assign the author and move to Em atendimento when identifiable; otherwise assign Operações, move to Aguardando atendimento, and keep the bot paused. Private notes and integration-authored bot mirrors must not trigger that rule.
- Source issue `09-chatwoot-manual-action-reconciliation.md` remains open for how assignments, statuses, labels, and bot pause converge after manual Chatwoot actions.
- Source issues `24-hermes-media-tool-boundary.md`, `25-enforce-text-only-ingress.md`, and `26-text-with-attachment-policy.md` document that Hermes plugin processing alone cannot guarantee text-only ingress. The gateway/transport boundary must classify attachments before the model/tool path.
- The earlier local bridge design requires exact Chatwoot conversation/session identity, explicit origin distinction, and durable cursor/ledger. New exact routes are provisioned automatically; failures to provision or link must fail closed and be recovered without guessing a contact.

## Scope

- Define inbound WhatsApp -> Chatwoot mirroring and outbound Hermes -> WhatsApp delivery through the existing free, non-official Baileys transport.
- Define Chatwoot public human reply -> WhatsApp delivery and how an agent-authored message pauses Hermes.
- Specify exact conversation identity binding, message origin, durable event identity/cursor, retries, replay, ordering, and loop prevention.
- Keep Chatwoot as the central visible inbox and native conversation as the conversation record. Hermes session state may remain in its existing store, linked exactly to that conversation.
- Preserve existing patient-output safety checks and text/attachment policy. Use synthetic messages for validation.

## Dependencies

- `lab-saobento/.scratch/chatwoot-conversation-workflow/issues/08-human-entry-and-paused-bot.md`
- `.../issues/09-chatwoot-manual-action-reconciliation.md`
- `.../issues/17-paused-bot-response.md`
- `.../issues/23-unassigned-human-reply.md`
- `.../issues/24-hermes-media-tool-boundary.md` through `.../issues/26-text-with-attachment-policy.md`
- `FNL-03` must define lifecycle state transitions and who can resume Hermes.

## Accepted decisions

- **New WhatsApp route:** the first inbound for an exact WhatsApp route automatically provisions/reuses its contact and contact/inbox association, creates/reuses its conversation, and persists the route link. Later messages reuse that exact link. A previously unseen number is not a manual-review case merely because it is new; only technical creation/link failures enter error handling.
- **Technical creation/link retries:** for transient network and server errors, retry up to three times after the initial attempt, with waits of 1, 5, and 15 seconds. Authentication/configuration errors fail immediately instead of retrying. Use the same route/message identity and idempotency keys so retries cannot create duplicate contacts, conversations, or messages.
- **Exhausted retry on an existing conversation:** move to **Aguardando atendimento**, assign Operações without an individual agent, pause Hermes, and add one private note.
- **First-conversation creation failure:** keep the original inbound event pending for retry. Once Chatwoot accepts the create/link operation, create the conversation in **Aguardando atendimento**, assign Operações without an individual agent, add one private note, and keep Hermes from answering until the case is available to a human. The retry payload must come from a protected replay source and must not be written into the metadata ledger.
- **SQLite retry queue:** use the existing bridge SQLite state database for a separate pending-inbound queue table. Key rows by exact route and WhatsApp message ID; retain the original event payload only while it is pending, then remove the payload after Chatwoot confirms the message write. Keep the metadata ledger separate, with its 30-day retention. A pending event is retained until delivered or explicitly resolved; retry exhaustion alone does not drop it.
- **Ambiguous WhatsApp delivery:** when an outbound send times out without proof of delivery, do not retry automatically. Move the conversation to **Aguardando atendimento**, assign Operações without an individual agent, pause Hermes, and add one deduplicated private note that says delivery is uncertain. A human reviews and decides the next patient contact; do not send a second message automatically.
- **Human reply versus queued Hermes reply:** a public human reply takes precedence. Cancel a Hermes reply that has not started sending; never serialize it after the human response. If the Hermes send already started and delivery is uncertain, use the ambiguous-delivery path above, without retry.
- **Message ledger retention:** persist only message/conversation IDs, origin, timestamps, delivery/retry state, and sanitized error class; never store message content, phone numbers, credentials, or raw provider payloads in the ledger. Delete resolved records 30 days after delivery or manual resolution. Keep unresolved failures until reviewed, then delete them after 30 days.

## Implementation status

- Hermes `CHATWOOT_BRIDGE_STATE` now has separate `inbound_pending` and `inbound_events` tables. Pending rows hold exact route/session fields and original text only until a Chatwoot write is confirmed; the ledger holds a hashed route key, message/conversation IDs, timestamps, retry state, and sanitized error type. It never stores text, raw chat ID/phone, credentials, or provider payload. The event key uses exact `(platform, chat_id, WhatsApp message_id)` identity and marks the Chatwoot message for idempotent reconciliation.
- The hook persists before the first Chatwoot request. Transient network/5xx errors get three retries after 1, 5, and 15 seconds. After those four attempts, a first-conversation event remains queued for another worker cycle after a 60-second cooldown. Existing-conversation exhaustion moves the conversation to Aguardando atendimento / Operações / no individual agent, pauses Hermes, adds one private note, and requeues the original event after the same cooldown. Origin markers prevent duplicate writes after ambiguous HTTP responses. Deferred first-conversation recovery creates/links in Aguardando, writes the note, then attempts the message; it never replays the skipped event as a Hermes turn.
- Hermes v1.1.2 has no plugin startup/periodic hook. `pre_gateway_dispatch` runs once and `action: skip` drops the event. The existing `python -m hermes.worklab.chatwoot` loop drains the queue and runs cooldown cycles without another patient message or process restart. A service manager must run/restart that worker for recovery after process death; the plugin does not spawn an unmanaged daemon.
- Opening a non-open conversation without assigning the bridge user requires the separate `CHATWOOT_AGENT_BOT_API_TOKEN` from resolved source issue 20; it is not attached to an inbox. Missing AgentBot token or Operations team configuration leaves the handoff blocked.
- Confirmed events without a handoff start their 30-day metadata TTL at message confirmation. Handoff records remain retained, even after the note is written, because the current code cannot reliably detect operator review/resolution. Hermes 1.1.2 has no plugin hook for that signal; a future explicit operator action or reliable native-state signal is needed before starting their post-resolution TTL.
- This implementation is in the separate lab bridge worktree, outside the fork commit. Static review only; no live Chatwoot or patient data was used, and no tests were run.

## Open questions

1. What operator action should explicitly resolve a permanently undeliverable queued inbound event after an authentication/configuration error is repaired or judged unrecoverable?

## Ready-to-groom exit criteria

- The event identity and origin rules distinguish Hermes mirrors, human public replies, private notes, and patient messages.
- Every path has a durable idempotency key/cursor and an explicit ambiguous-delivery/replay outcome.
- Identity lookup is exact and fail-closed; no phone/name fuzzy match can create or redirect a conversation link.
- The synthetic validation plan covers duplicate/reordered events, partial failure, human takeover races, and attachment ingress before any live rollout.
