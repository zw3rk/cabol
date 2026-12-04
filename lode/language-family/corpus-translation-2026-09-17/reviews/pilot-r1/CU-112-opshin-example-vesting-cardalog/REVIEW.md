# Senior review — CU-112-opshin-example-vesting × CardaLog (pilot round 1, T-14)

**VERDICT: REVISE** — corrections are comment/record-only (artifact header rationale
lines 49–55 and `LIMITATIONS.md` cardalog entry #6); the Prolog code (artifact
lines 65–84) is the byte-locked fixture's own body modulo names and **must not
change**. **a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned, and the route rejection is reproduced by me and logged in
`VERIFICATION.md`; once R1–R3 below are applied, the artifact is recordable as
**`accepted-pending-route`** (rubric §5; plan A6).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog` — 84 lines (`wc -l`), sha256 `405f4dad98d1559cd864167271522ede16c4efc05682ae64acae77a0316b2321` (my own `shasum -a 256` run, §8 check 1) = the hash the review ask names.
- **Corpus source of record:** row CC-0112, `OpShin/opshin` @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`, `examples/smart_contracts/vesting.py` (38 lines, read in full), sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — **verified by my own `shasum -a 256` run** (§8 check 1), equal to the ask's expected value, the artifact header (`.clog:6`), and `SOURCE.md:9`. Corpus read and hashed only, never executed.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full; every testable claim re-verified against primary evidence (§7). The translator's self-report was not consulted, requested, or reconstructed (bias control, plan §9).

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified a real commit in this repo: `git cat-file -t` → `commit`, `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`).
- Pilot review round 1 (campaign plan T-14). Reviewer ≠ author: I am an independent reviewer spawn; the authoring lane was `pilot-cc-0112-cardalog` (artifact header line 11).
- Writes for this review: this `REVIEW.md` and the sibling `SHA256SUMS`, nothing else. No ledger, src/, test/, Makefile, examples/, or migration-dossier file was written; corpus untouched.

## 1. What the artifact is

