# VERDICT: ACCEPT — CU-055-cardano-options × adabasic (W4 round 2, FINAL)

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; campaign
  base commit (surface pin) `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review
  round 2, the second and final revise round (campaign plan T-21/L-5).
- repo HEAD at review time: `0b4ac8eebe3dcb78d9a597286bd27727d044e23d`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch; git read-only).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas`
  sha256 `2ea9eaa63764e82d4ad0931940230474f87fe5805c9ea78fbd93c1c89e50f39f` — **verified
  by my own `shasum -a 256` this session; matches the dispatch value.** The bytes are
  committed unmodified in the working tree at `2059ebb15` (verified: `git status` clean
  for the unit; `git log --follow` shows the artifact last touched by `2059ebb15`, the
  W4 revise-round commit).
- round-1 context: `reviews/w4-r1/CU-055-cardano-options-adabasic/REVIEW.md` (verdict
  REVISE, one class-5 finding F-1). Read in full; its correction verified below (§0)
  before the fresh scoring. The round-1 verdict carried no weight here: every class was
  re-derived from the current bytes and the pinned source this session.
- a6_confirmed: **true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) and the route parse failure is reproduced by me on the
  current (corrected) bytes and logged in VERIFICATION.md (§6).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this
  dossier. No campaign ledger, src/, test/, examples/ or locked-surface file was touched;
  the artifact was not modified; corpus code was never executed (the corpus tree was
  only read).

Rubric scored: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45` — computed
this session). Style authorities: `sections/adabasic.md` (rule ids ABA-01..ABA-24,
sha256 `a7f5bde4b12f68a18bf2737fea932bd9ec1062a8f77d0e9c80466fd2bfefba59` — computed
this session), the locked fixture `test/family/locked_fc01/family_vesting_claim.abas`
(sha256 re-verified this session: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
matches the guide's pin), the FC00–FC07 canonical examples under
`examples/family/contracts/`, and the Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
(sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` — computed
this session; LD-A3/LD-A4 text extracted and read directly, §2). Bias control: the
translator's and reviser's self-reports are not in the repo and were never requested or
reconstructed; SOURCE.md and LIMITATIONS.md are controller-assembled and were audited as
claims, none credited as proof.

## Verdict header line

`CU-055-cardano-options adabasic W4-r2 ACCEPT (accepted-pending-route, a6_confirmed=true) — zero findings in all six classes; FINAL at this round`

## 0. Round-1 corrections — verification on the current bytes

Round 1 returned exactly one finding (F-1, class 5: header cited the source's
`OptionsDatum` sum as `datums.ak:12-90`; the file is 76 lines and the sum spans 12-76)
with a two-token correction. Command I ran:

```
git diff 7d4a1a0ee 2059ebb15 -- examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/
```

- **F-1 — applied-exactly.** The `.abas` diff contains exactly two changed lines, each a
  single token replacement `datums.ak:12-90` → `datums.ak:12-76`: the header datum-sum
  sentence (current artifact :53, `' datums.ak:12-76, ProposalDatum | ActiveDatum) and
  errors on the`) and the schema note (current :107, `' source's own two-variant sum
  OptionsDatum (datums.ak:12-76); the`). Nothing else in the `.abas` changed. I verified
  the corrected value against the pinned lib snapshot myself this session:
  `aiken/lib/cardano-options/data/datums.ak` has `pub type OptionsDatum {` at :12,
  `ProposalDatum` at :14, `ActiveDatum` at :45, the type's closing `}` at :76, `wc -l`
  → 76 — the citation now pins exactly. Immaterial note: round-1's instruction cited the
  first site as "artifact :54"; the diff hunk `@@ -50,7 +50,7 @@` shows the changed line
  is the 4th line of the hunk, i.e. :53 in both the old and new file (round-1's own
  line-number slip, not a deviation in the applied edit — the instruction was by
  content, and both intended sites carry the correction).
