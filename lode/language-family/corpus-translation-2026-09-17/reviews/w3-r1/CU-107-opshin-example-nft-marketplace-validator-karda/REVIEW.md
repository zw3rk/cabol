# Senior review (W3 round 1) — CU-107-opshin-example-nft-marketplace-validator × karda

**VERDICT: ACCEPT** (recordable **accepted-pending-route** — a6_confirmed: true and
the route rejects) — **a6_confirmed: true**. Zero blocking findings across all six
rubric classes. The artifact is the locked fixture's exact idiom with the unit's
names substituted; every policy-bearing element of the source is either rendered
(the Cancel signer guard, verbatim membership idiom) or recorded as a gap with the
correct direction labels; every testable claim in the controller-assembled
companions re-verified against primary evidence; the route rejection reproduced
byte-identical by me on the artifact and on the locked-fixture control.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.karda` — 101 lines, sha256 `dd542da72bf086b9210af45cbe6fd985449c63f07d5839c9334a25b920397c10` = the hash the ask names (my `shasum -a 256`, check 1). Unit directory `git status --porcelain` → empty; landed in the W3 authoring commit `fca30f675` ("corpus-idiomatic: W3 wave authoring (T-19) — 24 units × 5 languages, controller r1 gate passed", check 15).
- **Corpus source of record (read in full, 48 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_marketplace_validator.py` — sha256 `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4` = the ask's expected value = artifact header :6 = `SOURCE.md:9` = `units.jsonl` CU-107 `source_sha256` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (75 lines; karda section :50–60), `VERIFICATION.md` (43 lines; karda section :30–35) — all read in full this session; every testable claim re-derived (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines, read in full); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8); Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = `campaign.lock.json` `phase8_authority_digest`; `spendingValidator` ×7, `exportValidator` ×5, "Karda actions" section present, check 13); `REVIEW-RUBRIC.md` read in full. FC00–FC07 karda examples used through the style guide's citations (the artifact uses none of their pre-lock forms).
- **Precedent artifacts read:** `CU-105-opshin-example-marketplace.karda` in full (the same-repo W2 sibling — r1 REVISE for a KRD-17 direction-label defect, r2 **ACCEPT accepted-pending-route**, both dossiers read; `reviews/w2-r1/CU-105-…-karda/REVIEW.md`, `reviews/w2-r2/CU-105-…-karda/REVIEW.md`); `CU-021-…-htlc-aiken.karda` in full (W1 accepted; the redeemer-blind disposition and `<X>DatumV1` module convention); `CU-011-…-crowdfund-ai.karda` policy body grep-verified (:36 "no redeemer reaches the [policy]", :108 membership guard — the cited CU-011 disposition is real, check 10).

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max. Date **2026-09-27** (ask-pinned reviewer date). Campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (the ask; = artifact header :9
  = `campaign.lock.json` `campaign_base_commit`, check 15). **W3 review round 1**
  (campaign plan T-21); reviewer per the user's 2026-09-28 fourth
  review-provider-substitution direction (CLAUDE.md; the Kimi allowance was
  exhausted mid-W3-r1). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo and
  was neither requested nor reconstructed. `SOURCE.md`/`LIMITATIONS.md` are
  controller-assembled from that self-report; every claim in them was treated as
  an assertion to test — §4 lists each testable claim and the primary evidence.
- **Writes:** only this dossier directory
  (`…/reviews/w3-r1/CU-107-opshin-example-nft-marketplace-validator-karda/`):
  `REVIEW.md` and `SHA256SUMS`. No campaign ledger touched
  (`campaign.lock.json`, `units.jsonl` read only; `catalogue-map.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` not opened). No write to
  `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and
  everything under `examples/corpus-idiomatic/` unmodified. **No `dune build`, no
  `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is
  (staleness checked, §6). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source (48 lines) is a single-purpose spending OpShin validator: it asserts
