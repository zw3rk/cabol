# LIMITATIONS — CU-029-cardano-foundation-template-simple-trans

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Validator parameter `receiver: VerificationKeyHash` (baked into the script hash per the source comment) has no locked-surface construct (PARAMETER is dossier-sketch only, ABA-20); the receiver identity cannot be declared.
- Because the gate cannot name the receiver, the source's accept path (receiver signs -> spend allowed) is untranslatable; the body fails closed with REJECT instead of `REQUIRE <receiver> IN Ctx.Signers` — the dropped accept path is recorded here, not silent.
- No key-hash constant/literal spelling exists on the locked surface (FAM-2 leaves the AdaBasic spelling open; ABA-16), so a baked-in receiver literal was not written.
- Routing the receiver through a fabricated datum schema was rejected as a policy inversion (a datum-carried signer requirement would let the spender choose the required signer) — not a faithful subset, so not done.
- The gate's full policy is preserved textually only in the artifact's apostrophe comments; no executable statement expresses it.
- The vendored helper import `cocktail/vodka_extra_signatories.key_signed` is represented only by its membership semantics; the helper module itself is not translated.

Lane uncertainties for the reviewer: Judgment call the senior reviewer may revisit: I chose fail-closed REJECT plus a commented gate over a gap-marked `REQUIRE Receiver IN Ctx.Signers`. The latter was rejected because LD-A3 makes unresolved names fail checking and FAM-2 explicitly rejects an 'undeclared BASIC name' as a key (rubric class 2), and the ask's non-goals forbid inventing the missing parameter feature. Parse route NOT run by this lane (L-4; ask forbids parsers): expect exit 1 '[ABAS-E2101] TARGET requires a dotted target name' on the pre-lock route per HARNESS.md baseline; locked forms are accepted-pending-route (A5/A6) for controller verification. `purpose:` value spelled lowercase `spending` per work-order template examples; ABA-02's illustration shows uppercase `SPENDING`. Parallel lanes placed .cabol/.pascard siblings in the unit directory; untouched (I-6).

## cabol

- Validator parameterization is a recorded capability gap (CBL-25/CBL-26): the source bakes receiver: VerificationKeyHash into the script at apply time, the locked surface has no parameter construct (LD-C3 one-raw-argument entry), so RECEIVER is a WS constant whose VALUE holds the FC04 TO_BE_FILLED_BY_COMPILER placeholder at the fill point; the per-instance 28 bytes do not occur in the source template and none were fabricated.
- Aiken key_signed over self.extra_signatories is a non-vendored cocktail/vodka helper; it maps to locked VALIDATE SIGNATURE over TxInfo field 8 (signatories) with membership semantics preserved and no behavior lost - recorded per the vodka-helper note practice (W0 row note for CU-005).
- The source ignores the spending datum (_datum_opt), redeemer (_redeemer), and spent-output reference; they are carried as opaque boundary positions (FILLER USAGE DATA / REDEEMER USAGE DATA), faithful to the underscore parameters, adding no policy branch.
- TxInfo field 7 keeps the locked anchor's typed TIME-RANGE declaration although no statement references it (source has no time-lock); kept for byte-level layout fidelity with LOCK and reviewed sibling CU-041.

Lane uncertainties for the reviewer: No parse/build was run (lane prohibition; controller verifies). Per style-guide A6, LOCK-form artifacts are expected to be rejected by today's pre-lock route, so no route verdict exists yet. Open for the queued senior review: (1) whether the WS constant + FC04 TO_BE_FILLED_BY_COMPILER VALUE token is the accepted carrier for an applied validator parameter, or whether the controller prefers a different stand-in; (2) whether a non-28-byte placeholder VALUE on a PAYMENT-KEY-HASH item should checker-reject pre-substitution (FC04's identical placeholder for policy ids is the precedent); (3) keeping the anchor's typed-but-unreferenced TIME-RANGE (sibling CU-017 precedent) versus FILLER at field 7. Note: a concurrent PasCard lane wrote the .pascard file in this shared unit directory; my write set is the .cabol only.

## cardalog

