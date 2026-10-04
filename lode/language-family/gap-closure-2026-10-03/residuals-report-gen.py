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

CLASS_EXPLAIN = {
 "KARD-E2832": ("locked four-part module form incomplete (KRD-03)",
   "The karda checker refuses an artifact whose module form is missing one of the four locked parts: a policy "
   "lambda (<code>name:{[tx;datum] require[&quot;msg&quot;;cond]; 1b};</code>), exactly one purpose combinator "
   "(<code>spendingValidator</code>/<code>rewardingValidator</code>), or the explicit "
   "<code>exportValidator</code> registration. The refusal is located at the whole-module span "
   "(src/karda/locked_surface.ml:1463-1474, 1636-1640). All 17 artifacts predate the locked form — the live "
   "diagnostic names exactly which part is missing per row (most: no purpose combinator applied).",
   "R1 lane K1 — prove per row whether re-expression into the four-part form is faithful (corpus-side, with "
   "provenance) or whether the posture should be recorded-gap; no checker change is sanctioned."),
 "KARD-E-VECTOREMPTY": ("vector walk yields no entries",
   "The harness-level diagnostic <code>karda vector: empty</code>: the artifact's membership/threshold walk "
   "starts but never materializes entries — a list-shaped operand has no locked lowering on the route, so the "
   "vector ledger stays empty. No structured error code is attached (a recorded tooling gap).",
   "R1 lane K2 — root-cause the vector walk per artifact; expected split between list-traversal surface gaps "
   "(the R4 census class, 194 bullets corpus-wide) and per-row re-expression."),
 "KARD-E2830": ("undeclared type at the combinator",
   "The purpose combinator names a datum-module type the installed module set does not declare: "
   "<code>KARD-E2830 … type T is not declared by the imported module M (KRD-14)</code> — imports resolve "
   "through the installed set and an unknown type refuses located rather than guessing a shape. The live "
   "messages name both the missing type and the module's actually-declared fields.",
   "R1 lane K3 — datum-module provisioning (the D-S schema library mines 135 modules, 122 recorded shapes; "
   "wire the missing declarations) or recorded-gap where the module genuinely does not exist."),
 "KARD-E2826": ("unknown datum key at a schema-typed read",
   "A <code>datum`field</code> read names a key the declared record does not carry; schema-typed reads refuse "
   "located instead of returning a default (src/karda/locked_surface.ml:1186).",
   "R1 lane K4 — align the artifact's field names with the declared record (drift between artifact and the "
   "mined datum module)."),
 "CABOL-SYNTAX-ERROR": ("general parse refusal (spanned)",
   "The base parse route rejects the artifact at a source span: the artifact uses surface beyond even the "
   "Q-R-landed locked set. CBL-33 covers tagged positional LINKAGE, typed USAGEs, OCCURS DYNAMIC, the "
   "VALIDATE forms, IS [NOT] OMITTED, and qualified EVALUATE MATCHING — anything else still refuses, with "
   "the span pointing at the offending token.",
   "R1 lane C1 — classify each span against the CBL-33 catalogue; expected split between a small set of "
   "missing forms worth shipping and per-row re-expression into landed spellings."),
 "CABOL-PARSE-041": ("mixed level-number family in one record",
   "Integer-spelled data levels (02..06) desugar to the nearest deeper token level; where that desugar would "
   "change the nesting the source integers express — e.g. a level-04 group parenting a level-05 child — the "
   "entry is refused with PARSE-041 rather than accepted with a silently mis-nested tree "
   "(src/parser/parser.mly, qr_check_level_shape; CBL-33 boundary (a)).",
   "R1 lane C2 — per row: re-express the record into an internally consistent family (01/02/03 or 01/05/10) "
   "or record the mixed-family posture; the refusal itself is the honest behavior, no parser change."),
 "CLOG-LC2-E-PARSE": ("locked-check parse phase refusal",
   "The LC2 locked checker's parse phase rejects the clause forms before mode-flow or grounding run "
   "(src/cardalog/bounded_auth_plan.ml:139). The artifact's head/compound shapes sit outside the check-landed "
   "locked module surface (CLG-21).",
   "R1 lane L1 — map each refusal to the CLG-21 catalogue; expected concentration on a few head shapes "
   "(non-spending-purpose constructors are a known pending-route class, CLG-15/CLG-22)."),
 "CLG-11": ("aggregate relations not on the check route (now failing earlier, at parse)",
   "The Q-R wave classified these rows against register rule CLG-11 — the bounded aggregate forms "
   "(<code>count/2</code>, <code>sum/3</code>) that the check route does not carry. At close HEAD the live "
   "route fails even earlier, in the LC2 parse phase, before the aggregate goal is reached: the artifact's "
   "head shapes must parse first. The ledger class names the capability gap; the live diagnostic names the "
   "first blocker.",
   "R1 lane L2a — land the head shapes (shared with lane L1), then ship the bounded aggregate relations on "
   "the check route (small, register-shaped) or record the posture."),
 "CLOG-E3009": ("mode-flow grounding refusal",
   "A declared <code>::in</code> relation argument is not bound before its goal (or an anonymous "
   "<code>_</code> sits in an In position); the scheduler refuses rather than guessing a producer "
   "(src/cardalog/locked_surface.ml:1044-1062; the CU-136/CU-212 class, LD-D3).",
   "R1 lane L2b — declare the producer (<code>::out</code>) or bind from the context head; per-row "
   "re-expression is likely sufficient for both rows."),
 "ABAS-E2101": ("parse: expected identifier / malformed block",
   "The parser refuses at an identifier position: expected an identifier, a non-empty block, or a malformed "
   "FOR EACH iterable (src/adabasic/syntax_for_parser.ml:36-131). The three artifacts use surface beyond the "
   "ABA-27 landed skeleton.",
   "R1 lane A1 — classify the three spans against the ABA-27 catalogue; expected to be one missing form "
   "class at most."),
 "PASC-E2001": ("syntax error near unexpected token",
   "The checked parser refuses near an unexpected token or incomplete construct — if/case/function closers, "
   "require-* patterns, subrange bounds (src/pascard/parse_checked.ml:373).",
   "R1 lane P1 — the row pins one form; classify against the PAS-05 amended locked surface."),
 "PASC-P5-E010": ("check-phase refusal (phase-5 diagnostic)",
   "The pascard checker's phase-5 diagnostic (src/pascard/canonical_v2.ml:301,1736) refuses an unknown form "
   "on the checked route. The ledger row's class was a truncated path dump; the live close-HEAD "
   "re-derivation resolves it to this code.",
   "R1 lane P1 — same classification pass as PASC-E2001."),
 "CABOL-CRASH-INT-OF-STRING": ("INTERNAL CRASH — uncaught int_of_string (defect class, not a surface gap)",
   "The cabol route does not refuse located — it raises an uncaught OCaml <code>int_of_string</code> failure. "
   "The row's artifact moves the literal <code>9223372036854775807</code> (2<sup>63</sup>−1) at the flagged "
   "span: the literal exceeds OCaml's 63-bit <code>int</code> and the parser's numeric-literal path crashes "
   "instead of either parsing it as arbitrary-precision (the campaign's Z arithmetic) or refusing with a "
   "located diagnostic. This is the one residual that is a <strong>tooling defect</strong> rather than a "
   "recorded capability gap.",
   "R1 stage 0 defect item — fix the literal path (Z-parse or located refuse), then re-classify the row; "
   "the fixed behavior likely turns this into a normal surface-gap row or an accepted row."),
 "RAW-TRUNCATED": ("ledger recorded only a truncated dump",
   "The ledger note's 200-char truncation left this row's class unparseable; the live close-HEAD "
   "re-derivation resolves it (the badge on the row shows the resolved class).",
   "R1 stage 0 — the durable sweep scripts (no truncation) already re-derive these rows."),
}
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
    rows.append(dict(art=art, cu=art.split("/")[-2], lang=EXT_LANG[art.rsplit(".", 1)[1]],
                     cls=cls, resolved=(qc == "RAW-TRUNCATED" and cls != "RAW-TRUNCATED"),
                     diag=d, line=ln, snippet=snippet, errline=errline, srclines=src))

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

