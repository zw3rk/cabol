# Senior re-review (W1 round 2, FINAL) — CU-022-cardano-foundation-template-htlc-scalus × karda

**VERDICT: ACCEPT** — all three round-1 blocking corrections (C1–C3 of
`reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-karda/REVIEW.md`)
are applied **exactly** (mechanically verified against the round-1 dossier's
pinned bytes, §A), the program region is byte-identical to the round-1-verified
bytes, and all six rubric classes pass on evidence gathered in this session
(§1–§6). **a6_confirmed: true** — both limbs re-verified: every locked-surface
form the artifact uses is sanctioned by the locked fixture and the Phase 8
authority (read this session), and the route rejection is reproduced
byte-identical and logged. Route disposition material:
**accepted-pending-route** — the base-commit route speaks the pre-lock surface
and rejects the locked fixture with the identical diagnostic;
`sections/karda.md:20-22` forbids weakening the artifact to please the route,
and the revise did not. Zero blocking findings; advisory observations O-1/O-1b/
O-2/O-3 are controller-side (§5, §7).

> **Dossier provenance note.** A draft `REVIEW.md` existed in this directory
> before this write (untracked; no matching `w1-r2` row in `review-log.jsonl`
> — my grep, check 13). It names **qwen3.8-max** as its reviewer, which cannot
> be true for this window: the qwen3.8-max quota was exhausted 2026-09-23
> mid-round-2, and the user's 2026-09-23 directive makes **GLM-5.3-Flash** the
> interim reviewer until the reset. Per the reviewer-provenance law (never
> misstate reviewer identity), this file replaces that draft; this review's
> verdict was formed **only** from the evidence listed in §8 — every check
> below was executed by me this session. The draft's verdict happened to
> agree (ACCEPT, a6_confirmed true), but no claim of its §8 check list is
> adopted here without my own run.

- **Artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.karda`
  — 79 lines / 4160 bytes (`wc -l -c`, check 2), sha256
  `b6789c066f3793f05cf43a29ac3d78fd2f886f95c69ba12b884234ef890af5bb`
  (my `shasum -a 256`, check 1) = the round-2 ask's named hash =
  `coverage.jsonl` CU-022-karda row `artifact_sha256` (check 13) = committed
  bytes (`git status --porcelain` on the unit directory empty; last commit
  touching the unit is the revise commit `fccd5ef18`, check 12).
- **Round-1 pinned bytes:** `git show f7948f224:<artifact> | shasum -a 256` →
  `d2c3ebd87a3fa5fbd29754886eb1c918cbb3bd017c340d74b5b0f21abe79d308` (check 4)
  = the artifact hash pinned in the round-1 dossier's `SHA256SUMS` and §
  artifact line — the diff base is exactly the bytes round 1 reviewed.
- **Corpus source of record (read in full, 78 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala`
  — sha256 `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049`
  (my run, check 3) = the ask's expected value = artifact header :6 =
  `SOURCE.md:9` = `units.jsonl:18` CC-0022 `source_sha256` (check 13). Read and
  hashed only; **no corpus code executed**.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (72 lines; karda section :47-58), `VERIFICATION.md` (43
  lines; karda block :30-35) — all read in full this session; every testable
  claim re-derived from primary evidence (§4). Bias control (plan §9): the
  translator's self-report is not in the repo and was not requested or
  reconstructed; the round-1 dossier was used only as the corrections mandate
  and diff base, never as evidence of quality.

## Reviewer identity

- Model **GLM-5.3-Flash** (Z.AI individual coding plan, the session model),
  fresh context; **interim reviewer** per the user's 2026-09-23 directive while
  the qwen3.8-max quota is exhausted (resets 2026-10-04) — same review laws:
  fresh context per review, reviewer never the author, verdict with evidence,
  reviewer identity recorded per dossier. Date **2026-09-22** (ask-pinned
  campaign review date); reviewer lane `reviewer cu-022 x karda`; W1 RE-REVIEW
  **round 2** (campaign plan T-21/L-5, FINAL revise round) after
  controller-applied revise-round-1 corrections; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (=
  `campaign.lock.json:campaign_base_commit`, check 13; = artifact header :9;
  `git merge-base --is-ancestor <base> HEAD` → true, check 13).
- Reviewer is not the author lane (`w1-cc-0022-karda`, artifact header :11) and
  is a different spawn than the round-1 reviewer (qwen3.8-max) — plan I-6/L-5.
  Round law: this is round 2 of the ≤2-rounds law, so this verdict is terminal
  (ACCEPT here; a failure mode would have been REJECT + escalation, not a third
  round).
