# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-019-cardano-foundation-template-factory-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/onchain/aiken/validators/factory.ak
#   fetched blob sha: df695f60db644438db1db771f07793ca84576904 (origin: github; bytes fetched at the pinned commit)
#   source sha256: da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# factory.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (source ignores _datum_opt: Option<FactoryDatum>, factory.ak:23)
#   redeemer: factory.ak:17-19 KIND data FactoryRedeemer = CreateProduct { product_policy_id: ByteArray, product_id: ByteArray } (Constr 0, arity 2)
# WIRE-DATUM: Constr(tags=0;arity=1)|none @ factory.ak:23
# WIRE-REDEEMER: Constr(tags=0;arity=1|2)|int @ factory.ak:17-19
#   row 1: factory.ak:62
#   row 2: factory.ak:57-60
#   row 3: factory.ak:57-59
#   row 4: factory.ak:23
#   row 5: factory.ak:62
#   row 6: factory.ak:32
#   row 7: factory.ak:46-49
#   row 8: factory.ak:49
#   row 9: factory.ak:49
#   row 10: factory.ak:62
#   row 11: factory.ak:62
#   row 12: factory.ak:37-42
#   row 13: factory.ak:37-42
#   row 14: factory.ak:41
#   row 15: factory.ak:37-42
#   row 16: factory.ak:34-37
#   row 17: factory.ak:37-42
#   row 18: factory.ak:32
#   row 19: factory.ak:46
#   row 20: factory.ak:44-46
#   row 21: factory.ak:48
#   row 22: factory.ak:49
#   row 23: factory.ak:54
#   row 24: factory.ak:54
#   row 25: factory.ak:55
#   row 26: factory.ak:60
#   row 27: factory.ak:60
#   row 28: factory.ak:51-52
#   row 29: factory.ak:52
#   row 30: factory.ak:52
#   row 31: factory.ak:52
#   row 32: factory.ak:51-52
#   row 33: factory.ak:51-52
#   row 34: factory.ak:30
#   row 35: factory.ak:30
#   row 36: factory.ak:17-19
#   row 37: factory.ak:65-67
#   row 38: factory.ak:65-67
#!/usr/bin/env python3
"""Battery CU-019 factory spending (Wave 3a open-world re-expression).

Oracle: pinned original factory.ak @ cbc86fc5 (the cocktail helpers are
read from sidan-lab/vodka 0.1.23 and the Value helpers from aiken-lang
stdlib v3.1.0, the dependencies pinned by the template's aiken.toml):
validator factory(owner, factory_marker_policy) (:21) applied per
deployment; spend ignores _datum_opt (:23), casts the redeemer to
CreateProduct { product_policy_id, product_id } (:17-19, :30), locates
the spent input by output reference (:32), requires the spent value to
hold exactly the marker NFT besides Ada (has_nft_strict, :37-42), exactly
one output at the spent address carrying the marker (:46-49), exactly the
product token minted with quantity one (only_minted_token, :51-52), an
inline FactoryDatum on the continuing output listing the product policy
(:54-60) and the owner signing (:62). else(_) fails (:65-67).

Instance under test: owner = 0x07*28 and factory_marker_policy = 0x05*28,
delivered through the --params deployment sidecar generated here at
runtime. The artifact decodes the spent input and every output as shaped
records (value as a nested map), so every row carries the original's
verdict (no disclosed differences).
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
UNIT = "CU-019-cardano-foundation-template-factory-aike"
TAG = "cu019"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = bytes([0x07]) * 28
STRANGER = bytes([0x99]) * 28
MARKER = bytes([0x05]) * 28
OTHER_MARKER = bytes([0x06]) * 28
PRODUCT = bytes([0x44]) * 28
OTHER_PRODUCT = bytes([0x45]) * 28
PID = b"prod-1"
OTHER_PID = b"prod-2"
NAME = b"FACTORY_MARKER"
SCRIPT = bytes([0x19]) * 28
ELSEWHERE_SCRIPT = bytes([0x1a]) * 28
TXID = bytes.fromhex("19" * 32)
OTHER_TXID = bytes.fromhex("1b" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu019.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Owner": OWNER.hex(), "MarkerPolicy": MARKER.hex()}, _f)


def script_address(h=SCRIPT):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def value(lovelace, *assets):
    """assets: (policy, ((name, qty), ...)) groups after the ADA entry."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def out(address, val, datum=NO_DATUM):
    return C.Constr(0, (address, val, datum, C.nothing()))


def fdatum(products):
    """FactoryDatum { products } = Constr 0 [List [B ..]]."""
    return C.Constr(0, (C.List(tuple(C.b(p) for p in products)),))


def red(pp=PRODUCT, pid=PID):
    """CreateProduct { product_policy_id, product_id }."""
    return C.Constr(0, (C.b(pp), C.b(pid)))


