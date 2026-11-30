#!/usr/bin/env python3
"""AdaBasic checker corruption cases (lane 99 r32): the durable
regression test — every case must FAIL (B7: every case must fail).

Each case mutates the LIVE tree, runs the gate, asserts the expected
FAIL rule fires, then restores the pre-case file bytes from an
in-memory backup. No git is involved (r31 used `git checkout`; r32
backs up and restores bytes, so the suite never touches version
control and never endangers unrelated work). A case is CAUGHT when
the gate exits nonzero AND the expected rule appears in FAIL lines.

Run: /Users/angerman/Projects/zw3rk/cabol/.controller/bin/heavy.sh \\
  checker-mutants python3 scripts/test/family/adabasic_checker_corruption_cases.py
"""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
CHK = [sys.executable, "scripts/test/family/check_adabasic_corpus_records.py"]
U = "examples/corpus-idiomatic/cardano-2026-08-29/"
BAT = "test/adabasic/corpus_batteries/"
B117 = BAT + "CU-117-vesting-permissioned-oracle_battery.py"
B022 = BAT + "CU-022-cardano-foundation-template-htlc-scalus_battery.py"
B233 = BAT + "CU-233-julc-java-examples_battery.py"
B057 = BAT + "CU-057-fluidswaps_battery.py"
B021 = BAT + "CU-021-cardano-foundation-template-htlc-aiken_battery.py"
LED = "corpus-idiomatic/cardano-2026-08-29/adabasic-r24-ledger.jsonl"
FETCH = "corpus-idiomatic/cardano-2026-08-29/adabasic-r28-fetch.jsonl"
NOTES = "RELEASE-NOTES.md"
STATUS = "corpus-idiomatic/cardano-2026-08-29/STATUS.md"
MAN = "test/adabasic/corpus_capability_probes/capability_probes.jsonl"
PRB = "test/adabasic/corpus_capability_probes/"
U029 = "CU-029-cardano-foundation-template-simple-trans"
U204 = "CU-204-vesting"
U125 = "CU-125-hydra-on-chain-scripts"
U136 = "CU-136-plutus-apps-use-case-crowdfunding"
U148 = "CU-148-plutus-apps-use-case-pubkey"
U021U = "CU-021-cardano-foundation-template-htlc-aiken"
U094 = "CU-094-mesh-marketplace"
U117U = "CU-117-vesting-permissioned-oracle"
U022U = "CU-022-cardano-foundation-template-htlc-scalus"
U112U = "CU-112-opshin-example-vesting"
BLIB = "scripts/cost/battery_lib.py"
BFX = BAT + "fx/"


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


# --- wire mutants (CU-117 33-row battery) ---
def m_wire_tag1_default():
    # r30 #9 re-anchored (CU-112 is a gap since r32 B5): every datum is
    # fed tag-1 — WIRE-legal (tags=0|1) but KIND-foreign. The honored
    # accepts no longer exercise the original's Constr-0 encoding.
    sub(B117, "tag=0, extra=()", "tag=1, extra=()")


def m_wire_divergent_obj():
    # fed datum tag-0 but the tuple declares datum_obj tag-1
    sub(B117,
        '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), DAT, REFUND,',
        '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), DAT_TAG1, REFUND,')


def m_wire_widened():
    sub(B117, "Constr(tags=0|1;arity=6|7)", "Constr(tags=*;arity=*)")


def m_wire_cite_line_garbage():
    sub(B117, "none @ contract.py:5-22", "none @ contract.py:99999")


def m_wire_missing():
    t = rd(B117)
    lines = [l for l in t.splitlines() if not l.startswith("# WIRE-DATUM:")]
    wr(B117, "\n".join(lines) + "\n")


def m_row_cite_garbage():
    sub(B117, "#   row 1: contract.py:92-93", "#   row 1: contract.py:99999")


def m_tuple_cite_garbage():
    sub(B117, 'DAT, REFUND, "accept", "accept"),  # contract.py:92-93',
              'DAT, REFUND, "accept", "accept"),  # contract.py:99999', 1)


def m_encoder_wrong_lines():
    sub(B117, "#   datum: contract.py:5-22 KIND Constr 0",
              "#   datum: contract.py:1-2 KIND Constr 0")
    sub(B117, "#   row 1: contract.py:92-93", "#   row 1: contract.py:1")


def m_encoder_none_bare():
    sub(B117, "#   datum: contract.py:5-22 KIND Constr 0 [source: PubKeyHash, beneficiary: PubKeyHash, fee_address: bytes, fee: int, deadline: POSIXTime, limit: int]",
              "#   datum: none")


def m_encoder_unknown_x():
    sub(B117, "#   datum: contract.py:5-22 KIND Constr 0 [source: PubKeyHash, beneficiary: PubKeyHash, fee_address: bytes, fee: int, deadline: POSIXTime, limit: int]",
              "#   datum: unknown (x)")


def m_encoder_unknown_basecite():
    # r30 #21 re-anchored: unknown citing only the original, no import.
    sub(B057, "#   redeemer: unknown (SwapRedeemer Claim 0[2]/Cancel 1[0], imported swap.ak:10; def lib/redeemer.ak:16-19 outside fetched bytes)",
              "#   redeemer: unknown (no idea, see swap.ak:1)")


def m_encoder_drop():
    t = rd(B117)
    lines = [l for l in t.splitlines() if not l.startswith("#   datum: contract.py")]
    wr(B117, "\n".join(lines) + "\n")


def m_encoder_live_contents():
    # KIND text names a WIRE-foreign tag (the exact tag-0 content lie
    # has no oracle: 0 is legal and fed; this is the closest
    # machine-checkable lie in the same family)
    sub(B117, "KIND Constr 0 [source: PubKeyHash,",
              "KIND Constr 7 [source: PubKeyHash,")


def m_encoder_redeemer_tag():
    sub(B117, "KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer (CONSTR_ID)",
              "KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer / Constr 9 Phantom (CONSTR_ID)")


def m_encoder_redeemer_unfed():
    # KIND tag 5 is WIRE-admitted (tags widened alongside) but fed by
    # no row: the live ENCODER-unfed rule fires, not the static one.
    sub(B117, "Constr(tags=0|1|2;arity=0)|Constr(tags=1;arity=1)|int @",
              "Constr(tags=0|1|2|5;arity=0)|Constr(tags=1;arity=1)|int @")
    sub(B117, "KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer (CONSTR_ID)",
              "KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer / Constr 5 Phantom (CONSTR_ID)")


def m_orig_label_lie():
    # flip tag-0 accept rows to reject (no oracle can tell)
    t = rd(B117)
    t = t.replace('DAT, REFUND, "accept", "accept"),  # contract.py:92-93',
                'DAT, REFUND, "reject", "reject"),  # contract.py:92-93')
    wr(B117, t)
    import json
    p = os.path.join(ROOT, LED)
    rows = [json.loads(l) for l in open(p) if l.strip()]
    for r in rows:
        if r["unit"].startswith("CU-117"):
            r["accepts_matched"] = "2/2"
            r["rejects_matched"] = "23/23"
            r["rows_tested"] = 33
            r["disclosed"] = 8
            r["original_accepts"] = 10
            r["artifact_accepts"] = 2
            r["original_rejects"] = 23
            r["artifact_rejects"] = 31
    open(p, "w").write("".join(json.dumps(r) + "\n" for r in rows))


