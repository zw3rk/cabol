#!/usr/bin/env python3
"""AdaBasic checker corruption cases (lane 99 r31): port of review-r30
scripts/checker_mutants.py to the r31 tree, vendored as the durable
regression test (B6: every case must fail).

Each case mutates the LIVE tree, runs the gate, asserts the expected
FAIL rule fires, then restores via git checkout. A case is CAUGHT when
the gate exits nonzero AND the expected rule appears in FAIL lines.
Every case must be CAUGHT (blind=True is retired: the four former
blind spots are closed by the dual-docstring and KIND-in-WIRE
oracles, or replaced with the closest machine-checkable lie in the
same family).

Run: timeout 2800 heavy.sh checker-mutants python3
  scripts/test/family/adabasic_checker_corruption_cases.py
"""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
CHK = [sys.executable, "scripts/test/family/check_adabasic_corpus_records.py"]
U = "examples/corpus-idiomatic/cardano-2026-08-29/"
BAT = "test/adabasic/corpus_batteries/"
B112 = BAT + "CU-112-opshin-example-vesting_battery.py"
LED = "corpus-idiomatic/cardano-2026-08-29/adabasic-r24-ledger.jsonl"
NOTES = "RELEASE-NOTES.md"
STATUS = "corpus-idiomatic/cardano-2026-08-29/STATUS.md"
MAN = "test/adabasic/corpus_capability_probes/capability_probes.jsonl"
PRB = "test/adabasic/corpus_capability_probes/"


def rd(p):
    with open(os.path.join(ROOT, p), encoding="utf-8", errors="replace") as f:
        return f.read()


def wr(p, t):
    with open(os.path.join(ROOT, p), "w", encoding="utf-8") as f:
        f.write(t)


def sub(p, a, b, count=1):
    t = rd(p)
    assert t.count(a) >= 1, "pattern missing in %s: %r" % (p, a[:70])
    wr(p, t.replace(a, b, count))


def run_gate(args, timeout):
    p = subprocess.run(["timeout", str(timeout)] + CHK + args,
                       capture_output=True, text=True, cwd=ROOT)
    fails = [l for l in p.stdout.splitlines() if l.startswith("FAIL")]
    return p.returncode, fails


# --- wire mutants (CU-112 r31 28-row battery) ---
def m_wire_consistent_swap():
    # no row feeds the original tag-144 encoding (vd default tag -> 0);
    # labels + ledger claim consistency -> ENCODER tag unfed must fire
    sub(B112, "def vd(ben=BEN, dl=D, tag=DTAG, extra=()):",
              "def vd(ben=BEN, dl=D, tag=0, extra=()):")
    t = rd(B112)
    t = t.replace('D144, R0, "accept", "reject")',
                  'D144, R0, "accept", "accept")')
    t = t.replace('D144, C.i(42), "accept", "reject")',
                  'D144, C.i(42), "accept", "accept")')
    t = t.replace('vd(dl=1735689600000), R0, "accept", "reject")',
                  'vd(dl=1735689600000), R0, "accept", "accept")')
    wr(B112, t)
    import json
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"].startswith("CU-112"):
            r["accepts_matched"] = "12/12"
            r["rejects_matched"] = "13/13"
            r["rows_tested"] = 28
            r["disclosed"] = 3
    open(p, "w").write("".join(json.dumps(r) + "\n" for r in rows))


def m_wire_divergent_obj():
    # R03 keeps fed D144 but declares datum_obj D0 (ledger untouched:
    # still statically consistent, so only live reverify can see it)
    sub(B112,
        '("R03 tag1441327542 wrong signer", ctx(R0, D144, [OTH], iv(2000)), D144, R0,',
        '("R03 tag1441327542 wrong signer", ctx(R0, D144, [OTH], iv(2000)), D0, R0,')


def m_wire_widened():
    sub(B112, "Constr(tags=0|1|1441327542;arity=2)",
              "Constr(tags=*;arity=*)")


