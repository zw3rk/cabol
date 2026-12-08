# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-094-mesh-marketplace):
#   unit: CU-094-mesh-marketplace
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak
#   fetched blob sha: 04880bed815dff3e53d36eaa410110b4c3d10ad9 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over owner: Address and fee_percentage_basis_point: Int
# (marketplace.ak:23). The battery instantiates OWNER = key address 0xc0*28
# and fee 250 basis points; `:- param(owner, data)` and
# `:- param(fee_basis_points, integer)` are bound from the sidecar in
# declaration order (SUB-PARAM-1; deployment configuration, never source
# literals) (CU-094-mesh-marketplace.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 2:
# own_out_ref/3 + tx_input/3 own input, count_all single-script-input,
# sum_all output sums at a full Address, un_constr_fields seller read).
# WIRE SHAPE (verified row-by-row against the fetched original marketplace.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<MarketplaceDatum> @ marketplace.ak:25 (Some carries
#   MarketplaceDatum = Constr 0 [seller Address, price, policy, tokenName],
#   marketplace.ak:9-16; None = no datum);
#   redeemer: MarketplaceRedeemer @ marketplace.ak:26 = Buy Constr 0 [] |
#   Close Constr 1 [] (marketplace.ak:18-21); one row feeds the malformed
#   unknown constructor Constr 2
# WIRE-DATUM: Constr(tags=0;arity=4) @ marketplace.ak:9-16 | none @ marketplace.ak:25 | Constr:0:2 (row 26 malformed datum arity 2) @ marketplace.ak:9-16
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ marketplace.ak:18-21 | Constr(tags=2;arity=0) (malformed unknown constructor) @ marketplace.ak:31
#   row 1: marketplace.ak:32-52 (Buy: sole script input, seller paid price + input lovelace, owner paid the fee: both ACCEPT)
#   row 2: marketplace.ak:41-45 (proceeds split over two seller outputs summing exactly: both ACCEPT)
#   row 3: marketplace.ak:41-50 (overpaying seller and owner with tokens attached: both ACCEPT)
#   row 4: marketplace.ak:49 (fee rounds down: 10001 * 250 / 10000 = 250: both ACCEPT)
#   row 5: marketplace.ak:49 (fee one below the rounded-down amount: both REJECT)
#   row 6: marketplace.ak:35-39 (another script's input in the same transaction: both ACCEPT)
#   row 7: marketplace.ak:35-39 (an input at the same script credential with a different stake part is another address: both ACCEPT)
#   row 8: marketplace.ak:33 (own input is not the first input: both ACCEPT)
#   row 9: marketplace.ak:41-50 (price 0: only the input lovelace is owed, no fee: both ACCEPT)
#   row 10: marketplace.ak:41-50 (seller is the owner: one output satisfies both sums: both ACCEPT)
#   row 11: marketplace.ak:41-50 (seller is the owner and the output is one short of both: both REJECT)
#   row 12: marketplace.ak:35-39 (two inputs at the script address: both REJECT)
#   row 13: marketplace.ak:41-45 (seller paid one lovelace short: both REJECT)
#   row 14: marketplace.ak:41-45 (proceeds sent to the seller key with a stake part do not count: both REJECT)
#   row 15: marketplace.ak:46-50 (owner paid one lovelace short of the fee: both REJECT)
#   row 16: marketplace.ak:46-50 (no fee output: both REJECT)
#   row 17: marketplace.ak:41-50 (no outputs: both REJECT)
#   row 18: marketplace.ak:33 (the spent reference is not among the inputs: both REJECT)
#   row 19: marketplace.ak:53-56 (Close: the seller key signed: both ACCEPT)
#   row 20: marketplace.ak:53-56 (Close with extra signatories and outputs ignored: both ACCEPT)
#   row 21: marketplace.ak:54 (Close where the seller address has a stake part: the payment key is the signer, both ACCEPT)
#   row 22: marketplace.ak:55 (Close without the seller signature: both REJECT)
#   row 23: marketplace.ak:55 (Close signed by another key: both REJECT)
#   row 24: marketplace.ak:54 (Close with a script-credential seller: address_pub_key is None, both REJECT)
#   row 25: marketplace.ak:30 (no datum on the spent input: expect Some fails, both REJECT)
#   row 26: marketplace.ak:9-16 (the datum has two fields instead of four: both REJECT)
#   row 27: marketplace.ak:9-16 (the datum price is bytes: both REJECT)
#   row 28: marketplace.ak:9-16 (the datum policy is an integer: both REJECT)
#   row 29: marketplace.ak:9-16 (the seller address has a malformed stake option: both REJECT)
#   row 30: marketplace.ak:18-21 (a redeemer with an unknown constructor: both REJECT)
#   row 31: marketplace.ak:60-62 (a minting purpose reaches else fail: both REJECT)
#!/usr/bin/env python3
"""Battery CU-094 Mesh marketplace (FAITHFUL on the pinned source).

Oracle: pinned marketplace.ak @ bb18f613 (validator marketplace(owner,
fee_percentage_basis_point), spend handler :24-58, else fail :60-62).
vodka_inputs/vodka_value/vodka_address/vodka_extra_signatories are not
vendored in the pinned snapshot; rows use only their unambiguous meaning
(address-equality input filter, summed output lovelace, key credential,
membership in the signatories).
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
UNIT = "CU-094-mesh-marketplace"
TAG = "cu094"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

OWNER_H = bytes.fromhex("c0" * 28)
SELLER_H = bytes.fromhex("5e" * 28)
OTHER_H = bytes.fromhex("0d" * 28)
SCRIPT_H = bytes.fromhex("94" * 28)
OWN_TX = bytes.fromhex("0a" * 32)
OTH_TX = bytes.fromhex("0b" * 32)


def addr(h, script=False, stake=None):
    return C.Constr(0, (C.Constr(1 if script else 0, (C.b(h),)), C.nothing() if stake is None else stake))


# Some(Inline(vkey)) stake reference
STAKE_A = C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("77" * 28)),)),)),))
SELLER = addr(SELLER_H)
OWNER = addr(OWNER_H)
SCRIPT = addr(SCRIPT_H, script=True)
SCRIPT_STAKED = addr(SCRIPT_H, script=True, stake=STAKE_A)


def val(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def out(a, lovelace, assets=()):
    return C.Constr(0, (a, val(lovelace, assets), C.Constr(0, ()), C.nothing()))


def inp(txid, idx, a, lovelace):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out(a, lovelace)))


def datum(seller=None, price=10_000_000, policy=b"pol", name=b"tok"):
    return C.Constr(0, (SELLER if seller is None else seller, C.i(price) if isinstance(price, int) else price,
                        C.b(policy) if isinstance(policy, bytes) else policy, C.b(name)))


BUY, CLOSE = C.Constr(0, ()), C.Constr(1, ())
OWN_IN = inp(OWN_TX, 0, SCRIPT, 5_000_000)


def ctx(red, d, inputs=None, outputs=None, sigs=(), nodatum=False, ref=(OWN_TX, 0)):
    info = C.tx_info(inputs=[OWN_IN] if inputs is None else inputs, outputs=[] if outputs is None else outputs,
                     signatories=list(sigs), tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, red, C.spending_script_info(ref[0], ref[1], None if nodatum else d))


rows = []


def R(cite, desc, name, data, dt, rd, v):
    rows.append((cite, desc, name, data, dt, rd, v))


D = datum()
PAY = [out(SELLER, 15_000_000), out(OWNER, 250_000)]
R("marketplace.ak:32-52", "Buy: sole script input, seller paid price + input lovelace, owner paid the fee: both ACCEPT",
  "buy accept", ctx(BUY, D, outputs=PAY), D, BUY, "accept")
R("marketplace.ak:41-45", "proceeds split over two seller outputs summing exactly: both ACCEPT",
  "buy split proceeds", ctx(BUY, D, outputs=[out(SELLER, 7_000_000), out(SELLER, 8_000_000), out(OWNER, 250_000)]), D, BUY, "accept")
R("marketplace.ak:41-50", "overpaying seller and owner with tokens attached: both ACCEPT",
  "buy overpay", ctx(BUY, D, outputs=[out(SELLER, 20_000_000, [(OTHER_H, b"t", 3)]), out(OWNER, 900_000)]), D, BUY, "accept")
D_ODD = datum(price=10_001)
R("marketplace.ak:49", "fee rounds down: 10001 * 250 / 10000 = 250: both ACCEPT",
  "buy fee floor", ctx(BUY, D_ODD, outputs=[out(SELLER, 5_010_001), out(OWNER, 250)]), D_ODD, BUY, "accept")
R("marketplace.ak:49", "fee one below the rounded-down amount: both REJECT",
  "buy fee floor short", ctx(BUY, D_ODD, outputs=[out(SELLER, 5_010_001), out(OWNER, 249)]), D_ODD, BUY, "reject")
R("marketplace.ak:35-39", "another script's input in the same transaction: both ACCEPT",
  "buy foreign input", ctx(BUY, D, inputs=[OWN_IN, inp(OTH_TX, 2, addr(OTHER_H, script=True), 9_000_000)], outputs=PAY), D, BUY, "accept")
R("marketplace.ak:35-39", "an input at the same script credential with a different stake part is another address: both ACCEPT",
  "buy staked sibling", ctx(BUY, D, inputs=[inp(OTH_TX, 2, SCRIPT_STAKED, 9_000_000), OWN_IN], outputs=PAY), D, BUY, "accept")
R("marketplace.ak:33", "own input is not the first input: both ACCEPT",
  "buy own input second", ctx(BUY, D, inputs=[inp(OTH_TX, 2, addr(OTHER_H), 9_000_000), OWN_IN], outputs=PAY), D, BUY, "accept")
R("marketplace.ak:41-50", "price 0: only the input lovelace is owed, no fee: both ACCEPT",
  "buy price zero", ctx(BUY, datum(price=0), outputs=[out(SELLER, 5_000_000)]), datum(price=0), BUY, "accept")
D_SELF = datum(seller=OWNER)
R("marketplace.ak:41-50", "seller is the owner: one output satisfies both sums: both ACCEPT",
  "buy seller is owner", ctx(BUY, D_SELF, outputs=[out(OWNER, 15_000_000)]), D_SELF, BUY, "accept")
R("marketplace.ak:41-50", "seller is the owner and the output is one short of both: both REJECT",
  "buy seller is owner short", ctx(BUY, D_SELF, outputs=[out(OWNER, 14_999_999)]), D_SELF, BUY, "reject")
R("marketplace.ak:35-39", "two inputs at the script address: both REJECT",
  "buy two script inputs", ctx(BUY, D, inputs=[OWN_IN, inp(OTH_TX, 2, SCRIPT, 3_000_000)], outputs=PAY), D, BUY, "reject")
R("marketplace.ak:41-45", "seller paid one lovelace short: both REJECT",
  "buy seller short", ctx(BUY, D, outputs=[out(SELLER, 14_999_999), out(OWNER, 250_000)]), D, BUY, "reject")
R("marketplace.ak:41-45", "proceeds sent to the seller key with a stake part do not count: both REJECT",
  "buy seller other stake", ctx(BUY, D, outputs=[out(addr(SELLER_H, stake=STAKE_A), 15_000_000), out(OWNER, 250_000)]), D, BUY, "reject")
R("marketplace.ak:46-50", "owner paid one lovelace short of the fee: both REJECT",
  "buy owner short", ctx(BUY, D, outputs=[out(SELLER, 15_000_000), out(OWNER, 249_999)]), D, BUY, "reject")
R("marketplace.ak:46-50", "no fee output: both REJECT",
  "buy no fee", ctx(BUY, D, outputs=[out(SELLER, 15_000_000)]), D, BUY, "reject")
R("marketplace.ak:41-50", "no outputs: both REJECT",
  "buy no outputs", ctx(BUY, D, outputs=[]), D, BUY, "reject")
R("marketplace.ak:33", "the spent reference is not among the inputs: both REJECT",
  "buy own input absent", ctx(BUY, D, outputs=PAY, ref=(OWN_TX, 9)), D, BUY, "reject")
R("marketplace.ak:53-56", "Close: the seller key signed: both ACCEPT",
  "close accept", ctx(CLOSE, D, sigs=(SELLER_H,)), D, CLOSE, "accept")
R("marketplace.ak:53-56", "Close with extra signatories and outputs ignored: both ACCEPT",
  "close extra signers", ctx(CLOSE, D, sigs=(OTHER_H, SELLER_H), outputs=PAY), D, CLOSE, "accept")
D_ST = datum(seller=addr(SELLER_H, stake=STAKE_A))
R("marketplace.ak:54", "Close where the seller address has a stake part: the payment key is the signer, both ACCEPT",
  "close staked seller", ctx(CLOSE, D_ST, sigs=(SELLER_H,)), D_ST, CLOSE, "accept")
R("marketplace.ak:55", "Close without the seller signature: both REJECT",
  "close unsigned", ctx(CLOSE, D, sigs=()), D, CLOSE, "reject")
R("marketplace.ak:55", "Close signed by another key: both REJECT",
  "close other signer", ctx(CLOSE, D, sigs=(OTHER_H,)), D, CLOSE, "reject")
D_SCR = datum(seller=addr(SELLER_H, script=True))
R("marketplace.ak:54", "Close with a script-credential seller: address_pub_key is None, both REJECT",
  "close script seller", ctx(CLOSE, D_SCR, sigs=(SELLER_H,)), D_SCR, CLOSE, "reject")
R("marketplace.ak:30", "no datum on the spent input: expect Some fails, both REJECT",
  "no datum", ctx(BUY, D, outputs=PAY, nodatum=True), None, BUY, "reject")
D_BAD = C.Constr(0, (SELLER, C.i(1)))
R("marketplace.ak:9-16", "the datum has two fields instead of four: both REJECT",
  "datum arity", ctx(BUY, D_BAD, outputs=PAY), D_BAD, BUY, "reject")
D_BAD2 = C.Constr(0, (SELLER, C.b(b"price"), C.b(b"p"), C.b(b"t")))
R("marketplace.ak:9-16", "the datum price is bytes: both REJECT",
  "datum price bytes", ctx(CLOSE, D_BAD2, sigs=(SELLER_H,)), D_BAD2, CLOSE, "reject")
D_BAD3 = C.Constr(0, (SELLER, C.i(5), C.i(1), C.b(b"t")))
R("marketplace.ak:9-16", "the datum policy is an integer: both REJECT",
  "datum policy int", ctx(CLOSE, D_BAD3, sigs=(SELLER_H,)), D_BAD3, CLOSE, "reject")
D_BAD4 = C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(SELLER_H),)), C.Constr(3, ()))), C.i(5), C.b(b"p"), C.b(b"t")))
R("marketplace.ak:9-16", "the seller address has a malformed stake option: both REJECT",
  "datum seller malformed", ctx(CLOSE, D_BAD4, sigs=(SELLER_H,)), D_BAD4, CLOSE, "reject")
R("marketplace.ak:18-21", "a redeemer with an unknown constructor: both REJECT",
  "unknown redeemer", ctx(C.Constr(2, ()), D, sigs=(SELLER_H,)), D, C.Constr(2, ()), "reject")
R("marketplace.ak:60-62", "a minting purpose reaches else fail: both REJECT",
  "minting purpose", C.script_context(C.tx_info(tx_id=OWN_TX), BUY, C.minting_script_info(SCRIPT_H)), None, BUY, "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
