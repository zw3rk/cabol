# VERDICT: ACCEPT — CU-210-helios-escrow × cardalog (W2 round 2, final)

- **reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review
  executed **2026-09-26**. Round-2 re-review (campaign plan L-5: revise round 1 of ≤ 2) of the
  artifact revised per the w2-r1 dossier
  (`reviews/w2-r1/CU-210-helios-escrow-cardalog/REVIEW.md`, REVISE with C-1..C-4). This is the
  final round for this artifact.
- **campaign base commit (surface pin):** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `811403f2302c007aac0c33f40d6bf8dfb0af1e23` (my `git rev-parse HEAD`, the W2 revise-round-1
  commit), branch `integration/corpus-idiomatic-translation-20260917`. The unit directory is
  clean at HEAD (my `git status --porcelain -- examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/`
  → empty).
- **artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog`
  (350 lines), sha256 `7b083cc0e15bd672f6cdcb1905e6738564256d5ef9499e1ae0893869b5f69595` —
  **verified by my own `shasum -a 256` this session**; equals the dispatch value and the
  controller ledger row `artifact_sha256` (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:283`,
  read-only).
- **round-1 as-reviewed bytes:** sha256 `180febfac7d35eb9a8608d076b8b7eabdfcfb21841588645edafc8b3fbd3eb3a`
  (w2-r1 SHA256SUMS:6) = blob at `908fdbacc` (round-1 HEAD); the exact change set is the
  `git diff 908fdbacc..811403f23` output in §2, computed by me this session.
- **corpus source of record:** row CC-0210 (Helios escrow, Escrow, Spending), repo
  `PiotrNap/escrow-smart-contract` @ `e037ac7ea8543eae147bdcb7aedf35d3350062a7`, path
  `src/Escrow/helios/EscrowContract.hl`, sha256
  `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65` — re-verified by my own
  `shasum -a 256` this session; equals artifact header `:6` and SOURCE.md:9. Corpus read and
  hashed only, never executed.
- **license:** BSD-3-Clause (round-1 verified against the repo's own LICENSE; unchanged —
  header `:7`, SOURCE.md:10). No GPL/AGPL concern (A8).
- **verdict: ACCEPT** — all four round-1 corrections (C-1..C-4) verified applied exactly; the
  diff against the round-1 bytes shows no other change; all six rubric classes pass on the
  revised artifact. The route still rejects the sanctioned locked `module/2` export-list form
  (reproduced, §4), so coverage is to be recorded **accepted-pending-route** (rubric §5; plan
  A6) — not plain `accepted`, since the parse is not clean.
- **a6_confirmed: true** — every locked-surface form the artifact uses is authority-sanctioned
  (w2-r1 §3 audit, unchanged body; the only body token that changed is the `in`→`out` mode
  keyword inside the same LD-D3-sanctioned directive, prescribed by C-1), and the parse failure
  is reproduced by me and logged in VERIFICATION.md:25-28 (§4). The locked fixture itself is
  rejected by the same route at 1:33 with the same error class (my own run, §6 check 4).
- **zero findings** in all six classes on the revised artifact.

---

## 1. Scope and method

One artifact, one fresh context, rubric `REVIEW-RUBRIC.md` six classes. Bias control (plan
§9): the translator's self-report was not requested; SOURCE.md/LIMITATIONS.md/VERIFICATION.md
were treated as controller-assembled claims and every testable claim re-derived against
primary evidence (the pinned source, the artifact, the ledger, the route, git history). The
sibling `.abas/.cabol/.karda/.pascard` cells are outside this dossier; companion-doc hunks
belonging to other cells were noted but not scored here.

## 2. Round-1 correction verification (procedure step 1)

Complete diff of the artifact between the round-1-reviewed bytes and the revised bytes —
`git diff 908fdbacc72c54f25a4438a6d71754546eabaf98 HEAD --
examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog`
(run by me; full output read): exactly four hunks, each mapping to one prescribed correction,
nothing else.

| correction | prescribed (w2-r1 §5) | revised artifact | verdict |
|---|---|---|---|
| **C-1 (F-1, class 2)** | `:- argument(treasury/1, 1, payment_key_hash, in).` → `out`; update header comment to cite the LD-D4 `allow/2` producer shape | `:178` now `:- argument(treasury/1, 1, payment_key_hash, out).`; header comment `:151-158` rewritten: "treasury/1 produces the deployment-fixed key for tx_signer/2: out and semidet (the LD-D4 allow(Tx, Key) :- beneficiary(Key), tx_signer(Tx, Key). producer call shape). The other constant facts stay declared in with no call sites." | ✓ applied exactly, incl. the optional-allowed retention of `in` on the four uncalled constant facts (C-1: "may stay as declared") |
| **C-2 (F-2, class 5)** | `% lane: w2-cu-0210-cardalog` → `% lane: w2-cu-210-cardalog` | `:11` now `% lane: w2-cu-210-cardalog` — equals ledger `"lane"` (coverage.jsonl:283) | ✓ applied exactly |
| **C-3 (F-3, class 5)** | `% date: 2026-09-24` → `% date: 2026-09-26` | `:10` now `% date: 2026-09-26` — equals SOURCE.md:12, VERIFICATION.md:3, ledger `"date"` | ✓ applied exactly |
| **C-4 (F-4, class 1)** | restate the parenthetical as "(the in-window left edge one tick looser, guard 1 one tick stricter, and the release fence one tick looser)" | `:73-74` now carries that sentence **verbatim**; the optional LIMITATIONS.md:48 self-contained restatement was also applied with the same correct per-fence directions (my diff of LIMITATIONS.md, §5) | ✓ applied exactly (plus the optional companion fix) |