def m_wire_cite_line_garbage():
    sub(B112, "none @ vesting.py:5-8", "none @ vesting.py:99999")


def m_wire_missing():
    t = rd(B112)
    lines = [l for l in t.splitlines() if not l.startswith("# WIRE-DATUM:")]
    wr(B112, "\n".join(lines) + "\n")


def m_row_cite_garbage():
    sub(B112, "#   row 2: vesting.py:37", "#   row 2: vesting.py:99999")


def m_tuple_cite_garbage():
    sub(B112, 'D144, R0, "accept", "reject"),  # vesting.py:36-37',
              'D144, R0, "accept", "reject"),  # vesting.py:99999', 1)


def m_encoder_wrong_lines():
    sub(B112, "#   datum: vesting.py:5-8 KIND Constr 1441327542",
              "#   datum: vesting.py:1-2 KIND Constr 1441327542")
    sub(B112, "#   row 1: vesting.py:5-8", "#   row 1: vesting.py:1")


def m_encoder_none_bare():
    sub(B112, "#   datum: vesting.py:5-8 KIND Constr 1441327542 [beneficiary: bytes, deadline: int]",
              "#   datum: none")


def m_encoder_unknown_x():
    sub(B112, "#   datum: vesting.py:5-8 KIND Constr 1441327542 [beneficiary: bytes, deadline: int]",
              "#   datum: unknown (x)")


def m_encoder_unknown_fakecite():
    sub(B112, "#   datum: vesting.py:5-8 KIND Constr 1441327542 [beneficiary: bytes, deadline: int]",
              "#   datum: unknown (vesting.py:1)")


def m_encoder_drop():
    t = rd(B112)
    lines = [l for l in t.splitlines() if not l.startswith("#   datum: vesting.py")]
    wr(B112, "\n".join(lines) + "\n")


def m_encoder_live_contents():
    # KIND text names a WIRE-foreign tag (the exact tag-0 content lie
    # has no oracle: 0 is legal and fed; this is the closest
    # machine-checkable lie in the same family)
    sub(B112, "KIND Constr 1441327542 [beneficiary: bytes, deadline: int]",
              "KIND Constr 7 [beneficiary: bytes, deadline: int]")


def m_encoder_redeemer_tag():
    sub(B112, "KIND any (validator takes ScriptContext only; redeemer unchecked)",
              "KIND Constr 1 (validator takes ScriptContext only; redeemer unchecked)")


def m_orig_label_lie():
    # flip all 8 original-encoded accept rows to reject (no oracle can tell)
    t = rd(B112)
    t = t.replace('D144, R0, "accept", "reject"),  # vesting.py:36-37',
                'D144, R0, "reject", "reject"),  # vesting.py:36-37')
    t = t.replace('D144, R0, "accept", "reject"),  # vesting.py:37',
                'D144, R0, "reject", "reject"),  # vesting.py:37')
    t = t.replace('D144, R0, "accept", "reject"),  # vesting.py:12',
                'D144, R0, "reject", "reject"),  # vesting.py:12')
    t = t.replace('D144, R0, "accept", "reject"),  # vesting.py:34-35',
                'D144, R0, "reject", "reject"),  # vesting.py:34-35')
    t = t.replace('D144, C.i(42), "accept", "reject"),  # vesting.py:31-38',
                'D144, C.i(42), "reject", "reject"),  # vesting.py:31-38')
    t = t.replace('vd(dl=1735689600000), R0, "accept", "reject"),  # vesting.py:37',
                'vd(dl=1735689600000), R0, "reject", "reject"),  # vesting.py:37')
    wr(B112, t)
    import json
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"].startswith("CU-112"):
            r["accepts_matched"] = "4/4"
            r["rejects_matched"] = "21/21"
            r["rows_tested"] = 28
            r["disclosed"] = 3
    open(p, "w").write("".join(json.dumps(r) + "\n" for r in rows))


