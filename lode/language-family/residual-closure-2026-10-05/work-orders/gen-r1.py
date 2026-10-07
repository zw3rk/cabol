#!/usr/bin/env python3
"""Generate the R1 residual work orders (plus the defect ticket) for
RESIDUAL-CLOSURE-2026-10-05 from the coverage ledger + the live close-HEAD
sweep diagnostics. Row assignment uses the same qr_class logic as
gap-closure-2026-10-03/residuals-report-gen.py (single source of truth for
the class split)."""
import json, re, os
from collections import defaultdict

ROOT = "/Users/angerman/Projects/zw3rk/cabol"
COV = f"{ROOT}/corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
SWEEP = f"{ROOT}/lode/language-family/gap-closure-2026-10-03/sweep-w3-boundary.jsonl"
OUT = f"{ROOT}/lode/language-family/residual-closure-2026-10-05/work-orders"


def qr_class(note):
    m = re.search(r"first-error class ([^)]+?) \(honest residual", note)
    raw = m.group(1) if m else ""
    m2 = re.search(r"(CABOL-SYNTAX-ERROR|PARSE-\d+|KARD-E\d{4}|CLOG-LC2-E-PARSE|CLOG-E\d{4}|CLG-\d+|ABAS-E\d{4}|PASC-E\d+)", raw)
    if m2:
        c = m2.group(1)
        return {"PARSE-041": "CABOL-PARSE-041"}.get(c, c)
    if "vector: empty" in raw:
        return "KARD-E-VECTOREMPTY"
    return "RAW-TRUNCATED"


rows = [json.loads(l) for l in open(COV)]
sweep = {}
for line in open(SWEEP):
    d = json.loads(line)
    sweep[d["artifact"]] = d

res = [r for r in rows if "honest residual" in r.get("note", "")]
by_class = defaultdict(list)
for r in res:
    by_class[qr_class(r["note"])].append(r)

assert len(res) == 102, f"expected 102 residual rows, saw {len(res)}"
counts = {k: len(v) for k, v in sorted(by_class.items())}
expected = {
    "KARD-E2832": 17, "KARD-E-VECTOREMPTY": 14, "KARD-E2830": 13, "KARD-E2826": 9,
    "CLOG-LC2-E-PARSE": 14, "CLG-11": 4, "CLOG-E3009": 2,
    "CABOL-SYNTAX-ERROR": 13, "CABOL-PARSE-041": 10, "CABOL-CRASH-INT-OF-STRING": 1,
    "ABAS-E2101": 3, "PASC-E2001": 1, "PASC-P5-E010": 1,
}
# the crash + P5-E010 classes resolve from the LIVE sweep diagnostics, not the
# stale note text (two ledger rows carried truncated dumps)
for cls in [c for c in list(by_class) if c == "RAW-TRUNCATED"]:
    group = by_class[cls]
    for r in list(group):
        live = sweep.get(r["artifact"], {}).get("diagnostic", "")
        if "int_of_string" in live:
            group.remove(r); by_class["CABOL-CRASH-INT-OF-STRING"].append(r)
        elif "PASC-P5-E010" in live:
            group.remove(r); by_class["PASC-P5-E010"].append(r)
    del by_class[cls]
assert {k: len(v) for k, v in by_class.items()} == expected, \
    f"class split mismatch: {sorted((k, len(v)) for k, v in by_class.items())}"


def span_of(r):
    live = sweep.get(r["artifact"], {})
    d = live.get("diagnostic", "")
    m = re.search(r"line (\d+), column (\d+)", d)
    if m:
        return f"line {m.group(1)} col {m.group(2)}"
    return "no live span"


def first_line(r):
    live = sweep.get(r["artifact"], {}).get("diagnostic", "")
    return (live.split(": ", 1)[1][:160] + "…") if ": " in live else live[:160]


def row_table(group):
    out = ["| unit | artifact (language file) | live span | first error (close HEAD) |",
           "|------|--------------------------|-----------|---------------------------|"]
    for r in sorted(group, key=lambda x: x["unit_id"]):
        art = r["artifact"]
        short = art.split("/")[-1]
        out.append(f"| [{r['unit_id']}]({art}) | `{short}` | {span_of(r)} | {first_line(r)} |")
    return "\n".join(out)


