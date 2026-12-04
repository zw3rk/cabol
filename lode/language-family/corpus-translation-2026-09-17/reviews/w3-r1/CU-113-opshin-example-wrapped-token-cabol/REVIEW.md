# Senior review — W3 round 1 — CU-113-opshin-example-wrapped-token × cabol

**VERDICT: REVISE** (one blocking class-1 fidelity finding with its class-4 recording
correction; a6_confirmed = true)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2);
  date 2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W3 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.cabol`
  (sha256 `21d45bf65c68495ff7f44ae2466decf89e12ac93014dac1b0c78e138ad00db64`, verified).
- Corpus source: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/wrapped_token.py`
  (sha256 `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268`, verified
  against the pin).

---

## 1. Blocking findings

### F-1 — Class 1 (fidelity): the inline-datum leg is mis-modelled and inverted on the source's happy path

**Where:** artifact `CU-113-…-wrapped-token.cabol:244-254` (step 5), fed by
`WS-DATUM-CHECK` at `:153-155`; comment block `:233-242`.

**Evidence chain (all read/run this session):**

1. Source requires every script-address output to carry the inline datum
   `SomeOutputDatum(b"")` — `wrapped_token.py:54-56`.
2. In the pinned opshin, that datum is the **raw empty bytestring**: corpus file
   `…/repositories/OpShin/opshin/870817746fec/opshin/ledger/api_v3.py:249` declares
   `Datum = BuiltinData`, and `:272-277` declares `class SomeOutputDatum(PlutusData):
   CONSTR_ID = 2; datum: Datum`. So the script-context encoding of the expected output
   datum is the wrapper `Constr 2 [B ""]` — the payload is `B ""`, **not** a Constr.
3. The shipped probe the artifact uses, `read-output-datum-field-bytes`, requires the
   datum **payload** to be a Constr: at the base pin
   (`git show 2c2700dcc…:src/cps/transform_v3_helpers.ml`),
   `bounded_read_output_datum_field_lookup` (line 4560) reads `TxOut.datum` (4614),
   checks the wrapper tag == 2 (inline), then applies
   `PUnConstrData [TVar inline_d]` to the payload (line 4621; the unbounded variant
   from line 4669 is the same shape) and indexes that Constr's fields. On `B ""` this
   is a UPLC evaluation error ⇒ the script fails ⇒ the transaction is rejected.

**Consequences (both directions deviate from the source):**

- (a) Every legitimate wrap — `WS-LOCKED > 0` with the *correct* `SomeOutputDatum(b"")`
  attached — is **rejected** by artifact `:244-254` and **accepted** by the source. The
  minting subject's primary flow (mint `wrapping_factor` wrapped units per net locked
  base unit, `wrapped_token.py:96-98`) never validates. This is not a corner; it is the
  policy's main function.
- (b) A *wrong* datum whose payload is `Constr 0 [B ""]` (empty first field) passes the
  artifact's `LENGTH-BYTES = 0` test (`:248-253`) where the source rejects it
  (`SomeOutputDatum(Constr 0 [B ""]) ≠ SomeOutputDatum(b"")`).

**Exact correction for the revise lane:** there is no shipped spelling for "output
inline datum equals the raw empty bytestring" — every `read-output-datum-field-*` probe
requires a Constr payload, and CBL-25's last bullet reserves arbitrary Data
introspection beyond the shipped catalogue for the gap law. Per CBL-26/CBL-28(a):
remove the probe leg (`:244-254`) and the declarations that exist only for it
(`WS-DATUM-CHECK`, `:153-155`), and record the inline-datum enforcement (`:54-56`) as
an inexpressible **fail-open gap** in banner and LIMITATIONS, with the net-acceptance
relation updated accordingly (weaker: script outputs' inline empty-bytes datum not
enforced). Everything else in the artifact may stand.

### F-2 — Class 4 (honesty), repaired by the same round: the recorded behavior of the datum leg is factually wrong

