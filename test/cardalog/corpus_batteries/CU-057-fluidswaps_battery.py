# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (w3a open-world re-expression): the source validator is parameterised over
# hashed_password, owner_ada_pubkey_hash, _owner_external_chain_pubkey, deadline,
# external_user_chain_pubkey (swap.ak:12-18, baked into the script hash). The artifact
# binds owner_ada_pubkey_hash (0d*28), deadline (100), hashed_password and
# external_user_chain_pubkey as `:- param` values from
# CU-057-fluidswaps.params.json (sha256 bound by the checker). The oracle
# (source) is read with hashed_password = sha256(b"swap-secret") and the external user
# key derived from a fixed test private key (real secp256k1 signatures are computed
# below for the Claim rows).
# WIRE SHAPE (verified row-by-row against the fetched original swap.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (swap.ak:20 `_datum: Option<Data>`)
#   redeemer: SwapRedeemer = Claim{preimage, signature} = Constr 0 [bytes, bytes] | Cancel = Constr 1 [] (lib/jpg... lib/redeemer.ak:14-17, same pinned commit)
#   validator core: Claim -> sha2_256(preimage) == hashed_password AND valid external signature (swap.ak:26-43); Cancel -> swap expired (begin > deadline) AND owner signs (swap.ak:45-48)
# WIRE-DATUM: none | int @ swap.ak:20
#   (the source ignores Option<Data>; the battery feeds none and int 0)
# WIRE-REDEEMER: Constr(tags=1;arity=0) | Constr(tags=0;arity=2) @ lib/redeemer.ak:14-17
#   row 1: swap.ak:45-48 (Cancel, owner signs, closed lower 101 = deadline+1: source ACCEPT, artifact rejects)
#   row 2: swap.ak:45-48 (Cancel, stranger signs: both REJECT)
#   row 3: swap.ak:45-48 + validate_swap_expired (Cancel, From=100==deadline, strict: both REJECT)
#   row 4: swap.ak:20 (datum-less Cancel, closed lower 150: both ACCEPT)
#   row 5: swap.ak:26-29 (Claim, wrong preimage: both REJECT)
#   row 6: swap.ak:31-42 (Claim, right preimage but garbage signature: both REJECT)
#   row 7: swap.ak:52-54 (else fail: minting purpose: both REJECT)
#   row 8: swap.ak:26-43 (Claim, right preimage and valid BTC-hash secp256k1 signature: both ACCEPT)
#   row 14: swap.ak:31-42 (Claim, signature over another message: both REJECT)
#   row 9: swap.ak:60 (Cancel, open lower bound 100: raw begin 100 > 100 fails, both REJECT)
#   row 10: swap.ak:60 (Cancel, open lower bound 101: raw begin 101 > 100, source ACCEPT, artifact accepts)
#   row 11: swap.ak:47 (Cancel, nobody signs: both REJECT)
#   row 12: swap.ak:62 (Cancel, lower bound -inf: both REJECT)
#   row 13: swap.ak:20 (Cancel, int datum, closed lower 150: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-057-fluidswaps (PARTIAL: Claim BTC path exact; ETH path and closed lower bound deadline+1 fail-closed).

Oracle: pinned original validators/swap.ak @ cf50edf (fetched 3cb668dd...
bytes) with lib/redeemer.ak from the same commit. Claim demands the
sha2_256 preimage plus a valid BTC-or-ETH external secp256k1 signature
(:26-43); Cancel demands raw lower bound begin > deadline (the open/closed
flag is not read, :60) plus the owner's signature (:45-48). The source
ignores Option<Data> (:20).

The artifact carries the Cancel leg and the BTC Claim leg, and ignores the
datum as the source does. The Claim signatures in rows 8 and 14 are real
signatures computed in this file (pure Python secp256k1, deterministic nonce)
and checked by the same Python verifier that serves as the source oracle for
the BTC branch. Disclosed differences, all fail-closed:
- row 1 (Cancel, closed lower bound 101 = deadline+1, owner signs): the source
  accepts; the validity relation cannot see the open flag and normalises an
  open lower bound L to L+1, so the clause asks for deadline+2 to keep every
  open bound the source rejects out (row 9). Closed lower bounds >= 102 accept
  on both sides (rows 4 and 13), open 101 accepts on both sides (row 10).
- the ETH Claim path (:83-97, decimal-string length): unexpressed, so a claim
  whose signature verifies only over the ETH message hash would reject here
  while the source accepts it (no battery row exercises it).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-057-fluidswaps"
TAG = "cu057"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

# --- pure-Python secp256k1 (oracle for the source's BTC-hash ECDSA branch) ---
_P = 2**256 - 2**32 - 977
_N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141
_G = (0x79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798,
      0x483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8)


def _add(a, b):
    if a is None:
        return b
    if b is None:
        return a
    if a[0] == b[0] and (a[1] + b[1]) % _P == 0:
        return None
    if a == b:
        lam = 3 * a[0] * a[0] * pow(2 * a[1], -1, _P) % _P
    else:
        lam = (b[1] - a[1]) * pow(b[0] - a[0], -1, _P) % _P
    x = (lam * lam - a[0] - b[0]) % _P
    return (x, (lam * (a[0] - x) - a[1]) % _P)


def _mul(k, pt):
    r = None
    while k:
        if k & 1:
            r = _add(r, pt)
        pt = _add(pt, pt)
        k >>= 1
    return r


def _sign(d, h32, k):
    r = _mul(k, _G)[0] % _N
    s = pow(k, -1, _N) * (int.from_bytes(h32, "big") + r * d) % _N
    if s > _N // 2:
        s = _N - s
    return r.to_bytes(32, "big") + s.to_bytes(32, "big")