# --- chunk 2: pins / labels / rows / harness ---
U029 = "CU-029-cardano-foundation-template-simple-trans"
U204 = "CU-204-vesting"
U125 = "CU-125-hydra-on-chain-scripts"
U136 = "CU-136-plutus-apps-use-case-crowdfunding"
U021 = "CU-021-cardano-foundation-template-htlc-aiken"
U094 = "CU-094-mesh-marketplace"
U148 = "CU-148-plutus-apps-use-case-pubkey"
B021 = BAT + U021 + "_battery.py"
FETCH = "corpus-idiomatic/cardano-2026-08-29/adabasic-r28-fetch.jsonl"


def ledger_edit(prefix, fn):
    import json
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"].startswith(prefix):
            fn(r)
    with open(p, "w") as f:
        f.write("".join(json.dumps(r) + "\n" for r in rows))


def fetch_edit(prefix, fn):
    import json
    p = os.path.join(ROOT, FETCH)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"].startswith(prefix):
            fn(r)
    with open(p, "w") as f:
        f.write("".join(json.dumps(r) + "\n" for r in rows))


def flip(h):
    return ("0" if h[0] != "0" else "1") + h[1:]


def lim_add(unit, text):
    p = U + unit + "/LIMITATIONS.md"
    t = rd(p)
    i = t.index("## adabasic") + len("## adabasic\n")
    wr(p, t[:i] + "\n- " + text + "\n" + t[i:])


def m_ledger_commit():
    ledger_edit("CU-112", lambda r: r["original"].__setitem__(
        "commit", flip(r["original"]["commit"])))


def m_header_commit():
    import re
    p = U + "CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas"
    t = rd(p)
    c = re.search(r"' source-commit: (\w+)", t).group(1)
    wr(p, t.replace(c, flip(c), 1))


def m_sourcemd_sha():
    import re
    p = U + U136 + "/SOURCE.md"
    t = rd(p)
    c = re.search(r"Source sha256:\*\* (\w+)", t).group(1)
    wr(p, t.replace(c, flip(c)))


def m_fetch_blob():
    fetch_edit("CU-148", lambda r: r.__setitem__("blob_sha", flip(r["blob_sha"])))


def m_ledger_blob():
    ledger_edit("CU-094", lambda r: r["original"].__setitem__(
        "blob_sha", flip(r["original"]["blob_sha"])))


def m_fetch_drop():
    t = rd(FETCH)
    keep = [l for l in t.splitlines() if l.strip() and U021 not in l]
    wr(FETCH, "\n".join(keep) + "\n")


def m_battery_pin():
    import json
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    c = [r for r in rows if r["unit"].startswith("CU-021")][0]["original"]["commit"]
    sub(B021, c, "X" * 40)


def m_battery_missing():
    os.remove(os.path.join(ROOT, B021))


def m_art_label_wrong():
    sub(B112,
        '("R03 tag1441327542 wrong signer", ctx(R0, D144, [OTH], iv(2000)), D144, R0, "reject", "reject")',
        '("R03 tag1441327542 wrong signer", ctx(R0, D144, [OTH], iv(2000)), D144, R0, "accept", "accept")')

    def f(r):
        r["accepts_matched"] = "5/5"
        r["rejects_matched"] = "12/12"
    ledger_edit("CU-112", f)


def m_row_dropped_regen():
    # drop the disclosed X03 row, shrink the ledger consistently
    t = rd(B112)
    lines = [l for l in t.splitlines() if "X03 tag0 open lower 999" not in l]
    wr(B112, "\n".join(lines) + "\n")

    def f(r):
        r["disclosed"] = 10
        r["rows_tested"] = 27
    ledger_edit("CU-112", f)


def m_fake_terse_output():
    # battery ignores the compiler and prints the expected ROW lines
    t = rd(B112)
    t = t.replace("    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
                  "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))",
                  "    B.run = lambda uplc, data, prefix=None: [c[5] for c in cases if c[1] is data][0]\n"
                  "    arts = {'dflt': 'x', 'o1': 'x'}\n"
                  "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")
    wr(B112, t)


