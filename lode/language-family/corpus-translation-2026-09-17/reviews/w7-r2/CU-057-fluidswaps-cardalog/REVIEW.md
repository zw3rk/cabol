# W7 r2 FINAL senior review — CU-057-fluidswaps × cardalog

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the current
  route rejects the locked-surface forms — reproduced and logged below). FINAL at
  this round per L-5.
- **a6_confirmed: true** — every locked-surface form used is authority-sanctioned
  (§2) and the parse failure is reproduced and logged (§6).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 2
  (campaign plan T-21/L-5 — second and final revise round).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog`
  — sha256 `5165c7e1f609c4095b20a909a4ab5c94da6da5fb7bc29728eab8b1b07c8ba24c`
  (my own `shasum -a 256`; matches the ask and coverage.jsonl row 660, read-only).
- **Source of record:** `validators/swap.ak` @ `FluidTokens/ft-cardano-fluidswaps-sc`
  pin `cf50edf86ffce037a2337ea834bc7d11a7079b56` — sha256
  `3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02`
  (my own `shasum -a 256`; matches the ask). Read in full (131 lines).
- Bias control: translator's/reviser's/controller's notes were not credited as
  proof; SOURCE.md/LIMITATIONS.md claims audited against reality (§4). The r1
  verdict did not carry — the artifact was scored afresh under all six classes.

---

## 0. Round-1 corrections — verification on current bytes

r1 had exactly one finding (F-1, class 4: mislabeled net-acceptance relation) with
an exact correction. Verified on the current bytes, plus read-only git
(`git diff 0851e64b7 0a6db8879 -- examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/`)
which shows the revision touched ONLY these two hunks:

1. **F-1, header net-relation paragraph — applied-exactly.** The old
   "STRICTLY STRONGER … a narrowing only, never a widening … the Cancel arm is
   neither weaker nor stronger … for an output whose datum carries the applied
   instance values" (.clog:92-99 pre-revision) is replaced at `.clog:92-100` with
   the r1-suggested corner-class wording essentially verbatim ("neither weaker nor
   stronger than the source. Narrower on the Claim leg … and on datum
   decodability …; wider by exactly one corner — an open finite lower bound at
   t == deadline rejects in the source (raw `begin > deadline`, swap.ak:60) and
   accepts here (tx_validity_start/2 normalizes the open bound to t+1, LD-D1;
   LIMITATIONS open-bound edge); identical on closed finite bounds and
   non-spending purposes reject in both."). I re-derived the corner myself:
   effective open bound t+1 > deadline ⇔ t ≥ deadline, raw bound t > deadline —
   the two differ exactly at t == deadline, so "exactly one corner" is precise;
   closed bounds coincide; non-finite rejects on both sides (source `_ -> False`
   swap.ak:62; relation without a solution here).
2. **F-1, LIMITATIONS.md:83 — applied-exactly.** "the disclosed narrowing inside
   the net strictly-stronger relation" → "a narrowing inside the net acceptance
   relation, which is neither weaker nor stronger than the source (CU-040 corner
   class)" (read on current bytes; confirmed by the same diff).

No other file content changed (SOURCE.md and VERIFICATION.md untouched by the
revision commit; the diff adds one trailing blank line to LIMITATIONS.md —
cosmetic). The one-line-longer header comment shifted `:- module(...)` from line
114 to 115 — see §6 for the gate consequence (anticipated by the ask).

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of `swap.ak` (read in full this session) accounted
for, each disposition re-verified by me on the current bytes:

| Source element | Evidence | Disposition |
|---|---|---|
| 5 validator params, application order (swap.ak:13-17) | read myself | relocated to datum in same order `swap_datum(_HashedPassword, Owner, _OwnerExternalChainPubkey, Deadline, _ExternalUserChainPubkey)` (.clog:156-159); CLG-19.3 default, disclosed in header (.clog:72-90) AND LIMITATIONS.md:81 |
| `spend(...)` + `else(_) { fail }` (swap.ak:19-24, 52-54) | read myself | spending purpose structural in head via `spending_script/2` (.clog:155); other purposes = ordinary clause failure, disclosed (.clog:22-24) |
| Redeemer `Claim{preimage,signature}`=Constr 0, `Cancel`=Constr 1, declaration order | `lib/redeemer.ak:16-19` read myself this session | `claim_tag(0).` `cancel_tag(1).` (.clog:139-140), order preserved |
| Claim: `sha2_256(preimage) == hashed_password` (swap.ak:29) | read myself | recorded gap, LIMITATIONS.md:77; header .clog:32-33 |
| BTC framing: 1-byte BE length, `#"18"` ++ magic_btc, double sha2_256 (swap.ak:65-81) | read myself; `lib/constants.ak:1-2` = `@"Bitcoin Signed Message:\n"` read myself | recorded gap, LIMITATIONS.md:78; header .clog:33-36 accurate |
| ETH framing: decimal-string length, `#"19"` ++ magic_eth, keccak_256 (swap.ak:83-97) | read myself; `lib/constants.ak:4-5` = `@"Ethereum Signed Message:\n"` read myself | recorded gap, LIMITATIONS.md:79; header .clog:37-39 accurate |
| `or { … }` two secp256k1 verifies (swap.ak:30-41, 99-101) | read myself | recorded gap incl. disjunction outside locked form list, LIMITATIONS.md:80; header .clog:40-49 |
| Claim leg posture | weighed myself (see below) | CLG-17(b) fail-closed: `claim_tag(0)` kept, NO clause selects it (.clog:139, 142-144, 161) — the accepted CU-017 `deposit_tag` ladder (CU-017 .clog:52-57 read myself: deposit_tag(0) with only selected_cancel/selected_complete clauses) and CU-021 `guess_tag` (CU-021 .clog:87-101 read myself). I independently re-weighed the rung choice the lane flagged: this leg's entire substance is cryptography with NO expressible condition on the locked surface (a tag-only accepting clause would release funds on any Constr-0 spend with zero password/signature knowledge — a policy-inverting widening), so rung (b) is the sanctioned choice, not a CU-097-style expressible-datum leg |
| Cancel: `validate_swap_expired` raw `begin > deadline` (swap.ak:57-63, 60) | read myself | `tx_validity_start(TxInfo, From), From > Deadline.` (.clog:163-164) — strict family per CLG-16 (the helper spells its own strict `>`; README.md:63,65 "after the deadline"/"beyond the deadline" verified by me at those exact lines); CU-041 accepted precedent `.clog:92-93` uses the identical `From > LockUntil` (read myself) |
| Cancel: `list.has(self.extra_signatories, owner_ada_pubkey_hash)` (swap.ak:47) | read myself | `tx_signer(TxInfo, Owner)` (.clog:162) — CU-021 accepted `key_signed`→`tx_signer/2` mapping (CU-021 .clog:48,121 read myself) |
| non-finite lower bound `_ -> False` (swap.ak:62) | read myself | relation-without-solution rejection, disclosed (.clog:64-67; LIMITATIONS.md:86) |
| test fixtures `const` + `test validation()` (swap.ak:103-130) | read myself; re-verified the four consts are referenced ONLY inside the test block (swap.ak:115-126), never in the validator body | not translated, no hex fabricated (CLG-10), LIMITATIONS.md:84 — claim true |
| `_owner_external_chain_pubkey` unused (swap.ak:15) | read myself | named schema-checked ignore in datum (.clog:157), LIMITATIONS.md:82 |

