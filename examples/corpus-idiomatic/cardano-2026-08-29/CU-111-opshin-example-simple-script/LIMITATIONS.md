# LIMITATIONS — CU-111-opshin-example-simple-script

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2218] at line 81 of the .abas. Needs source guard per the in-body RECORDED GAP comment.
- Diagnostic-vs-capability: the [ABAS-E2218] diagnostic names the missing capability ValidateTreeResult (the Script-tree evaluation result); the gap is the recursive tree evaluation over signatories and validity range per the in-body comment.
- Entire policy is a build-time Script-tree parameter (simple_script.py:111-112); no USES schema module exists for the six-constructor union (ABA-03), in-file
TYPEs compile (probe ABA-20-infile-type.abas) but cannot feed the tree walk
(no recursion/loop), and ABA-24(3) datum relocation plus any CONST alternative are unavailable - the tree is unreadable on this surface.
- validate_script recursion (:54-108) untranslatable: no general recursion or loop construct on the locked surface (recursive FUNCTIONs refused, probe ABA-20-recursion.abas; general loop bodies refused, probe ABA-13-foreach.abas; named non-recursive FUNCTIONs and bounded scans spell, probes ABA-20-function-ok.abas, ABA-13-foreach-ok.abas).
- RequireAllOf/RequireAnyOf arms (:62-69) combine conjuncts that read the unreadable tree (AND/OR are attested surface operators, but the operands live in the untranslatable tree walk); RequireMOf (:70-79) needs threshold counting (unavailable).
- RequireBefore arm (:80-92): the tx-end fence direction compiles (probe ABA-21-validity-end-fence.abas pins `REQUIRE Ctx.ValidityEnd < Deadline`); the arm's bound is a build-time tree parameter, and the tree is unreadable (ABA-20; in-file TYPEs compile per probe ABA-20-infile-type.abas but cannot feed the tree walk), so the arm stays unspellable; its NegInf/PosInf arms (:89-92) are unreachable.
- RequireAfter arm (:93-105): lower bound readable as Ctx.ValidityStart, but constructor dispatch on the tree is unsanctioned (SELECT CASE only over bare REDEEMER) and the closed (>=) vs open (>) arm split has no single effective-bound spelling (probe ABA-21-validity-end-fence.abas).
- RequireSignature arm (:60-61): IN Ctx.Signers membership is the locked form (ABA-15), but the required key hash lives inside the unreadable tree, so no signer check is spelled.
- Recorded gap (ABA-22(b) rung): the REQUIRE/REJECT below the check refusal are unreached (line 76); the unit ships no artifact, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it. The source accepts iff the parameterized tree validates (:113-116).
- Source malformed-tree failure class ('Invalid simple script passed', :106-107) is broadened: every tree fails here, not only malformed ones.
- No Ctx.ValidityStart DIM probe: it would add a rejection class (infinite/malformed lower bounds) the source imposes only inside RequireAfter/Before arms while authorizing nothing (CU-086 precedent).
- Purpose recorded as spending from the OpShin ScriptContext convention; the source file carries no explicit purpose marker (CU-112 sibling precedent).

Lane uncertainties for the reviewer: Source hash verified this ask via shasum -a 256 (exact match to 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c). Parse route NOT run: the ask bars parsers/compilers; controller verifies; artifact uses only fixture/authority forms, expected accepted-pending-route per the style-guide parse-route note. purpose: spending is inferred from the OpShin validator/ScriptContext convention (sibling row CU-112, same repo and commit, records spending); the file has no explicit purpose marker, and --force-three-params (:111) emulates native simple scripts, a spending-time check. Tree placement (baked build-time parameter vs first on-chain argument under --force-three-params) is ambiguous in the source comment; both readings are equally inexpressible here, so the artifact is identical under either. RequireAfter's closed(>=)/open(>) split would need an ABA-21-style helper pin if the surface ever spells tree dispatch; no pin exists and none was chosen. reviewer stays queued; controller fills it at ACCEPT (ABA-24(1)).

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

## cardalog

