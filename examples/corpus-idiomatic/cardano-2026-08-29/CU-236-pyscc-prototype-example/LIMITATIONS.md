# LIMITATIONS — CU-236-pyscc-prototype-example

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Redeemer leg: artifact accepts any Data redeemer; source annotates CancelRedeemer = Constr 0 [] — if pyscc runtime-enforces the annotation on the unread redeemer, the artifact is weaker exactly on malformed-redeemer inputs (disclosed in banner).
- Datum field typed PIC X(28) USAGE PAYMENT-KEY-HASH vs source plain bytes (real_sc.py:6): decode-level strengthening only; a non-28-byte datum rejects in both (source via any() = False), no acceptance divergence.
- Context wire: artifact declares the V3 16-field TxInfo (target ABI, LD-C3); pyscc's Python model is the pre-V3 11-field TxInfo (prelude.py:177-188); only the consumed signatories field is typed, other positions opaque FILLER.
- Validity-range TxInfo position declared FILLER (source has no time policy), deviating from LOCK's typed TIME-RANGE slot — CBL-09 'type the fields you use', CU-083 accepted precedent.
- Missing datum rejects via the IS NOT OMITTED guard where the source would fail the datum decode — both reject; net acceptance relation (CBL-28, in banner): neither weaker nor stronger on the signer policy; redeemer leg weaker iff pyscc enforces the annotated constructor.
- No expressibility gaps hit (CBL-26 none beyond the disclosed redeemer leg): the entire policy is expressible with locked forms.
- Header token lines 6 and 12 exceed 72 columns (sha256/reviewer values, 87/76 chars) — byte-width-identical to accepted W7 sibling CU-083 lines 6/12; the A1 one-line-per-token rule takes precedence.

Lane uncertainties for the reviewer: License recorded exactly as given (`unknown`); CU-236 is a W7 user-ruling makeup promotion whose corpus license record is empty — disclosed, not invented or upgraded. Whether pyscc's runtime enforces the annotated CancelRedeemer constructor on an unread redeemer is not determinable from the pinned file; the pinned checkout's prelude/compiler were consulted read-only for grounding only (PubKeyHash.value bytes, prelude.py:14-15; signatories List[PubKeyHash], prelude.py:185; pre-V3 11-field TxInfo, prelude.py:177-188; Spending purpose, prelude.py:150-151). pyscc models pre-V3 ledger types; the artifact binds the V3 wire per the locked surface — signer-membership policy is model-independent. Reviewer left `queued` (senior review pending; no self-accept). Parser/compile not run: forbidden to this lane, controller verifies (per style-guide A6 the locked forms are expected to be rejected by today's pre-lock route).

## pascard


- Datum field typed PaymentKeyHash where the source declares raw `bytes` (PAS-15(10): evidenced field types only); acceptance relation unchanged — the source check passes only when the bytes equal a real signatory's key hash, so the artifact is neither weaker nor stronger over accepted transactions (battery rows accept-pubkeyhash-signed, accept-pubkeyhash-signed-extra-signer, reject-wrong-signer, reject-missing-signer, reject-malformed-datum, reject-mint-purpose-twin).
- `CancelRedeemer` (Constr 0, no fields) is unread on both sides: pyscc does not decode the validator's arguments - visit_FunctionDef body (compiler.py:787-826) and real_sc.py never reads the redeemer, so redeemer content feeds no check on either side — identical posture, no widening (lane l88 r31 correction of the retired "recorded widening" wording, review r29 B3(e) via review r30 audit).
- CONTROLLER RULING (lane l88 r32, review r31 N3): the original does not compile at the pinned commit (single-`dataclasses`-import + @dataclass assertion assert node module names, rewrite_dataclass.py:13-25; real_sc.py:1 is `from pyscc.prelude import *` with undecorated classes). This unit is PARTIAL with the disclosure "original does not compile at the pinned commit; verdicts derived from its source text". The prior purpose-grounding sentence (compiler.py:613-636 applies the module validator) is false for this file and withdrawn.
- DISCLOSED STRICT-SHAPE DIFFERENCE (review r31 N3): Constr 0 [B ben, I 1] is notionally source-accept (Python-side datum read by position, no arity gate) and artifact-reject (exact-arity record decode).
- PubKeyHash unwrapping (`s.value`) is folded into SignedBy semantics; no separate byte-equality form exists on this surface (no equality operator evidenced, PAS-15(11)) — no behavioral deviation.

Lane uncertainties for the reviewer: License recorded `unknown` exactly as the work order pins it (never invented/upgraded); I additionally verified no LICENSE/COPYING file exists anywhere in the pinned pyscc tree (find over 252a1e091b03 returned nothing), so the value is also factually accurate. Disclosed per work order: CU-236 is a user-ruling promotion row of the W7 makeup wave (2026-09-30 license rulings); I did not independently verify the promotion itself. Purpose grounding: pyscc's prototype compiler has no purpose switch — it applies the module's `validator` as the script entry (compiler.py:613-636); `purpose: spending` follows from the datum/redeemer/context arity (the opshin-family spending shape) and purpose preservation. Parse gate NOT run: the work order forbids running parsers/builds; the controller verifies (`dune exec pascard -- parse` per the style-guide parse-gate note).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.pubkeyhash). Verdict battery pairs-2.json CU-236-pyscc-prototype-example agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- No in-file datum declaration: in-file datum declarations cannot feed a DIM (probe ABA-03-constr-tag.abas → [ABAS-E2279]); CancelDatum's record and its CONSTR_ID-0 tag are carried by the stand-in schema module CancelDatumV1, not spelled in the artifact.
- Redeemer tag fidelity not a gap: the artifact constrains no redeemer shape, matching the source — the policy never inspects the redeemer (real_sc.py:13-14 checks only the signer), so the source accepts any redeemer shape (battery rows 4-5 annotate source-ACCEPT: `I 0` annotation-only, `Constr 1` intent with no dynamic check); the decided unread-data allowance is disclosed here — on redeemer shape the two sides agree (both accept any shape).
- Datum tag/arity fidelity not spellable (DECIDED ADDENDUM 2): a Constr-1 datum or a two-field Constr-0 datum the source intent accepts rejects at the DIM here -- the two disclosed shape rows.
- Non-spend (minting) purpose: the source's datum-bearing signature is the spending-validator shape; minting-purpose inputs reject at the SPENDING CONTEXT boundary (LD-A3).
- Type fidelity: the source compares raw bytes (pubkeyhash == s.value); the artifact uses typed membership of a key hash in Ctx.Signers (LIST OF PaymentKeyHash) — same acceptance condition under the stand-in module's typing.
- Net acceptance relation: neither weaker nor stronger — both accept a spend exactly when the datum's pubkey hash is among the transaction signatories, except for the datum-tag/arity class (decided ADDENDUM 2 strictness, battery rows 9-10: artifact rejects what the source intends to accept).
- PySCC's host language (python-to-UPLC PoC compiler, README.md:1-9) lies outside this surface; only the on-chain policy is rendered, and the source contains no deadlines, amounts, or mints to preserve.

