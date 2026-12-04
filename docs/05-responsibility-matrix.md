# 05 — RESPONSIBILITY MATRIX & OWNERSHIP
**Board rule `[C]`:** every concrete task has exactly one owner; shared design does not mean shared accountability. The owner is accountable from the TZ to the accepted merge. The other person reviews and tests, but does not co-own.

---

## 1. Confirmed ownership `[C]`

| Area | P1 | P2 |
|---|---|---|
| Core movement, movement mechanics, feel | **Owner** | Reviewer (hit registration impact) |
| Shooting, combat systems, weapons | Reviewer (camera/UI/input) | **Owner** |
| Balance (TTK, damage, ranges, roles, counterplay) | Co-approver | **Owner** |
| Maps (layout, routes, chokes, spawns, verticality, readability) | Reviewer (movement affordances) | **Owner** |
| Interface: HUD, menus, navigation, UX | **Owner** | Reviewer (combat legibility) |
| Progression: mastery, rewards, growth, retention | **Owner** | Reviewer (unlock/balance impact) |
| Vision, core loop, modes, priorities, key decisions | Shared | Shared |
| Weapon design & cosmetics concepts | Shared | Shared |

---

## 2. New areas that currently have no owner — proposals `[P]`

The board does not assign these; they are not optional, so they need a decision at Phase 0 exit.

| Area | Proposed owner | Why | Approval |
|---|---|---|---|
| Repo, Rojo, CI, build/release, publish rights | **P1** | Platform/tooling is already adjacent to UI and data; one person must hold the keys | Both (release approval is joint) |
| Core framework, remote layer, telemetry infrastructure | **P1** for framework, **P2** for telemetry sink | Framework precedes both systems; telemetry is consumed by balance | Both for contracts |
| Network model & validation primitives | **P1** (author), **P2** sign-off | Movement is the first consumer and the hardest to retrofit | Both |
| Combat netcode & hit validation | **P2** | Direct combat responsibility | P1 review |
| Match flow / matchmaking implementation | **P2** | Server-side, coupled to spawns and scoring | P1 review (UI surfaces) |
| Audio | **Split by bank:** P1 = UI, music, ambience; P2 = weapons, impacts, footsteps | Audio is 50% of gunplay feel and cannot be ownerless | Both for the asset list |
| Playtest protocol & analysis | **P1** | Research/UX strength (Claude workflow) | Both |
| Moderation, support, commerce policy (Phase 5) | **P2** operations, **P1** commerce/UI | Compliance is not a coding task | Both |

**Rule:** the proposal becomes real only when written into this file and acknowledged by both owners. Until then it is an open question (OQ-14, OQ-24).

---

## 3. Decision rights

| Decision | Decides | Must approve | Consulted |
|---|---|---|---|
| Movement feel, camera, HUD/UX | P1 | — | P2 (combat readability) |
| Weapon behaviour, recoil, TTK, balance | P2 | P1 for final TTK/damage `[C]` | — |
| Map layout, spawns, sightlines | P2 | P1 (movement affordances) | — |
| Progression numbers (XP curve, unlock pacing) | P1 | P2 (balance impact) | — |
| Contracts (`PLT-08`), netcode model, ADRs | P1 authors | **Both** | — |
| Adding a weapon / mode / map to scope | Shared | **Both** | — |
| Cutting a phase gate criterion | — | **Both** | — |
| Release / publish to production | — | **Both** | — |

---

## 4. Load analysis (honest, not by ticket count)

Board rule `[C]`: judge by volume, complexity, iteration count and quality responsibility — not by counting cards.

**Total task count:** P1 51 / P2 51 — deceptive. Complexity-weighted and **sequenced**, the load looks like this:

