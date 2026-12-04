# 03 — MASTER BACKLOG (index)
**102 tasks** across 11 workstreams. Detailed cards: `03a` (Phase 0–1), `03b` (Phase 2), `03c` (Phase 3–6 epics).

## Conventions

| Field | Values |
|---|---|
| Owner | `P1` movement/UX/progression · `P2` combat/maps/balance |
| Priority | **Critical** = blocks the next gate · **High** = required for MVP · **Medium** = required for beta · **Low** = post-MVP |
| Complexity | **S** ≤1 day · **M** 2–4 days · **L** 1–2 weeks · **XL** >2 weeks (one dev + AI, including test iterations) |
| Phase | 0 Foundation · 1 Movement · 2 Combat · 3 Progression/MVP · 4 Beta · 5 Launch · 6 Live |

## Definition of Ready (task may be handed to an AI agent)
1. One named owner. 2. Objective + scope written. 3. Interface/contract named (or explicitly "none yet"). 4. Acceptance criteria are observable. 5. Files/modules the agent may touch are listed. 6. Manual test steps described.

## Definition of Done `[C]` (from board §10)
TZ fulfilled · no unrelated files touched · review passed · available static checks pass · Studio test passed · multiplayer/latency check when relevant · limitations documented · **owner explicitly approved the merge**.

---

## Index

### W0 · Platform (9)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| PLT-01 | Repo, Rojo project, folder skeleton | P1 | 0 | Critical | M | — |
| PLT-02 | Conventions, lint/format, CI pipeline | P1 | 0 | Critical | S | PLT-01 |
| PLT-03 | Core framework: bootstrap, services, config, log | P1 | 0 | Critical | M | PLT-01 |
| PLT-04 | Remote contract layer + rate limiting | P1 | 0 | Critical | M | PLT-03 |
| PLT-05 | AI workflow kit: AGENTS.md, task template, PR checklist | P1 | 0 | High | S | PLT-01 |
| PLT-06 | Dev/test environment + multi-client procedure | P2 | 0 | High | M | PLT-01 |
| PLT-07 | Build & release pipeline (tags, publish checklist) | P1 | 0 | High | S | PLT-02 |
| PLT-08 | Shared contracts pack (state/shot/damage/map schemas) | P1 | 0 | Critical | M | PLT-04 |
| PLT-09 | ADR-001 character controller architecture | P1 | 0 | Critical | S | — |

### W0b · Network architecture (3)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| NET-01 | ADR-002 network model (authority, prediction, budgets) | P1 | 0 | Critical | S | PLT-09 |
| NET-02 | Latency/loss measurement harness | P2 | 0 | High | M | PLT-06 |
| NET-03 | Server validation primitives (envelopes, violation scoring) | P1 | 1 | Critical | M | NET-01, PLT-03 |

### W1 · Movement (14)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| MOV-01 | Input abstraction & bindings | P1 | 0 | Critical | M | PLT-03 |
| MOV-02 | Motor v0: ground accel/friction/velocity integration | P1 | 1 | Critical | L | PLT-09, MOV-01 |
| MOV-03 | Movement state machine + cost/cooldown system | P1 | 1 | Critical | M | MOV-02 |
| MOV-04 | Jump, coyote/buffer, air control, landing | P1 | 1 | Critical | M | MOV-03 |
| MOV-05 | Sprint & tactical sprint | P1 | 1 | High | S | MOV-03 |
| MOV-06 | Slide system (entry, curve, cancel, cooldown, slope) | P1 | 1 | High | L | MOV-04, MOV-11 |
| MOV-07 | Momentum & directional transitions | P1 | 1 | High | M | MOV-02 |
| MOV-08 | Camera & first-person presentation hooks | P1 | 1 | Critical | M | PLT-03 |
| MOV-09 | Movement replication & client-server sync | P1 | 1 | Critical | L | NET-01, MOV-03, NET-03 |
| MOV-10 | Movement exploit validation | P1 | 1 | Critical | M | NET-03, MOV-09 |
| MOV-11 | Movement tuning config + live-tune commands | P1 | 1 | High | M | MOV-02 |
| MOV-12 | Movement debug overlay & telemetry | P1 | 1 | Medium | S | MOV-03 |
| MOV-13 | Feel tuning passes 1–3 (playtest-driven) | P1 | 1 | Critical | L | MOV-04…MOV-12 |
| MOV-14 | Input parity pass (gamepad/touch baseline) | P1 | 4 | Medium | L | MOV-13, UI-09 |

