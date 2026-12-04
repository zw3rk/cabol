# Lane K2 report — karda list-traversal residuals ×14 (vector-empty)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree `cabol-k2-res01`, branch
`family/k2-res01`, branch point = R0 baseline HEAD `c28eeb4ee`. Work order:
`work-orders/WO-K2.md`; laws: `work-orders/COMMON-LAWS.md`.

## Summary

All 14 rows end `recorded-gap`. No artifact was rewritten and no compiler
surface was touched: the lane's finding is that the class card's diagnosis
does **not** hold for any of the 14 rows, and the honest sharpened notes name
the actual blocking forms.

**The class boundary, proven mechanically.** The class card
(KARD-E-VECTOREMPTY, `gap-closure-2026-10-03/residuals-report.html`) says
"List-shaped operands have no locked lowering: the membership/threshold walk
starts but never materializes entries, so the vector ledger comes back
empty." That mechanism does not exist for these rows. The message
`karda vector: empty` has exactly **one producer** in the tree:
`src/karda/surface.ml:445-450`, raised when `lines = []` — the vector-legs
fallback scanner sees **zero significant (non-comment) source lines**
(`grep -rn "karda vector: empty" src/` → only `src/karda/surface.ml:447`;
the other hits are test-client string copies). A message of that text can
therefore never arise from a code-bearing artifact: any significant line
makes `lines` non-empty.

**All 14 artifacts are comment-only.** Counting significant lines
(non-comment, non-blank) in each of the 14 `.karda` files gives **0** for
every row (74/121/109/108/122/82/67/100/90/89/52/94/91/153 total lines).
Each is a deliberate KRD-17 records-only artifact: a provenance header plus
the policy's legs kept "as their contract, not as code" (CU-086's own
wording, lines 58-61). The route chain for such a file
(`src/karda/surface.ml:3023-3068`, `compile_body`): `Locked_surface.owns`
declines (no locked forms), `Narrowing.split` and `Script_argument.split`
return `None`, canonical `Syntax.parse` returns `Ok []`, and the vector
fallback `parse_vector_sc_legs_unguarded` hits `lines = []` and refuses
fail-closed **KARD-E2400** at an EOF span. No list operand is ever read —
there is no operand of any kind.

**Route probes pinning the boundary** (all run this session,
`_build/default/src/karda/karda_main.exe check`, worktree base `c28eeb4ee`):

| probe | form | result |
|---|---|---|
| A | locked fixture `family_vesting_claim.karda` | `ok:` exit 0 (KRD-22 route landing confirmed in this tree) |
| B | scalar membership `(datum\`beneficiary) in tx\`signatories` in the full four-part skeleton | `ok:` exit 0 |
| C | list-left membership vector `(\`a\`b) in tx\`signatories` under fused `&/` | exit 1 `KARD-E2801 line 4, column 24-26: expected an expression` (parse-stage refusal — **not** `vector: empty`) |
| D | same vector unreduced into `require` | exit 1 `KARD-E2801 line 4, column 22-24: expected an expression` |
| E | code-bearing no-export (combinator, no `exportValidator`) | exit 1 `KARD-E2832` "…registers no entry (a no-export posture records the gap in LIMITATIONS, it does not check green)" |
| F | T-K upper-bound view `tx[\`validity;\`to]` fence | `ok:` exit 0 (KRD-41/`T-K` view live in this tree) |

So code-bearing list-shaped operands refuse at the parse/type layer
(KARD-E2801 here; the register's KARD-E2822 for the attested vector-leg
shape), never with `vector: empty`. The R4 list-traversal class is real, but
it is not what refuses these 14 rows.

**Per-row sharpening.** With the mechanism corrected, each row's note names
its actual blocking construct and stage (full text in
`K2-dispositions.json`):

- **11 minting-purpose rows** (CU-001, CU-051, CU-053, CU-095, CU-104,
  CU-108, CU-113, CU-129, CU-137, CU-201, CU-203, CU-227 — CU-113 and
  CU-001 are dual/partly spending): the artifact's own header analysis is
  confirmed against the register — no minting combinator exists
  (KRD-15(2)); several rows carry expressible membership legs (CU-053
  manager, CU-129 owner, CU-203 tri-signature, CU-227 admin) that stay
  unreachable because nothing can host a policy (R3 purposes), and
  CU-129/CU-203 additionally lack a sanctioned 28-byte key-hash literal
  (KRD-12 open decision). Unblocking stage: **R3 purposes** (plus the KRD-12
  controller decision); the ledger-view legs then await the **R4 census
  class**.
