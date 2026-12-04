# REVIEW — CU-094-mesh-marketplace x cardalog (W2 round 1)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- Unit: CU-094-mesh-marketplace / language: cardalog / wave W2, review round 1 (plan T-21)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.clog`
  (sha256 `570638fa596772a30c26528002fe58b2058aa149535929888d8d2875eaaa9859` — recomputed this session, matches the ask)
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26
  (the ask's reviewer-identity line states date 2026-09-22; the actual run date is recorded here honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t` → `commit`; `git log -1` → "review(stage0): accept finite R4 exit correction", 2026-09-18).
- Bias control: the translator's self-report was never consulted; SOURCE.md/LIMITATIONS.md were
  treated as claims under audit, not proof.

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak`
(64 lines; sha256 `b710742b…bba2a8` recomputed, matches the expected value). Every policy-bearing
element traced:

- **Datum schema** (ak:9-16, 4 fields seller/price/policy/tokenName): rendered as
  `marketplace_datum(_Seller,_Price,_Policy,_TokenName)` in both clause heads (artifact:111,121) via
  `use_module(marketplace_datum_v1)` (artifact:74) — declaration order and arity preserved;
  `policy`/`tokenName` unread on-chain in the source (ak:32-56 read only `datum.seller`, `datum.price` —
  confirmed by my read) and correspondingly ignored in the artifact (header:52-53).
- **Redeemer** (ak:18-21, Buy then Close): `buy_tag(0).` / `close_tag(1).` (artifact:95-96) in source
  declaration order, dispatched by the FC05/FC06 `selected_*` idiom over `tx_redeemer_constr/1`
  (artifact:98-99), matching `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`.
- **Required present datum** (ak:30 `expect Some(datum)`): both clause heads require
  `just(marketplace_datum(...))`; `Nothing`/malformed datum = head-match failure (LD-D1). Equivalent.
- **Buy leg** (ak:32-52): the three payment conditions — exactly-one-script-input (ak:33-39),
  seller proceeds `>= price + lovelace_of(own value)` (ak:41-45), owner fee
  `>= price * fee_percentage_basis_point / 10000` (ak:46-50) — have no locked-surface relations
  (CLG-11 aggregate caveat, CLG-15). They are **not silently dropped**: recorded in
  LIMITATIONS.md cardalog bullets 1-3 (file lines 33-35) and in the artifact header (lines 43-53),
  with exact source line cites that I verified against the source. The artifact Buy clause
  (artifact:105-113) implements precisely the expressible subset: present well-formed datum + Buy tag.
- **Close leg** (ak:53-56): `address_pub_key(datum.seller)` expect-Some + `key_signed` is rendered as
  `tx_signer(TxInfo, Seller)` (artifact:125) with the datum module typing seller as a payment key hash
  (the CU-017 accepted precedent — verified in
  `CU-017-cardano-foundation-template-escrow-aiken.clog:28-31`, same address_pub_key reduction).
  The resulting fail-closed tightening on script-credential sellers (checked on Close only in the
  source, ak:54; structural on both legs here) is recorded in LIMITATIONS.md line 38 and header:65-67.
- **Purpose**: source is a spend validator with `else(_) { fail }` (ak:60-62); both artifact clauses
  carry `spending_script` heads, so every non-spend purpose fails by ordinary clause failure
  (header:23-24, LD-D1). Purpose preserved — the catalogue row's "Spending + minting" is package-level
  (the pinned validators directory contains only `marketplace.ak` + `tests/`; verified by `ls`), and
  W2-selection.md:76 scopes this unit to the Buy/Close spend validator.
- **Validator parameters** (`owner: Address`, `fee_percentage_basis_point: Int`, ak:23): no locked
  construct; both feed only the gapped Buy checks, so neither has a call site — exactly the CU-019
  marker-policy precedent (verified: in accepted `CU-019-…factory-aike.clog:24-31,89-96` the parameter
  with an expressible consumer got the clauseless deployment relation `factory_owner/1`, the parameter
  without one got no call site). Recorded in LIMITATIONS.md:37 and header:55-60; no literal fabricated
  (no `pkh/1` or hex constant anywhere in the artifact — confirmed by reading it in full).
- **Net acceptance relation** (CLG-17): LIMITATIONS.md:36 states "weaker than the source on the Buy
  leg … equal on Close", plus the line-38 fail-closed datum-typing tightening. I independently
  re-derived the same relation from the source; the sentence is accurate, including the edge cases
  (Close-tag unsigned → both reject; Buy-tag script-seller datum → source tolerates, artifact
  fail-closes; redeemer tag >= 2 → both reject).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned:

- Module skeleton `module/2` → `use_module(cardano_plutus_v3)` → `use_module(marketplace_datum_v1)` →
  `plutus(v3)` → `export_validator/1` → `traversal_bound(tx_signer/2, signatories_of(1))`
  (artifact:72-78) matches the locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1-7`
  directive-for-directive (fixture sha256 `a806be07…22ff5` recomputed, matches the style guide).
- LD-D3 directive triples `predicate/argument/determinism` for the four local relations
  (artifact:82-93) are authority-sanctioned supplemental forms (Phase 8 LD-D3, style guide CLG-12);
  modes/determinism are consistent with LD-D3's own examples (tag tests `in`/`semidet`, the
  `selected_*` producers `out`/`semidet`, matching FC05's pre-lock `selected_claim(integer::out) is semidet`).
- Nested head pattern `script_context/3`, `spending_script/2`, `just/1` (artifact:105-112,116-123) is
  the fixture's CLG-03/CLG-04 form; named ignores `_TxInfo`/`_Redeemer`/`_TxOutRef`/`_Seller`/`_Price`/
  `_Policy`/`_TokenName` follow CLG-05 and are never reused within a clause (read in full).
- `tx_signer/2` (artifact:125) is the fixture-attested imported relation (CLG-06).
- `tx_redeemer_constr/1` is pre-lock attested (FC05 `dispatch.clog:6,20-21`; FC06 `dispatch.clog:7,21-22`),
  not fixture-demonstrated → pending-route, and that status is recorded (LIMITATIONS.md:39, header:29).
- The datum schema module is a CLG-15 product-schema module unresolvable at the base commit →
  A6 applies; recorded (LIMITATIONS.md:39, lane uncertainties:41). Naming `marketplace_datum_v1` /
  `marketplace_datum/4` follows the campaign-wide sibling convention (verified by grep:
  `escrow_datum_v1`, `auction_datum_v1`, `vesting_datum_v1`, … across `examples/corpus-idiomatic/…/*.clog`).
- No invented syntax, no cut/if-then-else/disjunction/findall/negation, no Mercury declarations,
  no foreign-language spellings, no pseudo-imports, no embedded UPLC, no placeholder atoms
  (CLG-08/CLG-10/CLG-15/A7). Comments are `%`-only (CLG-01).

Route behavior was NOT used as the legality test, per the ask: the cardalog route at the base commit
speaks the pre-lock surface and rejects even the locked fixture itself (HARNESS.md:74:
`1:33 invalid character '['` on the fixture's `module/2` export list — the identical form and failure
class as this artifact's `72:35` rejection).

## Class 3 — Idiomaticity (quality): PASS

The artifact mirrors the accepted CU-017 cardalog precedent in structure, naming, and layout:
lowercase snake_case module/predicates (`cu094_mesh_marketplace`, `buy_tag`, `selected_close`),
unit-free descriptive entry name `marketplace/1` (CLG-14: entry selection is by `export_validator/1`,
not the atom), 4-space head indentation per the fixture, FC05 dispatch idiom, LD-D3 declarations for
every user-defined relation, and the traversal bound used by the Close clause (LD-D2: no unused bound).
The extended `%` provenance/design header follows the accepted campaign idiom (CU-017:1-34).

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md / the header, crediting none:

- Source sha256 `b710742b…bba2a8` — recomputed, matches (command: `shasum -a 256 <source>`).
- Artifact sha256 `570638fa…a9859` — recomputed, matches the ask.
- License Apache-2.0 — the pinned snapshot's `LICENSE.md` reads "Apache License Version 2.0" (verified).
- Base commit `2c2700dcc…` exists (`git cat-file -t` → commit).
- Every source line cite in the header/LIMITATIONS (ak:9-16, 18-21, 23, 30, 32-52, 33-39, 41-45,
  46-50, 53-56, 54, 55, 60-62) — verified against my own full read of the source.
- LIMITATIONS gap claims (no locked relation for input enumeration, output sums, lovelace arithmetic)
  — consistent with CLG-11/CLG-15 and my own sweep of the locked fixture and FC00-FC07 examples.
- Net-relation sentence — re-derived independently; accurate (see class 1).
- VERIFICATION.md cardalog entry — byte-identical to my own reproduction (see class 6); not fake data.
- `reviewer: queued` (artifact:12) — correct for a first review round (CLG-19.1; the ask confirms no
  earlier round for this artifact).
- Lane claim "no other CU-094 language artifacts existed when written" is stale today (siblings exist
  now — authoring wave landed them together, commit `908fdbacc` 2026-09-26), but it is a process note
  about reconciliation timing, not a fidelity claim; sibling reconciliation is controller-owned.
  Non-blocking.

## Class 5 — License / provenance (blocking): PASS

The header (artifact:1-12) carries every A1 field: unit-id, corpus-row CC-0094, source-repo,
pinned commit, source path, source sha256, license Apache-2.0, purpose spending, base commit,
date, lane, reviewer `queued`. SOURCE.md repeats them consistently and the corpus row/license were
verified against the snapshot (catalogue row CC-0094 = "Mesh marketplace", Marketplace;
`LICENSE.md` = Apache-2.0). Two convention observations, both non-blocking and systematic rather
than artifact-specific:

1. Header `lane: w2-cu-0094-cardalog` (4-digit) vs coverage.jsonl `w2-cu-094-cardalog` (3-digit).
   The same zero-padded header form appears on accepted W1 artifacts (e.g. `w1-cu-0001-cardalog`
   header vs `w1-cu-001-cardalog` coverage row) and on all 24 W2 cardalog headers I sampled;
   LIMITATIONS.md:41 discloses the value was taken verbatim from the lane's ask. Changing only this
   artifact would make it inconsistent with its 119 W2 siblings.
2. Header `date: 2026-09-24` vs SOURCE.md "Translation date: 2026-09-26" (the file first appears in
   commit `908fdbacc`, 2026-09-26). Disclosed in LIMITATIONS.md:41 ("taken verbatim from the ask");
   13 W2 cardalog headers carry 2026-09-24, others 2026-09-22 — wave-level date noise, not
   fabricated evidence.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md:25-28 records command `dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-094-mesh-marketplace.clog:72:35-72:35: invalid character '['`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.clog:72:35-72:35: invalid character '['
EXIT: 1
```

Byte-identical diagnostic, exit 1. The rejection point (artifact:72 col 35) is the `[` of the locked
`module/2` export list — the identical locked-surface form the route rejects in the locked fixture
itself (`1:33`, HARNESS.md:74). A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (class 2 above), and (b) the parse failure is reproduced and logged in
VERIFICATION.md → **a6_confirmed = true**; the artifact stands accepted-pending-route, never weakened
to satisfy the pre-lock route.

## Checks run (all this session)

1. `shasum -a 256 <source.ak> <artifact.clog>` → both match expected values.
2. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md → recorded in SHA256SUMS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…22ff5`, matches the style guide.
4. `_build/install/default/bin/cardalog check <artifact>` (from repo root) → exit 1, diagnostic byte-identical to VERIFICATION.md.
5. `git cat-file -t 2c2700dcc…` → commit; `git log -1` on it and on the artifact path.
6. Full read: artifact (126 lines), source `marketplace.ak` (64 lines), locked fixture, style guide `sections/cardalog.md`, REVIEW-RUBRIC.md, HARNESS.md, Phase 8 authority §fc01-cardalog + §LD-D1..LD-D4, FC05/FC06 dispatch examples.
7. `ls` of the pinned validators directory (only `marketplace.ak` + `tests/`); `head` of pinned `LICENSE.md` (Apache-2.0); corpus catalogue row CC-0094 grep.
8. Precedent reads: CU-017 cardalog artifact + LIMITATIONS (accepted pilot), CU-019 cardalog artifact (accepted), coverage.jsonl lane-id rows for W1/W2 cardalog, grep survey of `% lane:`/`% date:` header conventions and `:- predicate(` usage across all campaign `.clog` files, CLG-12-note survey of five accepted W1 LIMITATIONS files.

## Not checked / out of scope

- The four sibling-language artifacts of CU-094 (each has its own reviewer); cross-language
  reconciliation (KRD-18-style) is controller-owned.
- `marketplace_datum_v1` product schema module internals — unresolvable at the base commit by design
  (CLG-15); its claimed shape (4-field constructor, seller typed as payment key hash) is asserted in
  the header and consistent with the CU-017 precedent, but not machine-verifiable here.
- No builds run (`dune build`/`make` forbidden by the ask); the pre-existing
  `_build/install/default/bin/cardalog` executable was used as-is.
- The translator's self-report — never consulted (bias control, plan §9).

## Findings

- **F-1 (non-blocking, class 3/CLG-12):** LIMITATIONS.md does not carry the CLG-12 sentence noting the
  LD-D3 `predicate/argument/determinism` directive forms are authority-sanctioned but not
  fixture-attested. Accepted precedent is mixed: CU-017's accepted LIMITATIONS:40 carries the
  sentence; CU-047's accepted LIMITATIONS does not. The pending-route items themselves
  (`tx_redeemer_constr/1`, datum module) are recorded. Within the accepted envelope; suggested
  improvement for a future round, not a revise condition.
- **F-2 (non-blocking, class 5):** header lane id `w2-cu-0094-cardalog` is zero-padded where
  coverage.jsonl records `w2-cu-094-cardalog`; systematic across W1-accepted and all W2 headers
  (verified by grep survey), disclosed in LIMITATIONS.md:41.
- **F-3 (non-blocking, class 5):** header date 2026-09-24 vs SOURCE.md translation date 2026-09-26;
  disclosed in LIMITATIONS.md:41 as taken from the ask; wave-level convention noise.

No blocking findings in any of the six classes. **Verdict: ACCEPT** (accepted-pending-route).
