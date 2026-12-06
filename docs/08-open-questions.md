# 08 — OPEN QUESTIONS

**Решения 2026-12-04 (G0 packet):** OQ-01, OQ-02, OQ-05, OQ-08 (P1), OQ-19 — приняты. OQ-04/14/26 — defaults до возражения. Вторая подпись P2 по ADR-002/контрактам открыта.
Nothing here is a team decision. Each item states why it matters, who must decide, the deadline, and a recommended default `[P]` if the team has no strong opinion. Unanswered questions become Phase-level risks, not background noise.

---

## A · Scope & platform

**OQ-01 — Is MVP PC-first only, or PC + gamepad?**
*Why:* drives matchmaking, aim assist, UI layout, input parity testing and the fairness claim. *Decide:* both. *By:* G0. *Default `[P]`:* PC + gamepad supported; mobile explicitly out of scope for MVP, revisited in Phase 4 with data.

**OQ-02 — First-person only, or 1P with third-person elements?**
*Why:* affects camera, viewmodel, movement readability, cosmetics value and animation cost. *Decide:* P1, P2 approves. *By:* G0. *Default `[P]`:* first-person only; no third-person camera in MVP.

**OQ-03 — TDM format: team size, score limit, match length?**
*Why:* determines map size, spawn count, pacing and telemetry windows. *Decide:* P2, P1 approves. *By:* G1. *Default `[P]`:* 4v4, 50 kills, 10 minutes, 3 s respawn.

**OQ-04 — Which Roblox regions are in scope, and what RTT do we design for?**
*Why:* the movement and hit-registration gates are defined against a ping target. *Decide:* both. *By:* G0. *Default `[P]`:* design for ≤120 ms, accept ≤250 ms, EU/NA first.

**OQ-05 — MVP scope cap?**
*Why:* the board already warns that two developers cannot sustain content cadence; scope is the only lever. *Decide:* both. *By:* G0. *Default `[P]`:* 3 weapons, 1 map at MVP (+1 in beta), 1 mode, no monetization, no cosmetics.

**OQ-06 — Crouch?**
*Why:* the board never mentions it, but it affects hitboxes, map cover heights, movement feel and UI. *Decide:* P1 + P2. *By:* G1. *Decision:* crouch остаётся в MVP. Присед участвует в движении и укрытиях; отдельный баланс скорости/точности — на G1.

---

## B · Architecture

**OQ-07 — Character controller model (ADR-001).**
*Why:* the most expensive decision to reverse. *Decide:* P1, P2 signs. *By:* day 3 of Sprint 1. *Default `[P]`:* Humanoid in `Physics` state with a custom motor — keeps Roblox tooling while allowing real momentum.

**OQ-08 — Netcode model (ADR-002).**
*Why:* movement and hit registration must share one assumption. *Decide:* P1 authors, both sign. *By:* Sprint 1. *Default `[P]`:* client-simulated movement with server validation envelopes and smooth correction; server-authoritative hits.

**OQ-09 — Hit detection for MVP: server ray vs client ray with re-validation?**
*Why:* server ray is safer but can feel unfair under latency; client ray feels better but is exploitable. *Decide:* P2, P1 reviews. *By:* G1. *Decision:* нужна баллистика, а не лазерный hitscan. Снаряды с временем полёта проверяются сервером; параметры скорости/гравитации/допуска — отдельная задача P2. Лазерный instant-hit не используем как основную модель.

**OQ-10 — Is lag compensation in MVP?**
*Why:* it is a large system that can hide or create hit-registration bugs. *Decide:* P2. *By:* G2. *Default `[P]`:* no. Measure complaints first (BAL-04), implement in CMB-18 only if the data demands it.

**OQ-11 — UI framework?**
*Why:* every menu, HUD element and future screen depends on it; migrating later is expensive. *Decide:* P1. *By:* G1. *Default `[P]`:* plain Luau + a small custom component layer. No heavy external framework for two developers.

**OQ-12 — Persistence library?**
*Why:* session locking, migrations and data loss are existential for progression. *Decide:* P1. *By:* G2. *Default `[P]`:* a proven profile library with session locking, wrapped behind our own interface so it can be replaced.

**OQ-13 — Network budget: snapshot rate, shot rate, remote limits?**
*Why:* unchecked remotes are the classic Roblox performance cliff. *Decide:* P1. *By:* G1. *Default `[P]`:* movement 20 Hz unreliable; shots event-driven with rate cap; hard per-player budget in PLT-04.

