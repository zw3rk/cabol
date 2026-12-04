# LANE REPORT — R-A (adabasic SELECT CASE redeemer payload binds)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ra-gap01`, branch
`family/ra-gap01`. WO: `work-orders/WO-RA.md`; laws: `work-orders/COMMON-LAWS.md`.
Branch point `15406823b` (pre-existing-breakage diff base `28895d532`).

## 1. Summary

`SELECT CASE REDEEMER` CASE arms now accept the parenthesized bind list
`CASE Label (Name AS Type, …)`: constructor label, then positional
(zero-based) `Name AS Type` binds of the redeemer payload fields, scoped to
the arm body. An arm carrying binds opts its whole SELECT into the redeemer
constr dispatch — the same checked shape and residual lowering as
`MATCH … WHEN AS`, so equivalent arms lower into the same UPLC family. The
no-bind ABA-12 form is untouched: a SELECT whose arms all carry no binds
takes the unchanged literal-arm checking path (pinned byte-for-byte by test).

Files touched: `src/adabasic/syntax_ast.{ml,mli}`, `src/adabasic/syntax_parser.ml`,
`src/adabasic/syntax_format.ml`, `src/adabasic/basic_core.{ml,mli}`,
`src/adabasic/basic_check.ml`, `src/adabasic/basic_context_residual.ml`,
`test/adabasic/test_ra_select_case_binds.ml` (new), `test/adabasic/dune`,
`test/adabasic/test_adabasic_installed_api.ml` (digest update only).

Lane commits on `family/ra-gap01`:

1. `d0cc117ad` — parse CASE Label (Name AS Type, …) redeemer payload binds
2. `759a188f4` — check and lower SELECT CASE redeemer payload binds
3. `5380ef68e` — keep the MATCH route redeemer-field site name byte-for-byte
4. `8b2106745` — value-level tests for SELECT CASE redeemer payload binds
5. `b1e975cbe` — update installed-interface digests for the additive AST extension
6. `44eedfcc7` — lane report
7. `cde585c2f` — fix CASE bind group ordering (bind name/type were swapped):
   the double-reverse in `parse_case_binds` is fixed so the shipped tree
   matches the state the 12 tests ran in.

## 2. Semantics table

| Form | Surface spelling | Argument types | Return / effect | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Payload-bind arm | `CASE Label (Name AS Type, …)` inside `SELECT CASE REDEEMER … END SELECT` | Label resolves to a declared `TYPE Label AS CONSTR <tag> (<f AS T>…)`; each bind type must equal the CONSTR field type at its zero-based position (`Integer`, `PosixTime`, `Lovelace`, `PaymentKeyHash`, `TxId`, `ByteString`) | Binds are typed locals in the arm body; arm body must terminate (ACCEPT / failed REQUIRE / REJECT) | Check produces the `MATCH … WHEN AS` dispatch (`Basic_core.Match_as` with `binds = Some`); the residual fragment decodes the redeemer `PUnConstrData` tag, requires the exact declared field count, then `PUnIData`/`PUnBData` per bound field positionally into the named locals | Non-Constr redeemer, unknown tag, or wrong field arity → that arm fails, dispatch falls to CASE ELSE; unreadable bound field → fail-closed reject (`AdaBasic CONTEXT redeemer field unreadable`); no CASE ELSE → located `ABAS-E2211` |
| Partial binds | `CASE Label (Name0 AS T0)` with the CONSTR declaring 2+ fields | As above, prefix only | Remaining declared fields are left **unread** (not decoded) — a malformed suffix cannot reject the arm | Only the bound positions get `with_redeemer_field` binders (`binds = Some` decodes exactly those indexes) | Unchanged: tag/arity of the wire Constr must still match exactly |
| No-bind arm inside a bind SELECT | `CASE Label` | Label resolves to a declared CONSTR | Pure tag match, no payload decode | Arm with `binds = Some []` | Out-of-declared-set labels hit CASE ELSE exactly as ABA-12 |
| Bare-label arms without any binds in the SELECT | `CASE <literal>` (pre-existing ABA-12/W6-023 form) | unchanged | unchanged | unchanged path | unchanged — checked as literal arms exactly as before (additive law; pinned by test) |

