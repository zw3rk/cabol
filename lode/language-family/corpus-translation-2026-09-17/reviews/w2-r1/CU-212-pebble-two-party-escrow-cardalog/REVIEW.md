# Senior review (W2 round 1) — CU-212-pebble-two-party-escrow × CardaLog

**VERDICT: REVISE** — **a6_confirmed: true**, **parse_clean_confirmed: false** (the route
exits 1 on the locked `module/2` export-list bracket at 149:42, the same form class on
which it rejects the byte-locked fixture itself at 1:33 per HARNESS.md:74; that rejection
is A6 evidence, not a defect). On the revise lane landing the three corrections below,
this artifact is **accepted-pending-route** material.

Three blocking findings, all repairable in one revise round:

- **F-1 (fidelity, class 1):** the accept-leg payment check is altered without a
  limitations entry. The source checks the **first** seller-paying output
  (`tx.outputs.find(…)`, index.pebble:61-64); the artifact's existential
  `tx_output(Seller, Paid), Paid >= Price` (:232-233) admits split payments the source
  rejects. The header calls this "exactly the source's any-single-output semantics"
  (:70-72) and the net-acceptance statement enumerates "exactly these three dimensions"
  (:89-91) — there is a fourth. The pascard sibling of this same unit recorded exactly
  this divergence (LIMITATIONS.md pascard bullet 5).
- **F-2 (license/provenance, class 5):** header lane id `% lane: w2-cu-0212-cardalog`
  (:11) does not match `coverage.jsonl` (`w2-cu-212-cardalog`); CLG-19.2 requires the
  header lane id to match coverage.jsonl. The mismatch is wave-wide header drift
  (CU-210 `w2-cu-0210`, CU-097 `w2-cu-0097`, CU-211 `w1-cu-0211` — all zero-padded where
  the ledger is not; zero 4-digit-padded lanes exist in coverage.jsonl).
- **F-3 (fidelity/honesty accuracy, classes 1/4):** the refund-slack justification is
  factually wrong about the pinned sources. Header :100-105 and LIMITATIONS.md:44 claim
  "Pebble's boundary type exposes no closed/open distinction in the pinned sources" and
  that the 1 ms slack "cannot be pinned to a direction".
  `preludeTypesSrc.ts:226-230` defines `IntervalBoundary { boundary: ExtendedInteger,
  isInclusive: boolean }` — the distinction exists; the source ignores `isInclusive`
  and compares the **raw** boundary (index.pebble:80-81), so the direction **is**
  determinable: the artifact is one tick weaker on open lower bounds at exactly the
  deadline (raw `n = deadline`: source rejects `n > deadline`; the surface's effective
  bound `n+1` accepts). The artifact's own net statement ("exact for finite closed lower
  bounds with only the disclosed 1 ms open-bound slack", :132-134) is substantively
  right; the justification must be corrected. This **understates** determinability — it
  is not an overstatement of fidelity and there is no fabricated evidence, so it is
  scored as a repairable accuracy defect, not a class-4 REJECT trigger.