- Source validator parameter receiver: VerificationKeyHash has no locked-surface module-parameter form; instantiated as receiver(pkh('000...0')) 56-zero placeholder (CU-019 lane convention), disclosed in the artifact header — not a value taken from the source.
- Datum presence accepted via named ignored variable _DatumOpt because the source ignores Option<Data>; the locked surface has no attested nothing/0 spelling, so the just(...)+nothing clause-pair alternative was not used.
- key_signed(self.extra_signatories, receiver) is rendered as imported tx_signer/2 (TxInfo field-8 signatories per Phase 8); any extra_signatories-vs-signatories wire nuance belongs to the schema-module contract and could not be checked against the vodka helper body.
- No datum module imported (deviation from the CLG-02 skeleton's third line): the source defines no datum schema to import.
- No cardalog check/parse/build run — prohibited by the work order (controller verifies); artifact stands accepted-pending-route (A6) per the HARNESS.md baseline that today's route rejects locked forms.

Lane uncertainties for the reviewer: 1) Datum slot: every attested artifact pattern-matches just(...) there; I used a named ignored variable because the source accepts present and absent datums (offchain code confirms 'No datum required'). Schema treatment of a variable in that slot follows the fixture's _TxOutRef mechanism (LD-D1) but is not fixture-attested in the datum position specifically — flag for senior review. 2) The sidan-lab/vodka 0.1.23 helper cocktail/vodka_extra_signatories.key_signed is not vendored in the pinned snapshot; its body was unreadable, so the tx_signer/2 mapping rests on source usage plus Phase 8 signer semantics. 3) pkh('000...0') is a syntactically valid 56-hex constant; its semantic validity as a deployed key is moot (placeholder). 4) LD-D3 directives on a constant fact follow reviewed CU-005 usage; no route has parsed them yet (pending-route).

## karda

- Validator parameter `receiver: VerificationKeyHash` (baked into the script hash; distinct script address per receiver) relocated to a required datum field `receiver: PubKeyHash` in SimpleTransferDatumV1 (constrType tag 0, one field): the locked surface has no validator-parameter form (CU-019 precedent) and no frozen 28-byte identity-literal spelling (KRD-12/KRD-15 item 1; authority lines 190-192, 1280-1281).
- Datum-less spending not expressible: the source requires no datum on the spent UTxO, but the locked spendingValidator always fixes a required-Just datum (KRD-15 item 3), so the artifact adds a datum-carry requirement — Nothing/malformed datum now rejects, a failure mode absent from the source.
- The per-receiver distinct-address deployment property does not survive: one artifact serves all receivers, authorization keyed to the spent datum's receiver field rather than to the deployed script instance.
- key_signed(self.extra_signatories, receiver) rendered as `(datum`receiver) in tx`signatories`; the helper is not vendored (sidan-lab/vodka 0.1.23 per aiken.toml), so its semantics are taken from the call site as plain membership.
- Redeemer and spent output reference are not visible to the policy (locked combinator passes [tx;datum] only) — matching the source, which ignores both; no decision lost.
- A5 mechanical parse gate not run by this lane (ask forbids running parsers/compilers; plan law L-4 assigns verification to the controller): artifact is in A6 accepted-pending-route state; the campaign base-commit route is documented to reject locked forms (style guide karda.md §Verification note, diagnostic reproduced 2026-09-22).

Lane uncertainties for the reviewer: key_signed could not be read directly: the helper is not vendored in the pinned tree (aiken.toml pins sidan-lab/vodka 0.1.23); its membership semantics are taken from the call site alone. SimpleTransferDatumV1 is referenced per the fixture's own module convention (VestingDatumV1 also ships outside the artifact file); its one-field constrType shape is documented in the artifact comment, and whether the controller provisions datum-module stubs is controller-owned. The per-project aiken.toml declares license Apache-2.0 while the repo-root LICENSE is MIT (c) 2025 Cardano Foundation; the corpus row's MIT matches the repo root. Render-choice risk flagged for the senior reviewer: I relocated the parameter into the datum and preserved the signer gate rather than failing closed CU-019-style, because the sole policy conjunct is expressible on the locked surface; the alternative is noted here.

## pascard

- Script-parameter form absent from the locked PasCard surface (every register file binds exactly one params entry, the ScriptContext): source apply-time parameter receiver: VerificationKeyHash, baked into the script hash, is translated as datum field Datum.receiver — recorded capability gap, no key hash value invented.
- Datum ABI introduced: the source spend arm ignores _datum_opt; the artifact requires the spending output to carry a datum naming its receiver, moving receiver selection from script-hash creation to output creation (instance/trust model change, not a fail-closed tightening).
- The source's per-receiver distinct script address property (one applied script instance per receiver) is not preserved: the artifact is one generic script whose per-output datum selects the receiver.
- key_signed library call (sidan-lab/vodka, not vendored in the pinned tree) mapped to evidenced Context.Tx.SignedBy without reading the library source; semantics grounded in call shape and the source's own comment only.

Lane uncertainties for the reviewer: cocktail/vodka_extra_signatories.key_signed is a sidan-lab/vodka dependency (aiken.toml:19, aiken.lock:10) not vendored in the pinned tree; its membership semantics were taken from the call shape, the source's own header comment, and the extra_signatories→signatories mapping — not from vendored library source. The repo's Scalus sibling (SimpleTransferValidator.scala) implements a different, richer contract; CC-0029 pins only the Aiken file, which is what was translated. Parse gate NOT run (lane prohibition on parsers/compilers); the route-register shell is expected to parse per the style-guide parse-gate note — controller verifies. Program name expands the corpus-filename truncation 'simple-trans' to SimpleTransfer per the source validator name simpleTransfer and the CU-005 naming precedent. A sibling cabol lane wrote the .cabol file now in this unit's directory; this lane wrote only the .pascard.
