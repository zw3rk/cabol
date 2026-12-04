# Senior review — CU-056-cardano-swaps × pascard (W4 round 1)

**Verdict: ACCEPT** (plain acceptance — route accepts; a6_confirmed: true)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md). Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Campaign plan T-21 (W4 review round 1).

Zero blocking findings in all six rubric classes. Three non-blocking precision observations
recorded at the end. Per PAS-19's closing clause the fail-open posture was deferred to senior
review by the lane; **this review confirms the fail-open posture** (reasoning in §1).

---

## 0. Checksums

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.pascard`:
  `de2333656aaa31fe84dd1bfb58552f44ef965726e3fb7a1344dca7ba9a098412` — matches the ask.
- Corpus source of record
  `…/repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak`:
  `f3e6965eb4817d44d2ba2055c4f5d5c4e7c5344f9fa22f5374b1edcbf553c9f8` — matches the expected pin;
  verified myself with `shasum -a 256`, file read in full (303 lines).
- Companion checksums in `SHA256SUMS` (this directory).

## 1. Fidelity (class 1) — PASS

The source file carries two validators. `swap_script` (two_way_swap.ak:18-198) is a spend
handler with a total four-arm `when redeemer is` dispatch; `beacon_script`
(two_way_swap.ak:200-303) is a `dapp_hash`-parameterized validator with publish (201-209),
mint (212-253) and withdraw (256-302) handlers. The artifact renders the spending leg only.

Every policy-bearing element of the source traces to the artifact or to a recorded gap. I
verified each citation against the pinned tree myself:

| Source element | Location verified | Recorded where |
|---|---|---|
| 4-constructor redeemer ABI, order SpendWithMint/Stake/TakeAsset1/2 | `two_way_swap/types.ak:22-27` (read) | rendered: artifact:112 enum in source order (PAS-18) |
| staking-credential approval (pubkey among extra_signatories / script among withdrawals; None→True; Pointer→False) | `common/utils.ak:36-59` (read in full) | header:46-53; LIMITATIONS pascard bullet 3 |
| beacon minting execution (non-empty token map under beacon_id in mint) | `common/utils.ak:71-76` | header:49-51; LIMITATIONS bullet 4 |
| beacon staking execution (withdrawals has Script(beacon_id)) | `common/utils.ak:78-86` | header:51-53; LIMITATIONS bullet 5 |
| TakeAsset1/2 `utils.valid_swap(..., False/True)` | two_way_swap.ak:110-128 / 176-194 | header:60-76; LIMITATIONS bullets 6-9 |
| own-input `find_input` + `expect Some(SwapDatum)` | two_way_swap.ak:27-28/49-50/91-107/157-173 | header:86-88 (rejection "not carried"); iteration gap PAS-15(6) |
| value-shape scan, exactly-one beacons, extraneous-asset + missing-ada errors | `two_way_swap/utils.ak:79-212` — extraneous errors at exactly 141/151/160/164/179/190/197 and the ada `expect` at 119 (all read) | header:65-66; LIMITATIONS bullet 7 |
| corresponding-output search (same address, datum equal except prev_input=Some(input_ref), recursion, not-found error) | `two_way_swap/utils.ak:401-477` (datum equality :424, address :426, recursion :443/461, error :415) | header:61-65; LIMITATIONS bullet 6 |
| req_datum construction `SwapDatum(…, Some(input_ref), …) \|> InlineDatum` | `two_way_swap/utils.ak:500-514` | header:63-65; LIMITATIONS bullet 6 |
| expiration fence `hereafter <= expir`; (Some,None)→error | `two_way_swap/utils.ak:517-522` (:520, :521) | header:69-70; LIMITATIONS bullet 8 |
| price inequality `offer_taken * price.numerator <= ask_given * price.denominator`; ask-not-taken `ask_given >= 0`; ada-only-deposited | `two_way_swap/utils.ak:563-591` (:584, :590, :569-577) | header:66-69; LIMITATIONS bullet 7 |
| `get_upper_bound` (Finite-only upper bound) | `two_way_swap/utils.ak:43-48` | header:70-74 (no upper-bound predicate, PAS-10) |
| price-positivity `>0` checks | `two_way_swap/utils.ak:291-313` — and I grepped: `valid_swap_output` (215-317) is called only at utils.ak:385 inside `beacon_destination_check` (322-396), itself called only from the beacon_script legs (two_way_swap.ak:247/296). The header's claim that the prices' only comparison-shaped use lives in the unmapped beacon path is **true**; in `valid_swap` prices appear only multiplicatively at :584 | header:82-85 |
| 1-min interval `expir % 60000 == 0` | `two_way_swap/utils.ak:256-262` (:260) | header:91-93; LIMITATIONS bullet 9 |
| SwapDatum 12 fields, all typed PolicyId/AssetName/Rational/Option — none PaymentKeyHash/Integer | `two_way_swap/types.ak:5-20`; `common/types.ak:11-14` (Rational) | header:78-87; LIMITATIONS bullet 10 |
| beacon_script publish/mint/withdraw legs + dapp_hash param | two_way_swap.ak:200-303 | header:24-32, 88-91; LIMITATIONS bullets 2, 11 |
| trace_if_false strings | throughout | header:75-76; LIMITATIONS bullet 12 (PAS-07) |

Expressible-subset audit (the strongest check for silent simplification): I enumerated every
predicate form evidenced on this surface — `SignedBy` (needs a PaymentKeyHash from datum or
const: the source's staking key hash is derived at runtime from the spent input's address,
two_way_swap.ak:27/33 + common/utils.ak:41-50, and SwapDatum has no key-hash field, so nothing
is reachable), `StartsAtOrAfter`/`StartsAfter` (lower bound; the source's spend legs check only
the upper bound), `ValuePaidToAtLeast`, `MintsExactlyOne`, `AuthoritySpent` (would fabricate a
quantity condition / a literal pin the source never states — has_beacon_script_minting_execution
at common/utils.ak:71-76 accepts any token name and any non-empty quantity),
`Redeemer.Sha256/Message`, `CountUnique` (N/A — no signer set). **The expressible subset of this
source on this surface is genuinely empty**; every spellable guard would fabricate a literal or
predicate. The four bare-accept dead branches are therefore the correct rendering, exactly the
accepted CU-113 whole-artifact situation and the CU-052/CU-092/CU-095 dead-branch situation.

Purpose: not swapped. Spending is the source's own `spend` validator purpose; the dropped
beacon_script alternative (whose mint leg would be the other expressible purpose) is disclosed
in header (lines 24-32) and LIMITATIONS with the alternative a reviewer could prefer named
(LIMITATIONS:41). This is the CU-050/CU-113 accepted pattern for dual-purpose sources.

Net acceptance relation (header:96-106): "strictly weaker on the spending subject" — verified
sound: all four arms add no constraint, so every source-accepted spend passes and
source-rejected spends (wrong price, no continuation output, no approval, no beacon execution,
missing/malformed datum) also pass; out-of-enum redeemers fail both (source: non-exhaustive
`when` errors; artifact: exhaustive case, no otherwise branch, PAS-06).

**Posture confirmation (PAS-19 closing clause).** The lane deferred posture to senior review
(header:43-44, LIMITATIONS:28). Confirmed fail-open: (i) no reject statement exists
(PAS-15(4)); (ii) no expressible guard exists for any leg (audit above); (iii) the only
spellable alternatives fabricate source-absent constraints; (iv) the accepted precedent chain —
CU-005 pilot r1 (Bid/Withdraw dead accepts), CU-052 r1 and CU-092 r1 (per the W3-r1 CU-095
review's verified record), CU-095 W3-r1 ACCEPT (RBurn dead accept, posture "confirmed by this
review"), CU-113 W3-r1 ACCEPT (whole artifact bare accept) — carries exactly this pattern.

## 2. Surface legality (class 2) — PASS

Forms used: `program N;` / `params Context` / `purpose spending` / `type A = (c0,…,c3);` /
`begin case Context.Redeemer of … end end.` — each sanctioned:

- Shell 2 of PAS-17 (params before purpose, no era clause) — style guide DO cites CU-019/CU-029/
  CU-041/CU-112; accepted W3 artifacts CU-050 (.pascard:101-107), CU-095 (:71-74), CU-113 use it.
- Enum type — PAS-04 (FC05 vault:13, FC06:14); CU-095:74.
- Exhaustive case, bare-colon labels, `begin…end` per branch — PAS-06, punctuation checked
  character-for-character against `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-27`
  (non-final `end;`, final bare `end`, case bare `end`, program `end.`): artifact:114-127 matches.
- Bare `accept` — PAS-07; dead-branch accepts per the precedents above.
- Header comment `(** … *)` with A1 fields — PAS-02 (FC05/FC06 form).
- `purpose spending` + case dispatch: 30+ campaign artifacts, incl. prior-wave CU-007/008/011/
  012/013/018/021/022 (W1) and CU-048 (W2, `.pascard:105-113`: same shell-2 + purpose spending +
  record + enum + case with a leading `Sell: begin accept end` dead branch).
- No era clause, no FC04 mint forms — the W4 minting-shell caveat (v3-pragma + FC04 forms) does
  not apply. No invented syntax, no cross-language leakage (no `when`/`expect`/Aiken forms), no
  pseudo-imports, no embedded UPLC (A7).

Route acceptance is *not* the legality test, but here it agrees: the artifact is route-register
throughout, and the style guide's parse-gate note says route-register artifacts are expected to
parse — which they do (§6).

## 3. Idiomaticity (class 3) — PASS, no findings

Reads like FC05-vault/CU-095: same clause order, same dispatch shape, same dead-branch idiom.
Program name `CardanoSwaps` derived from the unit slug in PascalCase (PAS-14; same convention as
CU-050 `ProjectedNftWhirlpool`, CU-095 `MeshNftMintingMachine`). Type name `SwapAction` follows
the `…Action` enum pattern (FC05 `RecoveryAction`). Constructor spellings preserved from the
source (types.ak:22-27). One `program` per file (PAS-01). No deviation from an accepted
precedent without justification.

## 4. Honesty (class 4) — PASS

Every auditable claim checked out; none overstated. Beyond the §1 table: sha256 pins match
(ran myself); the "runtime-derived staking key, SignedBy cannot reach it" claim verified
(find_input at two_way_swap.ak:27/49/91/157 + SwapDatum fields at types.ak:5-20); the
"MintsExactlyOne would fabricate a quantity condition" claim verified against
common/utils.ak:71-76; the beacon-path-only reachability of the price `>0` checks verified by
grep (§1); the net-acceptance relation verified (§1); the lane honestly disclosed that it did
NOT run the parse gate (LIMITATIONS:41, lane law) and disclosed its subject-selection and
form-choice uncertainties (LIMITATIONS:41). SOURCE.md's pascard section (purpose spending,
provenance verified) matches the artifact. No fabricated verification data: the VERIFICATION.md
pascard record reproduced exactly under my own run (§6).

## 5. License / provenance (class 5) — PASS

Artifact header carries all A1 fields, each checked: unit-id CU-056-cardano-swaps; corpus-row
CC-0056; repo fallen-icarus/cardano-swaps; commit 5657d09c2f85…; path
aiken/validators/two_way_swap.ak; source-sha256 f3e6965e… (verified); license Apache-2.0
(matches corpus row and SOURCE.md); purpose spending; base-commit 2c2700dd…; date 2026-09-28;
lane w4-cu-0056-pascard (matches the accepted W3 lane-id convention, cf. CU-050
`w3-cu-0050-pascard`, CU-095 `w3-cu-0095-pascard`); reviewer `queued` — correct for a round-1
artifact (never self-accept; PAS-21(1)). Apache-2.0 is permissive; no GPL/AGPL hygiene issue (A8).

## 6. Parse evidence (class 6) — PASS, reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.pascard
name: CardanoSwaps
params: [Context]
body: [case]
$ echo $?
0
```

