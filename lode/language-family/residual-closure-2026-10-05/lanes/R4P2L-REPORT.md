# R4-P2/cardalog — parameterization re-expression (the 148-class rows on the landed spellings): LANE REPORT

lane: R4P2L (RESIDUAL-CLOSURE 2026-10-05, stage R4 wave 2)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2l-res01`, branch
`family/r4p2l-res01`, forked from the controller HEAD at dispatch
(483e2800d, >= the R4-P0 merge and the five R4-P1 merges).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` SS4 R4-P2 +
the SS1 taxonomy method; spelling **CLG-28** (applied register,
`sections/cardalog.md`:1428) + shared law **SUB-PARAM-1**
(STYLE-GUIDE.md:2129); WO: `work-orders/WO-R4P2L.md`; common laws:
`work-orders/COMMON-LAWS.md` (binding). NO new surface: this lane
re-expresses corpus rows to consume the landed spellings.

Commits (lane branch, in order):

1. `630b5d82c` — CU-039 cardalog re-expression: `:- param(vault_wait_time/1).`
   replaces the out/semidet LD-D3 triple; deployment sidecar next to the
   artifact; owner stays clauseless (identity law); LIMITATIONS bullets
   sharpened; provenance heading.
2. `e766e5053` — LIMITATIONS sharpening for the 17 accepted direct-beneficiary
   rows (artifacts byte-frozen — the commit carries zero `.clog` changes,
   verified); per-row provenance headings.
3. (this commit) — report + dispositions.

---

## 0. Summary — the ledger reality stated plainly

Cardalog has **14 recorded-gap rows**; **none of them is parameterization-
blocked**. The 14 gap rows' blockers are other census classes (the strict-
upper `<` fence class and expression-arithmetic-in-comparison A + B class —
R1 L1's verified records). The SS1 derivation (§1) intersects the
direct-beneficiary class with the ledger states and lands on exactly **one
recorded-gap row with a parameterization bullet: CU-039** — re-expressed
(§2), staying recorded-gap because its sole blocker is the `+` arithmetic
class, re-verified this lane (§2.3). The other **17 direct-beneficiary rows
are accepted**: LIMITATIONS bullets sharpened only, artifacts byte-frozen
(§3, goal §0.7). **0 flips** — an honest outcome for this language, not a
failed one: the flip conditions (applied instance compiles; route exit 0)
are not reachable for any cardalog parameterization row this wave, for two
independent recorded reasons (§6, findings 1–2).

## 1. SS1 derivation (per the dossier method, recorded before editing)

Method (DESIGN-REVIEW §1): every `- ` bullet in the `## cardalog` section of
all 154 unit LIMITATIONS.md files; parameter-subject gate (validator/policy/
script/compile-time/build-time/applied/contract/deployment parameter, the
five relocation-law cites, payeesData, apply_parameters, typedValidator,
DataParameterizedValidator, parameter × {relocat|placeholder|deployment|
instantiat|curry|no surface form|no locked home}); governance noise excluded
(ParameterChange, UpdatePoolParameters, positional `_redeemer` arity notes);
sub-shape precedence (b) > (c) > (a); (a) homes classified per the §1a home
table.

