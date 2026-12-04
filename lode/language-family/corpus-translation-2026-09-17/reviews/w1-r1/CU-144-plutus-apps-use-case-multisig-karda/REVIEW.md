# Senior review (W1 round 1) — CU-144-plutus-apps-use-case-multisig × karda

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (**a6_confirmed: true**).
Zero blocking findings in all six rubric classes. Five non-blocking observations
(O-1…O-5, §7): two are systemic wave-wide header-token items whose disposition the
campaign's own adjudicated whole-pilot review assigns to the controller integration
gate (pilot-t17 S-9), not to this cell; three are recorded for the controller's
doctrine/edge-semantics file. The artifact stands byte-frozen at
`031a8ca27efc0092ed4f15e9a23b95d100772af208587458360863fb0f0bfaa3` (my shasum run,
check 1). No revise round is warranted; nothing here may be "fixed" by weakening a
locked form to please the pre-lock route (karda.md verification note; rubric §5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.karda` (103 lines, read in full)
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSig.hs` (101 lines, read in full; sha256 `648c2e67…f3a6` verified, check 1 — matches the row of record `catalogue-map.jsonl:144`)
- Corpus row: CC-0144, Multisig wallet, Apache-2.0, wave W1 (`catalogue-map.jsonl:144`; `waves/W1-selection.md:73`)

---

## 1. Class 1 — Fidelity: **PASS** (blocking class; no finding)

The source's entire on-chain policy is `validate` (MultiSig.hs:61-65): count the
configured `signatories` that satisfy `V2.txSignedBy (V2.scriptContextTxInfo p)`,
hold the count against `minNumSignatures` with `>=`, fail with the
`traceIfFalse "not enough signatures"` message. Datum and redeemer are `()` and
ignored (MultiSig.hs:62-63,67-69). Every policy-bearing element is traceable:

| Source element (MultiSig.hs) | Artifact / record | Verified |
|---|---|---|
| `signatories :: [PaymentPubKeyHash]` validator parameter (:48) | `datum`signatories` (:87) — parameter relocated to the decoded spent datum per KRD-19(3); header :36-53; LIMITATIONS :45 | ✓ |
| `minNumSignatures :: Integer` parameter (:50-51) | `datum`minNumSignatures` (:89); header :45-49; LIMITATIONS :45 | ✓ |
| `filter (V2.txSignedBy (scriptContextTxInfo p) . unPaymentPubKeyHash) signatories` (:64) | `signed:(datum`signatories) in tx`signatories;` (:87) — one membership boolean per configured signer. `txSignedBy info k` is membership of the payment-key hash in the TxInfo signatory set; the authority defines `PubKeyHash` as "the family's exact 28-byte payment-key hash type" (PHASE8-DESIGN-ACTIONS.html:955-958) and membership as traversing "the complete decoded signatory list with its runtime length and no numeric cap" (:970-972) | ✓ |
| `length (…)` (:64) | `count:+/signed;` (:88) — K reduction over the boolean mask (sanction chain in §2; duplicate signatories count with multiplicity on both sides) | ✓ |
| `present >= minNumSignatures` (:65) | `enough:count>=datum`minNumSignatures;` (:89) — same operator, same direction, same operands | ✓ |
| `traceIfFalse "not enough signatures"` (:65) | `require["not enough signatures";enough];` (:90) — message verbatim; `require` aborts on false (authority :938-941) | ✓ |
| validator result `Bool` (:62) | policy ends `1b` (:91); Boolean-to-Unit is the combinator's (authority :938-941, :900-901) | ✓ |
| datum `()`, redeemer `()`, both ignored (:63,67-69) | boundary work of `spendingValidator` (authority :916-928 — `userFunc[ctx`tx;typedDatum]` at :922, no redeemer reaches the policy); header :21-22,55-60; LIMITATIONS :47-48 | ✓ |
| `makeLift` parameterization / per-instance `typedValidator ms` (:56,71-76) | relocation disclosed as instance/trust-model change; per-parameter script address recorded as not surviving (header :36-43; LIMITATIONS :45) | ✓ |
| docstring invariant "should not exceed @length signatories@" (:51-52) | not on-chain policy in the source; not fabricated here (header :60-63; LIMITATIONS :51) — no invented guard, correct A2 posture | ✓ |
| off-chain: `MultiSigSchema` (:42-44), `contract`/`selectList` (:58-59), `lock` + `mustPayToTheScriptWithDatumInTx` (:79-86), `unlock` + `utxosAt`/`spendUtxosFromTheScript`/`mustBeSignedBy`/`submitUnbalancedTx` (:88-100) | dropped with disclosure: locked surface expresses on-chain validators only (header :65-71; LIMITATIONS :49) | ✓ |