- The same commit's other unit-directory changes are the **cabol lane's** round-1
  corrections (`.cabol` purpose token + comment trim, LIMITATIONS cabol uncertainties,
  SOURCE.md cabol purpose) plus a `(re-gated post w4-r1-revise 2026-09-28)` annotation
  on the cabol and adabasic VERIFICATION entries — different dossier's findings;
  out of scope here, and the adabasic annotation matches my own re-run (§6).

The revision introduced no new defects in this artifact: the only `.abas` delta is the
two corrected comment tokens, and the corrected claim is now accurate.

## 1. Fidelity (blocking) — PASS

Source read in full (656 lines) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`;
sha256 verified by me: `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
(matches the dispatch, the artifact header :6 and SOURCE.md :9). Corpus code never
executed; the corpus tree was only read.

- **Four-validator file, one rendered, three recorded.** `options_script`
  (:33-226, SPENDING — every arm destructures `tx.Spend(…)` at :48/:90/:126/:156/:196)
  is rendered as `VALIDATOR Options` + `SPENDING CONTEXT Ctx`. The other three
  validators are carried in the header with content I verified line-by-line:
  `address_observer_script` (:238-293) — `RegisterAddressObserverScript` accepts only a
  Publish certificate registration (:241-247; `ScriptContext(_,
  tx.Publish(CredentialRegistration(_))) -> True` at :244, `_ -> error` at :245) and
  `ObserveAddressUpdate` requires a WithdrawFrom execution (:249-291; `tx.WithdrawFrom(_)`
  at :279), delegating to `address_update_validation.valid_address_update` (:283);
  `active_beacon_script` (:316-521), MINTING only — both arms `expect … tx.Mint(…)` at
  :483/:507; `proposal_beacon_script` (:541-654) — `CreateCloseOrUpdateProposals` under
  Mint or WithdrawFrom (:608-612; `tx.Mint(…)` :609, `tx.WithdrawFrom(…)` :610,
  delegation at :615), `BurnProposalBeacons` burn-only (:625-643; `tx.Mint` only :632,
  `v < 0` :640), `RegisterProposalScript` Publish-only (:645-651; :648). Purposes mapped
  Publish→CERTIFYING, WithdrawFrom→REWARDING; the header's purpose token
  `spending/minting/rewarding/certifying (only the spending endpoint renders)` (:8) is
  the accurate union of the four validators' purposes — I found no fifth purpose in the
  file. **Purpose never swapped**: the rendered validator is the source's spending
  endpoint; the three non-spending validators are never re-headed as spending (the
  CU-050 convention; ABA-20 row 1). Per the rubric's dual/multi-purpose rule I judged
  the recording, not the gap — the recording is accurate.
- **Redeemer dispatch.** The five `OptionsRedeemer` variants map one-to-one to `CASE`
  arms in source order (`CloseOrUpdateProposal`/`PurchaseContract`/`ExecuteContract`/
  `CloseExpiredContract`/`UpdatePaymentAddress`, artifact :133-159) plus `CASE ELSE`
  for explicit totality. Verified against `redeemers.ak` (read in full, 48 lines):
  exactly these five variants (:6/:10/:13/:16/:19), with the payload fields the header
  names (:23, :25-26 — `desired_terms_index` :10, `new_address`/`deposit_increase`
  :19). The header's claim that this file's own dispatch ignores the payloads is true
  of the pinned bytes (`.PurchaseContract{..}` :83, `.UpdatePaymentAddress{..}` :188 —
  wildcard patterns); the payloads are consumed only in the delegated modules.