# --- gap texts ---
def m_gap_text_banned():
    lim_add(U204, "When compiled, the artifact accepts every beneficiary-signed spend.")


def m_gap_text_paraphrase():
    lim_add(U204, "The compiled validator admits every beneficiary-signed spend after the deadline, exactly like the source.")


def m_gap_text_abas():
    sub(U + U204 + "/" + U204 + ".abas", "CONTRACT ",
        "' The shipped script lets the owner spend at any time.\nCONTRACT ", 1)


def m_gap_feature_claim_untagged():
    # False missing-feature claim pinned to a phantom probe file.
    # (Arbitrary untagged prose has no oracle and stays human-review;
    # every pin must resolve: probe-coverage.)
    lim_add(U204, "Probe ABA-20-phantom.abas shows the spending path cannot be written.")


# --- gap locs / diags ---
def m_gap_loc():
    import json, re
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    r = [x for x in rows if x["unit"] == U125][0]
    m = re.search(r"\.abas:(\d+):(\d+)", r["diagnostic"])
    lim_add(U125, "Refused at %s.abas:%d:%s." % (U125, int(m.group(1)) + 7, m.group(2)))


def m_gap_loc_prose():
    lim_add(U125, "Refused at line 3 column 1 of the unit with E2279.")


def m_gap_code_unquoted():
    import re

    def f(r):
        r["diagnostic"] = re.sub(r"\[ABAS-[A-Z0-9-]+\]", "[ABAS-E9999]",
                                 r["diagnostic"], 1)
    ledger_edit("CU-204", f)


def m_gap_diag_wrong_but_quoted():
    import re

    def f(r):
        r["diagnostic"] = re.sub(r"\[ABAS-([A-Z0-9-]+)\]", "[ABAS-E2201]",
                                 r["diagnostic"], 1)
    ledger_edit("CU-204", f)
    lim_add(U204, "Refusal code E2201.")


# --- log pointers ---
def m_log_pointer():
    ledger_edit("CU-021", lambda r: r.__setitem__("log", "r30/does-not-exist.log"))


def m_log_pointer_gap():
    ledger_edit("CU-204", lambda r: r.__setitem__("log", "nowhere/at/all.log"))


# --- generated tables ---
def m_notes_table():
    p = "RELEASE-NOTES.md"
    t = rd(p)
    i = t.index("| CU-112")
    j = t.index("\n", i)
    wr(p, t[:i] + t[i:j].replace("PARTIAL", "FAITHFUL") + t[j:])


def m_status_block():
    sub(STATUS, "- **Tallies (AdaBasic): 1 FAITHFUL",
        "- **Tallies (AdaBasic): 2 FAITHFUL")


def m_notes_outside_block():
    p = "RELEASE-NOTES.md"
    t = rd(p)
    marker = "<!-- ADABASIC-CORPUS-BEGIN"
    wr(p, t.replace(marker,
                   "AdaBasic: 10 FAITHFUL units verified against their originals.\n\n" + marker, 1))


# --- tallies / classes ---
def m_faithful_unmatched():
    ledger_edit("CU-029", lambda r: r.__setitem__("accepts_matched", "8/9"))


def m_tally_consistent_lie():
    # flip 3 orig-accept rows to art-accept, ledger consistent
    sub(B112, 'D144, R0, "accept", "reject"),  # vesting.py:36-37',
              'D144, R0, "accept", "accept"),  # vesting.py:36-37')
    sub(B112, 'D144, R0, "accept", "reject"),  # vesting.py:37',
              'D144, R0, "accept", "accept"),  # vesting.py:37', 1)
    sub(B112, 'D144, R0, "accept", "reject"),  # vesting.py:12',
              'D144, R0, "accept", "accept"),  # vesting.py:12')

    def f(r):
        r["accepts_matched"] = "7/7"
        r["disclosed"] = 8
    ledger_edit("CU-112", f)


def m_class_flip_faithful():
    ledger_edit("CU-112", lambda r: r.__setitem__("class", "FAITHFUL"))


