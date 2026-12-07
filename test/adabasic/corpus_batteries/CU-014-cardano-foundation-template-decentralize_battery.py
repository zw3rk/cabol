# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-014-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/fullstack/DecentralizedIdentityValidator.scala
#   fetched blob sha: 0a1be8fa45554ec6cf892539ea3cac81751b38dd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# DecentralizedIdentityValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DecentralizedIdentityValidator.scala:16-34 KIND IdentityDatum(ownerPkh) | DelegationDatum(identityTokenName, delegatePkh, validFrom, validUntil, delegateType) | AttributeDatum(identityTokenName, key, value) (each Constr 0, arity 1 | 5 | 3)
#   redeemer: DecentralizedIdentityValidator.scala:45-49 KIND enum SpendAction = TransferOwnership(newOwnerPkh, identityOutIndex) (Constr 0 arity 2) | RevokeDelegate (Constr 1) | RevokeAttribute (Constr 2)
# WIRE-DATUM: Constr(tags=0;arity=1|3|5)|none @ DecentralizedIdentityValidator.scala:16-34
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1|2|3;arity=0) @ DecentralizedIdentityValidator.scala:38-49
#   row 1: DecentralizedIdentityValidator.scala:16-34
#   row 2: DecentralizedIdentityValidator.scala:286-289
#   row 3: DecentralizedIdentityValidator.scala:280-283
#   row 4: DecentralizedIdentityValidator.scala:298-301
#   row 5: DecentralizedIdentityValidator.scala:293-296
#   row 6: DecentralizedIdentityValidator.scala:307
#   row 7: DecentralizedIdentityValidator.scala:303-305
#   row 8: DecentralizedIdentityValidator.scala:292
#   row 9: DecentralizedIdentityValidator.scala:276-277
#   row 10: DecentralizedIdentityValidator.scala:273
#   row 11: DecentralizedIdentityValidator.scala:359-366
#   row 12: DecentralizedIdentityValidator.scala:45-49
#   row 13: DecentralizedIdentityValidator.scala:317-320
#   row 14: DecentralizedIdentityValidator.scala:317-320
#   row 15: DecentralizedIdentityValidator.scala:323-326
#   row 16: DecentralizedIdentityValidator.scala:324
#   row 17: DecentralizedIdentityValidator.scala:375-379
#   row 18: DecentralizedIdentityValidator.scala:381-383
#   row 19: DecentralizedIdentityValidator.scala:376-378
#   row 20: DecentralizedIdentityValidator.scala:311
#   row 21: DecentralizedIdentityValidator.scala:328-344
#   row 22: DecentralizedIdentityValidator.scala:341-344
#   row 23: DecentralizedIdentityValidator.scala:335-338
#   row 24: DecentralizedIdentityValidator.scala:329
#   row 25: DecentralizedIdentityValidator.scala:266-268
#   row 26: DecentralizedIdentityValidator.scala:246-251
#   row 27: DecentralizedIdentityValidator.scala:248-251
#!/usr/bin/env python3
"""Battery CU-014 decentralized identity (Wave 3a open-world re-expression, PARTIAL).

Oracle: pinned original DecentralizedIdentityValidator.scala @ cbc86fc5,
a DataParameterizedValidator with a mint leg (:84-253) and a spend leg
(:257-346). The artifact is the spending script: the own input's script
hash is the policy id (:264-268); each leg reads the first positive
token of the own input with its name prefix under the policy (:353-367)
and the script-info datum (:273, :312, :329). TransferOwnership (:271-307)
needs both signatures and a returned identity output with the new owner
datum; RevokeDelegate/RevokeAttribute (:309-344) need the identity owner
(found through the first reference input holding the identity token,
:370-384) to sign and the leg's token burned.

Minting-purpose rows run the same ScriptContexts through the Burn leg
of mint (:246-251, redeemer MintAction.Burn = Constr 3 []): the original
accepts a mint with only negative quantities under the policy while this
spending script rejects every minting purpose; that row is DISCLOSED.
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
UNIT = "CU-014-cardano-foundation-template-decentralize"
TAG = "cu014"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

P = bytes.fromhex("14" * 28)
OWNER = bytes.fromhex("0a" * 28)
NEWOWNER = bytes.fromhex("0b" * 28)
DELEGATE = bytes.fromhex("0c" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("14" * 32)
REFTX = bytes.fromhex("15" * 32)
ID_TN = b"i" + bytes(range(1, 29))
DELEG_TN = b"d" + bytes(range(31, 59))
ATTR_TN = b"a" + bytes(range(61, 89))
MINTING = C.minting_script_info(P)


def script_addr():
    return C.Constr(0, (C.Constr(1, (C.b(P),)), C.nothing()))


def value(entries, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    toks = sorted(entries.items())
    if toks:
        pairs.append((C.b(P), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def out(dat, entries, address=None, kind="inline"):
    a = address if address is not None else script_addr()
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (a, value(entries), od, C.nothing()))


def txin(txid, idx, o):
    return C.Constr(0, (C.tx_out_ref(txid, idx), o))


def identity(owner=OWNER):
    return C.Constr(0, (C.b(owner),))


def delegation(id_tn=ID_TN, delegate=DELEGATE):
    return C.Constr(0, (C.b(id_tn), C.b(delegate), C.i(0), C.i(10_000), C.b(b"role")))


def attribute(id_tn=ID_TN):
    return C.Constr(0, (C.b(id_tn), C.b(b"k"), C.b(b"v")))


def mint_of(*entries):
    return C.Map(((C.b(P), C.Map(tuple((C.b(n), C.i(q)) for n, q in entries))),)) if entries else C.empty_map()


def ctx(redeemer, dat, own_entries, outputs=(), refs=(), signers=(), mint=None,
        own_out_addr=None, purpose=None, extra_inputs=()):
    own = txin(TXID, 0, out(dat, own_entries, address=own_out_addr))
    info = C.tx_info(inputs=[own] + list(extra_inputs), reference_inputs=list(refs),
                     outputs=list(outputs), signatories=list(signers),
                     mint=mint if mint is not None else C.empty_map())
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


TRANSFER = lambda new, idx: C.Constr(0, (C.b(new), C.i(idx)))
REV_D = C.Constr(1, ())
REV_A = C.Constr(2, ())
BURN_M = C.Constr(3, ())
ID_IN = {ID_TN: 1}
ID_OUT_NEW = out(identity(NEWOWNER), {ID_TN: 1})
REF_ID = txin(REFTX, 0, out(identity(OWNER), {ID_TN: 1}))
DEL_IN = {DELEG_TN: 1}
ATT_IN = {ATTR_TN: 1}

cases = [
    ("transfer: both sign, identity returned with new owner", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [ID_OUT_NEW], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:16-34 IdentityDatum decodes, :271-307 TransferOwnership holds
    ("transfer: only the owner signs", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [ID_OUT_NEW], signers=[OWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:286-289 new owner must sign
    ("transfer: only the new owner signs", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [ID_OUT_NEW], signers=[NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:280-283 current owner must sign
    ("transfer: returned output lacks the identity token", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [out(identity(NEWOWNER), {})], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:298-301 quantityOf = 1
    ("transfer: returned output at a pubkey address", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [out(identity(NEWOWNER), ID_IN, address=C.ledger_address(NEWOWNER))], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:293-296 script credential
    ("transfer: output datum keeps the old owner", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [out(identity(OWNER), ID_IN)], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:307 newDatum.ownerPkh === newOwnerPkh
    ("transfer: output datum is a hash", ctx(TRANSFER(NEWOWNER, 0), identity(), ID_IN, [out(identity(NEWOWNER), ID_IN, kind="hash")], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:303-305 inline datum required
    ("transfer: output index out of range", ctx(TRANSFER(NEWOWNER, 4), identity(), ID_IN, [ID_OUT_NEW], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 4), "reject", "reject"),  # DecentralizedIdentityValidator.scala:292 outputs.at fails
    ("transfer: own input holds no identity token", ctx(TRANSFER(NEWOWNER, 0), identity(), DEL_IN, [ID_OUT_NEW], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:276-277 token with prefix i not found
    ("transfer: no datum", ctx(TRANSFER(NEWOWNER, 0), None, ID_IN, [ID_OUT_NEW], signers=[OWNER, NEWOWNER]), None, TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:273 getOrFail(Datum required)
    ("transfer: own input also holds a delegation token", ctx(TRANSFER(NEWOWNER, 0), identity(), {DELEG_TN: 1, ID_TN: 1}, [ID_OUT_NEW], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:359-366 first token with prefix i
    ("revoke delegate: owner signs, token burned", ctx(REV_D, delegation(), DEL_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "accept", "accept"),  # DecentralizedIdentityValidator.scala:45-49 RevokeDelegate decodes, :309-326 RevokeDelegate holds
    ("revoke delegate: stranger signs", ctx(REV_D, delegation(), DEL_IN, refs=[REF_ID], signers=[STRANGER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:317-320 identity owner must sign
    ("revoke delegate: the delegate signs, not the owner", ctx(REV_D, delegation(), DEL_IN, refs=[REF_ID], signers=[DELEGATE], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:317-320
    ("revoke delegate: token not burned", ctx(REV_D, delegation(), DEL_IN, refs=[REF_ID], signers=[OWNER]), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:323-326 quantityOf = 0
    ("revoke delegate: burn quantity -2", ctx(REV_D, delegation(), DEL_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((DELEG_TN, -2))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:324 === -1
    ("revoke delegate: no identity reference input", ctx(REV_D, delegation(), DEL_IN, signers=[OWNER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:375-379 getOrFail
    ("revoke delegate: identity reference input has a hash datum", ctx(REV_D, delegation(), DEL_IN, refs=[txin(REFTX, 0, out(identity(OWNER), {ID_TN: 1}, kind="hash"))], signers=[OWNER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:381-383 inline datum required
    ("revoke delegate: first matching reference input names another owner", ctx(REV_D, delegation(), DEL_IN, refs=[txin(REFTX, 1, out(identity(STRANGER), {ID_TN: 1})), REF_ID], signers=[OWNER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:376-378 find returns the first match
    ("revoke delegate: own input holds no delegation token", ctx(REV_D, delegation(), ID_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((DELEG_TN, -1))), delegation(), REV_D, "reject", "reject"),  # DecentralizedIdentityValidator.scala:311 token with prefix d not found
    ("revoke attribute: owner signs, token burned", ctx(REV_A, attribute(), ATT_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((ATTR_TN, -1))), attribute(), REV_A, "accept", "accept"),  # DecentralizedIdentityValidator.scala:328-344 RevokeAttribute holds
    ("revoke attribute: token not burned", ctx(REV_A, attribute(), ATT_IN, refs=[REF_ID], signers=[OWNER]), attribute(), REV_A, "reject", "reject"),  # DecentralizedIdentityValidator.scala:341-344 Must burn attribute token
    ("revoke attribute: owner does not sign", ctx(REV_A, attribute(), ATT_IN, refs=[REF_ID], signers=[STRANGER], mint=mint_of((ATTR_TN, -1))), attribute(), REV_A, "reject", "reject"),  # DecentralizedIdentityValidator.scala:335-338 owner must sign
    ("revoke attribute: no datum", ctx(REV_A, None, ATT_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((ATTR_TN, -1))), None, REV_A, "reject", "reject"),  # DecentralizedIdentityValidator.scala:329 getOrFail(Datum required)
    ("own input at a pubkey address", ctx(REV_A, attribute(), ATT_IN, refs=[REF_ID], signers=[OWNER], mint=mint_of((ATTR_TN, -1)), own_out_addr=C.ledger_address(OWNER)), attribute(), REV_A, "reject", "reject"),  # DecentralizedIdentityValidator.scala:266-268 Expected script credential
    ("minting purpose: Burn redeemer, only negative quantities", ctx(BURN_M, None, ID_IN, purpose=MINTING, mint=mint_of((DELEG_TN, -1))), None, BURN_M, "accept", "reject"),  # DecentralizedIdentityValidator.scala:246-251 Burn leg accepts when every quantity under the policy is negative; the spending script rejects minting purposes
    ("minting purpose: Burn redeemer that mints", ctx(BURN_M, None, ID_IN, purpose=MINTING, mint=mint_of((DELEG_TN, 1))), None, BURN_M, "reject", "reject"),  # DecentralizedIdentityValidator.scala:248-251 Burn action must only burn tokens
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
