# Lane MA report — adabasic minting boundary (WO-R3-MA)

RESIDUAL-CLOSURE-2026-10-05, stage R3 wave 1 (the minting purpose).
Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-res01`, branch
`family/ma-res01`, branch point = the controller HEAD at dispatch
`b23ed9314` (>= the R2-exit `5fde2b05d`; includes this work order).
Worker: GLM-5.3-Flash implementation lane per the campaign's provider
directives. Independent GLM-5.3 review expected per COMMON-LAWS. All
commands below were executed in this worktree during this lane.

## Summary

**Mission SHIPPED — all three mission items terminal, none recorded-gap.**

1. **`MINTING CONTEXT Ctx` is sanctioned surface** (mirroring
   `SPENDING CONTEXT`/`REWARDING CONTEXT`): the purpose line parses
   (`syntax_parser.ml`, `purpose_context_purpose` now maps `"MINTING"` →
   `Syntax_ast.Minting`), fixes both the purpose and the context name, and
   the ABA-20 "never write `MINTING CONTEXT …` by analogy (ABAS-E2280)"
   DON'T is superseded by this sanction. CERTIFYING/VOTING/PROPOSING keep
   the E2280 refusal; the diagnostics name all three sanctioned spellings.
2. **The minting policy leg is shipped**: three own-policy mint-view legs
   in REQUIRE position over `WITH PAYLOAD AS <record>` —
   `MINTS_OWN_ASSET_AT_LEAST(TokenName, Bound)`,
   `MINTS_OWN_ASSET_PRESENT(TokenName)`,
   `MINTS_OWN_ASSETS_EXACTLY(Count)` — lowered end-to-end by the new
   `src/adabasic/basic_minting_residual.ml` through the real compiler
   (checked Core → CPS → UPLC + `.uplc.map`; CLI `compile` exit 0,
   31,258 bytes for the single-leg exemplar). Identity is FAM-2-clean:
   the running policy's own id is ScriptInfo's Minting payload
   (Constr 0 `[CurrencySymbol]`) read from the transaction context only —
   the legs carry **no policy operand**, and no policy/token literal
   spelling exists.
3. **The minting-context DIM is refused located — recorded, expected
   posture confirmed** (WO mission item 3): the R2-AD datum-module pass
   (`basic_datum_module.ml:421-432`) sanctions the initialized DIM only
   under `validator.purpose = Spending`; under a MINTING CONTEXT line the
   DIM keeps the located `ABAS-E2279` gate (`basic_check.ml:794`, message
   names the SPENDING-only sanctioned form). Tested at
   `test_datum_dim_refused_under_minting` (line-pinned). Datum is a
   spending concept; the register does not name a minting DIM, so nothing
   was sanctioned.

**Wrong-purpose law (fail-closed, located at runtime by the S-02 gate):**
the Minting purpose gate (`Cabol_backend.Purpose_gate`, `guard_shape
Minting = (tag 0, arity 1)`) dominates the body — a SPENDING program under
a MINTING context line rejects before any policy leg runs, and vice versa
a minting ScriptInfo under any other purpose's validator rejects. Malformed
ScriptInfo (wrong tag, wrong arity, non-bytestring CurrencySymbol) rejects
with named messages. All tested at the CEK level on concrete V3 fixtures.

## Per-item verdict

| Item | Verdict | Evidence |
|---|---|---|
| MINTING CONTEXT purpose line | shipped | parse-positive + format round-trip tests; CERTIFYING/VOTING still E2280 (line/column-pinned) |
| Policy leg over the minted value | shipped | 3 legs × CEK accept/reject matrices (15-test suite, all green) |
| Identity from context only (FAM-2) | upheld | foreign-policy mint does not count (tested); no policy operand exists on any leg; token names carry no literal (E2256) |
| Wrong ScriptInfo shape rejects located | shipped | spending-under-minting, tag 7, arity-2, non-bytes CurrencySymbol — all reject (tested) |
| Minting-context DIM | recorded (correct refusal, pre-existing gate) | ABAS-E2279 at the DIM, message names the SPENDING form (tested, line 6 pinned) |
| Coverage rows | none owned this wave | dispositions file N/A per WO; no corpus artifact touched |

## Design decisions the reviewer should check

- **Claiming is shape-narrow, unlike lane X-R.** The rewarding boundary
  owns *every* REWARDING CONTEXT validator; the minting boundary claims a
  `MINTING CONTEXT` validator **only** when its body is exactly
  `WITH PAYLOAD AS <record>` over `MINTS_OWN_*` REQUIRE legs then ACCEPT
  (`basic_minting_residual.try_compile`). Reason: `VALIDATOR … MINTING` +
  `CONTEXT` prefix programs predate this lane (the pre-lock header form),
  and GEN-10 pins shapes on them — empty CONTEXT minting ACCEPT must stay
  ABAS-E2402 and CONTEXT minting over the enrolled legs must keep its
  route (`test_gen10_context_purpose.ml`). Both are guarded in my suite
  (`test_gen10_context_mint_unchanged`,
  `test_empty_minting_accept_stays_e2402`). A WITH-PAYLOAD minting body
  that states no mint legs (or a mixed leg) refuses located
  `ABAS-MA-CORE` — never a silent accept (an empty-legs payload body was
  an early silent-accept bug, caught by my own test and fixed: a legless
  decode would have accepted on a proven shape with no stated policy).
- **The at-least leg reuses `Basic_value_residual.value_lookup`
  verbatim** (the supply is the lane V-A record type, shared by alias) —
  one source of truth for the mint-value walk (outer policy walk bounded
  at 64 = `Basic_value_residual.max_policies`, inner token walk unbounded
  mirroring the enrolled Value walk; absent asset counts as quantity 0).
- **The count leg is two self-contained passes** with every continuation
  bound lexically before either walk runs: (A) a bounded policy-entry scan
  carrying `(matched, seen)` — a second entry for the own policy is a
  malformed Value and rejects (the GEN-5 precedent); (B) an unbounded
  nonzero-token count of the found entry's map, delivering to the
  equality handler. The first design passed a continuation as a fix
  parameter; `cps_validator.free_conts` has no lambda-binder case, so
  continuation-valued arguments are outside the checker's model — the
  rewrite is the value_lookup shape (deliver by jumping to a lexically
  bound continuation).
- **Presence is strictly positive.** A zero entry and a negative (burn)
  entry are well-formed "no"s (`MINTS_OWN_ASSET_PRESENT`); the at-least
  leg reads the quantity as-is (a burn makes `>=` harder, never
  fail-open).
- **Equality count needs no non-negative guard** (unlike the `>=` bound):
  a negative count target is trivially false and fails closed by itself;
  negative *literals* are refused at check (ABAS-E2261).

## Semantics table (the new forms)

| Form | Accepts iff | Fails closed on |
|---|---|---|
| `MINTS_OWN_ASSET_AT_LEAST(name, bound)` | quantity of (ScriptInfo CurrencySymbol, name) in TxInfo.mint >= bound; absent = 0 | malformed Value map, non-integer quantity (machine fault), negative field bound (runtime guard) |
| `MINTS_OWN_ASSET_PRESENT(name)` | same quantity strictly > 0 | zero entry, burn entry, absent, malformed shapes |
| `MINTS_OWN_ASSETS_EXACTLY(count)` | number of distinct nonzero-quantity token names under the own policy = count exactly | second own-policy entry (malformed Value), malformed quantity/key, absent policy at count > 0 |
| `MINTING CONTEXT Ctx` (line) | — | CERTIFYING/VOTING/PROPOSING CONTEXT (ABAS-E2280, located at the purpose token) |
| `WITH PAYLOAD AS <record>` under the line | Constr 0 redeemer, exact declared field count, fields typed as declared | missing/malformed payload, wrong field count, unsupported field type (ABAS-MA-CORE at plan time) |
| `DIM x AS T = Ctx.Datum` under the line | never (SPENDING-only) | ABAS-E2279 at the DIM, located |

Error codes assigned (next free after the datum-module pass's ABAS-E2289,
checked against `src/adabasic` before assignment): arity
`ABAS-E2290`/`ABAS-E2291`/`ABAS-E2292`; operand types reuse the register
rows the laws mirror — name `ABAS-E2256`, bound/count `ABAS-E2257`,
negative literal `ABAS-E2261`. Route refusals: `ABAS-MA-CORE` (located at
the validator span).

## Test evidence (real tails)

`test/adabasic/test_ma_minting.ml` — 15 tests, value-level through
`Canonical.compile_source` → reference CEK on concrete V3 ScriptContext
fixtures (`Sc.to_script_context_data`, ScriptContext Constr 0 [TxInfo;
Redeemer; ScriptInfo], ScriptInfo patched per purpose, TxInfo field 4 =
the mint Value):

```
$ DUNE_CACHE=enabled direnv exec . ./_build/default/test/adabasic/test_ma_minting.exe
Ran: 15 tests in: 0.17 seconds.
OK
```

Accept/reject sides driven per leg (selection): at-least met (qty 100 ≥
payload 5) accepts; qty 3 < 4 rejects; a foreign-policy mint of the same
token rejects (identity is the ScriptInfo policy); absent at bound 0
accepts and at bound 1 rejects; a negative payload-field bound rejects
(the runtime guard); literal bounds 0/5 behave per the `>=` law. Presence:
positive accepts; zero, burn (−2), absent, and foreign-policy mints
reject. Count: one nonzero token = 1 accepts (quantity 100 still counts
once); zero-quantity entries excluded; two tokens = 2 accepts and = 1
rejects; foreign-policy tokens excluded; payload-field count targets
(1 ✓, 2 vs 1 ✗, negative target ✗); absent policy at target 0 accepts and
at 1 rejects; a duplicate own-policy entry rejects; a non-integer
quantity and a non-bytestring policy key reject.

Wrong purpose: `spending_script_info` under the minting validator,
ScriptInfo tag 7, arity-2 MintingScript, and a non-bytestring
CurrencySymbol all reject; non-constr and wrong-arity payloads fail
closed.

Located diagnostics (exact 1-based positions through the compile route):
`ABAS-E2290/91/92` arity errors at the call (line 10, column 17);
`ABAS-E2256` at the name operand (column 42/41), `ABAS-E2257` at the bound
operand (column 53), `ABAS-E2261` at negative literals; CERTIFYING/VOTING
CONTEXT `ABAS-E2280` at line 7 column 5; the dangling purpose line
`ABAS-E2101` naming all three sanctioned spellings; `ABAS-MA-CORE` route
refusals at the validator span; the DIM-under-minting `ABAS-E2279` at
line 6 naming the SPENDING-only form.

Additive-only guards (all green): GEN-10 CONTEXT minting
(`TRANSACTION_MINTS_EXACTLY_ONE` behind `WITH Ctx.SCRIPT AS MINTING`)
keeps its exact route and semantics; empty CONTEXT minting ACCEPT and
empty structural minting ACCEPT stay `ABAS-E2402`; `WITH PAYLOAD` under
SPENDING keeps the pre-lane `ABAS-E-NARROW` refusal; format round-trip
re-parses with purpose Minting and context `Ctx`.

Sibling suites: `test_xr_rewarding` (its MINTING pin moved to
CERTIFYING — see Disclosures), `test_qr_route_landing` (same pin move),
`test_gen10_context_purpose`, `test_gen5_nested_mint`,
`test_gen7_purposes`, and the whole `test/adabasic/` directory run OK;
`test_adabasic_installed_api` shows exactly the 3 INHERITED failures
(`:0,:1,:8` — the stale `syntax_ast.mli` digest pin recorded in
`base-test-failures.txt`; my `basic_core.mli` re-pin asserts clean).

## §3 Gates (all executed in this worktree)

**Fixture pins — before and after, byte-identical:**

```
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```
(the `.abas` pin matches the register's `964b9604…`; identical before and
after the lane.)

**Five locked-fixture routes — before and after, all exit 0:**

```
cabol parse exit: 0          pascard parse exit: 0
adabasic parse exit: 0       karda check exit: 0
cardalog check exit: 0
```

**Route sweep (`python3 scripts/test/family/route_sweep.py --langs
adabasic`):**

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  adabasic  HOLD 154  IMPROVE   0  REGRESS   0
```
154 rows hold; 0 REGRESS — the lane fails nothing.

