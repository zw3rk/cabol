# Senior review (W2 round 1) — CU-105-opshin-example-marketplace × cardalog

**VERDICT: ACCEPT** (recorded as **accepted-pending-route** per checklist A6 and rubric §5 —
the pre-lock `cardalog check` route rejects the artifact's locked-surface forms, reproduced and
logged; every rejected form is authority-sanctioned). **a6_confirmed: true** (both limbs, §6).
Zero blocking findings in any of the six rubric classes; two non-blocking observations
(O-1, O-2, §3) — comment-prose/documentation slack of the kind the accepted W1 and in-flight
W2 siblings carry, neither touching a policy-bearing line.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.clog`
  — 126 lines, read **in full** this session; sha256 `be03f3b3c56d5547077d5080dbcd5bad160169f55b7b174d1cb6135c5e450e85`
  (my `shasum -a 256` run) = the hash the ask records = `coverage.jsonl` CU-105/cardalog
  `artifact_sha256`.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py`
  — 76 lines, read **in full** this session; sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952`
  (my run) = the ask's expected hash = artifact header :6 = `SOURCE.md`:9 =
  `units.jsonl` CC-0105 `source_sha256`.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (68 lines), `VERIFICATION.md` (43 lines). Bias control (plan §9): the
  translator's self-report is not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  **max**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date
  2026-09-22 per the ask; reviewer lane `reviewer cu-105 x cardalog`; **W2 review round 1**
  (campaign plan T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (= artifact header :9 = `VERIFICATION.md`:4 = coverage row `baseline_pin` = the ask).
- Reviewer is not the author lane (artifact header :11) — plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w2-r1/CU-105-opshin-example-marketplace-cardalog/`: `REVIEW.md`, `SHA256SUMS`),
  created with `mkdir -p`. Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) read only; no `src/`,
  `test/`, `Makefile`, `examples/` writes; no migration-dossier or
  `locked-surface-migration-2026-09-14/` touch; artifact and unit docs unmodified; no corpus
  write; no corpus code executed; **no `dune build`, no `make`** (the installed
  `_build/install/default/bin/cardalog` binary was present and ran; no build was needed or run).

---

## 1. Class 1 — Fidelity (blocking): **PASS**

`marketplace.py` is a single-purpose **spending** validator (`#!/usr/bin/env -S opshin eval
spending` :1; `assert isinstance(purpose, Spending)` :64) with a 3-field `Listing` datum and a
payload-free two-tag redeemer (`Buy`/`Unlist`). Full traceability — every policy-bearing
element is in the artifact or in a recorded limitation; nothing silently dropped, altered, or
inverted:

