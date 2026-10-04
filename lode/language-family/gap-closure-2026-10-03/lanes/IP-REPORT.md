# IP-REPORT — lane I-P (pascard own-script identity + credential equality)

Worktree `cabol-ip-gap01`, branch `family/ip-gap01` (base `ac04a625e`, the
controller HEAD at W2 dispatch). Work order: `work-orders/WO-I-P.md`; laws:
`work-orders/COMMON-LAWS.md`.

## 1. Summary

Two sanctioned identity forms on the canonical route (PAS-17 shells 1/2),
spelled in the evidenced dotted `Context.*` family, lowered by the V-P lane's
pascard-side residual builder (`src/pascard/value_predicates.ml`, sealed
`private_modules`) through the `Canonical_v2.check_typed` / `compile_typed`
route dispatch:

- **`Context.OwnHash`** — a bytes operand: the running script's own
  credential payload, derived from the transaction context only (never a
  literal, never a label hash — the FAM-2 family law). Composes with the
  W1 value/token probes (PAS-22) in their party/symbol operand positions,
  which makes every pubkey-keyed probe own-keyed: outputs-at-own-script
  existence/sum probes, and the role-token mint/spend probes keyed by the
  own policy id.
- **`require Context.OwnHashIs(<operand>);`** — bytewise equality of the
  derived own credential payload against a declared credential (datum
  field, typed hex `const`, or quoted 56-hex literal).

Files touched (all inside the ACL):

- `src/pascard/surface_ast.{ml,mli}` — `Own_hash_ref` expr (the operand
  read) + `V2_own_hash_is` v2-requirement.
- `src/pascard/surface_bridge.ml` — token-walk parse of `<ctx>.OwnHash`
  (in `v2_atom`) and `<ctx>.OwnHashIs(<operand>)` (in `v2_requirement`,
  checked before the three-component context-path dispatch so any context
  binding spelling works, including `Context` itself).
- `src/pascard/surface_resolve.ml` — operand resolution: `Own_hash_ref`
  validated through `expect_context` in `expect_bytes_operand` and
  `expect_asset_bytes_operand` (role-token symbol slot); refused with a
  located message in `expect_digest_operand` (an identity is not a digest);
  `resolve_requirement` arm for `V2_own_hash_is`; script-record
  `resolve_expr` fallback arm (same posture as the R-P redeemer reads).
- `src/pascard/pascore.{ml,mli}` — `Bytes_own_hash of span` bytes operand +
  `V2_own_hash_is` typed predicate + semantic-equality arms.
- `src/pascard/value_predicates.ml` — `own_hash_term` prologue walk (the
  own credential decoded ONCE per program, like the datum prologue, and
  threaded through the `operands` record); `OwnHashIs` leg
  (`PEqualsByteString` own vs expected); scan/datum-needs/check integration;
  pretty name.
- `src/pascard/canonical_v2.ml` — `expr_text`, `requirement_text`,
  `v2_predicate_spans` arms (totals; the case-route recognizers keep their
  wildcards — my predicate under `case` never reaches them because the
  value-route placement scan refuses it first).
- `src/pascard/datum_bound_core.ml`, `v2_teaching_core.ml`,
  `v2_teaching.ml` — total matches (fail-closed refusals on the routes the
  family never reaches; same shape as the V-P arms).
- `test/pascard/test_scalar_pkh_const.ml` — two operand matches extended
  with the new `Bytes_own_hash` variant (same assertion strength — still
  `assert_failure` unless the program resolves to `Bytes_lit`).
- `test/pascard/test_ip_identity_predicates.ml` (new) + `test/pascard/dune`
  stanza — the value-level test suite.

No new module (no dune library change); `value_predicates` was already
sealed `private_modules`, so the installed CMI inventory shape is unchanged
(see §6.1 for the PC-03 digest consequence of the `.mli` type additions).

Commits on `family/ip-gap01`:

- `79673bdc7` gap-closure(ip): pascard own-script identity + credential equality
- `9d49dad9f` gap-closure(ip): value-level identity test suite (8 cases)

## 2. Semantics table