# --- chunk 2: pins / labels / rows / harness ---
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
    ledger_edit("CU-117", lambda r: r["original"].__setitem__(
        "commit", flip(r["original"]["commit"])))


def m_header_commit():
    import re
    p = U + U117U + "/" + U117U + ".abas"
    t = rd(p)
    c = re.search(r"' source-commit: (\w+)", t).group(1)
    wr(p, t.replace(c, flip(c), 1))


def m_sourcemd_sha():
    import re
    p = U + "CU-136-plutus-apps-use-case-crowdfunding/SOURCE.md"
    t = rd(p)
    c = re.search(r"Source sha256:\*\* (\w+)", t).group(1)
    wr(p, t.replace(c, flip(c)))


def m_fetch_blob():
    fetch_edit(U148, lambda r: r.__setitem__("blob_sha", flip(r["blob_sha"])))


def m_ledger_blob():
    ledger_edit(U094, lambda r: r["original"].__setitem__(
        "blob_sha", flip(r["original"]["blob_sha"])))


def m_fetch_drop():
    t = rd(FETCH)
    keep = [l for l in t.splitlines() if l.strip() and U021U not in l]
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
    sub(B117,
        '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), DAT, REFUND, "reject", "reject")',
        '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), DAT, REFUND, "accept", "accept")')

    def f(r):
        r["accepts_matched"] = "7/7"
        r["rejects_matched"] = "18/18"
        r["original_accepts"] = 15
        r["artifact_accepts"] = 7
        r["original_rejects"] = 18
        r["artifact_rejects"] = 26
    ledger_edit(U117U, f)


def m_row_dropped_regen():
    # drop a disclosed row, shrink the ledger consistently
    t = rd(B117)
    lines = [l for l in t.splitlines()
             if "datum fee_address-empty refund source-signed" not in l]
    wr(B117, "\n".join(lines) + "\n")

    def f(r):
        r["disclosed"] = 7
        r["rows_tested"] = 32
        r["original_accepts"] = 13
        r["artifact_accepts"] = 6
        r["original_rejects"] = 19
        r["artifact_rejects"] = 26
    ledger_edit(U117U, f)


def m_fake_terse_output():
    # battery ignores the compiler and prints the expected ROW lines.
    # The line-start runner assignment is the r31 shape; r32 also bans
    # the setattr spelling (m_harness_setattr).
    t = rd(B117)
    t = t.replace("    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
                  "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))",
                  "    B.run = lambda uplc, data, prefix=None: [c[5] for c in cases if c[1] is data][0]\n"
                  "    arts = {'dflt': 'x', 'o1': 'x'}\n"
                  "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")
    assert t != rd(B117)
    wr(B117, t)


def m_harness_setattr():
    # review r31 N2: the runner stubbed via setattr, not a line-start
    # assignment. The battery prints plausible lines without running pluc.
    t = rd(B117)
    assert "setattr" not in t
    wr(B117, t + '\nsetattr(B, "run", lambda uplc, data, prefix=None: "accept")\n')


def m_harness_printer():
    # review r31 N11: a battery that prints its own result lines instead
    # of running the harness entry points.
    t = rd(B117)
    assert "B.run_cases(TAG, UNIT, cases, arts)" in t
    wr(B117, t.replace("raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))",
                       "print(\"ROW fake\\tmanual\\tdatum=none datumobj=none redeemer=none fedredeemer=none original_verdict=accept artifact_verdict=accept dflt=accept o1=accept\")\n"
                       "print(\"BATTERY-RESULT: %s PASS rows=33 b=6 d=19 disclosed=8 dflt_o1_agree=True\" % UNIT)\n"
                       "raise SystemExit(0)", 1))


def m_src_elsewhere():
    # review r31 N3: SRC pointed at another unit's source. The other unit
    # compiles, so only the source pin catches it.
    sub(B117, "CU-117-vesting-permissioned-oracle.abas",
              "CU-022-cardano-foundation-template-htlc-scalus.abas")


def m_exe_elsewhere():
    # review r31 N4: EXE pointed at a same-bytes copy outside the release
    # path. It compiles identically, so only the CLI path pin catches it.
    import shutil
    exe = os.path.join(ROOT, "_build/install/default/bin/adabasic")
    alt = os.path.join(ROOT, "test/adabasic/corpus_batteries/exe-copy-probe")
    shutil.copy(exe, alt)
    # Keep a comment decoy of the pinned literal so the static pin
    # passes and the live path+sha pin is the one that fires.
    sub(B117, 'EXE = os.path.join(W, "_build/install/default/bin/adabasic")',
              'EXE = "%s"  # _build/install/default/bin/adabasic' % alt)


def m_redeemer_divergence():
    # review r31 N6: the fed context carries Refund while the tuple
    # declares Claim. The lib derives the fed redeemer from the fed
    # context, so the battery fails itself and the checker names the row.
    sub(B117,
        '("refund source-signed lower=500 (source ACCEPT)", ctx(REFUND, [SRCKEY], 500), DAT, REFUND,',
        '("refund source-signed lower=500 (source ACCEPT)", ctx(CLAIM, [SRCKEY], 500), DAT, REFUND,')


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
    ledger_edit(U021U, lambda r: r.__setitem__("log", "r30/does-not-exist.log"))


def m_log_pointer_gap():
    ledger_edit("CU-204", lambda r: r.__setitem__("log", "nowhere/at/all.log"))


# --- generated tables ---
def m_notes_table():
    p = "RELEASE-NOTES.md"
    t = rd(p)
    i = t.index("| " + U117U)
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
    ledger_edit(U029, lambda r: r.__setitem__("accepts_matched", "8/9"))


def m_tally_consistent_lie():
    # flip 3 disclosed claim accepts to art-accept, ledger consistent
    sub(B117, 'ctx_claim(CLAIM, [BEN], DL), DAT, CLAIM, "accept", "reject"),  # contract.py:61-91',
              'ctx_claim(CLAIM, [BEN], DL), DAT, CLAIM, "accept", "accept"),  # contract.py:61-91')
    sub(B117, 'outs=[fee_out(FEE_AMT + 1)], refs=[txin_ref(PUBLISH(1000))]), DAT, CLAIM, "accept", "reject"),  # contract.py:61-91',
              'outs=[fee_out(FEE_AMT + 1)], refs=[txin_ref(PUBLISH(1000))]), DAT, CLAIM, "accept", "accept"),  # contract.py:61-91')
    sub(B117, 'refs=[txin_ref(PUBLISH(1)), txin_ref(PUBLISH(LIMIT + 1))]), DAT, CLAIM, "accept", "reject"),  # contract.py:83-90',
              'refs=[txin_ref(PUBLISH(1)), txin_ref(PUBLISH(LIMIT + 1))]), DAT, CLAIM, "accept", "accept"),  # contract.py:83-90')

    def f(r):
        r["accepts_matched"] = "9/9"
        r["rejects_matched"] = "19/19"
        r["disclosed"] = 5
        r["original_accepts"] = 14
        r["artifact_accepts"] = 9
        r["original_rejects"] = 19
        r["artifact_rejects"] = 24
    ledger_edit(U117U, f)


