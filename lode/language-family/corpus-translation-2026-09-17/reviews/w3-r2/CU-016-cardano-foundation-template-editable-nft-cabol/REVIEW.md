# REVIEW (W3 round 2 — FINAL) — CU-016-cardano-foundation-template-editable-nft x cabol

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock
route rejects) — **a6_confirmed: true**; parse state `parse-rejected-route-prelock`
reproduced this session (exit 1, first diagnostic line
`…/CU-016-cardano-foundation-template-editable-nft.cabol:208:36: examples/corpus-idiomatic/cardano-2026-08-29/…`
then `Error: Unknown keyword '0'` at the LOCK-sanctioned `USAGE DATA TAG 0` form,
artifact:208 — the expected pre-lock rejection, same genus as LOCK's own `10:36`
baseline failure recorded in `sections/cabol.md:25-29`). All six rubric classes
pass. The round-1 REVISE finding (F-1, unrecorded continuation-datum probe
granularity plus an overstated "same predicate"/"exact" claim) is cured: all four
prescribed corrections applied exactly, recording-only, no behavior change; the
revision introduced no new defects (the added banner/LIMITATIONS text is itself
factually accurate — verified directly against the compiler source).

Round-1 diagnostic-note: the ask's expected first-diagnostic prefix
(`…cabol:195:36: examp`) matches the PRE-revision bytes; the F-1 banner corrections
added 13 lines above the LINKAGE, moving `01 SCRIPT-CONTEXT … TAG 0.` from :195 to
:208. VERIFICATION.md was re-gated post-revise (its own note: "re-gated post
w3-r1-revise 2026-09-28") and records `208:36`, which matches the current bytes and
my reproduction — the gate record is fresh, not stale.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.cabol`
- Artifact sha256: `03dfc0308cb7b7d342f00c486aa5084c7d7bea7b731c2f4e7155dacdd0c1998c`
  (matches the ask's pin; verified this session with `shasum -a 256`; differs from
  the round-1 artifact `fe8aa194…8374` exactly because the corrections were applied)
- Corpus row: CC-0016 (Cardano Foundation template — Editable NFT (Scalus); category
  Mutable / editable NFT; license MIT — re-verified this session: corpus checkout
  `…/cardano-templates/cbc86fc5d5a2/LICENSE:1` reads "MIT License")
- Source of record: `…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`,
  sha256 `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59`
  (matches the ask's pin; verified this session; read IN FULL, 199 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution
direction after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28; W3
review round 2 (campaign plan T-21/L-5 — this is the SECOND and final revise round;
per the ask, this ACCEPT is FINAL at this round). Reviewer is not the author lane;
the translator's and reviser's self-reports were never seen or requested (bias
control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md are
controller-assembled and were audited against reality; none credited as proof.

## 0. Round-1 corrections — verification on current bytes

Round-1 dossier: `reviews/w3-r1/CU-016-cardano-foundation-template-editable-nft-cabol/REVIEW.md`
(verdict REVISE, one finding F-1, four exact corrections in its §7).

1. Banner scoped rewrite of the "same predicate" claim → **applied-exactly**.
   Artifact :124-138 now reads "The LINKAGE pins the spending datum's shape at the
   boundary decode, so three-field data-equals is whole-datum equality for the
   spending datum; the continuation datum is probe-read, and the read probes check
   only the inline-OutputDatum tag, not the continuation's own Constr tag or arity
   (src/cps/transform_v3_helpers.ml:4644-4657; no whole-datum read probe exists in
   the base-pin dispatch table). Recorded slack: sealed accepts a re-tagged or
   wider-arity continuation whose three read fields match; unsealed pins field 0
   with no shape/arity/type check on the remaining fields; the source rejects all
   of these at .to[ReferenceNftDatum] (EditableNftValidator.scala:150-151)." —
   the round-1 §7.1 prescription, essentially verbatim.
2. Sealed-branch comment scoping → **applied-exactly**. Artifact :292-296: "Whole
   -datum equality holds for the spending datum (the LINKAGE pins its shape at the
   boundary decode); the continuation's Constr tag and arity are unpinned by the
   field-read probes (banner)."
3. Net-relation qualification → **applied-exactly**. Artifact :164-166: "on the
   sealed/unsealed immutability predicates exact up to the continuation datum's
   Constr tag and arity, which the field-read probes do not pin (slack above)" —
   the predicates moved out of the unqualified "exact" list.
4. LIMITATIONS.md cabol-section bullet → **applied-exactly**. LIMITATIONS.md:16 is
   the new "Continuation-datum shape slack (w3-r1 F-1; same genus as
   reviews/w3-r1/CU-013-…-cabol/REVIEW.md F-1)" bullet carrying the same scoping
   and slack text; :17's net-relation sentence carries the same "exact up to the
   continuation datum's Constr tag and arity" qualification.

The corrections were recording-only: the PROCEDURE DIVISION (:246-362) is
byte-for-byte the behavior round-1 described and adjudicated (census → read field 0
→ data-constr-tag branch → sealed three pins / unsealed one pin / non-Boolean
reject → Burn fail-closed → WHEN OTHER reject → single ACCEPT), and the LINKAGE
(:206-243) is unchanged — no behavior drift under the renumbering.

## 1. Fidelity (blocking) — clean

Source read in full this session (199 lines); every source citation in the banner
and LIMITATIONS re-checked against it: datum `ReferenceNftDatum` Constr 0 three
fields (:13-18); SpendRedeemer case order Spend=0/Burn=1 (:34-37); docstring
(:39-47); mint entry + seed parameter (:58-59); MustSpendSeed (:63-67); ref-output
inline-datum/preservation legs (:73-88); paired mint quantities (:91-100);
Burn-redeemer no-positive-mint (:101-110); spend entry (:118-124); datum required
`d.getOrFail(DatumRequired)` (:125, :188); own-input policy-id derivation
(:126-130); user-token presence (:137-141); continuation address (:144) and
quantity (:145-148); continuation inline datum (:150-152); sealed whole-datum
equality (:155-157); unsealed tokenId equality (:158-160); Burn arm binding
`userNftInputIndex` at :162 and never consulting it (the :162-170 body references
only datum-derived names and `tx.mint` — verified); burn quantity legs (:166-169);
CIP-68 labels `hex"000643b0"` / `hex"000de140"` (:175-180); error strings
(:183-197).

Translated legs verified against the source's semantics: datum presence
(source :125 → `IF REF-NFT-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "DATUM
REQUIRED"`, artifact :263, :359-360, message matching source :188); redeemer arm
selection (Constr 0/Constr 1/WHEN OTHER, artifact :265/:345/:355-356, matching the
enum case order); the continuation census+read proxy for :143-152 (count == 1 at
artifact :272-277; fail-closed inline read at :281-283); the isSealed branch as a
Constr-tag test ∈ {0,1} with non-Boolean rejection (artifact :288-291, :328, :340-342
— matching the vendored scalus Boolean encoding, §4); sealed = three field pins
(:297-326); unsealed = tokenId pin only (:332-339). Reason literals map 1:1 in
meaning to the source's spend-arm messages (MUST RETURN REFERENCE NFT ↔ :191,
SEALED NFTS ARE IMMUTABLE ↔ :193, TOKEN ID IS IMMUTABLE ↔ :194, DATUM REQUIRED ↔
:188); the two literals with no source counterpart ("SPEND REDEEMER NOT
RECOGNISED", "IS-SEALED IS NOT A BOOLEAN") spell the source's shape-decode
failures, which have no source message — presentation-only, and the Burn arm's
"BURN CANNOT BE VERIFIED WITHOUT TOKEN NAMES" is the recorded fail-closed posture's
own message.

Recorded gaps re-verified against reality this session (none silently dropped):

- Minting purpose drop (LD-C3 one-purpose LINKAGE): disclosed with the full mint
  arm content and the seed-parameter non-relocation rationale (banner :49-66;
  LIMITATIONS :9).
- Four CIP-68 quantity legs unexpressed (banner :84-101; LIMITATIONS :10-11): the
  APPEND-BYTES/fixed-PIC argument holds — APPEND-BYTES exists (GRAMMAR :209,
  verified) but a fixed PIC X(n) boundary leaf demands exactly n bytes; TOKEN-ID
  stays opaque USAGE DATA.
- Redeemer-carried indices kept for shape only (banner :102-108; LIMITATIONS :13):
  the literal-index usage guards are real — `src/cps/transform.ml:2657`
  "value-of-output-asset N must be an integer literal", `:2691` "value-of-input
  -asset N must be an integer literal" (current tree; same spellings verified in
  the base-pin blob by round-1), and `read-output-datum-field-data`'s own guard at
  `:3399-3404`.
