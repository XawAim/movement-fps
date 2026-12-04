# 03a — BACKLOG DETAIL: PHASE 0–1
Detailed, hand-off-ready cards. Phase 0 = foundation, Phase 1 = movement prototype.
Numbers marked `[P]` are **initial hypotheses for tuning**, not decisions.

---

# PHASE 0 — FOUNDATION & DE-RISKING

## `PLT-01` · Repository, Rojo project, folder skeleton
**Owner** P1 · **Critical** · Phase 0 · **M** · **Depends** — · **Affects** all

**Objective.** Give both devs and all AI agents one canonical project layout so no module is ever created in an ambiguous place.
**Scope.**
- Git repo (private), `main` protected, `dev` integration branch.
- `default.project.json` mapping: `src/shared` → ReplicatedStorage, `src/server` → ServerScriptService, `src/client` → StarterPlayerScripts, `src/ui` → StarterGui, `assets/` → workspace assets.
- Folders: `docs/`, `docs/contracts/`, `tests/`, `.github/workflows/`, `tools/`.
- `.luaurc` with `--!strict` default, path aliases.
- `README.md`: how to clone, install Rojo, sync, run.
**Technical requirements.** Rojo 7+, no binary models committed except approved `.rbxm` under `assets/`; every script in `src/`; `Workspace` content generated or in `assets`, never hand-edited only in Studio without export.
**Acceptance.**
- [ ] `rojo build -o build/dev.rbxlx` produces a place from a clean clone.
- [ ] A second dev reaches a synced Studio session in <10 min using only `README.md`.
- [ ] No script exists outside `src/`.
**Testing.** Auto: build in CI. Studio: open built place, press Play, no errors.
**Risks.** Rojo path drift; Studio-created scripts lost on sync. **AI notes.** Do not create gameplay modules here — structure only. Ask before adding any binary asset.

## `PLT-02` · Conventions, lint/format, CI pipeline
**Owner** P1 · **Critical** · Phase 0 · **S** · **Depends** PLT-01 · **Affects** all

**Objective.** Make "does it work" checkable without a human reading every diff.
**Scope.** `selene.toml`, `stylua.toml`, `luau-lsp` config; CI job on PR: stylua `--check`, selene, luau-analyze, Lune/TestEZ unit tests on pure modules, `rojo build`; branch protection requiring green checks.
**Technical.** CI must not upload secrets or publish; build artifact retained 7 days. Unit tests only for pure Luau (no `game` API) at this stage.
**Acceptance.**
- [ ] A PR with a syntax error fails CI.
- [ ] A PR with a style violation fails CI.
- [ ] Green PR can merge into `dev`; `main` requires a second approval.
**Testing.** Auto only. **Risks.** CI flakiness erodes trust — keep the pipeline under 3 minutes.
**AI notes.** Never modify workflow files to "make the build pass" without stating why in the PR body.

## `PLT-03` · Core framework: bootstrap, services, config, logging
**Owner** P1 · **Critical** · Phase 0 · **M** · **Depends** PLT-01 · **Affects** all

**Objective.** A single, boring, predictable runtime so systems register instead of requiring each other directly.
**Scope.**
- One server bootstrap and one client bootstrap; ordered service init with declared priorities.
- `ServiceRegistry` with typed `Get(name)`; services expose `Init()` / `Start()`.
- `Config` loader: typed tables from `ReplicatedStorage/Config`, validated at boot, fails loudly with the offending key.
- `Logger`: levels, tags, rate-limited warnings; client logs forwarded to server only in dev.
**Technical.** No third-party DI framework. No `require` cycles. Boot must fail fast with a readable stack, not silently continue.
**Acceptance.**
- [ ] Adding a new service requires touching exactly one registration file.
- [ ] A malformed config produces a single descriptive error naming the key and service.
- [ ] Boot time < 200 ms server-side on an empty place.
**Testing.** Auto: unit tests for registry ordering and config validation. Studio: remove a config key, confirm the expected error.
**Risks.** Over-engineering. Cap the framework at ~400 lines total.
**AI notes.** Do not introduce a framework with its own conventions. Plain Luau modules only.

## `PLT-04` · Remote contract layer + rate limiting
**Owner** P1 · **Critical** · Phase 0 · **M** · **Depends** PLT-03 · **Affects** MOV, CMB, MOD, UI

