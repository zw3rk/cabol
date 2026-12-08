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

- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity, following the karda and cardalog FAITHFUL cells): the artifact is unchanged. Battery r37-batteries/CU-236.json value-proves 6/6 rows at default and -O1 with the pinned pluc (2 accepts: rows accept-pubkeyhash-signed, accept-pubkeyhash-signed-extra-signer; 4 rejects: rows reject-wrong-signer, reject-missing-signer, reject-malformed-datum, reject-mint-purpose-twin; zero disclosed divergences). Expected verdicts are derived from reading real_sc.py with no executed on-chain original, exactly like the sibling cells. The non-compiling prototype pipeline and the strict-shape corner stay disclosed out-of-battery prose below.
- Datum field typed PaymentKeyHash where the source declares raw `bytes` (PAS-15(10): evidenced field types only); acceptance relation unchanged — the source check passes only when the bytes equal a real signatory's key hash, so the artifact is neither weaker nor stronger over accepted transactions (battery rows accept-pubkeyhash-signed, accept-pubkeyhash-signed-extra-signer, reject-wrong-signer, reject-missing-signer, reject-malformed-datum, reject-mint-purpose-twin).
- `CancelRedeemer` (Constr 0, no fields) is unread on both sides: pyscc does not decode the validator's arguments - visit_FunctionDef body (compiler.py:787-826) and real_sc.py never reads the redeemer, so redeemer content feeds no check on either side — identical posture, no widening (lane l88 r31 correction of the retired "recorded widening" wording, review r29 B3(e) via review r30 audit).
- CONTROLLER RULING (lane l88 r32, review r31 N3): the original does not compile at the pinned commit (single-`dataclasses`-import + @dataclass assertion assert node module names, rewrite_dataclass.py:13-25; real_sc.py:1 is `from pyscc.prelude import *` with undecorated classes). This unit was PARTIAL with the disclosure "original does not compile at the pinned commit; verdicts derived from its source text" (retired classification, superseded w3d2: expected verdicts are review-derived on every lane with no executed on-chain original, exactly like the karda and cardalog FAITHFUL cells, so the unit is FAITHFUL with the disclosure retained; rows accept-pubkeyhash-signed, accept-pubkeyhash-signed-extra-signer, reject-wrong-signer, reject-missing-signer, reject-malformed-datum, reject-mint-purpose-twin). The prior purpose-grounding sentence (compiler.py:613-636 applies the module validator) is false for this file and withdrawn.
- DISCLOSED STRICT-SHAPE DIFFERENCE (review r31 N3): Constr 0 [B ben, I 1] is notionally source-accept (Python-side datum read by position, no arity gate) and artifact-reject (exact-arity record decode).
- PubKeyHash unwrapping (`s.value`) is folded into SignedBy semantics; no separate byte-equality form exists on this surface (no equality operator evidenced, PAS-15(11)) — no behavioral deviation.

Lane uncertainties for the reviewer: License recorded `unknown` exactly as the work order pins it (never invented/upgraded); I additionally verified no LICENSE/COPYING file exists anywhere in the pinned pyscc tree (find over 252a1e091b03 returned nothing), so the value is also factually accurate. Disclosed per work order: CU-236 is a user-ruling promotion row of the W7 makeup wave (2026-09-30 license rulings); I did not independently verify the promotion itself. Purpose grounding: pyscc's prototype compiler has no purpose switch — it applies the module's `validator` as the script entry (compiler.py:613-636); `purpose: spending` follows from the datum/redeemer/context arity (the opshin-family spending shape) and purpose preservation. Parse gate NOT run: the work order forbids running parsers/builds; the controller verifies (`dune exec pascard -- parse` per the style-guide parse-gate note).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.pubkeyhash). Verdict battery pairs-2.json CU-236-pyscc-prototype-example agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Cancel SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. The v0.1.0 stand-in schema (`USES CancelDatumV1`) is retired: the datum record is declared in the file as `TYPE CancelDatum CONSTR 0` with `PubKeyHash AS ByteString` (real_sc.py:4-6).
- The whole policy is `REQUIRE SpendDatum.PubKeyHash IN Ctx.Signers` then `ACCEPT` (real_sc.py:14). The key is a ByteString, as the source types it as bytes, so a key of any width compares as raw bytes (battery row: a 32-byte key signed by the same 32 bytes accepts). The redeemer is never read (real_sc.py:13-14), so every redeemer shape (unit, `Constr 1`, integer) keeps the source's accept.
- Source oracle: the pinned pyscc toolchain does not compile real_sc.py, so no original verdict is an executed one; each original verdict in the battery is read from the source annotations at real_sc.py:4-14.
- Two disclosed rows (2 of 16): a datum with Constr tag 1, and a datum with a second field. The source reads field 0 of its datum by position and the annotation names only the class (real_sc.py:4-6,13), so the source intent accepts both; the artifact decodes the exact `Constr` tag 0 with one field and rejects them.
- A bare-bytes datum, a missing datum, a datum whose key is an integer, and minting or rewarding purposes reject, as the source's field read over a missing or mistyped datum does (real_sc.py:13-14).
- Net acceptance relation: both accept a spend exactly when the datum's key is among the signers, except for the two datum tag/arity probes above.

## karda

- Wave 3a (open-world re-expression): `PlutusV3.spending[Cancel; `data; cancel]` with `Cancel: PlutusV3.constr[0; `pubkeyhash ! ,`pkh]` and the signer-membership fold `(tx.sigs ? d.pubkeyhash) < #tx.sigs`. The v0.1.0 `PlutusV3.spendingValidator` route no longer exists; this artifact replaces it.
- Redeemer leg: pyscc never decodes the validator arguments (real_sc.py reads no redeemer), so the `data codec admits any redeemer shape; if pyscc were to enforce the annotated CancelRedeemer (Constr 0, no fields) the artifact would be weaker exactly on malformed-redeemer inputs. No battery row probes this.
- Net acceptance relation: the signer policy of real_sc.py:13-14. 6-row original-shaped battery, 2 original accepts, 4 original rejects, 6 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL (expected verdicts are derived from reading real_sc.py, no executed on-chain original).
- The datum pkh field decodes strictly as a 28-byte hash (FAM-2); a short-bytes datum is rejected, as the source rejects it (no 27-byte signatory can equal it). Datum shape Constr 0 [I] (field-kind) rejects on both sides (verdicts match).
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
