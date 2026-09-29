# Senior review — W5 round 1 — CU-060-pyth-crosschain-cardano-components × cabol

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true — the
base-commit route rejects the locked surface and the rejection is reproduced
below; every locked-surface form in the artifact is authority-sanctioned).

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md).
- Date: 2026-09-29. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.cabol
  (sha256 c023f0ac2cbafb956d72ec7e6b2bd082f4c329c4d728b4029c8e66e6decbd232 —
  re-verified this session).
- Source of record: pyth-network/pyth-crosschain @ 465e8dcb5592c57b4909a6cb933d58d6d6b50a43,
  lazer/contracts/cardano/validators/pyth_price.ak (sha256
  e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 —
  re-verified this session; read in full, 215 lines).

## Six rubric classes

### 1. Fidelity (blocking) — pass

Every policy-bearing literal, branch, operator and state transition of
pyth_price.ak is either traceable in the artifact or recorded in
LIMITATIONS.md; none is silently simplified.

Traced and verified against the corpus mirror dependency
pyth-lazer-cardano @ 217b5917228b (read this session):

- Message framing law (message.ak:63-72, cited by the banner as 64-70):
  magic `b9011a82` bytes 0-4 (message.ak:10,65 → artifact WS-MAGIC
  `PIC X(4) VALUE x"b9011a82"`, slice(0,4) at .cabol:258-261); 64-byte
  ed25519 signature at 4 (message.ak:66 → slice(4,64) at .cabol:297-298);
  32-byte key at 68 (message.ak:67 → slice(68,32) at .cabol:293-294);
  u16-LE size at 100/101 (message.ak:68 → INDEX-BYTES 100/101, lo + 256*hi
  at .cabol:275-282); payload from 102 consuming the whole input
  (message.ak:69 → total == 102 + size at .cabol:283-288, floor ≥ 102 at
  .cabol:271-274). Cross-checked arithmetically against the mirror's own
  test vector (message.ak:86: size bytes "1c00" = 28, total 130 = 102+28)
  and the pinned source's identical vector (pyth_price.ak:82).
- Signature leg (message.ak:50-54): verify(key, payload, signature) rendered
  in the same argument order (.cabol:292-299) via the shipped ternary
  (src/cps/transform_expr.ml:1125-1129 maps VERIFY-ED25519-SIGNATURE to the
  UPLC verify_ed25519 builtin); verdict spelling `WS-SIG-OK PIC 9 VALUE 0` +
  `IS NOT EQUAL TO 1` is byte-identical to accepted CU-051:184,277-281.
- Script-credential expect (pyth_price.ak:25): rendered as the boundary pin
  `03 REWARDED-CRED USAGE DATA TAG 1` (.cabol:230) — grounded in the repo's
  own substrate, src/kernel/sc_predicates.ml:94-95: "Credential =
  Constr 0 [B pkh] (PubKey) | Constr 1 [B script_hash] (Script)". A
  payment-key withdrawal rejects at the decode, matching the source's expect.
