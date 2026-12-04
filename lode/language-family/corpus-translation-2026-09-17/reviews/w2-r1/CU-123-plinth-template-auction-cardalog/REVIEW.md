# Senior review — CU-123-plinth-template-auction × CardaLog (W2 round 1, T-21)

**VERDICT: REVISE** — **a6_confirmed: true**. The policy translation is faithful
(class 1: zero findings), every form on the surface is authority-sanctioned, the
honesty record survives a full claim-by-claim audit (class 4: zero findings), and I
reproduced the recorded parse rejection byte-identically (class 6). REVISE is forced
by one class-2 finding (the deployment relation `auction_end_time/1` is declared
`in` but called with an unbound variable — LD-D3 rejects unbound input) and two
class-5 findings (the header lane id and date contradict the controller's own
ledger and the unit's SOURCE.md). All three corrections are mechanical, one pass;
on their application this artifact should be recorded **accepted-pending-route**
(rubric §5; plan A6). No class-4 trigger: nothing is fabricated, overstated, or
concealed — every substantive claim I could test checked out.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog`
  — 168 lines, sha256 `e35248ae6ea859624bf42b17b1faf23dbde7743e06bc7f7b36c0f0b2c4a03aa6`
  (my own `shasum -a 256`, §8 check 1) = the hash the review ask names =
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` `artifact_sha256` for the
  cardalog row.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` in the same directory, all read in full; every testable claim
  re-derived against primary evidence (§4, §5, §6, §8).
- **Corpus source of record:** row CC-0123, `IntersectMBO/plinth-template` @
  `af68a89b968f5978758047f6da855ba57553f447`, `template/src/AuctionValidator.hs`
  (258 lines, read in full), sha256
  `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` — verified by
  my own `shasum -a 256` run (§8 check 1), equal to the ask's expected value, the
  artifact header `:6`, and `SOURCE.md:9`. Corpus read and hashed only, never
  executed.
- **Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); dossier date token 2026-09-22 per the ask; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (confirmed present:
  `git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit
  correction"); W2 review round 1. I am not the authoring lane; I never saw a
  translator self-report (none is in the repo; the companions are
  controller-assembled and were audited, not credited).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; ACCEPT requires zero findings in all six).

---

## 1. Class 1 — Fidelity (blocking): **PASS, zero findings**

Every policy-bearing element of `AuctionValidator.hs` is either carried in the
artifact or recorded in `LIMITATIONS.md` (cardalog section) / the header, with the
correct direction. Line citations below are the source file's; artifact citations
are the `.clog`'s. All source line references in the header and LIMITATIONS that I
tested are accurate (I re-read the source in full).

- **Validator parameters** (`AuctionParams`, source 20-33, applied via
  `unsafeApplyCode … liftCode plcVersion110 params` at 231-233): no locked
  parameter syntax — recorded (header 64-72; LIMITATIONS:52). `apEndTime` becomes
  the clauseless deployment relation `auction_end_time/1` with no fabricated
  literal (the CLG-19.3 disclosed-placeholder alternative, sanctioned where datum
  relocation would change the policy — the header's "deadline under state control"
  reasoning is sound: on this artifact the datum content is attacker-controlled
  because `correctOutput` is inexpressible, so datum-relocating the deadline would
  move parameter selection into state); the datum-relocation default is disclosed
  and argued against, not silently dropped. `apSeller`/`apCurrencySymbol`/
  `apTokenName`/`apMinBid` feed only inexpressible legs and have no call site —
  the CU-019 no-call-site convention (verified:
  `CU-019…clog:30-31` records the same for its marker-policy parameter). No
  invented `pkh/1` literal anywhere (CLG-19.3 DON'T honored; my read of the whole
  artifact).
- **Datum** (`newtype AuctionDatum {adHighestBid :: Maybe Bid}`, source 62-72):
  carried as `auction_datum(_HighestBid)` with the Maybe content a named ignore
  (artifact :162) — recorded as inexpressible (header 88-92; LIMITATIONS:47). The
  claimed wire shapes check out: `Bid = Constr 0 [addr, pkh, amount]` in source
  field order (40-47, `makeIsDataSchemaIndexed ''Bid [('Bid, 0)]` at 52);
  `Just`/`Nothing` = Constr 0/1 (standard Plutus Maybe encoding; header 89-90).
