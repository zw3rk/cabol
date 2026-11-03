# REVISE — Lane 50, round 2

Reviewer: **gpt-6.1-sol**, independent compiler-correctness and translation-fidelity review.
Range: `3976833b0..ccd2708b8`, branch `family/adabasic-cli-routes-20261103`.

Three BLOCKING findings: CU-031 accepts an unproved ExecuteTx; CU-005 accepts an unpaid auction settlement; CU-226 invents a redeemer tag. These corpus units previously refused with E2204; this round makes them executable. Unchanged arm text does not make a newly executable policy violation pre-existing runtime behavior.

Round-1 B1 is closed. N1 is partly closed. N2/N4/N5 and DEBT-ABAS-1 are satisfactorily addressed. No weakened existing assertion or protected-path change was found.

## Evidence and commands

```sh
WT=/Users/angerman/Projects/zw3rk/cabol-adabasic-wp
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P=$T/codex/eq/abaswp-probes/r2g
H=$T/cost-run/l50-ccd2708b8/adabasic.exe
C=$T/cost-run/main-3b46a4858/cabol.exe
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
export TMPDIR="$P"
```

HEAD md5 verified: `6e46bbfebb9287a914a90e520b718c2e`. Original sources are the pinned local copies under `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/`. All 14 inspected source hashes match their headers (`source-hashes.json`).

The eight selected units plus CU-042/123 compiled successfully with H and C. The four remaining E2218 units refused with H. Exact compile commands/results are in `CU-*.compile.json`.

```sh
"$T/bin/heavy.sh" abaswp-r2g-probes python3 -B "$P/probe.py"
"$T/bin/heavy.sh" abaswp-r2g-extra python3 -B "$P/extra.py"
"$T/bin/heavy.sh" abaswp-r2g-repro python3 -B "$P/repro-author.py"
```

Result: **108 paired probes / 216 fixed-pluc evaluations**, plus **66 author-vector evaluations** reproducing verdicts and CPU/memory byte-for-byte. `vectors.json`, `extra-vectors.json` and individual JSON logs preserve results. Each invocation's exact Data is in its `.arg` file. Replay, for example:

```sh
"$PLUC" --costs-stdout --timeout 25 "$P/CU-031.abas.uplc" \
  --arg "$(cat "$P/CU-031.resolved-wrong-payout-tag0.arg")"
```

ACCEPT means rc 0 and `(program 1.1.0 (con unit ()))`. REJECT means rc 6 with `Evaluation error: Encountered error term`, except where another evaluator error is named. Source decisions below follow the pinned original checks; original-language compilers were not executed.

## BLOCKING

### B1. CU-031 ExecuteTx accepts without intent, payout or marker burn

Location: `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas:90` (ACCEPT :91; new tag declaration :75).

Original `simple-wallet/onchain/aiken/validators/funds.ak:35-38` requires exactly one INTENT_MARKER input and its inline PaymentIntent. Lines :62-70 additionally require marker burn, exact recipient payment and owner signature. Signature alone is insufficient.

Concrete Data: Owner A = `aa` repeated 28 bytes; datum `Constr 0 [B #A]`; redeemer `Constr 0 []`; signer A; lower 0; mint empty. `CU-031.resolved-wrong-payout-tag0.arg` includes a resolved own script input with 10,000,000 lovelace and pays it to unrelated C = `cc` repeated 28 bytes. No marked intent input or burn exists. The source rejects at :35-36. The simpler empty-input/empty-output vector also reproduces (`CU-031.mismatch-tag0.arg`).

| Artifact | Resolved-input result |
|---|---|
| HEAD AdaBasic | ACCEPT, CPU 11443464 / memory 53284 |
| MAIN CABOL | REJECT |
| Source | Reject: missing marked intent input |

F-W1-031a is an **AdaBasic translation defect**; CABOL is correct for this input. The header's :56-59 argument that Withdraw makes the whole accepted set equal is false: changing the redeemer changes the invocation. ABA-22 requires fail-closed when omitted legs would authorize unverified transitions. Preserve Withdraw separately; reject ExecuteTx unless its proof is enforceable.

### B2. CU-005 Settle accepts without asset delivery or seller payment

Location: `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas:50-58`; new Settle tag declaration :22.

Original `auction/onchain/aiken/validators/auction.ak:198` requires an asset-bearing output. With a bidder, :222-228 require a seller output, delivery to the highest bidder and seller payment at least the highest bid. AdaBasic retains only time and seller signature.

Concrete datum, where `×28` denotes exactly 28 repetitions of the byte:

```text
Constr 0 [B #aa×28, B #bb×28, I 500, I 1000, B #dd×28, B #4e465431]
```

Redeemer `Constr 2 []`, signer `aa×28`, lower 1001, outputs `[]` (`CU-005.mismatch-tag2.arg`). Source rejects at :198. `CU-005.resolved-wrong-payout-tag2.arg` adds a resolved own input and unrelated recipient output; asset delivery and seller payment remain absent.

