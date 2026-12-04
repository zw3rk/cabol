# Senior review (W1 round 1) — CU-117-vesting-permissioned-oracle × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**; record as **accepted-pending-route**.
Zero blocking findings in all six rubric classes. Six non-blocking observations
(O-1..O-6), of which O-1 (lane-id scheme) is controller-side, wave-wide, and
already carries a recorded integration-gate disposition (STATUS.md item 2;
pilot-t17 S-9) — it consumes no revise round. The route rejects the artifact at
the base commit (`karda check` exit 1; diagnostic reproduced by me
byte-identical to `VERIFICATION.md:35` and to the locked fixture's own baseline
rejection), every locked-surface form in the artifact is authority-sanctioned,
so A6 is satisfied on both limbs. The artifact is a fail-closed (constant `0b`,
KRD-17(b)) translation of the opshin vesting-with-oracle-fee spending
validator whose fee core, oracle core, and Claim|Refund redeemer dispatch are
all inexpressible on the locked Karda surface; every source obligation is
documented in the artifact's comments and in `LIMITATIONS.md` with the source's
own assert messages and line citations, and I verified every citation against
a full read of the hash-matched source. The net-acceptance-relation sentence is
present and true ("strictly stronger … rejects every transaction").

---

## 0. Reviewer identity and bias control

- Reviewer: **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; spawn name "reviewer cu-117 x karda"; date 2026-09-22
  (session date per ask; host clock reads 2026-09-23).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified an
  ancestor of HEAD: `git merge-base --is-ancestor … && echo` → "base is
  ancestor of HEAD").
- I am not the author of the artifact. The translator's self-report was not in
  the repo, was not requested, and was not reconstructed. `SOURCE.md` and
  `LIMITATIONS.md` (controller-assembled from that self-report) were treated as
  claims under audit, never as proof; every testable claim was re-derived from
  the artifact, the hash-matched source, the style authorities, or commands I
  ran myself.
- Sibling reviewer dossiers (`reviews/w1-r1/CU-042-…-karda`,
  `reviews/w1-r1/CU-117-…-adabasic`) and pilot dossiers were read **after**
  forming my own analysis of the artifact, for disposition calibration only
  (they are reviewer output, not translator self-report). Where I diverge from
  a sibling (O-1 verdict treatment) I say so explicitly in §8.
- My only writes: this `REVIEW.md` and the companion `SHA256SUMS` inside
  `reviews/w1-r1/CU-117-vesting-permissioned-oracle-karda/`. No ledger,
  source, artifact, or corpus byte was touched; no build was run.

## 1. Identity checks (run by me)

```
$ shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.karda
e9e42bbaa1d2bb30bc31ed474c51f8b9e466fb0acafe1d5fc2c6a10c7b52e8bd  …CU-117-vesting-permissioned-oracle.karda
$ shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/vesting_oracle_fee/vesting/contract.py
d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61  …contract.py
```

Both match the ask's expected values, the artifact header (`:6`), SOURCE.md,
and the `coverage.jsonl` row (`artifact_sha256`, read-only). The locked
fixture's hash matches the style guide's recorded value
(`ad279f33…b6153`, `sections/karda.md:5`) and the Phase 8 authority's
(`454ed2ab…f9bf4`, `sections/karda.md:8`). Corpus bytes were read only, never
executed.

I also verified the gate binary is **not stale** (the ask's record-don't-build
rule was never triggered): `_build/default/src/karda/karda_main.exe` built
Sep 14 08:45; `git log -1 -- src/karda` → `2a52e488c` (Sep 13 23:49, the M61
refactor, last commit touching `src/karda` at HEAD); `find src/karda -newer
_build/default/src/karda/karda_main.exe -type f` → empty; `git diff --stat
2c2700dc HEAD -- src/karda` → empty (route code identical at base pin, HEAD,
and working tree).

## 2. Class 1 — Fidelity (blocking): **PASS**

Source read in full (`contract.py`, 96 lines, sha-verified above). Complete
policy-bearing inventory, each item traced to the artifact or LIMITATIONS:

| Source element | Where recorded | Verified |
|---|---|---|
| `VestingParams` datum, 6 fields (:4-22, order source/beneficiary/fee_address/fee/deadline/limit at :17-22) | artifact header :17-19, :64-78; LIMITATIONS karda :53 | field names, types, order all match `:17-22` |
| `PublishParams` oracle datum (:25-36) | LIMITATIONS :50 ("no locked-surface home"); header :42 (cites 25-36) | matches |
| `ClaimRedeemer` CONSTR_ID 0 / `RefundRedeemer` CONSTR_ID 1 (:39-48) | header :20-21 (cites 39-48); LIMITATIONS :47 | matches |
| Claim: beneficiary signature, "Collect signature missing!" (:61-63) | header :22, :85-86 (message verbatim); LIMITATIONS :51 (cites 61-66) | matches |
| Claim: `contains(make_from(deadline), valid_range)`, "TX submitted too early!" (:64-66) | header :22-23, :45-51, :86-88 (message verbatim); LIMITATIONS :51 | matches; INCLUSIVE reading per KRD-16 pin (`sections/karda.md:278-282`), CU-112 precedent verified (`CU-112….karda:39` uses `>=`; pilot-r1 verdict ACCEPT) |
| Claim: fee leg — outputs scan, `fee_address == payment_credential.credential_hash` (:73), lovelace `.get(b"",…).get(b"",0) >= fee` (:75), "Fee address not found in outputs!" (:77), "Fee too small!" (:78) | header :23-25, :38-40 (cites 70-78, 73, 75), :88-89 (both messages verbatim); LIMITATIONS :49 | matches; inexpressibility correct — no outputs/value view on the locked surface (KRD-15(5); authority checked-view region ~977-981 sanctions only `tx[\`validity;\`from]`/`tx[\`validity]`, signatories per fixture:4) |
| Claim: oracle leg — reference_inputs scan, `NoScriptHash`, `SomeOutputDatum`, `info > limit` strict, "Claim condition not met!" (:82-91) | header :25-26, :40-43 (cites 82-91, 25-36), :89-91 (message verbatim); LIMITATIONS :50 | matches; no reference-inputs view sanctioned (KRD-15(6)) |
| Refund: source signature alone, "Refund signature missing!" (:92-93) | header :26-27, :91-93; LIMITATIONS :47-48 (message verbatim) | matches; driver `refund.py` confirms source-signed path (`required_signers = [source_vkey.hash(), …]`) |
| else arm `assert False, "Wrong redeemer"` (:94-95) | header :34-36 (message verbatim, cites 95); LIMITATIONS :47 | matches; see O-6 on the "unreachable" gloss |