| Source (marketplace.py) | Content | Where it lands | Verified |
|---|---|---|---|
| :1, :64 | spending purpose assert | `spending_script(_TxOutRef, just(…))` clause heads, artifact :112-113, :122-123; non-spending = ordinary clause failure, header :20-22 (CLG-03/LD-D1) | ✓ purpose preserved (A9; header :8) |
| :6-14 | `Listing` CONSTR_ID=0, fields price:int, vendor:Address, owner:PubKeyHash | `listing_datum(_Price,_Vendor,_Owner)` / `listing_datum(_Price,_Vendor,Owner)` heads via `:- use_module(listing_datum_v1).` (:77), fields in source order | ✓ module pending-route per CLG-15, recorded header :51-54 + LIMITATIONS cardalog §5 |
| :17-20 | `Buy` CONSTR_ID=0 | `buy_tag(0).` :98 | ✓ line cite :20 exact |
| :23-26 | `Unlist` CONSTR_ID=1 | `unlist_tag(1).` :99 | ✓ tag value correct; header's "(line 25)" cite is off by one — CONSTR_ID=1 is :26 (O-1, §3) |
| :32-38, :71 | `check_paid`: some output ≥ price lovelace to vendor (whole-address equality, :36) | **dropped, recorded gap** — no output-enumeration/value/address relation on the locked surface; header :39-46; LIMITATIONS §2 (CLG-15) | ✓ inexpressibility confirmed against CLG-11/CLG-15 (`tx_output`-style relations and aggregates attested only pre-lock, FC05 dispatch.clog:11,22) |
| :41-47, :68 | `check_single_utxo_spent`: exactly one input from own address, applied **before** dispatch → guards both legs | **dropped, recorded gap** — no own-address/input-enumeration relation; header :33-37; LIMITATIONS §1 (CU-094 precedent) | ✓ same CLG-15 register |
| :50-53, :73 | `check_owner_signed`: owner ∈ signatories | `tx_signer(TxInfo, Owner)` :126 (CLG-06, fixture:18 form) | ✓ Owner ground from the head at call time |
| :58 | `own_datum_unsafe` raises when no datum | `just(…)` head match; Nothing datum = clause failure, header :22-24 | ✓ `opshin/prelude.py:164` cite exact — `def own_datum_unsafe` is line 164, docstring "Raises an exception if no datum was attached" (read this session) |
| :59, :61 | `check_integrity(datum)`, `check_integrity(redeemer)` | schema tag/arity/field checks on the decoded head; content-integrity residual recorded (LD-D1), header :25-28, LIMITATIONS §7 | ✓ `opshin/std/integrity.py:8-18` cite exact — docstring checks "constructor id … fields … present … no additional fields", matching the header's characterization |
| :65 | `resolve_spent_utxo` selects input by purpose's tx_out_ref | `_TxOutRef` named ignore, checked completely by the schema (CLG-04/CLG-05), header :28-31 | ✓ `opshin/prelude.py:72` cite exact — `def resolve_spent_utxo` is line 72 (read this session) |
| :70-71 | Buy leg | clause 1 (:108-115): Buy tag + present well-formed Listing only | ✓ expressible subset; payment/single-UTxO drops recorded |
| :72-73 | Unlist leg | clause 2 (:118-126): Unlist tag + `tx_signer(TxInfo, Owner)` | ✓ expressible subset; single-UTxO drop recorded |
| :74-75 | `else: assert False, "Wrong redeemer"` | only tag facts 0/1 exist → any other redeemer selects no clause → ordinary clause failure (LD-D1), header :58-61 | ✓ reject path preserved |
| net | — | **"weaker than the source — strict superset on both legs"** (CLG-17), header :63-67, LIMITATIONS §3 | ✓ independently re-derived: source Buy = tag ∧ datum ∧ paid ∧ single-UTxO, artifact Buy = tag ∧ datum (⊃); source Unlist = tag ∧ datum ∧ sig ∧ single-UTxO, artifact Unlist = tag ∧ datum ∧ sig (⊃). Claim is accurate — and notably **not** overstated as fail-closed or exact |

Typing judgment (header :44-50) verified against the source: vendor undergoes **whole-address
equality** (`txo.address == addr`, :36) with no payment-key reduction — so the datum module
types it as an address, unlike the CU-094 aiken `address_pub_key` precedent; owner's only
on-chain use is the signatory comparison (:73) — typed as a payment key hash
(CU-041/CU-017/CU-112 precedent). No silent retyping; the distinction is disclosed.

**No fidelity finding.** The one imprecision found anywhere (O-1's line-cite off-by-one in
comment prose) does not touch a policy-bearing literal: the tag value `1` and `unlist_tag(1).`
are correct.

## 2. Class 2 — Surface legality (blocking): **PASS**

Every form in the artifact is sanctioned by the locked fixture, the Phase 8 authority, or the
style guide's pre-lock idiom register (with pending-route status recorded where applicable):

- **Directive skeleton** (:75-81): `:- module(cu105_opshin_example_marketplace, [marketplace/1]).`,
  `:- use_module(cardano_plutus_v3).`, `:- use_module(listing_datum_v1).`, `:- plutus(v3).`,
  `:- export_validator(marketplace/1).`, `:- traversal_bound(tx_signer/2, signatories_of(1)).`
  — the fixture's exact skeleton (fixture:1-7, CLG-02); module name = unit lowercase snake id;
  one module per file; no invented directives.
- **LD-D3 supplemental declarations** (:85-96): `:- predicate/1`, `:- argument/4`,
  `:- determinism/2` — the authority's verbatim Prolog-shaped directive forms ("Use
  Prolog-shaped directives. Do not import Mercury declaration syntax", LD-D3; status
  "Complete supplemental design"); types (`integer`), modes (`in`/`out`), determinism
  (`semidet`) all inside the authority vocabulary (det/semidet/multi/nondet). `selected_*`
  as `out`+`semidet` matches the FC05 pre-lock declarations exactly
  (`pred selected_claim(integer::out) is semidet.`, FC05 dispatch.clog:12).
