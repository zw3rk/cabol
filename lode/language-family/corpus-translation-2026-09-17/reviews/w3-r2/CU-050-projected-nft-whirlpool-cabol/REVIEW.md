# REVIEW — CU-050-projected-nft-whirlpool x cabol (W3 round 2 / FINAL, campaign plan T-21/L-5)

**VERDICT: REVISE** — one blocking finding (F-1, class 2 surface legality):
the revise lane's banner edits put the full-line comment indicator `*` at
**column 8** on **15 lines** (artifact 146-153, 180-183, 190-192), where
every authority — style guide CBL-02/CBL-23, the Phase 8 LD-C1 acceptance
rule, LOCK, the FC00-FC07 set, and the entire accepted corpus — puts it at
**column 7** exclusively. Mechanically the lines are consumed as comments by
the base-pin lexer's lenient "star before column 20" heuristic (my parse run's
first diagnostic is at :273, past all 15), but the ask's A6 law says judge A3
by sanction, not by route acceptance — and LD-C1 explicitly names that very
heuristic for replacement ("A fixed-form comment has `*` in column 7"), so
post-CABOL-SURFACE-R1 the artifact would still fail with a format error
unrelated to the pending route gap. **a6_confirmed: false** (the parse
rejection itself is reproduced and logged by me and every locked-surface
form proper — tagged LINKAGE, typed USAGEs, probe CALLs, VALIDATE forms — is
sanctioned; the conjunction fails on the unsanctioned comment-indicator
form). All round-1 corrections were verified applied **exactly** in
substance (see §1); the DATA/PROCEDURE divisions are byte-unchanged from the
round-1-reviewed artifact (git diff, §3 check 4); fidelity, honesty,
license/provenance and parse evidence all PASS afresh. The single defect is
a one-space-per-line layout slip introduced by the revision itself — trivial
to correct, but not sanctionable at the final gate, and accepting the
campaign's sole col-8-star artifact would create deviant precedent against
an explicit authority rule. Per L-5 this second revise round is terminal and
escalates to the controller — it does not loop again. NOT REJECT: the
evidence is honest, the corrections were applied in substance, and the new
defect is a mechanical formatting slip, not fabrication or dishonesty.

Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
direction after the Kimi allowance was exhausted (fourth substitution,
CLAUDE.md). Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2 (FINAL).
Independence: the translator's and reviser's self-reports are not in the
repo and were not requested or reconstructed; SOURCE.md/LIMITATIONS.md are
controller-assembled and were audited claim-by-claim against reality — none
credited as proof.

## 0. Objects under review (hashes verified this session, see SHA256SUMS)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol`
  — `shasum -a 256` → `731529867b8ee3265a371b0508a79395b685ada10b7840839e107129555a7e17`
  (= the ask's pin; the round-1 pin `e4a3368a…` is superseded by the
  revision, whose full extent I diffed — §3 check 4). Read in full
  (597 lines). Working tree clean for the unit dir
  (`git status --porcelain` — empty).
- Source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`
  — `shasum -a 256` → `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
  (= expected). Read IN FULL (436 lines). Never executed; corpus tree
  untouched.
- Companions audited (not credited as proof): unit `SOURCE.md`,
  `LIMITATIONS.md`, `VERIFICATION.md` (hashes in SHA256SUMS).
- Corpus row re-verified: `…/catalogue/tables/contract_catalogue.csv:51`
  (CC-0050, Aiken, Projected NFT Whirlpool, "Minting + spending", NFT /
  interoperability). License verified at the pin: `…/53f8840c2535/LICENSE`
  lines 1-2 = "MIT License / Copyright (c) 2023-Present dcSpark".