- **Writes:** only this dossier directory
  (`…/reviews/w1-r2/CU-022-cardano-foundation-template-htlc-scalus-karda/`):
  `REVIEW.md` (this file, replacing the mis-attributed draft — note above) and
  `SHA256SUMS`, created with `mkdir -p`. No ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` read only); no write to `src/`, `test/`,
  `Makefile`, `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`; artifact and
  unit docs unmodified by me; corpus read/hashed only, **no corpus code
  executed**; **no `dune build`, no `make`**; no scratch writes outside this
  dossier.

---

## A. Round-1 corrections — verification that each is applied exactly

Round 1 issued three corrections, all records-only, with the explicit law that
the revise lane "must not touch :50-70 (imports, policy lambda, combinator,
export)" of the then-70-line artifact and must not weaken any form to please
the pre-lock route.

1. **Diff base is round 1's pinned bytes.** `git show
   f7948f224:<artifact> | shasum -a 256` → `d2c3ebd8…79d308` = the round-1
   dossier `SHA256SUMS` row for the artifact (check 4). The pre→post diff of
   the artifact touches **only the header comment region** (hunks
   `36c36,42` and `38,46c44,55` — check 5); mechanically, filtering every line
   beginning `/` from pre- and post-revise bytes leaves **identical** bytes
   (check 6) — the program (:50-70 old = :59-79 new) is untouched, exactly as
   mandated. The revise commit contains **zero** `/ reviewer` header-field
   edits wave-wide (`git show fccd5ef18 | grep -E '^[+-]/ reviewer'` → no
   matches, check 12).
2. **C1 (artifact header :33-54 of the revised file) — APPLIED EXACTLY.**
   Mechanical comparison (python, NFKC + unicode→ASCII transcription
   `−`→`-`, `—`→`--`, curly quotes→straight; the artifact is pure ASCII — my
   byte scan, check 9 — so ASCII transcription is the only faithful spelling
   of the mandated text in the one-`/`-per-line form C1 itself prescribed):
   mandated block 1 ("The Reveal (receiver claim) leg needs the redeemer
   preimage … Receiver-only claims (no committer signature) always reject.")
   → **present verbatim** (True); mandated block 2 ("Net acceptance relation
   against the source: neither weaker nor stronger. … On Timeout-redeemer
   transactions with closed finite lower bounds the two are equivalent.") →
   **present verbatim** (True); both C1 keep-regions byte-identical ("then the
   committer signature as membership over the complete signatory list."
   present — True; the datum-module sentence "The imported datum module … in
   that order." present — True); all old false directional claims **absent**
   ("leg is dropped fail-closed: every receiver reveal claim rejects", "this
   artifact is strictly stronger (always rejects claims the source may
   accept)", "net relation strictly stronger on that path") — check 7.
3. **C2 (LIMITATIONS.md karda :50) — APPLIED EXACTLY.** The mandated bullet is
   present **character-for-character** (normalized containment True, check 7),
   including both witnesses — the Reveal-redeemer + [committer] +
   closed-lower-bound-≥-timeout witness and the degenerate co-signed
   open-lower-bound window — the sentence "'every receiver reveal claim
   rejects' does not hold", and the closing "Net acceptance relation: neither
   weaker nor stronger (KRD-17)."
4. **C3 (LIMITATIONS.md karda :49) — APPLIED EXACTLY.** "(CU-041 posture,
   KRD-15(4) gap)" is removed, replaced by the round-1-proposed clause
   verbatim: "(KRD-15(4) gap; unlike CU-041 the dropped leg is not
   signature-disjoint from the rendered leg — see the net-relation bullet)"
   (check 7).

No correction is partially applied, no unmandated policy or surface change
accompanies them, and no weakening toward pre-lock spelling was introduced
(program bytes identical; the route still rejects — §6). The controller's
`VERIFICATION.md` regeneration is accurate: `date:` now "(regenerated after W1
revise round 1)" (:3); the karda block (:30-35) is unchanged from round 1 and
still matches reality (§6) — correct, because the parse error is at 1:1 and
the program bytes did not move.

## 1. Class 1 — Fidelity (blocking): **PASS**

The source (read in full, 78 lines) is a single-purpose **spending** Scalus
validator: `validate` (:38-44) matches `ScriptInfo.SpendingScript` and fails
`MustBeSpending` otherwise (:43); `spend` (:48-67) decodes the required-Just
`Config` datum (:54) and dispatches the `Action` redeemer (:55) over `Timeout`
(:56-60: `validFrom = tx.validRange.from.finite(0)`, comment "validFrom is
inclusive, hence 10 <= 10 is correct" :58, `require(config.timeout <=
validFrom, …)` :59, `require(tx.isSignedBy(config.committer), …)` :60) and
`Reveal(preimage)` (:61-66: `finiteOrFail` upper bound :62, `validTo <=
timeout` :64, receiver signature :65, `sha3_256(preimage) == image` :66).
Purpose never swapped (A9): header :8 `/ purpose: spending`; entry built with
`PlutusV3.spendingValidator[…]` (artifact :73-76), whose call site fixes the
Spending purpose (KRD-03).

Traceability (every policy-bearing source element → artifact or record; all
citations re-verified against my own full reads this session):

| Source (HtlcValidator.scala) | Where it lands | Verified |
|---|---|---|
| `Config(committer, receiver, image, timeout)` :14-20 | header :54-57 + LIMITATIONS :55: `HtlcConfigV1` module contract, tag 0, declaration-order fields | ✓ order = :15-18; module pattern = authority constrType/`imports:` regions (read); unattested spelling disclosed (LIMITATIONS :58) |
| `enum Action { Timeout; Reveal(preimage) }` :23-25 | inexpressible — the combinator passes no redeemer: adapter listing `result:userFunc[ctx`tx;typedDatum]`, exactly two arguments (authority region read, check 11) | ✓ LIMITATIONS :49, header :24-27; KRD-15(4) |
| `case _ => fail(MustBeSpending)` :43 | combinator's purpose pin — adapter `require["Not a spending script";1=constrTag scriptInfo]` (same listing) | ✓ header :24-26; mechanism-traceable, adapter-owned message |
| `datum.getOrFail(InvalidDatum).to[Config]` :54 | combinator's required-Just decode + typed cast — `unwrapJust`/`cast` (same listing) | ✓ header :25-26 |
| Timeout fence `require(config.timeout <= validFrom, …)`, `validFrom = tx.validRange.from.finite(0)` :57-59 | artifact :66 `require["Must be exclusively after timeout";tx[`validity;`from]>=datum`timeout];` — operand-flipped same relation over the effective-bound checked view | ✓ verified from both sides this session: Scalus `finite(default)` returns the RAW finite point or the default (`Contexts.scala:141-143` in the snapshot; the doc comment :131-137 states the `finite(0)` epoch trap verbatim — my read, check 14), and the checked view maps closed t→t, open t→t+1, infinite→reject on access (authority region read, check 11). All three consequences (closed-exact, open one-tick wider, infinite stricter) recorded at header :48-52 and LIMITATIONS :53 — each re-derived true by me |
| `>=` spelling | KRD-16 pin-by-helper: this source is its own inclusive pin via its :58 comment → inclusive family; the fixture itself spells `>=` (fixture :5) | ✓ header :29-32 states the grounding; LIMITATIONS :58 restates it; correctly NOT vodka's strict `>` |
| `require(tx.isSignedBy(config.committer), …)` :60 | artifact :67 `require["Must be signed by a committer";(datum`committer) in tx`signatories];` — membership over the complete signatory list (authority region read); require order mirrors the source's (fence then signature, KRD-07) | ✓ |
| Reveal leg :61-66 (four conjuncts) | dropped; every conjunct has a gap record: no redeemer (LIMITATIONS :49, KRD-15(4)); no hash view of any family on the locked surface (:51, KRD-15(5) — pre-lock `sha256'` is a different hash, not substituted); no upper-bound checked view (:52 — authority documents only `from`; refusing to guess `` `to `` is the KRD-06 unknown-keys choice, authority: "Unknown keys fail checking") | ✓ no silent simplification |
| Error strings :70-77 | the two rendered strings are the source's verbatim: `"Must be exclusively after timeout"` = :75, `"Must be signed by a committer"` = :73 — byte-compared, including the source's own misleading message/comparison pairing, preserved and flagged (LIMITATIONS :54) | ✓ |
| Off-chain driver corroboration | `HtlcTransactions.scala`: `reveal` builds `Action.Reveal` + `requireSignature(receiverPkh)` + `validTo` (:49-55); `timeout` builds `Action.Timeout` + `requireSignature(committerPkh)` + `validFrom` (:70-76) — leg roles and signature parties confirmed; driver-built txs never co-sign (check 14) | ✓ |

**The revised records' directional claims are true** (the round-1 F-1 defect is
repaired, and the repaired text itself audits clean) — both witnesses
re-derived by me from the primary evidence above:

- "the policy never sees the redeemer, every spend is judged by the Timeout
  leg alone" (header :37-38) ✓ — adapter passes `[ctx`tx;typedDatum]` only.
- W1 class: a committer-signed spend at/after the timeout is accepted here
  whatever its redeemer shape, where the source rejects every non-Timeout
  redeemer (header :38-41; LIMITATIONS :50) ✓ — artifact gates are :66-67
  only; the source routes non-Timeout redeemers through the :55 decode to
  conjuncts :62/:64/:65/:66 (malformed redeemer fails the decode itself),
  which reject that class except the degenerate window named immediately
  after (:45-48) — the record read as a whole is internally consistent and
  true.
- Degenerate co-signed window arithmetic (header :45-48) ✓ — artifact:
  effFrom = (timeout−1)+1 = timeout, `>=` timeout accepts (authority open→t+1);
  source: raw reads give validTo = timeout ≤ timeout (:64), receiver signed
  (:65), valid preimage (:66) → both accept. Off-driver construction (the
  driver never co-signs, check 14) — severity context, unchanged from round 1.
- "Receiver-only claims (no committer signature) always reject" (:41-42) ✓ —
  :67 requires committer membership; no other accept path exists.
- "an infinite lower bound rejects on access where the source falls back to
  time 0 and accepts only a pre-epoch timeout" (:48-50) ✓ — authority
  (infinite/malformed reject on access); source `.finite(0)` → `timeout <= 0`;
  the Scalus doc comment :131-137 states this trap (my read).