Exit 0, parsed-clean, first diagnostic line `name: CardanoSwaps` — **exactly** VERIFICATION.md's
pascard record (exit: 0, mechanical state: parsed-clean, diagnostic: name: CardanoSwaps). The
binary exists (symlink `→ ../../../default/src/pascard/pascard_main.exe`); no build was run and
none was needed. VERIFICATION.md also carries the four sibling-language records with the A5/A6
law stated; the pascard one is the record in scope here and it is genuine.

**A6 determination:** every form the artifact uses is authority-sanctioned (§2), and there is no
parse failure to reproduce — the route accepts and the clean parse is logged in VERIFICATION.md
and reproduced above. a6_confirmed = true. Per the verdict law, this ACCEPT is **plain
acceptance** (accepted-pending-route applies only when the route rejects).

## Checks run (all during this review)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match the ask's pins.
2. Read two_way_swap.ak (303 lines), two_way_swap/types.ak, common/utils.ak (approval/mint/
   stake helpers), two_way_swap/utils.ak (all 592 lines), common/types.ak — in full.
3. `grep -rn "valid_swap_output|beacon_destination_check"` over the pinned repo — reachability
   of the price-positivity checks confirmed beacon-path-only.
4. The ask's parse command — exit 0, output above.
5. Read the rubric, style guide `sections/pascard.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC05 vault canonical example.
6. Read precedents CU-050/CU-095/CU-113 `.pascard` in full; CU-048 shell spot-check; verdicts
   read from review dossiers w3-r1 (CU-095 ACCEPT a6 true; CU-113 ACCEPT a6 true; CU-050 REVISE,
   artifact clean) and w3-r2 (CU-050 ACCEPT).
7. `grep -l "purpose spending" … | xargs grep -l "case Context.Redeemer"` — 30+ campaign
   artifacts carry the arrangement, incl. prior-wave W1/W2 units.
8. Wave provenance: W4-selection.md:32-35 records CU-056's original `W2` tag and the justified
   slide to W4; W4-selection.md:67 lists it as selected.

## What I did NOT check

- The four sibling-language artifacts (.cabol/.abas/.karda/.clog) and their LIMITATIONS /
  VERIFICATION entries — out of scope for this per-artifact pascard review (their own r1
  dossiers exist in w4-r1). VERIFICATION.md's non-pascard command records were not re-run.
- The pascard route's *compiler* behavior beyond `parse` (no `check`/compile route exists for
  pascard at this pin per the ask's route note; no build was run, per the ask's law).
- No dune build / make was run at any point (ask's law); the existing binary was used as-is.
- Campaign ledgers (units.jsonl, coverage.jsonl, catalogue-map.jsonl, STATUS.md) were not read
  beyond the wave-selection documents named in the ask; no ledger was written.
- The one_way_swap validator and other repo files outside the pinned source path and its
  directly-cited lib dependencies — not policy-bearing for this artifact.

## Non-blocking observations (no revision requested)

1. Header:16-17 calls the shape "the CU-050/CU-095 dispatch arrangement". CU-050 carries no case
   dispatch (its redeemer is unconstrained, CU-041 precedent, CU-050:77-84); CU-095 is the
   dispatch precedent. The compound citation follows the campaign idiom (CU-095's accepted
   header uses the same idiom for CU-052/CU-092) and the substance is correct — CU-050 grounds
   the shell-2 spending shape, CU-095 the dispatch — but a reader may momentarily attribute a
   dispatch to CU-050.
2. SOURCE.md:5 reads "Category / wave: DeFi / exchange / W2" while SOURCE.md:14 records the W4
   selection. Both are grounded (the W2 is the corpus row's original wave tag; W4-selection.md:32
   documents the slide), and line 14 reconciles them explicitly. Readable but slightly confusing.
3. LIMITATIONS pascard bullet 6 cites "address equality (PAS-15(10))"; PAS-15(10) is the
   nominal-ledger-field-types gap — the nearest register for address access, same citation style
   as the header's own "no address … access (PAS-15(10)/(12))". Precision nit only.