- Address equality on the payment credential only (banner :109-112; LIMITATIONS
  :14): verified — `count-tx-outputs-at-script` "counting entries whose payment
  credential is a ScriptCredential matching script-hash"
  (src/cps/transform.ml:3082-3084); no address-equality probe in the dispatch
  table.
- Continuation census proxy with both strength directions (banner :113-123;
  LIMITATIONS :15).
- **F-1 correction (new text) factually accurate**: the read probe checks the
  OutputDatum inline tag (`datum_tag == 2`) and fails closed otherwise
  ("matched output lacks inline datum"), then projects the payload's fields via
  `PUnConstrData → PSndPair → access_field_at` WITHOUT pinning the payload's own
  Constr tag or arity — the inner `PFstPair` is never taken
  (src/cps/transform_v3_helpers.ml:4644-4657, working tree — citation is
  line-accurate; same semantics at the base pin, verified via
  `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml`). No whole-datum read
  probe exists in the base-pin dispatch table (verified: only
  `read-output-datum-field-{int,bytes,data}`, base-pin transform.ml :3583-3585).
- WS-OWN-HASH disclosed placeholder (banner :72-80, :175-180; net-relation sentence
  in LIMITATIONS :17 records the fail-closed placeholder-unresolved corner) — the
  CBL-30(3)/CU-084 spelling.
