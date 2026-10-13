# LANE REPORT — R4-C/r4cl: list traversal (the census-class ship-or-record lane)

Residual-closure 2026-10-05, stage R4 census-class wave. Worktree
`cabol-r4cl-res01`, branch `family/r4cl-res01`, branch point `e582c2e00`
(the controller HEAD at dispatch; includes this lane's work order).
Work order: `work-orders/WO-R4C-CL.md`; common laws:
`work-orders/COMMON-LAWS.md`. ACL used: `src/cps/` (cabol substrate CALL
surface), `test/test_call_cps.ml`, `src/karda/locked_surface.ml`,
`test/karda/` (new suite + dune line), the two touched units'
LIMITATIONS/VERIFICATION, this report + dispositions.

## 1. Summary

The class census (§2) decomposes the list-traversal class into four
sub-forms: **(i) total counts / list length over the CONTEXT lists**
(tx inputs/outputs), **(ii) length over datum-borne lists**, **(iii)
positional indexing** (`list.at` under expect-Some), and **(iv)
element-wise folds/recursion with policy code**. Reading the registers
against the substrate showed the class is already PARTIALLY carried —
cabol's CBL-31 probe family (sums/counts AT a script/address,
positional `value-of-nth-*` reads, own-script identity), karda's
KRD-20 checked value views plus the locked membership walk
(`LInVec`: `signed:(datum`signers) in tx`signatories` fused with
`+/`/`&/`), and cardalog's relation families (`tx_output/2`,
`count/2`, `sum/3`, the at-script mirrors). The genuinely missing,
substrate-proven, additively shippable slices were TWO, and this lane
ships both:

**Ship 1 — cabol total-count probes (`count-tx-inputs`,
`count-tx-outputs`; commit `d111dfd9b`).** The CBL-31 probe family
counted entries KEYED by script/address/asset; CU-214's cabol bullet
names the exact missing probe: "no total output-count probe (only
at-script/at-full-Address variants), no list length". The two new CALL
spellings return the exact element count of `txInfo.inputs` /
`txInfo.outputs` — the list-length walk proper (`UnListData`, then a
`fix` fold adding one per element; elements are NEVER inspected — a
count is a length, not a validation, unlike the at-script counts that
unpack each element's TxOut). A non-list field faults `UnListData` —
fail-closed, never a zero count. Value-level matrix on concrete V3
TxInfos, the exactly-one-total-output REJECT leg, the non-list
fail-closed, the codegen delta, and located misuse diagnostics
(257/257 in the suite).

**Ship 2 — karda list-length operator `count[<byte-list>]` (commit
`470c742fd`).** The locked karda surface could walk a byte-list datum
field for MEMBERSHIP (the `LInVec` stack) and reduce a Boolean vector
(`+/`/`&/`, KRD-08) — but the LENGTH did not exist: the
"signers_nr >= threshold" / "length > 0" guards of CU-061/CU-082/CU-230
have no spelling. `count[...]` (q's count in its bracket application)
is the length walk proper over `TBytesList` operands (a datum's
`T_list` field, `tx`signatories`) and unchecked datum fields
(fail-closed at the untag). Elements are never read — the value suite
discriminates count from the membership-sum on ONE context (signers
`[a; a; dud]`: count = 3, `+/` membership = 2). Scalars, Booleans,
vectors, and value views refuse located (`KARD-E2828` naming the law).
The spelling is strictly additive: bare `count` stays a plain NAME
(the corpus's established `count:+/signed; enough:count>=...` idiom
keeps its exact parse shape — FC03's canonical threshold reading), and
`count[` was the user-lambda-call refusal before this lane, so no
pre-existing program parsed the new form.

**Record — cardalog, pascard, adabasic.** The remaining class forms
for these languages are carrier designs, not bounded surface work:
cardalog's missing shapes are indexed context access (`list.at` with
expect-Some, CU-052), datum-list traversal relations, and drop/tail/
recursion (CU-047) — relation-schema extensions (CLG-15's recorded-gap
law; the compile gate for locked modules is itself recorded-with-design
per CLG-25, so new surface there would be check-route-only).
pascard/adabasic are flat surfaces with no list VALUES at all
(PAS-15(6)/(8); ABA-13/ABA-08/ABA-20) — a list carrier for either is a
substrate design (the WO's own example of a future-campaign carrier).

**No row flips.** The two landed forms are new surface; every census
bullet's blocking set has other members still missing (§5), and all
corpus artifacts of the touched rows are byte-frozen (accepted) or
keep their no-export/refusal posture (recorded-gap) — goal §0.7. The
corpus step is therefore note sharpening only: CU-214 (cabol bullet)
and CU-230 (karda bullet) now name the landed slice beside their
remaining forms; `R4CL-dispositions.json` carries the ledger note
refresh for the one flippable row (CU-230 karda, disposition stays
`recorded-gap`).

Commits (on `family/r4cl-res01`, in order):

1. `d111dfd9b` — residual-closure(R4CL): the cabol total-count probes —
   count-tx-inputs / count-tx-outputs
2. `470c742fd` — residual-closure(R4CL): the karda list-length
   operator — count[<byte-list>]
3. `ac4f0b858` — residual-closure(R4CL): corpus note sharpening for the
   two rows the class forms touch
4. this report commit

## 2. The census

`python3 scripts/test/family/gap_census.py` at the dispatch HEAD
(`e582c2e00`): units 154, bullets 8122; **list-traversal 124** (the
goal's class card said 194 at goal-authoring time — the census is
expected to DROP as waves re-express; earlier waves already did).
Per language (the patterns of `gap_census.py` as seed, every gated
bullet then hand-read — full listing extracted to /tmp and reviewed):

| language | bullets | dominant named blockers |
|---|---|---|
| cabol | 52 | "no list-length intrinsic (CBL-25)" + OCCURS fixed-bound walks + dynamic-count scans |
| pascard | 19 | PAS-15(6) collection access + PAS-15(8) Option/expect-Some partial lookups |
| adabasic | 16 | ABA-13 no iteration + ABA-08 no tx-output access + ABA-20 no list values |
| karda | 17 | KRD-15(5)/(6) ledger/redeemers views + positional `list.at` + folds/early return (KRD-07) |
| cardalog | 20 | indexed context access (list.at + expect-Some), datum-list relations, drop/tail/recursion (CLG-15) |

Mesh edges (bullets shared with sibling classes; counted by both):
positional-I/O (the `list.at`/index bullets CU-052/059/083/084/085/087
across languages — indexing is the R4PI class, traversal-length is
this one); value-multi-asset (the sum/count-over-VALUE walks CU-088/
CU-094/CU-062 — carried by CBL-31/KRD-20 value probes, not length);
map-operations (CU-083's "TxInfo fields 6/9 rendered as Maps");
script-parameterization (CU-144's signer tables — R4-P1/P2 landed);
higher-order-callbacks (CU-162/CU-165's recursive interpreters —
KRD-07/CLG-15 recursion, the CC-0238 posture).

Sub-form decomposition behind the ship-or-record decisions:

| sub-form | cabol | karda | cardalog | pascard | adabasic |
|---|---|---|---|---|---|
| context-list total count / length | **SHIPPED** (`count-tx-inputs/outputs`) | views carry keyed counts; total count = `count[tx`signatories]` (shipped); inputs/outputs totals have no view spelling — recorded remainder | `count(tx_output(_,_),N)` approximates payee-keyed counts; total count over ALL outputs is not a relation — recorded | no list values — recorded | no list values — recorded |
| datum-list length | OCCURS tables are static (declared bound); runtime length not retained — recorded | **SHIPPED** (`count[datum`field]` over T_list fields) | datum lists not exposed — recorded | — | — |
| positional indexing | `value-of-nth-*` + CBL-32 guard already carried | unattested (CU-230/CU-087) — recorded | no indexed relation (CU-052) — recorded | PAS-15(6)/(8) — recorded | ABA-13 — recorded |
| element-wise folds/recursion | PERFORM loops to declared bounds (carried, bounded) | KRD-07 bars policy-code walks — recorded | CLG-15 recursion — recorded | PAS-15 gaps — recorded | ABA-13/20 — recorded |

## 3. Semantics tables for the new forms

### cabol: `count-tx-inputs` / `count-tx-outputs`

| aspect | law |
|---|---|
| spelling | `CALL "count-tx-inputs" RETURNING WS-N.` / `CALL "count-tx-outputs" RETURNING WS-N.` — no USING params, one RETURNING integer (exact CBL-31 probe shape); misuse is a located compile error |
| lowering | `txinfo_list_count_lookup` (src/cps/transform_v3_helpers.ml): extract TxInfo field (inputs 0 / outputs 2) → `UnListData` → one `fix` walker per probe, accumulator +1 per element; elements never inspected (no `HeadList`/`UnConstrData` on the walk) |
| empty side | reads 0 (the fold's zero seed) |
| non-list field | `UnListData` faults the CEK — fail-closed, never a zero count |
| composition | guard a datum/redeemer-supplied index against the count BEFORE a `value-of-nth-*` read (CBL-32's law, now with a total-count guard); the exactly-one-total-output leg is `IF WS-OUTS IS NOT EQUAL TO 1 REJECT BECAUSE "…"` |
| additive-only | two new dispatch-table names; every existing CALL spelling, lowering, and artifact route unchanged (sweep drift 0) |

### karda: `count[<operand>]`

| aspect | law |
|---|---|
| spelling | `count[datum`signers]`, `count[tx`signatories]` — q's count in its BRACKET application; the operand parses at expression level inside the brackets. BARE `count` is a plain name (binder head AND name read: `count:+/signed; enough:count>=datum`threshold` keeps its exact parse shape); `count[` was the user-lambda-call refusal before this lane — strictly additive |
| operand law | `TBytesList` (a datum's `T_list T_bytes/T_pub_key_hash/T_script_hash/T_string` field, `tx`signatories`) or `TUnknown` (an unchecked datum field); result `Integer` |
| refusals (located) | any other operand type: `KARD-E2828` at the `count` span — "count[...] reads the length of a byte list (a datum's list-typed field, tx`signatories); this operand is <type> — a count is a length, not a sum or a validation (KRD-08; the +/- reductions own vectors) [round-1 text said "and unknown-width integer lists"; SUPERSEDED, see Fix round 2: that path does not compile]" (pinned for Integer field, PosixTime view, Boolean, membership vector) |
| lowering | `emit_as_list` repr consult (the signatories view arrives the UNTAGGED list — RList; a datum list field untags ONCE here — RData), then a `fix` fold accumulator +1 per element; elements never read; the increment binds INSIDE the walker body (a let from outside the fix lambda is a free variable after CPS optimization — the value test caught exactly that shape during development) |
| empty list | counts 0 (the `>0` guard fires) |
| non-list runtime value | faults the untag — fail-closed, never a zero count |
| count ≠ membership-sum | signers `[a; a; dud]`, tx signed by `[a]`: `count` = 3, `+((datum`signers) in tx`signatories)` = 2 — a `>=3` quorum accepts under count and rejects under the membership walk on the SAME context (pinned both directions) |

## 4. Test evidence (real tails)

All commands serialized (`DUNE_CACHE=enabled direnv exec . … -j 1`) in
this worktree at the lane head.

- `dune build -j 1` — **exit 0** (full workspace).
- cabol suite: `_build/default/test/test_call_cps.exe` →
  `Ran: 257 tests in: 0.26 seconds. OK` (exit 0; 252 pre-existing +
  5 new `test_r4cl_*`). Pins: (a) the value matrix — 0+0 / 1+2 / 3+1
  exact totals on concrete V3 TxInfos whose elements are PLAIN INTEGERS
  (`I 0`, not TxOut shapes — the no-element-inspection law pinned at
  the value level: a walker that unpacked elements like the at-script
  counts do would fault `UnConstrData` on every element); (b) the
  exactly-one-total-output leg — accepts at 1 output, rejects at 0 and
  2 (CU-214's shape); (c) non-list inputs field (an `I 7` in the list
  slot) — `Failure` outcome, never a zero count; (d) codegen delta —
  exactly one `PUnListData` + one `PNullList` + one `fix` per probe,
  elements never unpacked; (e) located misuse — `count-tx-inputs
  takes no USING params and requires a RETURNING variable` at
  17:8 for both probes (the RETURNING-only form is the VALID usage —
  no-param probes take none).
- karda suite (new `test/karda/test_karda_count_route.ml`):
  `Ran: 11 tests in: 0.11 seconds. OK` (exit 0). Pins: three
  check-positives (datum list field, `tx`signatories` view, and the
  `count:`-binding composition), four located diagnostics
  (`KARD-E2828` at the count span: Integer field line 4, validity view
  line 4, Boolean line 4, membership vector line 5), and four
  value-level matrices — the declared-length law (2-of-2 accepts with
  NOBODY signed; 1-of-2 rejects; empty rejects `>0`), the
  count-vs-membership discriminator (above), the signatories-view
  count (`=2` accepts at 2, rejects at 1 and 0 — the RList repr law),
  and the non-list field fail-closed.
- karda directory: `dune test -j 1 test/karda/` — **exit 0** (all
  executables, including `test_karda_locked_route.exe` →
  `Ran: 43 tests in: 0.33 seconds. OK` — the pre-existing
  `count:+/signed; enough:count>=...` idiom suites unchanged).
- CLI probes: `dune exec karda -- check /tmp/r4cl_count_probe.karda`
  (count over `datum\`signers` composed with the membership idiom) →
  `ok` exit 0; the scalar probe → `KARD-E2828 line 4, column 5-line 4,
  column 10: count[...] reads the length of a byte list …` exit 1;
  FC03's canonical `port.karda` → `ok:` exit 0 (its bare-`count`
  reads unaffected).
- **Full failure-set gate**: `dune build -j 1` exit 0, then
  `dune test -j 1 --force` (full workspace, forced) — exit 1 with the
  failure signatures extracted by the lane-merge regex
  (`^Error: ([^:]+:\d+):`): **all 17 reproducible base signatures
  present** (`constant provenance:{6,7}`, `CPS producer
  seams:{0,1,10,11,12,13}`, `flagship-envelope:5`,
  `adabasic-installed-api:{0,1,8}`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`, `a4g-fc05-residual:12`);
  `reg-c07-lexer-columns:15` (base-ruled, the default-TMPDIR
  contention class) did NOT fire in this run — the record allows it,
  none requires it. The only non-base lines were `driver-d2:{6,8,9,
  10,11,13,15}` — the suite's own 1.000-second per-route wall-clock
  law (`route-timeout: r000: route exceeded 1.000 seconds …`)
  **discriminated per the one-rerun law**: solo rerun →
  `Ran: 50 tests in: 11.93 seconds. OK`, exit 0, at this lane's head.
  **Zero standing NEW signatures.**
- Sweeps, before AND after: `python3
  scripts/test/family/route_sweep.py --langs <lang> --out …` for all
  five languages — **cabol/karda/cardalog/pascard/adabasic: 154 rows,
  HOLD 154, IMPROVE 0, REGRESS 0** at both runs; per-row verdict
  comparison before→after: **zero drift in all 770 rows** (additive-only
  holds: no corpus artifact spells the new forms).

## 5. Fixture pin check

Before and after byte-identical (all five, `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before → after (all `dune exec <lang> -- <cmd> <fixture>`,
serialized; the after run executes this lane's built binaries):

| route | before | after |
|---|---|---|
| `cabol parse …cabol` | 0 | **0 (unchanged)** |
| `pascard parse …pascard` | 0 | **0 (unchanged)** |
| `adabasic parse …abas` | 0 | **0 (unchanged)** |
| `karda check …karda` | 0 | **0 (unchanged)** |
| `cardalog check …clog` | 0 | **0 (unchanged)** |

## 6. Per-class verdict

| language | verdict | why |
|---|---|---|
| cabol | **shipped** (the context-list total-count slice) + recorded remainder | `count-tx-inputs`/`count-tx-outputs` land the total-count half of CBL-25's list-length gap; the datum-table runtime length (OCCURS is a static declaration) and element-wise policy folds past declared bounds stay recorded |
| karda | **shipped** (the byte-list length slice) + recorded remainder | `count[...]` lands the length over `T_list` datum fields and tx views; positional indexing, redeemers/reference-input views, element-wise policy folds, and recursion stay recorded (KRD-15/KRD-07) |
| cardalog | **recorded posture** | the missing shapes (indexed `list.at` access, datum-list relations, drop/tail/recursion) are relation-schema carriers — CLG-15 recorded gaps; a carrier design is future-campaign work at this scale (and the locked-module compile gate is itself CLG-25 recorded-with-design) |
| pascard | **recorded posture** | the flat surface has no list values (PAS-15(6)/(8)); a list carrier is a substrate design |
| adabasic | **recorded posture** | same flat-surface law (ABA-13/ABA-08/ABA-20) |

Rows: **0 accepted flips, 1 ledger note refresh** (CU-230 karda,
`recorded-gap` unchanged), 2 LIMITATIONS bullet sharpenings with
`## R4CL provenance` lines (CU-214 cabol, CU-230 karda). The sharpened
notes name the landed slice AND the row's remaining forms — no bare
"honest residual" survives in anything this lane touched.

## 7. Uncertainties / findings

1. **The `count` keyword near-miss (design finding).** The first draft
   spelled the operator as a prefix keyword (`count <expr>`), which the
   value tests caught breaking the corpus's own canonical idiom:
   `enough:count>=datum`threshold` re-parses `count` as the operator
   and refuses at the `>=` (KARD-E2801). The landed spelling — q's
   count in its BRACKET application — is strictly additive (bare
   `count` is a name everywhere it was a name before; `count[` was the
   ECall refusal), and the suite pins the composition
   (`test_check_count_still_a_legal_binding_name`). The additive-only
   law has teeth exactly here.
2. **Cabal free-variable catch.** The first cabol walker bound its
   +1 increment OUTSIDE the fix lambda; the CPS well-formedness check
   refused the compiled program (`[BE-CPS-WF] Free variable in CPS …
   r4cl_cti_one_8`). The value test caught it on the first run; the
   increment now binds inside the walker body. Recorded as the
   value-level discipline working as intended.
3. **driver-d2 under the full gate.** The 7 `driver-d2` signature
   lines are the suite's 1.000-second per-route wall-clock law under a
   serialized full run on this host — green solo (50/50, 11.93 s) at
   this lane's head, the same class the R3-XK lane proved standing at
   ITS branch point and recorded inconclusive. No assertion weakened,
   no timeout changed. Flagged for the controller: the full-gate
   environment remains slower than the wave-close environments that
   recorded driver-d2 green.
4. **CU-214's sharpening is LIMITATIONS-only by ledger law.** The
   apply-dispositions script refuses entries for non-flippable rows
   (state accepted, no honest-residual marker), so CU-214's accepted
   ledger note is untouched; the sharpening lives in the unit's
   LIMITATIONS.md + VERIFICATION.md provenance line. The one flippable
   touched row (CU-230 karda) carries the ledger note refresh in
   `R4CL-dispositions.json`.
5. **`count[tx`signatories]` composes, but the karda inputs/outputs
   totals stay recorded.** KRD-20's views are keyed reads
   (`count_at`), not list values, so `count[tx[...]]` refuses (a view
   is an Integer read, and the refusal is pinned) — the inputs/outputs
   total-count half of karda's class would need list-valued views
   (a KRD-20 extension). Recorded as the honest boundary of this
   lane's karda ship; cabol carries that half.
6. **No coverage ledgers touched by this lane** beyond the scripted
   path (`R4CL-dispositions.json` is lane-owned; the ledger flip
   itself is the controller's scripted `apply-dispositions.py` run at
   merge, per goal §0.7).
7. **Register numbering race.** The tails checked per the WO: CBL-41 /
   PAS-26 / ABA-36 / KRD-29 / CLG-28 (all verified in this worktree).
   Same-stage sibling census lanes may propose CBL-42/KRD-30 in
   parallel; the controller owns the final numbers.

## 8. REGISTER PROPOSAL

Verbatim, ready to paste (controller applies; numbering assumes
same-stage siblings may race — drafted as **CBL-42** against the
verified cabol tail CBL-41, and **KRD-30** against the verified karda
tail KRD-29).

---

**CBL-42 — The total-count probes: `count-tx-inputs` /
`count-tx-outputs` are the context-list length reads.** The CBL-31
probe family extends with the two no-param spellings `CALL
"count-tx-inputs" RETURNING WS-N.` and `CALL "count-tx-outputs"
RETURNING WS-N.` — the exact element count of `txInfo.inputs` /
`txInfo.outputs` (the list-length walk proper; elements are never
inspected — a count is a length, not a validation). An empty side
reads 0; a non-list field faults the script (fail-closed — never a
zero count); the probes compose with CBL-32's guard law: compare a
datum/redeemer-supplied index against the count BEFORE any
`value-of-nth-*` read. DO (the exactly-one-total-output leg):

```cobol
               CALL "count-tx-outputs" RETURNING WS-OUTS.
               IF WS-OUTS IS NOT EQUAL TO 1
                  REJECT BECAUSE "expected exactly one total output"
               END-IF.
```

DON'T: key the total counts (the at-script/address-keyed probes of
CBL-31 own entry selection — the total counts own the SIDE); treat a
count as a presence test for a specific entry (use the keyed counts);
or read `value-of-nth-*` with a datum index unguarded against
`count-tx-inputs`/`count-tx-outputs` (CBL-32).

**KRD-30 — The list-length operator `count[...]` counts a data list;
bare `count` stays a name.** DO: read the number of elements of a
data-list value — a datum's list-typed field
(`n:count[datum`signers];` over a `T_list T_pub_key_hash` field), a
Constr field list, the signatory view
(`ns:count[tx`signatories];`), or an unchecked datum field — and
consume it in the usual integer comparisons/compositions. The length
walk inspects no elements: `count` is a length, not a sum or a
validation — the `+/-&/` reductions own Boolean membership vectors
(the KRD-08 division of labor, e.g. `signed:(datum`signers) in
tx`signatories; c:+/signed;`), while `count[...]` reads nothing per
element. Do NOT offer `+/` or `&/` over an unchecked datum list as a
working form: the checker accepts it but it does not compile at this
head (`KARD-E2801 ... [BE-CPS-WF] Free variable in CPS (compiler bug):
lk_red_head_NN`; see Fix round 2). An empty list counts 0; a non-list operand
faults the CEK at the untag — fail-closed, never a zero count.
Scalars, Booleans, membership vectors, and `tx[...]` views refuse
located (`KARD-E2905`: "`count` counts a data list (a signatory
list, Constr fields, or an unchecked list field)" — a view is a read,
never a traversal). Operand law (landed): `TBytesList | TDataList |
TUnknown`. The bracket application `count[...]` is the documented
spelling (the landed M4 prim also accepts juxtaposition, as in
`count constrFields ctx`redeemer`); `count` NOT applied is never the
operator — it stays an ordinary name, so the canonical threshold idiom
`count:+/signed; enough:count>=datum`minNumSignatures` keeps its exact
reading, and a bare `count` read with no binding refuses (`KARD-E2821`).
DO (the declared-quorum guard, CU-061's
`signers_nr >= threshold` shape):

```
n:count[datum`signers];
require["no signers declared";n>0];
require["quorum of declared signers";n>=datum`threshold];
```

DON'T: read `count` unapplied expecting the operator (`n:count;`
refuses `KARD-E2821`, "primitive `count` is not a value: call it, as
in count[...]"); count a vector or a view (`count[signed]`,
`count[tx[`validity;`from]]` refuse — reduce the vector, read the
view); call the prim after binding the name — under KRD-06's ordering
law a program VALUE binding named `count` shadows the prim, so a
`count[...]` call after `count:+/signed;` refuses located
(`KARD-E2905` — "bound to data, not a function"); when both appear,
call the prim first (`c2:count[datum`signers]; count:+/signed; …`
checks green); or substitute the membership sum for the length:
signers `[a; a; dud]` count 3 while `+/((datum`signers) in tx`signatories)`
counts 2 — a `>=3` quorum is TRUE under one and FALSE under the other
on the same context (the value-pinned discriminator).

---

*Prepared by the R4CL lane worker; expect an independent GLM-5.3
review per COMMON-LAWS.*

---

## Re-base (2026-10-13) onto the explicit-purpose landing a0cb5da33

Per the steering law (no lane merge on old-base gates), the lane branch
`family/r4cl-res01` merged the landed head `a0cb5da33` (295f9c27e staging
merge + af0ddcd03/612f1c1e0 explicit-purpose commits + the a0cb5da33
record correction) and re-ran every gate on the merged tree. Merge
commit: `bceed3edf` (parents `1f6c7ad21` lane × `a0cb5da33` upstream).

**Conflicts resolved (one text conflict).** The landing's ep-karda M1-M4
series split the 3364-line `src/karda/locked_surface.ml` into
`Locked_lex/Locked_parse/Locked_check/Locked_resolve/Locked_program/
Locked_emit/Locked_decode` (-3186 lines) — exactly the body this lane's
`count` operator had been authored into. Resolution, byte-exact to the
landed file (verified `git diff a0cb5da33 -- src/karda/locked_surface.ml`
empty):

- The lane's karda count machinery is NOT re-added as a parallel lowering
  path. The landed surface already ships the identical capability as an
  M4 EXPRESSION PRIM: `count[...]` parses as an `ECall` (no keyword
  token), `Locked_prim.expression_prims` gates it, `Locked_check`
  `check_prim_call` lowers it to `LCount` (operands `TBytesList`,
  `TDataList`, `TUnknown` — the lane's union plus Constr fields), and
  `Locked_emit.list_length` is the same never-inspect-elements fix walk
  this lane authored. One spelling, one path.
- `test_karda_count_route.ml` migrated faithfully per REAL test output on
  the merged tree (11 ran, 5 failed, failures = code/path only):
  the four non-list diagnostics now assert the landed call-misuse code
  `KARD-E2905` at the call span (was the lane's dedicated-parse
  `KARD-E2828` — retired for count by the prim path); the corpus
  threshold idiom keeps its check-positive; the operator+binding compose
  asserts the landed KRD-06 order law (a program VALUE binding named
  `count` shadows the prim, so the prim call must precede it — a new
  diag asserts the shadowed call refuses located). Value-level law
  unchanged and green: **13/13 OK** (the length-vs-membership
  discriminator, declared-size quorum, empty-list guard, signatories
  view, fail-closed non-list all pass against the landed prim).
- Everything else auto-merged intact: the lane's CABOL CPS ship
  (`count-tx-inputs`/`count-tx-outputs` + `txinfo_list_count_lookup`,
  `transform.ml:3396/3413/4270-4271`, `transform_v3_helpers.ml:5946`)
  and its tests coexist with the upstream-migrated CBL-41 samples in
  `test_call_cps.ml` — **258/258 OK**. The lane touched no corpus
  `.cabol` artifact and no PasCard machinery, so the landing's
  purpose-paragraph/TAG migration and the ep_* compiler switch needed no
  lane-side corpus or PasCard porting.

**Gates on the merged tree (`bceed3edf`), serialized, `DUNE_CACHE=enabled`:**

- `dune build -j 1` — **exit 0**. (First attempt failed on the stale
  pre-merge `_build` — inconsistent `Cabol_uplc__Uplc_ast` assumptions +
  missing `Cabol_pascard__Ep_compile`; clean rebuild green.)
- Full failure-set gate: `dune test -j 1` (full workspace, two runs +
  solo discriminators). Run 1: 30 signatures vs the 18-record. All 18
  base signatures accounted for (13 fired; `adabasic-installed-api:
  {0,1,8}`, `pascard-pc03-installed-api:0`, `reg-c07-lexer-columns:15`
  did not fire — the record allows, none requires). Non-base:
  (a) 16 `driver-d2:*` — the known wall-clock/spin flake class
  (`test/family_driver/test_driver_d2.ml`, 1.000 s per-route law);
  discriminated: failing case set MOVES across runs (`:8`/`:27`/`:33`),
  root cause of the persistent-looking tail identified as leaked
  un-reaped suite processes spinning ~90% CPU across runs (killed, all
  this session's own); after cleanup the solo rerun on the merged tree
  is **50/50 OK in 11.38 s**; and on a PRISTINE `a0cb5da33` worktree
  under the same wave contention the suite does not even complete
  (spins ≥14 min) — the class is host/environment, present upstream,
  untouched by both merge sides (no `family_driver`/driver files on
  either side). (b) `reg-c07-lexer-columns:16` — the FIX3 sibling of the
  base-ruled `:15`, same shared-temp-file class
  (`test/reg_C07_lexer_columns.ml:622-626`, fixed name
  `reg-c07-fix3.cabol` under `Filename.get_temp_dir_name()`); solo on
  the merged tree: **17/17 OK under BOTH fresh and default TMPDIR**.
  **Zero standing NEW signatures.**
- Full route sweep: `python3 scripts/test/family/route_sweep.py --out
  …/sweep-r4-r4cl-rebase-merge.jsonl` — **770 rows, HOLD 770, IMPROVE 0,
  REGRESS 0** (all five languages 154 HOLD each; zero drift).
- Fixture pins: **5/5 byte-equal** the recorded stage-0 pins
  (`fixture-pins-stage0.txt` carries the landing's NEW cabol pin
  `8d249a7e…`; verified `shasum -a 256` against all five
  `test/family/locked_fc01/family_vesting_claim.*`).
- Five locked-fixture route exits (installed binaries, the sweep's own
  invocation): `cabol parse` / `pascard parse` / `adabasic parse` /
  `karda check` / `cardalog check` on
  `test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,
  karda,clog}` — **all exit 0** (the cabol fixture parses clean WITH its
  landed purpose paragraph — the new pin's text through the landed
  route).

## Fix round 1 (2026-10-13)

Round-1 review verdict REVISE (dossier `lode/critical-review/
residual-closure-r4/r4cl/REVIEW.md`, finding 1, MEDIUM): the
verbatim-ready §8 KRD-30 register text was stale against the merged
surface. Report-only edit; the round-1 text stays in git history at
`7ba3f2a7a`. The dated re-base section above still governs every
pre-rebase narrative (review INFO items 2-3); nothing here contradicts
it. CBL-42 is unchanged. No source, test, register or ledger file was
touched, and no build was run (the prebuilt `karda_main.exe` was used).

What changed in §8 KRD-30 (lines ~342-385):

1. **Diagnostic code.** `KARD-E2828` replaced by `KARD-E2905` with the
   message the compiler prints (`src/karda/locked_check.ml:607-614`,
   `code_call_misuse` = `KARD-E2905` at `src/karda/locked_ast.ml:45`;
   pins `test/karda/test_karda_count_route.ml:277,288,297,307,313`).
2. **KRD-06 ordering law.** New DON'T clause: a program VALUE binding
   named `count` shadows the prim, so `count[...]` after
   `count:+/signed;` refuses; call the prim first (pins
   `test_karda_count_route.ml:258-281`, tests
   `compose-with-the-binding` and `diag-count-shadowed-prim`).
3. **Operand law.** Heading and DO reworded from "byte list" to the
   landed superset `TBytesList | TDataList | TUnknown`
   (`locked_check.ml:607-609`): byte lists, Constr field lists
   (`count constrFields ctx`redeemer` is pinned in
   `test/karda/test_ep_karda_m4.ml:546`), and unchecked datum fields.
4. **Second stale claim found while probing (not in the dossier).** The
   draft text said bare `count` spelling "reads a NAME and refuses
   unknown-name" and that brackets are the ONLY spelling. False at the
   landed surface: `n:count datum`signers;` checks green (the M4 prim
   also applies by juxtaposition; m4 tests use it). Reworded: brackets
   are the documented spelling; juxtaposition also works; `count`
   unapplied is never the operator (`KARD-E2821` when read with no
   binding; a `count:3` binding still checks green).

Probes (`karda check`, prebuilt `_build/default/src/karda/karda_main.exe`,
MultisigDatumV1 spending-validator template of
`test_karda_count_route.ml:199-210`; files under the session scratchpad
`takeover/r4cl/`):

| probe body | result |
|---|---|
| `n:count[datum`signers]; require[..;n>0]; require[..;n>=datum`threshold];` | `ok`, exit 0 |
| `ns:count[tx`signatories]; require[..;ns>=datum`threshold];` | `ok`, exit 0 |
| `count[datum`threshold]` (scalar) | exit 1: `KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is Integer` |
| `count[tx[`validity;`from]]` (view) | exit 1: same text, `this argument is PosixTime` |
| `count[1b]` | exit 1: same text, `this argument is Boolean` |
| `count[signed]` (membership vector) | exit 1: same text, line 5, `this argument is a Boolean vector` |
| `signed:..; count:+/signed; n:count[datum`signers];` | exit 1: `KARD-E2905 line 6, column 5-line 6, column 10: `count` is bound to data, not a function: only lambdas, projections and types apply` |
| `signed:..; c2:count[datum`signers]; count:+/signed; enough:count>=datum`threshold; ..` | `ok`, exit 0 |
| canonical `count:+/signed; enough:count>=datum`threshold` only | `ok`, exit 0 |
| `n:count datum`signers;` | `ok`, exit 0 (juxtaposition accepted) |
| `n:count;` | exit 1: `KARD-E2821 line 4, column 5-line 4, column 10: primitive `count` is not a value: call it, as in count[...]` |
| `count:3; require[..;count>0];` | `ok`, exit 0 |

Not run: any build or test suite (report-only round); the earlier
round-1 gate results in this report stand unchanged because no
non-documentation file changed. The untracked re-base sweep artifact
`sweep-r4-r4cl-rebase-merge.jsonl` is left as found (outside this
round's report-only scope).

## Fix round 2 (2026-10-13)

Round-2 review (`lode/critical-review/residual-closure-r4/r4cl/REVIEW-R2.md`,
new finding, MEDIUM): the verbatim-ready §8 KRD-30 text said the
reductions own "unknown-width integer lists" and that `+/` over such a
list UnIData-sums each element. That path does not compile at this
head. The reviewer's three points of fix round 1 are resolved. Report-only;
no source, test, register or ledger change; no build.

Changed lines: §8 KRD-30 (lines ~349-355) now says the reductions own
Boolean membership vectors, keeps "count[...] reads nothing per element",
and tells the register NOT to offer a reduction over an unchecked datum
list as a working form (with the diagnostic). The round-1 phrase quoted
in the §3 refusal-message table (line 148, pre-rebase narrative that
quoted a retired E2828 message) is marked SUPERSEDED in place. Other
occurrences searched (`UnIData`, `unknown-width`, `unknown`,
`TUnknown`, `reduction`, `+/`): lines 47 and 54 mention `+/` only over
membership vectors (true); lines 51, 147, 347, 416 and the §re-base
and fix-round-1 text concern `count` over TUnknown, which does
compile (`count[datum`data]` checks green per the review); no other
statement of the unknown-list-sum claim exists.

Probes (`karda check`, `_build/default/src/karda/karda_main.exe`),
reviewer files under `scratchpad/takeover/codex/r4cl-probes/`. All three
exit 1 with identical output:

```
CPS optimizations: 7 substitutions
KARD-E2801 line 3, column 1-line 3, column 11: error: [BE-CPS-WF] Free variable in CPS (compiler bug): lk_red_head_68
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

- `probe-unchecked-sum.karda`: `s:+/datum`data;` (StakeDatumV1.StakeDatum)
- `probe-unchecked-all.karda`: `a:&/datum`data;`
- `probe-bound-unchecked-sum.karda`: `xs:datum`data; s:+/xs;`

Boolean membership vectors still work (MultisigDatumV1 template,
`signed:(datum`signers) in tx`signatories;`; scratchpad
`takeover/r4cl/`): `c:+/signed;` and `enough:&/signed` shapes each
print `ok: ...` and `CPS optimizations: 9 substitutions`, exit 0.

The compiler defect itself is NOT fixed by this lane. It predates the
lane (the reduction walker in `src/karda/locked_emit.ml` ~680-696
allocates `lk_red_head` and uses it in the UnIData step without ever
binding it with HeadList; the checker accepts `TUnknown` at
`locked_check.ml:396-397`). It is handed to the controller as a separate
defect: reductions over a TUnknown list.