Check diagnostics (all located `file:line:col`): scrutinee not a redeemer path
(`ABAS-E-NARROW`); non-label arm in a redeemer SELECT (`ABAS-E2253`); binds
exceed declared fields (`ABAS-E2254` at the offending bind); two arms sharing
a CONSTR tag (`ABAS-E2255`); bind type ≠ declared field type (`ABAS-E2206` at
the bind); missing CASE ELSE (`ABAS-E2211`); unknown label (`ABAS-E2201`).
Parse diagnostics: malformed bind lists reject at the exact token
(`ABAS-E2101`); `CASE 1 (…)` never reaches bind parsing (literal-arm error,
unchanged).

## 3. Test evidence

New suite `test/adabasic/test_ra_select_case_binds` (12 cases, sequential
OUnit), value-level through the real compiler
(`Surface.parse_and_compile` → residual UPLC →
`Eval_reference.evaluate_validator_with_data` on concrete ScriptContext Data):

```
$ dune build -j 1 && ./_build/default/test/adabasic/test_ra_select_case_binds.exe
............
Ran: 12 tests in: 0.18 seconds.
OK
```

- **Decode-and-bind on concrete Constr redeemers (WO DoD b):** verdicts are
  decided by the bound field values (signer leg = field 0, validity leg =
  field 1); no-bind arm matches on tag; unknown tag hits CASE ELSE; wrong
  field arity and non-Constr redeemers fail closed; a partial bind leaves an
  **undecodable suffix field unread** (accepted where the all-fields MATCH
  semantics would reject).
- **Parse positives per bind shape (WO DoD a):** `Integer` field and
  `PaymentKeyHash` field both parse; the formatter round-trips
  `CASE Claim (Who AS PaymentKeyHash, Until AS PosixTime)`.
- **Located diagnostics (WO DoD c):** arity `7:36 ABAS-E2254`, type
  `7:17 ABAS-E2206`, duplicate tag `9:5 ABAS-E2255`, non-label arm `9:5
  ABAS-E2253`, missing CASE ELSE `6:1 ABAS-E2211`, unknown label `7:10
  ABAS-E2201`, malformed bind lists (`7:17`, `7:16 ABAS-E2101`) — exact
  positions asserted in the tests.
- **No-bind regression (WO DoD d):** parse OK; check fails `5:13
  [ABAS-E2204] undefined name "REDEEMER"` — the byte-for-byte pre-R-A
  diagnostic recorded at the lane base before any change.

