#!/usr/bin/env python3
"""Generate the five Q-R (route landing) work orders."""
from pathlib import Path

OUT = Path(__file__).parent

SPECS = [
    ("cabol", "qr-cabol-gap01", "cabol", "parse",
     "`USAGE DATA TAG 0` tagged LINKAGE, `USAGE PAYMENT-KEY-HASH/POSIX-TIME/POSIX-TIME-RANGE`, `OPTIONAL`, `OCCURS DYNAMIC`, qualified `OF` access, `VALIDATE ... USING TX-INFO OF SCRIPT-CONTEXT`, `EVALUATE MATCHING` (CBL-09/12/17/18 forms)"),
    ("pascard", "qr-pascard-gap01", "pascard", "parse",
     "the locked header (`uses PlutusV3, VestingDatumV1; plutus v3; params ctx: PlutusV3.ScriptContext;`) and the locked body forms (PAS-17 shell 4, `require` with dotted Context/Datum access)"),
    ("adabasic", "qr-adabasic-gap01", "adabasic", "parse",
     "`TARGET PlutusV3` (undotted), `USES VestingDatumV1`, `SPENDING CONTEXT Ctx`, `DIM ... AS ... = Ctx.Datum`, field access on the typed local, `REQUIRE ... IN Ctx.Signers`, `Ctx.ValidityStart >=`"),
    ("karda", "qr-karda-gap01", "karda", "check",
     "the locked four-part module form (`module`/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator`), `tx[`validity;`from]` view, require-membership idiom, backtick symbols"),
    ("cardalog", "qr-cardalog-gap01", "cardalog", "check",
     "the locked module form (`:- module(...)`/`use_module`/`plutus(v3)`/`export_validator`/`traversal_bound`), nested compound-term heads `claim(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...))))`, imported relations, comma conjunction, `:-` clauses"),
]

TEMPLATE = """# WORK ORDER — Lane Q-R/{lang} (route landing: accept the locked surface)

Stage W3-QR (P2, the goal's route-landing item). Worktree
`/Users/angerman/Projects/zw3rk/cabol-{wtslug}`, branch
`family/{wtslug}`; branch point = the W2-final HEAD (controller record).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read first; note the
CHANGED success criterion below).

## Mission

Make the base `{cmd}` route accept the locked FC01 surface at HEAD — the
item GAP-ANALYSIS §9 lists as "Route landing + 618-row re-verification"
and the goal §2 marks "merge late; depends on V/R/I/D/T/M forms being
final" (they now are: W1+W2 landed value/redeemer/identity/datum/fence/
arithmetic forms across all five languages). The locked fixture
`test/family/locked_fc01/family_vesting_claim.{ext}` must `{cmd}` with
**exit 0** at your branch head, its bytes unchanged.

## SUCCESS CRITERION — DIFFERENT FROM COMMON-LAWS (controller ruling)

The additive-only law holds for PROGRAM BYTES and CORPUS BEHAVIOR, with
one deliberate, controller-ruled exception that IS this lane's purpose:
**route behavior changes by design.** The fixture and the 618
accepted-pending-route corpus rows are SUPPOSED to flip from
route-rejected to parsed-clean — that direction is improvement, not
regression (the sweep's IMPROVE verdict). What must NOT change:

1. The five locked-fixture BYTES (sha256 pins — verify before/after).
2. Programs that parse clean today keep parsing clean with the SAME
   semantics: the FC00–FC07 canonical example sets per language, the
   pre-lock corpus artifacts currently recorded parsed-clean (pascard
   152 rows — run a spot subset and record exits unchanged), and every
   test/golden the language suites pin.
3. Nothing that currently REJECTS for a NON-locked-surface reason starts
   accepting (diagnostic-only spot checks: malformed programs still
   reject with their located errors).

## The locked forms to accept (per the style guide's locked register)

{forms}

Ground truth for every form: the fixture itself
(`test/family/locked_fc01/family_vesting_claim.{ext}` — read it first),
the style-guide section `sections/{lang}.md` (its "locked register"
rules), and the 770 corpus artifacts under
`examples/corpus-idiomatic/cardano-2026-08-29/` (read-only) — the W1/W2
lanes' forms are ALREADY sanctioned and implemented (do not re-implement
them; only the ROUTE must accept the spellings).

## Method constraints

1. Work in your ACL only: `src/{lang}/`, `test/{lang}/`, and your
   report `lode/language-family/gap-closure-2026-10-03/lanes/{rep}-REPORT.md`.
   If acceptance genuinely needs another package's change, STOP and
   report (controller ruling), never edit outside.
2. The route's acceptance must be PER-FORM ADDITIVE: gated on the
   locked-surface spellings (the fixture's forms), not a blanket mode
   flag. Where the grammar conflicts with a pre-lock form, the locked
   form wins ONLY when the pre-lock form was never a sanctioned
   spelling (cite the style guide when in doubt; escalate if
   ambiguous).
3. W1/W2 forms that the route already accepts stay accepted; their
   tests stay green untouched.
4. Tests to add: (a) the fixture itself `{cmd}`s exit 0 (pin it — the
   fixture path is read-only, test by invoking the route on it);
   (b) each locked form acceptance is exercised by a minimal program of
   your own writing; (c) three diagnostic spot-checks (malformed
   variants still reject located); (d) pre-lock regression: the
   FC00–FC07 canonical examples for your language still parse/compile
   with identical outcomes.
5. Corpus evidence (read-only, record in the report): run the route
   over ≥20 currently-rejected {lang} corpus artifacts (pick units
   whose VERIFICATION.md records `accepted-pending-route`); report how
   many now parse clean vs still reject (with the first-error classes
   for the rejections — the 618-row sweep will measure this exactly
   after merge; your sample predicts it).
6. Gates, serialized: `DUNE_CACHE=enabled direnv exec . dune build -j 1`;
   your language's full test dir green under `dune test -j 1
   test/{lang}/`; the failure-set check vs
   `lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`
   on the full `dune test -j 1` (one rerun for flakes; persistent new
   signatures FAIL); five fixture sha256 pins; language route sweep
   (`python3 scripts/test/family/route_sweep.py --langs {lang}` —
   IMPROVE verdicts are EXPECTED here, REGRESS fails).
7. Commits: plain messages, no trailers, never push. Report per
   COMMON-LAWS (summary, semantics table = forms accepted, test
   evidence, fixture pin check, corpus sample, uncertainties, REGISTER
   PROPOSAL noting the route-landing forms now accepted).
"""

for lang, wtslug, pkg, cmd, forms in SPECS:
    ext = {"cabol": "cabol", "pascard": "pascard", "adabasic": "abas", "karda": "karda", "cardalog": "clog"}[lang]
    rep = "QR" + lang[:1].upper() + lang[1:8]
    content = (TEMPLATE
               .replace("{lang}", lang)
               .replace("{wtslug}", wtslug)
               .replace("{cmd}", cmd)
               .replace("{forms}", forms)
               .replace("{ext}", ext)
               .replace("{rep}", rep))
    (OUT / f"WO-QR-{lang}.md").write_text(content)
    print(f"wrote WO-QR-{lang}.md (branch family/{wtslug}, report {rep}-REPORT.md)")