**Purpose never swapped (A9):** the source is a spending validator (V2
`ScriptContext`; `unlock` spends script UTxOs, :94-95); the artifact states
spending at the combinator call site (:96, LD-K3 — authority :899-901) and
`purpose: spending` in the header (:8). SOURCE.md's karda purpose claim (:38)
checks out against my full read.

**No silent simplification (A2):** every deviation I could derive independently
from the source-vs-artifact delta (parameter relocation, required-Just
MultiSigDatum replacing the `()` datum, redeemer held at the boundary, off-chain
endpoints dropped, `int'` excluded from the count idiom, invariant not enforced)
carries a header and/or LIMITATIONS entry. None found missing.

**Net acceptance relation (KRD-17 sentence):** LIMITATIONS :52 states "strictly
stronger than the source on any fixed signer set and threshold" — on a fixed
(S,m) configuration the decision condition is the source's own (`count >= m`
over the same operands), and the artifact adds only the decodable-datum demand;
the parameter-to-datum relocation is separately disclosed as the trust-model
change (LIMITATIONS :45,52; header :72-78). Direction is fail-closed; the claim
is accurate, not flattering — the empty-vector edge is O-3 below and does not
invert the direction (either `+/` of empty yields 0, matching the source, or it
aborts, rejecting — never accepting more).