- "a one-tick wider class on open lower bounds" (:50-52) ✓ — source accepts
  iff `timeout <= t` (raw open point), artifact iff `timeout <= t+1`.
- "On Timeout-redeemer transactions with closed finite lower bounds the two
  are equivalent" (:52-54) ✓ — same two conditions, same relation (closed raw
  = effective).
- "neither weaker nor stronger" (:44) ✓ — KRD-17 trichotomy with both sides
  named; matches LIMITATIONS :50.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not route acceptance

The program (:59-79) is byte-identical to the bytes round 1 verified form by
form; the only revised text is slash-comment prose. My own form-by-form
verification against the locked fixture (`family_vesting_claim.karda`, 16
lines, read in full; sha256 `ad279f33…6153` = `sections/karda.md:5`'s claim,
check 10) and the Phase 8 authority (sha256 `454ed2ab…f9bf4` =
`sections/karda.md:8`'s claim, check 10; cited regions read, check 11):

| Artifact form | Sanction (my reads) |
|---|---|
| `/`-comment lines, one per line (header :1-57 incl. all C1 text :33-54; body :61, :71-72, :78) | KRD-02; authority q slash rules; no percent comments; no attached-slash hazards |
| A1 provenance block, twelve fields (:1-12) | KRD-02 DO |
| Layer cited: "translated onto the locked Karda surface" (:14-15) | KRD-01 |
| ``imports:`PlutusV3`HtlcConfigV1;`` (:59) | KRD-03(1)/KRD-14; fixture :2 identical shape; `imports:` is a frozen extension (authority frozen list read); module is product-library-owned, spelling disclosed (LIMITATIONS :55, :58) — fixture-convention import, not an A7 pseudo-import |
| Named pure policy lambda ``htlcLogic:{[tx;datum] … 1b\n };`` (:62-69) incl. leading-space `` };`` | KRD-03(2); fixture :3-7 verbatim in structure |
| Two ``require["msg";cond];`` guards, distinct messages, source order, ending ``1b`` (:66-68) | KRD-07; authority: "require accepts one scalar Boolean, aborts on false, preserves statement order … 0b rejects and 1b becomes the required V3 Unit success" (region read) |
| ``tx[`validity;`from]`` index-at-depth (:66) | KRD-06/KRD-09; documented checked view — closed t→t, open t→t+1, infinite/malformed reject on access (authority region read); fixture :5 identical |
| ``datum`timeout``; ``(datum`committer) in tx`signatories`` (:66-67) | KRD-06/KRD-10; authority symbol-key/membership regions (read; "complete decoded signatory list … no numeric cap"); fixture :4-5 identical shapes |
| ``>=`` comparison of two PosixTime projections (:66) | KRD-09 (fixture :5 attested spelling; FC01 units rule respected — both operands PosixTime); KRD-16 helper-pin analysis §1 |
| ``compiledValidator:PlutusV3.spendingValidator[\n HtlcConfigV1.Config;\n htlcLogic\n ];`` (:73-76), dot-qualified namespace refs | KRD-03(3); fixture :10-13 verbatim in structure; dot paths sanctioned for namespace references (authority: forbidden only as field access on local values); frozen extension |
| ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:79) | KRD-05; fixture :16 verbatim; explicit two-argument name-blind registration; frozen extension |

Nothing else appears: no inline datum declaration (KRD-14), no
`cast`/`constrTag`/`unwrapJust` in artifact code (KRD-04 — adapter library
code per the listing I read), no identity literals (KRD-12/KRD-15(1)), no
branching forms (KRD-07/KRD-13), no pre-lock traversal views (`sha256'`,
`int'`, `lovelace'`, `where` — KRD-15(5)); the artifact still does not guess
``tx[`validity;`to]`` (KRD-06) and records the gap instead (:52). Frozen
extension list respected — only `imports:`/`spendingValidator`/
`exportValidator` used (authority frozen list, check 11). No cross-language
leakage; encoding scan clean (check 9). A7: no fabrication, no embedded UPLC,
no pseudo-import beyond the fixture-convention module. **A3 by sanction, not
route:** the route rejects at 1:1 because it speaks the pre-lock surface — it
rejects the byte-locked FC01 fixture with the identical diagnostic (§6) — and
the artifact was not weakened to please it.

