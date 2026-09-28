# Senior review (W4 round 1) — CU-132-cardano-options-catalyst-milestone × cardalog

**VERDICT: ACCEPT** — recorded **accepted-pending-route** per rubric §5 / checklist A6
(a6_confirmed = true: every locked-surface form the artifact uses is
fixture/authority/style-guide/precedent sanctioned, and the pre-lock route's parse
rejection was reproduced by this reviewer and is logged in the unit's VERIFICATION.md).
Zero blocking findings in all six rubric classes; three non-blocking observations
recorded at the end.

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), in place of the exhausted Kimi allowance.
- **Date:** 2026-09-28 (review performed 2026-09-29 session clock; campaign date per ask).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Round:** W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.clog`
- **Corpus source of record:** `repositories/geniusyield/cardano-options-catalyst-m2/5becc49909e3/aiken/options/validators/option.ak` (CC-0132, Apache-2.0).

## Hashes (recomputed by this reviewer)

- Artifact sha256 `5401158c81ff012f1780226d38339bf413ed617219144b28433d06b380fb3b8c` — matches the ask.
- Source `option.ak` sha256 `fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b` — matches the corpus row and the artifact header (`% source-sha256`, .clog:6).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the style guide's recorded hash (sections/cardalog.md:6-8).

## Class 1 — Fidelity (blocking): PASS

I read the pinned `option.ak` in full (430 lines) and the sibling
`aiken/options/lib/geniusyield/options/types.ak` in full (83 lines), and walked every
policy-bearing element of the source against the artifact and LIMITATIONS.md §cardalog.

- **Dual purpose preserved, never swapped.** The source carries two validators:
  `option_spend` (option.ak:131-333) and `option_mint` (option.ak:351-429). The artifact
  header records `% purpose: spending/minting` (.clog:8), renders `option_spend` as the
  single exported entry, and renders `option_mint` with **no clause and no boundary**
  (.clog:272-277) — fail-closed, since no minting-purpose head constructor exists on the
  locked head schema and a `spending_script` head would swap the purpose and invert the
  gate. This is the accepted CU-201 (pilot, `CU-201-nft-mint.clog:25-42` — purpose never
  silently swapped) / CU-051 (W3-r1 ACCEPT, `reviews/w3-r1/CU-051-encoins-core-aiken-cardalog/REVIEW.md`,
  header lines 67-89 record the same minting-leg disposition) disposition, and matches
  same-wave CU-056 (`.clog:102-126`). The gap is honestly recorded in LIMITATIONS.md:85
  and 102 ("weaker than source on all three option_spend legs; strictly stronger on
  option_mint").
- **Redeemer ABI verified against the sibling types file.** OptionRedeemer declares
  `Execute { amount }`, `Retrieve`, `CancelEarly` in that order (types.ak:58-65), so
  Aiken constructor tags are 0/1/2 — the artifact's `execute_tag(0). retrieve_tag(1).
  cancel_early_tag(2).` (.clog:197-199) are correct; declaration-order numbering is the
  recorded CU-056/CU-089 convention. The `amount` payload is unread (redeemer-pattern
  heads unattested, CLG-15) and this is disclosed (.clog:62-66, LIMITATIONS.md:86).
- **Datum ABI verified.** OptionDatum's nine fields in source order are ref, token,
  start, end, cancel_cutoff, deposit, payment, price, seller_key (types.ak:34-51). The
  artifact's head functor `option_datum/9` binds exactly those positions in that order
  (.clog:225-228, 244-247, 264-267). `expect Some(d) = datum_opt` (option.ak:138) maps to
  the `just(...)` head narrowing — accurate (.clog:69-71).
- **Execute leg** (option.ak:168-264): the source demands time_valid (lb >= start AND
  ub <= end), tokens_burnt, nft_in_deposit, same_datum, not_taken_too_much,
  payment_sufficient, fee_ok. The artifact renders the tag + present datum + the
  inclusive lower bound `tx_validity_start(TxInfo, From), From >= Start` (.clog:230-232)
  and adds **no signer conjunct** — correct: the source's Execute states no signature
  check. The `>=` reading is pinned by the source's own helper
  `Finite(lb) -> lb >= t` (option.ak:55-60), literally inclusive — CLG-16's
  helper-decides rule; the header grounds it (.clog:76-80, "the CU-112 reading"). Every
  dropped conjunct is recorded: upper arm (.clog:96-100, LIMITATIONS.md:91), burn
  (:87), NFT-carryover/datum-equality/flux rules (:88-89), whole fee branch with
  OptionFeeConfigDatum (:90, fee fields verified at types.ak:72-82 and use sites
  option.ak:233-249).
- **Retrieve leg** (option.ak:269-296): renders seller signature `tx_signer(TxInfo,
  SellerKey)` (source :273 `list.has(tx.extra_signatories, opd_seller_key)`) and the
  deadline lower bound `From >= End` (source :276 `valid_from_at_least(tx, opd_end)`,
  inclusive) — .clog:249-252. NFT-burn (:270-271) and the VerificationKey payee check
  (:279-288) recorded as gaps (LIMITATIONS.md:87, 93). Correct.
- **CancelEarly leg** (option.ak:301-326): renders seller signature only (:302) —
  .clog:269-270. The whole time gate is the source's UPPER bound strictly before
  cancel_cutoff (:305 `valid_until_at_most(tx, opd_cancel_cutoff - 1)`); no upper-bound
  validity relation exists on the locked surface (verified against the CU-089 accepted
  record, `CU-089-...clog:58-61`: "No upper-bound validity relation exists on the locked
  surface") — recorded gap (LIMITATIONS.md:91). Both burn checks (:314-318) ride the
  unexposed mint field — recorded (:87).
- **Constants, parameters, sentinels, dead code.** `option_min_ada = 3_000_000`
  (option.ak:30) and the ADA sentinels `#""` (:33-35) feed only gapped checks and are
  recorded in the header with no dead facts fabricated (.clog:142-145, LIMITATIONS.md:96)
  — I confirmed every use site of the sentinels/is_ada (:207-209, :226, :309) sits inside
  gapped legs. Validator parameters nft_policy_id/fee_config_nft/spend_hash are recorded,
  not relocated and not instantiated, with the trust-model reasoning stated (.clog:134-141,
  LIMITATIONS.md:95) — the CLG-19.3 disposition; no hex literal exists in the artifact
  (verified by reading; CLG-10). `has_required_sigs` (option.ak:101-119) is claimed dead:
  verified — `grep -n has_required_sigs option.ak` returns only the definition line 101.
  `is_ada` defined after use (option.ak:309 use / :336 def): verified, and only in a
  limitations uncertainty note (LIMITATIONS.md:104 item 4).
