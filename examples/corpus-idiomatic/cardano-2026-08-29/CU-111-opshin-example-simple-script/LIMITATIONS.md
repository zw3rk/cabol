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
- Lane w3d2 (PARTIAL, Wave 3d-2, 2026-12-08): the unit is now the source's generic script-tree interpreter, not one hard-coded tree. The script is the Data script parameter (validator(script, context), simple_script.py:113-116), declared in source constructor order (RequireSignature 0, RequireAllOf 1, RequireAnyOf 2, RequireMOf 3, RequireBefore 4, RequireAfter 5, :5-51). validate_script (:54-108) is rendered: signature membership (:60-61); AllOf/AnyOf/MOf evaluate every child and count (all, at least one, at least num; an empty AllOf is true, an empty AnyOf false, :62-79); RequireAfter reads the raw lower bound (finite closed >=, finite open >, PosInf true, NegInf false, :93-105) and RequireBefore the raw upper bound (finite closed <=, finite open <, PosInf false, NegInf true, :80-92) through `Validity as TInterval`; an unknown constructor rejects (:106-107). The verdict applies to all six script purposes, as the validator never reads the purpose, and the redeemer is not read. Disclosed divergences keep the class PARTIAL: (1) no recursion on this surface, so the interpreter is a stratified chain E0..E3 and a tree nests at most 3 composite levels; a deeper tree is refused where the source evaluates it (out-of-battery probe on the pinned pluc: three nested AllOf accept, four reject); (2) one battery carries one --params sidecar, so the battery pins one tree (AllOf[MOf(2,[a,b,c]), AnyOf[After 1000, AllOf[Sig d, Before 5000]]]); genericity over the sidecar was probed out of battery (bare signature, empty AllOf true, empty AnyOf false, constructor 6 rejects); (3) the script is large (about 258 KB of UPLC text at the default level, measured) and no size claim is made. Value-proven in r37-batteries/CU-111.json (30/30 rows: 15 accepts, 15 rejects, default and -O1, pinned pluc, sidecar r37-batteries/CU-111.params.json).
- (retired form, superseded w3d2) Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): one static tree instance over leaf params (PAS-26 `a/b/c/d: PaymentKeyHash`, `t: Integer`, valued per instance from the deployment sidecar r32-batteries/CU-111.params.json) — the millisecond timestamp rides an Integer parameter (the r27 "unvalued source parameter" premise was false) and the fixed tree compiles to an and/or formula over SignedBy/StartsAtOrAfter. Spending purpose only; the NegInf-lower-bound AnyOf row accepts (lane l88 r33: an absent lower bound is leg-false, composing in `or` — it agrees with the original). Battery r32-batteries/CU-111.json value-probes 8/8 tree rows plus 1 FAIL-CLOSED row at default and -O1 with the pinned pluc.
- (retired form, superseded w3d2) Lane l88 r27 (batch C6, verified centrally):
- (retired form, superseded r32) RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. vacuous fail-closed static instance: the corpus form hard-codes the RequireSignature leaf over the 56-zero placeholder key -- it rejects every transaction the source accepts under any real tree instantiation (RequireSignature with a real key signed, RequireAfter with time passed; simple_script.py:54-108,113-116); the unit refuses instead of shipping the divergent corpus form.
- (retired form, superseded w3d2) script-tree parameter has no parameterized-contract form -- a script tree is not a Data value (CC-0238 posture); the static instantiation stands as the recorded deviation.
- (retired form, superseded r32) RequireAllOf/RequireAnyOf/RequireMOf legs dropped -- recursive tree evaluation needs functions/recursion (PAS-15(7)), List[Datum] types (PAS-15(9)), accumulation (PAS-15(11)).
- (retired form, superseded r32) RequireBefore dropped -- no upper-bound validity read (only StartsAtOrAfter/StartsAfter evidenced); RequireAfter's lower-bound comparison expressible but its millisecond timestamp was claimed an unvalued source parameter -- no timestamp fabricated (retired: Integer script parameter t ships).
- (retired form, superseded r32) RequireMOf left unbuilt -- the source supplies no static signer set or threshold and none was fabricated (retired: MOf renders as the 2-of-3 SignedBy formula over leaf params, artifact lines 56-58).
- (retired form, superseded r32) Honest guard: the honest declaration `script: SimpleScript` on the shared params line names the source's script parameter (validator(script, context), :113); the unknown type trips the located [PASC-EP-E005] diagnostic (80:45) -- no const, datum, or key invented (retired: the r32 instance takes typed leaf params a/b/c/d/t).
- (retired form, superseded r32) body kept byte-identical (Spend cast plus SignedBy of the zero placeholder); the refusal trips on the params line alone (retired: the r32 artifact renders the tree over leaf params; no zero placeholder ships).
- (retired form, superseded r32) parse stays exit 0 (route-sweep compatibility: params [ctx, script]); no artifact is written by check or compile (retired: the r32 instance compiles; params [ctx, a, b, c, d, t]).
- (retired verdict, superseded r32) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- (retired form, superseded w3d2) Script tree parameter has no parameterized-contract form on this surface; instantiated statically as the simplest legal tree (RequireSignature leaf) — an instantiation deviation, disclosed in header. R4-P2 sharpening (2026-10-13): split verdict against the landed PAS-26 channel. The tree-shape parameter itself stays structure-valued — a script tree is not a Data value, and SUB-PARAM-1 carries decoded Data only (no function/structure values, CC-0238 posture) — so the static tree instantiation stands as the recorded deviation. But the LEAF's signer value (next bullet: the 56-zero PaymentKeyHash consumed by SignedBy) is exactly the shape PAS-26 parameterizes (`params ctx: PlutusV3.ScriptContext; vkeyhash: PaymentKeyHash;` + `require(SignedBy(ctx.TxInfo, vkeyhash));` on the era-clause route, value from the sidecar; probe-measured this session that the applied instance substitutes the constant and keeps `ctx` as the only value binder). The frozen artifact keeps the const.
- (retired form, superseded w3d2) Leaf signers have no literal in the source; rendered as the typed script parameters a/b/c/d (PAS-26), valued per instance from r32-batteries/CU-111.params.json — no 56-zero placeholder const ships. Battery rows acc-ab-after-t, acc-bc-signed-d-lower-500, bc-signed-d-neginf-lower, acc-ac-after-bounded sign real keys (all agree with the source).
- (retired form, superseded w3d2) RequireAllOf/RequireAnyOf/RequireMOf legs rendered: MOf(2,[a,b,c]) as the 2-of-3 SignedBy and/or formula and RequireAnyOf([After(t), Sig d]) as StartsAtOrAfter-or-SignedBy (artifact lines 56-59); exact on all 9 tree-shaped battery rows (acc-ab-after-t, acc-bc-signed-d-lower-500, bc-signed-d-neginf-lower, acc-ac-after-bounded accept; rej-ab-before-t, rej-ab-neginf, rej-only-a-after, rej-d-only, rej-foreign reject — r32-batteries/CU-111.json). RequireBefore leaves and generic tree interpreters stay dropped.
- (retired form, superseded w3d2) RequireBefore leaves dropped for this static instance (the kept time leaf is RequireAfter(t); other instantiations and generic tree interpreters are dropped per the header). Finite upper bounds are spellable on the surface (EndsBefore, CU-136 precedent) — the "no upper-bound view" premise is retired. Only the NegInf-bound form used to be a hard surface reject even inside `or`; lane l88 r33 makes it leg-false (battery row bc-signed-d-neginf-lower now accepts, agreeing with the original).
- (retired form, superseded w3d2) RequireAfter kept: the lower-bound comparison is spelled StartsAtOrAfter(t)-or-SignedBy(d) over the Integer script parameter t (r32; the retired claim that t was an unvalued source parameter was false); no timestamp was fabricated and no placeholder instant would be fail-open. Rows bc-signed-d-neginf-lower, acc-ab-after-t, acc-bc-signed-d-lower-500, acc-ac-after-bounded.
- (retired form, superseded w3d2) Source else-assert 'Invalid simple script passed' (constructor > 5) is unreachable for a fixed tree; not rendered.
- Assert-message strings dropped (no reject-with-message form; a failed require aborts).
- --force-three-params compile note and opshin.prelude import not translated (tooling plumbing, not policy).
- (retired form, superseded r32) Net acceptance for the retired RequireSignature(placeholder) instance: the retired artifact and source coincided (retired form, superseded r32: present tense about an artifact that no longer ships — the shipped form is the static AllOf[MOf, AnyOf] instance over leaf params); against other tree instantiations the retired form was neither weaker nor stronger in general.

(retired form, superseded w3d2) Lane uncertainties for the reviewer: No sibling-language artifacts for CU-111 exist yet in examples/corpus-idiomatic/cardano-2026-08-29/ (checked 2026-09-23), so PAS-20 cross-language subject reconciliation is controller-owned and pending. Purpose comes from opshin's default (the file states none), matching accepted sibling CU-112. The parse gate (dune exec pascard -- parse) was NOT run: the ask forbids running parsers/builds; every written form has a register precedent (shell 2 = CU-019:37-44; SignedBy-const = FC02:3,5), so route-register parse is expected but unverified here. PAS-21(3)'s default relocation target is the datum; the placeholder const was chosen because datum relocation would change the trust model (per-output policy choice vs build-time fix) and add a datum the source never reads — a reviewer could prefer the datum variant.
- (retired form, superseded w3d2) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(vkeyhash zero-key const). Verdict battery pairs-2.json CU-111-opshin-example-simple-script agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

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
