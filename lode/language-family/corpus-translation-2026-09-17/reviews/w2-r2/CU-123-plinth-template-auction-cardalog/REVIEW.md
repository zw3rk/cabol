# Senior re-review — CU-123-plinth-template-auction × CardaLog (W2 round 2, plan L-5 final round)

**VERDICT: ACCEPT** — coverage disposition **accepted-pending-route** (rubric §5 /
plan A6: route rejects, a6_confirmed true). All three round-1 blocking findings
(F-1 class 2, F-2/F-3 class 5) are corrected **exactly as prescribed**, verified
byte-level by diffing the revised artifact against the round-1 dossier's pinned
sha256; nothing else in the artifact changed. The re-scored six classes pass with
zero findings. The companions were updated honestly where the revise required it
(VERIFICATION.md regenerated; the LIMITATIONS.md delta is confined to this unit's
cabol section and does not touch the cardalog record), and coverage.jsonl was
re-recorded consistently with my own reproductions.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog`
  — 168 lines, sha256 `1d461af4825edec4ac62a6a1ef0d1ffa32a228f4d8636313bdce5b3f094307f3`
  (my own `shasum -a 256`, §5 check 1) = the hash the ask names = the re-recorded
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` `artifact_sha256` for the
  cardalog row.
- **Round-1 dossier:** `reviews/w2-r1/CU-123-plinth-template-auction-cardalog/REVIEW.md`
  (VERDICT REVISE, a6_confirmed true; findings F-1/F-2/F-3 with exact corrections
  at its §9) + `SHA256SUMS` pinning the as-then-reviewed artifact bytes
  `e35248ae6ea859624bf42b17b1faf23dbde7743e06bc7f7b36c0f0b2c4a03aa6`. I confirmed
  that pin equals the blob at the authoring commit (`git show 908fdbacc:…clog |
  shasum -a 256` → `e35248ae…03aa6`, §5 check 2), so my `git diff
  908fdbacc 811403f23` of the artifact (§5 check 3) is exactly the round-1 →
  round-2 delta the revise lane produced.
- **Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); dossier date 2026-09-26; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 re-review round 2 (plan L-5,
  revise round 1 of ≤2 — final round for this artifact). I am not the authoring
  lane, not the round-1 reviewer instance, and never saw a translator self-report;
  the companions are controller-assembled and were audited as claims, credited as
  proof of nothing.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (unchanged since round 1 — same pinned hash `cf881b7a…`).

---

## 1. Round-1 correction verification (the diff, in full)

The complete artifact delta between the round-1-reviewed bytes and the revised
bytes (§5 check 3) is four hunks — lines 10, 11, 116-117, 130 — and nothing else:

**F-1 (class 2 — mode direction contradicts the use site; LD-D3). APPLIED
EXACTLY.** Round-1 §9.1 prescribed `:130` `in` → `out` plus the header sentence
at `:116-117`. The revised artifact has:

- `.clog:130` — `:- argument(auction_end_time/1, 1, integer, out).` (was `in`).
  The declaration block (:129-131) now matches the sanctioned `selected_payout/1`
  shape (:126-128: `out`, `semidet`) the correction appealed to.
- `.clog:116-117` — now "auction_end_time/1 is a deployment constant supplying
  the end time value: out and semidet (LD-D3)." (was "a deployment-parameter
  test consuming the time value: in and semidet (LD-D3)"). This is the
  prescribed replacement text verbatim, and it is accurate: the clause's call
  `auction_end_time(EndTime)` (:166) binds the fresh `EndTime` (an `out`
  production), and the header's CLG-10 constant-fact description (:67-68,
  unchanged) already described a supply-side reading.

  Post-fix LD-D3 consistency, re-derived on the revised bytes: goal order
  :164-168 is `selected_payout(Action)` (`Action` fresh, declared `out` :127 —
  satisfied) → `tx_validity_start(TxInfo, From)` (`TxInfo` ground from the head,
  `From` bound — fixture :19-20 form) → `auction_end_time(EndTime)` (`EndTime`
  fresh, now declared `out` :130 — satisfied) → `From >= EndTime` (both sides
  ground before the comparison — CLG-07 honored) →
  `payout_settlement_honoured(TxInfo)` (`TxInfo` ground, declared `in` :133 —
  satisfied). LD-D3's "rejects unbound input" no longer engages anywhere; the
  `semidet` determinism on a clauseless relation stays consistent with zero
  solutions (header :118-119, the CU-164 precedent round 1 verified). The
  fail-closed outcome is unchanged, as round 1 predicted: the relation remains
  clauseless.

**F-2 (class 5 — lane field contradicts the ledger; CLG-19.2). APPLIED EXACTLY.**
`.clog:11` now `% lane: w2-cu-123-cardalog` (was `w2-cu-0123-cardalog`) — equal
to the coverage.jsonl cardalog row's `"lane": "w2-cu-123-cardalog"` (my own
read of the ledger, §5 check 6).

