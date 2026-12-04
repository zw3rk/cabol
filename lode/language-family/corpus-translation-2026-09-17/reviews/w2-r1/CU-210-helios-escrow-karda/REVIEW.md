# Senior review (W2 round 1) — CU-210-helios-escrow × karda

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes; two
controller-side advisory observations (O-1 lane-token padding, O-2 date-field
split), both wave-uniform and already adjudicated as advisories in W1.
**a6_confirmed: true** — both limbs verified this session: (a) every
locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide (§2, §3), and (b) the pre-lock route rejection
is reproduced by me byte-identical and is logged in `VERIFICATION.md` (§6).
Route disposition material: **accepted-pending-route** — the base-commit route
speaks the pre-lock surface and rejects the locked fixture with the identical
diagnostic; `sections/karda.md:20-22` forbids weakening the artifact to please
the route, and none is needed.

- Review round: W2 round 1 (campaign plan T-21), first review of this cell.
- Reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max — review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md). Not the author lane; no translator self-report
  consulted (bias control, plan §9; SOURCE.md/LIMITATIONS.md audited as
  untrusted companions, credited as proof for nothing).
- Ask date: 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact reviewed:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.karda`,
  sha256 `27254031b1c4774e1d02d41125d9c32c4f18bccd925e36d53a3f8e6b90534994`
  (recomputed this session; matches the ask's expected value and the
  coverage.jsonl W2 karda row `w2-cu-210-karda`).

## 1. Fidelity (blocking) — PASS

Source read in full (135 lines): `…/repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/src/Escrow/helios/EscrowContract.hl`,
sha256 `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65`
(recomputed; matches the artifact header's `source-sha256` claim, artifact :6).

The artifact translates nothing into executable code and says so: the policy
body is the constant `0b` (artifact :138) under the KRD-17(b) fail-closed
rung, with every source obligation traced in the mapping comments. The
rubric's fidelity test is whether every policy-bearing literal, branch,
operator and state transition is traceable in the artifact or recorded in
LIMITATIONS.md, with no silent simplification and no purpose swap. I checked
every traceable claim against the source line by line:

- Purpose: source :1 `spending escrow_contract`; artifact states spending at
  the `spendingValidator` call site (:143-146) per LD-K3 (authority
  :898-900) and header :8 `purpose: spending`. Not swapped. ✓
- Docstring requirements: artifact :16-21 compresses the source's seven
  requirements (:55-65) into six clauses; all seven contents present
  (requirements 1+2 merged). ✓
- Datum struct: artifact :22-25 and :112-126 — source `struct Datum` :5-14,
  eight fields, names match exactly; `paymentTokens : String // JSON schema
  of event cost` (:13) quoted verbatim; the source reads `paymentTokens`
  nowhere else (my full read — it appears only at :13), matching the
  artifact's "the source policy never reads paymentTokens either" (:125).
  ✓
- Redeemer enum: artifact :26-27 — source `enum Redeemer` :21-30,
  `Cancel{txId, utxoIdx}`, `Complete{txOutIds: []TxOutId}`, `Recycle`;
  `TxOutId` struct :16-19. ✓
- Cancel arm: artifact :31-45 — source :77-106. Every citation verified:
  input location by redeemer-carried txId/utxoIdx (:79-82), the
  `cancelWindowEnd > now` fence traced "1" (:84), window construction and
  containment (:78, :86), benefactor-signed branch (:87) with
  `value_sent_to(benefactorPkh) >= redeemerTxOutValue` traced "2" (:91),
  `cFeeLove = (get_lovelace * cancelFee) / 100` (:88) and the
  2_000_000-lovelace floor / else-cFeeLove fee legs traced "3"/"4" (:93-97,
  paid to the *beneficiary* — the artifact says "to the beneficiary" :37-38,
  correct), beneficiary-signed branch (:98) with only the refund traced "5"
  (:99), unsigned reject (:100-102). The outside-window leg (:104, traced
  "6") is correctly characterized as "the source's only signature-free
  path" (artifact :43-44) — my full read confirms no other accept path
  lacks an `is_signed_by` conjunct; and "under the line-84 fence … before
  it opens" is the correct reading (with `cancelWindowEnd > now` holding,
  `contains(now)` can fail only below the window start). ✓
- Complete arm: artifact :46-57 — source :107-127. Verified:
  `redeemerTxOutsValue` filter/fold over the redeemer's TxOutId list
  (:108-115), `getServiceFeeAmnt` (:41-49) with beta-tester zero-fee branch
  (:42-43; detection at :51-53, :71; MPH const :35-36), the 3_000_000
  minimum branch (:44-45; consts :38-39), the else branch
  `lovelacePayout * (minServiceFeePercent / 100)` (:47); beneficiary-signed
  traced "7" (:118), `now > datum.releaseDate` strict traced "8" (:120),
  payout `>=` traced "9" (:122), treasury equality `== serviceFee` traced
  "10" (:125). ✓
- Recycle arm: artifact :58-61 — source :128-132. treasury-signed traced
  "11" (:129), `now > datum.createdAt + oneYearTime` strict (:131),
  `oneYearTime = Duration::new(1000*60*60*24*365)` (:72) = 31_536_000_000 ms
  (arithmetic recomputed: 1000·60·60·24·365 = 31,536,000,000). ✓
- Fee-quirk note (artifact :52-53): "Helios Int division truncates, so 3/100
  is 0 and the source's regular fee branch computes zero" — for the
  positive operands here, any integer-division semantics (truncating or
  floor) yields 3/100 = 0, hence `lovelacePayout * 0 = 0`; the observation
  is accurate and recorded as a note, not translated. The lane hedges the
  Helios-semantics ground as an uncertainty (LIMITATIONS :65); no artifact
  behavior depends on it. ✓
- Strictness record (artifact :69-71): "cancelWindowEnd > now strict
  (source :84), window containment inclusive at both ends (:86), now >
  releaseDate strict (:120), now > createdAt + 31_536_000_000 strict
  (:131)" — operators match the source (`>` at :84, :120, :131). The
  TimeRange-inclusivity clause is a Helios-semantics claim the lane flags
  as unverified-version (LIMITATIONS :65); it is record-only — no fence is
  coded — so nothing load-bearing rests on it. ✓
- Identity constants: TREASURY_PKH (:32, 56 hex chars = 28 bytes, my count)
  and BETA_TESTER_MPH (:35, 28 bytes) are recorded with source lines and
  roles (artifact :88-97; LIMITATIONS :57-58) but not spelled — the
  sanctioned treatment (KRD-12: identity-literal spelling is an open
  decision, authority :190-192 verified; KRD-19(3): no placeholder
  fabrication). Their byte values remain traceable via the pinned source
  (header :3-6). The KRD-19(3) relocation refusal is reasoned, not
  reflexive: relocating the treasury into the datum would make a fixed
  protocol actor a per-escrow choice of the output creator, who could then
  also sign Recycle (source :129) — a real policy change, correctly
  declined (artifact :90-95). ✓
- The fail-closed reasoning itself (artifact :99-110) is sound and does not
  overclaim: every source accept path is guarded by at least one
  inexpressible value leg, so any expressible residue (datum-carried signer
  membership per KRD-10; datum fences per KRD-09) spelled alone,
  redeemer-blind (KRD-15(4)), would admit spends the source refuses
  (e.g. a beneficiary-signed post-releaseDate transaction carrying the
  Recycle redeemer and no payout — refused by every source arm). The
  artifact says the three arms' fences "overlap" rather than contradict —
  accurate, and properly distinguished from the CU-138 contradiction case
  (:105-107). Net acceptance relation stated per KRD-17 in both the
  artifact (:108-110) and LIMITATIONS (:60): "strictly stronger — rejects
  every transaction; accepts nothing the source accepts and nothing it
  rejects" — true of a constant-`0b` body. ✓

No silent simplification found; nothing policy-bearing is missing from the
combined record (artifact comments + LIMITATIONS.md karda section :55-65).

## 2. Surface legality (blocking) — PASS

The artifact's entire code region (:128-149) uses only fixture-sanctioned
locked forms, verified against `test/family/locked_fc01/family_vesting_claim.karda`
(sha256 `ad279f33…`, read this session) and the Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab…`, spot-checked by line):

