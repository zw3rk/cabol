# LANE REPORT — R3-MK (karda minting: policy leg first, then the combinator)

Residual-closure 2026-10-05, stage R3 wave 1 (goal §0.3's exact shape).
Worktree `cabol-mk-res01`, branch `family/mk-res01`, branch point
`b23ed9314` (>= the R2-exit `5fde2b05d`; includes this lane's work order).
Work order: `work-orders/WO-R3-MK.md`; common laws:
`work-orders/COMMON-LAWS.md`. ACL: `src/karda/`, `test/karda/`, this report.

## 1. Summary

The lane retires the minting half of karda's declined-with-record
combinator row (KRD-15(2) amendment via X-R: "minting, certifying, voting,
proposing combinators — stands as recorded") in the goal's two-step order —
never both at once:

1. **Policy leg first (commit `c665e67e6`)** — the locked route's TxInfo
   views gain the **mint value view**
   `tx[`mint;`asset(`script;"<even-length-hex token name>")]`: the minted
   quantity of one token under the **context-derived own policy id**.
   Identity from context only (FAM-2): the derive walks the ScriptInfo
   (minting shape Constr 0 [CurrencySymbol]: the currency symbol IS the
   policy id; spending shape: the own TxOutRef resolved against
   `tx.inputs` — a complete no-cap walk — whose resolved output's payment
   credential must be the Script credential, its payload continuing); a
   PubKey credential at the own address, an own reference outside the
   inputs, and the rewarding purpose (no derivable own policy id) all fail
   closed. KRD-12's literal posture stands: a literal or non-`script`
   symbol in the policy slot refuses located (`KARD-E2827`, FAM-2
   wording). Token names are even-length hex up to 32 bytes, possibly
   empty (the KRD-20 value-view identity law); absent assets read 0; the
   view is an Integer width consumed by the existing comparison
   machinery; `+/` over it refuses (a view is a read, not a fold). The
   own-policy derivation is bound only when the policy body actually
   reads a mint view — programs without one lower exactly as before
   (pinned by a dedicated inertness test). 17 value-level cases.

2. **Then the combinator (commit `85c75fee8`)** — the purpose combinator
   family extends additively with `mintingValidator`:
   `name:PlutusV3.mintingValidator[Module.Type; policy];` with the policy
   lambda exactly `{[tx;policy]}`. The declared record `Module.Type` is
   the **datum-declared policy id**: the minting ScriptInfo is itself a
   Constr (`Constr 0 [CurrencySymbol]`,
   `src/common/plutus_v3.ml:62,75-78`), so the combinator fixes the
   ScriptInfo's OWN Constr tag + exact arity against the imported record —
   a wrong-purpose shape (spending Constr 1, rewarding Constr 2,
   certifying Constr 3, …) or a declared arity the minting shape cannot
   have rejects fail-closed with a located CEK error naming the declared
   record — and the policy's second parameter reads the declared fields
   off the ScriptInfo's own field list (field 0 = the currency symbol =
   the own policy id; unknown keys refuse `KARD-E2826` with the policy
   noun; the bare policy id refuses byte slots, `KARD-E2825`/`KARD-E2823`).
   Exactly one purpose combinator per artifact (KRD-05, the existing
   check); the backend `purpose` stamps `Script_context.Minting`; the
   residual program is named `karda-locked-minting`. Under the minting
   combinator the step-1 mint view binds the own policy id from the
   already-validated ScriptInfo field — no second dispatch. 23 value-level
   cases.

This unblocks the exact form the X-R lane recorded as missing
(`gap-closure-2026-10-03/lanes/XRkarda-REPORT.md` §6.3: "no minted-amount
views … every real minting policy would degenerate"): the minted value
(asset name + quantity) is now a checked, lowered, evaluated policy leg on
the locked module surface, and a `mintingValidator` hosts it.

Files touched: `src/karda/locked_surface.ml` (the extension — per-form
`owns` gate gains the `PlutusV3.mintingValidator[` spelling; the parser
accepts the combinator spelling and the mint-view shape; the checker's
kind/noun machinery; the `derive_own_policy`/`find_own_input` FAM-2
identity port; the `decode_minting` CPS builder; `build_policy`
dispatch/purpose/program-name), `test/karda/test_karda_mint_view_route.ml`
(new, 17 cases), `test/karda/test_karda_minting_route.ml` (new, 23 cases),
`test/karda/dune` (suite registration), and ONE pinned wording assertion in
`test/karda/test_karda_rewarding_route.ml` (§6.1 — disclosed wording
drift). No `.mli` change, no new module: the `installed_api_baseline.json`
manifest class (register §8) does not re-engage;
`test_fl_w2_installed_client` is green in the karda-directory run.

No coverage rows are owned this wave (WO DoD: "no coverage rows owned —
dispositions file N/A"); the K2 recorded-gap rows are assessed, not
rewritten (§5).

Commits (on `family/mk-res01`, in order):

1. `c665e67e6` — residual-closure(R3-MK step 1): the karda minting policy
   leg — the locked route's mint value view
2. `85c75fee8` — residual-closure(R3-MK step 2): mintingValidator — the
   minting purpose boundary on the locked module form
3. this report commit

## 2. Semantics table

| Form (surface spelling) | Argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `c:PlutusV3.mintingValidator[M.T; policy];` | imported module M + declared record T (Constr tag, exact arity); policy lambda exactly `[tx;policy]` | the minting entry | ScriptContext decode → ScriptInfo (a Constr) tag + exact arity must equal the declared record's → the policy statements run with the second parameter bound to the ScriptInfo's own field list | wrong-purpose ScriptInfo (spending Constr 1, rewarding Constr 2, certifying Constr 3, …): `TError "karda mintingValidator: the ScriptInfo does not have the declared record T (expected Constr tag %d with exactly %d fields) — the combinator fixes the minting purpose at its call site"` fail-closed; a declared record whose arity ≠ 1 rejects on every real minting context (the shape check IS the runtime law — no invented check-time restriction); malformed ScriptInfo (raw bytes, not a Constr): `UnConstrData` CEK failure; policy arity ≠ 2: `KARD-E2830` located ("exactly [tx;policy]") |
| `policy`<field>` | the declared record's fields (schema-typed; `T_pub_key_hash`/`T_script_hash`/`T_bytes` → bytes) | the RAW Data cell at the ScriptInfo field list's declared index — field 0 IS the own policy id (repr `RData`, decoded at the use) | `access_field_at si_fields index` — byte-identical machinery to the spending datum's `datum`field`` | unknown key: `KARD-E2826` located, policy-noun wording ("unknown policy key … the declared policy record T declares no such field", KRD-06); a bytes use on a non-bytes symbol fails the CEK (fail-closed) |
| bare `policy` in a byte slot | — | — | refused at check time | `KARD-E2825` (membership) / `KARD-E2823` (comparison) located — the policy id is not a byte value; it reads only through its declared views (the boundary never fabricates identity, FAM-2/KRD-12) |
| `tx[`mint;`asset(`script;"<hex tn>")]` | policy slot: the symbolic `` `script `` ONLY; token name: even-length hex ≤ 32 bytes, possibly empty | Integer — the minted quantity of that token under the context-derived own policy id | `extract_txinfo_field tx.mint` (field 4) → `UnMapData` → the two-level `value_of_asset_lookup` with policy = the derived own id, name = `PBData`-wrapped token bytes; absent assets read 0 (KRD-20 value law) | non-`script` policy slot: `KARD-E2827` located ("the mint view's policy slot is the symbolic `script … FAM-2 … KRD-12 leaves identity literals unspelled"); malformed token name: `KARD-E2827` located; `+/` over the view: `KARD-E2828` (a view is a read, not a fold); own identity underivable (own ref not among inputs / PubKey credential at the own address / rewarding host): fail-closed CEK error |
| `PlutusV3.exportValidator[`name; c];` | the minting combinator binding | registers the one entry | the residual is the named policy behind the minting combinator; backend `purpose = Minting` | wrong binding: `KARD-E2831` ("…must be the mintingValidator binding…"); missing export: `KARD-E2832` |
| exactly one purpose combinator | spending XOR rewarding XOR minting per artifact | — | — | two combinators (any mix): `KARD-E2831` located (KRD-05) |

The 0b/1b boundary message names the spelling the artifact used
("karda mintingValidator: the policy returned 0b …").

## 3. Test evidence

All commands serialized (`DUNE_CACHE=enabled direnv exec . … -j 1`), run in
this lane at the lane head (`85c75fee8` + report).

- `dune build -j 1` — **exit 0** (full workspace build; run twice — at each
  step head and before the forced suite).
- Step-1 suite: `_build/default/test/karda/test_karda_mint_view_route.exe`
  → `Ran: 17 tests in: 0.13 seconds. OK` (exit 0). Pins: (a)
  check-positives (cap/exact/bound/empty-name policies under the spending
  host); (b) located diagnostics — `KARD-E2827` ×5 with line numbers and
  the FAM-2 wording ("the mint view's policy slot is the symbolic
  `script", "would fabricate one") for the literal and non-`script`
  symbol slots, "even-length hex" for non-hex/odd/over-32-byte token
  names, `KARD-E2801` ("expected the token name string in the mint view"),
  `KARD-E2828` (the fold refusal); (c) value matrices — cap
  accept/reject at quantities 1/2/absent/other-policy (empty token name
  included; bound-name decode-at-use), the identity fail-closed trio
  (own reference not among inputs, PubKey credential at the own address,
  the rewarding host), and the **inertness pin** (a policy without a mint
  view evaluates identically on the unresolvable-own-reference context
  that fails the mint-view policy — the additivity law).
