# PROVENANCE (lane 94 r31, mechanically checked):
#   unit: CU-041-cardano-foundation-template-vesting-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vesting/onchain/aiken/validators/vesting.ak
#   fetched blob sha: d2c8e30a07e5b288b14c44e246505eddba8154f9 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef (== SOURCE.md cardalog pin)
# DEPLOYMENT: the unit ships a sibling datum module cu041_vesting_datum_v1.clog
# (vesting_datum(integer, payment_key_hash, payment_key_hash)) resolving before
# the stdlib; the owner/beneficiary keys are enrolled test keys (no sidecar).
# SOURCE COPY: repo artifact (r31: existing clauses compile unchanged once the
# sibling module resolves).
# WIRE SHAPE (verified row-by-row against the fetched original vesting.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: VestingDatum{lock_until: Int, owner: ByteArray, beneficiary: ByteArray} = Constr 0 [I, B, B] (vesting.ak:24)
#   redeemer: unit (vesting.ak:25, ignored)
#   validator: owner-clawback anytime owner signs (:32-33); beneficiary after lock (:35-36)
# WIRE-DATUM: Constr(tags=0;arity=3) | Constr(tags=0;arity=2) | Constr(tags=1;arity=3) @ vesting.ak:24 | none @ vesting.ak:29
#   (row 11 negative control: absent datum, owner signs: both REJECT)
#   (relocated datum shapes plus the 2-field and tag-1 negative rows;
#   the 27-byte-owner tightening row feeds Constr 0 [I, B(27), B])
# WIRE-REDEEMER: Constr(tags=0;arity=0) | int @ vesting.ak:25
#   (the source ignores the redeemer; the battery feeds unit plus int 3)
#   row 1: vesting.ak:32-33 (owner signs, no time bound: both ACCEPT)
#   row 2: vesting.ak:33 (owner signs, before lock: both ACCEPT)
#   row 3: vesting.ak:35-36 (beneficiary, closed lower = T+1: both ACCEPT)
#   row 4: vesting.ak:36 (beneficiary, closed lower = T: both REJECT strict)
#   row 5: vesting.ak:36 (beneficiary, closed lower = T-1: both REJECT)
#   row 6: vodka exclusive (beneficiary, open lower = T: both ACCEPT)
#   row 7: vodka exclusive (beneficiary, open lower = T-1: both REJECT)
#   row 8: vesting.ak (beneficiary, -inf lower: both REJECT)
#   row 9: vesting.ak:32-37 (stranger signs after lock: both REJECT)
#   row 10: vesting.ak:32-37 (no signer after lock: both REJECT)
#   row 11: vesting.ak:29 (datum absent: both REJECT expect Some)
#   row 12: vesting.ak:24 (datum 2-field: both REJECT cast)
#   row 13: vesting.ak:24 (datum tag 1: both REJECT cast)
#   row 14: DISCLOSED (27-byte owner field: source ACCEPT, artifact REJECT tightening)
#   row 15: vesting.ak:25 (int redeemer: both ACCEPT ignored)
#   row 16: vesting.ak:41-43 (minting purpose: both REJECT)
#   row 17: vesting.ak:35-36 (beneficiary, closed lower = T+1 with finite upper D+1: valid_after reads the lower bound only, both ACCEPT)
#   row 18: vesting.ak:36 (beneficiary, -inf lower with finite upper D+1: non-finite lower fails valid_after and lower_endpoint, both REJECT)
"""Battery CU-041-cardano-foundation-template-vesting-aike (PARTIAL: 27-byte-owner tightening disclosed).

Oracle: pinned original vesting/onchain/aiken/validators/vesting.ak @ cbc86fc5.
Owner-clawback anytime the owner signs; beneficiary strictly after the lock.
The artifact reads the vesting datum through the sibling schema module and
matches on all rows but the decided payment-key strictness (a 27-byte owner
key rejects here while Aiken ByteArray decodes any length). Rows 17-18 pin
the upper-bound boundary class (valid_after reads the lower bound only;
-infinite lowers fail on both sides), agreeing on both sides.
18 rows, dflt/-O1 agree.
"""
import os
import subprocess
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
PLUC = B.PLUC
UNIT = "CU-041-cardano-foundation-template-vesting-aike"
TAG = "cu041"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "orig-cache/CU-041-cardano-foundation-template-vesting-aike/vesting.ak"

