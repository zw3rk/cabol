# Lane K4 report — karda KARD-E2826 ×9 (schema-field residuals)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-k4-res01`, branch `family/k4-res01`,
base = R0 baseline HEAD `c28eeb4ee`. Common laws:
`work-orders/COMMON-LAWS.md`; work order `work-orders/WO-K4.md`. All
commands below ran in this session, serialized per the host-load law
(`DUNE_CACHE=enabled direnv exec . …`, `-j 1`).

## Summary

All 9 rows reached terminal states: **5 accepted** (route exits 0 on the
rewritten artifact) and **4 recorded-gap** (the artifact stays refused, and
the note names the exact blocking form plus the unblocking stage). The
E2826 class is "a schema-typed datum read names a key outside the imported
record's declared field set" (`locked_surface.ml:1181-1190`, the
`field_at`/`refuse` datum-key arm). The drift is artifact-side in 5 rows and
was fixed by aligning reads to declared fields — 4 same-position/same-type
key renames plus 1 import re-target to the unit's own mined module. In the
other 4 rows the needed field exists in NO installed module's declared set;
since `src/family_datums/` (the mined module set) is outside every lane's
ACL, extension is a queued controller decision, and forcing a rename to an
unrelated declared field would have substituted a different policy slot —
the exact silent acceptance the success law forbids. No compiler surface
changed: no `src/karda/` or `test/karda/` edits, no new forms, no new
refusals.

Commits: `32ad90a52` (the 9 rows: 5 `.karda` rewrites + 9 provenance
headings + 4 sharpened LIMITATIONS bullets) and the report/dispositions
commit. No attribution trailers; nothing pushed.

## Per-row verdicts

| row | disposition | the fix / the blocker |
|---|---|---|
| CU-038 upgradable-proxy | **accepted** | `datum\`owner\`` → `` datum`script_owner `` — installed ProxyDatumV1 (mined CU-037 canonical) declares `script_pointer`/`script_owner`; its `alternates` entry records CU-038's naming (logicHash/owner) as the same two-position shape (`src/family_datums/family_datums_data.ml:904-908`). Position-1 PubKeyHash; compiled read is by field index (`locked_surface.ml:1184`), so wire semantics unchanged. |
| CU-041 vesting-aike | **accepted** | `` datum`lock_until `` → `` datum`deadline `` — the fixture-attested VestingDatumV1 canonical `{beneficiary: PubKeyHash; deadline: POSIXTime}` (`family_datums_data.ml:1104-1107`); lock_until is that unlock-time POSIXTime slot under the unit's own recorded three-field shape. KRD-16's pinned strict `>` preserved verbatim (only the key spelling aligns; the rule's content — the strictness mapping — is untouched). |
| CU-043 sundaeswap | **recorded-gap** | Reads `marketOpen` (POSIX-ms open timestamp, pool.ak:26; banner field 7 of 8). Installed PoolDatumV1 declares exactly `{identifier, assets, circulatingLp, bidFeesPer10Thousand, askFeesPer10Thousand, feeManager}` and its own record leaves positions 7/8 unnamed ("per source, not separately named"). No POSIXTime slot exists; unblocks via a controller decision extending the mined module set to name those positions. |
| CU-057 fluidswaps | **recorded-gap** | Reads relocated `deadline` + `owner_ada_pubkey_hash` (KRD-19(3) relocation). Installed SwapDatumV1 declares the mined CU-056 12-field shape (beacon_id…expiration); FluidSwapDatumV1 is name-resolvable but **shape-unrecorded** (empty constructor list, `family_datums_data.ml:574-577`). No installed module carries either key; the Option `expiration` and the byte beacon fields are different policy slots. Unblocks via a controller decision mining this unit's recorded two-field relocation shape `{owner_ada_pubkey_hash: PubKeyHash; deadline: POSIXTime}`. |
| CU-097 mesh-swap | **recorded-gap** | Reads `initiator` (mesh datum Address field narrowed to PubKeyHash). The mesh shape is recorded only as SwapDatumV1's alternate with "no separate field list pinned"; no installed module declares `initiator`. Unblocks via a controller decision mining the mesh SwapDatum shape from this unit's banner. |
| CU-154 plutus-apps vesting | **recorded-gap** | Reads relocated `owner`, `tranche1Date`, `tranche2Date`. Installed VestingDatumV1 declares `{beneficiary, deadline}` — exactly one POSIXTime slot, so no rename can carry two distinct tranche fences; substituting `deadline` would silently re-write the policy. Unblocks via a controller decision adding a per-unit VestingParams relocation shape `{tranche1Date; tranche2Date; owner}`. |
| CU-163 plinth crowdfund | **accepted** | `` datum`recipient `` → `` datum`beneficiary `` — installed CrowdfundDatumV1 is the mined CU-011 canonical; this unit's own record names position 0 `recipient` (the recorded module collision). Position-0 PubKeyHash; field-0 read either way. |
| CU-211 pebble linear vesting | **accepted** | Import re-targeted `VestingDatumV1` → **`VestingV1`** — mined from this unit's OWN clog sibling record ("carries this contract's Vesting state in source field order", `family_datums_data.ml:1114-1118`) and declaring the five-field state `{beneficiary, start, end, total, claimed}` the policy reads; combinator reference → `VestingV1.vesting`. `datum\`start\`` unchanged; `start` is typed integer in the record and PosixTime>integer is the sanctioned integer-family ordering (`locked_surface.ml:1298-1307`). The artifact's banner had falsely claimed VestingDatumV1 declares the five fields — that misattribution WAS the drift. |
| CU-235 imperator | **accepted** | `` datum`pkh `` → `` datum`beneficiary `` — BeneficiaryDatumV1's single declared field; its `shape_source` cites this very unit's record for the name `beneficiary` (`family_datums_data.ml` BeneficiaryDatumV1 entry). Position-0 PubKeyHash; field-0 read either way. |