**OQ-14 — Who owns audio?**
*Why:* gunplay feel is largely audio; it is currently unassigned. *Decide:* both. *By:* G0. *Default `[P]`:* split by bank — P2 weapons/impacts/footsteps, P1 UI/music/ambience, joint asset list.

---

## C · Gameplay

**OQ-15 — Does tactical sprint exist?**
*Why:* adds an input, changes map scale and TTK windows, and is hard to remove after tuning. *Decide:* P1, P2 consulted. *By:* MOV-13. *Default `[P]`:* test it as a candidate; keep only if it creates a decision rather than a free speed boost.

**OQ-16 — Slide rules: cancel, cooldown, firing while sliding, slide-jump?**
*Why:* each choice changes combat balance and map design. *Decide:* P1 (movement), P2 approves accuracy/combat impact. *By:* MOV-13. *Default `[P]`:* jump-cancel with 80% momentum, 0.8 s cooldown, firing allowed with a heavy accuracy penalty, no slide in air.

**OQ-17 — Jump policy: single jump, jump-cut, bunny-hop?**
*Why:* defines the skill ceiling and the exploit surface. *Decide:* P1. *By:* MOV-04. *Default `[P]`:* single jump, jump-cut on release, no bunny-hop speed gain; air steering limited to a cone.

**OQ-18 — Aim assist for gamepad?**
*Why:* "tracking matters" and "input parity" conflict unless bounded. *Decide:* P1 + P2. *By:* G4. *Default `[P]`:* light slowdown + small rotational assist, no snap; measured in BAL-08.

**OQ-19 — TTK target and headshot multiplier?**
*Why:* every weapon number derives from it. *Decide:* P2, P1 approves. *By:* G0. *Default `[P]`:* AR 450–650 ms at 15–30 studs, headshot ×1.5–2.0, see BAL-01.

**OQ-20 — Does progression grant gameplay power?**
*Why:* the board says sidegrades; if attachments are not true sidegrades, "no pay-to-win" is fiction. *Decide:* both. *By:* G3. *Default `[P]`:* pure sidegrades with a declared stat budget; ranked normalisation becomes unnecessary if this holds.

**OQ-21 — Ranked at launch?**
*Why:* population and matchmaking quality. *Decide:* both. *By:* Phase 6. *Default:* **no** — the board already gates it.

---

## D · Content & operations

**OQ-22 — Art direction: military, anime, or a hybrid?**
*Why:* affects operator silhouettes, cosmetic value, moderation risk and asset sourcing. *Decide:* both. *By:* G3. *Default `[P]`:* readable, semi-stylised military with strong silhouette language; decide before the first cosmetic.

**OQ-23 — Monetization timing?**
*Why:* the board says cosmetics only after retention and a stable content pipeline; building a shop early burns months. *Decide:* both. *By:* G5. *Default:* no commerce before Phase 5.

**OQ-24 — Who owns the Roblox group, publish rights, and release approval?**
*Why:* a single point of failure can lock the project out of its own game. *Decide:* both. *By:* Sprint 1. *Default `[P]`:* P1 holds operational access, both must approve production publishes, recovery codes stored offline in two places.

**OQ-25 — Weekly time commitment per person?**
*Why:* every estimate in `04-roadmap.md` depends on it. *Decide:* both. *By:* G0. *Default:* assume 15–20 h/week until stated.

**OQ-26 — Repo hosting, branch protection and CI secrets policy?**
*Why:* the board requires no secrets to AI and no direct pushes. *Decide:* P1. *By:* Sprint 1. *Default `[P]`:* private GitHub repo, `main` protected, CI with read-only token, no Roblox credentials in CI.

**OQ-27 — Playtest recruitment and recording consent?**
*Why:* the board requires 8–15 FPS players and clips; privacy needs a rule before the first session. *Decide:* P1. *By:* G1. *Default `[P]`:* internal + invited testers, written consent for recording, no personal data in telemetry.

---

## Blocking summary

| Must be answered before | Questions |
|---|---|
| Sprint 1, day 3 | OQ-07, OQ-08, OQ-24, OQ-25 |
| Phase 0 exit (G0) | OQ-01, OQ-02, OQ-04, OQ-05, OQ-14, OQ-19, OQ-26 |
| Phase 1 exit (G1) | OQ-03, OQ-06, OQ-09, OQ-11, OQ-13, OQ-27 |
| Phase 2 exit (G2) | OQ-10, OQ-12 |
| Phase 3 exit (G3) | OQ-16, OQ-17, OQ-20, OQ-22 |
| Phase 4+ | OQ-15, OQ-18, OQ-21, OQ-23 |
