# Movement FPS — Development Operating System
Planning artifacts derived from the Miro board export (`Movement FPS — Concept & Roadmap.pdf`).
**Status:** read-only analysis. No Miro, GitHub, or game code was modified.

## Files

| File | What it is | Read it when |
|---|---|---|
| `01-project-audit.md` | What is decided, undefined, contradictory, and at risk | Before any planning decision |
| `02-master-breakdown.md` | Project → workstream → system → subsystem → task map | To understand where a task belongs |
| `03-master-backlog.md` | 102 tasks: owner, phase, priority, complexity, dependencies | To pick work |
| `03a-backlog-phase0-1.md` | Full task cards: foundation + movement | Starting Phase 0/1 |
| `03b-backlog-phase2.md` | Compact task cards: combat vertical slice | Starting Phase 2 |
| `03c-backlog-phase3-6-epics.md` | Epic-level scope, entry/exit conditions | Planning Phase 3+ |
| `04-roadmap.md` | Phases, critical path, gates, re-planning triggers | Checking "are we ready to move on" |
| `05-responsibility-matrix.md` | Ownership, decision rights, load analysis | Any dispute about who owns what |
| `06-dependency-map.md` | Interfaces between systems + failure modes | Before changing a shared system |
| `07-sprint-01.md` | The first two weeks, task by task | Day 1 |
| `08-open-questions.md` | 27 questions with deadlines and defaults | Before decisions are invented in code |
| `00-словарь.md` | Простые названия вместо кодов задач | Когда непонятно, что значит `MOV-03` |
| `decisions/001-персонаж.md` | Свой мотор + стандартное тело Roblox | Перед работой над движением |
| `decisions/002-сеть.md` | Предложенная сетевая модель | Перед G0/сетью |
| `contracts/` | Контракты v1: движение, бой, карты, матч | Перед кодом, который их использует |
| `qa/two-client-test.md` | Обязательная проверка двух клиентов | До закрытия G0 |
| `qa/g0-decision-packet.md` | Что подписать для G0 | Перед G0 |
| `bal/ttk-v0.md` | Гипотезы TTK и урона | Перед боевым срезом |
| `maps/movement-metrics-v0.md` | Числа движения и полигон | Перед тюнингом движения |

## Reading order

**Human, first day:** `01` → `04` → `05` → `07`.
**AI coding agent:** `AGENTS.md` (once created in PLT-05) → the task card → `06` for the interfaces it touches. Never the whole backlog.

## Conventions

- `[C]` confirmed by the board · `[P]` architect proposal, needs approval · `[OQ]` open question.
- Every task has exactly one owner. "Shared" applies to direction, never to a task.
- Numbers in `[P]` blocks are **starting hypotheses for tuning**, not decisions.
- A phase ends at a gate, never at a date.

## Integrity note

The Miro MCP server was not available during this analysis (`MCP server not found: miro`). All board content was read from the PDF export, which contains no comments, votes, timestamps or hidden frames. If the live board has changed since the export, `01-project-audit.md` §0 must be re-validated before Phase 1 starts.