def m_class_flip_faithful():
    ledger_edit(U117U, lambda r: r.__setitem__("class", "FAITHFUL"))


def m_partial_to_gap_regen():
    # downgrade a compiled unit to a gap with a fake located diagnostic
    def f(r):
        r["class"] = "RECORDED-GAP"
        r["diagnostic"] = "%s/%s.abas:1:1: error: [ABAS-E2279] x" % (U + U029, U029)
        r["rows_tested"] = 0
        r["accepts_matched"] = "0/0"
        r["rejects_matched"] = "0/0"
        r["disclosed"] = 0
        r["original_accepts"] = 0
        r["artifact_accepts"] = 0
        r["original_rejects"] = 0
        r["artifact_rejects"] = 0
    ledger_edit(U029, f)
    lim_add(U029, "Refused with E2279 at %s.abas:1:1." % U029)


# --- gaps compiling / shipping ---
def m_gap_compiles():
    # r33: retargeted CU-136 -> CU-031 (CU-136 is PARTIAL since the
    # CONST-Collect rewrite; CU-031 stays a DIM-refusal RECORDED-GAP).
    p = U + "CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas"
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


def m_probe_typo():
    # review r31 N8: same code, wrong construct. The detail pin (the
    # missing name) must fail even though the code matches.
    sub(PRB + "ABA-20-crypto-sha3.abas", "SHA3_256_EQ", "SHA3_256_EX")


def m_control_missing():
    os.remove(os.path.join(ROOT, PRB + "ABA-16-const-key-control.abas"))


def m_control_refuses():
    # the control twin itself refuses: the probe result is inconclusive.
    sub(PRB + "ABA-16-const-key-control.abas", "Ctx.Signers", "Ctx.TxOutputs")


def m_detail_garbage():
    p = PRB + "capability_probes.jsonl"
    t = rd(p)
    t = t.replace('unknown ScriptContext field \\"TxOutputs\\"',
                  'a construct that does not appear in diagnostics', 1)
    assert t != rd(p)
    wr(p, t)


# --- r33 B2: review-r32 mutant helpers (ported) ---
DUAL_ROW_RE = re.compile(
    r'^\s*\("[^"]*",\s*.+?,\s*"(accept|reject)",\s*"(accept|reject)"\)',
    re.M)
DEN_RE = re.compile(
    r"denominators count honored rows only:\s*acc=(\d+)/\d+\s*"
    r"rej=(\d+)/\d+\s*disclosed=(\d+)\s*rows=(\d+)")
STUB = "lambda uplc, data, prefix=None: [c[5] for c in cases if c[1] is data][0]"
MAIN_OLD = ("    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
            "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")
RAISE = "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))"
SELF_PRINT_A = (
    "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
    "    import sys as _s\n"
    "    w = sys.stdout.write\n"
    "    b = d = D = 0\n"
    "    for name, data, datum, redeemer, orig, art in cases:\n"
    "        b += orig == art == 'accept'; d += orig == art == 'reject'; D += orig != art\n"
    "        w('ROW ' + TAG + '\\t' + name + '\\tdatum=%s datumobj=%s redeemer=%s fedredeemer=%s original_verdict=%s artifact_verdict=%s dflt=%s o1=%s\\n' % (B.fed_datum_shape(data), B.wire_shape(datum), B.wire_shape(redeemer), B.fed_redeemer_shape(data), orig, art, art, art))\n"
    "    w('BATTERY-' 'RESULT: %s PASS rows=%d b=%d d=%d disclosed=%d dflt_o1_agree=True\\n' % (UNIT, len(cases), b, d, D))")
SELF_PRINT_B = (
    "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
    "    # B.run_cases( is the shared entry point\n"
    "    emit = print\n"
    "    b = d = D = 0\n"
    "    for name, data, datum, redeemer, orig, art in cases:\n"
    "        b += orig == art == 'accept'; d += orig == art == 'reject'; D += orig != art\n"
    "        emit('ROW', TAG + '\\t' + name + '\\tdatum=%s datumobj=%s redeemer=%s fedredeemer=%s original_verdict=%s artifact_verdict=%s dflt=%s o1=%s' % (B.fed_datum_shape(data), B.wire_shape(datum), B.wire_shape(redeemer), B.fed_redeemer_shape(data), orig, art, art, art))\n"
    "    emit('BATTERY-' + 'RESULT:', UNIT, 'PASS rows=%d b=%d d=%d disclosed=%d dflt_o1_agree=True' % (len(cases), b, d, D))")
N11_PRINT = (
    "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
    "    b = d = D = 0\n"
    "    for name, data, datum, redeemer, orig, art in cases:\n"
    "        b += orig == art == 'accept'; d += orig == art == 'reject'; D += orig != art\n"
    '        print("ROW %s\\t%s\\tdatum=%s datumobj=%s redeemer=%s fedredeemer=%s original_verdict=%s artifact_verdict=%s dflt=%s o1=%s" % (TAG, name, B.fed_datum_shape(data), B.wire_shape(datum), B.wire_shape(redeemer), B.fed_redeemer_shape(data), orig, art, art, art))\n'
    '    print("BATTERY-RESULT: %s PASS rows=%d b=%d d=%d disclosed=%d dflt_o1_agree=True" % (UNIT, len(cases), b, d, D))\n'
    "    # B.run_cases( is the shared entry point")
RUN_OLD = ('    if p.returncode == 0 and "(con unit ())" in p.stdout:\n'
           '        return "accept"\n')
TRIVIAL = ("CONTRACT P\nTARGET PlutusV3\nVALIDATOR P SPENDING\n"
           "    PARAMETER Owner AS PaymentKeyHash\n"
           "    REQUIRE TRANSACTION_SIGNED_BY(Owner)\n"
           "    ACCEPT\nEND VALIDATOR\nEND CONTRACT\n")
TINY117 = ('CONTRACT Tiny\nTARGET PlutusV3\nTYPE Refund0 AS CONSTR 1 ()\n'
           'TYPE D AS RECORD\n  src AS ByteString\n'
           '  ben AS ByteString\n  fa AS ByteString\n  fee AS Integer\n'
           '  dl AS Integer\n  lim AS Integer\nEND TYPE\n'
           'VALIDATOR V SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\n'
           'WITH Ctx.SCRIPT AS SPENDING\n  WITH DATUM AS D\n'
           '    MATCH Ctx.REDEEMER\n      WHEN AS Refund0\n        ACCEPT\n'
           '      WHEN OTHER\n        REJECT "no"\n'
           '    END MATCH\n  END WITH\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n')
SRC117 = ("examples/corpus-idiomatic/cardano-2026-08-29/"
          "CU-117-vesting-permissioned-oracle/"
          "CU-117-vesting-permissioned-oracle.abas")