- `/` slash comments throughout (KRD-02; fixture :1; no percent comments, no
  trailing-slash violations — all comment slashes are at line start). ✓
- `imports:`PlutusV3`HeliosEscrowDatumV1;` (:128) — fixture :2 shape
  (KRD-03(1)). ✓
- `escrowLogic:{[tx;datum] … 0b };` (:134-139) — fixture lambda shape
  (:3-7); the constant-`0b` body is the KRD-17(b) reject-all posture,
  explicitly permitted ("reject-all … permitted postures",
  `sections/karda.md:300-303`) and with an ACCEPTED W1 precedent: CU-040
  karda has a constant-`0b` body plus `exportValidator`
  (`CU-040-…-vault-scalus.karda:90,95-101`), verdict ACCEPT at
  `reviews/w1-r1/CU-040-…-karda/REVIEW.md` (read this session). ✓
- `compiledValidator:PlutusV3.spendingValidator[HeliosEscrowDatumV1.HeliosEscrowDatum; escrowLogic];`
  (:143-146) — fixture :10-13 shape; purpose stated at the call site
  (LD-K3, authority :898-900 spot-checked). ✓
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:149)
  — fixture :16 exactly (KRD-05). ✓
- Datum module imported, not declared inline (KRD-14; authority :947-953
  `constrType` form spot-checked). The module record itself is
  controller-owned campaign material (the pre-lock route rejects even the
  locked fixture, so module resolution is unobservable at this base
  commit); the artifact's "module record owns the unattested field
  spellings" disposition follows the adjudicated CU-019/CU-144/CU-012
  convention, identical in kind to the accepted-shape sibling CU-138's
  `EscrowDatumV1` (`CU-138-…-escrow.karda:100-110,128`, read in full). ✓
