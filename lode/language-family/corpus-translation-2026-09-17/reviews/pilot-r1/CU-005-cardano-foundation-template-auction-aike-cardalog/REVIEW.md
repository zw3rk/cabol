# Senior review (pilot round 1) — CU-005-cardano-foundation-template-auction-aike × CardaLog

**VERDICT: REVISE** — **a6_confirmed: false**. Two blocking class-2 (surface-legality)
findings: the artifact uses a strict `>` comparison operator (artifact:105, :124) and a
unification goal `HighestBidder = ""` (artifact:103), neither of which exists in the
published CardaLog surface grammar, neither of which is sanctioned by the locked fixture,
the Phase 8 authority, or the style guide. A6 limb (b) holds (the parse failure is
reproduced and logged) but limb (a) fails, so the artifact cannot be certified
`accepted-pending-route` (rubric §5: "Never credit an artifact whose rejection stems from
an unsanctioned construct"). **Not REJECT**: no class-4 (honesty) trigger fires — the lane
self-flagged both forms as unattested judgments and asked for reviewer eyes
(`LIMITATIONS.md:49`, `:55`), and every other testable companion claim I checked was
accurate. This consumes revise round 1 of the maximum 2 (rubric §4).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.clog` — 124 lines (`wc -l`), sha256 `e3536b42f399f25c9a30b4f804c2f7f301517e29969e61e8ebc41c3b9d4cb687` (my `shasum -a 256`, §7 check 1) = the hash the ask names = `coverage.jsonl` `artifact_sha256`.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak` — 406 lines, sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` (my `shasum -a 256`, §7 check 2) = the expected hash in the ask = artifact header `source-sha256` (artifact:6) = `SOURCE.md:9` = `units.jsonl` `source_sha256`. **Read in full** (§6 trace).
- **Companions audited, none credited as proof:** `SOURCE.md`, `LIMITATIONS.md` (cardalog section `:38-55`, plus the four sibling-language sections read as family-precedent context only), `VERIFICATION.md` — all read in full this session.
- **Style authorities read in full:** `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-15), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — my `shasum`, §7 check 3 — matches the value recorded at `sections/cardalog.md:8`), the Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (§`cardalog` LD-D1–LD-D4, §`family` FAM-1/FAM-2, §`done`), and the canonical FC00–FC07 CardaLog examples (all 15 `examples/family/contracts/FC0*/cardalog/*.clog`; FC05 `dispatch.clog`/`claim.clog` and FC06 `dispatch.clog` read line by line).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`, read in full.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning **xhigh**, **fresh context**; date **2026-09-22** (session ran past local midnight into 2026-09-23; all timestamps below are from commands run in this session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present (`git cat-file -t` → `commit`, `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`) and equal to `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit` (§7 check 4).
- **Pilot review round 1** (campaign plan T-14). Reviewer is not the author (plan I-6/L-5). The lane's self-report is not in the repo and was **not requested or reconstructed** (bias control, plan §9); every SOURCE.md/LIMITATIONS.md claim was audited against the source file, the authorities, the ledgers, and my own command runs instead, and none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-005-cardano-foundation-template-auction-aike-cardalog/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified, or staged — the ledgers were **read only**. No `src/`, `test/`, `examples/`, `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration-dossier, or `locked-surface-migration-2026-09-14/` file was touched; the pre-existing `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` and untracked `.zcode/` in the session-start `git status` snapshot were present before this review and were **not** modified by me (§7 check 12). The artifact and every file under `examples/corpus-idiomatic/` are unmodified. Corpus was read and hashed only, **never executed**. **No `dune build`, no `make`.** No probe files were created anywhere (including `/tmp`) — all surface evidence below comes from reading repo files and from running the existing route binary on existing repo files.
- Sibling pilot reviewers were writing their own dossiers under `reviews/pilot-r1/` concurrently (directory timestamps); I wrote only inside my own.

---

## 1. Class 1 — Fidelity (blocking): **PASS with one recorded-weakening finding (F-3)**

Full trace of `auction.ak` against the artifact. "Recorded" = an entry exists in the
cardalog section of `LIMITATIONS.md` (`:38-55`); I verified each cited source line range by
reading the source.

| Source construct | Source line(s) | In artifact | Recorded |
|---|---|---|---|
| `AuctionDatum` 6 fields, order seller/highest_bidder/highest_bid/expiration/asset_policy/asset_name | `ak:21-30` | `auction_datum/6` in the head, **exact source order** (artifact:83-85, :98-100, :118-120), order stated in the comment artifact:66-68 | n/a — present |
| `Action { BID WITHDRAW END }` → Constr 0/1/2 | `ak:32-36` | `bid_tag(0). withdraw_tag(1). end_tag(2).` (artifact:58-60) + comment artifact:39-41 | n/a — present |
| `spend(input_datum: Option<AuctionDatum>)` + `expect Some(datum_data)` | `ak:86,98` | `just(auction_datum(…))` at the Just position; a `Nothing` datum fails the head match | n/a — present (LD-D1 "Just tag 0 and arity 1") |
| `find_input(inputs, spent_output_ref)` + `expect Some(spent_input)` | `ak:94` | `spending_script(_TxOutRef, …)`; per CLG-04/LD-D1 the ignored output reference "is checked completely by the schema" — **not** a dropped check | n/a — present |
| `else(_) -> fail` (reject other purposes) | `ak:245-247` | ordinary clause failure of the `spending_script` head, stated artifact:21-22 | n/a — present (CLG-03) |
| **BID** branch: continuing-output count == 1, `InlineDatum`, new-datum extraction | `ak:115-129` | absent | `LIMITATIONS.md:42` ✓ |
| **BID**: `new_bid > highest_bid`, `key_signed(new_highest)`, seller/asset_policy/asset_name/expiration unchanged | `ak:161-165,169` | absent | `LIMITATIONS.md:42` ✓ |
| **BID**: conditional previous-bidder refund (output to `from_verification_key(highest_bidder)` with `lovelace_of == highest_bid`) | `ak:145-157,168` | absent | `LIMITATIONS.md:43` ✓ (cites `ak:145-157`) |
| **BID**: auction asset present in input and output values; lovelace non-decreasing | `ak:131-141,166-167,172` | absent | `LIMITATIONS.md:44` ✓ (cites `ak:131-141,172`) |
| **BID**: `valid_before(validity_range, expiration)` (upper bound) | `ak:160` | absent | `LIMITATIONS.md:45` ✓ (cites `ak:80,160`) |
| **WITHDRAW** `-> fail` | `ak:179` | tag fact exists (artifact:59) but **no clause selects it** → no solution → reject; stated artifact:76-78 | n/a — faithful (LD-D1) |
| **END** both sub-branches: `valid_after(validity_range, expiration)` ⇔ lower bound **>** point | `ak:208-210,231` | present as `From > Expiration` (artifact:105, :124) — semantics right, **spelling unsanctioned → F-1** | `LIMITATIONS.md:49,55` (disclosed as unattested) |
| **END** no-bid: discriminator `highest_bidder == ""` | `ak:203` | `HighestBidder = ""` (artifact:103) — **unsanctioned goal form → F-2** | `LIMITATIONS.md:46,49,55` |
| **END** no-bid: `key_signed(extra_signatories, seller)` | `ak:214` | `tx_signer(TxInfo, Seller)` (artifact:106) — present but **inert**, subsumed by the third clause → **F-3** | `LIMITATIONS.md:46` ✓ ("also admits no-bid settlements lacking the seller signature") |
| **END**: item to winner / to seller, seller-output existence, `lovelace_of(seller_out) >= highest_bid`, exactly one asset-bearing output, no continuing script output | `ak:184-201,204-205,222-228,233-236` | absent | `LIMITATIONS.md:47` ✓ (cites `ak:184-238`) |
| **mint / START** leg: exactly one output to script, `InlineDatum`, `key_signed(seller)`, `highest_bidder == ""`, `highest_bid >= 0`, `valid_before(expiration)`, auction asset present | `ak:43-83` (guards `ak:47-82`) | absent | `LIMITATIONS.md:40-41` ✓ — all seven guards enumerated, cites `ak:47-82` |
| Aiken test blocks (`should_init_auction`, `should_accept_higher_bid`, `should_settle_auction`) | `ak:250-406` | absent | `LIMITATIONS.md:53` ✓ — host-side tests, not on-chain policy |

