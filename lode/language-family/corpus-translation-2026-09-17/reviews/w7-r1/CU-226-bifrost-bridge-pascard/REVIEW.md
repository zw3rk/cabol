# REVIEW — CU-226-bifrost-bridge × pascard (W7 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; route parses the artifact clean — exit 0 — so
this is plain ACCEPT, not accepted-pending-route)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review executed 2026-10-02). Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.pascard`
  (155 lines, 9165 bytes, sha256 `af329e220488759dfb989570784842e26317c402da723a415bb6ca084e69bf26`).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Style authority: `sections/pascard.md` (PAS-01..PAS-21), locked fixture
  `test/family/locked_fc01/family_vesting_claim.pascard`, FC00–FC07 examples.
- Bias control honored: the translator self-report was neither requested nor
  reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and
  none credited as proof.

---

## 1. Digest and gate reproduction (checks run)

1. `shasum -a 256` on the artifact → `af329e220488759dfb989570784842e26317c402da723a415bb6ca084e69bf26`
   — matches the ask and the coverage row's post-fix digest
   (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` line 757,
   `"artifact_sha256": "af329e..."`), i.e. the bytes on disk are the post-controller-fix
   final bytes.
2. `shasum -a 256` on the corpus source
   `.../repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
   → `68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6` — matches the
   ask, `units.jsonl` (`source_sha256`) and the artifact header line 7.
3. Parse gate, run verbatim from the repo root as the ask names it:
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.pascard`
   → output `name: BifrostBridge` / `params: [Context]` / `body: [case]`, **exit 0**.
   This reproduces VERIFICATION.md's pascard record exactly (`exit: 0`, mechanical
   state `parsed-clean`, diagnostic `name: BifrostBridge`). Note: VERIFICATION.md
   names the command as `dune exec pascard -- parse` "executed via
   _build/install/default/bin/pascard"; I ran the named binary directly (dune
   build/make are barred for me) — same executable, same result.
4. Byte hygiene (python byte scan): 9165 bytes, 0 non-ASCII, 0 tabs, exactly one
   `program` block, file ends `end.` + newline.

## 2. Controller gate fix — audited independently, not taken on the note

The disclosed fix (comment-position only: 12-key block moved to the file top, comment
terminator relocated to prose end, PAS-02) is confirmed against the final bytes and the
campaign records:

- The 12-key block sits at lines 2–13 in the canonical order
  unit-id / corpus-row / source-repo / source-commit / source-path / source-sha256 /
  license / purpose / base-commit / date / lane / reviewer — identical order and
  position to the W7 wave's uniform shape (verified against CU-128, CU-161, CU-043
  headers, each read this session).
- Every value verifies against `units.jsonl` of record (CC-0226 row, read this
  session): repo `FluidTokens/ft-bifrost-bridge`, commit
  `3a6f29eb7c3458a73b67df632d263d2be902760e`, path
  `onchain/validators/bitcoin/peg-in.ak`, source sha256 `68a46ce...74c6`, license
  `unknown`, base commit `2c2700dc...`, date 2026-09-30. Lane `w7-cu-0226-pascard`
  matches the coverage row's `lane` field. `reviewer: queued` is correct for a
  first-round artifact (the queued-plus-reviewer-id form is only for artifacts already
  through an earlier round).
- The prose (lines 15–133) reads as a contiguous strategy narrative with no broken
  anaphora from the move; every auditable claim in it was checked against the source
  (section 4 below) and holds. The coverage `controller_fix` field matches the fix
  description and the digests were re-taken post-fix (coverage digest = disk digest).
- I found no finding introduced or masked by the edit: the code block (137–155) is
  untouched by it and every form in it is separately sanctioned (section 5).

## 3. Corpus source read in full

`peg-in.ak` (1333 lines) read in full this session. The source is one Aiken
multi-purpose validator `peg_in_validator(oracle_policy_id, config_nft_policy_id)`
(:95–98) with handlers mint (:99–212), withdraw (:214–497), spend (:499–519) and
`else(_ctx) { False }` (:521–523), plus a host-side test suite (:526–1333). Supporting
claims verified in the pinned repo: `onchain/lib/bifrost/types/peg-in.ak` (PegInDatum
:7–23 with `owner_auth: AuthorizationMethod` first; ActionType Close :74 /
CompletePegIn :85; ClosePegInProof NeverSwept :49 / Duplicate :58 at :46–68) and
`onchain/lib/bifrost/authorizer.ak` (create_auth :16–40 with the CardanoSignature arm
:24–27; authorize_action :42–91 with `list.has(extra_signatories, hash)` at :45–46 and
the four other arms :48–89: spend-script input presence, withdrawal presence, non-zero
mint, NFT ownership).

## 4. Fidelity (class 1) — PASS

