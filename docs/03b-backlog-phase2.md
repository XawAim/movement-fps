# 03b — BACKLOG DETAIL: PHASE 2 (COMBAT VERTICAL SLICE)
Phase 2 exit: three weapons, full fire loop, authoritative hit registration, death/respawn, TDM on Arena 01, minimal HUD, results screen. Players replay voluntarily.
Cards are compact; expand to the full template when the task enters a sprint.

---

## `CMB-01` · ADR-003: combat architecture & shot contract
**P2** · Critical · P1 · S · Dep: NET-01 · Affects CMB, NET, BAL
**Objective.** Lock the shot path before writing it: what the client predicts, what the server decides, what is sent and when.
**Scope.** Client predicts muzzle flash/tracer/sound; server owns hit + damage. `FireRequest` payload, `ShotResult` response, ack policy (per-shot ack vs batch), acceptable RTT window, behaviour when the client is out of sync with the server's view of movement.
**Accept.** One page a developer can implement CMB-03/04 from; latency decision table; P1 sign-off (input/camera touchpoints).
**Test.** Review. **Risk.** Designing lag compensation prematurely — explicitly defer it to CMB-18.

## `CMB-02` · Weapon definition schema + loader
**P2** · Critical · P2 · M · Dep: PLT-08 · Affects CMB, BAL, PRG, UI, WPN
**Objective.** All weapon behaviour is data, so adding a weapon never means editing the firing pipeline.
**Scope.** Schema: id, platform class, fire mode, RPM, damage curve (bands), headshot/limb multipliers, range falloff, spread profile id, recoil pattern id, ADS time/FOV, reload times, mag/reserve, equip/switch time, movement modifiers, attachment slots (v1 empty), audio/VFX ids. Validation on load with defaults forbidden.
**Accept.** A new weapon can be added by data alone; missing required fields fail loudly; all three weapons load from the same schema.
**Test.** Auto: schema validation tests. Studio: spawn each weapon from data. **Risk.** Schema creep — v1 has no attachments.

## `CMB-03` · Firing pipeline + server fire validation
**P2** · Critical · P2 · L · Dep: CMB-01, CMB-02, NET-03 · Affects CMB, NET, UI, BAL
**Objective.** Instant feel on the client, unforgeable result on the server.
**Scope.** Client: input → local shot prediction → `FireRequest {weapon, shotSeq, origin, dir, ads, clientTime}`. Server: verify equipped weapon, alive, not reloading, state legal, ammo, fire-rate window (tolerance for jitter), origin plausibility vs server position, direction plausibility, remote budget. Then CMB-04 resolves the shot and CMB-05 applies damage.
**Accept.** 600 RPM cannot exceed 600 ±5% server-side; firing during reload rejected; 1000-shot spam is rate-limited without errors; every rejected shot has a reason code.
**Test.** Auto: rate/rejection unit tests. Studio: fire-rate measurement script. MP: 150 ms RTT, no perceived input lag > 1 frame.
**Risk.** Client prediction mismatch (ghost shots). Mitigate with shot id + explicit rejection feedback.

## `CMB-04` · Hitscan hit detection + hitbox policy
**P2** · Critical · P2 · L · Dep: CMB-03 · Affects CMB, BAL, NET, UI
**Objective.** Shots that hit where the player aimed, on the server.
**Scope.** Server raycast from validated origin along reported direction; hitbox set (head, torso, limbs) as invisible hit parts or a single rig with named parts; tolerance via small sphere cast `[P]` 0.3 studs; team/self filtering; wall occlusion; debug visualization.
**Accept.** 100 scripted shots at 50 studs classify correctly; headshot only on head hitbox; no self-hit; occluded shots never damage; hit part is reported in `DamageEvent`.
**Test.** Studio: visual debug rays, matrix of angles. MP: hit consistency at 100 ms RTT ±. 
**Risk.** Roblox hitbox geometry vs animated rigs — validate against the actual idle/run/slide animations, not a T-pose.

## `CMB-05` · Damage model, falloff, multipliers
**P2** · Critical · P2 · M · Dep: CMB-04, BAL-01 · Affects CMB, BAL, UI, PRG
**Objective.** Damage that produces the intended TTK across ranges.
**Scope.** Per-weapon damage bands by distance, headshot multiplier, limb multiplier, no friendly fire, damage event emission, death trigger at ≤0. All values from data; formula documented.
**Accept.** Measured TTK within ±10% of BAL-01 targets at 10/25/50 studs; damage is deterministic for identical shots; damage events carry distance and hitbox.
**Test.** Auto: damage table unit tests. Studio: TTK measurement script against a static target.