- RequireBefore leg inexpressible: no locked or pre-lock relation exposes the validity upper bound (only tx_validity_start/2 attested, CLG-07/CLG-15) -> no clause; every RequireBefore deployment rejects (fail-closed, strictly weaker than source).
- RequireAllOf/RequireAnyOf/RequireMOf legs inexpressible: recursion over the sub-script list, all/any, count-of-recursive, and disjunction are all outside the locked surface (CLG-15) -> no clauses; every nested-form deployment rejects (fail-closed, strictly weaker), including the empty-list corners RequireAllOf([]) and RequireMOf(0,_) which the source accepts.
- Net acceptance relation (CLG-17): RequireSignature deployments exact; RequireAfter deployments neither weaker nor stronger (deltas below); the four inexpressible legs strictly weaker (fail-closed reject-all where the source conditionally accepts).
- RequireAfter open-lower-bound slack: locked tx_validity_start/2 exposes no closed/open distinction, so an open bound L passes iff L >= t-1 while the source needs L > t (accepts open@(t-1) and open@t extra) — same 1 ms class as CU-112 (CLG-07/CLG-15).
- RequireAfter +inf lower bound: source accepts (source:102-103), translation rejects (tx_validity_start fails on infinite bounds, LD-D1); -inf matches (both reject).
- Validator parameter: locked surface has no validator-parameter syntax, so the parameter renders as deployment-extended clauseless relations (CLG-19.3, CU-019 pattern); deployment must register exactly one parameter form; until deployment the entry rejects-all (fail-closed); no hex literal fabricated. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): the deployment-extended clauseless pattern is now the declared `:- param(name/1).` form — deployed_require_after/1 (a timestamp: configuration) is sidecar-bindable at compile under CLG-28 (the locked-module compile publication stays the recorded A6/CLG-25 boundary); deployed_require_signature/1's value is a key hash, which SUB-PARAM-1 forbids in source AND sidecars, so it kept the clauseless convention until r7. R7 (lane 91, B4/CLOG-E3013): clauseless-called now refuses at check time, and :- param refuses at lowering (CLOG-LOCKED-ROUTE), so both relations keep their documented declarations with explicitly empty clauses (a literal head where the out-mode call site needs a producer) — the guarded legs reject loudly with unchanged verdicts; the byte-freeze is superseded for this artifact. The R4-P1 register DO example still declares exactly this unit's deployed_require_after as the param.
- RequireSignature key typed payment_key_hash though the source allows PubKeyHash or VerificationKeyHash bytes (source:8); CU-112/CU-041/CU-017 typing precedent.
- LD-D3 supplemental directive forms used (predicate/1, argument/3, determinism/2); no canonical .clog attests them (CLG-12) and the out/semidet shape is attested nowhere — accepted-pending-route.
- Accepted-pending-route (A6): locked forms are rejected by today's check route (style guide Read-first 1; HARNESS.md baseline 2026-09-22); this lane ran no parse/check/compile per the ask.
- Header lane token 'w1-cc-0111-cardalog' follows the ask verbatim, diverging from CLG-19.2's unit-based 'wave-<unit-slug>-cardalog' convention.

Lane uncertainties for the reviewer: Purpose token: I record 'any' from __main__.py:426 and builder.py:44/276 (builder.py:110/133 label only the datum/parameter blueprint entries 'spend'); sibling lanes (.karda/.abas/.pascard headers) recorded 'spending' — cross-language reconciliation is the controller's (CLG-18); both readings are disclosed here. Lane token written verbatim as the ask directs ('w1-cc-0111-cardalog') although CLG-19.2 prescribes 'wave-<unit-slug>-cardalog'; the ask governs. deployed_require_after/1 as out/semidet: LD-D3 attests out/nondet and in/semidet only; checker treatment of out/semidet is unverified since no check route was run (prohibited).

## karda


- Extra-field probe shapes Constr 0 [bytes, int] and Constr 5 [int, int] reject fail-closed (battery rows reject-extra-field, extra-after-extra-field; the artifact’s strict decode rejects, source accepts).
## karda

- PARTIAL (lane 90 r36): the RequireSignature leaf (simple_script.py:60-61) and the RequireAfter fence
  (simple_script.py:93-99) on the source's original wire shape, with redeemer-blind datum dispatch (`on[`
  over the peeled datum; Sig = Constr 0 [bytes], After = Constr 5 [int], keeping the source CONSTR_IDs). The
  script tree relocates from the build-time parameter to the spending datum (KRD-19(3)): a spend additionally
  requires that datum on the spent UTxO. Battery
  r36-batteries/CU-111-opshin-example-simple-script.log proves the rows at default and -O1 (pinned pluc).