REPORT = "lode/language-family/gap-closure-2026-10-03/residuals-report.html"

LANES = [
    # (slug, file, title, class list, language, mission, guidance)
    ("k1", "WO-K1.md", "K1 — karda KARD-E2832 ×17", ["KARD-E2832"], "karda",
     "karda module-shape residuals: prove each E2832 refusal correct-or-gap and close each row",
     """Diagnosis (residuals-report class card): the checker validates the locked
four-part module shape (KRD-03/KRD-22: `imports:` / policy lambda / exactly
one purpose combinator / `exportValidator`) before lowering and refuses at
the module span (1:1) when a part is absent.

Per row, decide which holds:
- **artifact drift** (a part is missing/malformed in the artifact): rewrite
  the artifact to the locked four-part shape (sanctioned form = the KRD-22
  DO block on the class card). Row flips to `accepted` when `karda check`
  exits 0 on the rewritten artifact.
- **correct posture** (the artifact's intent cannot be expressed without a
  part that no sanctioned spelling covers, e.g. a second purpose): keep the
  refusal, sharpen the row's note to name the exact missing form and the
  register row that forbids it. Row becomes `recorded-gap`.
Never make the checker accept a partial module (KRD-17: no surface without
semantics).""",),
    ("k2", "WO-K2.md", "K2 — karda vector-empty ×14", ["KARD-E-VECTOREMPTY"], "karda",
     "karda list-traversal residuals: prove the class boundary and record the R4-pending posture",
     """Diagnosis (class card): list-shaped operands have no locked lowering —
the vector ledger comes back empty (fail-closed). Raw list traversal is the
R4 census class (194 bullets corpus-wide); **this lane does NOT ship it.**

Per row:
- prove the row fails exactly on the list-traversal boundary (no second
  bug hiding under it) — record the evidence line;
- where the artifact's list use can be re-expressed with the sanctioned
  membership/threshold forms (`(x) in tx`signatories`, KRD-08 fused `+/` or
  `&/` reductions), rewrite it and flip to `accepted`;
- where the artifact genuinely needs raw traversal, keep the refusal and
  sharpen the note to: vector-empty, blocked by R4 list-traversal, naming
  the artifact's offending operand. Row becomes `recorded-gap`.""",),
    ("k3", "WO-K3.md", "K3 — karda KARD-E2830 ×13", ["KARD-E2830"], "karda",
     "karda undeclared-type residuals: provision or import the datum-module declaration per row",
     """Diagnosis (class card): combinator type references resolve through the
imported module set's `constrType` records; an undeclared type refuses
located (KRD-14) because the combinator fixes the Constr tag + arity from
that declaration.

Per row, in preference order:
- **import an existing module** that already declares the shape (the D-S
  library mines 135 datum modules — find the matching one), rewrite the
  artifact's `imports:` line; flip to `accepted`;
- **provision a missing declaration** when no mined module declares the
  shape and the register sanctions adding one (datum-module additions land
  inside the karda module-set paths in your ACL); flip to `accepted`;
- otherwise `recorded-gap` naming the undeclared type and why no
  declaration can exist on the locked surface.""",),
    ("k4", "WO-K4.md", "K4 — karda KARD-E2826 ×9", ["KARD-E2826"], "karda",
     "karda schema-field residuals: align artifact field names with declared records",
     """Diagnosis (class card): schema-typed datum reads carry the imported
record's declared field set; a read naming a key outside that set refuses
located (locked_surface datum machinery) — no default, no silent omission.

Per row: align the artifact's field reads with the fields the imported
record actually declares (the drift is artifact-side in the recorded
cases); where the record genuinely lacks a field the artifact needs and
the register sanctions extending the mined module, extend it (ACL paths);
otherwise `recorded-gap` naming the field and the declared set it misses.""",),
    ("l1", "WO-L1.md", "L1 — cardalog CLOG-LC2-E-PARSE ×14", ["CLOG-LC2-E-PARSE"], "cardalog",
     "cardalog LC2 parse residuals: decompose arithmetic rows; record the strict-`<` routing decision",
     """Diagnosis (class card): the LC2 checker grammar is the closed locked
module surface (CLG-21). Two constructs in these artifacts sit outside it:
the strict `<` upper bound (only `From > t` strict-lower and `>=` inclusive
check — the typed route's `<` contract is pinned by an existing test) and
expression arithmetic inside comparisons (`A + B`).

Per row:
- **arithmetic rows** (the `A + B` shape): decompose into helper facts
  (sanctioned; see the class card), rewrite, flip to `accepted`;
- **strict-`<` rows** (the Marlowe-class shape, ~11 rows): DO NOT ship a
  `<` spelling — that is the queued controller routing decision named in
  the CLG-21 register row. Verify the row is exactly that shape, sharpen
  its note to name the pending decision, mark `recorded-gap`;
- any row that is neither: root-cause individually, same terminal-state
  law.""",),
    ("l2a", "WO-L2a.md", "L2a — cardalog CLG-11 ×4", ["CLG-11"], "cardalog",
     "cardalog aggregate relations: land count/2 and sum/3 on the check route",
     """Diagnosis (class card): the bounded aggregate relations (`count/2`,
  `sum/3`) are not carried by the check route; at close HEAD these rows
  fail even earlier (LC2 parse — the head shapes must parse before the
  aggregate goal is reached).

This lane SHIPS the aggregate relations per the CLG-11 register shape
  (`threshold_met(Count) :- count(present(_), Count), 2 <= Count.`):
1. make the rows' head shapes parse on the locked LC2 grammar (additive,
   per-form gated — if a head construct needs new surface, that surface
   lands in this lane's ACL with a register proposal);
2. implement `count/2` and `sum/3` as bounded aggregate relations on the
   check route with mode-correct semantics (determinism, modes per LD-D3);
3. value-level tests: concrete counts/sums through check, plus located
   refusals for unbounded/mis-moded uses;
4. rewrite the four artifacts to the sanctioned shape; flip rows to
   `accepted` (or `recorded-gap` with the exact remaining blocker).""",),
    ("l2b", "WO-L2b.md", "L2b — cardalog CLOG-E3009 ×2", ["CLOG-E3009"], "cardalog",
     "cardalog mode-error residuals: bind the ::in arguments per row",
     """Diagnosis (class card): a declared `::in` relation argument must be
bound before its goal (and no anonymous `_` in an In position) —
Mercury-style mode checking (LD-D3), correctly refused.

Per row (artifact-side fixes): declare the producer `::out`, or bind the
variable from the context head before the goal; rewrite the artifact and
flip to `accepted`. If a row's producer genuinely has no sanctioned
producer form, `recorded-gap` naming the relation and the missing producer
surface.""",),
    ("c1", "WO-C1.md", "C1 — cabol CABOL-SYNTAX-ERROR ×13", ["CABOL-SYNTAX-ERROR"], "cabol",
     "cabol unsupported-construct residuals: re-express each row to its CBL-33 sanctioned spelling",
     """Diagnosis (class card): the locked grammar is closed (CBL-33 word-forms);
anything else fails at the offending token with a span.

Per row, use the report's per-row failing-line → sanctioned-spelling notes
(each row detail in the report carries one). Known patterns:
- `IF … CONTAINS <pkh>` → `VALIDATE SIGNATURE OF … USING TX-INFO OF
  SCRIPT-CONTEXT`;
- `INSPECT TX-INPUT` (×5) → CALL count-probes — the list-traversal R4
  census class: rows needing it become `recorded-gap` naming
  list-traversal;
- `IF X NOT GREATER THAN …` → add the missing `IS`;
- every other row: map to its CBL-33 DO form or record the gap.
Re-express the artifact (provenance note in its VERIFICATION.md), flip to
`accepted` on `cabol parse` exit 0, else `recorded-gap` naming the exact
unsupported construct.""",),
    ("c2", "WO-C2.md", "C2 — cabol CABOL-PARSE-041 ×10", ["CABOL-PARSE-041"], "cabol",
     "cabol level-family residuals: one consistent record level family per artifact",
     """Diagnosis (class card): integer-spelled data levels (02..06) desugar to
the nearest deeper token level; where that changes the nesting the source
expresses, the entry refuses (PARSE-041).

Per row (artifact-side): re-express the record with one consistent level
family (01/02, or 01/05/10) so every child's parent is the nearest
shallower entry; flip to `accepted` on parse exit 0. No grammar change is
expected — if a row cannot be re-expressed without changing its meaning,
`recorded-gap` naming the nesting the desugar cannot preserve.""",),
    ("cd", "WO-CD.md", "CD — cabol defect: uncaught int_of_string (CU-130)", ["CABOL-CRASH-INT-OF-STRING"], "cabol",
     "defect ticket: located refusal (or Z-parse) for out-of-range integer literals",
     """The one defect-class residual (R1 stage-0 defect item): `MOVE
9223372036854775807` (2⁶³−1) crashes the cabol literal path with an
uncaught OCaml `int_of_string` — a 63-bit host int cannot hold it. A
compiler must never crash on source text.

Fix (this lane owns the choice, justify it):
- **preferred**: Z-parse integer literals (the pipeline's integer carrier
  supports bignums if the lowering does) so 2⁶³−1 parses with its exact
  value; **or**
- **located refusal**: emit a proper located diagnostic naming the range
  boundary (±2⁶²−1 on the int path) instead of the crash.
Either way: value-level tests at the exact literal, ±(2⁶²−1),
±(2⁶³−1), and a located-diagnostic test for whichever side refuses.
Then disposition CU-130 per the chosen fix (rewrite the artifact's literal
if it must stay in range — the row note names ±2^62−1 as the interim
sanctioned range).""",),
    ("a1", "WO-A1.md", "A1 — adabasic ABAS-E2101 ×3", ["ABAS-E2101"], "adabasic",
     "adabasic block-construct residuals: re-express to the flat ABA-27 skeleton",
     """Diagnosis (class card): the locked skeleton is flat REQUIRE lines
(ABA-27); block/branch constructs (CASE arms, IF/END IF) are not in the
grammar.

Per row (artifact-side): re-express the artifact's CASE/END-IF logic as
flat REQUIRE lines per the ABA-27 DO skeleton on the class card; flip to
`accepted` on `adabasic parse` exit 0. Rows whose logic cannot flatten
without losing meaning: `recorded-gap` naming the branch construct.""",),
    ("p1", "WO-P1.md", "P1 — pascard residuals ×2", ["PASC-E2001", "PASC-P5-E010"], "pascard",
     "pascard residuals: dotted-form re-expression + the invented-aggregate-field row",
     """Two rows, two different classes:

1. **PASC-E2001** (parser): dotted forms are closed to the locked
   assignment/require shapes (PAS-05 amended — two `as` bindings, the
   parenthesized locked predicates). Re-express the artifact's invented
   dotted helper to a sanctioned shape; flip to `accepted` on parse
   exit 0.
2. **PASC-P5-E010** (checker): `require Datum.totalSum >= Datum.goal`
   reads an invented aggregate field (PAS-15(11)). Either re-express with
   the declared fields / a sanctioned aggregate view, or — if mint/datum
   aggregate views are the unshipped R3 capability the row needs —
   `recorded-gap` naming the aggregate view class and PAS-15(11).""",),
]