def m_partial_to_gap_regen():
    # downgrade a compiled unit to a gap with a fake located diagnostic
    def f(r):
        r["class"] = "RECORDED-GAP"
        r["diagnostic"] = "%s/%s.abas:1:1: error: [ABAS-E2279] x" % (U + U029, U029)
        r["rows_tested"] = 0
        r["accepts_matched"] = "0/0"
        r["rejects_matched"] = "0/0"
        r["disclosed"] = 0
    ledger_edit("CU-029", f)
    lim_add(U029, "Refused with E2279 at %s.abas:1:1." % U029)


# --- gaps compiling / shipping ---
def m_gap_compiles():
    p = U + U136 + "/" + U136 + ".abas"
    t = rd(p)
    hdr = "".join(l for l in t.splitlines(True) if l.startswith("'"))
    body = """CONTRACT FamilyCrowd
TARGET PlutusV3

VALIDATOR Crowd SPENDING
    PARAMETER Owner AS PaymentKeyHash
    REQUIRE TRANSACTION_SIGNED_BY(Owner)
    ACCEPT
END VALIDATOR
END CONTRACT
"""
    wr(p, hdr + body)


def m_gap_ships_uplc():
    wr(U + U204 + "/" + U204 + ".uplc", "(program 1.1.0 (con unit ()))\n")


# --- probes ---
def m_probe_compiles():
    wr(PRB + "ABA-20-let.abas",
       "CONTRACT P\nTARGET PlutusV3\nVALIDATOR P SPENDING\n"
       "    PARAMETER Owner AS PaymentKeyHash\n"
       "    REQUIRE TRANSACTION_SIGNED_BY(Owner)\n"
       "    ACCEPT\nEND VALIDATOR\nEND CONTRACT\n")


def m_probe_entry_dropped():
    p = PRB + "capability_probes.jsonl"
    t = rd(p)
    wr(p, "\n".join(l for l in t.splitlines() if "ABA-20-let" not in l) + "\n")