- **No silent simplification found.** Every source line citation in the header was
  spot-checked against the pinned file and is accurate (e.g. :168-264, :269-296,
  :301-326, :351-429 for the three legs and the mint validator; :45-47, :55-60, :63-68,
  :71-76, :79-98, :180-181, :184, :187-194, :196-212, :215-222, :225-253, :270-271,
  :273, :276, :279-288, :302, :305, :308-318, :336-338, :357-358, :361, :364-369,
  :371-378, :381-385, :389-396, :399-411, :413-414 — all match).
- **Net acceptance relation** stated per CLG-17, both directions, in header
  (.clog:116-127) and LIMITATIONS.md:102 — and it is true: each spend leg keeps a subset
  of the source's conjuncts (weaker), and the mint side rejects everything including the
  burns the source always allows (option.ak:361) — strictly stronger. Fail-closed there
  is the correct rung: accepting without the consumption/datum/sufficiency checks would
  authorize unverified option-token issuance.

## Class 2 — Surface legality (blocking): PASS

Every form in the technical part (.clog:167-277) is sanctioned:

- Directive skeleton `module/2` (name = unit snake id `cu132_cardano_options_catalyst_milestone`,
  CLG-02), `use_module(cardano_plutus_v3)`, `use_module(option_datum_v1)` (the
  contract-datum-module convention; CU-056 uses `swap_datum_v1`, CU-047 `ask_datum_v1`),
  `plutus(v3)`, `export_validator(option_spend/1)`, `traversal_bound(tx_signer/2,
  signatories_of(1))` — the exact locked-fixture skeleton (family_vesting_claim.clog:1-7).
  The traversal bound is *used* (tx_signer/2 called in the Retrieve and CancelEarly
  clauses, .clog:250, 270), so LD-D2's unused-bound error does not apply — as the header
  itself argues (.clog:156-158).
- LD-D3 supplemental directives `:- predicate/1`, `:- argument/4`, `:- determinism/2`
  (.clog:178-195) — authority-sanctioned supplemental forms; CLG-12 requires the
  not-fixture-attested note in LIMITATIONS.md when used: present (LIMITATIONS.md:100).
  Shapes match the accepted CU-047 precedent (tag facts `integer, in, semidet`;
  selected_* `integer, out, semidet` — CU-047 .clog:100-108).
