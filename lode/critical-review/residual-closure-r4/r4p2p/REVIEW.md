verdict: REVISE

reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)
date: 2026-10-13
lane: R4P2P — pascard parameterization re-expression
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2p-res01`, branch
`family/r4p2p-res01`, base `483e2800d`, HEAD `aae196fac`
reviewed diff: `git diff 483e2800d..HEAD` — 2 commits, 20 files: 9 units'
LIMITATIONS.md + VERIFICATION.md (18 files),
`lanes/R4P2P-REPORT.md`, `lanes/R4P2P-dispositions.json`. Nothing else.

## Verdict summary

The lane's terminal posture is correct and every load-bearing claim I
tested reproduced under my own runs: no flip is possible inside the ACL
(both pascard recorded-gap rows keep recorded-gap with refreshed,
probe-backed notes; all SS1-derived direct-beneficiary bullets live in
accepted units), zero artifact bytes changed, the dispositions file
validates against `apply-dispositions.py`'s contract, and the forced
failure-set gate shows 0 NEW persistent signatures (17/17 base signatures
in both my runs). Two findings force a REVISE round: **F1** — the CU-201
refreshed note misstates the R1 blocker history ("Both R1 blockers stand
unchanged" / "same refusal class, site drift"): the ledger's own R3-exit
update retired blocker (1) and my route run confirms the first-error
class changed E2001→P5-E010, so the note that the controller would stamp
into the ledger carries a false historical sub-claim; **F2** — the SS1
direct-beneficiary extraction (6 units) sits at the narrow end of the
defensible regex mesh and the report does not disclose the one mesh edge
that carries the difference (placeholder-device bullets citing PAS-21(3)
sorted as datum-home), which triples the candidate class under a plain
reading of the dossier's homes table. Neither finding changes the
outcome (under every mesh variant the two recorded-gap rows are not
direct beneficiaries); both are fixable by note/derivation-text edits.

## Findings

### F1 (MEDIUM — note accuracy; fix before merge) — CU-201 refreshed note misstates the R1 blocker history

The disposition note (`lanes/R4P2P-dispositions.json:6`) says: *"Both R1
blockers stand unchanged; route re-measured this session: PASC-P5-E010
quoted-authority-TxId-length at 37:37 (R1 recorded 36:39 — same refusal
class, site drift noted)."* The report repeats it
(`lanes/R4P2P-REPORT.md:133-135` and finding 4 at `:276-279`), and the
sharpened bullet ends "the row remains recorded-gap on the two R1
blockers" (`examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/LIMITATIONS.md:60`).

That is not what the ledger records, and not what the route does today:

- The ledger's R1 note records TWO blockers: (1) the no-operand mint-view
  dotted requires refusing at parse — "[PASC-E2001]" (the ledger
  `diagnostic` field: `CU-201-nft-mint.pascard:36:39: error: [PASC-E2001]
  syntax error near unexpected token...`), and (2) the TxId decoder
  "[PASC-P5-E010]". Its own R3-exit update (2026-10-12) says: *"the
  purpose wave landed (KRD-27/KRD-28 mint+governance combinators...) —
  this row's named R3 blocker is retired"* — blocker (1) was unblocked
  at R3.
- My route run at lane HEAD (`dune exec pascard -- parse .../CU-201-nft-mint.pascard`):
  exit 1, single error `37:37: error: [PASC-P5-E010] quoted authority
  TxId must be exactly 64 hexadecimal characters (32 bytes)`. Line 36's
  `require Context.Tx.MintsExactlyOne();` now PARSES — blocker (1) no
  longer refuses, and the first-error class changed E2001→P5-E010, which
  is not "the same refusal class", and not mere "site drift".
- Report finding 4 (`REPORT.md:276-279`) compounds it: "ledger 36:39 →
  measured 37:37, same PASC-P5-E010 TxId-length class" — the ledger's
  36:39 record is PASC-E2001, not P5-E010.

The SUBSTANCE of the terminal posture is correct and I verified every
piece of it: the artifact still refuses (exit 1), the actual first error
is the TxId decoder at 37:37 exactly as the note quotes, the pinned
TxOutRef is identity material (FAM-2/SUB-PARAM-1 argument stands), and
the channel is mechanically unreachable (all three probes reproduce —
see Checks B3). The fix is wording: one standing blocker (the TxId
decoder, unblockable honestly without fabricating 61 hex bytes), plus
the retired-at-R3 history of the other. Because this note is what
`apply-dispositions.py` stamps verbatim into the ledger row's `note`
field, the false sub-claim would become the row's permanent record.

### F2 (MEDIUM — derivation disclosure) — SS1 direct-beneficiary extraction is at the narrow end of the mesh; the load-bearing edge is not disclosed

I re-derived the SS1 mesh myself over the base-commit LIMITATIONS text
(the dossier's parameter-subject gate + (b)>(c)>(a) precedence + home
gate; script and full output retained at `/tmp/r4p2p-rev-ss1-base.txt`):

| stage | report | my mesh |
|---|---|---|
| gated bullets | 129 | 136 |
| (a) | 109 | 123 |
| (b)/(c) | 2 / 18 | 0 / 13 |
| (a) datum/redeemer-home | 91 | 62 (with datum/relocat mentions) |
| direct beneficiaries | 6 bullets / 6 units | 27 bullets / 23 units (loose) → 9 / 8 (with relocation-cite reading) |

Where the report's list AGREES with my derivation (verified per row, ≥10
rows re-derived): the 6 direct units CU-019/CU-033/CU-056/CU-111/CU-137/
CU-227 are all genuinely placeholder/instantiation-home, non-datum,
non-identity under any reading; CU-057 (33-byte secp256k1 identity type,
gapped signature-verb consumer) and CU-213 (stewardshipContractHash,
identity + reference-input class) are identity-bound; CU-012's
campaign-id bullet is contract-param remainder; **CU-201 gates ZERO
parameter-subject bullets at base** (its pinned-TxId bullet contains no
parameter-subject term — confirmed by my base-text scan); CU-150's
parse-gate note and CU-230's reviewer-identity note are the disclosed
PAS-21(1)-cite false positives (both confirmed in the base text). The
1679 pascard-bullet census total matches exactly.

The divergence concentrates on one edge the report does not name: its
mesh sorts bullets that name the 56-zero/64-hex placeholder device but
cite `PAS-21(3)` (parens form) or the words "relocated/datum" into
datum-home. The dossier's own homes table (DESIGN-REVIEW.md §1a) counts
exactly these as the placeholder home — "WS / const placeholder (VALUE
SPACES, 56-zero, 64-hex) — fail-closed until deployment substitutes —
the class a real carrier unlocks" — and the design text (§0.5) says the
PAS-21(3) placeholder spelling is the law's disclosed-placeholder
ALTERNATIVE branch, not datum relocation. Concrete examples my mesh
adits as direct-beneficiary-class that the report's 91-datum-home
absorbs: CU-021 (secret "rendered as 56-zero const placeholder... datum
relocation was rejected"), CU-008, CU-051, CU-053, CU-061, CU-092,
CU-103, CU-143, CU-161, CU-162, CU-165, CU-166, CU-203, CU-232 — roughly
14 more accepted units, i.e. the plain reading roughly triples the
candidate class (6 → ~20). The report discloses regex-mesh divergence
against the dossier's totals (§1, §6.3) but presents the (a)-home split
(91/10/6/2) as "the measured split" without flagging this edge.

Materiality — bounded: under EVERY mesh variant I ran, the two
recorded-gap rows (CU-201, CU-012) are outside the direct-beneficiary
class, so the "no flip possible inside the ACL" outcome and the
completeness of the two refreshed gaps are unaffected. The effect is
confined to WO item-3 sharpening coverage: the ~14 additional accepted
units keep their R1-era "no surface form" wording. Whether item 3's
"(the 717)" scope demands sharpening those too, or the narrow
derived-list reading the lane took is correct, is a controller scope
ruling; the report should at minimum name the edge and the wider class
explicitly instead of "exactly 6".

### F3 (CONTROLLER finding — never the lane's; not dropped) — reg-c07-lexer-columns flake, present at base

- My forced run 1: `reg-c07-lexer-columns:16` alongside all 17 base
  signatures. Run 2: absent. One rerun discriminates it.
- Nondeterministic per-process at fixed bits: 5 standalone quiet runs of
  the same binary at the same commit: FAILED(:15)/OK/FAILED(:16)/
  FAILED(:16)/FAILED(:15) — the identity varies :15↔:16 (the two FIX3
  tests), the signature flake class recorded since R1
  (`lanes/CD-REPORT.md:178-188`).
- Mechanism verified in source: `test/reg_C07_lexer_columns.ml:616-617`
  `temp_file "reg-c07-fix3"` writes a FIXED path
  (`/tmp/reg-c07-fix3.cabol`) shared by both FIX3 tests — and machine-
  wide across worktrees, so concurrent suites also collide.
- Byte-identity for THIS lane: `git diff 483e2800d..HEAD -- src test` is
  EMPTY (zero executable inputs; no dune rule consumes the changed .md
  files — verified by rule grep), and `_build/default/test/
  reg_C07_lexer_columns.exe` md5 `c10b00b45a6a1febb732c36c649e1a63`
  matches the report's recorded hash. The flake is present-at-base
  behavior; it cannot be this lane's.
- The ask cited lane R4P2L's report §5 three-point proof; R4P2L's report
  is NOT present in this worktree (unmerged sibling lane — only R4P2P's
  lane files exist here), so I verified the ruling's substance
  independently: the R4P1C merge `ed6874f3f` is an ancestor of the
  dispatch base `483e2800d` (git log), the binary is base-identical, and
  the flake reproduces at HEAD.
- Ruling: a CONTROLLER finding for the base-set refresh record. Not the
  lane's; not silently dropped.

### F4 (CONTROLLER watch-list — not the lane's) — `Equivalence Tests:3` randomized flake (run 2 only)

Run 2 of my forced suite failed `Equivalence Tests:3:vesting_equivalence`
on one generated case — Oracle: Accept, CABOL: Accept, **Aiken:
Reject** (the Aiken side diverges; CABOL agrees with the oracle). Run 1:
absent. Two quiet `dune runtest -j 1 test/equivalence` reruns: exit 0,
zero failures. Randomized QCheck property flake at base-identical bits
(zero executable diff — same argument as F3). The report did not observe
this class (its contention flake draws were driver-d2/d3); it is a
pre-existing base-class candidate for the controller's watch list, not a
lane signature.

### F5 (INFO) — GENERATED-PROPERTY-FAILED line in both runs is a known base member

`GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
seed=51888 ... code=generated-model-invalid-renderer-invalid` appears in
BOTH my forced runs, identical to what CL-REPORT.md:362-368 recorded as
a base member (L1 proved the line byte-identical at the campaign base);
the suite it appears in reports OK (the line is printed inside a passing
suite). Not a failing signature; covered by the zero-executable-diff
identity.

### F6 (INFO) — suite-count and flake-draw differences vs the report

My two runs show 409 `Ran:` summaries vs the report's 410 (bookkeeping-
level difference; the gate compares signatures and all 17 base
signatures reproduce in both runs). My runs recorded ZERO
`route exceeded 2.000 seconds` occurrences, vs the report's 26/32+24
under four-sibling contention — my runs executed under two-sibling
contention (r4p2k/r4p2a reviewer suites were live on this host during
run 1), consistent with the recorded load-sensitive driver-d2/d3 class
(varying identities at fixed HEAD). Nothing to discriminate.

## Checks run (commands + output tails)

### A. Law compliance / ACL

- `git diff --name-only 483e2800d..HEAD` → exactly 20 files: 18 .md
  under the 9 units + `lanes/R4P2P-REPORT.md` +
  `lanes/R4P2P-dispositions.json`. Non-.md diff paths: the dispositions
  JSON only. Zero `.pascard/.cabol/.abas/.karda/.clog`, zero `src/`,
  zero `test/`, zero `corpus-idiomatic/` ledger paths (coverage.jsonl /
  STATUS.md / migration-ledger.json absent from diff), zero
  `locked_fc01` / `flake.nix` / `sections/*.md` / STYLE-GUIDE paths.
- Artifact byte-freeze: `git diff --name-only 483e2800d..HEAD --
  examples/` → 18 files, `grep -cv '\.md$'` → 0. Every artifact path in
  every touched unit is byte-identical to base (the diff contains no
  artifact file at all). ACCEPTED-row artifacts: frozen, verified.
- Fixture pins, HEAD and base (identical, and equal to the report §7):
  `e04afa5e...` cabol, `3a8ae2ce...` pascard, `964b9604...` abas,
  `ad279f33...` karda, `a806be07...` clog (base pins computed via
  `git show 483e2800d:<path> | shasum -a 256`).
- Five locked-fixture routes at HEAD (the compiler inputs are unchanged
  from base, so before/after equivalence holds by construction):
  cabol parse → 0, pascard parse → 0, adabasic parse → 0, karda check →
  0, cardalog check → 0.
- Commits: plain author `Moritz Angermann <moritz.angermann@gmail.com>`,
  no Co-authored-by/trailers; `git remote -v` → empty (no push
  possible). Worktree clean (`git status --porcelain` empty).
- Pinned-test updates: none (no test file in the diff) — nothing to
  split into refusal/additive pin classes.
- coverage.jsonl is controller-only and absent from the diff. ✓

### B. Outcome honesty

B1 SS1 re-derivation — see F2 for the full table and the per-row
verification (≥10 rows re-derived against the base text; report's
per-row classifications agree; the count divergence is F2's subject).
Pascard bullets total: 1679 — matches the report exactly.

B2 Recorded-gap route runs (my own):
- CU-201: `dune exec pascard -- parse .../CU-201-nft-mint.pascard` →
  exit 1, first-and-only error `37:37: error: [PASC-P5-E010] quoted
  authority TxId must be exactly 64 hexadecimal characters (32 bytes)`
  — the note's quoted blocker is the ACTUAL first error. (History
  mischaracterization: F1.)
- CU-012: exit 1, `123:13: error: [PASC-P5-E010] unknown v2 requirement
  "Datum"` — byte-identical in class AND site to the R1 ledger record
  (`diagnostic` field matches exactly); the note's claim "exactly the
  R1-recorded diagnostic" is TRUE for this row.

B3 Probe re-runs (my own probe files under /tmp/r4p2p-rev-probe/):
- typed params + `purpose minting` (era route): `[PASC-E2303] the locked
  surface reads the spending datum, but the declared purpose is Minting`
  at the params line — reproduces (mine at 4:8 with params on line 4;
  the report's probe had params on line 2 → 2:8; same refusal, same
  column form). Refusing code path confirmed at `src/pascard/parser.mly`
  (the `!purpose <> Spending` check inside the Locked_param branch,
  ~1525-1536).
- canonical route + typed item (`params Context; owner:
  PaymentKeyHash;`): `2:17: error: [PASC-P5-E010] expected
  type/const/function declarations or begin` — reproduces exactly.
- raw-Data consumption (`campaignId: Data;` +
  `require(SignedBy(ctx.TxInfo, campaignId));`): `6:32: error:
  [PASC-E2323] parameter campaignId is raw Data: no locked-surface leg
  reads a Data parameter yet (consume typed parameters — PaymentKeyHash
  through SignedBy, Integer through StartsAtOrAfter; raw-Data
  consumption is the R4-P2 config-carrier work)` — reproduces exactly,
  including the column. Code path `locked_require_param_stmt`
  (parser.mly ~714-800) confirmed: SignedBy takes PaymentKeyHash only,
  StartsAtOrAfter takes Integer only.
- `dapp_hash: ScriptHash;` item: `4:37: error: [PASC-E2322] unknown
  script-parameter type "ScriptHash" (the PAS-26 parameter types are
  PaymentKeyHash, Integer, and Data)` — the CU-056 named residual is
  runtime-verified; the type set is `param_type_of_word`
  (parser.mly:117-122).
- Applied-instance sidecar flow (the report's §2b probe, re-run mine):
  `pascard compile ... --params sidecar ({"params":[{"name":"owner",
  "data":"581c"+56 zeros}]})` → exit 0, `stamp=[RESIDUAL-SC] ok`;
  instance contains
  `(con data (b #00000000000000000000000000000000000000000000000000000000))`,
  `grep -c 'lam owner'` → 0, ctx the only value binder,
  `decode_owner_bytes_*` fragment present. MUTATION: sidecar value →
  `581c`+`11`×28 → instance constant becomes `(b #1111...)`, sha256
  changes (8e9070d9… → d6739610…); RESTORE → byte-identical to the
  original instance (cmp clean). The sidecar value genuinely flows; no
  identity sidecar anywhere in this lane (no flip claimed, none needed).
- Bare 56-hex sidecar (no CBOR header): `[BE-PARAM-DATA] sidecar
  parameter 0 (owner) is not Plutus Data CBOR` — reproduces; the
  report's disclosure that the sidecar carries full Data CBOR is
  correct.

B4 Accepted-row sharpenings vs artifact shapes — all 7 verified against
the artifacts: CU-019 `const owner: PaymentKeyHash = "000…0"` consumed
by `Context.Tx.SignedBy(owner)` (the exact probe-proven PAS-26 shape);
CU-033 `const unspendable` 56-zero + the prior hard-fail bullet (the
fail-closed-posture caveat is accurate: substitution changes the
acceptance relation); CU-056 spending swap_script artifact with
dapp_hash header-recorded only, beacon legs unmapped (named residual
verified); CU-111 `const vkeyhash` 56-zero + SignedBy (leaf = PAS-26
shape; split verdict accurate); CU-137 `purpose minting` +
`AuthoritySpent("000…0", 0)` (no parameter twin, PASC-E2303 — verified);
CU-227 `purpose minting` + `MintsExactlyOne()` + `SignedBy(admin)`
(PAS-26-shaped leg under a purpose the params line refuses — verified);
CU-057 33-byte secp256k1 external_user_chain_pubkey with the gapped
signature-verb consumer (header lines confirm both facts).

B5 Sweep: `python3 scripts/test/family/route_sweep.py --langs pascard
--out /tmp/r4p2p-rev-sweep-pascard.jsonl` → `sweep: 154 rows HOLD 154
IMPROVE 0 REGRESS 0 / pascard HOLD 154 IMPROVE 0 REGRESS 0`; per-row:
7 accepted units `current_exit=0`, 2 recorded-gap units
`current_exit=1`, all HOLD — matches the report exactly.

B6 Failure-set gate (REQUIRED, both runs FORCED, serialized):
- Run 1 (`/tmp/r4p2p-rev-fulltest-run1.log`, 409 `Ran:` summaries,
  exit 1): all 17 base signatures reproduce; extras =
  `reg-c07-lexer-columns:16` (F3) + the F5 base-member line; 0 driver
  route-timeouts.
- Run 2 (`/tmp/r4p2p-rev-fulltest-run2.log`, 409 summaries, exit 1):
  all 17 base signatures reproduce; extras = `Equivalence Tests:3`
  (F4; two clean quiet reruns) + the F5 line; 0 driver route-timeouts.
- Persistent NEW signatures across both runs: NONE. The persistent
  failing set = exactly the 17-signature base record. The report's
  gate claim ("persistent set = the 17 base signatures — 0 NEW
  persistent") is TRUE.
- Orphan check (after all runs): `ps -axo pid,etime,comm | grep
  test_driver` → none; no dune/midnight/equivalence processes left.
  No orphaned processes from this lane's scratch runs.

### C. Dispositions contract + honesty

Read-only replication of `apply-dispositions.py`'s validation loop
(lines 92-119) against the real ledger (the script itself writes the
controller-owned ledger, so it was not executed — same posture as the
report's §5.5, which is correct):
- 2 entries; both carry unit_id, artifact, disposition, note,
  provenance (non-empty); dispositions terminal (`recorded-gap`); notes
  are not bare honest-residual markers (1107/1163 chars, each naming
  blocking forms with probe evidence); artifacts normalize to ledger
  keys; unit_ids match the ledger rows exactly; both rows are
  `state=recorded-gap` (flippable set = 53 corpus-wide, confirmed);
  no duplicate unit_ids. VALIDATION PASSES the script's contract.
- Spot-check (all entries, fewer than 5) against route behavior: CU-201
  and CU-012 notes' quoted first errors are the actual first errors of
  my route runs; every probe claim inside both notes reproduced (B3).
  The one inaccuracy is F1's history framing.
- The report's claim that the accepted-row sharpenings are correctly
  NOT in the dispositions file (the script's state gate refuses
  non-flippable rows) is TRUE — verified against the script's code and
  the ledger states.
- R4P2A/R4P2C zero-recorded-gap realities: N/A for this lane (their
  files live in their own worktrees; this lane's pascard ledger reality
  is 2 recorded-gap rows, both processed).

### D. Register proposal

- The lane proposes ONE AMENDMENT to PAS-26 (era-clause-route +
  Spending-only scope; sidecar = full Plutus-Data CBOR hex, `581c`+56
  hex for a 28-byte key hash). PAS-26 EXISTS at the fork:
  `sections/pascard.md:1328-1330` ("residual-closure R4-P1 lane R4P1P
  (2026-10-13), reviewed ACCEPT, merged; PAS-26 as drafted"). Amendment
  targets an existing row; no new id; no collision.
- The amendment's content is measured-true (all three claims reproduce
  under my probes: E2303 for non-Spending at the params line; the
  canonical route's parse refusal of typed items; BE-PARAM-DATA for
  non-CBOR sidecar values).
- Tails at the fork (controller HEAD = this worktree's sections/,
  untouched by the diff): CBL-41, PAS-26, ABA-35, KRD-29, CLG-28 —
  exactly as the wave expects; ABA-36 free (0 occurrences).
- Cited register rows exist: PAS-01 (`sections/pascard.md:31`), PAS-21
  (`:517`), PAS-26 (`:1330`).

## Not run / limitations of this review

- Lane R4P2L's report §5 (the reg-c07 three-point proof the ask cites)
  is not present in this worktree (unmerged sibling); I substituted an
  independent verification of the same ruling (F3).
- I did not build a separate base-commit worktree for an A/B suite run:
  the byte-identity argument is stronger than an A/B here (the lane
  diff contains zero build inputs — no dune rule consumes the changed
  .md files — so the suite binaries at HEAD are the base binaries; the
  reg-c07 md5 matches the report's base-and-HEAD hash).
- The worker's own /tmp logs (pins-before/after, fulltest runs) were
  not relied on; every gate was re-run in this session.
- R4P2A/R4P2C lane checks from the ask are out of scope for this lane's
  worktree.

## Revision asked (one round)

1. F1: correct the CU-201 refreshed note (dispositions JSON, report §2a
   and finding 4, LIMITATIONS bullet tail) to state ONE standing
   blocker (the TxId decoder at 37:37, honestly unblockable without
   fabricating bytes) plus the retired-at-R3 history of the mint-view
   blocker; drop "same refusal class" (the class changed E2001→P5-E010).
2. F2: add the mesh-edge disclosure to report §1 — name the
   placeholder-device/PAS-21(3)-cite edge that separates the report's 6
   direct beneficiaries from the ~14 further accepted-unit bullets a
   plain reading of the dossier's placeholder home admits (CU-021 the
   clearest case), and either sharpen those bullets or explicitly defer
   the item-3 scope question to the controller.
3. Carry F3/F4 to the controller (base-set refresh watch list); no lane
   action.
