# 01 — PROJECT AUDIT
**Project:** Movement FPS · **Platform:** Roblox · **Date:** 2026-12-04
**Mode:** read-only analysis. Nothing was changed in Miro, GitHub, or game code.

---

## 0. Source integrity

| Item | Status |
|---|---|
| Miro MCP server | **Not connected.** `MCP server not found: miro`; no `miro` tool namespace exists. |
| Miro board read | **Not read live.** Board content reconstructed from the attached export: `Movement FPS — Concept & Roadmap.pdf`. |
| PDF structure | 12 pages, ~11 content sections, image-only export (no text layer, no comments, no votes, no hidden frames, no card timestamps). |
| Codebase | `/Users/vxiii/game` is empty. No git repository, no Rojo project, no assets. **Greenfield.** |
| Consequence | This audit reflects the board *as exported*, not the live board. Cards added/edited after the export are invisible to me. Re-validate §4 before Phase 1. |

Sections identified in the export (numbering inferred from the directive's references to 08/10/11):

1. Concept, target player, positioning, 3 pillars — *"Product thesis"*
2. Open decisions — *platform/input, match format, movement details, weapon/TTK, art, business model*
3. Core loop, first mode, match feel, map principles — *"Player loop"*
4. Movement model *"Direction D"*, gunplay model, technical must-haves
5. Weapons roster, attachments, loadouts, mastery, fairness, monetization
6. Roadmap Phase 0–6 + gates-not-dates rule
7. Post-launch: launch baseline, ranked gate, meta rotation, events, seasons
8. Team, ownership split, first work cycle *(= 08 / 11)*
9. Risks, validation with players, metrics, stop/redesign triggers
10. AI development, repo rules, Roblox pipeline, task DoD *(= 10)*
11. Delivery flow: idea → TZ → AI branch → diff review → Studio test → merge

---

## 1. What is already decided `[C]` — confirmed by the board

**Product**
- Competitive, movement-first Roblox FPS. Differentiator = movement feel + tracking gunplay + mechanical mastery. Not a Warzone clone.
- Primary audience: PC FPS players who like close-range fights, aggressive movement, light weapons, loadout tuning. Other inputs must be tested, not ignored.
- Three pillars: **Movement** (momentum, slide transitions, air control, directional changes), **Gunplay** (predictable weapons, reliable hit registration, readable feedback, TTK that leaves room for tracking and counterplay), **Progression** (gunsmith, loadouts, weapon XP, mastery camos, operator cosmetics — never statistical superiority for money).
- Explicit non-goals for the first playable: Battle Royale, open world, hero abilities, extraction, huge arsenal, ranked ladder, full seasonal operation.

**Movement**
- Direction D: Warzone-like flow + tracking-heavy strafing.
- Candidates, none locked: sprint / tactical sprint, slide with controllable recovery, jump, air steering, fast directional transitions.
- No wall-run by default.
- Anti-spam must use costs, recovery windows and momentum rules — not arbitrary animation locks. Readable for both players; preserve counterplay.

**Combat**
- Gunplay: light SMGs + mobile ARs, learnable recoil, predictable spread/ADS, responsive shots.
- Roster starts at 3 platforms: mobile SMG, versatile AR, sidearm — each with a distinct role, recoil identity, effective range and movement interaction.
- Attachments are **sidegrades** with real trade-offs; stock builds stay viable.
- No paid damage / recoil / mobility / progression advantage. Cosmetics must not hide hitboxes or silhouettes.

**Modes**
- First mode: **TDM**, to isolate combat, respawn flow and pacing from objective design.
- Match feel: short downtime, fast re-engagement, clear spawn logic, compact maps, multiple routes. Team size / score / length deliberately open.
- Later modes only after the first mode has stable pacing and population supports it.

**Process**
- Two owners; every concrete task has exactly one owner; the second person reviews and tests.
- Owner owns the result end-to-end: concept → TZ → AI implementation → review → Studio test → iterations.
- AI works on its own branch; nothing merges without owner approval. No direct pushes to `main`, no auto-publish, no secrets to AI.
- Gates, not dates. If movement or hit registration is weak, stop feature work.
- Evidence before claims: playtest log with build, device/input, ping, scenario, observation, severity, decision.

---

## 2. What is NOT defined `[OQ]` — blocking or near-blocking

**Architecture (blocking Phase 1)**
1. **Character controller model.** No decision between (a) Humanoid + custom impulse forces, (b) Humanoid in `Physics` state + custom motor, (c) non-Humanoid custom rig. Direction D (momentum, slide, air control) cannot be built correctly on `Humanoid.WalkSpeed` alone.
2. **Movement network model.** Board says "server authority" *and* "responsive client" without a reconciliation strategy. Roblox defaults to client network ownership of characters, which is cheap but exploitable.
3. **Hit detection model.** Client-side raycast with server re-validation, server-side raycast with tolerance, or lag-compensated history. Board requires "reliable hit registration" but not the method.
4. **Remote/transport budget.** Tick rates, `RemoteEvent` vs `UnreliableRemoteEvent`, per-player message budgets.
5. **Persistence stack.** DataStore wrapper, session locking, schema migrations — undefined.
6. **UI stack.** No UI framework decision (plain Luau vs Fusion/React-style). Affects every menu, HUD element and iteration cost.

**Numbers (blocking balance)**
7. No target TTK, no weapon damage values, no movement speeds, no map dimensions, no server perf budgets. The board correctly defers these to testing, but Phase 1/2 exit criteria are unmeasurable without *initial hypotheses* written down.

**Ownership gaps (blocking process)**
8. **Platform/foundation work** (repo, Rojo, CI, core framework, remote layer) is owned by nobody.
9. **Netcode & validation** is a cross-cutting concern split implicitly between movement and combat, with no shared contract owner.
10. **Audio** is named in art direction but has no owner.
11. **QA / telemetry / playtest logistics** has principles on the board but no owner.
12. **Build, publish and release approval** (Roblox group, credentials, who presses publish) is unassigned.
13. **Monetization/compliance and moderation** — correctly deferred, but will need an owner before Phase 5.

**Design**
14. First-person vs third-person presentation, viewmodel policy, and how body readability is achieved in 1P.
15. Whether tactical sprint exists (it changes map scale, TTK windows and input count).
16. Slide rules: cancel, cooldown, firing while sliding, slide-jump momentum, slope behaviour.
17. Aim assist for gamepad/touch — directly conflicts with "tracking matters" unless bounded.
18. Whether attachments stay pure sidegrades in practice; if yes, ranked standardised loadouts may be unnecessary.

---

## 3. Contradictions and tensions `[C]` vs `[C]`

| # | Tension | Why it matters | Resolution path |
|---|---|---|---|
| T1 | "Server authority" + "client responsiveness" | Without a stated netcode model, movement and hit registration will be built on incompatible assumptions in Phase 1 and Phase 2. | ADR-002 in Phase 0, signed by both owners. |
| T2 | Player loop says "win fights / play objective", but the first mode is TDM | Objective language leaks into mode design and UI (score bars, capture UI) that TDM does not need. | Treat "objective" as a future-mode hook only; MVP = TDM. |
| T3 | "No movement feature is locked until tested" vs Phase 1 exit "movement feels good" | Without a fixed candidate list and a decision rule, Phase 1 never ends. | Freeze a candidate set at Phase 0 exit, define keep/cut rule per mechanic (see MOV-13). |
| T4 | Phase 1 exit requires "repeated 1v1 tests", but no weapon exists until Phase 2 | Either the gate is movement-only (fine, but must be stated) or a test weapon stub is needed. | Movement-only gate + a hitscan debug stub as a spike, not a feature. |
| T5 | Progression grants attachments; ranked "normalises access" | If attachments are true sidegrades, normalisation is cosmetic; if not, progression is pay-to-win by another name. | Decide the sidegrade budget in Phase 3 and validate statistically (WPN-02). |
| T6 | "PC-first primary" + "other inputs must be tested, not ignored" | Input policy drives matchmaking, aim assist, UI scale and netcode fairness. Left open, it becomes a Phase 4 crisis. | Decide at Phase 0 exit: supported / tested-only / unsupported per device. |
| T7 | "Hit registration and anti-cheat are core quality, not polish" vs no tasks/budget for them | They are the most underestimated work in Roblox FPS. Unbudgeted, they slip into "polish" and never happen. | Dedicated tasks: NET-03, MOV-10, CMB-14, with gate criteria. |
| T8 | Art direction mentions "audio identity"; no audio owner | Audio carries 50% of gunplay feel (shot, hit, reload, footstep). No owner = no audio until too late. | Assign in Phase 0 (see OQ-14). |

---

## 4. Current state assessment

**Strong**
- The concept is unusually disciplined for a 2-person team: explicit non-goals, sidegrade fairness rule, gates instead of dates, a written stop/redesign trigger, and a risk list that already names the real failure modes.
- The ownership split is system-based, not interest-based, which is the correct axis.
- "Evidence before claims" and playtest-log discipline are exactly what a two-person team needs to avoid arguing from vibes.

**Weak**
- Zero architecture decisions. Everything downstream (movement, hit registration, UI, data) is currently a set of intentions.
- The roadmap has phases but no **entry criteria**, no deliverable list per phase, and no estimate of effort. Phase 1 "movement feels good" is not falsifiable as written.
- The most expensive risks (latency feel, hit registration, exploit resistance) appear as principles but not as work items.
- No definition of "prototype complete", no MVP scope cap, no CCU/population assumption.

**Verdict:** the concept is ready to be built; the *plan* is not. This document set converts it into an executable structure without changing the concept or the ownership split.

---

## 5. Top critical questions before implementation

1. Character controller architecture (Humanoid+Physics vs custom rig) — ADR-001.
2. Netcode model (trusted-client + server validation vs server simulation + prediction) — ADR-002.
3. Hit detection + lag compensation policy for MVP.
4. Input policy: PC-first only, or PC + gamepad supported at MVP.
5. MVP scope cap: 3 weapons / 1–2 maps / 1 mode / no monetization.
6. Time commitment per week per person (drives every estimate).
7. Who owns the Roblox group, publish rights and release approval.
8. Audio ownership.