- Authorities: style guide `sections/cabol.md` (read in full, CBL-01..30);
  LOCK `test/family/locked_fc01/family_vesting_claim.cabol` read in full +
  sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  (= guide pin); Phase 8 HTML sha256
  `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (=
  pin) + `phase8-action-ledger.json` LD-C1 action read in full; FC03/FC05
  refs spot-checked. Probe/lexer/grammar semantics verified **at the base
  pin** via `git show 2c2700dcc:<file>` (what the artifact cites).
- `git merge-base --is-ancestor 2c2700dcc HEAD` → yes.

## 1. Round-1 corrections — verified on the current bytes

Round-1 dossier: `reviews/w3-r1/CU-050-projected-nft-whirlpool-cabol/REVIEW.md`
(REVISE; F-1 blocking + O-1/O-2/O-3 non-blocking). Verified per finding:

1. **F-1 correction 1 — LIMITATIONS cabol entry for the full-withdraw
   address leg: applied-exactly.** `LIMITATIONS.md:19` now reads "Full-withdraw
   address leg (357) is payment-credential-only on this surface: the read
   probe matches the script hash and no stake-credential probe exists
   (CBL-25), so outputs at this script's payment credential with a stake
   credential differing from the input address's pass where the source's
   whole-Address equality rejects (fail-open on that component)" — the
   prescribed content point for point (diff-verified: the line is new in
   `git diff 026e09730 HEAD -- …/LIMITATIONS.md`). I re-verified the factual
   basis at the base pin: `transform_v3_helpers.ml`
   `bounded_read_output_datum_field_lookup` (≈:4558+) navigates each output's
   address to its credential, tests ScriptCredential, extracts the credential
   hash and compares `PEqualsData(actual_hash, hash_var)` — the address's
   stake component is never read.
2. **F-1 correction 2 — banner net-relation reclassification: applied-exactly
   (in substance), with the new-indent defect recorded as F-1 below.** The
   weaker list now includes "on the stake-credential half of the full-withdraw
   address leg" (artifact :180-182) and the exact list now reads "exact on …
   the payment-credential half of the full-withdraw address leg and on the
   ADA leg" (artifact :190-192) — the exact suggested phrasing. The
   expressibility basis also already carried the leg (artifact :101-102,
   pre-existing per the diff).
3. **F-1 correction 3 — output-datum root Constr tag unpinned:
   applied-exactly (in substance), same indent caveat.** `LIMITATIONS.md:14`
   and banner :146-153 now state "the output datum's root Constr tag
   (State = Constr 0) is unpinned — the read probe extracts fields without a
   root-tag check, so the tag-0 pin exists only on the input-side boundary
   decode (WHIRLPOOL-DATUM USAGE DATA TAG 0)". I re-verified in the base-pin
   probe code: the only tag tested on the datum path is the OutputDatum
   Inline wrapper (Constr 2, `datum_tag == two_int`); the inner datum's
   fields are walked without a root-tag check.
4. **O-1 — "one tick late" → "one tick early": applied-exactly.** Artifact
   :117 and `LIMITATIONS.md:20` both now say "early" (diff-verified; the
   direction now matches the `bound_effective_endpoint` semantics I verified
   at the pin: closed t → t, strict lower → t+1, strict upper → t-1).
5. **O-2 — pascard false "source does not compile as-is" claim:
   applied-exactly.** The false bullet and lane-uncertainty sentence are gone;
   `LIMITATIONS.md:43` now records "`expect ScriptCredential(policy) = payc`
   (hololocker.ak:137) … binds `policy` … the pinned source has no
   unbound-`policy` defect (W3 r1 correction: an earlier revision of this
   record wrongly claimed the pinned source does not compile as-is)" — I
   confirmed against my full source read that :137 is the same expect-binding
   mechanism as :88/:121/:166/:193. (The pascard section is not mine to
   score; recorded here only as a round-1 correction applied.)
6. **O-3 — CU-016 "accepted" mis-citation: applied-exactly.**
   `LIMITATIONS.md:26` now cites "accepted W1/W2 artifacts do
   (CU-040/CU-021/CU-007 comment-area precedent)" — CU-016 no longer cited
   as accepted; the convention itself is precedent-backed (measured, §3
   check 6).

## 2. Fresh six-class scoring

### Class 1 — Fidelity: PASS

Full re-trace of `hololocker.ak` spend against the current bytes (the
DATA/PROCEDURE divisions are byte-unchanged from round 1 — §3 check 4 — but
I re-derived the trace independently from my own full source read):

- `minimum_lock_time = 300000` (:75) → `WS-MIN-LOCK … VALUE 300000` (:228),
  `ADD WS-MIN-LOCK TO WS-EXPECTED-FHL` (:502-503) ✓.
- `ada_policy`/`ada_token_name` = "" (:77-79) → `WS-ADA-POL/NAME PIC X(1)
  VALUE x""` (:217-218) ✓.
- `Spend(own_out_ref)` (:88) → SPENDING-INFO TAG 1 boundary (:297) ✓.
- own-input find (:99-100) → census == 1 (:338-342), strengthening disclosed
  (LIMITATIONS :16) ✓.
- PKH owner (:113-116) → `data-constr-field-bytes` + `VALIDATE SIGNATURE OF
  WS-OWNER-PKH USING TX-INFO OF SCRIPT-CONTEXT` (:391-394; LOCK:48-49 form;
  WS-operand precedent CU-007…cabol:231) ✓.
- NFT owner (:119-131) → redeemer Some-ness tag 0 (:405-410) +
  `value-spent-of-asset == 1` (:411-416); per-input→total proxy disclosed
  (LIMITATIONS :15) ✓.
- Receipt owner (:134-157) → burn == -1 via `WS-NEG-ONE` (:422-431);
  Locked rotation Some + mint == +1 + next owner (:432-452, :531-545);
  Unlocking keeps owner, other status tags rejected (:453-460);
  `ScriptCredential(policy)=payc` (:137) restated as the `WS-OWN-HASH`
  disclosed placeholder + census (LIMITATIONS :24; CBL-30(3)) ✓.
- Locked branch (:163-187) → `tx-valid-to` (:501), FHL = upper + 300000
  (:502-503), partial flag fail-closed (:508-511, LIMITATIONS :11),
  Unlocking-output datum pins: status tag 1 (:518-526), owner preserved /
  new receipt (:527-553), out_ref == SPENDING-INFO (:554-573), FHL
  (:576-581) ✓ — all matching the source's constructed datum (:169-176);
  find_outputs_offset proxy + first-position strengthening disclosed
  (LIMITATIONS :17) ✓.
- Unlocking claim (:189-196) → `for_how_long <= tx-valid-from`
  (:487-492) ✓; infinite-bound probe error = expect Finite, disclosed
  (LIMITATIONS :20; verified at the pin: the NegInf/PosInf navigation errors
  at runtime) ✓.
- Redeem decode (:59-64) → tag 0 + fields 0/1/2, Bool/Option encodings
  checked (:351-366) ✓. Datum presence ≡ `IS NOT OMITTED` (:322-331;
  LOCK:47-54 shape) ✓.
- Full-withdraw leg (:327-358): ADA `in <= out` (:352-353) → `WS-IN-ADA >
  WS-OUT-ADA` reject (:587-595); pooling disclosed weaker (LIMITATIONS :18);
  native-token conservation (:355) recorded gap (:12); dict-shape patterns
  (:336-348) recorded gap (:13); address equality (:357) now correctly
  disclosed payment-credential-half-exact / stake-half-fail-open
  (LIMITATIONS :19) — the round-1 F-1 hole is closed.
- Purpose: dual-purpose source; spending rendered, minting arm (:203-247)
  dropped with the boundary-decode consequence recorded (banner :43-62;
  LIMITATIONS :9-10) — the honest-recording case the rubric accepts.
  Header purpose token `spending+minting` (:8; SOURCE.md :20) ✓.

No missing, altered or inverted policy leg without a limitations entry.

### Class 2 — Surface legality: ONE blocking finding (F-1 below)

Everything else passes, re-verified on current bytes:

- LINKAGE byte-identical to LOCK where LOCK speaks (`cat -A` compare):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:273) = LOCK:10; `02 TX-INFO …
  TAG 0` (:274) = LOCK:11; the 7 FILLERs + `TIME-RANGE USAGE
  POSIX-TIME-RANGE` + SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC` (:275-285) = LOCK:12-22 modulo `*>` tail text (LOCK itself uses
  `*>` tails); `02 REDEEMER USAGE DATA.` (:295) = LOCK:31; SPENDING-INFO
  TAG 1 / SPENDING-REF TAG 0 / TX-ID PIC X(32) USAGE BYTE-STRING /
  TX-INDEX USAGE INTEGER (:297-300) = LOCK:34-37; `WHIRLPOOL-DATUM USAGE
  DATA TAG 0 OPTIONAL` (:306) = LOCK:40 form.
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE (grep: only the banner's
  explanation of its absence, :45) — correct per CBL-04/LD-C3; purpose in
  the banner (:8) ✓. No FC04 minting forms, no `MINTING-POLICY-OF`, no
  `Context.Tx.*` (grep clean) — the mint policy is banner-recorded text
  only, the sanctioned disposition.