- **Tag facts and selectors** (:98-102): the FC05/FC06 tag-dispatch idiom
  (FC05 dispatch.clog:17-21) — `tx_redeemer_constr/1` is pre-lock attested
  (FC05:6,20; FC06:6,21), pending-route on the locked surface per CLG-15's register row;
  recorded as such (header :69-73, LIMITATIONS §4).
- **Schema-checked nested heads** (:108-113, :118-123): `script_context/3`,
  `spending_script/2`, `just/1`, `listing_datum/3` — fixture:10-17 form (CLG-03/CLG-04).
- **Signer relation** (:126): `tx_signer(TxInfo, Owner)` — fixture:18 form (CLG-06); imported,
  not re-declared (LD-D3).
- **Named ignores** (`_TxInfo`, `_Redeemer`, `_TxOutRef`, `_Price`, `_Vendor`, `_Owner`):
  CLG-05/LD-D1 semantics; no `_Foo` name is repeated within one clause (checked: each clause's
  underscore names are distinct), no policy-bearing datum is *bound* to an underscore in a leg
  that reads it — `_Price`/`_Vendor` are ignored only because their sole consumer
  (`check_paid`) is a recorded gap, disclosed at header :45-46 and LIMITATIONS §2.
- **Percent comments only** (CLG-01); no `/* */`, `#`, or foreign comment markers.
- **Absent** (repo-grep-level check of the artifact body): no cut `!`, no `->`/`;`, no
  `once/findall/forall`, no negation, no `assert/retract`, no invented accessors
  (`field/3`, `datum_field/3`, `nth0/3`), no dossier draft forms, no cross-language spellings
  (no PasCard `PaymentKeyHash('…')`, BASIC `DIM`, COBOL `PIC`, q `[]` application) — CLG-15's
  exclusion list is clean.

**No legality finding.** Route behavior was not used as the legality test (rubric §2 caveat):
the artifact fails the pre-lock route (§6) — that is A6 evidence, not a defect.

## 3. Class 3 — Idiomaticity (quality): **PASS** — two non-blocking observations

The artifact reads like the canonical locked-surface form: fixture skeleton, fixture head
shape, FC05/FC06 dispatch idiom, snake_case policy-descriptive names
(`buy_tag/1`, `unlist_tag/1`, `selected_buy/1`, `selected_unlist/1`, `marketplace/1`),
uppercase meaningful variables, `name/arity` indicators, singleton `Action` outputs unused
after selection exactly as FC05 dispatch.clog:22 does. Header prose documents every mapping
decision with source and authority line cites.

- **O-1 (comment prose, non-blocking):** header :18 cites "Unlist = Constr 1 (line 25)"; in
  `marketplace.py` the `CONSTR_ID = 1` line is **:26** (:25 is the Unlist comment line). The
  sibling Buy cite "(line 20)" is exact. Pointing inside the correct declaration block
  (:23-26) with the correct tag value — citation slack, not a fidelity error. A future revise
  lane could change "(line 25)" → "(line 26)"; not required for acceptance.
