# Hybrid Looper

**CI/CD for AI-assisted development.** An AI assembly line that splits feature
work across role-scoped AI tools — an expensive model that thinks, a cheap model
that types — with contract docs, approval gates, and on-disk state carrying the
work between them.

Nobody ships code straight to production without a pipeline. Yet most AI-assisted
development lets one chat session design, build, and review in a single blur —
then loses everything when the context window fills. Hybrid Looper is the
pipeline: staged, gated, resumable, and cheap where it can be.

```
 ┌────────────┐   contract docs    ┌────────────┐
 │ ARCHITECT  │ ─────────────────▶ │  EXECUTOR  │
 │ strong AI  │   + tracker on     │  cheap AI  │
 │ thinks,    │     disk           │  types,    │
 │ names      │ ◀───────────────── │  never     │
 │ everything │   blocked? yields  │  invents   │
 └────────────┘     back           └────────────┘
        │            ▲                    │
        ▼            │ surgical bugs      ▼
   learning loop  ┌──────┐          layer gates +
   → your rules   │MEDIC │          🔒 approval gate
                  └──────┘
```

## The one rule

> **The Architect thinks and names. The Executor types.**

Every judgment call — what to build, how to model it, and the name of every
class, function, parameter, error, and file — belongs to the Architect and lives
in the spec. The Executor makes **zero** design or naming decisions; if the spec
is silent on a non-trivial name, it stops and asks. A spec that forces the
Executor to think is an incomplete spec — the Architect's bug, not the Executor's.

This is what makes a cheap model safe to use: it never has to be smart.

## The pipeline as CI/CD

| CI/CD concept | Hybrid Looper equivalent |
|---|---|
| Build artifact | Spec docs (`TECH_SPEC.md`, `API_CONTRACT.md`, `E2E_SCENARIOS.md`, …) |
| Artifact version | `> Rev: N` header + `## Changes` log — mid-build spec edits bump the rev; the Executor never builds against a silently moved contract |
| Pipeline stages | Layered build steps, one reviewable PR slice each |
| Stage tests | `scripts/gate.sh` — your full chain in one command, printing a `GATE RESULT` block pasted into the tracker as evidence |
| Contract test | Names-manifest audit (`scripts/spec-tools.py audit`) — fails on any symbol the Executor skipped or invented; the one rule as a failing check |
| Manual approval step | 🔒 **Persistence gate** — no DB schema work until the design slice passes human review |
| Pipeline trigger | Verbatim handoff prompts (`HYBRID-LOOPER EXECUTE: …`) — copy-paste, machine-detectable |
| Pipeline state | `FEATURE_TRACKER.md` — gates, handoff block, append-only log; any tool resumes from disk |
| Observability | Handoff log — who did what, when, what's next; timestamps scripted so models never guess the time |
| Retrospective → config | Learning loop — resolved questions and review findings become rules both tools inherit |

## How a feature flows (default profile — swap for your stack)

1. **States 1–3 · Architect** — business interview → tech design (schema-last,
   name-complete) → handoff prep. Each state ends with your explicit approval.
2. **Steps 4–6 · Executor** — Domain → Application → Presentation, one PR slice
   per layer, gate after each. No persistence code exists yet.
3. **Step 7 · 🔒 Gate** — human + AI review the running design. Only now may
   schema, migrations, and repositories be built.
4. **Steps 8–9 · Executor** — Persistence (generated migrations only) → E2E
   scenarios implemented *verbatim* from the Architect's `E2E_SCENARIOS.md`.
5. **Steps 10–12 · Both** — final review, learnings routed into your rules, ship.

Schema-last is the flagship opinion: deciding behavior before tables keeps the
expensive rework (migrations, data) behind the cheapest review. If your stack
layers differently, rename the steps — the gates and roles are the invariant.

## Install (two tools, five minutes)

```sh
# 1. The Architect skill → your strong-model tool (Claude Code shown)
cp -r skill    <your-repo>/.claude/skills/hybrid-looper
# (Cursor-first? put it in .cursor/skills/ and symlink — one source of truth.)

# 2. The Executor protocol → your cheap-model tool (Cursor shown)
cp rules/executor.template.mdc  <your-repo>/.cursor/rules/hybrid-looper-executor.mdc

# 3. Templates + the scripts (handoff logger, gate runner, manifest tools)
cp -r templates scripts  <your-repo>/.claude/skills/hybrid-looper/

# 4. Fill the slots
#    Every file marked ⟨PLUG⟩ points at YOUR rulebook: your naming conventions,
#    your layer definitions, your gate chain (the CMDS array in scripts/gate.sh).
#    The pipeline is the concept; the rules are yours.
```

Then: tell your strong tool *"use the hybrid-looper skill"* and start State 1.
When it prints the kickoff prompt, paste it into your cheap tool. That's the
whole handoff.

## What's in the box

| Path | What it is |
|---|---|
| `skill/SKILL.md` | Architect state machine: rapid-grill interviews, spec docs (rev + names manifest), handoff, resume, solo/hybrid mode, compaction, learning loop |
| `rules/executor.template.mdc` | Executor protocol: read tracker first, obey spec names verbatim, stay in layer, no new deps/patterns, gate evidence, update tracker before yielding |
| `templates/FEATURE_TRACKER.md` | Pipeline state: gates, handoff block (spec rev + gate evidence), PR table, append-only handoff log |
| `templates/SPEC_CHECKLIST.md` | Name-completeness checklist skeleton (incl. the machine-readable contract: rev + names manifest) — fill with your conventions |
| `templates/MEDIC_PROMPT.md` | Dispatch template for surgical bug fixes by a third tool |
| `scripts/handoff-log.sh` | Handoff logger: real timestamps, branch-derived feature resolution, active-feature pointer, mode switch |
| `scripts/spec-tools.py` | Names-manifest tools: `scaffold` pre-types every file/symbol from the spec; `audit` fails the gate on skipped or invented symbols |
| `scripts/gate.sh` | The layer gate as one command: your ⟨PLUG⟩ chain + the audit, printing a paste-able `GATE RESULT` evidence block |

## FAQ

**Why not one strong model for everything?** Cost and context. Thinking is a
small fraction of the tokens; typing is most of them. The split spends the
expensive context on decisions and lets a cheap model transcribe — and because
state is on disk, neither session needs to hold the whole feature.

**What if the Executor is smarter than expected?** Doesn't matter. The protocol
forbids it from using that intelligence for design. Predictability beats
brilliance in the typing seat.

**Solo mode?** `scripts/handoff-log.sh mode solo` — same states, same docs, one
tool plays both roles. The contract docs still pay for themselves as the record.

**Does it track work time?** No — deliberately out of scope. The handoff log
records *sequence and state* (who did what, when, what's next) so any tool can
resume from disk; measuring hours belongs to dedicated time-tracking software.
The one law that remains: models never hand-write timestamps — the script and
`date` stamp them.

**This feels heavy — where do I start?** With its simpler ancestor:
**[looper](https://github.com/kt-tnbns/looper)** — the same gated-states philosophy in
one tool, six states, zero infrastructure. Graduate here when token cost or
context exhaustion starts to hurt.

## License

MIT — see [LICENSE](LICENSE).