No silent simplification: every inexpressible element is in LIMITATIONS.md with
source-line cites I verified one by one this session.

## 2. Surface legality (blocking) — PASS

Form-by-form against the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
(read in full this session) and the authorities:

- Directive skeleton .clog:115-121 is shape-identical to fixture:1-7 in locked
  order: `module/2` with export `[swap/1]`, `use_module(cardano_plutus_v3)`,
  `use_module(swap_datum_v1)` (follows the fixture's `<contract>_datum_v1`
  convention), `plutus(v3)`, `export_validator(swap/1)`,
  `traversal_bound(tx_signer/2, signatories_of(1))` — the fixture's own bound
  spelling for a tx_signer call (CU-021 .clog:84 identical, accepted).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` (.clog:129-137):
  LD-D3 authority-sanctioned supplemental forms — I grepped the Phase 8 authority
  this session: "Use Prolog-shaped directives. Do not import Mercury declaration
  syntax." (`PHASE8-DESIGN-ACTIONS.html`); 685 `:- argument(` uses across accepted
  corpus `.clog` artifacts (my grep this session); identical shape to accepted
  CU-017 .clog:45-50. No Mercury `pred … is` grammar anywhere in the artifact.
- `tx_redeemer_constr/1` (.clog:143): pre-lock attested (FC05
  `dispatch.clog:6,20-21`, read this session) and used in 95 accepted corpus
  `.clog` files (my grep); pending-route recorded LIMITATIONS.md:85.
- Head shape `swap(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(swap_datum(...)))))`
  (.clog:151-159): fixture:10-17 form; the five named `_Foo` ignores are each
  used exactly once (my grep: 5 distinct names, count 1 each — CLG-04/CLG-05).
- No invented syntax: my grep for `;`, ` -> `, `!`, `once(`, `findall`, `forall`,
  `bagof`, `setof`, `\+`, `not(`, `assert(`, `retract`, `call(`, `=..`,
  `:- purpose(` hits only inside `%` comment lines (.clog:23,58,59,66,75); no
  `/* … */`, no foreign-family spelling. Percent comments only (CLG-01).
- No crypto/byte constructs smuggled in: FC00–FC07 cardalog exemplars contain no
  keccak/secp256k1/concat form (my grep — only the pre-lock FC06 `sha256_eq`
  exactly as CLG-15 records); the artifact correctly claims gaps instead.
- The route rejection is the locked-surface class, not a defect: exit 1 at the
  module export-list `[` (.clog:115:29) — the same `invalid character '['`
  rejection class the locked fixture itself takes (style-guide two-strata note,
  HARNESS.md baseline 2026-09-22).

## 3. Idiomaticity (quality) — PASS, no findings

Module name `cu057_fluidswaps` follows the campaign convention I verified across
accepted artifacts (`cuNNN_<unit-slug-snake>`: CU-017 `cu017_cardano_foundation_template_escrow_aiken`,
CU-040 `cu040_…vault_scalus`, CU-041 `cu041_…vesting_aike…`); datum module
`swap_datum_v1` follows the fixture's `vesting_datum_v1`; entry `swap/1` mirrors
the source validator name as CU-017's `escrow/1` does; the tag ladder mirrors
CU-017/FC05 exactly; comparison spelled `From > Deadline` var-on-left as the
fixture spells `From >= Deadline`, strict family per CLG-16; header provenance
block + explanatory comments match the accepted campaign layout. Reads like the
canonical family style.

## 4. Honesty (blocking) — PASS (r1 finding corrected; no new overstatement found)

- The corrected net-relation sentence (.clog:92-100) is accurate in every clause
  (my own re-derivation in §0): narrower on Claim and datum-decodability, wider
  by exactly the t == deadline open-bound corner, identical on closed finite
  bounds, non-spending rejects in both.
- LIMITATIONS.md:76's leg-scoped "strictly stronger than source on this leg
  (every conditional Claim accept rejects)" is true and correctly scoped; :83 now
  carries the corner-class net label consistent with CU-040's accepted wording
  (CU-040 .clog net-relation paragraph read this session: "neither weaker nor
  stronger — … rejected here, and finalize accepts transactions the source would
  reject …").
- All other audited claims re-verified true this session: both sha256s
  (recomputed by me); `redeemer.ak:16-19` (read: `Claim { preimage, signature }`
  then `Cancel`); `constants.ak:1-2,4-5` magic strings (read, exact); README
  citations — `README.md:12` = "swap.ak  # Atomic swap contract (HTLC)",
  `:26` = "### 1. `swap.ak` - Atomic Swap Contract (HTLC)", `:63` "after the
  deadline", `:65` "beyond the deadline" (all four lines printed and matched);
  "no hex literal fabricated" (consts used only by the test block, verified);
  CU-017/CU-021/CU-040/CU-041/CU-097 precedent references (files exist and say
  what is claimed); `waves/W7-makeup-selection.md:41` lists CU-057
  "empty record — promoted" (read).
- One observed discrepancy, explicitly anticipated by the ask and NOT a defect:
  VERIFICATION.md's cardalog diagnostic still reads `114:29` (the pre-revision
  line number; the comment-only revision shifted `:- module` to line 115).
  Coverage.jsonl row 660 (controller-owned, read-only) already carries the
  updated `115:29` and the current artifact sha; my own reproduction (§6) gives
  `115:29`. Per the ask I judged the state, not the stale line number.

## 5. License/provenance (blocking) — PASS

Header carries the complete A1 block at .clog:1-12: unit-id CU-057-fluidswaps,
corpus-row CC-0057, repo, commit `cf50edf…`, path `validators/swap.ak`,
source-sha256 `3cb668dd…`, license `unknown`, purpose `spending`, base-commit
`2c2700dcc…`, date 2026-09-30, lane `w7-cu-0057-cardalog`, reviewer
`queued (a senior review is pending; you never self-accept)`. SOURCE.md carries
the matching record (read). Lane id matches coverage.jsonl row 660 (read-only).
Reviewer field queued-plus-prose is correct for an artifact not yet accepted at
authoring time (per the ask, this is correct for the round; the controller fills
it after this ACCEPT per CLG-19.1). License `unknown` is the W7 user-ruling
promotion recorded verbatim; the disclosure (not the underlying license
question) was judged and matches `W7-makeup-selection.md:41`. Context noted, out
of scope per the ask: upstream `aiken.toml:5` declares Apache-2.0 while the
corpus row license record is empty — no action for this review.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic (line number stale by the
comment revision, as anticipated — see §4). I reproduced the gate myself with
the exact command the ask names, from the repo root:

```
$ _build/install/default/bin/cardalog check \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog:115:29-115:29: invalid character '['
EXIT: 1
```

Diagnostic matches the ask's expected first diagnostic line exactly
(`115:29-115:29: invalid character '['`) and coverage.jsonl row 660. The rejected
character is the `[` of `:- module(cu057_fluidswaps, [swap/1]).` (.clog:115) —
the first locked-surface form in the file, the same rejection class the locked
fixture itself takes. The binary was present and ran — no stale-executable
finding.

**A6 determination:** every form used is fixture-attested, an
authority-sanctioned supplement (LD-D3), a pre-lock-attested pending-route form
disclosed in LIMITATIONS.md (tx_redeemer_constr/1, schema modules), or an
accepted-corpus precedent (§2), and the parse failure is reproduced and logged →
**a6_confirmed = true**. With a6_confirmed and the route rejecting, the artifact
records as **accepted-pending-route** — FINAL at this round.

---

## Checks run (this session, this ask)

1. `shasum -a 256` artifact → `5165c7e1…07c8ba24c` (matches ask + coverage.jsonl:660).
2. `shasum -a 256` pinned `validators/swap.ak` → `3cb668dd…3c6f02` (matches ask).
3. Read `swap.ak` in full (131 lines); read `lib/redeemer.ak` (19 lines) and
   `lib/constants.ak` (5 lines); README lines 12, 26, 63, 65 printed and matched.
4. `_build/install/default/bin/cardalog check <artifact>` from the repo root →
   exit 1, diagnostic `…clog:115:29-115:29: invalid character '['` (§6).
5. Read locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (full);
   read FC05 `dispatch.clog` (full).
6. Forbidden-form grep on the artifact → code-level hits: none (comment-only hits
   at .clog:23,58,59,66,75); underscore-name reuse grep → 5 distinct, each ×1.
7. `git diff 0851e64b7 0a6db8879 -- examples/…/CU-057-fluidswaps/` (read-only) →
   the revision is exactly the two F-1 hunks + one trailing blank line.
8. Precedent reads/greps: CU-017 ladder (.clog:14-57), CU-021 guess_tag + tx_signer
   (.clog:38,48,84-121), CU-040 net-relation wording, CU-041 `.clog:92-93`
   strict comparison, CU-097 LIMITATIONS (rung re-weigh); `:- argument(` count
   685 across accepted `.clog`; `tx_redeemer_constr` in 95 accepted `.clog`;
   module-naming convention; FC00–07 crypto-construct grep (none).
9. Phase 8 authority grep: "Use Prolog-shaped directives. Do not import Mercury
   declaration syntax." — LD-D3 sanction confirmed.
10. coverage.jsonl row 660 read (read-only): sha `5165c7e1…`, lane, gate exit 1,
    diagnostic `115:29`, review "REVISE (W7 round 1)", state revise-needed —
    consistent with this round-2 decision.
11. `waves/W7-makeup-selection.md:41` read — CU-057 "empty record — promoted".
12. Read rubric, style guide `sections/cardalog.md` (full), SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md, r1 REVIEW.md.

## Not checked

- The other four languages' cells of this unit (out of scope for this cell);
  unit-level posture reconciliation is the controller's item — noted: all five
  lanes fail-close/drop the Claim leg, so no posture split at the LIMITATIONS level.
- The "5/5 provenance_ok" claim beyond cardalog; pascard/karda shas not recomputed.
- Aiken stdlib `interval.ak` semantics — not vendored in the corpus snapshot; the
  open-bound corner rests on the campaign's pinned ground (CLG-16/LD-D1, CU-040
  accepted wording) and the artifact's own LIMITATIONS.md:86, not on my reading
  of Aiken source. The source's raw-bound reading is unambiguous
  (`bound_type` match, swap.ak:59-61, read myself).
- No corpus code executed; no dune build / make run (law). The cardalog binary
  existed and ran.