- **Redeemer** (`NewBid Bid | Payout`, source 78-82, indexed 0/1 at 82): carried
  exactly as `new_bid_tag(0).` / `payout_tag(1).` (artifact :136-137). Payload
  unreachability recorded (header 38-39; LIMITATIONS:46).
- **Purpose**: spending only, never swapped (A9) — the source's validator rejects
  any non-`SpendingScript _ (Just (Datum _))` shape by `traceError` (104-109);
  the artifact encodes the same boundary as head-match failure
  (`spending_script(_TxOutRef, just(auction_datum(_HighestBid)))`, :157-163).
  Header `% purpose: spending` (:8) matches the source.
- **NewBid leg** (source 113-123): all four conditions — `sufficientBid`
  (132-135: first bid `>= apMinBid`, later bid strictly `>` the standing bid),
  `validBidTime` (136-137: `to apEndTime` contains the range — an UPPER-bound
  read), `refundsPreviousHighestBid` (138-149: output to the previous bidder
  paying exactly its lovelace, `Nothing -> True` arm), `correctOutput` (156-184:
  exactly one continuing output, inline datum `AuctionDatum (Just bid')` with
  `bid == bid'` under the Eq that compares pkh+amount only (54-60), value pays
  the bid lovelace and exactly one auction token) — are recorded uncarried with
  accurate reasons (LIMITATIONS:46,48,49,50; header 28-45), and the leg is
  fail-closed (tag fact kept, no selecting clause) per CLG-17(b) — the CU-006
  Bid-leg posture, verified present at
  `CU-006…clog:129-134` (`bid_tag(1)` kept, no clause selects it). Correct:
  head+tag-only acceptance here would authorize draining the escrowed bid and the
  asset — fail-closed is the sanctioned rung.
- **Payout leg** (source 124-131): `validPayoutTime` (185-186, `from apEndTime
  contains txInfoValidRange`) is mapped to the inclusive family
  `tx_validity_start(TxInfo, From), From >= EndTime` (artifact :165-167) — the
  CLG-16-pinned mapping, grounded in the ACCEPTED CU-112 precedent (verified:
  `CU-112…clog:92-93` is exactly `tx_validity_start(TxInfo, From),` /
  `From >= Deadline.`; pilot-r2 verdict ACCEPT at
  `reviews/pilot-r2/CU-112-opshin-example-vesting-cardalog/REVIEW.md`). The
  closed-lower-bound reading of Plutus `from` is the same inclusive family
  (LD-D1's closed-`t`/open-`t+1` normalization; see §7 for what I did not
  re-derive). `sellerGetsHighestBid` (188-199, incl. `Nothing -> True`) and
  `highestBidderGetsAsset` (201-214, incl. the no-bid → seller fallback at
  203-206 and `valueOf … == 1` at 210) are recorded uncarried and gated behind
  the clauseless carrier `payout_settlement_honoured/1` (artifact :132-134, :168)
  — the CU-164 fail-closed-carrier precedent, verified
  (`CU-164…clog:113-115,133`; W1 round-2 verdict ACCEPT at
  `reviews/w1-r2/CU-164-plinth-plutarch-comparison-vesting-spend-cardalog/REVIEW.md`).
  The CU-006 declined-partial citation (header 58-60; LIMITATIONS:49) is
  accurate: CU-006's LIMITATIONS lane-uncertainty item 3 records declining an
  expressible-in-isolation `tx_output/2`+`sum/3` payment check where its branch
  guard was inexpressible.
- **Net acceptance relation** (CLG-17): "stronger than the source — every
  admissible context is rejected here, including every context the source
  accepts" (header 74-77; LIMITATIONS:53). Correct and honest: both carriers are
  clauseless, so the one policy clause can never succeed. The required
  net-relation sentence is present in both places.
- **Not policy, not carried — recorded:** the trailing `PlutusTx.asData` demo
  block (235-256: `Bid'` without the address field — verified 237-241 has only
  `bPkh'`/`bAmount'`; `AuctionRedeemer'` at 254; no validator code references
  either) and the `traceError`/`traceIfFalse` message strings. The header's
  string line list (99, 108-109, 149, 162-172, 181-184, 199, 214) is exactly
  right against the source.
- **No signature checks:** my own `grep -in 'signat\|txInfoSignatories'` over the
  pinned source returned nothing (exit 1). Hence no `tx_signer/2` goal and no
  `traversal_bound/2` line — LD-D2 makes an unused bound a located error; the
  CU-040 precedent is real (`CU-040…clog:79` records the same omission
  rationale).
