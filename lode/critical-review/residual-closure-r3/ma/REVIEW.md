verdict: ACCEPT

# Lane MA review — adabasic minting boundary (WO-R3-MA), R3 wave 1

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-res01`, branch
`family/ma-res01`, diff `b23ed93149f14182d88a97927e39a15eeb683f2f..HEAD`
(b6a781990, 4 commits, 21 files, +2390/−35; working tree clean at review
start). Reviewed against COMMON-LAWS.md, WO-R3-MA.md, the report
`lanes/MA-REPORT.md`, and the adabasic register
(`corpus-translation-2026-09-17/sections/adabasic.md` — note: the review
dispatch's path `adabasic.md.md` has a doubled extension; the file is
`adabasic.md`).

The claimed outcome "shipped" is TRUE. The minting boundary exists with
value-level semantics, verified independently at the reference-CEK level on
my own program shape and my own ScriptContext fixtures (not the lane's
tests), and every §3 gate reruns green. Findings below are two LOW wording
imprecisions; nothing weakens the boundary.

## Findings

1. **LOW — "nonzero quantity" wording vs implemented strictly-positive
   count.** `MINTS_OWN_ASSETS_EXACTLY` counts token entries with `0 < qty`
   (`src/adabasic/basic_minting_residual.ml:407` — `PLt [ i sp 0; qty ]`),
   i.e. strictly positive; burn (negative) and zero entries do not count.
   Four texts say "nonzero": `src/adabasic/basic_core.ml:276` (AST
   comment), `src/adabasic/basic_minting_residual.ml:21`, `:300`, `:319`,
   the report's semantics table (`lanes/MA-REPORT.md:109`) and the ABA-31
   draft. I probed the implemented semantics on an isolated single-leg
   program (my fixtures): own-policy mint `{Wanted:1, Burnt:−5}` under
   `EXACTLY(1)` → **accept** (count 1), `{Wanted:1, Zero:0}` → **accept**,
   `{Wanted:1}` → accept — burns/zeros excluded, consistent with
   `MINTS_OWN_ASSET_PRESENT`'s strictly-positive law
   (`src/adabasic/basic_core.ml:271`) and the one-shot intent. The
   semantics are the right ones; the word "nonzero" is imprecise. The
   controller should say "strictly positive" when applying ABA-31 (the
   lane must not edit register files itself — correct that it did not).

2. **LOW — the register DO example's byte figure belongs to a different
   program.** `lanes/MA-REPORT.md:327` annotates the two-leg DO exemplar
   with "31,258 bytes of UPLC … compile exit 0". I compiled that exact DO
   source through the real CLI: exit 0, `uplc_text length: 79791
   mode=residual stamp=[RESIDUAL-SC] ok`. 31,258 is the
   `MINTS_OWN_ASSETS_EXACTLY(1)` single-leg size (I measured it exactly);
   the report's own summary (`MA-REPORT.md:29`) says "single-leg
   exemplar", which is accurate — the register text borrows the number
   under the two-leg example. Cosmetic; fix the figure (or the anchoring)
   when applying the register row.

3. **NOTE (no action, recorded for the merge) — five extra failing
   signatures in my full-suite capture, all discriminated as flakes by the
   one-rerun law.** `driver-d2:25`, `driver-d2:28`, `driver-d3:21`,
   `driver-d3:22` (the known load-sensitive route-timeout class the
   campaign record pre-names) and `reg-c07-lexer-columns:16`
   (collision-sensitive; disclosed by the worker at `MA-REPORT.md:226-232`
   with a 2-FAIL/5-OK discrimination). My capture ran while my probe
   compiles loaded the host; single reruns of each executable exited 0
   with zero failure lines. The final comparison set is exactly the 17
   base signatures — 0 NEW persistent.

4. **NOTE (behavior confirmed, fail-closed as required) — a mint leg
   outside the minting route refuses with a generic pre-lane message.** My
   probe: a `SPENDING` validator with `WITH DATUM AS D` +
   `REQUIRE MINTS_OWN_ASSET_PRESENT(T)` → COMPILE-REFUSED,
   `[ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT validator body must be WITH …
   SCRIPT, WITH DATUM, MATCH REDEEMER`, located at 1:1. Fail-closed, no
   silent accept, no fabricated identity; the message is the pre-lane
   structural refusal's (additive-only law), not a minting-specific
   diagnostic. Acceptable; the minting route's own refusals (ABAS-MA-CORE)
   do locate at the validator span (lane tests, green).

## Dimension A — law compliance (PASS)

- **ACL:** the diff touches only `src/adabasic/**`, `test/adabasic/**`,
  and `lanes/MA-REPORT.md` — exactly the WO ACL
  (`git diff --stat b23ed9314..HEAD`). `test/family/locked_fc01/`: 0
  files changed. No corpus-idiomatic ledger, no `migration-ledger.json`,
  no `flake.nix`, no register file touched (R3 owns no corpus rows —
  correct: no MA dispositions file exists, per the WO's "dispositions file
  N/A").
- **Capability flips (the two disclosed pin moves):** the ABAS-E2280 pin
  moved from MINTING to CERTIFYING in `test_qr_route_landing.ml:342-357`
  and `test_xr_rewarding.ml:517-527`, preserving identical strength —
  same code ABAS-E2280, same line/column (4:3 QR; 7:5 XR), same
  message-contains-the-purpose-word assertion; VOTING pins retained in
  both. The diff's removed lines confirm the before-state had exactly that
  strength on MINTING. Both moves are disclosed with before/after in the
  report (`MA-REPORT.md:236-244`), and the sanctioning law (WO-R3-MA
  mission item 1) supersedes ABA-20's DON'T for MINTING only. The parser
  change is exactly the sanctioned opening:
  `src/adabasic/syntax_parser.ml:1310-1313` maps `"MINTING"` →
  `Syntax_ast.Minting`; CERTIFYING/VOTING/PROPOSING still reject E2280
  (`syntax_parser.ml:1345-1352`) — my own-header probe confirmed all
  three refuse located at 4:5.
- **Digest re-pin (disclosed):** `test_adabasic_installed_api.ml:109-118`
  re-pins `basic_core.mli` (3093feb0… → 416665d4…), disclosed at
  `MA-REPORT.md:245-249`, mirroring the lane X-R precedent; the .mli diff
  adds exactly the three additive constructors. The inherited
  `syntax_ast.mli` stale pins ({0,1,8}) are untouched, as the base record
  requires.
- **Fixtures byte-identical + routes:** shasum-a256 of the five locked
  fixtures matches the report's five hashes exactly (`.abas` =
  964b9604a33c…, the register pin); all five routes exit 0 at HEAD
  (cabol/pascard/adabasic parse, karda/cardalog check). "Before" holds by
  the unchanged bytes plus the campaign base record; the only changed
  route binary (adabasic) exits 0 and the 154-row sweep holds every
  recorded state.
- **Commits:** no attribution trailers (grep over all four full messages:
  none), branch has no upstream (never pushed), plain messages.

## Dimension B — outcome honesty (PASS: "shipped" is true)

- **The boundary exists with value-level semantics.** The lane suite
  `test_ma_minting` (15 tests) green twice:
  `Ran: 15 tests in: 0.15 seconds. OK`. Independently — my own shape
  (contract `RevProbe`, record with a ByteString, an Integer, and a
  Credential field; three legs `AT_LEAST(Wanted,10)`, `PRESENT(Wanted)`,
  `EXACTLY(1)`; compiled through the real CLI route, 384,494-byte UPLC) —
  all 14 probe cases behaved exactly as the law demands: accept at
  own/Wanted/25; reject at 9<10; foreign-policy mint only → reject
  (FAM-2); two tokens vs EXACTLY(1) → reject; SPENDING ScriptInfo →
  reject; ScriptInfo tag 7 → reject; MintingScript arity 2 → reject;
  CurrencySymbol `I 9` → reject (`unBData: expected B Data`); redeemer
  `I 3` → reject (`unConstrData: expected Constr Data`); payload with 1
  field vs declared 3 → reject (`tailList: empty list`); identity follows
  ScriptInfo (ScriptInfo=foreign while minting under own) → reject;
  spending-program-with-mint-leg → compile-refused; VOTING/PROPOSING/
  CERTIFYING CONTEXT → ABAS-E2280 at 4:5. Probe failures: 0.
- **FAM-2 (identity from context only):** the legs carry no policy operand
  at all (`src/adabasic/basic_check_intrinsic.ml:1101-1105` — arity is
  (name[,bound]) with no policy slot); the own policy is decoded only from
  ScriptInfo's Minting payload (`basic_minting_residual.ml:245-259`,
  `decode_own_policy`); token names carry no literal spelling (E2256
  pinned in the lane suite and enforced at
  `basic_minting_residual.ml:611-632`). The S-02 gate dominates the body
  (`src/backend/purpose_gate.ml:22-28` Minting=(tag 0, arity 1),
  `:52-115` gate proves tag+exact-arity before the body; the name-mismatch
  fallback at `:115` fails closed).
- **MA-specific lane checks:** DIM-under-minting keeps the located
  ABAS-E2279 gate — pre-existing code the lane did not touch
  (`src/adabasic/basic_datum_module.ml:421-432` sanctions
  `purpose = Spending` only; `basic_check.ml`'s Dim_init fallback
  unchanged), line-pinned by `test_ma_minting.ml:645-667` (green). GEN-10
  empty-CONTEXT guards: `test_gen10_context_mint_unchanged`
  (`test_ma_minting.ml:694-723`, CEK accept/reject + spending-context
  reject, green) and `test_empty_minting_accept_stays_e2402`
  (`test_ma_minting.ml:727-748`, both CONTEXT and structural shapes stay
  E2402, green); the pre-existing `test_gen10_context_purpose` suite
  (untouched by the diff) reruns green: `Ran: 11 tests … OK`.
- **Claiming shape-narrowness (disclosed incident, dimension C):** the
  claim requires purpose=Minting + context present + body exactly
  `[WITH PAYLOAD AS <record>]` over MINTS_OWN_* legs then ACCEPT
  (`basic_minting_residual.ml:868-904`); a payload body with no legs or a
  mixed leg refuses located ABAS-MA-CORE (`:880-891`, `:886-891` — the
  disclosed early silent-accept bug, now a refusal; tests at
  `test_ma_minting.ml:613-639`, green); every other minting shape falls
  through to the exact pre-lane E2402 branch
  (`adabasic_canonical_cli.ml`, `Core.Minting -> e2402_outcome`, read in
  context). Additive-only holds.

## Dimension C — implementation correctness (PASS)

Full diff read. Fail-closed everywhere I probed: malformed Value maps
fault the machine (my probes 9/10/11 + the lane's non-integer-quantity and
non-bytestring-key cases); payload decode is all-or-nothing
  (`plan_payload_binders` refuses unsupported field types before any term
  exists, `basic_minting_residual.ml:514-537`; `bind_payload_fields`
  binds every field before the legs, `:543-578`, with the Elem_data
  continuation actually jumped at `:566`); the count leg's two passes bind
  every continuation lexically (the disclosed fix from the
  continuation-as-parameter design, `:324-494`); a payload-field bound
  carries the runtime non-negative guard while the equality target needs
  none (`:694-718`, reasoned correctly — a negative target is trivially
  false). The at-least leg reuses `Basic_value_residual.value_lookup`
  verbatim (`:267-277`; absent asset delivers 0 per
  `basic_value_residual.ml:260-266`; outer walk bounded at 64, inner
  unbounded — disclosed at `MA-REPORT.md:260-263`). Error codes
  E2290/E2291/E2292 are free (grep: highest prior is E2289 in
  `basic_datum_module.ml:42`; no collision). Existing tests extended,
  never weakened: the only touched assertions are the two disclosed pin
  moves and the digest re-pin, both capability flips per dimension A;
  `test_adabasic.ml:7112-7117` classifies the new nodes LIVE (consistent
  with `basic_eval.ml:404-410` refusing host evaluation). New
  traversals (`basic_core_residual.ml`, `basic_function_graph.ml`,
  `basic_signer_runtime.ml`, `basic_eval_validation.ml`,
  `adabasic_canonical_cli.ml` normalize) are additive pattern cases
  matching the Reward_* precedent.

## Dimension D — test quality + report honesty (PASS)

Value-level, not structural: compile → reference CEK over concrete V3
ScriptContext Data with accept AND reject sides per leg, exact 1-based
positions on error paths (arity E2290-92 at the call; operand types
E2256/E2257/E2261 at the operand columns; E2280 at the purpose token;
ABAS-MA-CORE at the validator span), and malformed-use diagnostics for
every new form. Report claims match the diff everywhere I checked
(including the honest QR-first-capture disclosure and the reg-c07 flake
record); the two imprecisions found are findings 1-2 above — admitted
limitations are true and scoped; I found no hidden one. **REGISTER
PROPOSAL** present (`MA-REPORT.md:273-357`): ABA-31 is free and
non-colliding at controller HEAD f8923d7aa (grep of
`sections/adabasic.md`: highest row is ABA-30; no ABA-31 anywhere), the
ABA-20 row amendment matches the current row text
(`sections/adabasic.md:311` — the "never write MINTING CONTEXT … by
analogy" DON'T this wave supersedes), DO/DON'T present. Applying it with
finding 1's wording fix is the controller's call.

## Checks run (commands and result tails)

- `git log --oneline b23ed9314..HEAD` — 4 commits; `git status --porcelain`
  clean; branch has no upstream; no trailers in any full commit message.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- `./_build/default/test/adabasic/test_ma_minting.exe` — `Ran: 15 tests in:
  0.15 seconds. OK` (twice).
- Direct reruns: `test_xr_rewarding` 14 OK, `test_qr_route_landing` 11 OK,
  `test_gen10_context_purpose` 11 OK, `test_gen5_nested_mint` 8 OK,
  `test_gen7_purposes` 8 OK — all exit 0.
- Independent probe driver (mine, /tmp, compiled with ocamlfind against the
  worktree's `_build/install` libraries; 14 accept/reject cases + 3
  isolated count-leg cases): `probe failures: 0`.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full capture,
  tee'd): failing-signature set = the 17 base signatures exactly
  (all of `base-test-failures.txt` present, none missing) plus 5 flake
  signatures (finding 3); reruns `test_driver_d2.exe`, `test_driver_d3.exe`
  (OUNIT_RUNNER=sequential TMPDIR=/tmp), `reg_C07_lexer_columns.exe` —
  each exit 0, 0 failure lines. 0 NEW persistent.
- `python3 scripts/test/family/route_sweep.py --langs adabasic` — `sweep:
  154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
  pascard,abas,karda,clog}` — five hashes match the report/register pins.
- Five locked-fixture routes at HEAD: cabol/pascard/adabasic parse, karda/
  cardalog check — all exit 0.
- CLI route: `adabasic_main.exe compile` on the register DO exemplar and
  each single-leg shape — exit 0, `mode=residual stamp=[RESIDUAL-SC] ok`;
  sizes 79791 (DO), 31258 (EXACTLY single-leg), 32028 (AT_LEAST), 31166
  (PRESENT) — finding 2.

## Verdict

ACCEPT. The minting purpose boundary is genuinely shipped with fail-closed
wrong-purpose behavior, FAM-2-clean identity, located diagnostics, and
additive-only guards; all gates rerun green on my own runs. The two LOW
findings are wording imprecisions the controller fixes when applying the
ABA-31 register row (byte figure + "nonzero"→"strictly positive"); neither
affects semantics, assertions, or the boundary's strength.