| Artifact | Both concrete vectors |
|---|---|
| HEAD AdaBasic | ACCEPT, CPU 17985244 / memory 83538 |
| MAIN CABOL | ACCEPT, CPU 17729051 / memory 80612 |
| Source | Reject: missing asset delivery and seller payment |

Cross-language agreement does not establish fidelity. CABOL has the corresponding pre-existing defect at `.cabol:134-144` (NONBLOCKING here). AdaBasic's newly executable acceptance is BLOCKING. END renamed Settle correctly retains tag 2; omitted settlement policy is the problem.

### B3. CU-226 invents Mint tag 2 and flattens nested action tags

Location: `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.abas:150-160`, especially `TYPE Mint AS CONSTR 2 ()` at :158.

Original `onchain/lib/bifrost/types/peg-in.ak:35-40` defines mint as **outer Constr 0 [input_ref, new_peg_in_request]**, not Constr 2. CABOL documents this at `.cabol:39` and dispatches Constr 0 at :338. Original :113-117 defines withdrawal as **outer Constr 0 [config_ref_input_index, action_type]**. Close=0 and CompletePegIn=1 are nested ActionType tags (:74, :85), not outer redeemer tags. Original spending takes opaque Data and applies its withdrawal guard (`validators/bitcoin/peg-in.ak:499-518`).

The new comment explicitly assigns tag 2 to avoid a cross-purpose collision. ABA-12 sanctions explicit tags, not an invented ABI. PAS-18's enum-order rule is Pascal-specific; AdaBasic spells its tags explicitly and must preserve the chosen encoding explicitly.

Outer-tag, nested-action-skeleton and purpose probes reject on both artifacts (`CU-226.wire-*.json`). **No accepting path results from this change.** It is nonetheless BLOCKING under the requested “changed redeemer wire mapping” criterion. Preserve authentic structure, use an honest reject-only shell without invented action tags, or leave this unit refused.

## NONBLOCKING

### N1. Multi-validator hints still bypass envelope gating

Location: `src/adabasic/adabasic_canonical_cli.ml:538-543`. The new predicate gates lone-validator hints, but this path still maps names directly to commands. The new test's Claim/Open fixture itself demonstrates the remaining failure:

```sh
"$H" compile "$P/mixed.abas" -o "$P/mixed.uplc"
# rc 1; note: adabasic contract compile --validator Claim ...
"$H" contract compile --validator Claim "$P/mixed.abas" \
  -o "$P/mixed.uplc" --beneficiary-hex 11111111111111111111111111111111111111111111111111111111 \
  --deadline 100 --minimum 1
# rc 1: mixed.abas:8:1: [ABAS-A4G-FC05-ENVELOPE]
# FC05 validators must be ordered Claim then Cancel
```

Round-1 N1 is partly closed: independently probed `cancel_other` and `vesting_named` retain the old body refusal; `multi_other` says no contract route on both routes; output hints use working-directory filenames. Multi-validator commands still need the envelope predicate. The added mixed-file test pins the wrong hint; it does not weaken an existing assertion.

### N2. CABOL source-policy defects for the controller

These comparisons use identical Data on H and C. Mint is empty; hashes are 28 bytes. Full Data is preserved in the named `.arg` files.

| Defect / concrete input | HEAD AdaBasic | MAIN CABOL | Source |
|---|---|---|---|
| **CU-018 REFUND omits funding/output/refund checks**: datum `Constr 0 [B #aa×28, B #bb×28, I 100, I 10]`, tag 2, seller A signed, lower 0, outputs `[]` | REJECT | ACCEPT, CPU 18256339 / memory 78623 | Reject |
| **CU-039 WITHDRAW omits conservation and continuing-output lock checks**: datum `Constr 0 [B #aa×28, I 100, I 200]`, tag 0, A signed, lower 0, outputs `[]` | REJECT | ACCEPT, CPU 17853040 / memory 77178 | Reject |
| **CU-039 CANCEL omits conservation**: same datum/signers/time, tag 2, outputs `[]` | REJECT | ACCEPT, CPU 18149706 / memory 78380 | Reject |

Evidence: `CU-018.mismatch-tag2.*.json`, `CU-039.mismatch-tag{0,2}.*.json`. Resolved-own-input/wrong-payout variants give the same outcomes.

CU-018 source `EscrowValidator.scala:155-182` requires full funding, nonempty party outputs and exact buyer refund; CABOL `.cabol:153-154` keeps only seller signature. CU-039 source `vault.ak:46-67,86-95` requires conservation, plus WITHDRAW's stamp checks; CABOL `.cabol:140-141,160-161` keeps owner authorization alone. AdaBasic's disclosed reject-all posture is appropriate. Add CU-005's CABOL settlement defect from B2 to this backlog.

### N3. CU-031 Withdraw mismatch is an unconfigured CABOL placeholder

For `CU-031.mismatch-tag1.arg` (datum Owner A, tag 1, signer A), H ACCEPTs at CPU 11591797 / memory 53885; C REJECTs. Source `funds.ak:75` permits an owner-only sweep. AdaBasic correctly implements that leg under the disclosed owner relocation.

