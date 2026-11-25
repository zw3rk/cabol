# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-166-plinth-plutarch-comparison-certifying-vo
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Certifying/Contracts/Certifying.hs
#   fetched blob sha: 0a2ce09e89edee5a0bb0728a01816b7372831043 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026 (== SOURCE.md cardalog pin and fetch manifest row)
#   sibling grounding: scalus3/scalus @ ea3f939bdc3b, onchain/plutus/v3/Contexts.scala (TxCert RegStaking 0, UnRegStaking 1, DelegStaking 2, RegDeleg 3)
# DEPLOYMENT: none (threshold rides the redeemer per transaction).
# SOURCE COPY: batch copy rewrite-CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-....clog
# (repo artifact with the r29 change: the pilot's reject-all entry gains the
# registration clause certifying_script head + certificate_constr_tag(Cert, 0);
# legs 1-3 stay clause-absent fail-closed). The repo copy compiles to
# reject-all; the batch copy compiles default and -O1 and accepts
# registration certificates. Pilot gaps 1-3 (purpose head, cert carrier,
# index decode) are FALSE as stated on the grown surface and are rewritten.
# WIRE SHAPE (verified row-by-row against the fetched original Certifying.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (certifying scripts carry redeemer + context only, Certifying.hs:83-85)
#   redeemer: expiration integer, pasInt-decoded (Certifying.hs:84-85)
#   script info: PCertifyingScript _idx certData, non-certifying hits perror (Certifying.hs:88-90)
#   validator core: certIdx 0 -> True (Certifying.hs:66); 1 -> validity entirely after expiration (:67, :30-40); 2,3 -> delegatee always-abstain (:69-75, :42-53); else False (:77)
# WIRE-DATUM: none @ Certifying.hs:83-85
# WIRE-REDEEMER: int @ Certifying.hs:84-85
#   row 1: Certifying.hs:66 (registration cert idx 0: both ACCEPT)
#   row 2: Certifying.hs:67 (deregistration idx 1, From past expiration: source ACCEPTS, artifact REJECTS: disclosed)
#   row 3: Certifying.hs:38-39 (deregistration idx 1, From below threshold: both REJECT)
#   row 4: Certifying.hs:42-53 (delegation idx 2, non-abstain delegatee idx 0: both REJECT)
#   row 5: Certifying.hs:77 (unknown cert idx 7: both REJECT)
#   row 6: Certifying.hs:90 (spending purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-166-plinth-plutarch-comparison-certifying-vo (PARTIAL).

Oracle: pinned original src/Certifying/Contracts/Certifying.hs @ e215326
(fetched c0506516... bytes). Registration certificates (index 0) are
accepted outright (Certifying.hs:66); deregistration needs the validity
range entirely past the redeemer-carried expiration (:67, :30-40);
delegation needs an always-abstain delegatee/DRep (:69-75, :42-53).

The r29 rewrite renders the registration leg on the now-locked
certifying head. Row 1 is the honored accept. Row 2 is the DISCLOSED
narrowing (threshold-gated deregistration). The delegation acceptance
gap is documented, not row-proven.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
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
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

PKH = bytes.fromhex("6a" * 28)
TXID = bytes.fromhex("aa" * 32)
EXP = 100

REG = C.Constr(0, (C.pubkey_credential(PKH),))
DEREG = C.Constr(1, (C.pubkey_credential(PKH),))
DELEG = C.Constr(2, (C.Constr(0, ()),))
OTHER = C.Constr(7, ())
REDEEMER = C.i(EXP)
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(cert, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, PKH, 5_000_000)],
                     validity=validity)
    si = purpose if purpose is not None else C.certifying_script_info(0, cert)
    return C.script_context(info, REDEEMER, si)


cases = [
    ("registration cert (source ACCEPT)", ctx(REG, C.interval_closed_from(0)), None, REDEEMER, "accept", "accept"),  # Certifying.hs:66
    ("deregistration past expiry (source ACCEPT; artifact REJECT: disclosed)", ctx(DEREG, C.interval_half_open(101, 200)), None, REDEEMER, "accept", "reject"),  # Certifying.hs:67
    ("deregistration before expiry (source REJECT)", ctx(DEREG, C.interval_half_open(50, 200)), None, REDEEMER, "reject", "reject"),  # Certifying.hs:38-39
    ("delegation non-abstain (source REJECT)", ctx(DELEG, C.interval_closed_from(0)), None, REDEEMER, "reject", "reject"),  # Certifying.hs:42-53
    ("unknown cert index (source REJECT)", ctx(OTHER, C.interval_closed_from(0)), None, REDEEMER, "reject", "reject"),  # Certifying.hs:77
    ("spending purpose (source REJECT)", ctx(REG, C.interval_closed_from(0), purpose=C.spending_script_info(TXID, 0, None)), None, REDEEMER, "reject", "reject"),  # Certifying.hs:90
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