**Where:** banner `CU-113-…-wrapped-token.cabol:95-104` ("expressible subset …
fail-open corner") and `:116-124` ("weaker than the source on the datum … corners — it
accepts some transactions the source rejects"); `LIMITATIONS.md` lines 11 and 15.

These passages state the leg is a fail-open *subset* of the source's assert. Per F-1(a)
it is fail-**closed** on the source's happy path (it rejects every correct wrap) — the
opposite direction on the main flow. This is a wrong encoding analysis, not fabricated
evidence: the parse data in VERIFICATION.md is genuine and reproduces (see §3), and the
records are otherwise candid to a fault (adjacent uncertainties are flagged). Campaign
precedent treats a false posture/net-relation claim as a round-1 correction, not
REJECT (CBL-28's ground note: the sentence round-1 review forced into CU-017's
cardalog section in place of a false "fail-closed" claim). The revise must rewrite the
three cited passages to match the corrected artifact of F-1.

## 2. Non-blocking observations (for the revise lane / controller)

- **O-1 guard asymmetry:** the unresolved **zero factor** is guarded fail-closed
  (`:194-196`), but the unresolved `VALUE SPACES` policy-id/name placeholders are not:
  with both unresolved the census reads 0/0 ⇒ expected mint 0, and a mint of any
  differently-named asset passes the invariant. No false claim is made about these
  corners (the banner claims only the factor guard), so this is not a finding — but the
  revise lane should either state the corner or guard all three placeholders uniformly.
- **O-2 dead `Empty` dataclass** (`wrapped_token.py:5-8`, never referenced by the
  validator) is unrecorded in the cabol limitations (the cardalog section records it).
  No policy effect; one sentence would complete the record.
- **O-3 "accepted siblings"** (`LIMITATIONS.md:16`): CU-112 is pilot-accepted; CU-020
  and CU-107 are same-wave cells whose acceptance is controller-owned. Wording only —
  the >72-col convention on verbatim provenance lines 6 (87 cols) and 12 (76 cols) is
  real and matches CU-112 (measured, §3 check 8).

## 3. Checks run (this session; commands as executed)

1. `shasum -a 256` on the corpus source and the artifact — `e65a8864…` and
   `21d45bf6…`, both matching the pin/ask and the artifact header (`:6`).
2. Parse gate, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.cabol`
   → **exit 1**, first diagnostic
   `…CU-113-…-wrapped-token.cabol:159:36: … Syntax error / Error: Unknown keyword '0'`
   pointing at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (line 159, col 36) — reproducing
   VERIFICATION.md's recorded exit 1, mechanical state `parse-rejected-route-prelock`
   and `159:36` diagnostic exactly.
3. `git show 2c2700dcc…:src/cps/transform.ml` — all five CALL spellings are in the
   shipped dispatch table with the operand orders the artifact uses:
   `value-of-mint-asset (policy, name)` (2672-2687, doc "negative for burns", 3568);
   `sum-output-value-at-script (script-hash, policy, name)` (3190-3227, 3582, "every
   output whose payment credential is a ScriptCredential matching script-hash");
   `sum-input-value-at-script` (3374-3411, 3574, symmetric over inputs);
   `read-output-datum-field-bytes (script-hash, field-index)` (3327-3346, 3584,
   "finds the first output … asserts its datum is an inline OutputDatum"); and
   `cons-bytestring` as `binary_primop PConsByteString` (3561) — UPLC `ConsByteString`
   takes head-byte first, matching `USING 119 WS-TOKEN-NAME` (119 = ASCII 'w',
   `wrapped_token.py:92`). `CURRENT-POLICY-ID` is bound by `TLet` at 4830 in the
   Minting branch of `generate_v3_preamble`; `purpose` at 5663 derives only from
   `prog.identification.node.script_purpose`, i.e. the locked tagged-LINKAGE route is
   unimplemented at the base pin — exactly the A6 situation, and the lane recorded this
   uncertainty honestly (LIMITATIONS.md:18).
4. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` —
   `bounded_read_output_datum_field_lookup` (4560) / `read_output_datum_field_lookup`
   (4669): Constr-2 inline check, then `PUnConstrData` **on the payload** (4621) —
   the basis of F-1.
5. Read the pinned opshin ledger API
   (`…/opshin/ledger/api_v3.py:249,262-282`): `Datum = BuiltinData`;
   OutputDatum tags 0/1/2 — the basis of F-1.
6. Style authorities: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol`
   → `e04afa5e…` (matches the style-guide pin); LOCK read in full (tagged LINKAGE,
   16 positional TxInfo slots, `REDEEMER USAGE DATA`, `PROCEDURE DIVISION USING
   SCRIPT-CONTEXT`, col-7 comments); FC04 `ref.cabol:1-5` (canonical minting shell,
   `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` placement);
   `docs/CABOL - Formal Grammar Specification.md` lines 98 (ZERO literal), 140 (MOVE),
   143 (COMPUTE), 161-177 (word relationals), 169/202 (FUNCTION call), 209
   (LENGTH-BYTES in the §6 catalogue). Phase 8 authority HTML and
   `phase8-action-ledger.json` grepped: LD-C3 present; no CURRENT-POLICY-ID /
   MINTING-INFO tokens — the minting binding's sanction rests on LOCK's LD-C3 family,
   style-guide CBL-04/09 and accepted precedent (check 7), which is sufficient.
7. Precedent census: CU-201 (pilot-wave accepted, per the campaign's precedent list)
   `.cabol:89,102,117,127` uses the identical `MINTING-INFO USAGE DATA TAG 0` +
   compiler-bound `CURRENT-POLICY-ID` + `value-of-mint-asset` idiom; CU-020
   (same-wave sibling) has the identical LINKAGE shape and CALL patterns including
   literal integer USING operands; `IS GREATER THAN ZERO` comparands in
   CU-042/CU-116/CU-137; `FUNCTION LENGTH-BYTES` in `test/test_call_cps.ml:983` and
   CU-024/CU-053/CU-213.
8. Column/length mechanics (awk/grep on the artifact): division/section/paragraph
   names start at col 8; comment `*` at col 7 with no exceptions; only lines 6 (87
   cols) and 12 (76 cols) exceed 72 — matching CU-020 (2), CU-107 (2), CU-112 (1)
   long lines (measured the same way).

## 4. A6 determination

**a6_confirmed = true.** Every locked-surface form the artifact uses is
authority-sanctioned: `USAGE DATA TAG 0` tagged LINKAGE with the 16 positional FILLER
slots and `*>` tails, `REDEEMER USAGE DATA`, `MINTING-INFO USAGE DATA TAG 0` +
`POLICY-SYMBOL`, **no** `SCRIPT-PURPOSE` on the tagged LINKAGE (CBL-04/LD-C3;
LOCK fixture; CU-020/CU-201 precedent), `PROCEDURE DIVISION USING SCRIPT-CONTEXT`,
`MINTING-POLICY-OF` header clause (FC04:5), and the five probe CALL spellings
(base-pin dispatch table, check 3). The parse failure is reproduced by me (check 2)
and logged in VERIFICATION.md. F-1 is a semantic fidelity error in the *use* of a
sanctioned form — not an unsanctioned form — so it does not withdraw A6; it blocks
acceptance on class 1 instead.

## 5. What I did NOT check

- `dune build` / `make` were not run (per the ask); the prebuilt
  `_build/install/default/bin/cabol` existed and ran.
- The four sibling language artifacts of the unit (out of scope for this cell; the
  cross-language subject-choice reconciliation is controller-owned per CBL-29).
- No corpus code was executed (corpus root read-only).
- Codegen behaviors that are not statically decidable and unexecuted at the base pin:
  PIC X RETURNING-target truncation, Data-wrapping of WS alphanumeric operands in
  primop lifting — LIMITATIONS.md:18 flags both as unknown; both are moot in the
  revised artifact because the datum leg is removed.
- The PROCEDURE-division forms after line 159 were never actually parsed by the gate
  (the route rejects at the first locked form); their legality rests on the grammar
  and precedent citations of check 6/7, not on a route pass — judged by sanction per
  the rubric's A3 rule.
- The acceptance status of CU-020/CU-107 (controller records) — noted as O-3 only.

## 6. Verdict

**REVISE** — one blocking fidelity repair (F-1) with its recording correction (F-2),
both localized to the datum leg; the subject choice, census legs, invariant
arithmetic, wrapped-name derivation, parameter convention, provenance block and parse
evidence are correct and idiomatic (CBL-01..30 respected throughout; distinct REJECT
reason literals; numbered policy steps; WS- conventions; honest net-relation sentence
outside the defective leg). A fresh revise lane applies F-1's exact correction and
rewrites the three F-2 passages.
