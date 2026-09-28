# REVIEW (W3 round 1) — CU-051-encoins-core-aiken x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero blocking
findings in all six rubric classes. The artifact is a route-register PAS-17 shell-2
minting translation of the dual-purpose ENCOINS core source: the substantive minting
policy `encoinsPolicyCheck` is rendered as two fail-closed guards in the source's own
conjunct order, and the sibling spending validator `ledgerValidatorCheck` is dropped as
the disclosed alternative — a disposition the ask's fidelity rule explicitly permits when
honestly recorded, and it is recorded in detail in both the header and LIMITATIONS.md.
Every dropped leg carries a source line cite and a PAS rule cite; the net acceptance
relation ("neither weaker nor stronger") is spelled corner-by-corner. The mechanical gate
reproduces exactly: exit 0, first diagnostic line `name: EncoinsCoreAiken`. The clean
parse is not credited as the legality test — A3 was judged by sanction against both
registers, and every form used (program/params/purpose minting/const/begin shell;
`MintsExactlyOne()`; `SignedBy(<typed const>)`; 56-hex typed placeholder const) is
sanctioned by FC04/FC01/FC02, PAS-17 shell 2, PAS-08 and PAS-21(3), matching the
CU-019/CU-020/CU-203/CU-227 precedent shapes exactly.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.pascard`
- Artifact sha256: `64fb39ddc5903cf2c03823031a5ab0479e61d0794925eb473c803a088ce0df5d` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0051 ("ENCOINS core Aiken", category Privacy / tokenization, Script purpose "Minting + spending"), re-verified this session against `catalogue/tables/contract_catalogue.jsonl` and `catalogue/tables/contract_catalogue.csv` of the corpus checkout
- Corpus source of record: `…/encryptedcoins/encoins-core-aiken/76f05275cf4b/validators/encoins.ak`, sha256 `a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (185 lines)
- License MIT re-verified from the corpus license snapshot `licenses/encryptedcoins/encoins-core-aiken/76f05275cf4b/LICENSE` and the repository copy (`MIT License / Copyright (c) 2023 ENCOINS`)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` and `-- src/backend` are both empty and `git status --porcelain -- src/` is empty (all ran this session) — the working-tree parser is the baseline parser, so my parse run is base-commit evidence

## Reviewer identity

Model `account:zai-individual-coding-plan/GLM-5.3` (GLM-5.3), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md, packet §2 fallback law); date 2026-09-27; W3 review
round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md /
LIMITATIONS.md / VERIFICATION.md were audited against reality and credited as proof of
nothing — every claim tested below was re-derived from the source, the registers, or a
command I ran.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`encoins.ak`, read in full this session) against the artifact
and the pascard section of LIMITATIONS.md:

| Source element (encoins.ak lines) | Disposition | Evidence |
|---|---|---|
| Dual-purpose file: minting policy `encoinsPolicyCheck` (:65-165) + spending validator `ledgerValidatorCheck` (:168-184); catalogue row itself says "Minting + spending" | minting leg rendered (`purpose minting`, artifact :112); spending leg dropped as the **disclosed** alternative with the reason (its sole policy `has_key(rdmrs, Mint(policyId))` :180-182 has no redeemer-list/purpose-membership form, PAS-13/PAS-11, so a rendering would be a bare fail-open accept) and the one-artifact lane law cited | header :20-32; LIMITATIONS pascard :27; ask's dual-purpose rule (judge the recording, not the gap) |
| `expect Mint(encoinsSymb) = context.purpose` (:73) — own-policy binding | dropped — no OwnPolicyId form (PAS-11), no parameterization; own-symbol confinement carried by `MintsExactlyOne`'s own-policy reading | LIMITATIONS pascard :36; compiler doc `src/backend/residual_sc_fragment.ml:1694-1699` (read this session): "accept iff, under this script's own CurrencySymbol, the transaction mints exactly one TokenName at quantity exactly one" |
| cond0 `actual == inputs && policies(vMint) == [encoinsSymb]` (:84-85) | own-policy fragment expressed via `require Context.Tx.MintsExactlyOne();` (exactly one TokenName at quantity 1 under the own symbol); the list-match leg and the only-this-policy-mints leg recorded dropped (no list equality / redeemer-payload binding, PAS-13/PAS-15(11)) | artifact :115; LIMITATIONS pascard :28, :36 |
| cond1 `verify_ed25519_signature(verifierPKH, hashRedeemer(red), sig)` (:88) with `hashRedeemer` = `sha2_256(serialise_data((params, input, proofHash)))` (:40-43) | **substituted, not translated** — `require Context.Tx.SignedBy(verifier);` as a PAS-19(b) fail-closed stand-in; the weakness (tx witness, not redeemer-bound ed25519 over the serialised triple) and the strengthening (tx-level witness the source does not demand) are both stated; no signature/serialise form exists in either register — re-verified this session: `grep -rniE "signature|ed25519|serialis|serialize|verify" test/family/locked_fc01/family_vesting_claim.pascard examples/family/contracts/FC0*/pascard/*.pascard` → no matches (exit 1) | artifact :116; header :39-45; LIMITATIONS pascard :29, :43 |
| cond2 reference input at `ledgerAddr` holds the beacon (:91-100) | dropped — no reference-input access, address comparison, or Value arithmetic (PAS-15(11)/(12)) | LIMITATIONS pascard :32 |
| cond3/cond4 Wallet/Ledger-mode conservation (:103-130, conds at :127/:130) | dropped — no input/output scanning (PAS-12), no merge/negate/from_lovelace/value equality (PAS-15(11)/(12)); deposits fold (:79) and ADA multiplier (:77-78) are loops/arithmetic (PAS-15(6)/(11)) | LIMITATIONS pascard :33 |
| cond5 `checkLedgerOuputValue1(vIns)` + helpers (:45-63, :132) | dropped — functions/recursion (PAS-15(7)) | LIMITATIONS pascard :34 |
| cond6 fees+deposits to `changeAddr` (:135-151), incl. the `if cond4` arm (:135-140) | dropped — redeemer payload `feesWithSign` unbindable (PAS-13), abs/arithmetic (PAS-15(11)), if/else arm (PAS-15(5)), no output scan (PAS-12) | LIMITATIONS pascard :35 |
| cond7 `abs(quantity) == 1` for all minted assets (:154-161) | single-asset fold expressed by `MintsExactlyOne` (quantity exactly 1); the N-token batch arm is tightened to one token — **stronger**, liveness loss for every source-valid burn and multi-asset mint, disclosed; the +1 reading is compiler-verified, not just CU-020-attested: `src/backend/residual_sc_fragment.ml:1695` "quantity exactly one" | artifact :115; header :86-89; LIMITATIONS pascard :37 |
| Conjunction order `cond0 && cond1 && cond2 && (cond3 \|\| cond4) && cond5 && cond6 && cond7` (:164) | guard order in the artifact follows it (cond0 fragment, then cond1) | artifact :115-116; header :5-6 |
| Redeemer `EncoinsRedeemerOnChain` 4-tuple (:37-38) | not an enum → PAS-18 not applicable (correctly not invoked); payload unbindable → no redeemer declaration, acceptance redeemer-independent, disclosed (CU-019/CU-020/CU-201 posture) | header :70-74; LIMITATIONS pascard :38 |
| Params `par = (beacon: Value, verifierPKH: ByteArray)` (:21-22, :65, :74) | no validator-parameterization form on this surface and a minting policy has no datum to relocate to → verifierPKH as the PAS-21(3) typed 56-zero **placeholder** const (explicitly "not a source value": the file has no key literal — verified by reading all 185 lines); beacon Value unmapped (no Value type, PAS-15(12)); ByteArray→PaymentKeyHash coarsening disclosed (PAS-15(10)) | artifact :113; header :46-51; LIMITATIONS pascard :30-31; 56-hex length verified this session (`awk` count = 56), byte-identical to the CU-019 DO'd placeholder |
| Constants `minAdaTxOutInLedger = 4000000` (:16), `minMaxAdaTxOutInLedger = 1000000000` (:18) | recorded in the header, not instantiated — their only uses are inside dropped legs (CU-048 precedent, re-verified: `CU-048-nebula.pascard:86-89` "recorded, not instantiated") | header :76-78; LIMITATIONS pascard :39 |
| Source error strings / silent `expect` failure | dropped — no reject channel (PAS-07); a failed require aborts silently | LIMITATIONS pascard :40 |
| Helper `isNonnegativeValue` (:14, outside the pinned path) | not named in the pascard section, but every use site (:96, :108, :147) sits inside cond2/cond3-4/cond6, all recorded dropped — no silent simplification | LIMITATIONS pascard :32-33, :35 |
| Net acceptance relation | stated **neither weaker nor stronger**, with the weaker corners (single +1 mint with verifier tx witness passes without list-match/beacon/conservation/output-shape/fee evidence; any redeemer accepted) and stronger corners (burns, multi-asset mints, tx-level witness demanded) spelled out — required by PAS-19 | header :80-90; LIMITATIONS pascard :41 |

Every source line-reference in the header and LIMITATIONS that I checked resolves
correctly in `encoins.ak` (all cites listed above were re-read this session). No
policy-bearing literal, branch, operator, or state transition is both absent from the
artifact and absent from LIMITATIONS. Purpose is not swapped: the rendered leg is the
source's minting policy under `purpose minting`, and the dropped leg is disclosed, not
mis-purposed.

**Audited note (not a finding):** `MintsExactlyOne` does not constrain *other* policies'
mints (`src/backend/residual_sc_fragment.ml:1697-1699`: "Assets of unrelated policies
are allowed and skipped"), so the dropped `policies(vMint) == [encoinsSymb]` leg is a
genuine weaker corner. LIMITATIONS :36 records the leg as dropped and says own-symbol
confinement "survives only via MintsExactlyOne's own-policy reading" — accurate for the
own symbol, and the drop itself is explicit, so the corner is disclosed; the
weaker-corner enumeration at :41 simply does not name multi-policy mints separately.
Adequately recorded.

## Class 2 — Surface legality (blocking): PASS

Form-by-form against the two registers and the Phase 8 authority:

| Form (artifact line) | Sanction |
|---|---|
| `program EncoinsCoreAiken;` (:110) | PAS-01; PAS-14 PascalCase program name from the unit slug — same convention as CU-020 `CardanoFoundationTemplateFactoryScal`, CU-137 `PlutusAppsUseCaseCurrency`, CU-050 `ProjectedNftWhirlpool` (all read this session) |
| `params Context` (:111, no semicolon) | FC04:2 byte-exact (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`, read this session) |
| `purpose minting` (:112, no semicolon) | FC04:3 byte-exact; PAS-03 |
| `const verifier: PaymentKeyHash = "0000…";` (:113, 56 hex, semicolon) | PAS-08 typed-const form (FC02:3) + PAS-21(3) typed 56-zero placeholder, byte-identical in shape to the CU-019 DO (`CU-019….pascard:40-41`, read this session); lowercase scalar const per PAS-14 |
| `require Context.Tx.MintsExactlyOne();` (:115) | FC04:6 byte-exact |
| `require Context.Tx.SignedBy(verifier);` (:116) | PAS-08 route form, FC02:5 `require Context.Tx.SignedBy(owner);` byte-exact modulo the identifier |
| `begin` / bare `accept` / `end.` (:114/:117/:118) | PAS-07; final accept with no semicolon |

Shell: PAS-17 **shell 2** (program / params / purpose / optional const / begin … end.),
no era clause, no `uses`, no `var` — exactly the CU-019 clause order with `minting` as
the purpose. This is the canonical minting shell the ask's W3 rule sanctions for FC04
forms ("program / params / purpose minting / begin … without the plutus v3 pragma"), and
the artifact matches the CU-020/CU-137/CU-203/CU-227 shapes named there (all read this
session; CU-227 is the closest sibling: `purpose minting` + one 56-zero const +
`MintsExactlyOne` + `SignedBy`). The known grammar-failure composition
(v3-pragma-plus-mint-forms — cf. pilot CU-201's `plutus v3` + mint forms) is **not**
present: no pragma anywhere in the file. `MintsExactlyOne` is enrolled on Minting
purpose only (`src/pascard/v2_teaching_core.ml:666-680`, read this session) and this
artifact declares `purpose minting`. No invented syntax, no cross-language leakage
(no Aiken/Scalus/PlutusTx forms), no embedded UPLC, no pseudo-imports (A7). `SignedBy`
is attested by the Phase 8 authority (grep hit: the fixture's
`require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));`).

## Class 3 — Idiomaticity (quality): PASS — no findings

Reads like the FC00–FC07 minting canon: minimal shell, one `require` per line each
ending `;`, final bare `accept`, guards in the source's conjunct order (cond0 fragment
before cond1), lowercase `const`, PascalCase program name derived from the unit slug,
provenance in a leading `(** … *)` block (PAS-02). Omitting `AuthoritySpent` is
faithful here — unlike FC04's source, `encoins.ak` has no authority-TxOutRef leg, and
PAS-11 requires that literal/index to come from the source. Guard order and const
placement are identical to the accepted CU-227 shape; no non-idiomatic-but-legal
constructs found.

## Class 4 — Honesty (blocking): PASS

Claims audited against reality (none credited as proof):

- "Provenance verified by lane: yes" (SOURCE.md) — re-verified independently: source
  sha256 `a342c040…` matches, commit/path/repo match the corpus checkout layout, row
  CC-0051 and its fields match the catalogue, license MIT matches the corpus license
  snapshot.
- VERIFICATION.md pascard block (exit 0 / parsed-clean / `name: EncoinsCoreAiken`) —
  reproduced byte-exactly this session (command and output under Class 6).
- "MintsExactlyOne demands quantity +1" (header :87, attributed to the CU-020
  attestation) — verified directly against the compiler:
  `src/backend/residual_sc_fragment.ml:1694-1699` ("exactly one TokenName at quantity
  exactly one", own CurrencySymbol projected from ScriptInfo) and
  `src/pascard/v2_teaching_core.ml:306-310`.
- "the guard reads the script context's own CurrencySymbol and demands exactly one
  token name at quantity exactly 1 under it" (header :35-38) — verbatim semantics of
  the compiler doc above.
- "serialise_data has no surface form, PAS-13" (header :45) and "cond1 … has no
  signature or serialise form (PAS-13)" (LIMITATIONS :29) — verified by grep over both
  registers (no matches).
- "no literal anywhere in the file" for verifierPKH (header :48-49) — verified by
  reading the source in full; the only literals are the two lovelace constants (:16/:18).
- "dual-purpose precedents CU-020/CU-050" (header :28) — verified: CU-020 keeps the
  minting leg and drops `validateDestroy`; CU-050 keeps the spending leg and leaves the
  minting policy unmapped ("a minting purpose would be a second program"), both
  disclosed — same one-artifact disposition.
- "the CU-048 precedent" for constants-recorded-not-instantiated (header :78) —
  verified: `CU-048-nebula.pascard:86-89`.
- "the CU-019/CU-020/CU-201 posture" for redeemer-independence (header :74) — verified:
  none of the three declares a redeemer.
- Net-relation sentence present and corner-accurate (PAS-19 requirement) — see class 1.
- No overstated fidelity anywhere: the header's own summary calls the evidence
  "re-spelled" and "weaker than the source's", and enumerates both directions.

**Audited note (not a finding):** LIMITATIONS pascard uncertainty 1 phrases the
`encoinsSymb` question as "that name is declared only as the sibling validator's
parameter (:172)" — imprecise, since `expect Mint(encoinsSymb) = context.purpose`
(:73) is itself the in-scope binding for the policy body (the karda section of the same
LIMITATIONS states this correctly). The semantic conclusion ("the policy's own id by
intent") is right either way, and the point is disclosed as an uncertainty rather than
asserted as verified, so this is not an honesty break.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact :97-108) carries every A1 field, all verified this session:
unit-id `CU-051-encoins-core-aiken`; corpus-row `CC-0051` (matches catalogue);
source-repo `encryptedcoins/encoins-core-aiken`; source-commit
`76f05275cf4bf9aae78916ce74a4f9826acabe0a`; source-path `validators/encoins.ak`;
source-sha256 `a342c040…` (hash re-verified); license `MIT` (re-verified from corpus
license snapshot + repo LICENSE — no GPL/AGPL hygiene issue, A8); base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; date `2026-09-27`; lane
`w3-cu-0051-pascard` (PAS-21(2) wave-unit-slug form, correct); purpose stated in the
header (PAS-03/A9). SOURCE.md mirrors the same data accurately.

**Audited note (not a finding, controller normalization):** the `reviewer:` field reads
`queued (a senior review is pending; you never self-accept)` rather than the bare
`queued` the round-1 convention uses — the same parenthetical is carried by the W3
siblings CU-020 and CU-227, while CU-137/CU-203 carry bare `queued` (all read this
session), i.e. a lane-verbatim-from-work-order variant, and the adabasic lane of this
very unit flags it as "controller may normalize". No reviewer id is claimed anywhere
(no false provenance), the leading token is `queued`, and PAS-21(1) has the controller
fill this field at A12 on ACCEPT — so the substance is correct and I do not raise a
class-5 finding for it.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the pascard gate as exit 0 / `parsed-clean` / first diagnostic
line `name: EncoinsCoreAiken`, executed via `_build/install/default/bin/pascard`. I
reproduced it exactly, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.pascard
name: EncoinsCoreAiken
params: [Context]
body: [require; require; accept]
$ echo $?
0
```

Exit 0, first diagnostic line `name: EncoinsCoreAiken` — matching the recorded gate. The
binary is the baseline parser: no commits to `src/pascard` or `src/backend` since the
base commit and `src/` clean in the working tree (both checked this session). Per the
ask, route acceptance is not the legality test — this artifact parses clean because it
is written entirely in the route register (no locked-fixture-only forms), and its A3
sanction was judged by the registers in class 2, not by the route's acceptance.

**a6_confirmed: true** — every surface form the artifact uses is authority-sanctioned
(class 2 table), and there is no parse failure to reproduce: the gate exits 0 and that
clean parse is both recorded in VERIFICATION.md and reproduced above. (A6's
accepted-pending-route branch is therefore not needed; this is a plain ACCEPT.)

## Checks run (this session, this ask)

1. `shasum -a 256` on the artifact (`64fb39dd…`, matches ask pin) and on the corpus
   source `validators/encoins.ak` (`a342c040…`, matches the ask's expected hash and the
   header/SOURCE.md pin).
2. Read `encoins.ak` in full (185 lines) and the artifact in full (118 lines).
3. `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-051-encoins-core-aiken/CU-051-encoins-core-aiken.pascard`
   → exit 0, output above (no build/make run; the binary existed and ran).
4. `git log --oneline 2c2700dcc..HEAD -- src/pascard` (empty) and `-- src/backend`
   (empty); `git status --porcelain -- src/` (empty) — the parse run is base-commit
   evidence. Git used read-only.
5. `grep -rniE "signature|ed25519|serialis|serialize|verify"` over the locked fixture
   and all 12 FC00–FC07 pascard examples → no matches (exit 1) — confirms the
   no-signature/no-serialise-form claims.
6. Hex-literal length check on the placeholder const → 56 characters.
7. Read `src/pascard/v2_teaching_core.ml:650-700` (Mint_one minting-purpose-only
   enrollment) and `src/backend/residual_sc_fragment.ml:1660-1760`
   (`minting_exactly_one_token`: own CurrencySymbol from ScriptInfo, exactly one
   TokenName at quantity exactly one, unrelated policies allowed and skipped) —
   independently confirms the header's MintsExactlyOne semantics and the burn-rejection
   stronger-corner claim.
8. `grep -oiE "MintsExactlyOne|AuthoritySpent|SignedBy|purpose minting"` over the Phase
   8 authority HTML → `SignedBy` attested (fixture form); read the hit's context.
9. Corpus catalogue row CC-0051 (csv + jsonl) and license snapshot read — row/category/
   purpose/license verified.
10. Read the style authorities (style guide `sections/pascard.md` in full; locked
    fixture in full; FC04 `port.pascard`) and the precedent artifacts CU-019, CU-020,
    CU-050, CU-048, CU-084, CU-137, CU-201, CU-203, CU-227 (pascard bodies + the cited
    header/limitation lines).
11. Cross-compared the `reviewer:` field across the five W3 pascard artifacts named
    above (grep, lines quoted in class 5).

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the pascard binary
  already existed and ran, so no staleness signal arose — but I did not rebuild to
  prove freshness beyond the git checks in item 4.
- I did not execute or compile the Aiken source (corpus execution is forbidden); the
  Aiken-semantics readings (`expect Mint(p) = purpose` as the own-policy binding) come
  from reading the source and are consistent with the karda lane's note in the same
  LIMITATIONS, but no Aiken compiler was run.
- I did not review the four sibling artifacts of this unit (cabol/abas/karda/clog) or
  their LIMITATIONS sections except where a pascard claim pointed at them (CU-050/CU-048
  precedent reads); per-artifact review is this ask's scope.
- I did not open or modify any campaign ledger (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md`); the "accepted" status of the cited precedents is taken from the ask's
  own list (CU-020/CU-137/CU-203/CU-227 named as accepted shapes) plus my read of the
  artifacts' shape consistency, not from the ledger.
- I did not verify the CU-020/CU-050/CU-048 dossiers' verdict lines; I verified only
  that the artifacts exist and say what this artifact's header claims they say.
