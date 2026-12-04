# LIMITATIONS — CU-159-cardano-open-oracle-protocol

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Burn per-input fold: only the first FsV-keyed input is probe-readable; own-token inputs at non-FsV addresses are unreachable (disclosed narrowing).
- Exact burn equality mint == -(total own spent) inexpressible (no Value decomposition, CU-137 gap class); spelled as presence check only.
- pdatumFromTxOut's datum-hash route narrowed to inline-only probes.
- CERT reference legs keyed on an artifact-introduced CertV script-hash placeholder (source scans by ap'certTokenCs); cert token-name-in-value match and pcontains validity containment unexpressible.
- AUTH per-input scan proxied by aggregate value-spent-of-asset (disclosed incomparability, CU-104 A2 rule); exact -(validated count) burn spelled < 0 on the validated name.
- FS output singleton value (174-185), token name == blake2b_256(consBS idx txId) AUTH-input match (183, 208-220), all-AUTH-used tail (131-136), exact mint equality (138): unexpressible — arm fails closed.
- Full-Address equality on fmp'fsVAddress narrowed to payment-credential hash match (staking credential ignored, CU-142 class).
- fmp'coopAc and ap'certTokenCs not relocated (no live consumer in the expressible subset; CU-060 pyth_id convention).
- Net acceptance: strictly stronger — artifact accepts nothing; both arms reject after their expressible prefixes (keyed fail-closed, no ACCEPT path by policy).

Lane uncertainties for the reviewer: Provenance: shasum -a 256 on the pinned Plutus.hs matched 48299956…4aa344 this ask. FsMpRedeemer tag order (Burn=0/Mint=1) and FsDatum field order come from sibling Types.hs at the same commit (only Plutus.hs is hash-pinned; declaration-order evidence, disclosed in banner). Extended tags (NegInf 0/Finite 1/PosInf 2) grounded at corpus-mirror IntersectMBO/plutus c3077e3665ff Interval.hs:460, not the COOP pin itself. No parser/build run — forbidden by this ask (controller verifies); per A6 the locked typed-usage lines are expected to be rejected by today's pre-lock route (accepted-pending-route, banner note). LIMITATIONS.md not written by this lane (single-artifact constraint); the banner carries the full CBL-26 disclosure for the controller to lift — W5 sibling CU-060 landed identically.

## pascard
- Lane l88 r27 (batch E2, verified centrally):
- RECORDED GAP: Fail-open (bare accept admits unsigned/early/auth-less spends the source FsMp/CertV gates reject); Fs basket authorization inexpressible; located refusal, no artifact ships
- Honest guard FsVSpendAuthorisedByFsMp: the Fs basket (submitter signature, time validation, mint currency, auth-input validation, Coop/Plutus.hs:60-138; CertV gates :396-530; FsV delegates to FsMp, :64); no joint sig/time/mint/auth-input form exists. [CAP:MINT] [CAP:INPUT-ENUM]
- Whole-body single guard; datum handling is vacuous here (source spending entries are datum-free).
- Battery refs: CU-159.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-159.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- fsV's burn check (pmustBurnOwnSingletonValue, Aux.hs:419-457) unrenderable: no Value/mint access [CAP:VALUE-SUM] [CAP:MINT] (PAS-15(12), PAS-11) - bare accept, PAS-19(c); posture for whole-policy-inexpressible entries is review-set per PAS-19
- No input iteration (PAS-15(6)), input-datum or reference-input access, output scans (PAS-12), blake2b hashing (PAS-13), map lookups (PAS-15(8)), list/constr introspection, or interval containment - every entry of the source rests on these [CAP:INPUT-ENUM] [CAP:REF-INPUT] [CAP:OUTPUT-SCAN] [CAP:HASH-BLAKE] [CAP:LOOPS]
- Minting purposes of mkFsMp/mkCertMp/mkAuthMp unmapped: one purpose clause per program (PAS-17), one program per file (PAS-01); their Burn=0/Mint=1 redeemer ABIs recorded in prose only
- FsDatum fd'fs/fsId fields dropped (Data/ByteString field types stay unevidenced, PAS-15(10)); kept fields bind at positions 0/1 vs source wire 2/3 - record is unread so the shift causes zero runtime misreads, shift disclosed
- No CurrencySymbol const or parameter type: exampleConsumer's trustedCs has no placeholder form (PAS-15(10), PAS-21(3)); nothing fabricated
- Unit LIMITATIONS.md not written by this lane (single-artifact lane law); the gap record lives in the artifact header for controller consolidation
- Parse gate (dune exec pascard -- parse) not run per ask; not a substitute-checked gate - reported as not run

Lane uncertainties for the reviewer: Parse gate not run: the ask forbids parsers/compilers and lane law L-4 leaves verification to the controller; all body forms are route-register (FC00/FC01-claim/CU-117/CU-050/CU-084) so parse is expected. base-commit 2c2700dc... carried from every prior-wave artifact header (pilot through W4); git inspection was forbidden so not independently re-verified. Lane id spelled w5-cu-0159-pascard matching the accepted W1-W4 headers; PAS-21(2)'s literal template reads wave-<unit-slug>-pascard - controller may prefer that spelling. Subject choice (fsV over mkFsMp/certV/exampleConsumer) was made under PAS-20 with full disclosure; sibling karda/clog artifacts exist in the unit dir but were not read (L-1), so the controller should reconcile per-unit subject consistency. The declared-but-unread FsDatum record follows CU-117 shape preservation; a reviewer could prefer the record-less CU-084 shell.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-159-cardano-open-oracle-protocol agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-159-cardano-open-oracle-protocol.abas` with [ABAS-E2279] at line 146 (the `DIM OracleInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the exampleConsumer reference-input value/datum/map legs per the line-1 header guard, which the DIM line itself names.
- Single-VALIDATOR surface: five of the module's six scripts are recorded as header companion notes, not rendered as on-chain entries in this file (companion minting/certifying boundaries spell per probes ABA-20-minting-own.abas, ABA-20-certifying.abas; no purpose swaps).
- The whole oracle-authentication policy is inexpressible: no reference-input access (ABA-08-ctx-inputs.abas), no reference-output datum decode (ABA-08-ctx-outputs.abas), no map/Data-shape inspection, no iteration (ABA-13-foreach.abas), no hash predicates beyond the SHA2_256_EQ that spells per probe ABA-20-sha2-ok.abas - an unshipped REJECT-all record (record only; nothing ships).
- trustedCs parameter recorded, not relocated: a ByteString CONST spells the bytes (ABA-16-const-bytes.abas) but cannot wire oracle selection, and policy-identifier literals stay unspellable for predicate use (ABA-16-const-key.abas); datum relocation would move trusted-oracle selection into spender data.
- No builds, parsers, or compiler runs: hash check and text-only self-checks executed (tab/CR/header-order/surface-form greps). Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 144; no artifact is produced. The earlier "parse evidence deferred / accepted-pending-route" expectation is superseded.

Lane uncertainties for the reviewer: 1) Subject selection: exampleConsumer chosen over fsV/certV; both alternatives are also unshipped REJECT records (record only; nothing ships), but sibling-language lanes for CU-159 should render the same subject for unit consistency (controller reconciles per ABA-23). 2) Per the ask's one-artifact-file law I wrote only the .abas: SOURCE.md and LIMITATIONS.md lane contributions (template section 6) were NOT authored - compose them from this result; VERIFICATION.md is controller-owned in any case. 3) Parse gate not run (L-4 forbidden): body uses only sanctioned forms (CONTRACT/TARGET/SPENDING CONTEXT/REJECT "..."), but the controller must run the A5/A6 parse evidence; a pre-lock-route rejection would be accepted-pending-route per the surface-baseline caveat. 4) Header purpose value 'mixed (spending x3 + minting x3; built as spending)' follows the corpus row's 'Mixed' plus CU-143's established disclosure form.

## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): mkFsPs/mkFsMp (Plutus.hs:46-139), mkCertMp (:403-504), mkAuthMp (:507-592) including fsMpBurn's signature/gcAfter/burn legs and the $AA/$AUTH/$CERT authentication chain have no exported entry (recorded gap stands) — no-export posture (CU-084/CU-142/CU-201); re-derivation against the landed boundary is open, not pursued in this lane.
- fsV's burn gate inexpressible: needs own-input resolution, value-to-token-map traversal, tx mint view, own-purpose currency symbol (KRD-15(5)/(6)) — fail-closed 0b (KRD-17(b))
- exampleConsumer untranslated: datum-less spending unattested (KRD-15(3)), trustedCs parameter has no locked construct (KRD-19(3)), reference-inputs/datum/map-lookup core outside sanctioned views (:612-678). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- certV dropped: byte-identical body to fsV, no additional expressible rule
- gcAfter is PExtended PPOSIXTime in source (Types.hs:51): datum module types it POSIXTime; NegInf/PosInf arms unrepresentable
- Redeemer dispatch (FsMpBurn/Mint etc., Types.hs:64-73/149-158/179-187) stays at the raw boundary (KRD-15(4))
- Required-Just FsDatum decode forced on a datum-ignoring validator — recorded narrowing (KRD-15(3))
- Net acceptance relation: strictly stronger than source — artifact rejects every transaction, accepts nothing the source accepts or rejects
- No parser/build run by lane (L-4): expected accepted-pending-route at base 2c2700dc, controller verifies

