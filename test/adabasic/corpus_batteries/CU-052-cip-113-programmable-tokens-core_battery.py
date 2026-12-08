# PROVENANCE (lane 99 r24, mechanically checked):
#   unit: CU-052-cip-113-programmable-tokens-core
#   original: cardano-foundation/cip113-programmable-tokens @ 9db7e0629a1509cc9d41d069f0ef0ed251601173 : validators/issuance_mint.ak
#   fetched blob sha: 7d3297e80bc0375355d5dc7a1de0354501316bc2 (origin: github)
#   source sha256: eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b
# ENCODER (original type definitions fixing tag/arity/field order):
# datum: none (minting policy reads no datum; the redeemer is matched at issuance_mint.ak:39)
# redeemer: issuance_mint.ak:87-126 KIND Constr 0 RefInput index | Constr 1 OutputIndex index
# WIRE-DATUM: none @ issuance_mint.ak:39
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1)|int @ issuance_mint.ak:87-126
#   row 1: issuance_mint.ak:87-126
#   row 2: issuance_mint.ak:45-51
#   row 3: issuance_mint.ak:194-197
#   row 4: issuance_mint.ak:157-176
#   row 5: issuance_mint.ak:222-265
#   row 6: issuance_mint.ak:138-140
#!/usr/bin/env python3
"""Battery CU-052 CIP-113 issuance mint (FAITHFUL).

Oracle: pinned validators/issuance_mint.ak @ 9db7e062. Withdrawal proof,
both registry-proof modes, every node-check leg, every custody leg, the
coordination UTxO, both delegate paths and their traps, and the wrong
redeemer and purpose. Trap rows reject even where custody alone would pass.

The four parameters are bound from the sidecar in declaration order:
programmableLogicBase = Script(ab*28), registryNodeCs = c1*28,
mintingLogicCred = Script(ee*28), paramsPolicy = c2*28.

denominators count honored rows only: acc=24/24 rej=76/76 disclosed=0 rows=100.
"""
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B

EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-052-cip-113-programmable-tokens-core"
TAG = "cu052"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(W, "_build", "adabasic-corpus", UNIT)
SIDECAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), UNIT + ".params.json")
os.makedirs(ART, exist_ok=True)

OWNP = bytes.fromhex("0f" * 28)
RNCS = bytes.fromhex("c1" * 28)
PP = bytes.fromhex("c2" * 28)
PLBH = bytes.fromhex("ab" * 28)
MLH = bytes.fromhex("ee" * 28)
TRH = bytes.fromhex("31" * 28)
TPH = bytes.fromhex("32" * 28)
UNH = bytes.fromhex("34" * 28)
UPH = bytes.fromhex("35" * 28)
NXT = bytes.fromhex("ff" * 28)
PARAMS_TN = bytes.fromhex("50726f746f636f6c506172616d73")
TN = bytes.fromhex("abcd")
BEN = bytes.fromhex("bb" * 28)
DH = bytes.fromhex("dd" * 32)
SH = bytes.fromhex("aa" * 28)
OTHER = bytes.fromhex("22" * 32)
OWN = bytes.fromhex("11" * 32)
R0 = bytes.fromhex("81" * 32)
R1 = bytes.fromhex("82" * 32)
R2 = bytes.fromhex("83" * 32)


def hx(text):
    return bytes.fromhex(text)


def scr(h):
    return C.Constr(1, (C.b(h),))


def key(h):
    return C.Constr(0, (C.b(h),))


def value_of(entries, lov=None):
    by = {}
    if lov is not None:
        by[b""] = [(b"", lov)]
    for (cs, tn), qty in entries.items():
        by.setdefault(cs, []).append((tn, qty))
    pairs = []
    for cs in sorted(by):
        inner = tuple((C.b(tn), C.i(qty)) for tn, qty in sorted(by[cs]))
        pairs.append((C.b(cs), C.Map(inner)))
    return C.Map(tuple(pairs))


STAKE_INLINE = C.Constr(0, (C.Constr(0, (key(hx("99" * 28)),)),))
STAKE_PTR = C.Constr(0, (C.Constr(1, (C.i(1), C.i(2), C.i(3))),))
STAKE_NONE = C.Constr(1, ())
NOREF = C.Constr(1, ())
SOMEREF = C.Constr(0, (C.b(hx("77" * 28)),))
NODATUM = C.Constr(0, ())
HASH_DATUM = C.Constr(1, (C.b(DH),))


def addr(pay, stake=STAKE_NONE):
    return C.Constr(0, (pay, stake))