`isinstance(purpose, Spending)` else `assert False, "Invalid purpose"` (:32-35),
decodes the datum via `own_datum_unsafe` (:37) as `NftMarketplaceDatum =
Tuple[Value, Address, PubKeyHash]` (:11, unpacked :39), reads the integer
redeemer (:38; `NftMarketplaceRedeemerBuy = 0` :8, `…Cancel = 1` :9) and
dispatches: `Buy` → `assert has_valid_payment(tx.outputs, address, price,
own_input)` (:41-42; the helper :14-26 scans outputs for `output.address ==
address ∧ equals_data(output.value, price_data) ∧ isinstance(output_datum,
SomeOutputDatum) ∧ equals_data(output_datum.datum, own_input_data)`), `Cancel` →
`cancel_key in tx.signatories; assert is_signed` (:43-45), else
`assert False, "Invalid redeemer"` (:46-47).

**Purpose never swapped (A9):** header :8 `/ purpose: spending`; the entry is
`PlutusV3.spendingValidator[…]` (:95-98), whose call site states Spending
(KRD-03; authority LD-K3); = the catalogue row CC-0107 "Script purpose:
Spending" (check 3). Not a dual-purpose source — the single-purpose rendering is
exact.

**Traceability table** — every policy-bearing source element → artifact or record
(all line cites re-verified against my full read of the source):

| Source (`nft_marketplace_validator.py`) | Where it lands | Verified |
|---|---|---|
| `NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash]` (:11), unpack `price, address, cancel_key = datum` (:39) | `NftMarketplaceDatumV1` module record (header :69-79): fields price/address/cancel_key in source order, Value/Address spellings recorded as module-record gaps, `cancel_key` the attested PubKeyHash spelling; referenced qualified at :96 | ✓ order and types match :11/:39; the Tuple→Data constr-tag encoding is recorded unverifiable from the snapshot (LIMITATIONS :56 — pluthon not vendored, my check 12) so the record makes **no tag claim** |
| Redeemer int constants Buy=0 (:8), Cancel=1 (:9), dispatch (:41-45), `"Invalid redeemer"` else (:46-47) | **inexpressible** — the locked combinator passes no redeemer (KRD-15(4)); recorded header :35-38, :60-66; LIMITATIONS :52 | ✓ KRD-15(4); the same disposition accepted for CU-105 (r2 ACCEPT) and CU-021/CU-011 (check 10) |
| `has_valid_payment` (:14-26, applied :42) — output-address equality (:20), `equals_data(output.value, price_data)` (:20), `SomeOutputDatum` inline-datum inspection (:22-24; `opshin/ledger/api_v3.py:271-278`), `equals_data(output_datum.datum, own_input_data)` (:22-24) | **dropped, fail-direction recorded**; contract kept as comment (header :46-57); LIMITATIONS :53 | ✓ all three library cites verified in the snapshot (my reads: `prelude.py:164-172` `own_datum_unsafe` "Raises an exception if no datum was attached"; `std/builtins.py:194-196` `equals_data` "Equality between two complex classes"; `ledger/api_v3.py:271-278` `SomeOutputDatum` `CONSTR_ID = 2`, docstring "inlined") — output traversal and raw-Data equality are not in the locked surface's closed list (KRD-15(5)/(6)) |
| `cancel_key in tx.signatories; assert is_signed` (:43-45) | **KEPT** — :88 `require["cancel key did not sign";(datum`cancel_key) in tx`signatories];` | ✓ exact condition (membership over the full signatory list, KRD-10, fixture :4 idiom); source asserts are message-less (:42, :45 — verified), the require text is disclosed as lane-chosen diagnostic, not policy (header :79-80; LIMITATIONS :57) |
| `assert isinstance(purpose, Spending)` else `"Invalid purpose"` (:32-35) | combinator call site pins Spending (:95-98; header :27-33) | ✓ KRD-03 / LD-K3 |
| `own_datum_unsafe` required datum (:37) | combinator fixes datum presence + type (header :30-33; comment :92-94) | ✓ KRD-15(3); `prelude.py:164-172` docstring confirms the raise on missing datum — "a missing datum rejects in both" is true |

