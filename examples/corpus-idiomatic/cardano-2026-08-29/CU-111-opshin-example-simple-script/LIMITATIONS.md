# LIMITATIONS — CU-111-opshin-example-simple-script

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- PARTIAL (Wave 3d-2, raw validity bounds): the unit is open-world Structured BASIC (`VALIDATOR SimpleScript SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. Result: 59 battery rows (30 accept/accept, 22 reject/reject, 7 disclosed; approved pluc, default and -O1).
- The Script union (simple_script.py:5-51) is a `CHOICE Script` over the source's Constr tags (RequireSignature 0, RequireAllOf 1, RequireAnyOf 2, RequireMOf 3, RequireBefore 4, RequireAfter 5); the composite constructors carry `LIST OF Data` and each child is decoded as a Script when visited, as the source casts `script_raw` (:57-59). RequireSignature is membership in `Ctx.Signers` (:60-61); AllOf, AnyOf and MOf count the children that hold against `LIST_LEN`, 1 and `num` (:62-79) and visit every child, so a malformed child under a composite fails the validator as the eager list comprehensions do (:63-77); an unknown tag fails the decode (:106-107). The redeemer is never read (:113-116).
- Raw validity bounds (new in Wave 3d-2): `DIM Iv AS Span = Ctx.RawValidity` decodes the raw Interval and the helpers `BeforeHolds` / `AfterHolds` read it exactly as the source does (:80-105): a finite closed upper bound needs `time <= stamp`, an open one `time < stamp`, +inf is false and -inf true under RequireBefore; a finite closed lower bound needs `time >= stamp`, an open one `time > stamp`, +inf true and -inf false under RequireAfter. This closes the six former disclosed closure and infinity rows (closed lower t and t+1, closed upper t-1 and t, +inf lower, -inf upper). The `Span` is a plain value, so one leaf helper `Kind` serves every unrolled level.
- Static depth bound (residual blocker, 2 disclosed rows): validate_script is recursive (:54-108) and the shared lowering refuses a cyclic helper call graph (CIR-E-CYCLE), so the tree walk is unrolled to three levels (root, children, grandchildren). A composite on the third level fails the validator (the source accepts any depth). No finite unrolling reproduces the source for every tree, so a deeper unrolling would only move the cut.
- Relocation (residual blocker, 3 disclosed rows): the source takes the Script as a build parameter (:111-113) and a Script tree is not a bytes or integer `PARAMETER` (`--params` applies only bytes and integers, src/adabasic/adabasic_main.ml:133), so the artifact reads it from the spending datum. A spender-written datum can hold where the deployed script would not (one row where the source rejects and the artifact accepts); a datum-less spend and a non-spending purpose reject where the source never reads the datum or the purpose (:113-116).
- Arity (residual blocker, 2 disclosed rows): an extra constructor field (:8, :41) rejects under the exact-arity CHOICE decode where the source reads field 0 only; `OPEN` exists only on `TYPE` records, not on `CHOICE` arms.
- Frontend note for the reviewer: a FUNCTION named `Arg` crashes `adabasic check` with `Invalid_argument("String.sub / Bytes.sub")`; the unit spells its helpers without it. Not a row.

## cabol

- Recursive validate_script tree walk inexpressible (CBL-25: no recursion, no list-length intrinsic, no dynamic-count traversal): Constr 1/2 fail closed and Constr 3 fails closed for num>=1 (CBL-28 rung b) where the source accepts satisfying trees.
- RequireAllOf empty-list accept (all([])=True) lost — those inputs now reject.
- RequireAnyOf empty-list reject matches the source; its non-empty accept cases are lost (fail closed).
- RequireBefore: closed upper bound == t rejects where the source accepts (one tick stronger); open upper bound == t accepts where the source rejects (one tick weaker); NegInf upper accepts in the source and rejects here; PosInf upper matches (both reject).
- RequireAfter: open lower bound with effective start t or t+1 accepts where the source requires effective start >= t+2 (up to two ticks weaker); PosInf lower accepts unconditionally in the source and rejects here; NegInf lower matches (both reject).
- Validity-range bound closedness and infinitude are not introspectable (USAGE POSIX-TIME-RANGE opaque; CU-089 gap record) — the source's closed/open arms collapse onto the shared effective-bound verbs.
- Script tree relocated from build-time parameter to spending datum (CBL-30): instance/trust-model change; a missing datum now rejects where the source ignores datum and redeemer entirely.
- vkey hash and signatories typed at 28 bytes (PAYMENT-KEY-HASH) where the source compares raw variable-length bytes; any non-28-byte vkey hash rejects at the PIC-driven boundary bind.
- MO-NUM and the timestamp bind targets are range-restricted PIC S9(18) USAGE COMP-5 (source: arbitrary-precision int); USAGE POSIX-TIME is not attested on WORKING-STORAGE bind targets.
- MOf num<=0 accepts without inspecting the child list; a malformed (non-list) scripts field raises in the source but binds opaque here, and a malformed element inside a well-formed list raises there too (sum([...]) is strict) while it is accepted here — the list binds opaque and is read nowhere.
- Net acceptance relation (CBL-28): Constr 0 exact (28-byte typing aside); Constr 1 and 2 strictly stronger (reject-all, never weaker); Constr 3 strictly stronger on well-formed child lists and exact for num <= 0 on well-formed lists, weaker in the malformed-nested-content num <= 0 corner (accepts where the source raises); Constr 4 and 5 neither weaker nor stronger overall (boundary-tick and infinite-bound deltas as itemised); datum-absent rejects (relocated parameter — the source has no datum dependence).
- Maybe-of-sum spelling: SIMPLE-SCRIPT is declared USAGE DATA OPTIONAL with no TAG n (artifact :135-138) because the payload is the six-constructor Script union (simple_script.py:5-51); a TAG would assert one constructor and reject the other five arms. This is the "general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape" that PHASE8-DESIGN-ACTIONS.html lists under "Open decisions outside the locked fixtures" — the spelling is undefined at the base commit and needs a grammar-gate ruling, not a lane fix (CU-017 r2 / CU-019 r1 precedent).
- Parse/compile not run (lane-forbidden; controller verifies) — locked-surface forms are expected to be rejected by today's pre-lock route per style-guide A6.

Lane uncertainties for the reviewer: WHEN CONSTR binds arity semantics (must a clause bind every field?) unverifiable without the parser (lane-forbidden); mitigated by binding all fields, list fields opaque (CU-017:68 precedent). IS AT OR AFTER + unqualified WS bound combines attested halves (LOCK:50-51; CU-039:151) not attested verbatim. IS BEFORE assumed strict on the effective upper bound (verb attested CU-005:128; strictness mirrors the pinned lower-bound rule). purpose=spending rests on the flag evidence above; if the controller rules the bare two-param default (minting) governs the token, it needs its ruling. TAG-less USAGE DATA OPTIONAL sum-payload spelling (SIMPLE-SCRIPT, artifact :135-138): the open decision recorded above — undefined at the base commit, needs a grammar-gate ruling; its route behaviour is unattested and unverifiable by this lane (parse forbidden). Parser not run (forbidden): locked forms are expected to be rejected by today's pre-lock route (style-guide A6) — controller verifies. reviewer token written 'queued (a senior review is pending)' matching W1 siblings CU-017/CU-039; ask's trailing clause read as instruction, not value.

- Wave 3f Stage-A (2026-12-09, lane Cluster-D): compiled clean at
  default (O3) and -O1; the TAG-less OPTIONAL sum-payload spelling,
  the IS AT OR AFTER / IS BEFORE bound verbs and the full WHEN CONSTR
  dispatch are exercised by a passing 5-row PARTIAL battery (2 wire
  ACCEPTs + allof/missing-datum gaps + purpose) at both levels with
  the pinned pluc. Bounded-depth traversal stays inexpressible
  (CBL-25) — no new leg attempted beyond the recorded fail-closed
  arms; class stays PARTIAL.

## cardalog

- Wave 3d-3 re-expression (ADDENDUM 13(3)): authentic Prolog Horn clauses over the Phase 3d-1 surface; the retired v0.1.0 closed-world dialect is gone. PARTIAL on the 69-row original-shaped battery at -O3 and -O1 (26 accept/accept, 37 reject/reject, 6 disclosed fail-closed rows).
- One deployment per Script form via `:- param(deployed_script, script)` sidecars in the original Constr wire shape (RequireSignature 0 [vkh], RequireAllOf 1, RequireAnyOf 2, RequireMOf 3 [num, list], RequireBefore 4 [t], RequireAfter 5 [t]; simple_script.py:11-47): sig/after/before/allof/anyof/mof/nested/badchild. validate_script is unrolled to one composite level (no recursion) over tx_signed_by/2 and the raw validity interval, exact on open/closed flags and infinite bounds.
- Spending and minting entry clauses run the same rule; the source validator is purpose-agnostic (:113-116). Rewarding, certifying, voting and proposing contexts reject (fail-closed, rows 16-19).
- A composite nested below the top composite rejects where the source evaluates it (fail-closed, rows 63 and 66); deeper unrolling was not shipped (each level multiplies the compile cost of both purpose entries).
- The badchild deployment (AnyOf[Sig, Constr 6]) pins the eager-evaluation abort: the unknown-constructor child is decoded before it is tested, so the whole script aborts as the source does after its list comprehensions evaluate every child (:106-107, assert False), even when S1 signs (rows 68-69).
- Every difference is fail-closed. Endpoint behaviour beyond the 69 rows (deeper nestings, untested bounds) is not established by this unit.

Lane uncertainties for the reviewer: Purpose token: I record 'any' from __main__.py:426 and builder.py:44/276 (builder.py:110/133 label only the datum/parameter blueprint entries 'spend'); sibling lanes (.karda/.abas/.pascard headers) recorded 'spending' — cross-language reconciliation is the controller's (CLG-18); both readings are disclosed here. Lane token written verbatim as the ask directs ('w1-cc-0111-cardalog') although CLG-19.2 prescribes 'wave-<unit-slug>-cardalog'; the ask governs. deployed_require_after/1 as out/semidet: LD-D3 attests out/nondet and in/semidet only; checker treatment of out/semidet is unverified since no check route was run (prohibited).

## karda

- Wave 3a (open-world re-expression): `PlutusV3.spending[Script; `data; simple]` with `Script: PlutusV3.variant[`Sig`After ! (...)]` (Sig = Constr 0 [pkh], After = Constr 5 [int]) and `$[d.tag ~ `Sig; (tx.sigs ? d.vkeyhash) < #tx.sigs; tx.valid.from >= d.t]`. The v0.1.0 `PlutusV3.anyValidator` / `on[...]` route no longer exists; this artifact replaces it.
- Not rendered: AllOf, AnyOf, MOf and Before (Constr 1-4) need a recursive Script traversal; the strict variant decode rejects them, so every source-accepting spend that uses them is a fail-closed DIFF. The source's purpose-agnostic and datum-less behaviours (it never reads either) also differ: the artifact is a spending validator that decodes its datum, so minting-purpose and datum-less rows reject where the source accepts (fail-closed DIFFs).
- Relocation (disclosed trust-model change): the Script is the spending datum instead of a deployment parameter, so a spender-written datum can accept where the deployed script would reject (wrong-accept DIFFs: accept-relocated-param and the ledger-unreachable open-lower-bound After rows).
- Net acceptance relation: 21-row original-shaped battery, 14 original accepts, 7 original rejects, 8 MATCH + 13 disclosed DIFFs at default and -O1. Claim: PARTIAL.

Off-wire datum shape Constr 0 [B, I] (tag-0): the source accepts it and the artifact rejects it (fail-closed DIFF); rows reject-extra-field.

Off-wire datum shape Constr 5 [I, I] (tag-5): the source accepts it and the artifact rejects it (fail-closed DIFF); rows extra-after-extra-field.

Off-wire datum shape Constr 121 [B] (tag-121): rejected on both sides (verdicts match); rows reject-unknown-tag-121.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard
- FAITHFUL (Wave 4c, lane w4c-trees-ho): the unit is the source's generic
  script-tree interpreter as one unbounded structural fold ([fold case] ->
  EFoldTree) over the Data script parameter, replacing the retired
  depth-3 stratified unroll. Every battery row matches the source verdict
  at default and -O1 under the pinned pluc (r37-batteries/CU-111.json,
  30 rows: 15 accepts, 15 rejects).
- Semantics (simple_script.py:54-108): RequireSignature is signatory
  membership (:60-61; acc-ab-after-closed, rej-no-signers); AllOf/AnyOf/MOf
  evaluate EVERY child before counting (the fold materializes child
  results, matching the eager list comprehensions :62-79, so a malformed
  child anywhere rejects; acc-ab-after-closed, rej-a-twice-only);
  RequireAfter reads the raw lower bound with PosInf true and NegInf
  false (:93-105; acc-ab-lower-posinf, rej-ab-lower-neginf);
  RequireBefore reads the raw upper bound with PosInf false and NegInf
  true (:80-92; rej-ab-d-before-posinf, acc-ab-d-before-neginf). An
  out-of-union constructor rejects (:106-107). The verdict is applied at
  every purpose because the validator never reads it (:113-116;
  acc-minting-purpose, rej-minting-purpose-failing-tree,
  acc-rewarding-purpose, rej-rewarding-purpose-failing-tree) and the
  redeemer is not read (acc-redeemer-ignored).
- Depth: no bound remains; out-of-battery probe (depth-9 AllOf chain over
  Sig a, alternate sidecar): signed accepts, unsigned rejects under the
  pinned pluc (the retired form rejected both).
- Harness disclosures, unchanged: the script rides the Data parameter
  (the source's build parameter, :111-113) and assert-message strings are
  dropped (no reject channel). Earlier PARTIAL history is in git history.


## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=13 accepts=6/7 rejects=4/6 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-111-opshin-example-simple-script_battery.py.
- Disclosure: Before-leg rewrite over tx_validity_end/2; 3 disclosed rows: open-bound 1ms slack x2, -inf-upper reject

## r31 (lane 94, review r30 B5)
- Class: PARTIAL, rows=41 accepts=14/14 rejects=19/27 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-111-opshin-example-simple-script_battery.py (per-form sidecars .sig/.after/.before).
- Disclosure: per-form deployment discipline (BE-PARAM-ARITY refuses one form;
  idle legs bind unreachable sentinels, idle Sig binds dead key 00*28). Sig form
  exact (15 rows). After/Before: 1ms open-bound slack x2 per leg, +inf-lower /
  -inf-upper narrowing, dead-key class (8 rows). All four r30 CROSS over-accepts
  reject under every form.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=41 accepts=14/14 rejects=25/27 dflt_o1_agree=True.
- Rewrite: RequireAfter/RequireBefore legs read the RAW bound with its
  closed/opened flag (after_lower_ok/2, before_upper_ok/2 over
  tx_info_range/2; CU-214 raw-bound precedent), closing the 1ms open-bound
  slack x4. The Sig clause carries sentinel guards (idle After >= 2^64-1,
  idle Before <= 0), confining it to the Sig-form sidecar and closing the
  dead-key over-accept x2. Only the +inf-lower / -inf-upper narrowings
  remain disclosed (2 under-accept rows); nothing the source rejects is
  accepted.
# lane-90-r36 addendum for CU-111-opshin-example-simple-script
- PARTIAL (Sig leaf + After fence; other constructors unrendered, 16 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-111-opshin-example-simple-script/verdict.md; the rewritten `## karda` section above supersedes the prior section.