- No pre-lock leakage: no `plutus: v3`, no `ctx: ScriptContext`, no
  `on Tag:`, no dot paths, no nested-symbol misreads, no `cast`/
  `constrTag`/`unwrapJust` in artifact code, no vector handed to `require`,
  no KRD-13 dossier/retired forms, no fabricated identity literal
  (KRD-12). Single layer (KRD-01). ✓

Route behavior was judged as evidence, not as the legality test, per the
ask: the nonzero exit is the expected pre-lock route response to the locked
surface (§6).

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture and the accepted fail-closed siblings:
lowerCamelCase bindings (`escrowLogic`, `compiledValidator` — KRD-11),
four-part locked skeleton (KRD-03), the fidelity record carried as dense
slash-comment mapping with source line pins and trace labels (the
established fail-closed idiom of CU-040/CU-138), KRD-09/KRD-10 named only
to explain why their idioms are *not* spelled. The comment that the
require-carrying surface "carries messages on this surface" (:75) is
accurate (KRD-07). No non-idiomatic-but-legal constructs; no class-3
findings.

## 4. Honesty (blocking) — PASS

Every companion claim I could test held; none were credited as proof:

- SOURCE.md (:1-15): row id CC-0210 ✓ (campaign `units.jsonl` CU-210 row,
  read-only; corpus `manifest/contracts.jsonl` CC-0210 row names "Helios
  escrow", "Canonical use case: Escrow", "Script purpose: Spending",
  Primary URL github.com/PiotrNap/escrow-smart-contract); repo/pin/path ✓
  (`.corpus-provenance.json` commit_sha matches :7); source sha256 ✓
  (recomputed); license BSD-3-Clause ✓ (pinned repo LICENSE read — clauses
  1–3 verbatim including the no-endorsement clause 3); base commit ✓
  (matches the ask's campaign pin); karda section artifact path and
  "Purpose (source): spending" ✓ (:37-38).
- LIMITATIONS.md karda section (:55-65): each entry verified against the
  source and the style guide — KRD-15(4) redeemer-blindness (:55) ✓;
  value-traversal gaps KRD-15(5)/(6) (:56) ✓; identity-constant treatment
  with the relocation-refusal reasoning (:57) ✓; beta-tester whole-input
  traversal and dead fee constants (:58) ✓; unattested field-spelling
  ownership (:59) ✓; fail-closed posture + net relation (:60) ✓; time
  fences expressible-in-form but unstated, strictness preserved in the
  record (:61) ✓; constrType wrapping and unread-field statement (:62) ✓;
  "no syntax check run: prohibited by the ask" (:63) ✓ (consistent with
  the controller-owned VERIFICATION.md gate). Lane uncertainties (:65) are
  honest hedges, appropriately scoped as non-load-bearing.
- VERIFICATION.md karda section (:30-35): command, exit 1, mechanical
  state `parse-rejected-route-prelock`, diagnostic — reproduced
  byte-identical by me (§6). Not fake data.
- Artifact self-description: claims zero expressed legs and a reject-all
  body; the code region contains exactly that (:134-139). No overstated
  fidelity anywhere. The "CU-135/CU-138 precedent" phrasing (:80, :107)
  cites same-wave siblings whose reviews are concurrent with this one —
  the posture's actual ground is KRD-15(4)/(5)/(6) and the accepted W1
  fail-closed precedent (CU-040), so nothing material rests on the sibling
  citations (recorded as O-3 below).

## 5. License/provenance (blocking) — PASS (advisories O-1, O-2)

Header block (artifact :1-12) complete per A1: unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256 (verified), license
(verified BSD-3-Clause), purpose, base-commit (verified against the ask's
pin), date, lane, reviewer. `reviewer: queued (a senior review is pending;
you never self-accept)` (:12) is correct for a first-round review per
KRD-19(1) and the ask ("otherwise `queued` is correct");
`grep "CU-210" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0
rows (read-only), confirming no prior round.

- **O-1 (advisory, controller-owned):** header :11 `lane:
  w2-cu-0210-karda` vs the coverage.jsonl row for this exact artifact
  `"lane": "w2-cu-210-karda"` (my read of
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`; its
  `artifact_sha256` prefix `27254031b1c4774e` matches this artifact). The
  header is unit-based (KRD-19(2) substance: not the retired CC-row shape)
  but zero-pads the unit number to 4 digits; the ledger does not pad. This
  is campaign-wide and already adjudicated as advisory: my census over all
  58 karda artifacts in coverage.jsonl (python comparison of header lane
  vs ledger lane) shows 55 with the identical padding difference,
  including W1 final ACCEPTs — e.g. CU-022 header `w1-cu-0022-karda` vs
  ledger `w1-cu-022-karda`, accepted at
  `reviews/w1-r2/CU-022-…-karda/REVIEW.md`; the CU-022 round-1 dossier
  (`reviews/w1-r1/CU-022-…-karda/REVIEW.md:331-341`) records the
  lane-shape question as O-1 advisory, "a wave-wide edit, better done
  once", and the controller's revise sweep (commit `fccd5ef18`) settled
  the 4-digit header shape that W2 headers (CU-006/CU-138/CU-210/CU-212
  all sampled) now uniformly carry. The blocking W1 lane finding (CU-061
  round-1 F-1, `reviews/w1-r1/CU-061-…-karda/REVIEW.md:255-262`) concerned
  the *retired CC-row-based* token `w1-cc-0061-karda`, a different defect.
  A one-token header edit (`w2-cu-0210-karda` → `w2-cu-210-karda`)
  reconciles this artifact if the controller chooses ledger-exact headers
  wave-wide; per the W1 adjudication it is not a per-artifact blocker.
