# Senior re-review (W2 round 2, final round) — CU-212-pebble-two-party-escrow × karda

**VERDICT: ACCEPT** — coverage posture **accepted-pending-route** (a6_confirmed:
**true**; parse_clean_confirmed: false — the pre-lock route rejects, reproduced
below, and every rejected form is authority-sanctioned). The single round-1
blocking finding **F-1** (class 5: header lane id `w2-cu-0212-karda` ≠ ledger
`w2-cu-212-karda`) is corrected **exactly as prescribed**: the revised artifact
:11 reads `/ lane: w2-cu-212-karda`, matching `coverage.jsonl` :289
(`"lane": "w2-cu-212-karda"`) and KRD-19(2) (`sections/karda.md`, KRD-19(2):
"Lane ids are unit-based … matching coverage.jsonl"). The round-1→round-2 diff
of the artifact is **line 11 only** (check R3). Zero findings in any of the six
classes on the revised bytes. This is the final round (plan L-5, ≤2 revise
rounds); the artifact passes, so no escalation arises.

- **Artifact reviewed:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.karda` — 143 lines, sha256 `3db7614d53058309af2c33a2ee28b2f71effedcd00a778d6ae12bbf94d3e5103` = the ask's recorded hash (check R1). Revised in commit `811403f23` ("corpus-idiomatic: W2 revise round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run", 2026-09-26); `git status --porcelain` on the unit directory is empty (check R2) — unmodified by me.
- **Round-1 dossier (read in full):** `reviews/w2-r1/CU-212-pebble-two-party-escrow-karda/REVIEW.md` (sha256 `e45b445958709ede499ac3f899ca2510951745bfd6c7ca3339ecd0684ee23cef`) + its `SHA256SUMS` (`63bca8c3d6…8278cb` — pins the as-then-reviewed bytes: artifact `b69eb6a9…7817`).
- **Corpus source of record (read in full again this session, 96 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble` — sha256 `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` = round-1 pin = artifact :6 = `SOURCE.md:9` (check R8). Read and hashed only; **no corpus code executed**.
- **Corroboration hashed (round-1 pins hold):** driver `…/two-party-escrow/offchain/escrow.ts` sha256 `9e9671caf235003d2896505677f2faa1898e80ba23c77d57948c578e3d631cf7` = round-1 `SHA256SUMS` :20 (check R8); `LICENSE` head "Apache License / Version 2.0, January 2004" (check R8).
- **Companions audited as claims, none credited as proof:** `SOURCE.md` (46 lines, karda :35-39; sha256 `0bf78d03…7060` = round-1 pin — **untouched by the revise**), `LIMITATIONS.md` (77 lines, karda :49-62; sha256 changed `fbfaee35…` → `64491fef…` — revise-commit hunks are all in the cabol/cardalog/pascard sections; the **karda section has zero hunks**, check R4), `VERIFICATION.md` (43 lines, karda :30-35; regenerated 2026-09-26 per its :3; sha256 `3aca9b95…b34b`).
- **Style authorities read:** `sections/karda.md` (sha256 `5a09e1ed…2960772` = round-1 pin; KRD-15(3)/(4)/(5)/(8), KRD-17, KRD-19 and the Verification note re-read this session); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33…b6153` = round-1 pin, check R6); canonical FC01 example `examples/family/contracts/FC01-vesting/karda/claim.karda` (read in full — pre-lock reference: `%` comments and bare relations, confirming what pre-lock leakage would look like; the artifact has none); `REVIEW-RUBRIC.md` read in full.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context** — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). **W2 re-review round 2** (campaign plan L-5, final round for this artifact). Reviewer is not the author and not the round-1 reviewer instance (plan I-6, L-5).
- **Date:** 2026-09-26 (the ask pins this date; host clock agrees; all checks executed 2026-09-26).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — given by the ask, = artifact :9 = `VERIFICATION.md:4`; resolves (`git show -s` → `2c2700dcc 2026-09-18 review(stage0): accept finite R4 exit correction`, check R8).
- **Bias control honoured:** the translator's self-report is not in the repo and was not requested. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled; every testable claim was re-derived from primary evidence (§4).
- **Writes:** only this dossier directory (`…/reviews/w2-r2/CU-212-pebble-two-party-escrow-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger touched (`coverage.jsonl` read only). No write to `src/`, `test/`, `Makefile`, `examples/`, or `lode/language-family/locked-surface-migration-2026-09-14/`. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is. Corpus read + hashed, never executed. No branch switch; git used read-only.