**Objective.** Every client→server message is declared, validated and budgeted in one place — the main defence against both cheating and spaghetti.
**Scope.** Declarative table: `name`, direction, payload schema, rate limit (token bucket), reliability (`RemoteEvent` / `UnreliableRemoteEvent`), handler. Server auto-creates remotes; client gets a typed accessor. Invalid payloads are dropped and counted, never trusted.
**Technical.** No `Instance.new("RemoteEvent")` outside this module. High-frequency state (movement snapshots) must use unreliable transport. Per-player counters exposed for telemetry.
**Acceptance.**
- [ ] A payload with a wrong type is rejected; the player is not kicked on first offence.
- [ ] Exceeding a declared rate is throttled, not crashed.
- [ ] `grep` finds zero remote creation outside the layer.
**Testing.** Auto: schema unit tests. Studio: fire a malformed payload from the command bar, confirm rejection + counter increment.
**Risks.** Schema overhead on hot paths — keep movement/combat payloads as flat arrays or structs, not deep tables.
**AI notes.** Any new remote must be added to the declaration table and documented in `docs/contracts/remotes.md`.

## `PLT-05` · AI workflow kit
**Owner** P1 · **High** · Phase 0 · **S** · **Depends** PLT-01 · **Affects** process

**Objective.** Make every AI agent productive in the first 5 minutes and unable to silently break ownership rules.
**Scope.** `AGENTS.md` (module map, owner per folder, forbidden files, commit/PR rules, test commands); `docs/task-template.md`; PR checklist (scope, tests run, manual steps, risks); prompts for "implement", "review", "port".
**Technical.** State explicitly: no edits to `main`, no new remotes outside PLT-04, no gameplay constants outside config modules, no touching the other owner's folders without review.
**Acceptance.**
- [ ] A fresh agent session can answer "where does movement code live and who owns it" from `AGENTS.md` alone.
- [ ] The PR template forces an explicit list of manual Studio steps.
**Testing.** Dry-run: hand a small task to an agent using only the kit; measure wrong-file edits (target: zero).
**Risks.** Stale docs — update in the same PR that changes structure.
**AI notes.** Keep it short and imperative; long policy documents are ignored.

## `PLT-06` · Dev/test environment & multi-client procedure
**Owner** P2 · **High** · Phase 0 · **M** · **Depends** PLT-01 · **Affects** QA, NET

**Objective.** Ability to run two real clients against one server on demand — without it, nothing multiplayer can be validated.
**Scope.** Separate DEV experience from production; team access; documented 2-client local test (Studio "Play" with 2 players or two Studio instances + local server); device emulation presets; test account list; procedure for "test on live DEV server".
**Technical.** No production publishing from a dev account. DEV place uses the same Rojo build as CI.
**Acceptance.**
- [ ] Any dev can start a 1v1 local session in <5 min following the doc.
- [ ] A build can be published to DEV and joined by both owners.
**Testing.** Manual walkthrough by the *other* owner, not the author.
**Risks.** Roblox account/group permissions — resolve early.
**AI notes.** Documentation task; no gameplay code. Verify commands actually work before writing them down.

## `PLT-07` · Build & release pipeline
**Owner** P1 · **High** · Phase 0 · **S** · **Depends** PLT-02 · **Affects** all

**Objective.** Every playtest references an identifiable build, so feedback can be tied to a version.
**Scope.** `rojo build` → `build/<semver>+<buildno>.rbxlx`; git tag per release candidate; `CHANGELOG.md` entries; publish checklist (who publishes, to which place, rollback build id); build id shown in-game on the dev overlay.
**Acceptance.**
- [ ] Every playtest log entry can name a build id that exists as a tag.
- [ ] Rollback to the previous build is a documented 10-minute action.
**Testing.** Manual: publish, verify build id in HUD/debug overlay.
**Risks.** Publishing is irreversible-ish; require two-person approval for production.

## `PLT-08` · Shared contracts pack
**Owner** P1 (author) · **Critical** · Phase 0 · **M** · **Depends** PLT-04 · **Affects** MOV, CMB, UI, MOD, MAP

