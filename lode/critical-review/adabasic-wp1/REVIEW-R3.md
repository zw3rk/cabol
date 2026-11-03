# REVISE — HEAD c7a436bb7 — reviewer: gpt-6.1-sol

Independent translation-fidelity/compiler-correctness review of `ccd2708b8..c7a436bb7`. Previous B1–B3 and N1 are closed. One BLOCKING defect class remains in three newly executable arms: effective lower-bound normalization admits inputs rejected by the pinned sources. One NONBLOCKING restoration opportunity is proven below.

**Evidence.** Frozen HEAD compiler md5: `6571cbeee9b9d1bbcaa4464424fb4071`. Eight sampled units: CU-022, CU-057, CU-117, CU-138, CU-212, CU-021, CU-031, CU-136. Ran 144 fixed-pluc evaluations: 96 sampled paired evaluations, 38 previous-review vector replays, and 10 restoration evaluations. Ten inspected source-header hashes match the pinned originals (`source-hashes.json`). Source verdicts follow those originals; original-language compilers were not executed.

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P=$T/codex/eq/abaswp-probes/r3g
export TMPDIR="$P"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
"$T/bin/heavy.sh" abaswp-r3g-probes python3 -B "$P/probe.py"
"$T/bin/heavy.sh" abaswp-r3g-extra python3 -B "$P/extra.py"
"$T/bin/heavy.sh" abaswp-r3g-restore python3 -B "$P/restore.py"
```

All three commands exited 0. Individual JSON files preserve exact commands, stdout/stderr and return codes; `.arg` files preserve complete Data. ACCEPT below means rc 0 and `(program 1.1.0 (con unit ()))`; REJECT means rc 6 with evaluator failure. Three CABOL other-arm probes fail with `headList: empty list`; all remaining sampled/replayed rejections encounter an error term. These setup failures provide no positive policy evidence.

**BLOCKING B1 — raw-point source fences become effective-point fences.** Locations, relative to `examples/corpus-idiomatic/cardano-2026-08-29/`:

| File:line | Concrete input | HEAD result | Source result |
|---|---|---|---|
| `CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.abas:87` | Timeout tag 0; timeout 1000; open finite lower point 999; committer signed | ACCEPT; CPU 17035030 / memory 78611 | Reject: `HtlcValidator.scala:57-59` compares raw 999 against 1000 |
| `CU-057-fluidswaps/CU-057-fluidswaps.abas:108` | Cancel tag 1; deadline 1000; open finite lower point 1000; owner signed | ACCEPT; CPU 17030383 / memory 78701 | Reject: `swap.ak:59-60` requires raw `begin > deadline` |
| `CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas:159` | Refund tag 1; deadline 1000; open finite lower point 1000; buyer signed | ACCEPT; CPU 17361418 / memory 80312 | Reject: `index.pebble:80-81` requires raw `txEarliest > deadline` |

Signer A is `aa` repeated 28 bytes; other party B is `bb` repeated 28 bytes. Datums are respectively `Constr 0 [B A, B B, B (33×32), I 1000]`, `Constr 0 [B (31×32), B A, I 1000, B (32×33)]`, and `Constr 0 [I 1000, B A, B B, I 500]`, where repeated byte values are hexadecimal. Redeemers have empty payloads; upper bounds are positive infinity. CU-057/CU-212 source comparisons align their disclosed relocated parameters with these datum values.

Replay each result:

```sh
for u in CU-022 CU-057 CU-212; do
  "$PLUC" --costs-stdout --timeout 25 "$P/$u.abas.uplc" \
    --arg "$(cat "$P/$u.open-boundary.arg")"