- Burn spend arm fail-closed with liveness loss stated (artifact :345-354;
  LIMITATIONS :12) — the correct CBL-28(b) rung: both legs need the
  unconstructible names.
- Net acceptance relation stated in both directions (banner :145-167;
  LIMITATIONS :17).

Purpose: `minting+spending` (header :8) — dual-purpose source, expressible purpose
(spending) rendered, minting honestly recorded as the gap (A9: judged as a
recording, per the ask). The round-1 adjudications (purpose-token order following
source declaration order :58-before-:118; Spend arm at CBL-28(a) with the
attack-shape sentence recorded) were re-read and stand — nothing new either way.

## 2. Surface legality (blocking) — clean

Authorities re-verified this session: LOCK sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
(style-guide pin, matched); Phase 8 HTML sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
(matched). Forms itemized:

- Four divisions in order + `END CONTRACT CU-016-EDITABLE-NFT.` (:13, :169-171,
  :173, :206, :245, :362 — grep-verified) — CBL-01; LOCK:1-7,55.
- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO
  USAGE DATA TAG 0.` (:208-209 ≡ LOCK:10-11); sixteen `03 FILLER USAGE DATA. *>`
  TxInfo slots in V3 positional order (:210-225, order matches LOCK:12-29;
  FILLER-everywhere is the sanctioned skip form, CBL-09); `02 REDEEMER USAGE
  DATA.` (:228 ≡ LOCK:31); `02 SPENDING-INFO USAGE DATA TAG 1.` + `03
  SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` +
  `04 TX-INDEX USAGE INTEGER.` (:230-233 ≡ LOCK:34-37; TAG 1 is the one purpose
  declaration, LD-C3).
- No `SCRIPT-PURPOSE.` anywhere (grep: the only hit is the banner sentence stating
  its absence, :51); purpose stated in the banner (:8) — CBL-04.
- `03 REF-NFT-DATUM USAGE DATA TAG 0 OPTIONAL.` with three opaque `04 USAGE DATA`
  leaves (:240-243) — LOCK:40 shape; opaque DATA leaf per the CU-008 PLAYER-2
  convention.
- `IF REF-NFT-DATUM IS NOT OMITTED` (:263 ≡ LOCK:47).
- `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 (binds)` / `WHEN CONSTR 1
  (binds)` / `WHEN OTHER` / `END-EVALUATE` (:264-357) — FC05:68-88 canonical form
  (re-verified this session: `EVALUATE MATCHING VAULT-DATUM` / `WHEN CONSTR 0
  (TL-OWNER-PK, TL-UNLOCK-TIME)`), with per-arm bind groups declared in DATA
  DIVISION (`WS-BIND-SPEND`/`WS-BIND-BURN`, :200-204 ≡ FC05:43-46) — CBL-15.
- The four CALL spellings all present in the dispatch table with matching usage:
  `count-tx-outputs-at-script` (base-pin transform.ml:3575; guard :3082-3098
  current), `read-output-datum-field-data` (:3585 base pin; guard :3392-3405
  current — literal field indices 0/1/2 as used), `data-constr-tag` (:3597 base
  pin; its doc explicitly admits "a Data field of a LINKAGE record" as operand,
  current :2893-2898 — covering `USING IS-SEALED OF REF-NFT-DATUM`), `data-equals`
  (:3601 base pin; two raw-Data operands, returns 1/0, current :3011-3027 — the
  artifact's USAGE DATA operands conform).
- Qualified `OF` references (:289, :299, :310, :321, :334) — CBL-12; LOCK:48-51.
- Word relationals only (`IS NOT EQUAL TO` / `IS EQUAL TO`, :274, :291, :301,
  :312, :323, :328, :336) — CBL-13; the `==`/`{`/`}` grep hits are exclusively
  inside banner comments quoting the Scala source, which is comment text, not
  code.
- `REJECT BECAUSE "<literal>"` on every policy branch with distinct literals;
  single `ACCEPT` after `END-EVALUATE` (:358) — CBL-07.
- PIC conventions: `PIC X(28)` hash placeholder, `PIC X(32)` tx-id,
  `PIC S9(18) USAGE COMP-5` counters/indices — CBL-22; `VALUE SPACES` placeholder
  is the CBL-30(3) DO form.
- Column discipline mechanically clean: awk scan — every code line conforms to
  Area A (col 8) or Area B (col ≥ 12), all 235 comment lines carry `*` at col 7,
  zero col-1 asterisks, zero tabs (CBL-02/CBL-23).
- No minting teaching forms (`Context.Tx.MintsExactlyOne` /
  `Context.Tx.AuthoritySpent` — grep: absent; the W3 warning is not triggered:
  the mint arm is dropped and recorded, not rendered); no `COPY`, no
  pseudo-imports, no embedded UPLC, no host-language paths in code (A7/CBL-24);
  no cross-language leakage.

## 3. Idiomaticity (quality) — clean

Same-template-family sibling of the W2-accepted CU-008 cabol banner architecture;
FC05 bind-group idiom on the redeemer dispatch; verb-shaped paragraph
`VALIDATE-EDITABLE-NFT` and `CONTRACT-ID` derived from the unit id (CBL-20);
`WS-`-prefixed scratch (CBL-21); numbered policy-step comments (:248-261,
CBL-23); distinct reason literals per leg (CBL-07); lane id `w3-cu-0016-cabol`
matches the wave-wide convention (spot-checked siblings `w3-cu-0014-cabol`,
`w3-cu-0048-cabol`, `w3-cu-0147-cabol`; w1/w2 peers carry their own wave ids);
field renames TOKEN-ID / DATA-PAYLOAD / IS-SEALED disclosed with the
keyword-collision rationale (:30-37). No non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — clean (no REJECT grounds)

Companion claims audited this session, all verified true:

- Artifact and source sha256 match the ask's pins (ran `shasum -a 256` on both).
- Vendored-Scalus Boolean encoding (banner :33-37, :140-143; artifact tag test
  :288-291): verified — `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/
  shared/src/main/scala/scalus/uplc/builtin/ToData.scala:25` is exactly
  `given ToData[Boolean] = (a: Boolean) => constrData(if a then 1 else 0, mkNilData())`.
- "shipped V3 ScriptContext probe CALL table … at the base pin" (banner :68-71):
  all four spellings verified in the base-pin blob (`git show 2c2700dcc…:src/cps/
  transform.ml` → :3575/:3585/:3597/:3601).
- "read probes fail closed on a missing output and on a hash-locked datum"
  (banner :116-118): verified — `mk_error "no output found at expected
  script-hash"` and `mk_error "matched output lacks inline datum"`
  (transform_v3_helpers.ml:4601/:4688 and :4655).