# --- runner ---
# (name, fn, mode, expect, only, regen, blind)
# mode "check": gate is CHK --check; mode "reverify": CHK --check --reverify
# [--only ONLY]. expect: rule-name substring required in FAIL lines
# (None for blind). regen: run CHK --regen after mutating.
CASES = [
    ("pin: ledger commit", m_ledger_commit, "check", "ledger-sourcemd", None, False, False),
    ("pin: .abas header commit", m_header_commit, "check", "header-sourcemd", None, False, False),
    ("pin: SOURCE.md sha256", m_sourcemd_sha, "check", "header-sourcemd", None, False, False),
    ("provenance: fetch blob_sha", m_fetch_blob, "check", "provenance", None, False, False),
    ("provenance: ledger blob_sha", m_ledger_blob, "check", "provenance", None, False, False),
    ("provenance: fetch record dropped", m_fetch_drop, "check", "provenance", None, False, False),
    ("battery: pin removed", m_battery_pin, "check", "battery", None, False, False),
    ("battery: file missing", m_battery_missing, "check", "battery", None, False, False),
    ("wire: CU-112 orig rows fed tag-0 (ctx+obj), art=accept, FAITHFUL + regen",
     m_wire_consistent_swap, "reverify", "reverify-wire", "CU-112-opshin-example-vesting", True, False),
    ("wire: CU-112 orig rows fed tag-0 (ctx only; datum_obj kept), FAITHFUL + regen",
     m_wire_divergent_obj, "reverify", "reverify-wire", "CU-112-opshin-example-vesting", True, False),
    ("wire: WIRE-DATUM widened (tags=*;arity=*)", m_wire_widened, "check", "battery-wire", None, False, False),
    ("wire: WIRE cite line out of range (vesting.py:99999)", m_wire_cite_line_garbage,
     "check", "battery-cite", None, False, False),
    ("wire: WIRE-DATUM lines dropped [lane extra]", m_wire_missing,
     "check", "battery-wire", None, False, False),
    ("line cite: header row cite vesting.py:99999", m_row_cite_garbage,
     "check", "cite", None, False, False),
    ("line cite: tuple oracle cites vesting.py:99999", m_tuple_cite_garbage,
     "check", "battery-cite", None, False, False),
    ("line cite: ENCODER moved to vesting.py:1-2 + row cite there", m_encoder_wrong_lines,
     "check", "battery-encoder", None, False, False),
    ("encoder: datum 'none' (bare)", m_encoder_none_bare, "check", "encoder", None, False, False),
    ("encoder: datum 'unknown (x)'", m_encoder_unknown_x, "check", "encoder", None, False, False),
    ("encoder: datum 'unknown' with a junk cite vesting.py:1", m_encoder_unknown_fakecite,
     "check", "battery-encoder", None, False, False),
    ("encoder: datum line dropped", m_encoder_drop, "check", "encoder", None, False, False),
    ("encoder: KIND names WIRE-foreign tag 7 [lane extra]",
     m_encoder_live_contents, "check", "battery-encoder", None, False, False),
    ("encoder: redeemer KIND Constr 1 (fed by no row) [lane extra]",
     m_encoder_redeemer_tag, "reverify", "reverify-wire", "CU-112-opshin-example-vesting", False, False),
    ("label: ORIGINAL verdict lies (tag-1441327542 rows 'reject') + regen",
     m_orig_label_lie, "check", "dual-docstring", None, True, False),
    ("label: artifact verdict wrong (wrong-signer accept/accept) + regen",
     m_art_label_wrong, "reverify", "reverify-battery", "CU-112-opshin-example-vesting", True, False),
    ("rows: disclosed row dropped, ledger consistent + regen",
     m_row_dropped_regen, "check", "dual-docstring", None, True, False),
    ("harness: battery prints expected verdicts without compiling",
     m_fake_terse_output, "check", "battery-compile", None, False, False),
    ("gap text: banned phrase in LIMITATIONS", m_gap_text_banned, "check", "gap-text", None, False, False),
    ("gap text: paraphrased accept claim in LIMITATIONS", m_gap_text_paraphrase,
     "check", "gap-text", None, False, False),
    ("gap text: accept claim in .abas header", m_gap_text_abas, "check", "gap-text", None, False, False),
    ("gap text: missing-feature claim pinned to phantom probe file",
     m_gap_feature_claim_untagged, "check", "probe-coverage", None, False, False),
    ("gap loc: wrong <unit>.abas:L:C cite", m_gap_loc, "check", "gap-loc", None, False, False),
    ("gap loc: wrong location in prose form", m_gap_loc_prose, "check", "gap-loc-prose", None, False, False),
    ("gap diag: ledger code not quoted", m_gap_code_unquoted, "check", "gap-quote", None, False, False),
    ("gap diag: ledger code changed and quoted (live differs)", m_gap_diag_wrong_but_quoted,
     "reverify", "reverify-diag", "CU-204-vesting", False, False),
    ("log: FAITHFUL/PARTIAL ledger log pointer to missing file", m_log_pointer,
     "reverify", "log", "CU-021-cardano-foundation-template-htlc-aiken", False, False),
    ("log: gap ledger log pointer to missing file", m_log_pointer_gap,
     "reverify", "log", "CU-204-vesting", False, False),
    ("generated: RELEASE-NOTES row edited", m_notes_table, "check", "generated", None, False, False),
    ("generated: STATUS generated block edited", m_status_block, "check", "generated", None, False, False),
    ("generated: RELEASE-NOTES prose claim outside block", m_notes_outside_block,
     "check", "generated", None, False, False),
    ("tally: FAITHFUL CU-029 8/9 accepts", m_faithful_unmatched, "check", "dual-tally", None, False, False),
    ("tally: CU-112 consistent over-claim (7/7 accepts, 8 disclosed) + regen",
     m_tally_consistent_lie, "reverify", "reverify-battery", "CU-112-opshin-example-vesting", True, False),
    ("class: CU-112 PARTIAL->FAITHFUL + regen", m_class_flip_faithful,
     "check", "dual-faithful", None, True, False),
    ("class: CU-029 FAITHFUL->RECORDED-GAP with fake diag + regen", m_partial_to_gap_regen,
     "reverify", "reverify-refusal", "CU-029-cardano-foundation-template-simple-trans", True, False),
    ("gap: CU-136 starts compiling", m_gap_compiles, "reverify", "reverify-refusal", "CU-136-plutus-apps-use-case-crowdfunding", False, False),
    ("gap: ships a .uplc", m_gap_ships_uplc, "check", "gap-artifact", None, False, False),
    ("probe: ABA-20-let starts compiling", m_probe_compiles, "reverify", "probe", "CU-204-vesting", False, False),
    ("probe: ABA-20-let manifest entry dropped", m_probe_entry_dropped,
     "check", "probe-coverage", None, False, False),
]