---

## 0. Round-1 correction verification (the gate for this round)

Round 1 returned exactly one blocking finding plus two non-blocking observations:

| Round-1 item | Prescription | Status in revised artifact | Evidence |
|---|---|---|---|
| **F-1** (class 5, blocking) | artifact :11 → `/ lane: w2-cu-212-karda` | **APPLIED EXACTLY** — :11 now reads `/ lane: w2-cu-212-karda`; byte-level diff round-1→revised is **line 11 only** | artifact :11; check R3 (`diff` of `git show 908fdbacc:<artifact>` vs working tree: single hunk `11c11`); ledger match: `coverage.jsonl` :289 `"lane": "w2-cu-212-karda"` (check R5); KRD-19(2) |
| O-1 (non-blocking) | none (date-field uniformity noted for the record) | unchanged (`date: 2026-09-24`, :10) — still uniform with nothing to fix | artifact :10 |
| O-2 (non-blocking, optional polish) | optionally mirror the accept seller-signature leg (`index.pebble:45`) in `LIMITATIONS.md` | **not applied** — karda section of `LIMITATIONS.md` untouched (check R4). Round 1 explicitly ruled this "no artifact change required"; the leg remains traceable via artifact header :47-49. **Not a finding.** | `LIMITATIONS.md:49-62`; artifact :46-49 |

**No undisclosed drift:** the revise commit touched the karda artifact at line 11 only (check R3); `SOURCE.md` is byte-identical to the round-1-reviewed bytes (check R7); `VERIFICATION.md`'s karda section is semantically identical to round 1 (same command/exit/state/diagnostic, regenerated date) and reproduces byte-identical under my own run (§6, check R9).

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The artifact body is byte-identical to what round 1 traced (only comment line 11
changed, check R3), and I independently re-verified the load-bearing citations
against my own full read of the 96-line source this session:

- **Purpose (A9):** all four source endpoints are `spend` — accept `index.pebble:41`, refund `:73`, settle `:85`, recover `:95`; the artifact builds with `PlutusV3.spendingValidator[…]` (:137-140). Purpose never swapped. `SOURCE.md:38`'s claim verified verbatim.
- **Stated legs = settle exactly:** source settle asserts `requiredSigners.includes(this.buyer)` (:87) then `includes(this.seller)` (:88) — the artifact states `require["buyer signature required";(datum`buyer) in tx`signatories];` (:129) then `require["seller signature required";…]` (:131), source order preserved, ending `1b` (:132). Nothing else is stated.
- **Soundness of the redeemer-blind subset:** every artifact-admitted tx (well-formed 4-field datum ∧ datum-buyer signs ∧ datum-seller signs) is settle-valid in the source ("any split, any time", :84-89); no time fence is conjoined, so no settle-valid tx is over-rejected (the CU-018 fabrication objection); no single-signer leg is stated alone, so nothing is admitted that the source refuses under every arm (the CU-138 rule). KRD-17 rung (a) is the highest viable rung, as `LIMITATIONS.md:62` records.
- **Every other policy-bearing element is recorded, not silenced:** accept's seller-signer leg (:45) — expressible but unstated (artifact :47-49); upper-bound fence (:49-50), one-input guard (:54-56), seller payment (:61-64), inline-datum tag (:66-69) — inexpressible, recorded (artifact :68-77; `LIMITATIONS.md:52-55`); refund's buyer-signer leg (:76) and strict lower fence (:80-81) — expressible-in-form but unstated, recorded (artifact :50-66; `LIMITATIONS.md:56`); recover (:95) — no carrier, recorded (artifact :79-85; `LIMITATIONS.md:57`); params `buyer/seller/price` (:33-35) — KRD-19(3) datum relocation, disclosed as an instance/trust-model change (artifact :87-97; `LIMITATIONS.md:58`); redeemer ABI dispatch — inexpressible, recorded (artifact :37-44; `LIMITATIONS.md:51`); deadline/price decoded-but-unread disclosed (artifact :96-97; `LIMITATIONS.md:59`).
- **Net acceptance relation** "strictly stronger" (artifact :99-105; `LIMITATIONS.md:60`) — mechanically derivable from the conjunction body; true.