Build + gates (all run this session, serialized `-j 1` where a dune target):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --root . test/adabasic` →
  exit 0 on the first full run (all adabasic suites OK, including this
  lane's 12 new cases). A later re-run exposed one failing suite —
  `a4g-fc05-residual:12 "source map references"` — which **also fails at the
  branch base**: running
  `./_build/default/test/adabasic/test_a4g_fc05_residual.exe` directly at
  `15406823b` and at HEAD gives the identical
  `FAILED: Cases: 20 … Failures: 1 / Error: a4g-fc05-residual:12:source map
  references`. (The first run's green is explained by the shared dune cache
  replaying the controller's warm result; the direct exe reruns are the
  replay-free evidence.) Pre-existing, outside this lane's mandate.
- Full `DUNE_CACHE=enabled direnv exec . dune test -j 1` (whole repo) → exit 1;
  every failing suite was rerun directly at HEAD **and** at the base
  worktree (`/tmp/ra-base-check`, commit `15406823b`), and all are
  pre-existing at base with failure sets identical or worse at base:
  `pascard/test_pc03_installed_api` (1 failure; digest map "not equal"),
  `test/adabasic/test_adabasic_installed_api` bytecode-facade case
  (`dllcabol_common_stubs.so` missing from `@install`; transient — 34/34
  passes on some runs, at base and HEAD alike),
  `backend/test_constant_provenance` (2 at HEAD, 4 at base),
  `backend/test_cps_producer_seams` (6 at HEAD, 11 at base),
  `pascard/test_threshold_v2` (1 both), `pascard/test_flagship_envelope`
  (1 both), `blaster_theorem_keywords` (1 both). Host load average was
  147–163 during these runs (concurrent campaign lanes' suites); the
  varying error counts are recorded as contention-inconclusive per the
  scheduling law — none of these suites links the code my lane changed.
- `direnv exec . make test-golden-uplc` → fails on `always_accept` (golden
  drift); **identical failure set at base and HEAD** (`diff` of per-file
  results: IDENTICAL) — zero golden delta from this lane.
- `direnv exec . make compile-examples` → exit 2 with **160 failing examples
  at HEAD and the identical 160 at base** (`diff`: IDENTICAL) — the
  pre-lock-route corpus rejections, unchanged.
- FC05/FC06 byte-identity (route-adjacent codegen proof): compiling
  `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas` and
  `FC06-htlc-hashlock/adabasic/port.abas` with `-o` at the base worktree and
  at HEAD gives sha256 `7c745e8b…` (FC05) and `aceb5935…` (FC06) — byte
  identical before/after the lane.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before and after, byte-identical:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits (before → after, all identical):

| Route | Before | After |
|---|---|---|
| `dune exec cabol -- parse …cabol` | 1 | 1 |
| `dune exec pascard -- parse …pascard` | 1 | 1 |
| `dune exec adabasic -- parse …abas` | 1 | 1 |
| `dune exec karda -- check …karda` | 1 | 1 |
| `dune exec cardalog -- check …clog` | 1 | 1 |

The adabasic rejection diagnostic is byte-identical before/after:
`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target
name`.

## 5. GAP-class retirement claim

Census class **`redeemer-payload-binding`** (GAP-ANALYSIS-2026-10-02 §1 item
6; adabasic count **74** limitation-bullet hits; census
`gap-closure-2026-10-03/census-stage0.json`). The lane retires the
adabasic half of that class's *payload-read* leg: the LIMITATIONS bullet
shape "no payload binding beyond bare SELECT CASE (ABA-20)" /
"redeemer field X unreadable (bare SELECT CASE only, ABA-12/ABA-20)" —
attested in corpus units whose redeemer payloads carry indices, amounts,
choices, key hashes (e.g. the CU-146-class "typed redeemer binding …
unmappable: only bare REDEEMER inside SELECT CASE is sanctioned (ABA-20)"
bullets) — is now spellable as `CASE Label (Name AS Type, …)` with typed,
positional decode-and-bind lowering. The register row ABA-20 "Redeemer
binding beyond LD-A4's bare REDEEMER in SELECT CASE — unattested" is the
row the REGISTER PROPOSAL amends. Unblocks the LIMITATIONS pattern
"value reads on redeemer payloads (indices/amounts/choices)". NOT retired
by this lane: redeemer access outside `SELECT CASE`, non-dispatch redeemer
reads, and non-spending redeemer contexts (other lanes/rows).

## 6. Uncertainties / findings

- **Recognition is opt-in per SELECT, not per arm.** A SELECT becomes a
  redeemer dispatch iff at least one arm carries binds. A no-bind
  `SELECT CASE REDEEMER / CASE Ping / …` keeps its exact current behavior —
  which on this pre-lock route is a check-time `ABAS-E2204 undefined name
  "REDEEMER"`. Making the bare-REDEEMER no-bind form check-clean belongs to
  the Q-R route-landing lane; doing it here would have violated the
  additive-only law (behavior on the existing no-bind form must be
  unchanged).
- **CONSTR declarations are the tag source.** Arm labels resolve through
  `find_constr_declaration` — today that means in-file
  `TYPE Label AS CONSTR <tag> (…)` declarations (the same declarations the
  pre-lock MATCH route uses; ABA-20 notes in-file types are pre-lock only).
  A `USES`-schema source for redeemer constructor declarations is future
  work (D-S lane territory for datum modules; not in this lane's ACL).
- **Compilable program shape.** The CONTEXT residual route requires the
  FC05-shaped `WITH Ctx.SCRIPT AS … / WITH DATUM AS <record> / <dispatch>`
  nest, arms ending in ACCEPT, legs from the sanctioned REQUIRE catalogue,
  and CASE ELSE = exactly one REJECT. The WO's second arm
  (`CASE Cancel (…) REJECT "…"`) is *checkable* but the backend rejects an
  arm ending in REJECT (`CONTEXT MATCH arm must end with ACCEPT` —
  pre-existing MATCH-route law; rejections belong in CASE ELSE). Recorded
  here so the register example uses ACCEPT-terminated legs.
- **Design alternatives rejected.** (a) A new `Core.Select_redeemer` node —
  rejected: it would duplicate the MATCH dispatch in every consumer for no
  semantic difference; the elaboration-to-`Match_as` follows the W6-023
  precedent (`SELECT CASE` is sugar lowering to the same node). (b) Opening
  all declared fields like MATCH — rejected: a partial bind must not decode
  (and reject on) a suffix it never reads. (c) Renaming the MATCH route's
  field site names to make SELECT names unique — rejected after it changed
  FC06's UPLC bytes; reverted to the historical `redeemer-field` name for
  the None path (commit `5380ef68e`).
- **Digest update.** `test_adabasic_installed_api` pins exact `.mli` digests;
  the intentional additive extensions to `basic_core.mli` and
  `syntax_ast.mli` moved two pins. Updated with dated comments per the
  DEF-I-04 precedent recorded in the same table (`8b2106745`/`b1e975cbe`).
  This is a recorded interface change, not an assertion weakening: the
  inventory test's purpose is to force interface drift to be deliberate,
  and it is.
- **Host contention.** During the full-suite gates the host carried other
  campaign lanes' suites (load 147–163). All contested results were
  re-derived by direct per-suite exe runs at HEAD and base; no timing
  assertion in my lane's tests is load-sensitive.
- **Not done inside the ACL:** no register-file edits (controller owns
  `sections/adabasic.md`), no corpus edits, no route-landing changes.

## 7. REGISTER PROPOSAL

Amend **ABA-12** (Redeemer choice) — add after the existing DO example:

> **Payload binds (2026-10-03, gap-closure R-A).** A CASE arm may bind the
> redeemer payload positionally: `CASE Label (Name AS Type, …)` — the label
> resolves to a declared `TYPE Label AS CONSTR <tag> (<f AS T>…)`, and each
> bind reads the field at its zero-based position, typed as declared, scoped
> to the arm body. Fewer binds than fields is allowed; the remaining fields
> stay unread. More binds than fields (ABAS-E2254) or a type that disagrees
> with the declared field (ABAS-E2206) reject with a located diagnostic. Arms
> without binds stay pure tag matches; CASE ELSE stays mandatory-when-total
> and catches every undeclared label. Legs are REQUIRE…ACCEPT per arm and
> the fallback is one REJECT.
>
> DO:
>
> ```basic
> TYPE Claim AS CONSTR 0 (who AS PaymentKeyHash, until AS PosixTime)
> SELECT CASE REDEEMER
>   CASE Claim (Who AS PaymentKeyHash, Until AS PosixTime)
>     REQUIRE TRANSACTION_SIGNED_BY(Who)
>     REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Until)
>     ACCEPT
>   CASE Ping
>     ACCEPT
>   CASE ELSE
>     REJECT "unsupported redeemer"
> END SELECT
> ```
>
> DON'T: bind a field that the CONSTR does not declare
> (`CASE Claim (Who AS PaymentKeyHash, Extra AS Integer)` on a 1-field
> Claim — ABAS-E2254), bind the wrong type (`Who AS Integer` against a
> PaymentKeyHash field — ABAS-E2206), or end an arm with REJECT (the arm
> fails; the fallback REJECT belongs in CASE ELSE).

Amend **ABA-20** table row:

> | Redeemer binding beyond LD-A4's bare `REDEEMER` in `SELECT CASE` | **Payload binds sanctioned (gap-closure R-A, 2026-10-03): `CASE Label (Name AS Type, …)` binds declared CONSTR fields positionally, typed and arm-scoped; see ABA-12.** Redeemer access outside `SELECT CASE` dispatch remains unattested | Use the ABA-12 bind form; otherwise gap |
