# I-C lane report — cabol own-script identity + credential equality

Worktree `cabol-ic-gap01`, branch `family/ic-gap01`, branch point
`ac04a625e` (the W2 dispatch HEAD). Work order: `work-orders/WO-I-C.md`;
laws: `work-orders/COMMON-LAWS.md`. Reviewer: expected independent
GLM-5.3 review of this diff.

## 1. Summary

Closed the cabol half of the **credential/identity/equality** census
class by extending the CALL catalogue (CBL-25/LD-C4 style, lowercase
hyphenated, domain-prefixed) with five own-identity forms. Identity is
derived from the transaction context only — never a literal, never a
label hash (FAM-2) — by reusing the V3 preamble's own-identity pieces
(`CURRENT-SPENDING-UTXO`, `CURRENT-POLICY-ID`, `CURRENT-STAKE-CRED`)
and the `cached_script_credential`/`construct_script_credential`
machinery.

Files touched (additive only; 1,273 insertions, 0 deletions):

- `src/cps/transform_v3_helpers.ml` — new I-C section:
  `own_spending_credential_lookup` (unbounded spent-input scan),
  `own_script_credential_lookup`, `script_credential_hash_payload`
  (tag gate), `own_script_hash_data_lookup`, `own_script_hash_bytes_lookup`,
  `script_credentials_equal_lookup`; `.mli` signatures appended.
- `src/cps/transform.ml` — five new CALL builders + dispatch rows;
  `ic_require_own_identity_purpose` located-reject gate. No parser
  change was needed (CALL grammar is target-generic).
- `test/test_call_cps.ml` (+725), `test/test_call_statement.ml` (+69),
  `test/test_features.ml` (+110) — value-level tests, backend compile
  gates, located diagnostics. No existing test weakened.

Commits:

- `9d462508c` gap-closure(I-C): own-script identity CALL forms —
  credential/hash reads, credential equality, own-script-keyed output
  probes
- `6317a3297` gap-closure(I-C): value-level tests for the own-script
  identity CALL forms
- (this commit) the lane report

## 2. Semantics table

| Surface spelling | Arguments | RETURNING type | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `CALL "own-script-credential" RETURNING cred.` | none | Credential Data (`Constr 0 [B pkh]` / `Constr 1 [B script-hash]`), registered Data-bound | Spending: unbounded fix-scan of `txInfo.inputs` matching field-0 TxOutRef against the preamble-bound `CURRENT-SPENDING-UTXO` via `EqualsData`, yielding the resolved output's address field-0 payment credential; Minting: rebuilds `Constr 1 [B CURRENT-POLICY-ID]`; Rewarding: rebinds `CURRENT-STAKE-CRED`. | Spending input absent from `txInfo.inputs` → fail-closed `TError` "I-C: the spending input is not among txInfo.inputs (fail-closed)"; malformed TxInInfo/TxOut/Address shapes fault `UnConstrData`/`HeadList` at the machine (fail-closed). |
| `CALL "own-script-hash" RETURNING hash.` | none | raw bytestring (payload unwrapped via `UnBData`; compares against `PIC X(n)` fields with bytestring equality) | own credential (per-purpose as above) → `UnConstrData` → tag must equal 1 (ScriptCredential) → `HeadList` payload → `UnBData`; Minting yields the currency-symbol payload of `CURRENT-POLICY-ID`. | Tag 0 (pubkey) own credential → fail-closed `TError` "I-C: the running validator's own credential is not a ScriptCredential (fail-closed)"; malformed shapes fault the machine. |
| `CALL "script-credential-equals" USING declared context RETURNING flag.` | two Credential Data operands (e.g. datum-declared `USAGE DATA` role credential, `own-script-credential` result) | Integer 1/0 (COBOL flag convention) | `UnConstrData` both sides → `PEq` on the tags (pubkey ≠ script credential even at equal payload) → `UnBData` both payloads → one `EqualsByteString`. | Tag mismatch → 0; non-bytestring payload or malformed constr faults the machine — fail-closed. |
| `CALL "count-tx-outputs-at-own-script" RETURNING n.` | none | Integer count | `own_script_hash_data_lookup` feeds the existing `count_outputs_at_script_lookup` (bounded OUTPUTS specialization when the LINKAGE declares `OUTPUTS OCCURS n`; else the unbounded fix walker), comparing each output's payment credential payload against the own hash. | No own credential for the purpose → compile-time located reject; per-output malformed credential shapes fault the machine (same contract as `count-tx-outputs-at-script`). |
| `CALL "value-paid-to-own-script" USING policy name RETURNING amount.` | policy, name (Data ByteString operands) | Integer amount (lovelace/token quantity) | own hash feeds the existing `sum_output_value_at_script_lookup`: unbounded fix walker over `txInfo.outputs`, `ScriptCredential`-tagged outputs whose payload matches the own hash, aggregating the `(policy, name)` amount via the standard value-map lookup. | Same purpose gate; missing keys aggregate 0 (same contract as `value-paid-to-pubkey`/`sum-output-value-at-script`). |