## `CMB-06` · Recoil system
**P2** · High · P2 · L · Dep: CMB-02, MOV-08 · Affects CMB, BAL, UI
**Objective.** Learnable recoil that rewards control without removing aim skill.
**Scope.** Per-weapon pattern table (pitch/yaw per shot index), recovery curve, ADS modifier, visual kick separate from aim offset, first-shot behaviour, reset delay. Camera applies the kick via MOV-08.
**Accept.** 30-round spray is reproducible within tolerance; recoil fully recovers after the configured delay; ADS reduces recoil by the configured factor; pattern data lives in the weapon definition.
**Test.** Studio: spray-wall pattern capture, compare to data. MP: pattern identical on both clients.

## `CMB-07` · Spread & accuracy model
**P2** · High · P2 · M · Dep: CMB-02, MOV-03 · Affects CMB, UI, BAL
**Objective.** One authoritative cone that the crosshair, the client and the server all agree on.
**Scope.** State-based cone from BAL-03, first-shot accuracy, bloom accumulation per shot, decay rate, ADS modifier, movement/air/slide penalties, deterministic-ish random with server-side seed per shot.
**Accept.** 500-shot Monte Carlo at 40 studs: ≥95% inside the predicted cone and distribution matches spec; crosshair reflects the same radius; server uses the same numbers as the client.
**Test.** Auto: statistical test on the cone generator. Studio: impact decal histogram.

## `CMB-08` · ADS system
**P2** · High · P2 · M · Dep: CMB-02, MOV-08 · Affects CMB, MOV, UI, BAL
**Objective.** A predictable, fast, readable aim-down-sights transition.
**Scope.** ADS time per weapon, FOV change, sensitivity scaling, movement speed penalty, spread/recoil modifiers, crosshair swap, cancel-on-sprint/equip, server awareness of ADS state.
**Accept.** ADS completes in the configured time at 30/60/144 FPS; sprint cancels ADS; server knows ADS state for spread validation.
**Test.** Studio + MP.

## `CMB-09` · Reload & ammo management
**P2** · High · P2 · M · Dep: CMB-02 · Affects CMB, UI
**Objective.** Ammo state that cannot be duplicated or desynced.
**Scope.** Mag + reserve, tactical vs empty reload times, cancel rules (equip/sprint), server-authoritative ammo, client prediction with reconciliation, reload events for UI.
**Accept.** Reload cannot be interrupted to gain ammo; ammo never goes negative; UI matches server after 200 reload cycles; firing is blocked during reload.
**Test.** Auto: state tests. Studio: spam reload test. MP: two clients observe the same ammo state on the scoreboard/debug.

## `CMB-10` · Weapon handling: equip, switch, sprint-to-fire
**P2** · High · P2 · M · Dep: CMB-09, MOV-03 · Affects CMB, MOV, UI
**Objective.** Transitions that punish bad timing without feeling sluggish.
**Scope.** Primary/secondary slots, equip/unequip times, switch cancel rules, sprint-to-fire delay, slide-to-fire decision `[OQ]`, input buffering for switch, server validation of equip state.
**Accept.** Switch time matches data ±1 frame; firing during equip is rejected; no state where the player holds no weapon; server agrees on equipped weapon.
**Test.** Studio + MP.

## `CMB-11` · Firing modes
**P2** · Medium · P2 · S · Dep: CMB-03 · Affects CMB, BAL
**Scope.** Semi, auto, burst (3-round, configurable) driven by data; burst respects rate limit; no client-side mode switching.
**Accept.** Burst fires exactly N rounds per trigger pull; holding does not repeat a burst; all modes obey the same validation.
**Test.** Auto: fire-mode unit tests. Studio: shot counter.

## `CMB-12` · Hit feedback & combat presentation hooks
**P2** · High · P2 · M · Dep: CMB-04 · Affects CMB, UI, ART
**Objective.** Every hit is instantly legible: I hit, I was hit, from where.
**Scope.** Hitmarker event (normal/headshot/kill), damage direction indicator data, impact decals/particles by surface, tracer, muzzle flash, kill confirm, audio hooks. UI consumes events; combat does not draw UI.
**Accept.** Hitmarker appears within one frame of the server confirmation, never on a rejected shot; headshot and kill variants are distinct; damage direction matches the attacker's actual position.
**Test.** Studio + MP with two clients.

