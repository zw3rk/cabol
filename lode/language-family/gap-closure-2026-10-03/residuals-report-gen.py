#!/usr/bin/env python3
"""Build residuals-report.html: the 102 QR residuals, grouped by recorded
class, with live close-HEAD diagnostics and source windows."""
import json, re, html, collections, os

ROOT = "/Users/angerman/Projects/zw3rk/cabol"
COV = "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl"
SWEEP = "lode/language-family/gap-closure-2026-10-03/sweep-w3-boundary.jsonl"
OUT = os.path.join(ROOT, "lode/language-family/gap-closure-2026-10-03/residuals-report.html")

def qr_class(note):
    m = re.search(r"first-error class ([^)]+?) \(honest residual", note)
    raw = m.group(1) if m else ""
    m2 = re.search(r"(CABOL-SYNTAX-ERROR|PARSE-\d+|KARD-E\d{4}|CLOG-LC2-E-PARSE|CLOG-E\d{4}|CLG-\d+|ABAS-E\d{4}|PASC-E\d+)", raw)
    if m2:
        c = m2.group(1)
        return {"PARSE-041": "CABOL-PARSE-041"}.get(c, c)
    if "vector: empty" in raw: return "KARD-E-VECTOREMPTY"
    return "RAW-TRUNCATED"

def live_class(d):
    m = re.search(r"(CABOL-SYNTAX-ERROR|PARSE-\d+|CLOG-LC2-E-PARSE|[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-E\d{3})", d)
    if m:
        c = m.group(1)
        return {"PARSE-041": "CABOL-PARSE-041", "PASC-E2001": "PASC-E2001"}.get(c, c)
    if "vector: empty" in d: return "KARD-E-VECTOREMPTY"
    if "int_of_string" in d: return "CABOL-CRASH-INT-OF-STRING"
    return None