Lane uncertainties for the reviewer: License: the corpus record for this W7 row is empty, so 'license: unknown' is recorded verbatim per the ask's caveat — CU-236 is a user-ruling W7 makeup promotion (post-acceptance follow-up, user license rulings 2026-09-30), not a license-cleared row. Purpose: the source never names a purpose; spending is inferred from the datum-bearing signature (pyscc compiles whole modules to UPLC; its prelude ScriptContext carries a purpose field) — the reading follows the CU-148 precedent. Parse route NOT run: the ask forbids running parsers/compilers; the controller owns route verification, so the artifact is accepted-pending-route like the locked fixture itself, whose rejection at campaign base 2c2700dcc is expected per the style guide. Reviewer is queued; no self-acceptance.

## karda

- Redeemer-blind artifact: locked policy shape [tx;datum] receives no redeemer (combinator fixes ABI; KRD-15(4)), so the source's empty-constr-0 CancelRedeemer shape check stays at the boundary — a spend presenting a redeemer the source decode rejects can pass here; net acceptance relation is weaker by exactly this dimension (stated in artifact header per KRD-17), identical on admissible redeemer data.
- Datum field pubkeyhash retyped raw bytes -> PlutusV3.PubKeyHash (module-record key-hash nominal typing, the CU-236 pascard sibling's move); acceptance unchanged since the source check passes only when the bytes equal a real signatory key hash.
- require message "unauthorized" added: the source rejection is a bare False return with no diagnostic and require mandates one; fixture/CU-148 signature-gate message, no acceptance effect.
- Python any() short-circuits on first match while karda membership traverses the full signatory list (authority lines 969-971): result-equivalent on the source's typed list; karda is stricter only for malformed list elements the typed source cannot produce.
- CancelDatumV1 datum module is a stand-in resolved from the installed module set (locked-fixture convention); the artifact references but does not ship the module.
- No parameter relocation and no identity literal: the source has no validator parameter (key hash arrives in the datum), so no KRD-19(3) or KRD-12 gap arises; source has no validity/value/mint/output constraints and none were added.

Lane uncertainties for the reviewer: License recorded exactly as dictated (`unknown`); the local pyscc tree has no LICENSE/COPYING (checked 2026-10-02, ls | grep -i license/copying: no match), consistent with the empty corpus record; W7 makeup promotion by user ruling 2026-09-30 disclosed here. Reviewer stays `queued` — senior review pending, never self-accepted. Syntax route NOT run: the ask forbids running parsers/compilers (controller verifies), and per the style guide's verification note (2026-09-22 evidence) the base-commit route rejects the locked surface anyway, so this locked-form artifact is accepted-pending-route per checklist A6. Purpose `spending` grounded in the datum/redeemer/context ABI plus compiler.py:613-636 (visit_Module applies the module's `validator` as the script entry; verified by sed this session), matching the CU-236 pascard sibling. sha256 verified this session: shasum -a 256 on the local real_sc.py printed exactly 117a7bbd…686b2.

