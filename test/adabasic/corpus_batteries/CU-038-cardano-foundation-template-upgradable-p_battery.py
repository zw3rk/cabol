# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-038-cardano-foundation-template-upgradable-p
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala
#   fetched blob sha: 5552f462929e261ccb852ea4413558c3252af469 (origin: github; == ledger original.blob_sha)
#   source sha256: 6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f (== SOURCE.md / .abas header)
# DEPLOYMENT: none (the proxy has no validator parameters, no sidecar).
# WIRE SHAPE (verified row-by-row against the fetched original
# UpgradeableProxyValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: UpgradeableProxyValidator.scala:26-26 KIND Constr 0 [logicHash: bytes, owner: bytes] (case class ProxyDatum)
#   redeemer: UpgradeableProxyValidator.scala:28-31 KIND ProxyRedeemer Call = Constr 0 [] | Upgrade(newLogicHash) = Constr 1 [bytes]
# WIRE-DATUM: Constr(tags=0;arity=1|2)|none @ UpgradeableProxyValidator.scala:26
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1) @ UpgradeableProxyValidator.scala:28-31
#   row 1: UpgradeableProxyValidator.scala:77-84
#   row 2: UpgradeableProxyValidator.scala:79-80
#   row 3: UpgradeableProxyValidator.scala:79-80
#   row 4: UpgradeableProxyValidator.scala:79-80
#   row 5: UpgradeableProxyValidator.scala:80
#   row 6: UpgradeableProxyValidator.scala:83
#   row 7: UpgradeableProxyValidator.scala:84
#   row 8: UpgradeableProxyValidator.scala:86-92
#   row 9: UpgradeableProxyValidator.scala:88
#   row 10: UpgradeableProxyValidator.scala:88
#   row 11: UpgradeableProxyValidator.scala:91
#   row 12: UpgradeableProxyValidator.scala:92
#   row 13: UpgradeableProxyValidator.scala:91
#   row 14: UpgradeableProxyValidator.scala:71-74
#   row 15: UpgradeableProxyValidator.scala:71-74
#   row 16: UpgradeableProxyValidator.scala:71-74
#   row 17: UpgradeableProxyValidator.scala:71-74
#   row 18: UpgradeableProxyValidator.scala:71-74
#   row 19: UpgradeableProxyValidator.scala:71-74
#   row 20: UpgradeableProxyValidator.scala:56-59
#   row 21: UpgradeableProxyValidator.scala:61-65
#   row 22: UpgradeableProxyValidator.scala:63
#   row 23: UpgradeableProxyValidator.scala:63-65
#   row 24: UpgradeableProxyValidator.scala:63-65
#   row 25: UpgradeableProxyValidator.scala:67-69
#   row 26: UpgradeableProxyValidator.scala:67-69
#   row 27: UpgradeableProxyValidator.scala:68
#   row 28: UpgradeableProxyValidator.scala:49
#   row 29: UpgradeableProxyValidator.scala:26
#   row 30: UpgradeableProxyValidator.scala:28-31
#   row 31: UpgradeableProxyValidator.scala:31
#   row 32: UpgradeableProxyValidator.scala:43-48
#!/usr/bin/env python3
"""Battery CU-038 upgradeable proxy (Wave 3d-3 open-world re-expression).

Oracle: pinned UpgradeableProxyValidator.scala @ cbc86fc5d. The spend
validator needs exactly one proxy input, a first output at the whole own
address with an inline ProxyDatum and an equal value; Call needs a
withdrawal from ScriptCredential(logicHash) and an unchanged datum, Upgrade
needs the owner's signature and the new logic hash.
The Scalus original is an off-chain-compiled validator that was NOT executed
on this wire: every <orig> verdict is derived from the cited source lines
(the row inventory follows the CardaLog sibling battery, each verdict
re-derived from the source).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-038-cardano-foundation-template-upgradable-p"
TAG = "cu038"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = bytes.fromhex("0a" * 28)
STRANGER = bytes.fromhex("0d" * 28)
LOGIC = bytes.fromhex("1e" * 28)
NEW = bytes.fromhex("2e" * 28)
OTHER = bytes.fromhex("3e" * 28)
SCRIPT_H = bytes.fromhex("ee" * 28)
STAKE_H = bytes.fromhex("55" * 28)
POLICY = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("77" * 32)
OWN_TX = bytes.fromhex("11" * 32)
TOK = [(POLICY, b"tok", 3)]
PUBK = C.Constr(0, (C.b(LOGIC),))
AMT = 5_000_000


def SCRIPT_C(h):
    return C.Constr(1, (C.b(h),))


def script_addr(stake=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE_H),)),))) if stake else C.nothing()
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), st))


def value(lovelace, assets=()):
    by = {}
    for pol, tok, q in assets:
        by.setdefault(pol, []).append((tok, q))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in by.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, lovelace, assets=(), datum=C.Constr(0, ())):
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def pdatum(logic=LOGIC, owner=OWNER):
    return C.Constr(0, (C.b(logic), C.b(owner)))


PD = pdatum()
BAD1 = C.Constr(0, (C.b(LOGIC),))


def UPG(h):
    return C.Constr(1, (C.b(h),))


CALL = C.Constr(0, ())


def px(redeemer=CALL, cont_logic=LOGIC, cont_owner=OWNER, signers=(), withdrawals=((SCRIPT_C(LOGIC), 0),),
       cont_lov=AMT, assets=(), cont_assets=None, extra_in=False, no_cont=False, cont_stake=False,
       second_cont=False, first_bad=False, cont_datum_kind="inline", purpose_datum="default"):
    d = pdatum()
    own = txin(OWN_TX, 0, txout(script_addr(), AMT, assets, inline(d)))
    inputs = [own]
    if extra_in:
        inputs.append(txin(OWN_TX, 1, txout(script_addr(True), 1_000_000, (), inline(d))))
    ca = assets if cont_assets is None else cont_assets
    cd = {"inline": inline(pdatum(cont_logic, cont_owner)), "hash": C.Constr(1, (C.b(bytes(32)),)),
          "none": C.Constr(0, ()), "bad": inline(BAD1)}[cont_datum_kind]
    cont = txout(script_addr(cont_stake), cont_lov, ca, cd)
    outs = [] if no_cont else [cont]
    if first_bad:
        outs = [txout(script_addr(), cont_lov - 1, ca, cd)]
    if second_cont:
        outs.append(txout(script_addr(), 1_000_000, (), inline(pdatum(OTHER, STRANGER))) if not first_bad else cont)
    info = C.tx_info(inputs=inputs, outputs=outs, signatories=list(signers),
                     withdrawals=C.Map(tuple((c, C.i(a)) for c, a in withdrawals)), tx_id=TXID)
    pd = d if purpose_datum == "default" else purpose_datum
    return C.script_context(info, redeemer, C.spending_script_info(OWN_TX, 0, pd))


MINT_DATA = C.script_context(C.tx_info(tx_id=TXID), CALL, C.minting_script_info(SCRIPT_H))

cases = [
    ("call with logic withdrawal, datum kept", px(), PD, CALL, "accept", "accept"),  # UpgradeableProxyValidator.scala:77-84 logic stake script withdrawn, continuation keeps the datum
    ("call without withdrawal", px(withdrawals=()), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:79-80 no withdrawal from the logic script
    ("call withdrawal from a pubkey credential of the logic bytes", px(withdrawals=((PUBK, 0),)), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:79-80 the credential must be ScriptCredential(logicHash)
    ("call withdrawal from another script", px(withdrawals=((SCRIPT_C(OTHER), 0),)), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:79-80 a different script credential
    ("call withdrawal found among several", px(withdrawals=((SCRIPT_C(OTHER), 5), (SCRIPT_C(LOGIC), 0))), PD, CALL, "accept", "accept"),  # UpgradeableProxyValidator.scala:80 the logic credential is one of several withdrawals
    ("call changes the logic hash", px(cont_logic=OTHER), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:83 logic hash changed on Call
    ("call changes the owner", px(cont_owner=OTHER), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:84 owner changed on Call
    ("upgrade by the owner", px(redeemer=UPG(NEW), cont_logic=NEW, signers=(OWNER,), withdrawals=()), PD, UPG(NEW), "accept", "accept"),  # UpgradeableProxyValidator.scala:86-92 owner signs, continuation carries the new logic hash, no withdrawal needed
    ("upgrade not signed", px(redeemer=UPG(NEW), cont_logic=NEW, withdrawals=()), PD, UPG(NEW), "reject", "reject"),  # UpgradeableProxyValidator.scala:88 no owner signature
    ("upgrade signed by a stranger", px(redeemer=UPG(NEW), cont_logic=NEW, signers=(STRANGER,), withdrawals=()), PD, UPG(NEW), "reject", "reject"),  # UpgradeableProxyValidator.scala:88 a stranger signs, not the owner
    ("upgrade continuation keeps the old hash", px(redeemer=UPG(NEW), signers=(OWNER,), withdrawals=()), PD, UPG(NEW), "reject", "reject"),  # UpgradeableProxyValidator.scala:91 continuation logic hash differs from the upgrade target
    ("upgrade changes the owner", px(redeemer=UPG(NEW), cont_logic=NEW, cont_owner=OTHER, signers=(OWNER,), withdrawals=()), PD, UPG(NEW), "reject", "reject"),  # UpgradeableProxyValidator.scala:92 owner changed on Upgrade
    ("upgrade to the same hash", px(redeemer=UPG(LOGIC), signers=(OWNER,), withdrawals=()), PD, UPG(LOGIC), "accept", "accept"),  # UpgradeableProxyValidator.scala:91 new hash equals the current one
    ("continuation lovelace one short", px(cont_lov=4_999_999), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:71-74 value not preserved, lovelace one short
    ("continuation lovelace one over", px(cont_lov=5_000_001), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:71-74 value not preserved, lovelace one over
    ("native token preserved", px(assets=TOK), PD, CALL, "accept", "accept"),  # UpgradeableProxyValidator.scala:71-74 the native token is carried over
    ("native token stripped", px(assets=TOK, cont_assets=()), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:71-74 the native token is missing from the continuation
    ("native token added", px(cont_assets=TOK), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:71-74 an extra native token on the continuation
    ("native token quantity changed", px(assets=TOK, cont_assets=[(POLICY, b'tok', 4)]), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:71-74 token quantity differs
    ("two proxy inputs", px(extra_in=True), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:56-59 two inputs at the proxy credential
    ("no continuation output", px(no_cont=True), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:61-65 no output at the own address
    ("continuation with a different staking part", px(cont_stake=True), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:63 the whole address must match, staking included
    ("valid continuation followed by a second output at the address", px(second_cont=True), PD, CALL, "accept", "accept"),  # UpgradeableProxyValidator.scala:63-65 only the first output at the address is the continuation
    ("invalid first output at the address, valid second", px(second_cont=True, first_bad=True), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:63-65 the first matching output is read, it has the wrong value
    ("continuation with a datum hash", px(cont_datum_kind='hash'), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:67-69 the continuation datum must be inline
    ("continuation without datum", px(cont_datum_kind='none'), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:67-69 the continuation has no datum
    ("continuation datum malformed", px(cont_datum_kind='bad'), PD, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:68 the continuation datum has one field
    ("datum absent", px(purpose_datum=None), None, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:49 no datum
    ("datum with three fields", px(purpose_datum=BAD1), BAD1, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:26 ProxyDatum is the two-field case class (:26); the one-field datum fails the strict decode (:49)
    ("redeemer tag 2", px(redeemer=C.Constr(2, ())), PD, C.Constr(2, ()), "reject", "reject"),  # UpgradeableProxyValidator.scala:28-31 no such redeemer
    ("upgrade without a payload", px(redeemer=C.Constr(1, ())), PD, C.Constr(1, ()), "reject", "reject"),  # UpgradeableProxyValidator.scala:31 Upgrade carries newLogicHash
    ("minting purpose", MINT_DATA, None, CALL, "reject", "reject"),  # UpgradeableProxyValidator.scala:43-48 a spending validator handles no minting purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