def tx_in_out(tx_id, index, o):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), o))


MARKER_VALUE = value(5_000_000, (MARKER, ((NAME, 1),)))
CONT = out(script_address(), value(5_000_000, (MARKER, ((NAME, 1),))),
           inline(fdatum([PRODUCT])))
OWN_IN = tx_in_out(TXID, 0, out(script_address(), MARKER_VALUE))
MINT_OK = C.mint_value(PRODUCT, PID, 1)


def ctx(signers=(OWNER,), inputs=None, outputs=None, mint=MINT_OK, redeemer=None,
        datum=None, purpose=None):
    info = C.tx_info(inputs=[OWN_IN] if inputs is None else inputs,
                     outputs=[CONT] if outputs is None else outputs,
                     mint=mint, signatories=list(signers))
    r = red() if redeemer is None else redeemer
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, r, si)


def row_ctx(**kw):
    return ctx(**kw)


def with_input(v):
    return [tx_in_out(TXID, 0, out(script_address(), v))]


def cont_with(products=(PRODUCT,), v=None, datum=None, addr=None):
    v = value(5_000_000, (MARKER, ((NAME, 1),))) if v is None else v
    d = inline(fdatum(products)) if datum is None else datum
    return out(script_address() if addr is None else addr, v, d)


MINT_TWO = C.mint_value(PRODUCT, PID, 2)
MINT_EXTRA = C.Map(((C.b(PRODUCT), C.Map(((C.b(PID), C.i(1)),))),
                    (C.b(OTHER_PRODUCT), C.Map(((C.b(OTHER_PID), C.i(1)),)))))
MINT_SAME_POLICY_EXTRA = C.Map(((C.b(PRODUCT), C.Map(((C.b(PID), C.i(1)),
                                                      (C.b(OTHER_PID), C.i(1))))),))
FDATUM_DEF = fdatum([PRODUCT])
OTHER_INPUT = tx_in_out(OTHER_TXID, 3, out(script_address(ELSEWHERE_SCRIPT),
                                           value(3_000_000)))
BYSTANDER = out(C.ledger_address(STRANGER), value(2_000_000))
RED_SHORT = C.Constr(0, (C.b(PRODUCT),))
RED_INT = C.i(7)
MINT_PURPOSE = C.minting_script_info(bytes([6]) * 28)

