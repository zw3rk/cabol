#!/usr/bin/env python3
"""Generate the W2 lane work orders (I-*, D-*, T-*, M-*) for gap-closure.

One spec row per lane -> one WO file. Regenerate with:
  python3 lode/language-family/gap-closure-2026-10-03/work-orders/gen-w2.py
"""

from pathlib import Path

OUT = Path(__file__).parent
BASE_COMMIT_NOTE = "branch point: the controller HEAD at W2 dispatch (the controller records it in the dispatch notice)"

HDR = """# WORK ORDER — Lane {id} ({title})

Stage W2 ({pri}). Worktree `/Users/angerman/Projects/zw3rk/cabol-{slug}-gap01`,
branch `family/{slug}-gap01`; {base_note}.
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

{mission}

## Design constraints (controller-set)

{constraints}

## ACL (write only)

{acl}

## Exemplars to study first

{exemplars}

## Definition of done

Per COMMON-LAWS plus: {dod} REGISTER PROPOSAL amends {register}. Do NOT edit
register files yourself.
"""

FE_ACL = """- `src/{lang}/`
- `test/{lang}/`
- `lode/language-family/gap-closure-2026-10-03/lanes/{rep}-REPORT.md`"""

# cabol substrate lanes: there is no src/cabol/ — the cabol surface lives in
# src/cps (+ src/parser for new spellings) with root-level test files (as W1's
# V-C lane correctly used).
CABOL_SUBSTRATE_ACL = """- `src/cps/` and `src/parser/` (substrate)
- `test/test_call_cps.ml`, `test/test_call_statement.ml`, `test/test_features.ml`
  (extend; never weaken)
- `lode/language-family/gap-closure-2026-10-03/lanes/{rep}-REPORT.md`"""

FE_EXEMPLARS = """- `grep -rn "{anchor}" src/{lang}/*.ml | head -20` — the existing machinery
  nearest your surface; follow its parse/check/lower structure.
- `test/{lang}/` tests for the forms your lane extends.
- `lode/language-family/corpus-translation-2026-09-17/sections/{lang}.md` —
  the register you are flipping (and its style rules)."""

LANG_OF = {"P": "pascard", "A": "adabasic", "K": "karda", "L": "cardalog", "C": "cabol"}

IDENTITY_CONSTRAINTS = """1. **Style**: {style} Identity comes from the transaction context only —
   never a literal, never a label hash (FAM-2 family law: the compiler never
   hashes a label to invent an identity).
2. **Minimum surface** (semantics fixed; spellings to fit the register):
   - read the running script's own credential/hash as a typed value;
   - equality of a context-derived credential against a datum-declared
     credential (role-token / "is this output at MY script" policies);
   - party-keyed forms of any predicate that already exists pubkey-keyed
     (e.g. outputs-at-own-script variants of the V-lane value probes).
3. **Semantics**: own identity is the Plutus V3 script credential of the
   running validator ({impl_anchor}); malformed credential shapes reject
   fail-closed; equality is bytewise on the credential payload.
4. **Additive-only** per COMMON-LAWS; locked-fixture route behavior
   unchanged."""

IDENTITY_STYLE = {
    "P": "extend the `Context.*` dotted accessor/predicate family (PAS-08..PAS-13 spellings).",
    "A": "typed predicate builtins in REQUIRE position, UPPERCASE underscore names (ABA-07..ABA-15 style).",
    "K": "checked `tx[...]` views / require forms in the locked surface's own idiom (KRD-05/KRD-06 view law).",
    "L": "checked imported relations with modes/determinism directives (CLG-06/CLG-12), bounds where enumerating (CLG-13).",
    "C": "extend the CALL catalogue only (CBL-25/LD-C4); lowercase hyphenated names, domain-prefixed.",
}

IDENTITY_IMPL = {
    "P": "the ScriptContext's script info; grep how the spending boundary is lowered today",
    "A": "the ScriptContext's script info; grep how SPENDING CONTEXT is lowered today",
    "K": "the ScriptContext's script info; grep how spendingValidator is lowered today",
    "L": "the ScriptContext's script info; grep how spending_script/2 binds today",
    "C": "reuse `cached_script_credential` in src/cps/transform_context.ml / transform_v3_helpers.ml",
}