## 3. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the locked fixture with HTLC content: identical skeleton
order (provenance/narrative comments → `imports:` → policy lambda → combinator
comment + application → export comment + registration), the fixture's layout
quirks (` };`, ` ];`, two-space continuations), lowerCamelCase bindings
(`htlcLogic` mirrors `claimLogic`, KRD-11), the fixture's own comment
sentences preserved where the mechanism is the fixture's (:61, :71-72, :78).
Deadline read from the datum, never hardcoded (KRD-09); signer check by plain
membership, no surrogate threshold (KRD-10); require messages distinct
(KRD-07). The C1 prose keeps the register round 1 required — slash-comment
narrative carrying the mapping, gap records, witnesses, and the KRD-17
net-relation sentence, the in-campaign idiom for recorded gaps. Pre-lock
FC00-FC07 karda idioms (percent comments, `on Tag:` dispatch) correctly NOT
imitated (`sections/karda.md:13-22`). No non-idiomatic-but-legal construct
found; no rewrite owed.

## 4. Class 4 — Honesty (blocking): **PASS** — every testable claim audited against primary evidence, none credited as proof

- **Provenance claims:** artifact/source hashes, base commit, units.jsonl row,
  campaign.lock.json pin, ancestor-of-HEAD — all re-verified (checks 1, 3, 13).
- **Combinator-ownership + no-redeemer claims** (header :24-27, :37-38;
  LIMITATIONS :49): verified against the adapter listing I read (purpose-pin
  require, `unwrapJust`, two-argument `userFunc` call).
- **`tx[`validity;`from]` semantics** (header :29-32, :48-52; LIMITATIONS
  :52-53): verified against the authority region — closed t→t, open t→t+1,
  infinite/malformed reject on access; `from` the only documented checked
  view.
- **Boundary/witness claims** (header :36-54; LIMITATIONS :50, :53):
  re-derived true by me from the Scalus snapshot source (`.finite`/
  `.finiteOrFail` raw-point reads, `Contexts.scala:141-143`; the `finite(0)`
  trap doc comment :131-137) and the effective-bound mapping — arithmetic in
  §1. Version caveat honest: the template pins Scalus 0.18.2 while the
  snapshot is `ea3f939b` — corroboration, not byte-identity; the records'
  version-pinned primary evidence is the source's own :58 comment (LIMITATIONS
  :58, karda section).
- **Verbatim error strings** (LIMITATIONS :54): byte-compared to source :73,
  :75 — exact, mismatch-with-comment pairing preserved and flagged, not
  "fixed".
- **Datum-module claims** (LIMITATIONS :55; header :54-57): `receiver`/`image`
  unread by the policy ✓ (program reads only ``datum`timeout`` :66 and
  ``datum`committer`` :67); tag-0/declaration-order pattern per the authority's
  `constrType` regions.