- Net acceptance relation: exact on RequireSignature datums (accept iff vkeyhash is a signatory) and on
  RequireAfter datums over ledger-reachable lower bounds (`from >= t`: closed finite exact, NegInf both reject);
  every other datum shape rejects at the dispatch miss (the source's assert False arm), where the source's
  interpreter may accept.
- Unrendered, disclosed: RequireAllOf/RequireAnyOf/RequireMOf (recursive interpreter over List[Datum] children;
  recursion and list-typed datum fields unattested); RequireBefore (no validity upper-bound view); the
  minting-purpose, datum-absent, and extra-field source-accepts (Spending narrow, required-Just datum, and
  exact-arity decode); the open-lower-bound After tick (ledger-unreachable one-tick permissiveness).
- The RELOC divergence (datum Sig(B) + B signs accepted while the build-time-parameter instance rejects) is the
  disclosed KRD-19(3) relocation, not a defect.
- vkeyhash: bytes rendered as a ByteString Constr field (the locked datum vocabulary has no plain-bytes field
  distinction beyond ByteString); the source comment ('either a PubKeyHash or a VerificationKeyHash') needs no
  length gate on this surface.
- No module import is needed (inline Constr variants declare the two rendered datum shapes; KRD-14's module
  requirement governs combinator datum types, and anyValidator declares none).
- Syntax checked by compiling (this lane ran the locked route; controller re-verifies at the gate).
## pascard
- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): one static tree instance over leaf params (PAS-26 `a/b/c/d: PaymentKeyHash`, `t: Integer`, valued per instance from the deployment sidecar r32-batteries/CU-111.params.json) — the millisecond timestamp rides an Integer parameter (the r27 "unvalued source parameter" premise was false) and the fixed tree compiles to an and/or formula over SignedBy/StartsAtOrAfter. Spending purpose only; the NegInf-lower-bound AnyOf row accepts (lane l88 r33: an absent lower bound is leg-false, composing in `or` — it agrees with the original). Battery r32-batteries/CU-111.json value-probes 8/8 tree rows plus 1 FAIL-CLOSED row at default and -O1 with the pinned pluc.
- Lane l88 r27 (batch C6, verified centrally):
- (retired form, superseded r32) RECORDED GAP (lane 88 r27, C6): the unit ships no artifact. vacuous fail-closed static instance: the corpus form hard-codes the RequireSignature leaf over the 56-zero placeholder key -- it rejects every transaction the source accepts under any real tree instantiation (RequireSignature with a real key signed, RequireAfter with time passed; simple_script.py:54-108,113-116); the unit refuses instead of shipping the divergent corpus form.
- script-tree parameter has no parameterized-contract form -- a script tree is not a Data value (CC-0238 posture); the static instantiation stands as the recorded deviation.
- (retired form, superseded r32) RequireAllOf/RequireAnyOf/RequireMOf legs dropped -- recursive tree evaluation needs functions/recursion (PAS-15(7)), List[Datum] types (PAS-15(9)), accumulation (PAS-15(11)).
- (retired form, superseded r32) RequireBefore dropped -- no upper-bound validity read (only StartsAtOrAfter/StartsAfter evidenced); RequireAfter's lower-bound comparison expressible but its millisecond timestamp was claimed an unvalued source parameter -- no timestamp fabricated (retired: Integer script parameter t ships).
- (retired form, superseded r32) RequireMOf left unbuilt -- the source supplies no static signer set or threshold and none was fabricated (retired: MOf renders as the 2-of-3 SignedBy formula over leaf params, artifact lines 56-58).
- (retired form, superseded r32) Honest guard: the honest declaration `script: SimpleScript` on the shared params line names the source's script parameter (validator(script, context), :113); the unknown type trips the located [PASC-EP-E005] diagnostic (80:45) -- no const, datum, or key invented (retired: the r32 instance takes typed leaf params a/b/c/d/t).
- (retired form, superseded r32) body kept byte-identical (Spend cast plus SignedBy of the zero placeholder); the refusal trips on the params line alone (retired: the r32 artifact renders the tree over leaf params; no zero placeholder ships).
- (retired form, superseded r32) parse stays exit 0 (route-sweep compatibility: params [ctx, script]); no artifact is written by check or compile (retired: the r32 instance compiles; params [ctx, a, b, c, d, t]).
- (retired verdict, superseded r32) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the unit's liveness (the source-accepted paths unreachable on the refused form). Review sets the posture (PAS-19).