**Purpose gate (all five forms).** ScriptInfo carries the running
script's own credential only for SPENDING, MINTING and REWARDING. On
CERTIFYING, VOTING or PROPOSING every I-C form is a compile-time
reject with a located diagnostic, e.g.
`own-script-credential requires a purpose whose ScriptInfo carries the
running script's own credential (SPENDING, MINTING or REWARDING);
CERTIFYING ScriptInfo carries no own credential` at the statement's
`file:line:col`. Arity misuse is likewise a located reject
(§3, `test_ic_located_diagnostics`).

## 3. Test evidence

Serialized per the host-load law (`DUNE_CACHE=enabled … -j 1`).

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `dune exec test/test_call_cps.exe` → `Ran: 153 tests … OK`
  (12 new I-C tests). Highlights:
  - Spending own-script-credential: unbounded spent-input fix walker
    kept, `PEqualsData` TxOutRef match against `CURRENT-SPENDING-UTXO`,
    the fail-closed `TError` asserted verbatim, result Data-bound
    (`Transform_utils.is_data_bound`).
  - RETURNING bindings pinned **by delta over a no-CALL control**
    (the working-storage initializer is the baseline): each CALL adds
    exactly one binding of its RETURNING name (`ic_count_bindings`
    counts `TLet` bindings and `TLetCont` params).
  - Minting: `PConstrData` ScriptCredential reconstruction over
    `CURRENT-POLICY-ID`; `PUnBData` raw-bytestring hash unwrap.
  - Rewarding: `ic_count_var_use "CURRENT-STAKE-CRED" >= 2` plus the
    ScriptCredential tag gate `TError`.
  - `script-credential-equals`: exactly one `PEqualsByteString`,
    tag `PEq`, both payloads `PUnBData`-validated, driven through a
    datum-declared `15 ROLE-CREDENTIAL USAGE DATA.` field
    (`ROLE-CREDENTIAL OF SPEND-DATUM`, CBL-12 qualified access).
  - `count-tx-outputs-at-own-script` (bounded outputs): exactly one
    fix walker total (the identity derivation; the census stays
    bounded), `PConstrData` credential construction,
    spent-ref + credential `PEqualsData`.
  - `value-paid-to-own-script` (unbounded): `fix >= 2` (identity
    derivation + outputs walker), `PUnMapData`, `PAdd`.
  - Full-backend compile gates (V-C `vc_expect_compiles` shape,
    parse → CPS → UPLC well-formedness) for the Spending, Minting and
    Rewarding surfaces, plus a manual CLI smoke compile of all five
    forms in both bounded and unbounded configurations (exit 0,
    `.uplc` written).
  - `test_ic_located_diagnostics`: exact `file:line:col` (raw
    0-based `col_start` pinned, V-C F4 convention) for five arity
    shapes and four unsupported-purpose shapes.
- `dune exec test/test_call_statement.exe` → `Ran: 5 tests … OK`
  (new `test_call_ic_identity_spellings`: targets, USING arities,
  RETURNING targets).
- `dune exec test/test_features.exe` → `Ran: 20 tests … OK`
  (new: whole identity surface incl. IF/REJECT policy wiring compiles
  through codegen; CERTIFYING purpose reject asserted as `Located`
  naming the purpose at `16:8`).
- Full suite `DUNE_CACHE=enabled direnv exec . dune test -j 1` →
  FAILED, but **exactly the controller's recorded
  `base-test-failures.txt` signatures and no new ones**:
  `constant provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`. See §6.
- `direnv exec . make test-golden-uplc` → FAILED: `test/golden/
  always_accept.uplc` drift — **byte-identical drift at the branch
  base** `ac04a625e` (hunk `@@ -11,24 +11,25 @@`,
  `v3_shape_tag_equal_58_1190`; only tmp paths/mtimes differ between
  the base and HEAD failure outputs). Pre-existing stale golden, not
  a lane regression. Not regenerated (`test/golden/` is outside the
  lane ACL).