- "the census below keys on the payment credential only" (banner :111-112;
  LIMITATIONS :14): verified (transform.ml:3082-3084).
- "value-of-input-asset / value-of-output-asset take a compile-time integer
  literal index" (banner :102-104; LIMITATIONS :13): verified
  (transform.ml:2657/:2691, plus the read-probe's own guard :3399-3404).
- F-1 corrected text (banner :124-138; LIMITATIONS :16): every factual element
  verified directly (§1) — the citation `transform_v3_helpers.ml:4644-4657` is
  line-accurate in the working tree and the semantics hold at the base pin too;
  "no whole-datum read probe exists in the base-pin dispatch table" verified.
- Burn arm "bound at 162 but never consulted" (banner :42-44; artifact :346-347):
  verified against the source body.
- SOURCE.md cabol block (path, purpose `minting+spending`, provenance): matches
  the artifact header (:1-12) and the verified pins.
- LIMITATIONS "No parse/check run — the ask forbids running parsers/compilers;
  the controller verifies" (:20): consistent with VERIFICATION.md recording the
  controller's re-gated run; my reproduction matches it (§6). No fake
  verification data.
- The round-1 overstated claim ("is the same predicate" / unqualified "exact") is
  gone from both the banner and LIMITATIONS — the honesty concern that drove the
  REVISE is cured, and no new overstatement was introduced by the revision (I
  re-read all new text against the compiler and the source).

## 5. License/provenance (blocking) — clean

Header (:1-12) carries every A1 field: unit-id, corpus-row CC-0016, source-repo,
pinned commit, source-path, source sha256, license MIT, purpose, base commit,
date 2026-09-27, lane, and `reviewer: queued` + prose — correct for an unaccepted
artifact at this round per the ask (CBL-30(1)). SOURCE.md carries the same fields
(:3-12, :19-21). MIT re-verified against the corpus checkout LICENSE ("MIT
License", :1) — no A8 concern.

## 6. Parse evidence (blocking) — clean; a6_confirmed = true

VERIFICATION.md (cabol section) records command (`dune exec cabol -- parse
<artifact>` via the installed snapshot), exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post w3-r1-revise 2026-09-28), and the
diagnostic prefix `…CU-016…cabol:208:36: examples/corpus-idiomatic/cardano-2026-08-29/`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.cabol
…/CU-016-cardano-foundation-template-editable-nft.cabol:208:36: …/CU-016-cardano-foundation-template-editable-nft.cabol:208:36: Syntax error
 208 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

First diagnostic line and exit match VERIFICATION.md's record exactly. (The ask's
quoted `195:36` prefix is the pre-revision line number — see the header note; the
recorded gate matches the current bytes, which is what the law requires.) The
failing form is LOCK-sanctioned (LOCK:10, CBL-09) and fails identically to the
LOCK baseline (style guide's own A6 caveat: exit 1, `Unknown keyword '0'` at
`10:36`). Every other locked-surface form the artifact uses is
authority-sanctioned (§2 table), so **a6_confirmed = true**: the rejection stems
from sanctioned forms, reproduced and logged. Environment note:
`git diff 2c2700dcc..HEAD -- src/cabol/ src/parser/` is empty (the parse path is
the baseline path); transform.ml/transform_v3_helpers.ml drifted since the pin
(midnight/DEF work), but every compiler claim the artifact makes was verified in
the base-pin blob itself where it matters (dispatch table, guards) and in the
working tree where the citation is bare (helpers :4644-4657, line-accurate).
Per the ask, no build was run; the installed binary executed and was not
missing or stale.

