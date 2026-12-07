# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-020-cardano-foundation-template-factory-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/fullstack/scalus/Factory.scala
#   fetched blob sha: 9d64adee0f21166d5258eaf2f3e846fa3fee650d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Factory.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Factory.scala:21-25 KIND case class ProductDatum(tag: ByteString, creator: PubKeyHash) derives FromData (Constr tag 0 arity 2)
#   redeemer: none (validateSpend reads no redeemer, Factory.scala:172-191; the Destroy rows feed FactoryAction.Destroy = Constr 1 [] from Factory.scala:33-35)
# WIRE-DATUM: Constr(tags=0;arity=2)|none @ Factory.scala:21-25
# WIRE-REDEEMER: Constr(tags=0|1;arity=0) @ Factory.scala:33-35
#   row 1: Factory.scala:21-25
#   row 2: Factory.scala:179
#   row 3: Factory.scala:184-186
#   row 4: Factory.scala:189-190
#   row 5: Factory.scala:189-190
#   row 6: Factory.scala:189-190
#   row 7: Factory.scala:182-183
#   row 8: Factory.scala:182-186
#   row 9: Factory.scala:184
#   row 10: Factory.scala:189-190
#   row 11: Factory.scala:179
#   row 12: Factory.scala:189
#   row 13: Factory.scala:189-190
#   row 14: Factory.scala:182-186
#   row 15: Factory.scala:149-154
#   row 16: Factory.scala:154
#   row 17: Factory.scala:150
#   row 18: Factory.scala:189-190
#!/usr/bin/env python3
"""Battery CU-020 factory (Wave 3a open-world re-expression, PARTIAL).

Oracle: pinned original Factory.scala @ cbc86fc5, which exports three
pure checks and no entry point: validateCreate (:88-127) and
validateDestroy (:145-155) for minting, validateSpend (:172-191) for the
product UTxO. The artifact is the spending leg: `factoryPolicyId` (:174)
arrives as the PolicyId PARAMETER `FactoryPolicy` through the --params
sidecar. Spend rows carry validateSpend's verdict: the datum creator must
sign (:179), the own input holds exactly one name under the factory
policy (:182-186, quantity unchecked), and quantityOf(policy, name) of
the mint is -1 (:189-190).

The minting rows run the same inputs through validateDestroy under a
minting-purpose ScriptContext (redeemer Destroy = Constr 1 []): the
original accepts a single -1 entry of its own policy (:149-154) while
this spending script rejects every minting purpose; those rows are
DISCLOSED differences (orig accept, artifact reject).
"""
import json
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
UNIT = "CU-020-cardano-foundation-template-factory-scal"
TAG = "cu020"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

P = bytes.fromhex("ab" * 28)
OTHER_P = bytes.fromhex("ac" * 28)
TN = b"prod1"
TN2 = b"prod2"
CREATOR = bytes.fromhex("cc" * 28)
STRANGER = bytes.fromhex("99" * 28)
H = bytes.fromhex("dd" * 28)
TAGB = b"t"
TXID0 = bytes.fromhex("70" * 32)
TXID1 = bytes.fromhex("71" * 32)
UNIT_DATA = C.Constr(0, ())
DESTROY = C.Constr(1, ())

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu020.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"FactoryPolicy": P.hex()}, _f)


def value(entries, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_cs = {}
    for (cs, tn), q in entries.items():
        by_cs.setdefault(cs, []).append((tn, q))
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by_cs[cs])))))
    return C.Map(tuple(pairs))


def script_input(txid, idx, h, valmap):
    addr = C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))
    txout = C.Constr(0, (addr, valmap, C.Constr(0, ()), C.Constr(1, ())))
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout))


def datum(tag=TAGB, creator=CREATOR):
    return C.Constr(0, (C.b(tag), C.b(creator)))


def mint_of(*entries):
    """entries: (policy, name, qty); grouped by policy."""
    by = {}
    for pol, name, q in entries:
        by.setdefault(pol, []).append((name, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in sorted(by.items())))