**Objective.** Freeze the shapes that cross ownership boundaries before either side builds against them.
**Scope.** Versioned, documented contracts in `docs/contracts/`:
1. `MovementSnapshot` — state id, state time, position, velocity, grounded, speed, flags.
2. `FireRequest` / `ShotResult` — weapon id, shot seq, origin, direction, client time, ADS state, hit result.
3. `DamageEvent` — attacker, victim, weapon, amount, hitbox, distance, server time.
4. `WeaponDefinition` v1 — the full data schema.
5. `MapMetadata` — bounds, spawn sets, supported modes, perf budget.
6. `MatchState` — phase, time remaining, scores.
**Technical.** Each contract has a version field and a "change requires both owners" note. Contracts are data shapes only — no logic.
**Acceptance.**
- [ ] Both owners sign off in the doc.
- [ ] Each contract has at least one consumer and one producer named.
**Testing.** Review only. **Risks.** Contracts that are too rich become a second architecture — keep v1 minimal.
**AI notes.** Implement as Luau types + runtime validators. Do not implement the systems themselves.

## `PLT-09` · ADR-001: character controller architecture
**Owner** P1 · **Critical** · Phase 0 · **S** · **Depends** — · **Affects** MOV, CMB, NET, MAP

**Objective.** Decide *how* the character moves before writing movement code. This is the single most expensive decision to reverse.
**Scope.** Written ADR comparing:
- **A. Humanoid + impulse forces** (`LinearVelocity`/`VectorForce`, `WalkSpeed` retained). Cheapest, best Roblox compatibility, weakest momentum control.
- **B. Humanoid in `Physics` state + custom motor** (default movement disabled, own velocity integration, Humanoid kept for health/animation/tools). Medium effort, full velocity control, keeps Roblox character ecosystem.
- **C. Non-Humanoid rig + custom controller.** Maximum control, loses Humanoid states/tools/accessories conventions, highest effort.
Evaluation criteria: feel ceiling for momentum/slide/air control, effort for 2 devs, exploit surface, animation/tool compatibility, migration cost if wrong.
**Acceptance.**
- [ ] ADR states the decision, the rejected options, and the trigger that would force revisiting it.
- [ ] P2 signs off (it determines hit registration and animation).
**Testing.** Review; optionally a 1-day spike of option B in an isolated place.
**Risks.** Choosing A for speed and hitting a feel ceiling in Phase 2.
**AI notes.** Research + write the ADR; do not implement the controller in this task.

---

## `NET-01` · ADR-002: network model
**Owner** P1 · **Critical** · Phase 0 · **S** · **Depends** PLT-09 · **Affects** MOV, CMB, MOD

**Objective.** Reconcile "server authority" with "responsive client" into one implementable model.
**Scope.** ADR covering: who owns character physics; what the client predicts; what the server validates; correction policy (hard snap vs smooth); snapshot rates; latency budget table (0–50 / 50–120 / 120–250 ms expected behaviour); what is explicitly accepted as risk under Roblox constraints.
**Technical.** Must state the position on: teleport/speed validation, hit registration timing, and whether lag compensation exists in MVP or Phase 3.
**Acceptance.**
- [ ] A developer can implement MOV-09 and CMB-03 from this document without further design input.
- [ ] Latency budget table exists with concrete pass/fail behaviour.
**Risks.** A "best of both worlds" document that decides nothing. Force a single recommendation.
**AI notes.** Recommend, don't enumerate.

## `NET-02` · Latency / loss measurement harness
**Owner** P2 · **High** · Phase 0 · **M** · **Depends** PLT-06 · **Affects** QA, MOV, CMB

**Objective.** Make latency a measured number, not a feeling.
**Scope.** Client→server ping sampling; server tick and replication timing counters; dev-only artificial delay/jitter injection at the remote layer (flag-gated, never in production); scenario matrix (0/80/150/250 ms, 0/2/5% loss); exportable CSV/log.
**Acceptance.**
- [ ] RTT and jitter are visible in the debug overlay.
- [ ] A test session produces a log with timestamps, RTT samples and correction events.
**Testing.** Studio (local server) + DEV server from two networks if possible.
**Risks.** Simulated delay that does not resemble Roblox's real replication — validate against a real remote session.
**AI notes.** Debug tooling only; no gameplay behaviour changes.

## `MOV-01` · Input abstraction & bindings
**Owner** P1 · **Critical** · Phase 0 · **M** · **Depends** PLT-03 · **Affects** MOV, CMB, UI

