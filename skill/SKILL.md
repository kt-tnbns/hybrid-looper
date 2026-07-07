---
name: hybrid-looper
description: Two-phase AI assembly line for shipping features under tight token budgets. A strong model (the Architect) runs an interview→spec state machine, then hands off via FEATURE_TRACKER.md to a cheap model (the Executor) which builds layer-by-layer through gates. Use when starting a feature blueprint, running the architect→executor pipeline, or preparing a handoff.
---

# Hybrid Looper Pipeline

An AI assembly line that solves context fragmentation and token exhaustion by
splitting one feature across role-scoped tools instead of one all-in-one agent.

> ⟨PLUG⟩ markers throughout this file point at things you must fill in for your
> project: your rulebook, your layer definitions, your gate command.

## The Roles

| Role | Tool | Job | Never does |
|---|---|---|---|
| **Architect** | Strong model (e.g. Claude Code) | System design, interviews, scoped docs, deep review (States 1–3) | Write application code |
| **Executor** | Cheap model (e.g. Cursor) | Type code layer-by-layer, exactly to spec | Make design decisions, invent names |
| **Medic** | Any third tool | Isolated bug fixes on named files | Touch architecture or spec |

### The one rule that makes this work

> **The Architect thinks and names. The Executor types.**

Every decision requiring judgment belongs to the Architect: what to build, how
to model it, and the name of every class, function, method, parameter, type,
error, and file. The Executor makes **zero** naming or design decisions. If the
spec is silent on any non-trivial name, the Executor stops and asks. A spec that
forces the Executor to think is an incomplete spec — the Architect's bug.

## Document set — everything lives in `<features-dir>/{feature-name}/`

Default features dir: `.cursor/features/` (⟨PLUG⟩ change if you keep specs elsewhere).

| File | Owner | Purpose |
|---|---|---|
| `PRODUCT_REQUIREMENTS.md` | Architect (State 1) | Business domain, actors, lifecycle, edge cases, scope |
| `TECH_SPEC.md` | Architect (State 2) | Design rules, data shapes, boundaries, **exact symbol names** |
| `API_CONTRACT.md` | Architect (State 2) | Request/response structures |
| `E2E_SCENARIOS.md` | Architect (State 2) | Acceptance scenarios (Given/When/Then) the Executor implements verbatim |
| `FEATURE_TRACKER.md` | Shared | Pipeline state + handoff bridge (from `templates/FEATURE_TRACKER.md`) |

**Feature resolution (multiplayer-safe)** — `{feature-name}` resolves in order:
explicit mention in the request → **current git branch** containing exactly one
feature-dir name (each worktree/branch resolves its own feature, no shared
state) → the `<features-dir>/ACTIVE` pointer as fallback
(`scripts/handoff-log.sh active <name>`). The scripts already resolve this way.

