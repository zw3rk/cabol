# VERDICT: REVISE — CU-055-cardano-options × adabasic (W4 round 1)

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; campaign
  base commit (surface pin) `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review
  round 1 (campaign plan T-21).
- repo HEAD at review time: `7d4a1a0eedadd3c476945d047f3411ad75abdfea`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch; git read-only).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas`
  sha256 `4b4b14c1e73f26dc01466522baf04f6894b5702e17c8715105d21ecfe9055a84` — **verified
  by my own `shasum -a 256` this session; matches the dispatch value.**
- a6_confirmed: **true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6). The single finding (F-1) is a two-token comment-text edit at
  artifact lines 54 and 107, both inside the apostrophe header before the route's first
  failure point (line 120, `TARGET PlutusV3`) and syntactically inert, so the
  confirmation carries over to the corrected bytes; the controller should re-gate the
  corrected bytes as usual.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this
  dossier. No campaign ledger, src/, test/, examples/ or locked-surface file was touched;
  the artifact was not modified; corpus code was never executed.

Rubric scored: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45` — computed
this session). Style authorities: `sections/adabasic.md` (rule ids ABA-01..ABA-24,
sha256 `a7f5bde4…`), the locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the guide's
pin), the FC00–FC07 canonical examples under `examples/family/contracts/`, and the Phase 8
authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
(sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`). Bias
control: the translator self-report was never requested or reconstructed; SOURCE.md and
LIMITATIONS.md were audited as claims, none credited as proof.

## Verdict header line

`CU-055-cardano-options adabasic W4-r1 REVISE a6_confirmed=true (one class-5 citation fix; qualifies for accepted-pending-route once applied and re-gated)`

## 0. Summary

A faithful, honest, precedent-shaped reject-all rendering of a four-validator Aiken
options file whose only spending endpoint (`options_script`) is rendered and whose whole
policy surface is inexpressible on the locked AdaBasic surface. Every policy-bearing
literal, branch, operator and state transition of the pinned file is either traceable in
the artifact's one faithful leg (the typed whole-sum datum decode `DIM`) or recorded with
accurate source line refs in the header comments and the LIMITATIONS adabasic section;
the net acceptance relation ("strictly stronger") is stated in both places as ABA-22
requires; the three non-spending validators are carried header-only with their purposes
correctly mapped, never re-headed as spending (the CU-050 convention). Provenance A1
block complete and correct; `reviewer: queued` is the right value for a round-1 artifact.
The parse gate reproduces byte-for-byte, and the locked fixture fails the identical way.

One class-5 finding blocks ACCEPT: the header cites the source's `OptionsDatum` sum as
`datums.ak:12-90` (twice); the pinned lib snapshot's `datums.ak` is 76 lines long and the
type spans **12-76** — the cited end line 90 does not exist in the file. The substance of
the claim (a two-variant sum `ProposalDatum | ActiveDatum` starting at line 12) is
accurate, and the sibling lanes' LIMITATIONS entries carry the correct `12-76`, so this
is a wrong-data slip in the header record, not an overstated fidelity claim (hence class
5, not class 4 — the W3-r1 CU-050 F-2 calibration). Two-token fix → ACCEPT.

## 1. Fidelity (blocking) — PASS

Source read in full (656 lines) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`;
sha256 verified by me: `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
(matches artifact header line 6, SOURCE.md line 9 and the dispatch value). Corpus code
never executed; the corpus tree was only read.

- **Four-validator file, one rendered, three recorded.** `options_script` (:33-226,
  SPENDING) is rendered as `VALIDATOR Options` + `SPENDING CONTEXT Ctx`. The other three
  validators are carried in the header with accurate content: `address_observer_script`
  (:238-293) — `RegisterAddressObserverScript` accepts only a Publish certificate
  registration (:241-247; verified `tx.Publish(CredentialRegistration(_)) -> True` at
  :244) and `ObserveAddressUpdate` requires a WithdrawFrom execution (:249-291;
  verified `tx.WithdrawFrom(_)` at :279); `active_beacon_script` (:316-521, MINTING only
  — both arms `expect … tx.Mint(...)` at :483/:507); `proposal_beacon_script`
  (:541-654) — `CreateCloseOrUpdateProposals` under Mint or WithdrawFrom (:608-612,
  verified the purpose match at :609-610), `BurnProposalBeacons` burn-only (:625-643,
  `v < 0` at :640), `RegisterProposalScript` Publish-only (:645-651, :648). Purposes
  mapped Publish→CERTIFYING, WithdrawFrom→REWARDING with the source's own "staking
  execution" prose acknowledged — the header's purpose token
  `spending/minting/rewarding/certifying (only the spending endpoint renders)` is the
  accurate union, honestly scoped. **Purpose never swapped**: the rendered validator is
  the source's spending endpoint; re-heading the others as spending would swap their
  purposes and the artifact refuses to (ABA-20; CU-050 precedent). Per the rubric's
  dual/multi-purpose rule I judged the recording, not the gap — the recording is accurate.