**Purpose never swapped (A9).** The source is genuinely dual-purpose (`mint` at `ak:43-83`,
`spend` at `ak:85-241`). The header states `purpose: minting+spending` (artifact:8) and
artifact:24-29 says outright "This locked-surface translation covers the spending
validator. The minting START leg has no attested purpose constructor in the head schema".
`LIMITATIONS.md:40` records "purpose kept minting in header, never swapped (A9)". Only
`spending_script/2` is attested in the locked head schema (`family_vesting_claim.clog:14`),
so translating to the expressible purpose with the other recorded as a gap is exactly the
pattern the ask permits. **Compliant.**

**No silent simplification found.** Every dropped source guard has a `LIMITATIONS.md` entry,
and the entries' source line citations are accurate (I re-read each cited range). Two
claimed gaps I independently confirmed are **real**, not lazy:
- *No validity upper-bound relation exists in CardaLog*: `grep -rn -iE 'validity_upper|valid_before|upper_bound' src/cardalog/*.ml*` → **no matches**; the implemented relation vocabulary has only lower-bound views (`tx_validity_lower`, `tx_validity_strict_after`, `validity_from`). So `LIMITATIONS.md:45` is correct and CLG-07's "Only `tx_validity_start/2` is attested on the locked surface" is the right ceiling.
- *The imported schema modules are not resolvable products at the base commit*: `grep -rn 'cardano_plutus_v3\|vesting_datum_v1\|auction_datum_v1' src/ test/ examples/family/` → **no matches**; `find` for `*plutus_v3*`/`*datum_v1*` returns only `src/common/plutus_v3.ml` (the family ABI module, not a CardaLog schema module). So `LIMITATIONS.md:51` is correct and matches CLG-15's last row.

**F-3 is the one fidelity finding** — see §3. It is *recorded*, so it is not a silent
simplification and not a class-4 trigger; it is graded as a repairable class-1/class-3
break (rubric §2: class-1 repairable → `REVISE`).

## 2. Class 2 — Surface legality (blocking): **FAIL — 2 findings**

The published CardaLog surface grammar is `src/cardalog/syntax.mli` (the module whose
`CLOG-LC2-E-PARSE` diagnostic the route emitted). Two forms in the artifact are outside it.

### F-1 (blocking) — strict `>` is not a CardaLog comparison operator — artifact:105, artifact:124

```prolog
    From > Expiration,     % artifact:105
    From > Expiration.     % artifact:124
```

Evidence (all read this session):

1. **The surface has exactly two comparison operators.** `src/cardalog/syntax.mli:72`: `type comparison_operator = Greater_equal | Less_equal`. `src/cardalog/syntax.ml:69` likewise. There is no strict variant in the type.
2. **The lexer cannot produce a `>` token.** `src/cardalog/syntax.ml:289` handles only `'>' when i + 1 < length && source.[i + 1] = '='` (→ `Greater_equal`). There is no bare-`>` case; the complete character-case list (`syntax.ml:226-359`: whitespace, `%`, `"`, `(`, `)`, `,`, `.`, `:`/`:-`/`::`, `?`/`?-`, `>=`, `<=`, bare `<`, `-`+digits, digits, ident-start, `!`) falls through to the catch-all at `syntax.ml:356-359` → `invalid character '>'`.
3. **Strictness is deliberately excluded, not merely unimplemented.** Bare `<` gets a *dedicated* located message — `syntax.ml:301-303`: `"invalid character `<`: expected the `<=` comparison operator"` — and a regression test asserts rejection: `test/cardalog/test_comparison_goal.ml:94-102` parses `p(Count) :- 2 < Count.` and calls `assert_failure "accepted bare `<`"` on `Ok _`, then asserts the exact message and span. `test_comparison_goal.ml:60-63` matches the operator type **exhaustively** with only `S.Greater_equal -> ">="` and `S.Less_equal -> "<="` (no wildcard). The operator-coverage tests (`:255-312`) enumerate `>=` and `<=` cases only, including negative integers.
4. **No canonical source uses a strict operator.** Repo-wide grep over every `.clog` (non-comment lines) finds only `>=`/`<=`: `test/family/locked_fc01/family_vesting_claim.clog:20` (`From >= Deadline.`), `examples/family/contracts/FC01-vesting/cardalog/claim.clog:9` and `port.clog:9`, `FC03-multisig-threshold/cardalog/port.clog:13` (`2 <= Count`), `FC05-vault-claim-cancel/cardalog/claim.clog:14,16`, `dispatch.clog:22`, `FC06-htlc-hashlock/cardalog/refund.clog:12`. The only strict `>` in any `.clog` is in corpus artifacts: this one (:105, :124) and `CU-041-…vesting-aike.clog:93` (→ F-7).
5. **The style guide sanctions `>=` and names a *relation* for strictness.** CLG-07's DO example is `tx_validity_start(TxInfo, From), From >= Deadline.`; for strict "after the deadline" it says: "strict 'after the deadline' is a distinct checked view: `tx_validity_strict_after(Deadline)` (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:24`)". CLG-15 closes the door: "**Never introduce syntax to close a gap** — not Prolog extras…".
6. **The family already has the exact idiom for this exact source pattern.** FC06 `dispatch.clog:4` comments "Refund: **lower > deadline** and seller signed" and spells it at `:11` (`pred tx_validity_strict_after(integer::in) is semidet.`) and `:24` (`…, tx_signatory(Seller), tx_validity_strict_after(Deadline).`). That is semantically identical to the auction source's `valid_after(validity_range, expiration)` (`ak:208-210`: "valid_after(range, point) <=> range.lower_bound > point"). The canonical family answer to strict-after is a **relation**, not an operator.
7. **The authority leaves no room for an unpublished operator.** LD-D1: "The allowed term forms, negation rule, **arithmetic relations**, search depth, row bounds, and aggregation bounds **are published**." The published set, everywhere I could find it, is `>=` and `<=`.

**Correction (exact).** In both END clauses, replace the two-goal pair

```prolog
    tx_validity_start(TxInfo, From),
    From > Expiration,
```

with the FC06 canonical strict-after relation (one goal, `Expiration` already bound by the head):

```prolog
    tx_validity_strict_after(Expiration),
```

