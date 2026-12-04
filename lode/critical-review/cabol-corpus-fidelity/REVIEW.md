# REVISE — Lane 53 — reviewer: gpt-6.1-sol

HEAD `2933208cc`; reviewed `c456346e3..2933208cc`. Independent translation-fidelity review, 2026-11-03.

The reported mismatch fixes reproduce, but the lane still contains source-rejected acceptances, incorrect acceptance-relation documentation, and an unnecessarily rejected expressible subcase.

Paths below are relative to `examples/corpus-idiomatic/cardano-2026-08-29/` unless stated otherwise. `P` is the requested `T/codex/eq/fidelity-probes/r1g` directory. Every `.arg` and evaluation JSON named below is in P; JSON records the complete command, exit status and output. `A`, `B`, `H` mean bytes `aa`, `bb`, `dd`, respectively, repeated 28 times. ACCEPT = rc 0, `(program 1.1.0 (con unit ()))`; rejection probes return rc 6. Both default and `-O 1` reproduce every CABOL finding below.

## BLOCKING

### B1. CU-046 was incorrectly excluded: its timelocks still accept source-rejected ranges

Location: `CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.cabol:292` and `:298`.

Datum `Constr 0 [owner, Constr 0 []]`, Void redeemer, no signers:

| Probe | Owner / transaction range | HEAD default CPU / memory | Pinned source |
|---|---|---|---|
| `CU-046.before-open-equal.arg` | `Before(100)` / `[0,100)` | ACCEPT 17513849 / 76255 | REJECT |
| `CU-046.after-open-equal.arg` | `After(100)` / `(100,+inf)` | ACCEPT 15243651 / 69871 | REJECT |
| `CU-046.after-open-minus1.arg` | `After(100)` / `(99,+inf)` | ACCEPT 15243651 / 69871 | REJECT |

This is verified against the freezer's **own pinned compiled blueprint**, `SundaeSwap-finance/sundae-yield-v2/2c17e3005eab/contracts/freezer/plutus.json`, not merely the later aicone helper. `extra.py` strips its CBOR bytes wrapper and evaluates the original Flat program with V2 datum/redeemer/context arguments. All three return rc 6, `Evaluation error: Encountered error term`. Adjacent source-valid Before/After controls return unit, ruling out setup failure. The ordinary open-upper Before counterexample does not require an open lower bound.

The report's “safe-direction bound corners” exclusion is false; the artifact itself discloses these fail-open corners at lines 111–124. Disclosure does not satisfy this lane's no-weaker-acceptance requirement.

### B2. CU-204 CLAIM compares a different lower bound from Helios

Location: `CU-204-vesting/CU-204-vesting.cabol:135`.

`CU-204.claim-open-at-deadline.arg`: datum `Constr 0 [B #A, B #B, I 100]`, CLAIM `Constr 1 []`, signer B, range `(100,+inf)`. HEAD ACCEPTs, CPU 19383223 / memory 82349; O1 also ACCEPTs.

Pinned `vesting/contracts/vesting.hl:16,28` reads `tx.time_range.start` then requires `now > deadline`. Its vendored `vesting/src/helios.js:27327` extracts the raw finite lower endpoint, ignoring closure. Thus `100 > 100` is false. CABOL normalizes the open endpoint to 101. The closed-bound positive, early and wrong-signer controls behave correctly; this open-bound acceptance invalidates the report's unqualified exclusion. This counterexample uses a synthetic open lower bound; ordinary closed ledger lower bounds were checked separately.

### B3. CU-028 kept JOIN remains weaker; the empty placeholder does not make it reject-all

Location: `CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol:305`, `:314`, `:324`.

`CU-028.join-wrong-staking.arg`: old state `Constr 0 [B #A, None, I 1000, Rational(1,1)]`; JOIN; signer B. Own input carries 10 lovelace at `Address(Script(""), None)`. The sole output carries 20 and the correctly updated state at the **same payment credential with a different staking credential**. HEAD ACCEPTs, CPU 65404565 / memory 188866. Source `PricebetValidator.scala:65–69` filters by the entire own-input address, finds no continuation and rejects.

`CU-028.join-decoy-empty-hash.arg` supplies a real H-addressed own input worth 100, an unrelated empty-script-hash input worth 10, and only an empty-script-hash output worth 20. HEAD ACCEPTs, CPU 72084357 / memory 203194. Source finds no continuation for its actual own input and rejects. The probes validate the decoy pair.