Every line citation in the header/LIMITATIONS was checked against the source and is
accurate, including: mint handler sub-legs (:109–115 burn-only arm; :118–123 oracle
lookup; :124–125 ChainState decode; :127–130 script-output match; :134–136 amount>0;
:139 asset name; :142–146 quantity-1; :148–150 datum equality; :152–159 block-header
MPF; :160–169 tx merkle proof; :179–186 deposit_binding_ok; :194–197 created pin);
withdraw-Close sub-legs (:243–252 authorize_action; :262–265 timeout against
`created + peg_in_close_timeout_ms` with the constant `2_592_000_000` at :36;
:277–281 mpf.miss; :304–309 mpf.has; :313–324 NFT presence and exact −1 burn;
:328–329 no-bridged-token-mint); CompletePegIn sub-legs (:362–367 single-NFT auth +
burn; :373–378 singleton read via read_bridge_state :50–77; :384–389 swept membership;
:400–414 BIP-322 taproot message construction — the header's
"BFR-mint-v1:" ++ hex(sha2_256(mint_tag ++ peg_in_utxo_id ++ serialise_data(recipient)))
matches the source exactly (mint_tag #"4246522d6d696e742d7631" = ASCII "BFR-mint-v1",
#"3a" = ":"); :417–423 recipient binding and exact amount; :432–475 CPI-trie
insert/exclusion/value/address constancy; :478–482 total-mint equality); spend handler
(:499–519 same-script withdrawal force); config reads (:219–231); test suite
(:526–1333).

Rendered subset fidelity: the Close branch's `require Context.Tx.SignedBy(Datum.owner_auth)`
is the exact surface spelling of the source's CardanoSignature arm
(authorizer.ak:24–27, :45–46 — membership of the hash in extra_signatories); the other
four AuthorizationMethod arms reject here (fail-closed against those methods), recorded
at header :41–44 and LIMITATIONS pascard bullet 6. CompletePegIn fails closed via
`require Context.Tx.SignedBy(nobody)` with the 56-zero const — the PAS-21(3)
disclosed-placeholder mechanism, with accepted precedent in CU-008 (W2), CU-061 (W1
FINAL), CU-063 (W5), CU-027 (W5), CU-166 (W5), CU-225 (W4), each verified accepted in
coverage.jsonl this session. Redeemer ABI preserved: `type ActionType = (Close,
CompletePegIn)` keeps the source wire order (types/peg-in.ak:74,85; the pinned
validator's match order agrees at peg-in.ak:237,338) — PAS-18 satisfied; the
wire-provenance caveat (sibling type file outside the pinned sha256) is honestly
recorded in LIMITATIONS.

Posture judgment (the lane explicitly deferred it to this review): Close at rung (a)
(expressible-subset render with recorded fail-open remainder) is **consistent with
accepted campaign precedent** — CU-027's accepted Win branch renders the expressible
signer gate and drops the load-bearing oracle/freshness/payout legs with the same
"strictly weaker on this arm" net-relation sentence (CU-027 LIMITATIONS, read this
session), and CU-005 (pilot FINAL) accepted bare-accept branches for wholly
inexpressible legs. PAS-19(b) fail-closed is applied where a branch has zero
expressible legs and load-bearing policy (CU-027 Join, CU-166, CU-128) — exactly what
this artifact does for CompletePegIn. The header states the per-branch net acceptance
relation (weaker on the CardanoSignature arm, stronger on the four method arms,
CompletePegIn accepts nothing, mint/spend unrendered) as PAS-19 demands. Subject
selection (withdraw handler rendered; mint and spend disclosed as the dropped
alternative) is sound — withdraw carries the only expressible leg of the three
handlers — and is disclosed per the multi-handler subject-disclosure law.

## 5. Surface legality (class 2) and idiomaticity (class 3) — PASS

Every form in the code block is sanctioned: single `program` shell with fixed clause
order (PAS-01); clauseless route-register shell with the purpose in the header only
(PAS-17(1); accepted precedent CU-162/CU-166, both ACCEPT in coverage — CU-166 is the
identical clauseless+const shape); record and enum declarations (PAS-04); implicit
`Datum.<field>` read (PAS-05, FC01-claim idiom, verified against
`examples/family/contracts/FC01-vesting/pascard/claim.pascard` this session);
exhaustive `case Context.Redeemer` dispatch with exact PAS-06 punctuation (non-final
branch `end;` at :149, final branch bare `end` at :153, case-closing bare `end` at
:154, program `end.` at :155); `require` guards + final bare `accept` (PAS-07);
`SignedBy` against a datum field and a typed hex const (PAS-08); 56-hex lowercase const
literal (PAS-14/PAS-21(3)). No Aiken `when..is`, no `expect`, no `reject(`, no
`and`/arithmetic/loops, no invented helpers, no cross-language leakage — verified by
reading the whole artifact. The clauseless const+type combination has no single
accepted precedent cell yet, but each constituent is sanctioned and the declaration
order (params → const → type → begin) matches accepted CU-021 (const before type) and
accepted CU-166 (const in the clauseless shell); it is a composition of sanctioned
forms, not a PAS-17 hybrid (no era/purpose splicing), and the route parses it clean.
Datum field naming `owner_auth` (snake_case, source-verbatim) follows the dominant
accepted practice — a campaign survey run this session found 42 accepted pascard cells
carrying snake_case record fields (pilot CU-005 `highest_bidder`, CU-037
`script_pointer`, CU-061 `min_signatures`, CU-142 `secret_hash`, …) — so this is not a
deviation from accepted precedent; the PAS-14 DON'T text is applied by campaign
practice to program/type names, not source-verbatim datum fields. The route-runs-at-
spending claim in LIMITATIONS was verified against `src/pascard/product_compile.ml:103`
(default `?(purpose = Some ... Spending)`) and `:174` ("Omitting ~purpose on a
purpose-less program still defaults to Some Spending").

## 6. Honesty (class 4) — PASS, with one minor non-blocking note

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was tested and
holds, except one trivial count: LIMITATIONS.md (pascard section) says "the
single-mint arm's twelve conjunctions (:198-208)" — the source has **nine** conjunctions
at peg-in.ak:198–208 (is_input_ref_spent, peg_in_amount_positive, correct_asset_name,
output_has_unique_token, output_has_correct_datum,
block_header_included_in_source_chain, peg_in_request_tx_included_in_block_header,
deposit_bound, created_pinned). The artifact header itself says "nine pinned
conjunctions (:198-208)" — correct. The miscount sits only in the controller-assembled
companion; the enumerated legs and all line cites around it are accurate, and the
error's direction overstates the dropped set (it hides nothing and overstates no
fidelity). It is not an overstated-fidelity/missing-limitation/fabricated-data trigger
under the rubric, so it is a controller-side documentation correction, not a verdict
changer. Everything else audited true: provenance block (units.jsonl), parse record
(reproduced), controller-fix note (matches coverage and disk), posture/net-relation
sentences (match the code), route-default-purpose claim (compiler source), license
disclosure (below).

## 7. License/provenance (class 5) — PASS

The 12-key block is complete and correct (section 2). License `unknown` is carried
exactly as units.jsonl records it (empty license record; PROMOTED per the explicit user
ruling), and the header's license caveat (lines 130–133) discloses the W7
user-ruling-promotion situation without inventing or upgrading a value — the ask
directs judging the disclosure, not the settled license question. Purpose (A9): the
tri-purpose source is never purpose-swapped — the header's purpose token names all
three purposes, names the rendered handler (withdraw/rewarding) and names mint and
spend as the disclosed dropped alternative; the clauseless shell avoids any purpose
clause, so nothing is silently re-declared as spending.

## 8. Parse evidence (class 6) — PASS

VERIFICATION.md records the mechanical gate for pascard (exit 0, parsed-clean, first
diagnostic `name: BifrostBridge`) and the controller r1 gate note; I reproduced the
gate with the exact named binary from the repo root and got the identical result. A6:
every locked-surface form used is authority-sanctioned (section 5) AND there is no
parse failure to log (exit 0, reproduced and recorded) → **a6_confirmed = true**. Per
the ask's rubric note, a parsed-clean artifact is judged A3 by sanction, not by route
acceptance — done in section 5.

## 9. Findings

1. (minor, non-blocking, controller-owned file) LIMITATIONS.md pascard section
   miscounts the mint arm's conjunctions as "twelve" (:198-208 has nine); the artifact
   header is correct. Suggest the controller corrects the count. Evidence:
   examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/LIMITATIONS.md
   (pascard bullet 2) vs peg-in.ak:198–208 vs artifact header line 99 ("nine pinned
   conjunctions").
2. (note, no action) Unit-level subject divergence: the unit's languages rendered
   different subjects (cabol minting, adabasic spending, karda no-entry, cardalog
   no-clause export, pascard withdraw/rewarding) with individually honest disclosures
   and differing purpose-token wording (rewarding vs withdrawal). Per the ask this is a
   controller reconciliation item, not a per-cell defect; the pascard lane itself flags
   it for PAS-20 reconciliation in its LIMITATIONS uncertainties.
3. (note, no action) PAS-14's literal snake_case DON'T vs the campaign's 42 accepted
   snake_case-field cells — recorded here so the tension is visible; `owner_auth`
   follows the accepted majority practice and is not a finding.

## 10. What I did NOT check

- The other four languages' artifacts and gates (cabol/abas/karda/clog) — out of scope
  for this pascard review; their VERIFICATION.md entries were not re-run.
- Execution semantics beyond parse: no executor/evaluator was run (e.g. the header's
  "an undeclared redeemer matches no arm and rejects" is consistent with the
  exhaustive-case surface semantics but was not executed).
- The self-report process claims I cannot test from the repo ("each lane re-verified
  independently (5/5 provenance_ok)") — noted, credited as nothing.
- The underlying license facts of the upstream repo (user settled 2026-09-30; I judged
  the disclosure only).
- `dune exec pascard -- parse` verbatim (dune barred for me); the recorded underlying
  binary `_build/install/default/bin/pascard` was run instead — same executable the
  VERIFICATION.md note names.

Verdict: **ACCEPT** — zero blocking findings across the six rubric classes; the
artifact may be recorded accepted (plain accept: route parses clean, a6 confirmed).