Gate result: **89 candidate bullets over 83 units** (wider than the
dossier's 62-bullet (a) total for cardalog — my net admits the relocation-law
cites the dossier's own wider-mesh caveat names). Classification of all 89
(read bullet-by-bullet, artifact-verified where the home was in doubt):

| class | units | disposition |
|---|---|---|
| (b) higher-order/callback (precedence b>a) | CU-084, CU-085, CU-086, CU-087, CU-088 | out of scope (R4-P3 posture class; CC-0238) |
| (c) config-data payload-type carriers (precedence c>a) | CU-025 (List<VerificationKeyHash>), CU-026 (payeesData list — the dossier's own cardalog (c) exemplar) | out of scope (payload TYPE, not the channel) |
| (a) datum-home (already dispositioned, CLG-19.3 default) | CU-021, CU-057 (+ CU-181's fence half) | excluded (terminal by relocation) |
| (a) contract-param-only / recorded-not-relocated / no call site / identity-literal-blocked | the remaining ~61 gated units (CU-006, CU-010, CU-012, CU-014, CU-016, CU-020, CU-023, CU-024, CU-037, CU-043, CU-044, CU-045, CU-048, CU-051, CU-052, CU-053, CU-055, CU-056, CU-059, CU-060, CU-062, CU-063, CU-081, CU-082, CU-092, CU-094, CU-095, CU-104, CU-113, CU-115, CU-124, CU-128, CU-129, CU-130, CU-132, CU-134, CU-137, CU-141, CU-142, CU-145, CU-150, CU-152, CU-153, CU-157, CU-160, CU-162, CU-165, CU-167, CU-181(rest), CU-207, CU-208, CU-213, CU-225, CU-226, CU-227, …) | not direct beneficiaries |
| **(a) direct beneficiaries — placeholder/instantiation/parametric-hash home** | **18 units / 18 bullets** (table below) | this lane's rows |

Classification disclosure: the dossier's §1a home table parenthetically
places "cardalog clauseless facts" under contract-param-only, while its §0.5
calls the clauseless deployment fact cardalog's **disclosed-placeholder
alternative**. I classified by the bullets' recorded substance (a declared,
clauseless relation awaiting deployment extension IS a valueless placeholder
home — CU-111: "until deployment the entry rejects-all (fail-closed)"; the
P1 register DO example declares exactly CU-111's clauseless relations as
params), i.e. clauseless deployment facts count as the placeholder home.
The artifact-level scan (declared-but-clauseless relations across all 154
artifacts) corroborates each unit below; the scan's other clauseless
relations are capability-gap carriers (`*_honoured/*_relocked`), not
deployment facts.

**The 18 direct-beneficiary rows** (home; ledger state; this lane's action):

| unit | home | state | action |
|---|---|---|---|
| CU-011 | placeholder (crowdfund_beneficiary/1, crowdfund_deadline/1 clauseless) | accepted | LIMITATIONS sharpened |
| CU-019 | placeholder (factory_owner/1) | accepted | LIMITATIONS sharpened |
| CU-029 | instantiation (receiver 56-zero pkh placeholder fact) | accepted | LIMITATIONS sharpened |
| CU-031 | placeholder (funds_owner/1) | accepted | LIMITATIONS sharpened |
| CU-035 | placeholder (token_receiver/1) | accepted | LIMITATIONS sharpened |
| **CU-039** | **placeholder (vault_owner/1, vault_wait_time/1)** | **recorded-gap** | **artifact re-expressed + sidecar** |
| CU-111 | placeholder+instantiation (deployed_require_signature/1, deployed_require_after/1; deployment must register exactly one form; reject-all until then) | accepted | LIMITATIONS sharpened |
| CU-123 | placeholder (auction_end_time/1) | accepted | LIMITATIONS sharpened |
| CU-135 | placeholder (auction_end_time/1) | accepted | LIMITATIONS sharpened |
| CU-136 | placeholder (campaign_owner/1, campaign_deadline/1, campaign_collection_deadline/1) | accepted | LIMITATIONS sharpened |
| CU-138 | placeholder (escrow_deadline/1) | accepted | LIMITATIONS sharpened |
| CU-144 | placeholder (multisig_signer/1, min_num_signatures/1) | accepted | LIMITATIONS sharpened |
| CU-147 | placeholder (credential_holder/1, credential_authority/1) | accepted | LIMITATIONS sharpened |
| CU-148 | instantiation+parametric-hash (56-zero pkh/1 placeholder fact; "each deployment instantiates a distinct program") | accepted | LIMITATIONS sharpened |
| CU-149 | placeholder (auction_end_time/1, auction_payout_time/1) | accepted | LIMITATIONS sharpened |
| CU-154 | placeholder (vesting_owner/1) | accepted | LIMITATIONS sharpened |
| CU-203 | placeholder (buyer/1, seller/1) | accepted | LIMITATIONS sharpened |
| CU-212 | placeholder (escrow_buyer/1, escrow_seller/1, escrow_price/1) | accepted | LIMITATIONS sharpened |

vs the dossier expectation: cardalog sub-shape-(a) upper bound 62 bullets;
my wider gate 89 candidates; the placeholder/instantiation subset is **18
units** — the WO's "ledger reality: 14 recorded-gap rows" bound holds: the
(a)∩recorded-gap intersection is **1 row (CU-039)**.

## 2. CU-039 — re-expressed, recorded-gap (the one flippable-candidate row)

### 2.1 What changed (commit 630b5d82c)

- `vault_wait_time/1`'s `:- predicate/argument/determinism` out/semidet
  triple → the declared deployment fact `:- param(vault_wait_time/1).`
  (artifact :126), per CLG-28/SUB-PARAM-1. Same single-value producer
  semantics (type-by-use pins it integer at the FINALIZE comparison).
- `vault_owner/1` **stays the clauseless deployment relation**: its value is
  a key hash, and SUB-PARAM-1 forbids identity literals "in source AND in
  sidecars" — the CLG-28 channel cannot carry it ("a sidecar can configure
  what a policy checks, never what the script IS" applies to the
  declaration; the VALUE ban is explicit in the register DON'T). The checked
  key still arrives only from the script context via tx_signer/2 (FAM-2
  unchanged).
- New sidecar next to the artifact:
  `CU-039-cardano-foundation-template-vault-aiken.deployment.json` =
  `{"params":[{"name":"vault_wait_time","data":"190e10"}]}` — a
  representative deployment sample (3600 slots; the source fixes no
  default, vault.py:244-249 applies per deployment). Named
  `<unit>.deployment.json` (F9: sidecar files lane-writable inside unit
  dirs).
- Header comment blocks updated; all clauses untouched.

### 2.2 Sidecar machine-validation (the shared apply path)

The check route reads no sidecar, so the hex was validated end-to-end
through the substrate cardalog's own `Apply_params.parse_and_bind` (shared
by all five languages): a fee-lock cabol program (the CBL-41 test source,
test/test_call_cps.ml:12605) compiled with `--params` carrying this exact
data value:

```
$ dune exec cabol -- compile /tmp/r4p2l-hexcheck2.cabol --params /tmp/r4p2l-hexcheck2.json
CPS optimizations: 3 substitutions
Wrote /tmp/r4p2l-hexcheck2.uplc   [exit 0]
$ grep -o "(con data (i 3600))" /tmp/r4p2l-hexcheck2.uplc
(con data (i 3600))
```

— `190e10` is Plutus Data integer 3600, substituted into the applied
instance. (The strict name law fired correctly first: a sidecar name
`vault_wait_time` against a program declaring `VAULT-WAIT-TIME` refuses
`[BE-PARAM-NAME]` — exact-case matching per SUB-PARAM-1.)

### 2.3 Route evidence — the row cannot flip, and the blocker is NOT parameterization

Before the rewrite (dispatch HEAD):

```
cardalog check: CLOG-LC2-E-PARSE: …/CU-039-….clog:178:21-178:21: invalid character '+'   [exit 1]
```

After the rewrite (lane HEAD):

```
cardalog check: CLOG-LC2-E-PARSE: …/CU-039-….clog:185:21-185:21: invalid character '+'   [exit 1]
```

— same refusal class, only the line shifted (+7 header lines). Control
re-verification of R1 L1's sole-blocker claim, now against the REWRITTEN
artifact (`/tmp/r4p2l-cu039-control.clog`, comparison reduced to
`From > LockTime`):

```
{"schema":"cardalog.locked.manifest.v1",…,"declared_relations":["cancel_tag/1",
 "finalize_tag/1","selected_cancel/1","selected_finalize/1","selected_withdraw/1",
 "vault_owner/1","withdraw_tag/1"],"declared_params":["vault_wait_time/1"],
 "clauses":9,"entry_clauses":3,"lowering":"accepted-pending-route (A6)…"}
CONTROL EXIT: 0
```

— the CLG-28 declaration itself checks clean and is recorded in the
manifest; the infix `+` (LC2 lexer, src/cardalog/syntax.ml:459; locked
comparisons take single variable/integer operands) is the one refusal
standing between this artifact and a flip. The queued controller
arithmetic-routing decision for the locked route is the flip gate.

Disposition: **recorded-gap**, note refreshed in
`lanes/R4P2L-dispositions.json` (carries the standing R1 blocker record +
the new CLG-28 posture + the fresh route evidence; provenance names every
byte touched). The ledger row's `artifact_sha256`/`diagnostic` fields are
now stale relative to the rewritten artifact — apply-dispositions.py does
not update them; the controller should refresh at flip time.

## 3. The 17 accepted rows — LIMITATIONS sharpening only (commit e766e5053)

Each bullet sharpened FROM the stale "no locked construct/syntax" claim TO
the landed CLG-28/SUB-PARAM-1 posture, per-bullet accurate about which of
the unit's deployment parameters are sidecar-bindable configuration versus
identity-valued:

- **Sidecar-bindable (integer/timestamp configuration)**: CU-011
  crowdfund_deadline/1, CU-123/CU-135/CU-149 auction_end_time(/payout_time)/1,
  CU-136 campaign_deadline/1 + campaign_collection_deadline/1, CU-138
  escrow_deadline/1, CU-144 min_num_signatures/1, CU-212 escrow_price/1.
- **Identity-valued — the clauseless deployment-fact convention remains
  their honest home even under CLG-28 (SUB-PARAM-1 value ban)**: CU-011
  crowdfund_beneficiary/1, CU-019 factory_owner/1, CU-031 funds_owner/1,
  CU-035 token_receiver/1, CU-111 deployed_require_signature/1, CU-136
  campaign_owner/1, CU-144 multisig_signer/1, CU-147 credential_holder/1 +
  credential_authority/1, CU-154 vesting_owner/1, CU-203 buyer/1 + seller/1,
  CU-212 escrow_buyer/1 + escrow_seller/1.
- **56-zero placeholder instantiations retained (value cannot ride the
  channel)**: CU-029 receiver, CU-148 key — sharpened to name that the
  placeholder fact (or the clauseless alternative) remains the honest
  spelling because the deployment value is a key hash.
- Each sharpened bullet states: artifact byte-frozen (goal §0.7), no state
  change, locked-module compile publication stays the recorded A6/CLG-25
  boundary. CU-111's bullet additionally notes the P1 register DO example
  declares exactly its deployed_require_after as the param.
- Per-row provenance: `## R4-P2 <unit> provenance (lane R4P2L, 2026-10-13)`
  appended to each unit's VERIFICATION.md (18 headings incl. CU-039).
- Byte-freeze proof: `git diff HEAD~1 --name-only | grep -c "clog$"` → `0`
  (the sharpening commit carries zero artifact changes); the sweep (§5)
  re-ran all 154 routes — 154 HOLD, i.e. every accepted artifact still
  passes its route.

## 4. Fixture pin check + five route exits (before AND after)

```
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Identical before and after (`diff /tmp/r4p2l-pins-before.txt
/tmp/r4p2l-pins-after.txt` → empty; PINS UNCHANGED).

Five route exits — all 0 at the dispatch base AND at lane HEAD
(`/tmp/r4p2l-routes-before.txt` = `/tmp/r4p2l-routes-after.txt`): cabol
parse, pascard parse, adabasic parse, karda check, cardalog check on the
locked fixtures. ROUTE EXITS UNCHANGED.

## 5. Gates

- Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
  exit 0 at lane HEAD.
- Cardalog route sweep: `python3 scripts/test/family/route_sweep.py
  --langs cardalog --out /tmp/r4p2l-sweep-cardalog.jsonl` →

  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    cardalog  HOLD 154  IMPROVE   0  REGRESS   0
  ```

  0 REGRESS. CU-039's row: `recorded_state=recorded-gap,
  recorded_parse_exit=1, current_exit=1, verdict=HOLD` — the rewrite keeps
  its honest refusal. No flips, hence no IMPROVE verdicts (the ledger
  flip is the controller's scripted step from the dispositions file; a
  recorded-gap disposition changes only the note).
- Full-suite failure-set gate (forced, serialized):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` — 410 suite
  summaries (`/tmp/r4p2l-fulltest-run1.log`, exit 1). **All 17 base
  signatures reproduced** (a4g-fc05-residual:12; adabasic-installed-api:
  {0,1,8}; constant provenance:{6,7}; CPS producer seams:{0,1,10,11,12,13};
  flagship-envelope:5; lsp_compile_helper:5; pascard-pc03-installed-api:0;
  test_blaster_theorem_keywords:2; threshold-v2:15). Two extra classes:

  - **driver-d2 (the recorded contended-timing flake class)** — 24 case
    signatures in run 1 (load 53; an external cardano.bean/Java job was
    running throughout). Rerun discrimination, three samples: 24 → 20 → 10
    failing cases with **disjoint, varying identities**
    (`/tmp/r4p2l-driver-rerun.log`, `/tmp/r4p2l-driver-rerun2.log`), all
    with the failure body `route-timeout: r000: route exceeded 1.000
    seconds (reaped=false …)` — the identical body line recorded in P1's
    own capture (`/tmp/r4p1l-fulltest-run1.log:4282`). P0's report (§7)
    proved the class AT BASE under contention (96 error lines at base vs 1
    at HEAD in that round). Four orphaned `test_driver_d2.exe` processes
    from this session's runs were found hung and terminated per the P1
    precedent (this session's own orphans; no user processes touched);
    the post-cleanup sample shows the count shrinking (10). This lane's
    diff touches no build input (proof below), so the driver binary is
    byte-identical to the dispatch base's. **Flake class, not
    lane-introduced, not deterministic.**
  - **reg-c07-lexer-columns:15 — a NEW deterministic-at-base signature;
    NOT introduced by this lane; recorded for the controller.** Provenance
    (three-point build history, throwaway worktree
    `/tmp/r4p2l-preregr4p1c`, shared dune cache):
    - pre-R4P1C merge parent `4f5d34d03`: `Ran: 17 tests … OK` (exit 0);
    - the R4P1C merge `ed6874f3f` itself: `FAILED: Cases: 17 … Failures: 1`
      (reg-c07-lexer-columns:15);
    - my dispatch base `483e2800d` and lane HEAD: same FAILED :15 — and
      `git diff --name-only 483e2800d..HEAD` over everything outside
      `examples/` and `lode/` is **empty**, so the suite binary at my HEAD
      is byte-identical to the dispatch base's; my two commits cannot
      affect it.
    The failing case is "FIX3: preprocessed PARSE-038 points at OCCURS"
    (test/reg_C07_lexer_columns.ml:662) — a fixed-literal source parsed via
    `Cabol_parser.Parse.parse_file` (the preprocessed path), asserting the
    diagnostic position of `OCCURS`. It is environment-path-sensitive at
    the same binary: PASS with a fresh `/var/folders/…/tmp.XXXX` TMPDIR,
    FAIL under the default TMPDIR and under `/tmp` (deltas observed:
    `expected: 9 but got: 0` raw, `expected: 11 but got: 34` under direnv;
    P1 recorded `expected: 34 but got: 11` and classified the case a flake
    because it passed standalone in ITS worktree — at the P1L worktree's
    pre-R4P1C source). Whether this is a CBL-41 grammar-extension position
    regression on the preprocessed path or a test needing re-pin is a
    controller ruling; it is outside this lane's ACL (no surface changes;
    the cabol parser is not mine). **This signature is persistent-at-base,
    so the honest gate statement is: 17 base + this one pre-existing,
    lane-independent signature — introduced by the controller's own R4P1C
    merge, with the proof above.**
- Cardalog directory gate: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/cardalog --force` → exit 0, 62 suites, 0 failures, including the P1
  33-test param suite (`Ran: 33 tests … OK`).

## 6. Findings, uncertainties, disclosed limitations

1. **No cardalog row could flip this wave, for two independent recorded
   reasons.** (i) The one parameterization-bearing recorded-gap row
   (CU-039) is blocked by the `+` arithmetic class (§2.3) — re-verified
   flip-ready the day that class closes. (ii) Even for rows whose route
   passes, the applied-instance compile that a flip semantics requires is
   not published through any CLI route for cardalog yet: locked modules
   refuse lowering (CLOG-LOCKED-ROUTE, CLG-25 posture — P1's recorded
   boundary) and canonical PARAM sources refuse at the CLI boundary
   (CLOG-CANONICAL-PARAM, A6). The dispositions contract handles this
   honestly: the flip condition is stated per-row in the refreshed note.
2. **The ledger's 14 recorded-gap rows are all non-parameterization
   classes.** The WO's "ledger reality" note anticipated the shortfall; the
   SS1 intersection makes it exact: 1 of 14. CU-023/CU-181 carry
   parameterization bullets whose homes are contract-param-only (no call
   site) or datum-relocated fences — outside the direct-beneficiary class —
   so their notes were NOT touched (they name their true blockers).
3. **Identity-typed parameters cannot be sidecar-bound (SUB-PARAM-1 value
   ban); the CLG-28 register text carries a naming tension worth a
   controller look**: its DO declares `:- param(fee_pkh/1).` (a key-hash-
   named parameter) while its DON'T forbids passing a key hash as the
   parameter VALUE — so a fee_pkh declaration can only ever sit in audit
   form. I applied the law as written (identity values stay out of
   sidecars; the clauseless deployment-fact convention covers
   identity-valued parameters). If the controller intends pkh-typed
   parameters to be bindable, the register needs to say so explicitly;
   nothing in this lane depends on that ruling.
4. **Sidecar naming**: this lane lands `<unit>.deployment.json` next to the
   artifact (F9 sanctions sidecar files inside unit dirs). Sibling R4-P2
   lanes may name differently; the controller reconciles at merge.
5. **The CU-039 ledger row's `artifact_sha256` and `diagnostic` fields are
   stale after the rewrite** (apply-dispositions.py updates state/note/
   revision/date only). Controller bookkeeping at flip time.
6. **Scope honesty**: no new surface, no compiler/test-code changes, no
   register-file edits (sections/ untouched; proposal below). The 516
   accepted rows outside my derived list: untouched. Locked fixtures:
   byte-frozen (§4).

## 7. Dispositions

`lanes/R4P2L-dispositions.json` — one row (CU-039, recorded-gap, refreshed
note + provenance), dry-validated against apply-dispositions.py's checks
(ledger artifact/unit match, flippable state, terminal disposition, no bare
note). The controller runs the script to flip the ledger.

---

## REGISTER PROPOSAL

(You propose, controller applies. `sections/cardalog.md` is controller-
owned; this lane does not edit it. CLG-28 is applied — proposal below is an
AMENDMENT block appending corpus-facing conventions this wave landed, plus
a boundary-clarifying sentence. Controller owns final numbering; if a new
id is preferred, CLG-29 is next.)

````markdown
### CLG-28 (amendment, R4-P2 corpus re-expression) — sidecar files ride
next to the artifact; identity-valued parameters stay clauseless

**DO** name a corpus unit's deployment sidecar
`<unit-id>.deployment.json` beside the translated artifact (e.g.
`CU-039-…-vault-aiken.deployment.json` next to the `.clog`), content
exactly the SUB-PARAM-1 contract
`{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}` — names
matching the artifact's declared param list exactly (exact case); the
file is the compile-time deployment input, never read by the check
route, and its `data` values are configuration (integers, timestamps,
thresholds), never identity. **DO** keep a key-hash/policy-id-valued
parameter on the clauseless deployment-fact convention (CLG-19.3) even
where a `:- param(name/1).` declaration is spellable — SUB-PARAM-1
forbids identity literals in source AND sidecars, so such a parameter
can never be sidecar-bound; declaring it only produces a permanently
audit-form binder. **DO** re-express a recorded-gap artifact's
sidecar-bindable parameters as declared `:- param/1` facts even while
another census class blocks the route: the declaration checks clean
(manifest `declared_params`), and the refreshed note names the one
remaining blocker. DON'T: inline a sidecar value into the artifact or
its comments (the FAM-2 placeholder-mutation failure); bind a key hash,
policy id, or script hash through the sidecar; flip a row on a
declaration whose route still refuses for an unrelated recorded class —
the flip condition is route exit 0 on the applied instance, and a
pending-route blocker (the A+B arithmetic class, the strict-upper `<`
fence) keeps the row recorded-gap with its note naming exactly that.

Minimal DO (the CU-039 pattern this wave landed):

```prolog
:- param(vault_wait_time/1).        % declared deployment fact (CLG-28)
vault_owner(Owner).                 % identity-valued: stays the clauseless
                                    % deployment relation (SUB-PARAM-1)
From > WaitTime + LockTime          % still the recorded arithmetic blocker
```

with `CU-039-….deployment.json` =
`{"params":[{"name":"vault_wait_time","data":"190e10"}]}` beside it.

DON'T counter-example:

```prolog
:- param(vault_owner/1).            % legal declaration — but its value is a
                                    % key hash; the sidecar may never carry
                                    % it, so this binder can never leave
                                    % audit form. Keep vault_owner/1
                                    % clauseless (CLG-19.3) instead.
```
````

---

*Evidence files this session: `/tmp/r4p2l-pins-{before,after}.txt`,
`/tmp/r4p2l-routes-{before,after}.txt`, `/tmp/r4p2l-fulltest-run1.log`
(forced full capture), `/tmp/r4p2l-driver-rerun{,2}.log` (flake
discrimination), `/tmp/r4p2l-sweep-cardalog.jsonl`, `/tmp/r4p2l-dirgate.log`,
`/tmp/r4p2l-cu039-control.clog` (control run), `/tmp/r4p2l-hexcheck2.{cabol,
json,uplc}` (sidecar hex validation), throwaway worktree
`/tmp/r4p2l-preregr4p1c` (reg-c07 three-point provenance).*
