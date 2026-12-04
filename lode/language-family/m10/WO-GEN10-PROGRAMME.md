# GEN-10 — remaining CONTEXT / purpose / mixed-primitive holes

**Law (same as GEN-1–GEN-9):** general languages, SC-scoped. Fail closed
rather than emit another contract’s residual.

GEN-5…GEN-7 covered structural minting, hashlock, and purpose-gated
accept. These holes remain **inside** the languages:

## Slice 10

1. **AdaBasic CONTEXT minting.** Structural
   `VALIDATOR Main MINTING` + `TRANSACTION_MINTS_EXACTLY_ONE()` compiles
   (GEN-5). `CONTEXT` + `WITH SCRIPT AS MINTING` + the same REQUIRE
   still falls through to **ABAS-E2402**. GEN-10: CONTEXT minting of
   enrolled mint/authority legs compiles. Empty CONTEXT minting ACCEPT
   (no mint REQUIRE) stays E2402.

2. **CardaLog typed purpose.** GEN-7 user-head `go.` is Spending
   always-accept. There is still **no** typed fact for certifying /
   rewarding / voting / proposing. GEN-10: a Cardano-primitive purpose
   atom (not an FC* name) that purpose-gates always-accept, e.g. a
   declared `script_purpose` / kernel purpose projection — **not**
   `purpose("fc00")`. If the surface cannot state purpose without a
   catalog, fail closed with a located “purpose unstated” error rather
   than silently Spending.

3. **Karda purpose.** No purpose keyword. Minting is inferred from
   mint/authority legs (GEN-5/7). GEN-10: either a small source
   purpose spelling for always-accept on non-Spending purposes, or
   keep inference and **prove** mixed spending+mint/authority still
   fail-closes (already GEN-5/7). Prefer a purpose spelling if it is
   one keyword, not a flagship name.

4. **Mixed enrolled primitives that still fail for catalog reasons.**
   - Karda `sha256' + validity` is KARD-E2216 (“not yet lowered”) —
     fail-closed, honest. Leave it unless a real enrolled residual
     exists.
   - AdaBasic CONTEXT `SHA2_256_EQ` already works with binders; GEN-6
     added structural literals. Prove CONTEXT hashlock + signer.
   - CardaLog named `try_fc05_*` / `try_fc06_*` remain fallbacks. GEN-10
     does **not** delete them. Prove a user-named two-arm Constr
     dispatch (GEN-2 tags + GEN-3 names) still does not require
     `fc05_claim` as the only path (GEN-2 dispatch already did vault
     layout; this is the remaining **named head** on dispatch).

5. Fail closed if this slice cannot lower. Never emit a vault/HTLC
   residual for a minting CONTEXT or a purpose-gated accept.

## Lanes

| Lane | WO | Owns |
|------|----|------|
| PasCard | `WO-GEN10-PASCARD.md` | Characterization: remaining-purpose accept + minting + hashlock still compose; no new catalog |
| AdaBasic | `WO-GEN10-ADABASIC.md` | CONTEXT minting enrolled legs; CONTEXT hashlock + signer |
| Karda | `WO-GEN10-KARDA.md` | Purpose spelling **or** documented inference + mixed-leg fail-close tests |
| CardaLog | `WO-GEN10-CARDALOG.md` | Typed purpose atom **or** located “purpose unstated”; user-named Constr dispatch without `fc05_claim` head |

ACL per lane. TDD −/+. No push. No Co-authored-by.

## Slice 10 landed (2026-09-12)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | Characterization: remaining-purpose accept, mint+MintsExactlyOne, sha256, and minting+hashlock in one program still compose. |
| AdaBasic | CONTEXT `WITH SCRIPT AS MINTING` + `TRANSACTION_MINTS_EXACTLY_ONE` compiles. CONTEXT hashlock+signer compiles. Empty CONTEXT minting ACCEPT stays E2402. |
| Karda | `purpose: certifying` header + `require_always_accept` purpose-gates. Six V3 purposes only. Mixed spending+mint/authority still fail-closes. |
| CardaLog | Typed `purpose(certifying).` / `script_purpose(proposing).` purpose-gate always-accept. User-named `take`/`drop` Constr dispatch without `fc05_claim`. `purpose("fc00")` fail-closes CLOG-E2783. |

Focused suites: `test_gen10_context_purpose` on all four lanes.

Not done: bounded extra Horn (GEN-11). Karda `sha256' + validity` stays KARD-E2216.
