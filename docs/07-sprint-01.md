# 07 — SPRINT 1 (Phase 0, ~2 weeks)
**Sprint goal:** on day 15 a new dev can clone the repo, build, join a two-client test, move a character through a measured test room, and point to signed documents explaining *how* that character is controlled and replicated.

**Why these tasks and nothing else:** every item is a hard prerequisite for Phase 1. No UI, no weapons, no progression, no art. Combat work in Sprint 1 would be building on an undecided foundation.

**Definition of done for the sprint:** both owners accept the build, the ADRs are signed, and the test room is walkable in a two-client session.

---

## Sprint backlog

| # | Task | Owner | Priority | Depends | Expected result | AI executor |
|---|---|---|---|---|---|---|
| 1 | PLT-01 Repo & Rojo skeleton | P1 | Critical | — | Clean clone builds a playable place | OpenCode |
| 2 | PLT-02 Lint/format/CI | P1 | Critical | 1 | Broken build and bad style fail CI | OpenCode |
| 3 | PLT-03 Core framework | P1 | Critical | 1 | One bootstrap, ordered services, validated config, logger | OpenCode |
| 4 | PLT-05 AI workflow kit | P1 | High | 1 | `AGENTS.md` + task/PR templates usable by any agent | Claude (draft) → P1 |
| 5 | PLT-09 ADR-001 controller | P1 | Critical | — | Signed decision on Humanoid+Physics vs custom rig | Claude (research) → P1/P2 sign |
| 6 | NET-01 ADR-002 netcode | P1 | Critical | 5 | Signed authority/replication model + latency budget table | Claude (draft) → P1/P2 sign |
| 7 | PLT-06 Dev/test environment | P2 | High | 1 | Two-client test procedure that the other owner can follow | OpenCode (docs) → P2 |
| 8 | MAP-01 Map & movement metrics | P2 | Critical | — | Versioned metrics sheet with `[P]` values | DeepSeek (analysis) → P2 |
| 9 | MAP-02 Greybox kit | P2 | High | 8 | Modular kit usable in <2 h for a 100×100 arena | P2 (manual Studio) |
| 10 | MAP-03 Movement test room | P2 | Critical | 9 | Measured course for every Phase 1 mechanic | P2 (manual Studio) |
| 11 | BAL-01 TTK/damage v0 | P2 | Critical | — | Derived damage numbers + TTK hypotheses | DeepSeek (math) → P2 |
| 12 | QA-01 Playtest protocol | P1 | High | — | Log template + metric definitions ready for first session | Claude → P1 |

If capacity is short, cut **PLT-05** and **QA-01** to week 3 — they are process, not blockers. Never cut 1, 3, 5, 6, 10.

---

## Detailed acceptance for the four gate-critical items

### 1 · PLT-01 — repository
- `rojo build -o build/dev.rbxlx` succeeds from a fresh clone on both machines.
- `src/shared`, `src/server`, `src/client`, `src/ui`, `docs/`, `tests/` exist and are documented.
- `main` protected; `dev` is the integration branch; feature branches follow `feature/<task-id>-<slug>`.
- **Manual test:** the other owner (not the author) clones and builds using only the README.

### 5 · PLT-09 — ADR-001 (controller)
- Three options documented with effort, feel ceiling, exploit surface, animation/tool compatibility.
- One recommendation with a stated reason and a "revisit if" trigger.
- P2 signs; the decision is recorded as `[C]` in the doc header.
- **Manual test:** a 1-day spike is optional; if the team is not confident, the spike is the deliverable and the ADR slips one week. Do not guess.

### 6 · NET-01 — ADR-002 (network model)
- States who owns character physics after the ADR-001 decision.
- Defines what the client predicts, what the server validates, and the correction policy.
- Contains the behaviour table: 0–50 ms / 50–120 ms / 120–250 ms → expected result and failure threshold.
- States whether lag compensation is MVP (recommended: no; CMB-18 in Phase 3).
- **Manual test:** P2 can describe the shot path end-to-end from this document alone.

### 10 · MAP-03 — test room
- 200-stud straight with markers every 10 studs (speed, stopping distance).
- Slalom lane (turn penalty), jump gaps at 0.8/1.0/1.2× expected jump distance.
- Slopes at 15/30/45°, slide lanes with exit markers, ledges at 2/4/6 studs, stairs and single steps.
- Two spawn pads; flat lighting; no decorative geometry.
- **Manual test:** P1 walks the room and confirms every Phase 1 metric has a lane.

---

## What "done" looks like on day 15

- [ ] Both owners built the same commit and played it together for 10 minutes.
- [ ] ADR-001 and ADR-002 are signed and referenced by MOV-02 and MOV-09.
- [ ] The test room exists and is measured.
- [ ] Input abstraction is *not* required this sprint, but the action list is agreed (MOV-01 starts day 16).
- [ ] TTK and movement numbers exist as written hypotheses, so Phase 1/2 have something to falsify.
- [ ] One playtest log template is ready before the first tester arrives (not after).

---

## Sprint risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| Controller decision stalls (no agreement) | Medium | Timebox to 3 days; if unresolved, run a 1-day spike of option B and decide from evidence |
| Roblox account/group permissions block DEV publishing | Medium | P2 resolves on day 1–2, it blocks everything later |
| P1 overloaded (5 coding tasks) | High | PLT-05 and QA-01 can slip; PLT-03 scope capped at ~400 lines |
| P2 finishes early | High | Start MAP-04 blockout planning and NET-02 harness — both are Phase 2 prerequisites |
| CI flakiness | Low | Keep the pipeline <3 min; cache tools |

---

## Recommended AI usage in this sprint

- **Claude:** ADR research (controller options, netcode patterns in Roblox), playtest protocol, `AGENTS.md` draft. Output must be a decision document, not an essay.
- **OpenCode:** repository structure, framework, CI, docs scaffolding. Must run the build locally before opening a PR.
- **DeepSeek:** TTK math and map metric derivation (numbers, consistency checks), critique of the ADRs.
- **Manual (Roblox Studio, human):** greybox kit, test room, two-client verification, ADR sign-off. No AI can validate how a jump feels.

**Rule for the sprint:** no agent touches a module outside its task's file list; every PR states what was *not* verified and why.