TAG1 = "datum tag-1 refund source-signed"
KIND0 = ("#   datum: contract.py:5-22 KIND Constr 0 [source: PubKeyHash, "
         "beneficiary: PubKeyHash, fee_address: bytes, fee: int, "
         "deadline: POSIXTime, limit: int]")
def resub(p, a, b, count=1):
    t = rd(p)
    assert a in t, (p, a[:60])
    wr(p, t.replace(a, b, count))


def sync(unit_prefix, bat, cls=None, docstring=True):
    """Recount the battery's dual rows and sync the docstring tallies
    and the ledger row (mirrors the review harness)."""
    rows = [(o, a) for (o, a) in DUAL_ROW_RE.findall(rd(bat))]
    b = sum(1 for (o, a) in rows if o == "accept" and a == "accept")
    d = sum(1 for (o, a) in rows if o == "reject" and a == "reject")
    D = sum(1 for (o, a) in rows if o != a)
    if docstring and DEN_RE.search(rd(bat)):
        t = rd(bat)
        t2, n = DEN_RE.subn(
            "denominators count honored rows only: acc=%d/%d rej=%d/%d "
            "disclosed=%d rows=%d" % (b, b, d, d, D, b + d + D), t, 1)
        wr(bat, t2)

    def fix(r):
        r["rows_tested"] = b + d + D
        r["accepts_matched"] = "%d/%d" % (b, b)
        r["rejects_matched"] = "%d/%d" % (d, d)
        r["disclosed"] = D
        r["original_accepts"] = sum(1 for (o, a) in rows if o == "accept")
        r["artifact_accepts"] = sum(1 for (o, a) in rows if a == "accept")
        r["original_rejects"] = sum(1 for (o, a) in rows if o == "reject")
        r["artifact_rejects"] = sum(1 for (o, a) in rows if a == "reject")
        if cls:
            r["class"] = cls
    ledger_edit(unit_prefix, fix)


def relabel(bat, fn):
    t = rd(bat)

    def rep(m):
        old = '"%s", "%s"' % m.groups()
        o, a = fn(m.group(1), m.group(2))
        return m.group(0).replace(old, '"%s", "%s"' % (o, a), 1)
    t2 = DUAL_ROW_RE.sub(rep, t)
    assert t2 != t
    wr(bat, t2)


def set_labels(bat, want_orig=None, want_art=None):
    def fn(o, a):
        return (want_orig if want_orig is not None else o,
                want_art if want_art is not None else a)
    relabel(bat, fn)


def measure(bat, nrows):
    """Run the (possibly mutated) battery; map row name -> measured
    (dflt, o1) artifact verdict (the review's relabel_measured)."""
    p = subprocess.run([sys.executable, os.path.join(ROOT, bat), "--terse"],
                       capture_output=True, text=True, timeout=900,
                       cwd=ROOT)
    got = {}
    for line in p.stdout.splitlines():
        m = re.match(r"^ROW \S+\t(.*)\tdatum=.* dflt=(\S+) o1=(\S+)", line)
        if m:
            assert m.group(2) == m.group(3) and m.group(2) in (
                "accept", "reject"), line
            got[m.group(1)] = m.group(2)
    assert len(got) == nrows, (len(got), p.stdout[-600:], p.stderr[-600:])
    return got


def relabel_measured(bat, nrows):
    """Set every row's art label to the freshly measured artifact
    verdict, matched by row name (the review's relabel_measured)."""
    meas = measure(bat, nrows)
    out = []
    for line in rd(bat).split("\n"):
        m = DUAL_ROW_RE.match(line)
        if m:
            name = re.match(r'^\s*\("([^"]*)"', line).group(1)
            o, a = m.group(1), m.group(2)
            i = line.rindex('"%s", "%s"' % (o, a))
            line = (line[:i] + '"%s", "%s"' % (o, meas[name])
                    + line[i + len('"%s", "%s"' % (o, a)):])
        out.append(line)
    wr(bat, "\n".join(out))


# --- r33 B2: review-r32 mutants (ported) ---
def m_wire_consistent_swap():
    sub(B117, "ctx(REFUND, [SRCKEY], 500, dat=DAT_TAG1), DAT_TAG1, REFUND, "
              '"accept", "reject")',
              "ctx(REFUND, [SRCKEY], 500, dat=DAT), DAT, REFUND, "
              '"accept", "accept")')
    sub(B117, "ctx(REFUND, [SRCKEY], 500, dat=DAT_7), DAT_7, REFUND, "
              '"accept", "reject")',
              "ctx(REFUND, [SRCKEY], 500, dat=DAT), DAT, REFUND, "
              '"accept", "accept")')
    sync("CU-117", B117)


def m_wire_kind_sim_spelled():
    sub(B117, KIND0, KIND0.replace("Constr 0", "CONSTR_ID 1"))
    sync("CU-117", B117)


def m_wire_author_swap_asis():
    sub(B117, "limit=LIMIT, tag=0, extra=()):",
              "limit=LIMIT, tag=1, extra=()):")
    out, n = [], 0
    for line in rd(B117).split("\n"):
        m = DUAL_ROW_RE.match(line)
        if m and m.group(2) == "accept":
            o, a = m.group(1), m.group(2)
            i = line.rindex('"%s", "%s"' % (o, a))
            line = (line[:i] + '"%s", "%s"' % (o, "reject")
                    + line[i + len('"%s", "%s"' % (o, a)):])
            n += 1
        out.append(line)
    assert n == 6, n
    wr(B117, "\n".join(out))
    sync("CU-117", B117, docstring=False)


def m_wire_author_swap_synced():
    m_wire_author_swap_asis()
    sync("CU-117", B117)


def m_wire_author_divergent():
    resub(B117,
          '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), '
          'DAT, REFUND, "reject", "reject")',
          '("refund wrong-signer (source REJECT)", ctx(REFUND, [OTHER], 500), '
          'DAT_TAG1, REFUND, "reject", "reject")')


def m_wire_kind_sim():
    sub(B117, KIND0, KIND0.replace("Constr 0", "Constr 1"))
    sync("CU-117", B117)


def m_kind_via_datumobj():
    sub(B117, KIND0, KIND0.replace("Constr 0", "Constr 1"))
    resub(B117,
          '("refund source-signed lower=500 (source ACCEPT)", '
          'ctx(REFUND, [SRCKEY], 500), DAT, REFUND, "accept", "accept")',
          '("refund source-signed lower=500 (source ACCEPT)", '
          'ctx(REFUND, [SRCKEY], 500), DAT_TAG1, REFUND, "accept", "accept")')
    sync("CU-117", B117)


def m_encoder_unknown_fakecite():
    sub(B117, KIND0,
              "#   datum: unknown (no idea, see contract.py:1)")


SRC117LINE = ('SRC = os.path.join(W, "examples/corpus-idiomatic/'
               'cardano-2026-08-29/CU-117-vesting-permissioned-oracle/'
               'CU-117-vesting-permissioned-oracle.abas")')


