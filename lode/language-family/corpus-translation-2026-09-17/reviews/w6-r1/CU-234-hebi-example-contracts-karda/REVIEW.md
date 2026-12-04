# Senior review (W6 round 1) — CU-234-hebi-example-contracts × karda

**VERDICT: ACCEPT — coverage `accepted-pending-route`** — **a6_confirmed: true**.
Zero findings in all six rubric classes. The artifact is the locked fixture's
exact idiom applied to the hebi marketplace validator; every policy-bearing
element of the pinned source is either traceable in the artifact or recorded
as a gap in `LIMITATIONS.md` with correct style-rule citations; every
testable claim in the controller-assembled companions re-verified against
primary evidence; and the pre-lock route rejection is reproduced by me
byte-identically on both the artifact and the locked-fixture control.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.karda` — 113 lines, sha256 `f7c670862f21a49146cd283298ef9b6bf82c5c97f04734a61ba9d8b6401ee532` = the hash the ask names (my `shasum -a 256`, check 1). Committed in `7f29d5d56` (campaign W6 authoring); `git status --porcelain` on the unit directory empty — unmodified by me (check 17).
- **Corpus source of record (read in full, 70 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/hebi/c598196f2d20/examples/smart_contracts/marketplace.py` — sha256 `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe` = the expected value in the ask, in the artifact header (:6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (70 lines; karda section :45–56), `VERIFICATION.md` (43 lines; karda section :30–35) — all read in full this session; every testable claim re-derived (§4 below).
- **Style authorities read:** `sections/karda.md` in full (KRD-01…KRD-19 + verification note + v1.1 additions, 338 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 11); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` spot-checked for the Karda adapter forms (check 12); `REVIEW-RUBRIC.md` read in full.
- **Precedent artifacts read in full:** `CU-105-opshin-example-marketplace.karda` (the same-contract twin from OpShin/opshin — W2 r1 REVISE, W2 r2 **ACCEPT accepted-pending-route, a6_confirmed true**, dossiers `reviews/w2-r1/CU-105-opshin-example-marketplace-karda/REVIEW.md` and `reviews/w2-r2/CU-105-opshin-example-marketplace-karda/REVIEW.md`, checks 13–14); the opshin twin's own corpus source (76 lines, read in full, check 7); W6 siblings `CU-231/232/233-*.karda` headers (check 15).
- **Wave-shape note (ask §2):** the W6 Marlowe-specific instruction (judge against a yaml Initialize block / Semantics.hs pin) does not apply to this row — CC-0234 is the Hebi example collection whose pinned path `examples/smart_contracts/marketplace.py` is a Python validator source; fidelity is judged against that file directly, as the artifact does.

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), reasoning **max**, **fresh context**. Date **2026-09-30**. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header :9). **W6 review round 1** (campaign plan T-21; reviewer GLM-5.3 per the user's 2026-09-28 fourth review-provider substitution recorded in CLAUDE.md, after the Kimi allowance was exhausted). Reviewer is not the author (plan I-6, L-5). Only writes: this REVIEW.md and SHA256SUMS in this dossier.

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of `marketplace.py` is traceable in the artifact
or recorded as a gap. I re-derived each mapping against my own full read of
the source (line numbers verified individually):

| Source element (hebi `marketplace.py`) | Artifact disposition | Evidence |
|---|---|---|
| `Listing` dataclass, fields `price:int, vendor:Address, owner:PubKeyHash`, **no explicit CONSTR_ID** (:4–11) | datum module `ListingDatumV1.Listing`, constrType tag 0, fields in source order; header :18–22, :76–87 | implicit tag 0 **compiler-verified**: `hebi/type_inference.py:637` `self.constructor = 0` in `RecordReader.__init__`, overridden only by a `CONSTR_ID` visit (:664–695) — the Listing class body has none (check 8) |
| `ListingAction = Union[Buy 0, Unlist 1]` (:14–17, :20–23, :26) | dropped — no redeemer passed by the locked combinator; recorded KRD-15(4) | header :22–23, :40–44; `LIMITATIONS.md:47` |
| `check_paid` (:29–36, called :63) — some output ≥ price lovelace at vendor address | dropped (KRD-15(5)); message "Did not send required amount of lovelace to vendor" kept as comment | header :52–55, :58–59; `LIMITATIONS.md:48` |
| `check_single_utxo_spent` (:39–48, called :61) — exactly one own-address input | dropped (KRD-15(5)); message "Only 1 contract utxo allowed" kept as comment; also stated in the in-lambda comment :95–98 | header :55–60; `LIMITATIONS.md:49` |
| `check_owner_signed` (:51–52, called :65) — `owner in signatories` | **the stated policy**, verbatim message | artifact :100 = `require["Owner did not sign transaction";(datum`owner) in tx`signatories];` — message is the source's plain string :52; the header's "no f-string interpolation to strip" claim (:62–64) verified against the opshin twin, whose :50–53 message **is** an f-string (check 7) |
| `isinstance(purpose, Spending)` + "Wrong script purpose" else (:58, :68–69) | combinator-owned purpose assertion (call site of `spendingValidator`) | header :32–35; `LIMITATIONS.md:50` |
| `resolve_spent_utxo` / `own_addr` (:59–60) | combinator-owned spent-input identification | header :34–36, :104–106 |
| "Wrong redeemer" else (:66–67) | dropped with the redeemer view; recorded | header :41–42; `LIMITATIONS.md:50` |

**Purpose preserved (A9):** header :8 `purpose: spending` = the source's
Spending script purpose. Not swapped.

**Net acceptance relation (KRD-17) — directions independently re-derived and
correct.** This is exactly the class where the CU-105 twin's round-1 review
found its only blocking defect (w2-r1 F-1: an acceptance-widening gap filed
under "Stronger"). CU-234 does **not** recur it:

- *"Weaker: an owner-signed transaction unlocking more than one contract UTxO
  is admitted here and source-rejected"* (header :67–69) — correct:
  artifact-admitted, source-rejected by `count == 1` → acceptance-widening.
- *"and an owner-signed spend carrying the Buy redeemer without the vendor
  payment is admitted here unchecked"* (header :69–71) — correct:
  source-rejected by `check_paid` under Buy, admitted here → widening. (The
  F-1-analogous item, correctly filed under Weaker this time.)
- *"Stronger: every source-valid anonymous Buy rejects here"* (header :72–74)
  — correct: source-accepted (payment made, no signature needed), rejected
  here by the owner-signature demand → narrowing.
- Bottom line "neither weaker nor stronger" (:66–67) is consistent, and
  `LIMITATIONS.md:52` states it.

**Redeemer-blind soundness argument** (header :44–50): re-derived by me — the
policy is exactly one membership test on `datum`owner` vs `tx`signatories`;
the source's Unlist arm is that same test, and an owner-signed spend can
always present the Unlist redeemer, so modulo the two recorded dropped guards
every artifact-admitted spend is source-admissible via Unlist; the blind guard
adds no acceptance class of its own beyond the recorded gaps. Sound.
`LIMITATIONS.md:56` honestly marks this argument as read-not-machine-checked
(the same seam CU-105 flagged) — accurate labeling, not overstatement.

## 2. Surface legality (blocking) — PASS

Code section (artifact :91–113) uses only locked-fixture-sanctioned forms;
each mapped to its authority:

- `imports:`PlutusV3`ListingDatumV1;` (:91) — the fixture :2 pattern; KRD-03(1), KRD-14.
- `marketplaceLogic:{[tx;datum] … 1b };` (:94–102) — the fixture :3–7 lambda shape; KRD-03(2); lowerCamelCase KRD-11.
- In-lambda slash comments (:95–99) — slash after whitespace is a comment, KRD-02 (authority lines 983–985); identical placement in accepted CU-105 :93–97.
- `require["Owner did not sign transaction";(datum`owner) in tx`signatories];` (:100) — the fixture :4 idiom verbatim (distinct message; parenthesized symbol-key lookup left of infix `in`); KRD-07, KRD-06, KRD-10.
- `1b` (:101) — fixture :6; KRD-12.
- `compiledValidator:PlutusV3.spendingValidator[ListingDatumV1.Listing; marketplaceLogic];` (:107–110) — fixture :10–13 form with qualified datum reference; KRD-03(3), KRD-14.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:113) — fixture :16 exactly; KRD-03(4), KRD-05.

Phase 8 authority spot-check (check 12): the adapter definitions
`spendingValidatorApply:{[datumType;userFunc;rawCtx]` /
`spendingValidator:{[datumType;userFunc]` at PHASE8 lines 916–927 confirm the
combinator takes datum type + `[tx;datum]` policy and passes no redeemer —
grounding the header's KRD-15(4) claim; the canonical code block at lines
421–427 matches the artifact's code shape.

**No invented syntax, no cross-language leakage** (check 16): BSD-grep scans
for `%`, `plutus:`, `on Tag`, `ctx: `, `SIGNER-COUNT`, `require_always`,
`select … by` and for tab characters all returned empty (exit 1). No dossier
algebra (KRD-13), no pre-lock declarations (KRD-14 DON'T), no branching
(KRD-07). One layer only (KRD-01).

**Datum-module note (A7):** `ListingDatumV1` has no compiled registry in
`src/` — but neither does the locked fixture's own `VestingDatumV1` (repo-wide
grep, check 18: both appear only as imports in fixtures/artifacts); module
provisioning is uniformly controller-owned and is disclosed as exactly that
in `LIMITATIONS.md:51,56`. Identical import in accepted CU-105 :89 and
CU-047. Recorded convention, not a fabricated import.

## 3. Idiomaticity (quality) — PASS

Reads like the canonical locked fixture: guard-clause `require` with the
source's verbatim message, `1b` terminator, lowerCamelCase bindings
(`marketplaceLogic`, `compiledValidator`), no surrogate conditions (KRD-10
DON'T avoided), no unreduced Boolean vectors (KRD-08 n/a — the membership
result is scalar). No time fence exists in the source and none is invented
(KRD-09/KRD-16 correctly not invoked). The code section is line-for-line the
accepted CU-105 disposition with hebi-corrected citations. No
non-idiomatic-but-legal constructs to flag; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every companion claim I could test, re-verified (none credited as proof —
all re-derived):

- `SOURCE.md:38` "sha256 ebaae625… verified this session via `shasum -a 256`" — **true** (check 2, exact match).
- `SOURCE.md:38` "the accepted CU-105 same-contract twin's mapping with hebi line numbers" — CU-105 karda is indeed accepted (`reviews/w2-r2/…/REVIEW.md` verdict line: "**VERDICT: ACCEPT — coverage `accepted-pending-route`** — a6_confirmed: true", check 14), and the mapping is CU-105's with the hebi line renumbering (diff of the two artifacts confirms citation-by-citation).
- `LIMITATIONS.md:54` "hebi variant makes no check_integrity calls (contrast the opshin twin CU-105)" — grep of the hebi source for `check_integrity`: zero hits (check 9); the opshin twin imports and calls it (:3, :59, :61).
- `LIMITATIONS.md:54` "no validator parameter exists to relocate (KRD-19(3))" — hebi `validator(datum, redeemer, context)` (:55) carries no policy parameter; nothing to relocate. True.
- Header :20–22 "the dataclass carries no explicit CONSTR_ID, so tag 0 is the implicit first-dataclass tag" — compiler-verified (`type_inference.py:637`, check 8).
- Header :62–64 "unlike the opshin twin there is no f-string interpolation to strip" — verified (opshin :47, :53, :64 are f-strings; hebi :36, :48, :52, :67, :69 are plain strings).
- `VERIFICATION.md:30–35` karda gate record — reproduced exactly (check 10, §6 below).
- All 20+ `marketplace.py:NN` line citations in the artifact header and LIMITATIONS checked individually against the source — all correct.
- `LIMITATIONS.md` exists with a genuine per-language karda gap section (A10), including the lane's honest "not run / not machine-checked" disclosures (:53, :56). No overstated fidelity, no missing limitation found, no fake verification data.

## 5. License/provenance (blocking) — PASS

Header (:1–12) carries the complete A1 block: unit id, corpus row CC-0234,
repo `OpShin/hebi`, pin `c598196f2d20b5a053d1a0dedd7e551d74299cac`, path
`examples/smart_contracts/marketplace.py`, source sha256, license **MIT**
(no GPL/AGPL hygiene issue, A8), purpose spending, base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-30, lane
`w6-cu-234-karda`, reviewer `queued`. First review round → bare `queued`
wording is correct per the ask (queued-plus-reviewer-id is only for
artifacts already through an earlier round). Lane id matches the W6 sibling
convention exactly (`CU-231/232/233-*.karda:11` all read `w6-cu-NNN-karda`,
check 15) and the accepted W2 precedent (`w2-cu-105-karda`, CU-105 :11).
`SOURCE.md` carries the same provenance data for the karda artifact (:37–39).
Observation, no action: `sections/karda.md` KRD-19(2) spells the lane-id shape
`wave-<unit-slug>-karda`, while uniform accepted practice since W2 is
`wN-cu-NNN-karda`; the artifact conforms to practice and to every reviewed
precedent — a style-guide wording drift, not an artifact deviation.

## 6. Parse evidence (blocking) — PASS

- `VERIFICATION.md:30–35` records: command `dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- **My reproduction** (check 10, run from `/Users/angerman/Projects/zw3rk/cabol` per the ask): `_build/install/default/bin/karda check …/CU-234-hebi-example-contracts.karda` → stdout exactly `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit=1** — byte-identical to the recorded diagnostic.
- **Locked-fixture control** (check 10): the same command on `test/family/locked_fc01/family_vesting_claim.karda` → identical diagnostic, exit=1 — the route speaks the pre-lock surface and rejects the fixture itself, so the artifact's rejection is the expected A6 evidence, not a defect. No `dune build`/`make` was run; the binary was present and current (no missing/stale-executable finding).

**A6 determination:** every locked-surface form the artifact uses is
authority-sanctioned (§2) AND the parse failure is reproduced and logged
(above) → **a6_confirmed = true**. Per the verdict law, ACCEPT here means the
artifact may be recorded **accepted-pending-route**.

## Checks run

1. `shasum -a 256` artifact → `f7c67086…ee532` = ask's value (exact).
2. `shasum -a 256` corpus source → `ebaae625…b4ebe` = ask's expected value (exact).
3. Full read: artifact (113 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
4. Full read: corpus source `marketplace.py` (70 lines).
5. Full read: `sections/karda.md` (338 lines), `REVIEW-RUBRIC.md`, locked fixture (16 lines).
6. `shasum -a 256` locked fixture → `ad279f33…6153` = `sections/karda.md:5` value (exact).
7. Full read + diff: opshin twin `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py` (76 lines) — grounds every hebi-vs-opshin diff claim (CONSTR_ID presence, check_integrity, f-string messages, typed validator params, own_datum_unsafe).
8. `sed -n '600,700p'` + `grep -n "self.constructor = 0"` on `hebi/type_inference.py` → :637, implicit tag-0 default confirmed.
9. `grep -n "check_integrity"` on hebi `marketplace.py` → no hits (exit 1).
10. `_build/install/default/bin/karda check` on the artifact **and** on the locked fixture (control) → both exit 1, identical diagnostic (§6).
11. Phase 8 authority grep: `spendingValidator`/`exportValidator` adapter definitions present (PHASE8 :421–427, :916–927, :939–940 area, :962, :1216).
12. Read `reviews/w2-r1/CU-105-…-karda/REVIEW.md` (REVISE, F-1) and `reviews/w2-r2/CU-105-…-karda/REVIEW.md` (ACCEPT accepted-pending-route, a6_confirmed true) — precedent acceptance confirmed.
13. Header/lane-id comparison against W6 siblings `CU-231/232/233-*.karda` (identical `w6-cu-NNN-karda` + queued-reviewer shape).
14. BSD-grep scans on the artifact: pre-lock tokens (`%`, `plutus:`, `on Tag`, `ctx: `, `SIGNER-COUNT`, `require_always`, `select…by`) → none; tabs → none; long-line census (only :6 at 81 chars — karda has no column rule; the col-72 law is cabol-specific, `LIMITATIONS.md:14`).
15. `git status --porcelain` (unit dir clean) + `git log --oneline` (landed in `7f29d5d56`); git used read-only.
16. Repo-wide grep for `VestingDatumV1`/`ListingDatumV1` in `src/`, `test/`, `examples/family/` → imports only; module provisioning controller-owned everywhere, parity with the locked fixture itself.

## What I did NOT check

- **No `dune build`/`make`** (forbidden by the ask); the karda binary happened to be present, so no missing-executable finding arose.
- **No corpus code executed** (hebi/opshin trees read and hashed only).
- **No campaign ledger reads or writes** (`review-log.jsonl`, `coverage.jsonl`, `units.jsonl`, `campaign.lock.json` do not exist at `corpus-translation-2026-09-17/` — only HARNESS/REVIEW-RUBRIC/STYLE-GUIDE/WORK-ORDER-TEMPLATE plus `reviews/`; catalogue corroboration of CC-0234 beyond the ask's own row statement was therefore not possible, and I did not reconstruct it). CU-105's acceptance was instead verified from its w2-r2 review dossier (check 12).
- **The translator's self-report** — not in the repo, not requested, not reconstructed (bias control, plan §9); the controller-assembled SOURCE.md/LIMITATIONS.md claims were audited as claims, credited as nothing.
- **Sibling-language artifacts** (`.cabol/.pascard/.abas/.clog` of this unit) — out of scope for this per-artifact review; their VERIFICATION.md entries were not re-run.
- **Semantics beyond the source text** — the redeemer-blind soundness argument is re-derived by hand (§1), not machine-checked; theListing datum-module field spellings for bare-integer `price` and address-union `vendor` remain controller-owned module-authoring decisions and were reviewed only as recorded gaps.
