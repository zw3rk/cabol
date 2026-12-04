# W7 r1 senior review — CU-134-plutus-scaffold x cardalog

**Verdict: ACCEPT (accepted-pending-route)** — a6_confirmed = true
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the
Kimi allowance was exhausted.
**Date:** 2026-09-30 (review executed 2026-10-02). **Round:** W7 r1 (campaign plan T-21).
**Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.clog`
(sha256 `bda7ade325d540bbaf75d96307457d6f70fd3f6a555d34287edaea93adc06d36`, recomputed this
session — matches the ask and the coverage.jsonl row).
Source of record:
`…/cardano-smart-contract-corpus-2026-08-29/repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5/onchain/src/Plutarch/ExampleContracts.hs`
(sha256 `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b`, recomputed this
session — matches the pin). Source read IN FULL (103 lines).

## Verdict rationale per rubric class

### 1. Fidelity — PASS (no finding)

The source carries four independent on-chain exports; the artifact discloses all four with
accurate source line cites, which I checked one-by-one against my full source read:

- `alwaysSucceeds` (source :17-18, `plam $ \_ _ _ -> popaque $ pconstant ()`): disclosed as a
  dropped alternative (header :79-87; LIMITATIONS.md `## cardalog` bullet 7). The refusal to
  render it (an accept-all clause would accept the wrong-password spends `mkPasswordValidator`
  exists to reject) is the CLG-17(b)/CU-032 policy-story discipline, and the header says so.
- `nftMp` (source :20-32) — the rendered subject. All three legs recorded as capability gaps:
  (i) no attested minting-purpose head constructor; (ii) the pany-over-inputs ref-consumption
  guard "UTxO not consumed" (:27-29); (iii) the `pvalueOf == 1` quantity guard "Wrong NFT mint
  amount" (:30-31). The ignored leading `PScriptHash` parameter (:21, bound `\_`) is explicitly
  discussed (header :104-110) — no strengthening claimed (A2).
- `mkSimpleMP/pmkSimpleMP` (source :34-59): dropped, disclosed; PMintTokens/PBurnTags Constr
  0/1 tags recorded in the header only, with the CU-201 no-dead-fact rule as the reason no tag
  facts are kept; the strictness of `#>` (`pnot # (p1 #<= p2)`, :101-103) is correctly stated.
- `mkPasswordValidator/pmkPasswordValidator` (source :61-85): dropped, disclosed; sha3_256
  vs the sha2-family `sha256_eq/2` distinction is correct (I read
  `examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:12,23` — `sha256_eq`
  is the only hash-flavored relation, exactly as cited); the source's own :61-65 never-deploy
  warning is carried (header :37-39).

The pguardC trace messages, the wrapper functions (:57-59, :80-85) and the Haskell helper
section (:87-103) are each explicitly dispositioned (LIMITATIONS.md cardalog bullets 10-11).
Purpose never swapped: header line 8 records `spending+minting` in source declaration order
(spending :17 first) and per-export purposes at :41-44. Net acceptance relation stated per
CLG-17 (header :112-123: empty acceptance set, strictly stronger, must not be deployed in the
source's place). The clauseless reject-all posture is the accepted CU-108 precedent structure
(I read `CU-108-opshin-example-nft-minting-policy.clog` head+tail: same clauseless
`nft_mint/1`, same no-datum-module, same no-traversal-bound skeleton).

### 2. Surface legality — PASS (no finding)

The artifact's complete code inventory is four directives (verified by
`grep -vn "^%" … | grep -v "^[0-9]*:-"` over the artifact — only lines 161-165 are code):

```prolog
:- module(cu134_plutus_scaffold, [nft_mint/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(nft_mint/1).
```

