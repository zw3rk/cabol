# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-161-plinth-plutarch-comparison-smart-tokens-):
#   unit: CU-161-plinth-plutarch-comparison-smart-tokens-
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 665c64bc1fd76186644520eb8342f9dd94fd0b59 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0 (== ledger pin)
# DEPLOYMENT: the stake credential (a Credential Data value) is a deployment
# parameter bound from the sidecar (CU-161-plinth-plutarch-comparison-smart-tokens-.params.json,
# sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact rendering mkProgrammableLogicBase
# (:1037-1058) under all six purposes. mkProgrammableLogicGlobal (:1064-1161) is
# not rendered (disclosed PARTIAL).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing the shapes the base validator reads):
# the base validator reads no datum or redeemer type (both ignored);
# rows feed a Constr 0 [int, int] datum and int/bytes/list redeemers to witness
# that they are unread @ ProgrammableLogicBase.hs:1037-1058. The withdrawal map
# keys are Credential Data: Constr 0 [pkh] pubkey / Constr 1 [hash] script @
# ProgrammableLogicBase.hs:1040-1058.
# WIRE-DATUM: Constr:0:2 | none @ ProgrammableLogicBase.hs:1037-1058
# WIRE-REDEEMER: int | bytes | list @ ProgrammableLogicBase.hs:1037-1058
#   row 1: ProgrammableLogicBase.hs:1037-1058 (spending purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 2: ProgrammableLogicBase.hs:1037-1058 (spending purpose with only another credential withdrawn: both REJECT)
#   row 3: ProgrammableLogicBase.hs:1037-1058 (minting purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 4: ProgrammableLogicBase.hs:1037-1058 (minting purpose with only another credential withdrawn: both REJECT)
#   row 5: ProgrammableLogicBase.hs:1037-1058 (rewarding purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 6: ProgrammableLogicBase.hs:1037-1058 (rewarding purpose with only another credential withdrawn: both REJECT)
#   row 7: ProgrammableLogicBase.hs:1037-1058 (certifying purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 8: ProgrammableLogicBase.hs:1037-1058 (certifying purpose with only another credential withdrawn: both REJECT)
#   row 9: ProgrammableLogicBase.hs:1037-1058 (voting purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 10: ProgrammableLogicBase.hs:1037-1058 (voting purpose with only another credential withdrawn: both REJECT)
#   row 11: ProgrammableLogicBase.hs:1037-1058 (proposing purpose with a withdrawal keyed by the stake credential: both ACCEPT)
#   row 12: ProgrammableLogicBase.hs:1037-1058 (proposing purpose with only another credential withdrawn: both REJECT)
#   row 13: ProgrammableLogicBase.hs:1045-1046 (spending with the stake credential second in the withdrawal map: both ACCEPT)
#   row 14: ProgrammableLogicBase.hs:1044-1057 (spending with the stake credential withdrawn twice: both ACCEPT)
#   row 15: ProgrammableLogicBase.hs:1045 (spending with an empty withdrawal map: both REJECT)
#   row 16: ProgrammableLogicBase.hs:1045 (minting with an empty withdrawal map: both REJECT)
#   row 17: ProgrammableLogicBase.hs:1045 (rewarding with an empty withdrawal map: both REJECT)
#   row 18: ProgrammableLogicBase.hs:1046-1057 (spending with a script credential of the same hash, not the pubkey stake credential: both REJECT)
#   row 19: ProgrammableLogicBase.hs:1046-1057 (voting with a script credential of the same hash, not the pubkey stake credential: both REJECT)
#   row 20: ProgrammableLogicBase.hs:1037-1058 (spending with a zero-amount withdrawal by the stake credential: both ACCEPT)
#   row 21: ProgrammableLogicBase.hs:1037-1058 (spending with an integer redeemer (the gate never reads it): both ACCEPT)
#   row 22: ProgrammableLogicBase.hs:1037-1058 (spending with no datum under the gate (datum never read): both ACCEPT)
#   row 23: ProgrammableLogicBase.hs:1037-1058 (certifying with a bytes redeemer under the gate: both ACCEPT)
#   row 24: ProgrammableLogicBase.hs:1037-1058 (proposing with a list redeemer under the gate: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-161-plinth-plutarch-comparison-smart-tokens- (PARTIAL).

Oracle: the pinned ProgrammableLogicBase.hs @ e2153266, base validator
mkProgrammableLogicBase (:1037-1058). The stake credential is a
deployment parameter bound from the sidecar (SUB-PARAM-1). The global
validator (:1064-1161) is not rendered (disclosed PARTIAL).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts", "cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-161-plinth-plutarch-comparison-smart-tokens-"
TAG = "cu161"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