bars = "".join(
    f'<div class="bar-row"><span class="bar-lang">{LANG_TITLE[l]}</span>'
    f'<div class="bar-track"><div class="bar-fill" style="width:{lang_tot[l]/max(lang_tot.values())*100:.0f}%"></div></div>'
    f'<span class="bar-n">{lang_tot[l]}</span></div>'
    for l in LANG_ORDER if l in lang_tot)

cls_table = ""
for l in LANG_ORDER:
    for c, rs in sorted(by_lang[l].items(), key=lambda kv: -len(kv[1])):
        t, _, _ = CLASS_EXPLAIN.get(c, (c, "", ""))
        cls_table += (f'<tr><td>{LANG_TITLE[l]}</td><td><code>{E(c)}</code></td>'
                      f'<td>{E(t)}</td><td class="n">{len(rs)}</td><td>{LANE_OF.get(c, "")}</td></tr>')

n_span = sum(1 for r in rows if r["errline"])
sections = ""
for l in LANG_ORDER:
    if l not in by_lang: continue
    sec = f'<section id="{l}"><h2>{LANG_TITLE[l]} <span class="count">{lang_tot[l]} residuals</span></h2>'
    for c, rs in sorted(by_lang[l].items(), key=lambda kv: -len(kv[1])):
        t, expl, lane = CLASS_EXPLAIN.get(c, (c, "(no explanation recorded)", ""))
        sec += (f'<div class="class-card"><h3><code>{E(c)}</code> — {E(t)} <span class="count">{len(rs)} rows</span></h3>'
                f'<p>{expl}</p><p class="lane"><strong>Closes under:</strong> {lane} of RESIDUAL-CLOSURE-2026-10-05</p>')
        for r in sorted(rs, key=lambda r: r["cu"]):
            badge = (' <span class="trunc">ledger class was a truncated dump — resolved live</span>'
                     if r["resolved"] else "")
            span = f' · line {r["line"]}' if r["line"] else ' · no span'
            lane_id = lane.split(" — ")[0]
            lane_short = lane.split(" — ", 1)[1].split("; ")[0] if " — " in lane else lane
            lead = (f'<p class="what"><strong>Problem:</strong> {E(t)}. '
                    f'<strong>Solution:</strong> {E(lane_id)} — {E(lane_short)}.</p>')
            sec += (f'<details class="row"><summary>{E(r["cu"])}{E(span)}</summary>{lead}'
                    f'<p class="diag"><strong>Route output at close HEAD:</strong> '
                    f'<code>{E(r["diag"][:400])}{"…" if len(r["diag"]) > 400 else ""}</code>{badge}</p>'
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
<h2>Distribution by language</h2>
{bars}
<h2>Class index (with continuation-goal lane)</h2>
<table><thead><tr><th>Language</th><th>Class</th><th>Meaning</th><th>Rows</th><th>Lane</th></tr></thead>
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
unk = {r["cls"] for r in rows} - set(CLASS_EXPLAIN)
print("unexplained:", unk or "none")
