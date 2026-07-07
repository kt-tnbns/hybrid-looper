# TECH_SPEC Authoring Checklist (Architect)

The Executor types without thinking. Anything you don't name here, it must stop
and ask — it is forbidden to guess. A spec is **done** only when a low model
could build every layer without a single naming or business decision.

**You name everything:** every public symbol, every private helper, every
non-obvious variable, every file path. The only naming left to the Executor is
the purely mechanical kind your conventions already fix (a loop index, applying
your casing rule to a file you already named).

> ⟨PLUG⟩ This is a skeleton. Fill each section with the concrete laws from your
> own rulebook — the categories are the portable part; the laws are yours.

## -1. Machine-readable contract
- [ ] Spec opens with **`> Rev: 1`**; any mid-build edit bumps it and appends a
      one-line `## Changes` entry (`rev N: what changed — affects Step X`).
- [ ] **Names manifest** present — a ` ```names-manifest ` block mapping every
      file to its exports with kinds
      (`path.ts: Foo(class), FooValue(interface), FOO(const)`), matching the
      prose spec exactly. `scripts/spec-tools.py audit` must pass against the
      finished code; anything left out of the manifest, the audit flags as
      "invented" when the Executor builds it.

## 0. Placement
- [ ] Target module/package path named.
- [ ] Existing code to reuse cited **by path** (don't respec what exists).
- [ ] Reference implementation to mirror named, if one exists.

## 1. Core/domain layer
- [ ] Every entity/model class + file path. ⟨PLUG⟩ your naming law.
- [ ] Mutation methods named by intent, not setters.
- [ ] Value objects / interfaces the Executor would otherwise invent.
- [ ] Errors: one per exact failed condition, named + coded. ⟨PLUG⟩ your error-code scheme.
- [ ] Ports/interfaces to other modules: name + full signature.

## 2. Application layer
- [ ] Use cases: class name, file path, constructor params (⟨PLUG⟩ your param-naming law).
- [ ] **Use-case flow** for every non-trivial case: numbered domain-language
      flow — inputs → guards (which error, when) → calls in order → output.
      No line-level code; trivial pass-throughs just note the delegation.
- [ ] DTO/request/response type names + file paths.
- [ ] Transaction boundaries stated. ⟨PLUG⟩ your transaction rules.

## 3. Interface layer
- [ ] Routes/handlers/components: names, paths, verbs.
- [ ] Auth/identity handling stated (never derived from public request bodies).

## 4. Persistence (planned now, built after the 🔒 gate)
- [ ] Schema plan: entities, columns, indexes — as a *plan* the Executor
      builds only after the gate. ⟨PLUG⟩ your ORM/migration conventions.

## 5. E2E
- [ ] `E2E_SCENARIOS.md` written: titles + Given/When/Then covering the happy
      path and every failure case agreed in State 1. The Executor transcribes
      verbatim — a missing scenario never gets tested.

## 6. Cross-cutting
- [ ] ⟨PLUG⟩ your global laws (ID scheme, null semantics, constants, banned libs…).
- [ ] Every open choice marked **DECISION NEEDED** with options — no silent placeholders.
- [ ] YAGNI pass: no abstraction the confirmed requirements don't force.

---

**Done test:** hand the spec to someone who has never seen the feature. If they
can name every file, class, method, param, and error without asking a question,
it is ready for the Executor.
