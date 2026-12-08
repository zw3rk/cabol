# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-166-plinth-plutarch-comparison-certifying-vo):
#   unit: CU-166-plinth-plutarch-comparison-certifying-vo
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Certifying/Contracts/Certifying.hs
#   fetched blob sha: 0a2ce09e89edee5a0bb0728a01816b7372831043 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; the expiration threshold rides the redeemer, the certificate rides the script info).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: tx_certs/2 projected by list_elem/3 at certifying_idx/2, raw lower-bound expiry check, Constr-1 delegatee).
# WIRE SHAPE (verified row-by-row against the fetched original Certifying.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the expiration threshold rides the redeemer as a raw integer: pasInt, Certifying.hs:85)
#   redeemer: integer threshold (Certifying.hs:85)
#   certificate: the CertifyingScript payload (Certifying.hs:88), dispatched by constructor index (pcertifyingValidator, Certifying.hs:61-77)
# WIRE-DATUM: none @ Certifying.hs:85
# WIRE-REDEEMER: int @ Certifying.hs:85
#   row 1: Certifying.hs:66 (constructor index 0 registration accepts)
#   row 2: Certifying.hs:67,30-40 (finite closed lower strictly after threshold accepts)
#   row 3: Certifying.hs:67,30-40 (finite closed lower at threshold rejects, strict)
#   row 4: Certifying.hs:67,30-40 (finite open lower at threshold accepts)
#   row 5: Certifying.hs:67,30-40 (negative infinity rejects)
#   row 6: Certifying.hs:67,30-40 (positive infinity accepts)
#   row 7: Certifying.hs:69,42-53 (tag-2 Constr-1 delegatee accepts)
#   row 8: Certifying.hs:69-75,42-53 (tag-3 Constr-1 delegatee accepts)
#   row 9: Certifying.hs:69,42-53 (tag-2 non-Constr delegatee rejects)
#   row 10: Certifying.hs:61-77 (unknown constructor index rejects, pcond default)
#   row 11: Certifying.hs:88 (the payload cert is the transaction's certs[scriptIndex])
#   row 12: Certifying.hs:83-90 (a certifying validator handles no minting purpose)
#!/usr/bin/env python3
"""Battery CU-166 certifying gate (FAITHFUL: index-0, expiry, delegatee exact).

Oracle: pinned src/Certifying/Contracts/Certifying.hs @ e2153266.
pcertifyingValidator dispatches on the certificate constructor index
(:61-77): 0 accepts (:66); 1 needs the validity range entirely after the
redeemer threshold (:67, pisEntirelyAfter :30-40: closed bounds need time
> threshold, open bounds time >= threshold, -inf rejects, +inf accepts);
2 and 3 need a Constr-1 delegatee in the certificate's second field
(:69-75, pisDelegateToAbstain :42-53); anything else rejects.

The artifact reads the purpose-committed certificate as tx_certs/2
projected by list_elem/3 at certifying_idx/2.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-166-plinth-plutarch-comparison-certifying-vo"
TAG = "cu166"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

EXPIRY = 1000
PKH = bytes.fromhex("11" * 28)
OTHER = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("cc" * 32)

REG = C.Constr(0, (C.b(PKH), C.i(2_000_000)))
UNREG = C.Constr(1, (C.b(PKH), C.i(0)))
DELEG2 = C.Constr(2, (C.b(PKH), C.Constr(1, (C.b(OTHER),))))
DELEG3 = C.Constr(3, (C.b(PKH), C.Constr(1, (C.b(OTHER),))))
DELEG_BAD = C.Constr(2, (C.b(PKH), C.b(OTHER)))
UNKNOWN = C.Constr(9, (C.b(PKH),))


def closed(lo):
    return C.interval_closed_from(lo)


def open_lo(lo):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), False),
                                     C.bound(C.pos_inf(), True)))


def inf_lo():
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                     C.bound(C.pos_inf(), True)))


def pinf_lo():
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True),
                                     C.bound(C.pos_inf(), True)))


def ctx(cert, redeemer=None, validity=None, idx=0, certs=None, purpose=None):
    red = C.i(EXPIRY) if redeemer is None else redeemer
    info = C.tx_info(certificates=[cert] if certs is None else certs,
                     validity=closed(0) if validity is None else validity,
                     tx_id=TXID)
    si = C.certifying_script_info(idx, cert) if purpose is None else purpose
    return C.script_context(info, red, si)


cases = [
    ("index 0 registration accepts", ctx(REG), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:66
    ("deregistration entirely after accepts", ctx(UNREG, validity=closed(EXPIRY + 1)), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:67,30-40
    ("deregistration at threshold closed rejects", ctx(UNREG, validity=closed(EXPIRY)), None, C.i(EXPIRY), "reject", "reject"),  # Certifying.hs:67,30-40
    ("deregistration at threshold open accepts", ctx(UNREG, validity=open_lo(EXPIRY)), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:67,30-40
    ("deregistration negative infinity rejects", ctx(UNREG, validity=inf_lo()), None, C.i(EXPIRY), "reject", "reject"),  # Certifying.hs:67,30-40
    ("deregistration positive infinity accepts", ctx(UNREG, validity=pinf_lo()), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:67,30-40
    ("tag-2 constr-1 delegatee accepts", ctx(DELEG2), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:69,42-53
    ("tag-3 constr-1 delegatee accepts", ctx(DELEG3), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:69-75,42-53
    ("tag-2 bytes delegatee rejects", ctx(DELEG_BAD), None, C.i(EXPIRY), "reject", "reject"),  # Certifying.hs:69,42-53
    ("unknown constructor index rejects", ctx(UNKNOWN), None, C.i(EXPIRY), "reject", "reject"),  # Certifying.hs:61-77
    ("payload cert is certs[scriptIndex]", ctx(REG, idx=1, certs=[UNREG, REG]), None, C.i(EXPIRY), "accept", "accept"),  # Certifying.hs:88
    ("minting purpose rejects", ctx(REG, purpose=C.minting_script_info(bytes(28))), None, C.i(EXPIRY), "reject", "reject"),  # Certifying.hs:83-90
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