DATUM_CONSTRAINTS = """1. **Style**: {style}
2. **Minimum surface** (semantics fixed):
   - read a tx output's datum (own script's outputs first; pubkey outputs
     where the language's conventions allow) as a checked Data/Constr value;
   - typed field access when the datum module is resolvable through the
     shared datum library (`src/family_datums/`, lane D-S) — if that library
     has not landed at your dispatch time, ship raw Constr field reads with
     inline declared field types and record the dependency as a finding
     (never block on it);
   - next-state/continuation checks: compare a continuation output's datum
     field against a policy bound (the escrow-ladder vesting pattern).
3. **Semantics**: missing datum on a read that requires one rejects
   fail-closed (a Nothing datum is a policy failure at the read, never a
   silent default); wrong tag/arity rejects with a located diagnostic.
4. **Additive-only** per COMMON-LAWS."""

DATUM_STYLE = {
    "P": "extend the `Context.*` accessor family (PAS-15(3)/(8) are the rows you flip; FindOutput-style partial lookups stay closed — your forms are direct output reads, not searches).",
    "A": "typed predicate builtins / typed projections in REQUIRE position (ABA-20 rows 'no output/other-datum reads').",
    "K": "checked `tx[...]` views (KRD-15(5) row; datum-at-script views).",
    "L": "checked imported relations (CLG-15 row 'no input/own-output/value relations' — the datum half).",
}

TIME_CONSTRAINTS = """1. **Style**: {style}
2. **Minimum surface** (semantics fixed):
   - the validity-interval UPPER bound as a readable value (finite case);
   - strict and non-strict upper-bound fences against a datum/literal bound;
   - the infinite-upper-bound corner: a fence demanding a finite upper bound
     (strict or non-strict before-t) is FALSE when the interval's upper bound
     is infinite — fail-closed, never wall-clock, never a sentinel;
   - helper mapping law (CBL-27/ABA-21/PAS-16 family): mirror-image fences
     keep the helper's pinned strictness — vodka `valid_before(t)` is strict
     `< t` on the effective upper bound; opshin `contains` stays inclusive
     on the lower bound.
3. **Semantics**: bounds are POSIX ms; closed bound `t` means "valid through
   t"; reject-on-malformed (no defaults) per the existing validity views.
4. **Additive-only** per COMMON-LAWS."""

TIME_STYLE = {
    "P": "extend the evidenced Starts* predicate family (PAS-16 helper-mapping law): `EndsBefore`/`EndsAtOrBefore`-shaped spellings.",
    "A": "a `Ctx.ValidityEnd`-shaped projection plus `<=`/`<` comparisons on PosixTime in REQUIRE (ABA-14 extension; ABA-20 'full validity interval' row).",
    "K": "a `tx[`validity;`to]`-shaped checked view plus the attested comparison set (KRD-15(5) validity row).",
    "L": "checked relations `tx_validity_end/2` (+ strict variants) after grounding (CLG-07 law; CLG-15 validity-upper-bound row).",
    "C": "extend `VALIDATE TIME-RANGE` with the upper-bound readings (`IS BEFORE` / `IS AT OR BEFORE`), REUSING the existing `tx-valid-to` CALL (src/cps/transform.ml, registry + commit 3b93b07ee — it already exists; do not re-add or shadow it); the lane's net-new work is the VALIDATE readings, their fence semantics, and infinite-bound fail-closed handling. CBL-27's helper-mapping law governs strictness.",
}

ARITH_CONSTRAINTS = """1. **Style**: {style}
2. **Minimum surface** (semantics fixed): integer `*`, division, and modulo
   (and floor semantics where the language's expression grammar makes it
   natural — document exactly which: UPLC `divideInteger` truncates toward
   zero; `quotientInteger`/`remainderInteger` vs `divideInteger`/
   `modInteger` differ on signs — pick, document, and test the sign
   behavior explicitly).
3. **Division-by-zero law** (house precedent: midnight DIVIDE, commit
   ce87ef3ea "refuse loudly instead of emitting unparseable output"): a
   division or modulo by zero at runtime REJECTS the script with a located
   diagnostic — never returns a default, never emits a partial program.
   Static zero divisors (literal 0) should be caught at check time with a
   located diagnostic when detectable.
4. **Scope guard**: arithmetic on integers only (no floats — CBL-25 family
   law); no exponentiation; do not widen comparisons beyond what the
   language already sanctions ({cmp_note}).
5. **Additive-only** per COMMON-LAWS."""