**V2→V3 substrate note:** the source is Plutus V2; the family locked surface is
PlutusV3 (fixture:2,10,16; SOURCE.md :38 records "the source is a V2 spending
validator"). The header maps the source's own V2 API by name (:20 `V2.txSignedBy`)
onto the checked TxInfo signatory view, whose semantics are version-invariant for
this policy (membership of payment-key hashes). The pilot accepted the identical
V2-source→PlutusV3-surface treatment for the same repo/commit in CU-148
(review-log.jsonl:48, ACCEPT, "Zero rubric findings"). No disclosure gap found.

## 2. Class 2 — Surface legality: **PASS** (blocking class; no finding)

Every form in the artifact is fixture-identical or an authority/style-guide/
adjudicated-precedent-sanctioned composition. A3 is judged by sanction, not by
route acceptance (rubric §5); the route at the base commit rejects even the
byte-locked fixture (§6). Form-by-form:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-12 | A1 provenance block as `/` slash comments, one per line | KRD-02; fixture:1; authority :983-987 (q slash-comment rules) |
| :14-78,82,84-86,94-95,101 | narrative slash-comment header; layer cited ("translated onto the locked Karda surface", :14-15) | KRD-01/KRD-02; house style — CU-148 (pilot ACCEPT) and FC00/FC06 carry long explanatory headers |
| :80 | `imports:`PlutusV3`MultiSigDatumV1;` | fixture:2 verbatim shape; KRD-03(1)/KRD-14. `MultiSigDatumV1` is named-but-unbuilt (my grep: 0 hits in `src/`+`test/`, check 13) — exactly like the fixture's own `VestingDatumV1` (0 hits; pilot-r1 CU-019 review, check 9 there). Adjudicated: "the locked fixture's own import is equally named-but-unbuilt, so this is convention, not fabrication" (pilot-r1 CU-019-karda REVIEW.md:167, §7 O-6; verdict ACCEPT, review-log.jsonl:19); same convention accepted in CU-148 (`PubKeyDatumV1`, review-log.jsonl:48). Not a pseudo-import (A7): it names a module record integration must provide (LIMITATIONS :54), resolved from the installed module set (authority :960-965) |
| :83 | `multiSigLogic:{[tx;datum]` | fixture:3 (`claimLogic:{[tx;datum]`) |
| :87 | `signed:(datum`signatories) in tx`signatories;` | parenthesized bracketless lookup left of infix `in` = fixture:4 exactly (`(datum`beneficiary) in tx`signatories`), KRD-06; vector-LHS membership broadcast = FC03:29 (`signed: authorized in tx`signatories`) — the N-of-M pattern KRD-10 sanctions by citing FC03:28-32; same-wave CU-061 karda:115 identical |
| :88 | `count:+/signed;` (`+/` over a boolean membership mask) | KRD-08 (boolean vectors need explicit reduction; `+/`/`&/` are the sanctioned K reductions; KRD-15 locked list includes "`+/`/`&/` reductions"). `int'` correctly **excluded** — KRD-15(5) places it outside the locked contract. Adjudicated precedent: pilot-r1 CU-084-karda ACCEPT (review-log.jsonl:38) with `movedCount:+/0<>amounts;` (CU-084 artifact :58); that review grounds `+/`-over-a-boolean-mask as "the canonical count idiom the karda IR itself names" (its REVIEW.md:164) — I verified the IR myself: `(** [Sum (Bool_to_int_each mask)] *) let as_count_of` at `src/karda/array_live_impl.ml:488-496` (check 14) |
| :89 | `enough:count>=datum`minNumSignatures;` | fixture:5 shape (`X>=datum`field`, bracketless lookup right of infix, no parens needed); FC03:32 (`enough: count >= 2`); comparisons are locked (KRD-15 list); integer-vs-integer, no cross-unit compare (authority :957-959 — POSIXTime is an arbitrary-precision integer, and `minNumSignatures` is declared one, header :47-49) |
| :90 | `require["not enough signatures";enough];` | fixture:4 form; KRD-07 (scalar Boolean guard, distinct message, statement order); authority :938-941 |
| :91 | `1b` tail | fixture:6; authority :940-941 (`1b` becomes the V3 Unit success) |
| :92 | ` };` | fixture:7 layout |
| :96-99 | `compiledValidator:PlutusV3.spendingValidator[` ⏎ `  MultiSigDatumV1.MultiSigDatum;` ⏎ `  multiSigLogic` ⏎ ` ];` | fixture:10-13 verbatim shape; qualified module-dot type reference = KRD-14 ("reference it qualified as `VestingDatumV1.VestingDatum`", fixture:11); purpose at call site = LD-K3 (authority :899-901); combinator "fixes purpose, raw ABI, datum presence, and datum type" (fixture:9 comment, echoed :94-95) |
| :102 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16 verbatim; KRD-05 (explicit, name-blind selection; authority :442-444) |

**Policy purity (KRD-04):** the lambda touches only the checked `tx`/`datum`
values; no `cast`/`constrTag`/`unwrapJust` boundary code in the artifact (those
are adapter library, authority :908-927); result is a scalar Boolean (`1b`), so
the adapter's non-Boolean rejection (authority :939-940) is not triggered.

**A7:** no fabricated literals (the only literals are the constr tag `0` in the
header description of the module record and the quoted source message), no
embedded UPLC, no host-language code, no pseudo-imports (see :80 row), no
expected-answer tables. **No cross-language leakage:** pure q-shaped karda; no
percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no CABOL/
AdaBasic/PasCard/CardaLog tokens (full-file read). **No KRD-13 retired/dossier
syntax:** no `select/join/align/lookup[...]`/`covers`/`0v`/tables, no
`SIGNER-COUNT … OF …` vector-leg form, no Unicode glyphs. **KRD-12:** no
identity-literal spelling appears at all — the signer set travels as a datum
field, so the open-decision constant spelling is never needed; nothing fabricated
in its place (KRD-19(3) second sentence satisfied).