- Step-2 suite: `_build/default/test/karda/test_karda_minting_route.exe`
  → `Ran: 23 tests in: 0.11 seconds. OK` (exit 0). Pins: (a) the four-part
  minting form (cap policy, declared-field policy-id equality, validity
  fence, Boolean atoms); (b) located diagnostics — `KARD-E2826` ("unknown
  policy key `nosuchfield" + "the declared policy record
  BeneficiaryDatum"), `KARD-E2821`, `KARD-E2810` ×2 (unknown module /
  module-not-imported), `KARD-E2830` ×2 (undeclared record / policy arity
  "exactly [tx;policy]"), `KARD-E2831` ×2 (wrong export binding naming
  "mintingValidator binding" / double purpose combinator), `KARD-E2832` ×2
  (missing combinator — the message names the minting spelling; missing
  export), `KARD-E2801` (the parser's spelling list with
  `mintingValidator`), `KARD-E2823` (bytes-vs-integer against the policy
  id), `KARD-E2825` (the bare policy id in a membership slot); (c) value
  matrices — the cap matrix on real `Constr 0 [CurrencySymbol]` contexts
  (one/absent/two/other-policy/other-symbol), the declared-field
  equality (own symbol vs a different symbol — the read runs on the REAL
  ScriptInfo bytes), the validity fence under minting (closed
  at-t accept / t−1 reject / open t→t+1 accept), the 0b boundary, the
  wrong-purpose law in BOTH directions (minting residual rejects
  spending/rewarding/certifying ScriptInfos; the spending residual
  rejects a minting ScriptInfo), and the declared-shape law fail-closed
  (a two-field declared record under the one-field minting ScriptInfo
  rejects on every context; a non-Constr ScriptInfo fails the decode).
- `dune test -j 1 test/karda/` — **exit 0**, zero `FAILED: Cases:` blocks
  (the whole karda directory, including the QR locked-route suite, the XR
  rewarding suite, and the fl-w2 installed-client manifest suite).
- **Full failure-set gate**: `dune test -j 1 --force` (full workspace,
  forced) — exit 1 with the failing-signature diff against
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`:
  ALL 17 base signatures reproduce (`constant provenance:{6,7}`,
  `CPS producer seams:{0,1,10,11,12,13}`, `flagship-envelope:5`,
  `adabasic-installed-api:{0,1,8}`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`, `a4g-fc05-residual:12`); **zero standing NEW
  signatures**. One contended timing block (`driver-d2`, 24 timeout-class
  signatures — `route exceeded 1.000 seconds` in the family-DRIVER suite
  `test/family_driver/test_driver_d2.ml`, a pascard driver-infrastructure
  suite unreachable from this lane's `src/karda/`+`test/karda/` diff)
  appeared under full-suite load; per the scheduling law the smallest
  affected gate was rerun twice, serialized, alone:
  `dune test -j 1 --force test/family_driver` → 1 failure
  (`driver-d2:21:descendant outlives child`, a wall-clock-sensitive
  process-cleanup case) → rerun again **exit 0, `FAILED: Cases: … 0`,
  zero `route exceeded`**. The block was host-load contention; no NEW
  signature stands.
- Sweep, before AND after: `python3 scripts/test/family/route_sweep.py
  --langs karda` — **154 rows, HOLD 154, IMPROVE 0, REGRESS 0** (exit 0;
  `/tmp/mk_sweep_before.jsonl`, `/tmp/mk_sweep_after.jsonl`). Row-level:
  0 exit drift — additive-only holds (no corpus row spells the new forms;
  the 53 still-rejecting rows keep their recorded classes).

## 4. Fixture pin check

Before and after byte-identical (all five, `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

(Identical to the XR report's recorded digests.)

Route exits, before → after (all `dune exec <lang> -- <cmd> <fixture>`,
serialized):

| route | before | after |
|---|---|---|
| `cabol parse …cabol` | 0 | **0 (unchanged)** |
| `pascard parse …pascard` | 0 | **0 (unchanged)** |
| `adabasic parse …abas` | 0 | **0 (unchanged)** |
| `karda check …karda` | 0 | **0 (unchanged)** |
| `cardalog check …clog` | 0 | **0 (unchanged)** |

## 5. The K2 recorded-gap rows (the WO's unblocking proof — NOT rewritten)

K2's 11 minting-purpose rows (CU-001, CU-051, CU-053, CU-095, CU-104,
CU-108, CU-113, CU-129, CU-137, CU-201, CU-203, CU-227 — CU-113/CU-001
dual/partly spending) refused fail-closed (`KARD-E2400` comment-only
postures). After this lane, **every one of them has a HOST** (the
minting combinator) and the **own-policy minted-quantity leg is
expressible** (the mint view: per-token quantity, the empty token name,
quantity comparisons, plus the declared policy-id field read and minting
fences). Per-row, the honest re-expression state at this stage:

| row | what this lane unblocks | what still blocks the row |
|---|---|---|
| CU-053 | the hosting entry (a combinator-verified policy exists) | the manager-signature SUBJECT: a deployment key with no literal spelling (KRD-12) and no datum relocation target — the minting declared record's runtime value is the POLICY ID, not a free parameter |
| CU-129 | the deadline fence is now hostable (`tx[`validity;`to]` under minting) | the MINT-SHAPE gate needs the whole-map census under the own symbol (R4 census class); the owner key is KRD-12-blocked as above |
| CU-201 | NFT1's core leg: "exactly one of MY policy's EMPTY-NAMED token" = `tx[`mint;`asset(`script;"")] = 1` — expressible end-to-end | the whole-Value singleton form ("nothing else minted under the policy") needs the census (R4); NFT2's input traversal + TxId literals (R4 + KRD-12) |
| CU-227 | the SINGLE-TOKEN leg: the own-policy mint view + an exactly-one quantity match | the ADMIN-SIGNER subject (KRD-12, as CU-053) |
| CU-095 | the own-policy mint read that its MINT-SHAPE gate stands on (per-token) | the whole-map census (R4); the admin signer (KRD-12) |
| CU-104 | the mint view keyed by the own policy | token-name enumeration over the mint (R4), input traversal (R4), the parameter-keyed two-level lookup (R4/controller) |
| CU-108 | the tx mint view; own-policy hash (the declared field read) | per-input out_ref access, redeemer access, TxOutRef equality, byte construction (R4/queued) |
| CU-113 | the mint view under a per-purpose artifact split | purpose discrimination beyond separate artifacts, own-address derivation, inline-datum inspection, byte concatenation (R4/queued) |
| CU-137 | the mint view + own-policy hash (C0's reads) | Value construction and whole-Value equality (R4); C1 input traversal (R4) |
| CU-051 | the mint-quantity leg | Value algebra, crypto primitives (queued controller decision) |
| CU-001 | the mint view (the commit half's quantity read) | inline-datum inspection, blake2b_256, byte concatenation, redeemer access (queued + R4) |

Per the WO's design constraint, NO artifact was rewritten in this lane —
the rows' terminal dispositions are the R3 exit's controller decision on
their R1 lanes' records.

## 6. Uncertainties / findings

1. **Diagnostic-wording drift, one pinned assertion updated (disclosed).**
   The parser's combinator-name refusal legitimately gains the
   `mintingValidator` spelling: "expected `spendingValidator`,
   `rewardingValidator`, `mintingValidator`, or `exportValidator` after
   `PlutusV3.`" — the XR suite's pinned assertion
   (`test_karda_rewarding_route.ml`, `diag-reward-parser`) pinned the old
   three-spelling list verbatim and was updated to the new complete list
   (same code `KARD-E2801`, same refusal, spelling list only). The QR
   suite's `KARD-E2832` "spendingValidator" substring assertion is
   intact (the E2832 message gained the minting spelling as a third
   alternative; the QR locked-route suite passes in the karda-directory
   run). This is the same wording-drift class the X-R lane recorded
   (XRkarda §6.4); flagged for the controller because the HARNESS
   baseline records some diagnostics verbatim.
2. **The declared-record arity law is RUNTIME-ONLY (a design choice,
   mirrored from rewarding).** A declared record whose arity ≠ 1 under
   `mintingValidator` rejects on EVERY context (the minting ScriptInfo
   has exactly one field); the checker does not pre-restrict it — the
   declared shape IS the runtime predicate, exactly like the rewarding
   lane's tag-0/tag-1 credential distinction (the XR suite pins
   `-arity-0`/`-arity-2` as runtime rejects; this lane's suite pins
   `-arity-2` the same way). Recorded so a future "refuse nonsense
   declared shapes at check time" hardening is a deliberate decision,
   not an oversight.
3. **The mint view is purpose-uniform; the identity derive dispatches.**
   `tx[`mint;`asset(`script;…)]` checks and lowers under any of the
   three combinators; at runtime `derive_own_policy` dispatches on the
   ScriptInfo tag (minting: currency symbol; spending: own-reference
   resolution mirroring value_view's KRD-21 law; rewarding: fail-closed
   "does not carry a derivable own policy id"). Under the minting
   combinator the derive is skipped — the already-validated ScriptInfo
   field IS the own policy id (one read, no second dispatch). The
   derivation is bound ONLY when the body reads a mint view — programs
   without one lower exactly as before (the inertness test pins this;
   the sweep's 0-drift confirms it at corpus scale).
4. **Token-name law carried from KRD-20.** The locked route's mint view
   spells token names as even-length hex ≤ 32 bytes (possibly empty),
   matching the canonical value-view identity law — NOT the raw-ASCII
   spelling the locked route's byte literals otherwise use. Deliberate:
   the view names a ledger token name, and one law across both routes
   beats two. The empty name (CU-201's NFT shape) is attested and
   value-tested.
5. **`owns` remains textual** (the QR round-2 INFORMATIONAL class): the
   gate now also claims `PlutusV3.mintingValidator[` anywhere outside
   comments; the string-literal corner extends by the same mechanism —
   unattested, recorded, unchanged posture.
6. **The contended `driver-d2` block** (§3) is recorded per the
   scheduling law: preserved as inconclusive, rerun twice solo, green at
   the second run. It is a wall-clock-sensitive driver-infrastructure
   suite (`route exceeded 1.000 seconds` under full-suite load);
   no semantic assertion was weakened and no timeout was changed.
7. **No coverage rows owned**: the dispositions file is N/A per the WO;
   coverage.jsonl/STATUS.md are controller-owned (scripted flips at the
   R3 exit if the controller disposition-flips any K2 row).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering: the register tail is KRD-26, drafted as
KRD-27 — same-stage siblings may race, the controller owns the final
number and the cross-references).

---

**KRD-27 — The minting purpose boundary (`mintingValidator`) and the
mint value view.** The locked four-part module form (KRD-03) extends
additively: the purpose combinator family gains
`name:PlutusV3.mintingValidator[Module.Type; policy];` with the policy
lambda exactly `{[tx;policy]}`. The declared record `Module.Type` is the
**datum-declared policy id**: the minting ScriptInfo is itself a Constr
(`Constr 0 [CurrencySymbol]`), the combinator fixes its Constr tag and
exact arity against the imported record at runtime — a wrong-purpose
shape (spending Constr 1, rewarding Constr 2, certifying Constr 3, …)
and a declared arity the minting shape cannot have both reject
fail-closed at the boundary — and `policy`<field>`` reads the declared
fields off the ScriptInfo's own field list (field 0 IS the
context-derived own policy id — identity from context only, FAM-2;
unknown keys refuse `KARD-E2826` located with the policy noun; a
single-PubKeyHash/ScriptHash record declares exactly that shape). The
policy body keeps every locked law (KRD-06/07/08/09/10) and gains the
**mint value view**: `tx[`mint;`asset(`script;"<token-name>")]` — the
minted quantity of one token under the context-derived own policy id.
The policy slot is the symbolic `` `script `` ONLY: a literal or other
symbol refuses located (`KARD-E2827`, FAM-2; KRD-12's literal posture
stands — identity literals are unspelled on this surface). Token names
are even-length hex up to 32 bytes, possibly empty (the KRD-20
value-view identity law); the view is an Integer width consumed by the
require-comparison machinery (strict `>` per KRD-16), absent assets read
0, and `+/` over it refuses (a view is a read, not a fold — KRD-20).
Malformed own identity fails closed (an own reference not among the
inputs; a PubKey credential at the own address; the view under a
rewarding host). Exactly one purpose combinator per artifact (spending
XOR rewarding XOR minting, KRD-05); the export names the combinator
binding.

DO (the NFT one-shot policy: at most one token of this policy's empty-named asset):

```
/ minting policy: mint at most one empty-named nft of this policy
imports:`PlutusV3`BeneficiaryDatumV1;
mintNft:{[tx;policy]
  require["mint cap";tx[`mint;`asset(`script;"")] <= 1];
  1b
 };
compiledValidator:PlutusV3.mintingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  mintNft
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: spell the policy id as a literal (`tx[`mint;`asset("<56-hex>";"6e6674")]`
refuses `KARD-E2827` — KRD-12's open decision is not opened by this rule;
the own id arrives from the context); read the whole mint census (a
"nothing else minted under my policy" leg is the R4 whole-map class —
record it, KRD-17); compare the BARE `policy` (it is not a byte value —
`policy in tx`signatories`` refuses `KARD-E2825`); order the policy id
(`policy`beneficiary>=5` refuses `KARD-E2823`); or apply both purpose
combinators in one artifact (`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row narrows again:
`mintingValidator` is sanctioned (this rule); the row's remainder —
certifying, voting, proposing combinators — stands as recorded (the
CERTIFYING/VOTING/PROPOSING wave is the goal's next R3 lane batch).

**Amendment to KRD-23's X-R note.** The minting design note recorded
there ("every real minting policy would degenerate … no minted-amount
views") is superseded by this rule: the minted value (asset name +
quantity) is a sanctioned locked-surface policy leg, and the K2
recorded-gap rows' hosting gap is closed (their remaining legs are
assessed in the R3-MK lane report §5).

---

*Prepared by the R3-MK lane worker (GLM-5.3-Flash); expect an independent
GLM-5.3 review per COMMON-LAWS.*