ARITH_STYLE = {
    "P": "PAS-15(11) is the row you flip: infix `*`, `div`, `mod` in expression position where `>=` operands already appear; comparisons stay `>=`-only (that sub-rule stays, now updated to name arithmetic).",
    "A": "ABA-20 'no arithmetic' row: a COMPUTE-shaped typed statement consistent with ABA's linear statement style (no expressions-in-conditionals beyond what EXISTS today).",
    "K": "arithmetic beyond the KRD-15 preamble's attested operator set: `*`, `/`, `%` (or the surface's own operator spellings) in the expression grammar.",
    "L": "functional arithmetic after grounding (CLG-07): a checked evaluation form for integer `*`/`div`/`mod` usable to derive a variable later compared — no Prolog `is/2` import.",
    "C": "extend COMPUTE (CBL/GRAMMAR §5): `COMPUTE X = a * b`, `COMPUTE X = a / b`, `COMPUTE X = a MOD b` (word operators, COBOL style — no `/` glyph if the grammar prefers words; follow GRAMMAR).",
}

ARITH_CMP_NOTE = {
    "P": "pascard: `>=` remains the only comparison",
    "A": "adabasic: comparisons exactly as evidenced",
    "K": "karda: the attested comparison set",
    "L": "cardalog: the existing comparison relations",
    "C": "cabol: the COBOL word relationals",
}

IDENTITY_DOD = "each new identity form has (a) a positive semantic test on a concrete case, (b) a located diagnostic test, (c) a report semantics-table line."
DATUM_DOD = "each new datum-read form has (a) a positive semantic test on a concrete continuation case, (b) fail-closed tests (missing datum, wrong tag), (c) a located diagnostic test."
TIME_DOD = "each new fence form has (a) a positive semantic test, (b) boundary-tick tests (t-1, t, t+1 — strict vs non-strict discriminated), (c) an infinite-upper-bound fail-closed test, (d) a located diagnostic test."
ARITH_DOD = "each new operator has (a) positive semantic tests incl. sign behavior, (b) a divide-by-zero fail-closed runtime test + a check-time literal-zero test where detectable, (c) a located diagnostic test."

REGISTERS = {
    "P": "the PAS-15 register rows you close",
    "A": "the ABA-20 register rows you close",
    "K": "the KRD-15 register rows you close",
    "L": "the CLG-15 register rows you close",
    "C": "CBL-25/CBL-26 with the new sanctioned spellings",
}

LANES = []
for k, lang in LANG_OF.items():
    LANES.append({
        "id": f"I-{k}", "slug": f"i{k.lower()}", "title": f"{lang} own-script identity + credential equality",
        "pri": "P1", "rep": f"I{k}",
        "mission": (f"Close the {lang} half of the **credential/identity/equality** gap class "
                    f"(gap-closure census `../census-stage0.json`: 391 hits across the family, "
                    f"GAP-ANALYSIS §2 cross-cutting gap 3 'self-identity'): no language can state "
                    f"'my own script hash/credential' — the root cause of the census-approximation "
                    f"corners and the placeholder class."),
        "constraints": IDENTITY_CONSTRAINTS.format(style=IDENTITY_STYLE[k], impl_anchor=IDENTITY_IMPL[k]),
        "acl": (CABOL_SUBSTRATE_ACL.format(rep="IC") if k == "C" else FE_ACL.format(lang=lang, rep=f"I{k}")),
        "exemplars": FE_EXEMPLARS.format(lang=lang, anchor="signer" if k != "C" else "count-tx-outputs-at-script"),
        "dod": IDENTITY_DOD, "register": REGISTERS[k],
        "base_note": BASE_COMMIT_NOTE,
    })
for k in ["P", "A", "K", "L"]:
    dlang = LANG_OF[k]
    LANES.append({
        "id": f"D-{k}", "slug": f"d{k.lower()}", "title": f"{dlang} output-datum / continuation reads",
        "pri": "P1", "rep": f"D{k}",
        "mission": (f"Close the {dlang} half of the **output-datum/continuation reads** gap class "
                    f"(gap-closure census: 375 hits across the family; GAP-ANALYSIS §1 class 4): "
                    f"state-machine contracts cannot verify their own next state, so advancing arms "
                    f"key fail-closed after their expressible prefix."),
        "constraints": DATUM_CONSTRAINTS.format(style=DATUM_STYLE[k]),
        "acl": FE_ACL.format(lang=LANG_OF[k], rep=f"D{k}"),
        "exemplars": FE_EXEMPLARS.format(lang=LANG_OF[k], anchor="datum"),
        "dod": DATUM_DOD, "register": REGISTERS[k],
        "base_note": BASE_COMMIT_NOTE,
    })