- All 13 probe CALL names present in the base-pin dispatch table
  (`git show 2c2700dcc:src/cps/transform.ml`, table :3566-3601):
  `count-tx-inputs-at-script`, `data-constr-tag`,
  `data-constr-field-{data,bytes,int}`, `data-equals`,
  `read-output-datum-field-data`, `sum-{input,output}-value-at-script`,
  `tx-valid-{from,to}`, `value-{of-mint,spent-of}-asset` ✓; field indices
  are integer literals as the probes require.
- `FUNCTION EQUALS-BYTES` in the base-pin grammar catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210` at the pin) ✓.
- `VALUE -1` on `S9(18) COMP-5` (:226): base-pin lexer signed-literal rule
  (`lexer.mll`, `- (integer as i)?` with prev-token disambiguation) ✓, and
  my parse run consumed line 226 without diagnostic before failing at 273.
- `ADD <identifier> TO` (:503) — accepted precedent CU-040…cabol:389
  (`ADD WS-TO TO WS-DEADLINE`) ✓. `CALL "data-constr-tag" USING
  STATE-STATUS` with a LINKAGE-declared Data leaf — CU-040…cabol:342
  (`04 STATE-STATUS` at :221 under the LINKAGE datum; `USING WS-OUT-STATUS
  STATE-STATUS` two-operand form at :322) covers CU-050's `USING REDEEMER`
  / `USING WHIRLPOOL-DATUM` / `data-equals` two-operand spellings ✓.
- Named `USAGE DATA` WS leaves (:250-251, :259-261, :265-267) — CU-040
  precedent (:172) ✓. `VALIDATE SIGNATURE OF WS-… USING TX-INFO OF
  SCRIPT-CONTEXT` — LOCK:48-49 form, WS operand per CU-007:231 ✓.
- Level-number columns LOCK-exact (awk: 01@8, 02@11, 03@14, 04@17) ✓.
- No invented syntax, no host-language paths in code (A7), single
  self-contained file (CBL-24), `END CONTRACT CU-050-WHIRLPOOL.` exactly
  once ✓.

**F-1 (blocking — class 2, surface legality).** 15 banner comment lines put
the full-line comment indicator at **column 8** instead of column 7:
artifact lines **146-153, 180-183, 190-192** (awk sweep: first non-space
char is `*` at column 8 on exactly these lines; every other comment line in
the file is column 7). Evidence that the revision introduced it:
`git diff 026e09730 HEAD -- <artifact>` shows every one of these lines
added/rewritten by the revise lane (hunks @@ -143,10 +143,14 @@ and
@@ -173,16 +177,19 @@), one leading space deeper than their neighbours.
Authorities contra: style guide **CBL-02** ("full-line comments put `*` in
col 7 (`      *`)") and **CBL-23** ("Column-7 `*` full-line comments");
Phase 8 **LD-C1** acceptance rule (`phase8-action-ledger.json`,
status active, work package CABOL-SURFACE-R1): "Replace the current 'star
before column 20' heuristic. … column 7 is the indicator area … **A
fixed-form comment has `*` in column 7**." LOCK, all eight FC00-FC07
`ref.cabol` files, and **every** other `.cabol` in
`examples/corpus-idiomatic/cardano-2026-08-29/` use column-7 comment stars
exclusively — a mechanical sweep over all of them flags CU-050 as the sole
deviant in the campaign tree. The base-pin lexer tolerates it today
(`lexer.mll`: "any `*` within first 20 columns is a comment") and my parse
run's first diagnostic (:273:36) sits past all 15 lines — but that is
exactly the heuristic LD-C1 replaces, and the ask's A6 law directs judging
A3 by sanction, not route acceptance. Consequence if accepted as
accepted-pending-route: once CABOL-SURFACE-R1 implements LD-C1, the
artifact would still fail to parse for a non-route reason, so the
pending-route record would overstate its conformance. **Exact correction:**
delete one leading space on artifact lines 146-153, 180-183 and 190-192 so
every full-line comment carries `*` at column 7 (CBL-02/CBL-23/LD-C1). No
companion change is required: the two >col-72 lines (line 6 len 87, line 12
len 76 — the A1 sha256 token and the reviewer line) retain the accepted
CU-040/CU-021/CU-007 comment-area precedent that LIMITATIONS.md:26 claims,
and no companion asserts comment-column exactness.

### Class 3 — Idiomaticity: PASS (one note folded into F-1)

Reads like the accepted locked-surface family (CU-040/CU-007): verb-shaped
paragraph names (CBL-20), `WS-` scratch (CBL-21), PIC conventions X(28)/
X(32)/S9(18) COMP-5 (CBL-22), distinct REJECT reasons per policy leg
(CBL-07), Constr tags documented in the banner (CBL-15), PERFORM sub-check
structure per FC03, probe dispatch via `data-constr-tag` + nested IF
matching CU-040's accepted shape. The only non-idiomatic construct is the
F-1 indent slip itself (layout is A4/CBL-02 territory); with F-1 corrected
no rewrite suggestions remain.

### Class 4 — Honesty: PASS

Audited every testable companion claim on the current bytes:

- VERIFICATION.md cabol entry (exit 1, mechanical state
  `parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)`,
  diagnostic `…cabol:273:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-`)
  — reproduced by me byte-for-byte through its truncation point (§3 check
  3); the line-number update from :266 to :273 honestly tracks the
  revision's +7 banner lines, and the re-gate note matches reality.
- LIMITATIONS.md cabol entries 9-24: each re-verified against my full
  source read (line citations :75, :77-79, :88, :99-100, :113-116,
  :119-131, :121-122, :123-130, :134-157, :135-137, :142, :145, :150, :151,
  :153-155, :163-187, :164-166, :169-176, :173, :174, :178-179, :181-183,
  :189-196, :191-193, :195, :203-247, :219-226, :228-235, :252-264, :259,
  :266-325, :271, :283-286, :288-306, :309, :313-322, :327-358, :336-348,
  :352-353, :355, :357, :364-416, :420-435, :59-64, :66-69, :18-24, :37,
  :74 — all accurate) and against base-pin semantics (read-probe
  payment-credential-only / first-match / inline-asserted / fail-closed;
  effective bounds closed t→t, open ±1; infinite-bound runtime error;
  `data-equals` 1/0). The round-1 overstatement ("exact on … the
  full-withdraw address … legs") is gone; the net-relation sentence is now
  accurate on every corner I could test.
- The banner's one-tick direction ("accepts one tick early") is now
  correct; per-bound reading ("by one tick on open validity bounds")
  matches the mechanism (stored wait short on an open lock-tx upper bound;
  fence late on an open claim-tx lower bound — two different transactions,
  each one tick; round 1 adjudicated this framing as correct and I see no
  reason to disturb it).
- WS-OWN-HASH fail-closed claim verified: the census counts inputs whose
  payment credential hash matches; an all-SPACES hash matches nothing →
  count 0 → reject; the read probe errors "no output found at expected
  script-hash".
- No fabricated verification data, no overstated fidelity, no missing
  limitation found this round.

### Class 5 — License / provenance: PASS

Artifact header (:1-12) and SOURCE.md carry every A1 field: unit id, row
CC-0050 (catalogue row 51 verified), repo, pin `53f8840c…`, path, source
sha256 (verified by me), license MIT (verified at the pin), base commit
`2c2700dcc…` (ancestor of HEAD, verified), date 2026-09-27, lane
`w3-cu-0050-cabol` (accepted `w1-cu-0001-cabol`/`w2-cu-007-cabol`
convention), reviewer `queued (a senior review is pending; you never
self-accept)` — correct for an unaccepted artifact per CBL-30(1); the
controller fills it after ACCEPT. A8 clean (MIT).

### Class 6 — Parse evidence: PASS (mechanical side); a6 conjunction fails on F-1

Reproduced from `/Users/angerman/Projects/zw3rk/cabol`, exact ask command:

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol
examples/…/CU-050-projected-nft-whirlpool.cabol:273:36: examples/…/CU-050-projected-nft-whirlpool.cabol:273:36: Syntax error
 273 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

(A first invocation returned zsh exit 127 "no such file or directory" —
the `cabol` symlink target was mid-replacement by a concurrent build; the
binary was present and resolved on immediate retry. No build was run by me,
per ask law.) Line 273 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
form; the diagnostic family (exit 1, `Error: Unknown keyword '0'`) is the
style guide's A6 baseline for LOCK at the base pin. Note: the ask's stated
`:266:36` diagnostic line is the pre-revision position; the revision's +7
banner lines moved the identical form to :273, and VERIFICATION.md's
recorded `:273:36` prefix matches my reproduction byte-for-byte through its
truncation point. **a6_confirmed: false** — both the reproduction/logging
half and the sanction of the *rejected* form (tagged LINKAGE) hold, but the
ask's conjunction ("every locked-surface form the artifact uses is
authority-sanctioned") fails on the F-1 comment-indicator form, so
accepted-pending-route cannot be conferred this round.

## 3. Checks run this session

1. `shasum -a 256` on artifact, source, LOCK, Phase 8 HTML, and the three
   companions (SHA256SUMS in this dossier; artifact and source = pins).
2. Full reads: artifact (597 ln), hololocker.ak (436 ln), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, style guide cabol.md, LOCK; corpus
   catalogue row + LICENSE-at-pin.
3. Parse gate (§ class 6): exact ask command → exit 1, `:273:36` /
   `Error: Unknown keyword '0'`; one transient 127 (concurrent binary
   replacement) retried successfully.
4. `git status --porcelain -- <unit dir>` (clean); `git log` for the
   artifact (fca30f675 authoring → b91113cfa revise);
   `git show 026e09730:<artifact> | shasum` (= round-1 pin `e4a3368a…`);
   `git diff 026e09730 HEAD -- <artifact>` (56 diff lines, 3 hunks, all
   banner comments — DATA/PROCEDURE/LINKAGE byte-unchanged) and the same
   diff for the three companions (all corrections, §1).
5. awk comment-column sweep over the artifact, LOCK, all
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol` and all
   `examples/family/contracts/FC0*/cabol/ref.cabol`: CU-050 lines 146-153,
   180-183, 190-192 are the only non-column-7 comment stars in the campaign
   tree (15 lines).
