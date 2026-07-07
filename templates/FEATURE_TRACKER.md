# 🚀 Feature Tracker: [Feature Name]

> **Single source of truth for this feature.** Every tool (Architect / Executor /
> Medic) and every human reads this file FIRST and updates it LAST. Never hold
> state in memory. Timestamps come from `scripts/handoff-log.sh` — never from a
> model's guess.

| Field | Value |
|---|---|
| **Feature dir** | `<features-dir>/{feature-name}/` |
| **Current phase** | [e.g. Phase 2 · Step 4] |
| **Active tool** | [Architect / Executor / Medic / Human] |
| **Created** | [via `date +"%Y-%m-%d %H:%M"`] |
| **Last updated** | [synced by handoff-log.sh] |

---

## 📝 AI Handoff Context — READ THIS FIRST

- **What was just completed:** […]
- **Next immediate task:** […]
- **Which tool should pick this up:** [Architect / Executor / Medic / Human]
- **Built against spec rev:** [N — must match `TECH_SPEC.md`'s `> Rev:` header; on mismatch read its `## Changes` first]
- **Latest gate evidence:** [paste the `GATE RESULT` block from `scripts/gate.sh` here]
- **Technical constraints & notes:**
  - Schema-last: no persistence work until the 🔒 gate passes.
  - Use exact names from the spec docs — never invent.
  - [Feature-specific constraints…]
- **Known blockers / bugs:** [None / describe — isolated bugs go to the Medic.]
- **Open DECISION NEEDED items:** [None / list.]

---

## 📚 Document Index

| Doc | Owner | Status |
|---|---|---|
| `PRODUCT_REQUIREMENTS.md` | Architect (State 1) | [ ] |
| `TECH_SPEC.md` | Architect (State 2) | [ ] |
| `API_CONTRACT.md` | Architect (State 2) | [ ] |
| `E2E_SCENARIOS.md` | Architect (State 2) | [ ] |
| `FEATURE_TRACKER.md` | Shared | ✅ this file |

---

## ✅ Phase Gate Checklist

Tick the box, then stamp who + when (`date +"%Y-%m-%d %H:%M"`).

### Phase 1 — Blueprint · Architect
- [ ] **State 1 — Business interview** → `PRODUCT_REQUIREMENTS.md` · [tool] · [time]
- [ ] **State 2 — Tech design** → `TECH_SPEC.md` + `API_CONTRACT.md` + `E2E_SCENARIOS.md` · [tool] · [time]
- [ ] **State 3 — Handoff prep** — tracker generated, docs verified unambiguous · [tool] · [time]

### Phase 2 — Non-persistence build · Executor
- [ ] **Step 4 — Core/domain layer** — gate passed — PR `#___` · [tool] · [time]
- [ ] **Step 5 — Application layer** — gate passed — PR `#___` · [tool] · [time]
- [ ] **Step 6 — Interface layer** — gate passed — PR `#___` · [tool] · [time]

### Phase 3 — Approval
- [ ] **Step 7 — Design-slice review** passed — **🔒 PERSISTENCE GATE CLEARED** · [tool] · [time]

### Phase 4 — Persistence & E2E · Executor
- [ ] **Step 8 — Persistence** — generated migrations only — gate passed — PR `#___` · [tool] · [time]
- [ ] **Step 9 — E2E** — scenarios implemented verbatim — gate passed — PR `#___` · [tool] · [time]

### Phase 5 — Ship
- [ ] **Step 10 — Final review** passed · [tool] · [time]
- [ ] **Step 11 — Learnings** routed into rules (if any) · [tool] · [time]
- [ ] **Step 12 — Shipped** 🎉 · [tool] · [time]

---

## 🔗 PR Tracking

| Slice | PR | Status |
|---|---|---|
| Core (Step 4) | [pending] | [ ] |
| Application (Step 5) | [pending] | [ ] |
| Interface (Step 6) | [pending] | [ ] |
| Persistence (Step 8) | [pending] | [ ] |
| E2E (Step 9) | [pending] | [ ] |

---

## 🧭 Handoff Log (append-only — newest at BOTTOM; keep this the last section)

Log via `handoff-log.sh <Tool> "<Step>" "<summary incl. what's next>"` — the
script appends here and needs this table to end the file.

| When | Tool | Step | Summary |
|---|---|---|---|