- Script tree parameter has no parameterized-contract form on this surface; instantiated statically as the simplest legal tree (RequireSignature leaf) — an instantiation deviation, disclosed in header. R4-P2 sharpening (2026-10-13): split verdict against the landed PAS-26 channel. The tree-shape parameter itself stays structure-valued — a script tree is not a Data value, and SUB-PARAM-1 carries decoded Data only (no function/structure values, CC-0238 posture) — so the static tree instantiation stands as the recorded deviation. But the LEAF's signer value (next bullet: the 56-zero PaymentKeyHash consumed by SignedBy) is exactly the shape PAS-26 parameterizes (`params ctx: PlutusV3.ScriptContext; vkeyhash: PaymentKeyHash;` + `require(SignedBy(ctx.TxInfo, vkeyhash));` on the era-clause route, value from the sidecar; probe-measured this session that the applied instance substitutes the constant and keeps `ctx` as the only value binder). The frozen artifact keeps the const.
- Leaf signers have no literal in the source; rendered as the typed script parameters a/b/c/d (PAS-26), valued per instance from r32-batteries/CU-111.params.json — no 56-zero placeholder const ships. Battery rows acc-ab-after-t, acc-bc-signed-d-lower-500, bc-signed-d-neginf-lower, acc-ac-after-bounded sign real keys (all agree with the source).
- RequireAllOf/RequireAnyOf/RequireMOf legs rendered: MOf(2,[a,b,c]) as the 2-of-3 SignedBy and/or formula and RequireAnyOf([After(t), Sig d]) as StartsAtOrAfter-or-SignedBy (artifact lines 56-59); exact on all 9 tree-shaped battery rows (acc-ab-after-t, acc-bc-signed-d-lower-500, bc-signed-d-neginf-lower, acc-ac-after-bounded accept; rej-ab-before-t, rej-ab-neginf, rej-only-a-after, rej-d-only, rej-foreign reject — r32-batteries/CU-111.json). RequireBefore leaves and generic tree interpreters stay dropped.
- RequireBefore leaves dropped for this static instance (the kept time leaf is RequireAfter(t); other instantiations and generic tree interpreters are dropped per the header). Finite upper bounds are spellable on the surface (EndsBefore, CU-136 precedent) — the "no upper-bound view" premise is retired. Only the NegInf-bound form used to be a hard surface reject even inside `or`; lane l88 r33 makes it leg-false (battery row bc-signed-d-neginf-lower now accepts, agreeing with the original).
- RequireAfter kept: the lower-bound comparison is spelled StartsAtOrAfter(t)-or-SignedBy(d) over the Integer script parameter t (r32; the retired claim that t was an unvalued source parameter was false); no timestamp was fabricated and no placeholder instant would be fail-open. Rows bc-signed-d-neginf-lower, acc-ab-after-t, acc-bc-signed-d-lower-500, acc-ac-after-bounded.
- Source else-assert 'Invalid simple script passed' (constructor > 5) is unreachable for a fixed tree; not rendered.
- Assert-message strings dropped (no reject-with-message form; a failed require aborts).
- --force-three-params compile note and opshin.prelude import not translated (tooling plumbing, not policy).
- (retired form, superseded r32) Net acceptance for the retired RequireSignature(placeholder) instance: the retired artifact and source coincided (retired form, superseded r32: present tense about an artifact that no longer ships — the shipped form is the static AllOf[MOf, AnyOf] instance over leaf params); against other tree instantiations the retired form was neither weaker nor stronger in general.

Lane uncertainties for the reviewer: No sibling-language artifacts for CU-111 exist yet in examples/corpus-idiomatic/cardano-2026-08-29/ (checked 2026-09-23), so PAS-20 cross-language subject reconciliation is controller-owned and pending. Purpose comes from opshin's default (the file states none), matching accepted sibling CU-112. The parse gate (dune exec pascard -- parse) was NOT run: the ask forbids running parsers/builds; every written form has a register precedent (shell 2 = CU-019:37-44; SignedBy-const = FC02:3,5), so route-register parse is expected but unverified here. PAS-21(3)'s default relocation target is the datum; the placeholder const was chosen because datum relocation would change the trust model (per-output policy choice vs build-time fix) and add a datum the source never reads — a reviewer could prefer the datum variant.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(vkeyhash zero-key const). Verdict battery pairs-2.json CU-111-opshin-example-simple-script agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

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
## karda-r37 battery (CU-111-opshin-example-simple-script)
- The r37/r38 battery carries the ORIGINAL's verdict in `expect` -- 21 rows, 14 original accepts, 7 original rejects: 8 MATCH (Sig/After exact on spelled tags, plus unknown-tag-121 both-reject) + 13 disclosed DIFFs (10 fail-closed: unrendered AnyOf/AllOf/MOf/Before, minting purpose, datumless, extra-field incl. extra rows; 3 wrong-accepts: relocation accept-relocated-param + 2 ledger-unreachable open-bound After ticks), 0 other wrong-accepts at default and -O1. PARTIAL.
- Correction (r38, review r37 B2): the r37 note claiming "the source positional cast accepts any datum tag (simple_script.py:35); artifact matches only tag 0 and canonical" was copied from CU-112 and false here — line 35 is blank, and unknown tags hit the source else-arm `assert False` (simple_script.py:106-107), so both sides reject (pinned by row reject-unknown-tag-121, a MATCH, not a DIFF).