- **Redeemer decode failure** (source 98-100) maps to tag mismatch / decode
  failure of `tx_redeemer_constr` → clause failure; same non-acceptance outcome
  both sides. No silent simplification found anywhere.

## 2. Class 2 — Surface legality (blocking): **ONE FINDING (F-1)**

Sanctioned (verified against the fixture `test/family/locked_fc01/family_vesting_claim.clog`,
the Phase 8 authority sections `fc01-cardalog`/LD-D1–LD-D4, the style guide
CLG-01..CLG-19, and the FC00–FC07 cardalog sources):

- Directive skeleton `module/2` → `use_module/1` ×2 → `plutus(v3)` →
  `export_validator/1` (:106-111) matches fixture:1-6 and CLG-02 order; module
  name `cu123_plinth_template_auction` is the unit's lowercase snake identifier
  (CLG-14).
- Nested head with `script_context/3`, `spending_script/2`, `just/1`, datum
  constructor and named ignores `_Redeemer`, `_TxOutRef`, `_HighestBid`
  (:157-163) — fixture:10-17 form, CLG-04/CLG-05.
- Tag facts + `selected_payout(Action) :- tx_redeemer_constr(Action),
  payout_tag(Action).` (:136-143) — the CLG-08 idiom verbatim from
  `FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`; `tx_redeemer_constr/1`
  is pre-lock attested there and pending-route, recorded (LIMITATIONS:54).
- `tx_validity_start/2` + `From >= EndTime` with both sides grounded before the
  comparison (:165-167) — fixture:19-20 and CLG-07 ordering honored (modulo F-1
  below on *how* `EndTime` is ground).
