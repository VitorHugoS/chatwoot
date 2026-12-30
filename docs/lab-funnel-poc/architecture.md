# Lab funnel POC architecture

Fork: `https://github.com/VitorHugoS/chatwoot`  
Upstream: `https://github.com/chatwoot/chatwoot`  
Base release: `v4.21.0` at `75a09870f9df4f885a09608ade7b6d524aa57c5a`  
Working branch: `poc/lab-funnel-v1`

## Source of truth

Each card is an existing Chatwoot `Conversation`. Its stage is the one active label from this set:

| Stage | Label | Chatwoot status | Assignment |
| --- | --- | --- | --- |
| Autoatendimento | `autoatendimento` | `pending` | preserve current team/agent |
| Retorno pendente | `retorno-pendente` | `open` | team Operações, no individual agent |
| Aguardando atendimento | `aguardando-atendimento` | `open` | team Operações, no individual agent |
| Em atendimento | `em-atendimento` | `open` | individual agent |
| Orçamento enviado | `orcamento-enviado` | `snoozed` | preserve current team, clear individual agent |
| Recuperação de lead | `recuperacao-lead` | `open` | team Operações, no individual agent |

The stage is derived from labels. Status and assignment are independent native dimensions. A transition keeps non-stage labels, replaces any old stage label with exactly one destination label, and updates the conversation's status and assignment together. It never writes a stage custom attribute or POC-owned state row.

## Boundary

The funnel lives in the Chatwoot dashboard and uses account-scoped conversation APIs and permissions. Reads filter the existing conversation records by stage label and status. Transition requests identify a conversation by its Chatwoot ID and use a server-side transition service to validate the destination and update the native record.

## Concurrency and failure behavior

The server locks and re-reads the conversation at transition time. The client must send the individual-assignee snapshot; if it changed, the transition returns a conflict and the UI reloads from Chatwoot. Operations stages clear an individual agent and require team auto-assignment to be disabled so Chatwoot does not immediately reassign the conversation. The Em atendimento destination keeps an individual agent only when that agent belongs to Operações. If a validation or write fails, the transition is rejected and the UI reloads from Chatwoot; it does not optimistically persist a second stage.

## Runtime limits

This slice implements explicit board moves only. It does not yet implement follow-up timers, lead recovery rules, inbound-message reclassification, assignment-driven stage reconciliation, or migration of existing conversations that have no stage label. Those remain follow-up work from the Wayfinder tickets.

The isolated synthetic stack uses the pinned `chatwoot/chatwoot:v4.21.0-ce` image by digest with read-only mounts for the POC Rails code and built Vite assets. The app, Sidekiq, Postgres, and Redis started; Postgres and Redis health checks passed, the Rails route/controller/service loaded, and an internal request to `/app/login` returned HTTP 302. Compose resolved the loopback-only mapping (`127.0.0.1:3308:3000`) and Docker stored it in `HostConfig.PortBindings`; the running container still had no `NetworkSettings.Ports` entry, `docker compose port app 3000` reported no port, and host curl to `127.0.0.1:3308` failed to connect. The compose network is intentionally `internal: true` to keep synthetic services isolated. The browser-facing smoke check therefore remains blocked; no public port was opened.

The full fork image build could not complete: BuildKit failed while compiling `grpc` with `ResourceExhausted` / `cannot allocate memory`. The frontend bundle did complete in a clean v4.21.0 worktree using Node 24 with a 4 GB heap. Focused ESLint and `git diff --check` passed. No Rails test suite was run.

## License and attribution

This fork retains upstream `LICENSE`, contributor notices, and source headers. New POC files are offered under the repository's applicable MIT license; no enterprise-only source is copied into the OSS tree.