- Reject-all posture (final `REJECT BECAUSE` .cabol:332-333, no ACCEPT path):
  the correct CBL-28(b) rung. The three unrenderable trust legs are exactly
  the ones the source gates the stamp on (state.find pyth_price.ak:23-24,
  is_active_withdraw_script :26/:47-58, is_trusted message.ak:15-23,55), and
  DESIGN.md's Zero-withdraw trick section (read this session, lines ~130-142)
  confirms that a stamp accepted without real verification would let
  attacker-chosen bytes circulate as Pyth-attested prices. The mandatory net
  acceptance relation sentence is present (LIMITATIONS.md cabol §1: "accepts
  nothing; strictly stronger than the source").

Recorded gaps, each verified as genuinely unrenderable and honestly recorded
(LIMITATIONS.md cabol section, all source line cites checked):
state.find (state.ak:17-33 read; no reference-input probe in the shipped
registry — corroborated by accepted CU-213's own record, LIMITATIONS.md:10
"the reference-input value probe (218) is genuinely absent from the
registry"); is_active_withdraw_script / is_trusted interval-includes (no
range-containment verb; CBL-18/CU-027 gap class); publish branch dropped at
the LD-C3 boundary with the RegisterCredential tag honestly declared
unverifiable rather than guessed; pyth_id not relocated and no policy-id
literal fabricated (test_pyth_id at pyth_price.ak:116 is test scaffolding —
using it would violate CBL-04); Aiken test blocks (60-214) dropped per the
CU-041 disposition. Dual-purpose source: the rewarding branch is the declared
subject with the certifying publish branch recorded as the dropped
alternative — the rubric's purpose rule judges the recording, and the
recording is complete.

### 2. Surface legality (blocking) — pass

- The parse failure is at the locked TAG form itself: my reproduction fails
  at .cabol:199:36 (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — `Error: Unknown
  keyword '0'`), the same form and failure class as the locked fixture
  (LOCK:10 fails at 10:36 with the identical message; style guide §"Surface-
  baseline caveat"). This is A6 evidence, not a defect.
- Every form is sanctioned: tagged positional LINKAGE + FILLER + `*>` tails
  (LOCK:10-29); `04 … PIC X(28) USAGE BYTE-STRING` (LOCK:36 shape);
  `PIC S9(18) USAGE COMP-5` scratch (CBL-22); FUNCTION catalogue members
  SERIALISE-DATA / SLICE-BYTES / UN-B-DATA / HEAD-LIST / TAIL-LIST /
  LENGTH-BYTES / VERIFY-ED25519-SIGNATURE (docs/CABOL - Formal Grammar
  Specification.md:205-216); INDEX-BYTES absent from the grammar doc but a
  shipped extra with accepted precedent (CU-087:233, CU-213:514, CU-228,
  CU-229) — exactly as the banner discloses; hex VALUE literal (CU-213:250);
  serialise-emptiness sentinel `IS NOT EQUAL TO 128` (CU-087:266,
  CU-213:539, CU-229:726 — first CBOR byte 0x80 of an empty Plutus list);
  `MOVE REDEEMER TO` carrier + `05 WS-… USAGE DATA.` walk group
  (CU-087:163-164,225); bounded `PERFORM VARYING … END-PERFORM` with a
  declared literal bound (CBL-16), exceeding the bound rejects rather than
  truncates (post-loop sentinel check .cabol:312-319); word relationals
  (CBL-13); four distinct REJECT reason literals (CBL-07); no SCRIPT-PURPOSE
  on a tagged-linkage artifact (CBL-04); COMPILER-TARGET CARDANO-UPLC-V3
  (CBL-05); fixed columns match LOCK (01 at col 8, subordinate levels at
  col 11, sentences col 12, `*` at col 7 — awk-verified).
- `02 REWARDING-INFO USAGE DATA TAG 2` is a first use on this surface, flagged
  by the lane for reviewer confirmation. Confirmed: the TAG mechanism is
  CBL-09-sanctioned, the sibling tags are attested (CU-051:232 MINTING-INFO
  TAG 0; LOCK:34 SPENDING-INFO TAG 1), and the value 2 is pinned by the
  repo's own V3 ABI representation, src/common/plutus_v3.ml:64
  (`rewarding_tag = 2  (* Constr 2 [Credential] *)`). Sanctioned.
- No cross-language leakage in code; Aiken shapes appear only inside the
  comment banner, which is the FC05 long-form convention.

### 3. Idiomaticity (quality) — pass

Reads like the canonical set: numbered policy-step comments (CBL-23, FC04
convention); verb-shaped paragraph `VALIDATE-WITHDRAW` (CBL-20); CONTRACT-ID
`CU-060-PYTH-PRICE` derived from the unit id (CBL-20); WS- prefixed scratch
under named 01 groups (CBL-21), with the walk carrier shaped exactly like
CU-087's accepted `WS-PAIR-WALK`; distinct REJECT reasons; honest gap
annotations on every FILLER. No non-idiomatic-but-legal construct found that
warrants a rewrite suggestion.

### 4. Honesty (blocking) — pass

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited; none is overstated, none fabricated:

- Both sha256 pins re-verified independently (artifact and source).
- Reject-all verified by reading the artifact: no ACCEPT path exists.
- "Signature legs attest self-consistency only" — verified true: the key
  rides in the message and the trust list is unreachable on this surface.
- The dependency mirror exists exactly at
  repositories/pyth-network/pyth-lazer-cardano/217b5917228b and every cited
  line number in message.ak / pyth.ak / state.ak / pyth_state.ak / DESIGN.md
  was opened and matches (Pyth datum 4 fields at pyth.ak:31-36; config
  state_nft "Pyth State" at pyth_state.ak:16-17; find at state.ak:17-33).
- W5-selection.md row 60 confirms CC-0060 / Apache-2.0 / this unit.
- VERIFICATION.md's recorded diagnostic is byte-identical on its first line
  to my own independent reproduction (see checks).
- The lane-uncertainties block correctly flagged the two first-use encoding
  pins for reviewer confirmation; both were confirmable from the repo
  substrate (plutus_v3.ml, sc_predicates.ml).

### 5. License/provenance (blocking) — pass

Header block (.cabol:1-12) carries every A1 field: unit-id, corpus-row
CC-0060, source-repo, pinned commit, source-path, source-sha256, license
Apache-2.0 (permissive — A8 clean), base-commit 2c2700dcc…, date 2026-09-29,
lane w5-cu-060-cabol, reviewer `queued` (correct: this is the first review
round; the queued-plus-reviewer-id form is only for artifacts already through
an earlier round). SOURCE.md matches the header on all fields.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md records command (`_build/install/default/bin/cabol parse`),
exit 1, mechanical state `parse-rejected-route-prelock`, and the diagnostic. I
reproduced it: exit 1, first diagnostic line
`error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.cabol:199:36`
— identical to the recorded one, failing on the locked TAG form.

## Findings

No blocking findings; no revise items. Three non-blocking observations for
the controller's integration record:

1. (non-blocking, cosmetic) Lane id `w5-cu-060-cabol` is unpadded where the
   W3/W4 accepted majority zero-pads to four digits (`w4-cu-0087-cabol`,
   `w3-cu-0213-cabol`); the W5 wave itself is internally mixed
   (`w5-cu-159-cabol` vs `w5-cu-0143-cabol` in the same wave), so this
   deviates from no established wave convention, and coverage.jsonl was not
   readable here to check the canonical spelling. Controller may normalize
   at integration.
2. (non-blocking) VERIFICATION.md does not name who executed the recorded
   parse; the lane is forbidden to run it and the file states the controller
   verifies. The recorded diagnostic matches my independent reproduction
   exactly, so the data is genuine — only the executor attribution is
   implicit.
3. (non-blocking) `WITHDRAW-HASH` (.cabol:231-232) is declared but never
   procedurally read. This is intentional and correct: the TAG 1 pin on
   REWARDED-CRED is itself the enforcement of the source's
   `expect Script(hash)` (decode rejection of payment-key credentials), the
   honest locked-surface rendering; noting it so no later round mistakes it
   for dead code.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → c023f0ac2cbafb956d72ec7e6b2bd082f4c329c4d728b4029c8e66e6decbd232 (matches the ask).
2. `shasum -a 256` on the pinned source → e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 (matches the ask, SOURCE.md and the artifact header).
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.cabol` → exit 1, `error: [CABOL-SYNTAX-ERROR] …:199:36` + `Error: Unknown keyword '0'` (matches VERIFICATION.md; failure at the locked TAG form, same class as LOCK:10:36).
4. Read pyth_price.ak in full (215 lines); read the dependency mirror files message.ak (142 lines), pyth.ak (Pyth datum block), state.ak find block, pyth_state.ak config block, DESIGN.md Zero-withdraw section.
5. grep of the grammar §6 FUNCTION catalogue (docs/CABOL - Formal Grammar Specification.md:205-216): seven of the eight used functions catalogued; INDEX-BYTES not in the doc — shipped-extra status confirmed against accepted artifacts CU-087:233 / CU-213:514 / CU-228 / CU-229.
6. Substrate grounding: src/common/plutus_v3.ml:62-67 (rewarding_tag = 2, Constr 2 [Credential]; full ScriptInfo tag order), src/kernel/sc_predicates.ml:93-95 (Credential = PubKey Constr 0 | Script Constr 1), src/cps/transform_expr.ml:1125-1129 (VERIFY-ED25519-SIGNATURE ternary).
7. Precedent greps: CU-051 (reject-all posture :143,:291; MINTING-INFO TAG 0 :232; WS-SIG-OK spelling :184,:277-281), CU-087 (MOVE REDEEMER TO :225; WS-PAIRS/WS-PAIR-EL USAGE DATA :163-164; INDEX-BYTES :233; 128 sentinel :266), CU-213 (128 :539; hex VALUE :250; reference-input-probe-absent record in LIMITATIONS.md:10; serialise-emptiness "first CBOR byte 0x80" note), CU-229 (:726), CU-116 (one-LINKAGE-one-ScriptInfo LD-C3 idiom :44-46), CU-117 (credential union banner :59-60).
8. Lane-id and reviewer-field survey across all corpus-idiomatic cabol headers (conventions confirmed; see observation 1).
9. awk fixed-column layout check (col-7 comments, Area A col 8, Area B col 12, subordinate levels col 11 as LOCK).
10. W5-selection.md row 60 (CC-0060, Apache-2.0) and HARNESS.md baseline 2026-09-22 @ 2c2700dcc read.
11. Arithmetic cross-check of the framing law against the two embedded test vectors (message.ak:86, pyth_price.ak:82): offsets 0/4/68/100/101/102 and total = 102 + u16-LE size all hold.

## What I did NOT check

- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) are not present under
  lode/language-family/corpus-translation-2026-09-17/ in this tree (only
  HARNESS.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md, reviews/, sections/, waves/,
  WORK-ORDER-TEMPLATE.md exist there), so I could not cross-check the
  coverage row's canonical lane spelling or prior review rounds against the
  ledger. Nothing was written to any ledger.
- The other four language cells of CU-060 (pascard, adabasic, karda,
  cardalog) — out of scope for this review.
- No build was run (forbidden by the ask); the parse used the pre-existing
  _build/install/default/bin/cabol binary. No corpus code was executed.
- The aiken.lock etag / dependency-commit-derivability claim (lane
  uncertainty 4) was verified only to the extent that the mirror directory
  217b5917228b exists and its cited contents match; I did not attempt to
  derive the full dependency commit hash.
- UPLC execution semantics of the artifact (out of scope; the campaign's
  mechanical gate is the parse route at the base commit, which I reproduced).