## `CMB-13` · Health, death, respawn core
**P2** · Critical · P2 · M · Dep: PLT-08 · Affects CMB, MOD, UI, PRG
**Objective.** A single authoritative player-combat state that other systems read.
**Scope.** Health, damage application, death event, killer attribution, respawn request/response, spawn protection flag, invulnerability windows, state reset on respawn (ammo, cooldowns, slide), corpse/ragdoll decision (default: no ragdoll).
**Accept.** Health never exceeds max or goes below 0; death fires exactly once; respawn restores a clean state; spawn protection blocks damage for the configured time.
**Test.** Auto: state machine tests. MP: 50 kill/respawn cycles with no stuck state.

## `CMB-14` · Combat validation & anti-cheat
**P2** · Critical · P2 · M · Dep: CMB-03, NET-03 · Affects CMB, NET, QA
**Objective.** Block the cheap cheats: no-recoil macros, rapid fire, shoot-through-walls, damage spoofing.
**Scope.** Server-side rate limits, origin plausibility, direction/aim plausibility, wall occlusion check before damage, damage applied only server-side, violation scoring shared with NET-03, reason codes to telemetry.
**Accept.** Rapid-fire script is throttled; shooting through a wall deals zero damage; a modified client cannot set damage; legitimate 10-minute session at 150 ms RTT produces zero violations.
**Test.** Studio: cheat scripts. MP: soak test.

## `CMB-15` · Weapon: mobile SMG
**P2** · High · P2 · M · Dep: CMB-05…CMB-12 · Affects CMB, BAL, UI, PRG
**Objective.** The close-range, movement-friendly platform.
**Scope.** Data-only implementation: high RPM, wide spread, short falloff, fast ADS, strong movement accuracy, low range. Distinct recoil identity per board.
**Accept.** TTK 350–500 ms under 15 studs per BAL-01; ≥60% of engagements won at <10 studs vs AR in the test scenario; data-only change verified.
**Test.** Studio range + 1v1.

## `CMB-16` · Weapon: versatile AR
**P2** · High · P2 · M · Dep: CMB-05…CMB-12 · Affects CMB, BAL, UI, PRG
**Scope.** Medium range, controllable recoil, moderate RPM, slower ADS, punishing while moving fast.
**Accept.** TTK 450–650 ms at 15–30 studs; effective at 40+ studs but not dominant; recoil pattern learnable in <10 sprays by a tester.

## `CMB-17` · Weapon: sidearm
**P2** · Medium · P2 · S · Dep: CMB-05…CMB-12 · Affects CMB, BAL, UI
**Scope.** Reliable fallback: semi-auto, high first-shot accuracy, fast equip, low reserve ammo.
**Accept.** Switch-to-sidearm kill possible within the configured window; not competitive as a primary; equip time from primary < 0.6 s.

## `CMB-19` · First-person viewmodel & weapon presentation
**P2** · High · P2 · L · Dep: CMB-15, MOV-08 · Affects CMB, MOV, UI, ART
**Objective.** The weapon must feel physical: sway, bob, recoil kick, ADS transition, reload animation.
**Scope.** Separate viewmodel rig (AnimationController, no Humanoid), attach to MOV-08 camera point, animation state machine (idle/walk/sprint/ADS/fire/reload/equip), FOV-matched rendering, no clipping into walls, first-person arms.
**Accept.** Viewmodel never clips through a wall in the test room; recoil kick and ADS transition are frame-accurate to the data; animation state always matches weapon state; <2 ms render cost.
**Test.** Studio + MP. **Risk.** Art dependency — use placeholder meshes until Phase 4.

---

## UI (Phase 2 subset)

## `UI-01` · UI foundation & design tokens
**P1** · High · P2 · M · Dep: PLT-03 · Affects UI (all)
**Scope.** Scale-aware root (handles 720p→4K and mobile aspect), tokens (color, type, spacing, radius), safe areas, z-index policy, button/panel primitives, transitions, "no gameplay logic in UI" rule.
**Accept.** One screen scales correctly on 3 resolutions and 2 aspect ratios; primitives are reused by every subsequent UI task; UI cost <2 ms.

## `UI-02` · Core HUD
**P1** · Critical · P2 · M · Dep: CMB-13, UI-01
**Scope.** Health, ammo (mag/reserve), weapon name/slot, low-ammo state, reload indicator, alive/dead state.
**Accept.** Every value matches server state within 1 frame; no UI flicker on respawn; readable at 720p.