done
```

The compiler reads an open point `t` as `t+1`; these sources read `t`. CU-022/CU-057 already disclose the discrepancy, which does not satisfy this review's explicit no-extra-accept criterion. CU-212's header `:58-63` is additionally inaccurate: destructuring `Finite` does not reject every open bound; it ignores closure and rejects this equality case. These probes concern well-formed open-bound contexts; they do not demonstrate an exploit through the ledger's usual closed-lower-bound construction. Preserve the sources' raw-point policy, gate unsupported closure classes, or fail closed; do not change the shared effective-bound contract silently.

**Previous findings closed.** All 38 CU-005/CU-031/CU-226 `.arg` vectors from round 2 were replayed on freshly compiled HEAD artifacts. CU-031 ExecuteTx, including the resolved wrong-payout vector, now rejects; owner-signed Withdraw still accepts. CU-005's unpaid/wrong-payout Settle vectors now reject. CU-226 declares only authentic outer tag 0 (`Withdraw`); invented Mint tag 2 and flattened nested action labels are gone. All its replayed vectors reject.

N1 is closed at `src/adabasic/adabasic_canonical_cli.ml:540`. The four old negative fixtures emit no command hint. Genuine RecoveryVault emits Claim and Cancel hints; replaying both with valid substituted flags exits 0. The single-validator Vesting hint also exits 0 (`*.plain.json`, `*.hint-*.json`).

**Eight-unit accepting-arm sample.** Closed-bound positive, unsigned, unknown-tag, other-arm and applicable early-bound probes passed. CU-212 additionally accepts Settle with both signatures and rejects one-signature Settle. Beyond B1, no omitted authorization leg was found: CU-117 Refund requires source signature (`contract.py:92-93`); CU-138 Refund requires contributor signature and its source-derived effective deadline fence (`Escrow.hs:214-215`); CU-021 Withdraw follows the sanctioned vodka helper fence plus owner signature; CU-031 Withdraw is the owner's sweep (`funds.ak:73-75`); CU-136 Refund requires contributor signature and refund-range containment (`Crowdfunding.hs:147-152`). Comparisons account for the sanctioned parameter relocations. CABOL evaluations used identical Data, without adapting placeholders or datum layouts; their differing results are not evidence of source equivalence.

CU-212's fold is correct: pinned `offchain/escrow.ts:12-17,45-47` maps AcceptTrade and Recover to the same `Constr 0 []`, selected by whether the datum parses as state. HEAD rejects tag 0 with valid, missing and malformed datums. No invented tag or newly accepting recovery route remains.

**NONBLOCKING N1 — CU-136 Collect can be restored.** Location: `CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas:120`, under the corpus prefix above. Source `Crowdfunding.hs:154-160` requires only owner signature and containment in `[Deadline, CollectionDeadline)`. Scratch `CU-136-restoration.abas` replaces that REJECT with `REQUIRE Ctx.ValidityEnd < CampaignDatum.CollectionDeadline` followed by ACCEPT, retaining the existing signature and lower fence. Frozen HEAD compiles it, rc 0. With datum `[A, 500, 1000, B]`, owner B signed, tag 0 and closed range `[500,999]`, HEAD corpus REJECTs; restoration ACCEPTs, CPU 20934466 / memory 96862. It also accepts `[500,1000)` and rejects lower 499, closed upper 1000 and missing signature. Exact commands/results are `CU-136-restoration.compile.json` and `*.restore-*.json`.

The register sanctions value/output probes (ABA-25), payload binds (ABA-12 amendment), upper fences (ABA-46), and exact mint (ABA-37). Blanket capability-denial comments are stale. ABA-46's remaining mixed-fence warning is also behind this compiled result. This does not establish that every fail-closed arm is restorable: CU-117 Claim still needs reference-input oracle-datum inspection; CU-212 AcceptTrade still needs own-reference/output correlation and an own-input count.

**Datum modules and compatibility.** `shapes.json` compares all 135 module records: nine additions, zero changed preexisting constructors/field names/tags/types. Four spot checks:

- `family_datums_data.ml:1068`: TwoPartyEscrowDatum preserves deadline then relocated buyer/seller/price, from `index.pebble:33-39`.
- `:1110`: VestingParams preserves six positions from `contract.py:17-22`; PosixTime remains integer Data. The fee-address PKH narrowing is supported by the pinned driver (`claim.py:41-43`).
- `:576`: FluidSwapDatum preserves consumed parameter order from `swap.ak:13-17`, explicitly omitting unused parameter 15.
- `:666`: IDState carries the disclosed relocated holder/authority hashes; original Active/Revoked are nullary. HEAD is reject-only.

The three relocated records are not literal original datum ABIs; they follow the existing ABA-24(3) models. No layout blocker was found under that convention. Existing Karda/CardaLog/CABOL/PasCard source and constructor shapes are unchanged. Correct the report's blanket by-name claim: Karda selects by name, but CABOL reads the module's primary constructor (`src/cps/datum_schema.ml:18`), preserved by append-only additions. No existing sibling example references the two formerly empty modules FluidSwapDatumV1/SignerDatumV1.

The spelling collisions remain honest refusals: CU-017 rc 1 E2204; CU-210 rc 1 E2218 `CancelWindowEnd`; CU-154 rc 1 E2218 `Owner`. CU-138's EscrowDatum is not silently substituted successfully for them. CU-006 still refuses E2288 for its optional bidder field.

**Tests/protected paths.** Reviewed `git diff ccd2708b8..c7a436bb7 -- test/`. The CU-146 Stop accept-to-reject pin at `test/adabasic/test_ep_m3_modules.ml:315` tracks the authorized fail-closed correction; it does not hide a failing implementation assertion. Module-resolution, Ping/Pong rejection and unknown-tag coverage remain. No other existing assertion was weakened. Protected-path diff below is empty:

```sh
git diff --numstat ccd2708b8..c7a436bb7 -- \
  'src/midnight*' test/golden/midnight 'examples/midnight*' \
  '*.compact' test/family/locked_fc01
```

No repository files were edited, no full test/build suite was rerun, and no commits were made. Reviewer artifacts are confined to P; all reviewer commands completed and no reviewer background processes remain.
