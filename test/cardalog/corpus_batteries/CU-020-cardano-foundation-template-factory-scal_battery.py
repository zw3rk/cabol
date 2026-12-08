# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-020-cardano-foundation-template-factory-scal):
#   unit: CU-020-cardano-foundation-template-factory-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/fullstack/scalus/Factory.scala
#   fetched blob sha: 9d64adee0f21166d5258eaf2f3e846fa3fee650d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: `:- param(factory_policy, policy_id)` (validateSpend's
# factoryPolicyId, Factory.scala:174) and `:- param(spending_hash, script_hash)`
# (validateCreate's spendingScriptHash, Factory.scala:92) are bound from the
# sidecar CU-020-cardano-foundation-template-factory-scal.params.json in
# declaration order (SUB-PARAM-1; deployment configuration, never source
# literals; sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: spending clause
# validateSpend, minting clause validateCreate/validateDestroy by redeemer).
# WIRE SHAPE (verified row-by-row against the fetched original Factory.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ProductDatum(tag, creator) = Constr 0 [bytes, bytes] (Factory.scala:21-25); read only by the spend arm (:173)
#   redeemer: FactoryAction = Create(tag, seedUtxo) Constr 0 [bytes, TxOutRef] | Destroy Constr 1 [] (Factory.scala:33-35); the spend arm never reads its redeemer (:172-191)
# WIRE-DATUM: Constr(tags=0;arity=2) @ Factory.scala:21-25 | none @ Factory.scala:21-25 | Constr:1:2 (row 15 datum that is not a ProductDatum) @ Factory.scala:21-25
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Factory.scala:172-191 | Constr(tags=0;arity=2) @ Factory.scala:34 | Constr(tags=1;arity=0) @ Factory.scala:35 | Constr:2:0 (row 47 no third FactoryAction case) @ Factory.scala:33-35
#   row 1: Factory.scala:172-191 (spend: creator, one factory token, burn -1: both ACCEPT)
#   row 2: Factory.scala:179 (spend: creator is one of several signatories: both ACCEPT)
#   row 3: Factory.scala:179 (spend: creator missing: both REJECT)
#   row 4: Factory.scala:184-186 (spend: not exactly one factory token: both REJECT)
#   row 5: Factory.scala:189-190 (spend: burn must be exactly -1: both REJECT)
#   row 6: Factory.scala:189-190 (spend: held token not burned: both REJECT)
#   row 7: Factory.scala:189-190 (spend: no burn: both REJECT)
#   row 8: Factory.scala:189-190 (spend: quantity +1: both REJECT)
#   row 9: Factory.scala:182-183 (spend: getOrFail NoFactoryToken: both REJECT)
#   row 10: Factory.scala:182-183 (spend: other policy only: both REJECT)
#   row 11: Factory.scala:182-186 (spend: only the factory-policy entry counts: both ACCEPT)
#   row 12: Factory.scala:184 (spend: held quantity ignored: both ACCEPT)
#   row 13: Factory.scala:182-186 (spend: only the own input is read: both ACCEPT)
#   row 14: Factory.scala:189-190 (spend: quantityOf reads the held name only: both ACCEPT)
#   row 15: Factory.scala:173 (spend: datum is not ProductDatum: both REJECT)
#   row 16: Factory.scala:173 (spend: datum required: both REJECT)
#   row 17: Factory.scala:23 (spend: PubKeyHash must be 28 bytes: both REJECT)
#   row 18: Factory.scala:182 (spend: own input not found: both REJECT)
#   row 19: Factory.scala:88-127 (create: seed spent, one token, product output, creator signs: both ACCEPT)
#   row 20: Factory.scala:96 (create: SeedUtxoMustBeConsumed: both REJECT)
#   row 21: Factory.scala:96 (create: seed found anywhere in the inputs: both ACCEPT)
#   row 22: Factory.scala:106 (create: name is not blake2b_256(serialiseData(seed)): both REJECT)
#   row 23: Factory.scala:107 (create: quantity must be one: both REJECT)
#   row 24: Factory.scala:103-105 (create: exactly one token under the policy: both REJECT)
#   row 25: Factory.scala:102 (create: NoTokensMinted: both REJECT)
#   row 26: Factory.scala:102 (create: other policies' mint is not constrained: both ACCEPT)
#   row 27: Factory.scala:116 (create: MissingProductOutput: both REJECT)
#   row 28: Factory.scala:113 (create: wrong spending script hash: both REJECT)
#   row 29: Factory.scala:113 (create: key credential is not the script credential: both REJECT)
#   row 30: Factory.scala:114 (create: quantityOf must be exactly one: both REJECT)
#   row 31: Factory.scala:124 (create: DatumTagMismatch: both REJECT)
#   row 32: Factory.scala:125 (create: CreatorMustSign: both REJECT)
#   row 33: Factory.scala:125 (create: any signatory position: both ACCEPT)
#   row 34: Factory.scala:126 (create: MissingInlineDatum: both REJECT)
#   row 35: Factory.scala:126 (create: no datum: both REJECT)
#   row 36: Factory.scala:123 (create: datum.to[ProductDatum] fails: both REJECT)
#   row 37: Factory.scala:111-125 (create: find returns the first match, which fails: both REJECT)
#   row 38: Factory.scala:111-125 (create: later matches are not read: both ACCEPT)
#   row 39: Factory.scala:111-116 (create: non-matching outputs skipped: both ACCEPT)
#   row 40: Factory.scala:34 (create: seedUtxo must decode as TxOutRef: both REJECT)
#   row 41: Factory.scala:145-155 (destroy: one token at quantity -1: both ACCEPT)
#   row 42: Factory.scala:154 (destroy: must burn exactly one: both REJECT)
#   row 43: Factory.scala:154 (destroy: quantity +1: both REJECT)
#   row 44: Factory.scala:151-153 (destroy: exactly one pair: both REJECT)
#   row 45: Factory.scala:150 (destroy: NoTokensMinted: both REJECT)
#   row 46: Factory.scala:150 (destroy: other policies unconstrained: both ACCEPT)
#   row 47: Factory.scala:33-35 (mint: no third FactoryAction case: both REJECT)
#   row 48: Factory.scala:50-51 (no validation function applies to another purpose: both REJECT)
"""Battery CU-020-cardano-foundation-template-factory-scal (open-world
CardaLog artifact: spend leg plus Create/Destroy mint legs).

Oracle: pinned original Factory.scala @ cbc86fc5 (validateSpend,
validateCreate, validateDestroy).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-020-cardano-foundation-template-factory-scal"
TAG = "cu020"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

P = bytes.fromhex("ab" * 28)        # factory policy (sidecar)
H = bytes.fromhex("dd" * 28)        # product script hash (sidecar)
OTHER_H = bytes.fromhex("de" * 28)
Q = bytes.fromhex("33" * 28)
TN = b"prod1"
TN2 = b"prod2"
TAGB = b"t"
CREATOR = bytes.fromhex("cc" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID0 = bytes.fromhex("70" * 32)
TXID1 = bytes.fromhex("71" * 32)
TXS = bytes.fromhex("72" * 32)
UNITR = C.Constr(0, ())


def value(entries, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_cs = {}
    for (cs, tn), q in entries.items():
        by_cs.setdefault(cs, []).append((tn, q))
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by_cs[cs])))))
    return C.Map(tuple(pairs))


def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))


def sin(txid, idx, valmap, h=H):
    txout = C.Constr(0, (script_addr(h), valmap, C.Constr(0, ()), C.Constr(1, ())))
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout))


def pdatum(tag=TAGB, creator=CREATOR):
    return C.Constr(0, (C.b(tag), C.b(creator)))


PD = pdatum()
BAD_PD = C.Constr(1, (C.b(TAGB), C.b(CREATOR)))
SHORT_PD = C.Constr(0, (C.b(TAGB), C.b(bytes.fromhex("27" * 27))))

# ---- spend arm (validateSpend) ----
OWN1 = {(P, TN): 1}
MINT1 = C.mint_value(P, TN, -1)


def sp(signers=(CREATOR,), own_assets=None, mint="default", datum="default",
       extra_inputs=(), spent_ref=(TXID0, 0)):
    own = sin(TXID0, 0, value(OWN1 if own_assets is None else own_assets))
    info = C.tx_info(inputs=[own] + list(extra_inputs), signatories=list(signers),
                     mint=MINT1 if mint == "default" else mint, tx_id=TXID1)
    d = PD if datum == "default" else datum
    return C.script_context(info, UNITR, C.spending_script_info(spent_ref[0], spent_ref[1], d))


# ---- mint arm (validateCreate / validateDestroy) ----
SEED_IN = sin(TXS, 0, value({}), h=OTHER_H)
OTHER_IN = sin(TXID1, 5, value({}), h=OTHER_H)
# blake2b_256(serialiseData(TxOutRef)): Constr 0 [bytes32, 0] (Factory.scala:62-63)
EXP = hashlib.blake2b(bytes.fromhex("d8799f5820") + TXS + bytes([0]) + bytes.fromhex("ff"),
                      digest_size=32).digest()
SEED = C.tx_out_ref(TXS, 0)
CREATE_R = C.Constr(0, (C.b(TAGB), SEED))
BAD_SEED_R = C.Constr(0, (C.b(TAGB), C.i(5)))
DESTROY_R = C.Constr(1, ())
OTHER_R = C.Constr(2, ())


def product_out(script=H, addr=None, name=None, qty=1, tag=TAGB, datum=None, creator=CREATOR):
    a = addr if addr is not None else script_addr(script)
    d = C.Constr(2, (pdatum(tag, creator),)) if datum is None else datum
    return C.Constr(0, (a, value({(P, EXP if name is None else name): qty}), d, C.Constr(1, ())))


def cr(signers=(CREATOR,), inputs=None, mint="default", outputs=None, redeemer=CREATE_R):
    info = C.tx_info(
        inputs=[SEED_IN] if inputs is None else list(inputs),
        outputs=[product_out()] if outputs is None else list(outputs),
        mint=C.mint_value(P, EXP, 1) if mint == "default" else mint,
        signatories=list(signers), tx_id=TXID1)
    return C.script_context(info, redeemer, C.minting_script_info(P))


def ds(mint="default", redeemer=DESTROY_R):
    info = C.tx_info(mint=MINT1 if mint == "default" else mint, tx_id=TXID1)
    return C.script_context(info, redeemer, C.minting_script_info(P))


cases = [
    ('creator signs, one pair, burn -1', sp(), PD, UNITR, 'accept', 'accept'),  # Factory.scala:172-191,
    ('creator among several signers', sp(signers=[STRANGER, CREATOR]), PD, UNITR, 'accept', 'accept'),  # Factory.scala:179,
    ('stranger signs', sp(signers=[STRANGER]), PD, UNITR, 'reject', 'reject'),  # Factory.scala:179,
    ('own input holds two token names', sp(own_assets={(P, TN): 1, (P, TN2): 1}), PD, UNITR, 'reject', 'reject'),  # Factory.scala:184-186,
    ('burn quantity -2', sp(mint=C.mint_value(P, TN, -2)), PD, UNITR, 'reject', 'reject'),  # Factory.scala:189-190,
    ('burn of another token name', sp(mint=C.mint_value(P, TN2, -1)), PD, UNITR, 'reject', 'reject'),  # Factory.scala:189-190,
    ('no mint at all', sp(mint=None), PD, UNITR, 'reject', 'reject'),  # Factory.scala:189-190,
    ('mint +1 instead of burn', sp(mint=C.mint_value(P, TN, 1)), PD, UNITR, 'reject', 'reject'),  # Factory.scala:189-190,
    ('own input holds no factory token', sp(own_assets={}), PD, UNITR, 'reject', 'reject'),  # Factory.scala:182-183,
    ('own input holds only a foreign token', sp(own_assets={(Q, TN): 1}), PD, UNITR, 'reject', 'reject'),  # Factory.scala:182-183,
    ('own input also holds another policy', sp(own_assets={(P, TN): 1, (Q, TN2): 4}), PD, UNITR, 'accept', 'accept'),  # Factory.scala:182-186,
    ('own input quantity 5 unchecked', sp(own_assets={(P, TN): 5}), PD, UNITR, 'accept', 'accept'),  # Factory.scala:184,
    ('second input holds another factory token', sp(extra_inputs=[sin(TXID1, 5, value({(P, TN2): 1}))]), PD, UNITR, 'accept', 'accept'),  # Factory.scala:182-186,
    ('burn of held token plus another token', sp(mint=C.Map(((C.b(P), C.Map(((C.b(TN), C.i(-1)), (C.b(TN2), C.i(-1)))),),))), PD, UNITR, 'accept', 'accept'),  # Factory.scala:189-190,
    ('spend datum wrong constructor', sp(datum=BAD_PD), BAD_PD, UNITR, 'reject', 'reject'),  # Factory.scala:173,
    ('spend datum absent', sp(datum=None), None, UNITR, 'reject', 'reject'),  # Factory.scala:173,
    ('27-byte creator key', sp(signers=[bytes.fromhex('27' * 27)], datum=C.Constr(0, (C.b(TAGB), C.b(bytes.fromhex('27' * 27))))), SHORT_PD, UNITR, 'reject', 'reject'),  # Factory.scala:23,
    ('spent ref names no input', sp(spent_ref=(TXID0, 9)), PD, UNITR, 'reject', 'reject'),  # Factory.scala:182,
    ('create: valid product', cr(), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:88-127,
    ('create: seed not spent', cr(inputs=[OTHER_IN]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:96,
    ('create: seed among several inputs', cr(inputs=[OTHER_IN, SEED_IN]), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:96,
    ('create: wrong token name', cr(mint=C.mint_value(P, TN, 1), outputs=[product_out(name=TN)]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:106,
    ('create: mint quantity 2', cr(mint=C.mint_value(P, EXP, 2), outputs=[product_out(qty=2)]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:107,
    ('create: two names minted', cr(mint=C.Map(((C.b(P), C.Map(((C.b(EXP), C.i(1)), (C.b(TN2), C.i(1)))),),))), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:103-105,
    ('create: nothing minted under the policy', cr(mint=C.mint_value(Q, EXP, 1)), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:102,
    ('create: foreign-policy mint alongside', cr(mint=C.Map(((C.b(P), C.Map(((C.b(EXP), C.i(1)),))), (C.b(Q), C.Map(((C.b(TN2), C.i(7)),)))))), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:102,
    ('create: no product output', cr(outputs=[]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:116,
    ('create: product output at another script', cr(outputs=[product_out(script=OTHER_H)]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:113,
    ('create: product output at a key address', cr(outputs=[product_out(addr=C.ledger_address(CREATOR))]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:113,
    ('create: product output holds token twice over', cr(outputs=[product_out(qty=2)]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:114,
    ('create: datum tag mismatch', cr(outputs=[product_out(tag=b'other')]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:124,
    ('create: datum creator does not sign', cr(signers=[STRANGER]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:125,
    ('create: datum creator among several signers', cr(signers=[STRANGER, CREATOR]), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:125,
    ('create: product datum hash-only', cr(outputs=[product_out(datum=C.Constr(1, (C.b(bytes(32)),)))]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:126,
    ('create: product output without datum', cr(outputs=[product_out(datum=C.Constr(0, ()))]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:126,
    ('create: product datum wrong constructor', cr(outputs=[product_out(datum=C.Constr(2, (BAD_PD,)))]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:123,
    ('create: first matching output is bad', cr(outputs=[product_out(tag=b'other'), product_out()]), None, CREATE_R, 'reject', 'reject'),  # Factory.scala:111-125,
    ('create: first matching output is good', cr(outputs=[product_out(), product_out(tag=b'other')]), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:111-125,
    ('create: unrelated outputs before the product', cr(outputs=[C.tx_out(CREATOR, 1_000_000), product_out(name=TN2, qty=1, tag=TAGB), product_out()]), None, CREATE_R, 'accept', 'accept'),  # Factory.scala:111-116,
    ('create: redeemer seed is not an output reference', cr(redeemer=C.Constr(0, (C.b(TAGB), C.i(5)))), None, BAD_SEED_R, 'reject', 'reject'),  # Factory.scala:34,
    ('destroy: burn one token', ds(), None, DESTROY_R, 'accept', 'accept'),  # Factory.scala:145-155,
    ('destroy: burn quantity -2', ds(mint=C.mint_value(P, TN, -2)), None, DESTROY_R, 'reject', 'reject'),  # Factory.scala:154,
    ('destroy: mint +1', ds(mint=C.mint_value(P, TN, 1)), None, DESTROY_R, 'reject', 'reject'),  # Factory.scala:154,
    ('destroy: two names burned', ds(mint=C.Map(((C.b(P), C.Map(((C.b(TN), C.i(-1)), (C.b(TN2), C.i(-1)))),),))), None, DESTROY_R, 'reject', 'reject'),  # Factory.scala:151-153,
    ('destroy: nothing minted under the policy', ds(mint=C.mint_value(Q, TN, -1)), None, DESTROY_R, 'reject', 'reject'),  # Factory.scala:150,
    ('destroy: foreign-policy mint alongside', ds(mint=C.Map(((C.b(P), C.Map(((C.b(TN), C.i(-1)),))), (C.b(Q), C.Map(((C.b(TN2), C.i(3)),)))))), None, DESTROY_R, 'accept', 'accept'),  # Factory.scala:150,
    ('mint: unknown redeemer constructor', ds(redeemer=OTHER_R), None, OTHER_R, 'reject', 'reject'),  # Factory.scala:33-35,
    ('rewarding purpose', C.script_context(C.tx_info(tx_id=TXID0), UNITR, C.rewarding_script_info()), None, UNITR, 'reject', 'reject'),  # Factory.scala:50-51,
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