- **Per-arm policy legs — each arm's legs recorded with citations I verified.**
  - CloseOrUpdateProposal (:36-81): writer approval (`and {` :63,
    `staking_credential_approves` :66) plus the beacon-gated redeemers-map entry
    (`value.tokens` gate :69, `script_executed_with_redeemer` :71-78). Header :55-60;
    CASE comment :137 cites ":63-79" — exactly both legs (the and-block's closing brace
    at :80 alone falls outside; immaterial).
  - PurchaseContract (:83-109): `dict.get(redeemers, tx.Mint(active_beacon_policy_id))
    == Some(req_redeemer)` with `req_redeemer =
    PurchaseExecuteOrCloseExpired(proposal_beacon_policy_id)` (:99, :107). Header
    :61-64; comment :144 ":99-108" ✓.
  - ExecuteContract (:111-144): the same entry (:135, :142). Header :65; comment :148
    ":135-143" ✓.
  - CloseExpiredContract (:146-186): writer approval plus the same entry gated on
    active beacons (:171, :177, :182). Header :66-68; comment :153 ":171-185" ✓.
  - UpdatePaymentAddress (:188-223): writer approval plus `observer_script_executed`
    in the withdrawals dict (:209, :220). Header :69-72; comment :157 ":209-222" ✓.
  - Datum-variant errors per arm (:56-59, :93-97, :129-133, :163-167, :204-207) — all
    five verified at exactly those lines (`_ -> error @"UTxO is not a Proposal/Active
    UTxO"`); recorded in header :54 and the DIM comment :126-128.
- **The one faithful leg.** `DIM ContractDatum AS OptionsDatum = Ctx.Datum` (:130)
  mirrors the source's typed `datum: OptionsDatum` parameter (:34) — a datum that fails
  to decode rejects at the boundary in the source and at the DIM here (LD-A3/ABA-07:
  "No partly decoded datum reaches the following policy statements"). The variant
  discrimination inside the sum is correctly recorded as a gap (no construct; ABA-20;
  CU-050 precedent).
- **Lib claims verified against the pinned repo snapshot** (lib exists at
  `…/b69127fd6db0/aiken/lib/cardano-options/`): `staking_credential_approves`
  utils.ak:60-77 (read in full this session — `None -> True` :68,
  `list.has(extra_signatories,skey)` :71, `dict.has_key(withdrawals,svh)` :75; the
  header's three-clause summary at :49-51 is exact); `script_executed_with_redeemer`
  utils.ak:126-141 (Mint-or-WithdrawFrom purpose + redeemer equality :131-137);
  `observer_script_executed` utils.ak:145-150. The delegated bodies
  (`proposal_validation`, `purchase_execute_or_close_expired_validation`,
  `address_update_validation`) are disclosed as outside the pinned path and
  untranslated — true (the unit renders none of them).
- **No expressible leg left unrendered.** I checked every leg of the pinned file's own
  logic for spellability against the locked context (only `Ctx.Signers`,
  `Ctx.ValidityStart`, `Ctx.Datum` per ABA-08): the approving credential is read from
  the spent input's own address (:52/:160/:200 — verified, `tx.find_input` +
  `Address(_,stake)`), there is no datum field naming it, so no `Ctx.Signers`
  membership exists to write (the header argues exactly this at :85-89, citing
  ABA-15/ABA-24(3)); the redeemers-map, withdrawals-dict and minted/spent-value token
  inspections have no locked projection (ABA-08/ABA-20); no arm of this file performs
  any time comparison (the file only *passes* `validity_range` through at :482/:604/:
  621 — verified), so ABA-21 is correctly not applied (LIMITATIONS :56 records this);
  boolean conjunction per arm has no locked operator (ABA-20). Reject-all per arm is
  the correct ABA-22 rung-(b) posture.
- **No silent simplification.** Nothing accepts that the source would reject: every
  CASE arm terminates in an explicit `REJECT "…"` (ABA-05/ABA-06); the artifact's
  acceptance set is empty. The net relation is stated in the header (:98-102:
  "strictly stronger — this artifact accepts no spends…") and in LIMITATIONS (:45:
  "net relation strictly stronger — the artifact accepts nothing the source accepts"),
  including the honest note that the source's no-staking-credential class (utils.ak:68)
  approves trivially there and is subsumed by reject-all here.