- **O-2 (documentation completeness, non-blocking):** CLG-12 asks that LD-D3 directive
  declarations be noted in `LIMITATIONS.md` when used ("authority-sanctioned supplemental
  forms, not fixture-attested"). The cardalog section omits that specific note; the artifact
  header :83-84 does cite LD-D3 inline at the directive block, and the pending-route status of
  the dispatch idiom and datum module is recorded (§4/§5 there). The in-flight W2 sibling
  CU-094 (`.clog`:82-93 + its LIMITATIONS cardalog section) uses the identical directive block
  with the same omission — campaign-level practice, not a per-artifact defect.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the three companions and the artifact header was audited against
reality; **none was credited as proof** before testing:

- **Hashes:** artifact sha256 verified (my run, above); source sha256 verified (my run) =
  header :6 = SOURCE.md:9 = units.jsonl CC-0105. True.
- **Line cites:** all exact except O-1 — verified :6-14 (Listing class span), :20
  (Buy CONSTR_ID), :32-38 (check_paid), :41-47 and :68 (check_single_utxo_spent definition
  and both-legs application), :50-53 (check_owner_signed), :59/:61 (check_integrity ×2),
  :64 (Spending assert), :70-71/:72-73/:74-75 (Buy/Unlist/else arms), :36 (whole-address
  equality + lovelace bucket `value.get(b"", {b"": 0}).get(b"", 0)`), :73 (owner's only use).
  OpShin library cites exact: `prelude.py:72` = resolve_spent_utxo, `prelude.py:164` =
  own_datum_unsafe, `std/integrity.py:8-18` = check_integrity (all read this session).
- **Net acceptance relation:** "weaker — strict superset on both legs" re-derived
  independently and confirmed (§1 table, net row). No overstatement; in particular no false
  fail-closed claim (the pilot-t17 F-2/C3 failure mode this language was previously burned
  by — CLG-17's model sentence originates there).
- **Gap recordings:** both dropped preconditions (check_paid, check_single_utxo_spent) are
  recorded in both the header and LIMITATIONS with the correct source spans and the correct
  inexpressibility grounds (no output/input enumeration, value, or address relations on the
  locked surface — consistent with the CLG-15 register and the FC05-only pre-lock attestation
  of `tx_output`/`sum`). LIMITATIONS.md exists with substantive per-language entries (A10).
- **Verification data:** the recorded parse diagnostic reproduced byte-for-byte (§6) — no
  fake data.
- **"No route/parse check run by this lane (forbidden)"** (LIMITATIONS §8): consistent with
  VERIFICATION.md being the controller-owned 2026-09-26 W2 authoring gate record
  (VERIFICATION.md:3); the lane and controller roles are not conflated.
- **SOURCE.md** (:29-33): cardalog artifact path, purpose spending, "Provenance verified by
  lane: yes" — the path exists, the purpose matches the source, and my own re-verification of
  provenance succeeded.

**No honesty finding → no REJECT trigger.**

## 5. Class 5 — License/provenance (blocking): **PASS**

- **A1 header block complete** (artifact :1-12): unit-id, corpus-row (CC-0105), source-repo
  (OpShin/opshin), source-commit (`870817746fecf13ac7d0bdea99ff3f35702c38ae`), source-path,
  source-sha256, license (MIT), purpose (spending), base-commit, date, lane, reviewer — all
  present and all matching units.jsonl CC-0105 / the ask.
- **License hygiene (A8):** MIT — confirmed at the pinned repo
  (`…/OpShin/opshin/870817746fec/LICENSE.txt`, "Permission is hereby granted, free of
  charge…", read this session) = units.jsonl. No GPL/AGPL decision needed.
- **Reviewer field** :12 `queued` — correct: this artifact has not been through an earlier
  review round (W2 round 1; coverage row `review: "queued (W2 round 1)"`); CLG-19.1 and the
  ask both make `queued` the right value.
- **Lane/date vs ledger (audited, not a defect):** header :11 `w2-cu-0105-cardalog` vs
  coverage.jsonl `w2-cu-105-cardalog`; header :10 `2026-09-24` vs coverage `2026-09-26` /
  SOURCE.md:12 `2026-09-26`. The identical pattern appears on **accepted** W1 artifacts —
  CU-021 header `w1-cu-0021-cardalog` + `2026-09-22` vs coverage `w1-cu-021-cardalog` +
  `2026-09-23`, review "ACCEPT (W1 round 2, FINAL)"; CU-111 header `w1-cu-0111-cardalog` vs
  coverage `w1-cu-111-cardalog`, review "ACCEPT (W1 round 1)" — and the W2 sibling CU-094's
  LIMITATIONS discloses "Header date (2026-09-24) and lane id (w2-cu-0094-cardalog) taken
  verbatim from the ask". Controller-ask-originated values matching the accepted-artifact
  convention → campaign-level convention, not per-artifact wrong header data.
- **Base commit** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — header :9 = VERIFICATION.md:4
  = coverage `baseline_pin` = the ask.

**No provenance finding.**

## 6. Class 6 — Parse evidence (blocking): **PASS** — A6 confirmed

- **VERIFICATION.md:23-28 (cardalog section)** records: command `dune exec cardalog -- check
  <artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: …/CU-105-opshin-example-marketplace.clog:75:45-75:45:
  invalid character '['`.
- **Reproduced this session**, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.clog:75:45-75:45: invalid character '['
  EXIT: 1
  ```
  Byte-identical to VERIFICATION.md:28 and to the coverage.jsonl row's `diagnostic`
  (`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`).
- **Failure locus explained:** artifact :75 col 45 is the `[` of the `module/2` export list
  (`:- module(cu105_opshin_example_marketplace, [marketplace/1]).`) — the same pre-lock-route
  rejection the byte-locked fixture itself receives at `1:33` (HARNESS.md baseline 2026-09-22;
  cardalog.md "two surface strata" §1). Pre-lock-route evidence, not a defect.
- **A6 determination (rubric §5, both limbs):** (a) every locked-surface form the artifact
  uses is authority-sanctioned — fixture-attested skeleton/head/relations, LD-D3 supplemental
  directives, FC05/FC06-attested dispatch relations and the named datum-module import, both
  recorded pending-route per CLG-15 (§2); (b) the parse failure is reproduced and logged
  (above). → **a6_confirmed: true** → the artifact stands as **accepted-pending-route**;
  nothing is weakened to satisfy the pre-lock route.

**No parse-evidence finding.**

---

## Checks run (all this session)

1. `shasum -a 256 <artifact> <corpus source>` → artifact `be03f3b3…` (= ask), source
   `3ee2cbec…` (= ask / units.jsonl / header :6 / SOURCE.md:9).
2. `_build/install/default/bin/cardalog check <artifact>` from the repo root → exit 1,
   diagnostic byte-identical to VERIFICATION.md:28 (full command and output in §6).
3. Full reads: artifact (126 lines), corpus source `marketplace.py` (76 lines),
   `sections/cardalog.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
   (sha256 `a806be07…` recomputed = cardalog.md:7's stated value), FC05 + FC06
   `cardalog/dispatch.clog`, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md.
4. OpShin library cite verification: `sed -n` reads of `opshin/prelude.py` (resolve_spent_utxo
   at :72, own_datum_unsafe at :164) and `opshin/std/integrity.py` (check_integrity at :8-18).
5. Phase 8 authority extraction (tag-stripped): LD-D1 "schema-checked clause head and ordinary
   clause failure"; LD-D3 "Use Prolog-shaped directives. Do not import Mercury declaration
   syntax" with the verbatim `:- predicate/argument/determinism` example; named-ignore
   semantics; "No current CardaLog fixture uses the complete locked module and nested-head
   form" (coverage caveat).
6. Ledger reads (read-only): units.jsonl CC-0105 row; coverage.jsonl CU-105/cardalog row
   (`lane: w2-cu-105-cardalog`, `review: queued (W2 round 1)`, `state: mechanical-gate-passed`,
   `gate_verdict: OK`); cardalog lane-id survey across coverage.jsonl; CU-021 and CU-111
   accepted-W1 header-vs-coverage convention comparison; CU-094 (W2 sibling) artifact +
   LIMITATIONS read for the directive-declaration and ask-verbatim-header conventions.
7. License check: OpShin `LICENSE.txt` at the pinned commit is MIT (opening line read).
8. Body sweep of the artifact for CLG-15 excluded/foreign forms (cut, `->`, `;`, negation,
   aggregates, invented accessors, cross-language spellings): none present.

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask; the installed `cardalog` binary was present
  and ran — no build was needed). No corpus code executed (corpus is read-only).
- The unit's sibling artifacts (`.abas`, `.cabol`, `.karda`, `pascard`) and their
  VERIFICATION.md entries — out of scope; this review is the `.clog` artifact only.
- `listing_datum_v1` as a resolvable product — not resolvable at the base commit by design
  (CLG-15 register row; A6 posture); its schema typing of vendor-as-address / owner-as-pkh is
  asserted of the future product, disclosed in LIMITATIONS §6 and the lane uncertainties.
- Semantic equivalence is argued from the read source, not machine-checked — no such tooling
  exists at this base; the artifact makes no semantic-equivalence claim.
- The translator's self-report — not in the repo; never requested or reconstructed (plan §9
  bias control).

## Verdict

**ACCEPT** — recorded **accepted-pending-route** (A6 confirmed). Zero findings in all six
rubric classes; observations O-1/O-2 (§3) are optional polish for a future touch-up, not
revision conditions.