Why the 4 refusals are correct work, not incomplete work: KRD-06 pins
"unknown keys fail checking; there is no fallback", and the class card's fix
is field alignment "with the fields the imported record actually declares".
In these 4 rows the record genuinely lacks the field (verified against every
module in `family_datums_data.ml` — no `fname = "tranche*" / "initiator" /
"owner_ada*" / "market*"` anywhere), and the register sanctions no
lane-side module extension (`src/family_datums/` is outside the WO ACL,
which lists only `src/karda/`, `test/karda/`, the lane's artifacts and
records). Renaming a read to an unrelated declared field would have produced
a route-exit-0 artifact whose policy reads a different value — a forced
flip. Each sharpened note names the field, the declared set it misses, and
the unblocking stage (a queued controller decision).

## Semantics table

No new surface form shipped, so there is no new-form semantics table. For
the five rewrites the semantics claim is: datum reads compile to
`LDatumField (index, ftype, key)` where index is the field's position in the
DECLARED record (`src/karda/locked_surface.ml:1172-1184`), so a rename to
the declared name of the same position is wire-equivalent, and CU-211's
re-target changes the declared schema to the record that actually declares
this contract's state (its fence `tx[\`validity;\`from]>datum\`start\`` now
reads declared field 1, integer — sanctioned integer-family ordering).
Evidence beyond `check`: all five accepted artifacts also exit 0 on
`dune exec karda -- compile` (UPLC emitted, run this session — exits listed
under Test evidence).

## Test evidence (real commands and tails)

- Before-routes (baseline, all 9 refuse):
  `DUNE_CACHE=enabled direnv exec . dune exec karda -- check <artifact>` —
  all exit 1 with KARD-E2826 at exactly the WO's line/col; e.g. CU-038:
  `KARD-E2826 line 93, column 65-line 93, column 71: unknown datum key
  \`owner\`: the declared datum type ProxyDatum declares no such field
  (KRD-06: unknown keys fail checking; there is no fallback)`. Full list
  captured at `/tmp/k4-baseline-diags.txt`, byte-identical to
  `sweep-w3-boundary.jsonl` spans in the WO.
- After-routes: the same command on the 5 rewritten artifacts — **all exit
  0** (CU-038, CU-041, CU-163, CU-211, CU-235); the 4 gap rows re-run exit 1
  with byte-identical diagnostics.
- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- Full suite: `DUNE_CACHE=enabled direnv exec . dune test -j 1` — exit 1,
  and the failure-signature set is EXACTLY the base record:
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
  — 17 signatures failing now (`CPS producer seams`, `a4g-fc05-residual`,
  `adabasic-installed-api`, `constant provenance`, `flagship-envelope`,
  `lsp_compile_helper`, `pascard-pc03-installed-api`,
  `test_blaster_theorem_keywords`, `threshold-v2`), 0 NEW, 0 missing
  (script-diffed against the base file; no rerun needed — no flake
  candidate). No karda suite fails. Log tail:
  ```
  Ran: 3 tests in: 3.70 seconds.
  FAILED: Cases: 3 Tried: 3 Errors: 0 Failures: 1 Skip:  0 Todo: 0 Timeouts: 0.
  DUNE TEST EXIT: 1
  ```
  (that last block is `constant provenance`, a base-recorded failure).
- Route sweep: `python3 scripts/test/family/route_sweep.py --langs karda
  --out /tmp/k4-sweep.jsonl` — **154 rows, HOLD 151, IMPROVE 3, REGRESS 0**.
- Compile route (extra evidence):
  `dune exec karda -- compile <artifact>` exits 0 for all five accepted
  artifacts (UPLC emitted to stdout).

### Sweep accounting — why IMPROVE shows 3, not 5 (disclosed, not hidden)

The sweep classifies against `coverage.jsonl` artifact paths. Six of my
rows' ledger paths are ABSOLUTE controller-repo paths
(`/Users/angerman/Projects/zw3rk/cabol/examples/…`), so the in-lane sweep
runs those against the controller's UNREWRITTEN copies: my two accepted rows
CU-163/CU-235 therefore show HOLD there despite exiting 0 in this worktree
(verified twice by direct route runs, above), and the four gap rows HOLD
correctly (same bytes in both trees). The three rows whose ledger paths are
worktree-relative (CU-038, CU-041, CU-211) show the expected IMPROVE. After
the controller merges this branch, the post-merge sweep at the controller
should show IMPROVE 5 / REGRESS 0 for karda. The ledger itself is
controller-owned; I did not touch it. REGRESS 0 is the gate that matters and
it holds everywhere.