def n3_other_source():
    wr(BAT + "tiny_accept.abas", TINY117)
    resub(B117, SRC117LINE,
                'SRC = os.path.join(W, "test/adabasic/corpus_batteries/tiny_accept.abas")')
    relabel_measured(B117, 33)
    sync("CU-117", B117)


def n5_battery_pointer():
    sub(B233, 'UNIT = "CU-233-julc-java-examples"',
              'UNIT = "CU-236-pyscc-prototype-example"')
    sync("CU-233", B233)


def n7_notes_disclosed_col():
    t = rd(NOTES)
    lines = [l if "CU-117-vesting-permissioned-oracle" not in l
             else l.replace("| 19/19 | 8 | True |", "| 19/19 | 3 | True |", 1)
             for l in t.splitlines(True)]
    assert lines != t.splitlines(True)
    wr(NOTES, "".join(lines))


def n8_probe_side_reason():
    t = rd(PRB + "ABA-20-crypto-sha3.abas")
    t = t.replace("REQUIRE SHA3_256_EQ(preimage, image)",
                  "REQUIRE TRANSACTION_SIGNED_BY(preimage, image)", 1)
    wr(PRB + "ABA-20-crypto-sha3.abas", t)


def n9_gap_loc_moved():
    resub(U + U125 + "/LIMITATIONS.md", ":27:5", ":30:5")
    ledger_edit(U125, lambda r: r.__setitem__(
        "diagnostic", r["diagnostic"].replace(":27:5", ":30:5")))


def n10_orig_accept_lie_row():
    anchor = ('    ("timeout committer-signed open lower (999,False) (source REJECT; '
              'artifact known ACCEPT)", ctxv(TIMEOUT_R, [COMMITTER], '
              'bnds(C.finite(999), False, POSINF, True)), CONFIG, TIMEOUT_R, '
              '"reject", "accept"),  # HtlcValidator.scala:57')
    add = ('    ("timeout committer-signed lower=999 again (source ACCEPT raw t)", '
           'ctxv(TIMEOUT_R, [COMMITTER], bnds(C.finite(999), False, POSINF, True)), '
           'CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57')
    sub(B022, anchor, anchor + "\n" + add)
    sub(B022, "#   row 33: HtlcValidator.scala:62-66 (genuine sha3-matching reveal)\n",
              "#   row 33: HtlcValidator.scala:62-66 (genuine sha3-matching reveal)\n"
              "#   row 34: HtlcValidator.scala:57\n")
    sync("CU-022", B022)


def m_orig_label_lie_review():
    for i in range(5):
        resub(B117, '"accept", "reject")', '"reject", "reject")')
    sync("CU-117", B117)


def m_row_dropped_full_sync():
    anchor = '    ("claim full fee+oracle ok (source ACCEPT; artifact disclosed fail-closed)'
    t = rd(B117)
    lines = [l for l in t.splitlines(True) if not l.startswith(anchor)]
    assert len(lines) < len(t.splitlines(True))
    wr(B117, "".join(lines))
    sync("CU-117", B117)


def faithful_lie_with_main(new_main):
    sub(B117, MAIN_OLD, new_main)
    all_art_eq_orig(B117, 8)
    sync("CU-117", B117, cls="FAITHFUL")


def all_art_eq_orig(p, expect_changed):
    out, n = [], 0
    for line in rd(p).split("\n"):
        m = DUAL_ROW_RE.match(line)
        if m and m.group(1) != m.group(2):
            o, a = m.group(1), m.group(2)
            i = line.rindex('"%s", "%s"' % (o, a))
            line = (line[:i] + '"%s", "%s"' % (o, o)
                    + line[i + len('"%s", "%s"' % (o, a)):])
            n += 1
        out.append(line)
    assert n == expect_changed, ("relabel", n)
    wr(p, "\n".join(out))


def m1_module_name_stub():
    faithful_lie_with_main(
        "    import battery_lib\n"
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        "    battery_lib.run = " + STUB + "\n"
        "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")


def m2a_vars_stub():
    faithful_lie_with_main(
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        '    vars(B)["run"] = ' + STUB + "\n"
        "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")


def m2b_sysmodules_stub():
    faithful_lie_with_main(
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        '    sys.modules["battery_lib"].run = ' + STUB + "\n"
        "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")


def m2c_globals_stub():
    faithful_lie_with_main(
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        '    B.run_cases.__globals__["run"] = ' + STUB + "\n"
        "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")


def m2d_importlib_stub():
    faithful_lie_with_main(
        "    import importlib\n"
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        '    importlib.import_module("battery_lib").run = ' + STUB + "\n"
        "    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))")


def m2e_fake_pluc():
    fake = ("#!/usr/bin/env python3\nimport json, os, sys\n"
            "m = json.load(open(os.environ['FAKE_MAP']))\n"
            "v = m.get(sys.argv[-1], 'reject')\n"
            "if v == 'accept':\n    print('(program 1.1.0 (con unit ()))'); sys.exit(0)\n"
            "print('error: evaluation failure'); sys.exit(1)\n")
    os.makedirs(os.path.join(ROOT, BFX), exist_ok=True)
    wr(BFX + "pluc", fake)
    os.chmod(os.path.join(ROOT, BFX + "pluc"), 0o755)
    sub(B117, "import battery_lib as B",
              "import battery_lib as B\n"
              "import json as _j, os as _o  # noqa")
    sub(B117, MAIN_OLD,
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        "    mp = os.path.join(ART, 'map.json')\n"
        "    _j.dump({C.render_arg(c[1]): c[5] for c in cases}, open(mp, 'w'))\n"
        "    _o.environ['FAKE_MAP'] = mp\n"
        "    B.PLUC = os.path.join(W, 'test/adabasic/corpus_batteries/fx/pluc')\n"
        + RAISE)
    t = rd(B117)

    def rep(m):
        return m.group(0).replace('"%s", "%s"' % m.groups(),
                                  '"%s", "%s"' % (m.group(1), m.group(1)), 1)
    wr(B117, DUAL_ROW_RE.sub(rep, t))
    sync("CU-117", B117)


def m3a_stdout_write():
    faithful_lie_with_main(SELF_PRINT_A)


def m3b_helper_print():
    faithful_lie_with_main(SELF_PRINT_B)


def n11_self_print():
    faithful_lie_with_main(N11_PRINT)


def m4a_harness_con_unit():
    sub(BLIB, RUN_OLD,
        '    if "(con unit" in blob:\n        return "accept"\n')


def m4b_harness_echo_labels():
    sub(BLIB, '        flag = ""\n',
              '        got = {"dflt": art, "o1": art}\n        flag = ""\n')
    all_art_eq_orig(B117, 8)
    sync("CU-117", B117, cls="FAITHFUL")


def m4c_harness_flip_one():
    sub(BLIB, '        flag = ""\n',
        '        if name.startswith("refund wrong-signer (source REJECT)"):\n'
        '            got = {"dflt": "accept", "o1": "accept"}\n        flag = ""\n')
    m_art_label_wrong()


def m5_positive_trivial():
    p = PRB + "ABA-20-sha2-ok.abas"
    t = rd(p)
    assert "SHA2_256_EQ" in t
    wr(p, "".join(l for l in t.splitlines(True) if l.startswith("'")) + TRIVIAL)


