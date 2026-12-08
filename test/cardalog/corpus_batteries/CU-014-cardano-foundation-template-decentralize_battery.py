# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-014-cardano-foundation-template-decentralize):
#   unit: CU-014-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/fullstack/DecentralizedIdentityValidator.scala
#   fetched blob sha: 0a1be8fa45554ec6cf892539ea3cac81751b38dd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is a DataParameterizedValidator; its
# parameter is the one-shot seed TxOutRef read by CreateIdentity
# (DecentralizedIdentityValidator.scala:89). The battery instantiates it with
# SEED = Constr 0 [SEED_TX, 0]. `:- param(seed, data)` is bound from the sidecar
# (SUB-PARAM-1; deployment configuration, never a source literal).
# (CU-014-cardano-foundation-template-decentralize.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: minting and spending entry
# clauses, own_out_ref/3 + tx_input/3, tx_ref_input/3, tx_mint/5 and
# tx_mint_qty/4 token checks, blake2b_224 token-name recomputation, raw
# tx_validity/2 interval bounds).
# WIRE SHAPE (verified row-by-row against the fetched original
# DecentralizedIdentityValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DecentralizedIdentityValidator.scala:16-34 IdentityDatum(ownerPkh) | DelegationDatum(identityTokenName, delegatePkh, validFrom, validUntil, delegateType) | AttributeDatum(identityTokenName, key, value) (each Constr 0, arity 1 | 5 | 3)
#   redeemer: DecentralizedIdentityValidator.scala:38-49 MintAction = CreateIdentity | AddDelegate | PublishAttribute (Constr 0 | 1 | 2, arity 2) | Burn (Constr 3); SpendAction = TransferOwnership (Constr 0 arity 2) | RevokeDelegate (Constr 1) | RevokeAttribute (Constr 2)
# WIRE-DATUM: Constr(tags=0;arity=1|3|5)|none @ DecentralizedIdentityValidator.scala:16-34
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=2)|Constr(tags=1|2|3;arity=0) @ DecentralizedIdentityValidator.scala:38-49
#   row 1: DecentralizedIdentityValidator.scala:16-34 (transfer: both sign, identity returned with new owner: both ACCEPT)
#   row 2: DecentralizedIdentityValidator.scala:286-289 (transfer: only the owner signs: both REJECT)
#   row 3: DecentralizedIdentityValidator.scala:280-283 (transfer: only the new owner signs: both REJECT)
#   row 4: DecentralizedIdentityValidator.scala:298-301 (transfer: returned output lacks the identity token: both REJECT)
#   row 5: DecentralizedIdentityValidator.scala:293-296 (transfer: returned output at a pubkey address: both REJECT)
#   row 6: DecentralizedIdentityValidator.scala:307 (transfer: output datum keeps the old owner: both REJECT)
#   row 7: DecentralizedIdentityValidator.scala:303-305 (transfer: output datum is a hash: both REJECT)
#   row 8: DecentralizedIdentityValidator.scala:292 (transfer: output index out of range: both REJECT)
#   row 9: DecentralizedIdentityValidator.scala:276-277 (transfer: own input holds no identity token: both REJECT)
#   row 10: DecentralizedIdentityValidator.scala:273 (transfer: no datum: both REJECT)
#   row 11: DecentralizedIdentityValidator.scala:359-366 (transfer: own input also holds a delegation token: both ACCEPT)
#   row 12: DecentralizedIdentityValidator.scala:45-49 (revoke delegate: owner signs, token burned: both ACCEPT)
#   row 13: DecentralizedIdentityValidator.scala:317-320 (revoke delegate: stranger signs: both REJECT)
#   row 14: DecentralizedIdentityValidator.scala:317-320 (revoke delegate: the delegate signs, not the owner: both REJECT)
#   row 15: DecentralizedIdentityValidator.scala:323-326 (revoke delegate: token not burned: both REJECT)
#   row 16: DecentralizedIdentityValidator.scala:324 (revoke delegate: burn quantity -2: both REJECT)
#   row 17: DecentralizedIdentityValidator.scala:375-379 (revoke delegate: no identity reference input: both REJECT)
#   row 18: DecentralizedIdentityValidator.scala:381-383 (revoke delegate: identity reference input has a hash datum: both REJECT)
#   row 19: DecentralizedIdentityValidator.scala:376-378 (revoke delegate: first matching reference input names another owner: both REJECT)
#   row 20: DecentralizedIdentityValidator.scala:311 (revoke delegate: own input holds no delegation token: both REJECT)
#   row 21: DecentralizedIdentityValidator.scala:328-344 (revoke attribute: owner signs, token burned: both ACCEPT)
#   row 22: DecentralizedIdentityValidator.scala:341-344 (revoke attribute: token not burned: both REJECT)
#   row 23: DecentralizedIdentityValidator.scala:335-338 (revoke attribute: owner does not sign: both REJECT)
#   row 24: DecentralizedIdentityValidator.scala:329 (revoke attribute: no datum: both REJECT)
#   row 25: DecentralizedIdentityValidator.scala:266-268 (own input at a pubkey address: both REJECT)
#   row 26: DecentralizedIdentityValidator.scala:246-251 (minting purpose: Burn redeemer, only negative quantities: both ACCEPT)
#   row 27: DecentralizedIdentityValidator.scala:248-251 (minting purpose: Burn redeemer that mints: both REJECT)
#   row 28: DecentralizedIdentityValidator.scala:359-366 (transfer: own input holds two identity tokens, the later one returned: both REJECT)
#   row 29: DecentralizedIdentityValidator.scala:359-366 (transfer: own input holds two identity tokens, the first one returned: both ACCEPT)
#   row 30: DecentralizedIdentityValidator.scala:87-116 (create identity: seed spent, identity minted to the script: both ACCEPT)
#   row 31: DecentralizedIdentityValidator.scala:87-116 (create identity: signed by a stranger: both ACCEPT)
#   row 32: DecentralizedIdentityValidator.scala:90-91 (create identity: seed is the second input: both ACCEPT)
#   row 33: DecentralizedIdentityValidator.scala:91 (create identity: the indexed input is not the seed: both REJECT)
#   row 34: DecentralizedIdentityValidator.scala:90 (create identity: seed index out of range: both REJECT)
#   row 35: DecentralizedIdentityValidator.scala:94 (create identity: output index out of range: both REJECT)
#   row 36: DecentralizedIdentityValidator.scala:100-103 (create identity: output at a pubkey address: both REJECT)
#   row 37: DecentralizedIdentityValidator.scala:102 (create identity: output at another script: both REJECT)
#   row 38: DecentralizedIdentityValidator.scala:95-97 (create identity: output datum is a hash: both REJECT)
#   row 39: DecentralizedIdentityValidator.scala:95-97 (create identity: output has no datum: both REJECT)
#   row 40: DecentralizedIdentityValidator.scala:106 (create identity: output holds no token of the policy: both REJECT)
#   row 41: DecentralizedIdentityValidator.scala:106 (create identity: output holds only a delegation-prefixed token: both REJECT)
#   row 42: DecentralizedIdentityValidator.scala:109-112 (create identity: two identity tokens minted: both REJECT)
#   row 43: DecentralizedIdentityValidator.scala:113-116 (create identity: another token minted alongside: both REJECT)
#   row 44: DecentralizedIdentityValidator.scala:109-112 (create identity: nothing minted: both REJECT)
#   row 45: DecentralizedIdentityValidator.scala:106 (create identity: the minted token is not the output's first identity token: both REJECT)
#   row 46: DecentralizedIdentityValidator.scala:106 (create identity: the minted token is the output's first identity token: both ACCEPT)
#   row 47: DecentralizedIdentityValidator.scala:118-171 (add delegate: owner signs, delegation token minted: both ACCEPT)
#   row 48: DecentralizedIdentityValidator.scala:158-162 (add delegate: self-delegation is allowed: both ACCEPT)
#   row 49: DecentralizedIdentityValidator.scala:126-129 (add delegate: a stranger signs: both REJECT)
#   row 50: DecentralizedIdentityValidator.scala:120 (add delegate: reference index out of range: both REJECT)
#   row 51: DecentralizedIdentityValidator.scala:121-123 (add delegate: identity reference datum is a hash: both REJECT)
#   row 52: DecentralizedIdentityValidator.scala:132-133 (add delegate: identity reference holds no identity token: both REJECT)
#   row 53: DecentralizedIdentityValidator.scala:137-140 (add delegate: delegation output at a pubkey address: both REJECT)
#   row 54: DecentralizedIdentityValidator.scala:143-145 (add delegate: delegation datum is a hash: both REJECT)
#   row 55: DecentralizedIdentityValidator.scala:147-150 (add delegate: delegation names another identity: both REJECT)
#   row 56: DecentralizedIdentityValidator.scala:158-162 (add delegate: wrong delegation token minted: both REJECT)
#   row 57: DecentralizedIdentityValidator.scala:164-167 (add delegate: output lacks the delegation token: both REJECT)
#   row 58: DecentralizedIdentityValidator.scala:159-162 (add delegate: two delegation tokens minted: both REJECT)
#   row 59: DecentralizedIdentityValidator.scala:168-171 (add delegate: another token minted alongside: both REJECT)
#   row 60: DecentralizedIdentityValidator.scala:173-244 (publish attribute: delegate signs inside the delegation window: both ACCEPT)
#   row 61: DecentralizedIdentityValidator.scala:206 (publish attribute: start equals validFrom: both ACCEPT)
#   row 62: DecentralizedIdentityValidator.scala:206 (publish attribute: start one before validFrom: both REJECT)
#   row 63: DecentralizedIdentityValidator.scala:211 (publish attribute: end equals validUntil: both ACCEPT)
#   row 64: DecentralizedIdentityValidator.scala:211 (publish attribute: end one after validUntil: both REJECT)
#   row 65: DecentralizedIdentityValidator.scala:208-210 (publish attribute: no upper bound: both REJECT)
#   row 66: DecentralizedIdentityValidator.scala:205-206 (publish attribute: no lower bound: both REJECT)
#   row 67: DecentralizedIdentityValidator.scala:199-202 (publish attribute: the owner signs, not the delegate: both REJECT)
#   row 68: DecentralizedIdentityValidator.scala:181-184 (publish attribute: delegation reference at a pubkey address: both REJECT)
#   row 69: DecentralizedIdentityValidator.scala:191-196 (publish attribute: delegation reference lacks its token: both REJECT)
#   row 70: DecentralizedIdentityValidator.scala:176-178 (publish attribute: delegation reference datum is a hash: both REJECT)
#   row 71: DecentralizedIdentityValidator.scala:225-228 (publish attribute: attribute names another identity: both REJECT)
#   row 72: DecentralizedIdentityValidator.scala:215-218 (publish attribute: attribute output at a pubkey address: both REJECT)
#   row 73: DecentralizedIdentityValidator.scala:221-223 (publish attribute: attribute datum is a hash: both REJECT)
#   row 74: DecentralizedIdentityValidator.scala:231-235 (publish attribute: a different attribute token minted: both REJECT)
#   row 75: DecentralizedIdentityValidator.scala:237-240 (publish attribute: output lacks the attribute token: both REJECT)
#   row 76: DecentralizedIdentityValidator.scala:241-244 (publish attribute: another token minted alongside: both REJECT)
#   row 77: DecentralizedIdentityValidator.scala:231-235 (publish attribute: attribute key differs from the minted token: both REJECT)
#   row 78: DecentralizedIdentityValidator.scala:248-251 (burn: nothing minted under the policy: both ACCEPT)
#   row 79: DecentralizedIdentityValidator.scala:249 (burn: a burn and a mint together: both REJECT)
#   row 80: DecentralizedIdentityValidator.scala:84-253 (rewarding purpose: both REJECT)
#   row 81: DecentralizedIdentityValidator.scala:84-253 (certifying purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-014 decentralized identity (Scalus), CardaLog open-world re-expression.