Own-identity derivation (both forms): ScriptContext = Constr 0 [TxInfo;
Redeemer; ScriptInfo] — field 2 is the ScriptInfo; the **Spending** arm
(Constr 1 [TxOutRef; Maybe Datum]) carries the script's own TxOutRef
(TxOutRef = Constr 0 [TxId bytes; Index int]); that reference is resolved
against TxInfo.inputs (field 0) — a TxInInfo (Constr 0 [TxOutRef; TxOut])
matches when BOTH the tx id (bytewise) and the index (integer) match; the
matched TxOut's Address (Constr 0 [Credential; …]) carries the credential:
only the **Script** variant (tag 1) can be the running script's own
identity — its field-0 bytes are the own script hash. The derivation runs
ONCE per program (a prologue, exactly like the datum prologue) and both
forms consume the decoded binder. Programs without own-hash operands keep
the previous lowering shape byte for byte.

| Form | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode (reject = ordinary reject; error = UPLC builtin, fail closed) |
|---|---|---|---|---|---|
| Own-credential read | `Context.OwnHash` (bytes operand) | — | 28-byte credential payload | prologue walk: ctx→ScriptInfo→Spending(1)→TxOutRef→(id,idx); `fix` loop over TxInfo.inputs; per TxInInfo: tag check, ref (bytes ∧ int) equality, on first match decode the TxOut's Address→Credential and require the Script tag; walk CONTINUES after a match (the value lane's cs-seen law) | unresolved own reference, a PubKey (tag 0) own credential, a credential tag outside 0/1, a second identically-keyed input, wrong ScriptContext/ScriptInfo/TxInInfo/TxOut/Address tags → **reject**; non-Constr / non-bytes / non-integer shapes → **error** (builtin) |
| Credential equality | `require Context.OwnHashIs(<expected>);` | expected: bytes operand (`Datum.<field>` / typed hex `const` / quoted 56-hex literal) | require guard (Bool) | `PEqualsByteString(own, expected)` → next leg, else reject | mismatch → **reject**; malformed own derivation as above; malformed expected datum field → **error**; undeclared datum field refuses at check time (PASC-P5-E023/E025, located) |
| Own-keyed value probes | `Context.OwnHash` as the party (existence/sum/lovelace probes) or symbol (mint/spend probes) of the five PAS-22 forms | as PAS-22 | require guards | the unchanged PAS-22 walks with the own binder as the party/symbol bytes | as PAS-22 (party matches either credential kind by raw bytes; absent assets = 0; duplicates reject at both map levels) |

Policy-visible posture:

- **Identity is context-derived only**: there is no own-hash literal, no
  label hash, no parameter fallback — the FAM-2 law is structural (the
  operand carries no bytes at all; it lowers to the context walk).
- **Fail-closed direction**: every malformed/mismatched shape rejects or
  errors; no path accepts on missing data.
- **Equality is bytewise on the credential payload** (WO §Design 3) —
  `PEqualsByteString`, not `PEqualsData`, so a PubKey payload equal to the
  expected bytes does NOT pass `OwnHashIs` (the PubKey own credential
  already rejected in the derivation).
- **Spending-only**: the identity family rides the value route, which
  refuses a non-Spending effective purpose located (PASC-P5-E013, the W1
  source-wins law) and ships the S-02 Spending purpose gate; the ScriptInfo
  Minting arm is deliberately not decoded (unreachable on this route).
- **Flat-body only**: `OwnHashIs` (and any own-keyed probe) under `case`
  refuses located (PASC-P5-E025), and mixing with legacy predicate legs
  (`SignedBy`…) refuses located at the legacy leg — the V-P lane's recorded
  composition posture (backend fragment seam, §6.2).