- `direnv exec . make compile-examples` → FAILED pre-existing:
  160 ✗ at lane HEAD vs 252 ✗ at the base checkout; the failure-set
  diff shows **zero files failing at HEAD that pass at base**.
  Both gates are red at the campaign base; recorded, not "fixed".

No new golden `.uplc` files were added for the new forms:
`test/golden/` is outside the I-C ACL (§6, admitted limitation).

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before and after, **byte-identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits — before and after, all `exit=1` with unchanged
diagnostics (cabol: `[CABOL-SYNTAX-ERROR] …:10:36`,
`Error: Unknown keyword '0'`, matching HARNESS.md / the register's A6
caveat; pascard `PASC-E2001` at 2:5; adabasic `ABAS-E2101` at 2:1;
karda syntax error at 1:1; cardalog `CLOG-LC2-E-PARSE` at 1:33):

```
cabol    -- parse  … .cabol   exit=1   (before & after)
pascard  -- parse  … .pascard exit=1   (before & after)
adabasic -- parse  … .abas    exit=1   (before & after)
karda    -- check  … .karda   exit=1   (before & after)
cardalog -- check  … .clog    exit=1   (before & after)
```

Additive-only cross-check: all eight canonical `FC00–FC07
ref.cabol` files still parse exit 0 after the change.

## 5. GAP-class retirement claim

- Census class `credential-identity-equality`
  (`census-stage0.json`: cabol 118 / TOTAL 391) — **narrows**, does
  not retire: the *self-identity* sub-corner (GAP-ANALYSIS-2026-10-02
  §2 cross-cutting gap 3) is closed for cabol. A contract can now
  state "my own script credential/hash" from the transaction context
  and compare it bytewise against a datum-declared credential, so the
  census-approximation corners that selected a *different* literal
  (deployed `SELECT … ASSIGN TO SCRIPT-HASH "…"`) or recorded the
  identity leg as a placeholder no longer need to.
- Unblocked LIMITATIONS-bullet shape: the "own identity / role-token"
  gap records — value reads on outputs *at own script*
  ("continuing output at MY script", "is this output at MY script"
  payment-credential policies) and role-token equality against a
  datum-declared credential — can now be expressed with
  `count-tx-outputs-at-own-script` / `value-paid-to-own-script` /
  `script-credential-equals` instead of being written into
  `LIMITATIONS.md` under CBL-26 with a CBL-25 citation.
- Not addressed by this lane (still gaps): signature/authority
  identity beyond `VALIDATE SIGNATURE`, stake-credential derivation
  for CERTIFYING/VOTING/PROPOSING purposes (compile-time rejected
  here by design — ScriptInfo carries no own credential for them),
  and identity of *other* scripts (reference-script introspection).

## 6. Uncertainties / findings

