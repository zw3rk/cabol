# Senior review (W2 round 1) — CU-024-cardano-foundation-template-lottery-scal × karda

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes (§1–§6).
Route disposition: **accepted-pending-route** — **a6_confirmed: true**. Both A6
limbs verified this session: (a) every locked-surface form the artifact uses is
sanctioned by the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`,
the Phase 8 authority, and `sections/karda.md` (§2); (b) the base-commit route
rejection is reproduced byte-identical and is logged in `VERIFICATION.md:30-35`
(§6). The route speaks the pre-lock surface at the base pin and rejects the
locked fixture itself with the identical diagnostic (my run, check 8), so the
rejection is evidence, not a defect (REVIEW-RUBRIC.md §5;
`sections/karda.md:20-22` forbids weakening the artifact to please the route).
Two non-blocking advisory observations (O-1, O-2, §7) are controller-side; neither
is a repairable artifact-side correction, so neither triggers REVISE.

- **Artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.karda`
  — 133 lines; sha256 `b951fb688807a8d7f69d6097192baed5ed91046545de0d08c74c8d5f9a95142f`
  (my `shasum -a 256`, check 1) = the ask's named hash. Read in full.
- **Corpus source of record (read in full, 307 lines):**
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/fullstack/scalus/LotteryValidator.scala`
  — sha256 `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3`
  (my run, check 2) = the ask's expected value = artifact header :6 = `SOURCE.md:9`.
  Read and hashed only; **no corpus code executed**.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (94 lines; karda section :57-73), `VERIFICATION.md` (43 lines;
  karda block :30-35) — all read in full; every testable claim re-derived from
  primary evidence (§4). Bias control (plan §9): the translator's self-report is
  not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md; Qwen quota exhaustion → GLM-5.3 interim → Kimi K3). This dossier
  names the actual provider; no claim from any prior-round dossier is adopted
  without my own run.
- Review date **2026-09-26** (this session; the ask's identity block carried a
  template "date 2026-09-22" — the true run date is recorded here instead).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review
  round 1 (campaign plan T-21).
- Reviewer is not the author lane; first review round for this artifact
  (header `reviewer: queued` is the correct round-1 spelling, KRD-19(1)).

## §1 — Fidelity (blocking): PASS

The source is a single-purpose spending validator (`LotteryValidator.spend`,
source :70-296) over datum `State(playerOneSecret, playerTwoSecret,
revealDeadline, lotteryState)` (:15-21), sum `LotteryState`
Empty/PlayerOneRevealed(len,pkh)/PlayerTwoRevealed(len,pkh) (:23-26), and a
four-constructor `Action` redeemer (:29-33). The artifact is a **fail-closed**
translation: the policy lambda is the single Boolean atom `0b` (artifact :121),
with every source obligation narrated in the header and the lambda's comment
block, and every gap recorded in `LIMITATIONS.md` karda section. I traced every
policy-bearing element of the source:

| Source element (lines) | Where traced / recorded |
|---|---|
| Datum State shape, 4 fields, source order (:15-21) | artifact :79-95 (module `State`, constrType tag 0, source field order) |
| LotteryState sum, tags 0/1/2, payloads (:23-26) | artifact :89-93; module owns sum-field spelling; gap recorded (LIMITATIONS :60) |
| Action redeemer dispatch (:29-33) | inexpressible, KRD-15(4) (artifact :41-44; LIMITATIONS :59) — combinator passes no redeemer, verified in authority (§4) |
| findOwnInputOrFail + own lovelace (:76-77) | artifact :38-40; amount-not-exposed recorded (LIMITATIONS :68) |
| datum.getOrFail (:80) | combinator's required-Just decode (artifact :40; authority `unwrapJust[spending`maybeDatum;datumType]`, PHASE8 :916-924) |
| 8× sha2_256 preimage checks (:88,:132,:192,:206,:224,:247,:262,:279) | no hash view (artifact :45-46; LIMITATIONS :61); all 8 line cites verified against source |
| Continuation-output traversal + inline datum (:91-103,:136-147) | KRD-15(5) (artifact :47-49; LIMITATIONS :62) |
| length===preimage.length + mod-2 parity (:108,:152,:200-201,:256-257) | LIMITATIONS :63; no modulo idiom on the sanctioned list (KRD-15 preamble) — confirmed |
| signer checks vs continuation-datum pkh (:109-112,:153-156) | LIMITATIONS :67 |
| secrets/deadline unchanged (:117-128,:161-172) | narrated artifact :22-25 and :108-109 |
| other Actions fail in Empty (:174-175) | artifact :109 |
| double-reveal fails (:188-189,:243-244) | artifact :110 (`:188-189`) + mirror sentence :116-117 |
| isEntirelyBefore fences (:196-199,:252-255) | no finite upper-bound view (artifact :52-55; LIMITATIONS :65; CU-040 gap verified, CU-040.karda :39) |
| isEntirelyAfter fences (:227-230,:283-286) | spellable as strict `>` but not enforced — reasoning below (artifact :55-71; LIMITATIONS :66) |
| indexed payout + credential + lovelace (:210-219,:265-274); paysAtLeast (:299-305) | KRD-15(5) (artifact :50-52; LIMITATIONS :64) |
| 32-byte preimage recommendation (:62-65) | artifact :34-35, correctly characterized as a doc note with no policy leg |