6. awk line-length check (>col 72: lines 6 and 12 only, lengths 87/76) and
   level-column check (01@8/02@11/03@14/04@17); `cat -A` byte-compare of
   the LINKAGE block vs LOCK:10-22,31,34-37,40.
7. Base-pin reads via `git show 2c2700dcc:…`: probe dispatch table
   (transform.ml :3566-3601, 13/13 names), `bounded_read_output_datum_field_lookup`
   (payment-credential-only, first-match, inline-asserted, wrapper-tag-only),
   `bound_effective_endpoint` (closed t→t / strict ±1) + the NegInf/PosInf
   runtime-error note, lexer comment rule ("any `*` within first 20
   columns") and signed-literal rule, grammar catalogue line 210
   (EQUALS-BYTES).
8. Precedent greps: CU-040:389 (ADD variable), CU-040:172/205/221/322/342
   (named USAGE DATA leaves; LINKAGE Data leaf as CALL operand; two-operand
   data-equals), CU-007:231 (VALIDATE SIGNATURE OF WS-), FC03 ADD, FC05
   `CALL "tx-valid-from" RETURNING`.
9. Phase 8 ledger LD-C1 action read in full; `git merge-base --is-ancestor
   2c2700dcc HEAD` → yes.
10. Banned-form greps on the artifact: no `SCRIPT-PURPOSE.`, no
    `MINTING-POLICY-OF`, no `MintsExactlyOne`/`AuthoritySpent`/`Context.Tx.`,
    exactly one `END CONTRACT CU-050-WHIRLPOOL.`.

## 4. Not checked

- The unit's four sibling-language artifacts and their VERIFICATION.md
  entries (other reviewers own them); the pascard/adabasic LIMITATIONS
  corrections were verified only as round-1 correction application.
- SOURCE.md's "120/120 provenance_ok" sentence — no per-lane records
  available to me; only this unit's provenance chain was verified.
- No compile/execution of the artifact or corpus code; no dune/make (ask
  law; the one binary hiccup was a concurrent rebuild, not mine).
- Probe/lexer/grammar semantics audited at the base pin (what the artifact
  cites), not at HEAD's post-pin state (DEF-B-03/B-09 commits touch these
  files; same caveat as round 1, irrelevant to the pin).
- Procedure-division parse beyond line 272 (the route rejects at the
  LINKAGE line first); those forms are judged by sanction + accepted
  precedent per A6.
- Whether the controller's ledger already records this round — ledger
  files are outside my write law.