PHASE_LABEL = {"PARSER": "parser", "CHECKER": "checker (semantic)", "LOWERING": "lowering", "DEFECT": "compiler defect"}
CLASS_META = {
 "KARD-E2832": dict(phase="CHECKER",
   why="The locked karda module form is a closed four-part shape (KRD-03): imports, a policy lambda, exactly one purpose combinator, and an explicit exportValidator registration. The checker validates the whole module's shape before lowering anything and refuses at the module span when a part is absent — shipping a partial form would be surface without semantics, which KRD-17 prohibits.",
   accepted=("imports:`PlutusV3`VestingDatumV1;\n"
             "claimLogic:{[tx;datum]\n"
             "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
             "  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n"
             "  1b\n"
             " };\n"
             "compiledValidator:PlutusV3.spendingValidator[\n"
             "  VestingDatumV1.VestingDatum;\n"
             "  claimLogic\n"
             " ];\n"
             "PlutusV3.exportValidator[`compiledValidator;compiledValidator];"),
   accepted_note="The locked fixture's own shape (KRD-22) — route-verified: check/compile/plan/audit-normalize all accept it."),
 "KARD-E-VECTOREMPTY": dict(phase="LOWERING",
   why="List-shaped operands have no locked lowering: the membership/threshold walk starts but never materializes entries, so the vector ledger comes back empty — fail-closed (no wrong answer), but no sanctioned spelling exists for a raw list walk yet.",
   accepted=("require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
             "/ membership over tx views is the sanctioned form; a list-left\n"
             "/ operand is only legal as the KRD-08 threshold vector, consumed\n"
             "/ by a fused +/ or &/ reduction"),
   accepted_note="Raw list traversal is the R4 census class (194 bullets corpus-wide) — no accepted form until that lane lands."),
 "KARD-E2830": dict(phase="CHECKER",
   why="Combinator type references resolve through the installed module set: the imported module's constrType records must actually declare the named type, because the combinator fixes the datum's Constr tag and exact arity from that declaration. An undeclared type refuses located rather than guessing a wire shape (KRD-14).",
   accepted=("imports:`PlutusV3`VestingDatumV1;    / module that declares the type\n"
             "compiledValidator:PlutusV3.spendingValidator[\n"
             "  VestingDatumV1.VestingDatum;        / declared: tag + arity fixed\n"
             "  claimLogic\n"
             " ];"),
   accepted_note="Fix per row: provision the missing datum-module declaration (the D-S library already mines 135 modules) or import one that declares the shape."),
 "KARD-E2826": dict(phase="CHECKER",
   why="Schema-typed datum reads carry the imported record's declared field set; a read naming a key outside that set refuses located — no default, no silent omission (the datum machinery at locked_surface.ml:1186).",
   accepted="require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n/ `beneficiary must be a key the imported record declares",
   accepted_note="Fix per row: align the artifact's field name with the declared record (drift between artifact and mined module)."),
 "CABOL-SYNTAX-ERROR": dict(phase="PARSER",
   why="The locked grammar is closed: CBL-33 enumerates exactly the word-forms that parse (typed USAGEs, tagged LINKAGE, OCCURS DYNAMIC, VALIDATE SIGNATURE/TIME-RANGE, IS [NOT] OMITTED, qualified EVALUATE MATCHING…). Anything else fails at the offending token with a span — fail-closed by design, never a guessed parse.",
   accepted=("       PROCEDURE DIVISION USING SCRIPT-CONTEXT.\n"
             "       CLAIM.\n"
             "           IF VESTING-DATUM IS NOT OMITTED\n"
             "               VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM\n"
             "                   USING TX-INFO OF SCRIPT-CONTEXT\n"
             "               VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT\n"
             "                   IS AT OR AFTER DEADLINE OF VESTING-DATUM\n"
             "               ACCEPT\n"
             "           END-IF."),
   accepted_note="The CBL-33 DO block (LOCK:10-22 shape) — parses exit 0 at HEAD. Per-row sanctioned spellings are noted inside each row below."),
 "CABOL-PARSE-041": dict(phase="PARSER",
   why="Integer-spelled data levels (02..06) desugar to the nearest deeper token level; where that would change the nesting the source expresses — a 04 group parenting a 05 child — the entry refuses rather than building a silently mis-nested tree. The refusal is the honest behavior; the artifact's record must use one consistent level family.",
   accepted=("       01 VESTING-DATUM.\n"
             "          02 BENEFICIARY  PIC X(28) USAGE PAYMENT-KEY-HASH.\n"
             "          02 DEADLINE     USAGE POSIX-TIME."),
   accepted_note="One consistent family (01/02, or 01/05/10) — every child's parent is then the nearest shallower entry, and the desugar preserves it."),
 "CLOG-LC2-E-PARSE": dict(phase="PARSER",
   why="The LC2 checker's grammar is the closed locked module surface (CLG-21). Two constructs in these artifacts are outside it: the strict `<` upper bound — only `From > t` (strict lower) and `>=` (inclusive) check, because the typed route's `<` contract is pinned by an existing test — and expression arithmetic inside comparisons (`A + B`), which the mode/grounding design refuses.",
   accepted=("    tx_validity_start(TxInfo, From),\n"
             "    From >= Deadline.        % inclusive bound: checks clean (CLG-16)\n"
             "    % strict lower: From > Deadline also checks;\n"
             "    % strict UPPER (<) has no accepted spelling on the route yet"),
   accepted_note="The strict-upper `<` mirror is a recorded queued controller decision (named in the CLG-21 register row), not a lane omission — 11 of these 14 rows are exactly that Marlowe-class shape."),
 "CLG-11": dict(phase="PARSER",
   why="The Q-R wave classified these against register rule CLG-11: the bounded aggregate relations (count/2, sum/3) are not carried by the check route. At close HEAD they fail even earlier, in the LC2 parse phase — the head shapes must parse before the aggregate goal is reached.",
   accepted=("threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"
             "% the CLG-11 sanctioned shape — pending-route until the\n"
             "% aggregate relations land on the check route"),
   accepted_note="No accepted form on the route today; the register shape above is what lands with lane L2a."),
 "CLOG-E3009": dict(phase="CHECKER",
   why="A declared ::in relation argument must be bound before its goal (and no anonymous `_` in an In position). This is Mercury-style mode checking: the scheduler refuses to guess which goal should produce the value — a determinism/mode error, correctly refused (LD-D3).",
   accepted=(":- pred campaign_collection_deadline(posix_time::out) is semidet.\n"
             "% declare the producer ::out — then the call binds its value:"),
   accepted_note="Fix per row: declare the producer ::out, or bind the variable from the context head before the goal."),
 "ABAS-E2101": dict(phase="PARSER",
   why="The locked skeleton is flat REQUIRE lines (ABA-27): one VALIDATOR header with a purpose line, then REQUIRE/ACCEPT. Block and branch constructs (CASE arms, IF/END IF) are not in the grammar, so the parser fails at the identifier or closer where the unsupported construct sits.",
   accepted=("CONTRACT FamilyVestingClaim\n"
             "TARGET PlutusV3\n"
             "USES VestingDatumV1\n"
             "\n"
             "VALIDATOR Claim\n"
             "    SPENDING CONTEXT Ctx\n"
             "    DIM ClaimDatum AS VestingDatum = Ctx.Datum\n"
             "\n"
             "    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers\n"
             "    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline\n"
             "\n"
             "    ACCEPT\n"
             "END VALIDATOR\n"
             "END CONTRACT"),
   accepted_note="The ABA-27 DO skeleton — parses exit 0 at HEAD."),
 "PASC-E2001": dict(phase="PARSER",
   why="Dotted forms are closed to the locked assignment/require shapes (PAS-05 amended): the two `as` bindings and the parenthesized locked predicates. An invented dotted helper fails at its token — mint views in particular are a recorded unexercised class (PAS-11/PAS-15).",
   accepted=("  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));\n"
             "  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));\n"
             "  accept"),
   accepted_note="The locked twin predicates (PAS-05 amended) — parse on the shipped route. MintsExactlyOne has no accepted form until the mint wave (R3)."),
 "PASC-P5-E010": dict(phase="CHECKER",
   why="The checked route validates dotted fields against the locked predicate lattice; aggregate-style datum fields (a computed totalSum) are unknown forms — arithmetic beyond +/- over datum fields is a recorded PAS-15(11) gap (record, never invent).",
   accepted=("  require(Context.Tx.SignedBy(Context.RewardCred));\n"
             "  % sanctioned: locked predicates with literal/const operands;\n"
             "  % a computed aggregate field has no accepted form yet"),
   accepted_note="Fix rides the R4 census classes (aggregates/arithmetic), not a pascard parser change."),
 "CABOL-CRASH-INT-OF-STRING": dict(phase="DEFECT",
   why="Not a refusal at all: the literal parser calls int_of_string on the digit run, 9223372036854775807 (2\u00b363\u22121) overflows OCaml's 63-bit int, and the Failure escapes uncaught — no located diagnostic, no structured code, a bare crash.",
   accepted=("       MOVE 9223372036854775807 TO WS-MAX-LQ-CAP.\n"
             "       % after the defect fix: Z-range literal, parses as-is\n"
             "       % until then: a literal within \u00b1(2^62-1), or the value\n"
             "       % read from a datum/redeemer operand"),
   accepted_note="The one residual where the fix is in the compiler, not the corpus or the surface (R1 stage 0 defect item)."),
}