**Objective.** Gameplay requests *actions* ("jump", "slide"), never keys — so PC, gamepad, touch and rebinding are one system.
**Scope.** Action map (move axes, look delta, jump, slide, sprint, tactical sprint, fire, ADS, reload, switch, scoreboard); device detection; default bindings per device; input buffering (100–150 ms window) for jump/slide/sprint; sensitivity model with FOV scaling; rebinding API for UI-09.
**Technical.** Use `ContextActionService`/`UserInputService` behind the abstraction. No gameplay logic. No hard-coded `Enum.KeyCode` outside the default binding table. Gamepad deadzone and touch layout hooks included, even if untested.
**Acceptance.**
- [ ] Movement code contains zero key references.
- [ ] A buffered jump fired 100 ms before landing still executes.
- [ ] Rebinding a key at runtime changes behaviour without a restart.
**Testing.** Studio with keyboard + emulated gamepad. Multiplayer: verify buffering under 100 ms RTT.
**Risks.** Input on touch needs a completely different presentation — do not promise mobile at MVP.
**AI notes.** Keep the action list closed; adding an action requires updating the contract doc.

## `MAP-01` · Map design spec & movement metrics sheet
**Owner** P2 (P1 review) · **Critical** · Phase 0 · **S** · **Depends** MOV tuning draft · **Affects** MAP, MOV, BAL

**Objective.** Give level design measurable rules derived from actual movement values, so maps don't have to be rebuilt after tuning.
**Scope.** Metrics sheet: walk/sprint/slide speeds, jump height and distance, slide length, step height, max slope, player collision size, camera height; corridor widths (min 6 / ideal 10–14 studs), cover heights (low/high relative to camera), max sightline (80–120 studs), verticality increments, route timing targets, spawn-to-spawn LOS prohibition.
**Technical.** Every number marked either `[C]` or `[P: depends on MOV-11]` and re-validated after Phase 1 tuning.
**Acceptance.**
- [ ] A greybox blocked out strictly by the sheet produces no "unreachable" or "stuck" spots in a movement test.
- [ ] Sheet is versioned and referenced by MAP-04 review.
**Risks.** Metrics frozen too early; treat v1 as a hypothesis with a mandatory refresh at Phase 1 exit.

## `MAP-02` · Greybox kit & dev materials
**Owner** P2 · **High** · Phase 0 · **M** · **Depends** MAP-01 · **Affects** MAP, MOV

**Objective.** Fast, consistent blockouts that are never mistaken for art.
**Scope.** Grid-snapped modules (4/8/16 studs), ramps 15°/30°/45°, ledges for slides, cover pieces in 3 heights, stairs vs steps, flat dev materials with visible scale, spawn pad, distance markers, checkpoint strips.
**Acceptance.**
- [ ] A 100×100 stud arena can be blocked out in <2 hours.
- [ ] Modules snap without gaps at 4-stud grid.
**Testing.** Studio visual + walkthrough with movement enabled.
**Risks.** Kit becomes an art project. Timebox.

## `MAP-03` · Movement test room
**Owner** P2 · **Critical** · Phase 0 · **S** · **Depends** MAP-02 · **Affects** MOV, QA

**Objective.** A repeatable laboratory that turns "feels good" into comparable measurements.
**Scope.** 200-stud straight run with 10-stud markers (top speed, stop distance); slalom for turn penalty; jump gaps at 0.8×/1.0×/1.2× max jump distance; slopes 15/30/45; slide lanes with exit markers; ledge heights 2/4/6 studs; stairs and single steps; two spawn pads; open skybox, flat lighting.
**Acceptance.**
- [ ] Every Phase 1 mechanic has a dedicated test lane.
- [ ] Distances are readable in-game without a plugin.
**Testing.** Manual walkthrough by P1.
**Risks.** Room too small for slide/jump tuning — minimum 200×200 studs.

## `QA-01` · Playtest protocol, log template, metrics definitions
**Owner** P1 · **High** · Phase 0 · **S** · **Depends** — · **Affects** all