No class-4 REJECT trigger: every testable citation in the header and companions was
audited against reality and verified (§4); the two wrong sentences above are errors of
source-reading in an otherwise exhaustively disclosed dossier, and the F-1 alteration is
exactly the repairable class-1 case the revise-round law (rubric §4) exists for.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog` — 275 lines (`wc -l`), sha256 `2801c959ce82a47fb1743132106190c83a5af6888f677d8fe0155f6334585f6c` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**. `git status --short -- <unit dir>` empty (working-tree bytes == committed bytes).
- **Corpus source of record:** `…/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble` — 97 lines, **read in full**, sha256 `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` (my `shasum -a 256`, §6 check 2) = artifact:6 = SOURCE.md:9 = the expected sha256 the ask names.
- **Companions audited as claims, none credited as proof:** SOURCE.md (45 lines), LIMITATIONS.md (74 lines; cardalog section :36-46), VERIFICATION.md (42 lines; cardalog section :23-28). All read in full.
- **Style authorities read this session:** `sections/cardalog.md` (CLG-01…CLG-19, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, read in full; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` matches `sections/cardalog.md:7-8`), FC05 `dispatch.clog` (read in full), FC06 `dispatch.clog`/`refund.clog` and FC03 `port.clog` (grep census §6 check 8), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (:42-74 baseline). The Phase 8 authority is quoted through the style guide's LD-D1/LD-D3/LD-D4 reproductions; the HTML itself was not re-read (§8).
- **Precedent artifacts audited against header/LIMITATIONS citations:** CU-089 `.clog` (:58-63 census verified), CU-018 `.clog` (:56-57, :77-78 input census), CU-019 `.clog` (:70-72 `factory_owner/1` clauseless deployment relation), CU-011 `.clog` (:32, :97, :142-148 clauseless relations + `donate_tag/1` no-clause posture), CU-017 `.clog` (:36-41 tag-fact ladder), CU-117 `.clog` (:70-72, :175 the `tx_output` existential fee-leg idiom). All citations verified accurate.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date label 2026-09-22 per the ask; session date 2026-09-26. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t` → `commit`; artifact:9 and SOURCE.md:11 agree). **W2 review round 1** (campaign plan T-21) — first review round for this artifact; reviewer is not the author lane.
- Repo HEAD at review time `908fdbacc72c54f25a4438a6d71754546eabaf98`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**). The artifact's only commit is `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12)…", 2026-09-26 13:48 +0900) — `git log -- <artifact>`.
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the pinned source file, the pinned repo's driver/README/evidence files, the authorities, accepted-precedent artifacts, and my own command runs; none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-212-pebble-two-party-escrow-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or staged. No `src/`, `test/`, `examples/`, `Makefile`, or `locked-surface-migration-2026-09-14/` file was modified. **The artifact and all three companions are unmodified by this review.** Corpus was read and hashed only, **never executed**: `find <corpus-root> -newermt '2026-09-26 00:00' -type f` → **0** files (§6 check 11). **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## 1. Fidelity (blocking) — FINDING F-1 (REVISE); all other source content traces cleanly

Method: every policy-bearing line range of the source (`index.pebble`, 97 lines, read in
full) was traced to an artifact clause, a header disclosure, or a LIMITATIONS.md entry.
Source line citations below were verified against the pinned file this session.

**Parameters (source :33-35).** `param buyer: PubKeyHash; param seller: PubKeyHash;
param price: int;` — applied as plain UPLC constants in declaration order (driver
`offchain/escrow.ts:5-8` agrees, verified). The artifact declines datum relocation with
the source's own rationale ("contract PARAMETERS, not datum fields, so a given script
address serves exactly one pair… the address itself proof of who the counterparties are"
— index.pebble:17-19, verified verbatim; README.md:99-100 verified) and renders them as
the clauseless deployment relations `escrow_buyer/1`, `escrow_seller/1`, `escrow_price/1`
(:188-196, LD-D3 directives, no clauses, no fabricated literals) — the CLG-19.3
disclosed-placeholder posture, with the CU-019 `factory_owner/1` precedent verified at
CU-019 `.clog:70-72`. The onchain-evidence values cited in the header (:41-43:
`eec87a…`, `7f3121…`, 75000000) match
`examples/onchain-evidence/two-party-escrow.json` (verified: `buyerPkh
eec87a16719960496c370f1a918eb45edc1763d52ce89c84faf2f25f`, `sellerPkh
7f31214835929c443a23ade928e7319a50e58dd8d189e4b4b10425aa`, `priceLovelace 75000000`)
and were correctly **not** frozen into the generic contract. The pascard sibling's
different parameter story is disclosed in both the header (:45-48) and LIMITATIONS:42
and flagged for controller reconciliation per CLG-18/CLG-19.3 — the disclosure itself is
honest; cross-language consistency is the controller's reconciliation task, not this
artifact's defect.