def row_note(cls, text):
    t = text or ""
    if cls == "CABOL-SYNTAX-ERROR":
        if "CONTAINS" in t:
            return ("the CONTAINS membership condition is not on the surface — the sanctioned spelling is "
                    "VALIDATE SIGNATURE OF <pkh> [OF <rec>] USING TX-INFO OF SCRIPT-CONTEXT (CBL-33)")
        if t.startswith("INSPECT"):
            return ("INSPECT traversal is not on the locked surface (list-traversal gap) — the sanctioned reads are the "
                    "CALL probes, e.g. CALL \"count-tx-inputs-at-script\" RETURNING WS-N")
        if "NOT GREATER THAN" in t or "NOT LESS THAN" in t:
            return ("word-form negated comparison without IS — the sanctioned spelling is "
                    "IF X IS NOT GREATER THAN Y (the IS-word forms, CBL-33)")
        if "VERIFY-" in t:
            return ("an invented VERIFY-<something> verb — non-membership is a recorded gap; restate via the count probes "
                    "(CALL \"count-\"\u2026 = 0) or record per the register"
                    )
        return "a word-form outside the CBL-33 catalogue — see the accepted block above"
    if cls == "CLOG-LC2-E-PARSE":
        if re.search(r"\w\s*<\s*\w", t):
            return ("the strict-upper `<` comparison — no accepted spelling on the check route yet (the queued `<`-routing "
                    "decision, recorded in the CLG-21 row); inclusive >= and strict From > t do check")
        if "+" in t:
            return ("expression arithmetic inside the comparison (A + B) — decompose into helper facts / separate goals; "
                    "the mode design refuses inline arithmetic")
        return "a clause form outside the CLG-21 locked surface — see the accepted block above"
    if cls == "ABAS-E2101":
        if "CASE" in t: return "CASE arms are not in the grammar — restate as flat REQUIRE lines (the skeleton has no branches)"
        if "END IF" in t: return "no IF blocks in the skeleton — remove the block; guards are flat REQUIRE lines"
        return "a construct outside the ABA-27 skeleton — the parser anchors at the identifier position; see the accepted block"
    if cls == "PASC-E2001":
        if "Mint" in t: return "mint views are a recorded unexercised class (PAS-11/PAS-15) — no accepted dotted form until the R3 mint wave"
        return "an invented dotted form — only the locked assignment/require shapes parse (PAS-05 amended)"
    if cls == "PASC-P5-E010":
        return "an aggregate-style computed datum field — outside the locked predicate lattice (PAS-15(11) recorded gap)"
    if cls == "CABOL-PARSE-041":
        return "a 05-level entry under a parent of another integer family — re-express the record into one consistent family"
    if cls == "CLOG-E3009":
        return "a ::in argument not yet bound — declare the producer ::out or bind from the context head first"
    return None