- **VERIFICATION.md karda block** (:30-35): command via
  `_build/install/default/bin/karda check`, exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character` — **reproduced byte-identical** by
  my own run (§6); `coverage.jsonl` matches (revised sha256 `b6789c06…`, exit,
  diagnostic, state, `gate_verdict: OK`, `revision: w1-r1-revise (2026-09-23)`,
  review field "REVISE (W1 round 1) — corrections applied; round-2 re-review
  queued" — check 13). Not fake data.
- **SOURCE.md:** fields match `units.jsonl:18` CC-0022 (row id, title,
  category, repo, commit, path, sha256, MIT — check 13); "Provenance verified
  by lane: yes" consistent with my independent hash match.
- **Round-1's only overstatement (F-1) is eliminated** — the false directional
  labels are gone from both the artifact and the karda section (§A), replaced
  by the prescribed true trichotomy with named witnesses (§1).
- **Cross-lane observation (not a karda record; advisory O-2):** LIMITATIONS
  cardalog :36 still cites, as vocabulary examples, *pre-revise* sibling
  texts — 'karda :49 "strictly stronger"' and its neighbourhood — while the
  current karda :50 reads "neither weaker nor stronger (KRD-17)" (my grep:
  "strictly stronger" now occurs only inside :36's own quote, check 15). It
  overstates nothing about karda and fabricates nothing; it is precision drift
  in a sibling-language section introduced by the unit-wide revise. Out of my
  scoring scope (I score the karda section); flagged for the controller and
  the CU-022-cardalog round-2 reviewer.
- **Round-1 cross-lane falsehood resolved:** the cardalog section's "empty
  shell" Scalus claim was stricken in the revise; cardalog :40 now records the
  full checkout and `Contexts.scala:138-143` — matching my own read of that
  file (check 14).

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS** (advisories are controller-side)

Header (:1-12) carries every A1 field, each verified this session: `unit-id` ✓
(= directory/file name); `corpus-row: CC-0022` ✓ (= `units.jsonl:18`
`contract_id`); `source-repo: cardano-foundation/cardano-templates` ✓ (=
ledger `source.repo`); `source-commit: cbc86fc5…c72` ✓ (= ledger; = pinned
directory name `cbc86fc5d5a2`); `source-path` ✓ (exists; hashes to the
recorded value); `source-sha256` ✓ (my run); `license: MIT` ✓ — the pinned
checkout's root `LICENSE` begins "MIT License / Copyright (c) 2025 Cardano
Foundation" (my read, check 14); permissive, no GPL/AGPL (A8 ✓); `purpose:
spending` ✓ (source spending-only, :38-44); `base-commit: 2c2700dcc…` ✓ (=
campaign.lock.json; ancestor of HEAD); `date: 2026-09-22` ✓ present
(ask-pinned; retained across the revise, with the revision durably recorded in
coverage `revision` and git `fccd5ef18`); `lane: w1-cc-0022-karda` present ✓
(value = advisory O-1); `reviewer: queued` (:12).

**Reviewer-field ruling (the ask's "queued-plus-reviewer-id" clause):** bare
`queued` is lawful *at this point in the process*. KRD-19(1) reserves the
field to the controller ("written `queued` by lanes and filled ONLY by the
controller, per A11/A12, after ACCEPT … never self-fill") — the revise lane
was barred from adding a reviewer id, round 1 prescribed no such edit, and the
revise commit contains zero reviewer-field edits wave-wide (check 12). The
round-1 reviewer provenance the ask's rule protects **is recorded
campaign-side**: `review-log.jsonl` carries the w1-r1 row with
`reviewer_model` qwen3.8-max and verdict REVISE, and the coverage row carries
"REVISE (W1 round 1) — corrections applied; round-2 re-review queued" (check
13). The queued-plus-reviewer-id state is therefore a **controller action at
verdict integration** (advisory O-1b), not an artifact defect and not an
unapplied round-1 correction.

- **O-1 (advisory, carried from round 1, controller-owned, wave-wide):** header
  `lane: w1-cc-0022-karda` vs `coverage.jsonl` `w1-cu-022-karda` vs KRD-19(2)'s
  `wave-<unit-slug>-karda` shape; disclosed at LIMITATIONS :58. Round 1
  deliberately deferred it as a wave-wide reconciliation ("better done once");
  the revise correctly did not touch it. Reconcile once, wave-wide, at
  integration.
- **O-1b (advisory, controller action at A11/A12 integration):** fill
  `reviewer:` with this round's reviewer identity (GLM-5.3-Flash, interim per
  the 2026-09-23 directive — provenance must name this window's reviewer), set
  the coverage row to `accepted-pending-route` (ACCEPT + a6_confirmed + route
  rejects), and append the round-2 `review-log.jsonl` row.
- **O-2 (advisory, cross-lane):** the cardalog section's stale pre-revise
  sibling citations (§4 last finding bullet) — correct in the same controller
  touch, or refer to the CU-022-cardalog round-2 reviewer.
- **O-3 (advisory, carried from round-1 O-3, controller-side capability
  record):** `HtlcConfigV1` needs a byte-string field type for `image` (source
  :11/:17 `Image = ByteString`); the authority attests only
  `PubKeyHash`/`POSIXTime` field primitives. The policy never reads
  `image`/`receiver` (LIMITATIONS :55), so the obligation is interface-level —
  record with the other campaign datum-module obligations.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

VERIFICATION.md (regenerated 2026-09-23 after the revise, :3) records the
mechanical gate for the karda artifact at :30-35. My independent reproduction
of the check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic byte-identical to VERIFICATION.md :33/:35, to the ask's
recorded first diagnostic line, and to the coverage.jsonl row. Baseline
control: the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` → exit 1 with the
**same** diagnostic (check 8) — the rejection is the pre-lock route's behavior
on the locked surface's first character (`sections/karda.md` verification
note), not this artifact's, and it is unchanged by the header-comment revise.
Binary provenance: `_build/install/default/bin/karda` → symlink to
`_build/default/src/karda/karda_main.exe` (built Sep 14 08:45); last
`src/karda` change `2a52e488c` (Sep 13 23:49); `git log --oneline
2c2700dcc..HEAD -- src/karda | wc -l` → **0** (check 12) — the installed
binary reflects the karda frontend at the baseline pin; not stale. No build
was run (law); none was needed.

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form, against my own reads; the revised text adds only
slash-comment prose (KRD-02). **A6(b):** the parse failure is reproduced and
logged. → **a6_confirmed = true**; per rubric §5 the disposition is
`accepted-pending-route` (never credit route rejection as a defect; never
demand weakening).

