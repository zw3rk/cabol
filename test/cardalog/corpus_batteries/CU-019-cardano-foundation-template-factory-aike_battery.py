# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-019-cardano-foundation-template-factory-aike):
#   unit: CU-019-cardano-foundation-template-factory-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/onchain/aiken/validators/factory.ak
#   fetched blob sha: df695f60db644438db1db771f07793ca84576904 (origin: github; bytes fetched at the pinned commit)
#   source sha256: da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over owner: VerificationKeyHash and factory_marker_policy:
# PolicyId (factory.ak:21). `:- param(owner, pkh)` and
# `:- param(marker_policy, bytes)` are bound from this sidecar in
# declaration order (SUB-PARAM-1; deployment configuration, never source
# literals).
# (CU-019-cardano-foundation-template-factory-aike.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_out_ref/tx_input
# spent-input lookup, out_value_data + map_entry marker checks, counted
# continuing output, tx_mint flat-mint check, inline FactoryDatum decode).
# WIRE SHAPE (verified row-by-row against the fetched original factory.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<FactoryDatum>, ignored by the source (_datum_opt, factory.ak:23); FactoryDatum{products} = Constr 0 [list of bytes] (factory.ak:54-55)
#   redeemer: CreateProduct(product_policy_id, product_id) = Constr 0 [bytes, bytes] (factory.ak:17-19)
#   accept rule: marker input + one marker continuing output + mint qty-1 + datum update + owner signs (factory.ak:32-62)
# WIRE-DATUM: Constr(tags=0;arity=1) @ factory.ak:54-55 | none @ factory.ak:23
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ factory.ak:17-19 | Constr(tags=1;arity=0) @ factory.ak:17-19 | Constr(tags=0;arity=1) @ factory.ak:30
#   row 1: factory.ak:32-62 (owner-signed CreateProduct with every leg satisfied: both ACCEPT)
#   row 2: factory.ak:62 (owner is one of several extra signatories: both ACCEPT)
#   row 3: factory.ak:62 (no extra signatory: both REJECT)
#   row 4: factory.ak:62 (owner missing from signatories: both REJECT)
#   row 5: factory.ak:23 (spent datum ignored, datum-less spend: both ACCEPT)
#   row 6: factory.ak:37-42 (look-alike input without the marker: both REJECT)
#   row 7: factory.ak:37-42 (has_nft_strict needs quantity one: both REJECT)
#   row 8: factory.ak:37-42 (strict marker check: extra policy rejects: both REJECT)
#   row 9: factory.ak:37-42 (strict marker check: extra asset name rejects: both REJECT)
#   row 10: factory.ak:37-42 (marker under the wrong policy: both REJECT)
#   row 11: factory.ak:32 (find_input finds nothing: both REJECT)
#   row 12: factory.ak:32 (find_input locates the spent input among several: both ACCEPT)
#   row 13: factory.ak:46-49 (marker not carried over: both REJECT)
#   row 14: factory.ak:46-49 (marker forked into two byte-identical outputs: both REJECT)
#   row 15: factory.ak:46-49 (outputs_at drops the foreign-address output: both REJECT)
#   row 16: factory.ak:46-49 (outputs_at ignores outputs elsewhere: both ACCEPT)
#   row 17: factory.ak:46-49 (outputs_with ignores outputs without the marker: both ACCEPT)
#   row 18: factory.ak:46-49 (marker quantity must be exactly one: both REJECT)
#   row 19: factory.ak:46-49 (outputs_with only tests the marker quantity: both ACCEPT)
#   row 20: factory.ak:51-52 (product token not minted: both REJECT)
#   row 21: factory.ak:51-52 (only_minted_token needs quantity one: both REJECT)
#   row 22: factory.ak:51-52 (quantity -1: both REJECT)
#   row 23: factory.ak:51-52 (wrong product_id: both REJECT)
#   row 24: factory.ak:51-52 (wrong product policy: both REJECT)
#   row 25: factory.ak:51-52 (only_minted_token flattens the whole mint: both REJECT)
#   row 26: factory.ak:60 (list.has fails: both REJECT)
#   row 27: factory.ak:60 (empty list: both REJECT)
#   row 28: factory.ak:57-60 (no ordering check: both ACCEPT)
#   row 29: factory.ak:57-60 (no de-dup check: both ACCEPT)
#   row 30: factory.ak:54 (expect InlineDatum fails: both REJECT)
#   row 31: factory.ak:54 (no inline datum: both REJECT)
#   row 32: factory.ak:55 (expect FactoryDatum fails: both REJECT)
#   row 33: factory.ak:17-19 (redeemer tag 1 has no arm: both REJECT)
#   row 34: factory.ak:30 (CreateProduct needs two fields: both REJECT)
#   row 35: factory.ak:65-67 (else(_) fail: both REJECT)
"""Battery CU-019-cardano-foundation-template-factory-aike (open-world
CardaLog artifact, every source leg restated).

Oracle: pinned factory/onchain/aiken/validators/factory.ak @ cbc86fc5.
CreateProduct (factory.ak:32-62) authorizes a product when the spent input
holds only the marker, exactly one output at the factory address carries
the marker, exactly the product token is minted once, the continuing
inline FactoryDatum lists the product policy, and the owner signs; any
other purpose fails (factory.ak:65-67).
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
UNIT = "CU-019-cardano-foundation-template-factory-aike"
TAG = "cu019"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

OWNER = bytes.fromhex("22" * 28)
OTHER = bytes.fromhex("99" * 28)
MP = bytes.fromhex("11" * 28)
PP = bytes.fromhex("55" * 28)
OTHER_POLICY = bytes.fromhex("33" * 28)
FM = b"FACTORY_MARKER"
PN = b"product-1"
TXID = bytes.fromhex("aa" * 32)
FACT_HASH = bytes.fromhex("77" * 28)


def addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


SELF_ADDR = addr(FACT_HASH)
OTHER_ADDR = C.ledger_address(OWNER)


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(a, lovelace, assets, datum):
    return C.Constr(0, (a, value(lovelace, assets), datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def inline_products(products):
    return C.Constr(2, (C.Constr(0, (C.List(tuple(C.b(p) for p in products)),)),))


DATUM = C.Constr(0, (C.List(()),))  # spent FactoryDatum{products=[]}
CREATE = C.Constr(0, (C.b(PP), C.b(PN)))
OTHER_TAG = C.Constr(1, ())
ONE_FIELD = C.Constr(0, (C.b(PP),))
INLINE = inline_products([PP])
CONT = txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], INLINE)
OTHER_IN = txin(bytes.fromhex("bb" * 32), 3, txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], C.Constr(0, ())))
MINT = C.minting_script_info(bytes([5]) * 28)
MINT_TWO = C.Map((
    (C.b(PP), C.Map(((C.b(PN), C.i(1)),))),
    (C.b(OTHER_POLICY), C.Map(((C.b(b"extra"), C.i(1)),))),
))


def ctx(signers=(OWNER,), own_assets=((MP, FM, 1),), outputs=None, mint="default",
        spent_ref=(TXID, 0), spent_datum="default", extra_inputs=(),
        redeemer=CREATE, purpose=None):
    own_in = txin(TXID, 0, txout(SELF_ADDR, 2_000_000, list(own_assets), C.Constr(2, (DATUM,))))
    info = C.tx_info(
        inputs=[own_in] + list(extra_inputs),
        outputs=[CONT] if outputs is None else list(outputs),
        mint=C.mint_value(PP, PN, 1) if mint == "default" else mint,
        signatories=list(signers), tx_id=TXID)
    d = DATUM if spent_datum == "default" else spent_datum
    si = purpose if purpose is not None else C.spending_script_info(spent_ref[0], spent_ref[1], d)
    return C.script_context(info, redeemer, si)


cases = [
    ('owner-signed full authorization', ctx(), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:32-62,
    ('owner signs among other signers', ctx(signers=[OTHER, OWNER]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:62,
    ('nobody signs', ctx(signers=[]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:62,
    ('only a stranger signs', ctx(signers=[OTHER]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:62,
    ('spent datum absent', ctx(spent_datum=None), None, CREATE, 'accept', 'accept'),  # factory.ak:23,
    ('spent input lacks marker', ctx(own_assets=[]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:37-42,
    ('spent input marker quantity 2', ctx(own_assets=[(MP, FM, 2)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:37-42,
    ('spent input also holds a foreign token', ctx(own_assets=[(MP, FM, 1), (OTHER_POLICY, b'X', 1)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:37-42,
    ('spent input also holds a second name under the marker policy', ctx(own_assets=[(MP, FM, 1), (MP, b'other', 1)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:37-42,
    ('spent input holds marker of another policy', ctx(own_assets=[(OTHER_POLICY, FM, 1)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:37-42,
    ('spent ref names no input', ctx(spent_ref=(TXID, 9)), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:32,
    ('other inputs alongside the spent one', ctx(extra_inputs=[OTHER_IN]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:32,
    ('no continuing output', ctx(outputs=[]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:46-49,
    ('two identical continuing outputs', ctx(outputs=[CONT, CONT]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:46-49,
    ('marker leaves to another address', ctx(outputs=[txout(OTHER_ADDR, 2_000_000, [(MP, FM, 1)], INLINE)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:46-49,
    ('foreign-address marker output besides the continuing one', ctx(outputs=[CONT, txout(OTHER_ADDR, 2_000_000, [(MP, FM, 1)], INLINE)]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:46-49,
    ('marker-free output at the factory address besides the continuing one', ctx(outputs=[CONT, txout(SELF_ADDR, 1_000_000, [], C.Constr(0, ()))]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:46-49,
    ('continuing output marker quantity 2', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 2)], INLINE)]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:46-49,
    ('continuing output carries extra tokens', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1), (OTHER_POLICY, b'X', 3)], INLINE)]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:46-49,
    ('no mint', ctx(mint=None), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('mint quantity 2', ctx(mint=C.mint_value(PP, PN, 2)), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('burn instead of mint', ctx(mint=C.mint_value(PP, PN, -1)), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('mint wrong asset name', ctx(mint=C.mint_value(PP, b'other', 1)), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('mint wrong policy', ctx(mint=C.mint_value(OTHER_POLICY, PN, 1)), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('mint product plus a second token', ctx(mint=MINT_TWO), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:51-52,
    ('datum lacks the product policy', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], inline_products([OTHER_POLICY]))]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:60,
    ('empty products list', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], inline_products([]))]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:60,
    ('product appended after older entries', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], inline_products([OTHER_POLICY, PP]))]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:57-60,
    ('duplicate product entries', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], inline_products([PP, PP]))]), DATUM, CREATE, 'accept', 'accept'),  # factory.ak:57-60,
    ('continuing datum is hash-only', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], C.Constr(1, (C.b(bytes(32)),)))]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:54,
    ('continuing output has no datum', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], C.Constr(0, ()))]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:54,
    ('continuing datum wrong constructor', ctx(outputs=[txout(SELF_ADDR, 2_000_000, [(MP, FM, 1)], C.Constr(2, (C.Constr(1, (C.List((C.b(PP),)),)),)))]), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:55,
    ('wrong redeemer constructor', ctx(redeemer=OTHER_TAG), DATUM, OTHER_TAG, 'reject', 'reject'),  # factory.ak:17-19,
    ('redeemer with one field', ctx(redeemer=ONE_FIELD), DATUM, ONE_FIELD, 'reject', 'reject'),  # factory.ak:30,
    ('minting purpose', ctx(purpose=MINT), DATUM, CREATE, 'reject', 'reject'),  # factory.ak:65-67,
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