**No class-1 finding.**

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Every non-comment line of the revised artifact is fixture-sanctioned; I compared
against my own full read of the locked fixture (16 lines) this session:

| Artifact line(s) | Form | Fixture/authority sanction |
|---|---|---|
| :119 | `` ` ``imports:`PlutusV3`EscrowDatumV1;`` `` `` | fixture :2 shape verbatim; KRD-03/KRD-14 |
| :126-133 | `escrowLogic:{[tx;datum] … 1b };` | fixture :3-7 shape |
| :129, :131 | `require["msg";(datum`key) in tx`signatories];` | fixture :4 (`require["unauthorized";(datum`beneficiary) in tx`signatories];`) verbatim shape; distinct messages (KRD-07) |
| :132 | `1b` | fixture :6 |
| :137-140 | `compiledValidator:PlutusV3.spendingValidator[EscrowDatumV1.EscrowDatum; escrowLogic];` | fixture :10-13; KRD-14 qualified module reference; purpose stated at the call site (KRD-03) |
| :143 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture :16; KRD-05 |
| all other lines | slash comments, one `/` at line start | KRD-02 |

No invented syntax, no dossier-only/retired forms (KRD-13), no pre-lock leakage
(KRD-01 — the FC01 `claim.karda` pre-lock reference shows `%` comments and bare
relations; the artifact carries none), no glyph/Unicode syntax (`LC_ALL=C`
non-ASCII/tab scan clean — check R10), no fabricated key-hash literals (KRD-12).
Route behavior was not used as the legality test (rubric §5). **No class-2 finding.**

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

The artifact reads like the locked fixture: identical five-part skeleton
(provenance comment block → `imports:` → named policy lambda → combinator →
explicit export), lowerCamelCase bindings `escrowLogic`/`compiledValidator`
(KRD-11), guard-clause `require`s with distinct messages ending `1b` (KRD-07),
source assert order preserved. The ~118 comment lines for a 6-line policy are
the campaign's recorded mapping-documentation idiom; no style rule caps it
(round-1 §3 concurs, and its authorities are unchanged). **No class-3 finding.**

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS**

Every testable claim re-audited against primary evidence this session:

- **H1 — hashes:** revised artifact sha256 = the ask's recorded `3db7614d…5103` (check R1); source sha256 `01a193df…9dff` = artifact :6 = `SOURCE.md:9` = round-1 pin (check R8).
- **H2 — source line citations:** re-verified against my full read of `index.pebble`: :31 (contract), :33-35 (params), :37-38 (state), :41/:45/:49-50/:54-56/:61-64/:66-69 (accept), :73/:76/:80-81 (refund), :85/:87-88 (settle), :95 (recover), :17-19 (address-as-proof comment). All accurate.
- **H3 — provenance fields:** catalogue row `CC-0212` at `contract_catalogue.jsonl:212` = "Pebble two-party escrow", Escrow, Spending, HarmonicLabs/pebble (check R8) = artifact :2; LICENSE head "Apache License Version 2.0, January 2004" (check R8) = artifact :7; base commit resolves (check R8) = artifact :9.
- **H4 — verification data:** `VERIFICATION.md:30-35` (exit 1, `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`) reproduced **byte-identical** by me (check R9) — not fabricated.
- **H5 — limitation completeness:** the karda section of `LIMITATIONS.md` (:49-62) records every inexpressible/unstated leg, the param relocation, the decoded-but-unread fields, and the KRD-17-required net-relation sentence (:60 "strictly stronger"); the lane-uncertainty paragraph (:62) candidly names the main judgment and its grounding. The optional O-2 polish is not a completeness gap — the accept seller leg is recorded in the artifact header :47-49.
- **H6 — no overstated fidelity:** the header is candid that the artifact rejects where recover accepts (:84-85) and that deadline/price are unread (:96-97).

**No class-4 finding.**

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS** (F-1 resolved)

Header block :1-12 complete and correct: unit-id (:1), corpus-row CC-0212 (:2,
catalogue verified), source-repo/:commit/:path/:sha256 (:3-6, sha re-verified),
license Apache-2.0 (:7, source LICENSE head verified; no GPL/AGPL issue, A8),
purpose spending (:8, verified), base-commit (:9, resolves), date (:10), **lane
`w2-cu-212-karda` (:11) — now matching `coverage.jsonl` :289 exactly (check R5),
KRD-19(2) satisfied; F-1 closed**, reviewer `queued` (:12, correct for a
reviewed-but-not-yet-integrated artifact per KRD-19(1)). The ledger row itself
was updated by the controller in the revise window: `artifact_sha256` =
`3db7614d…5103` = my measured hash, `review` = "REVISE (W2 round 1) —
corrections applied; round-2 re-review queued" (check R5) — consistent with
this re-review. **No class-5 finding.**

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS** (a6_confirmed = true)

`VERIFICATION.md:30-35` records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`.

**My reproduction (check R9), from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to `VERIFICATION.md:35` and to the ask's recorded mechanical
state. **Baseline (check R9):** the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` exits 1 with the identical
diagnostic — the pre-lock route rejects the locked surface itself
(`sections/karda.md` Verification note), so the rejection is the expected
baseline, not a defect (rubric §5). The CU-212 karda ledger row agrees
(`parse_exit: 1`, same diagnostic, artifact sha256 = the revised bytes, check R5).

**A6 determination (a6_confirmed = true):** (a) every locked-surface form the
artifact uses is fixture/authority-sanctioned (§2 table); (b) the parse failure
is reproduced and logged in both `VERIFICATION.md` and this dossier. Coverage
posture: **accepted-pending-route** per rubric §5.

## 7. Checks run (all executed this session, 2026-09-26, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

- **R1** `shasum -a 256 examples/…/CU-212-pebble-two-party-escrow.karda` → `3db7614d53058309af2c33a2ee28b2f71effedcd00a778d6ae12bbf94d3e5103` ✓ = ask's recorded hash.
- **R2** `git log --format='%h %ad %s' --date=short -- <artifact>` → `811403f23` (2026-09-26, W2 revise round 1) and `908fdbacc` (2026-09-26, W2 authoring) ✓; `git status --porcelain examples/…/CU-212-pebble-two-party-escrow/` → empty ✓ (read-only git only).
- **R3** `git show 908fdbacc:<artifact> > /tmp/cu212-karda-r1.karda; diff /tmp/cu212-karda-r1.karda <artifact>` → single hunk `11c11`: `< / lane: w2-cu-0212-karda` / `> / lane: w2-cu-212-karda` ✓ — **the F-1 correction and nothing else**.
- **R4** `git show 811403f23 --stat -- examples/…/CU-212-pebble-two-party-escrow/` → 6 files (karda artifact 2 lines changed; LIMITATIONS.md 11; VERIFICATION.md 12; cabol/clog/pascard artifacts); `git show 811403f23 -- …/LIMITATIONS.md` hunk inspection → **zero hunks in the karda section** (the `## karda` header appears only as context in the last cardalog hunk; hunks belong to the cabol/cardalog/pascard sections) ✓; `SOURCE.md` not in the commit's file list ✓.
- **R5** `grep -n "CU-212" corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → five rows :286-290; karda row :289: `"lane": "w2-cu-212-karda"`, `artifact_sha256` = R1's value, `parse_exit: 1`, `parse-rejected-route-prelock`, same diagnostic, `review: "REVISE (W2 round 1) — corrections applied; round-2 re-review queued"` ✓ (ledger read only).
- **R6** `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda lode/language-family/corpus-translation-2026-09-17/sections/karda.md` → `ad279f33…b6153` and `5a09e1ed…2960772` ✓ = round-1 `SHA256SUMS` pins (style authorities unchanged).
- **R7** `shasum -a 256 …/SOURCE.md` → `0bf78d03…7060` ✓ = round-1 pin (untouched); `…/LIMITATIONS.md` → `64491fef…d26b` (changed; karda section unchanged per R4); `…/VERIFICATION.md` → `3aca9b95…b34b` (regenerated per its :3).
- **R8** `shasum -a 256 <corpus>/…/index.pebble <corpus>/…/escrow.ts` → `01a193df…9dff` / `9e9671ca…3cf7` ✓ = round-1 pins; `head -4 <corpus>/…/LICENSE` → "Apache License / Version 2.0, January 2004" ✓; `grep -n '"CC-0212"' <corpus>/catalogue/tables/contract_catalogue.jsonl` → row :212 "Pebble two-party escrow", Escrow, Spending ✓; `git show -s --format='%h %ad %s' --date=short 2c2700dcc…` → `2c2700dcc 2026-09-18 review(stage0): accept finite R4 exit correction` ✓.
- **R9** `_build/install/default/bin/karda check examples/…/CU-212-pebble-two-party-escrow.karda` → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character` ✓ (= `VERIFICATION.md:35` byte-identical); `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic ✓ (baseline).
- **R10** `LC_ALL=C grep -n '[^ -~]' <artifact>` → no output (exit 1, ASCII-clean, no tabs) ✓; `wc -l <artifact>` → 143 ✓ (same as round 1).

## 8. What I did NOT check

- No corpus code executed or compiled (forbidden); `index.pebble` and `escrow.ts` were read/hashed as text only. Redeemer-ABI and parameter-application claims rest on the pinned driver's header comment; I did not compile the pebble source.
- No `dune build` / `make` (forbidden); the pre-existing installed `karda` binary was used as-is.
- I did not re-verify `EscrowDatumV1` module resolution against a real module set — round 1 established no datum-module products exist in the repo (its check C12), the same posture the locked fixture occupies; the artifact discloses the integer-field-spelling gap (header :113-117; `LIMITATIONS.md:62`).
- I did not re-review the four sibling artifacts' bodies (separate reviews); the sibling ledger rows were read only as context in R5.
- I did not re-run the other languages' parse routes, nor re-verify non-karda sections of `VERIFICATION.md` beyond reading them.
- The Phase 8 authority HTML was not re-hashed this session (round-1 pin `454ed2ab…f9bf4` stands; the sections/karda.md citation of it is unchanged per R6).

## 9. Non-blocking observations (no artifact change required)

- **O-1 (carried from round 1):** header `date: 2026-09-24` (:10) vs companion/ledger dates 2026-09-26 — uniform lane-authoring vs gate-date posture; no rule requires agreement.
- **O-2 (carried from round 1):** the optional `LIMITATIONS.md` mirror of the accept seller-signature leg (`index.pebble:45`) remains unapplied; the leg is recorded in the artifact header :47-49, so the record is traceable — explicitly non-blocking in round 1 and unchanged in nature.

---

## Findings summary

| # | Class | Severity | Finding | Evidence |
|---|---|---|---|---|
| — | — | — | **No findings.** Round-1 F-1 verified corrected exactly (artifact :11; checks R3, R5); zero findings in all six classes on the revised bytes. | §§0-6 |
