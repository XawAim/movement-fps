# 06 — DEPENDENCY MAP
Every edge below is a **real interface**, not a conceptual link. If an edge has no named interface, it is a future integration bug.

```mermaid
graph TD
  PLT[Platform / contracts] --> MOV[Movement]
  PLT --> CMB[Combat]
  PLT --> MOD[Modes]
  PLT --> PRG[Progression]
  NET[Netcode / validation] --> MOV
  NET --> CMB
  MOV --> CMB
  MOV --> MAP[Maps]
  CMB --> BAL[Balance]
  CMB --> PRG
  MAP --> MOD
  MOD --> UI[UI/UX]
  CMB --> UI
  PRG --> UI
  MAP --> BAL
  BAL --> CMB
  S[Shared Game Design] --> CMB
  S --> MOD
  S --> PRG
```

---

## 1. Movement ↔ Shooting
**Interface:** `MovementSnapshot { stateId, speed, grounded, slidePhase, isADS }` + one accuracy table (`BAL-03`) keyed by `stateId`.
**Split:** P1 owns the snapshot and the state ids. P2 owns the mapping from state → accuracy and the weapon behaviour. Neither owns both.
**Order:** MOV-03 (state machine) → BAL-03 → CMB-07 (spread) → UI-03 (crosshair).
**What breaks:**
- Renaming or adding a state without updating the accuracy table → missing key → weapons either laser or unusable.
- P1 changing speed values silently changes effective TTK and engagement distances.
- P2 making ADS change movement speed without telling P1 → camera/state desync, slide/ADS conflicts.
- Client-only movement state used for server-side spread validation → cheaters get perfect accuracy while moving.
**Guard:** `stateId` is part of PLT-08; a change to it requires a PR touching MOV and CMB configs in the same commit.

## 2. Movement ↔ Maps
**Interface:** `MapMetadata` + the movement metrics sheet (MAP-01): jump height/distance, slide length, step height, max slope, camera height, player collision size.
**Split:** P1 produces the metrics; P2 builds geometry to them; P1 signs the movement audit (MAP-06).
**Order:** MAP-01 draft → MAP-03 test room → MOV-13 tuning → MAP-01 refresh → MAP-04 blockout.
**What breaks:**
- Tuning jump height up by 15% makes half the jump gaps trivial; down by 15% makes routes impossible.
- A slide with more momentum crosses gaps the designer intended as barriers.
- Coyote time makes ledges forgiving in a way that changes route timing.
- Adding verticality that exceeds jump height without a ramp creates dead zones.

## 3. Shooting ↔ Balance
**Interface:** `WeaponDefinition` (data) + `DamageEvent` telemetry streams + the tuning sheet version.
**Split:** P2 owns both, but balance changes must be traceable to data (BAL-04, BAL-07).
**Order:** BAL-01 → CMB-02 → BAL-02 → CMB-15/16/17 → BAL-04.
**What breaks:**
- Tuning a weapon by editing code instead of data → the next weapon copies the magic number.
- Changing damage without updating the TTK sheet → the team argues from different numbers.

## 4. Weapons ↔ Progression
**Interface:** `WeaponDefinition` id + `unlockId` list; `LoadoutService` resolves an equip request and returns a validated loadout to combat.
**Split:** P2 defines what is unlockable and what it does; P1 defines XP, pacing, persistence and the UI.
**Order:** CMB-02 → PRG-01 → PRG-04/05 → WPN-01 → WPN-03/04.
**What breaks:**
- Progression grants an attachment that changes a stat the combat system does not read → "unlocked but does nothing".
- Combat reads progression directly → a client-side unlock check becomes a cheat vector.
- Unlock pacing changes the balance of the first hour without any combat change.

## 5. Cosmetics ↔ UI
**Interface:** inventory query + equip API + viewmodel/skin slot ids; UI never owns cosmetic state.
**Order:** PRG-07 → UI-11 → WPN-03.
**What breaks:** a cosmetic that hides a silhouette or hitbox violates the board's fairness rule and the hit-registration contract; a skin id the viewmodel cannot render.

