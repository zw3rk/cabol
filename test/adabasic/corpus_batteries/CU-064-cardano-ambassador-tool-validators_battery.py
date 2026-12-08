# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-064-cardano-ambassador-tool-validators
#   original: cardano-foundation/cardano-ambassador-tool @ 77297436704b93ba53887a0284203a4b264e64ad : on-chain/validators/proposal/spend.ak
#   fetched blob sha: 4d1b30df511d642e45e1f13f0b5d6b6aedad7df8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668 (== SOURCE.md / .abas header)
# DEPLOYMENT: the validator is parameterised over oracle_nft: PolicyId (spend.ak:7); the battery instantiates
# ORACLE_NFT = 0x11*28 through the --params sidecar (OracleNft), generated at runtime below.
# LIBRARY: lib/utils.ak (get_oracle_nft_datum) and lib/types.ak (OracleDatum) at the pinned commit; cocktail's
# value_policy_info / policy_only_minted_token are outside the pinned snapshot.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: spend.ak:7-13 KIND Option<ProposalDatum> bound unused: ProposalDatum = Constr 0 [fund_requested, receiver Address, member, metadata Data] (lib/types.ak:102-107)
#   redeemer: none (the spend handler binds its redeemer to `_` and never reads it, spend.ak:10)
# WIRE-DATUM: Constr(tags=0;arity=4)|none @ spend.ak:9
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ spend.ak:10
#   row 1: spend.ak:14-23
#   row 2: spend.ak:9
#   row 3: spend.ak:10
#   row 4: spend.ak:19
#   row 5: spend.ak:16-17
#   row 6: spend.ak:16-17
#   row 7: spend.ak:22
#   row 8: spend.ak:18
#   row 9: spend.ak:16-17
#   row 10: spend.ak:16-17
#   row 11: spend.ak:16-17
#   row 12: spend.ak:16-17
#   row 13: spend.ak:16-17
#   row 14: spend.ak:16
#   row 15: spend.ak:16-18
#   row 16: spend.ak:16-18
#   row 17: spend.ak:18
#   row 18: spend.ak:18
#   row 19: spend.ak:18
#   row 20: spend.ak:18
#   row 21: spend.ak:18
#   row 22: spend.ak:18
#   row 23: spend.ak:18
#   row 24: spend.ak:19
#   row 25: spend.ak:21-22
#   row 26: spend.ak:23
#   row 27: spend.ak:23
#   row 28: spend.ak:23
#   row 29: spend.ak:23
#   row 30: spend.ak:23
#   row 31: spend.ak:23
#   row 32: spend.ak:26-28
#!/usr/bin/env python3
"""Value battery CU-064 ambassador-tool proposal spend (adabasic).

Oracle: pinned on-chain/validators/proposal/spend.ak @ 77297436 (+ lib/utils.ak
get_oracle_nft_datum, lib/types.ak OracleDatum). The proposal UTxO spends only
when the first reference input holding the oracle NFT carries an inline
OracleDatum, the own input resolves, holds exactly one token under the
oracle's proposal_token policy, and the mint field burns exactly that one token
at -1. cocktail's value_policy_info / policy_only_minted_token are outside the
pinned snapshot: rows exercise only unambiguous shapes (one asset name under the
policy; the burn rows never mix a second name of the policy into an accepted
mint). The datum and the redeemer are never read by the handler.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=8/8 rej=24/24 disclosed=0 rows=32.
"""
import json as _json
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-064-cardano-ambassador-tool-validators"
TAG = "cu064"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu064.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"OracleNft": ("11" * 28)}, f)

sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
ORACLE_NFT = bytes.fromhex("11" * 28)
PROPOSAL = bytes.fromhex("22" * 28)
OTHER = bytes.fromhex("33" * 28)
PNAME = b"proposal-1"
TXID = bytes.fromhex("ab" * 32)
OTHER_TX = bytes.fromhex("cd" * 32)
NEG = -1
def vkey_addr(h=bytes.fromhex("44" * 28), stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), stake if stake is not None else C.nothing()))
def script_addr(h=bytes.fromhex("55" * 28)):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))
def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))
def inline(d):
    return C.Constr(2, (d,))
def txout(addr, lovelace, assets=(), datum=None):
    return C.Constr(0, (addr, value(lovelace, assets), datum if datum is not None else C.Constr(0, ()), C.nothing()))
