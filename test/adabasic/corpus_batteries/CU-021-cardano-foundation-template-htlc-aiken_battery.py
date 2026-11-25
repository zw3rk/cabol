# PROVENANCE (lane 99 r30, mechanically checked):
#   unit: CU-021-cardano-foundation-template-htlc-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/onchain/aiken/validators/htlc.ak
#   fetched blob sha: afd432fa42b9b01d26f6078507d25f4a024ee38a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5068f8f728037e0958c3b1fdf20f51e2a55a771f33e8ab46acce4ab2f74ca (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# htlc.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source ignores _datum: Option<Data> at htlc.ak:18-19; arms never read the record)
#   redeemer: htlc.ak:13-16 KIND data Htlc = GUESS { answer: ByteArray } | WITHDRAW (tags 0/1)
#   row 1: htlc.ak:33-36
#   row 2: htlc.ak:33-36
#   row 3: htlc.ak:35
#   row 4: htlc.ak:29
#   row 5: htlc.ak:29
#   row 6: htlc.ak:19
#   row 7: htlc.ak:19
#   row 8: htlc.ak:19
#   row 9: htlc.ak:19
#   row 10: htlc.ak:29
#   row 11: htlc.ak:29
#   row 12: htlc.ak:19
#   row 13: htlc.ak:19
#   row 14: htlc.ak:33-36
#   row 15: htlc.ak:33-36
#   row 16: htlc.ak:33-36
#   row 17: htlc.ak:33-36
#   row 18: htlc.ak:35
#   row 19: htlc.ak:35
#   row 20: htlc.ak:29
#   row 21: htlc.ak:29
#   row 22: htlc.ak:12-15
#   row 23: htlc.ak:40-42
#   row 24: htlc.ak:40-42
#   row 25: htlc.ak:13-16
#   row 26: htlc.ak:13-16
#!/usr/bin/env python3
"""Battery CU-021 htlc-aiken (PARTIAL r30; typed-PARAMETER rewrite).

Oracle: pinned original htlc.ak @ cbc86fc5: validator htlc(secret,
expiration, owner) (:17) applied per instance; spend ignores
_datum: Option<Data> and dispatches on redeemer GUESS { answer } /
WITHDRAW (:13-16, :19, :28-42); no else handler so non-spending
purposes fail (Aiken default); the offchain driver locks with no
datum. Instance: secret = sha256(PRE), expiration = E, owner = K_A.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1. The artifact is the
r30 rewrite: Secret/Expiration/Owner travel in the --params deployment
sidecar (generated here at runtime); the WITH DATUM nest is a surface
formality over a single-bytes record the arms never read. Datum-less
spends reject here while the source accepts (decided datum-absent
difference, disclosed); non-bytes datums reject (strictness,
disclosed); fields on nullary redeemer arms are observed per row.
"""
import hashlib
import os, struct, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-021-cardano-foundation-template-htlc-aiken"
TAG = "cu021"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

def cbor_bytes(b):
    return "58%02x" % len(b) + b.hex()

def cbor_int(n):
    assert n >= 0
    if n < 24: return "%02x" % n
    if n < 256: return "18" + struct.pack(">B", n).hex()
    if n < 65536: return "19" + struct.pack(">H", n).hex()
    if n < 2**32: return "1a" + struct.pack(">I", n).hex()
    return "1b" + struct.pack(">Q", n).hex()

import json as _json
K_A = bytes([7]) * 28
K_B = bytes([9]) * 28
PRE = b"open-sesame-preimage"
SECRET = hashlib.sha256(PRE).digest()
E = 1700000000000
_sc = {"params": [
    {"name": "Secret", "data": cbor_bytes(SECRET)},
    {"name": "Expiration", "data": cbor_int(E)},
    {"name": "Owner", "data": cbor_bytes(K_A)}]}
_sidecar = os.path.join(ART, "cu021.params.json")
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
GUESS = lambda a: C.Constr(0, (C.b(a),))
WITHDRAW = C.Constr(1, ())
MARKER = lambda: C.Constr(0, (C.b(b"m"),))
MINT = C.minting_script_info(bytes([5]) * 28)

def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