## Checks run (this session)

- `shasum -a 256` on the artifact → `03dfc030…998c` (matches the ask's pin) and
  on the corpus source → `bb77f806…2e59` (matches the ask's pin); also on LOCK
  (`e04afa5e…e379e3c`, matches the style-guide pin) and the Phase 8 HTML
  (`454ed2ab…f9bf4`, matches).
- `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
  diagnostic as quoted in §6 (the ask's named check).
- `git show 2c2700dcc…:src/cps/transform.ml | grep` → the four CALL spellings at
  :3575/:3583-3585/:3597/:3601 and no whole-datum `read-output-datum` probe in
  the base-pin dispatch table.
- Reads/greps of current `src/cps/transform.ml` → data-constr-tag doc + guard
  (:2893-2907, LINKAGE-record operand admitted), data-equals (:3011-3027),
  count-tx-outputs-at-script (:3082-3098, payment-credential keying),
  read-output-datum-field-data literal-index guard (:3392-3405),
  value-of-output/input-asset literal-index guards (:2657/:2691).
- Read of `src/cps/transform_v3_helpers.ml:4575-4704` → bounded read-probe
  semantics (first payment-credential match, inline-tag-only check, field
  projection without Constr-tag/arity pinning, fail-closed errors); `git show`
  grep of the base-pin blob → same semantics present.
- Full read of EditableNftValidator.scala (199 lines); MIT LICENSE head.
- Mechanical column/tab/asterisk scans of the artifact (awk/grep; §2) → zero
  violations; structural skeleton grep (divisions, END CONTRACT); banned-form
  greps (SCRIPT-PURPOSE, MINTING-POLICY-OF, minting teaching forms, COPY, C
  operators) → only the banner sentence documenting SCRIPT-PURPOSE's absence.
- ToData.scala:25 read (sed) → exact cited text.
- `grep APPEND-BYTES "docs/CABOL - Formal Grammar Specification.md"` → :209.
- FC05 `ref.cabol` EVALUATE MATCHING region read (:68-88); W3 lane-id spot check
  (CU-014/CU-048/CU-147).
- Round-1 dossier read in full; each of its four corrections diffed against the
  current bytes (§0).
- `git diff --stat 2c2700dcc..HEAD -- src/cabol/ src/parser/` → empty;
  `-- src/cps/transform.ml` / `-- src/cps/transform_v3_helpers.ml` → drifted
  (recorded in §6 as environment context).

## Not checked

- The other four languages' artifacts and LIMITATIONS sections (out of scope:
  this review covers the cabol cell only; their VERIFICATION entries were not
  re-gated by me).
- No corpus code executed; no `dune build`/`make` run (forbidden by the ask); the
  parse executable was present and ran — no missing/stale-executable condition
  arose.
- Byte-freshness of `_build/install/default/bin/cabol` against HEAD sources
  (rebuilding is forbidden); pin-fidelity of the reproduction rests on the
  unchanged `src/cabol`/`src/parser` since the base pin plus the base-pin blob
  verifications.
- The CU-084 round-1 dossier's #151 text itself (the VALUE-SPACES rationale is
  credited via CBL-30(3) and the CU-008 w2-r2 acceptance, as in round 1).
- The compiler's APPEND-BYTES operand typing beyond GRAMMAR §6 existence (the
  fixed-PIC-width boundary argument is structural).
- Off-chain drivers/tests of the editable-nft template (the on-chain validator is
  the row subject).