**Unattested-spelling locus:** the list-typed `signatories` field and the bare
integer `minNumSignatures` field have no locked `constrType` attestation (only
`PubKeyHash`/`POSIXTime` are attested, authority :948-959) — but that spelling
lives in the **module record**, not in artifact bytes; the artifact itself
contains only fixture forms. This is the adjudicated CU-019 disposition (pilot-r1
ACCEPT, §7 O-6/O-7 — module provisioning is integration-owned library work; its
`products: List<PolicyId>` field had an equally unattested element type), and
CU-144's gap is strictly narrower (element type `PubKeyHash` **is** attested;
only the list wrapper and the bare-integer spelling are not). Disclosed at header
:49-53 and LIMITATIONS :46. Sanctioned. My ruling on the sibling-lane tension the
lane flagged (LIMITATIONS :56 item 1): the CU-019 adjudication governs — see O-4.

## 3. Class 3 — Idiomaticity: **PASS** (quality class; nothing to cite against)

The file is the locked fixture's skeleton with CU-148's header idiom: comment →
`imports:` → named policy lambda → combinator comment + application → export
comment + registration (KRD-01/KRD-03), including the fixture's layout quirks
(` };` :92, ` ];` :99). Leg names `signed`/`count`/`enough` are exactly FC03's
canonical threshold legs (FC03:29-32), which KRD-11 attests; `multiSigLogic` is
lowerCamelCase mirroring `claimLogic`/`pubKeyLogic`; no value is capitalized to
look like a type (KRD-11). In-lambda comment (:84-86) matches the CU-148
accepted pattern. The N-of-M count idiom follows KRD-08's order (mask → count →
threshold → require) with the FC03 `int'` leg correctly dropped for the locked
layer — reading the three legs (:87-89) against FC03:29-32, this is the locked
surface's own spelling of the canonical example, not a deviation from it. No
non-idiomatic-but-legal construct found; no rewrite demanded.

## 4. Class 4 — Honesty: **PASS** (blocking class; REJECT grounds: none)

Bias control observed: the translator's self-report is not in the repo and was
not requested or reconstructed; SOURCE.md/LIMITATIONS.md were audited as
controller-assembled claims and credited only where independently verified.
Every testable claim was tested:

| Claim | Audit | Result |
|---|---|---|
| SOURCE.md :3-11 header fields (row CC-0144, repo, pin `dbafa0ff…`, path, sha `648c2e67…`, Apache-2.0, base `2c2700d…`) | my shasum (check 1), `catalogue-map.jsonl:144` (check 11), corpus `LICENSE` head (check 12), `git log -1 2c2700d…` (resolves, Sep 18 2026, reachable on this branch) | ✓ all accurate |
| SOURCE.md :38 "the source is a V2 spending validator (validate over ScriptContext, datum ()/redeemer (), MultiSig.hs:62-69); lock pays to the script, unlock spends script UTxOs. Purpose preserved, no swap." | full source read: :62-69, :83 (`mustPayToTheScriptWithDatumInTx`), :94-95 (`utxosAt`/`spendUtxosFromTheScript`) | ✓ accurate |
| LIMITATIONS karda :45-54 (ten entries) | each mapped to artifact/header/source in §1-§2 above; KRD citations checked against karda.md text (KRD-19(3), KRD-15(3), KRD-15(4), KRD-15(5), A6) | ✓ all accurate, none missing |
| LIMITATIONS :53 "the base-commit route rejects the locked fixture per the style-guide verification note" | karda.md :239-252; HARNESS.md :64-73; my own fixture control run (§6) | ✓ accurate |
| LIMITATIONS :56 item 2 "the authority's own LD-K1 fragment reduces a boolean comparison vector" | authority :879-881 (`allPositive:&/0<amounts;`) | ✓ accurate |
| Header :31-32 "The source's >= comparison and its traceIfFalse message are kept verbatim" | artifact :89-90 vs source :65 | ✓ accurate |
| Header :48-49 "in the source field order (MultiSig.hs:46-54)" | source :48 `signatories` first, :50 `minNumSignatures` second | ✓ accurate |
| Header :52-53 / LIMITATIONS :56 item 1 "the adjudicated CU-019 FactoryDatumV1 convention" | pilot-r1 CU-019-karda REVIEW.md:167 (quote verbatim: "convention, not fabrication"), verdict ACCEPT review-log.jsonl:19 | ✓ accurate — CU-019 **is** adjudicated (unlike the loose CU-117 wording its own reviewer flagged; CU-144 cites only CU-019 for the adjudication) |
| LIMITATIONS :56 item 1 "CU-038 and CU-040 let the module record own unattested field spellings" | my grep (check 20): CU-038 karda :74-86 (`ProxyDatumV1`, "contract attests no ScriptHash constrType spelling"), CU-040 karda :52-62 (`VaultStateV1`) | ✓ descriptively true; wording nit at O-5 |
| VERIFICATION.md karda :30-35 (command, exit 1, `parse-rejected-route-prelock`, diagnostic) | reproduced byte-identical this session (§6, checks 6-7) | ✓ not fake |
| Artifact header comment claims :14-78 | line-cited to the source throughout; every citation I spot-checked (:19-21→62-65, :21-22→63+67-69, :39-43→46-54, :60-63→51-52, :65-71→42-44,79-100) lands on the quoted content | ✓ accurate |