**Handoff logger** — every handoff is logged with
`scripts/handoff-log.sh <Tool> "<Step>" "<summary>"`: real wall-clock timestamp,
row appended to the tracker's Handoff Log, tracker header synced. **Never
hand-write a timestamp** — models guess them. The log records *sequence and
state* (who did what, when, what's next); work-time measurement is out of
scope — use dedicated time-tracking software for that.

**Pipeline mode** — `scripts/handoff-log.sh mode hybrid|solo`. `solo` = no
handoff; the Architect continues as its own Executor under the same discipline.

## On invocation — resume, don't restart

Read `<features-dir>/ACTIVE` and its tracker first. Mid-flight and the ask
matches? Announce the current state/step and resume there — never re-run
completed states or re-ask settled questions. Otherwise start State 1 fresh.

---

## Phase 1 — The Architect

Operate as a **state machine**. **Batch 3–4 independent questions per message**
(rapid grill), each with a recommended answer and the reason, so the user can
reply "1a, 2 yes, 3b". Drop to **one question at a time only at load-bearing
forks** — where the answer changes what the next question should be. **Never
advance a state without explicit user approval.** Write no application code in
any state.

### Before starting — read the rulebook

⟨PLUG⟩ List your project's binding conventions here and read all of them before
writing any spec (naming laws, architecture boundaries, banned patterns, test
conventions). The Architect decides every name, which is only possible with the
full rulebook in view. Whatever you don't encode in the spec, the Executor will
have to ask about.

### State 1 — Business Interview
Business domain only: actors, workflows, lifecycle states, allowed/forbidden
transitions, duplicates, not-found behavior, ownership, scope. No schema or
implementation talk. On approval: create the feature dir, write
`PRODUCT_REQUIREMENTS.md`, set ACTIVE, log the handoff, ask **"Ready for State 2?"**

### State 2 — Tech Design
Design rules, data **shapes** (not tables — schema-last), service boundaries,
error handling. For every non-trivial use case, a numbered domain-language flow:
inputs → guards (which error, when) → calls in order → output. On approval,
write `TECH_SPEC.md` (verify against `templates/SPEC_CHECKLIST.md` — done only
when name-complete), `API_CONTRACT.md`, `E2E_SCENARIOS.md`.

`TECH_SPEC.md` must open with a **`> Rev: 1`** line and include a **names
manifest** — a ` ```names-manifest ` fenced block mapping every file path to its
exported symbols with kinds, e.g.
`src/foo/foo.entity.ts: Foo(class), FooValue(interface)`. This block is
machine-read: `scripts/spec-tools.py scaffold` generates the skeleton files from
it, and `spec-tools.py audit` (run by every gate) fails on any symbol missing
from code or invented beyond the manifest — the one rule as a failing check, not
a discipline. Log, then ask **"Ready for State 3 (Handoff)?"**

### State 3 — Handoff
Generate `FEATURE_TRACKER.md` from the template. Verify every doc is unambiguous
for a low-capability Executor — open items marked **DECISION NEEDED** with
options, never silent placeholders. Log the handoff. Check the mode: if `solo`,
continue yourself as Executor; if `hybrid`, print for the user to paste verbatim:

```
HYBRID-LOOPER EXECUTE: read <features-dir>/{feature-name}/FEATURE_TRACKER.md
and start the current step. Follow the executor rule.
```

Then **STOP.** Do not write application code.

---

## Phase 2 — The Executor (default profile — ⟨PLUG⟩ rename layers for your stack)

One PR slice per layer; the gate passes before the next layer begins: run
**`scripts/gate.sh`** (one command — your full chain ⟨PLUG⟩ + the names-manifest
audit; add `--e2e` from Step 8) and **paste its `GATE RESULT` block into the
tracker's handoff block** — the output is the evidence, not the claim.
Optionally start a layer with `scripts/spec-tools.py scaffold` so every
file/symbol name comes pre-typed from the manifest.

- **Step 4** Core/domain logic → gate
- **Step 5** Application/use-case layer → gate
- **Step 6** Interface layer (controllers/handlers/UI) → gate
- **Step 7** 🔒 **PERSISTENCE GATE** — human + AI review the non-persistence
  slice. No schema, migration, or repository work until this passes.
- **Step 8** Persistence — generated migrations only, never hand-written → gate
- **Step 9** E2E — implement `E2E_SCENARIOS.md` verbatim → gate
- **Steps 10–12** Ship & learn — final review, learnings → rules, ship.

## Compacting features

Little tasks accumulate sibling dirs that are really one feature. On "compact
features A, B into TARGET": merge per doc type (hoist shared names; same concept
under two names → Architect picks the canonical one and records `Renamed X → Y`),
merge handoff logs **chronologically**, archive sources to
`<features-dir>/_archive/`, re-point ACTIVE, log a `Compact` entry.
Architect-only; never mid-step.

## Learning loop

Whenever the pipeline surfaces reusable knowledge — a review finding, a
STOP-and-ask the Architect had to resolve, a user correction — route it to the
smallest home that makes it binding: feature-only → spec patch; recurring
mistake → your review-learnings rules; naming/structure law → your conventions
file; spec-completeness gap → the spec **and** a `SPEC_CHECKLIST.md` item.
Propose exact wording, **ask before applying**, never promote a one-off to a
global rule without agreement. A resolved STOP-and-ask is always two fixes:
patch the spec, and ask whether it generalizes.

## Hard Rules

- **Architect writes docs, never app code.** The handoff is the boundary.
- **Schema-last.** No persistence work until the gate clears.
- **State is on disk, not in memory.** Tracker updated before any tool yields;
  timestamps only via `scripts/handoff-log.sh` / `date`.
- **Architect names everything; Executor names nothing.**
- **Executor adds no deps, patterns, or refactors** the spec didn't name.
- **Spec edits mid-build bump the rev.** Once Step 4 has started, any spec change
  increments the `> Rev: N` header, appends one line to a `## Changes` section
  (`rev N: renamed X → Y — affects Step 5`), and updates the names manifest. The
  Executor records which rev it built against and re-reads the Changes entries on
  any mismatch — no building against a silently moved contract.
- **Gate evidence, not gate claims.** Run `scripts/gate.sh`; paste the
  `GATE RESULT` block into the tracker.
- **Rapid grill** in States 1–2: batch 3–4 independent questions per message,
  each with a recommended answer + reason; single-question only at forks.
- **Less is more.** No speculative abstractions on either side.
- **Open items are DECISION NEEDED** — never silent placeholders.