## 7. Advisory observations (no verdict impact; consolidated)

- **O-1** lane-id scheme reconciliation (wave-wide, carried from round 1) — §5.
- **O-1b** controller actions at verdict integration: fill `reviewer:` with
  this review's identity, set coverage `accepted-pending-route`, append the
  round-2 review-log row — §5.
- **O-2** cardalog-section stale pre-revise sibling citations (cross-lane; for
  the controller and the CU-022-cardalog round-2 reviewer) — §4.
- **O-3** `HtlcConfigV1` datum-module authoring obligation incl. the
  byte-string field type for `image` (controller-side capability record,
  carried from round 1) — §5.
- Round-1 O-5 (cardalog "empty shell" Scalus claim) is resolved: stricken in
  the revise and replaced by the verified library citation (my own read of
  `Contexts.scala` confirms it, check 14).

## 8. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `b6789c06…af5bb` = the round-2 ask's value.
2. `wc -l -c <artifact>` → 79 lines / 4160 bytes; full Read of the artifact.
3. `shasum -a 256 <corpus HtlcValidator.scala>` → `a5e945cf…9c049` = ask =
   header :6 = SOURCE.md :9; full read (78 lines).
4. `git show f7948f224:<artifact> | shasum -a 256` → `d2c3ebd8…79d308` = the
   round-1 dossier's pinned artifact hash (diff base = round-1 bytes).
5. `git diff f7948f224 HEAD -- <unit dir>` → karda artifact hunks confined to
   the header comment region (`36c36,42`, `38,46c44,55`); LIMITATIONS karda
   hunks = old :48-49 → new :49-50; VERIFICATION changes = date line + cabol/
   cardalog diagnostics only (karda block unchanged); SOURCE.md unchanged.
6. `diff <(git show f7948f224:<artifact> | grep -v '^/') <(grep -v '^/'
   <artifact>)` → empty → program (non-comment) bytes identical.
7. Mechanical correction check (python, NFKC + unicode→ASCII normalization):
   C1 blocks 1 and 2 verbatim-present in the revised header (True/True); both
   keep-regions present (True/True); old false directional claims absent
   ("dropped fail-closed", "strictly stronger (always rejects", "net relation
   strictly stronger on that path" — all gone); C2 bullet verbatim-present
   (True); C3 clause present and "(CU-041 posture" label removed (True/True).
8. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax
   line 1, column 1-line 1, column 1: unexpected character`; same command on
   the locked fixture → exit 1, same diagnostic (baseline control).
9. Encoding scan (python byte scan): 0 non-printable/non-ASCII bytes, 0 tabs,
   trailing bytes `…3b 0a` (`;\n`); 0 lines >100 columns (awk); `xxd | tail`
   confirms single terminator.
10. `shasum -a 256` of both style authorities → `454ed2ab…f9bf4` (Phase 8
    HTML) and `ad279f33…6153` (locked fixture) = the values
    `sections/karda.md:5,8` claim.
11. Authority region reads (PHASE8-DESIGN-ACTIONS.html): adapter listing
    (:908-927 — purpose-pin require :919, `unwrapJust` :909-914, two-argument
    `result:userFunc[ctx`tx;typedDatum]` :922), `require`/Boolean-to-Unit
    (:936-941), symbol-key/index-at-depth/membership/unknown-keys (:966-972),
    `tx[`validity;`from]` checked-view semantics (:977-982), Karda frozen
    extension list (:1258-1274). Fixture read in full (16 lines).
    `sections/karda.md` read in full (all rules KRD-01…KRD-19 + verification
    note + v1.1 additions); REVIEW-RUBRIC.md read in full.
12. Binary freshness + git state: symlink → `_build/default/src/karda/
    karda_main.exe` (Sep 14 08:45); `git log -1 -- src/karda` → `2a52e488c`
    Sep 13 23:49; `git log --oneline 2c2700dcc..HEAD -- src/karda | wc -l` → 0;
    `git show fccd5ef18 | grep -E '^[+-]/ reviewer'` → no matches; `git status
    --porcelain <unit dir>` → empty; `git log --oneline -1 -- <unit dir>` →
    `fccd5ef18`.
13. Ledgers (read-only): coverage.jsonl CU-022-karda row (sha256 `b6789c06…`,
    parse_exit 1, diagnostic, `parse-rejected-route-prelock`,
    `mechanical-gate-passed`, review/revision fields as quoted); review-log
    .jsonl — exactly one CU-022-karda row (w1-r1, REVISE, reviewer_model
    qwen3.8-max) and zero w1-r2 rows; units.jsonl:18 CC-0022 (MIT,
    repo/commit/path, source_sha256); campaign.lock.json
    `campaign_base_commit` = `2c2700dcc…`; `git merge-base --is-ancestor
    2c2700dcc… HEAD` → true.
14. Corpus-library corroboration (read-only, never executed): Scalus snapshot
    `Contexts.scala:125-150` — `finite(default)` returns the raw finite point
    or `default` (:141-143), `finiteOrFail` fails on non-finite (:144-146),
    doc comment :131-137 states the `finite(0)` epoch trap verbatim;
    `HtlcTransactions.scala` grep — reveal :49-55 (Action.Reveal,
    requireSignature(receiverPkh), validTo), timeout :70-76 (Action.Timeout,
    requireSignature(committerPkh), validFrom); pinned-checkout `LICENSE`
    head → "MIT License / Copyright (c) 2025 Cardano Foundation".
15. `grep -n` "strictly stronger"/"stronger overall"/"neither weaker nor
    stronger" in LIMITATIONS.md → confirms O-2 (cardalog :36 self-quotes the
    pre-revise karda phrasing; the current karda :50 carries the KRD-17
    trichotomy) and that no karda-section record carries the old label.
