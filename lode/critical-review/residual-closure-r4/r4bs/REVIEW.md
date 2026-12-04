verdict: REVISE

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)

Scope reviewed: the LANE side of `a0cb5da33..HEAD` on `family/r4bs-res01`
(head `8be6edfc6`): commits `009a2e840` (byte views in the old
`locked_surface.ml`), `58bd09612` + `169bb5d67` (census note sharpening),
`d59de81ed` (report + 64-row dispositions), merge `6e733691a` (parents
`d59de81ed` + `a0cb5da33`, verified), port `f731d08c2`, report `8be6edfc6`.
Laws read: `work-orders/COMMON-LAWS.md`, `work-orders/WO-R4C-BS.md`,
`lanes/R4BS-REPORT.md`, `base-test-failures.txt`, HARNESS route table.

The ship is real and sound; the re-base is faithful; every gate claim I
re-ran reproduced exactly. The REVISE is for the census deliverable: the
64-row class census is materially incomplete under the lane's own stated
net, and that incompleteness leaves karda notes in-tree that the lane's
own shipping commit made stale — the exact stale-citation defect class
the lane itself corrected for cabol.

## Findings

1. **[HIGH] Census incompleteness — CU-053 missing entirely (all five
   language rows), plus CU-008 karda, CU-043 karda, CU-057 karda,
   CU-106 pascard.** The report claims "a targeted hand net over all
   8122 corpus bullets (byte-operation shapes: slice/concat/index/
   length/take/drop/ordering/int-to-bytes claims …) yields the class row
   set below — 64 rows" (`lanes/R4BS-REPORT.md:89-94`). An independent
   re-derivation with that net finds pure byte-op claims in rows absent
   from `lanes/R4BS-dispositions.json` (64 rows; CU-053/CU-008/CU-043/
   CU-057-karda/CU-106 have zero entries — verified by unit-id lookup):
   - `CU-053-…/LIMITATIONS.md:28` "no bytearray length operation on the
     locked surface" (pascard) and `:29` "no bytearray comparison form"
     (bytearray_lt ordering, pascard);
   - `CU-053-…/LIMITATIONS.md:66` "no byte-array length view on the
     locked surface" (karda); `:84` "no byte-length or byte-comparison
     relations" (cardalog); the adabasic section's BlacklistInit/Insert
     legs name `bytearray_lt ordering` and the `28-byte key-length
     check`; the cabol section records the key-length and covering-order
     legs as EXACT (capability present — the same shape that got CU-001
     cabol censused);
   - `CU-008-…/LIMITATIONS.md:70` "no sanctioned byte-length view on
     PubKeyHash" (karda);
   - `CU-043-…/LIMITATIONS.md:78` "byte-array ordering with no attested
     locked comparison" (karda — ordering, an in-class claim that stays
     a genuine gap under the shipped surface, but belongs in the census
     with a recorded posture);
   - `CU-057-fluidswaps/LIMITATIONS.md:61` "no bytearray-construction
     message framing" (karda) — CU-057's other four language rows ARE
     censused, so the encode-direction "named residual … in the
     dispositions" (`R4BS-REPORT.md:216-218`) is inconsistently applied
     within one unit;
   - `CU-106-…/LIMITATIONS.md:24` and `:42` — decimal
     `str(amount)+str(nonce)` message construction (int→bytes-adjacent
     encode + concat claims, pascard).
   Under the WO's DoD ("the census table; per-language shipped-vs-posture
   outcomes") this is a shortfall; none of the missed rows carries an
   exclusion reason anywhere in the report or dispositions. Fixable with
   census/disposition additions + note refreshes only; no code change.

