# Wayfinder: Lab conversation funnel POC

## Destination

Build an in-process Chatwoot fork POC that displays one card per conversation across the six approved laboratory stages and writes stage transitions to Chatwoot's existing conversation status, labels, team, and assignee fields.

## Notes

- Base: Chatwoot CE v4.21.0, matching the version used by the accepted synthetic research tickets.
- Existing planning source: `lab-saobento/.scratch/chatwoot-conversation-workflow/map.md` and its accepted stage, handoff, quote recovery, label provisioning, saved-filter, and ClickAgent review tickets.
- ClickAgent was rejected; this POC is native Chatwoot code.
- Never create a second stage store. Conversation labels/status/assignments remain authoritative.
- Preserve upstream license notices and existing localization conventions.

## Decisions so far

- One card is one WhatsApp conversation.
- The six labels and Chatwoot statuses are copied from the accepted taxonomy ticket.
- The POC's stage move writes Chatwoot's native fields synchronously; there is no `kanban_status` custom attribute or POC database.
- Only conversations carrying one of the six stage labels appear in the funnel. Resolved conversations are outside active columns.

## Open scope and evidence limits

- Existing conversations without a stage label need a future migration policy; this slice will not infer a stage.
- Operation behavior under concurrent human assignment still needs a dedicated test; writes must avoid clearing an agent that was assigned after the UI loaded.
- Account label provisioning is covered by the accepted idempotent provisioning ticket; user-specific saved-folder provisioning is not part of this shared funnel.
- No live Chatwoot instance, real conversation, token, or `.env` is used. POC verification uses synthetic data only.

## Out of scope

- A standalone app, external identity provider, or second database.
- Automated patient messages or Hermes/WhatsApp workflow changes.
- ClickAgent/ChatKanban.
