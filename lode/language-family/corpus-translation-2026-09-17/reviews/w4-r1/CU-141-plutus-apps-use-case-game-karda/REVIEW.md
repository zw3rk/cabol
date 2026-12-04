# REVIEW — CU-141-plutus-apps-use-case-game × karda (W4 round 1)

- **Verdict: ACCEPT** (record accepted-pending-route: a6_confirmed and the base-commit route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the
  Kimi allowance was exhausted. Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.karda`
  (118 lines, ascii-only, no tabs — perl check below), sha256
  `22647ec9d1791477e695993c602dacac3f66186332e4ced998a0010bcbdd1519` — matches the ask.
- **Corpus source of record:** `plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs` at pin
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, sha256
  `7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044` — matches the ask; I read
  all 203 lines. Row CC-0141, Apache-2.0.

## Rubric classes

### 1. Fidelity — PASS (blocking classes all pass)

Every policy-bearing element of the source is traceable in the artifact's contract text or recorded in
LIMITATIONS.md; I verified each mapping against the source line-by-line:

- **On-chain subject isolation is correct.** The module's only on-chain policy is
  `mkValidator _ hs cs _ = isGoodGuess hs cs` (:119-121) — I read the wildcards: GameParam and the
  ScriptContext are both ignored, exactly as the artifact header states ("mkValidator ignores the
  context entirely (:121)"). Everything else is host code: `lock`/`guess` endpoints (:165-186),
  `hashString`/`clearString` packers (:133-141), `findSecretWordValue`/`secretWordValue`
  (:188-197), the recursive `selectList` driver (:199-202), `covIdx` (:127-131),
  `gameAddress`/`gameInstance` deployment plumbing (:101-113) — excluded per the campaign convention,
  recorded in header (:26-36) and LIMITATIONS, identical convention to the accepted same-repo
  precedents CU-138 (:121-126) and CU-149 (:143-149).
- **The single acceptance leg.** `isGoodGuess (HashedString actual) (ClearString guess') = actual ==
  sha2_256 guess'` (:123-125) is the whole policy. The artifact records it as doubly inexpressible:
  (a) the ClearString guess rides the redeemer, and no redeemer reaches a locked policy — the fixture
  lambda takes only `[tx;datum]` (`test/family/locked_fc01/family_vesting_claim.karda:3`; KRD-15(4)/(6));
  (b) `sha2_256` has no locked spelling — KRD-15(5) lists `sha256'` as pre-lock-only, and I confirmed
  in `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:15` that `sha256'` is indeed the
  retired pre-lock route's form. Both gap citations verified against karda.md.
- **Posture rung is correct (KRD-17(b) fail-closed; reject-all).** The header's "no second arm" claim
  is accurate: I read CU-022 karda (it held the expressible Timeout signer+time arm) and CU-023 karda
  in full (it held the Timeout1 arm) — both sources had context legs to hold; this source has none,
  since `mkValidator` discards the context. So there is no expressible conjunct, the whole policy is
  inexpressible, and KRD-17 explicitly permits "reject-all as a policy lambda that never admits" in
  that case. The alternative (unconditional `1b`) would accept every wrong guess — weaker than the
  source — and the KRD-17(c) fail-open rung requires a source leg that is a no-op-ish accept, which
  `isGoodGuess` is not; correctly not taken. The `0b` body matches the accepted CU-138
  (`:134-141`) and CU-149 (`:157-172`) posture byte-for-byte in form.
- **Datum.** Source `HashedString` is a newtype over `BuiltinByteString` with derived
  ToData/FromData (:82-83) — a bare bytestring datum. The locked combinator always requires a Just
  datum of a stated `constrType` type (KRD-15(3)), so the artifact relocates to
  `GameDatumV1.GameDatum`, constrType tag 0, single field `secretHash` carrying the digest — the
  CU-138 bare-datum relocation pattern (its bare `PaymentPubKeyHash` datum became
  `EscrowDatumV1.EscrowDatum`; read). The forced-deviation sentence ("a spend here additionally
  requires a constructor-wrapped datum where the source carried a bare bytestring") is in header
  (:69-83) and LIMITATIONS; the body reads no datum field (`0b`), so the reshape has no policy
  effect. The byte-string field-spelling gap is recorded with the CU-023 convention, which I verified
  in that accepted artifact: "Only PubKeyHash and POSIXTime field spellings are attested on the
  locked contract" (CU-023 `.karda:92-93`); the authority's constrType example uses exactly those
  two field types (PHASE8-DESIGN-ACTIONS.html, Vesting datum module section, read).
- **GameParam disposition.** `gameParamPayeePkh`/`gameParamStartTime` (:72-77) are dropped, not
  relocated. The source itself says the parameter is validation-unused — "The 'GameParam' parameter
  is not used in the validation. It is meant to parameterize the script address" (:117-118, read
  verbatim). KRD-19(3) sanctions recording the gap "where datum relocation would change the policy"
  (relocation would add fields the source's datum does not carry); the CU-023 `_game_index`
  unused-argument precedent (`.karda:76-78`, read) and CU-138/CU-149's explicit non-relocation
  dispositions match. No identity or time literal fabricated (KRD-12) — none appears in the artifact.
- **Purpose preserved.** The source is a typed V2 spending validator (DatumType/RedeemerType Game
  :96-99, `ScriptContextV2` :59,113); the artifact's `purpose: spending` header field and the
  `spendingValidator` call site (:112) keep the purpose. Not a dual-purpose source — no swap
  question arises.
- **Net acceptance relation.** "Strictly stronger — this artifact rejects every transaction; it
  accepts nothing the source accepts and nothing it rejects" (header :65-67; LIMITATIONS karda §).
  Logically correct: the empty acceptance set is a strict subset of the source's non-empty
  correct-guess acceptance set. KRD-17's required net-relation sentence is present in both records.
- **No silent simplification found.** The source validator contains no literals, no branches, one
  operator (`==`) and one primitive (`sha2_256`) — every one of them is accounted for in the records.

### 2. Surface legality — PASS

The artifact's entire used surface is: slash comments, `imports:`PlutusV3`GameDatumV1;` (:95), the
lambda `gameLogic:{[tx;datum] … 0b };` (:102-108), the qualified
`compiledValidator:PlutusV3.spendingValidator[GameDatumV1.GameDatum; gameLogic];` (:112-115), and
two-arg `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:118). Each is
fixture-sanctioned (`family_vesting_claim.karda:2-16`, sha256 verified against the karda.md pin) and
in the Phase 8 frozen extension list — "Freeze `module`, top-level `imports:`, namespace resolution,
`constrType`, `cast`, `spendingValidator`, and `exportValidator`" (PHASE8-DESIGN-ACTIONS.html Karda
bullet, read at ~:1267-1269; the deliberate-extensions statement at ~:960-964). `0b` as the Boolean
terminal result is authority-sanctioned: "0b rejects and 1b becomes the required V3 Unit success"
(~:940-941), and the adapter's non-Boolean-result rejection is satisfied — `0b` is a Boolean atom.
No pre-lock vocabulary appears (no `plutus: v3`, no `ctx: ScriptContext`, no percent comments, no
`on Tag:` dispatch, no `s: Spending $ ctx`script` narrowing — I contrasted against
FC06/FC07 `port.karda` heads, which use exactly those retired forms), no dot paths, no dossier
algebra, no Unicode glyphs or tabs (perl check), no cross-language leakage. The wave-relevant
minting caveat does not apply: this is a pragma-free spending artifact with no mint form. The
route's nonzero exit is baseline evidence, not a defect: the locked fixture itself fails `karda
check` with the identical diagnostic (reproduced below), exactly as karda.md's Verification note
records.

### 3. Idiomaticity — PASS (no corrections)

KRD-01 (locked layer only, no mixing) ✓; KRD-02 (A1 provenance block as slash comments, all twelve
fields in order, `.karda:1-12`) ✓; KRD-03 (the four fixture parts in fixture order, with the
fixture's own comment lines mirrored at `.karda:97`, `:110-111`, `:117`) ✓; KRD-04 (policy touches
only checked values; Boolean result; no hand-decode, no `cast`/`constrTag`/`unwrapJust` in artifact
code) ✓; KRD-05 (explicit two-arg export) ✓; KRD-07 (Boolean-atom terminal; `0b` under the
KRD-17(b) reject-all posture — precedents CU-138 `.karda:140`, CU-149 `.karda:171`, both read) ✓;
KRD-11 (`gameLogic`, `compiledValidator` lowerCamelCase, continuing the `claimLogic`/`escrowLogic`/
`sealedBidAuctionLogic`/`pubKeyLogic` family; datum field `secretHash` lowerCamelCase per the CU-023
normalisation convention) ✓; KRD-12 (no identity literals) ✓; KRD-13 (no retired or glyph syntax) ✓;
KRD-14 (datum type from an imported module, referenced qualified; no inline declaration) ✓; KRD-17
(rung (b) with the why on record and the net relation stated in LIMITATIONS) ✓; KRD-19 (lane id
`w4-cu-0141-karda` unit-based; reviewer not self-filled; parameter disposition disclosed in header
and LIMITATIONS) ✓. The lane flagged the datum-module naming choice (GameDatumV1/GameDatum vs the
source type name HashedStringV1); the coinage follows CU-138's unit-domain convention for a bare
non-record source datum (EscrowDatumV1/EscrowDatum for a bare PaymentPubKeyHash) — CU-149's
source-type-name convention is the alternative for record datums. Precedent-conform; no unjustified
deviation from accepted precedent found.

### 4. Honesty — PASS

Every testable claim I audited held. Hashes: artifact and source match the ask (shasum run). Header
source-line citations verified against the source I read in full: :82-88 (both newtypes), :96-99
(ValidatorTypes), :101-103 (gameAddress), :109-113 (gameInstance + wrap), :110
(mkTypedValidatorParam), :113 (mkUntypedValidator), :117-118 (the GameParam note — verbatim in the
source), :119-121 (mkValidator with both wildcards), :121 (context ignored), :123-125 (isGoodGuess),
:127-131 (covIdx), :135-136 / :140-141 (hashString / clearString), :165-171 (lock; :165 is the
endpoint docstring, the binding is :166-171 — see O-3), :178 (fundsAtAddressGeq 1-lovelace wait),
:188-197 (datum-decode helpers), :199-202 (contract loop). Rule citations verified accurate against
karda.md and the authority: KRD-15(3) required-Just datum, KRD-15(4)/(6) no redeemer carrier,
KRD-15(5) retired `sha256'`, KRD-17(b), KRD-12, KRD-19(3). Precedent citations verified real: CU-138
and CU-149 karda (read in full — same reject-all template, same bare-datum relocation lineage,
same non-relocation disposition), CU-022 karda header (read — it held the Timeout arm, confirming
the "unlike the CU-022/CU-023 siblings there is no second arm" contrast), CU-023 karda (read in full
— byte-string field-spelling convention and `_game_index` unused-argument precedent both as cited).
LIMITATIONS karda § makes no overstated fidelity claim: it states the artifact accepts nothing, the
legs it cannot express, the datum reshape, the GameParam drop, the off-chain exclusions, and that the
lane ran no parser. VERIFICATION.md's karda row is reproduced exactly by my own run (below). One
aggregate controller claim not re-derived: "90/90 provenance_ok" (SOURCE.md) — this lane's provenance
is what I re-verified.

### 5. License / provenance — PASS

Artifact header `.karda:1-12` carries all twelve fields with values matching the ask: unit id,
CC-0141, IntersectMBO/plutus-apps, pin `dbafa0ffdc1b…`, source path, source sha256 (independently
byte-verified), Apache-2.0 (permissive — no GPL/AGPL hygiene question), base commit
`2c2700dcc4b…`, date 2026-09-28, lane `w4-cu-0141-karda`, reviewer. The reviewer field reads
`queued (a senior review is pending; you never self-accept)` — the value is `queued`, not a reviewer
id, which is correct for a first-round artifact (the queued-plus-reviewer-id form is only for
artifacts already through an earlier round); the parenthetical is the W4 wave-wide form (the
accepted W4-r1 dossiers record the same convention), campaign-consistent, not a one-off. SOURCE.md's
karda section matches the artifact on every field (path, purpose spending, provenance verified).

### 6. Parse evidence — PASS (reproduced)

Command I ran from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.karda`
→ **exit 1**, first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character`. This reproduces VERIFICATION.md's karda row exactly (exit 1, mechanical state
`parse-rejected-route-prelock`, same diagnostic; VERIFICATION.md states the command was executed via
`_build/install/default/bin/karda`, which is the binary I invoked — `dune exec` itself is forbidden
to me). Cross-check that the rejection is the pre-lock baseline rather than artifact malformation:
`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit
1 with the identical diagnostic, and the fixture's sha256 `ad279f33…b6153` matches the karda.md pin
(shasum run). The `check` subcommand (not `parse`) matches the guide's verification note.

## A6 determination

**a6_confirmed = true.** Every locked-surface form the artifact uses is authority-sanctioned (locked
fixture lines 2-16; Phase 8 frozen extension list; `0b` Boolean semantics at authority ~:940-941),
and the parse failure is reproduced and logged above (mine and VERIFICATION.md's, plus the identical
fixture baseline rejection).

## Findings

No blocking findings. Non-blocking observations, recorded for the wave ledger, no correction
required:

- **O-1 (cosmetic, campaign-consistent).** Reviewer header field uses the W4 parenthetical form
  (`queued (a senior review is pending; you never self-accept)`, `.karda:12`) rather than earlier
  waves' bare `queued`. Wave-wide; value still `queued`, no self-acceptance — consistent convention,
  not a deviation.
- **O-2 (recorded stand-in, honest).** `GameDatumV1` resolves nowhere in the product at base — I
  grepped for `module GameDatumV1` / `module EscrowDatumV1` / `module VestingDatumV1` and found no
  module files anywhere, including for the locked fixture's own `VestingDatumV1`. This is the
  standing campaign convention ("resolved from the installed module set like the fixture's
  VestingDatumV1"), uniform across the accepted CU-138/CU-149/CU-148/CU-023 precedents, and the
  module record's ownership of the byte-string field spelling is exactly what LIMITATIONS records as
  the gap.
- **O-3 (citation-range nuance, no consequence).** Header cites the lock endpoint as ":165-171";
  line 165 is the endpoint's docstring, the binding spans :166-171. The artifact's citation
  convention elsewhere includes docstring lines (CU-149 does the same); the endpoint's policy
  description itself (pay `hashString secret` as datum with the locked value; wait for ≥1 lovelace;
  spend with `clearString secret` as redeemer) is accurate against :166-186.

## Checks run (all executed 2026-09-28 in this session)

1. `shasum -a 256` on artifact and source — both match the ask (values above).
2. Full read of `Alonzo.hs` (203 lines) and line-by-line fidelity audit (class 1 above), including
   the wildcard check on `mkValidator` and the verbatim GameParam note.
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line
   1, column 1: unexpected character` (parse-evidence reproduction).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` →
   exit 1, identical diagnostic; fixture sha256 `ad279f33…b6153` matches the karda.md pin.
5. Full reads: REVIEW-RUBRIC.md, karda.md style guide, locked fixture, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, CU-138 / CU-149 / CU-148 / CU-023 karda precedents; CU-022 karda header;
   FC06/FC07 `port.karda` heads (pre-lock contrast).
6. Authority reads/greps in PHASE8-DESIGN-ACTIONS.html: adapter semantics (`0b` rejects / `1b` V3
   Unit, non-Boolean rejection, require ordering) at ~:930-941; Vesting datum module +
   constrType field types (PubKeyHash/POSIXTime only) at ~:944-958; deliberate-extensions statement
   at ~:960-964; frozen-extension Karda bullet at ~:1267-1269; open-decisions list (no frozen
   identity-literal spelling) at ~:1278-1283.
7. Module-set grep: `module GameDatumV1|module EscrowDatumV1|module VestingDatumV1` over the repo —
   no hits (O-2); datum-module name grep over `src/` — no campaign module names in product source.
8. Artifact hygiene: `perl -ne` scan — 118 lines, 0 non-ASCII, 0 tabs; 94 slash-comment lines.

## What I did NOT check

- `dune exec karda -- check` verbatim — dune/make are forbidden to me; I ran the installed binary
  `_build/install/default/bin/karda check`, which is the executor VERIFICATION.md itself names.
- SOURCE.md's controller-level "90/90 provenance_ok" aggregate — only this lane's provenance
  re-verified.
- The unit's four sibling-language artifacts (.cabol/.pascard/.abas/.clog) — outside this review's
  language lane; cross-language purpose-string and posture reconciliation stays controller-owned.
- `waves/W4-selection.md` (T-19 selection provenance) — controller-level; not read.
- CU-021 karda in full — cited via CU-023's recorded `_game_index` precedent (`.karda:76-78`, read)
  and CU-138/CU-149's explicit non-relocation dispositions (read); the KRD-19(3) sanction does not
  rest on it.
- Any semantic execution of the artifact — no locked-surface executor exists at the base commit;
  that is the accepted-pending-route posture by design, to be re-verified at the wave integration
  gate.

## Verdict law application

ACCEPT: the artifact may be recorded accepted-pending-route (a6_confirmed true; the base-commit
route rejects, reproduced and logged). No revise round needed.