LANG_ORDER = ["karda", "cardalog", "cabol", "adabasic", "pascard"]
LANG_TITLE = {"karda": "Karda", "cardalog": "CardaLog", "cabol": "CABOL",
              "adabasic": "AdaBasic", "pascard": "PasCard"}
LANE_OF = {"KARD-E2832": "R1 / K1", "KARD-E-VECTOREMPTY": "R1 / K2", "KARD-E2830": "R1 / K3",
           "KARD-E2826": "R1 / K4", "CABOL-SYNTAX-ERROR": "R1 / C1", "CABOL-PARSE-041": "R1 / C2",
           "CLOG-LC2-E-PARSE": "R1 / L1", "CLG-11": "R1 / L2a", "CLOG-E3009": "R1 / L2b",
           "ABAS-E2101": "R1 / A1", "PASC-E2001": "R1 / P1", "PASC-P5-E010": "R1 / P1",
           "CABOL-CRASH-INT-OF-STRING": "R1 stage 0 (defect)", "RAW-TRUNCATED": "R1 stage 0"}

# ---- collect ----
EXT_LANG = {"cabol": "cabol", "pascard": "pascard", "abas": "adabasic",
            "karda": "karda", "clog": "cardalog"}
cov = {}
for line in open(os.path.join(ROOT, COV)):
    r = json.loads(line)
    if "pending" in str(r.get("state") or ""):
        cov[r["artifact"]] = qr_class(r.get("note", ""))
live = {}
for line in open(os.path.join(ROOT, SWEEP)):
    r = json.loads(line)
    if r.get("current_exit") != 0:
        live[r["artifact"]] = r.get("diagnostic", "")

rows = []
for art, qc in cov.items():
    d = live.get(art, "")
    lc = live_class(d)
    cls = qc if qc != "RAW-TRUNCATED" else (lc or "RAW-TRUNCATED")
    m = re.search(r"line (\d+), column \d+", d) or re.search(r":(\d+):\d+", d)
    ln = int(m.group(1)) if m else None
    full = os.path.join(ROOT, art)
    src = open(full, errors="replace").read().splitlines() if os.path.exists(full) else None
    snippet = errline = None
    if src:
        # E2832's live span anchors at the whole-module position (1:1) — the
        # module tail plus the diagnostic's own message is the useful view
        if ln and cls != "KARD-E2832" and 1 <= ln <= len(src):
            lo, hi = max(1, ln - 3), min(len(src), ln + 3)
            snippet = (lo, [(i, i == ln) for i in range(lo, hi + 1)]); errline = ln
        elif cls == "KARD-E2832":
            lo = max(1, len(src) - 9)
            snippet = (lo, [(i, False) for i in range(lo, len(src) + 1)])
        elif len(src) <= 30:
            snippet = (1, [(i, False) for i in range(1, len(src) + 1)])
        else:
            snippet = (1, [(i, False) for i in range(1, 11)])
    failtext = src[ln - 1].strip() if (src and ln and 1 <= ln <= len(src)) else ""
    rows.append(dict(art=art, cu=art.split("/")[-2], lang=EXT_LANG[art.rsplit(".", 1)[1]],
                     cls=cls, resolved=(qc == "RAW-TRUNCATED" and cls != "RAW-TRUNCATED"),
                     diag=d, line=ln, snippet=snippet, errline=errline, srclines=src,
                     failtext=failtext))

