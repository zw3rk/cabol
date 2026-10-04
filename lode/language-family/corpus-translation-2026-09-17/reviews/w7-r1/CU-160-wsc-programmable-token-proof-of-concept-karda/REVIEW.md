# Senior review (W7 round 1) — CU-160-wsc-programmable-token-proof-of-concept × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six rubric
classes. The route rejects the artifact at the campaign base commit (`karda check`
exit 1 with `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
reproduced by me byte-identical to `VERIFICATION.md:40` **and** to the locked
fixture's own baseline rejection, check 4/5), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The source module
hosts three validators of the WSC mini-ledger (base spend :793-821, global transfer
stake validator :1283-1389, seize stake validator :1405-1446 — all line ranges
re-verified against my own full read of the pinned 1948-line Haskell file); the
artifact takes the KRD-17 **no-export** posture (rewarding purposes unstatable,
KRD-15(2); base spend datum-blind so the required-Just datum type cannot be honestly
declared, KRD-15(3) — both grounds re-derived by me, §1/§4) and renders six pure
Boolean decision kernels over relocated parameters, the CU-052/CU-083/CU-088
accepted device. Every kernel was checked operator-by-operator against its source
span; every unrendered policy leg is recorded twice (artifact slash-header and
`LIMITATIONS.md` karda section :54-73) with line citations I re-verified one by one.
Three non-blocking observations (§7) are controller-owned; **none requires an
artifact line change**.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.karda` — 245 lines (`wc -l`), sha256 `d4fe19704fb6e3e2ad6d8a6e7c5c204bc069b9d59dd28b44155561002a5472d0` = the hash the ask names (my `shasum -a 256`, check 1). `git status --porcelain` on the unit directory is empty (check 16); the file is committed at `0851e64b7` ("campaign(w7): author 135 makeup-wave artifacts — 135/135 lanes, r1 gate clean") — unmodified by me.
- **Corpus source of record (read in full, 1948 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/input-output-hk/wsc-poc/2e815a1c034b/src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs` — sha256 `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e` = the expected value in the ask, in the artifact header (:6) and in `SOURCE.md:10` (check 2). Read and hashed only; **no corpus code executed**.
- **Corroboration read:** sibling `SmartTokens/Types/ProtocolParams.hs:55-70` of the same pinned snapshot — the `ProgrammableLogicGlobalParams` declaration the artifact's "fields 3 and 4" claim turns on (check 7); read for facts only, off-surface, exactly as the artifact itself flags it (:69-70).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (89 lines; karda section :54-73, uncertainties :73), `VERIFICATION.md` (47 lines; karda section :35-40) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines, sha256 `5a09e1eddb4cc1ffdc6863415e18c284cdc33bf7585c6182f27fc693f2960772`); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims); Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims; regions read this session: the Karda freeze paragraph ~:1266-1270 with the frozen extension list, the Karda actions / LD-K1/K2/K3 section ~:865-988 incl. the LD-K1 reduction fragment and the adapter/datum module shapes, the open-decisions list ~:1280-1282); `REVIEW-RUBRIC.md` (80 lines). FC00-FC07 canonical example dirs consulted (`examples/family/contracts/FC03-multisig-threshold` threshold idiom per KRD-08 citation).
- **Precedents read (accepted-prior-wave context per the ask):** `CU-052-cip-113-programmable-tokens-core.karda` (W3-r1 ACCEPT dossier — no-export posture and the `+/atom=list` kernel idiom), `CU-088-linked-list.karda` (W4 — the bind-then-return kernel shape and scalar `&`), `CU-083-withdraw-zero-stake-validator.karda` (relocated-parameter kernel device), `CU-060`/`CU-166`/`CU-228` `.karda` + the CU-228 W5-r1 review's explicit scalar-`&` adjudication, `CU-115-teddyswap-uada.karda` (same-wave sibling, convention context only, not credited as sanction).
- **Campaign ledger (read-only, for row facts):** `units.jsonl` row CC-0160 (license `unknown`, category "Programmable tokens", PROMOTED 2026-09-23 by explicit user license decision), `coverage.jsonl` karda row (`state: authored-pending-review`, `reviewer: queued`, lane `w7-cu-0160-karda`, artifact sha256 = the ask's hash), `waves/W7-makeup-selection.md` (lists CU-160 as promoted 2026-09-23).

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), reasoning **max**,
  **fresh context**. Date **2026-09-30** (ask-pinned reviewer date; host clock reads
  2026-10-02). Review provider per the user's **2026-09-28 direction** (fourth
  substitution, CLAUDE.md) after the Kimi allowance was exhausted. Campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (plan T-21).
  Reviewer is not the author lane; the translator's self-report was neither in the
  repo nor requested nor reconstructed (plan §9 bias control).

## §1 Fidelity (blocking) — PASS

Source read in full (1948 lines). The module's policy-bearing decisions and their
disposition in the artifact:

| Source decision | Span (re-verified) | Disposition |
|---|---|---|
| Base-spend delegation: withdrawal entry at redeemer-witnessed index must carry the credential the redeemer tag claims (`witnessed #== claimed`, tag dispatch `punsafeCase witnessTag [globalCred, seizeCred]`) | :810-821, data :786-791 | **rendered** — `delegationWitnessMatch` (:151-154) `witnessedCredential=claimedCredential` |
| Pubkey-owner witness: owner key among signatories (`psignedByInline`, unrolled first-two + `pelem` fallback) | :95-113, call :442-447 | **rendered** — `pubkeyOwnerWitnessed` (:166-169) `ownerPkh in signatories`; the unrolling is cost engineering, correctly so characterized (:161-163) — membership is the semantics |
| Transfer-script invocation: node script equals cached adjacent witness OR withdrawal credential at the proof's witnessed index | :1009-1015 | **rendered** — `transferLogicInvoked` (:181-185) `hits:+/nodeTransferScript=invocationCandidates; invoked:hits>=1;` — at-least-one over the two candidates is exactly the source disjunction; a miss on both yields 0 ≥ 1 = false = reject |
| Negative-proof covering interval: `nodeKey < currCS` **and** `currCS < nodeNext` (transfer neg arm dispatch :990-991 + :994; mint NonMember :1108-1112, both inequalities live) | :990-994, :1108-1112 | **rendered** — `negProofNodeCovers` (:196-201) `nodeKey<policyCS` & `policyCS<nodeNext`, conjoined by scalar `&` |
| Positive-proof key identity: `nodeKey #== currCS` ("directory proof mismatch") | :1016 | **rendered** — `posProofKeyMatches` (:210-213) `nodeKey=policyCS` |
| Seize issuer witness: node's issuer-logic script equals withdrawal credential at redeemer-witnessed index | :1441-1443 | **rendered** — `issuerScriptInvoked` (:221-224) `issuerScript=witnessedCredential` |
| State-token authentication (`phasCSH`/`phasCSHOrFalse`) | :840-843, :860-866, calls :995/:1017/:1111/:1444 | recorded (LIMITATIONS :64) — first-non-Ada extraction is value traversal, KRD-15(5); the equality operator family itself is rendered in kernels |
| Whole TransferAct accounting: params resolution :912-926/:1300-1306, input aggregation with owner witnessing :374-519, directory-proof walk :947-1039, mint/burn classification :1073-1123/:1327-1366, output containment :597-752 | as listed | recorded (LIMITATIONS :58, :60, :61; artifact :77-95) — needs input/output/reference-input/withdrawal/mint/value-map views (KRD-15(5),(6)) and Value builtins with no locked counterpart |
| Script-owner witnessed-index equality :448-472 | :448-472 | recorded (LIMITATIONS :61 — "only the pubkey-owner membership arm is rendered"); structurally the same decision as `delegationWitnessMatch` but its fetch is unspellable; selective kernel rendering is the accepted CU-052 pattern (1 of 6 decisions rendered there) |
| Whole SeizeAct path: corresponding-pair preservation :1555-1611/:1628-1689, single-policy signed delta + ada top-up + non-contamination :1832-1947, token containment :1505-1537 | as listed | recorded (LIMITATIONS :62; artifact :102-117) — ada top-up arm additionally needs the empty-byte-string literal, KRD-12 (:110-111) |
| `pisRewardingScript` withdraw-zero self-checks | :1374, :1436 | recorded (LIMITATIONS :66; artifact :118-120) — script-info inspection, KRD-15(6) |
| Redeemer unions + cross-arm rejections (SeizeAct→global :1388-1389; TransferAct→seize :1413) | :786-791, :1133-1172, :1388-1389, :1413 | recorded (LIMITATIONS :59; artifact :48-59) — constructor dispatch is pre-lock only, KRD-15(4) |
| Validator parameters `globalCred`/`seizeCred` (:793), `protocolParamsCS` (:1283, :1405) | as listed | recorded as named contract parameters (LIMITATIONS :65) — no identity-literal spelling (KRD-12), no datum module on the no-export path (KRD-19(3)) |
| Host-side redeemer constructors (strict-increase rejections :1186-1196; `mkSeizeAct*` :1208-1237) | as listed | recorded (LIMITATIONS :66) — scalar subtraction, the CU-105 record |
| `pisScriptInvokedEntries` dead helper | :339-358 | recorded as dead with the source's own note quoted ("NOTE: no validator calls this any more", :339 — verified verbatim in my read) |
| Prose worked-example block | :1691-1757 | recorded as spec-not-policy (LIMITATIONS :68; CU-083 docstring precedent) |

No silent simplification found: every policy leg is either rendered or recorded, and
the recorded lists match my own full-source enumeration (the module is otherwise
cost-engineering machinery — `pcondsAll`, hybrid phase/builtin accumulation :477-519,
wholesale-move/builtin containment fast paths :695-752 — carrying no independent
policy, which the artifact also states, :82-84, :91-92).

**Purpose (A9):** the source is a genuine dual/tri-purpose module (three validators).
The artifact's header declares `spending+rewarding` (:8) and registers **no entry**;
the two rewarding endpoints are recorded unrendered, the spending endpoint's
delegation decision is rendered as a kernel. This is the expressible-purpose-with-gap
case the ask directs me to judge by its recording — the recording is complete and
accurate. Net acceptance relation stated and correct: no entry ⇒ accepts nothing ⇒
**strictly stronger than the source, never weaker** (artifact :226-239; LIMITATIONS
:70) — the KRD-17-required sentence is present in both places.

## §2 Surface legality (blocking) — PASS

The artifact's complete code surface is 20 non-comment lines in 6 lambdas (extracted
via awk, check 9). Forms used, each with sanction or accepted-precedent attestation:

- slash comments, one `/` per line — fixture :1; KRD-02; authority ~:983-985.
- q bindings `name:expr;` and lambdas `{[a;b] … };` — fixture :3-7; KRD-15 sanctioned list.
- `=` equality (atom=atom) — "comparisons", KRD-15; fixture-adjacent `>=` :5.
- elementwise atom=list `=` feeding `+/` — accepted CU-052 kernel `coveredCount:+/ownRegistryNodeIdx=proofNodeIndices;` (W3-r1 ACCEPT, verified read).
- `in` membership — fixture :4; KRD-10.
- `<`, `>=` comparisons — KRD-15 "comparisons"; fixture :5.
- scalar infix `&` between Boolean atoms — the corpus-attested family idiom: accepted CU-088 `.karda` (`gate:movedCount>=1; gate };` shape and `&` conjunctions), CU-060, CU-166, CU-228; explicitly adjudicated in the accepted CU-228 W5-r1 review ("the scalar infix `&` … the scalar form is the corpus-attested family idiom — accepted W4 CU-088 … I verified in the Phase 8 authority…"). CU-160's LIMITATIONS/uncertainty framing is consistent with that attestation.
- `+/` reduction with `>=` threshold — KRD-08; authority LD-K1 fragment (~:878-881); FC03 :30-32.
- bare-binding final expression (not `1b`) — the locked fixture's `1b` terminus governs *entry policies*; the authority's own adapter lambdas end in call expressions (`unwrapJust`, ~:908-916), and accepted kernel rows CU-052/CU-088 end in expressions. These kernels are contract records, not registered policies.
- **no** `imports:`/`module`/combinator/`exportValidator` — the KRD-17 permitted no-export rung for whole-policy-inexpressible rows, with accepted precedents CU-052/CU-053 (W3-r1) and CU-083/CU-201; the datum-blind ground is verified true (see §4).

No cross-language leakage: no percent comments (KRD-02/DON'T), no `plutus: v3`
preamble or `on Tag:` dispatch (KRD-01, KRD-15(4)), no `if/then/else` (KRD-07),
no COBOL/Pascal/Prolog vocabulary, no Unicode glyphs (KRD-13), no invented syntax,
no fabricated literals (A7: the two credentials and the policy CS are named
parameters, never spelled as placeholder strings — KRD-12/KRD-19(3)).

**Route behavior (A6):** the route is not the legality test. The artifact exits 1 at
line 1 column 1 — the identical diagnostic the locked fixture itself produces
(check 5), i.e. the pre-lock route rejecting the sanctioned locked surface (slash
comments), which is evidence, not a defect (rubric §5; style-guide verification note
2026-09-22).

## §3 Idiomaticity (quality) — PASS, no findings

- Kernel names lowerCamelCase (`delegationWitnessMatch`, `pubkeyOwnerWitnessed`,
  `transferLogicInvoked`, `negProofNodeCovers`, `posProofKeyMatches`,
  `issuerScriptInvoked`) — KRD-11, fixture `claimLogic`.
- Per-leg bindings short lowercase (`match`, `witnessed`, `hits`, `invoked`,
  `belowCovered`, `aboveCovered`, `covers`, `matches`) — KRD-11.
- Threshold-count disjunction via `+/` then `>=` — the canonical KRD-08/FC03 idiom,
  same spelling as accepted CU-052.
- Bind-then-return kernel shape — identical to accepted CU-088
  (`matches:assetName=rootKey; matches };`).
- Doc-comment discipline: each kernel carries a slash block stating the source span,
  what arrives by parameter, and the `1b:`/`0b:` reading — matches CU-052/CU-115
  convention; per-kernel prose is the campaign's established density.
- Structure: 12-key provenance block first in A1 order, narrative, recorded items,
  kernels, net-acceptance closing — the accepted CU-052 file shape.

No non-idiomatic-but-legal construct found; no rewrite suggestions.

## §4 Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (karda sections :36-40, :54-73)
audited against primary evidence; the self-report was not available to me and none of
it is credited as proof:

1. **"the base spend is datum-blind in the source"** (artifact :38-40, LIMITATIONS :57)
   — TRUE, re-derived: `mkProgrammableLogicBase` (:793-821) takes
   `(globalCred, seizeCred, ctx)`, walks `ctx` fields by hand (redeemer :804, wdrls
   :810), and never reads a datum or names a datum type. The KRD-15(3) consequence
   (locked combinator fixes a required-Just datum type — fixture :10-13, authority
   ~:920/934-935) is correctly cited; registering a spending entry would fabricate a
   datum — the no-export ground holds.
2. **"no rewarding combinator exists in the locked surface (KRD-15(2))"** — TRUE: I
   read the Phase 8 freeze paragraph (~:1266-1270): the frozen extension list is
   exactly `module`, top-level `imports:`, namespace resolution, `constrType`,
   `cast`, `spendingValidator`, `exportValidator`.
3. **"pisScriptInvokedEntries … dead in the source (line 339 …)"** — TRUE: :339
   reads `-- NOTE: no validator calls this any more.` verbatim.
4. **Cross-arm rejections ":1388-1389, :1413"** — TRUE:
   `PSeizeAct{} -> ptraceInfoError "global validator does not handle SeizeAct…"`
   (:1388-1389) and `PTransferAct{} -> ptraceInfoError "seize validator invoked with
   TransferAct"` (:1413).
5. **Sibling-file claim** "fields 3 and 4 of the ProgrammableLogicGlobalParams
   reference datum (Types/ProtocolParams.hs:61-66)" (artifact :68-70) — TRUE
   (check 7): the declaration at :61-66 has fields `directoryNodeCS`,
   `progLogicCred`, `globalLogicCred`, `seizeLogicCred` — the global/seize
   credentials are fields 3 and 4.
6. **Line-range citations** in LIMITATIONS :56-68 and the artifact header — all
   spot-verified against my full read (:754-821, :1273-1389, :1391-1446, :786-791,
   :1133-1140, :1142-1172, :374-519, :597-752, :947-1039, :1073-1123, :912-926,
   :1186-1237, :840-866, :207-245, :261-306, :319-324, :1505-1537, :1555-1611,
   :1832-1947, :1691-1757 — all accurate).
7. **License** recorded verbatim `unknown` (header :7, SOURCE.md :11) — matches
   `units.jsonl` row CC-0160 (`license: "unknown"`, PROMOTED 2026-09-23 by explicit
   user decision). Per the ask I judge the disclosure, not the settled license
   question: disclosed verbatim, nothing invented or upgraded. PASS.
8. **"Route check not run [by the lane]; the controller verifies"** (artifact
   :241-245, LIMITATIONS :71) vs `VERIFICATION.md:35-40` recording exit 1 —
   consistent, not contradictory: the controller's W7 r1 mechanical gate (commit
   `0851e64b7` "135/135 lanes, r1 gate clean") produced the record; the lane did not.
   The recorded diagnostic matches my own reproduction exactly (check 4). No fake
   verification data.
9. **Net acceptance relation** ("accepts nothing, rejects nothing; strictly
   stronger, never weaker") — correct for a no-entry artifact, and honestly phrased
   as "kernels are contract records, not entries".
10. **SOURCE.md "5/5 provenance_ok"** — controller-assembled claim; I independently
    re-verified this lane's own provenance (hashes, repo, pin, path) but not the
    other four lanes' (out of scope for this cell).

No overstated fidelity, no missing limitation, no fabricated evidence. Not REJECT
territory on any axis.

## §5 License/provenance (blocking) — PASS

Header (:1-12) carries all twelve A1 keys in the accepted order (matches accepted
CU-052's shape exactly — verified by side-by-side key extraction): unit-id ✓,
corpus-row `CC-0160` ✓ (= units.jsonl), source-repo/pin/path ✓, source-sha256 ✓
(verified by me), license `unknown` ✓ (verbatim row value), purpose ✓, base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (= ask, = coverage row), date
`2026-09-30` ✓ (wave date), lane `w7-cu-0160-karda` ✓ (= coverage.jsonl lane;
unit-based id per KRD-19(2) as practiced), reviewer `queued (a senior review is
pending; you never self-accept)` ✓ — correct per the ask: this artifact has not been
through an earlier review round (coverage state `authored-pending-review`, W7 r1 is
the first), so `queued` rather than `queued-plus-reviewer-id`.

## §6 Parse evidence (blocking) — PASS

`VERIFICATION.md:35-40` records the mechanical gate: command via
`_build/install/default/bin/karda` (`dune exec karda -- check`), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character` — exactly the state law and diagnostic
shape the ask specifies for karda. I reproduced it myself (check 4) with byte-identical
output, and confirmed the locked fixture fails identically (check 5), establishing
that the rejection is the pre-lock route rejecting the sanctioned locked surface.

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is
authority-sanctioned or campaign-attested-accepted (§2), and (b) the parse failure
is reproduced and logged (§6).

## §7 Non-blocking observations (controller-owned; no artifact change required)

1. **Unit-level purpose-token spelling divergence (reconciliation item, not a
   per-cell defect — per the ask's W7 guidance):** karda spells `spending+rewarding`
   (artifact :8), while the unit's adabasic/cardalog cells spell `spending/rewarding`
   (SOURCE.md :33, :45). Same semantics (V3 Spending + Rewarding); the cardalog
   section itself flags the vocabulary variance across units. The controller may
   normalize at integration if the campaign wants one spelling.
2. **Precedent citation includes a same-wave sibling:** the header's "CU-052/CU-053/
   CU-115 no-export disposition" (artifact :30-31) cites CU-115, which is a W7
   pending artifact like this one, not an accepted precedent. The substance stands
   on accepted CU-052/CU-053 (both verified ACCEPT in W3-r1); cosmetic citation
   looseness only.
3. **Selective kernel granularity:** the script-owner witnessed-index equality
   (:458-472) is the same decision shape as `delegationWitnessMatch` but was not
   given its own kernel — explicitly disclosed (LIMITATIONS :61). Consistent with
   the accepted CU-052 pattern (one kernel rendered of six decisions); noting it so
   the controller sees the choice was reviewed, not missed.

## §8 Checks run this session (all by me, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `d4fe19704fb6e3e2ad6d8a6e7c5c204bc069b9d59dd28b44155561002a5472d0` = ask's hash. PASS.
2. `shasum -a 256` on the pinned corpus source → `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e` = ask's expected hash. PASS.
3. Full read of the 1948-line source `ProgrammableLogicBase.hs` (two Read passes, lines 1-1183 and 1184-1948). PASS.
4. `_build/install/default/bin/karda check <artifact>` → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1** — byte-identical to `VERIFICATION.md:40`. PASS (A6(b)).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic, exit 1 — the fixture itself is pre-lock-rejected. PASS (A6(a) corroboration).
6. Read of style authorities: `sections/karda.md` (full), `REVIEW-RUBRIC.md` (full), locked fixture (full), Phase 8 authority regions (frozen extension list ~:1266-1270; Karda actions ~:865-988; open decisions ~:1280-1282; foreign-rejection/ABI rows ~:1209-1217). Hashes of fixture/authority/style guide/rubric match the style guide's self-claims. PASS.
7. `sed -n '55,70p' …/Types/ProtocolParams.hs` → `ProgrammableLogicGlobalParams` fields verified; global/seize credentials are fields 3/4. PASS.
8. Ledger reads (read-only): `units.jsonl` CC-0160 row, `coverage.jsonl` karda row, `waves/W7-makeup-selection.md`. Row facts match header. PASS.
9. awk extraction of the artifact's non-comment lines → 20 code lines / 6 lambdas enumerated for the §2 legality sweep. PASS.
10. Precedent scans over accepted karda reviews/artifacts (w1-r1…w6-r1 verdict grep; scalar-`&`, `=/+`, bind-then-return, no-export attestation lookups in CU-052/CU-052-review, CU-060, CU-083, CU-088, CU-115, CU-166, CU-228 + the CU-228 W5-r1 review's explicit scalar-`&` adjudication). PASS.
11. `git status --porcelain` on the unit directory → clean; `git log -1` for the artifact → committed at `0851e64b7`. PASS.
12. Header A1 key-order comparison against accepted CU-052 → identical 12-key order. PASS.

## §9 What I did NOT check

- No dune/make builds (prohibited by the ask); the karda binary used in checks 4-5
  is the pre-existing `_build/install/default/bin/karda` — present and runnable, no
  staleness observed in the check outputs.
- The unit's four sibling-language artifacts (cabol/pascard/adabasic/cardalog) —
  separate cells with separate reviews; only their SOURCE.md summaries were read for
  the reconciliation observation §7.1.
- The user's 2026-09-30 license ruling itself — settled by the user; I judged the
  disclosure only, per the ask.
- The "5/5 provenance_ok" claim beyond this lane (see §4.10).
- Corpus code was never executed; corpus tree never written.
- I did not verify VERIFICATION.md's truncated cabol/cardalog diagnostic lines
  (truncated in the file itself; karda's entry is complete and is the one this
  review gates).
