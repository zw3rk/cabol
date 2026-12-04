# REVIEW — CU-097-mesh-swap x cardalog (W2 round 1)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- Unit: CU-097-mesh-swap / language: cardalog / wave W2, review round 1 (plan T-21)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.clog`
  (sha256 `46b1cc1e18de8988b969d58c52978b1e2168fc4c887d1d75638814d152f13510` — recomputed this
  session, matches the ask)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26
  (the ask's reviewer-identity line states date 2026-09-22; the actual run date is recorded here
  honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t` → `commit`; `git log -1` → "review(stage0): accept finite R4 exit correction",
  2026-09-18).
- Bias control: the translator's self-report was never consulted; SOURCE.md/LIMITATIONS.md were
  treated as claims under audit, not proof.

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak`
(185 lines; sha256 `054d752c…a3fa` recomputed, matches the expected value). Every policy-bearing
element traced:

- **Datum schema** (swap.ak:20-22, SwapDatum{initiator, to_provide, to_receive}): rendered as
  `swap_datum(Initiator/ToProvide/ToReceive)` arity 3 in both clause heads (artifact:108-109,
  119-120) via `use_module(swap_datum_v1)` (artifact:73) — field order and arity preserved.
  MValue = `Pairs<PolicyId, Pairs<AssetName, Int>>` (swap.ak:17-18) has no locked-surface type or
  value algebra; the fields are carried by the presumed schema module and never inspected —
  recorded in the header (artifact:53-57) and LIMITATIONS.md cardalog (line 49 uncertainties).
- **Redeemer** (swap.ak:24-27, Cancel then Swap): `cancel_tag(0).` / `swap_tag(1).` (artifact:94-95)
  in source declaration order, dispatched by the FC05/FC06 `selected_*` idiom over
  `tx_redeemer_constr/1` (artifact:97-98), matching
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`. The
  declaration-order Constr assignment is disclosed as an assumption in LIMITATIONS.md (lane
  uncertainties, line 49) — the same disclosed convention the accepted CU-017 carries.
- **Required present datum** (swap.ak:36 `expect Some(datum) = datum_opt`): both clause heads
  require `just(swap_datum(...))`; `Nothing`/malformed datum = ordinary head-match failure (LD-D1).
  Equivalent.
- **Swap leg** (swap.ak:38-55): the four conditions — own-input resolution (`find_input` +
  `own_input.output.address`, ak:39-40), exactly-one-input-from-script double-satisfaction guard
  (`inputs_at` singleton match, ak:41-46), to_provide coverage
  (`get_all_value_from |> value_geq(from_asset_list(...))`, ak:51-53), to_receive payment to the
  initiator (`get_all_value_to |> value_geq(from_asset_list(...))`, ak:48-50), conjoined at ak:54 —
  have no attested locked-surface relations (CLG-11 aggregate caveat: `count/2`/`sum/3` are pre-lock
  only; CLG-15 gap table). They are **not silently dropped**: recorded in the artifact header
  (lines 42-57, "never silent drops") and in LIMITATIONS.md cardalog bullets 1-4 (lines 39-42),
  with exact source line cites I verified against my own read. The artifact Swap clause
  (artifact:103-111) implements precisely the expressible subset: present well-formed datum + Swap
  tag; `Initiator`/`ToProvide`/`ToReceive` are named ignores feeding only the gapped arithmetic
  (CLG-05), exactly as the header states.
- **Cancel leg** (swap.ak:56-59): `address_pub_key(datum.initiator)` expect-Some (ak:57) +
  `key_signed(tx.extra_signatories, pub_key)` (ak:58) is rendered as `tx_signer(TxInfo, Initiator)`
  (artifact:123) with the datum module typing initiator as a payment key hash — the CU-017 accepted
  precedent (verified: `CU-017-…escrow-aiken.clog:28-29`, same address_pub_key → payment-key-hash
  reduction in an ACCEPT-recorded artifact, review-log pilot-r2). The resulting fail-closed
  tightening on script-credential initiators (checked on Cancel only in the source; structural on
  both legs here) is disclosed in the header (artifact:35-40, 64-66) and LIMITATIONS.md line 44.
- **Purpose**: source is a spend validator with `else(_) { fail }` (ak:63-65); both artifact clauses
  carry `spending_script` heads, so every non-spend purpose fails by ordinary clause failure
  (header:26-28, LD-D1). Purpose preserved (spending) — matches the catalogue row CC-0097
  ("Script purpose: Spending") and units.jsonl (`"on_chain": true`, wave W2).
- **Own output reference**: the source's `input: OutputReference` parameter feeds only the gapped
  own-input lookup; the head's `_TxOutRef` ignore is consistent with the recorded gap.
- **No validity-interval constraint** in the source; none added (header:59, LIMITATIONS:47). Verified
  by my full read: swap.ak contains no time helper anywhere.
- **Mocktail/vodka test harness** (swap.ak:68-184) untranslated — off-chain scaffolding, recorded
  (LIMITATIONS:46). Correct scope call.
- **Net acceptance relation** (CLG-17): header:61-66 and LIMITATIONS:43 state "weaker than the
  source on the Swap leg … equal on Cancel", plus the datum-typing fail-closed narrowing. I
  independently re-derived the same relation from the source: Cancel accept sets are equal (source
  Cancel accepts iff datum present ∧ initiator pubkey-reducible ∧ signed; artifact Cancel accepts
  iff datum present with pkh initiator ∧ signed — script-credential initiators reject on both, at
  the expect vs at decode); Swap is weaker for well-formed datums (all three value/input guards
  gapped); the narrowing edge (Swap-tag spend with script-credential initiator: source tolerates,
  artifact fail-closes) is exactly the disclosed tightening. The sentence is accurate.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned:

- Module skeleton `module/2` → `use_module(cardano_plutus_v3)` → `use_module(swap_datum_v1)` →
  `plutus(v3)` → `export_validator(swap/1)` → `traversal_bound(tx_signer/2, signatories_of(1))`
  (artifact:71-77) matches the locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-7`
  directive-for-directive (fixture sha256 `a806be07…22ff5` recomputed, matches the style guide).
- LD-D3 directive triples `predicate/argument/determinism` for the four local relations
  (artifact:81-92) are authority-sanctioned supplemental forms (Phase 8 LD-D3, style guide CLG-12);
  modes/determinism are consistent with LD-D3's own guidance and the FC05/FC06 pre-lock
  declarations (tag tests `integer, in, semidet`; `selected_*` producers `integer, out, semidet`,
  matching FC05 `dispatch.clog:12-13` `selected_claim(integer::out) is semidet`). Accepted
  precedent: CU-017's ACCEPTED artifact carries the same directive block (CU-017 clog:36-45).
- Nested head pattern `script_context/3`, `spending_script/2`, `just/1`, `swap_datum/3`
  (artifact:103-110, 114-121) is the fixture's CLG-03/CLG-04 form; named ignores
  `_TxInfo`/`_Redeemer`/`_TxOutRef`/`_Initiator`/`_ToProvide`/`_ToReceive` follow CLG-05 and no
  `_Foo` name repeats within a clause (both clauses read in full; repetition across clauses is
  ordinary Prolog scoping, not sharing).
- `tx_signer/2` (artifact:123) is the fixture-attested imported relation (CLG-06), not re-declared
  locally (LD-D3 respected).
- `tx_redeemer_constr/1` is pre-lock attested (FC05 `dispatch.clog:6,20-21`; FC06
  `dispatch.clog:7,21-22`), not fixture-demonstrated → pending-route; that status is recorded
  (header:33, LIMITATIONS uncertainties:49).
- The datum schema module `swap_datum_v1` is a CLG-15 product-schema module unresolvable at the
  base commit (verified: no `swap_datum*` or `cardano_plutus_v3*` under `src/` or `test/`) → A6
  applies; recorded (LIMITATIONS uncertainties:49).
- No invented syntax, no cut/if-then-else/disjunction/findall/negation/assert, no Mercury
  declarations, no foreign-language spellings, no pseudo-imports, no embedded UPLC, no placeholder
  atoms (CLG-08/CLG-10/CLG-15/A7). Comments are `%`-only, one per line (CLG-01). Directive order and
  `name/arity` indicators per CLG-02/CLG-14.

Route behavior was NOT used as the legality test, per the ask: the cardalog route at the base
commit speaks the pre-lock surface and rejects even the locked fixture itself (reproduced this
session: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
→ exit 1, `CLOG-LC2-E-PARSE … 1:33-1:33: invalid character '['`, matching HARNESS.md:74). The
artifact's rejection at 71:28 is the identical form class (the `[` of the locked `module/2` export
list).

