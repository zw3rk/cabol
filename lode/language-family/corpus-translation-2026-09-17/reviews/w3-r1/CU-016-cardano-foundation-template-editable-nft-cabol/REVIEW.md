# REVIEW (W3 round 1) — CU-016-cardano-foundation-template-editable-nft x cabol

**VERDICT: REVISE** — **a6_confirmed: true**; parse state `parse-rejected-route-prelock`
reproduced this session (exit 1, first diagnostic line
`…CU-016-cardano-foundation-template-editable-nft.cabol:195:36: …:195:36: Syntax error`
then `Error: Unknown keyword '0'` at the LOCK-sanctioned `USAGE DATA TAG 0` form,
artifact:195 — the expected pre-lock rejection, same genus as LOCK's own `10:36`
baseline failure recorded in `sections/cabol.md:27-29`). Classes 2 (surface legality),
3 (idiomaticity), 5 (license/provenance), and 6 (parse evidence) pass clean; class 4
(honesty) carries no REJECT grounds (every testable companion claim verified true; §4).
One blocking correction remains:

- **F-1 (class 1, fidelity / A2):** the sealed branch restates the source's whole-datum
  equality (`newDatum.toData === d.get`, EditableNftValidator.scala:155-157) as three
  field-wise `data-equals` pins, and the banner asserts this "is the same predicate"
  (artifact:124-127, :279-281) with the net relation claiming exactness on "the
  sealed/unsealed immutability predicates themselves" (artifact:150-153). That claim
  holds for the **spending** datum (boundary-pinned `TAG 0`, three fields,
  artifact:227-230) but not for the **continuation** datum: the field-read probes check
  only the inline-OutputDatum tag and then project fields without pinning the
  continuation's own Constr tag or arity (evidence §1). The slack is narrow and
  self-harm-only, but it is unrecorded — the correction is disclosure, not code (the
  surface has no whole-datum read probe, so the behavior cannot be strengthened).
  Exact corrections in §7.

