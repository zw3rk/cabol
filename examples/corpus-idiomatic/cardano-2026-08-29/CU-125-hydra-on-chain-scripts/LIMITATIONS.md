# LIMITATIONS — CU-125-hydra-on-chain-scripts

Round 2. Each bullet is a source check the artifact does not carry, or a form that is available and unused. The diagnostic for every such bullet is a file under

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/cc0125/r2/`

cited below as `r2/…`. The compilers are the `bin2` binaries named in VERIFICATION.md. Round-1 probe names are not evidence for these bullets.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-125-hydra-on-chain-scripts.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-125-hydra-on-chain-scripts.abas:18:12 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-20-infile-type.abas (ABA-20).

## cardalog

The spending head binds the datum. Claim reads `datum_field_integer(D, 1, Deadline)` and `datum_field_bytes(D, 0, Head)`, then requires a finite raw upper payload `<=` that deadline. Recover requires a finite raw lower payload `>` that deadline. Both helpers ignore the closure flag (`.clog:51-53`). `claim_increment/2` and `recover_outputs/1` have no clauses, so a fence that holds still has no solution. `cardalog check` and `cardalog compile` of this file exit 0. Evaluating the compiled unit with pluc errors at the same site on both sides of both fences (`r2/clog-unit-pluc-log.txt`, `unit.clog.uplc:512:70`). The unit evaluation does not show the equality boundary.

The boundary is the two helper modules, which use the same helper heads and do not call the carriers (`r2/clog-fence-upper.clog`, `r2/clog-fence-lower.clog`). Check exit 0 (`r2/clog-fence-upper-check.out`, `r2/clog-fence-lower-check.out`). Compile exit 0, 8 and 7 substitutions (`r2/forms/clog-fence-upper-recompile.err`, `r2/forms/clog-fence-lower-recompile.err`); the recompiled bytes match the evaluated UPLC. Upper payload 100 accepts, including an open closure (`r2/upper-equal.out`, `r2/upper-open-equal.out`, `(program 1.1.0 (con unit ()))`). Upper payload 101 rejects, closed or open, at `clog-fence-upper.uplc:272` (`r2/upper-after.err`, `r2/upper-open-after.err`). A non-finite upper bound rejects at that same site (`r2/upper-nonfinite.err`), so non-finite and past-deadline are not separate UPLC sites. Lower payload 101 accepts (`r2/lower-after.out`). Lower payload 100 rejects, closed or open, at `clog-fence-lower.uplc:242` (`r2/lower-equal.err`, `r2/lower-open-equal.err`). A non-finite lower bound rejects at that same site (`r2/lower-nonfinite.err`).

- `tx_validity_end/2` checks (`r2/forms/clog-end-le-check.out`, check exit 0) and `tx_validity_strict_after/1` checks (`r2/forms/clog-strict-after-check.out`, check exit 0). They are effective-bound helpers. This artifact does not call them.
- No installed deposit or Commit schema is declared. `:- constructor` is refused (`r2/forms/clog-constructor-check.err`, CLOG-LC2-E-PARSE, unknown directive `:- constructor`). `datum_field_data/3` is not a relation (`r2/forms/clog-datum-field-data-check.err`, CLOG-E3008). Commits are not decoded. The deadline and the head id are readable; an earlier "deadline unreadable" claim does not describe this file.
- Tag-only dispatch does not enforce a nullary Claim or a Recover of exactly one integer. The upper fence probe accepts a Claim constructor that carries a field (`r2/upper-claim-field.out`, exit 0, unit). It also accepts an Increment wrapper with an extra field (`r2/upper-extra-wrapper.out`, exit 0, unit). Those accepts are the probe, not this unit: this unit's carriers still leave no solution.
- expect_increment_redeemer is the name `claim_increment/2`, which has no clause. The name is not the input scan, the redeemer-map lookup, the one-field wrapper, the three-field inner prefix, or the claimed output reference.
- only_own_deposit_spent is not applied. `own_script_hash/1` checks (`r2/forms/clog-own-hash-check.out`, check exit 0) and is not used. A hash with no credential walk does not state the source count.
- `recover_outputs/1` has no clause. `sha256/2` is not a relation (`r2/forms/clog-missing-sha-check.err`, CLOG-E3008). A list-sort goal does not parse (`r2/forms/clog-missing-sort-check.err`, CLOG-LC2-E-PARSE, invalid term `[`). Recover's integer is not read, so n is not a take count. The output prefix, the sorted commit bytes, and D05 are not computed.
- The trace codes are not emitted. Failure of this unit is an absent solution.

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-125-karda)

- Locked rewrite landed: spendingValidator host with the DepositDatumV1 datum-module import (the Hydra three-field datum carrier head_id/deadline/commits). The module is refused at the import: `karda check` exits 1 with the located `KARD-E2810 line 85 ... unknown datum module `DepositDatumV1`` (the recorded-gap note's first named need: no three-field Hydra datum module in the installed set). The recorded gap stays a gap; nothing is fabricated (no installed module is relabeled as Hydra's).
- Claim legs are stated as code up to the import refusal (finite upper bound via the datum deadline; head-token input scan shape with the claim input symbolic). Behind it ride: the datum itself, the Claim/Recover redeemer dispatch (constructor tags with the redeemer payload), the input-value and redeemer-map views (KARD-E2902 class), the payment-credential census, and the sort-concatenate-hash computation (sha256 is KARD-E2905 crypto; list.take/sort unsanctioned).
- Net acceptance: the checker refuses the module, so it admits nothing; the source rule is contract prose. No weaker surrogate.

## karda

Comment-only file under KRD-17 and KRD-25. `karda check` exits 1. Stdout is empty. Stderr is the line `karda vector: empty` (`r2/karda-check.err`). KRD-25 names that refusal KARD-E2400; this compiler printed the line with no code prefix. The artifact deploys nothing: it accepts no spend and rejects no spend. The source obligations are comments in the file, not code. 0b is the sanctioned rejection result of a typed policy (KRD-07, KRD-12, KRD-17). It is not used here. A typed spending policy that returns 0b does check for VestingDatumV1 (`r2/forms/karda-vesting-zero-check.out`, check exit 0). That ABI is not the Hydra datum, and it is not imported.

- No three-field Hydra datum module. DepositDatumV1 is refused (`r2/forms/karda-missing-datum-module-check.err`, KARD-E2810).
- No input-value view and no redeemer-map view (`r2/forms/karda-missing-inputs-check.err`, KARD-E2902: the declared TxInfo views are signatories, validity.from, validity.to, and the mint views).
- No payment-credential census, for the same missing inputs view.
- No sorted commit/output hash. `sha256` is not a function (`r2/forms/karda-missing-sha-check.err`, KARD-E2905). `sort` is not a function (`r2/forms/karda-missing-sort-check.err`, KARD-E2905). The spelling `bytes[ctx\`redeemer]` is refused as a byte view (`r2/forms/karda-missing-bytes-check.err`, KARD-E2801: expected a backtick view key). That is the bin2 diagnostic; it is not KARD-E2905.
- The q-surface `if` is not a function (`r2/forms/karda-missing-if-check.err`, KARD-E2905). That statement is about the q surface. KRD-15(4) `on Claim:` checks (`r2/forms/karda-on-case-check.out`, check exit 0). It does not supply this datum, the input view, or the hash, and it is not selected here.
- `scriptInfo` cannot be passed to `constrTag` (`r2/forms/karda-constr-tag-check.err`, KARD-E2905: the script info is a checked value, not data).
- Recover's n is field 0. `first`, `constrFields`, and `count` check on a data list (`r2/forms/karda-first-count-check.out`, check exit 0). That probe is raw `anyValidator` data, not a checked integer, not `list.take`, and not the hash. This comment-only file does not call them.
- Claim's nullary shape and Recover's one-integer shape are not decoded.
- before_deadline and after_deadline are not applied. The deadline is not a field of this artifact.
- The trace codes are not emitted.

## cabol

Claim runs. On the contexts in `r2/cabol-pluc-log.txt`, a source-shaped Claim accepts, and each carried rejection below fails on its own. Recover never accepts: after the carried checks, the arm rejects because the sorted commit hash is not computed. The artifact is therefore stronger than the source on Recover. pluc does not print the REJECT reason text. Isolation is one changed field and, where they differ, the UPLC site. Each reached REJECT statement aborts at an error term; its reason text is not emitted by the generated UPLC. The source traces D02 and then D01 on a non-finite upper bound, and D03 and then D04 on a non-finite lower bound. This program aborts at the first failed check and does not reproduce that trace sequence.

Evaluated accepts (`(program 1.1.0 (con unit ()))`, cpu 65232219, mem 235022): closed upper payload 100 (`r2/claim-accept.pluc.out`) and open upper payload 100 (`r2/claim-upper-open-equal.pluc.out`). The closure flag is not read. The accepting Increment has four inner fields, so the inner prefix is not tightened to three.

Evaluated Claim rejections, each a one-field change of that accept:

- Upper payload 101, closed or open: `unit.cabol.uplc:161` (`r2/claim-upper-after.pluc.err`, `r2/claim-upper-open-after.pluc.err`).
- Non-finite upper bound: `unit.cabol.uplc:993` (`r2/claim-upper-nonfinite.pluc.err`).
- No input holds quantity 1 of the head token, and quantity 2: both `unit.cabol.uplc:211` (`r2/claim-no-head-token.pluc.err`, `r2/claim-wrong-quantity.pluc.err`). The token operand is the literal `x"4879647261486561645632"` (`.cabol:148`).
- Claim constructor with a field: `unit.cabol.uplc:1059` (`r2/claim-with-field.pluc.err`).
- Increment outer constructor with a second field: `unit.cabol.uplc:411` (`r2/claim-extra-wrapper.pluc.err`).
- Claimed output reference differs: `unit.cabol.uplc:376` (`r2/claim-wrong-ref.pluc.err`).

Evaluated Recover rejections:

- Lower payload 101, one integer, own reference present, one payment credential: `unit.cabol.uplc:1272` (`r2/recover-then-hash.pluc.err`). The carried checks passed and the hash reject still fired.
- Lower payload 100, closed or open: `unit.cabol.uplc:1592` (`r2/recover-lower-equal.pluc.err`, `r2/recover-lower-open-equal.pluc.err`).
- Non-finite lower bound: `unit.cabol.uplc:1605` (`r2/recover-lower-nonfinite.pluc.err`).
- Recover with no field: `Evaluation error: headList: empty list` (`r2/recover-no-integer.pluc.err`). The constructor match fails before VALIDATE-RECOVER. There is no REJECT reason text in that output.
- Recover with a second field: `unit.cabol.uplc:1681` (`r2/recover-extra-field.pluc.err`).
- Recover whose field is bytes: `Type mismatch: unIData((B #00)) failed: expected I (integer), got major type 2 (bytestring)` (`r2/recover-bytes-field.pluc.err`).
- Two inputs with the same payment credential: `unit.cabol.uplc:1274` (`r2/recover-two-credentials.pluc.err`).
- Spent output reference absent from the inputs: `unit.cabol.uplc:1213` (`r2/recover-missing-own-ref.pluc.err`), before the census.

Not given a separate context, so not claimed as evaluated: a missing spend redeemer (D07), an Increment whose tag is not 0 (D08), and a head token that is absent from input 0 and present on a later input. The scan keeps the first quantity-exactly-1 input; that later-input context was not built.

- COMMITS stays opaque Data (`.cabol:94`). n is bound and is not a `list.take` count (`.cabol:303-306`).
- The output prefix is not serialised, the commits are not ordered, and the two hashes are not compared. D05 is not emitted. TX-OUTPUTS is declared (`.cabol:70`) and this file compiles (`r2/cabol-compile.err`, 153 substitutions). Unknown `nth-output-data` (`r2/forms/cabol-missing-nth-output-compile.err`, `Unknown function: nth-output-data`) is one refused spelling. It is not evidence that outputs are inaccessible.
- SORT is not a statement (`r2/forms/cabol-missing-sort-parse.err`, CABOL-SYNTAX-ERROR at `SORT COMMITS`). CONS-LIST parses and is not a mapped builtin (`r2/forms/cabol-missing-cons-list-compile.err`, `[BE-CODEGEN] Builtin CONS-LIST not yet mapped`). SERIALISE-DATA, APPEND-BYTESTRING, and SHA2-256 of byte-string working storage compile (`r2/forms/cabol-serialise-append-sha-compile.err`, exit 0, 48 substitutions, wrote an UPLC). They are not used as a substitute for the sorted commit hash. These are unimplemented computation and refused spellings, not a claim that no algorithm can express the hash.
- The census compares payment-credential Data (address field 0) with `data-equals` (`.cabol:279-298`). The stake credential (address field 1) is not compared. `own-script-hash` and `count-tx-inputs-at-script` are not the form that ran.
- I-DATA of a runtime integer is not used. On the earlier binary, every `Constr 1 [I n]` Recover context failed `Type mismatch: Expected integer constant` (`r2/idata-evidence/`). That evidence is the earlier binary only.
- D06 and the wrong quantity share one UPLC site. D01 and D02 are separate sites. D03 and D04 are separate sites. The source's traceIfFalse returns false after tracing (deposit.ak:224-231). Both outcomes reject the spend. pluc does not show the reason literal.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. Claim and Recover are expressed in full: Claim needs a finite upper bound not after the deadline and the head input (first input with exactly one head token) spent with an Increment redeemer that names this deposit (rows acc-claim-honest, acc-claim-head-token-quantity-two-skipped, acc-claim-three-field-increment-redeemer accept; rows rej-claim-after-deadline, rej-claim-no-head-redeemer, rej-claim-increment-claims-other-deposit, rej-claim-first-head-input-has-no-redeemer reject); Recover needs a finite lower bound after the deadline, the deposit as the only input at its payment credential, and the hash of the first n serialised outputs equal to the hash of the commits sorted by output reference (rows acc-recover-honest, acc-recover-commits-sorted-by-reference, acc-recover-duplicate-references-later-first, acc-recover-one-commit-two-outputs accept; rows rej-recover-at-deadline, rej-recover-second-deposit-with-stake-part, rej-recover-outputs-in-datum-order, rej-recover-output-differs reject); the else(_) { fail } arm is the SpendingScript cast (rows rej-purpose-minting, rej-purpose-rewarding reject). Battery r37-batteries/CU-125.json value-proves 53/53 rows at default and -O1 with the pinned pluc (19 accepts, 34 rejects, zero disclosed divergences).
- Disclosed out-of-battery corners (lane w3d3): commit transaction ids longer than 32 bytes (ledger-unreachable) are outside the OrderKey comparison; the selection sort runs in time quadratic in the number of commits against the source's n log n (the pinned pluc measures about 0.3 billion CPU units for two commits and about 0.5 billion for three, of the 10 billion per transaction), so a transaction recovering many commits can exhaust the execution budget where the source would not; the stdlib list.sort, reduce, take, output_reference.compare and pairs.get_first were read from aiken-lang/stdlib tag v2; a duplicated own out-ref (ledger-unreachable) takes the first match like list.find; the source's trace error codes have no reject-message channel here.
- (retired form, superseded w3d3) Lane l88 r27 (batch F1, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (bare accept admits late/boundless/unclaimed deposits and unstructured recoveries the source rejects); located refusal, no artifact ships
- (retired form, superseded w3d3) Claim honest guard DepositClaimedByHeadIncrementBeforeDeadline: before_deadline upper-bound fence (:170-175) spells as EndsBefore, plus head Increment redeemer claiming the own ref (:85-139) - no input/redeemer-map inspection form (PAS-15(6)/(10)) [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) Recover honest guard OnlyOwnDepositSpentAfterDeadlineWithMatchingHash: after_deadline (:177-182), only-own-deposit-spent (:160-168), commit-hash output match (:184-199) - Recover payload binds via constr (CU-022 precedent); the guard stays dropped on its fence and scan legs (after_deadline as EndsBefore needs a bound Integer; only-own-deposit-spent needs input scan [CAP:INPUT-ENUM]; commit-hash output match needs output scan [CAP:OUTPUT-SCAN])
- (retired form, superseded w3d3) Battery refs: CU-125.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-125.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)
- (retired form, superseded w3d3) Whole-policy gap under PAS-19. The file declares the three-field record and no signer. The body is empty: no fence and no accept. `pascard parse`, `pascard check`, and `pascard compile` each exit 1 with `[PASC-P5-E010] expected a type name` at `.pascard:44:12` (`r2/pascard-parse.err`, `r2/pascard-check.err`, `r2/pascard-compile.err`). Check also prints `fail:` and the path on stderr. The three routes were run separately and produced that same E010 line. With a List field present, this compiler does not also report the ByteArray field. The file is refused before a validator is checked, so it has no executed acceptance set. That is a route refusal, not an empty accept set of a checked program.
- (retired form, superseded w3d3) Canonical `ByteArray` is illegal. An empty body whose only illegal field is ByteArray reports PASC-P5-E005 and PASC-P5-E012 (`r2/forms/pascard-bytes-only-parse.err`). This file's diagnostic is only E010.
- (retired form, superseded w3d3) The canonical route has no `reject` statement (`r2/forms/pascard-canonical-reject-parse.err`, PASC-P5-E012). A newer locked route that spells `reject` parses, checks, and compiles exit 0 (`r2/forms/pascard-locked-reject-parse.out`, `pascard-locked-reject-check.out`, `pascard-locked-reject-compile.out`). That route is outside PAS-15(4). It is not used. Admitting it would be a register change.
- (retired form, superseded w3d3) A locked record of Bytes, Data, and list-of-Data parses and then fails the datum leg (`r2/re-pascard-locked-list-check.err`, PASC-EP-E008, the datum record holds values the legs cannot read). That is a different route from this file's canonical E010.
- (retired form, superseded w3d3) Recover in the source is constructor 1 with one integer. The canonical redeemer spelling in `r2/forms/pascard-upper-nofail.pascard` is the nullary enum `(Claim, Recover)`. That file reports PASC-P5-E019, wrong statement shape, on both arms (`r2/forms/pascard-upper-nofail-parse.err`) without a separate arity diagnostic for that read; the Recover arm reads `Context.Redeemer.IntField(0)`. This artifact leaves the redeemer undeclared.
- (retired form, superseded w3d3) before_deadline can be spelled `EndsAtOrBefore` when a PosixTime field exists (`r2/forms/pascard-fence-accept-parse.out`, parse exit 0). It is not in this file. A require here would be a guard the gap does not claim.
- (retired form, superseded w3d3) after_deadline is not applied, for the same reason.
- (retired form, superseded w3d3) expect_increment_redeemer is not applied. A loop is the wrong canonical statement shape (`r2/forms/pascard-missing-loop-parse.err`, PASC-P5-E012). There is no input or redeemer walk. [CAP:LOOPS] [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) only_own_deposit_spent is not applied.
- (retired form, superseded w3d3) recover_outputs is not applied. `Context.Tx.Sha256(Datum.deadline)` is not a requirement (`r2/forms/pascard-sha-datum-parse.err`, PASC-P5-E010 unknown canonical Context requirement).
- (retired form, superseded w3d3) The trace codes are not emitted.
- (retired form, superseded w3d3) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-125-hydra-on-chain-scripts: original never compiled (PASC-P5-E010 on BASE; header-documents this), so the verdict rule is vacuous — HEAD-only evaluation agrees with the documented accept-all-under-spending at default and -O1 (pinned pluc) on 9 contexts.
- (retired form, superseded w3d3) Lane 88 r19 (2026-11-22): the recorded-gap above is retired — gate r111 route sweep shows IMPROVE (the recorded parse-rejected prelock row now parses clean). Re-measured at HEAD: `pascard parse` exit 0 (name: HydraOnChainScripts), `pascard check` exit 0, compiles at default (BE-UPLC-STRUCT-W warnings only). The old E010-at-44:12 refusal described the retired route-register artifact; the enrolled rewrite carries no datum record (purpose-gated accept-all). r19 pinned-pluc probe (default and -O1): a spending context accepts, a minting-purpose context rejects at the SpendingScript cast. Coverage row re-recorded parsed-clean/accepted with artifact_sha256 re-pinned to the lane-88 r2 rewrite bytes.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (reject-all) stands, gapdemo PASS rows=5.
- Re-verified on the locked compiler (agent verify_CU-125.py, fails=0): Spend-redeemer map lookup + output serialise-hash unspellable; claim/recover source-ACCEPTs disclosed.