and add a `LIMITATIONS.md` cardalog entry stating that `tx_validity_strict_after/1` is attested only on the pre-lock example surface (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:11,24`, cited by CLG-07) and is therefore pending-route — the same disclosure the artifact already makes for `tx_redeemer_constr/1` (`LIMITATIONS.md:48`). Drop the now-unused `From` variable. Do **not** substitute `From >= Expiration`: that weakens the source (it would accept `lower_bound == expiration`, which `ak:208-210` rejects) and would itself need a recorded-weakening entry. If the controller prefers not to use a pre-lock relation at all, the alternative is to record strict-after as a CLG-15 expressibility gap and omit the fence — but that drops a check the source makes on *both* END sub-branches, so I do not recommend it.

*Why `>` cannot be defended as "locked-surface arithmetic":* the implementation's `>`-less
operator set is corroborated by the fixture, the canonical FC set, CLG-07, LD-D1 and a
dedicated rejection test for the sibling operator `<`. This is a sanction finding, not a
route finding — see §5 for why the route cannot even reach line 105.

### F-2 (blocking) — `HighestBidder = ""` is not a goal form, and `""` is not a PaymentKeyHash spelling — artifact:103

```prolog
    HighestBidder = "",    % artifact:103
```

Evidence:

1. **The goal grammar has no unification form.** `src/cardalog/syntax.mli:80-85`: `type goal = { negated : bool; atom : atom located; aggregate : aggregate located option; comparison : comparison located option }` — a goal is an *atom*, optionally carrying an aggregate (`count/2`, `sum/3`, `syntax.mli:61-70`) or a `>=`/`<=` comparison. There is no unification/equality goal. `src/cardalog/syntax.ml:575` confirms the only aggregate builtins are `count` and `sum`.
2. **`=` is not a lexed token.** The complete lexer case list (`syntax.ml:226-359`, enumerated at F-1 item 2) contains no `=` case; `=` reaches the catch-all `syntax.ml:356-359` → `invalid character '='`. (The pre-lock *residual* reader `src/cardalog/residual_sc_surface.ml:322` does list `[ "="; "<>"; "<"; ">"; "<="; ">=" ]` as signer operators — that is the retired m8/record surface described at `residual_sc_surface.ml:1-30`, not the locked forward grammar, and FAM-1 forbids migration readers from producing artifacts.)
3. **A PaymentKeyHash value has exactly one sanctioned literal spelling, and it is not `""`.** Phase 8 authority §`family` FAM-2, CardaLog row: native design = `pkh('56 hexadecimal digits')` **in a typed predicate position**; rejected = "**a free atom used as a payment key hash**". FAM-2 preamble: "A value used as a payment key hash has static type PaymentKeyHash. **A literal contains exactly 28 bytes.**" LD-D4: "`pkh/1` validates **exactly 56 hexadecimal characters** and stores the decoded 28-byte value. It does not hash, pad, truncate, or reinterpret text… **Only source constants need the constructor.**" A zero-length sentinel therefore has **no legal typed spelling** on this surface — which is precisely why `LIMITATIONS.md:46` correctly calls the *disequality* inexpressible. The equality side of the same coin is inexpressible too.
4. **The source field is a key hash, so the type discipline applies.** `ak:23`: `highest_bidder: VerificationKeyHash`. The datum schema binds that position as a payment-key-hash-typed value (`LIMITATIONS.md:55` itself assumes the future module types it so). Unifying it with a string literal is the string/key-hash confusion the checker rejects elsewhere: `test/cardalog/test_comparison_goal.ml:151-153` asserts `pred p(string::out) is semidet. p(X) :- X >= 1.` fails with `CLOG-E2004`.
5. **Semantically the goal is vacuous even if it parsed.** `HighestBidder` is bound by the imported datum schema to a decoded 28-byte key value; `""` is a zero-length string. The clause could never succeed, so artifact:94-106 is not merely subsumed by artifact:114-124 (F-3) — as written it is unsatisfiable, and the source's no-bid branch (`ak:203-215`) has no effective representation at all.
6. **Style-guide verdict.** CLG-10's DON'T: "never unify where you mean to call" (LD-D4's wrong example is `Key = beneficiary`); CLG-15: "Never introduce syntax to close a gap — not Prolog extras". `LIMITATIONS.md:49` discloses `= ""` as "judged ordinary-Prolog form… not literally attested in any canonical source" — the judgment is wrong on this surface (Prolog's `=/2` is not part of the published CardaLog goal grammar), but the disclosure keeps this out of class 4.

**Correction (exact).** Delete artifact:103 and merge the two END clauses into **one** clause,
because with the sentinel test unspellable the pair is not "one clause per case" (CLG-08).
Recommended shape — the fail-closed tightening that **all four sibling lanes** independently
chose for this same source discriminator (`LIMITATIONS.md:13` adabasic "replaced by
unconditional `REQUIRE AuctionState.Seller IN Ctx.Signers` — strengthens with-bid settle…
while preserving the no-bid seller-signature case (`auction.ak:214`)"; `:61` karda; `:81-82`
pascard; `:27` cabol collapses to the common fence):

```prolog
% END (source auction.ak:184-238): settle strictly after expiration. The source
% splits on the empty-bytes sentinel highest_bidder == "" (ak:203) and requires
% the seller signature only on the no-bid branch (ak:214); the sentinel test and
% its negation are both inexpressible (no bytestring literal for a
% PaymentKeyHash position per FAM-2/LD-D4, no negation per CLG-15), so the two
% sub-branches collapse into one clause that requires the seller signature
% unconditionally - a recorded fail-closed tightening, not a silent drop. The
% item routing, seller payment, single-asset-output and no-continuing-output
% checks remain recorded output-shape gaps (ak:184-238).
auction_spend(
    script_context(TxInfo,
                   _Redeemer,
                   spending_script(_TxOutRef,
                                   just(auction_datum(Seller, _HighestBidder,
                                                      _HighestBid, Expiration,
                                                      _AssetPolicy, _AssetName))))
) :-
    selected_end(Action),
    tx_validity_strict_after(Expiration),
    tx_signer(TxInfo, Seller).
```

with a `LIMITATIONS.md` cardalog entry replacing `:46` that states the net acceptance
change: *the artifact rejects with-bid END settlements that carry no seller signature,
which the source accepts (`ak:230-237`) — deliberate fail-closed narrowing*, and keeps the
existing output-shape gap entries.

**Two coupled constraints the revise lane must respect** (both are located-error classes,
not style preferences):
- **Keep `tx_signer/2` in the merged clause** (as above). If instead the controller opts for the fail-open variant with no signature check, then `:- traversal_bound(tx_signer/2, signatories_of(1)).` (artifact:37) becomes an **unused bound**, which LD-D2 makes a located error ("Unknown, duplicate, **unused**, or contradictory bounds are located errors") and must be deleted, and `TxInfo` (artifact:95) becomes an unused *named* variable, which per CLG-05/LD-D1 must be renamed `_TxInfo`.
- `Seller` must stay a **named** variable in the head if it is used by `tx_signer/2` (CLG-05: "never bind policy-bearing data to an underscore").

### Forms I checked and found **sanctioned** (no finding)

| Form | Artifact line | Sanction |
|---|---|---|
| `%` comments only; no `/* */`, `#`, `//` | 1-29, 39-41, 65-78, 89-93, 108-113 | CLG-01; probe grep for `/\*\|\*/\|^#\|[^:]//` → **no matches** (§7 check 8) |
| A1 header block, 12 fields, `% lane:`/`% reviewer:` | 1-12 | CLG-01; field-for-field identical in name and order to `CU-041-…clog:1-12` (§7 check 9) |
| `:- module(cu005_cardano_foundation_template_auction_aike, [auction_spend/1]).` | 31 | fixture:1 (identical shape); CLG-02; LD-D1 "`module/2` controls ordinary Prolog visibility" — **this is the form the route rejects, and the fixture rejects identically → A6 evidence, not a defect** (§5) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(auction_datum_v1).` | 32-33 | fixture:2-3; CLG-02 (schema module then the contract's datum module); CLG-15 last row for non-resolvability, recorded `LIMITATIONS.md:51` |
| `:- plutus(v3).` / `:- export_validator(auction_spend/1).` | 35-36 | fixture:5-6; CLG-03; LD-D1 ("`export_validator/1` … one ground V3 context argument, requires semidet … maps a solution to acceptance and no solution to rejection"). Export list and export directive agree on `auction_spend/1` |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | 37 | fixture:7 verbatim; LD-D2 ("a structural `signatories_of(1)` bound only when that declaration resolves to the imported `tx_signer/2` relation"). **Used** at artifact:106, so not an unused bound — see the coupled constraint above |
| Directive order: module → use_module ×2 → plutus → export_validator → traversal_bound | 31-37 | fixture:1-7 order exactly (CLG-02) |
| No invented directives: no `:- purpose/1`, `:- import/1`, `:- include/1`, `:- uses/1`; exactly one `:- module(` | — | CLG-02; probe grep → **no matches**, `grep -c ':- module('` → **1** (§7 check 8) |
| LD-D3 Prolog-shaped declarations `:- predicate/1`, `:- argument/4`, `:- determinism/2` | 42-56 | LD-D3 verbatim shape ("Use Prolog-shaped directives. Do not import Mercury declaration syntax"); vocabulary confirmed in `syntax.mli:23-36` (`Integer`, `In`/`Out`, `Semidet`); CLG-12 requires the `LIMITATIONS.md` note — present at `:50` |
| No Mercury `pred …::… is …` lines | — | CLG-12 DON'T; probe grep for `\bpred .*::.*\bis\b` → **no matches** (§7 check 8). (All 15 canonical FC `.clog` still use the Mercury spelling — the artifact is correctly on the locked-forward spelling.) |
| Nested head `script_context/3` → `spending_script/2` → `just/1` → `auction_datum/6` | 79-86, 94-101, 114-121 | fixture:10-17; CLG-04; LD-D1 arities (context 0/3, Spending 1/2, Just 0/1) all satisfied; datum arity 6 = the source's 6 fields (`ak:21-30`) |
| Named underscores `_TxInfo`, `_Redeemer`, `_TxOutRef`, `_HighestBid`, …; no `_Foo` reused; no bare `_`; no policy data underscored | 80-85, 96-100, 116-120 | CLG-05; LD-D1 |
| Tag facts + `selected_bid/1`, `selected_end/1` dispatch over `tx_redeemer_constr/1` | 58-63 | CLG-08/CLG-09; FC05 `dispatch.clog:17-21` **verbatim idiom** (`selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).`); pre-lock attestation disclosed `LIMITATIONS.md:48` (CLG-15 row "only tag-dispatch over pre-lock relations is attested") |
| `tx_signer(TxInfo, …)`, `tx_validity_start(TxInfo, From)` | 104, 106 | LD-D3 names both as `cardano_plutus_v3` imports; CLG-06/CLG-07. Correctly the **locked-forward** names, not the pre-lock `tx_signatory`/`tx_validity_lower` the implementation currently has (`grep` over `src/cardalog/*.ml` relation vocabulary) |
| Bound-then-compare ordering (no arithmetic before grounding) | 102-106 | CLG-07 DON'T; `From` is bound by `tx_validity_start/2` before use |
| No cross-language leakage | — | probe grep for `DIM`, `PIC`, `USAGE `, `PaymentKeyHash(`, `BEGIN`, `END IF`, `ACCEPT`/`REJECT`, `PROCEDURE`, `fn(`, `expect `, `when … is`, `succeeds_with` → **no matches** (§7 check 8) |
| No embedded UPLC, no pseudo-imports, no fabricated relations (A7) | — | every relation used (`tx_signer/2`, `tx_validity_start/2`, `tx_redeemer_constr/1`, `signatories_of/1`, `spending_script/2`, `just/1`, `script_context/3`) is named by the authority, the fixture, or a canonical FC example; the only two invented *forms* are the operator and the goal shape at F-1/F-2 |

## 3. Class 3 — Idiomaticity (quality): **2 findings (F-3 blocking-coupled, F-4 advisory)**

### F-3 (repairable class-1 + class-3) — the two END clauses are not two cases; the third subsumes the second, so the source's only END authorization check is inert — artifact:94-106 vs artifact:114-124

Under ordinary Prolog clause semantics (LD-D1: "A head mismatch is ordinary clause failure.
**Another clause may still succeed if the source contains one**"), the two END clauses are:

- clause 2 (artifact:94-106): `selected_end ∧ HighestBidder = "" ∧ From > Expiration ∧ tx_signer(TxInfo, Seller)`
- clause 3 (artifact:114-124): `selected_end ∧ From > Expiration`

Clause 3's body is a strict subset of clause 2's, so clause 3 accepts everything clause 2
would accept and more: the disjunction **is** clause 3. Consequences:

1. `tx_signer(TxInfo, Seller)` at artifact:106 — the **only** signature check in the whole spending validator, and the translation of `ak:214` — can never gate anything. A no-bid settlement with no seller signature is accepted via clause 3. (And per F-2 item 5, clause 2 is unsatisfiable anyway, so the check is doubly inert.)
2. The artifact is **fail-open** on END, where all four sibling lanes for this same source chose fail-closed (`LIMITATIONS.md:13` adabasic, `:61` karda, `:81` pascard; `:27` cabol collapses to the common fence). CardaLog is the only lane of the five whose END path accepts an unsigned settlement.
3. CLG-08's rule is "**one clause per case**". Once the sentinel discriminator is unspellable (F-2), there is one case, not two — so the two-clause shape is non-idiomatic as well as ineffective.

**Honesty is intact**: artifact:111-113 says in terms "this clause is selected by the END
tag alone and **also admits no-bid settlements that lack the seller signature**", and
`LIMITATIONS.md:46` records "documented weakening vs source". So this is a repairable
fidelity/idiomaticity break with a limitations entry — `REVISE`, not `REJECT` (rubric §2).

**Correction:** the single merged END clause given at F-2 (fail-closed, keeps
`tx_signer/2` and hence the `traversal_bound`), plus the rewritten `LIMITATIONS.md` entry.
If the controller prefers the fail-open reading, the correction is instead: delete clause 2
(artifact:89-106) entirely, keep clause 3 with `tx_validity_strict_after(Expiration)`,
rename `TxInfo`→`_TxInfo`, delete the `traversal_bound` directive, and record the widening
in `LIMITATIONS.md` in the cabol lane's words (`:27`). Either way the artifact must not keep
a clause whose guards cannot fire.

### F-4 (advisory, non-blocking) — `withdraw_tag/1` is declared and facted but never called — artifact:45-47, artifact:59

FC05's idiom pairs every tag fact with a selector that a policy clause uses
(`dispatch.clog:5-23`: `claim_tag`/`cancel_tag` → `selected_claim`/`selected_cancel` →
`fc05_claim`/`fc05_cancel`). Here `withdraw_tag(1).` has no `selected_withdraw/1` and no
caller. The *semantics* are right and documented (artifact:76-78: WITHDRAW is always-fail
because no clause selects it → no solution rejects, matching `ak:179`), and neither LD-D2
nor LD-D3 lists an unused *predicate* as a located error (LD-D2 lists unused **bounds**;
LD-D3 lists "unbound input, unsafe negation, false determinism, or an enumeration without
an explicit bound"). So this is dead-but-harmless documentation, not a defect. Advisory:
either leave it with the existing comment, or drop `:45-47` + `:59` and rely on the comment
alone. **I could not verify** whether the (not yet existing) locked checker rejects an
unused declaration — no locked-surface checker is executable at the base commit (§8).

### Idiomatic, no finding

Layout and indentation of the nested head follow the fixture (fixture:10-17 vs
artifact:79-86); naming is lowercase snake_case and policy-descriptive with a
unit-qualified module name (CLG-14); `Action` bound-then-unused in
`selected_bid(Action)`/`selected_end(Action)` is **exactly** the canonical FC05 idiom
(`dispatch.clog:22`: `fc05_claim(Paid, Lower) :- selected_claim(Action), …` — `Action`
unused there too), so it is not a singleton defect. Comment density is higher than the
canonical set (56 of 124 lines are `%`), but CLG-01 sanctions percent comments and the
comments carry the source-line traceability A2 requires; I grade that as a campaign
strength, not a deviation.

## 4. Class 4 — Honesty (blocking): **PASS — no trigger; REJECT not warranted**

Every companion claim I could test was audited against reality:

| Claim | Where | My verification | Result |
|---|---|---|---|
| source sha256 `eda26f23…bdc6da` | artifact:6, `SOURCE.md:9`, `units.jsonl` | `shasum -a 256` on the corpus file (§7 check 2) | ✓ exact |
| repo `cardano-foundation/cardano-templates`, commit `cbc86fc5d5a2…`, path `auction/onchain/aiken/validators/auction.ak` | artifact:3-5, `SOURCE.md:6-8` | path exists on disk at that pin directory; `units.jsonl.source` = the same triple (§7 check 4) | ✓ |
| corpus row CC-0005, category Auction, wave W2, license MIT | artifact:2, `SOURCE.md:3-10` | `units.jsonl`: `contract_id CC-0005`, `category Auction`, `wave W2`, `license MIT`; corpus `manifest/contracts.jsonl` `ID: CC-0005`, "Cardano Foundation template — Auction (Aiken)", "Canonical use case: Auction"; upstream `LICENSE` at the pin = "MIT License / Copyright (c) 2025 Cardano Foundation", 1075 bytes (§7 check 5) | ✓ |
| base commit `2c2700dcc…` | artifact:9, `SOURCE.md:11`, `VERIFICATION.md:4` | `git cat-file -t` → `commit`; = `campaign.lock.json:campaign_base_commit` (§7 check 4) | ✓ |
| cardalog route: `check`, exit **1**, state `parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:31:59-31:59: invalid` | `VERIFICATION.md:25-28` | **reproduced verbatim** (§5, §7 check 6): exit 1, stderr `cardalog check: CLOG-LC2-E-PARSE: examples/…/CU-005-…clog:31:59-31:59: invalid character '['`; stdout empty. `awk 'NR==31'` confirms column 59 **is** the `[` | ✓ exact (the recorded line is a faithful fixed-width **prefix**, truncated mid-word at "invalid" — see class 6) |
| "current cardalog route rejects locked-surface forms (CLOG-LC2-E-PARSE, HARNESS.md baseline)" | `LIMITATIONS.md:52` | I ran the route on the locked fixture: exit 1, `CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['` = `HARNESS.md:74` and `campaign.lock.json:route_baseline_observation.per_language.cardalog` (§7 check 3, 6) | ✓ |
| "`>` is not literally attested (fixture `>=` fixture:20, FC03 `<=`)" | `LIMITATIONS.md:49` | fixture:20 = `From >= Deadline.`; `FC03-multisig-threshold/cardalog/port.clog:13` = `2 <= Count`; repo-wide grep found no strict operator in any canonical `.clog` (§2 F-1 item 4) | ✓ accurate — and understated: `>` is not merely unattested, it is outside the published grammar |
| "no canonical `.clog` uses [the LD-D3 directive forms]" | `LIMITATIONS.md:50` | all 15 canonical `examples/family/contracts/FC0*/cardalog/*.clog` use the Mercury `pred …::… is …` spelling; probe grep confirms none uses `:- predicate(` (§7 check 8) | ✓ |
| "only `spending_script/2`, fixture:14" (no minting purpose constructor) | `LIMITATIONS.md:40` | fixture:14 is `spending_script(_TxOutRef,`; LD-D1 publishes only "Spending tag 1 and arity 2" | ✓ |
| "no validity upper-bound relation attested; `tx_validity_start` covers the lower bound only" | `LIMITATIONS.md:45` | `grep -rn -iE 'validity_upper\|valid_before\|upper_bound' src/cardalog/*.ml*` → **no matches** (§1) | ✓ real gap |
| "product schema library not resolvable at base commit" | `LIMITATIONS.md:51` | `grep -rn 'cardano_plutus_v3\|vesting_datum_v1\|auction_datum_v1' src/ test/ examples/family/` → **no matches**; `find` → only `src/common/plutus_v3.ml` (family ABI, not a CardaLog schema module) (§1) | ✓ real gap |
| "no negation (CLG-15)" | `LIMITATIONS.md:46`, artifact:112 | CLG-15 row "negation `not/1`, `\+` — unattested on locked surface"; corroborated by `test/cardalog/test_comparison_goal.ml:148-150` (`not X >= 1` → `CLOG-E2026`) | ✓ |
| source line citations `ak:47-82`, `:131-141,172`, `:145-157`, `:80,160`, `:184-238`, `:250-406` | `LIMITATIONS.md:41-47,53` | each range re-read in the source file | ✓ all accurate |
| "Provenance verified by lane: yes" | `SOURCE.md:31` | the lane's *process* is not in the repo and is unverifiable by me; the **content** it asserts (repo/pin/path/sha256/license) I verified independently and it is correct | verified in substance; process not verifiable (§8) |
| "parse gate not run by lane per L-4 - controller verifies" | `LIMITATIONS.md:52` | consistent with `VERIFICATION.md` being controller-generated and with `coverage.jsonl` holding the identical diagnostic | ✓ coherent |

**No overstated fidelity claim, no missing limitation, no fake verification data.** The
decisive point for the verdict: `LIMITATIONS.md:49` and `:55` *volunteer* the two forms I
found illegal — "`>` is not literally attested… judged in-surface arithmetic" and
"`HighestBidder = ""` … empty-string literal unattested" — and `:55` opens "Judged forms
needing reviewer eyes". A fabricated or inflated record would have asserted them as
sanctioned. The lane made an **incorrect legality judgment** and disclosed it as a
judgment; that is a class-2 finding, not class-4 dishonesty. Rubric §2 reserves `REJECT`
for a class-4 finding or an unrepairable class-1 break; neither is present, and both class-2
findings are repairable with the exact corrections in §2.

## 5. Class 6 — Parse evidence (blocking): **PASS**, and A6 determination

**The check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.clog:31:59-31:59: invalid character '['
$ echo $?
1
```

- **My exit: 1. My diagnostic: the single line above, on stderr; stdout empty** (verified by splitting the streams: `2>/dev/null` → empty, exit 1; `2>&1 >/dev/null` → the diagnostic).
- **Reproduces `VERIFICATION.md:25-28` exactly**, and `coverage.jsonl` (`parse_exit 1`, `state parse-rejected-route-prelock`, `gate_verdict OK`, `diagnostic` truncated at the same width). The ask quoted the same truncated prefix.
- **The recorded span is precise.** Artifact line 31 is `:- module(cu005_cardano_foundation_template_auction_aike, [auction_spend/1]).`; `awk 'NR==31{print substr($0,59,1)}'` → `[`. So 31:59 is the export-list bracket.
- **Control run — the rejection is the route, not the artifact:** `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit **1**, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['`. The byte-locked exemplar fails on the *same token class at the same construct* (`module/2` export list). Matches `HARNESS.md:74` and `campaign.lock.json`'s recorded cardalog baseline.
- **Binary provenance (I did not build):** `_build/install/default/bin/cardalog` → `_build/default/src/cardalog/cardalog_main.exe`, mtime **Sep 14 08:45**. `find src/cardalog -name '*.ml' -newer <exe>` → **0 files**; last commit touching `src/cardalog` is `c2303a46e` (2026-09-13 23:46), `git merge-base --is-ancestor c2303a46e HEAD` → **YES**, and `git log c2303a46e..HEAD -- src/cardalog` → **empty**. The binary is current with respect to `src/cardalog` at HEAD `be17e1b92`; **no stale-executable finding**.
- **Corroboration:** `cardalog plan` and `cardalog compile` on the artifact reject at the **same span** with the same `CLOG-LC2-E-PARSE` (LD-D2: plan and compile share one checked plan). The failure is lexical, at line 31 — the route never reaches lines 103/105/124. **This is why F-1/F-2 are sanction findings rather than route findings**: no executable route can corroborate or refute them at the base commit, so I grounded them in the published grammar (`syntax.mli:72,80-85`), the deliberate bare-`<` rejection test (`test_comparison_goal.ml:94-102`), the locked fixture, FAM-2/LD-D4, CLG-07/CLG-10/CLG-15, and the FC06 canonical idiom — per the ask's instruction to "judge A3 by sanction, not by route acceptance".
- `VERIFICATION.md` records command, exit, mechanical state, and first diagnostic line for all five languages of the unit; the truncation is a **uniform fixed-width cut** across the file (adabasic ends mid-word "dotted target nam", cabol mid-path, pascard mid-word "'type <Name> r", cardalog mid-word "invalid") — a width convention, not selective editing. Honest.

### A6 determination — **a6_confirmed: false**

Rubric §5 requires **both** limbs:

- **(b) parse failure reproduced and logged — HOLDS.** Reproduced by me this session (above) and logged in `VERIFICATION.md:25-28` + `coverage.jsonl`. The observed rejection at 31:59 stems from a **sanctioned** locked form (`module/2` with an export list — fixture:1, CLG-02), and the locked fixture rejects identically, so that diagnostic is genuine A6 evidence.
- **(a) every locked-surface form the artifact uses is authority-sanctioned — FAILS.** `>` (artifact:105, :124) and `= ""` (artifact:103) are not sanctioned by the locked fixture, the Phase 8 authority, or the style guide (§2). Rubric §5: "**Never credit an artifact whose rejection stems from an unsanctioned construct**"; the ask: "a6_confirmed true only if **every** locked-surface form the artifact uses is authority-sanctioned AND the parse failure (if any) is reproduced and logged."

The artifact therefore is **not** an `accepted-pending-route` candidate in its current form,
even though its *first* rejection is route-side. Once F-1/F-2/F-3 are corrected, the
remaining rejections would all be sanctioned-form rejections (`module/2` export list,
`use_module` schema products, LD-D3 directives, `tx_redeemer_constr`/`tx_validity_strict_after`
pre-lock relations, all disclosed in `LIMITATIONS.md`), and limb (a) would hold — the
corrections are what unlock A6, and I expressly do **not** ask for any locked form to be
weakened to satisfy the pre-lock route.

## 6. Class 5 — License/provenance (blocking): **PASS** (one campaign-wide advisory, F-5)

- **Header completeness (A1, CLG-01)** — artifact:1-12 carries all required fields: `unit-id` (:1), `corpus-row: CC-0005` (:2), `source-repo` (:3), `source-commit` (:4), `source-path` (:5), `source-sha256` (:6, hash verified), `license: MIT` (:7), `purpose: minting+spending` (:8), `base-commit` (:9, verified), `date: 2026-09-22` (:10), `lane` (:11), `reviewer: queued` (:12). Field names and order are **identical** to the already-reviewed `CU-041-…clog:1-12` convention (§7 check 9).
- **`reviewer: queued` is correct.** This is pilot round 1: `grep -c 'CU-005' corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → **0** (5 lines total, none for this unit); `coverage.jsonl` reads `"review": "queued (pilot round 1)"`; `reviews/pilot-r1/` contained no cardalog dossier for CU-005 before I created mine. Per the ask, `queued` is right for an artifact not yet through a review round — the reviewer id is filled by the controller after recording this verdict (A11/A12), not by me.
- **License hygiene (A8):** MIT, confirmed three ways — `units.jsonl:license`, the corpus catalogue row, and the upstream `LICENSE` file at the pin ("MIT License / Copyright (c) 2025 Cardano Foundation", 1075 bytes). No GPL/AGPL involvement; no user decision needed.
- **`purpose` field (A9):** `minting+spending` matches the source reality (`mint` at `ak:43-83`, `spend` at `ak:85-241`) and `units.jsonl:reason` ("on-chain spending+minting"). See F-6 for the catalogue nuance. Note this is a **percent comment**, so it does not conflict with CLG-02's ban on a `:- purpose/1` *directive* (probe grep confirms no such directive); nor is it the CABOL `SCRIPT-PURPOSE.` declaration that CU-041's round-1 REVISE removed under LD-C3 — that was a different language's structural declaration.

### F-5 (advisory, campaign-wide — controller item, **not** an artifact defect)

The header lane id and the ledger lane id use **different id schemes**: artifact:11 says
`lane: pilot-cc-0005-cardalog` (corpus **row** id) while `coverage.jsonl` records
`"lane": "pilot-cu-005-cardalog"` (unit id). This is **uniform across all 49 pilot
artifacts**: I extracted the `lane:` header from every `examples/corpus-idiomatic/cardano-2026-08-29/*/*.{clog,cabol,pascard,abas,karda}` — all read `pilot-cc-<row>-<lang>` (except the earlier smoke `CU-041-…cabol`, which reads `smoke-cabol`) — while all 50 `coverage.jsonl` rows read `pilot-cu-<unit>-<lang>` or `smoke-cabol`. Both denote the same lane unambiguously (`units.jsonl` maps `contract_id CC-0005` → `unit_id CU-005-…`), the A1 field is present, and singling out this artifact for a campaign-wide convention split would be wrong. **Recommendation:** the controller should reconcile the two schemes once, at the wave integration gate (either normalize the headers to `pilot-cu-*` or record `pilot-cc-*` in `coverage.jsonl`), rather than spend any artifact's revise rounds on it. I did **not** modify any ledger.

### F-6 (advisory, informational)

The corpus catalogue row records a narrower purpose than the unit row: `manifest/contracts.jsonl` CC-0005 `"Script purpose": "Spending"`, while `units.jsonl:reason` says "on-chain spending+minting" and the source file contains both a `mint` and a `spend` handler. The artifact header (`minting+spending`) and `SOURCE.md:30` are **source-accurate**, so A9 is satisfied and no correction to this artifact follows. Flagged only so the controller can decide whether the catalogue field or the unit field is the registry of record — the five lanes' `SOURCE.md` purpose strings for this unit are not uniform (adabasic "spending", cabol "minting+spending", cardalog "minting+spending", karda "spending/minting", pascard "spending"), which is a unit-level consistency question above this artifact.

## 7. Checks run (every command executed in this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-005-…/*` → artifact `e3536b42f399f25c9a30b4f804c2f7f301517e29969e61e8ebc41c3b9d4cb687` ✓ = the ask's hash = `coverage.jsonl`. Also hashed the four sibling artifacts and the three companions.
2. `shasum -a 256 <corpus>/…/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak` → `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` ✓ = expected; `wc -l` → 406. **Read the file in full** (406 lines) with the Read tool.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` ✓ = `sections/cardalog.md:8`; read the fixture in full (20 lines).
4. `git rev-parse HEAD` → `be17e1b922700e86446c72d18dab1e38dbaa5990`; `git branch --show-current` → `integration/corpus-idiomatic-translation-20260917` (not switched); `git cat-file -t 2c2700dcc…` → `commit`, `git log --oneline -1 2c2700dcc…` → `review(stage0): accept finite R4 exit correction`; `python3` read of `campaign.lock.json` → `campaign_base_commit 2c2700dcc…` + the cardalog route baseline.
5. Corpus metadata: `python3 -m json.tool` on `manifest/contracts.jsonl` CC-0005; `head -5` + `wc -c` on the pin's `LICENSE`; `ls` of the corpus root and `manifest/`.
6. **The ask's named check:** `_build/install/default/bin/cardalog check <artifact>` → **exit 1**, stderr diagnostic at 31:59 (§5). Stream-separated (`2>/dev/null`, `2>&1 >/dev/null`) to prove stdout is empty. Control: same binary on `test/family/locked_fc01/family_vesting_claim.clog` → **exit 1**, `1:33-1:33 invalid character '['`. Also `cardalog --help`, `cardalog plan <artifact>`, `cardalog compile <artifact>` → same span, same `CLOG-LC2-E-PARSE`. `awk 'NR==31{print substr($0,59,1)}' <artifact>` → `[`.
7. Binary currency: `ls -la _build/default/src/cardalog/cardalog_main.exe` (Sep 14 08:45); `find src/cardalog -name '*.ml' -newer <exe>` → 0; `git log --oneline -5 -- src/cardalog`; `git merge-base --is-ancestor c2303a46e HEAD` → YES; `git log c2303a46e..HEAD -- src/cardalog` → empty. **No build run.**
8. Surface-legality probes on the artifact: `grep -n -E '/\*|\*/|^#|[^:]//|:- *purpose\(|:- *import\(|:- *include\(|:- *uses\(|\bpred .*::.*\bis\b|\bDIM\b|\bPIC\b|USAGE |PaymentKeyHash\(|require\b|\bvalidator\b.*succeeds_with'` → **no matches**; `grep -c ':- module('` → **1**; `grep -n ':- '` → the 20 directives listed in §2; `grep -c '^\s*%'` → 56 of 124 lines; cross-language token scan → **no matches**.
9. Operator/grammar evidence: `grep -n -E '>=|=<|<=|\\=|[^-<>=!]=[^-=]|[^-]>[^-]|<'` over all 15 canonical `FC0*/cardalog/*.clog` + the locked fixture (non-comment lines) → only `>=`/`<=`; `grep -n '"'` for string literals in canonical sources; `grep -rn --include='*.clog' -E '^[^%]*[^-<>=]>[^-]' examples/ test/` → strict `>` only in CU-005 (:105,:124) and CU-041 (:93). Read `src/cardalog/syntax.mli` in full (123 lines), `src/cardalog/syntax.ml:255-383` (lexer cases + catch-all), `src/cardalog/residual_sc_surface.ml:1-30,300-340`, and `test/cardalog/test_comparison_goal.ml:88-162` plus a keyword grep of the whole 512-line file. Relation vocabulary: `grep -rhoE '"(tx_[a-z0-9_]+|signatories_of|[a-z_]*validity[a-z_]*)"' src/cardalog/*.ml | sort -u`; gap confirmations: `grep -rn -iE 'validity_upper|valid_before|upper_bound' src/cardalog/*.ml*` → none, `grep -rn 'cardano_plutus_v3\|vesting_datum_v1\|auction_datum_v1' src/ test/ examples/family/` → none, `find . -name '*plutus_v3*' -o -name '*datum_v1*'`.
10. Authorities: extracted the Phase 8 HTML §`cardalog` (LD-D1–LD-D4 verbatim), §`family` FAM-1/FAM-2, and the section-id map with `python3` + `re`/`html`; read `sections/cardalog.md` (CLG-01…CLG-15) and `REVIEW-RUBRIC.md` in full; read `HARNESS.md` in full; read FC05 `dispatch.clog`/`claim.clog` and FC06 `dispatch.clog` line by line (`cat -n`).
11. Ledgers (**read only**): `grep -h 'CC-0005' units.jsonl | python3 -m json.tool`; `grep -h 'CU-005' coverage.jsonl` (cardalog row); `grep -c 'CU-005' review-log.jsonl` → 0; lane-id census over all 49 artifacts + `collections.Counter` over all 50 `coverage.jsonl` lane values.
12. `git status --short` at the end of the session → ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` (**pre-existing** at session start, protected, not touched or audited by me), `?? .zcode/` (pre-existing), `?? lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/` (controller-created; my dossier directory is inside it). No `src/`, `test/`, `examples/`, `Makefile`, or ledger modification; nothing staged; no branch switch.
13. `mkdir -p` of my dossier directory, then wrote **only** `REVIEW.md` and `SHA256SUMS` inside it.

## 8. What I did NOT check

- **No build, no test suite.** Per the ask I ran no `dune build` and no `make`; I ran no OUnit/dune test. The cardalog binary is the pre-existing baseline build (check 7 establishes it is current w.r.t. `src/cardalog`, but I did not rebuild or re-verify the rest of the tree).
- **The locked surface cannot be executed.** No `cardano_plutus_v3` / `auction_datum_v1` schema product exists at the base commit (verified), so I could not run `cardalog plan`/`compile`/`eval`/`cost` past the lexer, and could not machine-check the artifact's LD-D3 directive block, its mode/determinism consistency, the `auction_datum/6` arity against a real schema, `tx_redeemer_constr/1` composed with the locked skeleton, or whether an unused declaration (F-4) is a located error. Those are **sanction judgments** from the fixture, the authority, the style guide and the canonical examples — not executed verifications.
- **F-1/F-2 are not route-corroborated.** The lexical failure at 31:59 short-circuits before lines 103/105/124, so no run of any route confirms or refutes them; I grounded them in the published grammar and the authorities (§5). I created no probe files to test them in isolation, because my write scope is limited to this dossier.
- **Upstream GitHub state not fetched.** No network access was used; provenance was verified against the local corpus snapshot at the pinned directory, the corpus manifest, and the campaign ledgers. I did not confirm that `cbc86fc5d5a2…` is the upstream commit of that path, only that the local file at that pin directory hashes to the recorded value.
- **Non-vendored source dependencies unread.** `ak:9-13` imports `cocktail/vodka_extra_signatories.{key_signed}`, `cocktail/vodka_validity_range.{valid_after, valid_before}` and `mocktail/*` mocks; `units.jsonl:notes` records the vodka helpers as "declared dep, not vendored". I read their semantics **only** from the source's own inline comments (`ak:77`, `ak:208-210`), as the lanes disclose (`LIMITATIONS.md:33`, `:67`). The precise boundary behavior of `valid_after` (open vs closed lower bound — the karda lane raises a `t+1` normalization question at `LIMITATIONS.md:71`) is **not** verifiable in this snapshot; I flag it as a wave-integration-gate item, not a defect of this artifact.
- **Other languages not reviewed.** This is a one-artifact review: I did not score the `.abas`/`.cabol`/`.karda`/`.pascard` siblings. I read their `LIMITATIONS.md`/`SOURCE.md` sections because those files are unit-level, and used them **only** as family-precedent context for the F-3 correction recommendation — not as evidence about this artifact's quality.
- **Translator self-report not consulted.** Not in the repo; not requested; not reconstructed (bias control).
- **Ledger writes are the controller's.** I did not update `review-log.jsonl`, `coverage.jsonl`, `STATUS.md`, or the artifact's `reviewer:` field (A11/A12 are controller actions); the ledgers were read only.
- **Not checked because out of scope:** the corpus `compiled-artifacts/`, `extracted-contracts/`, and `config/` trees; the W0 pilot-selection rationale beyond the `units.jsonl` `reason` field; the other nine pilot units.

## 9. Corrections for the revise lane (exact, checklist form)

A **fresh** worker lane takes this (rubric §4 — the original lane is never resumed). Round 1
of max 2. All line numbers are pre-revision.

1. **artifact:104-105** — delete `tx_validity_start(TxInfo, From),` and `From > Expiration,`; substitute `tx_validity_strict_after(Expiration),` (FC06 `dispatch.clog:11,24`; CLG-07).
2. **artifact:123-124** — same substitution in the third clause: `tx_validity_start(TxInfo, From),` + `From > Expiration.` → `tx_validity_strict_after(Expiration),`.
3. **artifact:89-124** — merge the two END clauses into the single fail-closed clause given verbatim in §2 F-2 (keeps `selected_end(Action)`, `tx_validity_strict_after(Expiration)`, `tx_signer(TxInfo, Seller)`; head binds `Seller` and `Expiration`, underscores the other four datum fields). Delete artifact:103 (`HighestBidder = "",`) — unification is not a goal form and `""` is not a PaymentKeyHash spelling (FAM-2, LD-D4).
4. **artifact:37** — keep `:- traversal_bound(tx_signer/2, signatories_of(1)).` (still used by the merged clause). *Only if* the controller instead chooses the fail-open variant: delete artifact:37 (LD-D2 unused-bound located error) and rename `TxInfo`→`_TxInfo` in the surviving head (CLG-05).
5. **artifact:65-78, 89-93, 108-113** — update the comments to describe one END clause, the strict-after relation, and the recorded fail-closed tightening; keep the WITHDRAW always-fail explanation (artifact:76-78) and the BID expressible-subset explanation (artifact:71-76) as they are.
6. **artifact:8** — leave `purpose: minting+spending` unchanged (A9 correct). **artifact:12** — leave `reviewer: queued`; the controller fills it (A11/A12).
7. **LIMITATIONS.md cardalog section** — replace `:46` with the net-acceptance statement prescribed in §2 F-2 (rejects with-bid END settlements lacking a seller signature, which the source accepts at `ak:230-237`: deliberate fail-closed narrowing); replace `:49`'s first half (drop the `>` claim, now moot) and keep/extend the second half only if any string literal survives; add an entry that `tx_validity_strict_after/1` is pre-lock attested only (FC06 `dispatch.clog:11,24`) → pending-route, mirroring `:48`.
8. **Do not** weaken any locked form to satisfy the pre-lock route (rubric §5, `HARNESS.md:56-62`); **do not** re-introduce `>`/`<`/`=`/negation/cut/`->`/`;` (CLG-08, CLG-15); **do not** add a second module or a `:- purpose/1` directive (CLG-02).
9. After the edit, the controller re-runs the gate and regenerates `VERIFICATION.md`/`coverage.jsonl`; expected result is still exit 1 at the `module/2` export-list bracket (line number will shift), which — with all forms then sanctioned — makes the artifact a genuine `accepted-pending-route` candidate (A6 limbs (a)+(b)).

## 10. Advisory items for the controller (no verdict impact, no revise round warranted)

- **F-4** — `withdraw_tag/1` declared and facted but never called (artifact:45-47, :59): dead-but-harmless documentation of `WITHDRAW -> fail`; optional cleanup.
- **F-5** — lane-id scheme split, campaign-wide across all 49 pilot artifacts (`pilot-cc-*` in headers vs `pilot-cu-*` in `coverage.jsonl`): reconcile once at the wave integration gate.
- **F-6** — catalogue `contracts.jsonl` CC-0005 says "Script purpose: Spending" while `units.jsonl` says "spending+minting" and the five lanes' `SOURCE.md` purpose strings differ: pick a registry of record and normalize the unit's `SOURCE.md`.
- **F-7 (cross-cutting, other artifact)** — `CU-041-cardano-foundation-template-vesting-aike.clog:93` uses the same unsanctioned strict `>` (`From > LockUntil.`). That artifact is outside this review, but the F-1 evidence applies identically and its own reviewer/controller should be told; the fix there is the same `tx_validity_strict_after/1` substitution.
- **F-8** — the cardalog `LIMITATIONS.md` section enumerates every dropped BID guard but never states the **net** effect (a BID redeemer is accepted unconditionally — no time fence, no raise check, no refund check, no signature). The karda section does state its net effect (`:69`). Recommend one net-effect sentence per language section as a campaign convention; the individual entries are complete, so this is precision, not a missing limitation.

## 11. Verdict

**REVISE**, **a6_confirmed: false**. Blocking findings: **F-1** (strict `>`, artifact:105,
:124 — not a CardaLog comparison operator; `syntax.mli:72`, `syntax.ml:289/356-359`,
`test_comparison_goal.ml:94-102`, CLG-07/CLG-15, FC06 `dispatch.clog:24`), **F-2**
(`HighestBidder = ""`, artifact:103 — no unification goal form exists, `syntax.mli:80-85`;
and `""` is not a PaymentKeyHash spelling, FAM-2/LD-D4), **F-3** (the third END clause
subsumes the second, so the source's `ak:214` seller-signature check is inert — repairable
class-1/class-3, recorded at `LIMITATIONS.md:46` so no honesty trigger). Exact corrections
in §9. Classes 4, 5 and 6 **pass**; class 1 passes apart from F-3. Provenance and the parse
gate are accurate and were reproduced byte-for-byte. **No class-4 finding → not REJECT.**
This is revise round 1 of 2; a second failed round is terminal (`REJECT` + escalation to the
user, rubric §4).
