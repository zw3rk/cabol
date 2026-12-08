"""Shared shell-DATA context renderers for corpus batteries (lane 94 r31).

Verbatim semantics of review-r30 ctx28 + q3/C ctxc + q3/B plib renderers:
every field is a real Plutus V3 encoding (TxInfo 16 fields,
TxInInfo/TxOut/Address/Value/OutputDatum, Spending/Minting purposes).
Batteries that feed hand-built ScriptContext strings import these instead of
re-transcribing them. `shape_of` computes the checker's datum=/redeemer=
shape token from the fed shell-DATA string; `run_rows` compiles (via
battery_lib), evaluates every row at default and -O1 with the pinned pluc,
and prints checker-format ROW + single BATTERY-RESULT lines.
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "scripts", "cost"))
import battery_lib_cardalog as B

PLUC = B.PLUC
OWN = "11" * 32
OTHER = "22" * 32
SH = "aa" * 28
CS = "cc" * 28
TN = "abcd"
BEN = "bb" * 28
DH = "dd" * 32


def value(entries):
    by = {}
    for (cs, tn), q in entries.items():
        by.setdefault(cs, []).append((tn, q))
    return "Map [%s]" % ", ".join("(B #%s, Map [%s])" % (cs, ", ".join("(B #%s, I %d)" % (tn, q) for tn, q in sorted(by[cs]))) for cs in sorted(by))


def addr(h, script=False):
    return "Constr 0 [%s, Constr 1 []]" % (("Constr 1 [B #%s]" if script else "Constr 0 [B #%s]") % h)


def txout(h, lovelace, extra=None, script=False, datum="Constr 0 []"):
    v = {("", ""): lovelace}
    v.update(extra or {})
    return "Constr 0 [%s, %s, %s, Constr 1 []]" % (addr(h, script), value(v), datum)


def txin(txid, idx, out):
    return "Constr 0 [Constr 0 [B #%s, I %d], %s]" % (txid, idx, out)


def spend(txid=OWN, idx=0, datum=None):
    return "Constr 1 [Constr 0 [B #%s, I %d], %s]" % (txid, idx, "Constr 1 []" if datum is None else "Constr 0 [%s]" % datum)


NEG = "Constr 0 [Constr 0 [], Constr 1 []]"
POSINF = "Constr 0 [Constr 2 [], Constr 1 []]"


def lb(t, closed=True):
    return "Constr 0 [Constr 1 [I %d], Constr %d []]" % (t, 1 if closed else 0)


def ub(t, closed=True):
    return "Constr 0 [Constr 1 [I %d], Constr %d []]" % (t, 1 if closed else 0)


def rng(lo=None, hi=None):
    return "Constr 0 [%s, %s]" % (lo or NEG, hi or POSINF)


def ctx(inputs, outputs, sigs=(), mint=None, redeemer="Constr 0 []", purpose=None, range_=None, fee=0, txid="77" * 32, votes="Map []", proposals=()):
    if purpose is None:
        purpose = spend()
    return ("(con data (Constr 0 [Constr 0 [List [%s], List [], List [%s], I %d, %s, List [], Map [], "
            "%s, List [%s], Map [], Map [], "
            "B #%s, %s, List [%s], Constr 1 [], Constr 1 []], %s, %s]))"
            % (", ".join(inputs), ", ".join(outputs), fee, value(mint or {}), range_ or rng(),
               ", ".join("B #%s" % k for k in sigs),
               txid, votes, ", ".join(proposals), redeemer, purpose))


NEGINF = "Constr 0 []"
POSINF_V = "Constr 2 []"


def fin(t):
    return "Constr 1 [I %d]" % t


def T(b):
    return "Constr 1 []" if b else "Constr 0 []"


def rngv(lo=NEGINF, lo_closed=True, hi=POSINF_V, hi_closed=True):
    return "Constr 0 [Constr 0 [%s, %s], Constr 0 [%s, %s]]" % (lo, T(lo_closed), hi, T(hi_closed))


ALWAYS = rngv()


def ctxv(inputs=None, outputs=None, sigs=(), mint=None, redeemer="I 0", purpose=None, validity=ALWAYS,
         votes="Map []", ref_inputs=(), certs=(), wdrl="Map []", txid="77" * 32, datums="Map []", redeemers="Map []"):
    if inputs is None:
        inputs = [txin(OWN, 0, txout(SH, 10, {(CS, TN): 1}, script=True))]
    if outputs is None:
        outputs = [txout(BEN, 50, {(CS, TN): 5}, datum="Constr 1 [B #%s]" % DH)]
    if purpose is None:
        purpose = spend()
    return ("(con data (Constr 0 [Constr 0 [List [%s], List [%s], List [%s], I 0, %s, List [%s], %s, "
            "%s, List [%s], %s, %s, "
            "B #%s, %s, List [], Constr 1 [], Constr 1 []], %s, %s]))"
            % (", ".join(inputs), ", ".join(ref_inputs), ", ".join(outputs), value(mint or {}), ", ".join(certs), wdrl,
               validity, ", ".join("B #%s" % k for k in sigs), redeemers, datums, txid, votes, redeemer, purpose))


def shape_of(s):
    """Checker datum=/redeemer= shape token for a fed shell-DATA string."""
    if s is None:
        return "none"
    s = s.strip()
    if s.startswith("Constr"):
        tag = s.split(None, 2)[1]
        inner = s[s.index("[") + 1:s.rindex("]")]
        if not inner.strip():
            return "Constr:%s:0" % tag
        depth = 0
        n = 1
        for ch in inner:
            if ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
            elif ch == "," and depth == 0:
                n += 1
        return "Constr:%s:%d" % (tag, n)
    if s.startswith("I "):
        return "int"
    if s.startswith("B #"):
        return "bytes"
    if s.startswith("Map"):
        return "map"
    if s.startswith("List"):
        return "list"
    return "unknown"


def run(uplc, arg):
    r = subprocess.run([PLUC, "--timeout", "120", str(uplc), "--arg", arg],
                       capture_output=True, text=True, timeout=300)
    if r.returncode == 0 and "(con unit ())" in r.stdout:
        return "accept"
    if r.returncode == 6:
        return "reject"
    return "ERR%d" % r.returncode


def run_rows(tag, unit, rows, arts):
    """rows: (name, orig, art, (ctxstr, datumstr, redstr), cite). Prints ROW + BATTERY-RESULT. Returns rc."""
    b = d = disclosed = 0
    fails = 0
    agree = True
    total = 0
    for name, orig, art, fed, cite in rows:
        total += 1
        ctxstr, datumstr, redstr = fed
        ds, rs = shape_of(datumstr), shape_of(redstr)
        got = {lvl: (run(arts[lvl], ctxstr) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (tag, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (unit, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    return 0 if ok else 1