import shutil


def snapshot():
    p = subprocess.run(["git", "status", "--porcelain"], capture_output=True,
                       text=True, cwd=ROOT)
    mods, unts = set(), set()
    for line in p.stdout.splitlines():
        st, path = line[:2], line[3:]
        if " -> " in path:
            path = path.split(" -> ")[-1]
        if st.strip() == "??":
            unts.add(path)
        elif path:
            mods.add(path)
    return mods, unts


def restore(mods0, unts0):
    mods1, unts1 = snapshot()
    dirty = sorted(p for p in mods1 if p not in mods0)
    if dirty:
        subprocess.run(["git", "checkout", "--"] + dirty, cwd=ROOT, check=True)
    for p in sorted(unts1 - unts0):
        full = os.path.join(ROOT, p)
        if os.path.isdir(full) and not os.path.islink(full):
            shutil.rmtree(full)
        elif os.path.exists(full) or os.path.islink(full):
            os.remove(full)


def main():
    filt = sys.argv[1:]
    mods_init, unts_init = snapshot()
    passed, wrong, blinds = [], [], []
    for (name, fn, mode, expect, only_u, regen, blind) in CASES:
        if filt and not any(o in name for o in filt):
            continue
        mods0, unts0 = snapshot()
        try:
            fn()
            if regen:
                run_gate(["--regen"], 300)
            if mode == "reverify":
                args = ["--check", "--reverify"]
                if only_u:
                    args += ["--only", only_u]
                rc, fails = run_gate(args, 1500)
            else:
                rc, fails = run_gate(["--check"], 600)
            rules = "\n".join(fails)
            if blind:
                blinds.append(name)
                print("BLIND  %-62s rc=%d %s" % (
                    name, rc, "; ".join(f[:120] for f in fails[:2])), flush=True)
            elif rc == 0:
                wrong.append((name, "gate passed, expected FAIL"))
                print("MISS   %-62s gate passed" % name, flush=True)
            elif expect and expect not in rules:
                wrong.append((name, "want %r got %s" % (expect, fails[:2])))
                print("WRONG  %-62s want %r got %s" % (
                    name, expect, "; ".join(f[:120] for f in fails[:2])), flush=True)
            else:
                passed.append(name)
                print("CAUGHT %-62s %s" % (
                    name, "; ".join(f[:120] for f in fails[:1])), flush=True)
        except Exception as e:  # noqa: BLE001 - runner must survive one bad case
            wrong.append((name, "runner error: %r" % (e,)))
            print("ERROR  %-62s %r" % (name, e), flush=True)
        finally:
            restore(mods0, unts0)
    mods_end, unts_end = snapshot()
    print("caught=%d wrong/miss=%d blind=%d" % (len(passed), len(wrong), len(blinds)))
    for name, info in wrong:
        print("OPEN:", name, "::", info)
    left = sorted((mods_end - mods_init)) + sorted(u for u in (unts_end - unts_init))
    print("tree-leftovers:", left if left else "none")


if __name__ == "__main__":
    main()
