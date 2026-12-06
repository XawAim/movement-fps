# 04 — DEVELOPMENT ROADMAP
Board numbering kept (Phase 0–6). **Rule `[C]`: gates, not dates.** Every phase has an entry condition and a measurable exit gate; missing a gate stops feature work, not the calendar.

---

## 1. Phase overview

| Phase | Name | Est. duration `[P]` | Owner focus | Primary output |
|---|---|---|---|---|
| 0 | Foundation & de-risking | 2–3 weeks | P1 platform, P2 environment | Repo, CI, ADRs, test room, contracts |
| 1 | Movement prototype | 4–6 weeks | P1 | List: 8 mechanics shipped, tuned, validated at latency |
| 2 | Combat vertical slice | 6–8 weeks | P2 | 3 weapons, TDM, HUD, results |
| 3 | Progression alpha / MVP | 6–8 weeks | P1 + P2 | Gunsmith, loadouts, XP, persistence, polish |
| 4 | Closed / public beta | 6–10 weeks | both | Content, parity, retention data |
| 5 | Launch candidate | 4–6 weeks | both | Store, moderation, support, commerce |
| 6 | Live service | ongoing | both | Ranked, seasons, events |

**Assumption for estimates `[OQ-25]`:** two people at ~15–20 h/week each plus AI agents. Full-time would compress Phase 0–3 roughly by half; part-time at <10 h/week would roughly double it. **MVP (end of Phase 3) ≈ 5–7 months; public beta ≈ 7–9 months; launch ≈ 9–12 months.** Adjust the moment actual hours are known — the gates stay, the dates move.

---

## 2. Critical path

```
PLT-01 ── PLT-09 ── MOV-02 ── MOV-03 ── MOV-09 ── MOV-13 ── MAP-04 ── CMB-03 ── CMB-04 ── MOD-03 ── G2
   │         │                    │                              │
   │      NET-01 ── NET-03 ───────┘                              │
   │                                                             │
   └── PLT-02/03/04/08 ── CMB-02 ── CMB-05..12 ──────────────────┘
```

Anything not on this path can slip without delaying the project. **MOV-13 (movement tuning) is the single longest-lead item** — it depends on the whole movement stack and gates map production, combat tuning and the Phase 2 start.

---

## 3. Phase 0 — Foundation & de-risking

**Entry:** decision to build; two owners committed.
**Work:** PLT-01…09, NET-01/02, MOV-01, MAP-01/02/03, QA-01, QA-06, BAL-01.
**Deliverable:** one-page design brief (board §08), repository that builds, CI green, ADR-001/002 signed, contracts v1 signed, movement test room, TTK hypothesis sheet, playtest protocol.

**Exit gate G0 — "we can build safely"**
- [ ] Clean clone → `rojo build` → playable place, <10 min, no manual steps.
- [ ] CI blocks a broken build and a style violation.
- [ ] Character controller and network model decided in writing; both owners signed.
- [ ] `MovementSnapshot`, `FireRequest`, `DamageEvent`, `WeaponDefinition`, `MapMetadata` contracts v1 signed.
- [ ] Two-client test procedure works for both owners.
- [ ] TTK and movement numbers exist as explicit hypotheses (not "we'll tune later").

**Kill criterion:** if the two owners cannot agree on the controller/network model in Phase 0, do not start Phase 1 — write the spike instead. Building movement on an undecided foundation is the most expensive mistake available.

---

## 4. Phase 1 — Movement prototype

**Entry:** G0 passed.
**Work:** MOV-02…13, NET-03, BAL-03, MAP-03 iteration.
**Deliverable:** a greybox test room and an arena-ready movement system with sprint, tactical sprint, slide, jump, air control, fast directional transitions, camera, replication and validation.

**Exit gate G1 — "movement is the product"**
- [ ] All candidates (sprint, tactical sprint, slide, jump, air control) marked keep / cut / defer with playtest evidence.
- [ ] ≥2 participants (dev + tester) для текущего внутреннего прохода; внешние ≥3 отложены, пока нет людей. ≥2 просят реванш без подсказки.
- [ ] Zero "unfair/unreadable movement" comments in two consecutive passes.
- [ ] Slide spam test cannot exceed the allowed rate; slide creates a decision, per tester observation.
- [ ] At 150 ms RTT: no rubber-banding for the local player, smooth remote players, hitches <1 per 5 min.
- [ ] Speed/teleport scripts detected; legitimate 10-minute session produces zero false positives.
- [ ] Movement metrics sheet updated to shipped values; MAP-01 re-signed.