**No silent simplification:** every dropped leg has both an in-artifact record
and a LIMITATIONS karda entry. The source's three message literals are handled:
"Invalid purpose" → combinator purpose pinning (header :28-30), "Invalid
redeemer" → recorded in the weaker-side enumeration (header :63-64), the
message-less asserts → disclosed as such (header :79-80).

**Net acceptance relation — independently re-derived (not credited).** Artifact
admits: Spending ∧ datum decodes as the module's `NftMarketplaceDatum` ∧
`cancel_key ∈ tx`signatories`. Source admits: Spending ∧ decodable Tuple datum ∧
(redeemer=0 ∧ has_valid_payment ∨ redeemer=1 ∧ cancel_key signs). Artifact-only
acceptances (weaker): cancel_key-signed spends with redeemer=0 failing
`has_valid_payment`, and cancel_key-signed spends with redeemer ∉ {0,1}
("Invalid redeemer"); source-only acceptances (stronger): redeemer=0 Buys with
valid payment that are not cancel_key-signed. Neither set contains the other —
**"neither weaker nor stronger" (header :59-66, LIMITATIONS :54) is correct, and
the direction labels are correct** — the CU-105 r1 blocking defect (F-1: the
dropped-redeemer widening misfiled under "Stronger") is **not repeated here**:
the widening sits under "Weaker" in both the header (:60-66) and LIMITATIONS
(:54). Redeemer-blind soundness holds: modulo the recorded gaps, every admitted
spend is source-admissible via the Cancel redeemer (whose only condition is the
stated guard), so the blind guard fabricates no acceptance class of its own
(header :39-44 — my derivation agrees).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not by route acceptance

The artifact has exactly **10 code lines** (check 7 census); each is
fixture-sanctioned:

| Artifact line | Form | Sanction |
|---|---|---|
| :1-12 | `/`-slash A1 provenance header, one `/` per line | KRD-02; fixture :1 device |
| :14-80 | `/`-slash narrative header, `/` at column 1 | KRD-02; fixture :1, :9, :15 |
| :82 | ``imports:`PlutusV3`NftMarketplaceDatumV1;`` | KRD-03(1)/KRD-14; fixture :2 verbatim shape; the `<X>DatumV1` convention of accepted CU-021 :75 / CU-105 :89 |
| :84, :86-87, :91-94, :100 | in-body `/` comments after whitespace | KRD-02 (slash after whitespace is a comment) |
| :85 | `nftMarketplaceLogic:{[tx;datum]` | KRD-03(2); fixture :3 shape; the two-parameter policy the combinator requires |
| :88 | `require["cancel key did not sign";(datum`cancel_key) in tx`signatories];` | fixture :4 idiom exactly — single key bracketless, parenthesized left of infix (KRD-06), membership signer check (KRD-10), guard-clause require with distinct message (KRD-07) |
| :89 | `  1b` | KRD-12 Boolean atom; fixture :6; scalar Boolean result (KRD-04) |
| :90 | ` };` | fixture :7 identical |
| :95-98 | `compiledValidator:PlutusV3.spendingValidator[` / `  NftMarketplaceDatumV1.NftMarketplaceDatum;` / `  nftMarketplaceLogic` / ` ];` | KRD-03(3)/KRD-14; fixture :10-13 identical shape incl. qualified `Module.Type` datum reference |
| :101 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4)/KRD-05; fixture :16 verbatim |

**No invented syntax (A3/A7):** no `plutus: v3` / `ctx: ScriptContext` preamble
(KRD-01), no percent comments (check 7: zero), no `on Tag:` dispatch, no ledger
traversal views, no identity literals (KRD-12), no dossier algebra (KRD-13), no
glyph/Unicode syntax — the file is **pure ASCII** (check 7:
`LC_ALL=C grep -n '[^ -~]'` empty). **No cross-language leakage:** a token scan
for SCRIPT-CONTEXT/TARGET/USES/PROGRAM/EVALUATE/`:-`/`on Tag`/`constrType`/
`cast`/`where`/primed views outside comments hit nothing (check 7). **No
pseudo-import:** `` `NftMarketplaceDatumV1 `` is the campaign datum-module
interface obligation — the fixture's own `VestingDatumV1` resolves nowhere at
base either (check 11: only the three locked fixture files reference it), the
identical status accepted for CU-105's `ListingDatumV1` (w2-r2 ACCEPT) and
CU-021's `HtlcDatumV1`; recorded as a module-record gap (LIMITATIONS :55). **No
embedded UPLC.** The W3-specific mint-forms concern does not apply: this is a
spending artifact with no `Context.Tx.MintsExactlyOne`/`AuthoritySpent` forms
and no v3 pragma — the known v3-pragma-plus-mint-forms grammar failure cannot
arise here.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS** — no findings

The file reads as the locked fixture with the unit's names substituted:
four-part skeleton in fixture order (KRD-01/KRD-03), lowerCamelCase
`nftMarketplaceLogic`/`compiledValidator` (KRD-11), the fixture's own
policy/combinator/export comments mirrored (:84, :92-94, :100), one
guard-clause `require` with a distinct message ending `1b` (KRD-07), the signer
check in the fixture's exact membership idiom (KRD-10), explicit name-blind
entry registration (KRD-05), qualified datum reference (KRD-14). The snake_case
datum key `` datum`cancel_key `` preserves the source field name — the
campaign's keep-source-names convention, with accepted precedent (CU-037
`` datum`script_owner ``, CU-041 `` datum`lock_until ``, check 14). No rewrite
suggested.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived

`LIMITATIONS.md` exists with a karda section (:50-60, A10 ✓). Claim-by-claim
audit of the karda-facing claims:

| # | Claim (location) | My verdict | Evidence |
|---|---|---|---|
| H1 | Source sha256 `fe7c23ba…d31e4` (header :6, SOURCE.md :9) | **TRUE** | my own `shasum -a 256` (check 2) |
| H2 | All `nft_marketplace_validator.py:N` cites (:7, :8, :9, :11, :14-26, :20, :22-24, :32-35, :37, :39, :41-45, :42, :43-45, :44-45, :46-47) | **TRUE** | each re-verified against my full read of the 48-line source (check 5) |
| H3 | "the combinator passes no redeemer (KRD-15(4))" (header :35-36) | **TRUE** | KRD-15(4); accepted CU-021 :29 and CU-105 :36 record the same |
| H4 | `own_datum_unsafe` "raises when no datum is attached — opshin/prelude.py:164-172" (header :31-33) | **TRUE** | my read of `prelude.py:163-172`: docstring "Raises an exception if no datum was attached" (check 12) |
| H5 | `equals_data` raw-Data equality cite `opshin/std/builtins.py:194-196` (header :48-50) | **TRUE** | my read: `@wraps_builtin def equals_data … "Equality between two complex classes"` (check 12) |
| H6 | `SomeOutputDatum` cite `opshin/ledger/api_v3.py:271-278, CONSTR_ID 2 "inlined"` (header :52-53) | **TRUE** | my read: `class SomeOutputDatum(PlutusData)` `CONSTR_ID = 2`, docstring "inlined" (check 12) |
| H7 | Redeemer-blind disposition "CU-021/CU-011/CU-105" (header :39; LIMITATIONS :52, :60) | **TRUE** | CU-021 read in full (redeemer-blind, W1 accepted); CU-011 :36/:108 grep-verified; CU-105 same disposition, W2 r2 ACCEPT (check 10) |
| H8 | Net relation "neither weaker nor stronger" with weaker = cancel_key-signed any-redeemer, stronger = source-valid Buys without the cancel signature (header :59-67; LIMITATIONS :54) | **TRUE** | independently re-derived §1; **direction labels correct** (CU-105 r1 F-1 lesson applied) |
| H9 | "Tuple→Data constr-tag encoding unverified from the snapshot … pluthon … not vendored" (LIMITATIONS :56, :60; `type_impls.py:1042-1094`, `plt.FunctionalTupleAccess`) | **TRUE** | my reads: `TupleType` spans 1042-1094 using `plt.FunctionalTupleAccess` (lines 1062/1070/1079); no pluthon directory anywhere in the pinned checkout (check 12); the artifact indeed makes no tag claim |
| H10 | "Source asserts are message-less (:42,:45); require text is lane-chosen" (LIMITATIONS :57; header :79-80) | **TRUE** | source :42 `assert has_valid_payment(…)`, :45 `assert is_signed` — no messages |
| H11 | "Datum module … lane-declared module record (locked installed set carries only VestingDatumV1)" (LIMITATIONS :55) | **TRUE** | `grep -rln VestingDatumV1 src/ test/` → only the three locked fixture files; no datum module resolves at base (check 11) |
| H12 | "resolved from the installed module set like the fixture's VestingDatumV1" (header :69-71) | **TRUE as interface-obligation phrasing** | same status as the fixture's own module; identical phrasing accepted for CU-105 (r1 H11, r2 ACCEPT) — precedent-consistent, not a resolvability claim |
| H13 | VERIFICATION.md karda (:30-35): exit 1, `parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` | **TRUE** | my reproduction matches byte-for-byte, artifact and fixture control (§6, check 4) |
| H14 | SOURCE.md karda block (:35-39): path, purpose spending, "Provenance verified by lane: yes" | **TRUE** | path exists and hashes to the ask's value (check 1); purpose = header :8 = catalogue (check 3); provenance re-verified by me independently (check 2) |

No overstated fidelity, no missing limitation, no fabricated verification data.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1-12 carries every A1 field, each verified against primary evidence:

| Field | Value | Verified |
|---|---|---|
| `unit-id` :1 | `CU-107-opshin-example-nft-marketplace-validator` | ✓ = directory name = `units.jsonl` `unit_id` (check 15) |
| `corpus-row` :2 | `CC-0107` | ✓ = `units.jsonl` `contract_id` = the ask = catalogue ID (checks 3, 15) |
| `source-repo` :3 | `OpShin/opshin` | ✓ = `units.jsonl` `source.repo` = the pinned checkout path |
| `source-commit` :4 | `870817746fecf13ac7d0bdea99ff3f35702c38ae` | ✓ = pinned path component = `units.jsonl` `source.commit` = the ask |
| `source-path` :5 | `examples/smart_contracts/nft_marketplace_validator.py` | ✓ file exists at that path under the pin = `units.jsonl` `source.path` |
| `source-sha256` :6 | `fe7c23ba…d31e4` | ✓ my own `shasum -a 256` (check 2) |
| `license` :7 | `MIT` | ✓ = `units.jsonl` `license`; the pin's `LICENSE.txt` opens "Copyright (c) 2022 Niels Mündler … Permission is hereby granted, free of charge" — MIT text. Permissive, A8 ✓, no GPL/AGPL, no user decision owed |
| `purpose` :8 | `spending` | ✓ §1 (A9); = catalogue "Script purpose: Spending" (check 3) |
| `base-commit` :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ = `campaign.lock.json` `campaign_base_commit` = the ask (check 15) |
| `date` :10 | `2026-09-27` | ✓ present; uniform across all 24 W3 karda headers (check 14) and agrees with `SOURCE.md:12` and `VERIFICATION.md:3` (no W2-style lane/gate date split this wave) |
| `lane` :11 | `w3-cu-0107-karda` | ✓ unit-based form per KRD-19(2) |
| `reviewer` :12 | `queued (a senior review is pending; you never self-accept)` | ✓ **correct**: `queued` only, per the ask and KRD-19(1) — no CU-107-karda dossier exists in any earlier round (`reviews/{w1-r1,w1-r2,w2-r1,w2-r2}` grep → 0, check 9); this is round 1 |

`SOURCE.md` and the artifact agree on repo/pin/path/sha/license/purpose; the
catalogue row and `units.jsonl` corroborate.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`, snapshot copy)",
**exit 1**, mechanical state **parse-rejected-route-prelock**, first diagnostic
line ``karda syntax line 1, column 1-line 1, column 1: unexpected character``.

