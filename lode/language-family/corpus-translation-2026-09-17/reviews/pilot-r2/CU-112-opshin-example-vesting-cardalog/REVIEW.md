# Senior re-review — CU-112-opshin-example-vesting × CardaLog (pilot round 2, L-5 final round)

**VERDICT: ACCEPT** — all three round-1 corrections (R1/R2/R3) are applied exactly as
prescribed, the revised text is independently re-verified accurate against the pinned
corpus sources and the Phase 8 authority, and all six rubric classes pass with zero
blocking findings. **a6_confirmed: true**; the route rejection is reproduced by me and
logged in the regenerated `VERIFICATION.md`. **Record coverage as
`accepted-pending-route`** (rubric §5; plan A6; the parse is NOT clean — this is the
sanctioned-locked-form rejection path, not the exit-0 path).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog` — 93 lines (`wc -l`), sha256 `3616bdc592bc7d4ddff28bcbc80a82fd77fb53c80e0c44a441036bd5bc726501` (my own `shasum -a 256` run, §8 check 1) = the hash the ask names.
- **Round-1 identity chain:** the pre-revise blob `git show be17e1b92:<artifact>` hashes to `405f4dad98d1559cd864167271522ede16c4efc05682ae64acae77a0316b2321` (my run) — exactly the bytes the round-1 dossier reviewed and pinned — so `git diff be17e1b92 -- <artifact>` is a true diff of the revise, not a reconstruction.
- **Corpus source of record:** row CC-0112, `OpShin/opshin` @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`, `examples/smart_contracts/vesting.py`, sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — re-verified by my own `shasum -a 256` (§8 check 1), equal to the artifact header (`.clog:6`) and `SOURCE.md:9`. Corpus read and hashed only, never executed.
- **Companions audited as claims (none credited as proof):** `SOURCE.md` (unchanged since round 1: sha `9e8e7aac…` = round-1 pin), `LIMITATIONS.md` (revised: sha `00c9610e…`), `VERIFICATION.md` (regenerated 2026-09-23: sha `20129b3c…`). The translator's self-report was not consulted, requested, or reconstructed (bias control). The round-1 dossier itself was treated as the correction list, and every claim re-checked here was re-verified from primary evidence in this session, not credited from the dossier.

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-23; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (re-verified: `git cat-file -t` → `commit`, `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`).
- Pilot RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2; this is the final round for this artifact). Reviewer ≠ author: I am an independent reviewer spawn, distinct from both the authoring lane (`pilot-cc-0112-cardalog`, header line 11) and the round-1 reviewer (whose dossier I audit but do not credit as proof).
- Writes for this review: this `REVIEW.md` and the sibling `SHA256SUMS` inside `reviews/pilot-r2/CU-112-opshin-example-vesting-cardalog/` only. No ledger, src/, test/, Makefile, examples/, or migration-dossier file was written; corpus untouched; no `dune build`/`make`; only git read commands.

## 1. Correction-by-correction verification (round-1 F-1 → R1/R2/R3)