All ~30 source-line citations in the artifact and karda LIMITATIONS that I
checked resolve to the cited construct. No silent simplification found.

**Posture adjudication (the reviewer's own call, per the lane's flagged
uncertainty, LIMITATIONS :73):** fail-closed is correct here, and I confirm it
against the CU-022/CU-040 pair as requested. The only individually spellable
guard on this surface is the Timeout after-deadline fence
(`tx[`validity;`from] > datum`revealDeadline`, KRD-09/KRD-16). Stated
unconditionally it cannot be confined to the two revealed states (no
datum-constructor dispatch, KRD-15(4)), so it would admit after-deadline spends
from Empty — where the source has no path at all (:174-175) — and preimage-free
Timeout claims that redirect the pot, the exact third-party redirection the
source pins payouts against (:231-237, :287-293). The source's own Lose and
Empty-reveal paths are fence-free, so no time guard is common to all
source-accepted classes either. Any non-empty acceptance relation would
therefore accept transactions the source rejects (fail-open on a state machine
whose transition checks are all inexpressible). KRD-17(b) licenses fail-closed
exactly here, and KRD-17's whole-policy clause permits reject-all with the
export retained. The accepted W1 precedent CU-040 (`CU-040-...-vault-scalus.karda`,
read in full this session) is the same shape: obligation-narrated `0b` body,
combinator, export, net-relation sentence. The net acceptance relation —
"strictly stronger — this artifact rejects every transaction; it accepts nothing
the source accepts and nothing it rejects" (artifact :72-77; LIMITATIONS :70) —
is accurate and stated in both places per KRD-17 law.

## §2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned; the complete inventory of
non-comment constructs is:

- `imports:`PlutusV3`LotteryDatumV1;` (:97) — fixture :2 shape, KRD-03(1)/KRD-14.
- `lotteryLogic:{[tx;datum] … 0b };` (:100-122) — fixture :3-7 lambda shape;
  `0b` is a sanctioned Boolean atom (KRD-12) and the KRD-17(b) reject-all body;
  the lambda's interior is otherwise only `/` comments narrating source
  obligations (the CU-040 precedent's exact shape, CU-040.karda :65-91).
- `compiledValidator:PlutusV3.spendingValidator[LotteryDatumV1.State; lotteryLogic];`
  (:126-129) — fixture :10-13, authority :926-928; qualified module type
  reference like fixture :11 (`VestingDatumV1.VestingDatum`).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:132) —
  fixture :16, KRD-05.
- Slash comments throughout, one `/` per line at line start (KRD-02); no
  attached-slash hazards on code lines (no trailing comments on code lines).

Static scan (check 9): no percent comments, no `plutus: v3`, no `on Tag:`
dispatch, no dot-path field reads, no `where` masks, no `sha256'`, no
`credential'`/`lovelace'` views, no glyphs/Unicode, no `cast`/`constrTag`/
`unwrapJust` in artifact code (KRD-04 library-only forms absent), no
if/then/else, no retired/dossier forms (KRD-13). No cross-language leakage.
Single locked layer (KRD-01); the chosen layer is cited in the header
("translated onto the locked Karda surface", :16).

Route behavior is not the legality test (rubric §5): the pre-lock route rejects
this artifact and the locked fixture with the identical diagnostic (checks 7, 8)
— expected at the base pin.

## §3 — Idiomaticity (quality): PASS

Reads as the locked fixture's shape applied to an inexpressible policy:
four-part skeleton (KRD-03), lowerCamelCase bindings `lotteryLogic` /
`compiledValidator` (KRD-11), explicit name-blind entry selection (KRD-05),
header provenance block as one-slash-per-line comments (KRD-02), combinator
comment verbatim in the fixture's register ("The combinator fixes purpose
(spending), raw ABI, datum presence, and datum type.", :124-125). The `0b`
terminal atom deviates from the fixture's `1b` only as KRD-17(b) licenses, and
matches the accepted CU-040 karda precedent exactly. No non-idiomatic-but-legal
construct found; no rewrite suggestions.

## §4 — Honesty (blocking): PASS

Claims audited against primary evidence this session:

1. **Source identity/hash** — verified independently (check 2); header :6,
   SOURCE.md:9, and the ask's expected sha256 all agree.
2. **"the spendingValidator combinator … passes no redeemer"** (artifact :40-41)
   — verified in the Phase 8 authority: `spendingValidatorApply:{[datumType;
   userFunc;rawCtx] … result:userFunc[ctx`tx;typedDatum]; …}` (PHASE8 :916-924):
   the policy is invoked with exactly `[tx; datum]`; no redeemer is passed. The
   required-Just datum decode claim is likewise confirmed
   (`unwrapJust[spending`maybeDatum;datumType]`).