rows.sort(key=lambda r: (LANG_ORDER.index(r["lang"]), -{"karda":0}.get(r["lang"],0), r["cu"]))
by_lang = collections.defaultdict(lambda: collections.defaultdict(list))
for r in rows: by_lang[r["lang"]][r["cls"]].append(r)
lang_tot = {l: sum(len(v) for v in by_lang[l].values()) for l in by_lang}

E = html.escape
def snippet_html(r):
    if not r["snippet"]: return '<p class="nosrc"><em>artifact source not found on disk</em></p>'
    lo, items = r["snippet"]
    body = ""
    for i, iserr in items:
        ec = " errline" if iserr else ""
        body += f'<span class="line{ec}"><span class="ln">{i:>4}</span>  {E(r["srclines"][i-1])}\n</span>'
    if r["errline"]:
        cap = f'lines {lo}–{items[-1][0]} — failing line {r["errline"]} highlighted'
    elif r["cls"] == "KARD-E2832" and lo > 1:
        cap = 'module tail — the E2832 refusal spans the whole form; the message names the missing part'
    elif items[-1][0] == len(r["srclines"]):
        cap = 'full artifact — no span in the diagnostic'
    else:
        cap = 'artifact head — no span in the diagnostic'
    return f'<figure><pre><code>{body}</code></pre><figcaption>{E(cap)}</figcaption></figure>'

phase_of = {c: m["phase"] for c, m in CLASS_META.items()}
PHASE_STYLE = {"PARSER": "#7c4a03", "CHECKER": "#0d5c63", "LOWERING": "#3547a0", "DEFECT": "#8b1d1d"}
PHASE_NAME = {"PARSER": "parser", "CHECKER": "checker (semantic)", "LOWERING": "lowering", "DEFECT": "compiler defect"}
PHASE_ORDER = ["PARSER", "CHECKER", "LOWERING", "DEFECT"]
phase_counts = collections.Counter(phase_of.get(r["cls"], "?") for r in rows)
chips = " ".join(
    f'<span class="phase-chip" style="background:{PHASE_STYLE[p]}">{E(PHASE_NAME[p])} · {phase_counts[p]}</span>'
    for p in PHASE_ORDER if phase_counts.get(p))

bars = "".join(
    f'<div class="bar-row"><span class="bar-lang">{LANG_TITLE[l]}</span>'
    f'<div class="bar-track"><div class="bar-fill" style="width:{lang_tot[l]/max(lang_tot.values())*100:.0f}%"></div></div>'
    f'<span class="bar-n">{lang_tot[l]}</span></div>'
    for l in LANG_ORDER if l in lang_tot)

cls_table = ""
for l in LANG_ORDER:
    for c, rs in sorted(by_lang[l].items(), key=lambda kv: -len(kv[1])):
        ph = phase_of.get(c, "?")
        cls_table += (f'<tr><td>{LANG_TITLE[l]}</td><td><code>{E(c)}</code></td>'
                      f'<td><span class="phase-mini" style="background:{PHASE_STYLE.get(ph, "#666")}">{E(PHASE_NAME.get(ph, ph))}</span></td>'
                      f'<td class="n">{len(rs)}</td><td>{LANE_OF.get(c, "")}</td></tr>')

