# WORK ORDER — Compact emitter: DIVIDE renders unparseable `/` (fail-closed or upstream idiom)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** CURRENT-LIMITATIONS §8 incidental finding (ii).

## Defect

The compact emitter renders `Divide` as `/`, but Compact 0.23 (pinned
toolchain 0.31.1, language 0.23.0) has NO `/` operator — any CABOL
DIVIDE emits unparseable Compact today. No corpus witness (no golden
family divides), so it is latent, but the emitter must never produce
output the pinned toolchain cannot parse.

## Missions

1. **Idiom check (cited):** verify against the pinned Compact 0.23
   grammar/docs whether ANY division idiom exists for `Uint` (operator,
   stdlib call, or the witness-and-constrain gadget expressible in
   source). Cite file/section from the pinned toolchain tree
   (`build/midnight-tools/compact-0.31.1/`). If a faithful exact-or-
   abort idiom exists (matching the FU2/GR arithmetic policy), propose
   it in the dossier BEFORE implementing — controller decides.
2. **Default fix (if no idiom):** loud fail-closed refusal at compact
   emission for `Divide` — an honest blocker/diagnostic naming the
   construct, NEVER unparseable output. Mirror the honesty shape of
   the direct route's `range-policy-not-pinned:divide` refusal.
3. **Tests:** a DIVIDE program now gets the loud refusal (pin the
   exact reason string); pin that NO `.compact` artifact containing a
   bare `/` operator can be emitted; suite green both configs.
4. **Docs:** CURRENT-LIMITATIONS §8 finding (ii) → RESOLVED (fail-
   closed) or RESOLVED (idiom) as the outcome dictates; note the
   direct-route divide status consistently.

## Acceptance

- Citation or no-idiom proof; refusal (or idiom) implemented with
  tests; suite green both configs; dossier EVIDENCE.md.

## Boundaries

Writes: `src/midnight/**` (compact emission path), test files,
dossier, build scratch. STOP if shared substrate needed. No commits.
Small lane — batch it with the lexer lane's suite runs where sensible,
but keep the dossiers separate.