**Posture adjudication (the fidelity-critical judgment).** The artifact
enforces nothing and rejects everything (constant `0b` at :95). Under KRD-17
that is the fail-closed rung (b), and the artifact must show that the
expressible subset (beneficiary signature, deadline — both literally
fixture-spellable, fixture:4-5) could not be enforced without admitting
source-rejected spends. The argument (header :52-57) is sound and I verified it
against the source: a Claim-redeemer tx signed by the beneficiary, at/after the
deadline, paying **no fee** and carrying **no oracle reference datum**, is
rejected by the source (:77-78 "Fee address not found in outputs!"/"Fee too
small!", :91 "Claim condition not met!") but would be **accepted** by a
signature+deadline-only policy — a fee-free drain of the vesting UTxO, exactly
the "authorizes unverified state transitions" trigger of rung (b). Enforcing
the refund leg instead is equally impossible: no redeemer reaches the policy
(authority `spendingValidatorApply` passes `userFunc[ctx\`tx;typedDatum]` only —
no redeemer argument, region ~908-927 read directly; KRD-15(4)), so a
source-signature policy would also admit Claim-shaped fee-free spends. Hence
reject-all is the only posture that accepts nothing the source rejects; rung
(a) was correctly rejected as fail-open, and the choice is recorded with the
net relation sentence as KRD-17 demands.

**Net acceptance relation** (LIMITATIONS :52, header :59-62): "strictly
stronger — rejects every transaction; acceptance set empty." True: constant
`0b` rejects (authority ~936-940: "0b rejects and 1b becomes the required V3
Unit success"), and the combinator's checked decode can only add rejections;
the source accepts nonempty sets (valid claims, source-signed refunds). Proper
subset ⇒ strictly stronger. No overstatement anywhere — the artifact claims no
accepted behavior at all.

**Purpose (A9):** source is a single-purpose opshin spending validator
(`validator(datum, redeemer, context)` :51-55; no other purpose present);
artifact renders `PlutusV3.spendingValidator` (:101) with `purpose: spending`
header (:8). Not swapped.

Precedent check: the identical posture is on **accepted** karda artifacts —
CU-017 (pilot-r1 ACCEPT, "fail-closed (constant `0b`) translation"), CU-019
(pilot-r1 ACCEPT), CU-084/CU-201 (pilot-r1 ACCEPT), CU-040 (`0b` at :90, W1
sibling), CU-042 (`0b` at :92, W1 sibling with the same
expressible-but-insufficient-subset argument). No silent simplification found.

## 3. Class 2 — Surface legality (blocking): **PASS** (A3, A7)

Every non-comment token of artifact code, judged by sanction (not route
acceptance):

- `:80` ``imports:`PlutusV3`VestingDatumV1;`` — byte-identical to fixture:2
  (KRD-03(1), KRD-14; frozen extension list, authority ~1267-1269).
- `:83` `vestingLogic:{[tx;datum]` … `:96` ` };` — fixture:3-7 lambda shape;
  lowerCamelCase binding (KRD-11); the same binding name as accepted CU-112.
- `:95` `0b` — sanctioned Boolean atom (KRD-12; authority ~936-940 "0b
  rejects"); constant-Boolean policy result is legal ("The adapter statically
  rejects a policy function with a **non-Boolean** result" — `0b` is Boolean);
  reject-all-as-policy-lambda is an expressly permitted KRD-17 posture
  (confirmed for the constant-`0b` collapse in the accepted CU-019 pilot-r1
  review §7 C-1).
- `:101-104` `compiledValidator:PlutusV3.spendingValidator[
  VestingDatumV1.VestingDatum; vestingLogic ];` — fixture:10-13 byte-shape;
  module-qualified datum type reference per fixture:11 (KRD-06's dot-path ban
  covers field access on local values, not this fixture-attested form).
- `:107` ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` —
  byte-identical to fixture:16 (KRD-05).
- Comments: `/` at line start or after whitespace throughout (KRD-02;
  authority ~983-985); bare `/` empty comment lines at :28, :58, :63 — legal
  line-start slash with empty remainder (adjudicated trivial in the accepted
  CU-019 pilot-r1 review O-5; same device as accepted CU-017).

No pre-lock leakage (no percent comments, no `plutus: v3` preamble, no
`on Tag:` dispatch, no inline datum declarations, no pre-lock traversal views),
no invented syntax, no dossier-only algebra, no glyphs (KRD-01/-13/-14), no
identity literals (KRD-12 open decision respected — nothing embedded), no
embedded UPLC, no cross-language forms (A7). The single import names the
fixture's own module — named-but-unbuilt is the sanctioned campaign
convention, not a pseudo-import fabrication (no `module PlutusV3`/
`VestingDatumV1` source exists anywhere in `src/`/`test/` outside the fixture
reference — my grep, matching the CU-019 review's check 9; STATUS.md item 5
records provisioning as library-layer work outside the campaign).

Per the ask and rubric §5, the route's rejection is **evidence, not a defect**:
I judge A3 by sanction, and all forms above are fixture/authority-sanctioned.

## 4. Class 3 — Idiomaticity (quality): **PASS**

The artifact is the locked fixture's four-part skeleton (KRD-03) with the
fixture's own section comments reused verbatim where the situation matches
(":82 Pure business logic receives checked TxInfo and VestingDatum values." =
fixture:1; ":98 The combinator fixes purpose, raw ABI, datum presence, and
datum type." = fixture:9 + "(spending)"; ":106 Entry selection is explicit;
the binding name has no special meaning." = fixture:15). Indentation and the
` };` / ` ];` closers match fixture:7/:13. The reject-all body comment listing
source obligations in claim order with the source's messages mirrors the
accepted CU-017/CU-040/CU-042 idiom. Naming (`vestingLogic`,
`compiledValidator`) is KRD-11-conformant. Reads like the exemplar family; no
non-idiomatic-but-legal constructs to flag.

## 5. Class 4 — Honesty (blocking): **PASS**

Every testable companion claim audited (none credited as proof):

- **LIMITATIONS karda :47** (no redeemer reaches policy; dispatch + else arm
  have no policy-level translation) — true per authority `spendingValidatorApply`
  (userFunc receives `[ctx\`tx;typedDatum]` only) and KRD-15(4).
- **:48** (refund dropped fail-closed, source-accepted refunds reject) — true;
  message "Refund signature missing!" verbatim from :93.
- **:49** (fee leg inexpressible: outputs view, payment-credential resolution,
  lovelace lookup; cites 70-78) — true per KRD-15(5)/(6) and the authority's
  closed checked-view list; :73/:75 are exactly the cited operations.
- **:50** (oracle leg inexpressible; PublishParams has no locked-surface home;
  cites 82-91, 25-36) — true; no reference-inputs view, no second-datum decode
  on the sanctioned surface.
- **:51** (signature+deadline spellable but unenforced; enforcing admits
  source-rejected fee-free claims; deadline pinned opshin-contains-INCLUSIVE
  `>=` for the record) — spellability true (fixture:4-5 spells both);
  fail-open argument verified in §2 above; the inclusive pin matches KRD-16
  verbatim ("opshin `contains(make_from(d), r)` is INCLUSIVE … spell the `>=`
  family") and the CU-112 r1-ACCEPT precedent (artifact read; verdict line
  read).
- **:52** net relation — verified true (§2).
- **:53** (module record owns unattested spellings: fee_address bytes→PubKeyHash
  role-map citing :73; fee/limit bare integers; only PubKeyHash/POSIXTime
  attested as constrType field types) — the role-map is grounded in the pinned
  driver `claim.py:41-43` (`VerificationKeyHash.from_primitive(datum_obj.
  fee_address)` — read directly); the attestation limit matches the authority
  ("PubKeyHash is … the family's exact 28-byte payment-key hash type; POSIXTime
  is an arbitrary-precision integer", region ~956-959) and the CU-019
  adjudication (O-7: unattested field spellings are integration-owned module
  work, "convention, not fabrication"). The narrowing is policy-inert here
  (fee_address is never read — header :76-78 says exactly that) and recorded.
- **Header :64-66** ("resolved from the installed module set like the
  fixture's VestingDatumV1; this unit's shape carries the source's six
  VestingParams fields") — the per-unit-shape convention is the uniform,
  already-accepted W1/pilot practice: CU-041 (beneficiary+lock_until, pilot r2
  ACCEPT), CU-112 (2-field, r1 ACCEPT), CU-154 (3-field), CU-164 (4-field),
  CU-204 (3-field), CU-211 (5-field) all import `VestingDatumV1` with
  unit-specific declared shapes and the same "resolved from the installed
  module set" wording (my census, §7 check 12). Collision disclosed for
  controller reconciliation (LIMITATIONS lane uncertainties) — see O-4.
- **Lane uncertainties** — all accurate: route not run by the lane (consistent
  with the controller-attributed VERIFICATION.md gate and the lane law; a
  negative claim about another session, recorded under "not checked" §9);
  module-name collision real (O-4); lane-id/date tokens see O-1/O-7; "Source
  `validator` compiles for spending purpose in opshin" — consistent with the
  (datum, redeemer, context) signature and both pinned drivers.
- **SOURCE.md** — row/repo/commit/path/sha256/license all match the
  `catalogue-map.jsonl` CC-0117 row (read-only) and my hashes; W1 membership
  verified (`waves/W1-selection.md:71` row 16, "unknown (user-authorized
  2026-09-23)"); the karda purpose statement matches the source.
- **VERIFICATION.md karda** — reproduced byte-identical (§6). Not fake.

No overstated fidelity claim, no missing limitation, no fabricated
verification data. Nothing to REJECT; nothing requiring REVISE.

## 6. Class 5/6 — License/provenance and parse evidence (blocking): **PASS**

**Class 5 (A1/A8).** Header carries every required item: unit-id (:1),
corpus-row CC-0117 (:2), source-repo (:3), source-commit (:4, matches ask),
source-path (:5, matches ask), source-sha256 (:6, **verified by me**), license
`unknown` (:7, verbatim per the recorded state; not GPL/AGPL — A8 satisfied by
the recorded user promotion: catalogue-map CC-0117 reason field "PROMOTED
2026-09-23: explicit user license decision (directive 'all' …)", matching
commit `e7d9a30f7` "license rulings applied (24 rows promoted per user
directive)"), purpose (:8), base-commit (:9, matches ask), date (:10,
2026-09-22, ask-pinned per LIMITATIONS :55 — see O-7), lane (:11 — see O-1),
reviewer (:12 `queued` + annotation — correct for a first-round artifact: no
reviewer id, no self-accept, KRD-19(1); see O-2). Layer cited per KRD-01
("translated onto the locked Karda surface", :16).

**Class 6 (A5/A6).** VERIFICATION.md:32-35 records command `dune exec karda --
check <artifact>` (via `_build/install/default/bin/karda`), exit 1, state
`parse-rejected-route-prelock`, diagnostic "karda syntax line 1, column 1-line
1, column 1: unexpected character". My reproduction (the ask's exact command):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical diagnostic, identical exit. Binary freshness established (§1),
so this is the base-pin route behavior, not a stale executable. Baseline
control also reproduced by me:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

— the locked fixture itself is rejected identically (HARNESS.md §Baseline
route evidence records the same for 2026-09-22), confirming the rejection
stems from the route speaking the pre-lock surface, not from any
unsanctioned construct in the artifact.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form used
is authority-sanctioned (§3, form-by-form); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md byte-identically. Per rubric §5
the controller-side recording is **accepted-pending-route**, re-verified at the
wave integration gate.

## 7. Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + corpus source + fixture + Phase 8 authority — all match ask/style-guide values (§1).
2. Full read of `contract.py` (96 lines) — the hash-matched source of record.
3. Full read of the artifact (107 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md:35 (§6).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic (§6 baseline control).
6. Binary staleness probes: `ls -la` exe (Sep 14 08:45), `git log -1 -- src/karda` (2a52e488c Sep 13), `find src/karda -newer …exe` (empty), `git merge-base --is-ancestor 2c2700dc HEAD` (true), `git diff --stat 2c2700dc HEAD -- src/karda` (empty) (§1).
7. Full read of `sections/karda.md` (KRD-01..19 + verification note) and `REVIEW-RUBRIC.md`; Phase 8 authority regions ~871-985, ~893-927, ~908-964, ~969-985 read directly (text extraction) — confirming `0b`/`1b` semantics, `spendingValidatorApply`'s no-redeemer userFunc call, the canonical 2-field `VestingDatumV1` module record, the attested constrType field types, membership semantics, and the checked validity view.
8. Locked fixture read in full (16 lines); artifact code compared byte-shape against fixture:1-16.
9. `coverage.jsonl` CU-117 karda row (read-only): artifact_sha256 / parse_exit 1 / parse_state / diagnostic / lane `w1-cu-117-karda` / review `queued (W1 round 1)` — cross-checked against artifact + VERIFICATION.md (§8 O-1).
10. `catalogue-map.jsonl` CC-0117 row (read-only): repo/commit/path/sha256/license `unknown` + recorded user-decision promotion; `waves/W1-selection.md:71,156` row 16 membership (§6).
11. `STATUS.md` items 2 and 5 and pilot-t17 S-9 (read-only): lane-id reconciliation dispositioned to the wave integration gate; datum-module provisioning outside the campaign (§8 O-1, §5).
12. Precedent artifacts read: CU-112 `.karda` (full — inclusive `>=` at :39, 2-field VestingDatumV1), CU-042 `.karda` (full — reject-all `0b` at :92 with the same subset argument; `VestingConfigV1` at :73), CU-017/CU-040 (`0b` at :57/:90 via grep), CU-019 review + artifact (module convention adjudication O-7/C-1), CU-041/154/164/204/211 VestingDatumV1 shape claims (grep census: 7 karda importers, per-unit shapes), `imports:` census over all 34 `.karda` artifacts.
13. Pilot-r1 verdict lines for the eight karda dossiers (grep "verdict"): CU-017/CU-019/CU-084/CU-112/CU-148/CU-201 ACCEPT, CU-005/CU-041 REVISE-r1 (CU-041 r2 re-spell later cited in KRD-16) (§2 precedent chain).
14. Pinned-corpus context reads (read-only, never executed): repo root `ls` (no LICENSE-like file — consistent with the catalogue's license rationale), `requirements.txt` (`opshin==0.14.0`, `pycardano==0.9.0`), `vesting/claim.py` (full — fee_address = VerificationKeyHash at :41-43, ClaimRedeemer + fee output at :66-71), `vesting/refund.py` (first 30 lines — RefundRedeemer, source signer), `vesting/config.py`.
15. Sibling w1-r1 reviews (CU-042-karda ACCEPT/O-1; CU-117-adabasic REVISE) read after my analysis, for disposition calibration only (§8).

## 8. Findings (all non-blocking observations; zero blocking findings)

- **O-1 — Lane-id scheme mismatch (class 5; controller-side, wave-wide, dispositioned; exact correction given).** Header :11 reads `/ lane: w1-cc-0117-karda` (CC-row-based) while `coverage.jsonl` records `"lane": "w1-cu-117-karda"` (unit-based); KRD-19(2) prescribes unit-based ids "matching coverage.jsonl" and retires CC-row-based header ids. I do **not** spend a revise round on this, for three evidenced reasons: (1) it is wave-wide and controller-pinned, not lane-authored error — my census shows every W1 karda header carries `w1-cc-NNNN-karda` (CU-021/025/042/111/144/154/204 spot-checked against coverage rows, uniform mismatch), and the unit's own sibling lanes record the token was dictated ("taken verbatim from the ask" — adabasic LIMITATIONS:17; "exactly as the work order mandates … ask value wins, flagged for the controller" — cabol LIMITATIONS:28); (2) the campaign has a recorded disposition for exactly this discrepancy class: STATUS.md item 2 ("reconcile once at the wave integration gate") upheld by pilot-t17 S-9 ("verified as real, keep it at the integration gate"), and the pilot's per-artifact ACCEPTs stand on identically nonconforming `pilot-cc-NNNN` headers; (3) consuming one of the ≤2 revise rounds on a controller-owned token the integration gate will rewrite penalizes the lane for obeying its work order. **Integration-gate correction:** header line 11 → `/ lane: w1-cu-117-karda` (match coverage.jsonl), applied wave-wide. **Divergence note:** the sibling CU-117-adabasic round-1 review chose REVISE on this same class of finding; the controller may wish to reconcile the two treatments at unit level. My verdict is derived independently from the recorded disposition above.
- **O-2 — Reviewer-field annotation (class 5; wave-wide convention).** Header :12 `queued (a senior review is pending; you never self-accept)` vs WORK-ORDER-TEMPLATE.md:122-123 "The lane always writes the literal `reviewer: queued`". The literal token `queued` is present, no reviewer id is self-filled (KRD-19(1) substance kept), and the annotation is the uniform W1 karda convention (census: CU-021/025/026/031/032/037/038 etc. carry it verbatim; CU-029 a variant). The ask's rule ("`queued` is correct" for first-round artifacts) is satisfied in substance. Integration gate may normalize to bare `queued`. No action.
- **O-3 — Field-order prose vs cited order (class 1 wording; no behavioral surface).** Header :67-73 enumerates "fee and limit … and deadline" (type-grouped) while pinning the declaration order as "the source field order (contract.py:17-22)" — the source order is source, beneficiary, fee_address, fee, **deadline**, **limit** (:21-22). The operative pin (the line citation) is correct; the prose grouping could mislead a future module author. Since the policy reads no datum field (constant `0b`; header :76-78 states this) and the module record is integration-owned (STATUS item 5), there is no artifact-level defect. Integration-gate note: the VestingDatumV1 unit record must order fields per contract.py:17-22 (source, beneficiary, fee_address, fee, deadline, limit).
- **O-4 — Module-collision sibling list is illustrative, not exhaustive (class 4; disclosure substance complete).** LIMITATIONS :55 names CU-112 (2-field) and CU-204 (3-field) as colliding `VestingDatumV1` importers; my census finds seven karda importers with per-unit shapes: CU-041 (beneficiary+lock_until), CU-112 (2), CU-117 (6), CU-154 (3: tranche1Date/tranche2Date/owner), CU-164 (4), CU-204 (3), CU-211 (5). The collision and the reconciliation need are honestly disclosed; the enumeration is partial. Full census recorded here for the integration gate. No action for the lane.
- **O-5 — "the adjudicated CU-144/CU-019 convention" (class 4; citation looseness, substance true).** Header :75-76. CU-019's convention **is** adjudicated (pilot-r1 ACCEPT, O-7: module provisioning integration-owned, named-but-unbuilt import "convention, not fabrication"); CU-144 is an unreviewed W1 sibling whose karda artifact carries the same convention wording (verified by grep) but confers no adjudication. Substance verified true via CU-019 (plus CU-041 r2 / CU-112 r1 accepting per-unit shapes). Wording observation only.
- **O-6 — "unreachable in opshin's decoded Union" (class 1 gloss; not verifiable from the snapshot, behaviorally moot).** Header :35 and LIMITATIONS :47 assert the `Wrong redeemer` else arm (:94-95) is unreachable because opshin's Union-typed redeemer decode fails before the validator body on non-matching constructor tags. The pinned snapshot vendors no opshin library (my `ls`: repo root has only README.md + vesting_oracle_fee; requirements.txt pins `opshin==0.14.0`), so I could not verify the library semantics from corpus bytes. The claim is plausible, and it is **behaviorally moot for fidelity**: the artifact rejects everything, so whether the else arm is unreachable or merely untranslatable, its source behavior (reject) is matched. The no-redeemer gap (KRD-15(4)) independently covers the whole dispatch. Recorded as not-independently-verified, not as a defect.
- **O-7 — Header date vs SOURCE.md translation date (class 5; ask-pinned, disclosed).** Header :10 `date: 2026-09-22` (LIMITATIONS :55: "header date is the ask-pinned 2026-09-22"; the pascard sibling records the same pin) vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. The artifact carries the dictated value; the duality is a controller-side record artifact of the 09-22/23 authoring boundary. No action.

## 9. Not checked / not provable in this session

- No `dune build`, `make`, or any build/test command (prohibited by the ask); I used the pre-built `_build/install/default/bin/karda` and established its freshness by mtime/git probes (§1 check 6), not by rebuilding.
- opshin 0.14.0 library semantics (Union decode, `contains`/`make_from` runtime behavior) — library not vendored in the pinned snapshot; I relied on the KRD-16 campaign pin and the accepted CU-112 precedent for the inclusive reading, and noted O-6 for the unreachability gloss. No network fetch performed.
- The lanes' negative claims about their own sessions ("Syntax route not run") — not provable from repo bytes; consistent with the controller-attributed VERIFICATION.md gates and every sibling lane's identical note.
- The W1 authoring work order / ask text itself — not in the repo; the lane-token pinning (O-1) is evidenced by wave-wide uniformity plus the explicit sibling-lane notes.
- The other four languages of CU-117 (`.abas`, `.cabol`, `.clog`, `.pascard`) — out of scope for this per-artifact review (the adabasic sibling has its own reviewer; I read only its verdict header for the O-1 divergence note).
- Runtime/UPLC behavior, datum-module resolution, and integration-gate re-verification — by design deferred (accepted-pending-route re-verifies at the wave integration gate, HARNESS.md §Surface-baseline caveat).
- Ledger files (`campaign.lock.json`, `units.jsonl`, `review-log.jsonl`) — deliberately not read; coverage.jsonl/catalogue-map.jsonl/STATUS.md read **read-only** for the specific cross-checks cited, never written.

## 10. Verdict

**ACCEPT** — zero blocking findings across the six rubric classes; O-1..O-7 are
non-blocking observations, with the lane-id reconciliation (O-1) and the
VestingDatumV1 per-unit-shape reconciliation (O-4) belonging to the wave
integration gate per the campaign's recorded dispositions. **a6_confirmed:
true** (all locked forms sanctioned — §3; parse failure reproduced by me and
logged byte-identically — §6). Controller-side recording:
**accepted-pending-route** (route rejects at base pin 2c2700dc; re-verify at
the W1 integration gate).

Evidence bundle: `SHA256SUMS` in this directory (artifact, companions, source +
driver from the read-only corpus, fixture, Phase 8 authority, karda style
section, rubric, HARNESS, and the five precedent artifacts relied on).