- **Redeemer dispatch.** The five `OptionsRedeemer` variants map one-to-one to `CASE`
  arms in source order (`CloseOrUpdateProposal`/`PurchaseContract`/`ExecuteContract`/
  `CloseExpiredContract`/`UpdatePaymentAddress`, artifact :133-159) plus `CASE ELSE`
  for explicit totality. Verified against `redeemers.ak:4-19` (lib snapshot): exactly
  these five variants, with the payload fields the header names
  (`PurchaseContract{desired_terms_index}` :10, `UpdatePaymentAddress{new_address,
  deposit_increase}` :19). The header's claim that this file's own dispatch ignores the
  payloads is true of the pinned bytes (`.PurchaseContract{..}` :83,
  `.UpdatePaymentAddress{..}` :188 — wildcard patterns); the payloads are consumed only
  in the delegated modules.
- **Per-arm policy legs — each arm's two legs recorded with accurate citations.**
  - CloseOrUpdateProposal: writer approval (:63-67 — `and {` :63,
    `staking_credential_approves` :66) plus the beacon-gated redeemers-map entry
    (`value.tokens` gate :69, `script_executed_with_redeemer` :71-78). Recorded in
    header :55-60 and CASE comment :134-139 (":63-79" — spans all policy legs; the
    `and`-block's closing brace at :80 alone is outside the cited range; immaterial).
  - PurchaseContract: `dict.get(redeemers, tx.Mint(active_beacon_policy_id)) ==
    Some(req_redeemer)` with `req_redeemer =
    PurchaseExecuteOrCloseExpired(proposal_beacon_policy_id)` (:99-108 — verified :99,
    :107). Recorded header :61-64, CASE comment :142-145.
  - ExecuteContract: the same entry (:135-143 — verified :135, :142). Recorded :65,
    comment :148.
  - CloseExpiredContract: writer approval plus the same entry gated on active beacons
    (:171-185 — verified :171, :177, :182). Recorded :66-68, comment :151-153.
  - UpdatePaymentAddress: writer approval plus `observer_script_executed` in the
    withdrawals dict (:209-222 — verified :209, :220). Recorded :69-72, comment :156-158.
  - Datum-variant errors per arm (:56-59, :93-97, :129-133, :163-167, :204-207) — all
    five verified at exactly those lines (`_ -> error @"UTxO is not a Proposal/Active
    UTxO"`); recorded in header :52-54 and the DIM comment :126-128.
- **The one faithful leg.** `DIM ContractDatum AS OptionsDatum = Ctx.Datum` (:130)
  mirrors the source's typed `datum: OptionsDatum` parameter — a datum that fails to
  decode rejects at the boundary in the source and at the DIM here (LD-A3/ABA-07). The
  variant discrimination inside the sum is correctly recorded as a gap (no construct;
  ABA-20; CU-050 precedent, whose W3-r1 review already adjudicated the same gap).
- **Lib claims verified against the pinned repo snapshot** (lib exists at
  `…/b69127fd6db0/aiken/lib/cardano-options/`): `staking_credential_approves`
  utils.ak:60-77 (exact; `None -> True` :68, `list.has(extra_signatories,skey)` :71,
  `dict.has_key(withdrawals,svh)` :75 — the header's three-clause summary is accurate,
  including "no staking credential approves trivially"); `script_executed_with_redeemer`
  utils.ak:126-141 (exact; Mint-or-WithdrawFrom purpose + redeemer equality :131-137);
  `observer_script_executed` utils.ak:145-150 (exact). The delegated bodies
  (`proposal_validation`, `purchase_execute_or_close_expired_validation`,
  `address_update_validation`) are disclosed as outside the pinned path and untranslated —
  true (the unit renders none of them).
- **No expressible leg left unrendered.** I checked every leg of the pinned file's own
  logic for spellability with the whole locked context (only `Ctx.Signers`,
  `Ctx.ValidityStart`, `Ctx.Datum` per LD-A3/ABA-08): the writer-approval credential is
  read from the spent input's own address (:52/:160/:200, verified) — there is no datum
  field naming it, so no `Ctx.Signers` membership exists to write (the header argues
  exactly this at :85-89, citing ABA-15/ABA-24(3) and the CU-050 declined re-typing);
  the redeemers-map, withdrawals-dict and minted/spent-value token inspections have no
  locked projection (ABA-08/ABA-20); no arm of this file performs any time comparison
  (expiration enforcement lives in the delegated modules — verified: the pinned file only
  *passes* `validity_range` through at :482/:604/:621), so ABA-21 is correctly not
  applied (LIMITATIONS records this). Boolean conjunction per arm has no locked operator
  (ABA-20). Reject-all per arm is therefore the correct ABA-22 rung-(b) posture.
- **No silent simplification.** Nothing accepts that the source would reject: every
  CASE arm terminates in an explicit `REJECT "…"` (ABA-05/ABA-06), and the artifact's
  acceptance set is empty. The net relation is stated in the header (:95-102: "strictly
  stronger — this artifact accepts no spends…") and in LIMITATIONS (:44: "net relation
  strictly stronger — the artifact accepts nothing the source accepts") — the ABA-22
  sentence, correctly derived, including the honest note that the source's
  no-staking-credential class (utils.ak:68 `None -> True`) approves trivially there and
  is subsumed by reject-all here.
- **Citation audit.** All 30+ pinned-file line citations in the artifact (header +
  body comments) were checked individually against the source and pin their content
  exactly — :33-226, :36-81, :83-109, :111-144, :146-186, :188-223, :238-293, :241-247,
  :249-291, :316-521, :319-498, :500-518, :541-654, :608-612, :625-643, :645-651, :52,
  :160, :200, :56-59, :93-97, :129-133, :163-167, :204-207, :63-67, :69, :99-108,
  :135-143, :171-185, :209-222. The lib citations redeemers.ak:4-19, utils.ak:60-77,
  utils.ak:126-141, utils.ak:145-150 pin exactly. **One citation fails the audit:
  `datums.ak:12-90` (twice) — see F-1 in §5.**

## 2. Surface legality (blocking) — PASS

Every form is sanctioned; nothing invented; no cross-language leakage. Complete
statement inventory of the artifact with its sanction:

- `'` apostrophe comments only — LD-A3 ("AdaBasic comments start with apostrophe or
  REM; the CABOL `*>` marker is rejected"), ABA-02/ABA-18. Byte scan this session:
  zero `*>`, zero `REM`, zero tabs, zero non-ASCII bytes.
- `CONTRACT FamilyCardanoOptions` … `END CONTRACT` — ABA-01, fixture :1/:15.
- `TARGET PlutusV3` (undotted, locked spelling) — ABA-03/LD-A3, fixture :2. This is
  the line the pre-lock route rejects (see §6) — expected locked-surface evidence, not
  a defect (A6). The FC00–FC07 examples' `TARGET Cardano.PlutusV3` is pre-lock and
  would be the DON'T here.
- `USES OptionsDatumV1` (one module per line) — ABA-03/LD-A3, fixture :3 pattern; the
  `<Type>V1` datum-module stand-in is the universal campaign convention (census this
  session over all 100 `.abas` artifacts: every unit uses one, e.g. accepted CU-017
  `EscrowDatumV1` :29, CU-047 `AskDatumV1` :49, CU-050 `HololockerStateV1` :126).
- `VALIDATOR Options` + indented `SPENDING CONTEXT Ctx` — ABA-04/LD-A3, fixture :5-6.
- `DIM ContractDatum AS OptionsDatum = Ctx.Datum` — ABA-07/LD-A3, fixture :7 pattern;
  the `AS` token is the module-minus-`V1` inner type, the spelling the W3-r1 CU-050
  review's F-1 established as normative (this artifact already has it right).
- `SELECT CASE REDEEMER` / `CASE <Constructor>` ×5 / `CASE ELSE` / `END SELECT` — the
  LD-A4 supplemental control-flow example verbatim in shape (verified directly in the
  Phase 8 HTML this session: `SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund
  REJECT "refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT`);
  ABA-12. CASE labels are the source's constructor names — CU-017/CU-010 precedent.
  Bare `REDEEMER` only; no redeemer binding or payload access (ABA-20 row 2).
- `REJECT "…"` with quoted messages, one per arm — ABA-06/LD-A4.
- `END VALIDATOR` — fixture :14.

No `WITH`, no `MATCH`/`WHEN`, no `REQUIRE … ELSE`, no numeric REJECT codes, no
`TRANSACTION_*`/value/crypto builtins, no loops, no `CONST`, no in-file type
declarations, no `MINTING/CERTIFYING/REWARDING CONTEXT` (the three non-spending
validators are header-only, not re-headed), no minting-shell FC04 forms (not a minting
artifact; the W4 wave note about v3-pragma-plus-mint-forms compositions does not
apply — no mint form appears). Route behavior was not used as the legality test (A3
judged by sanction per the dispatch).

## 3. Idiomaticity (quality) — PASS

Reads like the canonical house style: it is the CU-017 shape (the ABA-22 DO precedent,
r1 ACCEPT — per-arm `REJECT "<action> cannot be verified"` ladder + `CASE ELSE REJECT
"unsupported redeemer"`) composed with the CU-050 dual-validator header convention
(~117-line provenance/rationale block before `CONTRACT`, same as CU-050's ~123). Naming
per ABA-17: `Family<Unit><Phrase>` contract, one PascalCase validator name, `Ctx`,
PascalCase typed local (`ContractDatum`, fixture-shaped after `ClaimDatum`), CASE labels
in the source's PascalCase. Layout per ABA-18: four-space indent per level (validator
body at 4, SELECT at 4, CASE bodies at 8 — identical to accepted CU-017), one statement
per line, keywords uppercase, apostrophe rationale comments per leg stating the owed
policy with source line refs. Message strings follow the house "<leg> cannot be
verified" idiom. No non-idiomatic-but-legal construct found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, VERIFICATION.md and the LIMITATIONS adabasic
section against reality; also spot-audited the sibling-language sections' shared-source
claims where cheap:

- Both sha256 pins verified by my own `shasum -a 256` (artifact §header, source §1).
- SOURCE.md:29-33 — "Purpose (header): spending/minting/rewarding/certifying (only the
  spending endpoint renders)" matches artifact header line 8 verbatim; provenance fields
  match the corpus row and the pinned repo (repo/path/commit/sha256 all re-derived).
- LIMITATIONS adabasic bullets 1-11 each verified: only-spending-renders ✓ (artifact
  bytes); all five arms fail closed rung (b) ✓ (five REJECTs, no ACCEPT); net relation
  strictly stronger ✓ (empty acceptance set vs the source's conditional accepts);
  writer-approval inexpressibility with the no-nameable-key argument ✓ (verified the
  credential source is the spent input's address, not a datum field); redeemers-map /
  withdrawals / value-token gaps match ABA-08/ABA-20 rows ✓; variant discrimination gap
  ✓; no locked AND ✓ (ABA-20 row "Boolean AND/OR … Unattested"); payload unreadability
  beyond bare tags ✓ (source wildcard patterns); delegated-lib disclosure ✓ (lib exists
  at the commit, untranslated); `USES OptionsDatumV1` stand-in disclosure ✓ (CU-050's
  accepted wording); CASE-ELSE-for-totality "(CU-047 convention)" ✓ — verified CU-047
  `.abas:74` carries `CASE ELSE` with the same unreachability comment (:44).
- "No time-fence leg rendered and ABA-21 not applied: this file's own logic has no time
  comparison" ✓ — verified: no time comparison anywhere in the pinned file's own arms.
- VERIFICATION.md's adabasic entry (exit 1, `parse-rejected-route-prelock`, diagnostic
  `…abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`) reproduces exactly
  under my own run (§6). Not fabricated. Artifact line 120 is `TARGET PlutusV3`.
- The one inaccurate claim found (`datums.ak:12-90`, artifact :54/:107) is a citation
  slip whose substance (two-variant sum at datums.ak:12) is true — it is not an
  overstated fidelity claim, a missing limitation, or fake verification data, so it is
  not class-4; it is scored as class-5 wrong header data (F-1), following the W3-r1
  CU-050 F-2 calibration ("an inaccurate precedent citation in the unit record, not an
  overstated fidelity claim … folded into the REVISE rather than scored as class-4").
- Non-blocking observation for the controller's per-unit reconciliation (NOT a finding
  against this artifact): the LIMITATIONS **cabol** section (line 15) cites the
  automatic-approval arm as "utils.ak 67-69" while the **adabasic** records and my read
  place `None -> True` at utils.ak:68 within the 60-77 helper — both readings point at
  the same three-line clause; no policy judgment depends on the difference.

## 5. License / provenance (blocking) — ONE FINDING (F-1)

The A1 block (artifact :1-12) is complete and correct: unit-id CU-055-cardano-options,
corpus-row CC-0055, source-repo fallen-icarus/cardano-options, source-commit
b69127fd6db0bc48d49aa1f7ab278fc4095b68a8, source-path aiken/validators/cardano-options.ak,
source-sha256 0b8be876… (verified), license Apache-2.0 (matches the corpus row), purpose
token accurate and scoped, base-commit 2c2700dcc…, date 2026-09-28, lane
`w4-cu-0050`-pattern `w4-cu-0055-adabasic` (ABA-24(2) unit-based wave lane, matches the
w1/w2/w3/w4 census), `reviewer: queued` — correct for an artifact through no earlier
review round. Header keys are the campaign's uniform lowercase-dash form (verified
against accepted CU-017/CU-050 headers). No GPL/AGPL hygiene issue (Apache-2.0 row).

**F-1 (class 5, wrong header data): the header cites the source's `OptionsDatum` sum as
`datums.ak:12-90`; the actual range is `datums.ak:12-76`, and the cited end line 90 does
not exist — the file is 76 lines long.**

Evidence:

- Artifact :52-54 — "Every arm also discriminates the OptionsDatum sum (lib
  cardano-options/data/datums.ak:12-90, ProposalDatum | ActiveDatum)"; artifact :106-107
  — "names the source's own two-variant sum OptionsDatum (datums.ak:12-90)".
- Commands I ran against the pinned snapshot file
  `…/repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/lib/cardano-options/data/datums.ak`:
  `grep -n "pub type\|^}" …datums.ak` → `12:pub type OptionsDatum {` and `76:}` (the
  type's only closing brace); `wc -l` → `76`. Full read of lines 1-95: the file ends at
  line 76; `ProposalDatum` opens at :14, `ActiveDatum` at :45, closing `}` at :76.
- The claim's substance is accurate (two-variant sum starting at :12 — verified), which
  is why this is class 5 and not class 4; but the header record misstates where the sum
  lives by 14 nonexistent lines, and the unit's own sibling records carry the correct
  value (LIMITATIONS.md pascard section :36 "datums.ak:12-76", cardalog section :84
  "datums.ak:12-76"), so the campaign's record is internally inconsistent until fixed.

Correction for the revise lane (two tokens, comment text only):

```
artifact :54  ' datums.ak:12-90, ProposalDatum | ActiveDatum) and errors on the
           →  ' datums.ak:12-76, ProposalDatum | ActiveDatum) and errors on the
artifact :107 ' source's own two-variant sum OptionsDatum (datums.ak:12-90); the
           →  ' source's own two-variant sum OptionsDatum (datums.ak:12-76); the
```

Nothing else in the artifact changes.

## 6. Parse evidence (blocking) — PASS, reproduced

Command I ran (from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the
dispatch names):

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas
```

Output (verbatim): 
`examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`
exit code **1** — identical to VERIFICATION.md's adabasic entry (exit 1, mechanical
state `parse-rejected-route-prelock`, same first diagnostic line, same command route).
Artifact line 120 is `TARGET PlutusV3`, the locked-surface spelling — evidence, not a
defect (A6).

Corroboration that the rejection is the route's pre-lock state, not the artifact's
fault — the locked fixture fails the same way this session:
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1.

Caveat recorded: the binary I ran is the working tree's
`_build/install/default/bin/adabasic` at HEAD `7d4a1a0e` (symlink to
`src/adabasic/adabasic_main.exe`), not a rebuild at the base commit `2c2700dcc` (builds
are forbidden for this review); its diagnostic matches the logged baseline-pin run
byte-for-byte, so the recorded evidence stands.

A6 determination: **confirmed** — every statement form used is authority-sanctioned
(§2), the failure is reproduced and logged (VERIFICATION.md, §6), and the sole finding
(F-1) is apostrophe comment text at :54/:107, before the route's failure point at :120
and syntactically inert, so the confirmation carries to the corrected bytes (re-gate
anyway). The artifact must NOT be weakened to `Cardano.PlutusV3` to satisfy the route.

---

## Checks run this session

1. `shasum -a 256` on the artifact → `4b4b14c1…` (matches dispatch), the corpus source →
   `0b8be876…` (matches header/SOURCE.md/dispatch), the locked fixture → `964b9604…`
   (matches the style guide's pin), the rubric → `cf881b7a…`, the Phase 8 HTML →
   `454ed2ab…`, the style guide → `a7f5bde4…`, and the three companions.
2. Full read of `cardano-options.ak` (656 lines) and line-by-line check of all 30+
   pinned-file citations in the artifact; full reads of `utils.ak` (relevant ranges),
   `data/redeemers.ak` (1-25), `data/datums.ak` (1-95, plus the grep/wc pin of 12-76).
   Corpus code never executed.
3. Parse reproduction (exact exit + diagnostic) on the artifact, plus the same command
   on the locked fixture as route-state corroboration.
4. Census greps over the `.abas` corpus: `USES <X>V1` stand-in convention, lane ids,
   header key spellings; direct reads of accepted precedents CU-017 (:25-75), CU-047
   (CASE ELSE :44/:74), CU-050 (:100-141 + header :1-13).
5. Byte scan of the artifact: tabs / `*>` / `REM` / non-ASCII all zero.
6. Phase 8 authority HTML text-extracted and the LD-A3/LD-A4 sanctions (locked fixture
   text; `SELECT CASE REDEEMER`/`CASE ELSE`/`REJECT "…"` supplemental example) verified
   directly, not only via the style guide's quotation.
7. Prior-review calibration reads (consistency context only; findings and evidence here
   are independent): W3-r1 CU-050 adabasic REVIEW.md, W4-r1 CU-010 adabasic REVIEW.md.

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of scope
  for this per-artifact review; their LIMITATIONS sections were read only where a claim
  was testable against the shared source (one non-blocking observation in §4). The two
  sibling w4-r1 dossiers (cabol, cardalog) were empty at review time — no cross-language
  consistency verdict was taken from them.
- No `dune build` / `make` (forbidden); the existing `_build/install/default/bin/adabasic`
  binary was used as-is at HEAD, with the HEAD-vs-base caveat recorded in §6.
- Name resolution of `OptionsDatumV1` / `OptionsDatum` cannot be checked mechanically at
  this base (no schema products resolve; the route rejects at TARGET first) — judged by
  convention against the fixture and the campaign census.
- The W4 selection row (`waves/W4-selection.md`) was not read; the dispatch's row data
  was taken as given and its hash-relevant parts (repo, commit, path, sha256, license)
  verified myself.
- The corpus corpus-row file (CC-0055 row source beyond the dispatch's statement) was
  not independently opened; license Apache-2.0 was cross-checked only against SOURCE.md
  and the dispatch.
- SOURCE.md's "90/90 provenance_ok" census claim is not independently auditable from
  this dossier; only this unit's own hashes were verified.
- No commit, no branch switch, no writes outside this dossier.

## Verdict

**REVISE** — apply F-1 (replace `datums.ak:12-90` with `datums.ak:12-76` at artifact
lines 54 and 107; comment text only, nothing else changes). No class-1, class-2, class-3,
class-4 or class-6 findings. With the correction applied and the bytes re-gated, the
artifact qualifies for `accepted-pending-route` under A6 (a6_confirmed true). Per the
≤2-revise-rounds law, this goes to a fresh revise lane, not back to the author lane.
