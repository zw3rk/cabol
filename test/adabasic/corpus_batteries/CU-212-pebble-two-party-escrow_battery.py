# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a56fcd000136a0abc77ddb83ec99fddfada9dff (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# index.pebble; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: index.pebble:38-42 KIND Constr 0 [deadline: Int] (one-field deadline state via state: { deadline }; canonical def escrow.ts:4-17 outside fetched bytes)
#   redeemer: index.pebble:41-95 KIND spend endpoints accept = Constr 0 [] | refund = Constr 1 [] | settle = Constr 2 [] (recover = Constr 0 [] iff datum does not parse, :92-95)
#   row 1: index.pebble:76-81
#   row 2: index.pebble:76-81
#   row 3: index.pebble:85-89
#   row 4: index.pebble:85-89
#   row 5: index.pebble:81
#   row 6: index.pebble:76
#   row 7: index.pebble:80
#   row 8: index.pebble:88
#   row 9: index.pebble:50
#   row 10: index.pebble:64
#   row 11: index.pebble:69
#   row 12: index.pebble:56
#   row 13: index.pebble:45
#   row 14: index.pebble:69
#   row 15: index.pebble:41-70
#   row 16: index.pebble:92-95
#   row 17: index.pebble:92-95
#   row 18: index.pebble:80-81
#   row 19: index.pebble:38-42
#   row 20: index.pebble:38-42
#   row 21: index.pebble:76
#   row 22: spend endpoint
#!/usr/bin/env python3
"""Battery CU-212 two-party escrow (PARTIAL r30; typed-PARAMETER rewrite).

Oracle: pinned original index.pebble @ 9f1ee2e: parameters buyer,
seller, price applied as script constants (:33-35); datum is the
one-field deadline state Constr 0 [I deadline] (escrow.ts:4-17);
redeemers accept = Constr 0 [], refund = Constr 1 [], settle =
Constr 2 [] (:13-17); recover fires on tag 0 only when the datum
does not parse as a state (:92-95, escrow.ts:16-17). Instance:
buyer = K_A, seller = K_B, price = 75_000_000 (price consumed only by
the inexpressible accept arm, not declared).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
r30 rewrite: Buyer/Seller travel in the --params deployment sidecar
(generated here at runtime); the datum is the source one-field
deadline; tag 0 (accept/recover) is deliberately unrouted to WHEN
OTHER (MATCH arms must end with ACCEPT; the accept legs are
inexpressible). Datum-less spends, non-deadline datums and
malformed/missing datums reject at the gate (disclosed); refund
accepts the open-bound-at-deadline tick the source rejects
(decided LD-A3 corner, disclosed).
"""
import os, struct, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-212-pebble-two-party-escrow"
TAG = "cu212"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

def cbor_bytes(b):
    return "58%02x" % len(b) + b.hex()

import json as _json
K_A = bytes.fromhex("a1" * 28)
K_B = bytes.fromhex("b2" * 28)
DL = 1700000000000
_sc = {"params": [
    {"name": "Buyer", "data": cbor_bytes(K_A)},
    {"name": "Seller", "data": cbor_bytes(K_B)}]}
_sidecar = os.path.join(ART, "cu212.params.json")
with open(_sidecar, "w") as f:
    _json.dump(_sc, f)

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]

arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "%s.%s.uplc" % (UNIT, lvl))
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "--params", _sidecar, "-o", out],
                       capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if (os.path.exists(out) and p.returncode == 0) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)), flush=True)