for k, lang in LANG_OF.items():
    LANES.append({
        "id": f"T-{k}", "slug": f"t{k.lower()}", "title": f"{lang} validity upper bound + strict fences",
        "pri": "P2", "rep": f"T{k}",
        "mission": (f"Close the {lang} half of the **validity upper bound / strict fences / infinite-bound** "
                    f"gap class (gap-closure census: validity-upper-bound 122 + strict/infinite-fences 108 hits): "
                    f"kills the one-tick corner classes the campaign recorded (CU-112 interval corner et al.)."),
        "constraints": TIME_CONSTRAINTS.format(style=TIME_STYLE[k]),
        "acl": (CABOL_SUBSTRATE_ACL.format(rep="TC") if k == "C" else FE_ACL.format(lang=lang, rep=f"T{k}")),
        "exemplars": FE_EXEMPLARS.format(lang=lang, anchor="validity" if k != "P" else "StartsAtOrAfter"),
        "dod": TIME_DOD, "register": REGISTERS[k],
        "base_note": BASE_COMMIT_NOTE,
    })
for k, lang in LANG_OF.items():
    LANES.append({
        "id": f"M-{k}", "slug": f"m{k.lower()}", "title": f"{lang} arithmetic operators (mul/div/mod)",
        "pri": "P2", "rep": f"M{k}",
        "mission": (f"Close the {lang} half of the **arithmetic beyond +/-** gap class "
                    f"(gap-closure census: 77 hits): fee/price/bond math collapses without mul/div/mod."),
        "constraints": ARITH_CONSTRAINTS.format(style=ARITH_STYLE[k], cmp_note=ARITH_CMP_NOTE[k]),
        "acl": (CABOL_SUBSTRATE_ACL.format(rep="MC") if k == "C" else FE_ACL.format(lang=lang, rep=f"M{k}")),
        "exemplars": FE_EXEMPLARS.format(lang=lang, anchor="COMPUTE" if k == "C" else ("+/" if k == "K" else ">= ")),
        "dod": ARITH_DOD, "register": REGISTERS[k],
        "base_note": BASE_COMMIT_NOTE,
    })

# S-C: substrate combinators recorded as blocked follow-ups by the W1 lanes.
LANES.append({
    "id": "S-C", "slug": "sc", "title": "residual fragment additive combinators (substrate)",
    "pri": "P1", "rep": "SC",
    "mission": (f"Unlock the substrate follow-ups the W1 lanes recorded as ACL-blocked: "
                f"V-P (value predicates cannot compose with legacy fragment legs in one "
                f"program), V-A (new predicates do not mix with older CONTEXT legs — needs a "
                f"leaf-fragment constructor), R-K (strict payload comparisons >=/> need a "
                f"bound-vs-bound integer compare), R-P (CountUnique thresholds, RP-REPORT "
                f"\u00a75). One substrate lane, additive-only, so each language wires its own "
                f"consumers afterwards."),
    "constraints": """1. **Scope**: exactly `src/backend/residual_sc_fragment.ml` + `.mli`,
   additive-only — new exported combinators mirroring the existing
   structure (R-P's just-landed `with_redeemer_tag`, commit 56ca3bacd on
   family/rp-gap01, is the shape precedent). No changes to existing
   combinator behavior or signatures.
2. **Minimum set** (semantics fixed; names/shape to fit the module):
   - a leaf-fragment constructor that lets a language-lowered predicate
     leg compose with legacy fragment legs in one program body (the
     V-P/V-A mixing wall);
   - `bound_int_at_least`-style bound-vs-bound integer comparison
     (>=; plus a strict > variant) for R-K payload compares and R-P
     thresholds;
   - audit the three W1 lane reports (read-only, on the W1 branches or
     via the controller's merged copies) for any further combinator they
     name, and either implement it or record why not.
3. **Consumers are NOT yours**: no src/<language>/ wiring; each language
   consumes the combinators in its own lane/revise round. Expose a clean
   mli and document each combinator's contract for the FE lanes.
4. **Tests**: substrate-level value tests (concrete accept/reject through
   the evaluator) in a NEW test file under `test/backend/`; existing test
   files untouched. Div-by-zero-style fail-closed conventions follow the
   module's existing idioms.
5. **Additive-only** per COMMON-LAWS; locked-fixture route behavior
   unchanged.""",
    "acl": """- `src/backend/residual_sc_fragment.ml` + `src/backend/residual_sc_fragment.mli`
- `test/backend/` (a NEW test file only)
- `lode/language-family/gap-closure-2026-10-03/lanes/SC-REPORT.md`""",
    "exemplars": """- `src/backend/residual_sc_fragment.ml` — the module itself; study
  `with_redeemer_field` and `with_redeemer_tag` (on family/rp-gap01) as the
  additive shape precedent.
- The three W1 reports naming blocked combinators: V-P, V-A, R-K lane
  reports on their branches (or the controller's merged copies once the W1
  wave merges).""",
    "dod": "each new combinator has a value-level substrate test (concrete accept + reject), a one-line contract doc in the mli, and a report table mapping combinator → blocked W1 follow-up it unblocks.",
    "register": "the record via a new SC entry in your report (controller files it)",
    "base_note": BASE_COMMIT_NOTE,
})