16. Companion full reads: SOURCE.md (46 lines), LIMITATIONS.md (72),
    VERIFICATION.md (43); round-1 dossier REVIEW.md (573 lines, full) +
    SHA256SUMS (byte anchors).
17. `mkdir -p` dossier; writes limited to this dossier's REVIEW.md (replacing
    the mis-attributed qwen-named draft — provenance note above) +
    SHA256SUMS.

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none needed — the
  installed binary ran and is source-current for the pin (check 12).
- **No execution of corpus code** (law): the corpus (template, Scalus library,
  driver) was read, grepped, and hashed only.
- **No semantic/UPLC evaluation** of the artifact: no route exists at the
  baseline pin (the pre-lock route rejects the locked fixture itself) and the
  PlutusV3 adapter/`HtlcConfigV1` datum module are unauthored, so the
  checker's static Boolean-result verification could not be executed —
  sanction is by authority type contract, stated as such.
- **Scalus 0.18.2 byte-identity:** `.finite` raw-point semantics verified on
  snapshot `ea3f939b`, not on the template's pinned 0.18.2 (not in the
  corpus); corroboration, matching the records' own caveat (LIMITATIONS :58).
- **Upstream GitHub comparison** of `HtlcValidator.scala`: not performed; the
  pinned checkout is the source of record and its hash matches the
  campaign-expected value.
- **"The lane ran no syntax check"** (LIMITATIONS :56/:58): a negative claim
  about another session; not independently provable — accepted only as
  consistent with VERIFICATION.md's controller attribution.
- **W1 work-order bytes** are not persisted in the repo; that the header's
  `lane: w1-cc-0022-karda` and `date: 2026-09-22` are the ask-pinned values is
  inferred from LIMITATIONS :58's disclosure, the round-1 dossier's wave-wide
  census, and the sibling headers — not from work-order bytes.
- **The other four language artifacts of CU-022** are out of scope (their
  LIMITATIONS/VERIFICATION sections read only for the cross-reference audit
  O-2 and the unit-wide regeneration check).
- **The superseded draft dossier's checks** that I did not repeat (e.g. its
  FC00/FC01/FC06 exemplar reads, catalogue-map read, reviewer-token census):
  not adopted; my verdict rests only on §8.
- **Ledgers:** read only, never written; no file under `src/`, `test/`,
  `Makefile`, `examples/`, or the locked-surface migration dossier created,
  modified, or staged.

## 10. Verdict

**ACCEPT** — final round (round 2 of the ≤2-rounds law; no revise round
remains or is needed). All round-1 blocking corrections are applied exactly
(§A); the six rubric classes pass on independently gathered evidence (§1-§6);
**a6_confirmed: true**; coverage disposition `accepted-pending-route` (the
pre-lock route rejection is reproduced and logged; the artifact was correctly
not weakened). Controller actions at integration are the advisories
O-1/O-1b/O-2/O-3 (§7); O-1b includes recording this review's identity
(GLM-5.3-Flash, interim reviewer per the 2026-09-23 directive) per A11/A12.
Artifact stands at sha256
`b6789c066f3793f05cf43a29ac3d78fd2f886f95c69ba12b884234ef890af5bb`.