| Phase | P1 load | P2 load | Verdict |
|---|---|---|---|
| 0 | Platform (9 tasks, M/L), input, playtest protocol — **heavy** | Environment, net harness, map kit + test room, TTK spec — moderate | **P1 is the bottleneck.** P2 has slack. |
| 1 | 13 movement/netcode tasks incl. the two riskiest (MOV-09, MOV-13) — **very heavy** | Combat ADR/schema prep, map iteration, telemetry, recruitment — light by design | **P1 is the critical path.** P2 must not idle. |
| 2 | UI 8 + progression 3 — heavy but parallel | 33 tasks: 18 combat + modes + maps + balance — **very heavy** | **P2 becomes the bottleneck.** |
| 3 | Progression + gunsmith UI + settings — heavy | Lag comp, attachments, modes, balance — moderate | Roughly balanced |
| 4–5 | UI/UX + data + commerce | Content, moderation, support | Depends on content pipeline |

**Conclusion:** the split is fair in total effort and unfair in *timing*. Both people are the bottleneck in different phases. That is normal for a system-based split; what is not normal is leaving the non-bottleneck idle or letting them "help" inside the other's modules.

### Recommendations

1. **Phase 0–1 (P1-heavy):** P2 formally owns MAP-01/02/03, NET-02, QA-02 skeleton and playtest recruitment. This is real work that gates Phase 2, not filler.
2. **Phase 1 spare capacity (P2):** write CMB-01/02 and prototype the *debug* hitscan stub in an isolated folder — explicitly a spike, deleted or promoted at Phase 2, never merged into movement.
3. **Phase 2 (P2-heavy):** P1 pre-builds UI-01/02 and PRG-01/02 during Phase 1's tail so the HUD and persistence are not on the critical path while P2 is deep in combat.
4. **Reserve 20% of every phase** for integration and playtest fixes. A two-person team that plans at 100% capacity ships nothing on time.
5. **No shared branches.** Two agents editing one module is the fastest way to destroy a small codebase. Shared modules (contracts, config, framework) change only through a PR reviewed by both.
6. **Review is not ownership.** "P2 reviewed it" must never turn into "P2 is responsible for it".

---

## 5. Overlap zones and how to keep them clean

| Overlap | Risk | Rule |
|---|---|---|
| Movement ↔ accuracy | P1 changes a state name; P2's spread table silently breaks | `MovementState` ids are a contract; changes require a PR touching both owners |
| Camera ↔ recoil | Two systems writing camera CFrame → jitter | P1 owns the camera; P2 calls one documented recoil API |
| Crosshair ↔ spread | Visual cone diverges from actual cone | One config file, one reader; UI never computes spread |
| Weapon unlocks ↔ progression | P1 assumes fields that CMB-02 does not have | `WeaponDefinition` v1 frozen in PLT-08 before PRG-04 |
| Map geometry ↔ movement | Tuning jump height invalidates jump gaps | MAP-01 refresh is mandatory after MOV-13 |
| Health ↔ respawn ↔ match flow | Three systems each think they own the death sequence | `DamageEvent` → CMB-13 owns death; MOD-04 owns respawn; MAP-05 owns spawn point |
| UI ↔ match state | Timer drift, duplicate result screens | MOD-01 broadcasts state; UI renders only |
| Audio | Nobody owns it until Phase 4 | Assign banks at Phase 0 exit |

---

## 6. AI tooling responsibility

Board `[C]`: responsibility belongs to the **human owner**, never to an AI tool. Tools are interchangeable.

| Owner | Tools (current) | Used for |
|---|---|---|
| P1 | Claude — research, design, specs; OpenCode — main coding agent; DeepSeek API — secondary coding/analysis | Movement, UI, progression, platform, specs |
| P2 | Not fixed | Combat, maps, balance, modes |

**Non-negotiables `[C]`:**
- An agent works only in the module list named in its TZ.
- One agent per module at a time. Parallel work on shared modules is forbidden without a written split.
- No direct push to `main`, no auto-publish, no secrets in prompts.
- The owner reads the diff and runs the Studio test before approving.
- If an agent's change touches a contract, the other owner reviews it.

---

## 7. Escalation

Disagreement on a shared decision → 48-hour written proposal with data → if still unresolved, the owner of the affected system decides and documents the dissent in the ADR/task. Design deadlocks kill small projects faster than wrong decisions.