CABOL `.cabol:106` leaves `WS-OWNER VALUE SPACES`; :31-45 explicitly requires deployment substitution. Lines :161-162 check that placeholder, not datum Owner. Empty-byte, 28-space, 28-zero and A-plus-empty signers also reject in this frozen artifact (`CU-031.placeholder-*.json`). The reported unconfigured refusal reproduces. This is a deployment/configuration limitation, not evidence that source ExecuteTx should accept owner-only.

### N4. CU-062 selects different disclosed source halves

Source `payment-multi-validator.ak:14-46` has mint InitSubscripton/TerminateSubscription; :48-144 has spend Extend/MerchantWithdraw/Unsubscribe/SubscriberWithdraw. AdaBasic renders all four spending arms, rejected; CABOL renders the two minting arms. No AdaBasic arm was lost from its chosen spending scope.

Identical spending-tag 0/1/2/3 and minting-tag 0/1 contexts reject on both artifacts. CABOL mint tag 0 reports `Evaluation error: headList: empty list` for missing setup; this is not positive policy coverage. The author's harness changes purpose by language, so its paired rows do not establish equality on the same ledger invocation.

## Other requested checks

**Eight-unit sample:** CU-005, 018, 031, 039, 062, 181, 213 and 226 were checked against headers, pinned originals and CABOL ports. HEAD signed/unsigned probes covered every named arm and unknown-tag fallback. CU-005 tags 0/1 reject, tag 2 accepts signed/rejects unsigned; CU-031 tags 0/1 accept signed/reject unsigned. All sampled arms in CU-018/039/062/181/213/226 reject. B1/B2 explain the unsafe accepting results. No additional live invented datum field or policy value was found in these edits.

Positive vectors cannot exist for a reject-all artifact. Those units have rejection coverage, not accept-and-reject coverage; all-reject rows should not be described as positive evidence.

**CU-181 fold:** `.cabol:216-262` discloses model encodings: exercise and barrier observations both use model tag 2, with state selecting the leg. Folding their rejection preserves this model and reject-all posture. It is not the real Marlowe ABI: original `Types.hs:1118-1120` wraps InputContent in NormalInput and numbers IDeposit/IChoice/INotify 0/1/2. No new accepting Data or remapping relative to the declared model was found.

**CU-213 fold:** original `offchain/contracts.ts:217-229` encodes commit/edit/hatch at outer tag 0, carrying a list of indices/list of rectangles/no payload. State selects the method. HEAD rejected each corresponding shape. Folding these rejected classes preserves the source tag.

**E2218 refusals:** H returns E2218 at CU-008 `.abas:92:31` Oracle, CU-041 `:35:19` Owner, CU-204 `:72:34` Creator, CU-208 `:47:39` LockUntil. These are live source requirements: BettingValidator.scala :185-192 oracle signature/expiry; Aiken vesting.ak :33-36 owner clawback and lock_until; Helios vesting.hl :24 creator authorization; time-lock validator.hl :20-27 fence and owner authorization. CU-041/208 need Owner and LockUntil together. ConfigV1 is an escrow shape; VestingDatumV1 contains only beneficiary/deadline. Renaming fields cannot recover missing policy. Refusal is correct.

**CU-042/123:** commented REQUIREs at `.abas:99` / `:114` precede unconditional REJECTs at :100 / :118. Their source signature/time checks are real, but removing the guards opens no accepting path. Named and fallback arms reject on both artifacts. No live acceptance check was dropped. Existing comments equating mined datum decoding with the original source shape remain imprecise; these are reject-only sketches.

**Round-1 closure:** B1's `OCAML_COLOR` is now child-only (`test_adabasic_installed_api.ml:106-117`), with no parent putenv. Author `test-adabasic4.log:120-121` records 34 tests, OK; the report withdraws the packaging-gap diagnosis. N2: independently classified 836 survey rows / 418 pairs: 294 identical, 118 undoubling-only, 6 hints, zero rc flips or unexplained differences. This compares compilers on current sources, not old versus new corpus sources. N4 cites the correct ABA-27 lane-AD amendment. N5: all 66 sampled author result lines reproduce exactly, including CPU/memory. DEBT-ABAS-1 closes at `lode/DEBT.md:1004`, citing 330d13639f and the named retirement review, without code changes.

**Tests:** no existing assertion was weakened in `git diff 3976833b0..ccd2708b8 -- test/`. M3 strips exactly the new in-file Ping/Pong/Stop declarations before module-resolution testing; Ping/Pong rejection, Stop acceptance and unknown-tag rejection remain asserted. The three installed-interface digest changes match the actual files and additive exports.

**Protected paths:** the following command produced empty output:

```sh
git diff --numstat 3976833b0..ccd2708b8 -- \
  'src/midnight*' test/golden/midnight 'examples/midnight*' \
  '*.compact' test/family/locked_fc01
```

No repository files were edited, no build or test suite was run, and no commits were made. All reviewer probe files are under P; no reviewer background processes remain.