**Failure-set gate** (`DUNE_CACHE=enabled direnv exec . dune build -j 1`
exit 0; `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`, FINAL
capture at HEAD `ff16143ce`): **exactly the 17 base signatures, 0 NEW** —
`a4g-fc05-residual:12`, `adabasic-installed-api:{0,1,8}`,
`constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
`flagship-envelope:5`, `lsp_compile_helper:5`,
`pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
`threshold-v2:15`. No QR-A signature, no reg-c07 signature in the final
capture. Two additional signatures appeared in the FIRST capture (before
the QR pin fix) and both are resolved/recorded:

1. `QR-A route landing (locked FC01 surface):6:purpose line is SPENDING
   only` — **caused by this wave's sanction, not a regression**: the QR
   suite pinned the pre-wave law that refused `MINTING CONTEXT`
   (ABAS-E2280). The pin moved to CERTIFYING (same code/line/column law)
   in commit `ff16143ce`; the suite runs OK and the final capture carries
   no such signature.
2. `reg-c07-lexer-columns:16` ("preprocessed PARSE-004 points at typo
   token", a CABOL lexer test — no adabasic surface involved) — **flake,
   discriminated by rerun**: 2 FAIL then 5 consecutive OK across seven
   runs of the same binary with no rebuild
   (`DUNE_CACHE=enabled direnv exec .
   ./_build/default/test/reg_C07_lexer_columns.exe`); it did not recur in
   the final full-suite capture. Recorded here per the one-rerun law.

## Disclosures / uncertainties

1. **Two pre-existing test pins asserted the law this wave supersedes**
   (`test_xr_rewarding.ml` "MINTING CONTEXT: ABAS-E2280" and
   `test_qr_route_landing.ml` "purpose line is SPENDING only"). Both were
   updated to pin the new law (the refused-purpose word moves to
   CERTIFYING with identical code/line/column assertions; VOTING stays).
   This is a sanctioned law change per WO-R3-MA mission item 1, not a
   weakened assertion — the refusal law they pin still holds for the
   three remaining purposes, and the minting side is now positively
   tested in `test_ma_minting`.
2. **`basic_core.mli` digest re-pinned** in
   `test_adabasic_installed_api.ml` (three additive constructors),
   mirroring the lane X-R precedent ("digest re-pinned. Additive only").
   The INHERITED stale `syntax_ast.mli` failures are untouched (not my
   row — controller-booked per the base record's provenance note).
3. **Unmatched minting-context shapes keep ABAS-E2402** (not a sharper
   MA-CORE refusal) because post-parse there is no way to distinguish the
   new purpose line from the pre-lock `VALIDATOR … MINTING` +
   `CONTEXT Ctx AS SCRIPTCONTEXT` header — and GEN-10 pins the
   empty-ACCEPT E2402 law on the latter. The sharper refusal is reserved
   for the WITH-PAYLOAD body shapes only this lane can create.
4. The `compile` CLI route emits `BE-UPLC-STRUCT-W` warnings for minting
   programs whose legs do not read every payload field (e.g. a literal
   count target never reads the payload) — warnings only, exit 0, same
   warning class the rewarding route emits; no behavioral difference.
5. The count leg's inner token walk is unbounded (mirroring
   `value_lookup`'s inner leg and the enrolled Value walk); the outer
   policy walk is bounded at 64 with an overflow error, matching the
   lane V-A enrolled profile.

## Commits (this branch)

- `2ad0728c5` — the minting boundary: purpose line + three legs +
  Basic_minting_residual + check/parse machinery + digest re-pin
- `fedd74626` — test_ma_minting (value-level suite) + XR pin move + A3A
  shape extension
- `ff16143ce` — QR route-landing purpose-line pin move (gate fix)

## REGISTER PROPOSAL

Verbatim-ready for `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register and final numbers; drafted as ABA-31 — next
free after ABA-30; same-stage siblings may race, renumber as needed).

**Amendment to the ABA-20 table row** (the non-spending-purposes row as
amended by ABA-28 — replace the row):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **REWARDING is sanctioned (lane X-R, ABA-28) and MINTING is sanctioned as of residual-closure R3 lane MA (2026-10-08, ABA-31): `MINTING CONTEXT Ctx` is the minting boundary**; CERTIFYING/VOTING/PROPOSING CONTEXT remain ABAS-E2280 rejections — record those three as purpose gaps; never write them by analogy | Spell rewarding per ABA-28 and minting per ABA-31; record the other three as gaps |

**New rule:**

**ABA-31 — The minting boundary: `MINTING CONTEXT Ctx`, the payload
record, and the three own-policy mint legs.** A validator serving the
MINTING script purpose opens with the purpose line `MINTING CONTEXT Ctx`
(the canonical purpose-constrained context line, mirroring
`SPENDING CONTEXT`/`REWARDING CONTEXT`; sanctioned as of residual-closure
R3 lane MA, 2026-10-08 — the earlier "never by analogy" DON'T is
superseded by this sanction). The policy view is the minted value —
TxInfo.mint (field 4, `Map CurrencySymbol (Map TokenName Integer)`) — and
the running policy's own identity is ScriptInfo's Minting payload
(Constr 0 `[CurrencySymbol]`), read from the transaction context only;
the compiler never fabricates identity (FAM-2), so the legs carry **no
policy operand** and no policy or token-name literal spelling exists
(ABA-16). The body decodes the purpose payload once — `WITH PAYLOAD AS
<Record>`, the rewarding boundary's payload form: a minting ScriptInfo
carries no datum, so the payload rides the redeemer position every V3
purpose shares (Constr 0, exactly the declared field count, fields typed
as declared; byte-typed, integer-typed, and `Credential`-typed fields are
the sanctioned shapes) — and states the three sanctioned legs, one per
`REQUIRE` (ABA-10), before `ACCEPT`:

- `MINTS_OWN_ASSET_AT_LEAST(TokenName, Bound)` — the minted quantity of
  (own policy, TokenName) is >= Bound; an absent asset counts as
  quantity 0 (the ABA-25 bound law). `TokenName` is a ByteString payload
  field; `Bound` is a non-negative integer literal or an Integer payload
  field (a negative literal is ABAS-E2261; a field bound carries the
  runtime non-negative guard).
- `MINTS_OWN_ASSET_PRESENT(TokenName)` — the mint view carries a strictly
  positive quantity of (own policy, TokenName): a zero entry and a
  negative (burn) entry are well-formed "no"s.
- `MINTS_OWN_ASSETS_EXACTLY(Count)` — the number of distinct token names
  minted under the own policy with a nonzero quantity equals Count
  exactly (1 = the one-shot law); a second mint-map entry for the own
  policy is a malformed Value and rejects.

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed CurrencySymbol, a non-integer quantity, a
non-bytestring policy key) fails closed; no partly decoded payload
reaches a leg. The initialized `DIM <name> AS <Type> = <Ctx>.Datum` stays
SPENDING-only (ABA-27/ABA-30): under a `MINTING CONTEXT` line it keeps
the located ABAS-E2279 refusal — datum is a spending concept. DO (the
lane MA exemplar; compiles end-to-end through the real CLI —
31,258 bytes of UPLC + `.uplc.map`, `compile` exit 0):

```basic
CONTRACT MaMint
TARGET PlutusV3
TYPE MintPayload AS RECORD
  TokenName AS ByteString
  Amount AS Integer
END TYPE
VALIDATOR Mint
    MINTING CONTEXT Ctx
    WITH PAYLOAD AS MintPayload
        ' One-shot: exactly one named token, at least Amount of it.
        REQUIRE MINTS_OWN_ASSETS_EXACTLY(1)
        REQUIRE MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a `CERTIFYING/VOTING/PROPOSING CONTEXT` line by analogy
(ABAS-E2280; ABA-20); a policy operand or policy/token literal on a mint
leg (identity is the ScriptInfo CurrencySymbol — FAM-2/ABA-16); a
`WITH DATUM AS` under the minting line (the datum-module DIM gate refuses
it — ABAS-E2279; a minting context has no datum); reading
`Ctx.Signers`/`Ctx.ValidityStart` into the mint policy (not sanctioned on
this boundary); folding a mint leg into an `IF` to smuggle it out of
REQUIRE position; or a `WITH PAYLOAD` body with no mint legs (the route
refuses it — ABAS-MA-CORE; a decoded payload with no stated policy never
silently accepts).

---

Report authored 2026-10-08 by the lane MA worker (GLM-5.3-Flash
implementation agent) from WO-R3-MA, COMMON-LAWS, the adabasic register
(`sections/adabasic.md`), the R2-AD tails (ABA-27 amendment, ABA-30), the
X-R rewarding precedent (`basic_rewarding_residual.ml`,
`test_xr_rewarding.ml`), and the gates executed in this worktree as
recorded above.
