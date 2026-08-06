# S4 — Witness placement (host derivation vs on-chain recheck)

> Scope: CardaLog M3 prototype. States the invariant the prototype
> already upholds and the one the surface frontend must preserve when it
> lowers real rules. Short by design — this is a placement note, not a
> spec.

## The invariant

A CardaLog **witness** is untrusted input that narrows search. A
**proof/derivation label** is a host-side explanation of *why* a goal
held. Neither is ever trusted on chain:

> Acceptance is decided by a derivation against the transaction's own
> facts. A label names the derivation; it does not substitute for it.
> (dossier §12.2, §9 "closed world".)

Concretely, for every accept path there must be a **recheck** of the
goal relation against the current fact base, independent of any label
string.

## Where each check lives today (M3)

| Concern | Lives | Mechanism |
|---|---|---|
| Fact base + rule saturation (finite join) | **host** | `RelCore.saturate` — nested-loop join over finite extensions, capped at `max_steps`; nonrecursive rules converge in one step |
| Goal decision (holds / ¬holds) | **host** | `RelCore.goal_holds` on the saturated base |
| Derivation label | **host** | `RelCore.witness_label` — `witness:P(..)` / `witness:missing:P(..)` |
| Label recheck | **host** | `RelCore.witness_recheck` — requires the success form **and** `goal_holds` for the named atom |
| On-chain accept/reject | **on-chain (compiled)** | `compile_policy` lowers the host-decided boolean to `halt` / `error` via `Cps_builder` under `No_fields` |

The compiled program contains **no relational engine**: no trail, no
choicepoints, no search. It is a plain accept/reject validator whose
boolean was fixed host-side from the transaction's facts.

## What stays forbidden

- Unbounded search, recursive/stratified engine in UPLC or CPS.
  `RelCore.saturate` raises if it does not converge within
  `max_steps` rather than emit a partial derivation.
- Trusting a label because it parses as `witness:P(..)`. `witness_recheck`
  re-derives `goal_holds`; the string is for humans and reject messages.
- A compiled program that re-derives relations on chain. The M3 policy
  compiles the *decision*, not the *search*.

## What the surface frontend must preserve

When real CardaLog syntax lowers to this substrate:

1. **Range-restriction stays the host safety net.** `check_mode` enforces
   that every head variable appears in a positive body atom. The
   frontend's mode checker (dossier §7.2) is the user-facing version of
   the same rule; both must agree.
2. **Witness fields are rechecked against transaction evidence.** A
   redeemer `output_indices` field, once introduced, must be validated
   against the decoded `ScriptContext` relations — not against the label.
   The dossier's `CLOG-E3105` diagnostic ("witness field accepted but
   never checked") is the compile-time guard.
3. **Negation-as-failure** (when added, dossier §9) is a host membership
   test on a fully-derived finite relation — never an on-chain search.
4. **The compiled artifact is purpose-tagged.** `compile_policy` stamps
   `Script_context.Spending`; other purposes reuse the same host→CPS
   lowering, only the context shape differs.

## Why this placement is sound

The fact base is finite because its only sources are the decoded
datum/redeemer/parameters and the `ScriptContext` (dossier §5.1). A
finite base under nonrecursive rules has a finite, unique least model;
saturating it host-side and compiling only the decision is therefore
complete for accept/reject and introduces no search on chain. The label
adds auditability without adding trust — exactly the separation the
dossier requires (§12.3 "proof-carrying redeemer policy").