**Objective.** Convert playtests into evidence instead of anecdotes.
**Scope.** Recruitment target (8–15 FPS players who understand movement shooters); observe-first script; log fields (build id, device/input, ping, scenario, observation, clip, severity, decision); metric definitions: rematch intent, session duration, time-to-first-fight, movement state usage, hit-registration complaints; separation of fact / hypothesis / opinion; consent for recording.
**Acceptance.**
- [ ] Two different observers fill the log for the same session and produce compatible entries.
- [ ] Every metric has a one-line definition and a collection method.
**Testing.** Dry run on the first internal session.
**Risks.** Metrics that cannot be collected — define only what the build can emit.

## `QA-06` · Bug triage & severity policy
**Owner** P1 · **Medium** · Phase 0 · **S** · **Depends** — · **Affects** all

**Objective.** Stop severity arguments and untriaged backlog rot.
**Scope.** Severity S1–S4 with examples (S1 = data loss, crash, exploitable duplication; S2 = blocks core loop or match completion; S3 = degraded but playable; S4 = cosmetic); labels; triage owner per area; "fix before next playtest" rule for S1/S2; regression note requirement.
**Acceptance.**
- [ ] Every open defect has a severity and an owner.
- [ ] S1 policy is written and agreed by both owners.

## `BAL-01` · TTK & damage target spec (v0)
**Owner** P2 · **Critical** · Phase 0 · **S** · **Depends** — · **Affects** CMB, BAL, MAP

**Objective.** An explicit starting hypothesis so Phase 2 has something to falsify.
**Scope.** Hypotheses `[P]`: AR TTK 450–650 ms at 15–30 studs; SMG 350–500 ms under 15 studs; sidearm 500–700 ms; headshot multiplier 1.5–2.0; max effective range AR 80 studs, SMG 40, sidearm 60; desired fights-per-life 3–5. Derived damage per shot at 600 RPM = 10–14. Include the formula so numbers stay consistent, and the measurement definition of TTK (first shot → death, server time).
**Acceptance.**
- [ ] All weapon numbers in CMB-15/16/17 are derived from this sheet.
- [ ] Playtest data can confirm or reject each hypothesis.
**Risks.** Treating v0 as final. Mark every number as a hypothesis in the file header.

---

# PHASE 1 — MOVEMENT PROTOTYPE

## `MOV-02` · Motor v0: ground acceleration, friction, velocity integration
**Owner** P1 · **Critical** · Phase 1 · **L** · **Depends** PLT-09, MOV-01 · **Affects** MOV, CMB, MAP

**Objective.** Replace Roblox default locomotion with a controllable velocity model that supports momentum.
**Scope.** Fixed-step integration (accumulator, 60 Hz substeps) decoupled from render FPS; ground acceleration curve by speed ratio; friction/deceleration; slope projection; step-up handling; per-state speed caps; camera-relative movement basis.
**Technical.** Per ADR-001 (expected: Humanoid in `Physics` state + custom motor). No `Humanoid.WalkSpeed` for horizontal control. All constants from `MovementTuning`. Velocity applied via `LinearVelocity` or direct assembly velocity with network ownership handled per NET-01.
**Acceptance.**
- [ ] Top speed within ±2% of configured value on a 200-stud run.
- [ ] Stop distance within ±5% of configured value.
- [ ] Trajectory is identical at 30/60/144 FPS for the same scripted input (deviation <0.5 stud over 3 s).
- [ ] No character jitter on 15°/30° slopes; no falling through 45° ramps.
**Testing.** Auto: scripted input replay comparing trajectories across frame rates. Studio: MAP-03 course. MP: two clients, verify no desync on slopes.
**Risks.** Frame-rate-dependent acceleration is the classic failure; the replay test is mandatory.
**AI notes.** Implement motor + unit tests only. Do not add slide/jump yet. Do not change `Humanoid` health/animation behaviour.

## `MOV-03` · Movement state machine + cost/cooldown system
**Owner** P1 · **Critical** · Phase 1 · **M** · **Depends** MOV-02 · **Affects** MOV, CMB, UI, NET

**Objective.** One authority for "what is the player doing", consumed by combat accuracy, animation, UI and validation.
**Scope.** States: `Idle`, `Walk`, `Sprint`, `TacticalSprint`, `Slide`, `Jump`, `Air`, `Land`, `Dead`, `Seated`. Enter/exit guards, priorities, min/max duration, cooldowns (slide, tactical sprint re-entry), transition table; `changed` signal; serializable `MovementSnapshot`.
**Technical.** Transitions are data, not nested `if`s. Illegal transitions rejected and logged in dev. No transition may depend on frame rate.
**Acceptance.**
- [ ] Full transition matrix test passes (every state pair, legal and illegal).
- [ ] `Slide` cannot be re-entered before cooldown.
- [ ] `MovementSnapshot` matches the PLT-08 contract byte-for-byte in field names.
**Testing.** Auto: matrix tests. Studio: debug overlay shows correct state under all inputs.
**Risks.** State explosion. Cap at the listed 10 states until Phase 3.