## Fixture pin check (before = after, byte-identical)

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

(`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`,
run before the first edit and after the last gate — identical digests; the
karda pin matches the register's recorded `ad279f33…`.)

Locked-fixture route exits, before AND after (five routes, all unchanged):
cabol `parse` 0, pascard `parse` 0, adabasic `parse` 0, karda `check` 0,
cardalog `check` 0 — matching the QR-wave record in COMMON-LAWS.

## Uncertainties / findings

1. **Sweep ledger path forms** (above): 6 of my 9 rows carry absolute
   controller paths in `coverage.jsonl`, so the in-lane sweep under-reports
   my IMPROVEs. Not fixed (controller-owned ledger); the direct route runs
   in this report are the row-level evidence.
2. **CU-211 import re-target is a judgment call, recorded plainly**: the
   class card's fix is field alignment; for this row the alignment that
   makes every read a DECLARED field is pointing the import at the module
   mined from this unit's own clog record (`VestingV1`), rather than
   renaming `start`→`deadline` — the latter would have read a different
   policy slot (the fixture's deadline is not the vesting start) and would
   have been a forced flip. No register rule forbids importing a different
   INSTALLED module (KRD-14/KRD-22 require exactly that the import resolve
   and the type be declared — both hold). Flagged for the reviewer.
3. **KRD-16's registered DO example spells `datum\`lock_until\`**; after the
   module-census alignment the declared spelling of that slot is `deadline`.
   The rule's pinned content (the strictness mapping) is what my rewrite
   preserves; the example's key spelling now postdates the census. REGISTER
   PROPOSAL below includes the one-line amendment.
4. The four gap rows' LIMITATIONS karda sections previously said
   "accepted-pending-route per A6 … this lane ran no route check" — stale
   post-KRD-22 boilerplate from their authoring waves. I left those
   historical lines untouched and appended the R1 terminal-state bullets
   with the fresh route evidence; a controller pass may want to sweep the
   stale A6 lines unit-wide (outside my ACL — most sibling-language
   sections of shared units are other lanes' rows).

## REGISTER PROPOSAL

Verbatim-ready; numbering continues KRD-01..KRD-23 (next free KRD-24; the
controller owns final numbers). File:
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`.

---

**KRD-24 — Datum reads name the imported record's declared fields
(alignment doctrine).** A symbol-key datum read resolves against the
imported module's declared field set (KRD-06); an artifact whose policy
reads a key the record does not declare is aligned, never silenced: the
sanctioned fixes are (a) renaming the read to the declared name of the SAME
record position with the same type — datum reads compile by field index, so
a same-position rename is wire-equivalent (the compiled read is
`LDatumField(index, …)`; positions come from the mined record's ordered
field list, and a unit whose record names a position differently is the
module's recorded `alternates` entry, citable evidence for the alignment);
(b) re-targeting the `imports:` line to ANOTHER INSTALLED module that
actually declares the field — sanctioned when that module was mined from
the SAME unit's records (its `shape_source` cites the unit), and the
combinator then names that module's declared constructor; (c) otherwise the
row records the gap: the field, the full declared set it misses, and the
unblocking stage — extending the mined module set is a CONTROLLER decision
(`src/family_datums/` is outside every FE lane's ACL). DON'T: rename a read
to a declared field of a different slot (a POSIX deadline slot is not a
vesting start; a byte beacon field is not a signer key — the substitution
compiles and silently re-writes the policy); inline-declare a datum shape
(KRD-14); or treat the census row (which module an artifact imported at
mining time) as a restriction on which installed module an artifact may
import.

DO (CU-163, the position-0 rename; CU-211, the same-unit import re-target):

```
imports:`PlutusV3`CrowdfundDatumV1;        / declares beneficiary: PubKeyHash
require["unauthorized";(datum`beneficiary) in tx`signatories];

imports:`PlutusV3`VestingV1;               / this unit's own mined state record
compiledValidator:PlutusV3.spendingValidator[ VestingV1.vesting; vestingLogic ];
```

DON'T (the slot substitution — compiles, wrong policy):

```
imports:`PlutusV3`VestingDatumV1;          / declares {beneficiary; deadline} only
require["claim before vesting start";tx[`validity;`from]>datum`deadline];
/ refused by honesty, not by the checker: reads the deadline slot as the
/ vesting start — a declared field is not thereby THIS field (KRD-06 law
/ extended from keys to slots; the unknown-key refusal itself stays)
```

**Amendment to KRD-16 (one line).** In the CU-041 DO example, the datum key
reads `datum\`deadline\` (the declared VestingDatumV1 spelling of the
unlock-time slot; the source names it lock_until — KRD-24 alignment); the
pinned strict `>` is unchanged.

---

*Prepared by the K4 lane worker (GLM-5.3-Flash); expect independent
GLM-5.3 review per COMMON-LAWS.*