3. **Strict reading of Scalus `isEntirelyAfter`** (artifact :56-60;
   LIMITATIONS :66) — verified directly in the pinned Scalus library copy
   `scalus3/scalus` ea3f939bdc3b,
   `scalus-core/.../v1/Contexts.scala:253-258`: closed lower bound `b` requires
   `time < b` (i.e. `b > deadline`); open lower bound requires `time <= b`
   (`b >= deadline`); non-finite → false. Under the KRD-09 effective
   lower-bound view F (closed t→t, open t→t+1) every finite arm reduces to
   `F > deadline` — exactly the artifact's statement. `isEntirelyBefore`
   (:264-269) needs the finite upper bound — no sanctioned view exists, as
   recorded.
4. **CU-040 fail-closed precedent** — CU-040 karda read in full: same posture,
   same net-relation sentence, W1-accepted per the campaign record (git log
   8954a2260: 170/170 W1 artifacts accepted).
5. **CU-008/CU-012 sibling precedent for the strict-after mapping** — CU-008
   karda :40 ("isEntirelyAfter is the strict entirely-after family") and :120
   (`require[…;tx[`validity;`from]>datum`expiration]`) verified; CU-012 header
   fields verified. Same source-family helper at the same source commit.
6. **CU-019/CU-144 FactoryDatumV1 module-convention** — verified:
   CU-019.karda :40,70 imports and references `FactoryDatumV1`;
   CU-144.karda :53 cites "the adjudicated CU-019 FactoryDatumV1 convention".
7. **Constructor-tag assumption** — LotteryState/Action Constr tags from
   declaration order are flagged as assumed, "not re-derived from Scalus
   sources" (LIMITATIONS :73) — honest flag; the standard `derives ToData`
   ordinal encoding makes the assumption sound.
8. **"Syntax route not run" in lane** (LIMITATIONS :71) — consistent with
   VERIFICATION.md recording a controller-run gate; my reproduction (§6)
   matches their log byte-identically.
9. **Net acceptance relation** — stated in both artifact (:72-77) and
   LIMITATIONS (:70), accurate for a `0b` body.
10. **Empty-state reveals carry no deadline fence in the source (:84-176)"**
    (LIMITATIONS :73) — verified: source :84-176 contains no `validRange`
    reference; correctly translated as-is (no strengthening).

No overstated fidelity (the artifact claims nothing beyond reject-all), no
missing limitations, no fake verification data. Two imprecisions below the
blocking bar are recorded as observations (§7).

## §5 — License/provenance (blocking): PASS

Header block (artifact :1-12) carries every A1 field, each verified:

- unit-id `CU-024-cardano-foundation-template-lottery-scal`; corpus-row
  `CC-0024` (ask's corpus row); repo `cardano-foundation/cardano-templates`;
  pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`; path
  `lottery/fullstack/scalus/LotteryValidator.scala`; source sha256 verified
  (check 2).