**Kill criterion (from board §09):** if movement is only fun at zero ping, or testers do not ask for another match, stop and redesign before any combat work.

**Parallel P2 work in Phase 1** (to prevent idle time, without touching P1's modules): MAP-03 test room, MAP-01 metrics, CMB-01 ADR, CMB-02 schema draft, NET-02 harness, QA-02 telemetry skeleton, playtest recruitment. P2 must **not** edit movement modules; contract changes go through PLT-08.

---

## 5. Phase 2 — Combat vertical slice

**Entry:** G1 passed.
**Work:** CMB-01…17/19, UI-01…07/10, PRG-01…03, MOD-01…05/08, MAP-04/05/06, QA-02/03/04, BAL-02/04/06/07.
**Deliverable:** Arena 01, three weapons, full fire loop with server authority, damage/death/respawn, TDM, minimal HUD, results.

**Exit gate G2 — "the core loop is real"**
- [ ] 4v4 internal match on a live server for 30 minutes with no manual intervention.
- [ ] Hit registration complaint rate <5% of kills in the playtest log.
- [ ] Rapid-fire, wall-shoot and damage-spoof scripts all fail to produce an advantage.
- [ ] TTK measured within ±10% of BAL-01 at 10/25/50 studs.
- [ ] No dominant weapon in a 20-match sample (win rate spread within the BAL-04 threshold).
- [ ] ≥2 testers ask to replay; average session ≥3 matches.
- [ ] No unfixed S1/S2 defects.

**Kill criterion:** if players do not voluntarily replay after two tuning passes, the loop is wrong — do not proceed to progression to "add motivation". The board says it explicitly: rewards cannot compensate for weak combat.

---

## 6. Phase 3 — Progression alpha / MVP

**Entry:** G2 passed.
**Work:** CMB-18, PRG-04…06/08, WPN-01…04, UI-08/09/11, MOD-06/07, QA-05, BAL-05.
**Deliverable:** gunsmith with true sidegrades, saved loadouts, weapon XP, first mastery challenges, persisted stats, polished HUD/menus/settings.

**Exit gate G3 — "MVP"**
- [ ] A new player can complete: launch → menu → loadout → match → results → unlock → requeue without confusion (observed, not assumed).
- [ ] Persistence survives 100 join/leave cycles and a simulated DataStore outage without data loss.
- [ ] No attachment build exceeds the stat budget; stock builds remain competitive in a 20-match sample.
- [ ] 8–15 external testers; first-session completion and D1 measured.
- [ ] Performance: stable 60 FPS on the target mid-range device; server frame time within budget.
- [ ] Zero open S1/S2 defects.

---

## 7. Phase 4 — Beta

**Entry:** G3 passed.
**Work:** MAP-07/08/09/10, MOV-14, UI-12, PRG-07, BAL-08, content and retention work.
**Exit gate G4**
- [ ] Input policy decided and implemented (PC + gamepad supported, mobile explicitly in or out).
- [ ] First-session completion and D1/D7 measured against pre-registered targets.
- [ ] Queue time acceptable at observed CCU.
- [ ] Exploit report rate stable; no known critical exploit open.
- [ ] Largest drop-off point identified and addressed once.

---

## 8. Phase 5–6 — Launch and live

**G5 (launch candidate):** store page, commerce compliant with Roblox policy, moderation and support staffed, hotfix path <2 h, cold-start first fight <60 s.
**G6 (live service):** ranked only when population and matchmaking quality support fair queues; seasons only when the content pipeline can sustain them (board §07).

---

## 9. Sequencing rules (non-negotiable)

1. **No combat before movement gate.** Combat tuning against unstable movement produces numbers that must be redone.
2. **No progression before combat gate.** Progression hides a weak loop; the board names this as a top risk.
3. **No art pass before blockout audit.** Art on an unvalidated layout locks in mistakes.
4. **No new mode before the first mode's pacing is stable.**
5. **No monetization before retention data.** Cosmetic-first is a hypothesis, not a licence to build a shop.
6. **No ranked promise before Phase 6.**
7. **A gate failure stops feature work; it does not move the gate.**

---

## 10. Re-planning triggers

Re-plan the backlog (not just the dates) if any of these happen:
- Movement cannot hold 60 FPS on the target device.
- Hit registration at 150 ms cannot reach the G2 bar after CMB-18.
- A single attachment/weapon build dominates three consecutive playtests.
- Actual weekly hours fall below ~10 h/person for more than a month.
- Roblox platform changes (replication, input, commerce policy) invalidate an ADR.

Each trigger has a written owner response: **P1** for movement/UI/data/platform, **P2** for combat/maps/balance, **both** for scope cuts.