The w2-r1 "Do NOT weaken" instruction (§5 tail) is respected: the diff touches no
locked-surface form, no clause, no carrier, no tag fact/dispatch, no spelled fence or signer,
no constant, and no net-relation record beyond C-4's direction fix. Header `:12`
`% reviewer: queued` is unchanged and remains correct per CLG-19(1) ("filled ONLY by the
controller … after ACCEPT; never self-fill" — cardalog.md:428-431); the round-2-queued
siblings (`.pascard:13`, `.cabol:12`) carry the same token, confirming the convention.

## 3. Six-class re-score on the revised artifact

**Class 1 — fidelity (blocking): PASS.** F-4 is corrected (§2, C-4 row): the open-lower-bound
±1 ms divergence is now disclosed with all three per-fence directions correct (upper-bound
guard 1 stricter; lower-bound in-window left edge and release fence looser — matching the
w2-r1 numeric verification I re-relied on and the sibling cabol section's same-polarity
record at LIMITATIONS.md:29). The body is byte-identical to the bytes whose guard-by-guard
map w2-r1 §4 verified in full (my diff shows no body hunk). Spot re-verification this
session: source hash equal (`446be0e8…`); source `:32` `#acae…34f5` ↔ artifact `:225`
`pkh('acae…34f5')`; source `:35` `#4811…aa24` ↔ `:226`; source `:38-39` 3 / 3_000_000 ↔
`:227-228`; source `:72` `1000*60*60*24*365` ↔ `:229` 31536000000 (arithmetic: 1000·60·60·24·365
= 31 536 000 000); source `:120` strict `now > datum.releaseDate` ↔ `:325` `From >
ReleaseDate`; source `:131` `now > datum.createdAt + oneYearTime` ↔ carried by
`recycle_after_one_year/2` (addition gap disclosed `:76-77`). Purpose preserved: all five
clause heads carry `spending_script(…)` (A9). No new deviation introduced.

**Class 2 — surface legality (blocking): PASS.** F-1 is corrected: `treasury/1` is now
declared `out` (`:178`), matching its sole call site `:348` where `TreasuryKey` is unbound
(my grep: `TreasuryKey` occurs only at `:348-349`, never in the `:333-345` head) — the LD-D4
producer shape, with the header comment now citing the correct authority. The four other
constant facts remain declared `in` with no call sites (my grep: each occurs only as
declaration + fact — `:226-229` facts; no `name(` call anywhere else), so no unbound-input
violation exists; C-1 explicitly left them as-is ("optional uniformity, not part of this
finding"). Forbidden-form sweep re-run by me on the revised bytes: no `->`, `;`, `!`, `once`,
`findall`, `forall`, `bagof`, `setof`, `not(`, `\+`, `assert`, `retract`, `call(` outside `%`
comments; no `=..` univ (my grep's only hits, `:251,:275`, are `>= ` integer comparisons —
pattern false positive, not the operator); no Mercury `pred … ::` declarations; q brackets
only in the locked `module/2` export list. Every other form stands on the w2-r1 §3 sanction
audit, which the diff leaves untouched.

**Class 3 — idiomaticity (quality): PASS.** Zero findings in w2-r1; the revise changed only
comments and one mode keyword. The rewritten `:151-158` comment block follows the LD-D4/FC05
idiom citations more precisely than before; naming, layout, head patterns, and carrier
framing are unchanged from the audited bytes.

**Class 4 — honesty (blocking): PASS.** The single inaccuracy found in round 1 (F-4
direction prose) is corrected in both the header and the self-contained LIMITATIONS.md:48
sentence. VERIFICATION.md is regenerated (":3 … (regenerated after W2 revise round 1)") with
command, exit 1, mechanical state `parse-rejected-route-prelock`, and a diagnostic I
reproduced byte-identically (§4) — no fake verification data. Header self-description
(tag indices, constant typing, carrier semantics, net-relation sentence) matches the body on
my re-read. LIMITATIONS.md exists and remains extensive (A10). No overstated fidelity claim.

**Class 5 — license/provenance (blocking): PASS.** F-2/F-3 corrected; my field-by-field
re-check of header `:1-12` against SOURCE.md, VERIFICATION.md:3, and coverage.jsonl:283:
unit-id ✓, corpus-row ✓, source-repo/commit/path/sha256 ✓ (sha re-verified equal), license
✓, purpose ✓, base-commit ✓ (ancestor of HEAD), date ✓ (`2026-09-26` everywhere), lane ✓
(`w2-cu-210-cardalog` = ledger), reviewer `queued` ✓ per CLG-19(1) (controller fills after
ACCEPT; the round-2-queued siblings carry the same token).

**Class 6 — parse evidence (blocking): PASS.** VERIFICATION.md cardalog section (:25-28)
records the command, exit 1, and diagnostic; I reproduced both byte-identically (§4). The
rejection stems solely from the sanctioned locked `module/2` export-list form (`:143:32`,
the `[`); the locked fixture itself is rejected by the same route at 1:33 with the same
error class (my own run). Every form is authority-sanctioned (class-2 audit). a6_confirmed
true → coverage recording: **accepted-pending-route** (rubric §5).

## 4. Parse reproduction (my own run, this session)

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog:143:32-143:32: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 and the ledger `diagnostic` (coverage.jsonl:283). Exit 1
= mechanical state `parse-rejected-route-prelock`. (`dune exec` not used; the ask names the
`_build` path and forbids builds.)

## 5. Companion-doc deltas (audited as claims; controller-owned)

`git diff 908fdbacc..HEAD -- LIMITATIONS.md VERIFICATION.md` (my run): LIMITATIONS.md cardalog
`:48` gained the self-contained correct per-fence sentence (C-4 optional — applied); the
pascard-section hunks belong to the sibling cell's own round-1 findings (outside this
dossier, noted only). VERIFICATION.md changed only the `:3` date annotation ("regenerated
after W2 revise round 1"); the cardalog command/exit/diagnostic block is unchanged and
reproduced by me. SOURCE.md is byte-identical to the round-1 bytes (sha256 `08ca3655…` equals
w2-r1 SHA256SUMS:9).

## 6. Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `7b083cc0e1…f69595` — equals dispatch value and ledger
   `artifact_sha256`. ✓
2. `git diff 908fdbacc..HEAD -- <artifact>` → exactly four hunks, C-1..C-4, nothing else. ✓
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical
   to VERIFICATION.md:28 / ledger. ✓ (§4)
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…:1:33-1:33: invalid character '['` — route rejects the locked fixture itself;
   the artifact's rejection is the sanctioned locked `module/2` form. ✓
5. `shasum -a 256` pinned corpus source → `446be0e8…ca01f65`, equal to header `:6` /
   SOURCE.md:9. ✓
6. `grep -n TreasuryKey <artifact>` → only `:348-349`; not in the `:333-345` head → producer
   call now matched by the `out` declaration. ✓
7. `grep -n '<name>(' <artifact>` for the five constant facts → four uncalled facts occur only
   as fact lines (`:226-229`); `treasury(` at `:225` (fact) and `:348` (call). ✓
8. Forbidden-form sweep (`->`, `;`, `!`, `once`, `findall`, `forall`, `bagof`, `setof`,
   `not(`, `\+`, `assert`, `retract`, `call(`, `=..`) → none outside `%` comments; `=..` hits
   are `>= ` comparisons (false positive). ✓
9. Read `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:283` (read-only): lane
   `w2-cu-210-cardalog`, date `2026-09-26`, parse_exit 1, diagnostic and artifact sha equal to
   my runs; review field records "REVISE (W2 round 1) — corrections applied; round-2 re-review
   queued". ✓
10. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git rev-parse HEAD` → `811403f23…`;
    `git status --porcelain -- <unit dir>` → empty. ✓
11. `git diff 908fdbacc..HEAD -- LIMITATIONS.md VERIFICATION.md` → cardalog `:48` C-4 fix;
    VERIFICATION `:3` regeneration note only (§5). ✓
12. Source spot-read (`:30-40,:70-72,:84-86,:118-120,:128-132`) → constants, fences, and
    signer lines match the artifact as tabulated in §3 class 1. ✓
13. Read CLG-19 (`sections/cardalog.md:426-431`) → reviewer-field `queued` is lane-correct;
    controller fills after ACCEPT. ✓
14. Sibling header convention check: `.pascard:13`, `.cabol:12` carry `reviewer: queued`
    (round-2 queue). ✓

## 7. What I did NOT check

- **Helios compiler internals** (enum index-by-declaration-order, TimeRange closed-finite
  reading, quotientInteger truncation): unchanged from w2-r1 §7 — the pinned package is not in
  the corpus snapshot; claims are standard Helios semantics, match the source text, and are
  disclosed by the lane; no acceptance decision of mine rests on them beyond the disclosures.
- **The other four language cells of this unit** (`.abas/.cabol/.karda/.pascard`): separate
  dossiers. I read only the shared SOURCE.md/LIMITATIONS.md/VERIFICATION.md cardalog sections
  (plus the cabol section's fence sentence as corroboration).
- **Any build**: `dune build`/`make` not run (ask forbids). The pre-built `_build` binary was
  used for checks 3-4 as the ask directs.
- **Corpus code execution**: none — read and hashed only (hard law).

## 8. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review
provider per the user's 2026-09-24 third substitution (CLAUDE.md); review executed 2026-09-26;
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 re-review round 2 (final;
campaign plan L-5). Reviewer is not the author lane (lane id `w2-cu-210-cardalog` per header
and ledger); no writes outside this dossier directory (REVIEW.md, SHA256SUMS).