## `MOV-04` · Jump, coyote time, input buffer, air control, landing
**Owner** P1 · **Critical** · Phase 1 · **M** · **Depends** MOV-03 · **Affects** MOV, MAP, CMB

**Objective.** Jumps that feel precise and never eat input, with air control that is useful but not a movement exploit.
**Scope.** Jump height `[P]` 7.5 studs; jump buffer 120 ms; coyote time 100 ms; air acceleration factor `[P]` 0.30 of ground accel; air drag; reduced steering at high speed; landing recovery 80 ms (no movement lock, only acceleration penalty); no double jump; jump-cut on early release `[P]`.
**Acceptance.**
- [ ] Buffered jump within 120 ms of landing always fires.
- [ ] Jumping off a ledge within 100 ms still allows a jump.
- [ ] Max jump distance is stable within ±3% across frame rates.
- [ ] Holding a direction in air cannot exceed the configured horizontal cap.
**Testing.** Auto: buffer/coyote unit tests with synthetic timers. Studio: MAP-03 jump gaps at 0.8/1.0/1.2×. MP: jump height identical on both clients.
**Risks.** Coyote time makes ledge geometry forgiving in a way that breaks map intent — expose it in tuning and re-audit maps.

## `MOV-05` · Sprint & tactical sprint
**Owner** P1 · **High** · Phase 1 · **S** · **Depends** MOV-03 · **Affects** MOV, MAP, CMB, UI

**Objective.** Resolve the sprint model as a testable behaviour, not a debate.
**Scope.** Sprint `[P]` 22 studs/s (hold or toggle, configurable); tactical sprint `[P]` 25 studs/s with an explicit cost (re-entry delay after firing, wider turn radius, longer equip time); FOV kick hook for MOV-08; sprint state exposed to combat for accuracy and to UI for crosshair.
**Acceptance.**
- [ ] Sprint reachable and exitable within one input tick; no stuck state.
- [ ] Sprint speed, tactical speed and turn penalty come from tuning config.
- [ ] Combat can read `isSprinting` from the snapshot without querying movement internals.
**Testing.** Studio + 1v1. **Risks.** Tactical sprint may make maps feel small — validate in MAP-04. Decision recorded as `[C]` only after MOV-13.

## `MOV-06` · Slide system
**Owner** P1 · **High** · Phase 1 · **L** · **Depends** MOV-04, MOV-11 · **Affects** MOV, CMB, MAP, UI, BAL

**Objective.** A slide that creates a decision (commit vs cancel) instead of a spam button.
**Scope.** Entry: grounded, speed ≥ `[P]` 14; boost to `[P]` 24 decaying to 12 over 0.65 s; slope acceleration; cooldown `[P]` 0.8 s; exit by jump (retain `[P]` 80% momentum), crouch release, or hitting a wall; no slide in air; camera lowering; slide state exposed to accuracy and crosshair.
**Technical.** Curve-driven, not linear. Cooldown is a state-machine cost, not a timer in the input handler.
**Acceptance.**
- [ ] Slide cannot be re-entered before cooldown under any input sequence.
- [ ] Slide on 15° downhill accelerates measurably; on 15° uphill decays faster.
- [ ] Slide-jump preserves configured momentum within ±5%.
- [ ] Spam test (300 slide attempts in 60 s) produces exactly the allowed number of slides.
**Testing.** Auto: spam test with synthetic input. Studio: MAP-03 slide lanes. MP: slide distance identical on both clients at 100 ms RTT.
**Risks.** Slide + jump + slope can create unintended speed gain — add a total-speed envelope and test it.

## `MOV-07` · Momentum & directional transitions
**Owner** P1 · **High** · Phase 1 · **M** · **Depends** MOV-02 · **Affects** MOV, CMB, BAL