def ctx(signers, inputs, mint, dat, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers),
                     mint=mint if mint is not None else C.empty_map())
    si = purpose if purpose is not None else C.spending_script_info(TXID0, 0, dat)
    return C.script_context(info, redeemer, si)


OWN1 = script_input(TXID0, 0, H, value({(P, TN): 1}))
MINT1 = mint_of((P, TN, -1))
MINTING = C.minting_script_info(P)

cases = [
    ("creator signs, one pair, burn -1", ctx([CREATOR], [OWN1], MINT1, datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:21-25 ProductDatum decodes, :172-191 all three checks hold
    ("stranger signs", ctx([STRANGER], [OWN1], MINT1, datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:179 isSignedBy(creator) fails
    ("own input holds two names under the policy", ctx([CREATOR], [script_input(TXID0, 0, H, value({(P, TN): 1, (P, TN2): 1}))], MINT1, datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:184-186 toList is not a single pair
    ("burn qty -2", ctx([CREATOR], [OWN1], mint_of((P, TN, -2)), datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:189-190 quantityOf = -2
    ("burn of another name", ctx([CREATOR], [OWN1], mint_of((P, TN2, -1)), datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:189-190 quantityOf(held name) = 0
    ("no mint at all", ctx([CREATOR], [OWN1], None, datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:189-190 quantityOf = 0
    ("own input holds no factory token", ctx([CREATOR], [script_input(TXID0, 0, H, value({}))], None, datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:182-183 getOrFail(NoFactoryToken)
    ("other input first, own input second", ctx([CREATOR], [script_input(TXID1, 5, H, value({(P, TN2): 1})), OWN1], MINT1, datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:182-186 only the own input is read
    ("input quantity 5 (unchecked), burn -1", ctx([CREATOR], [script_input(TXID0, 0, H, value({(P, TN): 5}))], MINT1, datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:184 quantity ignored
    ("mint +1 instead of burn", ctx([CREATOR], [OWN1], mint_of((P, TN, 1)), datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:189-190 quantityOf = +1
    ("signers stranger then creator", ctx([STRANGER, CREATOR], [OWN1], MINT1, datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:179 isSignedBy is membership
    ("burn -1 plus extra mint of another policy", ctx([CREATOR], [OWN1], mint_of((P, TN, -1), (OTHER_P, b"x", 5)), datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:189 quantityOf reads only (policy, name)
    ("burn -1 of own name under another policy only", ctx([CREATOR], [OWN1], mint_of((OTHER_P, TN, -1)), datum()), datum(), UNIT_DATA, "reject", "reject"),  # Factory.scala:189-190 quantityOf(factory policy, name) = 0
    ("own input also holds an unrelated policy", ctx([CREATOR], [script_input(TXID0, 0, H, value({(P, TN): 1, (OTHER_P, TN2): 3}))], MINT1, datum()), datum(), UNIT_DATA, "accept", "accept"),  # Factory.scala:182-186 only the factory policy entry is read
    ("minting purpose Destroy burn -1 (validateDestroy)", ctx([CREATOR], [OWN1], MINT1, None, redeemer=DESTROY, purpose=MINTING), None, DESTROY, "accept", "reject"),  # Factory.scala:149-154 validateDestroy accepts one -1 entry; spending script rejects the minting purpose
    ("minting purpose Destroy burn -2", ctx([CREATOR], [OWN1], mint_of((P, TN, -2)), None, redeemer=DESTROY, purpose=MINTING), None, DESTROY, "reject", "reject"),  # Factory.scala:154 quantity must be -1
    ("minting purpose Destroy, nothing minted", ctx([CREATOR], [OWN1], None, None, redeemer=DESTROY, purpose=MINTING), None, DESTROY, "reject", "reject"),  # Factory.scala:150 getOrFail(NoTokensMinted)
    ("creator signs, one pair, burn -1 (redeemer Destroy fed)", ctx([CREATOR], [OWN1], MINT1, datum(), redeemer=DESTROY), datum(), DESTROY, "accept", "accept"),  # Factory.scala:189-190 spend reads no redeemer
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