Round-1 sole blocking finding F-1: the header's deadline-equivalence derivation
misstated the open-bound case ("an open bound at L gives L > deadline" — contradicted
by `interval.py:71-75`) and `LIMITATIONS.md` cardalog entry #6 claimed a two-way `<->`
equivalence that fails at open@(deadline−1). Prescribed corrections R1/R2 (artifact
comment lines only) and R3 (LIMITATIONS entry #6), with code lines and the provenance
header to stay byte-identical and the datum module NOT to be renamed (round-1 N-1).

**Diff discipline first** (§8 check 3): `git diff be17e1b92 -- <artifact>` shows exactly
one hunk, `@@ -47,12 +47,21 @@` — six comment lines replaced by fifteen, entirely inside
the `%` rationale block (old lines 50–55 → new lines 50–64). Directive skeleton, clause
(old 65–84 → new 74–93), and provenance header lines 1–12 are byte-identical. Line
arithmetic is consistent: 84 + 9 = 93 lines (`wc -l` ✓), and the parse diagnostic moved
65:41 → 74:41 by exactly +9 (§8 check 4).

### R1 — artifact `.clog:50-53` — APPLIED EXACTLY

New text: `— a closed bound at L gives L >= deadline, and an open bound at L also gives L >= deadline (at equal limits compare_lower_bound orders the closed bound first, interval.py:71-75, so an open bound at exactly deadline passes).` This is verbatim the round-1-prescribed replacement. **Independently re-verified true** (§2, §8 check 6): at equal limits `compare_lower_bound` (interval.py:67-76) computes `compare(b_val, a_val)` at lines 73–75 with `a_val=1` (make_from's closed bound) / `b_val=0` (open range bound) → `compare(0,1) = 1` → lower check passes → open@deadline passes; the citation `interval.py:71-75` exactly spans the limit comparison (71) and the closedness tie-break (72–75).

### R2 — artifact `.clog:53-64` — APPLIED EXACTLY

New text carries the prescribed case split verbatim: `tx_validity_start/2 yields the closed lower bound t and maps an open bound L to L+1 (LD-D1), so From >= Deadline is exact for closed lower bounds and rejects an infinite lower bound exactly as contains() does (the relation fails); for an open lower bound it also accepts open@(deadline-1), which contains() rejects — a 1 ms boundary slack inherent to the locked surface, which exposes no closed/open distinction (CLG-07, CLG-15), and the same slack the adabasic entry records. A strict From > Deadline is NOT the fix: it would falsely reject closed@deadline, which the source accepts.` The "faithful"/"matches this source's make_from semantics" framing is gone; the CU-041 contrast clause was kept, as round 1 permitted (`.clog:62-64`). Every clause re-verified against primary evidence in §2 below.

### R3 — `LIMITATIONS.md` cardalog entry #6 (line 33) — APPLIED EXACTLY

The old `<->` equivalence bullet is replaced (git diff, §8 check 5) with the prescribed case split: spelling (`tx_validity_start(TxInfo, From), From >= Deadline`), the LD-D1 closed-t/open-L+1 rule, "Exact for closed lower bounds and for infinite lower bounds (the relation fails, rejecting exactly as contains() does); for an open lower bound at deadline-1 the translation also accepts where contains() rejects — a 1 ms boundary slack, translation more permissive, inherent to tx_validity_start/2 being the only attested validity relation on the locked surface (it exposes no closed/open distinction; CLG-07, CLG-15)", and — as R3's upgrade option allowed — "Confirmed by the pilot-r1 senior review's case-exhaustive hand evaluation of interval.py:67-83; not machine-checked." The hedge is retained; the cited span (compare_lower_bound 67–76 + contains 79–83) is accurate; the attribution matches what the round-1 dossier actually records (its §8 check 7). This re-review independently reproduces that evaluation (§2), so the entry now rests on two hand evaluations, still honestly labelled not machine-checked.

### Collateral constraints — respected

- Code untouched: clause is byte-identical to round 1, and remains the locked fixture body modulo the four round-1-recorded deltas — re-ran the diff myself (§8 check 7): `claim`→`vesting_claim`, `vesting_datum`→`vesting_params`, paren-wrap (artifact closes `script_context` on the datum line; fixture on its own line — same term), trailing newline. Body lines `tx_signer(TxInfo, Beneficiary), tx_validity_start(TxInfo, From), From >= Deadline.` identical to fixture:18-20.
- Datum module NOT renamed (round-1 N-1 upheld): still `vesting_params_v1`/`vesting_params/2` (`.clog:76,89`).
- Header lines 1–12 byte-identical, including `% reviewer: queued` — round 1 assigned that token's update to the controller at recording time; the revised sibling CU-041 carries the same `queued` token (grep, §8 check 9), so this is the uniform convention, not an omission by the revise lane.
- The revise also touched `LIMITATIONS.md` adabasic/pascard sections and `VERIFICATION.md` sibling sections — those belong to their own artifacts' corrections (e.g. the adabasic `FamilyOpshinVesting` rename, the pascard Option-A repair) and do not alter the cardalog record; audited as context only.

## 2. Semantic re-derivation of the revised claims (this session, from pinned sources)

Hand evaluation of `contains(make_from(D), range)` from the pinned
`opshin/ledger/interval.py` (sha `97764853…` re-verified, §8 check 1) — no corpus code
executed. Ingredients: `compare` (8–18: `<`→1, `=`→0, `>`→−1); `compare_extended`
(32–44: NegInf −1 / Finite 0 / PosInf +1 ranks, finite-vs-finite by value);
`compare_lower_bound` (67–76: limits compared at 71; tie-break at 72–75 returns
`compare(b_val, a_val)` over closedness flags); `contains` (79–83: passes iff lower ∈
{1,0} and upper ∈ {0,−1}); `make_from` (99–104: lower = closed Finite(D) — docstring
"including the given time" — upper = closed PosInf). Upper check is vacuous for every
b: PosInf/PosInf → 0; PosInf-open → −1; Finite → `compare(1,0)`… i.e. −1. Lower-bound
cases:

| range lower bound | source `contains(make_from(D), …)` | translation `From >= D` (From per authority rule) | header/LIMITATIONS claim | verdict |
|---|---|---|---|---|
| closed@L | passes iff L ≥ D (71: `compare(D,L)` ∈ {1,0}) | From = L → iff L ≥ D | "exact for closed lower bounds" | ✓ exact |
| open@D | tie → 75: `compare(0,1) = 1` → **passes** | From = D+1 ≥ D → accepts | "an open bound at exactly deadline passes" (R1) | ✓ exact |
| open@(D−1) | `compare(D,D−1) = −1` → **fails** | From = D ≥ D → **accepts** | "also accepts open@(deadline-1), which contains() rejects — a 1 ms boundary slack, translation more permissive" | ✓ accurate; slack is exactly the single point L = D−1 |
| open@L, L ≤ D−2 | fails | From = L+1 < D → rejects | (covered by "exact … for closed" + slack at D−1 only) | ✓ |
| NegInf | `compare_extended(Finite, NegInf) = compare(0,−1) = −1` → fails | relation fails (authority: "It fails for an infinite or malformed lower bound and supplies no sentinel", extract 458–460) → clause failure | "rejects an infinite lower bound exactly as contains() does (the relation fails)" | ✓ exact |
| strict `>` alternative | closed@D passes at source (tie → `compare(1,1) = 0`) | From = D, `D > D` false → would reject | "A strict From > Deadline is NOT the fix: it would falsely reject closed@deadline, which the source accepts" | ✓ accurate |

Supporting authority/style checks for the revised wording: the closed-t/open-t+1 rule
is the authority's own, printed in the CardaLog LOCKED commentary ("tx_validity_start/2
produces a ground arbitrary-precision integer, using the same closed t and open t + 1
rules as the other frontends. It fails for an infinite or malformed lower bound and
supplies no sentinel", extract lines 456–460) and identically in the AdaBasic
(extract 409–413) and Karda checked-view (extract 1166–1172) sections; "Only
`tx_validity_start/2` is attested on the locked surface" is CLG-07's own sentence
(`sections/cardalog.md:172-173`), and CLG-15 is the record-the-gap rule the citation
points at — so "(CLG-07, CLG-15)" and "the only attested validity relation on the
locked surface" are supported verbatim. "The same slack the adabasic entry records"
matches `LIMITATIONS.md:10` ("for an open lower bound t, LD-A3 yields t+1ms — a 1 ms
boundary slack vs exact Plutus containment"). "Unlike CU-041's strict vodka valid_after
helper" matches CU-041 `.clog:24` (vodka `valid_after` pinned), `:31` ("faithful
comparison is From > LockUntil — strict"), `:93` (`From > LockUntil.`). "the locked
FC01 fixture's own inclusive spelling (fixture:19-20, CLG-07)" matches fixture lines
19–20 exactly, and the authority prints that very clause as CardaLog LOCKED (extract
420–438) with "FC01 parity — All five claim programs accept a good signer when the
effective lower bound equals or exceeds the deadline" (extract 1497).

## 3. Non-blocking notes (no correction required; none affects the verdict)

- **N-1 — `(LD-D1)` section-tag granularity** (`.clog:54-55`, LIMITATIONS #6): the t/t+1 rule is stated in the authority's CardaLog LOCKED commentary (extract 456–460), not inside the LD-D1 action text (extract 911–945), which instead makes the locked fixture normative ("The locked CardaLog fixture is the normative entry, module, purpose, datum, and traversal spelling for this action", extract 918–919). The attribution predates the revise (old header line 52 and old LIMITATIONS #6 used it), was carried verbatim in round-1's prescribed R2/R3 text, and the rule content is exactly authority-stated in the same document whose CardaLog sections the style guide cites as one cluster (`sections/cardalog.md:9-11`). Cosmetic pointer, not a content error.
- **N-2 — PosInf lower-bound theoretical case:** as pure functions, `contains(make_from(D), range)` accepts a range whose lower bound is PosInf (limit ranks `compare(0,1) = 1`; upper vacuous), while `tx_validity_start/2` fails for "an infinite or malformed lower bound" — so the header sentence "rejects an infinite lower bound exactly as contains() does" is exact for NegInf (the only infinite lower bound a real transaction can carry: the ledger has no wire spelling for a +∞ validity start, and such a transaction could never be included in a block) and does not hold for the unrepresentable PosInf-lower shape. Round 1's prescribed R2 wording is what the artifact now carries; recorded here for completeness, not as a correction — the sentence's mechanism clause "(the relation fails)" is accurate, and the case is unreachable on-chain.
- **N-3 — carried round-1 cosmetics, unchanged:** header `.clog:15-16` cites the datum class as "source lines 5-9" (it spans 5–8; line 9 is blank) — round-1 N-2; paren-wrap vs fixture (round-1 N-3); `% date: 2026-09-22` stays the translation date while the revise landed 2026-09-23 in git (`2a316f449`) — compliant with round 1's byte-identical-header instruction; revision history lives in git/LIMITATIONS/VERIFICATION, not the header.
- **N-4 — `% reviewer: queued` (`.clog:12`)** is the controller's to fill when recording this round's verdict (round-1 disposition instruction; CU-041 identical). Not a lane omission.
- **N-5 — round-1 N-1 consequence stands:** the future datum-module product must publish `vesting_params_v1` with `vesting_params/2` (beneficiary payment_key_hash, deadline integer), or a campaign-wide naming normalization must be applied consistently across CU-005/017/041/112. The name is within CLG-02/CLG-14 and the verified sibling convention (re-checked: CU-017 `.clog:16` = `:- use_module(escrow_datum_v1).`, CU-005 `.clog:33` = `:- use_module(auction_datum_v1).`).

## 4. Six-class re-scoring (revised artifact)

1. **Fidelity (blocking) — PASS, zero findings.** Code byte-identical to the round-1-reviewed translation, whose full policy trace I re-derived from the pinned source myself: `assert isinstance(purpose, Spending)` (vesting.py:33) → `spending_script` head, non-Spending = ordinary clause failure (`.clog:23-25`; CLG-03; authority extract 440–443 "With this sole clause, a non-Spending purpose or Nothing fails the head match"); `own_spent_utxo` (py:34; prelude.py:111-119 — grep-verified line numbers) → schema-checked `_TxOutRef` (LD-D1: schemas "check the ignored output reference completely", extract 930–932); `resolve_datum_unsafe` fail-if-no-datum (py:35; prelude.py:77-90 — def at 77, `assert False` at 89, grep-verified) → `just/1` head match, inline-vs-hash-witness nuance recorded (LIMITATIONS #2; prelude.py:82-89 = hash path 82, inline path 83–84, raise 85–87 ✓); signatory membership (py:11–12, asserted 36) → `tx_signer/2` (CLG-06; LD-D3 no re-declaration ✓); deadline containment (py:15–28, asserted 37) → `tx_validity_start/2` + `>=` with the residual 1 ms open-bound slack now **accurately** recorded in header and LIMITATIONS (F-1 healed; §2 table); assert message strings (py:36–37) dropped-with-record (LIMITATIONS #5; off-chain diagnostics, rejection = clause failure, LD-D1); one source action → one clause; redeemer ignored in source → `_Redeemer`; purpose never swapped (A9 ✓; catalogue row CC-0112 "Script purpose: Spending", re-pulled §8 check 8). Helper fold = fixture idiom, recorded (LIMITATIONS #4). No silent simplification.
2. **Surface legality (blocking) — PASS.** Unchanged code, re-audited against the authorities in this session: directive skeleton = CLG-02's locked order (`.clog:74-80` ≡ fixture:1–7 modulo names — `module/2`, `use_module(cardano_plutus_v3)`, datum module, `plutus(v3)`, `export_validator/1`, `traversal_bound/2`; module name = unit snake identifier per CLG-02); head = fixture:10–17 form, tags/arities authority-checked (LD-D1 extract 927–930: context 0/3, Spending 1/2, Just 0/1, vesting datum 0/2, TxInfo 0/16 — datum arity 2 matches `VestingParams`' two fields); named ignores per CLG-05 each used once, no policy data underscored, no `_Foo` reuse (LD-D1 extract 941–945); comparison strictly after `tx_validity_start/2` grounds `From` (CLG-07; "arithmetic before variables are ground" error avoided); percent comments only — grep for `/*`, `#`, `--`, `//` forms returns nothing (§8 check 10); code contains no cut/`;`/`->`/negation/aggregates/`:- predicate` (it is the fixture body); no foreign syntax, no pseudo-imports, no embedded UPLC (A7 ✓). Route rejection is not the legality test: artifact fails at 74:41 (the `[` of the locked `module/2` export list — first bracket on the line, awk-verified) exactly where the fixture fails at 1:33 (same diagnostic class, both reproduced §8 check 4; HARNESS.md:74 baseline).
3. **Idiomaticity (quality) — PASS.** The clause *is* the locked fixture body (diff §8 check 7); header prose follows the CLG-01 model (FC05 `dispatch.clog:1-3` re-read, §8 check 11); naming per CLG-14 (`vesting_claim/1` describes the policy; lowercase snake throughout); the revised rationale block matches the density and citation discipline of the attested siblings (CU-041 header). Cosmetic paren-wrap only (N-3).
4. **Honesty (blocking) — PASS, F-1 healed.** The revised statements are accurate per my independent re-derivation (§2) — no overstatement remains: the two-way `<->` claim is gone from both header and LIMITATIONS; the slack is stated with its exact extent (open@deadline−1), direction (translation more permissive), cause (single attested relation, no closed/open distinction), and cross-reference (adabasic entry); the "not machine-checked" hedge is retained and now also attributed to the r1 hand evaluation. All citations re-verified from primary evidence this session: prelude.py:77-90/82-89/111-119 (grep line numbers ✓), interval.py:67-83/71-75/79-83/99-104 (read ✓, including the quoted docstring "including the given time" at interval.py:100), fixture:19-20 (✓), CU-041 :24/:31/:93 (✓), CU-017:16 / CU-005:33 (✓), vesting.py line cites 5-9/11-12/15-28/33/34/35/36-37 (read ✓; the 5-9 overshoot is N-3). `VERIFICATION.md` cardalog data is real: my independent run reproduces its diagnostic byte-identically (§8 check 4). No fake verification data; nothing fabricated.
5. **License/provenance (blocking) — PASS.** Header block complete per A1/CLG-01 (`.clog:1-12`, byte-identical to the round-1-verified block): unit-id = directory name ✓; corpus row CC-0112 ✓ (catalogue row re-pulled: OpShin / "OpShin example — Vesting" / "Vesting / timelock" / "Script purpose: Spending" ✓); repo/commit/path ✓ (pin dir `870817746fec` = commit prefix); source sha256 ✓ (my run); license MIT ✓ (pinned `LICENSE.txt` = MIT text "Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"; corpus mirror `licenses/OpShin/opshin/870817746fec/LICENSE.txt` hashes identically `85ab9e9e…`; A8: MIT, no GPL/AGPL exposure); purpose spending ✓; base commit ✓ (real commit, subject matches); date 2026-09-22 ✓; lane ✓; `reviewer: queued` ✓ per N-4. `SOURCE.md` fields all match the ask and my verifications; its lane-process sentences ("controller pre-resolved…", "Provenance verified by lane: yes") are claims I cannot replay — every datum they assert checks out.
6. **Parse evidence (blocking) — PASS.** `VERIFICATION.md` (regenerated 2026-09-23, per its own header) cardalog section records: command `dune exec cardalog -- check <artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:74:41-74:41: invalid character '['`. Reproduced by me byte-identically with the ask-named command (§8 check 4): same prefix, span, message, `EXIT=1`. The recorded post-revise state in the ask matches. `check` is the correct cardalog route (HARNESS.md:25,32-33 — `parse` is cabol/pascard/adabasic only). Span arithmetic verified: line 74 is `:- module(cu112_opshin_example_vesting, [vesting_claim/1]).` and its first `[` sits at column 41 (awk).

## 5. A6 determination

**a6_confirmed = true.** (a) Every locked-surface form in the artifact is sanctioned —
enumerated in §4 class 2 against the locked fixture, the Phase 8 authority (CardaLog
LOCKED + LD-D1/LD-D3 extracts), and CLG-01…CLG-15; the revise introduced no code
changes at all, so the sanctioned-form inventory is unchanged from round 1, where the
single identifier question (`vesting_params_v1`) was resolved within CLG-02/CLG-14 and
the verified sibling convention (re-verified N-5). (b) The parse failure is reproduced
by my own run of the installed binary and logged in the regenerated `VERIFICATION.md`
with matching command, exit code, state, and diagnostic. The rejection stems solely
from the locked `module/2` export-list bracket — the first bracket in the file, the same
form for which the locked fixture itself is rejected at 1:33 (HARNESS.md:47-48,74: "all
five routes reject the locked FC01 fixtures"). Per rubric §5 the artifact is a valid
`accepted-pending-route` row; **parse_clean_confirmed = false** (exit 1, as expected and
recorded — the clean-parse path does not apply).

## 6. Disposition instruction for the controller

Record this artifact **ACCEPT** with coverage **`accepted-pending-route`** (A6
confirmed above; rubric §5). This was the final round for this artifact (L-5); no
further revise is owed. Update the `% reviewer:` token per campaign convention when
recording (N-4). Carry N-5's datum-module naming consequence into the future
schema-product work order. The non-blocking notes N-1…N-4 require no action.

## 7. Companion claims audited (index)

| Claim | Where | Verdict (this session) |
|---|---|---|
| revised artifact sha256 = ask's value | header of ask | verified (my shasum) |
| pre-revise blob = round-1 reviewed bytes | git `be17e1b92` | verified (my git show + shasum) |
| source sha256 / repo / pin / path / license MIT | `.clog:3-7`, SOURCE.md | verified (shasum; MIT LICENSE.txt + identical mirror) |
| catalogue row CC-0112: OpShin vesting, Spending | catalogue jsonl | verified (re-pulled row) |
| base commit real, subject matches | `.clog:9`, SOURCE.md:11 | verified (git cat-file/log) |
| `own_spent_utxo` prelude.py:111-119 | `.clog:25` | exact (grep: def at 111) |
| `resolve_datum_unsafe` prelude.py:77-90 raises on no datum | `.clog:30-31` | exact (grep: def at 77, assert False at 89) |
| inline-or-hash datum paths prelude.py:82-89 | LIMITATIONS #2 | exact (read: 82 hash, 83–84 inline, 85–87 raise) |
| `make_from` interval.py:99-104 inclusive "[deadline,+inf)", docstring quote | `.clog:46-48` | exact (read) |
| `contains` interval.py:79-83; lower-bound condition | `.clog:48-50` | exact (read + hand evaluation §2) |
| **open bound at L gives L >= deadline; closed-first tie-break interval.py:71-75** (R1) | `.clog:50-53` | **verified true** (hand evaluation §2) |
| **closed-t/open-L+1 rule; fails infinite/malformed** (R2) | `.clog:53-57`, LIMITATIONS #6 | authority extract 456–460 (CardaLog LOCKED) verbatim rule; `(LD-D1)` tag = N-1 |
| **1 ms slack at open@(deadline−1), translation more permissive** (R2/R3) | `.clog:57-61`, LIMITATIONS #6 | verified (hand evaluation §2, both directions) |
| **strict `>` would falsely reject closed@deadline** (R2) | `.clog:61-62` | verified (hand evaluation §2) |
| "only attested validity relation; no closed/open distinction (CLG-07, CLG-15)" | LIMITATIONS #6 | CLG-07 cardalog.md:172-173 verbatim; CLG-15 = record-the-gap rule |
| "same slack the adabasic entry records" | `.clog:60-61` | LIMITATIONS.md:10 (adabasic #2) ✓ |
| CU-041 strict vodka `valid_after` contrast | `.clog:63-64` | CU-041 `.clog:24,31,93` ✓ |
| fixture inclusive spelling fixture:19-20 / CLG-07 | `.clog:62-63` | fixture read ✓; CLG-07 prints the same snippet |
| sibling `<datum>_v1` convention; CU-017:16, CU-005:33 | LIMITATIONS uncertainties | exact lines re-read ✓ |
| schema typing unverifiable at base | LIMITATIONS #3 | honest (products unresolvable at base, CLG-15 last row) |
| helper fold = fixture idiom, no policy loss | LIMITATIONS #4 | accurate (fixture expresses same policy inline) |
| assert messages off-chain, clause failure | LIMITATIONS #5 | accurate (LD-D1; vesting.py:36-37) |
| r1 hand evaluation of interval.py:67-83, "not machine-checked" | LIMITATIONS #6 | r1 dossier §8 check 7 records it; I reproduce it independently (§2) |
| cardalog parse diagnostic 74:41 + exit 1 + state | VERIFICATION.md | **reproduced byte-identically** (§8 check 4) |
| fixture baseline rejection 1:33 | HARNESS.md:74 | reproduced (§8 check 4) |
| fixture sha `a806be07…` | cardalog.md:7-8 | my shasum ✓ |

## 8. Checks run (commands, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` over: revised artifact → `3616bdc592bc7d4ddff28bcbc80a82fd77fb53c80e0c44a441036bd5bc726501` (= ask); `SOURCE.md` → `9e8e7aac…` (= r1 pin, unchanged); `LIMITATIONS.md` → `00c9610e…`; `VERIFICATION.md` → `20129b3c…`; corpus `vesting.py` → `9bff7695…` (= header/ask/SOURCE.md); `interval.py` → `97764853…`, `prelude.py` → `f217ec9b…` (= r1 pins); `PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…` (= r1 pin); license mirror `licenses/OpShin/opshin/870817746fec/LICENSE.txt` → `85ab9e9e…` (= r1 pin for both license copies); `wc -l` artifact → 93.
2. `git log --oneline -3 -- <artifact>` → revise commit `2a316f449` ("pilot revise round 1 (L-5) — 23 artifacts corrected…") over authoring commit `be17e1b92`; `git show be17e1b92:<artifact> | shasum -a 256` → `405f4dad…` = the round-1-reviewed/pinned bytes.
3. `git diff be17e1b92 -- <artifact>` → single hunk `@@ -47,12 +47,21 @@`, comment-only; code and header byte-identical. `git diff be17e1b92 -- LIMITATIONS.md VERIFICATION.md SOURCE.md` → cardalog #6 rewritten (R3); adabasic/pascard sections changed for their own artifacts' corrections; VERIFICATION.md date/diagnostics regenerated (cardalog 65:41→74:41, pascard exit 1→0, cabol diagnostic untruncated); SOURCE.md no diff.
4. **The ask-named parse gate:** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.clog; echo EXIT=$?` → `cardalog check: CLOG-LC2-E-PARSE: …clog:74:41-74:41: invalid character '['`, `EXIT=1` — identical to VERIFICATION.md and the ask's recorded state. Baseline: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo EXIT=$?` → `…:1:33-1:33: invalid character '['`, `EXIT=1`; `shasum -a 256` fixture → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = value recorded at `sections/cardalog.md:7-8`.
5. Full reads: revised artifact (93 lines), round-1 dossier REVIEW.md + SHA256SUMS, `REVIEW-RUBRIC.md`, `sections/cardalog.md` (CLG-01…CLG-15), `HARNESS.md`, locked fixture (20 lines), vesting.py (38 lines), interval.py:1-115, prelude.py:70-125, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
6. Phase 8 authority text-extracted (python html.parser → `/tmp/phase8-extract.txt`) and read at extracted lines 395–470 (AdaBasic ValidityStart closed-t/open-t+1; CardaLog LOCKED fixture print + module/2–period form list + head-match failure + tx_validity_start/2 rule + no-sentinel), 905–1010 (LD-D1 schemas/tags/arities, ignored-output-reference completely checked, named ignores, semidet entry; LD-D2; LD-D3 imported relations not repeated), 1140–1180 (Karda checked view — same t/t+1 rule), plus greps locating `FC01 parity` (1497) and the boundary-gate test list (1489).
7. Hand evaluation of `contains(make_from(D), range)` over lower-bound shapes closed@L (L<D, =D, >D), open@(D−1), open@D, open@(D+1), NegInf, PosInf, and upper-bound combinations, from the pinned interval.py; strict-`>` counterfactual included. No corpus code executed.
8. `git cat-file -t 2c2700dcc…` → `commit`; `git log --oneline -1 2c2700dcc…` → `review(stage0): accept finite R4 exit correction`; `grep -h "CC-0112" <corpus>/catalogue/tables/contract_catalogue.jsonl | python3 -m json.tool` → row matches (OpShin, Vesting/timelock, Script purpose: Spending); `head -5` pinned `LICENSE.txt` → MIT text.
9. `diff <(sed -n '10,20p' fixture) <(sed -n '84,93p' artifact)` → deltas only: `claim`→`vesting_claim`, `vesting_datum`→`vesting_params`, paren-wrap, trailing newline. Sibling checks: `grep -n "reviewer\|valid_after\|LockUntil\|From >" CU-041….clog` → `:12 reviewer: queued`, `:24/:31/:81 vodka valid_after strict`, `:93 From > LockUntil.`; `sed -n '14,18p' CU-017….clog` → line 16 = `:- use_module(escrow_datum_v1).`; `sed -n '31,35p' CU-005….clog` → line 33 = `:- use_module(auction_datum_v1).`; `grep -n` prelude.py defs → 77/89/111; `awk` on artifact line 74 → first `[` at column 41.
10. `grep -nE '/\*|^\s*#|^\s*--|//' <artifact>` → no matches (exit 1): percent comments only (CLG-01).
11. `sed -n '1,6p' examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog` → matches CLG-01's quoted model lines (idiomaticity baseline).

## 9. What I did NOT check

- No builds (`dune build`/`make` barred by the ask); the installed `cardalog` binary was used as-is and reported no staleness; no corpus code executed (read/hash only).
- No campaign ledger read or written (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — row metadata came from the ask and the corpus catalogue table; consequently no cross-check of the artifact hash against `coverage.jsonl`.
- The other four language artifacts of CU-112 (`.abas`, `.cabol`, `.karda`, `.pascard`) — outside this ask; their LIMITATIONS/VERIFICATION sections were read only where they bear on the cardalog record (adabasic slack entry; pascard exit-0 line noted as their reviewer's concern).
- The §2 equivalence rests on hand evaluation of the pinned interval.py + the authority's relation rule, not on machine-checked property tests; LIMITATIONS #6 says exactly that ("not machine-checked").
- On-chain reachability of a PosInf lower bound: treated as unrepresentable (N-2) from ledger wire semantics knowledge, not from a repo-local citation; flagged as a note, never as a verified fact.
- Lane-process claims in SOURCE.md/LIMITATIONS ("Provenance verified by lane: yes", "no builds/parsers/compilers run per lane rules") are not replayable; every datum they assert was verified instead.
- Future product semantics of `vesting_params_v1`/`cardano_plutus_v3` (unresolvable at base commit); typing claims audited as honest assertions (LIMITATIONS #3).
- The translator's self-report: not consulted, not requested, not reconstructed (bias control).