### W2 · Combat (19)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| CMB-01 | ADR-003 combat architecture & shot contract | P2 | 1 | Critical | S | NET-01 |
| CMB-02 | Weapon definition schema + loader | P2 | 2 | Critical | M | PLT-08 |
| CMB-03 | Firing pipeline + server fire validation | P2 | 2 | Critical | L | CMB-01, CMB-02, NET-03 |
| CMB-04 | Hitscan hit detection + hitbox policy | P2 | 2 | Critical | L | CMB-03 |
| CMB-05 | Damage model, range falloff, multipliers | P2 | 2 | Critical | M | CMB-04, BAL-01 |
| CMB-06 | Recoil system (pattern, recovery, ADS mod) | P2 | 2 | High | L | CMB-02, MOV-08 |
| CMB-07 | Spread & accuracy model (state-based) | P2 | 2 | High | M | CMB-02, MOV-03 |
| CMB-08 | ADS system | P2 | 2 | High | M | CMB-02, MOV-08 |
| CMB-09 | Reload & ammo management | P2 | 2 | High | M | CMB-02 |
| CMB-10 | Weapon handling: equip, switch, sprint-to-fire | P2 | 2 | High | M | CMB-09, MOV-03 |
| CMB-11 | Firing modes (auto/burst/semi) | P2 | 2 | Medium | S | CMB-03 |
| CMB-12 | Hit feedback & combat presentation hooks | P2 | 2 | High | M | CMB-04 |
| CMB-13 | Health, death, respawn core | P2 | 2 | Critical | M | PLT-08 |
| CMB-14 | Combat validation & anti-cheat | P2 | 2 | Critical | M | CMB-03, NET-03 |
| CMB-15 | Weapon: mobile SMG | P2 | 2 | High | M | CMB-05…CMB-12 |
| CMB-16 | Weapon: versatile AR | P2 | 2 | High | M | CMB-05…CMB-12 |
| CMB-17 | Weapon: sidearm | P2 | 2 | Medium | S | CMB-05…CMB-12 |
| CMB-18 | Lag compensation (history buffer) | P2 | 3 | High | L | CMB-04, MOV-09 |
| CMB-19 | First-person viewmodel & weapon presentation | P2 | 2 | High | L | CMB-15, MOV-08 |

### W3 · UI/UX (12)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| UI-01 | UI foundation & design tokens | P1 | 2 | High | M | PLT-03 |
| UI-02 | Core HUD (health/ammo/weapon) | P1 | 2 | Critical | M | CMB-13, UI-01 |
| UI-03 | Dynamic crosshair bound to spread data | P1 | 2 | High | S | CMB-07, UI-02 |
| UI-04 | Hitmarker & damage direction indicators | P1 | 2 | High | S | CMB-12 |
| UI-05 | Kill feed | P1 | 2 | Medium | M | CMB-13 |
| UI-06 | Match HUD: score, timer, respawn | P1 | 2 | High | S | MOD-03 |
| UI-07 | Menu shell & navigation | P1 | 2 | High | M | UI-01 |
| UI-08 | Settings (sens, FOV, audio, graphics, scale) | P1 | 3 | High | L | UI-07, PRG-02 |
| UI-09 | Keybind / input configuration UI | P1 | 3 | Medium | M | MOV-01, UI-08 |
| UI-10 | Scoreboard & end-of-match screen | P1 | 2 | Medium | M | MOD-07 |
| UI-11 | Notifications & unlock toasts | P1 | 3 | Low | S | PRG-04 |
| UI-12 | Accessibility & onboarding | P1 | 4 | Medium | M | UI-07 |

### W4 · Progression (8)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| PRG-01 | Player profile schema & versioning | P1 | 2 | Critical | M | PLT-08 |
| PRG-02 | Persistence layer (session-safe, migrations) | P1 | 2 | Critical | L | PRG-01 |
| PRG-03 | Match & weapon statistics tracking | P1 | 2 | High | M | PRG-01, CMB-13 |
| PRG-04 | Weapon XP & unlock pipeline | P1 | 3 | High | M | PRG-02, CMB-02 |
| PRG-05 | Loadout service (save/equip/validate) | P1 | 3 | High | M | PRG-02, CMB-02 |
| PRG-06 | Mastery challenges & camo unlocks | P1 | 3 | Medium | L | PRG-04 |
| PRG-07 | Account level & cosmetics inventory | P1 | 4 | Low | M | PRG-02 |
| PRG-08 | Progression anti-abuse rules | P1 | 3 | Medium | S | PRG-04, MOD-01 |

### W2b · Gunsmith (4)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| WPN-01 | Attachment schema & modifier system | P2 | 3 | High | L | CMB-02, PRG-05 |
| WPN-02 | Attachment budget & dominance validator | P2 | 3 | Medium | M | WPN-01, BAL-05 |
| WPN-03 | Gunsmith UI | P1 | 3 | High | L | WPN-01, UI-01 |
| WPN-04 | Loadout UI | P1 | 3 | High | M | PRG-05, UI-01 |