def _verify(pub, h32, sig):
    x = int.from_bytes(pub[1:], "big")
    y = pow((x**3 + 7) % _P, (_P + 1) // 4, _P)
    if (y & 1) != (pub[0] & 1):
        y = _P - y
    r, s = int.from_bytes(sig[:32], "big"), int.from_bytes(sig[32:], "big")
    w = pow(s, -1, _N)
    pt = _add(_mul(int.from_bytes(h32, "big") * w % _N, _G), _mul(r * w % _N, (x, y)))
    return pt is not None and pt[0] % _N == r


PRIV = 0x1234567890ABCDEF1234567890ABCDEF1234567890ABCDEF1234567890ABCDEF % _N
_PT = _mul(PRIV, _G)
EXT_PUB = bytes([2 + (_PT[1] & 1)]) + _PT[0].to_bytes(32, "big")


def btc_hash(preimage):
    """swap.ak:65-81: sha2_256(sha2_256(#"18" ++ magic ++ len ++ preimage))."""
    magic = b"Bitcoin Signed Message:\n"
    body = b"\x18" + magic + bytes([len(preimage)]) + preimage
    return hashlib.sha256(hashlib.sha256(body).digest()).digest()


SECRET = b"swap-secret"
GOOD_SIG = _sign(PRIV, btc_hash(SECRET), 0xABCDEF1234567)
assert _verify(EXT_PUB, btc_hash(SECRET), GOOD_SIG)
OTHER_SIG = _sign(PRIV, btc_hash(b"other-secret"), 0x123456789ABCDEF)
assert _verify(EXT_PUB, btc_hash(b"other-secret"), OTHER_SIG)

OWNER = bytes.fromhex("0d" * 28)
STRANGER = bytes.fromhex("0e" * 28)
TXID = bytes.fromhex("aa" * 32)
HASHED = hashlib.sha256(SECRET).digest()
DEADLINE = 100

CANCEL = C.Constr(1, ())
CLAIM_BAD = C.Constr(0, (C.b(b"nope"), C.b(b"sig")))
CLAIM_NOSIG = C.Constr(0, (C.b(SECRET), C.b(b"sig")))
CLAIM_GOOD = C.Constr(0, (C.b(SECRET), C.b(GOOD_SIG)))
CLAIM_CROSS = C.Constr(0, (C.b(SECRET), C.b(OTHER_SIG)))
MINT = C.minting_script_info(bytes([5]) * 28)


def interval(lo=None, lo_closed=True, hi=None, hi_closed=False):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def ctx(signers, validity, redeemer, datum_obj=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


cases = [
    ("cancel owner closed lower 101 (source ACCEPT; artifact REJECT: disclosed)", ctx([OWNER], interval(101, True, 200), CANCEL), None, CANCEL, "accept", "reject"),  # swap.ak:45-48
    ("cancel stranger signs (source REJECT)", ctx([STRANGER], interval(150, True, 200), CANCEL), None, CANCEL, "reject", "reject"),  # swap.ak:45-48
    ("cancel at deadline (source REJECT strict)", ctx([OWNER], interval(100, True, 200), CANCEL), None, CANCEL, "reject", "reject"),  # swap.ak:45-48
    ("datum-less cancel closed lower 150 (source ACCEPT no datum)", ctx([OWNER], interval(150, True, 200), CANCEL), None, CANCEL, "accept", "accept"),  # swap.ak:20
    ("claim wrong preimage (source REJECT)", ctx([], interval(150, True, 200), CLAIM_BAD), None, CLAIM_BAD, "reject", "reject"),  # swap.ak:26-29
    ("claim right preimage garbage sig (source REJECT)", ctx([], interval(150, True, 200), CLAIM_NOSIG), None, CLAIM_NOSIG, "reject", "reject"),  # swap.ak:31-42
    ("minting purpose (source REJECT else-fail)", ctx([OWNER], interval(150, True, 200), CANCEL, purpose=MINT), None, CANCEL, "reject", "reject"),  # swap.ak:52-54
    ("claim right preimage valid BTC secp256k1 signature (source ACCEPT)", ctx([], interval(150, True, 200), CLAIM_GOOD), None, CLAIM_GOOD, "accept", "accept"),  # swap.ak:26-43
    ("claim right preimage signature for another message (source REJECT)", ctx([], interval(150, True, 200), CLAIM_CROSS), None, CLAIM_CROSS, "reject", "reject"),  # swap.ak:31-42 message binding
    ("cancel open lower 100 (source REJECT raw begin 100 > 100)", ctx([OWNER], interval(100, False, 200), CANCEL), None, CANCEL, "reject", "reject"),  # swap.ak:60
    ("cancel open lower 101 (source ACCEPT raw begin 101 > 100)", ctx([OWNER], interval(101, False, 200), CANCEL), None, CANCEL, "accept", "accept"),  # swap.ak:60
    ("cancel nobody signs (source REJECT)", ctx([], interval(150, True, 200), CANCEL), None, CANCEL, "reject", "reject"),  # swap.ak:47
    ("cancel lower -inf (source REJECT)", ctx([OWNER], interval(None, True, 200), CANCEL), None, CANCEL, "reject", "reject"),  # swap.ak:62
    ("cancel int datum closed lower 150 (source ACCEPT datum ignored)", ctx([OWNER], interval(150, True, 200), CANCEL, datum_obj=C.i(0)), C.i(0), CANCEL, "accept", "accept"),  # swap.ak:20
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