- **2 library rows** (CU-086 parameter-validation, CU-230 bilinear
  accumulators): the sources declare no validator at all; the locked
  surface has no library-entry form, and the recorded legs need hashing /
  generics / callbacks (CU-086) and BLS12-381 primitives, positional list
  index, tuple projection, folds (CU-230). Unblocking stage: **queued
  controller decision** (library-entry form; crypto/byte-literal
  sanctions).
- **Sharpening found vs the headers**: CU-129 and CU-227 headers state the
  deadline leg is doubly inexpressible because "no upper-bound view exists";
  that premise is superseded — `tx[\`validity;\`to]` landed (KRD-41, T-K,
  2026-10-03) and probe F verifies exit 0 in this tree. The fence stays
  unreachable (no hosting entry for either row; CU-129's MINT-SHAPE gate
  still needs the mint census), so the disposition is unchanged, but the
  notes record the narrowed gap.

No row failed "exactly on the list-traversal boundary" — the WO's
proof-obligation branch resolved negatively for every row, which is itself
the lane's deliverable: the class card's 14-row membership was an artifact
of the close-HEAD sweep capturing only the first diagnostic line (the report
rows carry "no span" and the identical `karda vector: empty` for all 14).

## Per-class verdict

| disposition | rows | why |
|---|---|---|
| `accepted` | none | no row has an expressible leg that can be hosted: any code body needs a purpose combinator (spending/rewarding only — all minting rows would swap purpose) or a library-entry form that does not exist. Writing code would either fabricate a purpose (forbidden by the artifacts' own reviewed analysis and the no-weaker-surrogate law) or still refuse (KARD-E2832). |
| `recorded-gap` | all 14 | refusal is CORRECT under the register — KRD-22's no-export DON'T ("it records the gap in LIMITATIONS, it does not check green") extended upstream by the code-less fail-closed (KARD-E2400). Notes sharpened to name the actual construct (minting combinator / library-entry form / identity literals / crypto + traversal views) and the unblocking stage. |

## Semantics table for new forms

None shipped. No compiler surface was touched (`git diff c28eeb4ee -- src/
test/` is empty; only `lode/` lane files are added). Consequently no
value-level or located-diagnostic tests are due under COMMON-LAWS ("any NEW
surface form", "any NEW refusal"): the KARD-E2400 refusal predates this lane
and is exercised by existing suites
(`test/karda/test_fl_w2_compile_located.ml:60` pins the legacy message).

## Test evidence (real tails)

1. Baseline build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   exit 0. Install profile: `dune build -j 1 @install` → exit 0.
2. Baseline route, all 14 rows: exit 1, first stderr line
   `karda vector: empty` for every row (transcript in §Summary; re-run
   again after the report commit, same 14× exit 1, same diagnostic, and
   fixture `ok:` exit 0).
3. Route sweep: `DUNE_CACHE=enabled direnv exec . python3
   scripts/test/family/route_sweep.py --langs karda --out /tmp/k2-sweep.jsonl`
   → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0. All 14 of
   my rows HOLD (`recorded_parse_state=parse-rejected-route-prelock`,
   `current_exit=1`, diagnostic `karda vector: empty` each). **0 REGRESS.**
4. Full suite: `DUNE_CACHE=enabled direnv exec . dune test -j 1` (log
   `/tmp/k2-full-test.log`) → exit 1 with 18 failing signatures. Diff
   against `base-test-failures.txt` (17 signatures): 17/17 reproduce, **one
   NEW signature `flagship-envelope:12` ("validated Flat runner",
   `test/pascard/test_flagship_envelope.ml:560`)**. Per the one-rerun law I
   reran the smallest affected gate serialized:
   `./_build/default/test/pascard/test_flagship_envelope.exe` →
   `Ran: 16 tests in: 8.11 seconds. FAILED … Failures: 1` — only the
   baseline `flagship-envelope:5` remains; **`:12` does not reproduce**.
   The full-suite failure text is `validator timeout`: a wall-clock budget
   under the full-suite run (host load average 43.27 at the rerun). Per the
   completion-campaign scheduling law the contended timing run is recorded
   inconclusive and the rerun stands as the discriminator. No source or test
   file of mine can influence this executable (`test/pascard/` untouched;
   my only writes are the two `lode/` lane files).
5. Fixture pins before **and** after (identical, and identical to
   `fixture-pins-stage0.txt`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

## Uncertainties / findings

1. **Class card correction (the lane's headline).** KARD-E-VECTOREMPTY's
   "why rejected" text describes a list-operand mechanism; mechanically the
   14 rows are refused at route selection on empty significant source. The
   sibling class in the same report (17 rows, KARD-E2832 "this artifact
   applies none") is the code-bearing no-export class; the 14 rows here are
   the code-less tail of the same posture family. The dispositions notes
   carry the corrected diagnosis per row; the ledger flip the controller
   applies will therefore record the true blocker, not the class card's.
2. **Two header premises superseded by KRD-20** (CU-129, CU-227
   "no upper-bound view"): probe F verifies `tx[\`validity;\`to]` exits 0.
   Dispositions unchanged (hosting gap stands), but the units' LIMITATIONS
   prose could be narrowed by the controller if desired — I did not edit
   the units (no artifact change; minimal intervention; sibling-lane merge
   safety).
3. **`flagship-envelope:12` flake** — recorded above with the rerun
   evidence; not a lane regression.
4. **What would flip rows later**: R3 purposes (minting combinator) is the
   unblocking stage for 11 rows; a library-entry controller decision for
   CU-086/CU-230; the KRD-12 identity-literal decision for CU-129/CU-203
   (and partially CU-201/CU-108). When any of those lands, the rows can be
   re-taken: the sanctioned-form rewrite route (membership legs into real
   `require` guards) is exactly what the artifacts' headers already spell
   out.

## REGISTER PROPOSAL

Controller applies; numbering continues KRD-01..KRD-23. Verbatim-ready:

---

**KRD-24 — Code-less (records-only) artifacts refuse fail-closed; the
no-export family never checks green.** A `.karda` artifact whose significant
(non-comment) source is empty — a pure gap-recording artifact — is owned by
no route: the locked q-surface gate, the narrowing and script-argument
splits, and the canonical parser all decline it, and the vector-legs
fallback scans zero non-comment lines and refuses fail-closed `KARD-E2400`
(`karda vector: empty`, EOF span — the single producer of that message,
`src/karda/surface.ml:445-450`; a code-bearing artifact can never produce
it). This is the upstream half of KRD-22's no-export law ("it records the
gap in LIMITATIONS, it does not check green"): a code-bearing no-export
artifact refuses `KARD-E2832`; a code-less one refuses `KARD-E2400` at
route selection. DO: keep a wholly-inexpressible row comment-only with the
full contract-as-prose header (the CU-084/CU-086/CU-201 disposition family),
and verify it by the recorded refusal — diagnostic code and first stderr
line — never by exiting green. DON'T: expect `karda check` to pass a
comment-only artifact or file its refusal as a route bug (the fail-closed
is the posture working); classify a `KARD-E2400` row as the R4
list-traversal class — the vector-empty refusal is decided before any
operand exists, and list-shaped operands in code-bearing artifacts refuse
at parse/type level (KARD-E2801 on the symbol-vector spelling, KARD-E2822
on the attested vector-leg shape), never `vector: empty`; or trim an
inexpressible leg into a purpose-swapping surrogate to clear the route.

Minimal DO (a records-only artifact, verified by its refusal):

```
/ unit-id: CU-086-parameter-validation
/ ... provenance header ...
/ Mapping: the source declares no validator entry ... nothing is exported.
(whole file comments; `karda check` exits 1, `karda vector: empty` — the recorded evidence)
```

DON'T (forcing the route green by fabricating an entry the source does not
have):

```
compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;
  claimLogic];                                   / purpose swap: the source is
PlutusV3.exportValidator[`compiledValidator;     / minting/library — forbidden
  compiledValidator];
```

---

Lane worker: GLM-5.3-Flash, 2026-10-07. Expect independent GLM-5.3 review
per COMMON-LAWS.
