# REVIEW — CU-108-opshin-example-nft-minting-policy × cardalog (W3 r1)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed, route rejects)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- **Date:** 2026-09-27 (review executed 2026-09-28 session).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdicts ACCEPT | REVISE | REJECT).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.clog`
  (94 lines; sha256 verified below).
- **Source of record:** OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae,
  `examples/smart_contracts/nft_minting_policy.py` (31 lines; read in full; sha256
  verified below).

## Verdict header line

`CU-108-opshin-example-nft-minting-policy cardalog W3-r1 ACCEPT accepted-pending-route a6_confirmed`

## Evidence base — checks I ran myself

1. `shasum -a 256` artifact → `7dab221dc1e79b0bf5225d5905b8f9aa78427548eebf0faafaf385665a28a9d1`
   (equals the ask's pin).
2. `shasum -a 256` local corpus source → `32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3`
   (equals the pinned hash in the ask, the artifact header line 6, and SOURCE.md line 9).
3. Parse gate, run exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.clog`
   → exit **1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.clog:83:52-83:52: invalid character '['`
   — byte-identical to VERIFICATION.md's cardalog record (exit 1, mechanical state
   `parse-rejected-route-prelock`, same diagnostic). Reproduced, logged. I verified with
   awk that artifact line 83 column 52 is exactly the `[` of the `module/2` export list —
   the same locked-surface construct class the fixture itself fails on.
4. Control run, same route on the byte-locked fixture:
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit **1**, `CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`
   — matches the HARNESS.md 2026-09-22 baseline cited by style guide §"Read first" and by
   the artifact header. The route speaks the pre-lock surface; the artifact's rejection is
   route evidence, not an artifact defect.
5. `grep -rn "minting_script\|purpose(" examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/family_vesting_claim.clog`
   → no matches (exit 1). The "minting-purpose narrowing unattested in every canonical
   .clog" claim (header lines 36-38, LIMITATIONS.md cardalog section) is machine-confirmed.
6. `grep -rln "authority_spent\|mints_exactly_one"` over canonical + corpus `.clog` →
   FC04 `port.clog` (pre-lock residual, confirmed by reading it: `authority_spent("111…1", 0).`
   at line 3, `mints_exactly_one.` at line 4) and four corpus artifacts whose matches are
   comment-only. In CU-108 the only match is the header comment (line 51) — **no dead
   fact is fabricated**, exactly as the header and LIMITATIONS claim.
7. Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   exists (98184 bytes); extracted the LD-D1 passage: "export_validator/1 separately
   selects the UPLC entry and requires one input with semidet success: **a solution
   accepts; no solution rejects**", and the locked ordinary-Prolog form list
   ("module/2, use_module/1, predicate indicators, directives, compound terms,
   underscore-prefixed ignored variables, a clause, conjunction, and the final period"),
   plus the LD-D1–LD-D4 decision rows. The artifact's LD-D1 citations are accurate.
8. Read in full this session: the 31-line Python source; the 94-line artifact;
   the 20-line locked fixture; SOURCE.md / LIMITATIONS.md / VERIFICATION.md; the
   cardalog style guide; the rubric; FC04 `port.clog`; cardalog artifacts CU-017, CU-084,
   CU-201 (accepted pilots named by the ask) and CU-104, CU-095 (same-wave siblings).
9. Convention survey over all corpus `.clog` headers: lane ids are uniformly
   `w3-cu-NNNN-cardalog` in W3 (CU-108: `w3-cu-0108-cardalog`) and `w2-cu-NNNN-cardalog`
   in W2; the reviewer field reads `queued` or `queued (a senior review is pending; …)`
   in both pilot and W1/W2 accepted units — both forms are campaign-established, and no
   reviewer id is self-filled.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is traceable or recorded. Source legs vs
records (source read in full; line numbers verified):

| Source leg | Record |
|---|---|
| `derive_nft_name` `ref.id + bytes([ref.idx])` with `assert ref.idx < 256` (py:5-7) | header lines 17-19, 45-48; LIMITATIONS cardalog bullet 4 |
| purpose gate `isinstance(purpose, Minting)` / `assert False, "Invalid purpose"` (py:11-15) | header lines 20-22, 34-38; LIMITATIONS bullet 1 |
| redeemer = `initial_spend: TxOutRef` (py:17) | header line 16; LIMITATIONS bullet 2 |
| `mint[own_symbol].items()` census `len == 1` (py:18-19, typo "ore") | header lines 23-25, 42-45; LIMITATIONS bullet 3 (typo flagged in header line 24) |
| `minted_nft_amount == 1` (py:23) | header line 26; LIMITATIONS bullet 3 |
| name equality with derived name (py:24-26) | header lines 26-27; LIMITATIONS bullet 4 |
| `any(initial_spend == inp.out_ref …)` (py:28-30) | header lines 27-29, 49-52; LIMITATIONS bullet 5 |
| no signer / deadline / datum read | header lines 29-30 — verified against the source body |

No silent simplification: the reject-all posture is the CLG-17 rung (b) choice, declared
in the header (lines 55-71) with reasons, and every gapped leg is in LIMITATIONS.md.
Purpose is **minting** and is preserved (header line 32 `% purpose: minting`; no swap to
`spending_script`, no `_ScriptInfo` every-purpose match — both alternatives are named and
rejected with reasons at header lines 60-66). The ask's dual-purpose rule does not
trigger: this is a single-purpose source.

The posture judgment is correct under current law. The expressible subset is genuinely
empty: the minting-purpose constructor is unattested (check 5), the redeemer is a payload
(the locked fixture binds only `_Redeemer`, fixture:13 — read), the mint field, byte
concatenation/int-to-byte, and inputs membership expose no locked relation (CLG-15 gap
table; CU-201, an accepted pilot, records the same mint-field and inputs gaps). An
unconditional-accept clause would be CLG-17 rung (c), which is reserved for no-op-ish
source accepts — the one-shot mint policy is not one. The header's net-acceptance
sentence ("strictly stronger than the source — every context rejects where the source
conditionally accepts … nothing is accepted where the source rejects", lines 66-69) is
accurate and is restated in LIMITATIONS (cardalog bullet 6) as CLG-17 requires.

## Class 2 — Surface legality (blocking): PASS

Complete form inventory of the artifact's code (lines 83-87): `module/2` (fixture:1
shape; module name = unit snake id `cu108_opshin_example_nft_minting_policy`, matching
CU-201/CU-104 convention), `use_module(cardano_plutus_v3)` (fixture:2), `plutus(v3)`
(fixture:5), `export_validator(nft_mint/1)` (fixture:6), `%` comments only (CLG-01;
fixture:9). No datum module, no `traversal_bound`, no LD-D3 directives — each omission
is justified in-header (lines 73-81) on LD-D2 grounds (unused bounds are located
errors), matching the fixture-minus-datum pattern of CU-201/CU-084/CU-104.

The clause-less entry is sanctioned: CLG-17 ("When the whole policy is inexpressible,
reject-all and no-export are permitted postures: reject-all as the entry relation … and
no satisfying clause"); the authority's LD-D1 semantics ("a solution accepts; no
solution rejects" — check 7) make a clause-less entry reject-all, and the entry keeps
the required one-argument shape (`nft_mint/1`). Here no tag-fact ladder exists to keep
(the redeemer is a raw TxOutRef payload, not a tag enum — contrast CU-017's tag facts),
and no dead pre-lock fact is fabricated (check 6). No invented syntax, no foreign
family spelling, no `:- purpose/1`, no Mercury forms, no pre-lock FC04 residual facts.
The W3 minting-shell note in the ask concerns the pascard teaching route's FC04 forms;
the cardalog artifact composes no such forms with the `plutus(v3)` directive — the
directive itself is fixture-attested (fixture:5).

## Class 3 — Idiomaticity (quality): PASS (no findings)

Skeleton and order match the locked fixture exactly (CLG-02); entry name `nft_mint` is
policy-descriptive (CLG-14); header comment discipline follows the FC05 model quoted by
CLG-01 with the fixture's single-explanatory-comment style carried into the body
(lines 89-93); naming, layout, and the campaign provenance block are indistinguishable
in convention from the accepted pilots CU-201/CU-084/CU-017 and byte-shape-consistent
with same-wave CU-104. Non-idiomatic-but-legal constructs: none — there is no code
beyond the sanctioned skeleton.

Non-blocking observations (recorded, not scored):
- The header cites same-wave, not-yet-reviewed siblings (CU-104, CU-095) as "precedent"
  (lines 58-59, 75-76). The load-bearing authorities it also cites — CLG-17, the
  accepted pilot CU-017's inexpressible-leg pattern, LD-D1 — are the correct ones, so
  this is a sourcing nit, not a deviation from an accepted precedent.
- The reviewer field reads `queued (a senior review is pending; you never self-accept)`
  rather than bare `queued`. Both spellings appear across accepted pilot and W1/W2
  artifacts (check 9); the semantic content is queued and no reviewer id is self-filled,
  which is what the ask's rule requires for a round-1 artifact.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:
- Source sha256 pinned in header/SOURCE.md equals my hash of the local corpus file
  (checks 1-2). LIMITATIONS' lane-uncertainty note ("I ran shasum -a 256 … output equals
  the pinned hash") is corroborated.
- All source line-number citations verified against the 31-line file (table in Class 1);
  the "ore" typo characterization is accurate (py:19).
- "the locked fixture binds only the ignored _Redeemer (fixture family_vesting_claim.clog:13)"
  — verified by reading the fixture.
- "count/2 is pre-lock only (CLG-11)" — matches the style guide's CLG-11 caveat.
- "the pre-lock FC04 residual fact authority_spent/2, port.clog:3, has no locked
  counterpart" — verified by reading FC04 port.clog and by check 6 (no corpus artifact
  uses it as code).
- "minting_script/1 unattested in every canonical .clog" — machine-confirmed (check 5).
- The characterization of CU-201's posture ("matched every-purpose via a _ScriptInfo
  ignore … an unconditional accept") is accurate — CU-201's clause is the unconditional
  fact `nft_mint(script_context(_TxInfo, _Redeemer, _ScriptInfo)).` (read in full).
- The lane's disclosure that it ran no parser/compiler route, leaving route verification
  to the controller, is consistent with VERIFICATION.md crediting the controller-side
  run — and with the diagnostic I reproduced byte-for-byte (check 3). No fake
  verification data.
- The shared-worktree scope note (unrelated modified files not this lane's writes) is
  consistent with the git status snapshot; write attribution is not verifiable read-only,
  and nothing in it is load-bearing for this review.

## Class 5 — License/provenance (blocking): PASS

Header block complete per A1: unit-id, corpus-row CC-0108, repo OpShin/opshin, pin
870817746fec…, path, source sha256 (verified), license MIT (matches the corpus row; no
GPL/AGPL hygiene issue), base-commit 2c2700dcc…, date 2026-09-27, lane
`w3-cu-0108-cardalog`, purpose minting, reviewer `queued` — correct for a round-1
artifact (the queued-plus-reviewer-id form is only for artifacts already through an
earlier round; this one has not been). SOURCE.md mirrors every field. Lane-id and
reviewer-field spellings match the campaign-wide conventions (check 9).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's cardalog section records the command (via
`_build/install/default/bin/cardalog`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, and the full diagnostic. I reproduced the run at the
scale the ask names and got the identical exit code and diagnostic line, including the
`83:52` span (check 3). The failing position is the `[` of the `module/2` export list —
the identical locked-surface construct on which the byte-locked fixture itself fails
(`1:33`, check 4), matching the HARNESS.md baseline the style guide records.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: `module/2`, `use_module/1`, `plutus(v3)`, `export_validator/1`,
percent comments are all fixture-attested (fixture:1,2,5,6,9), and the clause-less entry
is CLG-17-sanctioned reject-all. (b) The parse failure is reproduced by me and logged in
VERIFICATION.md before me. Per the verdict law, the artifact may be recorded
**accepted-pending-route**.

## What I did NOT check

- The sibling-language artifacts (.cabol/.pascard/.abas/.karda) and their VERIFICATION/
  LIMITATIONS entries — out of scope for this cardalog review; I read them only where
  the cardalog sections reference shared facts.
- `opshin/prelude.py` (ref.id byte width). The lane itself disclosed not reading it; no
  policy-bearing claim in the artifact depends on the byte width (the derivation leg is
  a recorded gap).
- The background commentary fact "V3 MintingScript = Constr 0 [CurrencySymbol]" was not
  machine-checked against Plutus sources; it is not load-bearing (the narrowing is
  recorded as unattested either way) and matches the identical claim in accepted CU-201.
- The controller's wave-level "120/120 provenance_ok" statement (SOURCE.md:14-15) — not
  per-unit verifiable read-only; the cardalog-specific provenance claim is corroborated.
- Write attribution inside the shared worktree (whose lane modified which unrelated
  files) — not determinable read-only; nothing hinges on it.
- No dune build or make was run (per the ask); the check binary at
  `_build/install/default/bin/cardalog` existed and executed.

## Disposition

Zero blocking findings across all six classes. The artifact is a faithful, honestly
recorded, locked-surface reject-all rendering of a policy whose every leg rides on
unattested forms, with the net acceptance relation stated as CLG-17 requires. Record
**ACCEPT / accepted-pending-route** (A6 confirmed, route rejects at the same construct
class as the locked fixture).