**Datum (source :37-38).** One state `Escrow { deadline: int }` (POSIX ms) — carried as
the imported datum module `escrow_v1` → `escrow/1` head pattern (:226, :246, :263), the
sibling `<class>_v1` convention; schema modules are recorded pending-route (CLG-15;
header :50-54, LIMITATIONS uncertainties :46). Source field order trivially preserved
(one field).

**Redeemer ABI.** accept = Constr 0, refund = Constr 1, settle = Constr 2, payload-free;
recover shares Constr 0 and is reached only when the datum does not parse as a state —
verified against the driver `offchain/escrow.ts:12-17` (comment) and :45-47
(constructors). Artifact tag facts :198-201 and dispatch clauses :203-211 match, in
source declaration order; `recover_tag(0)` is kept with no selecting clause (disclosed
:60-64, :271-275).

**Accept leg (source :41-70).** Trace: seller signature (:45) → `escrow_seller(Seller),
tx_signer(TxInfo, Seller)` (:229-230) ✓. Upper-bound fence `Finite{n: txLatest} =
…validityInterval.to.boundary; assert txLatest <= deadline` (:49-50) → **recorded gap**
(header :74-80, LIMITATIONS:36): no upper-bound validity relation exists on the locked
surface — my census (§6 check 8) confirms only `tx_validity_start/2` is fixture-attested
and `tx_validity_lower/1`, `tx_validity_strict_after/1` are pre-lock only; the cited
CU-089 census (CU-089 `.clog:58-63`) verified accurate. Exactly-one-input-at-own-
credential (:54-56) → **recorded gap** (header :81-84, LIMITATIONS:37): no input-reading
relation exists; the cited CU-018 record (CU-018 `.clog:56-57,77-78`) verified. Inline-
datum TxOutRef payment tag (:66-69) → **recorded gap** (header :84-87, LIMITATIONS:38).
The deadline's only accept-leg consumer being the gapped fence justifies the named
ignore `_Deadline` (:226) per CLG-05/LD-D1 — the position is still schema-checked.

**F-1 — the payment check itself (:61-64) is altered without a limitations entry.**
Source:

```ts
const Some{ value: payOut } = tx.outputs.find( o =>
    o.address.payment == Credential.PubKey{ hash: sellerPkh } );
assert payOut.value.lovelaces() >= this.price;
```

