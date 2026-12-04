# REVISE — lane 53, round 3 — reviewer: gpt-6.1-sol

HEAD `a97cab631`; reviewed `936c7decc..a97cab631` (five commits), 2026-11-03. **R2-B1..B4 are closed. Three BLOCKING translation-fidelity findings remain.** Recording an expressible rejection check as a limitation does not satisfy CBL-28.

`T` is the takeover directory specified in the order; `P=T/codex/eq/fidelity-probes/r3g`. Unit paths below are relative to `examples/corpus-idiomatic/cardano-2026-08-29/`; “CU-NNN .cabol” identifies that unit's sole CABOL file. Source references are to pinned `cardano-foundation/cardano-templates/cbc86fc5d5a2/`. A = exit 0, `(program 1.1.0 (con unit ()))`; R = exit 6, `Evaluation error: Encountered error term`. Reported CABOL results hold at default and `-O 1`.

## BLOCKING

### R3-B1. CU-039 WITHDRAW can enforce the missing WithdrawDatum arity

**CU-039 .cabol:278**, `WHEN CONSTR 0 (WS-LOCK)`, accepts extra fields. Source `vault/onchain/aiken/validators/vault.ak:61` requires the typed, one-field WithdrawDatum.

`P/CU-039.withdraw-extra-field.arg` has an owner-signed, conserved reschedule, closed validity lower bound 100, and a continuation payload **Constr 0 [I 99, I 77]**. Source rejects the typed expectation; CABOL accepts. Removing I 77 gives `CU-039.withdraw-lock99-twin.arg`, accepted by CABOL and valid under the source legs.

The asserted impossibility in **CU-039 LIMITATIONS.md:27** and **.cabol:255** is false. The lock's being input-determined does not prevent rebuilding it:

``
cobol
MOVE FUNCTION LIST-DATA(WS-LOCK) TO PROBE-FIELDS
MOVE FUNCTION CONSTR-DATA(0, PROBE-FIELDS) TO PROBE-EXPECTED
CALL "data-equals"
    USING WS-INLINE-D PROBE-EXPECTED RETURNING WS-EQ
IF WS-EQ IS NOT EQUAL TO 1
    REJECT BECAUSE "EXACT SHAPE"