TXID = bytes.fromhex("aa" * 32)
ORIG = C.Constr(0, (C.i(DL),))
REL = C.Constr(0, (C.i(DL), C.b(K_A), C.b(K_B), C.i(75_000_000)))
REL_X = C.Constr(0, (C.i(DL), C.b(bytes.fromhex("e5" * 28)), C.b(K_B), C.i(75_000_000)))
ACC, RFD, STL = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
MINT = C.minting_script_info(bytes([5]) * 28)

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("refund buyer-signed lo=DL+1 closed ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 1, True, DL + 1000000, False)), "accept", "accept"),  # index.pebble:76-81 fence + signature
    ("refund buyer+seller lo=DL+10^6 ORIG datum", ctx([K_B, K_A], RFD, ORIG, iv(DL + 10**6, True, DL + 10**6 + 1, False)), "accept", "accept"),  # index.pebble:76-81 list membership
    ("settle both-signed lo=0 ORIG datum", ctx([K_A, K_B], STL, ORIG, iv(0, True, 1000000, False)), "accept", "accept"),  # index.pebble:85-89 any time
    ("settle both-signed after deadline ORIG datum", ctx([K_B, K_A], STL, ORIG, iv(DL + 5, True, DL + 1000005, False)), "accept", "accept"),  # index.pebble:85-89 no other check
    ("refund lo=DL closed ORIG datum", ctx([K_A], RFD, ORIG, iv(DL, True, DL + 1000000, False)), "reject", "reject"),  # index.pebble:81 strict >
    ("refund seller-only ORIG datum", ctx([K_B], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False)), "reject", "reject"),  # index.pebble:76 buyer must sign
    ("refund NegInf lower ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1000000), False)))), "reject", "reject"),  # index.pebble:80 finite destructure
    ("settle buyer-only ORIG datum", ctx([K_A], STL, ORIG, iv(0, True, 1000000, False)), "reject", "reject"),  # index.pebble:88 both must sign
    ("accept hi=DL+1 ORIG datum", ctx([K_B], ACC, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL - 100000), True), C.bound(C.finite(DL + 1), False)))), "reject", "reject"),  # index.pebble:50 upper fence + fail-closed arm
    ("accept underpaid ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), "reject", "reject"),  # index.pebble:64 seller proceeds + fail-closed arm
    ("accept wrong tag index ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), "reject", "reject"),  # index.pebble:69 tag check + fail-closed arm
    ("accept buyer-signed only ORIG datum", ctx([K_A], ACC, ORIG, iv(DL - 100000, True, DL, False)), "reject", "reject"),  # index.pebble:45 seller signs + fail-closed arm
    ("redeemer Constr 3 buyer+seller ORIG datum", ctx([K_A, K_B], C.Constr(3, ()), ORIG, iv(0, True, 1000000, False)), "reject", "reject"),  # no 4th state endpoint
    ("refund minting purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=MINT), "reject", "reject"),  # spend endpoint only
    ("accept valid tx ORIG datum", ctx([K_B], ACC, ORIG, iv(DL - 100000, True, DL, False)), "accept", "reject"),  # index.pebble:41-70 value/input legs fail closed
    ("recover datum I 7 tag-0", ctx([], ACC, C.i(7), iv(0, True, 1000000, False)), "accept", "reject"),  # index.pebble:92-95 datum-arity strictness
    ("recover no datum tag-0", ctx([], ACC, None, iv(0, True, 1000000, False)), "accept", "reject"),  # index.pebble:92-95 datum-absent strictness
    ("refund open lower (DL,False) ORIG datum", ctx([K_A], RFD, ORIG, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(DL), False), C.bound(C.finite(DL + 1000000), False)))), "reject", "accept"),  # index.pebble:80-81 raw point; decided LD-A3 corner
    ("REL refund matching parties lo=DL+1", ctx([K_A], RFD, REL, iv(DL + 1, True, DL + 1000001, False)), "accept", "reject"),  # escrow.ts:4-17 datum-arity strictness
    ("REL settle matching parties lo=0", ctx([K_A, K_B], STL, REL, iv(0, True, 1000000, False)), "accept", "reject"),  # escrow.ts:4-17 datum-arity strictness
    ("REL refund other parties K_X signs", ctx([bytes.fromhex("e5" * 28)], RFD, REL_X, iv(DL + 10, True, DL + 1000010, False)), "reject", "reject"),  # index.pebble:76 instance buyer param
    ("withdraw rewarding purpose ORIG datum", ctx([K_A], RFD, ORIG, iv(DL + 10, True, DL + 1000010, False), purpose=C.rewarding_script_info()), "reject", "reject"),  # spend endpoint only
]

fails = 0
agree = True
b = d = disclosed = 0
for name, data, orig, art in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    behav = got["dflt"] == art and got["o1"] == art
    if not behav: fails += 1
    if orig == art == "accept": b += 1
    if orig == art == "reject": d += 1
    if orig != art: disclosed += 1
    cls = "MATCH" if orig == art else "DISCLOSED-DIFF(orig=%s,art=%s)" % (orig, art)
    bad = "" if behav else "  <-- ARTIFACT BEHAVES %s, DOCUMENTED %s" % (got["dflt"], art)
    print("%s\t%s\torig=%s\tart=%s\tdflt=%s\to1=%s\t%s%s%s" % (TAG, name, orig, art, got["dflt"], got["o1"], cls, split, bad), flush=True)
print("MISMATCHES: %d" % fails)
ok = fails == 0 and agree
print("BATTERY-RESULT: %s %s rows=%d acc=%d/%d rej=%d/%d disclosed=%d dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL", len(cases), b, b, d, d, disclosed, agree))
