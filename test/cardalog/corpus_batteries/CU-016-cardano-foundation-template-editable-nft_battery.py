# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-016-cardano-foundation-template-editable-nft):
#   unit: CU-016-cardano-foundation-template-editable-nft
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : editable-nft/fullstack/scalus/EditableNftValidator.scala
#   fetched blob sha: 1bc02c7cd3b543ff68eda24bd6d461d41f57a1fc (origin: github; bytes fetched at the pinned commit)
#   source sha256: bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over the one-shot seed: TxOutRef
# (EditableNftValidator.scala DataParameterizedValidator). The battery
# instantiates the pinned seed SEED_TXID:0. `:- param(seed, data)` is bound
# from this sidecar (SUB-PARAM-1; deployment configuration, never source
# literals).
# (CU-016-cardano-foundation-template-editable-nft.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: seed binding,
# out_script_hash/2, own_script_hash/3, ref-NFT input selection, datum
# dispatch).
# WIRE SHAPE (verified row-by-row against the fetched original EditableNftValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: case class ReferenceNftDatum(tokenId, data, isSealed) = Constr 0 [bytes, bytes, Constr 0/1 []] (EditableNftValidator.scala:15-18)
#   mint redeemer: Mint(seedIndex, refNftOutIndex) Constr 0 [int, int] | Burn Constr 1 [] (EditableNftValidator.scala:33-36)
#   spend redeemer: Spend(userNftInputIndex, refNftOutputIndex) Constr 0 [int, int] | Burn(userNftInputIndex) Constr 1 [int] (EditableNftValidator.scala:39-42)
# WIRE-DATUM: Constr(tags=0;arity=3) | none @ EditableNftValidator.scala:15-18
# WIRE-REDEEMER: Constr(tags=0;arity=2) | Constr(tags=1;arity=0) | Constr(tags=1;arity=1) @ EditableNftValidator.scala:33-42
#   row 1: EditableNftValidator.scala mint (paired mint with bound seed, preserved ref NFT: both ACCEPT)
#   row 2: EditableNftValidator.scala mint (wrong seed index: both REJECT)
#   row 3: EditableNftValidator.scala mint (ref output at key credential: both REJECT)
#   row 4: EditableNftValidator.scala mint (wrong ref mint quantity: both REJECT)
#   row 5: EditableNftValidator.scala mint Burn (positive mint under Burn: both REJECT)
#   row 6: EditableNftValidator.scala mint Burn (empty mint: both ACCEPT)
#   row 7: EditableNftValidator.scala spend Spend (unsealed data edit by owner: both ACCEPT)
#   row 8: EditableNftValidator.scala spend Spend (sealed identical datum: both ACCEPT)
#   row 9: EditableNftValidator.scala spend Spend (sealed datum changed: both REJECT)
#   row 10: EditableNftValidator.scala spend Spend (unsealed tokenId changed: both REJECT)
#   row 11: EditableNftValidator.scala spend Spend (user token missing: both REJECT)
#   row 12: EditableNftValidator.scala spend Spend (continuation leaves script address: both REJECT)
#   row 13: EditableNftValidator.scala spend Burn (both names burned: both ACCEPT)
#   row 14: EditableNftValidator.scala spend Burn (user name minted: both REJECT)
#   row 15: EditableNftValidator.scala spend (absent datum: both REJECT)
#   row 16: EditableNftValidator.scala spend (a spending validator handles no rewarding purpose: both REJECT)
#   row 17: EditableNftValidator.scala:126-127,144 (own input holds no reference NFT, the NFT comes from another input; continuation at the own input address: both ACCEPT)
#   row 18: EditableNftValidator.scala:127,144 (continuation at the key address of the NFT holder, not the own input address: both REJECT)
#!/usr/bin/env python3
"""Battery CU-016 editable NFT (FAITHFUL: mint, spend and burn legs exact).

Oracle: pinned EditableNftValidator.scala @ cbc86fc5d. The mint leg binds
the parameterised seed, preserves the reference NFT at the script address
and mints the paired names; the Burn redeemer rejects any positive mint.
The spend leg reads the datum, derives the policy as the spending
script's own hash, selects the reference NFT input uniquely, and enforces
the continuation (sealed datums byte-identical, unsealed keep the
tokenId); the spend Burn leg burns both names.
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
UNIT = "CU-016-cardano-foundation-template-editable-nft"
TAG = "cu016"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-016-cardano-foundation-template-editable-nft.params.json")

TOKENID = b"token-1"
DATA = b"hello"
SEED_TX = bytes.fromhex("aa" * 32)
POLICY_M = bytes.fromhex("11" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("bb" * 32)
REF_LABEL = bytes.fromhex("000643b0")
USER_LABEL = bytes.fromhex("000de140")
REF_NAME = REF_LABEL + TOKENID
USER_NAME = USER_LABEL + TOKENID


def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def datum(tokenid=TOKENID, data=DATA, sealed=False):
    return C.Constr(0, (C.b(tokenid), C.b(data),
                        C.Constr(1 if sealed else 0, ())))


def mint_redeemer(seed_idx=0, ref_idx=0):
    return C.Constr(0, (C.i(seed_idx), C.i(ref_idx)))


def spend_redeemer(user_idx=1, ref_idx=0):
    return C.Constr(0, (C.i(user_idx), C.i(ref_idx)))


def value(assets):
    pairs = []
    by_pol = {}
    for pol, tok, qty in assets:
        by_pol.setdefault(pol, []).append((tok, qty))
    for pol, toks in by_pol.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(addr, assets, datum=None, lovelace=2_000_000):
    ada = [(b"", b"", lovelace)]
    return C.Constr(0, (addr, value(ada + assets),
                        C.Constr(0, ()) if datum is None else C.Constr(2, (datum,)),
                        C.nothing()))


def txin(tx_id, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx_id, idx), out))


MINT_INFO = C.minting_script_info(POLICY_M)


def mint_ctx(inputs, outputs, mint, redeemer):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), mint=mint,
                     tx_id=TXID)
    return C.script_context(info, redeemer, MINT_INFO)


def spend_ctx(inputs, outputs, signers, redeemer, datum, mint=None):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     signatories=list(signers), tx_id=TXID,
                     mint=C.Map(()) if mint is None else mint)
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


BURN_BOTH = C.Map(((C.b(SCRIPT_H), C.Map(((C.b(REF_NAME), C.i(-1)), (C.b(USER_NAME), C.i(-1))))),))
BURN_USER_PLUS = C.Map(((C.b(SCRIPT_H), C.Map(((C.b(REF_NAME), C.i(-1)), (C.b(USER_NAME), C.i(1))))),))
SEED_OUT = txout(C.ledger_address(bytes(28)), [], None)
SEED_IN = txin(SEED_TX, 0, SEED_OUT)
REF_OUT_M = txout(script_addr(POLICY_M), [(POLICY_M, REF_NAME, 1)], datum())
MINT_BOTH = C.Map(((C.b(POLICY_M), C.Map(((C.b(REF_NAME), C.i(1)), (C.b(USER_NAME), C.i(1))))),))
REF_IN = txin(TXID, 0, txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], datum()))
USER_IN = txin(TXID, 1, txout(C.ledger_address(bytes(28)), [(SCRIPT_H, USER_NAME, 1)], None))
NEW_DATUM = datum(TOKENID, b"world")
REF_OUT_S = txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], NEW_DATUM)
SEALED = datum(TOKENID, DATA, sealed=True)
REF_OUT_SEALED = txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], SEALED)


cases = [
    ("mint pair with bound seed", mint_ctx([SEED_IN], [REF_OUT_M], MINT_BOTH, mint_redeemer()), datum(), mint_redeemer(), "accept", "accept"),
    ("mint wrong seed index", mint_ctx([SEED_IN], [REF_OUT_M], MINT_BOTH, mint_redeemer(1, 0)), datum(), mint_redeemer(1, 0), "reject", "reject"),
    ("mint ref output at key credential", mint_ctx([SEED_IN], [txout(C.ledger_address(bytes(28)), [(POLICY_M, REF_NAME, 1)], datum())], MINT_BOTH, mint_redeemer()), datum(), mint_redeemer(), "reject", "reject"),
    ("mint wrong ref quantity", mint_ctx([SEED_IN], [REF_OUT_M], C.Map(((C.b(POLICY_M), C.Map(((C.b(REF_NAME), C.i(2)), (C.b(USER_NAME), C.i(1))))),)), mint_redeemer()), datum(), mint_redeemer(), "reject", "reject"),
    ("mint burn with positive mint", mint_ctx([SEED_IN], [], MINT_BOTH, C.Constr(1, ())), datum(), C.Constr(1, ()), "reject", "reject"),
    ("mint burn empty mint", mint_ctx([SEED_IN], [], C.Map(()), C.Constr(1, ())), datum(), C.Constr(1, ()), "accept", "accept"),
    ("spend unsealed edit", spend_ctx([REF_IN, USER_IN], [REF_OUT_S], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "accept", "accept"),
    ("spend sealed identical", spend_ctx([txin(TXID, 0, txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], SEALED)), USER_IN], [REF_OUT_SEALED], [], spend_redeemer(), SEALED), SEALED, spend_redeemer(), "accept", "accept"),
    ("spend sealed changed", spend_ctx([txin(TXID, 0, txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], SEALED)), USER_IN], [REF_OUT_S], [], spend_redeemer(), SEALED), SEALED, spend_redeemer(), "reject", "reject"),
    ("spend unsealed tokenId changed", spend_ctx([REF_IN, USER_IN], [txout(script_addr(SCRIPT_H), [(SCRIPT_H, REF_NAME, 1)], datum(b"other", b"world"))], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "reject", "reject"),
    ("spend user token missing", spend_ctx([REF_IN], [REF_OUT_S], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "reject", "reject"),
    ("spend continuation leaves script", spend_ctx([REF_IN, USER_IN], [txout(C.ledger_address(bytes(28)), [(SCRIPT_H, REF_NAME, 1)], NEW_DATUM)], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "reject", "reject"),
    ("spend burn both names", spend_ctx([REF_IN, USER_IN], [], [], C.Constr(1, (C.i(1),)), datum(), mint=BURN_BOTH), datum(), C.Constr(1, (C.i(1),)), "accept", "accept"),
    ("spend burn user minted", spend_ctx([REF_IN, USER_IN], [], [], C.Constr(1, (C.i(1),)), datum(), mint=BURN_USER_PLUS), datum(), C.Constr(1, (C.i(1),)), "reject", "reject"),
    ("spend datum absent", spend_ctx([REF_IN, USER_IN], [REF_OUT_S], [], spend_redeemer(), None), None, spend_redeemer(), "reject", "reject"),
    ("spend own input without ref NFT, NFT from another input, continuation at own address", spend_ctx([txin(TXID, 0, txout(script_addr(SCRIPT_H), [], datum())), USER_IN, txin(TXID, 2, txout(C.ledger_address(bytes(28)), [(SCRIPT_H, REF_NAME, 1)], None))], [REF_OUT_S], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "accept", "accept"),
    ("spend continuation at the NFT holder key address, not the own address", spend_ctx([txin(TXID, 0, txout(script_addr(SCRIPT_H), [], datum())), USER_IN, txin(TXID, 2, txout(C.ledger_address(bytes(28)), [(SCRIPT_H, REF_NAME, 1)], None))], [txout(C.ledger_address(bytes(28)), [(SCRIPT_H, REF_NAME, 1)], NEW_DATUM)], [], spend_redeemer(), datum()), datum(), spend_redeemer(), "reject", "reject"),
    ("rewarding purpose", C.script_context(C.tx_info(tx_id=TXID), spend_redeemer(), C.rewarding_script_info()), datum(), spend_redeemer(), "reject", "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