## Class 3 — Idiomaticity (quality): PASS

The artifact mirrors the locked fixture and the accepted CU-017 campaign idiom: lowercase
snake_case module/predicates (`cu097_mesh_swap`, `cancel_tag`, `selected_swap`), descriptive entry
name `swap/1` selected by `export_validator/1` (CLG-14: name carries no semantics), 4-space head
indentation per the fixture, FC05/FC06 tag-dispatch idiom (CLG-08/CLG-09 — tag-only redeemer, so
dispatch clauses, not separate programs, is the correct rung), LD-D3 declarations for every
user-defined relation, the fixture's own `traversal_bound(tx_signer/2, signatories_of(1))` used by
the Cancel clause (LD-D2: no unused bound), and clause order following the source's when-arm order
(Swap clause first, artifact:103; Cancel second, artifact:114 — disclosed in LIMITATIONS:45). The
extended `%` provenance/design header follows the accepted campaign idiom (CU-017:1-34, CU-094:1-70).
No non-idiomatic-but-legal construct found.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md / the header,
crediting none as proof:

- Source sha256 `054d752c…a3fa` — recomputed, matches (`shasum -a 256 <source>`).
- Artifact sha256 `46b1cc1e…13510` — recomputed, matches the ask.
- License Apache-2.0 — the pinned snapshot's `LICENSE.md` reads "Apache License Version 2.0"
  (verified by `head`).