No overstated fidelity claim found (the "strictly stronger" net relation is the
fail-closed direction and is qualified correctly, LIMITATIONS :52); no missing
limitation found (§1 A2 sweep); no fake verification data (§6).

## 5. Class 5 — License/provenance: **PASS** with two systemic advisories (O-1, O-2)

A1 header block complete — all twelve KRD-02 fields present (:1-12): unit-id,
corpus-row, source-repo, source-commit, source-path, source-sha256, license,
purpose, base-commit, date, lane, reviewer. Values verified against the row of
record and my own hash runs (table above). **A8 license hygiene:** Apache-2.0 per
row and header; corpus snapshot `LICENSE` opens "Apache License / Version 2.0,
January 2004" (check 12) — no GPL/AGPL, gate not triggered. **Base commit**
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` resolves and is reachable on this
branch (check 8). **Reviewer field** `queued (a senior review is pending; you
never self-accept)` (:12) is correct for a round-1 artifact: no CU-144 row exists
in `review-log.jsonl` (0 hits, check 16), KRD-19(1) bars self-fill, and the
parenthetical form matches the accepted CU-029 pilot header ("queued (a senior
review is pending; self-accept barred)") — same ruling as the sibling CU-021
round-1 review (its REVIEW.md:215-219).

The two token-level mismatches (lane scheme, date) are wave-uniform controller
pins, not cell deviations — full evidence and disposition at **O-1/O-2** (§7).
Rationale for non-blocking disposition, stated once: the rubric's class-5 hook is
A1 completeness + A8 hygiene, both satisfied; the mismatched tokens are (i)
uniform across all 24 W1 karda headers and all sampled dates (my census, check
15 — indicating the work-order pin the template makes controller-filled,
WORK-ORDER-TEMPLATE.md:111 `<C> lane: <LANE-ID>`), (ii) already adjudicated for
disposition at the integration gate by the campaign's whole-pilot review
(pilot-t17 S-9, REVIEW.md:424-427: "verified as real, keep it at the integration
gate"), and (iii) not repairable by a revise lane without contradicting its own
pin — spending one of the two L-5 revise rounds on it would misattribute
controller work to the cell. The same-round CU-001 karda review reached ACCEPT
with the identical disposition (its REVIEW.md:238-240).

## 6. Class 6 — Parse evidence: **PASS**; **A6 both limbs confirmed**

VERIFICATION.md karda (:30-35) records: command `dune exec karda -- check
<artifact>` (executed via `_build/install/default/bin/karda`), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic line `karda syntax line 1,
column 1-line 1, column 1: unexpected character`.

**My reproduction this session** (the exact command the review ask names, run
from `/Users/angerman/Projects/zw3rk/cabol`; checks 6-7):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1

$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

Byte-identical to the recorded diagnostic; the fixture control run shows the
rejection is the route's pre-lock baseline — the same route rejects the byte-locked
FC01 fixture at line 1 column 1 (the leading `/`), exactly as HARNESS.md :64-73
and the karda.md verification note (:239-252) record. Route behavior is evidence,
not defect; conversely the artifact was **not** judged by route acceptance (A3
by sanction, §2).

**Binary not missing or stale:** `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe`, exe mtime Sep 14 08:45; last commit
touching `src/karda/` is `2a52e488c` (Sep 13 23:49) — the executable postdates
every source change, so no build was needed and none was run (check 8). The
coverage.jsonl CU-144 karda row matches my run (sha `031a8ca2…`, `parse_exit` 1,
same diagnostic, state `parse-rejected-route-prelock`, gate_verdict OK).

**A6 determination — `a6_confirmed: true`:**
(a) every locked-surface form the artifact uses is authority-sanctioned (§2
form-by-form table: fixture, LD-K1/LD-K3, karda.md KRD rules, and the
senior-adjudicated CU-019/CU-148/CU-084 precedents);
(b) the parse failure is reproduced by me and logged in VERIFICATION.md (§6 above).
The artifact is therefore ACCEPT-quality as `accepted-pending-route`; it must be
re-verified at the wave's integration gate when the route speaks the locked
surface (karda.md verification note).

## 7. Findings (all non-blocking; no artifact byte change demanded by this review)

- **O-1 (class 5, advisory — systemic, controller integration-gate item, pilot-t17 S-9).**
  Header `lane: w1-cc-0144-karda` (:11) is CC-row-based while KRD-19(2) prescribes
  unit-based ids matching coverage.jsonl, which records `w1-cu-144-karda`
  (coverage.jsonl CU-144 karda row, check 10). Wave-uniform, not a lane deviation:
  my census (check 15) shows every W1 karda header carries `w1-cc-NNNN-karda`
  (CU-001/021/022/025/026/030/031/037/038/039/040/042/061/086/089/111/117/144)
  and every pilot header `pilot-cc-NNNN-karda` — while all coverage rows carry
  `*-cu-*`. Disposition: pilot-t17 S-9 (:424-427) verified the scheme mismatch as
  real and assigned it to the integration gate; same-round sibling reviews
  (CU-001 :238-240, CU-021 A-2, CU-022 O-1) concur. **Exact correction token for
  the integration reconciliation: `w1-cc-0144-karda` → `w1-cu-144-karda`.**
  Granularity nit for the controller: unlike three sibling language sections of
  this unit's LIMITATIONS (adabasic/cabol/cardalog flag their own convention
  tensions), the karda section did not flag the lane-token scheme.
- **O-2 (class 5, advisory — systemic).** Header `date: 2026-09-22` (:10) vs
  SOURCE.md "Translation date: 2026-09-23" (:12), coverage row date 2026-09-23,
  and the W1 authoring commit `6697c680e` (Sep 23 2026 13:03 +0900, check 8).
  My census: every sampled karda header carries 2026-09-22 — a work-order pin
  (inferred from uniformity + sibling testimony, as the CU-001 reviewer inferred;
  the filled W1 work order is not persisted in the repo). Header field present and
  wave-consistent; controller-side assembly dates differ. No cell action.
- **O-3 (class 1/2, observation — untestable pre-lock edge).** `+/` over an
  **empty** boolean mask (`datum`signatories` decoding to an empty list) is
  compiler-defined and cannot be exercised at the base commit (the route parses
  nothing). Either behavior is fail-closed against the disclosed net relation:
  yields 0 → source-equivalent (`0 >= m` for `m <= 0` accepts in the source; the
  artifact's datum would then have to carry `m <= 0` — an operator-configured
  degenerate); aborts → rejects. Same posture as the pilot CU-084 review's N-8.
  Verify at the post-lock integration route when `MultiSigDatumV1` exists.