These HEAD counterexamples use empty credentials and are not claimed to be ledger-reachable transactions. To isolate the underlying address defect, a **scratch-only deployment diagnostic** substitutes H for WS-OWN-HASH: the ordinary valid JOIN accepts, but the wrong-staking JOIN also accepts, CPU 66059261 / memory 188866. No repository placeholder was changed. The source's full-address requirement remains missing after instantiation.

Therefore the requested “no other kept arm accepts because a placeholder is empty” check fails for JOIN. TIMEOUT does not read either placeholder. WIN is now unconditional rejection and its fix is independent of WS-ORACLE-HASH, as required. Preserve the user's VALUE SPACES decision while addressing JOIN's accepted set.

### B4. LIMITATIONS still makes false acceptance-relation claims

- `CU-028-cardano-foundation-template-price-bet-sc/LIMITATIONS.md:16,18` claims remaining weaker acceptance on oracle-index selection and out-of-range indexes, and exactness on timestamp/rate checks. **Every WIN rejects**; WIN-BET and those guards were removed. There is no remaining accepted WIN indexed incorrectly, nor signature/timestamp/rate-exact WIN path. JOIN's address deviation is separate and real (B3). The same stale claims remain in `.cabol:140–153`.
- `CU-037-cardano-foundation-template-upgradable-p/LIMITATIONS.md:32` still states “UPDATE open-with-signature” and a net relation “weaker on UPDATE.” UPDATE now always rejects.
- `CU-038-cardano-foundation-template-upgradable-p/LIMITATIONS.md:25` still says “Upgrade is weaker than source on this leg.” Upgrade now always rejects; the later stronger-relation sentence contradicts this statement.

Replay `CU-028.mismatch-tag1`, `CU-037.mismatch-tag1`, and `CU-038.mismatch-tag1` against their new UPLC: rc 6, `Encountered error term`, at both settings. Recompute the net relation from the surviving accepted paths; distinguish historical omitted checks from current behavior. The other changed units' reject-all/stronger statements are consistent with their executable arms, apart from the unnecessary strengthening below.

### B5. CU-017 rejects a fully expressible Initiation/Cancel subcase

Location: `CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol:139–148`.

Pinned `escrow.ak:95–104` requires one input at the exact own address, no output there, its inline Initiation datum, and the initiator's signature. **This subcase has no repayment/value-arithmetic leg**; those belong to ActiveEscrow.

`init-cancel.cabol` demonstrates those complete checks using existing LINKAGE/OCCURS lists, `LENGTH OF`, indexed input selection, `data-constr-field-data`, `data-equals`, `EVALUATE MATCHING` and `VALIDATE SIGNATURE`. `init-cancel.valid.arg` has a real H-addressed input, authentic Address-shaped initiator A, an inline Initiation datum, A's signature and payment back to A. The scratch translation ACCEPTs (default CPU 34664912 / memory 122764; O1 76434726 / 285136); HEAD rejects. Unsigned, wrong signer, continuing output, second same-address input, missing own input and hashed datum all reject on the scratch translation at both settings.

The entire subcase is expressible, so CBL-28's default/highest rung (a) is available; rung (b)'s inexpressible-leg premise is absent. Preserve this subcase independently of any genuinely unsupported ActiveEscrow checks. This is blocking under the requested CBL-28 exception to the normal nonblocking treatment of stronger acceptance.

## NONBLOCKING

**N1. The report's general capability claim is obsolete.** The CABOL register explicitly sanctions value probes and arithmetic (CBL-31/32, lines 409–470), Data equality (CBL-41, lines 1603–1631; CBL-67), and list length/indexed arrays (CBL-62 and later LENGTH OF notes). No ASSERT OUTPUT is needed.

`surface.cabol` compiles with the frozen compiler at both settings and checks dynamic input/output lengths, `value-of-nth-output-asset`, `sum-output-value-of-asset`, multiplication and whole-Data equality. Its positive control ACCEPTs; independent length, quantity and unequal-Data controls reject. Corpus examples also contain these actual constructs: CU-044 `.cabol:625,685,784`; CU-056 `:362,377,475,489`; CU-157 `:405,410,430–451` (including `data-equals`); CU-225 `:490,582,613`. CU-028 JOIN itself provides executable value/output evidence.