- Corpus row CC-0097 — catalogue row verified: "Mesh swap", canonical use case "Peer-to-peer swap",
  "Script purpose: Spending" (`manifest/contracts.jsonl`); units.jsonl row consistent (Apache-2.0,
  W2, same commit/path/sha256).
- Base commit `2c2700dcc…` exists (`git cat-file -t` → commit).
- Every source line cite in the header (swap.ak:17-18, 20-22, 24-27, 36, 38-55, 39-40, 41-46,
  48-50, 51-53, 54, 56-59, 57, 58, 63-65) — verified against my own full read of the source.
- Vodka claim — LIMITATIONS uncertainties (line 49) state vodka 0.1.0-beta helper internals are not
  vendored in the corpus checkout. Verified TRUE: `aiken.lock` pins `sidan-lab/vodka` `0.1.0-beta`
  (source github), and no `*vodka*` source directory exists anywhere in the pinned checkout
  (`find` → none); the workspace contains only `validators/`. Describing helper semantics from call
  sites was therefore the only option, and the header does exactly that without inventing detail.
- Net-relation sentence — re-derived independently; accurate (class 1).
- VERIFICATION.md cardalog entry — byte-identical to my own reproduction (class 6); not fake data.
- `reviewer: queued` (artifact:12) — correct for a first review round (CLG-19.1; review-log.jsonl
  has no earlier round for this artifact).