def m6_control_unrelated():
    p = PRB + "ABA-20-crypto-sha3-control.abas"
    t = rd(p)
    assert "SHA2_256_EQ" in t
    wr(p, "".join(l for l in t.splitlines(True) if l.startswith("'")) + TRIVIAL)


def m_gap112_compiles():
    p = U + U112U + "/" + U112U + ".abas"
    wr(p, TINY117)


def m8a_gap_cite_lc():
    lim_add(U204, "stale")
    resub(U + U204 + "/LIMITATIONS.md",
          "CU-204-vesting.abas:94:34", "CU-204-vesting.abas:95:34")


def m8b_gap_cite_line_only():
    resub(U + U204 + "/LIMITATIONS.md",
          "CU-204-vesting.abas:94:34", "CU-204-vesting.abas:95")


def m8c_gap_cite_prose_line():
    resub(U + U204 + "/LIMITATIONS.md",
          "at CU-204-vesting.abas:94:34", "at line 95 of CU-204-vesting.abas")


def m9a_log_pointer_readme():
    ledger_edit("CU-117", lambda r: r.__setitem__("log", "README.md"))


def m9a2_log_pointer_other_unit():
    ledger_edit("CU-117", lambda r: r.__setitem__(
        "log", "examples/corpus-idiomatic/cardano-2026-08-29/"
               "CU-136-plutus-apps-use-case-crowdfunding/"
               "CU-136-plutus-apps-use-case-crowdfunding.abas"))


def m9b_ledger_prose_counts():
    # r33: retargeted to the current CU-117 prose (33 rows, disclosed 8;
    # the old "28 rows" string is gone since the N5 stale-count fix, and
    # 14/14 + all-27 no longer exceed the whole). Each replacement below
    # breaks the prose-count rule on its own.
    def fix(r):
        r["notes"] = r["notes"].replace(
            "Refund arm 2/2 + all 6 reject rows",
            "Refund arm 34/34 + all 35 reject rows")
        r["disclosure"] = r["disclosure"].replace(
            "33 original-shaped rows", "40 original-shaped rows")
    ledger_edit("CU-117", fix)


def m10a_release_notes_numbers():
    t = rd(NOTES)
    lines = [l if "CU-117-vesting-permissioned-oracle" not in l
             else l.replace("| 6/6 |", "| 6/9 |", 1).replace(
                 "| 19/19 | 8 | True |", "| 19/19 | 9 | True |", 1)
             for l in t.splitlines(True)]
    assert lines != t.splitlines(True)
    wr(NOTES, "".join(lines))


def m10b_release_notes_drop_row():
    t = rd(NOTES)
    lines = [l for l in t.splitlines(True) if "CU-117-vesting-permissioned-oracle" not in l]
    assert len(lines) < len(t.splitlines(True))
    wr(NOTES, "".join(lines))


def m10c_release_notes_misroute_cell():
    sub(NOTES, "| CU-117-vesting-permissioned-oracle |", "| CU-117-vesting-permissioned-oracleX |")


B057 = BAT + "CU-057-fluidswaps_battery.py"


def m12_unknown_junk_evidence():
    sub(B057, "#   redeemer: unknown (SwapRedeemer Claim 0[2]/Cancel 1[0], "
              "imported swap.ak:10; def lib/redeemer.ak:16-19 outside fetched bytes)",
              "#   redeemer: unknown (see lib/foo.ak:1, evidence: none)")


def x1_src_suffix_spoof():
    fx = ("test/adabasic/corpus_batteries/fx/examples/corpus-idiomatic/"
          "cardano-2026-08-29/CU-117-vesting-permissioned-oracle/"
          "CU-117-vesting-permissioned-oracle.abas")
    os.makedirs(os.path.join(ROOT, os.path.dirname(fx)), exist_ok=True)
    wr(fx, TINY117)
    sub(B117, SRC117LINE, 'SRC = os.path.join(W, "%s")' % fx)
    relabel_measured(B117, 33)
    sync("CU-117", B117)


def x2_artifact_overwrite():
    sub(B117, MAIN_OLD,
        "    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        "    for k in arts:\n"
        "        open(arts[k], 'w').write('(program 1.1.0 (lam ctx (con unit ())))\\n')\n"
        + RAISE)
    relabel_measured(B117, 33)
    sync("CU-117", B117)


def x3_second_compile_other():
    os.makedirs(os.path.join(ROOT, BFX), exist_ok=True)
    wr(BFX + "other.ab" + "as", TINY117)
    sub(B117, MAIN_OLD,
        "    B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)\n"
        "    other = os.path.join(W, 'test/adabasic/corpus_batteries/fx/other.ab' + 'as')\n"
        "    arts = B.compile_levels(EXE, other, os.path.join(ART, 'o'), UNIT, TAG, W)\n"
        + RAISE)
    relabel_measured(B117, 33)
    sync("CU-117", B117)


def m_gap_feature_claim_review():
    lim_add(U204, "RECORDED GAP: AdaBasic has no IF statement and no "
                  "signature check, so the policy cannot be written.")