Oracle: pinned original DecentralizedIdentityValidator.scala @ cbc86fc5,
a DataParameterizedValidator with a mint leg (:84-253) and a spend leg
(:257-346). Both halves are rendered: CreateIdentity/AddDelegate/
PublishAttribute/Burn under the minting purpose and TransferOwnership/
RevokeDelegate/RevokeAttribute under the spending purpose. The own input's
script hash is the policy id (:264-268); each spend leg reads the first
positive token of the own input with its name prefix under the policy
(:353-367) and the script-info datum (:273, :312, :329). Mint rows recompute
the delegation/attribute token names with blake2b_224 exactly as :76 and :80.
Validity intervals are ledger-built (inclusive lower, exclusive upper); the
raw bounds feed the PublishAttribute window (:205-211). Each row's `orig`
verdict is derived from the cited source lines.
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-014-cardano-foundation-template-decentralize"
TAG = "cu014"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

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


import hashlib


def h224(data):
    return hashlib.blake2b(data, digest_size=28).digest()


SEED_TX = bytes.fromhex("5e" * 32)
SEED = C.Constr(0, (C.b(SEED_TX), C.i(0)))
OTHER_TX = bytes.fromhex("5f" * 32)
ID2_TN = b"i" + bytes(range(101, 129))
M_DELEG_TN = b"d" + h224(ID_TN + DELEGATE)
M_ATTR_TN = b"a" + h224(ID_TN + b"k")
DELEG_PRIV = delegation()