## `UI-03` · Dynamic crosshair bound to spread data
**P1** · High · P2 · S · Dep: CMB-07, UI-02
**Scope.** Crosshair gap = actual cone radius projected to screen; state-aware color/shape; ADS variant; hitmarker slot.
**Accept.** Visual gap matches measured cone within 10% at all ranges; no independent spread constant in UI code.

## `UI-04` · Hitmarker & damage direction indicators
**P1** · High · P2 · S · Dep: CMB-12
**Scope.** Hitmarker (normal/headshot/kill), directional damage arcs, low-health vignette, death cam stub.
**Accept.** Indicators fire exactly once per event; direction is accurate within 15°.

## `UI-05` · Kill feed
**P1** · Medium · P2 · M · Dep: CMB-13
**Scope.** Killer → victim, weapon icon, headshot marker, max 5 entries, fade, team colors.
**Accept.** Feed matches server kill events 1:1 under 8-player load; no duplicates on respawn.

## `UI-06` · Match HUD: score, timer, respawn
**P1** · High · P2 · S · Dep: MOD-03
**Scope.** Team scores, time remaining, respawn countdown, match phase banner.
**Accept.** Timer drift <100 ms over a 10-minute match; respawn countdown matches server.

## `UI-07` · Menu shell & navigation
**P1** · High · P2 · M · Dep: UI-01
**Scope.** Main menu, play, settings entry, back navigation, gamepad focus, escape/pause behaviour, loading state.
**Accept.** Full navigation possible with keyboard and gamepad only; no dead ends; state preserved on return.

## `UI-10` · Scoreboard & end-of-match screen
**P1** · Medium · P2 · M · Dep: MOD-07
**Scope.** Tab scoreboard (K/D/A, ping), results screen (score, personal stats, XP stub, replay/leave).
**Accept.** Numbers match server for all players; results appear within 1 s of match end.

---

## Progression (Phase 2 subset)

## `PRG-01` · Player profile schema & versioning
**P1** · Critical · P2 · M · Dep: PLT-08
**Scope.** Profile: id, schemaVersion, stats, weapon XP, unlocks, loadouts, settings subset, timestamps. Migration registry.
**Accept.** Loading an old-version profile migrates without data loss; unknown fields preserved or explicitly dropped with a log.

## `PRG-02` · Persistence layer
**P1** · Critical · P2 · L · Dep: PRG-01
**Scope.** DataStore wrapper with session locking, retry/backoff, autosave, save-on-leave, `BindToClose`, migration, corruption quarantine.
**Accept.** No data loss across 100 join/leave cycles; a simulated DataStore failure does not wipe a profile; two servers cannot write the same profile concurrently.

## `PRG-03` · Match & weapon statistics tracking
**P1** · High · P2 · M · Dep: PRG-01, CMB-13
**Scope.** Kills, deaths, assists, damage, shots, hits, headshots, accuracy, per-weapon split, match duration; feed BAL-04 and the results screen.
**Accept.** Stats reconcile with server events at match end (0 discrepancy in a 20-match test); no double counting on reconnect.

---

## Modes & flow (Phase 2 subset)

## `MOD-01` · Match state machine & server lifecycle
**P2** · Critical · P2 · L · Dep: PLT-03
**Scope.** `Waiting → Intermission → Live → Ending → Results → Intermission`; server-authoritative clock; idle shutdown; reserved server for tests; state broadcast to UI.
**Accept.** Match runs end-to-end without manual intervention for 30 minutes; no state where players are frozen; clock survives server lag.

## `MOD-02` · Team assignment & auto-balance
**P2** · High · P2 · M · Dep: MOD-01
**Scope.** Auto-assign on join, balance on join/leave, party placeholder, team colors.
**Accept.** Joining player is assigned within 1 s; team sizes never differ by more than 1 for more than 10 s.

## `MOD-03` · TDM rules, scoring, win condition
**P2** · High · P2 · M · Dep: MOD-01
**Scope.** Score per kill `[P]` 1, score limit `[P]` 50, time limit `[P]` 10 min, win/tie handling, score events.
**Accept.** Match ends exactly at limit; score matches kill events; no negative or duplicate scores.

## `MOD-04` · Respawn flow integration
**P2** · Critical · P2 · M · Dep: CMB-13, MAP-05
**Scope.** Respawn timer `[P]` 3 s, spawn selection handoff to MAP-05, protection, loadout restore, camera handoff.
**Accept.** Player is never spawned inside geometry or in enemy line of sight; respawn restores full combat state; no double spawn.