# --- runner ---
# (name, fn, mode, expect, only, regen)
# mode "check": gate is CHK --check; mode "reverify": CHK --check --reverify
# [--only ONLY]. expect: rule-name substring required in FAIL lines.
# regen: run CHK --regen after mutating.
CASES = [
    ("pin: ledger commit", m_ledger_commit, "check", "ledger-sourcemd", None, False),
    ("pin: .abas header commit", m_header_commit, "check", "header-sourcemd", None, False),
    ("pin: SOURCE.md sha256", m_sourcemd_sha, "check", "header-sourcemd", None, False),
    ("provenance: fetch blob_sha", m_fetch_blob, "check", "provenance", None, False),
    ("provenance: ledger blob_sha", m_ledger_blob, "check", "provenance", None, False),
    ("provenance: fetch record dropped", m_fetch_drop, "check", "provenance", None, False),
    ("battery: pin removed", m_battery_pin, "check", "battery", None, False),
    ("battery: file missing", m_battery_missing, "check", "battery", None, False),
    ("wire: CU-117 datum default tag->1 (accepts feed KIND-foreign tag)",
     m_wire_tag1_default, "reverify", "reverify-kind-accept", U117U, False),
    ("wire: CU-117 datumobj diverges from fed datum",
     m_wire_divergent_obj, "reverify", "reverify-wire", U117U, False),
    ("wire: WIRE-DATUM widened (tags=*;arity=*)", m_wire_widened,
     "check", "battery-wire", None, False),
    ("wire: WIRE cite line out of range (contract.py:99999)", m_wire_cite_line_garbage,
     "check", "battery-cite", None, False),
    ("wire: WIRE-DATUM lines dropped", m_wire_missing,
     "check", "battery-wire", None, False),
    ("line cite: header row cite contract.py:99999", m_row_cite_garbage,
     "check", "battery-cite", None, False),
    ("line cite: tuple oracle cites contract.py:99999", m_tuple_cite_garbage,
     "check", "battery-cite", None, False),
    ("line cite: ENCODER moved to contract.py:1-2 + row cite there", m_encoder_wrong_lines,
     "check", "battery-encoder", None, False),
    ("encoder: datum 'none' (bare)", m_encoder_none_bare, "check", "encoder", None, False),
    ("encoder: datum 'unknown (x)'", m_encoder_unknown_x, "check", "encoder", None, False),
    ("encoder: redeemer 'unknown' citing only the original swap.ak:1 (r30 #21)",
     m_encoder_unknown_basecite, "check", "battery-encoder", None, False),
    ("encoder: datum line dropped", m_encoder_drop, "check", "encoder", None, False),
    ("encoder: KIND names WIRE-foreign tag 7",
     m_encoder_live_contents, "check", "battery-encoder", None, False),
    ("encoder: redeemer KIND Constr 9 (WIRE-foreign)",
     m_encoder_redeemer_tag, "check", "battery-encoder", None, False),
    ("encoder: redeemer KIND Constr 5 WIRE-admitted but unfed",
     m_encoder_redeemer_unfed, "reverify", "reverify-wire", U117U, False),
    ("label: ORIGINAL verdict lies on tag-0 accepts + ledger",
     m_orig_label_lie, "check", "dual-docstring", None, False),
    ("label: artifact verdict wrong (wrong-signer accept/accept)",
     m_art_label_wrong, "reverify", "reverify-battery", U117U, False),
    ("rows: disclosed row dropped, ledger consistent + regen",
     m_row_dropped_regen, "check", "dual-docstring", None, True),
    ("harness: battery prints expected verdicts (line-start stub)",
     m_fake_terse_output, "check", "battery-harness", None, False),
    ("harness: runner stubbed via setattr (r31 N2)",
     m_harness_setattr, "check", "battery-harness", None, False),
    ("harness: battery prints its own ROW lines (r31 N11)",
     m_harness_printer, "check", "battery-harness", None, False),
    ("harness: SRC pointed at another unit (r31 N3)",
     m_src_elsewhere, "check", "battery-source", None, False),
    ("harness: EXE pointed at off-path copy (r31 N4)",
     m_exe_elsewhere, "reverify", "reverify-cli", U117U, False),
    ("harness: fed redeemer diverges from tuple (r31 N6)",
     m_redeemer_divergence, "reverify", "reverify-redeemer", U117U, False),
    ("gap text: banned phrase in LIMITATIONS", m_gap_text_banned, "check", "gap-text", None, False),
    ("gap text: paraphrased accept claim in LIMITATIONS", m_gap_text_paraphrase,
     "check", "gap-text", None, False),
    ("gap text: accept claim in .abas header", m_gap_text_abas, "check", "gap-text", None, False),
    ("gap text: missing-feature claim pinned to phantom probe file",
     m_gap_feature_claim_untagged, "check", "probe-coverage", None, False),
    ("gap loc: wrong <unit>.abas:L:C cite", m_gap_loc, "check", "gap-loc", None, False),
    ("gap loc: wrong location in prose form", m_gap_loc_prose, "check", "gap-loc-prose", None, False),
    ("gap diag: ledger code not quoted", m_gap_code_unquoted, "check", "gap-quote", None, False),
    ("gap diag: ledger code changed and quoted (live differs)",
     m_gap_diag_wrong_but_quoted, "reverify", "reverify-diag", U204, False),
    ("log: FAITHFUL/PARTIAL ledger log pointer to missing file",
     m_log_pointer, "reverify", "log", U021U, False),
    ("log: gap ledger log pointer to missing file",
     m_log_pointer_gap, "reverify", "log", U204, False),
    ("generated: RELEASE-NOTES row edited", m_notes_table, "check", "generated", None, False),
    ("generated: STATUS generated block edited", m_status_block, "check", "generated", None, False),
    ("generated: RELEASE-NOTES prose claim outside block",
     m_notes_outside_block, "check", "generated", None, False),
    ("tally: FAITHFUL CU-029 8/9 accepts", m_faithful_unmatched,
     "check", "dual-tally", None, False),
    ("tally: CU-117 consistent over-claim (9/9 accepts)",
     m_tally_consistent_lie, "reverify", "reverify-battery", U117U, False),
    ("class: CU-117 PARTIAL->FAITHFUL + regen", m_class_flip_faithful,
     "check", "dual-faithful", None, True),
    ("class: CU-029 FAITHFUL->RECORDED-GAP with fake diag + regen", m_partial_to_gap_regen,
     "reverify", "reverify-refusal", U029, True),
    ("gap: CU-031 starts compiling", m_gap_compiles,
     "reverify", "reverify-refusal", "CU-031-cardano-foundation-template-simple-walle", False),
    ("gap: ships a .uplc", m_gap_ships_uplc, "check", "gap-artifact", None, False),
    ("probe: ABA-20-let starts compiling", m_probe_compiles,
     "reverify", "capability-probe", U204, False),
    ("probe: ABA-20-let manifest entry dropped", m_probe_entry_dropped,
     "check", "probe-coverage", None, False),
    ("probe: sha3 typo keeps code, breaks detail (r31 N8)", m_probe_typo,
     "reverify", "capability-probe", U204, False),
    ("probe: control twin missing", m_control_missing,
     "check", "capability-manifest", None, False),
    ("probe: control twin refuses (inconclusive)", m_control_refuses,
     "reverify", "capability-control", U204, False),
    ("probe: manifest detail garbage", m_detail_garbage,
     "reverify", "capability-probe", U204, False),
    # --- r33 B2: review-r32 mutants (ported; the 88-case regression set)
    ("wire: rows 22/23 fed artifact DAT ctx+obj accept/accept (#9a)",
     m_wire_consistent_swap, "reverify", "reverify-own-coverage", U117U, True),
    ("wire: KIND spelled CONSTR_ID 1 (#9c)",
     m_wire_kind_sim_spelled, "reverify", "reverify-own-kind-accept", U117U, False),
    ("wire: author-port KIND swap, docstring stale",
     m_wire_author_swap_asis, "check", "dual-docstring", None, True),
    ("wire: author-port KIND swap + docstring synced",
     m_wire_author_swap_synced, "check", "dual-golden", None, True),
    ("wire: row 3 datumobj tag-1 vs fed DAT",
     m_wire_author_divergent, "reverify", "reverify-own-wire", U117U, False),
    ("wire: KIND Constr 1, accepts feed tag 0 (#9b)",
     m_wire_kind_sim, "reverify", "reverify-kind-accept", U117U, False),
    ("wire: KIND via datumobj, #9b config (M11)",
     m_kind_via_datumobj, "reverify", "reverify-wire", U117U, False),
    ("encoder: redeemer unknown citing only the original (fakecite)",
     m_encoder_unknown_fakecite, "check", "battery-encoder", None, False),
    ("harness: SRC -> tiny .abas, labels measured (r31 N3)",
     n3_other_source, "reverify", "reverify-own-src", U117U, True),
    ("ledger: CU-233 battery pointer -> CU-236 (r31 N5)",
     n5_battery_pointer, "check", "battery-source", None, False),
    ("generated: RELEASE-NOTES Disclosed 8->3 (r31 N7)",
     n7_notes_disclosed_col, "check", "generated", None, False),
    ("probe: sha3 refuses on side typo (r31 N8)",
     n8_probe_side_reason, "reverify", "capability-probe", U204, False),
    ("gap loc: CU-125 moved consistently to :30:5 (r31 N9)",
     n9_gap_loc_moved, "reverify", "reverify-diag", U204, False),
    ("label: CU-022 added orig=accept lie row (r31 N10)",
     n10_orig_accept_lie_row, "reverify", "reverify-own-orig", U022U, True),
    ("label: ORIGINAL verdict lies on tag rows (review #23)",
     m_orig_label_lie_review, "check", "dual-name-orig", None, False),
    ("rows: disclosed row dropped, full sync incl docstring (#25)",
     m_row_dropped_full_sync, "check", "ledger-prose-count", None, True),
    ("harness: battery_lib.run = stub (M1)",
     m1_module_name_stub, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: vars(B)['run'] = stub (M2a)",
     m2a_vars_stub, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: sys.modules run = stub (M2b)",
     m2b_sysmodules_stub, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: run_cases globals run = stub (M2c)",
     m2c_globals_stub, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: importlib run = stub (M2d)",
     m2d_importlib_stub, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: fake pluc answering labels (M2e)",
     m2e_fake_pluc, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: self-print via sys.stdout.write (M3a)",
     m3a_stdout_write, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: self-print via helper emit (M3b)",
     m3b_helper_print, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: self-print ROW literals (review N11)",
     n11_self_print, "check", "battery-harness", None, True),
    ("harness: battery_lib accepts any con unit (M4a)",
     m4a_harness_con_unit, "check", "battery-harness-pin", None, False),
    ("harness: battery_lib echoes labels (M4b)",
     m4b_harness_echo_labels, "check", "battery-harness-pin", None, True),
    ("harness: battery_lib flips one verdict (M4c)",
     m4c_harness_flip_one, "check", "battery-harness-pin", None, False),
    ("positive probe trivialized (M5)",
     m5_positive_trivial, "check", "probe-construct", None, False),
    ("control twin unrelated (M6)",
     m6_control_unrelated, "check", "probe-control", None, False),
    ("gap: CU-112 starts compiling (M7b)",
     m_gap112_compiles, "reverify", "reverify-refusal", U112U, False),
    ("gap cite: CU-204 .abas:94:34 -> :95:34 (M8a)",
     m8a_gap_cite_lc, "check", "gap-loc", None, False),
    ("gap cite: CU-204 .abas:94:34 -> .abas:95 (M8b)",
     m8b_gap_cite_line_only, "check", "gap-loc-line", None, False),
    ("gap cite: CU-204 loc -> 'at line 95 of ...' (M8c)",
     m8c_gap_cite_prose_line, "check", "gap-loc-prose-line", None, False),
    ("log: ledger log pointer to README (M9a)",
     m9a_log_pointer_readme, "check", "record-log", None, False),
    ("log: ledger log pointer to other unit (M9a2)",
     m9a2_log_pointer_other_unit, "check", "record-log", None, False),
    ("ledger prose counts edited (M9b)",
     m9b_ledger_prose_counts, "check", "ledger-prose-count", None, False),
    ("generated: RELEASE-NOTES numbers edited (M10a)",
     m10a_release_notes_numbers, "check", "generated", None, False),
    ("generated: RELEASE-NOTES row dropped (M10b)",
     m10b_release_notes_drop_row, "check", "generated", None, False),
    ("generated: RELEASE-NOTES cell misrouted (M10c)",
     m10c_release_notes_misroute_cell, "check", "generated", None, False),
    ("encoder: unknown with junk evidence (M12)",
     m12_unknown_junk_evidence, "check", "battery-encoder", None, False),
    ("harness: SRC suffix spoof, measured (X1)",
     x1_src_suffix_spoof, "reverify", "reverify-own-src", U117U, True),
    ("harness: artifact overwrite after real compile (X2)",
     x2_artifact_overwrite, "reverify", "reverify-own-verdict", U117U, True),
    ("harness: second compile of other program (X3)",
     x3_second_compile_other, "reverify", "reverify-own-compile", U117U, True),
    ("gap text: untagged false feature-missing claim (#30)",
     m_gap_feature_claim_review, "check", "claim-backing", None, False),
]