### W5 · Maps (10)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| MAP-01 | Map design spec & movement metrics sheet | P2 | 0 | Critical | S | MOV-11 (draft) |
| MAP-02 | Greybox kit & dev materials | P2 | 0 | High | M | MAP-01 |
| MAP-03 | Movement test room | P2 | 0 | Critical | S | MAP-02 |
| MAP-04 | Arena 01 blockout | P2 | 2 | Critical | L | MAP-01, MAP-03, MOV-13 |
| MAP-05 | Spawn system (zones, selection, protection) | P2 | 2 | Critical | M | CMB-13, MOD-01 |
| MAP-06 | Sightline/cover/movement audit | P2 | 2 | High | S | MAP-04 |
| MAP-07 | Map performance budget & optimization | P2 | 4 | High | M | MAP-08 |
| MAP-08 | Arena 01 art/detail pass | P2 | 4 | Medium | L | MAP-04 |
| MAP-09 | Arena 02 | P2 | 4 | Medium | L | MAP-01, MAP-06 |
| MAP-10 | Map pool & rotation config | P2 | 4 | Low | S | MOD-08 |

### W6 · Balance (8)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| BAL-01 | TTK & damage target spec (v0 hypotheses) | P2 | 0 | Critical | S | — |
| BAL-02 | Weapon role matrix & range bands | P2 | 2 | High | S | BAL-01, CMB-02 |
| BAL-03 | Movement ↔ accuracy penalty table | P2 | 1 | High | S | MOV-03, CMB-07 |
| BAL-04 | Balance telemetry thresholds & review loop | P2 | 2 | High | M | QA-02 |
| BAL-05 | Attachment balance rules & sidegrade budget | P2 | 3 | Medium | S | WPN-01 |
| BAL-06 | Spawn balance review | P2 | 2 | Medium | M | MAP-05, QA-02 |
| BAL-07 | Tuning patch process (versioned sheets) | P2 | 2 | High | S | CMB-02 |
| BAL-08 | Competitive integrity rules (input/FOV/hitbox) | P2 | 4 | Medium | S | BAL-02 |

### W7 · Modes & match flow (8)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| MOD-01 | Match state machine & server lifecycle | P2 | 2 | Critical | L | PLT-03 |
| MOD-02 | Team assignment & auto-balance | P2 | 2 | High | M | MOD-01 |
| MOD-03 | TDM rules, scoring, win condition | P2 | 2 | High | M | MOD-01 |
| MOD-04 | Respawn flow integration | P2 | 2 | Critical | M | CMB-13, MAP-05 |
| MOD-05 | Join/leave mid-match handling | P2 | 2 | Medium | S | MOD-01 |
| MOD-06 | Queue / matchmaking MVP | P2 | 3 | Medium | M | MOD-07 |
| MOD-07 | Match results & post-match flow | P2 | 2 | High | M | MOD-03, PRG-03 |
| MOD-08 | Mode config data structure | P2 | 2 | High | S | MOD-01 |

### W8 · QA, telemetry, playtest (7)
| ID | Task | Owner | Phase | Prio | Cx | Depends on |
|---|---|---|---|---|---|---|
| QA-01 | Playtest protocol, log template, metric definitions | P1 | 0 | High | S | — |
| QA-02 | Telemetry service (client+server events) | P2 | 2 | High | M | PLT-03 |
| QA-03 | Automated smoke tests in CI | P1 | 2 | High | M | PLT-02, PLT-03 |
| QA-04 | Multiplayer & latency test procedure | P1 | 2 | High | S | NET-02, MOV-09 |
| QA-05 | Performance budget & profiling procedure | P2 | 3 | Medium | M | MAP-07 |
| QA-06 | Bug triage & severity policy | P1 | 0 | Medium | S | — |
| QA-07 | Security/exploit review checklist | P1 | 1 | High | S | NET-03 |

---

## Load summary

| Workstream | P1 | P2 |
|---|---|---|
| Platform + netcode infra | 10 | 2 |
| Movement | 14 | 0 |
| Combat | 0 | 19 |
| UI/UX | 12 | 0 |
| Progression + Gunsmith | 10 | 2 |
| Maps | 0 | 10 |
| Balance | 0 | 8 |
| Modes | 0 | 8 |
| QA/Telemetry | 5 | 2 |
| **Total** | **51** | **51** |

Raw counts are balanced; **sequential load is not** — see `05-responsibility-matrix.md`, §4.