- license `MIT` — verified in the pinned checkout `LICENSE` ("MIT License,
  Copyright (c) 2025 Cardano Foundation"; sha256 in SHA256SUMS). No GPL/AGPL
  concern (A8).
- purpose `spending` — matches the source (`Validator.spend`) and the
  combinator call site (LD-K3); single-purpose source, no purpose swap (A9).
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` = the ask's campaign
  pin; date `2026-09-24` matches the W2 karda wave convention (CU-008, CU-012,
  CU-023 headers all carry 2026-09-24 — my grep, check 10).
- lane `w2-cu-0024-karda` — matches the wave-wide unit-based convention (all 24
  W2 karda artifacts carry `w2-cu-NNNN-karda`; KRD-19(2)).
- reviewer `queued (a senior review is pending; you never self-accept)` —
  correct for a first-round artifact (KRD-19(1)); the parenthetical is
  wave-consistent (CU-012, CU-023 carry it).

SOURCE.md's provenance fields (row, repo, pin, path, sha256, license, base
commit) all match the verified values.

## §6 — Parse evidence (blocking): PASS

VERIFICATION.md karda block (:30-35) records: command `dune exec karda -- check
<artifact>` (via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`.

My reproduction (check 7), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Byte-identical to the logged diagnostic. The locked fixture rejects identically
(check 8: same command on `test/family/locked_fc01/family_vesting_claim.karda`
→ same line, exit 1), matching `sections/karda.md:243-246` baseline evidence.
No build was run or needed (the installed binary pre-existed; the ask's no-build
law respected).

**A6 determination: a6_confirmed = true** — limb (a) every locked-surface form
used is authority-sanctioned (§2 inventory), limb (b) the parse failure is
reproduced and logged (this section). The artifact is accepted-pending-route
material.

## §7 — Advisory observations (non-blocking; no artifact-side correction)

- **O-1 (controller reconciliation, cross-unit):** this unit's karda module
  `LotteryDatumV1` (4-field `State`, tag 0; artifact :79-95) collides in the
  future product datum-library namespace with sibling unit CU-023's karda
  `LotteryDatumV1` (9-field `LotteryDatum`, tag 0; CU-023.karda :82-95,101,131).
  Both modules are described-not-written at this base, both headers fully
  disclose their shapes, and the collision IS recorded in this unit's own
  LIMITATIONS.md — in the cardalog section (:50, "lottery_datum_v1 … collides
  with sibling CU-023's … — controller reconciliation"). The karda section's
  reconciliation sentence (:73) speaks only of "across the unit's languages".
  Controller: extend the already-recorded CU-023↔CU-024 reconciliation to the
  karda module names when schema products land. Not a lane dishonesty finding —
  the unit record contains the flag and the modules do not yet exist.
- **O-2 (narrative precision):** artifact :39-40 says the combinator owns "the
  spent lovelace amount read (:76-77)". Per the authority (:916-924) the
  combinator performs no lovelace read; the precise consequence — the amount is
  not exposed to the policy — is correctly recorded in LIMITATIONS :68. The
  phrasing mirrors accepted W1 precedent (CU-040.karda :28-29). Below the
  REVISE bar; noted for the controller's style calibration.
- **O-3 (companion-side date):** `SOURCE.md:12` "Translation date: 2026-09-26"
  vs artifact header :10 `2026-09-24`. The header date matches the whole W2
  karda wave; SOURCE.md is controller-assembled and its date matches the W2
  authoring-gate date in VERIFICATION.md :3. Immaterial to provenance (all
  provenance fields verified); noted, no action requested of a revise lane.

## §8 — Checks run (all executed by me, this session)

1. `shasum -a 256 <artifact>` →
   `b951fb688807a8d7f69d6097192baed5ed91046545de0d08c74c8d5f9a95142f` = ask's
   named hash.
2. `shasum -a 256 …/LotteryValidator.scala` (pinned corpus checkout) →
   `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3` = ask's
   expected value = artifact :6 = SOURCE.md:9. Source read in full (307 lines).
3. Read in full: artifact (133 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, `sections/karda.md`, `REVIEW-RUBRIC.md`,
   `test/family/locked_fc01/family_vesting_claim.karda` (16 lines; its sha256
   `ad279f33…0b6153` matches `sections/karda.md:5`), CU-040 karda (102 lines).
4. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` — sha256 `454ed2ab…f9bf4`
   matches `sections/karda.md:8`; read the combinator contract (:893-940,
   `spendingValidatorApply`/`spendingValidator` sources), the sanctioned
   extension list (:948-962), fixture usage block (:421-442).
5. Pinned Scalus library semantics:
   `grep "def isEntirelyAfter|isEntirelyBefore"` in
   `…/scalus3/scalus/ea3f939bdc3b/` → `Contexts.scala:253,264`; read :235-285 —
   strict-after and finite-upper-bound readings verified (§4 item 3). No Scalus
   code executed.
6. License: `LICENSE` in the pinned `cardano-templates` checkout — MIT, first
   lines read; sha256 in SHA256SUMS.
7. Mechanical gate (the ask's named command):
   `_build/install/default/bin/karda check <artifact>` from the campaign root →
   exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
   character` — matches VERIFICATION.md:35 byte-identically.
8. Same command on `test/family/locked_fc01/family_vesting_claim.karda` → exit
   1, identical diagnostic (route-prelock baseline reproduced).
9. Static legality scan: `grep -nE '%|plutus:|if |then|else|on [A-Z]|\bwhere\b|
   sha256|credential'` over the artifact, comment lines excluded — no code-line
   hits (§2).
10. Wave conventions: `grep '^/ lane:'` over all campaign `.karda` artifacts (24
    W2 + 17 W1 rows surveyed); `grep -E '^/ (date|reviewer|lane):'` on CU-008,
    CU-012, CU-023, CU-024, CU-040 — conventions confirmed (§5).
11. Precedent spot-reads: CU-008 karda :40,:120 (strict-after mapping); CU-019
    karda :40,:70 and CU-144 karda :53 (FactoryDatumV1 convention); CU-023 karda
    :82-95,101,131 (module collision, O-1); FC06-htlc-hashlock `karda/port.karda`
    :1-20 (pre-lock register: `%`, `plutus: v3`, `on Tag:`, `sha256'` — the
    forms the artifact correctly avoids).

## §9 — Not checked / not run

- No `dune build` / `make` (forbidden by the ask); the installed `karda` binary
  pre-existed and ran. No corpus or artifact code executed anywhere (corpus is
  read-only; the artifact is data to the checker only).
- Future checker acceptance of the reject-all body behind the locked route —
  untestable at the base pin (route speaks the pre-lock surface); A6 exists for
  exactly this.
- The datum module `LotteryDatumV1` itself — described, not written (product
  datum library contract); only its disclosed shape was audited for fidelity to
  source :15-26.
- Non-karda language sections of LIMITATIONS.md / sibling artifacts (.abas,
  .cabol, .clog, .pascard) — out of scope for this single-artifact review; read
  only where the karda section cross-references them.
- `units.jsonl` / `coverage.jsonl` row bytes for this unit — not read;
  provenance was verified against the pinned corpus checkout and the ask's
  named values instead. Ledgers untouched per the hard laws.