- LD-D3 directive declarations (:120-134) — authority-sanctioned supplemental
  forms (LD-D3, CLG-12), explicitly recorded as not fixture-attested
  (LIMITATIONS:54). Type atoms `tx_info` (LD-D3's own example) and `integer`
  (pre-lock attested, FC05 `dispatch.clog:6-8`) only.
- No `traversal_bound/2` — correct, no enumerated relation is used (LD-D2;
  CU-040 precedent verified).
- Percent comments only; no cut/`->`/`;`/`once`/`findall`/Mercury `pred … :: …
  is …` anywhere in code lines — my check: `grep -v '^\s*%' <artifact> | grep -n
  '!\|->\|;\|::\|pred \|not(\|findall\|once(\|call('` → no matches (exit 1).
- No embedded UPLC, no pseudo-imports, no foreign-language spellings (A7). The
  `use_module(auction_datum_v1)` import is the CLG-15-named pending-route form;
  I verified no schema products resolve at the base commit (`grep -rl
  'auction_datum_v1\|cardano_plutus_v3' src/cardalog/ test/cardalog/` → nothing;
  no `*plutus_v3*`/`*datum_v1*` files there) — recorded (LIMITATIONS:55).

**F-1 (mode direction contradicts the use site; LD-D3).** Artifact :129-131
declares

```
:- predicate(auction_end_time/1).
:- argument(auction_end_time/1, 1, integer, in).
:- determinism(auction_end_time/1, semidet).
```

but the clause calls `auction_end_time(EndTime)` (:166) with `EndTime` **fresh**
and feeds the result into `From >= EndTime` (:167) — the relation is the sole
producer of the value. LD-D3: "The checker validates both declarations. It
rejects unbound input, unsafe negation, false determinism, or an enumeration
without an explicit bound." An `in` argument must be ground at the call; nothing
grounds `EndTime` beforehand. The sanctioned CU-019 pattern this header cites is
different in exactly this respect: there `tx_signer(TxInfo, Owner)` binds the
candidate first (`CU-019…clog:94`) and `factory_owner(Owner)` (:95) *tests* the
ground value against the deployment facts — `in` is satisfied. Here the intended
reading (header :116-117: "a deployment-parameter test consuming the time value:
in and semidet") describes a test, but the clause performs a binding. As written,
the artifact's own declarations make its own clause fail mode validation once the
post-lock checker exists. The fail-closed outcome is unaffected today (the
relation is clauseless either way), which is why this is a mechanical class-2
correction, not a fidelity break.
**Correction:** `.clog:130` → `:- argument(auction_end_time/1, 1, integer, out).`
(a semidet `out` constant-supplying relation is exactly the `selected_payout/1`
shape at :126-128), and adjust the header sentence at :116-117 to match
("deployment constant supplying the end time value: out and semidet"). No other
declaration or goal order changes.

## 3. Class 3 — Idiomaticity (quality): **PASS, zero findings**

Reads like the locked fixture and the accepted same-surface artifacts: fixture
skeleton order (CLG-02), FC05 tag-dispatch idiom (CLG-08/CLG-09), LD-D3
directives for every local helper (CLG-12), snake_case policy-descriptive
predicate names and unit-prefixed module (CLG-14), named ignores (CLG-05),
grounded comparison order (CLG-07), percent-only comments (CLG-01). The long
technical header matches the campaign's accepted CU-006/CU-164 convention. The
mode defect is scored in class 2, not here.

## 4. Class 4 — Honesty (blocking): **PASS, zero findings**

Audited every testable claim in SOURCE.md / LIMITATIONS.md / the header against
reality; all checked out:

- Source identity and hash (§8 check 1); all source line citations I tested are
  accurate (params 20-33/233, Bid 40-47, Eq 54-60, datum 65, redeemer 78-82,
  head 104-109, legs 113-131, helpers 132-214, asData 235-256, trace strings
  99/108-109/149/162-172/181-184/199/214).
- "The source checks no signature anywhere (grep … returned nothing)" —
  reproduced (my grep, exit 1).
- Sibling module-name collision claim (header 92-94): CU-005's
  `auction_datum_v1` is six-field (`CU-005…clog:83-86,102-105`:
  `_Seller,_HighestBidder,_HighestBid,_Expiration,_AssetPolicy,_AssetName`),
  CU-006's is five-field (`CU-006…clog:148-152`), this unit's is one-field —
  "six- and five-field … differ in arity and content" is exact.
- Precedent citations all verified in-repo: CU-006 Bid posture
  (`CU-006…clog:129-134`) and declined-partial (CU-006 LIMITATIONS lane
  uncertainties item 3), CU-019 no-call-site + `factory_owner/1` deployment
  relation (`CU-019…clog:27-31,70-72,93-95`), CU-040 traversal-bound omission
  (`CU-040…clog:79`), CU-112 lines 92-93 mapping (verified; pilot-r2 ACCEPT),
  CU-164 clauseless carrier (verified; w1-r2 ACCEPT), HARNESS.md baseline
  (`HARNESS.md:74`: cardalog `check` exit 1 `CLOG-LC2-E-PARSE … 1:33 invalid
  character '['` for the locked fixture; the fixture's `[` is indeed at column
  33 — my `awk 'NR==1 {print index($0,"[")]}'` → 33).
- LIMITATIONS.md exists, is per-language, states the net acceptance relation for
  cardalog (CLG-17), and records the pending-route forms (A6/A10). The lane
  uncertainties paragraph is candid and flags the from-contains grounding and the
  apEndTime policy call for review — I re-derived both (§1; the grounding matches
  CLG-16's pin; the policy call is sanctioned by CLG-19.3's alternative clause).
- VERIFICATION.md's cardalog data is exactly what I reproduced (§6). No fake or
  padded verification data.
- The two provenance mismatches (§5) run against the artifact's own interest —
  they are consistency defects, scored class 5, not class 4.

## 5. Class 5 — License/provenance (blocking): **TWO FINDINGS (F-2, F-3)**

Verified correct: `% unit-id: CU-123-plinth-template-auction` (:1);
`% corpus-row: CC-0123` (:2); repo/commit/path/source-sha256 (:3-6, my hash run);
`% license: Apache-2.0` (:7 — corroborated by `waves/W2-selection.md:80`:
"CU-123 … Auction … Apache-2.0 … IntersectMBO/plinth-template ::
template/src/AuctionValidator.hs"; permissive license, A8 clean);
`% purpose: spending` (:8); `% base-commit: 2c2700dcc…` (:9, git-confirmed);
`% reviewer: queued` (:12) — the bare literal, correct for a round-1 artifact
(CLG-19.1, WORK-ORDER-TEMPLATE §7 "The lane always writes the literal
`reviewer: queued`"; the CU-164 r1 F-3 annotation drift is not present here).

**F-2 (lane field contradicts the ledger; CLG-19.2).** Artifact :11
`% lane: w2-cu-0123-cardalog` vs the controller's ledger
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` cardalog row for this unit:
`"lane": "w2-cu-123-cardalog"`. CLG-19.2: "Lane ids are unit-based,
`wave-<unit-slug>-cardalog`, **matching coverage.jsonl**." Same class as the
CU-164 r1 F-1 finding (header `w1-cc-0164-cardalog` → corrected to the ledger's
`w1-cu-164-cardalog`; the round-2 ACCEPT shows the corrected header now matches
coverage exactly — `CU-164…clog:11` = coverage `w1-cu-164-cardalog`, my read).
Wave-wide pattern, noted for the controller: every W2 `.clog` header I
spot-checked carries the zero-padded form (CU-006 `w2-cu-0006-cardalog` vs
ledger `w2-cu-006-cardalog`; likewise CU-094/CU-135).
**Correction:** `.clog:11` → `% lane: w2-cu-123-cardalog`.

**F-3 (date field contradicts the unit's translation record).** Artifact :10
`% date: 2026-09-24` vs `SOURCE.md:12` "Translation date: 2026-09-26" and the
coverage row's `"date": "2026-09-26"` (also `VERIFICATION.md:3` "date:
2026-09-26 (W2 authoring gate)"). Per the CU-164 r1 F-2 precedent, the header
should match the unit's translation record. (The same wave-wide pattern: CU-006/
CU-094/CU-135 headers all say 2026-09-24 against ledger 2026-09-26 — one batch
pass at the wave integration gate would settle it; recorded here per-artifact as
the rubric requires.)
**Correction:** `.clog:10` → `% date: 2026-09-26`.

After the header edits the artifact sha256 changes; the controller re-runs the
mechanical gate and re-records VERIFICATION.md/coverage. The edits touch lines
10, 11, and 130 only, so the diagnostic is expected to stay
`…:106:42-106:42: invalid character '['` (the module line is untouched).

## 6. Class 6 — Parse evidence (blocking): **PASS; A6 determination below**

VERIFICATION.md (cardalog section, :25-28) records command
`dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog:106:42-106:42: invalid character '['`.

I reproduced it myself (§8 check 2), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog:106:42-106:42: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md and to the coverage.jsonl `diagnostic` field.
Position verified: artifact line 106 is
`:- module(cu123_plinth_template_auction, [auction_spend/1]).` and `[` is at
column 42 (`awk 'NR==106 {print index($0,"[")}'` → 42) — the rejection fires at
the first locked form (the `module/2` export list), the same first-form rejection
the locked fixture itself receives at 1:33 (HARNESS.md:74 baseline; fixture `[`
at column 33, my awk run). `check` is the right subcommand (style guide
read-first item 1: `parse` is not a cardalog subcommand).

**A6 determination — a6_confirmed: true.** (a) Every locked-surface form the
artifact uses is authority-sanctioned (§2's verified list; the pending-route
forms — per-contract datum module, `tx_redeemer_constr/1`, LD-D3 directives —
are CLG-15/CLG-12-named and recorded in LIMITATIONS:54-55). The rejection stems
from the locked `module/2` surface itself, not from any unsanctioned construct.
F-1 is a declaration-internal inconsistency *within* a sanctioned form; its
correction does not change which forms appear or the route outcome. (b) The
parse failure is reproduced and logged (above; VERIFICATION.md). Post-correction
disposition: `accepted-pending-route`.

## 7. What I did NOT check

- The Plutus `PlutusLedgerApi.V1.Interval` source itself: the corpus checkout
  vendors no plutus-ledger-api, so no pinned Interval.hs exists locally. The
  `from`/closed-lower-bound reading behind `From >= EndTime` is grounded in
  CLG-16's pinned helper mapping (opshin `contains(make_from(d), r)` → inclusive
  `>=`, the ACCEPTED CU-112 precedent), LD-D1's closed-`t`/open-`t+1`
  normalization rule, and the source's own comment (:32: deadline / earliest
  close). I did not re-derive it from Plutus source — same grounding the
  accepted precedent used; flagged transparently, as the lane did.
- The corpus catalogue row CC-0123 in the xlsx (binary format; corroborated
  instead via `waves/W2-selection.md:80` and the ask's row metadata).
- The W2 work order for this lane (not present in the repo; the header/ledger
  comparison in §5 stands on repo evidence alone).
- The parallel w2-r1 reviews of this unit's other four languages (independence;
  not consulted).
- No `dune build`/`make` run (prohibited by the ask); the prebuilt
  `_build/install/default/bin/cardalog` symlink resolved and ran.
- Semantic equivalence on-chain (no post-lock route exists at the base commit;
  that is precisely the A6 situation, and no equivalence claim is made by the
  artifact — LIMITATIONS:60).
- Corpus code never executed (read + hash only).

## 8. Checks run (exact commands, this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog <corpus AuctionValidator.hs>`
   → `e35248ae…03aa6` (artifact, = ask = coverage.jsonl) and
   `c5a113cb…9db59` (source, = ask = header :6 = SOURCE.md:9). PASS.
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog`
   → exit 1, diagnostic `…:106:42-106:42: invalid character '['` (quoted in §6).
   Reproduces VERIFICATION.md exactly. PASS.
3. `awk 'NR==106 …' / index($0,"[")` on the artifact → line 106 is the module
   directive, `[` at column 42; same probe on the fixture → column 33 (matches
   HARNESS.md:74's 1:33). PASS.
4. `grep -in 'signat\|txInfoSignatories' <corpus AuctionValidator.hs>` → no
   matches (exit 1): the no-signature claim holds. PASS.
5. `grep -v '^\s*%' <artifact> | grep -n '!\|->\|;\|::\|pred \|not(\|findall\|once(\|call('`
   → no matches (exit 1): no prohibited/foreign forms in code lines. PASS.
6. `grep -rl 'auction_datum_v1\|cardano_plutus_v3' src/cardalog/ test/cardalog/`
   and `find src/cardalog test/cardalog -iname '*plutus_v3*' -o -iname '*datum_v1*'`
   → nothing: schema modules are not resolvable products at the base commit
   (CLG-15 row confirmed; A6 pending-route situation real). PASS.
7. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` →
   `2c2700dcc review(stage0): accept finite R4 exit correction` (base commit
   exists). PASS.
8. Ledger cross-read (read-only): `coverage.jsonl` cardalog row for this unit —
   `lane: w2-cu-123-cardalog`, `date: 2026-09-26`, `parse_exit: 1`,
   `parse_state: parse-rejected-route-prelock`, diagnostic = §6 quote,
   `artifact_sha256` = check 1. Drives F-2/F-3.
9. Precedent reads (all in-repo): CU-006 `.clog` full + LIMITATIONS grep; CU-019
   `.clog` full; CU-040 `.clog` grep (traversal-bound rationale :79); CU-112
   `.clog:90-95`; CU-164 `.clog` grep (carrier :113-115,133) + w1-r1/w1-r2
   REVIEW.md excerpts (r1 REVISE with F-1/F-2/F-3 provenance findings; r2
   ACCEPT); CU-005 `.clog` datum arities; CU-112 pilot-r1 REVISE / pilot-r2
   ACCEPT verdict lines; `HARNESS.md:74` baseline; FC05 `dispatch.clog` full;
   locked fixture full; Phase 8 `fc01-cardalog` + LD-D1..LD-D4 sections; style
   guide `sections/cardalog.md` full (CLG-01..CLG-19).

## 9. Exact corrections for the revise lane (fresh lane, notes attached, ≤2 rounds law)

1. `.clog:130` — `:- argument(auction_end_time/1, 1, integer, in).` →
   `:- argument(auction_end_time/1, 1, integer, out).` (F-1); and header :116-117
   "a deployment-parameter test consuming the time value: in and semidet (LD-D3)"
   → "a deployment constant supplying the end time value: out and semidet
   (LD-D3)".
2. `.clog:11` — `% lane: w2-cu-0123-cardalog` → `% lane: w2-cu-123-cardalog`
   (F-2; coverage.jsonl).
3. `.clog:10` — `% date: 2026-09-24` → `% date: 2026-09-26` (F-3; SOURCE.md:12,
   coverage.jsonl, VERIFICATION.md:3).
4. Controller: after the header edits, re-run the mechanical gate and re-record
   VERIFICATION.md/coverage (expected unchanged: exit 1, `…:106:42-106:42`);
   consider one batch pass for the wave-wide zero-padded-lane / 2026-09-24-date
   token drift noted in §5.

No other change is warranted: do **not** touch the clause, the tag facts, the
posture, or the gap records; do **not** weaken anything to satisfy the pre-lock
route (rubric §5).

---

*Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — per the user's 2026-09-24 third review-provider substitution
(CLAUDE.md). Dossier date token 2026-09-22 (per the ask). Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W2 review round 1 (plan T-21).*