All four are byte-attested by the locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-6`
(module/2 with export list, use_module/1, plutus(v3), export_validator/1). No datum module
import and no traversal_bound — both justified and precedent-backed (CU-108 identical; LD-D2
makes an unused bound a located error; a minting policy consumes no spent datum). No `->`,
`;`, `!`, negation, aggregates, Mercury declarations, or cross-language leakage (grep over
the artifact's code section: none). Clauseless exported entry is ordinary Prolog (zero-clause
procedure fails) and is the CLG-17-sanctioned reject-all posture (LD-D1: no solution rejects).

Repo-wide verification of the gap claims (my greps, this session):
- `minting_script` appears in NO campaign `.clog` in code position — every one of the ~20+
  hits is a `%` comment recording the gap (grep across
  `examples/corpus-idiomatic/cardano-2026-08-29/*/[!.]*.clog` + family exemplars + fixture).
- No code-position use of `authority_spent`, `mints_exactly_one`, or `sha256_eq` in any
  campaign `.clog` (only `tx_redeemer_constr` is used in code, and it is not needed here:
  the subject's redeemer is ignored, and the Constr tags belong to a dropped alternative).
- No code-position relation reads the tx input list or the mint field anywhere in the
  campaign record (grep for `input|out_ref|txid|mint|value` in code position: only local
  predicate NAMES contain "mint", none reads TxInfo fields 0/5).

So refusing to spell the legs with the pre-lock FC04 residual facts is the established
campaign disposition (CU-201's LIMITATIONS records `authority_spent/2` "has no locked
counterpart; no dead fact fabricated").

### 3. Idiomaticity — PASS (no rewrite demanded)

Conventions match the accepted prior-wave artifacts exactly (I read CU-108 in full head/tail
and grepped the campaign): unit-slug snake_case module name (`cu134_plutus_scaffold`, cf.
`cu108_opshin_example_nft_minting_policy`), policy-descriptive entry name `nft_mint/1` (same
as CU-108's, correct for an NFT mint policy; CLG-14), percent comments one per line, posture
comment block after the directives mirroring CU-108's tail, `% purpose:` field in the
campaign's `spending+minting` compound form (3 prior uses; order here matches source
declaration order, correctly explained at header :41-44). The 160-line banner is at the long
end of the campaign range but proportionate to a four-export source with a subject selection,
three expressibility gaps and three dropped alternatives to disclose; CLG-01's 3-line FC05
model governs the technical-header style, and the long-banner form is the accepted W1-W6
convention (CU-108, CU-043, CU-044, CU-052, CU-053 all similar).

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header that I audited
verified against reality. None failed:

| Claim | Check I ran | Result |
|---|---|---|
| source sha256 `82215416…` | `shasum -a 256 <source>` | match |
| artifact sha256 `bda7ade3…` | `shasum -a 256 <artifact>` | match |
| route rejects artifact, exit 1, `CLOG-LC2-E-PARSE …:161:34-161:34: invalid character '['` | `_build/install/default/bin/cardalog check <artifact>` from repo root | reproduced exactly (exit 1, same span; `[` is the module export list) |
| route rejects the locked fixture itself (HARNESS baseline) | `cardalog check test/family/locked_fc01/family_vesting_claim.clog` | reproduced: exit 1, `1:33-1:33: invalid character '['` |
| license record empty: no LICENSE at snapshot root, cabal has no license field, only `copyright: MLabs` at :6 | `ls` of the pinned snapshot root; read `onchain/mlabs-plutus-template-onchain.cabal:1-9` | verified — root has no LICENSE file; cabal lines 1-9 carry no `license:` field; `copyright: MLabs` at line 6 |
| pascard and cabol siblings render nftMp | grep of both sibling artifacts | verified (pascard :9,:26,:33; cabol :29,:47,:59 + `VALIDATE-NFT-MINT`) |
| CU-201 no-dead-fact rule | grep CU-201 unit | verified (`no dead fact fabricated (CLG-10/CLG-15)`) |
| CU-084 spending-shell fact renders the bare accept | read `CU-084-transaction-level-minting.clog:73-77` | verified (`validate_mint(script_context(_TxInfo,_Redeemer,spending_script(_TxOutRef,_Datum))).`) |
| CU-226 sweep / disclosure practice | grep CU-226 unit | verified (CU-226 header: "the locked head schema attests only spending_script") |
| lane ran no parser itself; controller gate recorded | VERIFICATION.md vs coverage.jsonl row | consistent — coverage row records gate_verdict OK, parse_exit 1, state authored-pending-review; the lane claims no executed parse, and none is claimed |
| PMintRedeemer tags 0/1 by declaration order | source read :34-39 (PMintTokens first) + Plutarch PlutusTypeData convention | plausible and correctly hedged in LIMITATIONS ("header-recorded only, not verified by execution") |

No overstated fidelity, no missing limitation (I enumerated every source element — four
exports, the enum decl, wrappers, pguardC, the three helper definitions, the `#>` operator —
and each has a disposition), no fabricated verification data.

### 5. License/provenance — PASS (no finding)

All twelve A1 header keys present with correct values (unit-id, corpus-row CC-0134, repo,
commit `26ff37dc…`, path, source sha256, `license: unknown` verbatim per the row, purpose,
base commit `2c2700dcc…`, date 2026-09-30, lane `w7-cu-0134-cardalog`, reviewer `queued`).
Lane id matches the coverage.jsonl row exactly. License disclosed, not upgraded: the empty
corpus record, the snapshot verification and the 2026-09-30 user promotion are all recorded
(header :143-150; SOURCE.md; LIMITATIONS.md uncertainties). Per the ask I judged the
disclosure, not the settled license question. Reviewer field `queued` (with the campaign's
standard parenthetical, identical to accepted CU-108) is correct for a round-1 artifact.

### 6. Parse evidence — PASS (no finding)

VERIFICATION.md records command (`cardalog check`, via `_build/install/default/bin/cardalog`),
exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line. I
reproduced the gate myself this session from the repo root:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.clog:161:34-161:34: invalid character '['
exit=1
```

Byte-identical to the recorded diagnostic up to the trailing offending-character token: the
record (and the controller's coverage.jsonl diagnostic, and the ask's own canonical text) ends
`invalid character ` with the `[` dropped. Location, diagnostic class, span and exit all
reproduce exactly; this is the campaign's record convention, not a data defect — recorded
here as an observation only.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
fixture-sanctioned (`module/2` + export list, `use_module/1`, `plutus(v3)`,
`export_validator/1` — fixture :1-6; the rejected `[` is the fixture's own line-1 form, and
the route rejects the fixture itself at 1:33, which I reproduced); (b) the parse failure is
reproduced and logged. ACCEPT is therefore recorded as **accepted-pending-route**.

## Non-blocking observations for the controller

1. **Unit-level subject divergence (reconciliation item, per the W7 review instruction — not
   a per-cell defect):** cardalog/cabol/pascard render nftMp (minting); adabasic/karda render
   the mkPasswordValidator spending leg (SOURCE.md :33, :39). The cardalog artifact disclosed
   this honestly ("no karda artifact existed at write time — reconciliation is controller
   business", header :151-154; true per mtimes: .clog 14:30 vs .karda 14:33). The controller
   should record the per-unit reconciliation decision.
2. **Diagnostic record convention:** the recorded diagnostic drops the trailing `[` token
   (VERIFICATION.md:47 raw bytes end `invalid character \n`). Same truncation in
   coverage.jsonl. Cosmetic; no action demanded.
3. **Banner length:** 160 header lines for a 4-directive body is the long end of the campaign
   range; accepted as consistent with the disclosed content (four exports, subject selection,
   three gaps). No rewrite demanded.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `bda7ade325d540bbaf75d96307457d6f70fd3f6a555d34287edaea93adc06d36` (match).
2. `shasum -a 256` corpus source → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` (match).
3. Full read of the 103-line source `ExampleContracts.hs`.
4. Full read of the artifact (176 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE …:161:34-161:34: invalid character '['` (reproduces the recorded gate).
6. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…:1:33-1:33: invalid character '['` (route rejects the locked fixture itself).
7. Read the locked fixture, FC00 `port.clog`, FC04 `port.clog`, FC06 `dispatch.clog`, and the Phase 8 authority LD-D1..LD-D4 sections (PHASE8-DESIGN-ACTIONS.html :771-870).
8. Repo-wide greps over all 154 campaign `.clog` units: `minting_script` never in code position; `authority_spent`/`mints_exactly_one`/`sha256_eq` never in code position; no code-position relation reading the tx input list or mint field.
9. Read CU-108 (head+tail), CU-084 code section (:61-77), CU-201 limitations; greps of CU-226, the pascard and cabol siblings.
10. Read-only reads of coverage.jsonl rows for CU-134 (all five languages) — lane ids, sha256s, gate records consistent with the unit companions.
11. License-emptiness verification: `ls` of the pinned snapshot root (no LICENSE file); read `onchain/mlabs-plutus-template-onchain.cabal:1-9` (no `license:` field; `copyright: MLabs` at :6).
12. Byte inspection of VERIFICATION.md:47 (`od -c`) for the diagnostic record.

## What I did NOT check

- I did not run `dune build`/`make` or any compiler other than the named `cardalog check`
  route (per the ask; the executable was present and not stale — symlink target exists,
  2026-09-29).
- I did not execute or trust any corpus code, and wrote nothing inside the corpus root.
- I did not verify the controller's gate runs for the four sibling-language artifacts beyond
  reading their recorded rows (those cells have their own reviews).
- I did not independently verify the CU-089 "Plutarch PlutusTypeData declaration-order tag"
  precedent beyond the source's own declaration order (:34-36) and the unit's honest hedge;
  no execution was possible in-lane and none is claimed.
- I did not reconstruct or request the translator's self-report (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited only against repository reality, and none of
  their claims was credited as proof without an independent check above.
- The per-unit subject reconciliation across the five languages is controller business per
  the W7 instruction; I record it as observation 1, not a finding.