- **Citation audit.** All pinned-file and lib citations in the artifact (header + body
  comments) were checked individually against the source this session — the four
  validator ranges, the five arm ranges, every per-leg range (:63-67, :69, :99-108,
  :135-143, :171-185, :209-222, :63-79), the five datum-error ranges, the purpose arms
  (:241-247, :249-291, :319-498, :500-518, :608-612, :625-643, :645-651), the
  credential sites (:52/:160/:200), the wildcard dispatch sites (:83/:188), and the lib
  citations (redeemers.ak:4-19, datums.ak:12-76, utils.ak:60-77/126-141/145-150). All
  pin their content exactly; the round-1 defective citation is fixed and verified. The
  one loose attribution I found — header :28-29 "the source calls this a staking
  execution" for the Publish registration — is recorded as non-blocking observation
  O-2 below; its policy substance (accepts only a Publish certificate registration at
  :243-246, mapped CERTIFYING) is exact, and LIMITATIONS :59 discloses the
  loose-prose→purpose mapping explicitly.

## 2. Surface legality (blocking) — PASS

Every form is sanctioned; nothing invented; no cross-language leakage. Complete
statement inventory of the current artifact (166 lines) with its sanction:

- `'` apostrophe comments only — LD-A3 (verified directly in the Phase 8 HTML this
  session: "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is
  rejected"), ABA-02/ABA-18. Byte scan this session (§ Checks): zero tabs, zero control
  characters, zero `*>`, zero `REM`, zero non-ASCII bytes, zero trailing whitespace.
- `CONTRACT FamilyCardanoOptions` … `END CONTRACT` (:119/:166) — ABA-01, fixture :1/:15.
- `TARGET PlutusV3` undotted (:120) — ABA-03/LD-A3, fixture :2. This is the line the
  pre-lock route rejects (§6) — expected locked-surface evidence, not a defect (A6).
  The FC00–FC07 examples' `TARGET Cardano.PlutusV3` is pre-lock and would be the DON'T.
- `USES OptionsDatumV1`, one module per line (:121) — ABA-03/LD-A3 ("one module name
  per line", verified in the authority text), fixture :3 pattern. The `<Type>V1`
  datum-module stand-in is the universal campaign convention (census this session: 68
  of 100 `.abas` artifacts use `USES <X>V1`, e.g. accepted CU-017 `EscrowDatumV1` :29,
  CU-047 `AskDatumV1` :49, CU-050 `HololockerStateV1`), disclosed at artifact :104-105.
- `VALIDATOR Options` + indented `SPENDING CONTEXT Ctx` (:123-124) — ABA-04/LD-A3,
  fixture :5-6.
- `DIM ContractDatum AS OptionsDatum = Ctx.Datum` (:130) — ABA-07/LD-A3, fixture :7
  pattern; the `AS` type token is the module-minus-`V1` inner type, the fixture's own
  spelling (`USES VestingDatumV1` → `AS VestingDatum`).
- `SELECT CASE REDEEMER` / `CASE <Constructor>` ×5 / `CASE ELSE` / `END SELECT`
  (:132-164) — the LD-A4 supplemental control-flow example, verified directly in the
  Phase 8 HTML text this session (`SELECT CASE REDEEMER / CASE Claim ACCEPT / CASE
  Refund REJECT "refund is unavailable" / CASE ELSE REJECT "unsupported redeemer" /
  END SELECT`); ABA-12. CASE labels are the source's constructor names (verified
  against redeemers.ak :6/:10/:13/:16/:19) — CU-017/CU-047 precedent. Bare `REDEEMER`
  only; no redeemer binding or payload access (ABA-20 row 2).
- `REJECT "…"` with quoted messages, one per arm (:140/:146/:149/:154/:159/:163) —
  ABA-06/LD-A4.
- `END VALIDATOR` (:165) — fixture :14.

No `WITH`, no `MATCH`/`WHEN`, no `REQUIRE … ELSE`, no numeric REJECT codes, no
`TRANSACTION_*`/value/crypto builtins, no loops, no `CONST`, no in-file type
declarations, no `MINTING/CERTIFYING/REWARDING CONTEXT` (the three non-spending
validators are header-only, not re-headed), no minting-shell FC04 forms (not a minting
artifact; the W4 wave note about v3-pragma-plus-mint-forms compositions does not apply —
no mint form appears). Route behavior was not used as the legality test: A3 was judged
by sanction per the dispatch.

## 3. Idiomaticity (quality) — PASS

Reads like the canonical house style: it is the CU-017 shape (the ABA-22 DO precedent,
verified this session at CU-017 `.abas:48/:57/:63/:65` — per-arm `REJECT "<action>
cannot be verified"` ladder + `CASE ELSE REJECT "unsupported redeemer"`) composed with
the CU-050 dual-validator header convention (~117-line provenance/rationale block before
`CONTRACT`, same as CU-050's). Naming per ABA-17: `Family<Unit><Phrase>` contract, one
PascalCase validator name, `Ctx`, PascalCase typed local (`ContractDatum`,
fixture-shaped after `ClaimDatum`), CASE labels in the source's PascalCase. Layout per
ABA-18: four-space indent per level (validator body at 4, SELECT at 4, CASE bodies at 8
— identical to CU-017), one statement per line, keywords uppercase, apostrophe
rationale comments per leg stating the owed policy with source line refs. Message
strings follow the house "<leg> cannot be verified" idiom (verified against CU-017's
messages). No non-idiomatic-but-legal construct found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, VERIFICATION.md and the LIMITATIONS adabasic
section (lines 44-59) against reality, plus the shared-source claims of sibling sections
where cheap:

- Both sha256 pins verified by my own `shasum -a 256` (artifact §header, source §1).
- SOURCE.md :29-33 — the adabasic "Purpose (header)" value matches artifact header :8
  verbatim; all provenance fields match the corpus row and the pinned repo
  (repo/commit/path/sha256 re-derived by me).
- LIMITATIONS adabasic bullets, each verified: only-spending-renders with correct
  purpose unions for the three companions ✓ (artifact bytes + source :483/:507/:609-610/
  :632/:640/:648/:244/:279); all five arms fail closed rung (b) ✓ (five REJECTs, no
  ACCEPT); net relation strictly stronger ✓ (empty acceptance set vs the source's
  conditional accepts); writer-approval inexpressibility with the no-nameable-key
  argument ✓ (credential source is the spent input's address, :52/:160/:200, not a
  datum field); redeemers-map / withdrawals / value-token gaps match ABA-08/ABA-20 ✓;
  variant discrimination gap ✓; no locked AND ✓ (ABA-20 "Boolean AND/OR … Unattested");
  payload unreadability beyond bare tags ✓ (source wildcards :83/:188); delegated-lib
  disclosure ✓ (lib exists at the commit, untranslated); `USES OptionsDatumV1`
  stand-in disclosure ✓; CASE-ELSE-for-totality "(CU-047 convention)" ✓ — verified
  CU-047 `.abas:74` carries `CASE ELSE` with the same unreachability comment (:44);
  no-time-fence/ABA-21-not-applied ✓ (verified: no time comparison anywhere in the
  pinned file's own arms; `validity_range` only passed through at :482/:604/:621);
  parse-not-run-by-lane ✓ (consistent with the lane law; the controller's re-gate is
  recorded in VERIFICATION.md and reproduces under my own run, §6).
- LIMITATIONS :59 lane uncertainties are disclosures, not overstatements: the
  purpose-vocabulary mapping ("the source's loose 'staking script' prose (both
  WithdrawFrom and Publish arms) onto REWARDING/CERTIFYING — mapping disclosed in the
  header") is exactly what header :26-31 does; the CU-050/CU-051-over-CU-095-stubs
  choice and its rejected alternative are both recorded for the controller.
- VERIFICATION.md's adabasic entry (exit 1, `parse-rejected-route-prelock` with the
  `(re-gated post w4-r1-revise 2026-09-28)` annotation, diagnostic
  `…abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`) reproduces exactly
  under my own run on the current bytes (§6). Not fabricated. Artifact line 120 is
  `TARGET PlutusV3`.
- No overstated fidelity claim, no missing limitation, no fake verification data found.

## 5. License / provenance (blocking) — PASS

The A1 block (artifact :1-12) is complete and correct: unit-id CU-055-cardano-options,
corpus-row CC-0055, source-repo fallen-icarus/cardano-options, source-commit
b69127fd6db0bc48d49aa1f7ab278fc4095b68a8, source-path aiken/validators/cardano-options.ak,
source-sha256 0b8be876… (verified), license Apache-2.0 (matches the corpus row per the
dispatch), purpose token accurate and scoped, base-commit 2c2700dcc…, date 2026-09-28,
lane `w4-cu-0055-adabasic` (ABA-24(2) unit-based wave lane; verified against the census:
CU-047 `w2-cu-047-adabasic`, CU-050 `w3-cu-0050-adabasic` — same pattern), reviewer
`queued (a senior review is pending; you never self-accept)` — correct for an
unaccepted artifact through round 2 per the dispatch (ABA-24(1): filled only by the
controller after ACCEPT). Header keys are the campaign's uniform lowercase-dash form
(verified against CU-050's accepted-artifact header :1-13). No GPL/AGPL hygiene issue
(Apache-2.0 row). The ledger's A12 recording is the controller's action, outside my
write-set; this dossier is the review record.

## 6. Parse evidence (blocking) — PASS, reproduced on the current bytes

Command I ran (from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the
dispatch names):

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas
```

Output (verbatim):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`
exit code **1** — identical to VERIFICATION.md's adabasic entry (exit 1, mechanical
state `parse-rejected-route-prelock`, same first diagnostic line) and to the dispatch's
expected diagnostic. Artifact line 120 is `TARGET PlutusV3`, the locked-surface
spelling — evidence, not a defect (A6). The artifact must NOT be weakened to
`Cardano.PlutusV3` to satisfy the route.

Corroboration that the rejection is the route's pre-lock state, not the artifact's
fault — the locked fixture fails the same way this session:
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1.

Caveat recorded: the binary I ran is the working tree's
`_build/install/default/bin/adabasic` at HEAD `0b4ac8ee` (symlink to
`src/adabasic/adabasic_main.exe`), not a rebuild at the base commit `2c2700dcc` (builds
are forbidden for this review); its diagnostic matches the logged baseline-pin and
re-gate runs byte-for-byte, so the recorded evidence stands.

A6 determination: **confirmed** — every statement form used is authority-sanctioned
(§2), and the parse failure is reproduced by me on the current corrected bytes and
logged in VERIFICATION.md (§6). No carry-over argument is needed: round-1's confirmation
was re-established directly on the post-revise bytes.

## Non-blocking observations (record only; none is a finding)

- **O-1** — Round-1's correction instruction cited the first edit site as artifact :54;
  the site is :53 (visible in the diff hunk `@@ -50,7 +50,7 @@`). The applied edit is
  exact; the slip was in the round-1 review's line citation only.
- **O-2** — Artifact :28-29 says of the Publish registration "the source calls this a
  staking execution". In the pinned file the phrase "staking execution" occurs only in
  WithdrawFrom contexts (:216/:253/:555/:606/:611, plus utils.ak:143-144); the nearest
  support is :233 ("this script must be executed as a staking script", the observer
  script's own class comment) and the certificate itself being a staking-credential
  registration. The policy-bearing content (accepts only a Publish certificate
  registration, :243-246; mapped CERTIFYING) is exact, and LIMITATIONS :59 discloses
  the loose-prose→purpose mapping as a judgment call — a compressed attribution, not
  wrong header data.
- **O-3** (unchanged from round 1, controller reconciliation only, not this artifact's
  defect): the LIMITATIONS **cabol** section (:15) cites the automatic-approval arm as
  "utils.ak 67-69"; the arm is `None -> True` at utils.ak:68 — the cited range contains
  the line, no policy judgment depends on the difference, and it belongs to the cabol
  lane's record.

---

## Checks run this session

1. `shasum -a 256` on the artifact → `2ea9eaa6…` (matches dispatch), the corpus source
   → `0b8be876…` (matches header/SOURCE.md/dispatch), the locked fixture →
   `964b9604…` (matches the style guide's pin), the rubric → `cf881b7a…`, the style
   guide → `a7f5bde4…`, the Phase 8 HTML → `454ed2ab…`, and the three companions
   (SOURCE.md `43c373fa…`, LIMITATIONS.md `b2d495fd…`, VERIFICATION.md `ef00293e…`).
2. `git log --follow` + `git status` on the artifact (committed at `2059ebb15`, working
   tree clean for the unit); `git diff 7d4a1a0ee 2059ebb15` over the whole unit
   directory for the corrections audit (§0). Git read-only throughout.
3. Full read of `cardano-options.ak` (656 lines) and line-by-line check of every
   pinned-file citation in the artifact; full reads of `data/datums.ak` (76 lines),
   `data/redeemers.ak` (48 lines), `utils.ak:55-150`; `grep -rn "staking
   execution"|"Publish"|"CredentialRegistration"` over the repo snapshot. Corpus code
   never executed.
4. Parse reproduction (exact exit + diagnostic) on the artifact, plus the same command
   on the locked fixture as route-state corroboration (§6).
5. Byte scan of the artifact: tabs / control chars / `*>` / `REM` / non-ASCII /
   trailing whitespace all zero; 166 lines.
6. Census greps over the `.abas` corpus: `USES <X>V1` stand-in convention (68/100),
   unit-based lane ids (w2-cu-047 / w3-cu-0050 / w4-cu-0055), lowercase-dash header key
   spellings; direct reads of precedents CU-017 (REJECT ladder :48/:57/:63/:65, USES
   :29), CU-047 (CASE ELSE :74 + comment :44, USES :49), CU-050 (header :1-13).
7. Phase 8 authority HTML text-extracted (python3, tags stripped) and the LD-A3
   ("apostrophe or REM", "one module name per line") and LD-A4 (`SELECT CASE REDEEMER`/
   `CASE ELSE`/`REJECT "…"`) sanctions verified directly, not only via the style
   guide's quotation.
8. Round-1 dossier read in full (findings + exact corrections); round-2 scoring done
   fresh from the current bytes — no round-1 conclusion was carried over unverified.

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of scope
  for this per-artifact review; their LIMITATIONS sections were read only where a claim
  was testable against the shared source (observation O-3). Their round-1 dossiers'
  corrections were not audited here (only noticed in passing via the unit diff).
- No `dune build` / `make` (forbidden); the existing `_build/install/default/bin/adabasic`
  binary was used as-is at HEAD `0b4ac8ee`, with the HEAD-vs-base caveat recorded in §6.
- Name resolution of `OptionsDatumV1` / `OptionsDatum` cannot be checked mechanically
  at this base (no schema products resolve; the route rejects at TARGET first) — judged
  by convention against the fixture's own `USES VestingDatumV1` → `AS VestingDatum`
  pattern and the campaign census.
- The aiken stdlib (`aiken/transaction/certificate`) is not vendored in the corpus
  snapshot; `CredentialRegistration`'s stdlib semantics were not independently verified
  from vendored source — immaterial, since the artifact records only the pinned file's
  own bytes (Publish registration accepted, everything else error, :243-246).
- The W4 selection row (`waves/W4-selection.md`) was not read; the dispatch's row data
  was taken as given and its hash-relevant parts (repo, commit, path, sha256, license)
  verified myself.
- The corpus corpus-row file (CC-0055 row source beyond the dispatch's statement) was
  not independently opened; license Apache-2.0 was cross-checked only against SOURCE.md
  and the dispatch.
- SOURCE.md's "90/90 provenance_ok" census claim is not independently auditable from
  this dossier; only this unit's own hashes were verified.
- The campaign ledgers (review-log.jsonl, coverage.jsonl, etc.) are outside my write-set;
  the A12 recording of this ACCEPT is the controller's action.
- No commit, no branch switch, no writes outside this dossier.

## Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed = true; the pre-lock route rejects
the sanctioned locked surface, reproduced and logged). Zero findings in all six rubric
classes on the current bytes; the single round-1 finding was applied exactly and its
corrected value verified against the pinned lib snapshot. This is the final round under
L-5: the artifact stands as-is; the controller records the verdict (A12) and the
coverage row (A11), and re-gates the bytes at route-lock as usual.