**Objective.** "Tracking-heavy strafing": fast, readable direction changes that reward timing and punish over-commitment.
**Scope.** Strafe acceleration, turn penalty above a speed threshold, direction-change cost, per-state speed caps, no air-strafe acceleration exploit (air steering limited to a cone), momentum retention rules across jump/slide/land.
**Acceptance.**
- [ ] Repeated A/D strafing cannot exceed the state speed cap.
- [ ] 180° turn at sprint loses a measurable amount of speed (configured, not accidental).
- [ ] Speed gain per input cycle is bounded and logged in the debug overlay.
**Testing.** Auto: input-pattern fuzzing for speed gain. Studio: slalom lane. MP: verify identical caps.
**Risks.** Quake-style air-strafe drift — decide explicitly; the board asks for tracking, not surfing.

## `MOV-08` · Camera & first-person presentation hooks
**Owner** P1 · **Critical** · Phase 1 · **M** · **Depends** PLT-03 · **Affects** MOV, CMB, UI

**Objective.** The camera is half of the movement feel and the entire aiming surface.
**Scope.** Base FOV `[P]` 80 (configurable), sprint FOV +5, slide camera drop and tilt, landing dip, camera collision, sensitivity with FOV scaling, recoil application API (called by CMB-06), viewmodel attach point (for CMB-19), toggleable head-bob (default off).
**Technical.** Camera effects must be driven by state + curves, not by hard-coded tweens per mechanic. No camera work inside combat code — combat requests a kick, camera applies it.
**Acceptance.**
- [ ] FOV transitions are smooth at 30 FPS.
- [ ] Camera never clips through walls in the test room.
- [ ] Combat can trigger a recoil kick through one documented call.
**Testing.** Studio: camera walkthrough in tight geometry. MP: verify FOV/sensitivity do not differ per client in a way that changes aim.
**Risks.** FOV changes affect perceived sensitivity and hit feeling — expose and document.

## `MOV-09` · Movement replication & client-server sync
**Owner** P1 · **Critical** · Phase 1 · **L** · **Depends** NET-01, MOV-03, NET-03 · **Affects** MOV, CMB, NET, QA

**Objective.** Movement that feels local but cannot be trivially forged.
**Scope.** Client sends `MovementSnapshot` at `[P]` 20 Hz on an unreliable remote; server maintains a 1 s position history (used later by lag compensation); remote players interpolate with a `[P]` 100 ms buffer; server correction policy per ADR-002 (smooth for small deltas, snap for large); correction events counted and logged.
**Acceptance.**
- [ ] Own client shows no rubber-banding at 80/150/250 ms simulated latency during normal play.
- [ ] Remote players move smoothly with no visible stutter at 150 ms.
- [ ] A forced teleport of 50 studs is corrected within 3 server ticks.
- [ ] Server history buffer covers ≥1 s at 20 Hz.
**Testing.** Auto: snapshot codec round-trip. Studio: artificial latency harness NET-02. MP: two clients on different networks.
**Risks.** Oversmoothing hides real desync; expose an interpolation toggle in the debug overlay.

## `MOV-10` · Movement exploit validation
**Owner** P1 · **Critical** · Phase 1 · **M** · **Depends** NET-03, MOV-09 · **Affects** MOV, NET, QA

**Objective.** Make the obvious cheats (speed, fly, teleport, slide spam) expensive without punishing legitimate high-skill movement.
**Scope.** Per-state speed envelope, acceleration envelope, vertical velocity envelope, teleport distance check, state legality (slide/jump cooldowns), violation score with decay, thresholds: log → correct → kick (kick only after repeated egregious violations).
**Technical.** Validation must use the same tuning constants as the client — no duplicated magic numbers. False positives are a release blocker.
**Acceptance.**
- [ ] A 10-minute legitimate session at 150 ms RTT produces zero violations.
- [ ] A scripted 2× speed hack is detected within 2 s.
- [ ] A teleport hack is corrected, not merely logged.
- [ ] Violation events are exported to telemetry with reason codes.
**Testing.** Auto: envelope unit tests. Studio: cheat scripts in the test place. MP: legitimate session soak test.
**Risks.** Over-tight envelopes will punish slide-jump momentum — tune envelopes from recorded legitimate sessions, not from theory.

## `MOV-11` · Movement tuning config + live-tune commands
**Owner** P1 · **High** · Phase 1 · **M** · **Depends** MOV-02 · **Affects** MOV, BAL, MAP