def ctx(signers, redeemer, datum, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("withdraw lo=E+1 owner-signed datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), iv(E + 1, True, E + 1000000, False)), "accept", "accept"),  # htlc.ak:33-36 fence + signature
    ("withdraw open lower (E,False) datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(E), False), C.bound(C.finite(E + 1000000), False)))), "accept", "accept"),  # htlc.ak:33-36 vodka (Finite,False)
    ("withdraw signers[B,A] datum=Some(bytes)", ctx([K_B, K_A], WITHDRAW, MARKER(), iv(E + 5000, True, E + 1005000, False)), "accept", "accept"),  # htlc.ak:35 list membership
    ("guess correct preimage datum=Some(bytes) lo=5", ctx([], GUESS(PRE), MARKER(), iv(5, True, 1000005, False)), "accept", "accept"),  # htlc.ak:29 sha2_256(answer)==secret
    ("guess correct preimage signer B datum=Some(bytes)", ctx([K_B], GUESS(PRE), MARKER(), iv(E + 1, True, E + 1000001, False)), "accept", "accept"),  # htlc.ak:29 no signer constraint
    ("withdraw datum=Some(secret bytes)", ctx([K_A], WITHDRAW, C.Constr(0, (C.b(SECRET),)), iv(E + 1, True, E + 1000001, False)), "accept", "accept"),  # htlc.ak:19 datum ignored
    ("withdraw lo=E+1 datum-less", ctx([K_A], WITHDRAW, None, iv(E + 1, True, E + 1000001, False)), "accept", "reject"),  # htlc.ak:19 decided datum-absent difference
    ("withdraw signers[B,A] datum-less", ctx([K_B, K_A], WITHDRAW, None, iv(E + 5000, True, E + 1005000, False)), "accept", "reject"),  # htlc.ak:19 decided datum-absent difference
    ("withdraw open lower (E,False) datum-less", ctx([K_A], WITHDRAW, None, C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(E), False), C.bound(C.finite(E + 1000000), False)))), "accept", "reject"),  # htlc.ak:19 decided datum-absent difference
    ("guess correct preimage datum-less lo=5", ctx([], GUESS(PRE), None, iv(5, True, 1000005, False)), "accept", "reject"),  # htlc.ak:29 decided datum-absent difference
    ("guess correct preimage datum-less signer B", ctx([K_B], GUESS(PRE), None, iv(E + 1, True, E + 1000001, False)), "accept", "reject"),  # htlc.ak:29 decided datum-absent difference
    ("withdraw datum=Some(I 0)", ctx([K_A], WITHDRAW, C.i(0), iv(E + 1, True, E + 1000001, False)), "accept", "reject"),  # htlc.ak:19 wrong-shape strictness
    ("withdraw datum=Some(Constr 5 [])", ctx([K_A], WITHDRAW, C.Constr(5, ()), iv(E + 1, True, E + 1000001, False)), "accept", "reject"),  # htlc.ak:19 wrong-shape strictness
    ("withdraw lo=E datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), iv(E, True, E + 1000000, False)), "reject", "reject"),  # htlc.ak:33-36 valid_after strict
    ("withdraw lo=E-1 datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), iv(E - 1, True, E + 999999, False)), "reject", "reject"),  # htlc.ak:33-36 valid_after
    ("withdraw open lower (E-1,False) datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(E - 1), False), C.bound(C.finite(E + 1000000), False)))), "reject", "reject"),  # htlc.ak:33-36 vodka open bound
    ("withdraw lower NegInf datum=Some(bytes)", ctx([K_A], WITHDRAW, MARKER(), C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(E + 1000000), False)))), "reject", "reject"),  # htlc.ak:33-36 infinite bound fails
    ("withdraw wrong signer datum=Some(bytes)", ctx([K_B], WITHDRAW, MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:35 key_signed fails
    ("withdraw no signers datum=Some(bytes)", ctx([], WITHDRAW, MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:35 key_signed fails
    ("guess wrong preimage datum=Some(bytes)", ctx([K_A], GUESS(b"wrong"), MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:29 digest mismatch
    ("guess preimage=secret datum=Some(bytes)", ctx([K_A], GUESS(SECRET), MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:29 sha256(secret)!=secret
    ("redeemer Constr 2 datum=Some(bytes)", ctx([K_A], C.Constr(2, ()), MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:12-15 no such arm
    ("withdraw minting purpose", ctx([K_A], WITHDRAW, MARKER(), iv(E + 1, True, E + 1000001, False), purpose=MINT), "reject", "reject"),  # htlc.ak:40-42 else fail
    ("withdraw rewarding purpose", ctx([K_A], WITHDRAW, MARKER(), iv(E + 1, True, E + 1000001, False), purpose=C.rewarding_script_info()), "reject", "reject"),  # htlc.ak:40-42 else fail
    ("withdraw nullary-with-field redeemer datum=Some(bytes)", ctx([K_A], C.Constr(1, (C.i(0),)), MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:13-16 Aiken strict nullary decode
    ("guess extra-field redeemer datum=Some(bytes)", ctx([K_A], C.Constr(0, (C.b(PRE), C.i(0))), MARKER(), iv(E + 1, True, E + 1000001, False)), "reject", "reject"),  # htlc.ak:13-16 Aiken strict arity decode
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