- **O-2 (observation):** header :10 `date: 2026-09-24` (lane authoring)
  vs SOURCE.md :12 / VERIFICATION.md :3 `2026-09-26` (controller
  assembly/gate). Two different fields, both true; wave-uniform (CU-006,
  CU-138, CU-212 headers all carry 2026-09-24 with companions dated
  2026-09-26; CU-022 round-1 O-2 recorded the identical split as an
  observation, `reviews/w1-r1/CU-022-…-karda/REVIEW.md:342-343`).

## 6. Parse evidence (blocking) — PASS; a6_confirmed: true

VERIFICATION.md (:30-35) records: command `dune exec karda -- check
<artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax
line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Byte-identical diagnostic, same exit. This matches the style-guide
verification note (`sections/karda.md:239-252`: at the campaign base commit
the route speaks the pre-lock surface and rejects the locked fixture with
exactly this diagnostic; `parse` is not a karda subcommand). The executable
is present (`_build/install/default/bin/karda` →
`../../../default/src/karda/karda_main.exe`); no build was run or needed.

A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (§2 — fixture shapes, KRD-17(b) posture, adjudicated
module convention); (b) the parse failure is reproduced and logged
(VERIFICATION.md :30-35 + this section). → **a6_confirmed: true**;
disposition **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 examples/…/CU-210-helios-escrow.karda` →
   `27254031b1c4774e1d02d41125d9c32c4f18bccd925e36d53a3f8e6b90534994`
   (matches ask + coverage.jsonl row).
