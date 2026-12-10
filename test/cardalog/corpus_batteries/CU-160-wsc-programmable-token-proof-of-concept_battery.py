# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-160-wsc-programmable-token-proof-of-concept):
#   unit: CU-160-wsc-programmable-token-proof-of-concept
#   original: input-output-hk/wsc-poc @ 2e815a1c034b33d7e06123fe2422e004d395fd28 : src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 9d3c252181cded7bf2eb869308a8bd0e958aa285 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the source validator
# mkProgrammableLogicBase (ProgrammableLogicBase.hs:793) is parameterised
# by globalCred and seizeCred (Credential Data). The artifact binds their
# hashes as bytes parameters `:- param(global_hash, bytes)` and
# `:- param(seize_hash, bytes)` from the sidecar
# CU-160-wsc-programmable-token-proof-of-concept.params.json
# (SUB-PARAM-1; deployment configuration, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original
# ProgrammableLogicBase.hs; the datum is unread at ProgrammableLogicBase.hs:793):
# ENCODER (original type definitions fixing tag/arity/order):
#   redeemer BaseSpendRedeemer = SpendViaGlobal Integer Constr 0 at ProgrammableLogicBase.hs:786-791 | SpendViaSeize Integer Constr 1 at ProgrammableLogicBase.hs:786-791
#   datum unread (validator head ProgrammableLogicBase.hs:793)
# WIRE-DATUM: none @ ProgrammableLogicBase.hs:793
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ ProgrammableLogicBase.hs:786-791 | Constr(tags=1;arity=1) @ ProgrammableLogicBase.hs:786-791 | Constr:2:1 (row 17 unknown tag) @ ProgrammableLogicBase.hs:786-791
#   row 1: ProgrammableLogicBase.hs:818-821 (global at index 0: ACCEPT)
#   row 2: ProgrammableLogicBase.hs:818-821 (seize at index 0: ACCEPT)
#   row 3: ProgrammableLogicBase.hs:819-821 (global at index 1: ACCEPT)
#   row 4: ProgrammableLogicBase.hs:819-821 (seize at index 1: ACCEPT)
#   row 5: ProgrammableLogicBase.hs:819-821 (seize at index 2 of three: ACCEPT)
#   row 6: ProgrammableLogicBase.hs:819 (negative index reads entry 0: ACCEPT)
#   row 7: ProgrammableLogicBase.hs:793-821 (rewarding purpose same check: ACCEPT)
#   row 8: ProgrammableLogicBase.hs:793-821 (minting purpose same check: ACCEPT)
#   row 9: ProgrammableLogicBase.hs:818-821 (global claimed, seize present: REJECT)
#   row 10: ProgrammableLogicBase.hs:818-821 (seize claimed, global present: REJECT)
#   row 11: ProgrammableLogicBase.hs:819-821 (index selects other entry: REJECT)
#   row 12: ProgrammableLogicBase.hs:819-821 (seize index selects other: REJECT)
#   row 13: ProgrammableLogicBase.hs:819 (index past end: REJECT)
#   row 14: ProgrammableLogicBase.hs:819 (large index: REJECT)
#   row 15: ProgrammableLogicBase.hs:819-821 (negative index reads other: REJECT)
#   row 16: ProgrammableLogicBase.hs:819 (empty withdrawals: REJECT)
#   row 17: ProgrammableLogicBase.hs:811-818 (redeemer tag 2: REJECT)
#   row 18: ProgrammableLogicBase.hs:811-818 (tag 2 with seize present: REJECT)
#   row 19: ProgrammableLogicBase.hs:820-821 (key credential same hash: REJECT)
#   row 20: ProgrammableLogicBase.hs:820-821 (unrelated withdrawal only: REJECT)
#   row 21: ProgrammableLogicBase.hs:820-821 (rewarding purpose wrong witness: REJECT)
#!/usr/bin/env python3
"""Battery CU-160-wsc-programmable-token-proof-of-concept.

Oracle: pinned ProgrammableLogicBase.hs @ 2e815a1c (mkProgrammableLogicBase
:793-821). Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-160-wsc-programmable-token-proof-of-concept"
TAG = "cu160"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

GH = bytes.fromhex("11" * 28)   # sidecar global_hash
SH = bytes.fromhex("22" * 28)   # sidecar seize_hash
OH = bytes.fromhex("33" * 28)
OWN_TX = bytes.fromhex("35" * 32)


def sc(h):
    return C.Constr(1, (C.b(h),))


def kc(h):
    return C.Constr(0, (C.b(h),))


def wdrls(*hashes):
    return C.Map(tuple((sc(h), C.i(0)) for h in hashes))


def ctx(wdrl, red, purpose=None):
    info = C.tx_info(withdrawals=wdrl)
    si = purpose if purpose is not None else C.spending_script_info(OWN_TX, 0, None)
    return C.script_context(info, red, si), None, red


def vg(n):
    return C.Constr(0, (C.i(n),))


def vs(n):
    return C.Constr(1, (C.i(n),))


rows = []


def R(name, triple, orig):
    data, dt, rd = triple
    rows.append((name, data, dt, rd, orig, orig))


R("global index 0", ctx(wdrls(GH), vg(0)), "accept")
R("seize index 0", ctx(wdrls(SH), vs(0)), "accept")
R("global index 1", ctx(wdrls(OH, GH), vg(1)), "accept")
R("seize index 1", ctx(wdrls(OH, SH), vs(1)), "accept")
R("seize index 2 of three", ctx(wdrls(OH, GH, SH), vs(2)), "accept")
R("negative index reads entry 0", ctx(wdrls(GH), vg(-1)), "accept")
R("rewarding purpose", ctx(wdrls(GH), vg(0), C.rewarding_script_info()), "accept")
R("minting purpose", ctx(wdrls(GH), vg(0), C.minting_script_info(bytes.fromhex("44" * 28))), "accept")
R("global claimed seize present", ctx(wdrls(SH), vg(0)), "reject")
R("seize claimed global present", ctx(wdrls(GH), vs(0)), "reject")
R("index selects other entry", ctx(wdrls(OH, GH), vg(0)), "reject")
R("seize index selects other", ctx(wdrls(SH, OH), vs(1)), "reject")
R("index past end", ctx(wdrls(GH), vg(1)), "reject")
R("large index", ctx(wdrls(OH, SH), vs(100)), "reject")
R("negative index reads other", ctx(wdrls(OH, GH), vg(-1)), "reject")
R("empty withdrawals", ctx(C.Map(()), vg(0)), "reject")
R("redeemer tag 2", ctx(wdrls(GH), C.Constr(2, (C.i(0),))), "reject")
R("tag 2 seize present", ctx(wdrls(SH), C.Constr(2, (C.i(0),))), "reject")
R("key credential same hash", ctx(C.Map(((kc(GH), C.i(0)),)), vg(0)), "reject")
R("unrelated withdrawal only", ctx(wdrls(OH), vg(0)), "reject")
R("rewarding purpose wrong witness", ctx(wdrls(SH), vg(0), C.rewarding_script_info()), "reject")

cases = [(n, d, dt, rd, v, a) for (n, d, dt, rd, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