- Tag facts + `selected_*(Action) :- tx_redeemer_constr(Action), *_tag(Action).`
  (.clog:197-203) — the FC05 dispatch idiom verbatim
  (examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21),
  pre-lock attested and pending-route, noted (.clog:73-74, LIMITATIONS.md:98).
- Clause heads `option_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(option_datum(...)))))` — the locked-fixture head form (fixture:10-17) with the
  datum functor from the imported schema module; named ignores `_Redeemer`/`_TxOutRef`
  and per-clause named datum ignores, each used exactly once per clause (CLG-05: no
  `_Foo` reuse — verified by reading all three heads). TxInfo and every bound field
  variable are consumed in each clause body (no stray singletons).
- Body relations `tx_signer/2` (fixture:18; CU-041 accepted spelling verified at
  CU-041 .clog:78,91), `tx_validity_start/2` + one `>=` comparison after grounding
  (fixture:19-20, CLG-07). No imported relation is re-declared locally (CLG-06/CLG-12).
- Foreign/excluded-form sweep: `grep -n '/\*\|;\s*$\|->\|!\.\|once(\|findall(\|forall(\|not(\|\\+\|assert(\|pred .*) is'`
  over the artifact returns **no matches** — no comments beyond `%`, no if-then-else,
  disjunction, cut, negation, meta-call, aggregates, or Mercury declarations; no second
  module; no pseudo-imports or embedded UPLC (A7). No FC04-style minting teaching forms
  appear (cardalog N/A for that wave-relevant hazard).

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC05 dispatch program composed with the locked fixture head:
provenance block first (CLG-01), fixture directive order (CLG-02), entry named after the
policy with purpose in the head (CLG-03), deep head patterns with no accessor invention
(CLG-04), snake_case predicates / meaningful uppercase variables (CLG-14), per-clause
comment blocks explaining each leg's expressible subset and gaps — the same
comment-density convention as the accepted CU-047/CU-051/CU-056 cardalog artifacts.
Naming (`option_spend/1`, `execute_tag/1`, `selected_execute/1`, module
`cu132_...`, datum module `option_datum_v1`) is exactly the campaign convention set.
No non-idiomatic-but-legal construct worth a rewrite suggestion.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md that falls in this
lane's scope was audited and held up: source hash (recomputed), artifact hash
(recomputed), all header line citations (spot-checked against the full source read —
see class 1), datum/redeemer ABI (verified against types.ak), tag order (verified),
inclusive `>=` (verified against the source helper), dead `has_required_sigs` (verified
no call site), `is_ada` definition-after-use (verified), un-exposed mint field /
value algebra / reference inputs / upper-bound / sha2_256 / credential-reads gap census
(verified: none of these has a locked-surface form in the fixture, the FC00-FC07
cardalog sources per the style guide's CLG-15 table, or the authority), net acceptance
relation (verified true in both directions), parse diagnostic (reproduced exactly, see
class 6), and the lane-uncertainty notes (LIMITATIONS.md:104) which are candid about
what remains unpinned (non-finite-bound behavior of tx_validity_start/2; the stand-in
pkh typing of seller_key per CU-041/CU-017). Nothing is overstated; the artifact
under-claims rather than over-claims (e.g. it volunteers that Execute's Constr-0 payload
malformed corner is accepted — a weaker-than-source case it did not have to surface).

## Class 5 — License / provenance (blocking): PASS

Artifact header carries the complete A1 block: unit id, corpus row CC-0132, repo
`geniusyield/cardano-options-catalyst-m2`, commit `5becc49909e3...`, path
`aiken/options/validators/option.ak`, source sha256 (verified), license Apache-2.0
(matches W4-selection.md:74's license column; no GPL/AGPL hygiene issue), base commit,
date 2026-09-28, lane `w4-cu-0132-cardalog` (matches the accepted wave-lane shape:
CU-047 `w2-cu-047-cardalog`, CU-089 `w1-cu-0089-cardalog`, CU-056 `w4-cu-0056-cardalog`),
reviewer `queued` — correct for a round-1 artifact per the ask (the parenthetical
"(a senior review is pending; you never self-accept)" is the W4 wave's shared wording,
identical in CU-056 and CU-010, and does not fill the field). SOURCE.md carries the same
provenance fields and the artifact path for this lane. The pinned Aiken implementation
as row subject (vs the byte-different PlutusTx twin) is the controller's recorded
slide choice (W4-selection.md:36-41), not a lane claim.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md §cardalog records command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`, snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/.../CU-132-cardano-options-catalyst-milestone.clog:167:53-167:53: invalid character`.
Reproduced by this reviewer from the repo root:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.clog:167:53-167:53: invalid character '['
EXIT=1
```

Exact match on exit code and diagnostic. Line 167 col 53 is the `[` of the module
export list `[option_spend/1]` — the identical locked-surface signature at which the
byte-locked fixture itself fails today's route (reproduced:
`family_vesting_claim.clog:1:33-1:33: invalid character '['`, exit 1). Per A6 and the
style guide's stratum-1 note, this rejection is evidence of the locked surface, not a
defect; the artifact must not be weakened to satisfy the pre-lock route.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by
the locked fixture, the Phase 8 authority (LD-D1/LD-D3/LD-D4), the style guide
(CLG-01..CLG-19), or accepted prior-wave precedent (CU-201 pilot, CU-041/CU-047/CU-089,
CU-051 W3 ACCEPT); (b) the parse failure was reproduced by this reviewer and is logged
in VERIFICATION.md. Disposition: **accepted-pending-route**.

## Non-blocking observations

1. SOURCE.md:5 reads "Category / wave: Options / derivatives / W2" while SOURCE.md:14
   reads "Wave W4 (T-19 selection)". Not a defect: CU-132 carries a `W2` catalogue tag
   and was slid to W4 per its row note (W4-selection.md:36-41), and sibling CU-056's
   SOURCE.md shows the same dual record ("DeFi / exchange / W2" + W4 selection). The
   artifact's own lane field says `w4-...` correctly.
2. The header's token-name description "sha2_256(output_index_byte || tx_id)"
   (.clog:16-17) reproduces the source file's own docstring (option.ak:8-9); the source's
   inline comment (:43-44) describes the PlutusTx twin as prepend-order. The derivation
   is entirely a recorded gap here, so no policy weight rides on the prose either way.
3. LIMITATIONS.md:104 uncertainty 1 says the pinned file "does not print indices" —
   true of option.ak; the declaration order I verified comes from the sibling types.ak
   (outside the pinned path, used by the lanes for ABI facts only, which the limitation
   notes disclose). The tag facts are nonetheless correct as verified.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact — matches ask (`5401158c...`).
2. `shasum -a 256` on the pinned `option.ak` — matches corpus row (`fd2a8709...`).
3. Full read of `option.ak` (430 lines) and sibling `types.ak` (83 lines).
4. Full read of the artifact `.clog` (277 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic above.
6. Same command on `test/family/locked_fc01/family_vesting_claim.clog` — exit 1,
   `1:33-1:33: invalid character '['`; `shasum -a 256` of the fixture matches the guide.
7. Foreign/excluded Prolog form grep over the artifact — no matches.
8. `grep -n has_required_sigs option.ak` — definition only (dead-code claim verified).
9. `grep -n is_ada option.ak` — use :309 before def :336 (hoisting claim verified).
10. Convention greps: `tx_redeemer_constr` across accepted artifacts (FC05 + CU-005/006/
    008/026/030/047/084/138/146/147); datum-module naming (CU-047 `ask_datum_v1`,
    CU-056 `swap_datum_v1`); `tx_signer/2` spelling (CU-041:78,91); lane/reviewer field
    shapes (CU-047/CU-089/CU-056/CU-010); CU-051 cardalog W3-r1 REVIEW.md verdict
    (ACCEPT, accepted-pending-route) for the cited mint-leg precedent.

## What I did NOT check

- The four sibling-language artifacts and their VERIFICATION.md sections (cabol,
  pascard, adabasic, karda) — out of scope for this per-artifact cardalog review.
- The campaign ledgers (units.jsonl, catalogue-map.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — read-only for reviewers; the corpus row data was taken
  from the ask and cross-checked only against W4-selection.md.
- Whether `tx_validity_start/2` fails or succeeds on a non-finite lower bound —
  unpinned by the locked fixture and disclosed as lane uncertainty 2; I verified the
  disclosure and the source helper's False-for-non-finite behavior, not the product
  semantics (no resolvable product at the base commit).
- The controller's cross-language subject reconciliation for CC-0132 (which lanes
  render which validator) — the ask instructs judging this artifact's own recording,
  which is complete and honest.
- No `dune build`/`make` was run (forbidden by the ask); the pre-built
  `_build/install/default/bin/cardalog` binary existed and was executable, so no
  stale-executable finding arises.

## Bias control statement

The translator self-report was neither requested nor reconstructed. SOURCE.md and
LIMITATIONS.md (controller-assembled from that self-report) were treated as claims to
audit, not proof; every credited fact above was re-derived from the artifact, the
pinned source, the style authorities, or a command I ran.
