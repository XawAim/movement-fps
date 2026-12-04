# 02 — MASTER DEVELOPMENT BREAKDOWN
**Hierarchy:** Project → Workstream → System → Subsystem → Task (`ID`)
**Tags:** `[C]` confirmed by board · `[P]` proposal by architect, needs approval · `[OQ]` open question

Owners: **P1** = Movement / UX / Progression · **P2** = Combat / Maps / Balance · **S** = shared, but every task still has one owner.

---

## W0 · PLATFORM & FOUNDATION
*Why it exists:* every other workstream depends on a repository that builds, a runtime that boots, and a contract layer that prevents two agents from inventing incompatible interfaces. Not glamorous, but it is the difference between "two people with AI" and "two people with 40 half-merged branches".
*Owner of the workstream:* **P1** `[P]` — justification: P1 already owns client platform, UI and data, which are the heaviest consumers; P2 reviews all shared contracts.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 0.1 Repository & toolchain | One source of truth, reproducible builds, protected `main` | PLT-01, PLT-02, PLT-07 |
| 0.2 Core runtime | Bootstrap, service lifecycle, config loading, logging | PLT-03 |
| 0.3 Contracts & data layer | Typed remotes, schemas, rate limits — the anti-chaos layer | PLT-04, PLT-08 |
| 0.4 Architecture decisions | Convert intentions into signed ADRs before code | PLT-09, NET-01 |
| 0.5 Dev & test environment | Multi-client testing, latency injection, device emulation | PLT-06, NET-02 |
| 0.6 AI workflow | Task template, module ownership map, PR checklist, guardrails | PLT-05 |
| 0.7 Validation primitives | Shared envelope/plausibility checks reused by movement & combat | NET-03 |

**Exit principle:** a stranger can clone the repo, run one command, get a place file, and understand where every module lives from `AGENTS.md`.

---

## W1 · MOVEMENT
*Gameplay role:* the product's identity. If movement is not exceptional, the project has no reason to exist.
*Owner:* **P1**.

| Subsystem | Purpose | Interface exposed | Tasks |
|---|---|---|---|
| 1.1 Input | Device-agnostic intent: move axes, look delta, jump/slide/sprint/ADS/fire | `InputState` (client) | MOV-01 |
| 1.2 Motor & physics | Velocity integration, ground accel/friction, slopes, steps | `Motor:step(dt, input)` | MOV-02 |
| 1.3 State machine | Legal states, transitions, costs/cooldowns | `MovementState {id, time, grounded, speed}` | MOV-03 |
| 1.4 Air & jump | Jump buffering, coyote time, air accel, landing | part of snapshot | MOV-04 |
| 1.5 Sprint models | Sprint / tactical sprint decision and behaviour | state + speed multiplier | MOV-05 |
| 1.6 Slide | Entry, curve, cancel, cooldown, slope, slide-jump | state + `slidePhase` | MOV-06 |
| 1.7 Momentum | Strafe accel, turn penalty, momentum retention | tuning data only | MOV-07 |
| 1.8 Camera & presentation | FOV, camera states, collision, FP body, recoil hook | `Camera:apply(kick)` | MOV-08 |
| 1.9 Replication & validation | State sync, interpolation, exploit envelope | `MovementSnapshot` | MOV-09, MOV-10 |
| 1.10 Tuning & diagnostics | Data-driven curves, live tuning, debug overlay | `MovementTuning` table | MOV-11, MOV-12, MOV-13 |

**Movement must publish, not own:** accuracy modifiers, camera recoil application, map affordance requirements. It *consumes* input and geometry; it *produces* a state snapshot that combat, UI, animation and maps read.

---

## W2 · COMBAT
*Gameplay role:* converts movement skill into kills. Must feel instant on the client and be unforgeable on the server.
*Owner:* **P2** (with P1 review on anything touching camera, input, crosshair, HUD).

| Subsystem | Purpose | Interface | Tasks |
|---|---|---|---|
| 2.1 Weapon data | Single source for all weapon parameters | `WeaponDefinition` | CMB-02 |
| 2.2 Firing pipeline | Intent → validation → resolution → feedback | `FireRequest` / `ShotResult` | CMB-01, CMB-03, CMB-14 |
| 2.3 Hit detection & damage | Authoritative hit resolution, hitboxes, falloff | `DamageEvent` | CMB-04, CMB-05 |
| 2.4 Recoil / spread / ADS | The "feel" layer, data-driven | `WeaponRuntimeState` | CMB-06, CMB-07, CMB-08 |
| 2.5 Handling | Reload, ammo, equip, switch, fire modes | `WeaponRuntimeState` | CMB-09, CMB-10, CMB-11 |
| 2.6 Feedback | Hitmarker, tracers, impact, audio hooks | events for UI | CMB-12 |
| 2.7 Player state | Health, death, respawn hooks | `PlayerCombatState` | CMB-13 |
| 2.8 Netcode depth | Lag compensation, RTT tolerance | history buffer | CMB-18 |
| 2.9 Content | 3 platform weapons + viewmodel | definitions + assets | CMB-15, CMB-16, CMB-17, CMB-19 |

**Hard rule `[P]`:** the crosshair, the spread table and the server hit cone must read from the **same** tuning data. Any divergence is a bug, not a tuning issue.

---

## W3 · UI / UX
*Gameplay role:* makes state legible under pressure. Bad HUD hides good mechanics.
*Owner:* **P1**.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 3.1 Foundation | Design tokens, layout scale, safe areas, device scaling | UI-01 |
| 3.2 HUD | Health, ammo, weapon, match state, respawn | UI-02, UI-06 |
| 3.3 Aim & feedback | Dynamic crosshair, hitmarker, damage direction | UI-03, UI-04 |
| 3.4 Social/state | Kill feed, scoreboard, results | UI-05, UI-10 |
| 3.5 Shell | Menus, navigation, settings, keybinds | UI-07, UI-08, UI-09 |
| 3.6 Guidance | Notifications, unlocks, onboarding, accessibility | UI-11, UI-12 |