- **`OwnHash` slots**: signer/party/beneficiary (`expect_bytes_operand`)
  and asset symbol/token (`expect_asset_bytes_operand`). Refused in the
  Sha256 digest slot with a located message (PASC-P5-E005: "Ctx.OwnHash
  names the running script's own credential, not a Sha256 digest").
  Legacy-route predicates that take bytes operands (`SignedBy`) refuse the
  read on the teaching/canonical case routes (PASC-P5-E022 posture) and the
  value route refuses the mixing anyway.

## 3. Test evidence

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`, `direnv exec .`),
run in this worktree during this lane.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (full
  project), after each of the iteration steps and at the final tree.
- New suite `test/pascard/test_ip_identity_predicates` (8 cases, OUnit,
  sequential runner): **`Ran: 8 tests in: 0.48 seconds. OK`** —
  `DUNE_CACHE=enabled direnv exec . dune exec -j 1 test/pascard/test_ip_identity_predicates.exe`.
  Coverage: parse positivity across both canonical shells and all operand
  spellings (datum field, quoted 56-hex, typed const, own-keyed probes in
  all five PAS-22 forms, composite two-leg program, shell 2);
  `OwnHashIs` bytewise-equality semantics on concrete ScriptContext
  fixtures — datum/const/literal operands equal vs unequal, unresolved own
  reference (default `("in_tx", i)` inputs vs the ScriptInfo's
  `("c01tx", 0)`), tx-id mismatch, index mismatch, PubKey own credential,
  duplicate identically-keyed input; own-keyed probes —
  `OutputPaysLovelaceAtLeast(Context.OwnHash, n)` accept/reject/other-
  script, `OutputPaysAssetAtLeast(Context.OwnHash, Context.OwnHash, tn, n)`
  (own-policy role-token output), `MintsAssetAtLeast(Context.OwnHash, tn,
  n)` own-policy vs foreign-policy mint; the fail-closed matrix (Minting
  ScriptInfo, Address not Constr 0, credential tag 7); residual structure
  markers (`unConstrData`, `unBData`, `unIData`, `equalsByteString`) +
  `residual_mode = Residual` + source-map v3 present; located diagnostics
  (PASC-P5-E002 unknown context at `:8`, PASC-P5-E010 zero-arg and bare
  `Context.OwnHash` at `:8`, PASC-P5-E023 undeclared datum field at
  `8:35`, PASC-P5-E005 digest-slot refusal at `:8`, PASC-P5-E025 case
  placement at `:11` and legacy-mixing at `:8`); FC05 vault additivity.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 ./test/pascard --force`
  → 56 runners, 53 OK; the three failures are `flagship-envelope:5`,
  `threshold-v2:15` (both verified failing at the base commit, below) and
  `pascard-pc03-installed-api:0` (§6.1). The VP suite still runs 12/12 OK;
  the R-P suite 18/18 OK.
- **Base verification** (scratch worktree at `ac04a625e`, removed after):
  `flagship-envelope` and `threshold-v2` FAIL at base;
  `pascard-pc03-installed-api` PASSES at base (so its failure on my branch
  is the lane's CMI-digest consequence, not pre-existing — §6.1);
  `constant provenance`, `CPS producer seams` (11 errors),
  `test_blaster_theorem_keywords:2` all FAIL at base;
  `driver-d2` FAILS at base in isolation (4/50, different cases than my
  branch's run — flake signature).
- **Full-project gate**: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  --force` → exit 1, 289 `Ran:` lines. Every failing case attributed:
  pre-existing at base (`flagship-envelope:5`, `threshold-v2:15`,
  `constant provenance:6,7`, `CPS producer seams:*`,
  `test_blaster_theorem_keywords:2`), flaky on BOTH trees (`reg-c07-lexer-
  columns` — fails isolated at base `:16` once, passes isolated on my
  branch twice, failed inside the full run at `:15`;
  `driver-d2` — fails isolated at base 4/50 and on my branch 5/50 with
  different cases per run; `driver-d3:19,20,21` in the full run, but OK
  27/27 isolated on my branch), and the lane's own `pascard-pc03-installed-
  api:0` (§6.1). The IP suite is green in the full run and isolated.
- **Non-vacuity**: at the base commit,
  `dune exec pascard -- parse /tmp/ip_nonvacuity.pascard` (a program using
  `Context.OwnHashIs` + an own-keyed probe) refuses with
  `:8:28: error: [PASC-P5-E010] expected '.'`; the same source parses on
  my branch (`body: [require; require; accept]`). Previously-rejected
  programs stay rejected; the new forms are additional accepted surface.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (start of lane) and after (final tree) **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits (before → after, all unchanged, all exit 1 — the recorded
pre-lock baseline):

| Route | Diagnostic (after) |
|---|---|
| `cabol parse …cabol` | exit 1 (parse refusal, unchanged) |
| `pascard parse …pascard` | exit 1 — `:2:5 [PASC-E2001]` (unchanged) |
| `adabasic parse …abas` | exit 1 — `[ABAS-E2101]` (unchanged) |
| `karda check …karda` | exit 1 (syntax refusal, unchanged) |
| `cardalog check …clog` | exit 1 — `CLOG-LC2-E-PARSE` at `1:33` (unchanged) |

## 5. GAP-class retirement claim

Census `census-stage0.json` (stage 0):

- **`credential-identity-equality`** (pascard 78 bullets; TOTAL 391) —
  retired for the pascard half of the class's core shapes: a translation
  can now state "this output is at MY script" (`OutputPays*AtLeast` /
  `AssetPaidToAtLeast` with `party = Context.OwnHash`), "this mint is
  under MY policy" (`MintsAssetAtLeast(symbol = Context.OwnHash, …)`, the
  role-token guard), and "the running script's own credential equals the
  declared credential" (`Context.OwnHashIs(Datum.roleCredential)`). This
  unblocks the LIMITATIONS-bullet shapes "no own-script-hash read",
  "outputs-at-own-script policies", and "credential equality against a
  datum-declared credential" for W4/W7-class escrow/continuation/
  role-token rows. Remaining narrows (not claims): arbitrary
  context-credential comparisons beyond the own credential (e.g. an
  arbitrary output's credential vs a datum credential — no output-iterator
  on this surface, PAS-15(6)), and non-Spending purposes.
- **`role-token-multisig-auth`** (pascard 1 bullet; TOTAL 30) — narrowed:
  the own-policy role-token mint/spend guards are now expressible
  (`Context.OwnHash` in the symbol slot of `MintsAssetAtLeast` /
  `SpendsAssetAtLeast`, and as the party of the output probes). The
  multisig half of the class is untouched.
- **`script-parameterization`** — narrowed indirectly: datum-declared
  credentials can now be checked against the running script's identity
  (the census-approximation corner where a policy id was baked as a
  literal), but no new parameterization surface ships.

Net acceptance relation: strictly stronger than the previous surface
(which could not express any of these policies — the forms did not parse)
and exactly the WO-fixed semantics (§2); every malformed-data path fails
closed, so the new surface never accepts a transaction the old artifact
class would have rejected on shape grounds.

## 6. Uncertainties / findings

1. **`pascard-pc03-installed-api:0` fails on my branch and passes at the
   base commit — the controller must re-pin at merge.** The pin asserts
   the installed `Cabol_pascard__Lower` / `Cabol_pascard__Pascard` CMI
   digests; my lane's additive additions to `surface_ast.mli` /
   `pascore.mli` change the `Cabol_pascard__Pascard` facade digest (the
   `Lower` digest assert still passes — the failure fires at the Pascard
   assert, `test_pc03_installed_api.ml:199-203`). This is the same
   situation as R-P's merge: the controller re-pinned deliberately
   (`e09c16cdf gap-closure(w1): deliberate PC-03 re-pin for the merged
   pascard interfaces (R-P directive)`). The pin was NOT touched in this
   lane — re-pinning approved digests is controller-owned.
2. **Composition posture (inherited, not changed):** an `OwnHashIs` /
   own-keyed program cannot also carry legacy fragment legs (`SignedBy`,
   `Validity.*`, `ValuePaidToAtLeast`) — the value route refuses located
   (PASC-P5-E025) because the legacy legs lower through the closed
   `Cabol_backend.Residual_sc_fragment` and `src/backend` is outside this
   lane's ACL (the V-P lane's recorded finding). Consequence for the
   mission: the classic "continuing output at MY script with at least X
   lovelace" is expressible today only as
   `OutputPaysLovelaceAtLeast(Context.OwnHash, X)` (value route), not as
   `ValuePaidToAtLeast(Context.OwnHash, X)` (legacy route). The substrate
   unblock is the same fragment-from-term seam the V-P report names.
3. **Minting purpose not wired for identity.** The ScriptInfo Minting arm
   (`Constr 0 [CurrencySymbol]`) would hand back the own policy id
   directly, but the value route's PASC-P5-E013 source-wins gate refuses
   non-Spending programs (the W1 law — widening it would change the
   refusal behavior of existing forms, which additive-only forbids). A
   minting validator cannot yet state its own identity on this surface;
   recorded as a capability gap for a later lane (it needs the purpose
   gate widened lane-by-lane or a dedicated minting residual route).
4. **Menhir route (PAS-17 shells 3/4) not extended** — controller ruling
   from the V-P round 2 stands (route-landing Q-R scope): the script-record
   grammar does not accept the new spellings; corpus artifacts on shells
   3/4 keep rejecting them. My `resolve_expr` fallback arm keeps the
   script-record resolver total (same fail-closed posture as the R-P
   reads).
5. **`OwnHashIs(expected = Context.OwnHash)` self-equality is admitted**
   (the prologue decodes once; equality holds on any well-formed context).
   Harmless and consistent with the operand policy; not special-cased.
6. **Design alternative rejected:** dedicated zero-party spellings
   (`OutputPaysAssetAtLeastOwn(…)`) for the own-keyed probes. The operand
   composition was chosen instead — one new operand form × the five
   existing probes gives strictly more surface with no predicate-name
   duplication, and the WO's own bullet ("party-keyed forms of any
   predicate that already exists pubkey-keyed") reads as composition, not
   duplication. A dedicated bare "some output at my script" predicate
   (`OutputAtOwnScript()`) was also considered and omitted: the degenerate
   `OutputPaysLovelaceAtLeast(Context.OwnHash, 0)` covers it, and the
   idiomatic corpus policies bound an asset/lovelace amount anyway.
7. **Flaky suites documented, not fixed:** `reg-c07-lexer-columns`,
   `driver-d2`, `driver-d3` fail nondeterministically on BOTH my branch
   and the base commit with varying cases per run (evidence in §3); the
   VP-REPORT recorded the same classes at its base. Unrelated code,
   unrelated languages — not touched inside this lane.
8. **No golden corpus impact:** the value route has no `.uplc` golden
   corpus to extend (the route's tests are value-level + structural, per
   the VP lane's design); no Makefile golden target covers pascard
   residuals, so none was run. Programs without own-hash operands lower
   byte-for-byte as before (the own prologue is gated on an
   `OwnHash`-operand scan).

## 7. REGISTER PROPOSAL

Verbatim-ready amendments for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
PAS-11's DON'T is amended (the own-identity form leaves the unexercised
list); a new positive rule is inserted after PAS-22.

---

### PAS-11 (amended — DON'T clause)

**DON'T** — dossier §15's unexercised forms `Value.Singleton(AssetId(…),
1)`, `Context.Tx.Mint = Expected` value construction/comparison, or
invented helpers (`MintsToken(…)`, `mint_quantity(…)`). (`Context.
OwnPolicyId` was never a sanctioned spelling; the sanctioned own-identity
surface is PAS-23.)

### PAS-23 — Own-script identity and credential equality (sanctioned forms, exact spellings)

**DO** — read the running script's own credential as the `Context.OwnHash`
bytes operand, and state credential equality as a `require` guard
(PAS-07), one per line:

```pascard
  require Context.OwnHashIs(Datum.roleCredential);
  require Context.Tx.OutputPaysAssetAtLeast(Context.OwnHash, Context.OwnHash, Datum.tokenName, 1);
  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 2000000);
  require Context.Tx.MintsAssetAtLeast(Context.OwnHash, Datum.tokenName, 1);
```

`Context.OwnHash` derives the running script's own credential payload from
the transaction context ONLY — the spending ScriptInfo's TxOutRef resolved
against TxInfo inputs; the resolved output's address credential must be
the Script variant, and its payload bytes are the own script hash (never a
literal, never a label hash). `OwnHashIs(<operand>)` is bytewise equality
against a datum field, a typed hex `const`, or a quoted 56-hex literal
(PAS-08 operand law). `Context.OwnHash` composes into the PAS-22 probes as
the party (outputs-at-own-script) and the symbol (own-policy role tokens).
An unresolved own reference, a PubKey credential where the script
credential belongs, a second identically-keyed input, and every malformed
ledger shape reject fail-closed. The identity family is Spending-only
(PASC-P5-E013, as PAS-22) and flat-body only (PAS-07; under `case` it
refuses, PASC-P5-E025).

**DON'T** — no `Context.OwnPolicyId` or other invented identity spellings
(`OwnScriptHash`, `SelfCredential`); no own-hash literals or label hashes
(identity is context-derived, FAM-2); no `Context.OwnHash` in a Sha256
digest slot (the digest operand is the expected preimage hash, not an
identity); no loops or manual input scans to re-derive the credential
(PAS-15(6)); and do not mix `OwnHashIs`/own-keyed probes with legacy
predicate legs (`SignedBy`…) in one program — record the composition as a
capability gap (PAS-15) until the routes compose, exactly as PAS-22
prescribes.

---