n_span = sum(1 for r in rows if r["errline"])
sections = ""
for l in LANG_ORDER:
    if l not in by_lang: continue
    sec = f'<section id="{l}"><h2>{LANG_TITLE[l]} <span class="count">{lang_tot[l]} residuals</span></h2>'
    for c, rs in sorted(by_lang[l].items(), key=lambda kv: -len(kv[1])):
        meta = CLASS_META.get(c, dict(phase="?", why="(no explanation recorded)", accepted="", accepted_note=""))
        ph = phase_of.get(c, "?")
        badge = (f'<span class="phase-badge" style="background:{PHASE_STYLE.get(ph, "#666")}">'
                 f'{E(PHASE_NAME.get(ph, ph))} phase</span>')
        sec += (f'<div class="class-card"><h3><code>{E(c)}</code> {badge} <span class="count">{len(rs)} rows</span></h3>'
                f'<div class="why"><strong>Why this is rejected (the underlying reason):</strong> {meta["why"]}</div>'
                f'<div class="accepted"><div class="acc-head">✅ Accepted / sanctioned form '
                f'<span class="phasetag">{E(PHASE_NAME.get(ph, ph))}</span></div>'
                f'<pre class="acc">{E(meta["accepted"])}</pre>'
                f'<p class="acc-note">{meta["accepted_note"]}</p></div>')
        for r in sorted(rs, key=lambda r: r["cu"]):
            badge2 = (' <span class="trunc">ledger class was a truncated dump — resolved live</span>'
                      if r["resolved"] else "")
            span = f' · line {r["line"]}' if r["line"] else ' · no span'
            rn = row_note(c, r.get("failtext"))
            rnote = (f'<p class="rownote"><strong>At the failing line:</strong> <code>{E(r["failtext"][:110])}</code>'
                     f'{"…" if len(r.get("failtext", "")) > 110 else ""} → {E(rn)}</p>') if rn else ""
            sec += (f'<details class="row"><summary>{E(r["cu"])}{E(span)}</summary>'
                    f'<p class="diag"><strong>Route output at close HEAD:</strong> '
                    f'<code>{E(r["diag"][:400])}{"…" if len(r["diag"]) > 400 else ""}</code>{badge2}</p>'
                    f'{rnote}'
                    f'<p class="path">{E(r["art"])}</p>{snippet_html(r)}</details>')
        sec += '</div>'
    sections += sec + "</section>"