2. `shasum -a 256` on the corpus source of record (absolute path under
   `…/cardano-smart-contract-corpus-2026-08-29/repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/`)
   → `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65`
   (matches ask + artifact header :6 + SOURCE.md :9); `wc -l` → 135.
3. Read in full: the artifact (150 lines), the corpus source (135 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/karda.md, the locked fixture, the CU-138 karda artifact (full).
4. `_build/install/default/bin/karda check <artifact>` → exit 1,
   diagnostic byte-identical to VERIFICATION.md (§6); `ls -la` on the
   executable (symlink target exists).
5. Phase 8 authority line spot-checks via `sed -n`: :190-192 (constant
   literals open decision), :893-902 (LD-K3 combinator duties), :947-953
   (constrType form), :977-981 (`tx[`validity;`from]` checked view),
   :1267-1269 (frozen extension list) — all as the style guide cites.
6. License: `head`/`sed` on the pinned repo `LICENSE` → BSD-3-Clause
   (clauses 1-3 verbatim). Corpus `manifest/contracts.jsonl` CC-0210 row
   and `.corpus-provenance.json` read (commit matches pin).
7. Ledger reads (READ ONLY, no writes): `coverage.jsonl` (CU-210 rows —
   karda row lane `w2-cu-210-karda`, artifact sha256 prefix match, state
   `mechanical-gate-passed`, review `queued (W2 round 1)`), `units.jsonl`
   CU-210 row (CC-0210, Escrow, BSD-3-Clause), `review-log.jsonl` (zero
   CU-210 rows — first round). `waves/W2-selection.md:88` — row 23 is this
   unit, category Escrow, "Hardcoded treasury/MPH constants flagged".
8. Lane/date census: python comparison of header `/ lane:` vs
   coverage.jsonl lane over all 58 karda artifacts → 55 4-digit-padded
   headers vs unpadded ledger (O-1); W2 sibling header dates all
   2026-09-24 (O-2).
9. Precedent dossiers read: `reviews/w1-r1/CU-040-…-karda/REVIEW.md`
   (ACCEPT, constant-0b body + export — fail-closed precedent),
   `reviews/w1-r1/CU-061-…-karda/REVIEW.md` (F-1/F-2 class-5 precedent:
   retired CC-row lane token),
   `reviews/w1-r1/CU-022-…-karda/REVIEW.md` (O-1/O-2 advisories),
   `reviews/w1-r2/CU-022-…-karda/REVIEW.md` (ACCEPT with padded header
   lane in place). CU-040 karda artifact body read (`0b` at :90).

## Not checked (stated, not guessed)

- Helios compiler semantics (`TimeRange::new`/`contains` bound inclusivity,
  `Int` division truncation ground, the repo's effective Helios version):
  corpus code is never executed and no Helios toolchain was run; the repo
  pins no `@hyperionbt/helios` version I could resolve locally without
  execution. These claims are hedged lane uncertainties (LIMITATIONS :65)
  and are record-only — the artifact codes no fence and no fee
  computation, so no artifact behavior depends on them.
- The `HeliosEscrowDatumV1` module record's bytes: datum modules are
  controller-owned campaign records with no compiler-resident form at this
  base commit (the route rejects even the locked fixture); audited only as
  a disclosed convention against the adjudicated CU-019/CU-144/CU-012
  precedent and the CU-138 sibling. If the controller's module record
  deviates from the artifact's comment (:112-126 — eight fields, source
  order, tag 0), that is a module-side reconciliation, not an artifact
  defect.
- Off-chain parts of the escrow repo (`app/`, `output/`, tests,
  `escrow.cabal`): out of scope — the row's on-chain subject is the pinned
  `.hl` (W2-selection :88 names the Helios implementation canonical).
- The other four language cells of this unit: one artifact per review.

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md). Date context of the ask: 2026-09-22; campaign
base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1
(campaign plan T-21). Independent: not the author lane; no translator
self-report consulted or reconstructed.