2. **[MEDIUM] Two karda notes now stale BECAUSE of this lane's ship.**
   `CU-053-…/LIMITATIONS.md:66` and `CU-008-…/LIMITATIONS.md:70` assert
   no byte-length view exists on the locked karda surface; the lane
   shipped `bytes[`len(x)]` over exactly the sanctioned operand classes
   this wave (`src/karda/locked_check.ml:410-475`; my accept probe
   `bytes[`len(datum`asset_name)] >= 4` checks green through the real
   route, exit 0). CU-008's sentinel leg is datum-field-typed
   (PubKeyHash), i.e. the admissible byte-operand class, so its note is
   straightforwardly stale post-ship. The lane corrected precisely this
   stale-citation class for cabol (CU-063/CU-108/CU-153, report §1) but
   left its own class's karda instances — because the rows never entered
   the census (finding 1). Same fix vehicle as finding 1.

3. **[MEDIUM] Dispositions CU-095/CU-108 recorded-gap notes lead with a
   blocker the report itself proves stale at this base.** Both notes
   name "minting purpose with no combinator hosting (KRD-15(2)/KRD-03)"
   as the primary blocking form
   (`lanes/R4BS-dispositions.json`, CU-095/CU-108 entries). The minting
   combinator is LIVE at this base: register amendment at
   `lode/language-family/corpus-translation-2026-09-17/sections/karda.md:1113-1123`
   ("the K2 recorded-gap rows' hosting gap is closed"), and my probe
   `c:PlutusV3.mintingValidator[BankDatumV1.BankDatum; m]` checks green
   (exit 0, "ok:"). The report discloses the stale-notes class as a
   cross-lane finding (§6.2: "the rows' TRUE remaining blockers are the
   declared-module/shape requirements and the view classes") — so this
   is not hidden — but the lane's OWN apply-actionable note refreshes
   re-assert the stale form, and the controller would write it to the
   ledger. The success law requires the terminal note to name the exact
   blocking form; these two need re-derivation (the other blockers named
   in the same notes — per-input out_ref, redeemer access, module form —
   are the real ones).

4. **[LOW] Sharpening-count nit.** Report §1 says "17 class-row bullets
   sharpened in-repo"; the lane diff carries 18 `— R4BS sharpening`
   line-edits across 16 LIMITATIONS.md files (counted with
   `grep -c 'R4BS sharpening'` over the 16 changed files: CU-063 and
   CU-108 contribute 2 each). No substance impact.

5. **[LOW] Additive-law disclosure is not exhaustive for the
   bracket-reservation.** Report §6.6: the `bytes[…]` shape "previously
   refused at parse or check". True for the canonical spellings, but a
   policy naming a lambda parameter `bytes` could previously parse the
   generic bracket arm (`name[`key…]` depth views, e.g. the mint view
   arm in the pre-port parser — `git show 6e733691a:src/karda/locked_parse.ml`
   lines 121-180) over that name; post-ship those divert to
   `parse_byte_view` and refuse `KARD-E2801`. Zero corpus incidence (my
   770-row sweep: HOLD 770, IMPROVE 0, REGRESS 0), and the non-bracket
   shapes are unaffected (probe: `p:{[bytes;datum] … bytes`validity_from…}`
   still resolves through the old EKey path, refusing E2827 on the key,
   not on the name). A one-line register/report scoping note would close
   it; the KRD-30 draft's own text is already correctly scoped to the
   five-view `key(args)` shape.

6. **[LOW] ABA-37/PAS-27/CLG-29 amendment drafts carry no DO/DON'T
   examples** (COMMON-LAWS §"Style-guide register" asks for a minimal DO
   and a DON'T with each proposal; KRD-30 and CBL-42 have both). For pure
   gap-record amendments the examples are near-vacuous, but the law's
   letter is unmet; trivial to add.

## What passed (all run by me in this review, 2026-10-13)

- **Law compliance (dimension A).** Lane-side net diff
  (`git diff --name-status a0cb5da33 HEAD`) touches ONLY: 16 units'
  LIMITATIONS.md/VERIFICATION.md (docs of censused rows; provenance
  under lane-keyed `## R4BS provenance` headings — spot-read CU-063 and
  CU-108), `lanes/R4BS-REPORT.md`, `lanes/R4BS-dispositions.json`,
  `sweep-r4bs-rebase-merge.jsonl` (committed sweep artifacts are the
  campaign convention — tracked `sweep-r{1,2,3,4p1,4p2}-*.jsonl`
  exist), `src/karda/locked_{ast,check,emit,lib,parse}.ml`,
  `test/karda/dune` (purely additive registration; no existing test
  modified, no re-pins anywhere), new
  `test/karda/test_karda_byte_views_route.ml`. NO corpus artifact file
  touched (`git diff --name-only | grep -E '\.(cabol|pascard|abas|karda|clog|…)$'`
  → empty): accepted-row artifact bytes frozen. Corpus ledgers untouched
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` not in the
  diff). No commit trailers (`git log --format='%b' a0cb5da33..HEAD |
  grep -iE 'co-authored|signed-off|generated|assisted'` → no match).
  Never pushed: the worktree has NO remotes configured
  (`git remote -v` empty, no refs/remotes).
- **Fixture pins + routes.** `shasum -a 256 test/family/locked_fc01/
  family_vesting_claim.*`: cabol `8d249a7e6ba3f89254539fdb643c9450851f
  df458ae34a1efb48cd357ce84af5` (the LANDED pin), pascard `3a8ae2ce…`,
  abas `964b9604…`, karda `ad279f33…`, clog `a806be07…` — exactly the
  report §8 record. Five route exits via the installed binaries
  (`_build/install/default/bin/<lang> <parse|check> …`): cabol 0,
  pascard 0, adabasic 0, karda 0, cardalog 0.
- **Census seed re-derived exactly.** `git archive e582c2e00 … | tar -x`
  + `python3 scripts/test/family/gap_census.py --corpus-root …` →
  `bytestring-ops 15  2  1  6  2  4` — the report's §2 seed claim,
  number for number. (Note: at HEAD the same tool reads 28 because the
  lane's sharpening prose itself matches the patterns; the report
  records the branch-point figure, which is the honest baseline.)
  Membership sample: 62/64 censused rows carry a byte-op bullet in
  their unit's LIMITATIONS section for that language under my net; the
  remaining 2 (CU-021.abas, CU-057.abas) are byte-equality framed and
  in-class under the wider equality operand reading.
- **Dispositions contract.** `R4BS-dispositions.json` parses (JSON
  array, the sibling-lane format — A1/C1/… use the same), 64 rows, keys
  exactly `{unit_id, artifact, disposition, note, provenance}`; 55
  accepted + 9 recorded-gap; per-language 13/15/12/14/10 as the §2
  table claims; every artifact path exists; dispositions match
  `coverage.jsonl` states with ZERO mismatches — no unauthorized flips,
  so no route evidence was required. The 9 recorded-gap notes each name
  blockers + unblocking stages (modulo finding 3's staleness).
- **Value-level suite re-run.** `DUNE_CACHE=enabled direnv exec . dune
  exec test/karda/test_karda_byte_views_route.exe` →
  `Ran: 18 tests in: 0.14 seconds. OK` (exit 0) — the endianness pin,
  clamp corners, fail-closed `at(_, 99)`, and located-diagnostic pins
  all executed green.
- **Karda directory, forced.** `DUNE_CACHE=enabled direnv exec . dune
  test -j 1 --force test/karda/` → exit 0, 86 `Ran:` blocks, zero
  `FAILED` lines (the report's 81 was the pre-rebase tree; the re-based
  tree adds the landing's suites — direction consistent).
- **Shipped-surface probes (karda — the only shipping language),
  through the real public route.** Accept:
  `/tmp/r4bs_probe_accept2.karda` exercising all five views, nested
  concat-of-slices, bytewise `=`, and slice→`tx`signatories`
  membership → `ok:` exit 0. Located refusals (each exit 1, exact code
  + line): `KARD-E2833 line 3, column 23-line 3, column 64: a byte
  view's index/length argument is an Integer width; argument 2 of
  bytes[`at(…)] is PosixTime …` (my PosixTime-index probe);
  `KARD-E2801 … unknown byte view bytes[`nosuch…]` (unknown key);
  `KARD-E2823 … byte arrays have no locked ordering comparison`
  (ordering over computed bytes); `KARD-E2821 … unknown name `bytes``
  (bare name). Quoted-string operand `bytes[`int("abcd")] = 1633837924`
  checks green in isolation.
- **Re-base fidelity (dimension C).** Merge `6e733691a` parents
  verified (`git log -1 --format='%P'` → `d59de81ed… a0cb5da33…`);
  its `src/karda` is byte-identical to the landing's
  (`git diff 6e733691a a0cb5da33 -- src/karda/` → empty: the landing's
  Locked_* module split taken wholesale, upstream intent preserved);
  the lane-side net diff has NO deletions — nothing of the landing was
  reverted. The lane's feature is present at HEAD in the new modules;
  diffing the port against the lane's original `009a2e840`
  implementation shows the parse-block message strings byte-identical
  and the checker case changed only by the M4 `check_expr` parameter
  list (`~lambdas ~scope ~stack ~prefix ~statbl`) plus comments — the
  report's "arities, messages byte-identical / KARD-E2833 unchanged"
  claim verified. `test_karda_byte_views_route.ml` has a single-commit
  history (`009a2e840`) — it really did pass unmodified on the new
  surface, and I re-ran it there. The dated RE-BASE section (§8)
  documents the one text conflict and the gates re-run on the MERGED
  tree, with the 5 non-reproducing base signatures recorded as
  absences (adabasic-installed-api ×3, pascard-pc03, reg-c07:15 — the
  upstream-fixed/TMPDIR classes the review brief names as PASS on
  absence) and the 51 driver-d2/d3 signatures one-rerun discriminated.
- **Gates I re-ran on the merged tree.** `DUNE_CACHE=enabled direnv
  exec . dune build -j 1` → exit 0. `python3 scripts/test/family/
  route_sweep.py --langs karda` → `karda HOLD 154 IMPROVE 0 REGRESS 0`,
  exit 0; full sweep `--out /tmp/r4bs-rev-sweep-all.jsonl` →
  `770 rows HOLD 770 IMPROVE 0 REGRESS 0`, exit 0, and the committed
  `sweep-r4bs-rebase-merge.jsonl` matches my fresh run row-for-row
  (artifact, language, verdict). Base-record discrimination re-runs:
  `test/family_driver/test_driver_d2.exe` solo → `Ran: 50 tests in:
  9.63 seconds. OK` (the contention class is green solo, confirming
  the report's discrimination); `test/reg_C07_lexer_columns.exe` solo →
  `FAILED: Cases: 17 … Failures: 1` with the EXACT recorded signature
  `Error: reg-c07-lexer-columns:15:FIX3: preprocessed PARSE-038 points
  at OCCURS.` — the 18-record comparison is intact.
- **Not run by me:** the whole-workspace forced failure-set gate
  (`dune test -j 1 --force`, ~436 executors). The ask required "build +
  one language sweep" (both done, plus the karda directory forced and
  the two solo discriminations above); the report's own full-gate run
  at §8 is recorded evidence I did not replicate.
- **Report/register (dimension D).** Substrate claims verified:
  FUNCTION SLICE-BYTES/APPEND-BYTES/LT-BYTES(:1511)/LE-BYTES/
  INDEX-BYTES/INTEGER-TO-BYTES/BYTES-TO-INTEGER all present in
  `src/cps/transform_expr.ml` (current-tree lines 1495-1584; the §2
  `1339-1440` range is correct at the branch point e582c2e00 — checked
  via `git show e582c2e00:…`); `cd0eadb06` is dated 2026-06-15
  ("Align bytes function aliases"); CU-043's accepted artifact really
  uses `FUNCTION LT-BYTES` (CU-043….cabol:765). REGISTER PROPOSAL
  present with THIS lane's drafted numbers and content: **KRD-30**
  (karda byte views — full rule + DO/DON'T), **CBL-42** (cabol
  FUNCTION-catalogue documentation amendment + DO/DON'T), **ABA-37**
  (adabasic ABA-20 byte-ops row amendment), **PAS-27** (pascard
  PAS-15(11) byte-op class amendment), **CLG-29** (cardalog CLG-15
  byte-op class amendment) — the controller owns final numbers in the
  cross-lane race. Honesty posture: §6's admissions (no byte literal,
  no encode direction, the cache-masked first run, the reg-c07
  fresh-TMPDIR drift, the cross-lane stale "no combinator" notes) are
  all true and scoped; nothing hidden rose to REJECT grade.

## Verdict rationale

The engineering core — additive parser reservation, checker typing,
emit over the shared CPS primops, an 18-case value-level suite with
located diagnostics, a faithful two-sided re-base, frozen artifacts,
intact pins, green re-run gates — is exactly what the work order
demands and every claim I tested held. The census deliverable is the
weak leg: the 64-row set is not closed under the lane's own membership
rule (finding 1), which directly causes stale post-ship notes the lane
was chartered to sharpen (finding 2) and bleeds a disclosed-stale
blocker into two apply-actionable dispositions notes (finding 3). All
of it is repairable in one revise round with census/disposition and
note edits — no code, no gates. REVISE.

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)