END-IF
```

The scratch-only `CU-039.shape-probe.cabol` compiles with the frozen compiler at both levels. It rejects the extra-field vector and accepts the twin at both levels. This is a real state-transition difference: the translation permits a continuation state the source refuses. Enforce the shape under rung (a); if a required check were truly unavailable, WITHDRAW should fail closed under rung (b), rather than record a weaker acceptance.

### R3-B2. Nullary redeemer arity is expressible; ignoring fields authorizes source-rejected transitions

Affected Aiken dispatch sites include **CU-005 .cabol:186/:195**, **CU-017 .cabol:177**, and **CU-039 .cabol:158/:167/:180**. Their source redeemers are typed enums: `auction.ak:32-36/:90`, `escrow.ak:29-33/:39`, and `vault.ak:20-24/:33`. The extra-field encodings do not inhabit those nullary constructors.

A concrete value-moving case is `P/CU-039.finalize-redeemer-extra.arg`: owner A signs, wait_time=100, lock_time=200, closed lower bound=301; the resolved vault input holds 2,000,000 lovelace and the output pays it to A. Redeemer is **Constr 1 [I 77]**. CABOL accepts the collection; the source's typed FINALIZE redeemer rejects. Its `finalize-redeemer-valid` twin uses Constr 1 [] and accepts.

Additional accepted malformed redeemers are recorded in `CU-005.{bid,end}-redeemer-extra.arg`, `CU-017.cancel-redeemer-extra.arg`, and `CU-039.{withdraw,cancel}-redeemer-extra.arg`. All their unchanged nullary twins accept.

**CABOL can construct an empty field list:** `FUNCTION LIST-DATA()` compiles. The scratch variant reads the redeemer tag, constructs `CONSTR-DATA(tag, empty-fields)`, and requires whole-Data equality. At both levels it rejects extra-field WITHDRAW, FINALIZE and CANCEL while preserving their valid twins.

The extra field need not change a numerical amount or bypass a signature to matter: it changes whether the source authorizes the spend at all. “No verdict turns on them” in CU-005 LIMITATIONS:28, CU-017 LIMITATIONS:25 and CU-039 LIMITATIONS:29 is therefore false as a translation relation. Apply the expressible check. I do **not** infer Scalus derived decoder rejection from its enum declaration alone; the accepted CU-018 malformed-redeemer probes remain source-decoder qualification cases, not additional proved source/CABOL mismatches.

### R3-B3. The typed-datum sweep stops at outer arity and misses malformed field types

**CU-017 .cabol:153-155/:280-285** leaves Initiation's Address and MValue opaque and reads only a positional pubkey credential. Source `escrow.ak:97` explicitly casts raw_input_datum to EscrowDatum; its field types at :16-25 include a typed Address and nested asset pairs.

Starting from the valid Initiation-cancel control, the following mutations are made consistently to the input inline datum and ScriptInfo datum:

- `CU-017.init-assets.arg`: initiator_assets becomes **I 77**, not MValue.
- `CU-017.init-address-tag.arg`: initiator Address constructor becomes **1**, retaining its original fields.
- `CU-017.init-address-extra.arg` and `init-credential-extra.arg`: append I 77 to the Address or its pubkey Credential.

All four accept at both levels; the source's typed expectation rejects. `CU-017.cancel-redeemer-valid.arg` is the unchanged accepting twin. The boundary fix closes the reported outer extra-field vector, but not complete typed datum shape.

A second instance is **CU-005 .cabol:176/:422**: ASSET-NAME stays opaque and END never checks that it is bytes. `CU-005.end-asset-name-integer.arg` replaces only asset_name with **I 77**, consistently in both datum locations. A valid sold settlement otherwise remains intact. CABOL accepts at both levels; source `auction.ak:28-29/:89` requires AuctionDatum.asset_name: ByteArray. The unchanged `CU-005.end-redeemer-valid.arg` twin accepts. END's payout logic not using the name does not remove the source's datum type requirement.

These are arbitrary legal inline Data encodings, not malformed ledger Address fields: the malformed Address is inside a datum. Validate the complete source-required shapes and field kinds; preserve variable-length bytes rather than imposing an unrelated fixed width.

## Reproduction commands and outputs

The Python evidence files contain complete argv, exit status, stdout and stderr. For individual replays, set T to the supplied takeover path:

```sh
P="$T/codex/eq/fidelity-probes/r3g"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
replay() {
  "$T/bin/heavy.sh" fidelity-r3-single "$PLUC" --costs-stdout --timeout 25 \
    "$P/$1.$2.uplc" --arg "$(cat "$P/$3.arg")"
}
replay CU-039 default CU-039.withdraw-extra-field
replay CU-039 default CU-039.finalize-redeemer-extra
replay CU-017 default CU-017.init-assets
replay CU-005 default CU-005.end-asset-name-integer
```

Each returns **exit 0 and unit**, where the source rejects. Replacing `default` with `o1` preserves each verdict:

| Vector | Default CPU/memory | O1 CPU/memory |
|---|---:|---:|
| withdraw-extra-field | 65297778 / 205022 | 128080449 / 464148 |
| finalize-redeemer-extra | 19540875 / 82971 | 61582021 / 242429 |
| init-assets | 38130985 / 140601 | 87826696 / 334366 |
| end-asset-name-integer | 80698704 / 274574 | 153018007 / 578354 |

For B1/B2, replacing artifact CU-039 with `CU-039.shape-probe` gives exit 6/error for the malformed vectors and exit 0/unit for their valid twins. This candidate is only a primitive/repair demonstration, not a submitted repository fix.

## Round-2 closure and defect-class sweep

Independently compiled CU-005/006/017/018/028/039 at both levels. All 12 artifacts are byte-identical to the author's corresponding final artifacts. Reran **every round-2 context file** for these units: root 126, auctions/ 55, escrow_vault/ 54, main/ 28; **263 files / 526 evaluations**, including duplicate copies.

| Round-2 finding | New result, both levels |
|---|---|
| R2-B1 CU-006 refund | Missing/invalid index, short, wrong-key and staked refunds reject. Exact enterprise refund and genuine first bid accept. The author's previously invalid bid-valid control now correctly rejects. |
| R2-B2 CU-005 first seller | First-short/last-paid rejects; first-paid/last-short accepts. Sold, unsold and both-paid controls accept. |
| R2-B3 CU-005 continuation shape | Wrong tag and extra field reject; valid first/second bids accept. |
| R2-B4 CU-018 raw datum equality | Wrong tag and extra field reject; ordinary and resolved-hashed-own-datum deposit controls accept. |

Only the intended round-2 fixes change replay verdicts. The new CU-017 outer extra-field sweep vector rejects and its twin accepts.

The following covers the author's four sweep columns plus remaining representative classes. A/A and R/R denote agreement inferred from source legs and evaluated CABOL; both CABOL levels agree.

| Restored arm | Sweep assessment and executed representative classes |
|---|---|
| CU-005 BID/END | Refund any-match, single continuation, first seller and continuation whole-Data fixes hold. Extra assets/other token name under the nominated policy A/A; wrong policy and wrong staking R/R. Remaining typed-input and nullary holes are B2/B3. |
| CU-006 BID | Indexed refund restored; short/misaddressed/staked R/R, exact refund A/A. Extra input/second unselected continuation A/A; missing indexed output R/R. Upper-bound closure cases replayed. Continuation derived FromData/Eq shape remains unestablished, as qualified in round 2. |
| CU-017 Initiation/Cancel | Exact-address input count/no output, signature and inline datum checks hold: different-stake input A/A, same-address output R/R. Outer arity fixed; nested typed fields and nullary redeemer remain B2/B3. ActiveEscrow remains fail closed. |
| CU-018 DEPOSIT/PAY/REFUND | Raw datum comparison fixed. Split same-payment-credential inputs and staked party outputs A/A; altered balance, missing/overpaying party outputs R/R. Extra assets A/A; large matching sums A/A. Scalus malformed-redeemer source behavior is unestablished. |
| CU-028 JOIN | Extra input, equivalent rational and extra assets A/A; missing/two continuations, wrong stake and unequal rational R/R. Continuation derived-decoder tag/arity remains unestablished; no new blocking conclusion from those cases. |
| CU-039 WITHDRAW/CANCEL | Full-address conservation, split outputs and owner signature legs hold; wrong stake/overpayment R/R. WITHDRAW hashed continuation R/R, CANCEL hashed continuation A/A. Closed lower 100 versus lock 99/100/101 gives A/R/R in both. Extra-field continuation and redeemer defects are B1/B2. |

## NONBLOCKING documentation findings

The requested net-relation/banner reconciliation is incomplete:

- **CU-005** .cabol:56 and LIMITATIONS:28 claim exactness contradicted by B2/B3.
- **CU-006** LIMITATIONS:43 still calls the cross-purpose relation “neither weaker nor stronger” based on rejecting source-valid minting. That establishes strengthening, not incomparability. .cabol:68/:260 and LIMITATIONS:40 still claim no token-key enumeration construct, already refuted in round 2. END's reject-all behavior itself remains safe.
- **CU-017** .cabol:59 and LIMITATIONS:25 overclaim exact Initiation-cancel; B2/B3 remain.
- **CU-018** the R2 raw-equality explanation is corrected. Exactness must remain qualified by unestablished Scalus decoder behavior; positional reads alone do not establish equivalence on malformed Data. LIMITATIONS:29 says the redeemer qualification is disclosed in the banner, but that banner has no such qualification.
- **CU-019/037/038** reject-all stronger relations match the executable arms. Their revised construction/membership explanations are improvements. CU-038 .cabol:143/:154 still contradicts its revised banner by claiming these checks have no attested constructs.
- **CU-039** .cabol:66 still says WITHDRAW/CANCEL match on datum-carrying invocations; the new paragraph at :252 and LIMITATIONS acknowledge a counterexample. Its known wider and narrower classes make the overall relation incomparable.
- **CU-046** LIMITATIONS:12-13 is corrected, but .cabol:132-139/:165/:240 retains the refuted non-Void weaker corner, reversed hashed-datum label and unsupported incomparability. Reuse the round-2 pinned-blueprint execution: I 77 accepted by both. Known composite-arm restrictions strengthen acceptance.
- **CU-204** LIMITATIONS:24 now says equal; .cabol:52 still says “neither weaker nor stronger.” Make both describe the same checked relation.

These prose findings are separate from the executable blockers above.

## Pins, protected paths and limits

`pins.json`: coverage retains **775 rows**; exactly **eight changed CABOL units** are re-pinned, exactly matching the changed .cabol paths. Only artifact_sha256, note and revision change; all eight hashes match. All **11 inspected source-header hashes** match their pinned bytes. `artifact-compare.json` confirms the 12 independent compilations match author artifacts. Frozen compiler MD5 remains `60e1b28137c6bdf405e25921385e8ca5`.

`git diff --name-only 936c7decc..a97cab631 -- src test '*.compact' '*midnight*' '*Midnight*' '*PHASE8*'` outputs nothing. The complete changed-path list contains only corpus CABOL, LIMITATIONS and coverage files; protected paths and compiler are unchanged.

Commands completed successfully through `T/bin/heavy.sh`: `python3 P/review3.py compile`, `python3 P/review3.py replay`, `python3 -B P/corners.py`, and `python3 -B P/finalize.py`. `python3 P/pins.py` passed. No broad repository gates were rerun; their author-reported results are not claimed as independent review runs.

Source verdicts here follow the pinned explicit checks and typed Aiken decoding; the original validators were not compiled or executed this round. Scalus derived decoder behavior remains unestablished. CU-005's imported vodka valid_before endpoint semantics and CU-018's missing Utils implementation retain the round-2 verification limits. Open-upper cases were replayed; lack of a pinned helper body is not evidence that they agree. No finite-open-lower-only difference is counted as a blocker. VALUE SPACES remains the binding deployment placeholder.

No repository files were written, no commits were made, and `git status --short` is empty. All launched processes completed; no reviewer background processes remain.