html_doc = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CABOL family — the 102 route residuals, class by class</title>
<style>
:root {{ --ink:#1a2233; --mut:#5b6577; --line:#dfe3ea; --acc:#0d5c63; --err:#b3261e; --bg:#f7f8fa; --card:#fff; }}
* {{ box-sizing:border-box }}
body {{ margin:0; font:16px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Helvetica,Arial,sans-serif; color:var(--ink); background:var(--bg); }}
header {{ background:linear-gradient(135deg,#0d3b3e,#0d5c63 55%,#117a82); color:#fff; padding:40px clamp(20px,6vw,72px); }}
header h1 {{ margin:0 0 6px; font-size:clamp(22px,3.4vw,34px); line-height:1.2 }}
header p {{ margin:4px 0; max-width:74ch; color:#dff2f3 }}
header .meta {{ margin-top:14px; font-size:13px; color:#bfe4e6 }}
main {{ padding:28px clamp(16px,5vw,64px) 64px; max-width:1180px; margin:0 auto }}
h2 {{ font-size:22px; margin:38px 0 12px; border-bottom:2px solid var(--acc); padding-bottom:6px }}
h2 .count, h3 .count {{ float:right; font-size:13px; font-weight:600; color:#fff; background:var(--acc); border-radius:999px; padding:2px 10px; margin-top:4px }}
.grid {{ display:grid; grid-template-columns:repeat(auto-fit,minmax(250px,1fr)); gap:18px; margin:18px 0 }}
.stat {{ background:var(--card); border:1px solid var(--line); border-radius:10px; padding:14px 16px }}
.stat b {{ font-size:26px; display:block; color:var(--acc) }}
.stat span {{ color:var(--mut); font-size:13px }}
.bar-row {{ display:flex; align-items:center; gap:10px; margin:7px 0 }}
.bar-lang {{ width:76px; font-weight:600; font-size:14px }}
.bar-track {{ flex:1; background:#e8ecf1; border-radius:6px; height:16px; overflow:hidden }}
.bar-fill {{ height:100%; background:linear-gradient(90deg,#117a82,#0d5c63) }}
.bar-n {{ width:30px; text-align:right; font-variant-numeric:tabular-nums; font-weight:600 }}
table {{ border-collapse:collapse; width:100%; background:var(--card); border:1px solid var(--line); border-radius:10px; overflow:hidden; font-size:14px }}
th,td {{ text-align:left; padding:8px 10px; border-bottom:1px solid var(--line); vertical-align:top }}
th {{ background:#eef3f5; font-size:12.5px; text-transform:uppercase; letter-spacing:.04em; color:var(--mut) }}
td.n {{ text-align:right; font-variant-numeric:tabular-nums; font-weight:700 }}
.class-card {{ background:var(--card); border:1px solid var(--line); border-left:4px solid var(--acc); border-radius:10px; padding:16px 18px; margin:16px 0 }}
.class-card h3 {{ margin:0 0 8px; font-size:16.5px }}
.lane {{ font-size:14px; color:var(--mut); background:#f0f5f6; border-radius:8px; padding:8px 12px }}
details.row {{ margin:10px 0; border:1px solid var(--line); border-radius:8px; background:#fbfcfd }}
details.row summary {{ cursor:pointer; padding:8px 12px; font-family:ui-monospace,SFMono-Regular,Menlo,monospace; font-size:13.5px }}
details.row[open] summary {{ border-bottom:1px solid var(--line) }}
.diag, .path {{ margin:8px 12px; font-size:13px; word-break:break-all }}
.what {{ margin:10px 12px 2px; font-size:14px; background:#f2f7f4; border-radius:8px; padding:8px 12px }}
.diag code {{ background:#fdecec; color:var(--err); padding:1px 5px; border-radius:4px }}
.trunc {{ color:var(--err); font-size:12px }}
figure {{ margin:8px 12px 12px }}
pre {{ background:#101828; color:#dbe4f0; border-radius:8px; padding:12px 14px; overflow-x:auto; font-size:12.8px; line-height:1.5 }}
pre code {{ font-family:ui-monospace,SFMono-Regular,Menlo,monospace; white-space:pre }}
.ln {{ color:#5d6b85; user-select:none }}
.errline {{ background:#4d1d1b; color:#ffd9d6; border-left:3px solid var(--err); padding-left:6px; margin-left:-9px }}
.phase-chip {{ display:inline-block; color:#fff; font-size:13px; font-weight:600; border-radius:999px; padding:5px 14px; margin:4px 8px 4px 0 }}
.phase-badge {{ display:inline-block; color:#fff; font-size:11.5px; font-weight:700; text-transform:uppercase; letter-spacing:.05em; border-radius:6px; padding:2px 9px; vertical-align:2px }}
.phase-mini {{ display:inline-block; color:#fff; font-size:11px; font-weight:600; border-radius:5px; padding:1px 7px }}
.why {{ font-size:14.5px; background:#fdf6ec; border:1px solid #ecd9b8; border-radius:8px; padding:10px 14px; margin:10px 0 }}
.accepted {{ margin:10px 0 6px; border:1px solid #bfe0d4; border-radius:10px; overflow:hidden }}
.acc-head {{ background:#e8f5ef; color:#0b4b3f; font-weight:700; font-size:13.5px; padding:7px 12px }}
.acc-head .phasetag {{ float:right; font-weight:600; font-size:11.5px; color:#0b4b3f; opacity:.75; text-transform:uppercase; letter-spacing:.04em }}
pre.acc {{ background:#f4faf7; color:#123a31; margin:0; border-radius:0; font-size:13px }}
.acc-note {{ font-size:13px; color:var(--mut); margin:0; padding:7px 12px; background:#fbfefc; border-top:1px solid #d9eee5 }}
.rownote {{ margin:8px 12px; font-size:13.5px; background:#fff8f0; border:1px solid #ecdcc8; border-radius:8px; padding:8px 12px }}
.rownote code {{ background:#fdecec; color:var(--err); padding:1px 5px; border-radius:4px }}
figcaption {{ color:var(--mut); font-size:12px; margin-top:4px }}
.nosrc {{ margin:8px 12px; color:var(--err) }}
section.open {{ background:var(--card); border:1px solid var(--line); border-radius:10px; padding:18px 22px }}
section.open ul {{ padding-left:20px }} section.open li {{ margin:6px 0 }}
footer {{ color:var(--mut); font-size:13px; padding:22px clamp(16px,5vw,64px); border-top:1px solid var(--line) }}
code.inline {{ background:#eef1f5; padding:1px 5px; border-radius:4px; font-size:.92em }}
</style></head><body>
<header>
<h1>The 102 route residuals — every class, every row, with source</h1>
<p>After the GAP-CLOSURE 2026-10-03 campaign closed (2026-10-05, HEAD dc16389fb), 516 of the 618
accepted-pending-route corpus artifacts flipped to <code class="inline">accepted</code> on the shipped base
routes. The remaining <strong>102</strong> are honest capability gaps: each still route-rejects, each carries
a recorded first-error class, and each is a work item in the
<code class="inline">RESIDUAL-CLOSURE-2026-10-05</code> continuation goal (R1 lanes K1–P1).</p>
<p class="meta">Generated 2026-10-05 · classes from the coverage ledger's QR notes ·
diagnostics re-derived live at close HEAD by the durable sweep (no truncation; {n_span}/102 rows carry a
source span) · error semantics verified against source, file:line cited per class</p>
</header>
<main>
<div class="grid">
<div class="stat"><b>102</b><span>residual artifacts across 5 languages (13.2% of the 770-row corpus)</span></div>
<div class="stat"><b>516</b><span>flipped to accepted by the Q-R route landing</span></div>
<div class="stat"><b>{len({r["cls"] for r in rows})}</b><span>distinct first-error classes after live re-derivation</span></div>
<div class="stat"><b>{n_span}</b><span>rows with a located failing line (highlighted below)</span></div>
<div class="stat"><b>1</b><span>internal crash — uncaught int_of_string (defect class, see CABOL section)</span></div>
</div>
<h2>Where they refuse — pipeline phase per class</h2>
<p style="color:var(--mut);font-size:14px">Every residual is a <em>correct, located refusal</em> except one
(the CABOL literal crash). The phase tells you which stage of the pipeline refuses — and therefore where the
fix lives: parser-phase rows are mostly corpus re-expression into sanctioned spellings, checker-phase rows are
missing declarations or mode fixes, lowering rows are genuinely missing features.</p>
{chips}
<h2>Distribution by language</h2>
{bars}
<h2>Class index (with continuation-goal lane)</h2>
<table><thead><tr><th>Language</th><th>Class</th><th>Phase</th><th>Rows</th><th>Lane</th></tr></thead>
<tbody>{cls_table}</tbody></table>
{sections}
<section class="open" id="beyond">
<h2 style="border:none;margin-top:0">Beyond the 102 — the other recorded open items at close</h2>
<p>Not corpus rows, but recorded gaps the continuation goal also closes (its §0 items 2–6):</p>
<ul>
<li><strong>Lowering gates (3):</strong> cardalog <code class="inline">compile</code> on locked modules (CLOG-LOCKED-ROUTE), cabol <code class="inline">IS [NOT] OMITTED</code> compile-lowering (CBL-33 boundary a), adabasic initialized <code class="inline">DIM</code> gate (ABAS-E2279, datum modules).</li>
<li><strong>Remaining purposes (4):</strong> MINTING (incl. karda's declined-with-record combinator — policy leg first), CERTIFYING, VOTING, PROPOSING; the identity-from-context (FAM-2) law unchanged.</li>
<li><strong>Never-backlogged census classes:</strong> script parameterization (583 bullets), list traversal (194), mint-field views (177), map operations (145), reference-input access (126), positional I/O (101), bytestring remainder (79), higher-order callbacks (109 — recorded re-derivation posture, CC-0238).</li>
<li><strong>CC-0125 Hydra deposit.ak carve</strong> — never dispositioned; absent from the ledger entirely.</li>
<li><strong>Corpus closure:</strong> H-3 conventions apply (118/76/103), VERIFICATION re-baselines (N-1, CU-045/057), register collision renumber (PAS-23 ×2, CLG-20 ×2) with citation audit, N-3 CU-128 karda fence flag.</li>
</ul>
</section>
</main>
<footer>
Sources: corpus-idiomatic/cardano-2026-08-29/coverage.jsonl (QR notes, per-row classes) ·
gap-closure-2026-10-03/sweep-w3-boundary.jsonl (live diagnostics at close HEAD dc16389fb) ·
error semantics verified at src/karda/locked_surface.ml:118,1186,1463-1474,1636-1640 · src/parser/parser.mly (qr_check_level_shape) ·
src/cardalog/locked_surface.ml:1044-1062 · src/cardalog/bounded_auth_plan.ml:139 · src/adabasic/syntax_for_parser.ml:36-131 ·
src/pascard/parse_checked.ml:373 · close report gap-closure-2026-10-03/CLOSE-REPORT.md · goal RESIDUAL-CLOSURE-2026-10-05.goal
</footer></body></html>"""

open(OUT, "w").write(html_doc)
print(f"wrote {OUT}: {len(rows)} rows, {n_span} spanned, {len(html_doc)//1024} KB")
unk = {r["cls"] for r in rows} - set(CLASS_META)
print("unexplained:", unk or "none")