PKH = bytes([0x51]) * 28
OTHERH = bytes([0x52]) * 28
TXIDB = bytes([0xAA]) * 32
POL = bytes([0x06]) * 28
DATUM = C.Constr(0, (C.i(7), C.i(9)))
CRED = C.pubkey_credential(PKH)
CRED2 = C.pubkey_credential(OTHERH)
SCRED = C.Constr(1, (C.b(PKH),))


def wd(*creds):
    return C.Map(tuple((c, C.i(1_000_000)) for c in creds))


def ctx(purpose, withdrawals, redeemer=None, datum="present"):
    info = C.tx_info(withdrawals=withdrawals)
    rd = C.i(0) if redeemer is None else redeemer
    return C.script_context(info, rd, purpose)


def spend_purpose(withdatum=True):
    return C.spending_script_info(TXIDB, 0, DATUM if withdatum else None)


PURPOSES = [
    ("spending", lambda: spend_purpose()),
    ("minting", lambda: C.minting_script_info(POL)),
    ("rewarding", lambda: C.rewarding_script_info(PKH)),
    ("certifying", lambda: C.certifying_script_info(0)),
    ("voting", lambda: C.voting_script_info()),
    ("proposing", lambda: C.proposing_script_info(0)),
]

rows = []


def R(cite, desc, name, data, dt, rd, v):
    rows.append((cite, desc, name, data, dt, rd, v, v))


S = "ProgrammableLogicBase.hs"
for pname, pfn in PURPOSES:
    R(S + ":1037-1058", "%s purpose with a withdrawal keyed by the stake credential: both ACCEPT" % pname,
      pname + " gate accept", ctx(pfn(), wd(CRED)), DATUM if pname == "spending" else None,
      C.i(0), "accept")
    R(S + ":1037-1058", "%s purpose with only another credential withdrawn: both REJECT" % pname,
      pname + " gate reject other", ctx(pfn(), wd(CRED2)), DATUM if pname == "spending" else None,
      C.i(0), "reject")

R(S + ":1045-1046", "spending with the stake credential second in the withdrawal map: both ACCEPT",
  "spending second entry", ctx(spend_purpose(), wd(CRED2, CRED)), DATUM, C.i(0), "accept")
R(S + ":1044-1057", "spending with the stake credential withdrawn twice: both ACCEPT",
  "spending duplicate entries", ctx(spend_purpose(), C.Map(((CRED, C.i(1)), (CRED, C.i(2))))), DATUM, C.i(0), "accept")
R(S + ":1045", "spending with an empty withdrawal map: both REJECT",
  "spending empty withdrawals", ctx(spend_purpose(), wd()), DATUM, C.i(0), "reject")
R(S + ":1045", "minting with an empty withdrawal map: both REJECT",
  "minting empty withdrawals", ctx(C.minting_script_info(POL), wd()), None, C.i(0), "reject")
R(S + ":1045", "rewarding with an empty withdrawal map: both REJECT",
  "rewarding empty withdrawals", ctx(C.rewarding_script_info(PKH), wd()), None, C.i(0), "reject")
R(S + ":1046-1057", "spending with a script credential of the same hash, not the pubkey stake credential: both REJECT",
  "spending script cred kind", ctx(spend_purpose(), wd(SCRED)), DATUM, C.i(0), "reject")
R(S + ":1046-1057", "voting with a script credential of the same hash, not the pubkey stake credential: both REJECT",
  "voting script cred kind", ctx(C.voting_script_info(), wd(SCRED)), None, C.i(0), "reject")
R(S + ":1037-1058", "spending with a zero-amount withdrawal by the stake credential: both ACCEPT",
  "spending zero amount",
  ctx(spend_purpose(), C.Map(((CRED, C.i(0)),))), DATUM, C.i(0), "accept")
R(S + ":1037-1058", "spending with an integer redeemer (the gate never reads it): both ACCEPT",
  "spending int redeemer", ctx(spend_purpose(), wd(CRED), redeemer=C.i(42)), DATUM, C.i(42), "accept")
R(S + ":1037-1058", "spending with no datum under the gate (datum never read): both ACCEPT",
  "spending no datum", ctx(spend_purpose(False), wd(CRED)), None, C.i(0), "accept")
R(S + ":1037-1058", "certifying with a bytes redeemer under the gate: both ACCEPT",
  "certifying bytes redeemer",
  ctx(C.certifying_script_info(3), wd(CRED), redeemer=C.b(b"cell")), None, C.b(b"cell"), "accept")
R(S + ":1037-1058", "proposing with a list redeemer under the gate: both ACCEPT",
  "proposing list redeemer",
  ctx(C.proposing_script_info(1), wd(CRED), redeemer=C.List((C.i(1), C.i(2)))), None,
  C.List((C.i(1), C.i(2))), "accept")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
