# R4-P2 / karda — parameterization re-expression: LANE REPORT

lane: R4P2K (karda parameterization re-expression — the 148-class rows on
the landed spellings; RESIDUAL-CLOSURE 2026-10-05 stage R4-P2)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2k-res01`, branch
`family/r4p2k-res01`, base `483e2800d` (controller HEAD at dispatch);
lane commits `f36c1278a` (23 refreshed recorded-gap dispositions),
`549554351` (48 accepted-row census units sharpened).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` SS1 method +
SS4 R4-P2 mandate; shared law SUB-PARAM-1
(corpus-translation-2026-09-17/STYLE-GUIDE.md:2129); landed spelling
KRD-29 (`R4P1K-REPORT.md`); WO `work-orders/WO-R4P2K.md`; common laws
`work-orders/COMMON-LAWS.md`.

Review fix round (2026-10-13, responder to the REVISE review at
`lode/critical-review/residual-closure-r4/r4p2k/REVIEW.md`): both
findings are documentation-accuracy fixes inside the round-1 record;
the round-1 text below is kept as history, with the corrections named
here and marked in place.

- **F1 (medium): §2a's exclusion partition reconciled only 34 of the 37
  recorded-gap rows (9 + 2 + 23); CU-083/CU-085/CU-088 carried their
  exclusion reason only in §6.4.** FIXED: the "(b)-class R4-P3 posture
  lane (3)" exclusion bullet is added to §2a and the partition states
  9 + 2 + 3 + 23 = 37. Substantively nothing moves — the review
  verified the exclusion itself correct (the three are (b)-class
  function-typed-parameter rows, R4-P3's posture lane); this is an
  accounting-completion fix.
- **F2 (minor): the CU-010 sharpening clause called AmmParams wholesale
  "integer/time-valued — exactly the class the channel now carries";
  the artifact's own banner (CU-010…constant-pro.karda:75-78) types
  t0/t1 as (PolicyId, TokenName) — non-integer and identity-blocked.**
  FIXED: the clause now reads MIXED (feeNumerator/feeDenominator
  integer-served; t0/t1 identity-blocked per KRD-12/SUB-PARAM-1,
  FAM-2), with the dated correction marker in the bullet. The review's
  8-sharpening sample otherwise verified (7/8 correct); no ledger row,
  disposition note, or artifact byte moves.

---

## 1. Summary

**Outcome: 0 flips, 23 refreshed recorded-gap dispositions, 48 accepted
units' census bullets sharpened — an honest recorded posture for the whole
karda recorded-gap parameterization census.** The KRD-29 spelling and the
SUB-PARAM-1 substrate are LANDED and verified working at this base (§6),
but no karda recorded-gap row's blocking form is parameterization: the SS1
derivation (§2) finds that every derived row either (i) carries
identity-valued parameters (policy ids / key hashes / credentials / script
hashes — unsanctioned in source AND sidecar: KRD-12, SUB-PARAM-1, FAM-2
unchanged), (ii) carries non-integer Data (TxOutRef/ByteArray/Value —
unconsumable through the landed channel, whose declared parameters read as
integer bounds through `unIData`), or (iii) has no consuming entry at all
(comment-only KRD-17 gap recordings and lambda-library no-export postures —
a `params:` block without a stated entry is documentation-only surface,
the exact KRD-19(3) gap class this wave exists to close). Exactly two
integer-consumable parameter subjects exist in the karda recorded-gap set
(CU-113 `wrapping_factor`, CU-166 `expiration`), and both sit in artifacts
whose shape does not parameterize: the wrapped-token invariant needs the
mint view + byte concatenation + traversal counts; the certifying purpose
has no combinator and the artifact is a lambda library. Forcing either
flip would fabricate a policy or decorate a refused artifact into
misrepresentation — the honesty law forbids it, and the refreshed notes
name precisely what unblocks each row instead.

Per-row provenance under `## R4-P2 R4P2K provenance` headings (VERIFICATION.md)
and `## karda — R4-P2 R4P2K residual disposition` subsections (LIMITATIONS.md)
in all 71 touched units; the controller flips the ledger scripted from
`lanes/R4P2K-dispositions.json` (23 entries, all `recorded-gap`, all
validating against `apply-dispositions.py`'s rules — dry-checked §7).

## 2. SS1 derivation (recorded before editing)

Method (dossier SS1): every `- ` bullet of every `## karda` section of all
154 LIMITATIONS.md; parameter-subject gate (validator/policy/script
parameter, compile-time/build-time/applied/contract parameter, the KRD-19(3)
relocation cite, payeesData, apply_parameters, typedValidator,
DataParameterizedValidator, parameter×{relocate|placeholder|deployment|
instantiate|curry|no locked home|...}); noise exclusions (ParameterChange,
UpdatePoolParameters, unused positional `_redeemer` arity); sub-shape
precedence (b) > (c) > (a).

Counts (this lane's regex run, 2026-10-13):

| step | count |
|---|---|
| karda bullets, 154 units | 1576 |
| gated census bullets | **131** across 106 units |
| by sub-shape (my precedence pass) | 121 (a), 10 (c), 0 (b)* |
| gated bullets in the 37 recorded-gap rows | 37 (34 a, 3 c) across 28 rows |
| gated bullets in the 117 accepted rows | 94 (87 a, 7 c) across 78 rows |

\* boundary disclosure: the dossier counts karda (b) = 13 — its
function-typed-parameter bullets (CU-084 "parameters are untyped", CU-086
"First-class function parameters (serialisers, validator_function
callback)") sit mostly OUTSIDE the gate's relocation vocabulary; I verified
those sections manually (§2, row table below) and they belong to the (b)
class whose posture is R4-P3's (CC-0238), so no row is mis-owned. My (a)
count 121 vs the dossier's karda (a) = 108: my mesh is wider (it admits the
KRD-19(3)-cited relocation-decision records); same magnitude, disclosed
blur — the UPPER-BOUND law in the WO anticipated exactly this.

### 2a. Recorded-gap rows (37) — the re-expressible candidate set

Excluded from derivation (with reasons; their standing K1/K2/K3/K4 notes
are untouched and remain terminal):

- **No gated census bullet (9):** CU-033, CU-089, CU-097, CU-137, CU-201,
  CU-229, CU-230 (minting-combinator / library-only / datum-record / BLS
  crypto classes), CU-084, CU-086 (the (b) higher-order-callbacks
  exemplars — R4-P3's posture lane; disclosed regex boundary above).
- **Datum-home-only (2):** CU-057, CU-154 — their (a) bullets record the
  KRD-19(3) datum relocations already dispositioned terminal ("the
  datum-home 130 are already terminal by relocation and need nothing");
  their real blockers are the K4 datum-record mismatches, precisely
  recorded.
- **(b)-class rows — R4-P3's posture lane (3):** CU-083, CU-085, CU-088
  — their gated (b)-class bullets are function-typed-parameter records
  (CU-083: higher-order callbacks `fn(Redeemer)->Bool`;
  CU-085: first-class function parameters `input_data_coercer`, …;
  CU-088: callbacks/reader aliases/finalizers — no function-valued
  parameters), the same (b) class as CU-084/CU-086 above, whose posture
  lane is R4-P3 (CC-0238); excluded here, not dispositioned — their
  standing K1/K2 notes remain terminal. (Added at review 2026-10-13:
  round 1 carried these three only in §6 finding 4; §2a now carries the
  reason so the partition reconciles.)

The partition reconciles all 37 recorded-gap ledger rows:
**9 + 2 + 3 excluded + 23 dispositioned = 37.**

**Dispositioned with refreshed notes (23)** — every one keeps
`recorded-gap`; none flips:

| row | census subject | why the KRD-29 channel does not flip it |
|---|---|---|
| CU-001 | nonce/committed_id relocation refusal | nonce rides the spend REDEEMER, committed_id the spent UTxO value — no compile-time parameter subject; blocker = minting combinator + blake2b + traversal (R3/R4) |
| CU-019 | owner PKH; factory_marker_policy | identity values (KRD-12/SUB-PARAM-1 forbid source AND sidecar) + byte-string asset name unconsumable; blocker = KARD-E2830 shape-unrecorded FactoryDatumV1 |
| CU-043 | manage_stake_script_hash; settings_policy_id | identity (ScriptHash/PolicyId); blocker = KARD-E2826 PoolDatumV1 record mismatch |
| CU-051 | par (Value/ByteArray); policyId | payload types non-integer (unIData channel) + policyId/verifierPKH identity; blocker = mint combinator + crypto (R3) |
| CU-052 | 4 validator params | all identity (CurrencySymbol/credential/PolicyId); blocker = minting combinator (KRD-15(2)/KRD-23) |
| CU-053 | utxo_ref; manager_pkh | TxOutRef non-integer + PKH identity; blocker = minting combinator |
| CU-060 | pyth_id (PolicyId) | identity; blocker = two-endpoint module, no certifying combinator |
| CU-087 | spending/stake_script_hash | identity (script hashes); (b) callback posture stays with R4-P3; blocker = library-only form |
| CU-095 | collection_name (ByteArray); oracle_nft (PolicyId) | non-integer + identity; blocker = minting combinator + views |
| CU-104 | pool_nft_cs (PolicyId) | identity; blocker = minting combinator + traversal |
| CU-108 | (none — bullet records NO source parameter) | no parameterization subject; blocker = minting combinator |
| CU-113 | token_policy_id/token_name/wrapping_factor (opshin apply_parameters — the instantiation home KRD-29 serves) | wrapping_factor IS integer-declarable but no consuming body exists: the MINT-INVARIANT needs mint view + byte concat + two traversal counts; policy_id identity, name non-integer; **the karda exemplar of "channel landed, consuming body still owed"** |
| CU-115 | parameter_auth_nft_policy_id | identity; blocker = tri-purpose script, no minting combinator |
| CU-129 | (relocation set aside; signer key) | identity; blocker = minting combinator |
| CU-160 | globalCred/seizeCred/protocolParamsCS | identity; blocker = three-endpoint module |
| CU-161 | stakeCred/protocolParamsCS | identity; blocker = withdrawals view + two rewarding endpoints |
| CU-162 | guardrail config param | no consuming entry (lambda library; params block would still refuse KARD-E2832); blocker = proposing combinator |
| CU-166 | expiration (POSIXTime, "no identity literals involved") | **integer-consumable — one of two** — but the artifact is a no-export lambda library: no certifying combinator to state (R3); a `params:` block on it would still refuse |
| CU-167 | cs/tn equality operands | byte-string identities (KRD-12 + non-integer); blocker = voting combinator |
| CU-203 | TX_ID/output-index/BUYER/SELLER/ADMIN/token-name | only the output index is integer; the load-bearing legs are hashes/bytes; blocker = minting combinator + views |
| CU-226 | oracle_policy_id/config_nft_policy_id | identity; blocker = tri-purpose validator |
| CU-227 | adminPubKeyHash (the dossier's parametric-hash exemplar) | identity — and the sidecar is NOT an identity-literal loophole (FAM-2 unchanged); blocker = minting combinator |
| CU-228 | computed root / remainder "relocated to a parameter" | lambda-binder relocation deviations, not declared script parameters; blocker = library-only + hashing |

Strict 148-class accounting for the recorded-gap set (placeholder/
instantiation/parametric-hash homes, no datum/redeemer home, non-identity):
exactly **two integer-consumable subjects** — CU-113 `wrapping_factor`
(instantiation home) and CU-166 `expiration` — both shape-blocked (§1).
The dossier's karda (a)=108 upper bound thus reduces, inside the 37
recorded-gap rows, to a flip set of **zero**; the ledger reality (37
recorded-gap rows) was the honest prior and it stands.

### 2b. Accepted rows (117) — bullet sharpening only (goal SS0.7)

48 units sharpened (50 bullets; commits `549554351`): each gated census
bullet that claims a gap gains an in-place sharpening clause naming
(i) the now-existing KRD-29 channel and (ii) the per-bullet residual
reason — IDENTITY (unsanctioned in source AND sidecar), NONINTEGER
(awaiting a parameter-consuming form), INTEGER (the now-served class;
the artifact's decision stands as history), or MIXED. 30 gated accepted
units are intentionally untouched: 21 datum-relocated terminal bullets
(the dossier's datum-home class "need[s] nothing"), 7 negative census
records (CU-056/058/133/146/170/234/236 — no parameter subject exists),
CU-116/CU-144 (datum-field-schema / datum-relocated). No artifact byte
changed anywhere; no state changed.

## 3. Semantics table

No new surface form this lane (NO new surface per the WO — the spelling
KRD-29 and the substrate SUB-PARAM-1 landed in R4-P0/P1). The channel's
consumption law as exercised against the census, verified live at this
base (§6):

| surface (landed) | this lane's verification |
|---|---|
| `params:`n1`n2` block (KRD-29) | compiles at base; sidecar `{"params":[{"name":"minimum","data":"1864"}]}` emits the applied instance with `(con data (i 100))` + `unIData` reads |
| sidecar values | raw Data; **consumption is integer-only** (`unIData` fail-closed at the CEK for non-integer) — the census consequence: ByteArray/TxOutRef/Value subjects cannot ride it |
| identity values | unsanctioned in source AND sidecar (KRD-12/SUB-PARAM-1; FAM-2 unchanged) — the census consequence: policy-id/key-hash/credential/script-hash subjects stay context-derived |
| declared-unvalued | curried AUDIT form + `BE-PARAM-AUDIT` (not deployable) — never a silent flip path |
| params block on a no-export/comment-only artifact | would still refuse (KARD-E2832 / vector-empty): a declaration without a stated consuming entry is documentation-only surface — the KRD-19(3) gap class |

## 4. Value-level / route evidence (real runs this session)

- **KRD-29 seam live at base:** `dune exec karda -- compile
  /tmp/r4p2k-smoke/vest.karda --params /tmp/r4p2k-smoke/vest.sidecar.json
  -o applied.uplc` → exit 0; artifact contains `(con data (i 100))` and 2×
  `unIData`. (`vest.karda` = the R4P1K report's DO example; one located
  refusal met en route and honored: `KARD-E2702` for a 60-hex party
  credential, fixed to 56-hex — the route's own law, not weakened.)
- **All 37 recorded-gap artifacts re-run** (`dune exec karda -- check`,
  DUNE_CACHE, this session): 37× exit 1, codes captured in
  `/tmp/r4p2k-rg-routes.txt` — KARD-E2832 (no-export libraries),
  KARD-E2826 (datum-record mismatches), KARD-E2830 (shape-unrecorded
  import, CU-019), and the comment-only class refusing
  "karda vector: empty" at route selection. The recorded blockers are
  byte-stable; the 23 disposition notes cite their row's observed code.
- **Dispositions dry-check against the controller script's rules:** all
  23 entries carry the five required keys, all artifacts resolve to
  ledger rows with `state=recorded-gap`, unit_ids match, no "honest
  residual" bare notes, no duplicates (`errors: NONE`).
- Full-suite failure-set gate: §7. Sweep: §8. Pins + routes: §5/§9.

## 5. Fixture pin check (BEFORE — unchanged bytes)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
(`/tmp/r4p2k-pins-before.txt`; AFTER in §9):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits BEFORE: all 0 (`cabol/pascard/adabasic parse`,
`karda/cardalog check` on the locked fixtures;
`/tmp/r4p2k-routes-before.txt`) — matching the QR-wave record.

## 6. Findings, uncertainties, disclosed limitations

1. **The zero-flip outcome is the honest terminal, and it is a finding,
   not a shortfall:** the parameterization census class in karda's
   recorded-gap rows is entirely absorbed by blockers owned by OTHER
   classes (purposes R3, library-module decision, datum-record decisions,
   KRD-12 identity wall) or by the channel's integer-only consumption.
   The census re-run at campaign close should therefore expect karda's
   parameterization DROP to come from the 48 sharpened ACCEPTED units
   (bullet text now names the channel), not from ledger flips.
2. **The two integer-consumable subjects are named for the future:**
   CU-113 `wrapping_factor` and CU-166 `expiration` re-express through
   KRD-29 the moment their unblocking stages land (R4 traversal/mint/
   bytes classes + R3 certifying combinator, respectively). The refreshed
   notes say exactly this — a queued lane picking them up needs no
   re-derivation.
3. **The sidecar is not an identity-literal loophole:** CU-227
   (the dossier's parametric-hash exemplar) is the sharpest instance —
   the refreshed note states that identity values are unsanctioned in
   source AND sidecar (KRD-12/SUB-PARAM-1; FAM-2 unchanged), closing the
   one flag-day the dossier's risk §5.1 warns about.
4. **Regex boundary disclosed:** my (b) count is 0 because the (b)
   bullets use function-typed vocabulary outside my gate; I read those
   sections manually and they are (b)-class (R4-P3's). No row ownership
   changes hands: CU-084/CU-086 untouched; CU-083/CU-085/CU-088 left to
   R4-P3; CU-087 dispositioned ONLY for its (a)-class identity-hash
   bullet, with the callback posture explicitly left to R4-P3.
5. **apply-dispositions.py note-replacement semantics:** the controller
   flip REPLACES each row's ledger note with the disposition note. My 23
   notes therefore restate each row's standing blocker (K1/K2/K3/K4
   content carried forward faithfully) before adding the R4-P2 finding —
   no prior terminal information is lost from the ledger.
6. **Protection law:** no `.karda` artifact changed (git-verified:
   `git status --short | grep -c '\.karda'` = 0 after the edits; the
   BEFORE/AFTER pin + route checks in §5/§9). Controller-owned files
   (ledgers, register sections, migration-ledger) untouched. LIMITATIONS
   edits are confined to karda sections + appended lane-keyed sections;
   VERIFICATION edits are appended lane-keyed headings only.
7. **Host load:** all builds/tests serialized (`-j 1`, DUNE_CACHE) per
   the standing law; gate run 1 additionally raced three sibling lanes'
   full gates (proven via `ps`, §7) — its extra signatures are recorded
   as contention artifacts and run 2 (quiet host, after an ~18-minute
   wait) closes the gate with exactly the 17 base signatures.

## 7. Full-suite failure-set gate (--force)

`DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0 at lane HEAD.
Two full gates (`dune test -j 1 --force`, captures
`/tmp/r4p2k-fulltest-run{1,2}.log`; signatures extracted with
`grep -E "^Error: [A-Za-z0-9 _-]+:[0-9]+"`, deduped to `suite:index`,
compared against `base-test-failures.txt`, 17 signatures).

**Run 2 (quiet host) = EXACTLY the 17 base signatures, 0 NEW**
(`/tmp/r4p2k-sigs-run2.txt`; `comm -13` vs the base file is EMPTY):
`a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}`; `constant
provenance:{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`;
`flagship-envelope:5`; `lsp_compile_helper:5`;
`pascard-pc03-installed-api:0`; `test_blaster_theorem_keywords:2`;
`threshold-v2:15`. No driver timing identities appeared.

**Run 1 carried contention artifacts, discriminated as follows.** Its
extra signatures were `driver-d2:{3,4,6,8,9,10,11,12,13,14,16,17,18,24,
25,27,28,29,33,34,36,37,47,49}` (24 identities — the recorded
route-timeout class, `route exceeded 1.000 seconds`, identities VARYing
under load, on record from R4P0/K1/XA/R4P1K) plus
`reg-c07-lexer-columns:15`. Evidence, all captured this session:

- **Host contention during run 1 is a proven fact, not an inference:**
  sibling R4-P2 lanes were mid-gate on this host — `ps` during run 1
  shows `dune test -j 1 --force` writing `/tmp/r4p2a-fulltest-run2.log`
  (PID 44307), a sibling `dune test -j 1 test/family_driver --force`
  (PID 23934), and multiple sibling test executables at 70–76% CPU.
  My run 2 waited ~18 minutes (polling loop) until the process count
  reached zero, then reran clean.
- **reg-c07 is a pre-existing flaky suite at this lane's base, not lane
  content:** `git diff --name-only 483e2800d..HEAD` filtered to
  non-`.md`/non-`.json` files is EMPTY (the lane changes no OCaml
  input), AND a throwaway base worktree (`git worktree add
  /tmp/r4p2k-base-proof 483e2800d`, shared dune cache) reproduces the
  failure in ISOLATION on a quiet host — 1 fail in 3 runs with a
  VARYING identity (`:16 ... PARSE-004 points at typo token, expected:
  11 but got: 34`), while 4/4 isolated runs PASS at lane HEAD. The
  failing assertions compare positions of two FIX3 tests that share one
  fixed temp-file name (`reg-c07-fix3`, test/reg_C07_lexer_columns.ml:633);
  the swapped-positions signature (both needles sit on the same line;
  columns 34↔11 exchange across runs) is collision-shaped. Per
  COMMON-LAWS it is proven at base and recorded — not fixed inside this
  lane (unrelated suite, `reg-c07` is not in my ACL and the repair would
  touch shared parser/test code).

## 8. Route sweep control

`DUNE_CACHE=enabled direnv exec . python3 scripts/test/family/route_sweep.py
--langs karda --out /tmp/r4p2k-sweep-karda.jsonl`:

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  karda     HOLD 154  IMPROVE   0  REGRESS   0
```

0 REGRESS. IMPROVE 0 is the expected shape for this lane: the sweep
compares route exits and no artifact byte changed, so no verdict moves —
per the WO, per-row flip verification was done by the direct route runs
in §4 (all 37 re-run; the flip set is empty).

## 9. Fixture pin + route check (AFTER)

`/tmp/r4p2k-pins-after.txt` — `diff` vs §5's before-file: EMPTY (bytes
unchanged, same five hashes). `/tmp/r4p2k-routes-after.txt` — `diff` vs
the before-file: EMPTY; all five exits 0 (`cabol/pascard/adabasic parse`,
`karda/cardalog check`). Bytes AND route exits unchanged.

## 10. Dispositions

`lanes/R4P2K-dispositions.json`: 23 entries, all `disposition:
"recorded-gap"`, one per derived row (§2a), each with the sharpened
terminal note and per-row provenance. The controller flips the ledger
scripted from this file (`--wave R4P2K`).

## REGISTER PROPOSAL

(You propose, controller applies. No new karda register row is strictly
required this wave — KRD-29 landed in R4-P1 and this lane only exercises
it. The proposal is one AMENDMENT to KRD-29 recording the census finding
the P2 wave established, so the register carries the consumption-law
consequence the corpus now documents. Sibling races: controller owns the
final form/numbering.)

**KRD-29 amendment (append to the existing row's law text):**

> The parameter channel carries deployment CONFIGURATION, and the corpus
> records its two consumption walls: a declared name consumes as a
> unit-free integer bound (`unIData`; any other Data rejects fail-closed
> at the CEK), and no value in source or sidecar may be an identity
> (KRD-12; FAM-2 unchanged). A `params:` block on an artifact that states
> no consuming entry is documentation-only surface — the KRD-19(3) gap
> class — and MUST NOT be written to turn a recorded gap green: the
> applied instance is evidence only when a stated entry's predicate
> consumes the parameter.

DO (the class the corpus now attests as served-when-unblocked):

```karda
purpose: spending
params:`minimum
paid: tx[`outputs;`lovelace_at("aaaa…56-hex…")]
require["too little"] paid >= minimum
```

DON'T: decorate a no-export or comment-only artifact with a `params:`
block to flip its census class (the module still applies none —
KARD-E2832 — and the declaration is documentation-only surface); supply
a sidecar value that is a policy id / key hash / credential / script hash
(identity arrives only from the script context, KRD-12/SUB-PARAM-1);
expect a ByteArray/TxOutRef/Value parameter to work — the channel reads
integer bounds, and a parameter-consuming form for non-integer Data is
the recorded unblocking stage (CU-113/CU-166 notes name their rows'
stages).

---

*Evidence files this session: `/tmp/r4p2k/{karda-bullets,gated}.json`
(the SS1 extraction), `/tmp/r4p2k-rg-routes.txt` (37 route re-runs),
`/tmp/r4p2k-pins-before.txt`, `/tmp/r4p2k-routes-before.txt`,
`/tmp/r4p2k-sweep-karda.jsonl`, `/tmp/r4p2k-fulltest-run1.log` (+run 2),
`/tmp/r4p2k-smoke/` (KRD-29 seam). All committed evidence is on branch
`family/r4p2k-res01`.*