This is round 1; at most 2 revise rounds apply (plan L-5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.cabol`
- Artifact sha256: `fe8aa1942ec5f73a5f2e6c28d6c2e4a5b9c68fbecdc4e2e9685cb7ed7ebd8374`
  (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0016 (Cardano Foundation template — Editable NFT (Scalus); category
  Mutable / editable NFT; license MIT — re-verified this session against the corpus
  checkout's `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE:1`
  "MIT License")
- Source of record: `…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`,
  sha256 `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` (matches the
  ask's pin; verified this session; read in full)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md
/ VERIFICATION.md claims were audited against reality; none were credited as proof.

## 1. Fidelity (blocking) — REVISE on F-1

Source read in full (199 lines). Every source line citation in the banner and the cabol
LIMITATIONS section was spot-checked against the source and is exact: datum
ReferenceNftDatum Constr 0 three fields (:13-18), MintRedeemer (:29-32) and
SpendRedeemer (:34-37) enums with case-order tags, docstring (:39-47), mint entry and
seed parameter (:58-59), MustSpendSeed (:63-67), ref-output inline-datum/preservation
legs (:73-88), paired mint quantities (:91-100), Burn-redeemer no-positive-mint
(:101-110), spend entry (:118-124), datum required (:125), own-input/policy-id
derivation (:126-130), user-token presence (:137-141), continuation address (:144) and
quantity (:145-148), continuation inline datum (:150-152), sealed whole-datum equality
(:155-157), unsealed tokenId equality (:158-160), spend-Burn arm binding
`userNftInputIndex` at :162 and never consulting it (verified: the :162-170 body
references only `datum.refNftName`, `datum.userNftName`, `tx.mint`), burn quantity legs
(:166-169), CIP-68 labels `hex"000643b0"` / `hex"000de140"` (:175-180), error strings
(:183-197). Redeemer arm selection (Spend = Constr 0, Burn = Constr 1) matches the
artifact's `WHEN CONSTR 0` / `WHEN CONSTR 1` (artifact:252, 330); `WHEN OTHER` rejects
unknown shapes (artifact:340-341). Datum presence (`d.getOrFail(DatumRequired)` :125) is
restated exactly as `IF REF-NFT-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "DATUM
REQUIRED"` (artifact:250, 344-345).

Recorded gaps (banner :82-112; LIMITATIONS.md cabol section :9-17) are real and correctly
grounded, each verified this session:

- Minting purpose dropped under the one-purpose locked LINKAGE (LD-C3; Phase 8 HTML
  :496+ and :589 "SCRIPT-PURPOSE cannot accompany this linkage description") — disclosed
  at banner :49-66, including the mint parameter non-relocation rationale (CBL-30(3);
  the parameter's only consumer is the dropped arm, source :59/:67).
- CIP-68 token-name construction inexpressible: `FUNCTION APPEND-BYTES` exists in
  GRAMMAR §6 (verified `docs/CABOL - Formal Grammar Specification.md:209`) but boundary
  leaves are fixed-width PIC or opaque DATA, so no faithful variable-length name operand
  is constructible; the four quantity legs (:137-141, :145-148, :166-169) are recorded
  gapped, not silently dropped.
- Indexed probes take compile-time literal indices — verified at the base-pin blob:
  `git show 2c2700dcc…:src/cps/transform.ml` carries `"value-of-output-asset N must be
  an integer literal"` (:2614) and `"value-of-input-asset N must be an integer literal"`
  (:2648); the redeemer-carried `userNftInputIndex`/`refNftOutputIndex` binds are kept
  for shape (CU-024 convention, verified `CU-024-…cabol:176,460,541`) and feed no probe.
- Address equality restated on the payment credential only (source :144 compares full
  `Address`): recorded at banner :109-112 and LIMITATIONS :14 — the disclosure the
  sibling w3-r1 CU-013 cabol dossier already cited as the correct precedent
  (`reviews/w3-r1/CU-013-…-cabol/REVIEW.md` F-1, citing `CU-016:14`).
- Continuation proxy (==1 census + first-script-output read-back) recorded with both
  directions of strength (banner :113-123; LIMITATIONS :15).
- Burn spend arm fail-closed (artifact:338-339) with the liveness loss stated
  (banner :143-146; LIMITATIONS :12) — correct CBL-28 rung (b): both legs need the
  unconstructible names, and accepting would authorize unverified burns.

**F-1 (the one finding).** The sealed branch's restatement is three field-wise
`data-equals` pins (artifact:282-311) justified as "the LINKAGE pins Constr 0 with
arity 3, so pinning all three fields with data-equals is the same predicate"
(artifact:124-127; repeated :279-281), and the net relation lists "the sealed/unsealed
immutability predicates themselves" under "exact" (artifact:150-153). Verified against
the compiler: the continuation datum is read by `read-output-datum-field-data`, whose
lookup (`src/cps/transform_v3_helpers.ml:4644-4657`, bounded variant; unbounded twin at
:4669+) checks the OutputDatum inline tag (`PEq [datum_tag; 2]`, :4656-4657) and then
projects the datum payload's fields via `PUnConstrData` + `PSndPair` (:4651-4653)
**without checking the payload's own Constr tag** (the `PFstPair` of `inline_pair` is
discarded), fails closed only when the fields list is shorter than the requested index
(`access_field_at`, :4653), and ignores extra fields. No whole-datum output read probe
exists at the base pin (dispatch table at `2c2700dcc:src/cps/transform.ml:3583-3585`:
only `read-output-datum-field-{int,bytes,data}`). Consequences, unrecorded in either the
banner or LIMITATIONS:

- sealed: a continuation datum with a different Constr tag or extra fields whose three
  read fields match is accepted; the source rejects it at `.to[ReferenceNftDatum]`
  (source :150-151) before the `toData` equality (:157);
- unsealed: only field 0 is read (artifact:268-270, 317-320); a continuation of any
  tag/arity ≥ 1 with a matching tokenId field and malformed or absent payload/seal
  fields is accepted where the source's decode rejects.

Materiality is low — the value/token legs are already gapped, so these branches gate
only the datum transition, and the exploit shapes degrade the attacker's own NFT
(re-tagged/extra-field shells carry identical policy content; malformed payloads brick
future spends at the boundary decode) — but the campaign's recording standard is exact
claim scoping, and the sibling w3-r1 CU-013 cabol dossier issued REVISE for the same
genus (unrecorded probe-granularity difference plus an overstated "exact" claim), as did
CU-008 w2-r1 for the folded inline-vs-hashed sentence. Correction is disclosure only:
no surface construct can pin the continuation tag (verified above), so §7 rewrites the
three sentences and adds the LIMITATIONS bullet.

**Lane uncertainties adjudicated** (LIMITATIONS :19; judging the recording, per the ask):

1. *Purpose token order.* `minting+spending` (artifact:8) follows the source's
   declaration order (`mint` :58 before `spend` :118 — verified). CU-008's
   `spending+minting` follows ITS source order (`spend` :71 before `mint` :261 —
   verified this session in BettingValidator.scala). Same rule applied consistently;
   no cabol-side correction. Unit-wide token normalization across the five languages
   (karda wrote `spending/minting`) is the controller's per CBL-29, as the lane noted.
2. *Spend-arm posture, rung (a) vs (b).* Accepted at rung (a). Grounds: CBL-28(a) is
   the default; the adjudicated same-template-family precedent (CU-008 w2-r1 → w2-r2,
   dossier `reviews/w2-r2/CU-008-…-cabol/REVIEW.md`) required every probe-expressible
   leg to be expressed, required the token legs to REMAIN gapped, and ACCEPTed the
   result — the exact disposition this artifact applies (expressible core — census,
   inline read-back, both immutability predicates, datum presence, arm selection —
   translated; token legs recorded). CU-037's full fail-closed spend
   (`CU-037-…cabol:136-137` "SPEND DELEGATION CANNOT BE VERIFIED") is the rung-(b)
   shape for an arm whose entire content is unverifiable — which is this artifact's
   Burn arm (correctly fail-closed), not its Spend arm. That the gapped user-token leg
   is the design's only actor-authorization anchor is real, and the net-acceptance
   sentence records the precise attack shape (banner :137-140; LIMITATIONS :16: "a tx
   that spends the ref NFT, returns any inline-datum shell to the script address and
   pockets both tokens is accepted where the source's quantity checks reject"), which
   is what rung (a) demands. No correction.

## 2. Surface legality (blocking) — clean

Every locked-surface form itemized against the authorities (LOCK =
`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 re-verified
`e04afa5e…e379e3c`; Phase 8 HTML sha256 re-verified `454ed2ab…f9bf4`):

| Artifact form | Sanction |
|---|---|
| Four divisions in order, `END CONTRACT CU-016-EDITABLE-NFT.` (:13, :156, :160, :232, :347) | CBL-01; LOCK:1-5,55 |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` (:195-196) | LOCK:10-11; LD-C3 (HTML:496+) |
| Sixteen `03 FILLER USAGE DATA. *>` TxInfo slots in V3 positional order (:197-212) | LOCK:12-29 (LOCK types slots 8/9; FILLER-everywhere is the sanctioned skip form, CBL-09 "FILLER consumes one position") |
| `02 REDEEMER USAGE DATA.` (:215) | LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` with `03 SPENDING-REF USAGE DATA TAG 0.`, `04 TX-ID PIC X(32) USAGE BYTE-STRING.`, `04 TX-INDEX USAGE INTEGER.` (:217-220) | LOCK:34-37; TAG 1 is the one purpose declaration (LD-C3) |
| No `SCRIPT-PURPOSE.` anywhere; purpose stated in the banner (:8) | CBL-04; HTML:589 |
| `03 REF-NFT-DATUM USAGE DATA TAG 0 OPTIONAL.` with three `04 USAGE DATA` leaves (:227-230) | LOCK:40 shape; opaque DATA leaf per CU-008:210 (`04 PLAYER-2 USAGE DATA.`) |
| `IF REF-NFT-DATUM IS NOT OMITTED` (:250) | LOCK:47 |
| `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR n (binds)` / `WHEN OTHER` / `END-EVALUATE` (:251-342) | CBL-15; FC05:68-88; CU-008:241 |
| `CALL "count-tx-outputs-at-script"` / `"read-output-datum-field-data"` / `"data-constr-tag"` / `"data-equals"` (:259-320 passim) | All four in the base-pin dispatch table (`git show 2c2700dcc:src/cps/transform.ml` → :3575, :3585, :3597, :3601); usage guards match (literal field indices 0/1/2; `data-constr-tag` doc admits "a Data field of a LINKAGE record", transform.ml:2852-2854, covering `IS-SEALED OF REF-NFT-DATUM`) |
| Qualified `OF` references (:276, :284, :295, :306, :319) | CBL-12; LOCK:48-51 |
| Word relationals `IS NOT EQUAL TO` / `IS EQUAL TO`; no C operators (:261, :278, :286, :297, :308, :313, :321) | CBL-13 |
| `REJECT BECAUSE "<literal>"` on every policy branch; single `ACCEPT` after `END-EVALUATE` (:343) | CBL-07; CU-008:430-433 |
| `PIC X(28) VALUE SPACES` placeholder (:168-169); `PIC S9(18) USAGE COMP-5` scratch (:171-176, :188-191) | CBL-30(3) DO form (CU-084, CU-008:141-142); CBL-22 |
| Column-7 `*` comments, `*>` tails, Area A col-8 division/paragraph headers, Area B col-12 sentences | CBL-02/CBL-23 — mechanically verified this session (awk scan: zero violations) |

No invented syntax, no `COPY`/pseudo-imports/embedded UPLC (CBL-24/A7), no
cross-language leakage. The W3-specific minting-forms warning is not triggered: the
mint arm is dropped (recorded), not rendered with a v3-pragma-plus-mint-forms
composition. The route rejection is the sanctioned-form pre-lock rejection (§6), not an
unsanctioned construct.

## 3. Idiomaticity (quality) — clean

Reads as the same-template-family sibling of the W2-accepted CU-008 cabol (w2-r2
ACCEPT): identical banner architecture, the same `WS-OWN-HASH … VALUE SPACES`
disclosed placeholder with the CU-084 round-1 #151 rationale (:163-169), the same
census-then-read probe idiom, per-arm bind groups (`WS-BIND-SPEND` / `WS-BIND-BURN`,
:187-191) on the FC05/CU-024 pattern, verb-shaped paragraph `VALIDATE-EDITABLE-NFT`
(CBL-06/CBL-20), `CONTRACT-ID` derived from the unit id (CBL-20), `AUTHOR` the
uppercased lane id (CU-008:15 precedent), distinct reason literals per policy leg
(CBL-07), field renames `TOKEN-ID` / `DATA-PAYLOAD` / `IS-SEALED` disclosed with the
`DATA`-keyword collision justification (:30-37). Lane id `w3-cu-0016-cabol` matches
the W3 wave-wide 4-digit convention (surveyed all 20 W3 cabol headers this session:
`w3-cu-0014`-`w3-cu-0147`, all 4-digit). No non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — clean (no REJECT grounds)

Tested claims, all verified true this session:

- Artifact and source sha256 match the ask's pins (ran `shasum -a 256` on both).
- Vendored-Scalus Boolean encoding claim (:35-37, :129): verified —
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToData.scala:25`
  is exactly `given ToData[Boolean] = (a: Boolean) => constrData(if a then 1 else 0, …)`.
- "shipped V3 ScriptContext probe CALL table (src/cps/transform.ml dispatch table at the
  base pin)" (:69-71): all four used spellings verified present at the base-pin blob.
- "the compiler rejects a VALUE literal narrower than the PIC X(28) width"
  (:165-167): not re-derived, but the spelling is the CBL-30(3) sanctioned DO form and
  was prescribed and accepted in CU-008 w2-r2 — precedent-confirmed.
- "read probes fail closed on a missing output and on a hash-locked datum" (:116-118):
  verified — `mk_error "no output found at expected script-hash"` and
  `mk_error "matched output lacks inline datum"` (transform_v3_helpers.ml:4601, :4655).
- "census keys on the payment credential only" (:111-112): verified — the lookup tests
  credential tag 1 (ScriptCredential) and hash equality (transform_v3_helpers.ml:4659+;
  `count_tx_outputs_at_script` doc, transform.ml:3039-3044).
- Burn arm "field is bound at 162 but never consulted" (:42-44): verified against the
  source body (:163-169 reference only datum-derived names and `tx.mint`).
- LIMITATIONS "No parse/check run — the ask forbids running parsers/compilers; the
  controller verifies" (:19): consistent with VERIFICATION.md recording the controller's
  gate run; my reproduction matches VERIFICATION.md byte-prefix-exactly (§6). No fake
  verification data.
- SOURCE.md cabol block (:19-21): artifact path, header purpose `minting+spending`,
  provenance — all match the artifact header (:1-12).

The one overstated claim found (the "same predicate" / "exact" scoping of F-1) is a
fidelity-recording defect, not dishonesty: it is an argued justification that proves
incomplete on the continuation side, in an otherwise exhaustively disclosed artifact;
the remedy is wording (§7), and the behavior itself cannot be strengthened on this
surface.

## 5. License/provenance (blocking) — clean

Header carries every A1 field: unit-id (:1), corpus-row CC-0016 (:2), source-repo (:3),
pinned commit (:4), source-path (:5), source sha256 (:6), license MIT (:7; verified
against the corpus checkout LICENSE), purpose (:8), base commit (:9), date (:10), lane
(:11). `reviewer: queued` (:12) is correct for an artifact in its first review round
(CBL-30(1)). SOURCE.md carries the same fields (SOURCE.md:3-12, 19-21). MIT — no A8
concern.

## 6. Parse evidence (blocking) — clean; a6_confirmed = true

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>` via the installed
snapshot), exit 1, mechanical state `parse-rejected-route-prelock`, and the diagnostic
prefix `…cabol:195:36: examples/corpus-idiomatic/cardano-2026-08-29/`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.cabol
…/CU-016-cardano-foundation-template-editable-nft.cabol:195:36: …/CU-016-cardano-foundation-template-editable-nft.cabol:195:36: Syntax error
 195 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

The recorded diagnostic is a prefix truncation of the reproduced first line; exit and
state match. The failing form (`USAGE DATA TAG 0`, artifact:195) is LOCK-sanctioned
(LOCK:10) and fails identically at the baseline (sections/cabol.md:27-29 records LOCK's
own `10:36 Unknown keyword '0'` at base `2c2700dcc`). Every other locked-surface form
the artifact uses is authority-sanctioned (§2 table), so the A6 determination holds:
**a6_confirmed = true** — the rejection stems from sanctioned forms, reproduced and
logged. Environment note: `git log 2c2700dcc..HEAD -- src/` is nonempty (midnight and
DEF-A/DEF-B fixes), but `git diff 2c2700dcc..HEAD -- src/cabol/ src/parser/` is empty
(the cabol parse path is the baseline path), and the four probe spellings and usage
guards were verified in the base-pin blob itself (`git show 2c2700dcc:src/cps/transform.ml`),
so the reproduction is pin-faithful. Per the ask, no build was run; the installed
binary executed and was not reported missing or stale.

## 7. Exact corrections for the revise lane (F-1; recording-only — no behavior change)

1. **Artifact banner :124-127** — replace "the LINKAGE pins Constr 0 with arity 3, so
   pinning all three fields with data-equals is the same predicate" with the scoped
   version: the LINKAGE pins the **spending** datum's shape at the boundary decode, so
   three-field `data-equals` is whole-datum equality for the spending datum; the
   **continuation** datum is probe-read, and the read probes check only the
   inline-OutputDatum tag, not the continuation's own Constr tag or arity
   (`src/cps/transform_v3_helpers.ml:4644-4657`; no whole-datum read probe exists in the
   base-pin dispatch table). Record the slack: sealed accepts a re-tagged or
   wider-arity continuation whose three read fields match; unsealed pins field 0 with
   no shape/arity/type check on the remaining fields; the source rejects all of these
   at `.to[ReferenceNftDatum]` (EditableNftValidator.scala:150-151).
2. **Artifact banner :279-281** — apply the same scoping to the sealed-branch comment
   ("The LINKAGE pins Constr 0 arity 3, so pinning all three fields is whole-datum
   equality" → true for the spending datum; continuation tag/arity unpinned).
3. **Artifact banner :150-153 (net relation)** — move "the sealed/unsealed immutability
   predicates themselves" out of the "exact" list, or qualify it: exact up to the
   continuation datum's Constr tag and arity, which the field-read probes do not pin.
4. **LIMITATIONS.md cabol section** — add the matching bullet (the controller assembles
   LIMITATIONS from the lane's records; the corrected banner sentences carry the text).
   Same-genus adjudication to cite: `reviews/w3-r1/CU-013-…-cabol/REVIEW.md` F-1.

No other corrections. The purpose token order and the rung-(a) Spend posture were
adjudicated acceptable (§1); the Burn arm's fail-closed and the mint-purpose drop are
correctly recorded.

## Checks run (this session)

- `shasum -a 256` on the artifact → `fe8aa194…8374` (matches ask pin); on the corpus
  source → `bb77f806…2e59` (matches ask pin); on companions/authorities/precedents
  (see SHA256SUMS).
- `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`
  → exit 1, diagnostic as quoted in §6 (the ask's named check).
- `grep -n` for the four CALL spellings in `src/cps/transform.ml` → dispatch entries
  :3575/:3585/:3597/:3601; usage guards read at transform.ml:2850-2868 (data-constr-tag),
  :2968-2985 (data-equals), :3039-3056 (count-tx-outputs-at-script),
  :3349-3378 (read-output-datum-field-data literal-index guard).
- `git show 2c2700dcc…:src/cps/transform.ml | grep` → the same four spellings at the
  same dispatch lines and the literal-index guards at :2614/:2648/:3314-region of the
  base-pin blob.
- `sed`/`awk` reads of `src/cps/transform_v3_helpers.ml:4560-4700` →
  `read_output_datum_field_lookup` / `bounded_read_output_datum_field_lookup` semantics
  (first payment-credential match; fail-closed on missing output and non-inline datum;
  no continuation Constr-tag/arity check), key lines :4635-4657.
- Mechanical column-discipline scan of the artifact (awk; Area A col 8, Area B col 12+,
  `*` at col 7) → zero violations.
- `grep -n 'given ToData\[Boolean\]' …/scalus/ea3f939bdc3b/…/ToData.scala` → line 25,
  exact text as cited by the artifact.
- `grep -n APPEND-BYTES "docs/CABOL - Formal Grammar Specification.md"` → :209 (§6
  function catalogue).
- `grep -n LD-C3` / `SCRIPT-PURPOSE` in the Phase 8 HTML → :142, :496, :589.
- Precedent reads: CU-008 cabol artifact in full + its w2-r2 dossier (ACCEPT; token
  legs required to remain gapped); CU-024 cabol (`kept for shape` binds :176/:460/:541);
  CU-037 cabol (rung-(b) spend :136-137); CU-084 cabol (VALUE SPACES :50 region per
  CBL-30(3)); lane-id survey across all 20 W3 cabol headers.
- `grep -n "def mint\|def spend"` on BettingValidator.scala → spend :71, mint :261
  (CU-008 purpose-token order follows source order, as CU-016's does).
- `git log`/`git diff 2c2700dcc..HEAD -- src/` (read-only) → drift confined to
  midnight/DEF-A/DEF-B files; `src/cabol/` and `src/parser/` unchanged.
- MIT license re-verified: corpus checkout `…/cardano-templates/cbc86fc5d5a2/LICENSE:1`.
- Sibling w3-r1 dossier `CU-013-…-cabol/REVIEW.md` read for format and the F-1 genus
  precedent.

## Not checked

- The other four languages' artifacts and LIMITATIONS sections (out of scope: this
  review covers the cabol cell only).
- No corpus code executed; no `dune build`/`make` run (forbidden by the ask); the
  parse executable was present and ran — no missing/stale-executable condition arose.
- Byte-freshness of `_build/install/default/bin/cabol` against HEAD sources (rebuilding
  is forbidden); pin-fidelity of the reproduction is established via the unchanged
  parse path and the base-pin blob greps instead (§6).
- The original CU-084 round-1 finding #151 text (the VALUE-SPACES rationale is quoted
  from CBL-30(3) and the CU-008 w2-r2 acceptance, not from the CU-084 dossier itself).
- The compiler's internal APPEND-BYTES operand typing beyond its GRAMMAR §6 existence
  (the fixed-PIC-width boundary argument is structural and stands regardless).
- Off-chain drivers/tests of the editable-nft template (the corpus row's on-chain
  validator is the row subject; CBL-29 not in play).
