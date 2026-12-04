# VERDICT: ACCEPT — CU-131-littercoin × cardalog (W3 round 1)

- **unit:** CU-131-littercoin (corpus row CC-0131, Littercoin, Token / reward system, Apache-2.0)
- **language:** cardalog (`.clog`)
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.clog`
- **verdict: ACCEPT** — zero blocking findings across the six rubric classes; one minor
  idiomaticity observation (non-blocking, recorded below). The artifact is
  `accepted-pending-route` per A6: `a6_confirmed = true` and the current route rejects
  the locked surface (reproduced and logged below).
- **reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md "Fourth review-provider substitution",
  packet §2). Date 2026-09-27 recorded on the wave; review executed 2026-09-28.
- **campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **review round:** W3 r1 (plan T-21)

## 1. Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `29adc7e726e109898744b2aef031b9c6c98e9842973c705c4298e9b05045fdb8`
   — matches the ask's expected artifact hash and the header's self-pin.
2. `shasum -a 256` on the corpus source
   `…/repositories/lley154/littercoin/1e5a9a71d27d/src/lcValidator.hl` →
   `85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80` — matches the
   corpus row's expected source hash and the header/SOURCE.md pin. Source read in full
   (175 lines).
3. **Mechanical parse gate (the ask's named check), exact command:**
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.clog`
   → exit **1**, output:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.clog:143:29-143:29: invalid character '['`
   — byte-identical to VERIFICATION.md:42's recorded diagnostic; exit and mechanical
   state (`parse-rejected-route-prelock`) match VERIFICATION.md:40-41. Line 143 col 29
   confirmed programmatically (`awk 'NR==143{print index($0,"[")}'` → 29) to be the `[`
   of `:- module(cu131_littercoin, [littercoin/1]).` — the locked fixture's own module
   form (fixture `test/family/locked_fc01/family_vesting_claim.clog:1`); HARNESS.md:74
   records the same rejection class for the fixture itself. Evidence, not a defect.
4. Hex-length audit (shell loop over the five constants) → all of
   `7cde…93fd`, `1a1d…5d04`, `8c74…be33`, `1000…4686`, `b9ab…7682` are exactly **56
   hex chars** — verifies the header's "each exactly 56 hex, checked this session"
   (artifact lines 91-93) for OWNER_PKH and the four policy hashes.
5. Literal-by-literal diff of the artifact's nine constant facts
   (artifact:242-250) against source lines 21, 25, 29, 34, 38, 42, 46, 50, 54 — all
   exact: `min_ada(2000000)` = minAda; the four policy hashes; OWNER_PKH inside
   `pkh(...)`; the three UTF-8 token names "Thread Token Littercoin" / "Littercoin" /
   "Donation Rewards Littercoin". No merchant token-name literal — correct, the source's
   merchant token name is redeemer-carried (`red.tnBA`, source:133).
6. Redeemer tag order independently corroborated from the corpus repo's own deploy data
   (read-only): `deploy/redeemer-val-add-ada.json` = `{"constructor": 0, "fields": []}`,
   `…-mint.json` = constructor 1, `…-burn.json` = constructor 2 with two byte fields —
   confirms `add_ada_tag(0). mint_tag(1). burn_tag(2).` (artifact:232-234) and the Burn
   payload `{pkhBA, tnBA}` field order, independent of the CU-210 compiler finding the
   header cites.
7. Lockfile claim verified: `app/package.json:12` `"@hyperionbt/helios": "^0.12.12"` and
   `app/package-lock.json:3915-3918` `"version": "0.12.12"` — the header's "this repo's
   own lockfile resolves @hyperionbt/helios 0.12.12" (artifact:69-70) is accurate.
8. Boundary claim verified: `grep -nE "time_range|validity|now|Time|Interval" src/lcValidator.hl`
   → no matches — the source reads no validity interval; the artifact adds none (no
   `tx_validity_start` anywhere in the artifact). CU-017 rule honored.
9. Forbidden-form sweep: `grep -nE ';|->|!|\\\+|not\(|findall|bagof|setof|forall|once\(|assert|retract|call\(|=\.\.|is nondet|::|import\(|include\(|count\(|sum\(|sha256_eq|value_sum|collect_'`
   over the artifact → every hit is inside a `%` comment line; zero forbidden constructs
   in code (CLG-08/CLG-11/CLG-12/CLG-15 clean).
10. LCV line-citation spot-check: all 23 labels LCV1-LCV23 verified at their cited source
    lines (LCV1:79, LCV2:80, LCV3:81, LCV4:83, LCV5:86, LCV6:105, LCV7:106, LCV8:107,
    LCV9:108, LCV10:109, LCV11:111, LCV12:114, LCV13:145 … LCV21:153, LCV22:155,
    LCV23:158) — every citation in the artifact header is accurate.
11. Precedent comparison: read in full the accepted W2-r2 artifact CU-210-helios-escrow
    `.clog` (verdict ACCEPT, `reviews/w2-r2/CU-210-helios-escrow-cardalog/REVIEW.md:1`)
    and its LIMITATIONS cardalog section; read FC05
    `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog` (tag
    idiom), the locked fixture, and the style guide `sections/cardalog.md` (CLG-01..19).
12. Lane-id convention survey: `grep -h "% lane:" …/*/[A-Z]*.clog | sort | uniq -c` —
    `w3-cu-0131-cardalog` matches the W3 4-digit convention (w3-cu-0020 … w3-cu-0227);
    CLG-19(2) satisfied.
13. W3 selection cross-check: `waves/W3-selection.md:93` lists CU-131 with
    `src/lcValidator.hl` as the main validator — the artifact translates exactly the row's
    source of record, purpose spending, no purpose swap.

## 2. Six-class scoring

### Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of the source is
either spelled or carried with a LIMITATIONS entry:

- **All 23 LCV checks accounted for.** Spelled: redeemer tag dispatch
  (`selected_add_ada/mint/burn` over `tx_redeemer_constr`, CLG-08/09; order corroborated
  by the repo's own deploy JSONs, check 6); owner signature LCV9 (source:108) and LCV21
  (source:153) via `owner(OwnerKey), tx_signer(TxInfo, OwnerKey)` (artifact:284-285,
  304-305); datum decode via the `just(littercoin_datum(AdaAmount, LcAmount))` head
  pattern in source field order (source:3-10). Carried with recorded gaps (LIMITATIONS
  cardalog section, every item checked true against the style guide's CLG-15 table and
  the surface): LCV1/LCV7/LCV20 custody equality → `own_value_custody/1`; LCV2+LCV3 →
  `add_ada_rewards_minted/2`; LCV6+LCV8+LCV10 → `mint_littercoin_minted/3`;
  LCV13-LCV16 → `burn_littercoin_burned/3`; LCV17-LCV19 + Burn payload →
  `burn_merchant_paid/3`; the exactly-one/inline-datum precondition with its
  LCV4/LCV5, LCV11/LCV12, LCV22/LCV23 else-arms → `single_own_inline_output/1`.
- **No silent simplification:** all nine policy constants present as exact facts (check
  5); no merchant token-name literal fabricated; the `/1000000` rewards scaling
  (source:72), `get_ratio` on the **input** datum (source:126), burn-direction deltas
  (source:122,124), `Value::new(_, 1)` quantities (source:31,135) are all correctly
  described in the header and owned by the named carriers; the trailing LC_DATUM /
  VAL_*_REDEEMER test constants (source:167-174) are disclosed as off-chain scaffolding
  (header lines 85-88), consistent with all four sibling languages' LIMITATIONS entries.
- **Leg-conditional signature fidelity:** AddAda requires no signature in the source
  (lines 65-88) and the artifact's AddAda clause has none, with the justification
  comment at artifact:255-256.
- **Net acceptance relation** (CLG-17 mandatory sentence, present in LIMITATIONS): "strictly
  stronger than the source (reject-via-carriers, CLG-17 rung b)" — I verified all six
  carriers are declared with zero clauses (artifact:159-228 declarations; no clauses
  anywhere in the file) and every `littercoin/1` clause body calls at least one carrier,
  so no clause yields a solution: reject-all, which is strictly stronger and matches the
  accepted CU-210 posture for the same gap class.

### Class 2 — Surface legality (blocking): PASS

- Directive skeleton is the locked fixture's exact form (fixture:1-7 vs artifact:143-149):
  `module/2` (name = unit snake id `cu131_littercoin`), `use_module(cardano_plutus_v3)`,
  `use_module(littercoin_datum_v1)`, `plutus(v3)`, `export_validator(littercoin/1)`,
  `traversal_bound(tx_signer/2, signatories_of(1))` — byte-identical to fixture:7.
- Local declarations use the LD-D3 Prolog-shaped `predicate/argument/determinism`
  directives (authority-sanctioned supplemental, CLG-12; same shape as accepted CU-210);
  `owner/1` uses the LD-D4 typed `pkh/1` producer (CLG-10); tag facts and `selected_*`
  clauses are the FC05 dispatch idiom (CLG-08); `tx_redeemer_constr`/`tx_signer` are
  imported relations, not re-declared (CLG-06).
- Forbidden-form sweep clean in code (check 9): no cut, disjunction, if-then-else,
  negation, aggregates, Mercury syntax, pseudo-imports, embedded UPLC, or dossier draft
  forms. Percent comments only (CLG-01).
- Not a minting artifact: no FC04 mint forms are used, so the W3-specific
  v3-pragma-plus-mint-forms grammar hazard does not arise; the composition here
  (v3 pragma + spending head forms) is the accepted CU-210 shape.
- The route rejection at 143:29 is the `[` of the locked module export list — a
  fixture-sanctioned form (check 3), the same class HARNESS.md:74 records for the
  fixture itself.

### Class 3 — Idiomaticity (quality): PASS (one non-blocking observation)

- Layout, naming, and idiom match the accepted CU-210 precedent and the FC05 canonical:
  header → directives → declarations → tag facts → selectors → constant facts → one
  commented clause per source leg; snake_case policy-descriptive predicates
  (`own_value_custody`, `single_own_inline_output`, `burn_merchant_paid`, …);
  meaningful uppercase variables; CLG-05 named ignores (`_Redeemer`, `_TxOutRef`,
  `_LcAmount` in the AddAda head only, matching the source's unread field).
- Entry name `littercoin/1` is policy-descriptive with recorded justification (the source
  validator is anonymous, `spending validator` at source:1) per CLG-03/CLG-14 — the
  CU-208 keep-the-source-name convention correctly does not apply.
- **Non-blocking observation (no rewrite required):** the accepted CU-210 header carries
  a dedicated sentence naming the LD-D3 directive forms (CU-210 header "Local helper
  declarations use the LD-D3 Prolog-shaped directive forms (CLG-12)"); CU-131 grounds
  the same disclosure via LD-D3 citations inside the declarations comment
  (artifact:151-158) instead of a dedicated CLG-12 sentence, and neither artifact places
  the note in LIMITATIONS.md as CLG-12's parenthetical suggests. The disclosure duty is
  met; the precedent itself established header placement as sufficient. Recorded so the
  controller can standardize if it prefers the CU-210 sentence form.

### Class 4 — Honesty (blocking): PASS

Every testable claim in the header, SOURCE.md, and LIMITATIONS.md was audited (checks
1-13): both sha256s, the 56-hex lengths, the helios 0.12.12 lockfile pin, the LCV line
citations, the boundary claim, the constant facts, the net-relation claim, the
clauseless-carrier claim, and the VERIFICATION.md diagnostic (reproduced byte-exact).
Uncertainties are honestly flagged rather than papered over: "the compiler was not
executed here" (artifact:70-71), the CU-210 findings are cited "not a fresh run"
(LIMITATIONS:85), and the enum-order claim is stated with its provenance. The tag order
turns out to be independently corroborated by the repo's own deploy JSONs — the artifact
claims less certainty than the evidence supports, the right direction. No overstated
fidelity, no missing limitation, no fabricated verification data. No REJECT trigger.

### Class 5 — License/provenance (blocking): PASS

Header block complete (artifact:1-12): unit-id, corpus-row CC-0131, source-repo, pinned
commit, source-path, source-sha256 (verified), license Apache-2.0 (permissive — no
GPL/AGPL hygiene issue, A8 clean), purpose spending, base-commit, date 2026-09-27, lane
`w3-cu-0131-cardalog` (W3 convention, check 12), reviewer `queued` — correct for a
round-1 artifact that has not been through an earlier review round (CLG-19(1); the
parenthetical does not self-fill). SOURCE.md agrees with the header on every field.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:37-42 records the cardalog gate: command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the exact
command from the repo root (check 3) with identical exit and byte-identical diagnostic.
The internal consistency question — LIMITATIONS saying the lane ran no parsers while
VERIFICATION.md records a run — is the campaign's declared division of labor (lane law
forbids builds/parsers; the controller owns the mechanical gate), stated in both files.

## 3. A6 determination

`a6_confirmed = true`:

- (a) every locked-surface form the artifact uses is authority-sanctioned — fixture
  directive skeleton and head pattern, LD-D3 directives, LD-D4 `pkh/1`, CLG-08 tag
  idiom over the pre-lock-attested `tx_redeemer_constr`, CLG-10 constant facts, all
  matching the accepted CU-210 precedent (class 2 above);
- (b) the parse failure is reproduced and logged (check 3; VERIFICATION.md:42), and the
  rejected character is the export-list `[` of the locked module form itself.

Disposition: **accepted-pending-route** — the artifact stands as translated; no
weakening to satisfy the pre-lock route.

## 4. What I did NOT check

- I did not run `dune build` / `make` (forbidden by the ask); I used the existing
  `_build/install/default/bin/cardalog` binary exactly as the ask instructed.
- I did not execute corpus code (forbidden): Helios compiler behavior (enum ordering,
  truncated integer division) was not re-verified by execution; I corroborated tag order
  via the repo's own deploy JSONs and took the truncated-division finding as the CU-210
  recorded campaign finding the artifact cites — as the artifact itself discloses.
- Whether `littercoin_datum_v1` / `cardano_plutus_v3` resolve as route products at the
  base commit: not run (no such product exists at base; pending-route per CLG-15's
  table; route verification is the controller's).
- I did not read or touch any campaign ledger (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) per the hard law; corpus-row
  data was taken from the ask and verified against the source file's hash.
- The translator's self-report: not in the repo, not requested, not reconstructed (bias
  control, plan §9); SOURCE.md/LIMITATIONS.md claims were audited against reality, not
  credited.
- The unit's four sibling-language artifacts (cabol/pascard/adabasic/karda): out of
  scope for this ask.