- **O-4 (cross-unit doctrine, for the controller — my ruling on the flagged
  tension).** LIMITATIONS :56 item 1 asks senior review to rule between the
  CU-025/CU-026 lanes' "list-typed constrType field = unbridgeable gap" position
  and the CU-019-adjudicated module-record convention CU-144 followed. **Ruling:
  the CU-019 adjudication governs this cell.** It is senior-reviewed (pilot-r1
  ACCEPT, review-log.jsonl:19, "convention, not fabrication", its REVIEW.md:167),
  reinforced by CU-148's ACCEPT of the same relocation shape (:48), and CU-144's
  gap is narrower than CU-019's (element type attested; only the list wrapper and
  bare-integer spellings unattested, both owned by the module record and
  disclosed). Crucially, the policy is then **fully expressible** via the style
  guide's own N-of-M idiom (KRD-08/KRD-10) — no posture-ladder descent (KRD-17
  rung a) is needed, unlike cells where the consuming policy needs capabilities
  the surface lacks. CU-025/CU-026 are different sources with their own
  alternatives and are not before me; if their reviews reach a different doctrine,
  the controller should reconcile the wave-level story on list-typed datum fields
  (KRD-18-style consistency is controller-owned per unit).
- **O-5 (class 4, wording observation — substance true).** LIMITATIONS :56 item 1
  calls CU-038/CU-040 "accepted-practice" alongside the adjudicated CU-019; at
  authoring time those W1 siblings were unreviewed, so only CU-019 confers
  adjudication. The descriptive claim (both let the module record own unattested
  field spellings) is factually true (my grep, check 20), and the artifact's own
  header cites the adjudication accurately ("the adjudicated CU-019 FactoryDatumV1
  convention", :53) — unlike the CU-117 header its reviewer flagged for citing
  CU-144 as adjudicating. Citation-looseness in the controller-assembled record
  only; no artifact change; no honesty finding.

**Observation for the campaign file (not a finding):** the style guide's
authority line citations (karda.md, e.g. "878-880", "936-940", "947-953",
"969-971") sit 1-2 lines off the current PHASE8-DESIGN-ACTIONS.html as I read it
(fragment at :879-881, require at :938-941, constrType at :948-954, membership at
:970-972); every cited text was verified verbatim in the neighborhood, and the
html sha matches the guide's pin (`454ed2ab…f9bf4`, check 22), so this is a
citation-offset nit in the guide, not content drift.

## 8. Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol` unless absolute)

1. `shasum -a 256` artifact + source MultiSig.hs → `031a8ca27efc0092ed4f15e9a23b95d100772af208587458360863fb0f0bfaa3` (matches ask + coverage row) and `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` (matches ask + catalogue row).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…6153`, matches karda.md :5 pin; fixture read in full (16 lines).
3. Full read of `MultiSig.hs` (101 lines, absolute corpus path; corpus never executed, no writes inside it).
4. Full read of the artifact (103 lines).
5. Full reads of `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (unit directory).
6. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.karda` → diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1` (§6).
7. Same command on `test/family/locked_fc01/family_vesting_claim.karda` → identical diagnostic, `FIXTURE_EXIT=1` (route-baseline control).
8. Binary freshness: `ls -la _build/install/default/bin/` (karda symlink Sep 13 23:43) + exe mtime Sep 14 08:45; `git log -1 -- src/karda/` → `2a52e488c` Sep 13 23:49; `git log -1 6697c680e` → Sep 23 13:03 +0900; `git log -1 2c2700dcc…` → resolves (Sep 18 2026). No build run (law).
9. Authority reads: `PHASE8-DESIGN-ACTIONS.html` :425-451 and :860-988 (LD-K1/K2/K3, adapter, constrType, membership, comments, fixture notes); `sections/karda.md` full (KRD-01…KRD-19 + verification note); `REVIEW-RUBRIC.md` full.
10. `grep CU-144 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only) → karda row: sha `031a8ca2…`, exit 1, diagnostic identical to my run, state `parse-rejected-route-prelock`, lane `w1-cu-144-karda`, date 2026-09-23, review `queued (W1 round 1)`.
11. `grep CC-0144 corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` → row :144 (repo/pin/path/sha/license Apache-2.0/unit/wave W1/category Multisig wallet).
12. `head -3 <corpus>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → "Apache License / Version 2.0, January 2004" (A8).
13. `grep -rn MultiSigDatumV1 src test` → 0 hits (named-but-unbuilt; no conflicting resolution — A7).
14. `sed -n 480,500p src/karda/array_live_impl.ml` → `(** [Sum (Bool_to_int_each mask)] *) let as_count_of` at :488-496 (IR grounding for `+/`-over-boolean-mask).
15. Header-token census: `grep "^/ lane:|^/ date:|^/ reviewer:"` over all `CU-*/CU-*.karda` → 24/24 sampled W1 lanes `w1-cc-NNNN-karda`, pilots `pilot-cc-NNNN-karda`, all dates `2026-09-22`, reviewer tokens `queued` (± parenthetical).
16. Precedent verdicts: `review-log.jsonl` rows — CU-019-karda :19 ACCEPT (a6 true), CU-084-karda :38 ACCEPT (a6 true), CU-148-karda :48 ACCEPT ("Zero rubric findings"), `grep -c CU-144` → 0 (round 1, `queued` correct).
17. Precedent dossiers read: pilot-r1 CU-019-karda REVIEW.md (:150-170, verdict header — O-6 quote verbatim); pilot-r1 CU-084-karda REVIEW.md (greps: `+/` sanction :137-139,164,192; N-8 :404-409); pilot-t17 REVIEW.md :405-445 (S-7 :418-419, S-9 :424-427); full read of CU-148 karda artifact (structural precedent).
18. Same-round sibling reviews (disposition consistency only — verdict formed independently first): w1-r1 CU-001-karda (ACCEPT + lane census :238-240), CU-021-karda (A-2/A-3/reviewer-token rulings :213-236, verdict REVISE on a LIMITATIONS sentence), CU-022-karda (O-1 :331-339, verdict REVISE on records).
19. FC03 canonical example read in full (`examples/family/contracts/FC03-multisig-threshold/karda/port.karda`, :28-32 threshold idiom); `ls examples/family/contracts/` → FC00-FC07 present.
20. `grep imports:|DatumV1|constrType` over CU-038/CU-040 karda artifacts (LIMITATIONS :56 descriptive claim — true).
21. `waves/W1-selection.md` :73 (CU-144 row: "the simplest multisig row in the inventory", ladder W1) and :85,87 (ladder coverage).
22. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html (`454ed2ab4878…f9bf4`, matches karda.md :8 pin), REVIEW-RUBRIC.md, sections/karda.md (current `5a09e1ed…`, post-v1.1), FC03 port.karda, CU-084/CU-148 karda artifacts, and the three CU-144 companions — all recorded in this dossier's SHA256SUMS.

Ledger discipline: coverage.jsonl / catalogue-map.jsonl / units.jsonl /
review-log.jsonl were **read only**; no campaign ledger, src/, test/, Makefile,
examples/ file, or corpus file was written or modified. My only writes are this
REVIEW.md and the sibling SHA256SUMS.

## 9. What I did NOT check

- No `dune build`/`make` (forbidden by the ask); no karda route invocation beyond
  the two `check` runs above; no compile-to-UPLC or execution measurement — none
  is possible for a locked-surface artifact at the pre-lock base commit.
- Post-lock route acceptance: whether `MultiSigDatumV1` will resolve, whether the
  list-typed/bare-integer field spellings the module record must own will check,
  and the empty-vector `+/` behavior (O-3) are unverifiable until the route and
  module set exist; deferred to the wave integration gate by design (A6 posture).
- The filled W1 work order is not persisted in the repo; the work-order-pin
  explanation for the lane/date tokens (O-1/O-2) is inferred from wave-uniformity
  plus sibling-review testimony, not from work-order bytes.
- Sibling-language artifacts of this unit (.abas/.cabol/.clog/.pascard) were not
  reviewed (out of scope); their LIMITATIONS sections were read only where the
  karda records or wave-level conventions reference them.
- The translator's self-report: not in the repo, not requested, not reconstructed
  (bias control); SOURCE.md/LIMITATIONS.md claims were credited only after
  independent verification (§4).
- Corpus snapshot provenance beyond the pinned file: I verified MultiSig.hs's
  sha256 and the repo LICENSE head, not the whole snapshot's integrity.

## 10. Reviewer identity

Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
reasoning xhigh; review date 2026-09-22 per the dispatching ask's identity block
(environment date at execution: 2026-09-23); campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan
T-14/T-21). Reviewer is not the author lane (`w1-cc-0144-karda` per artifact
header :11) — one worker cannot accept its own work (plan I-6, L-5). Verdict
formed from the artifact, the corpus source, the style authorities, and the
rubric; repo-side precedent dossiers were consulted only for already-adjudicated
campaign dispositions (S-9, O-6, CU-084 `+/` sanction) and wave-consistency
awareness, after my own form-by-form analysis was complete.