A single-clause CardaLog Horn program translating the OpShin vesting example:
directive skeleton identical in form and order to the locked fixture
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`, sha256 `a806be07…` verified
by my own run = the value recorded in `sections/cardalog.md:7` and the authority),
one entry `vesting_claim/1` whose head is the complete outer V3 path
(`script_context/3` → `spending_script(_TxOutRef, just(vesting_params(Beneficiary, Deadline)))`)
and whose body is `tx_signer(TxInfo, Beneficiary), tx_validity_start(TxInfo, From), From >= Deadline.`

`diff` of fixture lines 10–20 against artifact lines 75–84 (§8 check 6) shows the
clause is the locked fixture modulo four deltas: predicate name
(`claim`→`vesting_claim`), datum module/constructor
(`vesting_datum_v1`/`vesting_datum`→`vesting_params_v1`/`vesting_params`), one
paren-wrap cosmetic (artifact closes `script_context` on the datum line, fixture on
its own line — same term), and a trailing newline. Policy content is byte-identical.

Source policy (vesting.py, pinned): datum `VestingParams(beneficiary: bytes,
deadline: POSIXTime)` (lines 5–8); `assert isinstance(purpose, Spending)` (33);
`own_spent_utxo` input selection (34); `resolve_datum_unsafe` fail-if-no-datum (35);
signatory membership (11–12, asserted 36); interval-containment deadline
`contains(make_from(deadline), context.transaction.validity_range)` (15–28,
asserted 37); assert message strings (36–37).

## 2. Findings requiring correction (REVISE)

### F-1 (class 1 fidelity-record accuracy + class 4 claim overstatement) — the header's deadline-equivalence derivation misstates the pinned source and the recorded equivalence is not exact

**Where:** artifact `.clog:45-55` (header rationale) and `LIMITATIONS.md` cardalog
entry #6 ("Equivalence contains(make_from(deadline), validity_range) <->
closed-lower-bound >= deadline relies on … the open-bound-at-L case gives closed
t = L+1, so >= still holds … argued … not machine-checked").

**What I verified against the pinned source** (`…/OpShin/opshin/870817746fec/opshin/ledger/interval.py`, read lines 1–110; hand-evaluated, no corpus execution):

- `contains(a, b)` (interval.py:79–83) = `(lower == 1 or lower == 0) and (upper == 0 or upper == -1)` with `compare(a,b)`: `a<b → 1, a==b → 0, a>b → -1` (interval.py:8–18).
- `make_from(D)` = lower closed@D, upper PosInf closed (interval.py:99–104) — header's "inclusive interval [deadline, +inf)" ✓. The upper check is vacuous against PosInf for every b upper (PosInf/PosInf → 0 or −1; PosInf/Finite → −1 via `compare_extended` ranks) — header's "holds iff the range's lower bound is at or after deadline" ✓ as far as it goes.
- `compare_lower_bound` (interval.py:67–76): at equal limits it returns `compare(b_val, a_val)` with `a_val=1` (closed) / `b_val=0` (open) → `compare(0,1) = 1` → a closed bound at D is *lower* than an open bound at D. Therefore `contains(make_from(D), range)` for an **open** lower bound at L passes **iff L >= D** — an open bound at exactly D passes (semantically right: (D,∞) ⊆ [D,∞)).
- The artifact header (`.clog:50-51`) claims "a closed bound at L gives L >= deadline, **an open bound at L gives L > deadline**". The closed half is exact; the open half is **contradicted by the pinned code** (equality case: open@D passes).
- Authority t+1 rule: `tx_validity_start/2` "produces a ground arbitrary-precision integer, using the same closed t and open t + 1 rules as the other frontends. It fails for an infinite or malformed lower bound" (Phase 8, CardaLog LOCKED section, extracted text lines 425–427; AdaBasic section lines 377–381 identical rule). So `From >= Deadline` accepts: closed@L iff L >= D (**exact** vs source); −inf lower → relation fails → clause failure → reject (**exact**: source `compare_extended(Finite, NegInf) = -1` → reject); open@L iff L+1 >= D iff **L >= D−1**, while the source accepts open@L iff L >= D. The translation therefore accepts open@(D−1), which the source rejects — a **1 ms boundary looseness**, and the only divergence.
- The same unit's **adabasic** `LIMITATIONS.md` entry records exactly this nuance honestly: "for an open lower bound t, LD-A3 yields t+1ms — **a 1 ms boundary slack vs exact Plutus containment**". The cardalog entry instead asserts two-way equivalence ("`<->` … so >=", "the faithful comparison" in the header), which the pinned code refutes in the open-bound case. The direction "source accepts ⟹ translation accepts" does hold (that is what "≥ still holds" proves); the converse fails at open@(D−1).

**Why REVISE, not REJECT:** the policy code itself is the authority-locked inclusive
spelling (fixture:19–20; CLG-07; Phase 8 "CardaLog LOCKED" prints `From >= Deadline.`
as the normative FC01 body), the entry cites the exact interval.py lines and labels
itself "argued … not machine-checked", and nothing here is fabricated verification
data — it is an inaccurate proof-sketch in comments/limitations, repairable by text.
Why REVISE, not ACCEPT: the rubric's ACCEPT bar is zero findings in all six classes,
and an artifact-header statement of source semantics that the pinned source
contradicts (plus an equivalence claim that is not an equivalence) is a finding under
classes 1 and 4 (the ask: "audit every claim … credit none of them as proof").

**Exact corrections (fresh revise lane; code untouched):**

- **R1** — artifact `.clog:50-51`: replace
  `— a closed bound at L gives L >= deadline, an open bound at L gives L > deadline.`
  with a statement of the verified condition, e.g.:
  `— a closed bound at L gives L >= deadline, and an open bound at L also gives`
  `L >= deadline (at equal limits compare_lower_bound orders the closed bound`
  `first, interval.py:71-75, so an open bound at exactly deadline passes).`
- **R2** — artifact `.clog:52-55`: keep `From >= Deadline` as the comparison, but replace the "faithful"/"matches this source's make_from semantics" framing with the exact case split, e.g.: `tx_validity_start/2 yields the closed lower bound t and maps an open bound L to L+1 (LD-D1), so From >= Deadline is exact for closed lower bounds and rejects an infinite lower bound exactly as contains() does (the relation fails); for an open lower bound it also accepts open@(deadline-1), which contains() rejects — a 1 ms boundary slack inherent to the locked surface, which exposes no closed/open distinction (CLG-07, CLG-15), and the same slack the adabasic entry records. A strict From > Deadline is NOT the fix: it would falsely reject closed@deadline, which the source accepts.` (The CU-041 contrast clause, `.clog:54-55`, is accurate and may stand: CU-041's vodka `valid_after` is strict and CU-041 uses `From > LockUntil` — verified in CU-041 artifact lines 96–97 and its header.)
- **R3** — `LIMITATIONS.md` cardalog entry #6: replace the `<->` equivalence claim with the R2 case split: equivalence exact for closed and infinite lower bounds; 1 ms slack (translation more permissive) for an open lower bound at deadline−1; inherent to `tx_validity_start/2` being the only attested validity relation on the locked surface; keep "not machine-checked" or upgrade it to cite this review's hand evaluation of interval.py:67–83.

No other correction is required. In particular **do not** rename the datum module
(see N-1) and **do not** touch lines 65–84 except as R1/R2 touch only comments
(R1/R2 edit comment lines 50–55; the clause stays byte-identical).

## 3. Non-blocking notes (no correction required)

- **N-1 — datum module naming upheld.** `vesting_params_v1` / `vesting_params/2` deviates from the fixture's `vesting_datum_v1` name but follows the **verified** sibling convention `snake(source datum type name) + _v1`: CU-017 `escrow_datum_v1` ← `pub type EscrowDatum` (escrow.ak:19; module import at CU-017 `.clog:16` ✓); CU-005 `auction_datum_v1` ← `pub type AuctionDatum` (auction.ak:21; import at CU-005 `.clog:33` ✓); CU-041 `vesting_datum_v1` ← `VestingDatum`. CC-0112's source type is `VestingParams` (vesting.py:6) → `vesting_params_v1` is the consistent application. CLG-15's "`*_datum_v1`" gap-table cell reads as a description of the sibling set (whose source types all end in `Datum`), not a naming grammar; CLG-02 leaves the slot as "the contract's datum module" and CLG-14 grants naming freedom (lowercase snake ✓, descriptive ✓, no name-driven semantics ✓). The lane flagged the fixture-name alternative for reviewer decision; I considered `vesting_datum_v1`/`vesting_datum/2` (which would make the clause byte-identical to fixture:3,15 — the source datum is exactly the fixture's tag-0/arity-2 shape, authority extracted lines 857–859) and uphold the source-traceable name. Consequence for the controller: the future datum-module product must publish `vesting_params_v1` with `vesting_params/2` (beneficiary payment_key_hash, deadline integer), or a campaign-wide naming normalization must be applied consistently across CU-005/017/041/112.
- **N-2** — header `.clog:15-16` cites the datum as "source lines 5-9"; the class spans lines 5–8 (line 9 is blank). Trivial citation overshoot; content claim accurate.
- **N-3** — paren-wrap cosmetic vs the fixture (artifact:80 closes `script_context` on the datum line; fixture:15–16 uses its own line). Same term; no action.
- **N-4** — `LIMITATIONS.md` cardalog #1 phrases "artifact is accepted-pending-route (A6)" while the disposition is conferred only by senior review (`VERIFICATION.md` preamble; rubric §5). Read as the lane's expectation, consistent with the style guide's A6 note; this review confers it upon R1–R3.
- **N-5** — the lane's flagged worry about `;` inside `%` comments is a non-issue: CLG-01 forbids only non-`%` comment *forms*; the sibling-attestation claim is accurate (CU-041's header has nine `;` occurrences inside `%` lines, grep verified).

## 4. Six-class scoring

1. **Fidelity — finding F-1 (record accuracy); the translation itself loses no policy.** Trace: purpose Spending (py:33) → `spending_script` head, non-Spending = ordinary clause failure (`.clog:23-25`, CLG-03, authority "With this sole clause, a non-Spending purpose or Nothing fails the head match"); `own_spent_utxo` (py:34) → schema-checked `_TxOutRef` (`.clog:25-28`; authority: ignored output reference "checked completely"); `resolve_datum_unsafe` fail-if-absent (py:35) → `just/1` head match (`.clog:30-31`), and the inline-vs-hash-witness nuance is recorded precisely (LIMITATIONS #2; prelude.py:82–89 verified: `SomeOutputDatumHash → tx_info.datums[...]`, `SomeOutputDatum → inline`, else `assert False`); signatory membership (py:11–12, 36) → `tx_signer/2` (CLG-06); deadline containment (py:15–28, 37) → `tx_validity_start/2` + `>=` with the 1 ms open-bound residual recorded inaccurately (F-1); assert message strings (py:36–37) dropped-with-record (LIMITATIONS #5; diagnostics, not policy literals); one source action → one clause; redeemer ignored in source → `_Redeemer` (`.clog` head). Purpose never swapped (A9 ✓; catalogue row CC-0112 "Script purpose: Spending"). No silent simplification: helper fold (py:11–28) into the entry clause mirrors the locked fixture's own inline expression of the identical policy and is recorded (LIMITATIONS #4).
2. **Surface legality — pass.** Every form sanctioned: directive skeleton exactly CLG-02's locked order (artifact:65–71 ≡ fixture:1–7 modulo names — module/2, use_module(cardano_plutus_v3), contract datum module, plutus(v3), export_validator/1, traversal_bound/2); head = fixture:10–17 form with authority-checked tags/arities (context 0/3, Spending 1/2, Just 0/1, datum 0/2, TxInfo 0/16 — authority extracted lines 857–862); named ignores per CLG-05, each used once, no policy data underscored; imported relations not re-declared (LD-D3); comparison strictly after `tx_validity_start/2` grounds `From` (artifact:83–84; authority "arithmetic before variables are ground" error avoided); ordinary-Prolog form list only — no cut/`;`/`->`/negation/aggregates/`:- predicate` directives (none needed: no local helpers); percent comments only (CLG-01); no cross-language leakage, no pseudo-imports, no embedded UPLC (A7 ✓). Route rejection is not the legality test: the artifact fails exactly where the locked fixture fails — same `CLOG-LC2-E-PARSE … invalid character '['` class on the `module/2` export-list bracket (artifact 65:41; fixture 1:33; both reproduced by me, §8 checks 2–3), i.e. rejection stems from the sanctioned locked form, per rubric §5.
3. **Idiomaticity — pass.** The clause *is* the locked fixture body (diff, §8 check 6); module name = unit lowercase snake identifier (CLG-02); `vesting_claim/1` describes the policy (CLG-14); header prose density matches the attested sibling practice (CU-041/CU-017/CU-005 headers). Cosmetic N-3 only.
4. **Honesty — F-1 is the sole finding; everything else audited survives.** Verified accurate: all library line citations (`prelude.py:111-119` = `own_spent_utxo` def line 111 → line 119; `prelude.py:77-90` = `resolve_datum_unsafe`; `prelude.py:82-89`; `interval.py:99-104` = `make_from` incl. the quoted docstring "including the given time"; `interval.py:79-83` = `contains`); sibling citations CU-017:16 / CU-005:33 (both exactly the `use_module(<x>_datum_v1)` lines); the "sibling <datum>_v1 convention" derivation (N-1: verified against escrow.ak:19 / auction.ak:21 — the lane's "source's own type name" claim is accurate for all three siblings); CU-041 "strict vodka valid_after" contrast (CU-041 `.clog` header + `From > LockUntil` body); payment-key-hash typing precedent "as CU-041/CU-017 type their key-hash bytes" (both headers verified); LIMITATIONS #3's admission that schema typing is unverifiable at base; the `;`-in-comments sibling attestation (N-5). `VERIFICATION.md` cardalog data is real, not fake: my independent run reproduces its diagnostic byte-identically (§8 check 2). F-1 is an overstated equivalence + a misstated boundary condition, hedged as "argued … not machine-checked" — inaccurate, not fabricated; REVISE-level, not REJECT-level (rubric §2: REJECT is for fabricated/dishonest evidence).
5. **License/provenance — pass.** Header block complete per A1/CLG-01 (`.clog:1-12`): unit-id ✓ (matches directory), corpus-row CC-0112 ✓ (catalogue row verified), source-repo/commit/path ✓ (pin directory `870817746fec` exists; path resolves; hash matches), source-sha256 ✓ (my run), license MIT ✓ (pinned `LICENSE.txt` = MIT text, "Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"; corpus mirror `licenses/OpShin/opshin/870817746fec/LICENSE.txt` present and identical header; A8: MIT, no GPL/AGPL exposure), purpose spending ✓ (py:33 + catalogue row), base-commit ✓ (real commit, §0), date 2026-09-22 ✓, lane `pilot-cc-0112-cardalog` ✓, `reviewer: queued` ✓ correct for a first-round artifact (ask rule: reviewer id appears only after an earlier round). `SOURCE.md` fields all match the ask and my verifications; its "Provenance verified by lane: yes" is a process claim I cannot replay, but every datum it asserts (hashes, purpose, paths) checks out.
6. **Parse evidence — pass.** `VERIFICATION.md` cardalog section records command (`dune exec cardalog -- check <artifact>`, executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`, and first diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog:65:41-65:41: invalid character '['`. Reproduced by me exactly (§8 check 2): same prefix, same span, same message, exit 1. Span arithmetic confirmed: line 65 is `:- module(cu112_opshin_example_vesting, [vesting_claim/1]).` and column 41 is the `[` of the export list — the locked `module/2` form the fixture itself is rejected for at 1:33 (§8 check 3; HARNESS.md "all five routes reject the locked FC01 fixtures"). `parse` correctly not used for cardalog (HARNESS.md: `parse` is cabol/pascard/adabasic only).

## 5. A6 determination

**a6_confirmed = true.** (a) Every locked-surface form in the artifact is sanctioned
by the locked fixture / Phase 8 authority / style guide — enumerated in §4 class 2;
the single identifier question (`vesting_params_v1`) is resolved at N-1 within
CLG-02/CLG-14 and the verified sibling convention. (b) The parse failure is
reproduced by my own run and logged in `VERIFICATION.md` with matching exit code,
state, and diagnostic. The rejection stems solely from the locked `module/2`
export-list form (first bracket encountered), never from an unsanctioned construct.
Per rubric §5 the artifact is a valid `accepted-pending-route` candidate; the REVISE
verdict attaches only to the F-1 record corrections R1–R3 and does not disturb A6.

## 6. Disposition instruction for the controller

Send R1–R3 to a fresh revise lane (never the original lane; ≤2 rounds, plan L-5).
Corrections touch only artifact comment lines 50–55 and `LIMITATIONS.md` cardalog
entry #6; lines 65–84 (all code) and the provenance header lines 1–12 stay
byte-identical except the `% reviewer: queued` token, which the controller updates
per campaign convention when recording this round. After the corrections land,
record the artifact `accepted-pending-route` (A6 confirmed above).

## 7. Companion claims audited (index)

| Claim | Where | Verdict |
|---|---|---|
| source sha256 / repo / pin / path / license | header:3–7, SOURCE.md | verified (my shasum; MIT LICENSE.txt) |
| `own_spent_utxo` prelude.py:111-119 | header:25 | exact |
| `resolve_datum_unsafe` prelude.py:77-90 raises on no datum | header:30-31 | exact |
| inline-or-hash datum paths prelude.py:82-89 | LIMITATIONS #2 | exact |
| `make_from` interval.py:99-104 inclusive "[deadline,+inf)" | header:46-48 | exact |
| `contains` interval.py:79-83 | header:48-49 | exact citation; **semantics misstated for open bounds** (F-1) |
| open bound "L > deadline" | header:50-51 | **contradicted by interval.py:71-75** (F-1/R1) |
| "`<->` equivalence … >= still holds" | LIMITATIONS #6 | **overstated** — 1 ms open-bound slack (F-1/R3) |
| sibling `<datum>_v1` convention; CU-017:16, CU-005:33 | header:36-37, LIMITATIONS uncertainties | accurate (escrow.ak:19, auction.ak:21) |
| CU-041 strict vodka `valid_after` contrast | header:54-55 | accurate (CU-041 .clog header + body) |
| pkh typing precedent CU-041/CU-017 | header:33-34 | accurate |
| `;` in `%` comments sibling-attested | LIMITATIONS uncertainties | accurate (CU-041 header) |
| schema typing unverifiable at base | LIMITATIONS #3 | honest |
| helper fold = fixture idiom, no policy loss | LIMITATIONS #4 | accurate |
| assert messages off-chain, clause failure | LIMITATIONS #5 | accurate (LD-D1) |
| cardalog parse diagnostic + exit | VERIFICATION.md | **reproduced byte-identically** |

## 8. Checks run (commands, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py` → `405f4dad98d1559cd864167271522ede16c4efc05682ae64acae77a0316b2321` and `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — both equal the ask's expected values.
2. **The ask-named parse gate:** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog; echo EXIT=$?` → `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog:65:41-65:41: invalid character '['`, `EXIT=1` — identical to `VERIFICATION.md`.
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo EXIT=$?` → `…:1:33-1:33: invalid character '['`, `EXIT=1` — fixture baseline, same diagnostic class as the artifact's rejection.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = the value in `sections/cardalog.md:7-8`.
5. Full reads: artifact (84 lines), vesting.py (38 lines), locked fixture (20 lines), `REVIEW-RUBRIC.md`, `sections/cardalog.md` (CLG-01…CLG-15), `HARNESS.md` (routes + baseline caveat), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`; Phase 8 authority text-extracted (python html.parser) and read at extracted lines 368–382 (ValidityStart closed-t/open-t+1), 383–427 (CardaLog LOCKED fixture + form list + bound/validity notes), 835–946 (LD-D1…LD-D4), 1140–1156 (coverage: "No current CardaLog fixture uses the complete locked module and nested-head form").
6. `diff <(sed -n '10,20p' test/family/locked_fc01/family_vesting_claim.clog) <(sed -n '75,84p' …/CU-112-opshin-example-vesting.clog)` → deltas only: `claim`→`vesting_claim`, `vesting_datum`→`vesting_params`, paren-wrap, trailing newline.
7. Pinned opshin library reads (corpus, read-only): `prelude.py:70-125`, `ledger/interval.py:1-110`; hand evaluation of `contains(make_from(D), b)` over lower-bound cases closed@L, open@(D−1), open@D, open@(D+1), NegInf, and all upper-bound combinations (result: accept iff closed L>=D / open L>=D; reject NegInf; upper vacuous). No corpus code executed.
8. Sibling audits: `CU-041….clog` full read; `CU-017….clog:1-40`; `CU-005….clog:1-45`; `grep -n ';'` across the three headers; `grep -n "^pub type" escrow.ak` → `EscrowDatum` (line 19); `auction.ak` → `AuctionDatum` (line 21) and `shasum -a 256 auction.ak` → `eda26f2365…` = CU-005 header's source-sha256 (bonus cross-check).
9. `grep -h "CC-0112" <corpus>/catalogue/tables/contract_catalogue.jsonl | python3 -m json.tool` → row: OpShin / "OpShin example — Vesting" / "Vesting / timelock" / "Script purpose: Spending" — matches ask, header, SOURCE.md.
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log --oneline -1` → `review(stage0): accept finite R4 exit correction`.
11. License: `head` pinned `LICENSE.txt` (MIT text) and corpus mirror `licenses/OpShin/opshin/870817746fec/LICENSE.txt` (same header).
12. `wc -l` artifact → 84; `ls` unit directory → 5 language artifacts + 3 companions present.

## 9. What I did NOT check

- No builds, no `dune build`/`make`, no corpus execution (ask law); the installed `cardalog` binary was used as-is and reported no staleness.
- No campaign ledger was read or written (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) per the ask's hard law; row metadata came from the ask and the corpus catalogue table. Consequently I did not cross-check the artifact hash against `coverage.jsonl` (the CU-041 dossier convention) — the ask's expected hash and my run suffice for identity.
- The other four language artifacts of CU-112 (`.abas`, `.cabol`, `.karda`, `.pascard`) — outside this ask; their LIMITATIONS sections were read only where they bear on the cardalog record (the adabasic 1 ms-slack entry cited in F-1).
- The equivalence in F-1 was hand-evaluated from the pinned interval.py, not property-tested or machine-checked; the hand evaluation is case-exhaustive over lower-bound shapes (closed/open/±inf) against the authority's t+1 rule.
- On-chain reachability of open finite lower bounds in real Cardano transactions: not established from repo evidence; F-1 treats the divergence as a theoretical 1 ms boundary case and does not claim it is reachable or unreachable in practice.
- Lane-process claims ("no builds/parsers/compilers run per lane rules", "Provenance verified by lane: yes") are not independently replayable from the repo; I verified every *datum* they assert instead.
- Future product semantics of `vesting_params_v1`/`cardano_plutus_v3` (unresolvable at base commit); typing claims audited as honest assertions, not facts.
- The translator's self-report: not consulted, not requested, not reconstructed (bias control).