**Objective.** Tune movement in seconds during a session instead of editing code and restarting.
**Scope.** Single `MovementTuning` module: speeds, accelerations, friction, cooldowns, curve tables, camera values; named presets (`proto_v1`, `proto_v2`); dev command to change a value live and dump the resulting preset; validation on load (ranges, non-negative, required keys).
**Acceptance.**
- [ ] No movement constant exists outside `MovementTuning`.
- [ ] Changing slide duration live is visible within one second, no restart.
- [ ] An invalid value (negative friction) is rejected with a clear error.
**Testing.** Studio. **Risks.** Live tuning values drifting from committed presets — dump and commit after every session.

## `MOV-12` · Movement debug overlay & telemetry
**Owner** P1 · **Medium** · Phase 1 · **S** · **Depends** MOV-03 · **Affects** MOV, QA, BAL

**Objective.** See the state, not guess it.
**Scope.** Overlay: state, speed, velocity vector, grounded, cooldowns, jump buffer, corrections, FPS, ping, build id; counters for state usage and corrections; CSV export of a session.
**Acceptance.**
- [ ] Overlay toggles with one key and costs <1% frame time.
- [ ] Session export contains per-second state usage.
**Testing.** Studio + MP. **Risks.** Debug UI shipped to players — gate behind a dev flag.

## `MOV-13` · Feel tuning passes 1–3 (playtest-driven)
**Owner** P1 · **Critical** · Phase 1 · **L** · **Depends** MOV-04…MOV-12 · **Affects** MOV, MAP, BAL, CMB

**Objective.** Reach a defensible Phase 1 exit instead of an endless tuning loop.
**Scope.** Three passes, each: fixed build, ≥3 testers, 1v1 movement duels + test room, recorded observations, one tuning delta set, changelog entry. Per-mechanic decision rule: **keep** if ≥2/3 testers use it unprompted and no tester calls it unreadable; **cut** if it creates unavoidable damage or is never used; **iterate** otherwise (max 2 iterations, then decide).
**Acceptance.**
- [ ] Each pass has a written record with build id and decisions.
- [ ] Every candidate mechanic is marked keep / cut / defer with evidence.
- [ ] Movement metrics sheet (MAP-01) updated to the shipped values.
- [ ] Two consecutive passes with no change to the keep/cut set.
**Testing.** Real players, live server, at least one session above 100 ms RTT.
**Risks.** Tuning without a stopping rule — the decision rule above is the stopping rule.

## `NET-03` · Server validation primitives
**Owner** P1 · **Critical** · Phase 1 · **M** · **Depends** NET-01, PLT-03 · **Affects** MOV, CMB

**Objective.** One reusable library for "is this claim plausible", so movement and combat do not invent separate, inconsistent checks.
**Scope.** Token bucket, sliding-window rate counter, envelope check (max delta per interval, per axis), violation accumulator with decay, reason codes, dev logging; pure Luau where possible for unit testing.
**Acceptance.**
- [ ] Both MOV-10 and CMB-14 consume the same library.
- [ ] Envelope behaviour is unit-tested for boundary values.
- [ ] No allocation on the hot path (verified by a simple allocation counter in tests).
**Testing.** Auto unit tests + Studio. **Risks.** Over-general abstraction — keep it to four functions.

## `BAL-03` · Movement ↔ accuracy penalty table
**Owner** P2 · **High** · Phase 1 · **S** · **Depends** MOV-03, CMB-07 · **Affects** CMB, MOV, UI, BAL

**Objective.** Define the price of moving fast, in one table that combat, crosshair and server all read.
**Scope.** Spread multipliers per state (`Idle`, `Walk`, `Sprint`, `TacticalSprint`, `Slide`, `Air`, `ADS`) `[P]` 0.2° / 0.6° / 2.0° / 2.5° / 1.5° / 3.0° / 0.1°; first-shot accuracy; bloom per shot and decay; whether firing is allowed while sliding `[OQ]`; ADS movement penalty.
**Acceptance.**
- [ ] Table lives in one config file consumed by CMB-07 and UI-03.
- [ ] Crosshair bloom in-game matches the configured cone within 10%.
**Testing.** Studio: measure impact distribution at 40 studs per state. **Risks.** Precision mismatch between visual and actual cone — same-data rule applies.