# D-S: the datum-schema product library (substrate + cabol hook).
LANES.append({
    "id": "D-S", "slug": "ds", "title": "datum-schema product provisioning (library)",
    "pri": "P1", "rep": "DS",
    "mission": (f"Close the **datum-schema products** gap (gap-closure census: 24 hits, all cardalog "
                f"+ the family-wide convention; GAP-ANALYSIS §2 cross-cutting gap 2): the `<T>DatumV1` "
                f"modules every artifact imports are named stand-ins — no module resolves anywhere in "
                f"src/ today. Provision a shared, machine-readable datum-product library so every "
                f"language's imports/USES can resolve."),
    "constraints": """1. **Mine first**: enumerate the datum modules the 154-unit corpus actually
   imports (grep the artifacts' `USES`/`uses`/`imports:`/`use_module` lines
   under `examples/corpus-idiomatic/cardano-2026-08-29/` — READ ONLY) and
   their field shapes from each unit's SOURCE.md / LIMITATIONS.md records
   and the artifact's own datum usage. The library covers exactly that
   mined set — no speculative modules.
2. **Library shape**: one schema per module as data (module name, Constr
   tag, ordered fields with Plutus types), a loader, and a
   `src/family_datums/` home with a dune library target following the
   repo's library conventions. Deterministic, total, unit-tested.
3. **cabol hook**: wire CHECK/parse-time resolution for cabol artifacts
   that reference a mined module (fail with a located diagnostic on
   unknown module names — additive: today's name-tolerance must not
   regress existing corpus artifacts; spot-check 10 per COMMON-LAWS).
4. **Per-language FE hooks are NOT yours**: the D-P/D-A/D-K/D-L lanes
   consume the library; expose a clean public interface (mli) and record
   it in the report so they can build against it.
5. **Additive-only** per COMMON-LAWS.""",
    "acl": """- `src/family_datums/` (new directory, your design)
- `src/cps/` (the cabol resolution hook only — keep it minimal)
- `test/` — a new `test/family_datums/` suite (or extend the nearest
  existing substrate test file; do not touch FE test dirs)
- `lode/language-family/gap-closure-2026-10-03/lanes/DS-REPORT.md`""",
    "exemplars": """- `grep -rn "cached_script_credential" src/cps/transform_context.ml` — the
  substrate's caching/idiom style.
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-*/LIMITATIONS.md` —
  how datum-module shapes are recorded per unit (read-only).
- `test/family/check_locked_fc01_sources.py` — the campaign's source-truth
  discipline (the library's mined shapes must cite the unit records).""",
    "dod": "the loader suite is green, the mined-module census in the report matches the artifacts exactly (count them), the cabol hook resolves ≥5 real corpus module names in tests, and unknown-module rejection carries an exact-position diagnostic.",
    "register": "the record via a new DS entry in your report (controller files it); CBL side-effects noted",
    "base_note": BASE_COMMIT_NOTE,
})

for spec in LANES:
    path = OUT / f"WO-{spec['id']}.md"
    path.write_text(HDR.format(**spec))
    print(f"wrote {path.name}")
print(f"{len(LANES)} work orders")