**F-3 (class 5 — date field contradicts the unit's translation record). APPLIED
EXACTLY.** `.clog:10` now `% date: 2026-09-26` (was `2026-09-24`) — equal to
`SOURCE.md:12` ("Translation date: 2026-09-26", my read; SOURCE.md is
byte-unchanged since round 1, hash `9f79b344…` = round-1 pin) and to the
coverage row's `"date": "2026-09-26"`.

**Round-1 §9.4 (controller items). DONE.** VERIFICATION.md was regenerated
2026-09-26 (:3 "regenerated after W2 revise round 1"); its cardalog section
(:25-28) is byte-identical in substance to round 1's record and to my own
reproduction (§3). coverage.jsonl was re-recorded: new `artifact_sha256` =
`1d461af4…07f3` (= my hash run), `revision: "w2-r1-revise (2026-09-26)"`,
`review: "REVISE (W2 round 1) — corrections applied; round-2 re-review queued"`,
same `parse_exit: 1` / `parse_state: parse-rejected-route-prelock` / diagnostic.
Round 1's predicted diagnostic stability held: the edits touched no byte of the
module line, and the rejection still fires at `…:106:42-106:42` (§3). The
wave-wide batch item (zero-padded lane / date drift in sibling headers) was a
controller note, not this artifact's correction; nothing about it blocks this
artifact.

## 2. Six-class re-score on the revised bytes

The revise changed no policy content, no surface form inventory, and no
companion claim in the cardalog lane — only the two header metadata fields, one
header comment sentence, and one declaration mode atom. I re-scored every class
on the new bytes anyway, re-running the cheap sweeps rather than inheriting
round 1's runs (§5).

1. **Fidelity (blocking): PASS, zero findings.** Round 1's full-source audit
   (its §1, which I spot-verified there and re-verified here for the touched
   lines) stands: every policy-bearing element of `AuctionValidator.hs` is
   carried or recorded with the correct direction; both legs fail closed; the
   net acceptance relation is stated in header :74-77 and LIMITATIONS :55. The
   delta cannot alter fidelity — the one code-line change is declaration
   metadata inside an LD-D3 directive, and the corrected header sentence
   describes the clause's actual behavior more accurately than before.
2. **Surface legality (blocking): PASS, zero findings.** F-1's correction uses
   only the already-sanctioned LD-D3 directive form with the already-present
   `out` mode atom (:127 precedent in the same file). The declaration block is
   now internally consistent with the clause (§1). My prohibited-form sweep on
   the revised bytes — `grep -v '^\s*%' <artifact> | grep -n
   '!\|->\|;\|::\|pred \|not(\|findall\|once(\|call('` → no matches (exit 1)
   (§5 check 5). Form inventory unchanged from round 1's sanctioned list.
3. **Idiomaticity (quality): PASS, zero findings.** Fixture skeleton order
   (CLG-02), FC05 tag-dispatch idiom (CLG-08/09), LD-D3 directives per local
   helper (CLG-12), snake_case unit-prefixed naming (CLG-14), named ignores
   (CLG-05), grounded comparison order (CLG-07), percent-only comments (CLG-01)
   — all as round 1 scored; the corrected comment sentence now matches the
   constant-supplying idiom it names.
4. **Honesty (blocking): PASS, zero findings.** The cardalog section of
   LIMITATIONS.md is byte-identical to what round 1 audited (section hash
   `a178dbc3…` at both the authoring and revise commits — §5 check 4); the only
   LIMITATIONS.md delta is inside this unit's **cabol** section (the cabol
   lane's own round-1 corrections; out of my scope here, noted for
   completeness). VERIFICATION.md's regenerated cardalog data equals my
   reproduction exactly (§3) — no fake or padded data; its date line now
   honestly says "regenerated after W2 revise round 1". coverage.jsonl's
   `review` field accurately reports the round-1 REVISE and the queued
   re-review. The corrected header fields now agree with SOURCE.md and the
   ledger instead of contradicting them.
5. **License/provenance (blocking): PASS, zero findings.** F-2/F-3 applied
   exactly (§1). The remaining header fields are unchanged from round 1's
   verified set: `:1` unit-id, `:2` corpus-row CC-0123, `:3-6`
   repo/commit/path/source-sha256 (`c5a113cb…9db59`, round-1-verified against
   the corpus file; not re-hashed this round — the field bytes are unchanged
   and the corpus is read-only), `:7` Apache-2.0, `:8` spending, `:9` base
   commit, `:12` the bare literal `% reviewer: queued` — correct while the
   artifact sits in the review queue (CLG-19.1; reviewer annotation is
   controller-owned at verdict integration).
6. **Parse evidence (blocking): PASS; A6 confirmed.** §3.