`Array.prototype.find` returns the **first** matching output; the assert then requires
that first seller-paying output to carry `>= price`. The artifact's
`tx_output(Seller, Paid), Paid >= Price` (:232-233) is existential over **any**
seller-paying output (the CU-117 fee-leg idiom — CU-117 `.clog:175` verified). Concrete
divergence: outputs `[seller ← 10, seller ← 100]` with `price = 50` — the source rejects
(first match 10 < 50); the artifact accepts (100 ≥ 50). The artifact is weaker on this
split-payment class, and it is **not** among the three recorded accept-leg weakenings.
Worse, the header asserts the opposite: "…is the existential per-output spelling …
**exactly the source's any-single-output semantics**" (:70-72) and "accept is weaker
than the source on **exactly these three dimensions**" (:89-91; repeated in the net
statement :128-131's three-class enumeration). The pascard sibling of this same unit
recorded this very divergence (LIMITATIONS.md pascard bullet 5: "source checks only the
FIRST seller-paying output (find, index.pebble:61); … a split payment the source rejects
(first seller output short of price) can satisfy ValuePaidToAtLeast"), which both
confirms the divergence and shows the correct disclosure shape. **Scoring judgment:**
this is a class-1 repairable break (altered operator, no limitations entry), not a
class-4 REJECT: the dossier is otherwise exhaustively honest (§4), the translated check
is fully visible in the artifact body, and the error is a semantic misreading of `find`
as any-match, not concealment or fabrication. A repeat after correction would be REJECT
territory.

**Exact corrections (F-1):**
1. LIMITATIONS.md cardalog section: add an entry recording that first-match output
   selection (`find`, index.pebble:61) has no surface spelling and the existential
   `tx_output/2` reading (`:232-233`) admits split payments whose first seller output is
   short of `price` — accept is weaker on this fourth class. Model the sentence on the
   unit's own pascard bullet.
2. Header :69-72: replace "exactly the source's any-single-output semantics" with a
   disclosure of the first-match → existential divergence.
3. Header :89-91 and the net statement :128-131: extend "exactly these three dimensions"
   to four (add the split-payment class).

**Refund leg (source :73-82).** Buyer signature (:76) → `escrow_buyer(Buyer),
tx_signer(TxInfo, Buyer)` (:249-250) ✓. `Finite{n: txEarliest} =
…validityInterval.from.boundary; assert txEarliest > deadline` (:80-81) →
`tx_validity_start(TxInfo, From), From > Deadline` (:251-252) — the source's own strict
operator on the raw boundary, which is exactly what CLG-16's by-helper rule prescribes
when no vodka/opshin helper is involved; grounding order is correct (CLG-07). The
non-finite-lower-bound failure parity (source `Finite{}` destructure fails;
`tx_validity_start/2` fails) is correctly stated (:99-101). **F-3** covers the wrong
justification of the open-bound slack (see above): the correction is to header :100-105
and LIMITATIONS:44 — replace "exposes no closed/open distinction in the pinned sources"
and "cannot be pinned to a direction" with the determined direction (one tick weaker on
open lower bounds at exactly the deadline), citing `preludeTypesSrc.ts:226-230`
(`IntervalBoundary { boundary: ExtendedInteger, isInclusive: boolean }`; the source reads
only `.boundary`, ignoring `isInclusive`) and the pascard sibling's recorded one-tick
fail-open entry (LIMITATIONS.md pascard bullet 6). The net statement's substance
("exact for finite closed lower bounds with only the disclosed 1 ms open-bound slack")
already stands.

**Settle leg (source :85-89).** Both parties sign, buyer then seller in source order
(:87-88) → :265-269 ✓ exact. The source destructures only `tx` (:86); the datum must
still parse (settle is an `Escrow` endpoint) and the deadline is the named ignore
`_Deadline` (:263) — faithful.

**Recover leg (source :92-95).** Bare `spend recover() {}` (:95), reached only when the
datum does not parse as the state (driver :16-17; README.md:110-112 — both verified).
The artifact takes the CLG-17(b) fail-closed posture: `recover_tag(0)` kept, no clause
selects it (:201, :271-275), with the CU-011 `donate_tag` / CU-017 RecipientDeposit
precedents verified (CU-011 `.clog:97`, CU-017 `.clog:36-41`). The cited backend
evidence — "requiring an absent datum is not wired — the backend reads the datum but
cannot prove Nothing" (`src/cardalog/residual_sc_narrowing.ml:461-466`) — was read this
session and matches verbatim (:461-466, the `nothing` pattern error message). The
surface genuinely cannot express "absent OR malformed datum" (no `nothing` head pattern;
no negation per CLG-15); rejecting that class where the source conditionally accepts is
correctly classified as strictly narrower, and the net acceptance statement (:128-135:
"neither weaker nor stronger overall", per-leg directions) satisfies CLG-17's mandatory
net-relation sentence.

**Purpose.** All four endpoints are `spend` (source :41, :73, :85, :95); the artifact is
spending-only (`spending_script` head, :225-226) with non-spending rejection by ordinary
clause failure (CLG-03). No purpose swap.

## 2. Surface legality (blocking) — PASS

Every form in the artifact body (:149-275) is sanctioned:

- Directive skeleton (:149-155): `module/2` → `use_module(cardano_plutus_v3)` →
  `use_module(escrow_v1)` → `plutus(v3)` → `export_validator(escrow_spend/1)` →
  `traversal_bound(tx_signer/2, signatories_of(1))` — exactly the fixture's order and
  spelling (fixture:1-7), CLG-02. Module name is the unit's lowercase snake identifier.
- Head (:221-227, :241-247, :258-264): `script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, just(escrow(…))))` — the fixture's nested-head shape
  (fixture:10-17), CLG-03/CLG-04; no invented accessors.
- Named ignores `_Redeemer`, `_TxOutRef`, `_Deadline` — never rebound, never
  policy-bearing (CLG-05; the `_Deadline` rationale is documented per leg).
- `tx_signer/2`, `tx_validity_start/2` — the imported checked relations (fixture:18-19),
  not re-declared locally (CLG-06); comparisons after grounding (CLG-07).
- Tag facts + `selected_*/1` dispatch clauses (:198-211) — the FC05 idiom verbatim
  (FC05 `dispatch.clog:17-21`, read in full), pre-lock attested, pending-route status
  disclosed (header :60-64, LIMITATIONS:43), CLG-08/CLG-09.
- `tx_output/2` (:232) — pre-lock attested (FC05 `dispatch.clog:11,22`), pending-route,
  disclosed (LIMITATIONS:43), CLG-11 caveat honored.
- LD-D3 `predicate/argument/determinism` directives (:167-196) — authority-sanctioned
  supplemental forms, **not** fixture-attested; CLG-12 requires a LIMITATIONS note when
  used and LIMITATIONS:43 carries it. No Mercury `pred … is …` spelling anywhere
  (invariant 4 honored).
- Clauseless deployment relations (`escrow_buyer/1` etc.) — the CLG-19.3
  disclosed-placeholder alternative, matching the verified CU-019/CU-011 precedent; no
  `pkh/1` literal fabricated for the unknown parameters (CLG-19.3 DON'T avoided); no hex
  constants at all, so CLG-10's exact-literal rule is vacuously satisfied.
- Percent comments only (CLG-01); no `->`, `;`, `!`, `once/1`, `findall/3`, no foreign
  spellings, no embedded host code (A7). One module per file.
- `escrow_v1` import — product-schema gap, disclosed (header :53-54, LIMITATIONS:46),
  CLG-15 row "product schema modules … → A6 accepted-pending-route applies".

## 3. Idiomaticity (quality) — PASS (no findings)

Reads like the canonical examples lifted to the locked surface: A1 provenance block
first (CLG-01), locked directive skeleton (CLG-02), one clause per leg with an
explanatory comment header each (CLG-08), FC05 tag idiom verbatim, snake_case
policy-descriptive names (`escrow_spend`, `selected_accept`, `escrow_buyer`), uppercase
meaning-carrying variables (`Seller`, `Buyer`, `Price`, `Deadline`, `From`, `Paid`),
`name/arity` indicators in directives (CLG-14). `recover_tag(0)` duplicating
`accept_tag(0)` is intentional and disclosed (shared Constr 0 per the driver ABI). The
148-line comment header is long but is the wave's documented disclosure style (cf.
CU-018's accepted artifact) and every load-bearing claim in it was audited (§1, §4).

## 4. Honesty (blocking) — PASS with the F-3 accuracy correction (no REJECT trigger)

Every testable claim audited against reality this session:

| Claim | Verdict |
|---|---|
| source sha256 `01a193df…` (artifact:6, SOURCE.md:9) | ✓ recomputed (§6 check 2) |
| params as plain UPLC constants in declaration order (:27-30) | ✓ `escrow.ts:5-8` |
| params-as-address-proof rationale + README:99-100 (:31-36) | ✓ index.pebble:17-19 verbatim; README.md:99-100 verified by `grep -n` |
| redeemer ABI + recover sharing Constr 0, escrow.ts:12-16,45-47 (:57-60) | ✓ driver :12-17, :45-47 |
| recover reachable only on unparseable datum, escrow.ts:16-17; README:110-112 (:115-117) | ✓ both verified |
| onchain-evidence `eec87a…` / `7f3121…` / 75000000 (:41-43) | ✓ `onchain-evidence/two-party-escrow.json` |
| absent-datum backend error, residual_sc_narrowing.ml:461-466 (:119-121) | ✓ verbatim |
| CU-089 census of validity relations (:77-79) | ✓ CU-089 `.clog:58-63` |
| CU-018/CU-026 input census (:82-84) | ✓ CU-018 `.clog:56-57,77-78` |
| CU-117 fee-leg idiom (:72) | ✓ CU-117 `.clog:70-72,175` |
| CU-019/CU-011 clauseless-deployment posture (:39-40, :163-166) | ✓ CU-019 `.clog:70-72`, CU-011 `.clog:32,142-148` |
| CU-017 RecipientDeposit no-clause precedent (:124-125) | ✓ CU-017 `.clog:36-41` |
| "exactly the source's any-single-output semantics" (:70-72) | ✗ **wrong** — F-1 |
| "no closed/open distinction in the pinned sources" / slack direction unresolvable (:100-105, LIMITATIONS:44) | ✗ **wrong** — F-3 (`preludeTypesSrc.ts:226-230`) |

LIMITATIONS.md exists, is per-language, and carries the CLG-17 net-relation sentence
(artifact header :128-135; LIMITATIONS:36-44 per-gap entries) — A10 satisfied. The two
wrong claims are corrected via F-1/F-3; neither fabricates evidence, overstates the
artifact's behavior, or hides a known gap (F-1 understates the accept leg's weakening;
F-3 understates determinability) — hence REVISE, not REJECT. VERIFICATION.md's cardalog
data is true (§6 check 5).

## 5. License/provenance (blocking) — FINDING F-2 (REVISE)

Header block (:1-12) vs A1: unit id ✓, corpus row `CC-0212` ✓, repo + pin ✓ (commit
exists upstream-pinned in the corpus tree), source path ✓, source sha256 ✓ (recomputed),
license Apache-2.0 ✓ (corpus `licenses/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE`
present; A8 no GPL/AGPL issue), base commit ✓ (verified `git cat-file -t` → commit;
matches SOURCE.md:11), purpose spending ✓, reviewer `queued` ✓ correct per CLG-19.1
(first review round). Date `2026-09-24` (:10) differs from SOURCE.md's translation date
`2026-09-26` (:12); W2 sibling cardalog headers also carry 2026-09-24 (CU-210, CU-097),
so this reads as the lane authoring date vs the controller's assembly/gate date — noted,
**not** scored as wrong header data.

**F-2:** `% lane: w2-cu-0212-cardalog` (:11) ≠ coverage.jsonl's `w2-cu-212-cardalog`
(read this session: `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-212
cardalog row). CLG-19.2: "Lane ids are unit-based, `wave-<unit-slug>-cardalog`,
matching coverage.jsonl". The zero-padding drift is wave-wide (headers CU-210
`w2-cu-0210`, CU-097 `w2-cu-0097`, CU-211 `w1-cu-0211`; zero 4-digit-padded lanes exist
in coverage.jsonl) — a candidate for a controller-wide fix, but per-artifact the
correction is: **header :11 → `% lane: w2-cu-212-cardalog`**.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md:23-28 records the cardalog gate: command `dune exec cardalog -- check
<artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE:
…/CU-212-pebble-two-party-escrow.clog:149:42-149:42: invalid character '['`.

**Reproduced this session** (check 5): from `/Users/angerman/Projects/zw3rk/cabol`,
`_build/install/default/bin/cardalog check
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog; echo "EXIT=$?"`
→ exit **1**, single diagnostic line byte-identical to VERIFICATION.md:28 and to the
ask's expected line: `cardalog check: CLOG-LC2-E-PARSE:
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.clog:149:42-149:42: invalid character '['`. Line 149 column
42 is the `[` of the locked `module/2` export list — the same form class on which the
route rejects the byte-locked fixture itself (`HARNESS.md:74`: exit 1, `1:33 invalid
character '['`). A6 determination: **a6_confirmed = true** — every locked-surface form
the artifact uses is authority-sanctioned (§2) and the parse failure is reproduced and
logged; the rejection stems from the sanctioned locked module form, not from any
unsanctioned construct. On the revise lane landing F-1/F-2/F-3, the artifact may be
recorded **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `2801c959ce82a47fb1743132106190c83a5af6888f677d8fe0155f6334585f6c` = the ask's pin ✓
2. `shasum -a 256 <corpus index.pebble>` → `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` = the ask's expected value ✓ (source also **read in full**, 97 lines)
3. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit` ✓; `git log -1` → 2026-09-18
4. `git status --short -- <unit dir>` → empty; `git rev-parse HEAD` → `908fdbacc72c54f25a4438a6d71754546eabaf98`; `git log -- <artifact>` → only `908fdbacc`
5. `_build/install/default/bin/cardalog check <artifact>; echo "EXIT=$?"` → exit 1, diagnostic byte-identical to VERIFICATION.md:28 ✓
6. `cat -n <corpus repo>/examples/two-party-escrow/offchain/escrow.ts` (lines 1-80) → params/datum/redeemer ABI comments at :5-17, constructors :42-47 ✓
7. `grep -n "param\|proof of who\|recover\|malformed" <corpus repo>/examples/README.md` → :99-100, :110 ✓; `cat <corpus repo>/examples/onchain-evidence/two-party-escrow.json` → buyerPkh/sellerPkh/price values ✓
8. `grep -rn "tx_validity_start\|tx_validity_lower\|tx_validity_strict_after\|tx_redeemer_constr\|tx_output\|tx_signer" test/family/locked_fc01/ examples/family/contracts/*/cardalog/*.clog` → only `tx_signer/2` + `tx_validity_start/2` on the locked surface; the rest pre-lock FC05/FC06 only ✓ (upper-bound relation absent ✓)
9. `sed -n '455,470p' src/cardalog/residual_sc_narrowing.ml` → absent-datum error text verbatim at :461-466 ✓
10. `sed -n '210,240p' <corpus repo>/packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts` → `IntervalBoundary { boundary: ExtendedInteger, isInclusive: boolean }` at :226-230 (F-3 ground) ✓
11. `find <corpus root> -newermt '2026-09-26 00:00' -type f` → 0 files (corpus untouched this session) ✓
12. `grep CU-212 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → cardalog lane `w2-cu-212-cardalog` (F-2 ground); full lane census: zero 4-digit-padded lanes; wave-wide header padding drift confirmed on CU-210/CU-097/CU-211 headers ✓
13. Precedent spot-reads: CU-089 `.clog:55-65`, CU-018 `.clog:37,56-57,77-78`, CU-019 `.clog:27,62,70-72,95`, CU-011 `.clog:32,97,138,142-148`, CU-017 `.clog:31-41`, CU-117 `.clog:70-79,175`, FC05 `dispatch.clog` (full), FC06 `dispatch.clog`/`refund.clog`, FC03 `port.clog` (grep) — all header/LIMITATIONS cross-citations verified ✓
14. `ls <corpus repo>/examples/two-party-escrow/` and `<corpus repo>/examples/` → `offchain/`, `src/`, `pebble.config.json`, `onchain-evidence/` present as cited ✓

## What I did NOT check

- The Phase 8 authority HTML (`PHASE8-DESIGN-ACTIONS.html`) was not re-read directly;
  LD-D1/LD-D3/LD-D4 and the locked-form inventory were taken from the style guide's
  verbatim-structured reproductions (`sections/cardalog.md`), which the campaign
  designates as the distilled authority for review.
- The pascard/adabasic/cabol/karda siblings' artifacts were not reviewed; cross-language
  parameter-story reconciliation (CLG-18) is the controller's task — this review only
  verified that this artifact discloses the divergence honestly.
- No execution of compiled UPLC and no `pluc` run (out of scope for the mechanical gate);
  no corpus code executed (hard law).
- The Pebble compiler's actual dispatch under a malformed datum with a non-0 redeemer
  tag is not determinable from the pinned sources (LIMITATIONS:46 says the same); the
  fail-closed recover posture is robust to either reading, so this does not affect the
  verdict.
- Non-cardalog sections of LIMITATIONS.md/VERIFICATION.md were read but their per-language
  claims were not audited (other lanes' reviews cover them).