def plb_addr(stake=STAKE_INLINE, script=True):
    return addr(scr(PLBH) if script else key(PLBH), stake)


def plain_addr(h=BEN, stake=STAKE_NONE):
    return addr(key(h), stake)


def script_addr(h=SH):
    return addr(scr(h), STAKE_NONE)


def mkout(address, extra=None, datum=NODATUM, refscript=NOREF, lov=2000000):
    return C.Constr(0, (address, value_of(extra or {}, lov=lov), datum, refscript))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def inline(datum):
    return C.Constr(2, (datum,))


def node_dat(key_b=OWNP, nxt=NXT, c2=None, c4=None, key_int=False, nxt_int=False, state_int=False, six=False):
    fields = [
        C.i(7) if key_int else C.b(key_b),
        C.i(7) if nxt_int else C.b(nxt),
        scr(MLH),
        c2 if c2 is not None else scr(TRH),
        scr(TPH),
        c4 if c4 is not None else key(b""),
    ]
    if not six:
        fields.append(C.i(0) if state_int else C.b(b""))
    return C.Constr(0, tuple(fields))


NODE_DATUM = node_dat()
COORD_FIELDS = [C.b(RNCS), scr(PLBH), scr(TRH), scr(TPH), scr(UNH), scr(UPH), C.i(1000)]
COORD_DATUM = C.Constr(0, tuple(COORD_FIELDS))
MINTED = {(OWNP, TN): 5}


def node_out(extra=None, datum=None):
    if extra is None:
        extra = {(RNCS, OWNP): 1}
    if datum is None:
        datum = inline(NODE_DATUM)
    return mkout(script_addr(), extra, datum=datum)


def coord_out(extra=None, datum=None, fields=None):
    if datum is None:
        inner = COORD_DATUM if fields is None else C.Constr(0, tuple(fields))
        datum = inline(inner)
    if extra is None:
        extra = {(PP, PARAMS_TN): 1}
    return mkout(script_addr(), extra, datum=datum)


NODE_OUT = node_out()
PLB_OUT = mkout(plb_addr(), MINTED)
ESC_OUT = mkout(plain_addr(), MINTED)
CLEAN = [PLB_OUT]
ESC = [PLB_OUT, ESC_OUT]
FEEIN = txin(OTHER, 1, mkout(plain_addr(), None, lov=9000000))
NODE_REF = txin(R0, 0, node_out())
COORD_REF = txin(R1, 0, coord_out())
BOTH = [NODE_REF, COORD_REF]
MINT_MAP = value_of(MINTED)
MINT_SI = C.minting_script_info(OWNP)
WD = C.Map(((scr(MLH), C.i(0)),))


def oi(i=0):
    return C.Constr(1, (C.i(i),))


def ri(i=0):
    return C.Constr(0, (C.i(i),))


def te(i):
    return C.Constr(0, (C.i(i),))


def tne(i):
    return C.Constr(1, (C.i(i),))


def transfer_rd(*proofs):
    return C.Constr(0, (C.i(0), C.List(proofs)))


def tp_rd(idx):
    return C.Constr(0, (C.i(0), C.i(idx), C.i(0)))


def wd_key(h, script=True):
    return C.Constr(2, (scr(h) if script else key(h),))


def rds(*pairs):
    return C.Map(tuple(pairs))


A_COVERS = rds((wd_key(TRH), transfer_rd(te(0))))
TP_COVERS = rds((wd_key(TPH), tp_rd(0)))
EMPTY = C.Map(())


def ctx(red, outputs, refs=(), wdrl=None, redeemers=None, purpose=None):
    info = C.tx_info(
        inputs=[FEEIN],
        reference_inputs=list(refs),
        outputs=list(outputs),
        mint=MINT_MAP,
        withdrawals=WD if wdrl is None else wdrl,
        redeemers=EMPTY if redeemers is None else redeemers,
        tx_id=hx("77" * 32),
    )
    return C.script_context(info, red, MINT_SI if purpose is None else purpose)