**Contract `[P]`:** UI never computes gameplay values. It renders events and subscribes to state containers. If the HUD needs a number, that number comes from a service.

---

## W4 · PROGRESSION
*Gameplay role:* the reason to queue again *after* the core loop is good. Never a substitute for it.
*Owner:* **P1** (data, persistence, UX) with **P2** owning weapon unlock values and balance impact.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 4.1 Profile schema | Versioned player data model | PRG-01 |
| 4.2 Persistence | Durable, session-safe, migratable storage | PRG-02 |
| 4.3 Stats | Match/weapon statistics that feed balance | PRG-03 |
| 4.4 Weapon progression | XP → attachments, mastery | PRG-04, PRG-06 |
| 4.5 Loadouts | Saved builds, equip rules | PRG-05, WPN-04 |
| 4.6 Meta progression | Account level, cosmetics ownership | PRG-07 |
| 4.7 Integrity | Anti-farming, exploit-safe rewards | PRG-08 |

**MVP boundary `[P]`:** persistence + stats + weapon XP only. Cosmetics inventory and account levels are Phase 4.

---

## W5 · MAPS
*Gameplay role:* the stage that either amplifies or nullifies movement and gunplay.
*Owner:* **P2**, with P1 as required reviewer for movement affordances.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 5.1 Design spec | Metrics: sightlines, widths, heights, route timing | MAP-01 |
| 5.2 Greybox kit | Reusable modular blocks, consistent scale | MAP-02 |
| 5.3 Movement test room | The Phase 1 laboratory | MAP-03 |
| 5.4 Arena 01 | First real TDM map | MAP-04, MAP-08 |
| 5.5 Spawns | Spawn zones, selection scoring, protection | MAP-05 |
| 5.6 Audit | Sightline/cover/route verification tooling | MAP-06 |
| 5.7 Performance | Budgets, streaming, part count | MAP-07 |
| 5.8 Pool | Additional arenas and rotation | MAP-09, MAP-10 |

**Design rule `[C]`:** readable silhouettes and sightlines, close- and mid-range routes, deliberate verticality, safe spawn logic, no maze clutter. Greybox before art, always.

---

## W6 · BALANCE
*Gameplay role:* keeps skill expression intact and prevents "one build wins".
*Owner:* **P2**, final TTK/damage approval joint with P1 `[C]`.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 6.1 TTK model | Target fight durations by range band | BAL-01 |
| 6.2 Weapon roles | Distinct jobs, effective ranges | BAL-02 |
| 6.3 Movement↔accuracy | The cost of moving fast | BAL-03 |
| 6.4 Telemetry thresholds | Measurable "this is broken" definitions | BAL-04 |
| 6.5 Attachments | Sidegrade budget and validation | BAL-05, WPN-02 |
| 6.6 Spawn balance | Fairness of engagement starts | BAL-06 |
| 6.7 Process | Versioned tuning, patch cadence | BAL-07 |
| 6.8 Competitive integrity | Input parity, FOV, hitbox policy | BAL-08 |

**Method `[C]`:** balance changes are proposed from recorded playtests and telemetry, not from feel alone.

---

## W7 · MODES & MATCH FLOW
*Gameplay role:* turns a sandbox into a game with a beginning, middle and end.
*Owner:* **P2** `[P]` — server-side, tightly coupled to spawns/score; P1 owns the matching UI surfaces. (Board lists modes as shared design; the *implementation* still needs one owner.)

| Subsystem | Purpose | Tasks |
|---|---|---|
| 7.1 Match lifecycle | Waiting → live → ending → results | MOD-01 |
| 7.2 Teams | Assignment, auto-balance | MOD-02 |
| 7.3 Rules | TDM scoring, win conditions | MOD-03, MOD-08 |
| 7.4 Respawn | Timer, spawn choice, protection | MOD-04 |
| 7.5 Session edges | Join/leave mid-match | MOD-05 |
| 7.6 Queue | MVP single-server, later teleport queue | MOD-06 |
| 7.7 Results | End-of-match summary | MOD-07 |

---

## W8 · QA, TELEMETRY & PLAYTEST
*Gameplay role:* the only mechanism that turns opinions into decisions.
*Owner:* **P1** for process/security, **P2** for telemetry infrastructure `[P]`.

| Subsystem | Purpose | Tasks |
|---|---|---|
| 8.1 Playtest protocol | Script, log template, metrics definitions | QA-01 |
| 8.2 Telemetry | Client/server event pipeline | QA-02, BAL-04 |
| 8.3 Automated checks | Smoke tests, static analysis | QA-03 |
| 8.4 Network testing | Latency/region matrix | QA-04, NET-02 |
| 8.5 Performance | Budgets and profiling procedure | QA-05 |
| 8.6 Defect process | Severity, triage, regression | QA-06 |
| 8.7 Security | Exploit review checklist | QA-07 |

---

## Cross-cutting workstreams map

```
W0 PLATFORM ──┬── W1 MOVEMENT ──┬── W6 BALANCE
              ├── W2 COMBAT  ───┤
              ├── W3 UI/UX ─────┘
              ├── W4 PROGRESSION
              ├── W5 MAPS
              ├── W7 MODES
              └── W8 QA/TELEMETRY
```

W0 is a hard dependency for everything. W1 is a hard dependency for W2, W5, W6. W2 is a hard dependency for W4 (weapon XP), W6 and W7. Nothing in W3 can ship before the service it renders exists — that is why UI work is deliberately late and thin in early phases.
