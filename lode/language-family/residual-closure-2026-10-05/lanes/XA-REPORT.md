# Lane XA report — adabasic certifying/voting/proposing boundaries (WO-R3-XA)

RESIDUAL-CLOSURE-2026-10-05, stage R3 wave 2 (the three governance
purposes). Worktree `/Users/angerman/Projects/zw3rk/cabol-xa-res01`,
branch `family/xa-res01`, branch point = the controller HEAD at dispatch
`320b75b98` (>= the R2-exit; includes this work order). Worker:
GLM-5.3-Flash implementation lane per the campaign's provider directives.
Independent GLM-5.3 review expected per COMMON-LAWS. All commands below
were executed in this worktree during this lane.

## Summary

**Mission SHIPPED — all three mission items terminal, none recorded-gap.**

The pre-lane refusing code paths (root cause first):

- `src/adabasic/syntax_parser.ml` — `purpose_context_purpose` (pre-lane
  lines 1310–1315) mapped only `"SPENDING" | "MINTING" | "REWARDING"`; a
  CERTIFYING/VOTING/PROPOSING purpose word hit the `ABAS-E2280` refusal at
  pre-lane line 1345 ("…%s CONTEXT is not sanctioned on this surface
  (record a purpose gap)").
- `src/adabasic/basic_check.ml` — the `WITH PAYLOAD AS <record>` gate
  (pre-lane lines 941–948) refused the payload decode under every purpose
  except Rewarding/Minting (`ABAS-E-NARROW`).
- `src/adabasic/adabasic_canonical_cli.ml` — the compile fallthrough
  (pre-lane lines ~1576–1579) sent every non-Spending CONTEXT validator
  unclaimed by an earlier residual route to `ABAS-E2402`.

All three are superseded by the sanctioned boundaries:

1. **The purpose lines are sanctioned surface** (mirroring
   `SPENDING/MINTING/REWARDING CONTEXT`): `CERTIFYING CONTEXT Ctx`,
   `VOTING CONTEXT Ctx`, and `PROPOSING CONTEXT Ctx` each parse, fixing
   both the purpose and the context name (`purpose_context_purpose` now
   maps all six script purposes). The `ABAS-E2280` branch stays in the
   parser as defense in depth (it is unreachable for the six purpose
   words); its message and the two dangling-shape messages now name all
   six sanctioned spellings.
   *[Corrected in the R3 fix round: with all six words mapping in both
   steps the branch was unreachable on every input, so it has been
   removed outright — the two word→purpose steps are folded into one and
   the code no longer exists; the purpose-line refusals are the
   malformed / dangling shapes (ABAS-E2101 and the malformed-shape
   messages, which name all six spellings). Round-1 text kept as
   history.]*
2. **The governance policy legs are shipped** — eight legs across the
   three purposes in REQUIRE position over `WITH PAYLOAD AS <record>`,
   lowered end-to-end by the new `src/adabasic/basic_governance_residual.ml`
   through the real compiler (checked Core → CPS → UPLC; CLI `compile`
   exit 0; the report exemplars measure 24,821 / 45,870 / 16,694 bytes of
   residual UPLC text for the certifying / voting / proposing two-leg
   programs). *[Corrected in the R3 fix round: after the corrected
   cert-kind gate the certifying exemplar measures 35,676 bytes (the
   gate adds one comparison level); voting stays 45,870 and proposing
   16,694 — re-measured through the same CLI, `compile` exit 0,
   mode=residual stamp=[RESIDUAL-SC]. Round-1 figures kept as
   history.]*
   Identity is FAM-2-clean: every policy view is the purpose's
   own ScriptInfo payload — CertifyingScript Constr 3 [Integer, TxCert],
   VotingScript Constr 4 [Voter], ProposingScript Constr 5 [Integer,
   ProposalProcedure] (`src/common/plutus_v3.ml:65-67`,
   `src/cps/transform.ml:5491-5564`) — read from the transaction context
   only; the legs carry **no identity operand**, and no identity literal
   spelling exists.
3. **The governance-context DIM keeps its recorded refusal** (expected
   posture, pre-existing gate): the R2-AD datum-module pass sanctions the
   initialized DIM only under `validator.purpose = Spending`
   (`src/adabasic/basic_datum_module.ml:421-432`), so a DIM under any of
   the three governance purpose lines keeps the located `ABAS-E2279`
   naming the SPENDING-only form. Tested at
   `test_datum_dim_refused_under_governance` (line-pinned). Datum is a
   spending concept; the register does not name a governance DIM, so
   nothing was sanctioned.

**Wrong-purpose law (fail-closed, located at runtime by the S-02 gate):**
the purpose gates (`Cabol_backend.Purpose_gate.guard_shape`, Certifying
= tag 3 arity 2, Voting = tag 4 arity 1, Proposing = tag 5 arity 2,
`src/backend/purpose_gate.ml:22-28`) dominate each body — a SPENDING
program under a governance context line rejects before any policy leg
runs, and vice versa a governance ScriptInfo under any other purpose's
validator rejects. Malformed ScriptInfo (wrong tag, wrong arity,
non-integer index/deposit, unknown Voter tag) rejects with named
messages. All tested at the CEK level on concrete V3 fixtures.

## Per-item verdict

| Item | Verdict | Evidence |
|---|---|---|
| CERTIFYING / VOTING / PROPOSING CONTEXT purpose lines | shipped | parse-positive + format round-trip tests (`test_parse_positive`, `test_format_round_trip`); all six spellings pinned parse-positive in `test_qr_route_landing` |
| Certifying legs: CERT_AT_INDEX, CERT_CREDENTIAL_IS | shipped | CEK accept/reject matrix (`test_cert_at_index_semantics`, `test_cert_credential_is_semantics`) |
| Voting legs: VOTER_IS_COMMITTEE/DREP/STAKE_POOL, VOTER_CREDENTIAL_IS | shipped | CEK accept/reject matrix (`test_voter_role_semantics`, `test_voter_credential_is_semantics`) |
| Proposing legs: PROPOSAL_DEPOSIT_AT_LEAST, PROPOSAL_ACTION_IS | shipped | CEK accept/reject matrix (`test_proposal_deposit_semantics`, `test_proposal_action_semantics`) |
| Identity from context only (FAM-2) | upheld | every leg reads its ScriptInfo payload; no identity operand exists on any leg; credentials/keys carry no literal spelling (ABAS-E2273 law at check, `resolve_credential` at lowering) |
| Wrong ScriptInfo shape rejects located | shipped | spending-under-certifying, tag 7, arity-1, non-integer index/deposit, unknown Voter tag, malformed ProposalProcedure/action — all reject (tested) |
| Governance-context DIM | recorded (correct refusal, pre-existing gate) | ABAS-E2279 at the DIM, message names the SPENDING form (tested, line-pinned) |
| Coverage rows | none owned this wave | dispositions file N/A per WO; no corpus artifact touched |

## Design decisions the reviewer should check

- **Claiming is X-R-shaped, with GEN-7 protected upstream.** Every
  CERTIFYING/VOTING/PROPOSING CONTEXT validator that *reaches* the route
  is claimed (fail closed, located): bodies that do not decode
  `WITH PAYLOAD AS <record>` over that purpose's own legs refuse with a
  located `ABAS-XA-CORE` — never a silent accept. GEN-7 purpose-gated
  empty ACCEPT (both the structural form and the
  `VALIDATOR Main <PURPOSE>` + `CONTEXT … AS SCRIPTCONTEXT` prefix form)
  is owned by `Basic_core_residual`'s `purpose_gated_always_accept`
  (`src/adabasic/basic_core_residual.ml:278-283`) *earlier in the
  dispatch chain* (`adabasic_canonical_cli.ml` residual chain order:
  core → V-A → D-A → T-A → X-R → MA → **XA** → purpose fallthrough), so
  it never arrives here; `test_gen7_empty_accept_unchanged` pins both
  shapes on all three purposes (compile + eval gate). A mixed family (a
  certifying body with a voting leg) refuses — each body states one
  purpose's own legs.
- **Each leg family reads ONLY its ScriptInfo payload.** No governance
  leg walks TxInfo, so the route validates the ScriptContext exact-arity
  shape and the redeemer payload but projects no TxInfo field (the
  pre-opt unused-binding warning MA's shared decoder shape would emit is
  gone — the projection itself is omitted; the exact_list arity check
  stays). This is cheaper UPLC than the sibling routes and is disclosed
  in the module header.
- **CERT_CREDENTIAL_IS decodes both sides fail-closed.** The certificate
  (ScriptInfo field 1) is unwrapped tag-sensitively: the Conway
  credential-carrying cert kinds (TxCert tags 0–6 and 9–10: RegStaking,
  UnRegStaking, DelegStaking, RegDeleg, RegDRep, UpdateDRep, UnRegDRep,
  AuthHotCommittee, ResignColdCommittee — the
  `PlutusLedgerApi/V3/Data/Contexts.hs` declaration order, field 0 a
  Credential for each) carry their Credential at field 0; the pool kinds
  (PoolRegister 7, PoolRetire 8) carry none and are well-formed
  "no"s (a named reject, like X-R's pointer-keyed withdrawals); a
  negative or unknown tag fails closed (the X-R F4 exact-membership
  test, never a bare `<= 10` upper bound). The certificate's Credential
  decodes once (tag-sensitively, fail closed → payload bytes), then the
  shared `credential_payload_eq` chain (lane X-R verbatim) decodes the
  operand and compares payloads bytewise, tag-insensitively on
  {PubKey, Script}.
  *[Corrected in the R3 fix round: the round-1 text above stated the
  inverted table — "tags 2–9: RegDeleg, RegDRep, UpdateDRep, UnRegDRep,
  StakeRegister, StakeRegisterDeleg, StakeDeleg, StakeUnRegister" vs
  "pool kinds 0–1" — with invented constructor names that do not exist
  in Conway Plutus; kept here as history.]*
- **VOTER_CREDENTIAL_IS mirrors the X-R decode-once shape.** The Voter
  (Committee 0 [Credential], DRep 1 [Credential], StakePool 2
  [PubKeyHash]) decodes once: committee/DRep branches unwrap their
  Credential to payload bytes (tag ∈ {0,1}, fail closed); the
  stake-pool branch binds the raw key bytes in the credential slot (the
  equality leg rejects on tag ≤ 1 before that binding is ever compared).
  Role probes compare the decoded tag only; an unknown Voter tag errors
  at the decode before any leg runs.
- **PROPOSAL_ACTION_IS uses a sanctioned kind-word operand.** The seven
  Conway GovernanceAction kinds (ParameterChange 0, HardForkInitiation 1,
  TreasuryWithdrawals 2, NoConfidence 3, UpdateCommittee 4,
  NewConstitution 5, InfoAction 6 — `PlutusLedgerApi.V3.Contexts.hs`) are
  sanctioned keywords resolved at check (`Basic_core.
  governance_action_kind_tag`); an unknown word refuses located
  (ABAS-E2299) naming the seven. The lowering pins the ProposalProcedure
  record (Constr 0 [deposit; returnAddress; action] — a wrong
  constructor tag fails closed) and compares the action's constructor
  tag; a non-constr action faults the machine (fail closed).
- **CERT_AT_INDEX is exact equality — no non-negative guard.** Equality
  has no trivially-true trap: a negative *field* operand is a
  well-formed "no" (ledger cert indices are non-negative). A negative
  *literal* is still refused at check (ABAS-E2261) — one uniform bound
  spelling across the whole REQUIRE surface, matching the MA/X-R bound
  law. PROPOSAL_DEPOSIT_AT_LEAST keeps the runtime non-negative guard
  for field bounds (a negative bound would make `>=` trivially true —
  the fail-open trap), exactly like the X-R rewarding bound.
- **The route refuses an empty-legs payload body** (`ABAS-XA-CORE`): a
  decoded payload with no stated policy never silently accepts (the MA
  precedent — the early silent-accept bug class is guarded by
  `test_route_refusals_located`).

## Semantics table (the new forms)

| Form | Accepts iff | Fails closed on |
|---|---|---|
| `CERTIFYING/VOTING/PROPOSING CONTEXT Ctx` (line) | — fixes purpose + context name | a dangling purpose word without a context name (ABAS-E2101, located, names all six spellings) |
| `WITH PAYLOAD AS <record>` under a governance line | Constr 0 redeemer, exact declared field count, fields typed as declared | missing/malformed payload, wrong field count, unsupported field type (ABAS-XA-CORE at plan time); under SPENDING keeps ABAS-E-NARROW |
| `CERT_AT_INDEX(idx)` | ScriptInfo's Integer index (field 0) equals the operand | non-integer index (machine fault), unknown/wrong-arity ScriptInfo, negative literal at check (ABAS-E2261); a negative field operand is a well-formed "no" |
| `CERT_CREDENTIAL_IS(cred)` | the certificate is a credential-carrying Conway cert kind (tags 0–6 and 9–10) whose Credential payload equals the operand | pool certs (PoolRegister 7 / PoolRetire 8) = well-formed "no" (named reject); negative/unknown cert tag; Credential tag ∉ {0,1}; non-bytestring payload (machine fault); malformed ScriptInfo |
| `VOTER_IS_COMMITTEE` / `VOTER_IS_DREP` / `VOTER_IS_STAKE_POOL` | the decoded Voter tag equals the probed role | unknown Voter tag (decode error), non-constr Voter (machine fault), wrong-arity VotingScript |
| `VOTER_CREDENTIAL_IS(cred)` | a Committee/DRep voter whose Credential payload equals the operand | stake-pool voter = well-formed "no" (named reject); credential tag ∉ {0,1}; unknown Voter tag; malformed ScriptInfo |
| `PROPOSAL_DEPOSIT_AT_LEAST(bound)` | ScriptInfo's deposit Integer (field 0) >= bound | negative field bound (runtime guard), negative literal (ABAS-E2261), non-integer deposit (machine fault), malformed procedure (wrong Constr tag) |
| `PROPOSAL_ACTION_IS(kind)` | the ProposalProcedure's governance action has the named Conway kind tag | unknown kind word (ABAS-E2299 at check), malformed ProposalProcedure (fail closed), non-constr action (machine fault) |
| `DIM x AS T = Ctx.Datum` under a governance line | never (SPENDING-only) | ABAS-E2279 at the DIM, located |

Error codes assigned (next free after the minting wave's ABAS-E2292,
checked against `src/adabasic` before assignment): arity
`ABAS-E2293`/`E2294`/`E2295` (the three role probes share one row — one
law)/`E2296`/`E2297`/`E2298`; unknown kind word `ABAS-E2299`. Operand
types reuse the register rows the laws mirror — Credential `ABAS-E2273`,
index/deposit bound `ABAS-E2257`, negative literal `ABAS-E2261`. Route
refusals: `ABAS-XA-CORE` (located at the validator span).

## Test evidence (real tails)

`test/adabasic/test_xa_governance.ml` — 20 tests, value-level through
`Canonical.compile_source` → reference CEK on concrete V3 ScriptContext
fixtures (Conway-exact shapes: CertifyingScript Constr 3
[index, TxCert] with real TxCert RegStaking(0)/UnRegStaking(1)/
RegDRep(4)/PoolRegister(7)/PoolRetire(8)/ResignColdCommittee(10) —
the `PlutusLedgerApi/V3/Data/Contexts.hs` declaration order; Voter
Committee(0)/DRep(1)/StakePool(2);
ProposingScript Constr 5 [deposit, ProposalProcedure Constr 0
[deposit, addr, action]] with TreasuryWithdrawals(2)/Info(6) actions),
ScriptInfo patched per purpose, the policy payload riding the redeemer:

```
$ DUNE_CACHE=enabled direnv exec . ./_build/default/test/adabasic/test_xa_governance.exe
Ran: 20 tests in: 0.21 seconds.
OK
```

*[The round-1 fixtures built the inverted stand-in table
(StakeRegister(6)/RegDRep(3)/PoolRegister(0), invented names); the
matrix above is the fix-round corrected one — the round-1 suite tail
is kept as history.]*

Accept/reject sides driven per leg (selection): CERT_AT_INDEX 2=2
accepts, 1≠2 rejects, a negative field operand rejects (well-formed
"no"), literal 0 with index 0 accepts and index 1 rejects;
CERT_CREDENTIAL_IS accepts RegStaking(0)/UnRegStaking(1)/RegDRep(4)
and a Script-tag credential with equal payload, rejects different
bytes, PoolRegister(7) and PoolRetire(8) as the named well-formed
"no", an unknown tag 11, and a negative tag; role probes accept exactly
their role and reject the other two (3×2
matrix); VOTER_CREDENTIAL_IS accepts committee/DRep/Script-tag
credential equality, rejects different bytes and a stake-pool voter;
PROPOSAL_DEPOSIT_AT_LEAST accepts 100≥5 and 100≥100, rejects 4<5 and a
negative field bound (runtime guard), literal 500 accepts 2,000,000 and
rejects 499; PROPOSAL_ACTION_IS accepts TREASURY_WITHDRAWALS on a
treasury action and INFO on an info action, cross-rejects, and fails
closed on a malformed procedure (wrong constructor tag) and an unknown
action kind (tag 9). *[Fixture matrix corrected in the R3 fix round to
the real Conway kinds; the round-1 list — "accepts StakeRegister(cred)
and RegDRep(cred) … rejects … an unknown tag 10" over the inverted
stand-in table — is kept as history in the fix-round section below.]*

Wrong purpose: `spending_script_info` under the certifying validator,
ScriptInfo tag 7, arity-1 CertifyingScript, a non-integer certificate
index, a non-constr Voter, an unknown Voter tag 9, a non-integer
deposit, a wrong-arity ProposingScript, a non-constr payload, and a
wrong payload field count all reject; non-constr and wrong-arity
payloads fail closed.

Located diagnostics (exact 1-based positions through the compile route):
arity `ABAS-E2293..E2298` at the call (line 10/9, column 17);
`ABAS-E2257` at the index/bound operand (column 31/43), `ABAS-E2273` at
the credential operand (column 36), `ABAS-E2261` at negative literals
(column 31/43), `ABAS-E2299` at the kind word (column 36); the dangling
purpose line `ABAS-E2101` at line 8 column 5 naming all six sanctioned
spellings; the FUNCTION-name collision naming `reserved for
CERT_AT_INDEX`; `ABAS-XA-CORE` route refusals at the validator span
(mixed family, ACCEPT-only payload body, non-payload body); the
DIM-under-governance `ABAS-E2279` at line 6 naming the SPENDING-only
form.

Sibling suites (all re-run in this worktree at HEAD `4d64ac702`):

```
test_ma_minting:       Ran: 15 tests in: 0.21 seconds. OK
test_xr_rewarding:     Ran: 14 tests in: 0.20 seconds. OK
test_qr_route_landing: Ran: 11 tests in: 0.54 seconds. OK
test_gen7_purposes:    Ran:  8 tests in: 0.20 seconds. OK
test_gen10_context_purpose: Ran: 11 tests in: 0.24 seconds. OK
test_gen5_nested_mint: Ran:  8 tests in: 0.15 seconds. OK
test_purpose_overflow_p0:   Ran: 23 tests in: 0.21 seconds. OK
```

`test_adabasic_installed_api` shows exactly the 3 INHERITED failures
(`:0,:1,:8` — the stale `syntax_ast.mli` digest pin recorded in
`base-test-failures.txt`, controller-booked); my `basic_core.mli`
re-pin asserts clean (see Disclosures 2).

## §3 Gates (all executed in this worktree)

**Fixture pins — before and after, byte-identical:**

```
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```
(identical before the lane, after the lane, and matching the MA report's
record).

**Five locked-fixture routes — before and after, all exit 0:**

```
cabol parse exit: 0          pascard parse exit: 0
adabasic parse exit: 0       karda check exit: 0
cardalog check exit: 0
```

**Route sweep (`python3 scripts/test/family/route_sweep.py --langs
adabasic`):**

```
sweep: 154 rows  HOLD 154  IMPROVE   0  REGRESS   0
  adabasic  HOLD 154  IMPROVE   0  REGRESS   0
```
154 rows hold; 0 REGRESS — the lane fails nothing.

**Failure-set gate** (`DUNE_CACHE=enabled direnv exec . dune build -j 1`
exit 0 at HEAD `4d64ac702`; `DUNE_CACHE=enabled direnv exec . dune test
-j 1 --force`, FINAL capture at HEAD `34d835381` + the digest re-pin
verified after): **exactly the 17 base signatures, 0 NEW deterministic
signatures** — `a4g-fc05-residual:12`,
`adabasic-installed-api:{0,1,8}` (the controller-booked stale
`syntax_ast.mli` row; my `basic_core.mli` re-pin asserts clean),
`constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
`flagship-envelope:5`, `lsp_compile_helper:5`,
`pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
`threshold-v2:15`. `reg-c07-lexer-columns:16` (the MA-recorded flake)
appeared in the first capture and is ABSENT from the final capture;
five same-binary reruns flip F/OK/F/OK/OK — one-rerun discriminated,
recorded per the law.

**driver-d2 / driver-d3 (a contended-timing flake class, proven at
base — not a new signature):** the forced captures carried a varying
subset of `driver-d2:*` / `driver-d3:*` failures (capture 1:
`driver-d2:{2,5,6,9..16,32,33,37}`, `driver-d3:{11,22,26}`; final
capture: `driver-d2:{18,32,33}`, `driver-d3:22`). Every failure message
is the same timing class — `route exceeded 1.000/2.000 seconds
(reaped=false …)` — inside the family-driver's bounded-route harness.
Discrimination evidence:

1. **Base proof** (COMMON-LAWS: "prove it at your base commit"): a clean
   worktree at the branch point `320b75b98` (no XA diff), `dune build -j 1
   test/family_driver/` exit 0, direct runs → `test_driver_d2.exe`:
   `FAILED: Cases: 50 … Failures: 7`, `test_driver_d3.exe`: `FAILED:
   Cases: 27 … Failures: 7` — the same class fails at base under host
   contention (load average 24.6 over 15 min during the lane; `mds` at
   98% CPU plus a foreign clang build observed).
2. **Identity-varying**: no failing test identity repeats across runs
   (base, capture 1, final capture, and direct reruns all differ) — the
   suites are timing-sensitive, not assertion-broken.
3. **No linkage**: `test/family_driver/dune` declares the driver suites'
   libraries as `cabol.family_driver`, `cabol.family_evidence`,
   `cabol.common`, `unix`, `ounit2` (and `yojson` for d3) — they do not
   link `cabol.adabasic`, so this lane's diff cannot reach them.

Per the scheduling law ("preserve … contended timing runs as
inconclusive"; "never weaken assertions") these are recorded as
contended-timing flakes with the base proof above; the smallest affected
gate should be re-run by the controller after contention drops.

## Disclosures / uncertainties

1. **Three pre-existing test pins asserted the law this wave supersedes**
   (`test_ma_minting.ml` and `test_xr_rewarding.ml`: "CERTIFYING/VOTING
   CONTEXT: ABAS-E2280"; `test_qr_route_landing.ml`:
   `test_purpose_line_spending_only` CERTIFYING/VOTING E2280 pins). All
   were updated to pin the new law (parse-positive: purpose + context
   name asserted; the located pin preserved on the dangling purpose-line
   shape, ABAS-E2101, with exact line/column). This is a sanctioned law
   change per WO-R3-XA mission item 1, not a weakened assertion — the
   QR suite's refusal pin keeps its located assertion at the same
   position, now on the dangling shape.
2. **`basic_core.mli` digest re-pinned** in
   `test_adabasic_installed_api.ml` (`416665d4…` → `fe92192a…`), the
   lane X-R/MA precedent ("digest re-pinned. Additive only") — my eight
   constructors + the `governance_action_kind` type extend
   `Basic_core.expr`. Without it the same three INHERITED signatures
   fail on MY digest instead of the controller-booked `syntax_ast.mli`
   row; after the re-pin the suite's three failures are exactly the
   recorded row.
3. **The `ABAS-E2280` parser branch stays in the code** though all six
   purpose words now map — it is unreachable for purpose words and kept
   as defense in depth; its message (and the two dangling-shape
   messages) now name all six sanctioned spellings, so the older
   "names the minting/rewarding spelling" message assertions in the
   sibling suites still hold.
   *[Corrected in the R3 fix round (review finding 3): the branch was
   unreachable on every input — `validator_purpose_word` recognizes
   exactly the six words `purpose_context_purpose` maps — so "unreachable
   for purpose words" understated it. The dead branch has been deleted
   outright (the two steps folded into one); the sibling suites' pins
   were already moved to parse-positives in the lane commit `7822b5c80`
   with the located refusal kept on the dangling shape, so no assertion
   referenced the deleted branch. Round-1 text kept as history.]*
4. **Unread payload fields and the action field-list binding emit
   BE-UPLC-STRUCT-W "Unused binding" warnings** (e.g. a role-probe
   program never reads the payload `Who` field; PROPOSAL_ACTION_IS
   never reads the governance action's fields — it compares only the
   constructor tag). Warnings only, exit 0, the same warning class the
   MA route emits; no behavioral difference.
5. **No TxInfo walk**: every governance policy view is the purpose's own
   ScriptInfo payload, so the route projects no TxInfo field (the
   ScriptContext exact-arity check stays). This is a deliberate,
   disclosed deviation from the sibling routes' decode shape (their
   legs read mint/withdrawals; none of mine read TxInfo).
6. The three purposes have no adabasic corpus classes and no coverage
   rows (the 3 adabasic corpus rows closed in R1) — the dispositions
   file is N/A per the WO; the register proposal below is the surface
   appetite.

## R3 FIX ROUND — the CERT_CREDENTIAL_IS cert-kind table corrected per the round-1 review (2026-10-12)

The round-1 review (`lode/critical-review/residual-closure-r3/xa/REVIEW.md`,
verdict **REVISE**, reviewer GLM-5.3, fresh context, 2026-10-12) blocked the
merge on one finding: the CERT_CREDENTIAL_IS cert-kind classification was
**inverted** against the authoritative Conway `TxCert` encoding. The round-1
text above is kept as written; the false spots are corrected in place with
`*[Corrected in the R3 fix round: …]*` markers. Findings 2 (the report and
ABA-32 asserting the false table with constructor names that do not exist in
Conway Plutus) folds into this fix; finding 3 (the dead ABAS-E2280 branch) is
fixed by deletion.

**The mechanism (finding 1).** The reviewer verified (and this round
re-verified by fetching
`plutus-ledger-api/src/PlutusLedgerApi/V3/Data/Contexts.hs` at master) that
the Conway `TxCert` declaration order — which is what `ToData` constructor
tags follow and what a script receives — is: RegStaking 0
[Credential; Maybe Lovelace], UnRegStaking 1, DelegStaking 2, RegDeleg 3,
RegDRep 4, UpdateDRep 5, UnRegDRep 6, PoolRegister 7 [PubKeyHash;
PubKeyHash], PoolRetire 8 [PubKeyHash; Integer], AuthHotCommittee 9,
ResignColdCommittee 10. Credential-carrying (field 0 is a Credential):
**0–6, 9, 10**; pool kinds: **7, 8**. The lane had it backwards: tags 0–1
were read as pool and 2–9 as credential-carrying, so a REAL RegStaking cert
with a matching credential was rejected as a "pool registration", a REAL
PoolRegister machine-faulted (`unConstrData: expected Constr Data` — its
PubKeyHash walked the credential decode), and ResignColdCommittee(10)
rejected as unknown. The error direction was fail-closed everywhere (no
silent accept, no wrong-purpose acceptance — the reviewer probed all three
purposes), which is why this is a fix, not a retraction.

The fix (`src/adabasic/basic_governance_residual.ml`, `cert_credential_is_leg`):
the tag gate is now the exact membership chain `≤ 6 → credential`,
`≤ 8 → pool "no"`, `≤ 10 → credential`, else reject (negatives still reject
first — the X-R F4 test), and the module/leg/doc comments state the real
table (`basic_core.ml`'s `Cert_credential_is` doc comment corrected too; the
`.mli` carries no tag table, so the installed-API digest is unchanged). The
fixtures (`test/adabasic/test_xa_governance.ml`) now build REAL Conway
shapes — `tx_cert_reg_staking`/`tx_cert_un_reg_staking` (Maybe Lovelace =
Nothing), `tx_cert_reg_drep` (tag 4), `tx_cert_pool_register` (tag 7),
`tx_cert_pool_retire` (tag 8), `tx_cert_resign_cold` (tag 10) — replacing
the round-1 invented stand-ins (`TxCertStakeRegister` 6 etc.). The corrected
certifying CEK matrix: RegStaking(0)/UnRegStaking(1)/RegDRep(4)/
ResignColdCommittee(10) with a matching credential ACCEPT; a Script-tag
credential accepts; different bytes reject; PoolRegister(7) and PoolRetire(8)
reject via the policy's named Error term — asserted exactly
(`assert_reject_policy_error`: the reference CEK surfaces the policy Error as
the bare `"error term"` failure, while a machine fault would carry its own
builtin text, so the exact match proves the round-1 `unConstrData` fault
class is gone); unknown tag 11 and a negative tag reject.

**Finding 3 — the dead branch deleted.** `syntax_parser.ml`'s
`validator_purpose_word` (recognizes exactly the six purpose words) and
`purpose_context_purpose` (mapped the same six) made the `ABAS-E2280` branch
unreachable on every input. The two steps are folded into one
(`validator_purpose_word` now returns the `Syntax_ast.purpose` directly) and
the branch is gone; no test asserted it (the sibling E2280 pins were already
moved to parse-positives in round-1 commit `7822b5c80`, with the located
refusal kept on the dangling shape ABAS-E2101). The stale E2280 mentions in
`basic_check_intrinsic.ml` and the parser header comment are corrected.

**Finding 2 — register text corrected.** The ABA-32 cert-kind list above now
states the real table; the round-1 draft's invented constructor names are
marked as history. The controller must apply only the corrected text.

**Fix-round gates (all re-run in this worktree, serialized, DUNE_CACHE=enabled):**

- `dune build -j 1` exit 0.
- `test_xa_governance` (corrected fixtures):

```
$ DUNE_CACHE=enabled direnv exec . ./_build/default/test/adabasic/test_xa_governance.exe
Ran: 20 tests in: 0.22 seconds.
OK
```

- Sibling adabasic suites re-run green on the fixed tree: `test_ma_minting`
  15 OK, `test_xr_rewarding` 14 OK, `test_qr_route_landing` 11 OK,
  `test_adabasic` 270 OK, `test_gen7_purposes` 8 OK,
  `test_gen10_context_purpose` 11 OK; `test_adabasic_installed_api` fails
  exactly the 3 inherited base rows (`:0,:1,:8`, the controller-booked stale
  `syntax_ast.mli` digest) — this round touches no `.mli`.
- Full failure-set gate (`DUNE_CACHE=enabled direnv exec . dune test -j 1
  --force`, full serialized capture): **exactly the 17 base signatures,
  0 NEW** — `a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}`;
  `constant provenance:{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`;
  `flagship-envelope:5`; `lsp_compile_helper:5`;
  `pascard-pc03-installed-api:0`; `test_blaster_theorem_keywords:2`;
  `threshold-v2:15` — plus one extra, `reg-c07-lexer-columns:15`, the
  known collision-sensitive flake (the round-1 capture and the MA record
  both carry it). One-rerun discrimination on the same binary:
  `./_build/default/test/reg_C07_lexer_columns.exe` → F(:15), F(:15),
  OK, OK, OK across five runs — same identity flipping under load, no
  assertion-broken behavior. No driver-d2/d3 failure appeared in this
  capture at all.
- Route sweep (`python3 scripts/test/family/route_sweep.py --langs
  adabasic`): `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.
- Fixture pins byte-identical (`shasum -a 256` =
  e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…, the recorded
  five; `git diff 320b75b9..HEAD -- test/family/locked_fc01/` empty) and
  the five locked-fixture routes exit 0 (`cabol parse`, `pascard parse`,
  `adabasic parse`, `karda check`, `cardalog check`).
- Exemplars re-measured through the CLI `compile` (exit 0 ×3,
  mode=residual stamp=[RESIDUAL-SC]): certifying **35,676** (the
  corrected gate adds one comparison level; round-1: 24,821), voting
  **45,870** and proposing **16,694** (unchanged).

## Commits (this branch)

- `3904df992` — the governance boundaries: purpose lines + eight legs +
  `Basic_governance_residual` + check/parse/CLI machinery
- `7822b5c80` — `test_xa_governance` (value-level suite) + sibling pin
  moves (MA/XR/QR) + lowering fixes (X-R decode-one-side credential
  equality; fail-closed decodes)
- `34d835381` — drop the unused TxInfo projection (exact-arity stays;
  no unused-binding warning)
- `4d64ac702` — `basic_core.mli` installed-API digest re-pin (additive
  only)
- (this commit) — R3 fix round: the CERT_CREDENTIAL_IS cert-kind table
  corrected to the real Conway `TxCert` encoding, real-Conway fixtures +
  corrected CEK matrix, the dead ABAS-E2280 branch deleted, and the
  report/ABA-32 corrections above (round-1 text kept as history)

## REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register and final numbers; drafted as ABA-32/33/34
— next free after ABA-31; same-stage siblings may race, renumber as
needed).

**Amendment to the ABA-20 table row** (the non-spending-purposes row as
amended by ABA-31 — replace the row):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **REWARDING is sanctioned (lane X-R, ABA-28), MINTING is sanctioned (lane MA, ABA-31), and CERTIFYING/VOTING/PROPOSING are sanctioned as of residual-closure R3 wave 2 lane XA (2026-10-12, ABA-32/33/34): all six purpose lines are the canonical boundaries**; never write a purpose line for a word outside the six script purposes | Spell rewarding per ABA-28, minting per ABA-31, and the governance purposes per ABA-32/33/34 |

**New rules:**

**ABA-32 — The certifying boundary: `CERTIFYING CONTEXT Ctx`, the
payload record, and the two certificate legs.** A validator serving the
CERTIFYING script purpose opens with the purpose line `CERTIFYING
CONTEXT Ctx` (the canonical purpose-constrained context line; sanctioned
as of residual-closure R3 wave 2 lane XA, 2026-10-12 — the earlier
"never by analogy" DON'T is superseded by this sanction). The policy
view is the certificate itself — CertifyingScript (Constr 3 [Integer
index, TxCert]), read from the transaction context only; the compiler
never fabricates identity (FAM-2), so the legs carry **no identity
operand** and no credential literal spelling exists (ABA-16). The body
decodes the purpose payload once — `WITH PAYLOAD AS <Record>` (a
certifying ScriptInfo carries no datum, so the payload rides the
redeemer position every V3 purpose shares; exactly the declared field
count, fields typed as declared; byte-typed, integer-typed, and
`Credential`-typed fields are the sanctioned shapes) — and states the
two sanctioned legs, one per `REQUIRE` (ABA-10), before `ACCEPT`:

- `CERT_AT_INDEX(Index)` — ScriptInfo's certificate index equals the
  operand exactly (a negative field operand is a well-formed "no";
  a negative literal is ABAS-E2261). `Index` is a non-negative integer
  literal or an Integer payload field.
- `CERT_CREDENTIAL_IS(Credential)` — the certificate is one of the
  Conway credential-carrying cert kinds (TxCert tags 0–6 and 9–10:
  RegStaking, UnRegStaking, DelegStaking, RegDeleg, RegDRep, UpdateDRep,
  UnRegDRep, AuthHotCommittee, ResignColdCommittee — the
  `PlutusLedgerApi/V3/Data/Contexts.hs` declaration order; field 0 is a
  Credential for each) whose Credential equals the Credential-typed
  payload field (bytewise payload equality; ABAS-E2273). A pool
  certificate (TxCertPoolRegister 7 / TxCertPoolRetire 8) carries no
  Credential: a well-formed "no" — the policy rejects. An unknown or
  negative certificate tag fails closed.
  *[Corrected in the R3 fix round: the round-1 draft listed the inverted
  table with constructor names that do not exist in Conway Plutus
  ("TxCertStakeRegister", "TxCertStakeRegisterDeleg", "TxCertStakeDeleg",
  "TxCertStakeUnRegister", pool = "tags 0–1"); the controller must apply
  only this corrected text.]*

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed certificate or credential) fails closed; no
partly decoded payload reaches a leg. The initialized
`DIM <name> AS <Type> = <Ctx>.Datum` stays SPENDING-only
(ABA-27/ABA-30): under a `CERTIFYING CONTEXT` line it keeps the located
ABAS-E2279 refusal — datum is a spending concept. DO (compiles
end-to-end through the real CLI — 35,676 bytes of residual UPLC text,
`compile` exit 0, mode=residual stamp=[RESIDUAL-SC]; the R3 fix round's
corrected cert-kind gate; the round-1 figure 24,821 preceded the fix):

```basic
CONTRACT XaCert
TARGET PlutusV3
TYPE CertPayload AS RECORD
  At AS Integer
  Who AS Credential
END TYPE
VALIDATOR Cert
    CERTIFYING CONTEXT Ctx
    WITH PAYLOAD AS CertPayload
        ' The certificate at the stated index registers the stated stake
        ' credential (read from the transaction context only).
        REQUIRE CERT_AT_INDEX(At)
        REQUIRE CERT_CREDENTIAL_IS(Who)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a policy operand or credential literal on a cert leg (identity is
read from the ScriptInfo certificate — FAM-2/ABA-16); a `WITH DATUM AS`
under the certifying line (ABAS-E2279; a certifying context has no
datum); folding a cert leg into an `IF` to smuggle it out of REQUIRE
position; a `WITH PAYLOAD` body with no cert legs or with another
purpose's legs (the route refuses it — ABAS-XA-CORE).

**ABA-33 — The voting boundary: `VOTING CONTEXT Ctx`, the payload
record, and the voter legs.** A validator serving the VOTING script
purpose opens with the purpose line `VOTING CONTEXT Ctx` (sanctioned as
of residual-closure R3 wave 2 lane XA, 2026-10-12). The policy view is
the voter — VotingScript (Constr 4 [Voter]; Conway: CommitteeVoter 0
[Credential], DRepVoter 1 [Credential], StakePoolVoter 2 [PubKeyHash]) —
read from the transaction context only (FAM-2). The body decodes the
purpose payload once (`WITH PAYLOAD AS <Record>`, the shared redeemer
payload form) and states the sanctioned legs before `ACCEPT`:

- `VOTER_IS_COMMITTEE` / `VOTER_IS_DREP` / `VOTER_IS_STAKE_POOL` — the
  voter role probes (no operands): the decoded Voter tag equals the
  probed role. An unknown voter tag fails closed at the decode.
- `VOTER_CREDENTIAL_IS(Credential)` — the voter is a committee or DRep
  voter whose Credential equals the Credential-typed payload field
  (bytewise; ABAS-E2273); a stake-pool voter carries no credential: a
  well-formed "no" — the policy rejects.

The payload, fail-closed, and DIM laws are ABA-32's. DO (45,870 bytes
residual UPLC, `compile` exit 0):

```basic
CONTRACT XaVote
TARGET PlutusV3
TYPE VotePayload AS RECORD
  Who AS Credential
END TYPE
VALIDATOR Vote
    VOTING CONTEXT Ctx
    WITH PAYLOAD AS VotePayload
        ' A DRep voter whose credential is the payload field.
        REQUIRE VOTER_IS_DREP()
        REQUIRE VOTER_CREDENTIAL_IS(Who)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a voter literal or key literal on a voter leg (the voter comes
from ScriptInfo — FAM-2); expecting `VOTER_CREDENTIAL_IS` to match a
stake-pool voter (it is a well-formed "no" — use VOTER_IS_STAKE_POOL
for the role); a payload body with no voter legs (ABAS-XA-CORE).

**ABA-34 — The proposing boundary: `PROPOSING CONTEXT Ctx`, the payload
record, and the proposal legs.** A validator serving the PROPOSING
script purpose opens with the purpose line `PROPOSING CONTEXT Ctx`
(sanctioned as of residual-closure R3 wave 2 lane XA, 2026-10-12). The
policy view is the proposal — ProposingScript (Constr 5 [Integer
deposit, ProposalProcedure]; ProposalProcedure = Constr 0 [deposit,
returnAddress, governanceAction]) — read from the transaction context
only (FAM-2). The body decodes the purpose payload once
(`WITH PAYLOAD AS <Record>`, the shared redeemer payload form) and
states the sanctioned legs before `ACCEPT`:

- `PROPOSAL_DEPOSIT_AT_LEAST(Bound)` — the proposal's deposit
  (ScriptInfo's Integer, field 0) is >= the bound; `Bound` is a
  non-negative integer literal or an Integer payload field (a negative
  literal is ABAS-E2261; a field bound carries the runtime non-negative
  guard — the ABA-25 bound law).
- `PROPOSAL_ACTION_IS(Kind)` — the proposal procedure's governance
  action has the named Conway kind; `Kind` is one of the seven
  sanctioned words PARAMETER_CHANGE, HARD_FORK_INITIATION,
  TREASURY_WITHDRAWALS, NO_CONFIDENCE, UPDATE_COMMITTEE,
  NEW_CONSTITUTION, INFO (any other word is ABAS-E2299). A malformed
  ProposalProcedure fails closed.

The payload, fail-closed, and DIM laws are ABA-32's. DO (16,694 bytes
residual UPLC, `compile` exit 0):

```basic
CONTRACT XaProp
TARGET PlutusV3
TYPE ProposalPayload AS RECORD
  Bound AS Integer
  Who AS Credential
END TYPE
VALIDATOR Propose
    PROPOSING CONTEXT Ctx
    WITH PAYLOAD AS ProposalPayload
        ' Info action proposals carry at least the payload deposit bound.
        REQUIRE PROPOSAL_ACTION_IS(INFO)
        REQUIRE PROPOSAL_DEPOSIT_AT_LEAST(Bound)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a deposit or action literal that is not the sanctioned spellings
(identity and amount come from ScriptInfo — FAM-2); a kind word outside
the seven (ABAS-E2299); a payload body with no proposal legs
(ABAS-XA-CORE).

---

Report authored 2026-10-12 by the lane XA worker (GLM-5.3-Flash
implementation agent) from WO-R3-XA, COMMON-LAWS, the adabasic register
(`sections/adabasic.md`, tail ABA-31), the wave-1 precedent
(`basic_minting_residual.ml`, `test_ma_minting.ml`, MA-REPORT.md), the
lane X-R rewarding precedent (`basic_rewarding_residual.ml`,
`test_xr_rewarding.ml`), the substrate truth table
(`src/common/plutus_v3.ml`, `src/cps/transform.ml:5488-5564`,
`src/backend/purpose_gate.ml`), and the gates executed in this worktree
as recorded above.