## 6. Player Data ↔ Progression
**Interface:** versioned profile schema + migration registry + `:GetProfile(player)`; stats and unlocks are fields, never separate stores.
**Order:** PRG-01 → PRG-02 → PRG-03 → PRG-04.
**What breaks:** two systems writing separate DataStores for the same player → lost updates; schema change without migration → wiped profiles; save-on-leave without `BindToClose` → progress lost on shutdown.

## 7. Networking ↔ Movement
**Interface:** `MovementSnapshot` at ~20 Hz (unreliable), 1 s server position history, correction policy from ADR-002, validation envelopes from NET-03.
**Split:** P1 owns both sides of this edge; P2 consumes the server position history for hit registration.
**Order:** NET-01 → MOV-09 → NET-03 → MOV-10.
**What breaks:**
- Server history cleared too early → lag compensation has nothing to rewind.
- Client-authoritative position with no envelope → fly/speed hacks.
- Over-tight envelopes → legitimate slide-jump momentum gets corrected, movement feels sticky.
- Correction snapped instead of smoothed → visible teleporting on high ping.

## 8. Networking ↔ Shooting
**Interface:** `FireRequest` / `ShotResult`, rate limits, origin plausibility, hit resolution against the server's view.
**Split:** P2 owns the shot path; P1 owns the remote layer and the movement history it reads.
**Order:** CMB-01 → CMB-03 → CMB-04 → CMB-14 → CMB-18.
**What breaks:**
- Server resolves hits against a stale position with no tolerance → "I hit him" complaints at 100 ms.
- Client reports damage → trivially exploited.
- Shot events on a reliable channel at high RPM → queue buildup and lag.
- Lag compensation rewinding further than the movement history allows → phantom hits.

## 9. Game Modes ↔ Maps
**Interface:** `MapMetadata { bounds, spawnSets, supportedModes, perfBudget }` + mode config (MOD-08).
**Order:** MAP-01 → MOD-08 → MAP-05 → MOD-01/03/04.
**What breaks:**
- Mode assumes spawn sets that the map does not define → players spawn at origin.
- Map bounds smaller than the mode's play area → out-of-bounds kills.
- A new mode requiring a different spawn logic but reusing TDM spawns → spawn traps.

## 10. Game Modes ↔ UI
**Interface:** `MatchState { phase, timeRemaining, scores, respawnAt }` broadcast from MOD-01; UI renders only.
**Order:** MOD-01 → UI-06 → MOD-07 → UI-10.
**What breaks:** UI computing its own timer → drift and disagreement with the server; duplicate results screens on reconnect; scoreboard showing stale kills after a respawn.

## Additional edges that are easy to miss

| Edge | Interface | Failure mode |
|---|---|---|
| Combat ↔ Health/Death | `DamageEvent` → CMB-13 | Damage applied twice (client + server) or death never fires |
| Movement ↔ Camera ↔ Recoil | `Camera:applyKick()` | Two writers to camera CFrame → jitter at high RPM |
| Input ↔ UI ↔ Settings | action map + rebinding API | Settings reset every join; ADS sensitivity ignores FOV |
| Telemetry ↔ everything | event schema | Unqueryable data; frame-time cost on the client |
| Build/release ↔ QA | build id in overlay + tag | Feedback that cannot be tied to a version |
| Contracts ↔ both owners | PLT-08 | Silent breakage between systems owned by different people |

---

## Integration order (the short version)

```
PLT-08 contracts
  → MOV-03 state ids → BAL-03 accuracy → CMB-07 spread → UI-03 crosshair
  → MOV-09 snapshots → CMB-04 hit reg → CMB-14 validation → CMB-18 lag comp
  → CMB-02 weapon data → PRG-01 profile → PRG-04 XP → WPN-01 attachments
  → MAP-01 metrics → MAP-04 arena → MAP-05 spawns → MOD-01 match flow → UI-06/10
```

**Rule:** no system may be built against an interface that is not written down in `docs/contracts/`. "We'll align later" is how two-person projects lose a month.