1. **Pre-existing full-suite failures (not touched).** The five
   failing executables in my serialized `dune test -j 1` match the
   controller's own `base-test-failures.txt` record
   (`constant provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
   `flagship-envelope:5`, `test_blaster_theorem_keywords:2`,
   `threshold-v2:15`); I additionally re-demonstrated each failing
   signature on a clean checkout of the branch base `ac04a625e`
   (throwaway worktree `/tmp/ic_gap01_base_check`, since removed).
   The fresh base checkout also failed `threshold-v2:16/17/18`
   (CLI-invocation cases that pass in a built worktree) — a
   fresh-checkout environment artifact, not recorded as a base
   signature by the controller either.
2. **`test/golden/always_accept.uplc` is stale at the branch base.**
   `make test-golden-uplc` fails identically at `ac04a625e` and at my
   HEAD (same hunks). Someone merged a compiler-output change without
   `make update-golden-uplc`. Regeneration is outside my ACL —
   controller action needed.
3. **`make compile-examples` is red at the campaign base** (160 ✗ at
   HEAD, 252 ✗ at the fresh base checkout; zero HEAD-only failures —
   the lane added none). Mostly `examples/corpus-idiomatic/` CU cells
   (expected: the campaign corpus is pre-route) plus 6 midnight
   examples.
4. **No golden `.uplc` added for the new forms** (COMMON-LAWS
   "if your language has an existing golden corpus, add goldens"):
   `test/golden/` is not in the WO-I-C ACL, and hand-editing is
   forbidden. Value-level evidence is carried by the CPS-term
   assertions + full-backend compile gates + CLI smoke compiles
   instead. If the reviewer wants goldens, the controller can
   regenerate for the two smoke programs (bounded + unbounded SPENDING
   identity surfaces) after merging.
5. **Design note — identity re-derivation.** `own-script-hash` /
   own-keyed probes inline the identity derivation at each use site
   (one unbounded input scan per call for SPENDING; a var reference
   for MINTING). Repeated identity reads in one contract duplicate the
   scan; a `script_credential`-style cache (à la
   `ctx.script_credential_caches`) is the obvious follow-up
   optimization if code size matters, deliberately not built here to
   keep the slice minimal and semantics transparent.
6. **Target scope.** The I-C forms assume the V3 preamble (they read
   `CURRENT-SPENDING-UTXO` / `CURRENT-POLICY-ID` /
   `CURRENT-STAKE-CRED`), exactly like the existing V3 probe catalogue
   (`count-tx-outputs-at-script` et al.); no COMPILER-TARGET check was
   added, so misuse on `MIDNIGHT-ZKIR-V1` fails backend
   well-formedness the same way the existing probes do.
7. **Equality is tag-sensitive bytewise payload comparison** (WO
   constraint 3): `script-credential-equals` compares tags for
   equality and payloads via `UnBData`+`EqualsByteString`, so a
   PubKeyHash and a ScriptCredential never compare equal even at
   equal bytes, and non-bytestring payloads fault the machine
   (fail-closed) rather than comparing.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`corpus-translation-2026-09-17/sections/cabol.md` (numbering continues
after CBL-30; CBL-25/CBL-26 amendments included).

---

**CBL-25 (amendment — replace the CALL-catalogue bullet and the
identity gap):** In the CBL-25 list, the bullet

> Parameterized subroutines — `PERFORM <paragraph>` passes nothing;
> `CALL` invokes only the documented builtin spellings (LD-C4), e.g.
> FC06:48 … There is no user-defined FUNCTION/PROCEDURE definition …

now reads "`CALL` invokes only the documented builtin spellings
(LD-C4) **as amended by CBL-51**", and the final bullet

> Whole-record structural equality and arbitrary Data introspection
> beyond the shipped intrinsic catalogue and documented `CALL`
> spellings — treat as a gap, not a place to improvise.

gains the exception "**except own-script identity, which CBL-51
sanctions** (an artifact must still never invent its own script hash
as a literal — FAM-2)."

**CBL-26 (amendment):** After "… citing the CBL-25 bullet." insert:
"*Exception:* an own-identity leg (the contract's own script
credential/hash, role-token equality, outputs-at-own-script probes) is
no longer a CBL-26 gap — CBL-51 expresses it on the surface. Record a
CBL-26 gap for identity legs only where the running purpose carries no
own credential (CERTIFYING/VOTING/PROPOSING, where the I-C forms are
compile-time rejects) or where *another* party's script identity is
needed."

**CBL-51 — Own-script identity comes from the context, never a
literal.** State the running validator's own credential/hash with the
five I-C CALL forms; never `SELECT`-deploy or hardcode the contract's
own script hash to approximate it (FAM-2: the compiler never hashes a
label to invent an identity).

- DO (role-token: "is this output/datum credential MINE?"):

```
       CALL "own-script-credential" RETURNING WS-OWN-CRED.
       CALL "script-credential-equals"
            USING ROLE-CREDENTIAL OF ROLE-DATUM WS-OWN-CRED
            RETURNING WS-IS-MINE.
       IF WS-IS-MINE IS NOT EQUAL TO 1
          REJECT BECAUSE "credential is not this script's".
```

- DO (continuing-output / value-at-own-script probes; SPENDING):

```
       CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
       IF WS-CONTINUE-COUNT IS NOT EQUAL TO 1
          REJECT BECAUSE "no single continuing output at own script".
       CALL "value-paid-to-own-script"
            USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
            RETURNING WS-PAID.
```

- DON'T: `SELECT OWN-SCRIPT ASSIGN TO SCRIPT-HASH "ab…"` used as
  "my hash" (a deployment literal, not context identity — the exact
  approximation CBL-51 retires); comparing hashes with
  `FUNCTION` string equality before validating the credential tag;
  or any of the five forms under CERTIFYING/VOTING/PROPOSING (compile
  reject: ScriptInfo carries no own credential for those purposes).

---

*Checks run for this section (2026-10-04, branch `family/ic-gap01`):*
`dune build -j 1` exit 0; `test_call_cps.exe` 153/153 OK (12 new);
`test_call_statement.exe` 5/5 OK (1 new); `test_features.exe` 20/20 OK
(2 new); full `dune test -j 1` = the recorded base-failure set only;
`make test-golden-uplc`/`make compile-examples` red at base, zero
lane-added failures; LOCK sha256 + five route exits byte-identical
before/after; FC00–FC07 parse exit 0 ×8.