def delegation_with(valid_from=0, valid_until=10_000, id_tn=ID_TN, delegate=DELEGATE):
    return C.Constr(0, (C.b(id_tn), C.b(delegate), C.i(valid_from), C.i(valid_until), C.b(b"role")))


def mctx(redeemer, inputs=(), refs=(), outputs=(), mint=None, signers=(), validity=None):
    """Minting-purpose context for the policy P."""
    info = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), outputs=list(outputs),
                     signatories=list(signers), mint=mint if mint is not None else C.empty_map(),
                     validity=validity if validity is not None else C.interval_closed_from(0))
    return C.script_context(info, redeemer, MINTING)


def iv(lo, hi):
    """Ledger-built interval: inclusive lower, exclusive upper."""
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), False)))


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


CREATE = lambda s, o: C.Constr(0, (C.i(s), C.i(o)))
ADDD = lambda r, o: C.Constr(1, (C.i(r), C.i(o)))
PUBA = lambda r, o: C.Constr(2, (C.i(r), C.i(o)))
SEED_IN = txin(SEED_TX, 0, C.tx_out(OWNER, 5_000_000))
FOREIGN_IN = txin(OTHER_TX, 0, C.tx_out(OWNER, 5_000_000))
ID_OUT_M = out(identity(OWNER), {ID_TN: 1})
MINT_ID = mint_of((ID_TN, 1))
M_DELEG_OWN_TN = b"d" + h224(ID_TN + OWNER)
DOUT = out(delegation_with(), {M_DELEG_TN: 1})
MINT_D = mint_of((M_DELEG_TN, 1))
DREF = txin(REFTX, 0, out(delegation_with(500), {M_DELEG_TN: 1}))
AOUT = out(attribute(), {M_ATTR_TN: 1})
MINT_A = mint_of((M_ATTR_TN, 1))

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
    ("minting purpose: Burn redeemer, only negative quantities", ctx(BURN_M, None, ID_IN, purpose=MINTING, mint=mint_of((DELEG_TN, -1))), None, BURN_M, "accept", "accept"),  # DecentralizedIdentityValidator.scala:246-251 Burn leg accepts when every quantity under the policy is negative
    ("minting purpose: Burn redeemer that mints", ctx(BURN_M, None, ID_IN, purpose=MINTING, mint=mint_of((DELEG_TN, 1))), None, BURN_M, "reject", "reject"),  # DecentralizedIdentityValidator.scala:248-251 Burn action must only burn tokens
    ("transfer: own input holds two identity tokens, the later one returned", ctx(TRANSFER(NEWOWNER, 0), identity(), {ID_TN: 1, ID2_TN: 1}, [out(identity(NEWOWNER), {ID2_TN: 1})], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:359-366 findTokenWithPrefix takes the first token
    ("transfer: own input holds two identity tokens, the first one returned", ctx(TRANSFER(NEWOWNER, 0), identity(), {ID_TN: 1, ID2_TN: 1}, [out(identity(NEWOWNER), {ID_TN: 1})], signers=[OWNER, NEWOWNER]), identity(), TRANSFER(NEWOWNER, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:359-366 findTokenWithPrefix takes the first token
    ("create identity: seed spent, identity minted to the script", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID), None, CREATE(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:87-116 CreateIdentity holds
    ("create identity: signed by a stranger", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID, signers=[STRANGER]), None, CREATE(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:87-116 no signature is required
    ("create identity: seed is the second input", mctx(CREATE(1, 0), inputs=[FOREIGN_IN, SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID), None, CREATE(1, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:90-91 inputs.at(seedIndex)
    ("create identity: the indexed input is not the seed", mctx(CREATE(0, 0), inputs=[FOREIGN_IN, SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:91 outRef === seedRef
    ("create identity: seed index out of range", mctx(CREATE(5, 0), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID), None, CREATE(5, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:90 inputs.at fails
    ("create identity: output index out of range", mctx(CREATE(0, 3), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=MINT_ID), None, CREATE(0, 3), "reject", "reject"),  # DecentralizedIdentityValidator.scala:94 outputs.at fails
    ("create identity: output at a pubkey address", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {ID_TN: 1}, address=C.ledger_address(OWNER))], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:100-103 script credential
    ("create identity: output at another script", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {ID_TN: 1}, address=C.Constr(0, (C.Constr(1, (C.b(bytes([9]) * 28),)), C.nothing())))], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:102 hash === policyId
    ("create identity: output datum is a hash", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {ID_TN: 1}, kind="hash")], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:95-97 inline datum required
    ("create identity: output has no datum", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(None, {ID_TN: 1})], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:95-97 inline datum required
    ("create identity: output holds no token of the policy", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {})], mint=MINT_ID), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:106 token with prefix i must exist
    ("create identity: output holds only a delegation-prefixed token", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {M_DELEG_TN: 1})], mint=mint_of((M_DELEG_TN, 1))), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:106 prefix i
    ("create identity: two identity tokens minted", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=mint_of((ID_TN, 2))), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:109-112 exactly one
    ("create identity: another token minted alongside", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[ID_OUT_M], mint=mint_of((ID_TN, 1), (ID2_TN, 1))), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:113-116 only one token type
    ("create identity: nothing minted", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[ID_OUT_M]), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:109-112 quantityOf = 1
    ("create identity: the minted token is not the output's first identity token", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {ID_TN: 1, ID2_TN: 1})], mint=mint_of((ID2_TN, 1))), None, CREATE(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:106 findTokenWithPrefix takes the first token
    ("create identity: the minted token is the output's first identity token", mctx(CREATE(0, 0), inputs=[SEED_IN], outputs=[out(identity(OWNER), {ID_TN: 1, ID2_TN: 1})], mint=mint_of((ID_TN, 1))), None, CREATE(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:106 findTokenWithPrefix takes the first token
    ("add delegate: owner signs, delegation token minted", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[DOUT], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:118-171 AddDelegate holds
    ("add delegate: self-delegation is allowed", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[out(delegation_with(delegate=OWNER), {M_DELEG_OWN_TN: 1})], mint=mint_of((M_DELEG_OWN_TN, 1)), signers=[OWNER]), None, ADDD(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:158-162 self-delegation allowed
    ("add delegate: a stranger signs", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[DOUT], mint=MINT_D, signers=[STRANGER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:126-129 owner must sign
    ("add delegate: reference index out of range", mctx(ADDD(3, 0), refs=[REF_ID], outputs=[DOUT], mint=MINT_D, signers=[OWNER]), None, ADDD(3, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:120 referenceInputs.at fails
    ("add delegate: identity reference datum is a hash", mctx(ADDD(0, 0), refs=[txin(REFTX, 0, out(identity(OWNER), {ID_TN: 1}, kind="hash"))], outputs=[DOUT], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:121-123 inline datum required
    ("add delegate: identity reference holds no identity token", mctx(ADDD(0, 0), refs=[txin(REFTX, 0, out(identity(OWNER), {M_DELEG_TN: 1}))], outputs=[DOUT], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:132-133 prefix i
    ("add delegate: delegation output at a pubkey address", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[out(delegation_with(), {M_DELEG_TN: 1}, address=C.ledger_address(DELEGATE))], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:137-140 script credential
    ("add delegate: delegation datum is a hash", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[out(delegation_with(), {M_DELEG_TN: 1}, kind="hash")], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:143-145 inline datum required
    ("add delegate: delegation names another identity", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[out(delegation_with(id_tn=ID2_TN), {M_DELEG_TN: 1})], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:147-150 identityTokenName === identityTn
    ("add delegate: wrong delegation token minted", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[DOUT], mint=mint_of((M_ATTR_TN, 1)), signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:158-162 recomputed token name
    ("add delegate: output lacks the delegation token", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[out(delegation_with(), {})], mint=MINT_D, signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:164-167 output holds the token
    ("add delegate: two delegation tokens minted", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[DOUT], mint=mint_of((M_DELEG_TN, 2)), signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:159-162 exactly one
    ("add delegate: another token minted alongside", mctx(ADDD(0, 0), refs=[REF_ID], outputs=[DOUT], mint=mint_of((M_DELEG_TN, 1), (ID2_TN, 1)), signers=[OWNER]), None, ADDD(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:168-171 only one token type
    ("publish attribute: delegate signs inside the delegation window", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:173-244 PublishAttribute holds
    ("publish attribute: start equals validFrom", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(500, 2000)), None, PUBA(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:206 txStartTime >= validFrom
    ("publish attribute: start one before validFrom", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(499, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:206 txStartTime >= validFrom
    ("publish attribute: end equals validUntil", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 10_000)), None, PUBA(0, 0), "accept", "accept"),  # DecentralizedIdentityValidator.scala:211 txEndTime <= validUntil
    ("publish attribute: end one after validUntil", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 10_001)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:211 txEndTime <= validUntil
    ("publish attribute: no upper bound", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=C.interval_closed_from(1000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:208-210 finite upper bound required
    ("publish attribute: no lower bound", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(2000), False)))), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:205-206 getValidityStartTime needs a finite bound
    ("publish attribute: the owner signs, not the delegate", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=MINT_A, signers=[OWNER], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:199-202 delegate must sign
    ("publish attribute: delegation reference at a pubkey address", mctx(PUBA(0, 0), refs=[txin(REFTX, 0, out(delegation_with(500), {M_DELEG_TN: 1}, address=C.ledger_address(DELEGATE)))], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:181-184 script credential
    ("publish attribute: delegation reference lacks its token", mctx(PUBA(0, 0), refs=[txin(REFTX, 0, out(delegation_with(500), {}))], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:191-196 delegation token required
    ("publish attribute: delegation reference datum is a hash", mctx(PUBA(0, 0), refs=[txin(REFTX, 0, out(delegation_with(500), {M_DELEG_TN: 1}, kind="hash"))], outputs=[AOUT], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:176-178 inline datum required
    ("publish attribute: attribute names another identity", mctx(PUBA(0, 0), refs=[DREF], outputs=[out(attribute(ID2_TN), {M_ATTR_TN: 1})], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:225-228 identityTokenName must match
    ("publish attribute: attribute output at a pubkey address", mctx(PUBA(0, 0), refs=[DREF], outputs=[out(attribute(), {M_ATTR_TN: 1}, address=C.ledger_address(DELEGATE))], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:215-218 script credential
    ("publish attribute: attribute datum is a hash", mctx(PUBA(0, 0), refs=[DREF], outputs=[out(attribute(), {M_ATTR_TN: 1}, kind="hash")], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:221-223 inline datum required
    ("publish attribute: a different attribute token minted", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=mint_of((M_DELEG_TN, 1)), signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:231-235 recomputed token name
    ("publish attribute: output lacks the attribute token", mctx(PUBA(0, 0), refs=[DREF], outputs=[out(attribute(), {})], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:237-240 output holds the token
    ("publish attribute: another token minted alongside", mctx(PUBA(0, 0), refs=[DREF], outputs=[AOUT], mint=mint_of((M_ATTR_TN, 1), (ID2_TN, 1)), signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:241-244 only one token type
    ("publish attribute: attribute key differs from the minted token", mctx(PUBA(0, 0), refs=[DREF], outputs=[out(C.Constr(0, (C.b(ID_TN), C.b(b"z"), C.b(b"v"))), {M_ATTR_TN: 1})], mint=MINT_A, signers=[DELEGATE], validity=iv(1000, 2000)), None, PUBA(0, 0), "reject", "reject"),  # DecentralizedIdentityValidator.scala:231-235 attributeTokenName(key)
    ("burn: nothing minted under the policy", mctx(BURN_M, inputs=[SEED_IN]), None, BURN_M, "accept", "accept"),  # DecentralizedIdentityValidator.scala:248-251 forall over no tokens
    ("burn: a burn and a mint together", mctx(BURN_M, mint=mint_of((DELEG_TN, -1), (ATTR_TN, 1))), None, BURN_M, "reject", "reject"),  # DecentralizedIdentityValidator.scala:249 every quantity negative
    ("rewarding purpose", C.script_context(C.tx_info(), BURN_M, C.rewarding_script_info()), None, BURN_M, "reject", "reject"),  # DecentralizedIdentityValidator.scala:84-253 only mint and spend are defined
    ("certifying purpose", C.script_context(C.tx_info(), BURN_M, C.certifying_script_info()), None, BURN_M, "reject", "reject"),  # DecentralizedIdentityValidator.scala:84-253 only mint and spend are defined
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