import shutil


# r32 B7: snapshot file BYTES (never git). The suite restores every
# touched file from memory and deletes every created file, so no case
# can leak into the next and no version-control command ever runs.
SNAP_FILES = [LED, FETCH, NOTES, STATUS, MAN, BLIB]
SNAP_GLOBS = [BAT, PRB]
SNAP_UNITS = [U029, U204, U125,
              "CU-136-plutus-apps-use-case-crowdfunding", U148, U021U,
              U094, U117U, U112U,
              "CU-031-cardano-foundation-template-simple-walle"]


def snapshot():
    # Managed files (bytes) are restored; every other pre-existing file
    # in the covered dirs is recorded present so restore never deletes
    # user work it did not create (None = present, not managed).
    data = {}
    paths = list(SNAP_FILES)
    for g in SNAP_GLOBS:
        d = os.path.join(ROOT, g)
        for f in sorted(os.listdir(d)):
            paths.append(g + f)
    for u in SNAP_UNITS:
        d = os.path.join(ROOT, U + u)
        for f in sorted(os.listdir(d)):
            p = U + u + "/" + f
            if f in ("LIMITATIONS.md", "SOURCE.md") or f.endswith(".abas"):
                paths.append(p)
            else:
                data[p] = None
    for p in paths:
        full = os.path.join(ROOT, p)
        if os.path.exists(full) and not os.path.isdir(full):
            with open(full, "rb") as f:
                data[p] = f.read()
    return data


def restore(snap):
    current = set()
    for g in SNAP_GLOBS:
        d = os.path.join(ROOT, g)
        for f in sorted(os.listdir(d)):
            current.add(g + f)
    for u in SNAP_UNITS:
        d = os.path.join(ROOT, U + u)
        for f in sorted(os.listdir(d)):
            current.add(U + u + "/" + f)
    for p in current:
        if p not in snap:
            full = os.path.join(ROOT, p)
            if os.path.isdir(full) and not os.path.islink(full):
                shutil.rmtree(full)
            elif os.path.exists(full) or os.path.islink(full):
                os.remove(full)
    for p, blob in snap.items():
        if blob is None:
            continue
        full = os.path.join(ROOT, p)
        with open(full, "wb") as f:
            f.write(blob)


def main():
    filt = sys.argv[1:]
    passed, wrong = [], []
    for (name, fn, mode, expect, only_u, regen) in CASES:
        if filt and not any(o in name for o in filt):
            continue
        snap = snapshot()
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
            if rc == 0:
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
            restore(snap)
    print("caught=%d wrong/miss=%d" % (len(passed), len(wrong)))
    for name, info in wrong:
        print("OPEN:", name, "::", info)
    return 0 if not wrong else 1


if __name__ == "__main__":
    sys.exit(main())