cases = [
    ("O01 OutputIndex: node at 0, PLB output holds the mint, withdrawal present", ctx(oi(0), [NODE_OUT, PLB_OUT]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:87-105
    ("O02 OutputIndex: no withdrawal at all", ctx(oi(0), [NODE_OUT, PLB_OUT], wdrl=EMPTY), None, oi(0), "reject", "reject"),  # issuance_mint.ak:45-51
    ("O03 OutputIndex: withdrawal keyed by another credential", ctx(oi(0), [NODE_OUT, PLB_OUT], wdrl=C.Map(((scr(hx("22" * 28)), C.i(0)),))), None, oi(0), "reject", "reject"),  # issuance_mint.ak:48-50
    ("O04 OutputIndex: minting-logic key credential not the Script parameter", ctx(oi(0), [NODE_OUT, PLB_OUT], wdrl=C.Map(((key(MLH), C.i(0)),))), None, oi(0), "reject", "reject"),  # issuance_mint.ak:49
    ("O05 OutputIndex: several withdrawals, the logic credential second", ctx(oi(0), [NODE_OUT, PLB_OUT], wdrl=C.Map(((key(hx("12" * 28)), C.i(0)), (scr(MLH), C.i(0))))), None, oi(0), "accept", "accept"),  # issuance_mint.ak:45-51
    ("O06 OutputIndex: index beyond the outputs", ctx(oi(5), [NODE_OUT, PLB_OUT]), None, oi(5), "reject", "reject"),  # issuance_mint.ak:101-102
    ("O07 OutputIndex: negative index", ctx(oi(-1), [NODE_OUT, PLB_OUT]), None, oi(-1), "reject", "reject"),  # issuance_mint.ak:101-102
    ("O08 OutputIndex: index names the PLB output, not the node", ctx(oi(1), [NODE_OUT, PLB_OUT]), None, oi(1), "reject", "reject"),  # issuance_mint.ak:103
    ("O09 OutputIndex: node NFT asset name is another policy id", ctx(oi(0), [node_out({(RNCS, hx("01" * 28)): 1}), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:194
    ("O10 OutputIndex: node NFT under another registry policy", ctx(oi(0), [node_out({(hx("c3" * 28), OWNP): 1}), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:194
    ("O11 OutputIndex: node NFT quantity 2", ctx(oi(0), [node_out({(RNCS, OWNP): 2}), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:194
    ("O12 OutputIndex: node holds a second token under the registry policy", ctx(oi(0), [node_out({(RNCS, OWNP): 1, (RNCS, hx("05")): 1}), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:194
    ("O13 OutputIndex: node holds a token of another policy as well", ctx(oi(0), [node_out({(RNCS, OWNP): 1, (hx("c4" * 28), hx("06")): 1}), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:194
    ("O14 OutputIndex: node datum key is another policy id", ctx(oi(0), [node_out(datum=inline(node_dat(key_b=hx("02" * 28)))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196-197
    ("O15 OutputIndex: node has no datum", ctx(oi(0), [node_out(datum=NODATUM), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:195
    ("O16 OutputIndex: node datum by hash", ctx(oi(0), [node_out(datum=HASH_DATUM), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:195
    ("O17 OutputIndex: node datum is not a RegistryNode", ctx(oi(0), [node_out(datum=inline(node_dat(c2=C.Constr(2, (C.b(TRH),))))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196
    ("O18 OutputIndex: node datum with only six fields", ctx(oi(0), [node_out(datum=inline(node_dat(six=True))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196
    ("O19 OutputIndex: node datum key is an integer", ctx(oi(0), [node_out(datum=inline(node_dat(key_int=True))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196-197
    ("O20 OutputIndex: burn only, no output holds the policy", ctx(oi(0), [NODE_OUT]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:162-175
    ("O21 OutputIndex: minted tokens at a key address", ctx(oi(0), [NODE_OUT, ESC_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:172
    ("O22 OutputIndex: escape on a later output after a clean PLB output", ctx(oi(0), [NODE_OUT, PLB_OUT, ESC_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:162-174
    ("O23 OutputIndex: identical escaping outputs are both counted", ctx(oi(0), [NODE_OUT, ESC_OUT, ESC_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:162-164
    ("O24 OutputIndex: PLB output without a stake credential", ctx(oi(0), [NODE_OUT, mkout(plb_addr(STAKE_NONE), MINTED)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:166
    ("O25 OutputIndex: PLB output with a pointer stake credential", ctx(oi(0), [NODE_OUT, mkout(plb_addr(STAKE_PTR), MINTED)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:166
    ("O26 OutputIndex: PLB output with a datum hash", ctx(oi(0), [NODE_OUT, mkout(plb_addr(), MINTED, datum=HASH_DATUM)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:170
    ("O27 OutputIndex: PLB output with an inline datum", ctx(oi(0), [NODE_OUT, mkout(plb_addr(), MINTED, datum=inline(C.Constr(0, ())))]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:170
    ("O28 OutputIndex: PLB output with a reference script", ctx(oi(0), [NODE_OUT, mkout(plb_addr(), MINTED, refscript=SOMEREF)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:170
    ("O29 OutputIndex: key-credential address with the PLB hash is not the PLB", ctx(oi(0), [NODE_OUT, mkout(plb_addr(script=False), MINTED)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:165
    ("O30 OutputIndex: key-address output with a pointer stake and no policy tokens", ctx(oi(0), [NODE_OUT, PLB_OUT, mkout(plain_addr(stake=STAKE_PTR), {(hx("c5" * 28), hx("07")): 3})]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:171-173
    ("O31 OutputIndex: key-address output with a datum hash and reference script, no policy tokens", ctx(oi(0), [NODE_OUT, PLB_OUT, mkout(plain_addr(), None, datum=HASH_DATUM, refscript=SOMEREF)]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:171-173
    ("O32 OutputIndex: PLB output with a Script stake credential", ctx(oi(0), [NODE_OUT, mkout(plb_addr(C.Constr(0, (C.Constr(0, (scr(hx("98" * 28)),)),))), MINTED)]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:166
    ("O33 OutputIndex: two PLB outputs, the second without a stake credential", ctx(oi(0), [NODE_OUT, PLB_OUT, mkout(plb_addr(STAKE_NONE), MINTED)]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:165-170
    ("O34 OutputIndex: delegate redeemers do not relax the output path", ctx(oi(0), [NODE_OUT, ESC_OUT], refs=[COORD_REF], redeemers=A_COVERS), None, oi(0), "reject", "reject"),  # issuance_mint.ak:88-105
    ("O35 OutputIndex: node datum next field is an integer", ctx(oi(0), [node_out(datum=inline(node_dat(nxt_int=True))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196
    ("O36 OutputIndex: node datum credential has an integer payload", ctx(oi(0), [node_out(datum=inline(node_dat(c4=C.Constr(0, (C.i(7),))))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196
    ("O37 OutputIndex: node datum global state is an integer", ctx(oi(0), [node_out(datum=inline(node_dat(state_int=True))), PLB_OUT]), None, oi(0), "reject", "reject"),  # issuance_mint.ak:196
    ("F01 RefInput: node at ref 0, no coordination UTxO, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF]), None, ri(0), "accept", "accept"),  # issuance_mint.ak:107-124
    ("F02 RefInput: no coordination UTxO, minted tokens at a key address", ctx(ri(0), ESC, refs=[NODE_REF]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:123
    ("F03 RefInput: no withdrawal", ctx(ri(0), CLEAN, refs=[NODE_REF], wdrl=EMPTY), None, ri(0), "reject", "reject"),  # issuance_mint.ak:45-51
    ("F04 RefInput: index beyond the reference inputs", ctx(ri(3), CLEAN, refs=[NODE_REF]), None, ri(3), "reject", "reject"),  # issuance_mint.ak:109-110
    ("F05 RefInput: node reference input at index 1", ctx(ri(1), CLEAN, refs=[txin(R2, 0, mkout(plain_addr())), NODE_REF]), None, ri(1), "accept", "accept"),  # issuance_mint.ak:109-112
    ("F06 RefInput: index 0 names a plain reference input, node at 1", ctx(ri(0), CLEAN, refs=[txin(R2, 0, mkout(plain_addr())), NODE_REF]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:110-112
    ("F07 RefInput: node NFT name is another policy id", ctx(ri(0), CLEAN, refs=[txin(R0, 0, node_out({(RNCS, hx("01" * 28)): 1}))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:194
    ("F08 RefInput: node datum key is another policy id", ctx(ri(0), CLEAN, refs=[txin(R0, 0, node_out(datum=inline(node_dat(key_b=hx("02" * 28)))))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:196-197
    ("F09 RefInput: node reference input has a datum hash", ctx(ri(0), CLEAN, refs=[txin(R0, 0, node_out(datum=HASH_DATUM))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:195
    ("F10 RefInput: negative index", ctx(ri(-1), CLEAN, refs=[NODE_REF]), None, ri(-1), "reject", "reject"),  # issuance_mint.ak:109-110
    ("D01 delegate (a): Withdraw(transfer) with TokenExists(0) covers an escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=A_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:247-253
    ("D02 delegate (a): proofs name another node index, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(1))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:343-350
    ("D03 delegate (a): proofs name another node index, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(1))))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:343-350
    ("D04 delegate (a): TokenDoesNotExist(0) is not TokenExists(0), escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(tne(0))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:348-349
    ("D05 delegate (a): TokenExists(0) among several proofs, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(tne(3), te(2), te(0))))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:349
    ("D06 delegate (a): empty proofs, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd()))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:349
    ("D07 delegate (a): empty proofs, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd()))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:349
    ("D08 delegate (a): the transfer validator is not invoked, escaping mint", ctx(ri(0), ESC, refs=BOTH), None, ri(0), "reject", "reject"),  # issuance_mint.ak:228-264
    ("D09 delegate (a): the redeemer sits under a key-credential Withdraw purpose", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH, script=False), transfer_rd(te(0))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:319-322
    ("D10 delegate (a): the redeemer sits under another credential", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(hx("36" * 28)), transfer_rd(te(0))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:319-326
    ("D11 delegate (a): the redeemer sits under a Spend purpose, not Withdraw", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((C.Constr(1, (C.Constr(0, (C.b(hx("84" * 32)), C.i(0))),)), transfer_rd(te(0))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:326
    ("D12 delegate (a): another entry first, then the covering Withdraw entry", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((C.Constr(0, (C.b(OWNP),)), C.i(0)), (wd_key(TRH), transfer_rd(te(0))))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:317-326
    ("D13 delegate (a): malformed proof in the transfer redeemer, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(C.Constr(2, (C.i(0),)))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D14 delegate (a): malformed proof after a matching one, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(0), C.Constr(2, (C.i(0),)))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D15 delegate (a): transfer redeemer without the proofs field, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), C.Constr(0, (C.i(0),))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D16 delegate (a): proofs field not a list, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), C.Constr(0, (C.i(0), C.i(5)))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D17 delegate (a): proof index not an integer, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), C.Constr(0, (C.i(0), C.List((C.Constr(0, (C.b(hx("aa")),)),))))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D18 delegate (a): transfer redeemer is not a Constr, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), C.i(5)))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("D19 delegate (a): params index of the transfer redeemer is not an integer, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), C.Constr(0, (C.b(hx("aa")), C.List(())))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:321
    ("P01 delegate (b): third party registry node index equals index, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=TP_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:273-282
    ("P02 delegate (b): registry node index names another node, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TPH), tp_rd(4)))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:280-281
    ("P03 delegate (b): registry node index names another node, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TPH), tp_rd(4)))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:281
    ("P04 delegate (b): the third party validator is not invoked, escaping mint", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(hx("37" * 28)), tp_rd(0)))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:292-306
    ("P05 delegate (b) after (a) misses: transfer proofs elsewhere, third party covers", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(9))), (wd_key(TPH), tp_rd(0)))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:247-262
    ("P06 delegate (b): third party redeemer with two fields, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TPH), C.Constr(0, (C.i(0), C.i(0)))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:298
    ("P07 delegate (b): third party redeemer with a bytes field, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TPH), C.Constr(0, (C.i(0), C.i(0), C.b(hx("aa"))))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:298
    ("P08 delegate (a) covers: a malformed third party redeemer is never read", ctx(ri(0), ESC, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(0))), (wd_key(TPH), C.Constr(0, (C.i(0),))))), None, ri(0), "accept", "accept"),  # issuance_mint.ak:247-262
    ("P09 delegate (a) misses, malformed third party redeemer, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TRH), transfer_rd(te(7))), (wd_key(TPH), C.Constr(0, (C.i(0),))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:298
    ("P10 delegate (b): third party redeemer is not a Constr, clean custody", ctx(ri(0), CLEAN, refs=BOTH, redeemers=rds((wd_key(TPH), C.b(hx("aa"))))), None, ri(0), "reject", "reject"),  # issuance_mint.ak:298
    ("C01 coordination NFT has an extra token, escaping mint", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out({(PP, PARAMS_TN): 1, (hx("c6" * 28), hx("08")): 1}))], redeemers=A_COVERS), None, ri(0), "reject", "reject"),  # issuance_mint.ak:229-238
    ("C02 coordination NFT quantity 2, escaping mint", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out({(PP, PARAMS_TN): 2}))], redeemers=A_COVERS), None, ri(0), "reject", "reject"),  # issuance_mint.ak:229-238
    ("C03 coordination NFT under another name, escaping mint", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out({(PP, hx("50726f746f636f6c506172616d")): 1}))], redeemers=A_COVERS), None, ri(0), "reject", "reject"),  # issuance_mint.ak:229-238
    ("C04 coordination NFT of another policy, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out({(hx("c7" * 28), PARAMS_TN): 1}))], redeemers=A_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:229-240
    ("C05 coordination UTxO at ref 0 and node at ref 1, delegate covers", ctx(ri(1), ESC, refs=[COORD_REF, txin(R0, 0, node_out())], redeemers=rds((wd_key(TRH), transfer_rd(te(1))))), None, ri(1), "accept", "accept"),  # issuance_mint.ak:229-238
    ("C06 only the first coordination UTxO counts, escaping mint", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:2] + [scr(hx("38" * 28))] + COORD_FIELDS[3:])), txin(R2, 0, coord_out())], redeemers=A_COVERS), None, ri(0), "reject", "reject"),  # issuance_mint.ak:229-241
    ("C07 first coordination UTxO delegate covers, second ignored", ctx(ri(0), ESC, refs=[NODE_REF, COORD_REF, txin(R2, 0, coord_out(fields=COORD_FIELDS[:2] + [scr(hx("38" * 28))] + COORD_FIELDS[3:]))], redeemers=A_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:229-253
    ("C08 coordination datum is a datum hash, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(datum=HASH_DATUM))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:242
    ("C09 coordination has no datum, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(datum=NODATUM))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:242
    ("C10 coordination datum is an integer, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(datum=inline(C.i(5))))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:242
    ("C11 coordination datum with two fields, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:2]))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:248
    ("C12 coordination datum with three fields, transfer covers", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:3]))], redeemers=A_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:247-253
    ("C13 coordination datum with three fields, transfer misses, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:3]))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:257-261
    ("C14 transfer credential field is an integer, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:2] + [C.i(5)] + COORD_FIELDS[3:]))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:248
    ("C15 transfer credential field has an invalid tag, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:2] + [C.Constr(2, (C.b(TRH),))] + COORD_FIELDS[3:]))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:248
    ("C16 third party credential is invalid but transfer covers", ctx(ri(0), ESC, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:3] + [C.i(5)] + COORD_FIELDS[4:]))], redeemers=A_COVERS), None, ri(0), "accept", "accept"),  # issuance_mint.ak:247-253
    ("C17 third party credential is invalid and transfer misses, clean custody", ctx(ri(0), CLEAN, refs=[NODE_REF, txin(R1, 0, coord_out(fields=COORD_FIELDS[:3] + [C.i(5)] + COORD_FIELDS[4:]))]), None, ri(0), "reject", "reject"),  # issuance_mint.ak:257-261
    ("C18 OutputIndex ignores a bad params reference input", ctx(oi(0), [NODE_OUT, PLB_OUT], refs=[txin(R1, 0, coord_out(datum=inline(C.i(5))))]), None, oi(0), "accept", "accept"),  # issuance_mint.ak:88-105
    ("N01 delegate covers but the node key is wrong", ctx(ri(0), ESC, refs=[txin(R0, 0, node_out(datum=inline(node_dat(key_b=hx("02" * 28))))), COORD_REF], redeemers=A_COVERS), None, ri(0), "reject", "reject"),  # issuance_mint.ak:111-112
    ("N02 delegate covers but no minting-logic withdrawal", ctx(ri(0), ESC, refs=BOTH, redeemers=A_COVERS, wdrl=EMPTY), None, ri(0), "reject", "reject"),  # issuance_mint.ak:133
    ("X01 redeemer tag 2", ctx(C.Constr(2, (C.i(0),)), [NODE_OUT, PLB_OUT]), None, C.Constr(2, (C.i(0),)), "reject", "reject"),  # issuance_mint.ak:87-126
    ("X02 redeemer is a bare integer", ctx(C.i(0), [NODE_OUT, PLB_OUT]), None, C.i(0), "reject", "reject"),  # issuance_mint.ak:39
    ("X03 redeemer OutputIndex without the index field", ctx(C.Constr(1, ()), [NODE_OUT, PLB_OUT]), None, C.Constr(1, ()), "reject", "reject"),  # issuance_mint.ak:88
    ("X04 spending purpose", ctx(oi(0), [NODE_OUT, PLB_OUT], purpose=C.spending_script_info(OWN, 0, None)), None, oi(0), "reject", "reject"),  # issuance_mint.ak:138-140
]

if __name__ == "__main__":
    acc = sum(1 for row in cases if row[4] == "accept")
    rej = sum(1 for row in cases if row[4] == "reject")
    if len(cases) != 100 or acc != 24 or rej != 76:
        raise SystemExit("row tally %d acc %d rej %d" % (len(cases), acc, rej))
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