- **Inaccuracy found (non-blocking, F-1):** LIMITATIONS.md cardalog lane uncertainties (line 49)
  twice call CU-094 an accepted precedent — "the convention accepted siblings (CU-017/CU-094) used"
  and "accepted precedents carry in the same shape". review-log.jsonl contains ZERO CU-094 entries
  (`grep -c` → 0): CU-094 is a W2 sibling whose round-1 dossier exists but is not
  controller-recorded; at authoring time (2026-09-24) it was unreviewed. CU-017 IS accepted
  (review-log pilot-r2 ACCEPT, 2026-09-23), so the convention claim stands on CU-017 alone, and the
  substance is true — CU-094's artifact does carry the same declaration-order tag convention
  (verified: CU-094 clog:95-96 `buy_tag(0).`/`close_tag(1).`). This is a campaign-bookkeeping
  misstatement in controller-assembled companion prose: not an overstated fidelity claim, not a
  missing limitation, not fake verification data (the rubric's enumerated class-4 REJECT triggers).
  Recorded for controller correction; not scored blocking. Proportionality precedent: pilot-t17
  treated a false net-relation claim — a semantic claim about the artifact itself, more material
  than this — as a REVISE finding, not REJECT (CLG-17 history).

## Class 5 — License / provenance (blocking): PASS

The header (artifact:1-12) carries every A1 field: unit-id CU-097-mesh-swap, corpus-row CC-0097,
source-repo MeshJS/mesh, pinned commit `bb18f613…`, source path, source sha256 (verified), license
Apache-2.0 (verified), purpose spending, base commit `2c2700dcc…`, date, lane, reviewer `queued`.
SOURCE.md repeats them consistently. Two convention observations, both non-blocking and systematic
rather than artifact-specific:

1. Header `lane: w2-cu-0097-cardalog` (zero-padded) vs coverage.jsonl `w2-cu-097-cardalog`
   (unpadded). Verified campaign-wide by grep/python survey: all 55 `.clog` artifact headers carry
   the padded form (pilot/w1/w2 alike, e.g. `w1-cu-0001-cardalog`, `pilot-cu-0005-cardalog`) while
   every coverage.jsonl lane is unpadded (`w1-cu-001-cardalog`, …); the 170 accepted W1/pilot
   artifacts carry the identical padded convention. The sibling CU-094 cardalog LIMITATIONS:41
   discloses the W2 header values were taken verbatim from the lane's ask. Changing only this
   artifact would make it inconsistent with its 119 W2 siblings; controller-owned reconciliation.
2. Header `date: 2026-09-24` vs SOURCE.md "Translation date: 2026-09-26" and coverage.jsonl date
   2026-09-26 (the artifact first appears in commit `908fdbacc`, 2026-09-26). All 24 W2 cardalog
   headers I surveyed carry 2026-09-24 — wave-level authoring-date convention vs assembly date,
   not fabricated evidence.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md:25-28 records command `dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-097-mesh-swap.clog:71:28-71:28: invalid character '['`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.clog:71:28-71:28: invalid character '['
EXIT: 1
```

Byte-identical diagnostic, exit 1. The rejection point (artifact:71 col 28) is the `[` of the
locked `module/2` export list — the identical locked-surface form the route rejects in the locked
fixture itself (`1:33`, reproduced this session; HARNESS.md:74). A6 determination: (a) every
locked-surface form the artifact uses is authority-sanctioned (class 2 above: fixture skeleton,
LD-D3 directives, CLG-08 tag idiom, CLG-15 pending-route schema imports), and (b) the parse failure
is reproduced and logged in VERIFICATION.md → **a6_confirmed = true**; the artifact stands
accepted-pending-route, never weakened to satisfy the pre-lock route.

## Checks run (all this session)

1. `shasum -a 256 <artifact.clog>` → `46b1cc1e…13510`, matches the ask.
2. `shasum -a 256 <swap.ak>` → `054d752c…a3fa`, matches the expected corpus value.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…22ff5`, matches
   the style guide / manifest claim.
4. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md → recorded in SHA256SUMS.
5. `_build/install/default/bin/cardalog check <artifact>` (from repo root) → exit 1, diagnostic
   byte-identical to VERIFICATION.md.
6. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `1:33 invalid character '['` (pre-lock route rejects the locked fixture; HARNESS.md:74
   confirmed).
7. `git cat-file -t 2c2700dcc…` → commit; `git log -1` on the base commit; `git log` on the
   artifact path (first appears in `908fdbacc`, 2026-09-26).
8. Full read: artifact (124 lines), source `swap.ak` (185 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, style guide `sections/cardalog.md`, the locked fixture,
   FC01/FC05/FC06 cardalog examples, Phase 8 authority §fc01-cardalog + §LD-D1..LD-D4.
9. Corpus catalogue row CC-0097 grep (`manifest/contracts.jsonl`); campaign units.jsonl /
   coverage.jsonl / review-log.jsonl reads (read-only — CU-097 rows consistent; zero CU-094 and
   zero CU-047 review rows).
10. `head` of pinned-repo `LICENSE.md` (Apache-2.0); vodka vendoring check (`aiken.lock` pin
    0.1.0-beta; `find -name '*vodka*'` → none).
11. Schema-module resolvability check: `find src test -iname '*swap_datum*' -o -iname
    '*cardano_plutus_v3*'` → none (CLG-15 pending-route row confirmed).
12. Precedent reads: CU-094 cardalog artifact in full + its LIMITATIONS cardalog section, CU-017
    cardalog artifact spot check (pkh datum typing at lines 28-29, directive block at 36-45),
    review-log entries for CU-017 (pilot-r1 REVISE, pilot-r2 ACCEPT), lane-id/date header survey
    across all campaign `.clog` files, the w2-r1 CU-094-cardalog sibling dossier (format and
    finding treatment conventions).

## Not checked / out of scope

- The `dune exec cardalog -- check` spelling of the recorded command — running dune is forbidden
  by the ask; the installed binary `_build/install/default/bin/cardalog` was used exactly as the
  ask names, which is also the execution path VERIFICATION.md records.
- Aiken declaration-order Constr numbering against a compiled payload — disclosed lane assumption
  (LIMITATIONS uncertainties:49); accepted campaign convention (CU-017).
- vodka helper internals — verified ABSENT from the corpus snapshot; semantics taken from call
  sites only, as the header itself states.
- `swap_datum_v1` product schema module internals — unresolvable at the base commit by design
  (CLG-15); the asserted shape (3-field constructor, initiator typed as payment key hash) is
  consistent with the CU-017 precedent but not machine-verifiable here.
- The four sibling-language artifacts of CU-097 (each has its own reviewer); cross-language
  reconciliation is controller-owned.
- The translator's self-report — never consulted (bias control, plan §9).
- No builds run (`dune build`/`make` forbidden by the ask); no corpus code executed.

## Findings

- **F-1 (non-blocking, class 4-adjacent):** LIMITATIONS.md cardalog lane uncertainties (line 49)
  mislabel CU-094 as an "accepted" sibling/precedent (two occurrences). review-log.jsonl has zero
  CU-094 rows; CU-094 was unreviewed at authoring time and its round-1 dossier is not yet
  controller-recorded. The convention substance is verified true (CU-094 clog:95-96 carries
  declaration-order tags; CU-017 is genuinely accepted). Suggested controller correction: cite
  CU-017 as the accepted precedent and CU-094 as a same-wave sibling carrying the same convention
  pending its own review. Not a rubric class-4 REJECT trigger (no overstated fidelity, no missing
  limitation, no fake verification data); recorded for honesty of the record.
- **F-2 (non-blocking, class 3/CLG-12):** LIMITATIONS.md does not carry the CLG-12 sentence noting
  the LD-D3 `predicate/argument/determinism` directive forms are authority-sanctioned but not
  fixture-attested (the artifact header does cite LD-D3 at line 80). Accepted precedent is mixed
  (per the w2-r1 CU-094-cardalog dossier F-1: CU-017's accepted LIMITATIONS carries the sentence;
  CU-047's accepted LIMITATIONS does not). Within the accepted envelope; not a revise condition.
- **F-3 (non-blocking, class 5):** header lane id `w2-cu-0097-cardalog` is zero-padded where
  coverage.jsonl records `w2-cu-097-cardalog`; systematic across all campaign cardalog headers
  (verified by survey), ask-supplied per the sibling CU-094 disclosure.
- **F-4 (non-blocking, class 5):** header date 2026-09-24 vs SOURCE.md/coverage.jsonl 2026-09-26;
  wave-level authoring-vs-assembly date convention across all W2 cardalog headers.

No blocking findings in any of the six classes. **Verdict: ACCEPT** (accepted-pending-route).