Reassess missing legs individually: auction asset/payout quantities, escrow funding/refund amounts, factory marker/mint/datum reads, proxy continuation fields/new-owner signature, vault conservation components, and faucet quantities/datum equality have supported building blocks. This does not establish a complete faithful replacement for every arm: exact full-address selection, own identity and arbitrary value shapes need separate analysis. Only the complete CU-017 subcase is established as B5; the remaining re-expression opportunities are nonblocking.

## Requested verification

All ten units compiled old and new with the frozen compiler at default and O1: **40/40 successful compilations**. These 14 claimed mismatch vectors ACCEPT before and REJECT after at both settings:

| Unit | `mismatch-*.arg` suffixes |
|---|---|
| CU-005 | tag2 |
| CU-006 | tag1-finite, tag2 |
| CU-017 | tag0, tag1, tag2 |
| CU-018 | tag2 |
| CU-019 | tag0 |
| CU-028 | tag1 |
| CU-037 | tag1 |
| CU-038 | tag1 |
| CU-039 | tag0, tag2 |
| CU-207 | tag0 |

CU-039 FINALIZE remains ACCEPT for owner A, wait 100, lock 200, lower 301; unsigned and wrong signer reject. CU-028 TIMEOUT remains ACCEPT for owner A, deadline 1000, lower 1001 **with a real resolved own input**; unsigned and wrong signer reject. JOIN's shape-valid positive and signature negatives work under its placeholder/diagnostic configurations, subject to B3. Other changed arms are reject-only by design. Two unused CU-006 draft vectors (`tag1`, `tag1-signed`) already reject before the change with `headList: empty list`; they are not acceptance evidence.

Six exclusion spot-checks:

| Unit | Result against pinned policy |
|---|---|
| CU-021 | GUESS preimage-only and WITHDRAW strict time + owner signature confirmed; positive/hash/time/signature probes agree. |
| CU-046 | Signature leaf agrees; Before/After fail B1, including direct execution of the pinned source blueprint. |
| CU-047 | WithdrawOrUpdate owner-only confirmed at `ask.ak:91–93`; unsigned/wrong signer reject; Buy stays rejected. |
| CU-136 | Collect window + owner and Refund deadline + contributor confirmed at `Crowdfunding.hs:146–175`; positive/time/signature probes agree. |
| CU-162 | TreasuryWithdrawals unconditional accept confirmed at `ConstitutionSorted.hs:263`; ParameterChange and other tags reject. |
| CU-204 | Closed-bound controls agree; open-bound CLAIM fails B2. |

All 16 inspected row-pinned source SHA256 hashes match their headers (`source-hashes.json`). Coverage changes exactly ten CABOL rows, only `artifact_sha256`, `note` and `revision`; all ten hashes match HEAD bytes (`coverage-check.json`). The protected-path diff is empty:

```sh
git diff --numstat c456346e3..2933208cc -- \
  'src/midnight*' test/golden/midnight 'examples/midnight*' \
  '*.compact' test/family/locked_fc01
```

## Commands and limits

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/fidelity-probes/r1g"
C="$T/cost-run/main-c456346e3/cabol.exe"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
export TMPDIR="$P"
"$T/bin/heavy.sh" fidelity-r1g-probes python3 -B "$P/probe.py"
"$T/bin/heavy.sh" fidelity-r1g-extra python3 -B "$P/extra.py"
"$T/bin/heavy.sh" fidelity-r1g-surface-finish python3 -B "$P/surface.py"
"$T/bin/heavy.sh" fidelity-r1g-init-cancel-positive python3 -B "$P/init-cancel.py"
# Replay a finding; substitute .o1.uplc to check O1:
"$PLUC" --costs-stdout --timeout 25 "$P/CU-046.new.default.uplc" \
  --arg "$(cat "$P/CU-046.before-open-equal.arg")"
# => rc 0, unit; CPU 17513849 / memory 76255
```

Frozen compiler MD5: `60e1b28137c6bdf405e25921385e8ca5`. There are 214 unique evaluation logs and 58 successful compile logs. An exploratory whole CU-044 default compile exceeded its 60-second bound and was killed/reaped; no whole-CU-044 runtime claim is made. The capability conclusions use the successful focused probes and static corpus/register reads. No original-language compiler or broad test suite was run; only CU-046's already-pinned original blueprint was executed. Source verdicts elsewhere follow the pinned code.

No repository files were edited or commits made; `git status --short` remains empty. All launched processes completed or were killed and reaped by their timeout; no reviewer background processes remain.
