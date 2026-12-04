# 03c — BACKLOG DETAIL: PHASE 3–6 (EPIC LEVEL)
Deliberately **not** decomposed into task cards: these are 1–4 months away, and writing acceptance criteria now would invent decisions the team has not made. Each epic has an owner, a scope boundary, an entry condition and an exit condition. **Decompose into task cards at phase entry** using the same template.

---

## PHASE 3 — PROGRESSION ALPHA / MVP HARDENING
**Entry:** Phase 2 exit gate passed (voluntary replays on a live server, reliable hit registration).
**Exit:** gunsmith + loadouts + weapon XP + first mastery challenges + persisted stats + polished HUD/menus/settings; 8–15 external testers; performance budget met.

| ID | Epic | Owner | Prio | Cx | Entry condition | Exit condition |
|---|---|---|---|---|---|---|
| CMB-18 | Lag compensation (position history) | P2 | High | L | Hit-reg complaint rate measured in Phase 2 | Server rewinds ≤250 ms; hit accuracy at 150 ms RTT matches LAN within 10%; documented limit |
| PRG-04 | Weapon XP & unlock pipeline | P1 | High | M | PRG-02 stable, CMB-02 final schema | XP awarded server-side only; unlock curve data-driven; no XP for bot/private farming |
| PRG-05 | Loadout service | P1 | High | M | CMB-02, PRG-02 | 3 loadout slots per player; validated against owned items; equip persists across servers |
| PRG-06 | Mastery challenges & camos | P1 | Medium | L | PRG-04 | ≥6 challenges tied to intended playstyle; progress persists; no passive-farm incentive |
| PRG-08 | Progression anti-abuse | P1 | Medium | S | PRG-04, MOD-01 | XP/minute caps, alt-account and AFK detection rules documented and enforced |
| WPN-01 | Attachment schema & modifier system | P2 | High | L | CMB-02, PRG-05 | Every attachment is a sidegrade with a data-declared trade-off; stock build remains viable |
| WPN-02 | Attachment budget & dominance validator | P2 | Medium | M | WPN-01, BAL-05 | Automated check flags any build exceeding the stat budget; no dominant build in a 20-match sample |
| WPN-03 | Gunsmith UI | P1 | High | L | WPN-01, UI-01 | Build creation, stat comparison, trade-off visibility, save/equip in ≤3 interactions |
| WPN-04 | Loadout UI | P1 | High | M | PRG-05, UI-01 | Primary/secondary/attachment selection with validation feedback |
| UI-08 | Settings | P1 | High | L | UI-07, PRG-02 | Sensitivity (per-zoom), FOV, audio, graphics, UI scale, persisted per player |
| UI-09 | Keybind / input configuration | P1 | Medium | M | MOV-01, UI-08 | Remap all actions, conflict detection, reset to default, per-device profiles |
| UI-11 | Notifications & unlock toasts | P1 | Low | S | PRG-04 | Non-blocking, queue-limited, no overlap with kill feed |
| MOD-06 | Queue / matchmaking MVP | P2 | Medium | M | MOD-07, enough CCU | Single-region queue, skill ignored at MVP, <60 s wait at target CCU |
| MOD-07 | Match results & post-match flow | P2 | High | M | MOD-03, PRG-03 | Results within 1 s, stats/XP applied exactly once, rematch path |
| QA-05 | Performance budget & profiling | P2 | Medium | M | MAP-07 | Per-system frame budgets documented; regressions caught before release |
| BAL-05 | Attachment balance rules & sidegrade budget | P2 | Medium | S | WPN-01 | Written budget: max stat gain per slot; every benefit has a cost |

---

## PHASE 4 — CLOSED / PUBLIC BETA
**Entry:** MVP feature-complete; internal 8–15 player tests show retention intent.
**Exit:** input fairness, onboarding, mobile/controller viability, performance, exploit resistance, matchmaking and retention measured; largest drop-off points fixed.

| ID | Epic | Owner | Prio | Cx | Exit condition |
|---|---|---|---|---|---|
| MAP-08 | Arena 01 art/detail pass | P2 | Medium | L | Art passes readability audit; silhouette/cover unchanged; perf budget met |
| MAP-09 | Arena 02 | P2 | Medium | L | Meets MAP-01 metrics; introduces a distinct combat rhythm without new mechanics |
| MAP-10 | Map pool & rotation | P2 | Low | S | Data-driven rotation, no repeat map twice in a row |
| MAP-07 | Map performance budget & optimization | P2 | High | M | <15k parts/map, streaming on, stable 60 FPS on mid-range devices |
| MOV-14 | Input parity pass | P1 | Medium | L | Gamepad playable at a competitive-but-bounded aim-assist level; touch assessed and explicitly supported or declared out of scope |
| UI-12 | Accessibility & onboarding | P1 | Medium | M | Colorblind modes, UI scale, subtitles/captions hooks, first-match tutorial |
| PRG-07 | Account level & cosmetics inventory | P1 | Low | M | Ownership model, equip API, no stat impact |
| BAL-08 | Competitive integrity rules | P2 | Medium | S | Documented policy: inputs, FOV, hitboxes, cosmetics visibility, attachment normalisation |
| QA-06 | Bug triage policy (operational) | P1 | Medium | S | S1/S2 backlog empty at release candidate |
| — | Beta telemetry review | S | High | M | First-session completion, D1/D7, queue time, disconnects analysed; one redesign decision made from data |

---

## PHASE 5 — LAUNCH CANDIDATE
**Entry:** beta retention and stability acceptable; no S1/S2 defects.
**Exit:** store page, moderation, support, analytics, update process and monetization are ready; first-session experience is good on a cold account.

| Epic | Owner | Exit condition |
|---|---|---|
| Cosmetic catalog v1 (operator skins, weapon skins) | P1 (art direction shared) | No silhouette/hitbox obscuring; moderation-safe |
| Roblox commerce integration + policy compliance | P1 | Follows Roblox paid-item rules; no loot boxes; no stat advantage |
| Moderation & reporting flow | P2 | Report → review → action path documented and staffed |
| Support & known-issues page | S | Player-facing FAQ + issue intake |
| Analytics & dashboards for launch | P2 | DAU, retention, mode share, crashes, queue time, ARPDAU |
| Release/update process (hotfix, rollback, versioning) | P1 | A hotfix can ship in <2 h with two-person approval |
| Store page & first-session polish | S | Cold-start player reaches first fight in <60 s |

---

## PHASE 6 — LIVE SERVICE
**Entry:** stable launch, enough concurrent players for fair queues, reliable matchmaking and hit registration.
**Rule from the board:** no ranked or seasonal promise until public tests show healthy retention and matchmaking quality.

| Epic | Exit condition |
|---|---|
| Ranked playlist (placement, seasons, parties) | Rating model chosen; anti-cheat stable; queue population sufficient |
| Seasonal content system | Reusable event templates; a season can ship without a new map every time |
| Meta rotation process | Pick/win rate, encounter context and build diversity reviewed each patch |
| Limited events | Double XP windows, weapon trials, community challenges — repeatable, low cost |
| Content pipeline scaling | Weapon/map/cosmetic cadence matches actual team capacity, not ambition |

---

## What is explicitly NOT planned
Battle Royale · open world · hero abilities · extraction mode · huge arsenal · ranked ladder before Phase 6 · full seasonal operation · player trading · any stat-affecting monetization.
These are recorded here so that "someone suggested it" does not silently become scope.