## cardalog

- purpose: spending is an inference from the three-argument datum/redeemer/context signature (real_sc.py:13-14); the source carries no explicit purpose assert — disclosed in the header, never silently swapped.
- Datum field pubkeyhash: bytes typed as payment_key_hash (CU-112/CU-041/CU-017 precedent); the source's only use of the field is comparison against signatories.
- Datum module cancel_datum_v1 is a stand-in; datum schema modules are not resolvable products at the base commit → accepted-pending-route (A6, CLG-15).
- Redeemer constr-0 shape not schema-narrowed beyond named ignore _Redeemer — no redeemer-module head pattern is attested on the locked surface (CLG-15 row); the policy never reads it, acceptance unchanged.
- An absent (Nothing) datum rejects via the just(...) head match; the pyscc harness always supplies the datum, so this is the locked fixture's own spelling, not a widening.
- Off-surface exclusions: PySCC compiler/rewriters/type-inference and sibling PoC examples (pyscc/compiler.py:616 'TODO pass program arguments to the validator') — no on-chain policy exists in them to translate.
- No expressibility gaps: the whole policy (datum key ∈ signatories) is expressible; posture CLG-17 rung (a), net acceptance neither weaker nor stronger than the source.
- Checks run here: shasum -a 256 of the source (matched 117a7bbd…86b2) and text-level hygiene greps of the artifact (12 header tokens in order; no foreign comment forms; no cut/->/;/meta-call in program body). The cardalog check route was NOT run (prohibited; controller verifies).

Lane uncertainties for the reviewer: License recorded exactly as given — unknown; CU-236 is one of the user-ruling W7 promotions with an empty corpus license record, disclosed here per the ask. Purpose spending is inferred from the three-argument datum/redeemer/context validator signature (the Plutus-model spending shape; pyscc prelude.py:150-162 ScriptPurpose union, :185 signatories) — the source has no explicit purpose assert; if the controller's row data records another purpose, only the head constructor changes. cancel_datum_v1 / cancel_datum/1 follow the sibling <datum>_v1 stand-in convention (CU-112); schema-module names are stand-ins until resolvable products exist (A6). bytes→payment_key_hash typing follows accepted precedent (field only compared against signatories). Not run: the cardalog check route (prohibited for this lane; controller verifies) — artifact is authored to the locked surface, accepted-pending-route per A6.

## r31 (lane 94 r31, B6)
- Class: PARTIAL (was RECORDED-GAP E3102), rows=6 accepts=2/3 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-236-pyscc-prototype-example_battery.py (6 rows read directly off real_sc.py).
- Change: sibling cancel_datum_v1 installed next to the unit (E3102 retired); the pre-existing complete clause compiles unchanged (check rc=0, dflt/-O1).
- Disclosure: non-28-byte datum key tightens (row 5 disclosed fail-closed; unreachable on chain — signatories are 28-byte key hashes). CAP-DATUM-PKH-BIND retired.
## karda r34 battery (CU-236)

- PARTIAL (lane 90 r31): signatory membership exact on well-formed
  empty-CancelRedeemer contexts (r34-batteries/CU-236-pyscc-prototype-example.log, CLAIM-VERIFIED
  default/-O1, 3 rows: 1 accept + 2 rejects). Unmodeled: the redeemer-shape
  dimension (a source-decode-rejected redeemer can pass here); every
  source-reject on the stated subset is rejected, never accepted.

## karda-r36 battery (CU-236-pyscc-prototype-example)

- Lane 90 r36 keeps PARTIAL on six well-formed rows (spec.json: two source-accept signer rows, two source-reject non-signer rows, datum-int-field and datum-short-bytes-not-signer rejects): all six match at default and -O1, verified this session with the pinned karda exe and pluc.
- Caveat (disclosed): pyscc at the pinned commit cannot compile real_sc.py (rewrite_dataclass.py:14-16 ImportFrom restriction; classes lack @dataclass(frozen=True); no GeneratorExp / `any` support; visit_Module never passes datum/redeemer/ctx, compiler.py:615-617,641), so no on-chain original exists and orig verdicts are the Python reading of real_sc.py:13-14. The redeemer-shape dimension stays unmodeled (disclosed in the header); the datum tag/extra-field dimensions are fail-closed here.

## karda-r37 battery (CU-236-pyscc-prototype-example)

- Schema migration only (no verdict change): the r37 battery carries the ORIGINAL's verdict in `expect` (identical here — every row MATCHes), purpose, source_lines, encoder def: quotes, and datum_shape per the r37 format. 6 rows, 2 original accepts, 4 original rejects, 0 DIFFs, 0 wrong-accepts at default and -O1. exact on admissible inputs under the Python reading; no on-chain original (pyscc cannot compile it).