common = open(f"{OUT}/COMMON-LAWS.md").read() if os.path.exists(f"{OUT}/COMMON-LAWS.md") else ""

# Real-path ACL map (script-gate lesson from the last campaign: cabol has no
# src/cabol/ — the cabol substrate is src/parser/ + src/cps/ + root test
# files; family languages live in src/<lang>/ + test/<lang>/).
ACL_SRCTEST = {
    "karda": "`src/karda/`, `test/karda/`",
    "cardalog": "`src/cardalog/`, `test/cardalog/`",
    "adabasic": "`src/adabasic/`, `test/adabasic/`",
    "pascard": "`src/pascard/`, `test/pascard/`",
    # cabol substrate per the W1 V-C ruling: parser/cps + root test files
    "cabol": "`src/parser/`, `src/cps/`, `src/test_move_parse.ml`, and the root cabol test files `test/test_call_cps.ml`, `test/test_call_statement.ml`, `test/test_features.ml` (extend, never weaken)",
}
ACL_NONE = {
    # artifact-only lanes: no compiler surface is expected to change
    "c2": "none — this lane is artifact re-expression only. If you believe a "
          "grammar change is required, STOP and record the blocker in your "
          "report (controller ruling); do not edit compiler sources.",
}

for slug, fname, title, classes, lang, mission, guidance in LANES:
    group = []
    for c in classes:
        group.extend(by_class[c])
    srctest = ACL_NONE.get(slug) or (
        ACL_SRCTEST[lang] + " (surface/tests, only where your guidance "
        "sanctions implementation work; artifact-only rows need neither)")
    wo = f"""# WORK ORDER — Lane {title}

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-{slug}-res01`, branch
`family/{slug}-res01`; branch point = the R0 baseline HEAD (controller
record). Common laws: `work-orders/COMMON-LAWS.md` (binding — read it
first). Your row input: the class cards + per-row source windows in
`{REPORT}` (worktree-root-relative; read your lane's class card(s) and every row detail first).

## Mission

{mission}

## Your rows ({len(group)})

{row_table(group)}

Live spans/diagnostics are from the close-HEAD sweep
(`gap-closure-2026-10-03/sweep-w3-boundary.jsonl`); re-run the route on
each artifact in your worktree to confirm before and after.

## Class guidance

{guidance}

## ACL (hard)

Write ONLY inside your worktree, ONLY:
- {srctest};
- the artifact files of YOUR rows above under
  `examples/corpus-idiomatic/cardano-2026-08-29/` and their unit
  `VERIFICATION.md`/`LIMITATIONS.md` sections (per-row provenance note
  required for every touched file: what changed and why, one line, appended
  under a lane-keyed heading `## R1 {slug.upper()} provenance` — some units
  are shared with sibling lanes; keyed headings keep merges mechanical);
- your report `lode/language-family/residual-closure-2026-10-05/lanes/{slug.upper()}-REPORT.md`;
- your per-row dispositions `lode/language-family/residual-closure-2026-10-05/lanes/{slug.upper()}-dispositions.json`
  (array of {{unit_id, artifact, disposition: "accepted"|"recorded-gap", note,
  provenance}} — the controller applies the ledger flip scripted from this).

Never touch: `corpus-idiomatic/` (controller-only ledgers), any other
lane's rows, the five locked fixtures (`test/family/locked_fc01/`,
byte-frozen), `flake.nix`, `migration-ledger.json`, other languages'
sources, or
`lode/language-family/corpus-translation-2026-09-17/sections/*.md`
(register files are controller-owned — propose, never edit).

## Definition of done (per row + per lane)

Per row: a terminal state — `accepted` (route exits 0 on the rewritten
artifact, provenance noted) or `recorded-gap` (note sharpened to name the
exact blocking form — a class, not a diagnostic dump — and, where known,
the stage that unblocks it). No row keeps a bare "honest residual" note.

Per lane: value-level tests for any new surface (never structural smoke),
located-diagnostic tests for any new refusal, the fixture pin check
before/after, your language's route sweep with 0 REGRESS (your own rows
flipping to accepted show as IMPROVE — expected), serialized
build/test green, the report per COMMON-LAWS with the REGISTER PROPOSAL,
and the dispositions file. Honesty law: a plainly-recorded correct
posture is acceptable work; a forced flip or a weakened gate never is.
"""
    open(f"{OUT}/{fname}", "w").write(wo)
    print(f"{fname}: {len(group)} rows ({', '.join(classes)})")

print("\nclass split verified == goal §0.1 breakdown:",
      {k: len(v) for k, v in sorted(by_class.items())} == expected)