def oracle_datum(proposal_token=PROPOSAL, threshold=None, admins=None, stake=None, over=None):
    a = vkey_addr()
    admins = C.List((a, script_addr())) if admins is None else admins
    fs = [
        admins, C.b(b"tenure"), C.i(2) if threshold is None else threshold,
        C.b(ORACLE_NFT), a, C.b(bytes.fromhex("66" * 28)), a,
        C.b(bytes.fromhex("77" * 28)), a, C.b(bytes.fromhex("88" * 28)), a,
        C.b(bytes.fromhex("99" * 28)), a, C.b(proposal_token), vkey_addr(stake=stake),
        C.b(bytes.fromhex("aa" * 28)), a, script_addr(), C.b(bytes.fromhex("bb" * 28)),
    ]
    for k, v in (over or {}).items():
        fs[k] = v
    return C.Constr(0, tuple(fs))
def oracle_in(datum=None, assets=None, ref_idx=7):
    assets = [(ORACLE_NFT, b"", 1)] if assets is None else assets
    od = oracle_datum() if datum is None else datum
    return C.Constr(0, (C.tx_out_ref(OTHER_TX, ref_idx),
                        txout(script_addr(), 2_000_000, assets, inline(od))))
def own_in(assets=None, idx=0):
    assets = [(PROPOSAL, PNAME, 1)] if assets is None else assets
    return C.Constr(0, (C.tx_out_ref(TXID, idx), txout(script_addr(), 2_000_000, assets)))
def mint(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))
BURN = mint((PROPOSAL, PNAME, NEG))
PDATUM = C.Constr(0, (C.i(5_000_000), vkey_addr(), C.i(1), C.b(b"project")))
def ctx(inputs=None, refs=None, mnt=BURN, datum=None, redeemer=None, ref_idx=0):
    info = C.tx_info(inputs=[own_in()] if inputs is None else list(inputs),
                     reference_inputs=[oracle_in()] if refs is None else list(refs),
                     mint=mnt, tx_id=bytes.fromhex("ee" * 32))
    si = C.spending_script_info(TXID, ref_idx, datum)
    return C.script_context(info, C.Constr(0, ()) if redeemer is None else redeemer, si)
R0 = C.Constr(0, ())
INLINE_STAKE = C.Constr(0, (C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("12" * 28)),)),)),))