SCRIPT = "ee" * 28
OWNR = "01" * 28
BENF = "02" * 28
STR = "99" * 28
OWN = "11" * 32
T = 1672843961000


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


def ub(t):
    return "Constr 0 [Constr 1 [I %d], Constr 1 []]" % t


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


def d(lock=T, o=OWNR, b=BENF):
    return "Constr 0 [I %d, B #%s, B #%s]" % (lock, o, b)


def c(sigs, r=None, datum=None, purpose=None, red="Constr 0 []", absent=False):
    dd = datum or d()
    ins = [txin(OWN, 0, txout(SCRIPT, 5_000_000, script=True, datum="Constr 2 [%s]" % dd))]
    return (ctx(ins, [txout(BENF, 4_000_000)], sigs=sigs, redeemer=red, range_=r,
                purpose=purpose or spend(datum=None if absent else dd)),
            None if absent else dd, red)


def shape_of(s):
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


rows = [
  ("owner signs, no time bound", "accept", "accept", c([OWNR]), ORIG + ":32-33 clawback"),
  ("owner signs, before lock", "accept", "accept", c([OWNR], rng(lb(T - 10))), ORIG + ":33"),
  ("beneficiary signs, closed lower = T+1", "accept", "accept", c([BENF], rng(lb(T + 1))), ORIG + ":35-36 valid_after lower>T"),
  ("beneficiary signs, closed lower = T", "reject", "reject", c([BENF], rng(lb(T))), ORIG + ":36 strict"),
  ("beneficiary signs, closed lower = T-1", "reject", "reject", c([BENF], rng(lb(T - 1))), ORIG + ":36"),
  ("beneficiary signs, open lower = T", "accept", "accept", c([BENF], rng(lb(T, closed=False))), ORIG + ":vodka exclusive lower>=T"),
  ("beneficiary signs, open lower = T-1", "reject", "reject", c([BENF], rng(lb(T - 1, closed=False))), ORIG + ":vodka exclusive"),
  ("beneficiary signs, -inf lower", "reject", "reject", c([BENF]), ORIG + ":valid_after non-finite False"),
  ("stranger signs after lock", "reject", "reject", c([STR], rng(lb(T + 5))), ORIG + ":32-37"),
  ("no signer after lock", "reject", "reject", c([], rng(lb(T + 5))), ORIG + ":32-37"),
  ("datum absent, owner signs", "reject", "reject", c([OWNR], absent=True), ORIG + ":29 expect Some"),
  ("datum 2-field (FC01 shape), owner signs", "reject", "reject", c([OWNR], datum="Constr 0 [B #%s, I %d]" % (OWNR, T)), ORIG + ":24 cast"),
  ("datum tag 1, owner signs", "reject", "reject", c([OWNR], datum="Constr 1 [I %d, B #%s, B #%s]" % (T, OWNR, BENF)), ORIG + ":24 cast"),
  ("27-byte owner field, beneficiary after lock", "accept", "reject", c([BENF], rng(lb(T + 5)), datum=d(o="01" * 27)), "source ByteArray decodes any length; artifact payment_key_hash needs 28B"),
  ("int redeemer, owner signs", "accept", "accept", c([OWNR], red="I 3"), ORIG + ":25 _redeemer ignored"),
  ("minting purpose, owner signs", "reject", "reject", c([OWNR], purpose="Constr 0 [B #%s]" % SCRIPT), ORIG + ":41-43 else fail"),
  ("beneficiary signs, closed lower = T+1, finite upper = D+1", "accept", "accept", c([BENF], rng(lb(T + 1), ub(T + 101))), ORIG + ":35-36 valid_after upper bound only"),
  ("beneficiary signs, -inf lower, finite upper = D+1", "reject", "reject", c([BENF], rng(NEG, ub(T + 101))), ORIG + ":36 valid_after -inf lower"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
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
              % (TAG, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    raise SystemExit(0 if ok else 1)