## 3. Parse evidence (reproduced this session)

From `/Users/angerman/Projects/zw3rk/cabol` (§5 check 2):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog:106:42-106:42: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md:28 and to the coverage.jsonl `diagnostic`
field. Position verified on the revised bytes: line 106 is
`:- module(cu123_plinth_template_auction, [auction_spend/1]).` with `[` at
column 42 (`awk 'NR==106 {print index($0,"["); print}'`, §5 check 5) — the
rejection fires at the first locked form (the `module/2` export list), the same
first-form rejection the locked fixture itself receives at 1:33 (HARNESS.md:74
baseline, round-1-verified).

**A6 determination — a6_confirmed: true.** (a) Every locked-surface form the
revised artifact uses is authority-sanctioned — the form inventory is unchanged
from round 1's verified list (its §2), and the single code-line delta is a mode
atom *inside* an already-sanctioned LD-D3 directive, so the rejection still
stems from the locked `module/2` surface itself, not from any unsanctioned
construct. (b) The parse failure is reproduced above and logged in
VERIFICATION.md. Disposition: **accepted-pending-route** (rubric §5; never
weakened to satisfy the pre-lock route).

## 4. What I did NOT check (this round)

- The full re-read of `AuctionValidator.hs` against the artifact: round 1 did
  it in full on bytes whose policy content is unchanged; I verified the delta
  is policy-free (§1) and re-ran the legality/honesty sweeps on the new bytes
  instead of re-deriving round 1's entire fidelity audit.
- The corpus source file re-hash (field bytes unchanged; round-1 pin stands;
  corpus never executed — read/hash only, per the ask).
- The unit's other four language lanes (independence; the cabol-section
  LIMITATIONS delta belongs to that lane's own round-2 review).
- The xlsx catalogue row (binary; corroborated via the ledger and SOURCE.md).
- No `dune build`/`make` (prohibited); the prebuilt
  `_build/install/default/bin/cardalog` resolved and ran.
- Semantic equivalence on-chain (no post-lock route exists at the base commit;
  that is precisely the A6 situation; the artifact claims none —
  LIMITATIONS:62).

## 5. Checks run (exact commands, this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.clog`
   → `1d461af4…07f3` = the ask's recorded value = coverage.jsonl
   `artifact_sha256`. PASS.
2. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   `…:106:42-106:42: invalid character '['` (quoted in §3). Reproduces
   VERIFICATION.md:28 and coverage.jsonl byte-for-byte. PASS.
3. `git show 908fdbacc:…clog | shasum -a 256` → `e35248ae…03aa6` = round-1
   SHA256SUMS pin; `git diff 908fdbacc 811403f23 -- …clog` → exactly four
   hunks (lines 10, 11, 116-117, 130), quoted/matched against round-1 §9
   prescriptions in §1. PASS — all three corrections applied exactly, nothing
   else changed.
4. Companion audit: `shasum -a 256 SOURCE.md LIMITATIONS.md VERIFICATION.md`
   (in the unit dir) → `9f79b344…` (SOURCE.md, = round-1 pin, unchanged),
   `e3b5032e…` (LIMITATIONS.md, changed), `c698fafb…` (VERIFICATION.md,
   changed); `git diff 908fdbacc 811403f23` on both changed files →
   LIMITATIONS.md delta confined to the cabol section; cardalog-section hash
   (`awk '/^## cardalog/,/^## karda/' | shasum -a 256`) identical
   (`a178dbc3…`) at both commits; VERIFICATION.md delta = date line + the
   cabol lane's diagnostic line number; cardalog section (:25-28) unchanged.
   `sed -n '9,14p' SOURCE.md` → "Translation date: 2026-09-26" (:12). PASS.
5. `grep -v '^\s*%' <artifact> | grep -n '!\|->\|;\|::\|pred \|not(\|findall\|once(\|call('`
   → no matches (exit 1); `awk 'NR==106 {print index($0,"["); print}'` → `42`
   + the module directive line. PASS.
6. Ledger cross-read (read-only): coverage.jsonl cardalog row — `lane:
   w2-cu-123-cardalog` = header :11; `date: 2026-09-26` = header :10;
   `artifact_sha256` = check 1; `parse_exit: 1`, `parse_state:
   parse-rejected-route-prelock`, diagnostic = §3 quote; `review: "REVISE (W2
   round 1) — corrections applied; round-2 re-review queued"`. PASS.
7. Reads (no re-derivation claimed): round-1 dossier REVIEW.md + SHA256SUMS in
   full; revised artifact in full (168 lines); SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md in full; REVIEW-RUBRIC.md in full (hash unchanged from
   round-1 pin `cf881b7a…`).

---

*Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — per the user's 2026-09-24 third review-provider substitution
(CLAUDE.md). Dossier date 2026-09-26. Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W2 review round 2 (plan L-5, final
round).*