Lane uncertainties for the reviewer: Three judgment calls for the reviewer: (1) Subject choice — @FsV over @CertV (byte-identical bodies) and exampleConsumer; I am the unit's first lane, so the controller must reconcile sibling languages with this KRD-18 disclosure. (2) Lane id — I used w5-cu-0159-karda matching accepted W1/W4 headers (w1-cu-0117-karda, w4-cu-0142-karda), though KRD-19(2) literally spells wave-<unit-slug>-karda. (3) fsV ignores its datum in source; the locked combinator forces a required-Just FsDatum decode (KRD-15(3)) — recorded as a boundary deviation, acceptance-narrowing only. FsDatumV1 module provisioning is controller-owned (CU-117 per-unit-resolution convention). Parse check NOT run: prohibited for lanes (L-4, the ask); at campaign base 2c2700dc the route rejects locked forms anyway — A6 accepted-pending-route, controller verifies. Source hash verified this session via shasum -a 256 (matched 48299956…f4aa344).

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the burn sinkhole needs own-input, value and mint views with no locked form, so the pre-gap form rejected every source-shaped input including the six singleton-burn spends the source accepts (value-proven: r34 battery CU-159-cardano-open-oracle-protocol.prefail, 13 original-shaped rows, CLAIM-NOT-VERIFIED, default and -O1; lane 90 r38 rebuild — the r36 accept-burn row was a source reject, Aux.hs:431, and is gone). The leg cannot be restored on the locked surface (no input/value/mint traversal); converted to the located KARD-E2905 refusal (SingletonBurnQuantityMatchesMint[tx;datum]), no artifact ships. Battery CU-159-cardano-open-oracle-protocol.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-159-cardano-open-oracle-protocol.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Parse gate NOT run by this lane: L-4 and the work order prohibit lane builds/parses; artifact carries the A6 accepted-pending-route note (locked fixture itself fails today's route, HARNESS.md baseline 2026-09-22). Controller re-verifies at the r1 gate.
- Zero expressible policy legs on the cardalog locked surface: the artifact is a declared entry + six unreferenced tag facts, no clauses (intentional, disclosed; net acceptance strictly stronger).
- LIMITATIONS.md, SOURCE.md, VERIFICATION.md are controller-owned registry files (L-7 lanes do not write them); all limitation language is embedded in the artifact's % header per the one-file lane law.
- Sibling-language lanes for CU-159 were not read (L-1 fresh-context law); cross-language story consistency is the controller's reconciliation.

Lane uncertainties for the reviewer: 1. The units.jsonl row reason says 'blake2b_256 + assoc-map logic expressible' (selection-time, cross-language optimism); on the cardalog locked surface it is not — the artifact records the gap honestly rather than inventing forms. 2. Lane id written as w5-cu-0159-cardalog (dominant accepted pattern w1/w3/w4) rather than the CLG-19.2 literal 'wave-<unit-slug>-cardalog'; controller may normalize when writing coverage.jsonl. 3. Constructor tags 0/1 assume Plutarch PlutusTypeData declaration-order tags for the three redeemer enums (verified in Types.hs shapes; not executed). 4. pmustValidateAfter strict-vs-inclusive never lands on this surface (bounds unreadable); recorded, not mapped (CLG-16).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #2: - No input iteration (PAS-15(6)), input-datum or reference-input access, output scans (PAS-12), blake2b hashing (PAS-13), map lookups (PAS-15(8)), list/constr introspection, or interval containment - every entry of the source rests on these
- adabasic #2: - The whole oracle-authentication policy is inexpressible: no reference-input access, value/currency predicates, reference-output datum decode, map/Data-shape assertions, iteration, byte-string/hash literals, or crypto predicates on the locked surface - artifact is fail-closed REJECT-all.
- karda #3: - exampleConsumer untranslated: datum-less spending unattested (KRD-15(3)), trustedCs parameter has no locked construct (KRD-19(3)), reference-inputs/datum/map-lookup core outside sanctioned views (:612-678). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