**I reproduced it myself** (check 4), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the recorded values.

**Control run proving the rejection is route-level, not artifact-level** (check 4):
the same binary on the sanctioned locked fixture gives the *same* result:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

matching the baseline recorded at `sections/karda.md:239-252` and
`campaign.lock.json` `route_baseline_observation`. Per rubric §5 the artifact
must not be weakened to please the pre-lock route; the nonzero exit is evidence,
not a defect.

**Executable present and not stale** (check 6): `_build/install/default/bin/karda`
→ `../../../default/src/karda/karda_main.exe` (symlink, Sep 28 02:09);
`find src/karda -type f -newer _build/install/default/bin/karda` → **empty**. I
did not build (forbidden by the ask); no missing or stale executable finding.

**A6 determination — both limbs satisfied:** (a) every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide (§2, line-by-line); (b) the parse failure is reproduced (by me, this
session, artifact + fixture control) and logged in `VERIFICATION.md`. ⇒
**a6_confirmed: true**; the controller may record **accepted-pending-route**,
re-verified at the wave integration gate.

## 7. Checks run (this session, in order)

1. `shasum -a 256` on the artifact → `dd542da72bf086b9210af45cbe6fd985449c63f07d5839c9334a25b920397c10` = the ask's value.
2. `shasum -a 256` on the pinned `nft_marketplace_validator.py` → `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4` = the ask's expected value = header :6 = `SOURCE.md:9` = `units.jsonl`; then **read the source in full** (48 lines).
3. Catalogue row CC-0107 (`catalogue/tables/contract_catalogue.jsonl`, corpus root, read only): "OpShin example — NFT marketplace validator", Script purpose **Spending**, Category Marketplace/NFT; `head -3 <pin>/LICENSE.txt` → MIT text.
4. **The ask's named parse command:** `_build/install/default/bin/karda check <artifact>` from the repo root → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``; **control:** same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic.
5. Header line-cite audit: every `nft_marketplace_validator.py:N` citation checked against the source line it names (all cites correct).
6. Binary staleness: `ls -la _build/install/default/bin/karda` + `find src/karda -type f -newer <binary>` → empty.
7. Form census: `LC_ALL=C grep -n '[^ -~]'` → pure ASCII; `grep -n '^ *%'` → none; code-line census → exactly 10 non-comment lines (§2); cross-language token scan outside comments → no hits.
8. Fixture hash: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…b6153` = `sections/karda.md:5`'s claimed value.
9. Prior-round existence: `ls reviews/{w1-r1,w1-r2,w2-r1,w2-r2} | grep -c CU-107` → 0 → `reviewer: queued` correct for round 1.
10. Precedents: `CU-105-…-marketplace.karda` read in full + both W2 review dossiers (r1 REVISE F-1 direction-label; r2 ACCEPT accepted-pending-route); `CU-021-…-htlc-aiken.karda` read in full; `CU-011-…-crowdfund-ai.karda` policy grep (:36 no-redeemer, :108 membership guard).
11. Datum-module resolvability: `grep -rln VestingDatumV1 src/ test/` → only the three locked fixture files; `grep -rln "NftMarketplaceDatumV1\|ListingDatumV1"` outside the CU-107/CU-105 units → nothing.
12. OpShin library reads at the cited ranges: `opshin/prelude.py:160-175`, `opshin/std/builtins.py:190-200`, `opshin/ledger/api_v3.py:265-280`, `opshin/type_impls.py:1042-1094` (+ method map 1042-1300, `FunctionalTupleAccess` at 1062/1070/1079); pluthon vendoring check → not vendored anywhere in the pinned checkout.
13. Phase 8 authority: `shasum -a 256 PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` = `campaign.lock.json` digest; `grep -c spendingValidator` → 7; `grep -c exportValidator` → 5; "Karda actions" section present.
14. Conventions survey: `grep -h "^/ date:" CU-*/CU-*.karda` → 24 artifacts dated 2026-09-27 (W3 wave uniform); lane survey → unit-based `w3-cu-nnnn-karda`; snake_case datum-key precedent → CU-037 `datum`script_owner``, CU-041 `datum`lock_until``.
15. Ledgers (read only): `units.jsonl` CU-107 row (`contract_id CC-0107`, `license MIT`, `source.{repo,commit,path}`, `source_sha256` — all = header; `wave W2` with note "kept in W2; could slide to W3 at wave selection"); `campaign.lock.json` `campaign_base_commit` = header :9; `waves/W3-selection.md` :43/:83/:186 documents the row-note-sanctioned W2→W3 slide; `git log --oneline -2 -- <artifact>` → `fca30f675` (W3 authoring); `git status --porcelain <unit dir>` → empty.
16. Wrote only `REVIEW.md` + `SHA256SUMS` in this dossier directory (created with `mkdir -p`).

## 8. Findings and observations

- **None blocking.** No class-1/2/4/5/6 finding; no class-3 rewrite suggested.
- **O-1 (observation, controller-side records).** `SOURCE.md:5` reads "Category /
  wave: NFT marketplace / **W2**" while `SOURCE.md:14` says "Wave W3" — the
  wave-slot carries the stale selection-time tag from `units.jsonl` (`"wave":
  "W2"`, whose own note sanctions the slide); `waves/W3-selection.md:43,83`
  documents the W2→W3 slide. Wave is not an A1 field, the artifact header's lane
  (`w3-cu-0107-karda`) is correct, and the artifact is unaffected — a
  controller-assembly nit only.
- **O-2 (advisory, controller-side capability record).** `NftMarketplaceDatumV1`
  (fields price/address/cancel_key in source order; Value and Address spellings
  owned by the module record; **no constr-tag claim** — the opshin Tuple→Data
  encoding is unverifiable from the snapshot, pluthon not vendored) is an
  interface obligation for the product datum library; nothing resolves at base,
  the same status as the fixture's own `VestingDatumV1` and accepted CU-105's
  `ListingDatumV1`. Record with the campaign's other datum-module obligations.
- **O-3 (observation).** `VERIFICATION.md:32` records the command with the
  literal placeholder `<artifact>`; the evidence is nonetheless complete and
  exactly reproducible (§6). The karda diagnostic is recorded as the full first
  line, unlike the truncated cabol diagnostic in the same file.

## 9. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden by the ask). The
  route's diagnostic fires at line 1 column 1 for both the artifact and the
  fixture, so the route says nothing about artifact lines 82-101; my
  surface-legality judgment rests on sanction (fixture / Phase 8 authority /
  style guide) plus the accepted CU-105/CU-021 precedents, exactly as A6
  prescribes. Full route re-verification is owed at the wave integration gate.
- **No semantic execution:** the artifact was not compiled to UPLC or evaluated;
  the acceptance-relation analysis is read off the artifact body plus the
  combinator's documented two-argument contract (KRD-03/KRD-04, KRD-15(4)), not
  observed behavior.
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`):
  out of scope; their LIMITATIONS sections were read only where they corroborate
  the unit-level gap census (the cross-language posture split — cabol fail-closed
  vs karda/cardalog expressible-subset — is per-surface KRD-17 rung choice, for
  the controller to reconcile at the unit level, not a karda-artifact defect).
- **OpShin internals beyond the cited ranges** were not otherwise opened; the
  four cited library ranges were read and verify. The pluthon-side encoding was
  not chased beyond confirming it is absent from the snapshot.
- **Ledgers read, never written;** `catalogue-map.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` not opened (not needed for this verdict).
- No `escalate` was needed: nothing blocked me.

## 10. Verdict

**ACCEPT** — zero findings in all six rubric classes; **a6_confirmed: true**
(every locked-surface form authority-sanctioned, §2; route rejection reproduced
by me and logged, §6). Per the verdict law the artifact may be recorded
**accepted-pending-route**; the W3-r1 lane dispositions it cites (CU-021/CU-011/
CU-105 redeemer-blind render, `<X>DatumV1` module record) are accepted
precedents it follows without unjustified deviation, and it additionally applies
the CU-105 r1 F-1 lesson (correct KRD-17 direction labels) — evidence the wave
carry-over is working as intended.
