# Gap analysis — missing features, open questions, and residual debt

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17` (closed 2026-10-02; W7 makeup
wave complete; **770/770 artifacts accepted or accepted-pending-route across 154 units**;
commit 2b6a82578).

Method: this document is **data-derived**, not memory-written. Sources: all 770 artifacts'
controller-assembled LIMITATIONS.md records (7,854 limitation bullets), `coverage.jsonl`
(770 rows), `dispositions.jsonl` (113 records), the five style guides' expressibility-gap
registers (CBL-25/26, PAS-15, ABA-20, KRD-15, CLG-15), the wave review dossiers
(reviews/w0–w7, dispositions-t27, t31-final, t31/w7 confirmations), STATUS Stages 1–12,
and the defect-remediation packet record. The gap-class census below is a regex
classification over the limitation bullets — classes overlap and a bullet can match
several classes, so counts are a frequency signal, not a partition.

---

## 1. Executive summary

The campaign's honest bottom line: **the locked five-language surfaces can fully express
roughly one policy axis — signature-gated spending with a lower-bound time fence — and
record 7,854 distinct limitation bullets describing everything else the 240-row Cardano
corpus demanded.** The single largest missing capability class, by a wide margin, is
**value/multi-asset access** (~1,500 bullet-hits across all five languages): reading,
folding, and comparing transaction value is what real DeFi policy is made of, and the
locked surfaces expose at best census/count probes keyed to one script address.

Ranked by corpus impact:

1. **Value/multi-asset algebra** — the #1 gap in every language (345 hits in pascard
   alone). AMM/lending/stablecoin rows (W4, W7) reduce to fail-closed or partial records
   because reserves, fees, and balances cannot be compared.
2. **Script parameterization** (583) — validators that take parameters (fee hashes, policy
   ids, config references) have no carrier; every campaign artifact relocates them to
   disclosed placeholders (cabol `VALUE SPACES`, karda "contract parameters", pascard
   dropped-per-PAS-21(3)), which ship fail-closed until deployment substitutes them.
3. **Credential/address construction & equality** (460) — "is this output at *my* script?"
   and role-token/party identity are unsayable; census probes approximate them with
   disclosed fail-open/closed corners.
4. **Output-datum / continuation reads** (354) + **state threading** (344) — state-machine
   contracts (escrow ladders, vesting continuations, order books) cannot verify their own
   next state, so advancing arms key fail-closed after their expressible prefix.
5. **Arithmetic beyond +/-** (343) — mul/div/mod/floor are absent (pascard: only `>=` is
   evidenced), collapsing fee/price/bond math.
6. **Redeemer payload binding** (270) — only tag-level dispatch exists (cabol's
   EVALUATE MATCHING binds; cardalog/karda/pascard/adabasic mostly cannot), so multi-field
   redeemers (indices, amounts, choices) are unread.
7. Then, in order: loops/recursion (228), **withdrawals/rewarding views** (224),
   **validity-interval upper bound** (208), crypto primitives beyond sha256/ed25519 (197),
   list traversal (194), mint-field views in spending context (177), map operations (145),
   datum-schema products (144), role-token/multisig authorization (144), strict/upper/infinite
   time fences (143), reference-input access (126), higher-order callbacks (109),
   positional I/O access (101), bytestring ops (79).

**Consequence census:** 136 of 154 units have at least one language cell whose honest
rendering is *accepts nothing* (fail-closed rung); 122 units disclose at least one
fail-open leg; 148 mention fail-closed postures. 618 of 770 artifacts are
`accepted-pending-route` (the base-commit routes reject the locked surface — expected A6
evidence, re-verifiable mechanically when the surface lands).

---

## 2. Missing features, per language

### What exists today (evidence, not aspiration)

- **cabol** — the richest probe set (33 CALLs actually used across the corpus):
  data-constr decode (`tag/field-{int,bytes,data}`), datum-field reads on
  input/output/reference-input, censuses (`count-tx-{inputs,outputs}-at-script`,
  `count-tx-outputs-at-address-with-lovelace-at-least`), value sums
  (`sum-{input,output}-value-at-{script,address}`, `value-of-output-asset`,
  `value-paid-to-pubkey`, `value-spent-of-asset`, `value-of-mint-asset`),
  `tx-valid-from/to`, `sha256`, `blake2b`, `verify-ed25519-signature`,
  `data-equals`, bytestring cons/convert, `EVALUATE MATCHING` redeemer binds,
  `USAGE DATA MAP-OF` iteration, COMPUTE +/-, VALIDATE TIME-RANGE.
- **pascard** — SignedBy, Context.Redeemer.Sha256, StartsAtOrAfter/StartsAfter,
  ValuePaidToAtLeast, MintsExactlyOne/AuthoritySpent (minting shell only),
  datum-relocation convention; `>=` is the only evidenced comparison.
- **adabasic** — SPENDING CONTEXT Ctx, Ctx.Signers membership, Ctx.ValidityStart,
  SELECT CASE REDEEMER (constructor labels), REJECT channel.
- **karda** — the four-part locked skeleton, `tx[`validity;`from]` checked view,
  require-membership idiom, redeemer-blind `0b`/`1b` bodies, datum modules by convention.
- **cardalog** — Horn heads over spending_script/just(datum), tx_signer/2,
  tx_validity_start/2, tx_redeemer_constr/1, tx_output/2 (pkh+lovelace only),
  tag-fact ladders, declared-no-clause carriers.

### The five gap registers (style-guide law; each is a "record, never invent" list)

- **CBL-25 (cabol)**: no parameterized subroutines, no user-defined functions, no
  list/occurs length intrinsic, no `STRING/UNSTRING`, no pointer semantics, no floats,
  no whole-record structural equality, no arbitrary Data introspection, no GO TO family.
- **PAS-15 (pascard)**: 15+ numbered gap classes — (3) constructor payloads/datum
  records, (5) if/then/else, (6) iteration/positional access, (7) functions/recursion,
  (8) option types, (9) tuples/sets, (10) field types beyond PaymentKeyHash/Integer,
  (11) arithmetic beyond `>=`, (12) token-membership predicates, (13) non-spending
  purposes, (14) off-chain/harness effects.
- **ABA-20 (adabasic)**: no value/mint/withdrawal views, no output/other-datum reads,
  no arithmetic/loops, no functions, no redeemers payload, no non-spending purposes,
  in-file types pre-lock only.
- **KRD-15 (karda)**: (1) identity literals, (2) non-spending combinators (no minting/
  withdrawal entries exist at all), (3) non-Just datum handling, (4) redeemer dispatch,
  (5) inputs/outputs/reference/fee views, (6) views beyond the documented TxInfo checked
  set, (7) loops/recursion, (8) arithmetic beyond the attested operator set.
- **CLG-15 (cardalog)**: no redeemer-payload heads, no input/own-output/value relations,
  no map fold/size, no disjunction/cut, no crypto relations beyond sha256_eq (pre-lock),
  no validity upper bound, no non-spending purpose constructors, datum modules not
  resolvable products.

### Cross-cutting structural gaps (all five languages)

1. **Non-spending purposes**: only spending is locked everywhere. Minting exists
   partially (pascard FC04 shell; cabol MINTING-INFO boundary) but rewarding/certifying/
   voting/proposing have **no** boundary in any language — every oracle-reward, governance,
   and staking row records these legs as untranslatable purpose gaps.
2. **Datum-schema products**: the `<T>DatumV1` modules every artifact imports are named
   stand-ins, not resolvable products (144 bullets). Provisioning them is library-layer
   work the campaign explicitly left outside its scope.
3. **Self-identity**: no language can state "my own script hash/credential" — the root
   cause of the census-approximation corners and the placeholder class.
4. **Determinism/evaluation-order corners**: bytestring ops, sha256 over constructed
   data, and dict ordering each carry disclosed one-tick/fail-open corner classes
   (CU-112 interval corner, CU-082 list.at semantics, opshin dict-subscript KeyError class).

---

## 3. Corpus rows still untranslated (86 of 240, all honestly dispositioned)

| Class | Rows | What would change it |
|---|---|---|
| fragment-only | 53 | Nothing — source absent/incomplete/compiled-only in the pinned snapshot (T-27 verified each against the corpus tree) |
| wave-selection-pass | 16 | A future wave picks them; 9 carry per-row pass notes in wave docs, 7 rest on the pilot's documented selection bias |
| duplicate | 9 | Nothing — content-dedup with translated twins (each twin verified accepted) |
| off-chain-only | 5 | Nothing — no on-chain content (verified per pinned tree) |
| capability gap | 3 | See §4 |

All 240−86 = 154 selected rows are translated, reviewed, and accepted; the 27 W7 rows
resolved the entire user-decided open-obligation set (15 T-28 rows + 12 license rulings).

## 4. The three capability near-misses (T-26 records; family-backlog items)

1. **CC-0100 bitwise ops** — the policy *is* `bytes_big_from_unsigned_int` + bitwise
   XOR/AND/OR. Unlock: expose the UPLC bitwise builtins in ≥1 language (cabol FUNCTION
   syntax is the natural carrier). One row.
2. **CC-0125 Hydra** — KZG membership-proof verification over an L2 snapshot state
   machine. Unlock options: expose BLS12-381 KZG verification (large), or **carve the
   `deposit.ak` subset** (7.7 KB, simple) as its own corpus row — recorded as the cheap
   path.
3. **CC-0238 Glow** — higher-order interpreter datum (variable/function/datatype maps
   interpreted at validate time). No surface change plausibly closes this; the recorded
   honest path is **re-derivation** of concrete DApp instances as bespoke first-order
   state machines (explicitly not a translation).

## 5. Open questions — decisions that remain with the user

1. **R19 fixture repair** — untouched by the campaign (interlock-verified); still yours.
2. **Publication licensing** — the project is private; W7 translated 4 copyleft rows
   (GPLv3/AGPLv3) under your explicit license exception, and several empty-record rows,
   **with the ruling disclosed in every provenance header**. Before any public release:
   decide how GPL-derived translations may be published (or reclassify), and execute the
   CC-0133 "confirm Apache-2.0 declaration against upstream before publication" caveat.
   The corpus bytes themselves were never modified (read-only law held throughout).
3. **DEF-J-04 (karda `-o` legacy flag grammar)** — withdrawn as misdiagnosed; the
   dash-leading-path handling is byte-pinned by `test_k1f_fc05_cli.ml`. Keep-compatible
   (current state) or change the pinned grammar: still an open user call, recorded in the
   defect-remediation close-out.
4. **Route landing decision** — when the locked-surface migration ships the surface at
   HEAD, the 618 accepted-pending-route artifacts need the mechanical re-verification
   sweep (§7). Whether that ships as part of the migration or as a campaign echo is a
   scheduling call.

## 6. Residual record/process debt (honest, non-blocking)

- **Controller tooling**: coverage/VERIFICATION diagnostics truncate at 200 chars
  (flagged by ≥3 reviewers); one VERIFICATION staleness class (post-revise line shifts)
  was fixed wave-by-wave — worth automating.
- **T-30 full-campaign matrix predates W7** (635 rows at then-HEAD). The W7 T-22 gate
  covered the 135 new rows at final HEAD; a single re-run of the full 770-row matrix at
  true final HEAD would close the loop (mechanical, one command per row).
- **Conventions drift** (all reviewer-censused, non-blocking): 63 lane-id header/coverage
  zero-padding mismatches; lane-id form `wN-cu-NNN` vs `wave-<slug>`; purpose-token
  separators (`+` vs `/`); authoring-date vs revise-date headers; `catalogue-map.jsonl`
  staleness for CC-0165/0181/0237 (dispositions.jsonl is the corrected record);
  dispositions class label `user-promoted-untranslated` is now historical for 27 rows
  (wave=W7 marks them).
- **W7 has no T-31-style cross-language consistency leg** (T-31 ran pre-W7). Unit-level
  posture divergences in W7 (CU-083/129/133/134 subject and rung splits) were each
  disclosed and reviewer-sanctioned per cell, but no single fresh-eyes pass scored the
  unit-level stories together. A cheap one-shot (3–4 units × 5 languages, GLM-5.3) would
  mirror T-31's CU-214/031 treatment; alternatively accept the per-cell disclosures as
  the record.
- **Process findings to carry forward** (STATUS Stage 10 "lessons" carries the full list):
  per-cell reviews miss family-wide facts (controller greps caught 3+ cells reviewers'
  lists missed); generated registries must not truncate source notes; the pre-submission
  script gate caught a real defect on **every** submission (stale literals, a predicate
  matching 19≠16 rows, catalogue-tag wave misattribution, an ASI prompt-truncation that
  would have silently no-opped 135 lanes, a `.then`-on-`push` type error); wave sizing
  drifted below plan (W4–W6) and license promotions were ingested unevenly (W3/W5 vs
  W4/W6) — both recorded, both resolved by W7.

## 7. Locked-surface migration interlock (the platform-side open thread)

- **Stage 1 is unblocked**: R9 measured 16/16 pass-control (optimization-level invariance),
  executed via the documented controller bypass of the frozen L→T→S chain.
- **R10 lesson (open architecture question)**: the frozen chain is structurally
  self-sealing (L pins the R9 path, T authenticates only the R9 argv, S demands the
  frozen argv). Any future correction must redesign L+T+S **together**, not patch T —
  recorded in the R10 review dossiers as N-1/N-2/N-3.
- **When the surface lands at HEAD**: re-run the per-row parse sweep
  (`_build/install/default/bin/<lang> {parse|check} <artifact>`) over the 618
  accepted-pending-route rows; recorded diagnostics + digests make it fully mechanical
  (the T-22/T-30 scripts are reusable as-is). Rows that flip to parsed-clean move to
  plain `accepted`; rows that fail for *new* reasons surface as fresh findings.

## 8. Defect-remediation leftovers (recorded, non-blocking)

DEF-B-05 residual probes (newly-compiling WO-G legs unassigned); E-18 test-comment drift;
DEF-D-03 miscitation note; DEF-J-04 (§5.3). All carry evidence in the packet close-out
(STATUS Stage "Defect remediation — COMPLETE").

## 9. Prioritized backlog

| P | Item | Unlock | Size |
|---|------|--------|------|
| P0 | Value/multi-asset read+fold+compare probes (all languages; cabol CALL set is 80% designed already) | ~1,500 recorded gaps; makes W4/W7 AMM rows meaningful | large, substrate |
| P0 | Redeemer payload binding (fields beyond tag) | 270 gaps; every state-machine row | medium |
| P1 | Own-script identity (hash/credential) + credential equality | 460 gaps; kills the placeholder class | medium |
| P1 | Output-datum reads on continuation outputs + datum-schema product provisioning | 354+144 gaps; state machines | medium |
| P1 | Non-spending purposes (rewarding first) | 224 gaps; oracle/staking rows | large |
| P2 | Arithmetic operators (mul/div/mod) | 343 gaps | medium |
| P2 | Validity upper bound / strict fences | 208+143 gaps; removes the one-tick corner classes | small |
| P2 | Route landing + 618-row re-verification sweep | closes accepted-pending-route | mechanical |
| P3 | Bitwise builtins (CC-0100); Hydra deposit.ak carve (CC-0125) | 1 row each | small |
| P3 | Convention normalization pass (lane ids, tokens, dates); 200-char truncation fix; full T-30 re-run at final HEAD | record hygiene | small |
| P3 | W7 cross-language consistency one-shot (optional) | parity with T-31 | small |

---

*Every count and class in this document is reproducible from the ledgers; the census
scripts ran 2026-10-02 against coverage.jsonl @ 770 rows, dispositions.jsonl @ 113
records, and the 154 unit LIMITATIONS.md files.*