cases = [
    ("oracle + own input + exact burn", ctx(), None, R0, "accept", "accept"),  # spend.ak:14-23 oracle + own input + exact burn
    ("no datum on spent input", ctx(datum=None), None, R0, "accept", "accept"),  # spend.ak:9 no datum on spent input
    ("integer redeemer", ctx(redeemer=C.i(7)), None, C.i(7), "accept", "accept"),  # spend.ak:10 integer redeemer
    ("own input is second of several", ctx(inputs=[own_in(assets=[(OTHER, b"x", 1)], idx=5), own_in()], datum=PDATUM), PDATUM, R0, "accept", "accept"),  # spend.ak:19 own input is second of several
    ("non-oracle reference input first", ctx(refs=[oracle_in(assets=[(OTHER, b"", 1)], ref_idx=3), oracle_in()]), None, R0, "accept", "accept"),  # spend.ak:16-17 non-oracle reference input first
    ("two identical oracle reference inputs", ctx(refs=[oracle_in(), oracle_in(ref_idx=8)]), None, R0, "accept", "accept"),  # spend.ak:16-17 two identical oracle reference inputs
    ("own input holds 3 proposal tokens", ctx(inputs=[own_in(assets=[(PROPOSAL, PNAME, 3)])]), None, R0, "accept", "accept"),  # spend.ak:22 own input holds 3 proposal tokens
    ("oracle datum with script credentials and stake refs", ctx(refs=[oracle_in(datum=oracle_datum(stake=INLINE_STAKE)), oracle_in(ref_idx=8)]), None, R0, "accept", "accept"),  # spend.ak:18 oracle datum with script credentials and stake refs
    ("first oracle match names an absent token", ctx(refs=[oracle_in(datum=oracle_datum(proposal_token=OTHER)), oracle_in(ref_idx=8)]), None, R0, "reject", "reject"),  # spend.ak:16-17 first oracle match names an absent token
    ("no reference inputs", ctx(refs=[]), None, R0, "reject", "reject"),  # spend.ak:16-17 no reference inputs
    ("oracle NFT quantity 2", ctx(refs=[oracle_in(assets=[(ORACLE_NFT, b"", 2)])]), None, R0, "reject", "reject"),  # spend.ak:16-17 oracle NFT quantity 2
    ("oracle NFT under non-empty asset name", ctx(refs=[oracle_in(assets=[(ORACLE_NFT, b"n", 1)])]), None, R0, "reject", "reject"),  # spend.ak:16-17 oracle NFT under non-empty asset name
    ("reference input holds foreign policy", ctx(refs=[oracle_in(assets=[(OTHER, b"", 1)])]), None, R0, "reject", "reject"),  # spend.ak:16-17 reference input holds foreign policy
    ("oracle is a spent input not a reference input", ctx(inputs=[oracle_in(ref_idx=9), own_in()], refs=[]), None, R0, "reject", "reject"),  # spend.ak:16 oracle is a spent input not a reference input
    ("oracle output has no datum", ctx(refs=[C.Constr(0, (C.tx_out_ref(OTHER_TX, 7), txout(script_addr(), 2_000_000, [(ORACLE_NFT, b"", 1)])))]), None, R0, "reject", "reject"),  # spend.ak:16-18 oracle output has no datum
    ("oracle output carries a datum hash", ctx(refs=[C.Constr(0, (C.tx_out_ref(OTHER_TX, 7), txout(script_addr(), 2_000_000, [(ORACLE_NFT, b"", 1)], C.Constr(1, (C.b(bytes(32)),)))))]), None, R0, "reject", "reject"),  # spend.ak:16-18 oracle output carries a datum hash
    ("oracle datum wrong arity", ctx(refs=[oracle_in(datum=C.Constr(0, (C.i(1), C.i(2), C.i(3))))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum wrong arity
    ("oracle datum threshold is bytes", ctx(refs=[oracle_in(datum=oracle_datum(threshold=C.b(b"two")))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum threshold is bytes
    ("oracle datum admin address malformed", ctx(refs=[oracle_in(datum=oracle_datum(admins=C.List((C.i(9),))))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum admin address malformed
    ("oracle datum stake reference bad Option tag", ctx(refs=[oracle_in(datum=oracle_datum(stake=C.Constr(2, ())))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum stake reference bad Option tag
    ("oracle datum admin credential unknown constructor", ctx(refs=[oracle_in(datum=oracle_datum(admins=C.List((C.Constr(0, (C.Constr(5, (C.b(b"x"),)), C.nothing())),))))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum admin credential unknown constructor
    ("oracle datum oracle_address is an integer", ctx(refs=[oracle_in(datum=oracle_datum(over={4: C.i(9)}))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum oracle_address is an integer
    ("oracle datum treasury hash is an integer", ctx(refs=[oracle_in(datum=oracle_datum(over={18: C.i(9)}))]), None, R0, "reject", "reject"),  # spend.ak:18 oracle datum treasury hash is an integer
    ("own output reference absent from inputs", ctx(inputs=[own_in(idx=1)], ref_idx=0), None, R0, "reject", "reject"),  # spend.ak:19 own output reference absent from inputs
    ("own input holds no proposal token", ctx(inputs=[own_in(assets=[(OTHER, PNAME, 1)])]), None, R0, "reject", "reject"),  # spend.ak:21-22 own input holds no proposal token
    ("no mint", ctx(mnt=C.Map(())), None, R0, "reject", "reject"),  # spend.ak:23 no mint
    ("proposal token minted +1", ctx(mnt=mint((PROPOSAL, PNAME, 1))), None, R0, "reject", "reject"),  # spend.ak:23 proposal token minted +1
    ("burn of -2", ctx(mnt=mint((PROPOSAL, PNAME, -2))), None, R0, "reject", "reject"),  # spend.ak:23 burn of -2
    ("other asset name burnt", ctx(mnt=mint((PROPOSAL, b"proposal-2", NEG))), None, R0, "reject", "reject"),  # spend.ak:23 other asset name burnt
    ("two names burnt under the policy", ctx(mnt=mint((PROPOSAL, PNAME, NEG), (PROPOSAL, b"proposal-2", NEG))), None, R0, "reject", "reject"),  # spend.ak:23 two names burnt under the policy
    ("burn under another policy", ctx(mnt=mint((OTHER, PNAME, NEG))), None, R0, "reject", "reject"),  # spend.ak:23 burn under another policy
    ("minting purpose", C.script_context(C.tx_info(tx_id=TXID), R0, C.minting_script_info(PROPOSAL)), None, R0, "reject", "reject"),  # spend.ak:26-28 minting purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