## `MOD-05` · Join/leave mid-match
**P2** · Medium · P2 · S · Dep: MOD-01
**Scope.** Late join, disconnect cleanup, stat flush, team balance trigger.
**Accept.** Leaving mid-match does not corrupt stats or leave a ghost character; rejoining resumes correctly.

## `MOD-08` · Mode config data structure
**P2** · High · P2 · S · Dep: MOD-01
**Scope.** Data-driven mode definition: teams, score limit, time limit, respawn rules, map list, allowed weapons.
**Accept.** A new mode variant is creatable by data alone; invalid configs fail at boot.

---

## Maps (Phase 2 subset)

## `MAP-04` · Arena 01 blockout
**P2** · Critical · P2 · L · Dep: MAP-01, MAP-03, MOV-13
**Scope.** TDM arena per MAP-01: three routes (close/mid/long), two vertical levels, 8–12 s rotation time, no spawn-to-spawn LOS, slide lanes, jump gaps within movement limits, cover at three heights, readable silhouettes.
**Accept.** All MAP-01 metrics met (measured, not eyeballed); 4v4 for 20 minutes produces no stuck spots, no spawn traps, no unavoidable sightlines; P1 signs the movement audit.
**Test.** 4v4 internal session + walkthrough with the audit checklist.

## `MAP-05` · Spawn system
**P2** · Critical · P2 · M · Dep: CMB-13, MOD-01
**Scope.** Spawn zone volumes, candidate scoring (enemy distance, LOS, recent death location, teammate proximity), protection window, fallback spawn.
**Accept.** 95% of spawns have no enemy within 25 studs and no direct LOS; no spawn inside geometry in 200 respawns.

## `MAP-06` · Sightline, cover & movement audit
**P2** · High · P2 · S · Dep: MAP-04
**Scope.** Checklist + simple in-Studio measurement method: max sightline, cover heights vs camera, route count, verticality reachability, slide/jump affordances, camera clipping spots.
**Accept.** Audit report per map version with pass/fail per criterion; blocking issues fixed before any art pass.

---

## QA / telemetry (Phase 2 subset)

## `QA-02` · Telemetry service
**P2** · High · P2 · M · Dep: PLT-03
**Scope.** Event schema (name, timestamp, player, match, payload), client batching, server aggregation, dev sink (log/CSV) and a later external sink; no PII.
**Accept.** 10k events/minute without frame-time impact >1 ms; events are queryable by match id; failures never block gameplay.

## `QA-03` · Automated smoke tests in CI
**P1** · High · P2 · M · Dep: PLT-02, PLT-03
**Scope.** Headless tests for pure modules (schemas, damage math, spread cone, state machines) + a build assertion that all modules load.
**Accept.** CI catches a broken damage formula and a missing module; suite runs <3 min.

## `QA-04` · Multiplayer & latency test procedure
**P1** · High · P2 · S · Dep: NET-02, MOV-09
**Scope.** Repeatable script: 2 clients, 4 scenarios (0/80/150/250 ms), checks per system (movement correction, hit registration, ammo, respawn), pass/fail table, log attachment.
**Accept.** Two devs run it independently and get comparable results; every release candidate passes it.

---

## Balance (Phase 2 subset)

## `BAL-02` · Weapon role matrix & range bands
**P2** · High · P2 · S · Dep: BAL-01, CMB-02
**Scope.** One table: role, ideal range, falloff band, TTK, RPM, movement penalty, counter-role. Becomes the contract for CMB-15/16/17.
**Accept.** No two weapons share an identical role; each has a range where it is best.

## `BAL-04` · Balance telemetry thresholds
**P2** · High · P2 · M · Dep: QA-02
**Scope.** Metric definitions and alert thresholds: pick rate, win rate by weapon, average engagement distance, TTK distribution, hit-registration complaint rate, build diversity `[P]`. Rule from the board: high pick rate alone is not proof of imbalance.
**Accept.** A weekly review produces one page from telemetry with no manual data collection.

## `BAL-06` · Spawn balance review
**P2** · Medium · P2 · M · Dep: MAP-05, QA-02
**Scope.** Measure deaths within 2 s of spawn, spawn-to-death distance, spawn camping incidents; define acceptable rates.
**Accept.** Baseline measured on Arena 01; no spawn point above the agreed incident threshold.

## `BAL-07` · Tuning patch process
**P2** · High · P2 · S · Dep: CMB-02
**Scope.** Versioned tuning sheets (`balance/v1`, `v2`), change log with rationale and data reference, one change set per playtest, rollback procedure.
**Accept.** Any balance change can be traced to a data point and reverted in one commit.