cases = [
    ("owner signs, marker carried over, product minted, policy listed", ctx(), None, red(), "accept", "accept"),  # factory.ak:62 all legs hold
    ("products list holds other policies first and last", ctx(outputs=[cont_with([OTHER_PRODUCT, PRODUCT, OTHER_PRODUCT])]), None, red(), "accept", "accept"),  # factory.ak:57-60 list.has needs no ordering
    ("products list carries a duplicate entry", ctx(outputs=[cont_with([PRODUCT, PRODUCT])]), None, red(), "accept", "accept"),  # factory.ak:57-59 no de-dup enforced
    ("spent output carries a FactoryDatum, ignored", ctx(datum=FDATUM_DEF), FDATUM_DEF, red(), "accept", "accept"),  # factory.ak:23 _datum_opt ignored
    ("signers list holds the owner among others", ctx(signers=(STRANGER, OWNER)), None, red(), "accept", "accept"),  # factory.ak:62 key_signed membership
    ("unrelated input listed before the factory input", ctx(inputs=[OTHER_INPUT, OWN_IN]), None, red(), "accept", "accept"),  # factory.ak:32 find_input by output reference
    ("unrelated bystander output beside the continuing output", ctx(outputs=[BYSTANDER, CONT]), None, red(), "accept", "accept"),  # factory.ak:46-49 only marker outputs at the address count
    ("script-address output without the marker beside the continuing one", ctx(outputs=[out(script_address(), value(2_000_000)), CONT]), None, red(), "accept", "accept"),  # factory.ak:49 outputs_with filters on the marker
    ("continuing output holds extra lovelace and a foreign token", ctx(outputs=[cont_with(v=value(9_000_000, (MARKER, ((NAME, 1),)), (OTHER_MARKER, ((b"x", 4),))))]), None, red(), "accept", "accept"),  # factory.ak:49 only the marker quantity is tested on outputs
    ("owner does not sign", ctx(signers=()), None, red(), "reject", "reject"),  # factory.ak:62 key_signed fails
    ("a stranger signs instead of the owner", ctx(signers=(STRANGER,)), None, red(), "reject", "reject"),  # factory.ak:62 key_signed fails
    ("spent input holds no marker", ctx(inputs=with_input(value(5_000_000))), None, red(), "reject", "reject"),  # factory.ak:37-42 has_nft_strict fails
    ("spent input holds a marker of another policy", ctx(inputs=with_input(value(5_000_000, (OTHER_MARKER, ((NAME, 1),))))), None, red(), "reject", "reject"),  # factory.ak:37-42 policy mismatch
    ("spent input holds the marker policy under another name", ctx(inputs=with_input(value(5_000_000, (MARKER, ((b"OTHER", 1),))))), None, red(), "reject", "reject"),  # factory.ak:41 asset name mismatch
    ("spent input holds the marker with quantity two", ctx(inputs=with_input(value(5_000_000, (MARKER, ((NAME, 2),))))), None, red(), "reject", "reject"),  # factory.ak:37-42 strict NFT quantity one
    ("spent input holds the marker plus a foreign token", ctx(inputs=with_input(value(5_000_000, (MARKER, ((NAME, 1),)), (OTHER_MARKER, ((b"x", 1),))))), None, red(), "reject", "reject"),  # factory.ak:34-37 strict rejects extra assets
    ("spent input holds the marker plus a second name of its policy", ctx(inputs=with_input(value(5_000_000, (MARKER, ((NAME, 1), (b"OTHER", 1)))))), None, red(), "reject", "reject"),  # factory.ak:37-42 strict rejects a second name
    ("spent input missing from the inputs", ctx(inputs=[OTHER_INPUT]), None, red(), "reject", "reject"),  # factory.ak:32 expect Some(own_input)
    ("no continuing output at all", ctx(outputs=[BYSTANDER]), None, red(), "reject", "reject"),  # factory.ak:46 expect [continuing_output]
    ("marker forked over two script outputs", ctx(outputs=[CONT, cont_with()]), None, red(), "reject", "reject"),  # factory.ak:44-46 exactly one marker output
    ("marker moved to another script address", ctx(outputs=[cont_with(addr=script_address(ELSEWHERE_SCRIPT))]), None, red(), "reject", "reject"),  # factory.ak:48 outputs_at the spent address
    ("marker output at the address with quantity two", ctx(outputs=[cont_with(v=value(5_000_000, (MARKER, ((NAME, 2),))))]), None, red(), "reject", "reject"),  # factory.ak:49 outputs_with needs quantity one
    ("continuing output without datum", ctx(outputs=[cont_with(datum=NO_DATUM)]), None, red(), "reject", "reject"),  # factory.ak:54 expect InlineDatum
    ("continuing output with a datum hash only", ctx(outputs=[cont_with(datum=C.Constr(1, (C.b(bytes(32)),)))]), None, red(), "reject", "reject"),  # factory.ak:54 expect InlineDatum
    ("continuing inline datum is not a FactoryDatum", ctx(outputs=[cont_with(datum=inline(C.i(5)))]), None, red(), "reject", "reject"),  # factory.ak:55 expect FactoryDatum { products }
    ("product policy missing from the products list", ctx(outputs=[cont_with([OTHER_PRODUCT])]), None, red(), "reject", "reject"),  # factory.ak:60 list.has fails
    ("products list is empty", ctx(outputs=[cont_with([])]), None, red(), "reject", "reject"),  # factory.ak:60 list.has fails
    ("nothing minted", ctx(mint=C.empty_map()), None, red(), "reject", "reject"),  # factory.ak:51-52 only_minted_token fails
    ("product minted with quantity two", ctx(mint=MINT_TWO), None, red(), "reject", "reject"),  # factory.ak:52 quantity must be one
    ("another product token minted", ctx(mint=C.mint_value(OTHER_PRODUCT, PID, 1)), None, red(), "reject", "reject"),  # factory.ak:52 policy mismatch
    ("product policy minted under another name", ctx(mint=C.mint_value(PRODUCT, OTHER_PID, 1)), None, red(), "reject", "reject"),  # factory.ak:52 asset name mismatch
    ("product token plus a second policy minted", ctx(mint=MINT_EXTRA), None, red(), "reject", "reject"),  # factory.ak:51-52 only_minted_token flattens the whole mint
    ("product token plus a second name of the policy minted", ctx(mint=MINT_SAME_POLICY_EXTRA), None, red(), "reject", "reject"),  # factory.ak:51-52 exactly one entry
    ("redeemer names a product that is not minted", ctx(redeemer=red(OTHER_PRODUCT, PID)), None, red(OTHER_PRODUCT, PID), "reject", "reject"),  # factory.ak:30,52 redeemer drives the mint check
    ("redeemer is an integer", ctx(redeemer=RED_INT), None, RED_INT, "reject", "reject"),  # factory.ak:30 redeemer cast fails
    ("redeemer record is one field short", ctx(redeemer=RED_SHORT), None, RED_SHORT, "reject", "reject"),  # factory.ak:17-19 CreateProduct has two fields
    ("minting purpose", ctx(purpose=MINT_PURPOSE), None, red(), "reject", "reject"),  # factory.ak:65-67 else(_) fail
    ("rewarding purpose", ctx(purpose=C.rewarding_script_info()), None, red(), "reject", "reject"),  # factory.ak:65-67 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
