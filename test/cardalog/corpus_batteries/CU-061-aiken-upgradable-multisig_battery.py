# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-061-aiken-upgradable-multisig):
#   unit: CU-061-aiken-upgradable-multisig
#   original: Anastasia-Labs/aiken-upgradable-multisig @ 7cfc472dd01116ad36526ba92ad5d40ff1474458 : validators/multisig.ak
#   fetched blob sha: 6467bf608d8b0b38338738390a2ce1797df86bc3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none; the validator carries no parameters (multisig.ak:11).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 2:
# minting and spending clauses, tx_input/tx_output index folds, own_out_ref/3,
# serialise_data + blake2b_256 token names, tx_mint_data, map_entry folds).
# WIRE SHAPE (verified row-by-row against the fetched original multisig.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<MultisigDatum> @ multisig.ak:22 (None = no datum; Some
#   carries MultisigDatum = Constr 0 [signers list, threshold, fund_policy_id,
#   fund_asset_name, spending_limit], lib/upgradable-multisig/types.ak:7-13);
#   minting rows carry no datum;
#   redeemer: MintMultisig @ multisig.ak:12 = InitMultiSig Constr 0 [input_index,
#   output_index] | EndMultiSig Constr 1 [] (types.ak:15-18), spend
#   MultisigRedeemer @ multisig.ak:23 = Sign Constr 0 [i, o] | Update Constr 1 [i, o] |
#   Remove Constr 2 [i] (types.ak:20-24); rows feed one malformed unknown-tag
#   redeemer (Constr 3) and a purpose-twin unit redeemer
# WIRE-DATUM: Constr(tags=0;arity=5) @ multisig.ak:22 | none @ multisig.ak:22 | Constr:0:1 (row 61 spent datum is not a MultisigDatum) @ multisig.ak:22-27
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ multisig.ak:12-35 | Constr(tags=3;arity=0) (malformed unknown constructor) @ multisig.ak:28
#   row 1: multisig.ak:14-15 (InitMultiSig: seed input, output at the script with the token and a valid datum, +1 mint: both ACCEPT)
#   row 2: utils.ak:77 (threshold 1 of 2 signers, both signed: both ACCEPT)
#   row 3: utils.ak:65-71 (duplicate datum signers [A,A] with one signatory: the sweep never consumes the match, both ACCEPT)
#   row 4: utils.ak:63-73 (an extra signatory beyond the datum signers: both ACCEPT)
#   row 5: validation.ak:144-152 (indices 1/1 select the second input and output: both ACCEPT)
#   row 6: utils.ak:65-71 (datum signers not in signatory order [B,A]: both REJECT)
#   row 7: utils.ak:69-71 (a datum signer did not sign: both REJECT)
#   row 8: utils.ak:77 (threshold 0: both REJECT)
#   row 9: utils.ak:77 (threshold above the signer count: both REJECT)
#   row 10: utils.ak:77 (no datum signers: both REJECT)
#   row 11: validation.ak:158-159 (the minted token name is not blake2b_256(cbor(input reference)): both REJECT)
#   row 12: validation.ak:158 (minting quantity 2: both REJECT)
#   row 13: validation.ak:158 (two tokens minted under the policy: both REJECT)
#   row 14: validation.ak:160-161 (the output value lacks the token: both REJECT)
#   row 15: validation.ak:154 (the output sits at another script: both REJECT)
#   row 16: validation.ak:154 (the output sits at a public key address: both REJECT)
#   row 17: validation.ak:147-152 (the output has no datum: both REJECT)
#   row 18: validation.ak:147-152 (the output carries a datum hash: both REJECT)
#   row 19: validation.ak:163 (the inline datum is not a MultisigDatum: both REJECT)
#   row 20: validation.ak:163 (a datum signer is an integer: expect fails, both REJECT)
#   row 21: validation.ak:163 (the datum fund_policy_id is an integer: expect fails, both REJECT)
#   row 22: validation.ak:163 (the datum spending_limit is bytes: expect fails, both REJECT)
#   row 23: validation.ak:144-145 (input_index beyond the inputs: both REJECT)
#   row 24: validation.ak:147-152 (output_index beyond the outputs: both REJECT)
#   row 25: validation.ak:156 (the token name derives from a different input than input_index selects: both REJECT)
#   row 26: multisig.ak:12-18 (a mint redeemer with an unknown constructor: both REJECT)
#   row 27: validation.ak:175-178 (EndMultiSig burning one token at -1: both ACCEPT)
#   row 28: validation.ak:175-178 (EndMultiSig burning two tokens, each -1: both ACCEPT)
#   row 29: validation.ak:175-178 (EndMultiSig with nothing minted: list.all over no tokens is true, both ACCEPT)
#   row 30: validation.ak:175-178 (EndMultiSig with another policy minted alongside: only own tokens count, both ACCEPT)
#   row 31: validation.ak:177 (EndMultiSig with a +1 mint under the policy: both REJECT)
#   row 32: validation.ak:177 (EndMultiSig with a -2 burn: both REJECT)
#   row 33: validation.ak:177 (EndMultiSig burning one token and minting another: both REJECT)
#   row 34: multisig.ak:29-30 (Sign: both signers sign, datum and token carried, funds unchanged: both ACCEPT)
#   row 35: utils.ak:88-93 (Sign with threshold 1 and one of the signers: both ACCEPT)
#   row 36: utils.ak:88-93 (Sign with duplicate datum signers [A,A], threshold 2 and one signatory: the per-position count reaches 2, both ACCEPT)
#   row 37: utils.ak:88-93 (Sign with threshold 0 and one datum signer present: both ACCEPT)
#   row 38: validation.ak:222 (funds leave exactly at the spending limit: both ACCEPT)
#   row 39: validation.ak:222 (funds increase: both ACCEPT)
#   row 40: validation.ak:218-222 (the fund asset leaves entirely within the limit (input holds 90): both ACCEPT)
#   row 41: validation.ak:218-222 (neither side holds the fund asset: 0 <= limit, both ACCEPT)
#   row 42: validation.ak:189-190 (own input is the second of several, the continuation the second output: both ACCEPT)
#   row 43: utils.ak:88-93 (only one of two required signers signed: both REJECT)
#   row 44: utils.ak:94-96 (no datum signer signed with threshold 0: both REJECT)
#   row 45: validation.ak:222 (funds leave one above the spending limit: both REJECT)
#   row 46: validation.ak:218-222 (the fund asset leaves entirely, 101 over the limit: both REJECT)
#   row 47: validation.ak:210-211 (the continuing datum differs (threshold 1): both REJECT)
#   row 48: validation.ak:209 (the continuing output moves to another script: both REJECT)
#   row 49: validation.ak:209 (the continuing output moves to a key address: both REJECT)
#   row 50: validation.ak:203 (the continuing output carries no inline datum: both REJECT)
#   row 51: validation.ak:214 (the output holds no own-policy token: both REJECT)
#   row 52: validation.ak:214 (the output holds the token at quantity 2: both REJECT)
#   row 53: validation.ak:214 (the output holds two own-policy tokens: both REJECT)
#   row 54: validation.ak:216-217 (the input lacks the output's token: both REJECT)
#   row 55: validation.ak:193 (the input sits at a key address: both REJECT)
#   row 56: multisig.ak:27 (the spent input carries no datum: expect Some fails, both REJECT)
#   row 57: validation.ak:189-190 (input_index selects a different input than own_ref: both REJECT)
#   row 58: validation.ak:189-190 (input_index beyond the inputs: both REJECT)
#   row 59: validation.ak:189-190 (output_index beyond the outputs: both REJECT)
#   row 60: multisig.ak:28-35 (a redeemer with an unknown constructor: both REJECT)
#   row 61: multisig.ak:22-27 (the spent datum is not a MultisigDatum: both REJECT)
#   row 62: multisig.ak:22-27 (the spent datum has an integer fund_asset_name: both REJECT)
#   row 63: multisig.ak:22-27 (the spent datum threshold is bytes: both REJECT)
#   row 64: multisig.ak:22-27 (the spent datum holds a signer that is not bytes: both REJECT)
#   row 65: multisig.ak:31-32 (Update: new signers [B,C] all sign with the old threshold met, value unchanged: both ACCEPT)
#   row 66: validation.ak:273 (Update raising the lovelace: both ACCEPT)
#   row 67: validation.ak:284-292 (Update with a different spending limit and the same signers: both ACCEPT)
#   row 68: validation.ak:292 (Update lowering the lovelace by one: both REJECT)
#   row 69: utils.ak:69-71 (a new signer (C) did not sign: both REJECT)
#   row 70: utils.ak:88-96 (the old threshold is not met: both REJECT)
#   row 71: validation.ak:273 (the fund policy changes: both REJECT)
#   row 72: validation.ak:273 (the fund asset name changes: both REJECT)
#   row 73: utils.ak:77 (the new threshold is 0: both REJECT)
#   row 74: utils.ak:77 (the new threshold exceeds the new signer count: both REJECT)
#   row 75: utils.ak:65-71 (the new signers are unsorted [C,B]: both REJECT)
#   row 76: validation.ak:288 (the fund quantity changes: out_tl != in_tl, both REJECT)
#   row 77: validation.ak:288 (an extra policy appears in the output value: both REJECT)
#   row 78: validation.ak:279 (the output holds two own-policy tokens: both REJECT)
#   row 79: validation.ak:281-282 (the input lacks the token the output carries: both REJECT)
#   row 80: validation.ak:269 (the output moves to another script: both REJECT)
#   row 81: validation.ak:271 (the new datum is not a MultisigDatum: both REJECT)
#   row 82: multisig.ak:33-34 (Remove: both signers sign, the token is burnt at -1: both ACCEPT)
#   row 83: validation.ak:335-337 (Remove while another policy mints alongside: both ACCEPT)
#   row 84: validation.ak:317-326 (Remove with own input second of several: both ACCEPT)
#   row 85: validation.ak:337 (Remove without a burn: both REJECT)
#   row 86: validation.ak:337 (Remove burning -2: both REJECT)
#   row 87: validation.ak:336 (Remove with two own-policy entries minted: both REJECT)
#   row 88: validation.ak:337 (Remove minting +1 instead of burning: both REJECT)
#   row 89: validation.ak:333 (Remove where the input holds the token at quantity 2: both REJECT)
#   row 90: validation.ak:332 (Remove where the input holds two own-policy tokens: both REJECT)
#   row 91: validation.ak:328 (Remove where input_index selects another input: both REJECT)
#   row 92: validation.ak:317-326 (Remove where the input sits at a key address: both REJECT)
#   row 93: validation.ak:329 (Remove where the threshold is not met: both REJECT)
#   row 94: validation.ak:326 (Remove with input_index beyond the inputs: both REJECT)
#   row 95: multisig.ak:38-40 (a rewarding purpose reaches else fail: both REJECT)
#   row 96: multisig.ak:38-40 (a certifying purpose reaches else fail: both REJECT)
#!/usr/bin/env python3
"""Battery CU-061 upgradable multisig (FAITHFUL on the pinned source).

Oracle: pinned validators/multisig.ak @ 7cfc472d with its pinned lib
modules (types.ak, multisig/utils.ak, multisig/validation.ak). One
validator, two handlers: mint (InitMultiSig/EndMultiSig) and spend
(Sign/Update/Remove). singular_utxo_indexer (aiken_design_patterns) is not
vendored in the pinned snapshot: rows exercise it only through the
indexed own-input/own-output shape that validate_remove spells out
explicitly (inputs[input_index] is the spent reference). Signatories are
fed in ledger order (ascending), the order the on-chain sweep assumes.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-061-aiken-upgradable-multisig"
TAG = "cu061"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWN = bytes.fromhex("61" * 28)
OTHER_SCRIPT = bytes.fromhex("62" * 28)
A, Bk, Ck = bytes.fromhex("01" * 28), bytes.fromhex("02" * 28), bytes.fromhex("03" * 28)
FP = bytes.fromhex("77" * 28)
FN = b"FUND"
SEED_TX = bytes.fromhex("5e" * 32)
OWN_TX = bytes.fromhex("0a" * 32)
OTH_TX = bytes.fromhex("0b" * 32)


def tname(txid, idx):
    # blake2b_256(serialise_data(OutputReference)): Constr 0 as 0xd879, an
    # indefinite field array, the 32-byte id and the index.
    return hashlib.blake2b(bytes.fromhex("d8799f5820") + txid + bytes([idx]) + b"\xff", digest_size=32).digest()


N = tname(SEED_TX, 0)
N2 = tname(SEED_TX, 1)


def script_addr(h=OWN):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def vkey_addr(h=A):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def val(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def inl(d):
    return C.Constr(2, (d,))


NODATUM = C.Constr(0, ())


def out(addr, lovelace, assets=(), datum=None):
    return C.Constr(0, (addr, val(lovelace, assets), NODATUM if datum is None else datum, C.nothing()))


def inp(txid, idx, addr, lovelace, assets=(), datum=None):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out(addr, lovelace, assets, datum)))


def dat(signers=(A, Bk), thr=2, fp=FP, fn=FN, lim=100):
    return C.Constr(0, (C.List(tuple(C.b(s) for s in signers)), C.i(thr), C.b(fp), C.b(fn), C.i(lim)))


def mint(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))


def mctx(inputs, outputs, mnt, sigs, redeemer):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mnt, signatories=sigs, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, redeemer, C.minting_script_info(OWN))


def sctx(inputs, outputs, sigs, redeemer, datum, mnt=None, ref=(OWN_TX, 0)):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mnt, signatories=sigs, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, redeemer, C.spending_script_info(ref[0], ref[1], datum))


def init(i, o):
    return C.Constr(0, (C.i(i), C.i(o)))


END = C.Constr(1, ())


def sign(i, o):
    return C.Constr(0, (C.i(i), C.i(o)))


def upd(i, o):
    return C.Constr(1, (C.i(i), C.i(o)))


def rem(i):
    return C.Constr(2, (C.i(i),))


SEED_IN = inp(SEED_TX, 0, vkey_addr(Ck), 5_000_000)
SEED_IN2 = inp(SEED_TX, 1, vkey_addr(Ck), 5_000_000)
M1 = mint((OWN, N, 1))


def minit(datum=None, sigs=(A, Bk), mnt=M1, out_addr=None, assets=None, inputs=None, outputs=None, red=None, outdatum=None):
    d = dat() if datum is None else datum
    o = out(script_addr() if out_addr is None else out_addr, 2_000_000,
            [(OWN, N, 1)] if assets is None else assets, inl(d) if outdatum is None else outdatum)
    return mctx([SEED_IN] if inputs is None else inputs, [o] if outputs is None else outputs, mnt, list(sigs),
                init(0, 0) if red is None else red)


INF = 1_000
OWN_IN = inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 500)])
CONT = lambda **k: scont(**k)


def scont(datum=None, lovelace=10_000_000, assets=None, addr=None, outdatum=None):
    d = dat() if datum is None else datum
    return out(script_addr() if addr is None else addr, lovelace,
               [(OWN, N, 1), (FP, FN, 500)] if assets is None else assets, inl(d) if outdatum is None else outdatum)


def sg(red, outputs=None, sigs=(A, Bk), datum=None, inputs=None, mnt=None, ref=(OWN_TX, 0), nodatum=False):
    d = dat() if datum is None else datum
    return sctx([OWN_IN] if inputs is None else inputs, [scont()] if outputs is None else outputs, list(sigs), red,
                None if nodatum else d, mnt, ref)


R0 = C.Constr(0, ())
BURN = mint((OWN, N, -1))
rows = []


def R(cite, desc, name, data, datum, redeemer, v):
    rows.append((cite, desc, name, data, datum, redeemer, v))


D2 = dat()

# ---- mint: InitMultiSig (validation.ak:136-172) --------------------
R("multisig.ak:14-15", "InitMultiSig: seed input, output at the script with the token and a valid datum, +1 mint: both ACCEPT",
  "init accept", minit(), None, init(0, 0), "accept")
R("utils.ak:77", "threshold 1 of 2 signers, both signed: both ACCEPT",
  "init threshold 1", minit(datum=dat(thr=1)), None, init(0, 0), "accept")
R("utils.ak:65-71", "duplicate datum signers [A,A] with one signatory: the sweep never consumes the match, both ACCEPT",
  "init duplicate signer", minit(datum=dat(signers=(A, A), thr=2), sigs=(A,)), None, init(0, 0), "accept")
R("utils.ak:63-73", "an extra signatory beyond the datum signers: both ACCEPT",
  "init extra signatory", minit(sigs=(A, Bk, Ck)), None, init(0, 0), "accept")
R("validation.ak:144-152", "indices 1/1 select the second input and output: both ACCEPT",
  "init indexed second", mctx([SEED_IN, SEED_IN2], [out(vkey_addr(), 1_000_000), out(script_addr(), 2_000_000, [(OWN, N2, 1)], inl(dat()))], mint((OWN, N2, 1)), [A, Bk], init(1, 1)), None, init(1, 1), "accept")
R("utils.ak:65-71", "datum signers not in signatory order [B,A]: both REJECT",
  "init unsorted signers", minit(datum=dat(signers=(Bk, A))), None, init(0, 0), "reject")
R("utils.ak:69-71", "a datum signer did not sign: both REJECT",
  "init signer missing", minit(sigs=(A,)), None, init(0, 0), "reject")
R("utils.ak:77", "threshold 0: both REJECT",
  "init threshold zero", minit(datum=dat(thr=0)), None, init(0, 0), "reject")
R("utils.ak:77", "threshold above the signer count: both REJECT",
  "init threshold too high", minit(datum=dat(thr=3)), None, init(0, 0), "reject")
R("utils.ak:77", "no datum signers: both REJECT",
  "init no signers", minit(datum=dat(signers=(), thr=1), sigs=()), None, init(0, 0), "reject")
R("validation.ak:158-159", "the minted token name is not blake2b_256(cbor(input reference)): both REJECT",
  "init wrong token name", minit(mnt=mint((OWN, N2, 1)), assets=[(OWN, N2, 1)]), None, init(0, 0), "reject")
R("validation.ak:158", "minting quantity 2: both REJECT",
  "init mint quantity 2", minit(mnt=mint((OWN, N, 2))), None, init(0, 0), "reject")
R("validation.ak:158", "two tokens minted under the policy: both REJECT",
  "init two tokens", minit(mnt=mint((OWN, N, 1), (OWN, N2, 1))), None, init(0, 0), "reject")
R("validation.ak:160-161", "the output value lacks the token: both REJECT",
  "init output lacks token", minit(assets=[]), None, init(0, 0), "reject")
R("validation.ak:154", "the output sits at another script: both REJECT",
  "init other script output", minit(out_addr=script_addr(OTHER_SCRIPT)), None, init(0, 0), "reject")
R("validation.ak:154", "the output sits at a public key address: both REJECT",
  "init key address output", minit(out_addr=vkey_addr()), None, init(0, 0), "reject")
R("validation.ak:147-152", "the output has no datum: both REJECT",
  "init output no datum", minit(outdatum=NODATUM), None, init(0, 0), "reject")
R("validation.ak:147-152", "the output carries a datum hash: both REJECT",
  "init output datum hash", minit(outdatum=C.Constr(1, (C.b(bytes(32)),))), None, init(0, 0), "reject")
R("validation.ak:163", "the inline datum is not a MultisigDatum: both REJECT",
  "init malformed datum", minit(datum=C.Constr(0, (C.i(1), C.i(2), C.i(3)))), None, init(0, 0), "reject")
R("validation.ak:163", "a datum signer is an integer: expect fails, both REJECT",
  "init signer not bytes", minit(datum=C.Constr(0, (C.List((C.b(A), C.i(7))), C.i(1), C.b(FP), C.b(FN), C.i(100)))), None, init(0, 0), "reject")
R("validation.ak:163", "the datum fund_policy_id is an integer: expect fails, both REJECT",
  "init fund policy not bytes", minit(datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.i(5), C.b(FN), C.i(100)))), None, init(0, 0), "reject")
R("validation.ak:163", "the datum spending_limit is bytes: expect fails, both REJECT",
  "init limit not int", minit(datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.b(FN), C.b(b"x")))), None, init(0, 0), "reject")
R("validation.ak:144-145", "input_index beyond the inputs: both REJECT",
  "init input index range", minit(red=init(3, 0)), None, init(3, 0), "reject")
R("validation.ak:147-152", "output_index beyond the outputs: both REJECT",
  "init output index range", minit(red=init(0, 3)), None, init(0, 3), "reject")
R("validation.ak:156", "the token name derives from a different input than input_index selects: both REJECT",
  "init wrong input index", mctx([SEED_IN, SEED_IN2], [out(script_addr(), 2_000_000, [(OWN, N, 1)], inl(dat()))], M1, [A, Bk], init(1, 0)), None, init(1, 0), "reject")
R("multisig.ak:12-18", "a mint redeemer with an unknown constructor: both REJECT",
  "mint unknown redeemer", minit(red=C.Constr(2, ())), None, C.Constr(2, ()), "reject")
# ---- mint: EndMultiSig (validation.ak:174-179) ---------------------
R("validation.ak:175-178", "EndMultiSig burning one token at -1: both ACCEPT",
  "end burn", mctx([SEED_IN], [], BURN, [], END), None, END, "accept")
R("validation.ak:175-178", "EndMultiSig burning two tokens, each -1: both ACCEPT",
  "end burn two", mctx([SEED_IN], [], mint((OWN, N, -1), (OWN, N2, -1)), [], END), None, END, "accept")
R("validation.ak:175-178", "EndMultiSig with nothing minted: list.all over no tokens is true, both ACCEPT",
  "end empty mint", mctx([SEED_IN], [], C.Map(()), [], END), None, END, "accept")
R("validation.ak:175-178", "EndMultiSig with another policy minted alongside: only own tokens count, both ACCEPT",
  "end other policy", mctx([SEED_IN], [], mint((OWN, N, -1), (OTHER_SCRIPT, b"x", 5)), [], END), None, END, "accept")
R("validation.ak:177", "EndMultiSig with a +1 mint under the policy: both REJECT",
  "end plus one", mctx([SEED_IN], [], mint((OWN, N, 1)), [], END), None, END, "reject")
R("validation.ak:177", "EndMultiSig with a -2 burn: both REJECT",
  "end minus two", mctx([SEED_IN], [], mint((OWN, N, -2)), [], END), None, END, "reject")
R("validation.ak:177", "EndMultiSig burning one token and minting another: both REJECT",
  "end mixed", mctx([SEED_IN], [], mint((OWN, N, -1), (OWN, N2, 1)), [], END), None, END, "reject")

# ---- spend: Sign (validation.ak:181-238) ---------------------------
R("multisig.ak:29-30", "Sign: both signers sign, datum and token carried, funds unchanged: both ACCEPT",
  "sign accept", sg(sign(0, 0)), D2, sign(0, 0), "accept")
R("utils.ak:88-93", "Sign with threshold 1 and one of the signers: both ACCEPT",
  "sign threshold 1", sg(sign(0, 0), outputs=[scont(datum=dat(thr=1))], sigs=(Bk,), datum=dat(thr=1)), dat(thr=1), sign(0, 0), "accept")
R("utils.ak:88-93", "Sign with duplicate datum signers [A,A], threshold 2 and one signatory: the per-position count reaches 2, both ACCEPT",
  "sign duplicate signers", sg(sign(0, 0), outputs=[scont(datum=dat(signers=(A, A)))], sigs=(A,), datum=dat(signers=(A, A))), dat(signers=(A, A)), sign(0, 0), "accept")
R("utils.ak:88-93", "Sign with threshold 0 and one datum signer present: both ACCEPT",
  "sign threshold zero present", sg(sign(0, 0), outputs=[scont(datum=dat(thr=0))], sigs=(A,), datum=dat(thr=0)), dat(thr=0), sign(0, 0), "accept")
R("validation.ak:222", "funds leave exactly at the spending limit: both ACCEPT",
  "sign limit boundary", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 400)])]), D2, sign(0, 0), "accept")
R("validation.ak:222", "funds increase: both ACCEPT",
  "sign funds grow", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 900)])]), D2, sign(0, 0), "accept")
R("validation.ak:218-222", "the fund asset leaves entirely within the limit (input holds 90): both ACCEPT",
  "sign fund drained within limit", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 90)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "accept")
R("validation.ak:218-222", "neither side holds the fund asset: 0 <= limit, both ACCEPT",
  "sign no funds", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "accept")
R("validation.ak:189-190", "own input is the second of several, the continuation the second output: both ACCEPT",
  "sign indexed second", sctx([inp(OTH_TX, 3, vkey_addr(), 1_000_000), OWN_IN], [out(vkey_addr(), 1_000_000), scont()], [A, Bk], sign(1, 1), D2), D2, sign(1, 1), "accept")
R("utils.ak:88-93", "only one of two required signers signed: both REJECT",
  "sign threshold unmet", sg(sign(0, 0), sigs=(A,)), D2, sign(0, 0), "reject")
R("utils.ak:94-96", "no datum signer signed with threshold 0: both REJECT",
  "sign threshold zero absent", sg(sign(0, 0), outputs=[scont(datum=dat(thr=0))], sigs=(Ck,), datum=dat(thr=0)), dat(thr=0), sign(0, 0), "reject")
R("validation.ak:222", "funds leave one above the spending limit: both REJECT",
  "sign limit exceeded", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 399)])]), D2, sign(0, 0), "reject")
R("validation.ak:218-222", "the fund asset leaves entirely, 101 over the limit: both REJECT",
  "sign fund drained over limit", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 101)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "reject")
R("validation.ak:210-211", "the continuing datum differs (threshold 1): both REJECT",
  "sign datum changed", sg(sign(0, 0), outputs=[scont(datum=dat(thr=1))]), D2, sign(0, 0), "reject")
R("validation.ak:209", "the continuing output moves to another script: both REJECT",
  "sign other script", sg(sign(0, 0), outputs=[scont(addr=script_addr(OTHER_SCRIPT))]), D2, sign(0, 0), "reject")
R("validation.ak:209", "the continuing output moves to a key address: both REJECT",
  "sign key address", sg(sign(0, 0), outputs=[scont(addr=vkey_addr())]), D2, sign(0, 0), "reject")
R("validation.ak:203", "the continuing output carries no inline datum: both REJECT",
  "sign no inline datum", sg(sign(0, 0), outputs=[scont(outdatum=NODATUM)]), D2, sign(0, 0), "reject")
R("validation.ak:214", "the output holds no own-policy token: both REJECT",
  "sign output token missing", sg(sign(0, 0), outputs=[scont(assets=[(FP, FN, 500)])]), D2, sign(0, 0), "reject")
R("validation.ak:214", "the output holds the token at quantity 2: both REJECT",
  "sign output token two", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 2), (FP, FN, 500)])]), D2, sign(0, 0), "reject")
R("validation.ak:214", "the output holds two own-policy tokens: both REJECT",
  "sign output two tokens", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (OWN, N2, 1), (FP, FN, 500)])]), D2, sign(0, 0), "reject")
R("validation.ak:216-217", "the input lacks the output's token: both REJECT",
  "sign input token missing", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(FP, FN, 500)])]), D2, sign(0, 0), "reject")
R("validation.ak:193", "the input sits at a key address: both REJECT",
  "sign input key address", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, vkey_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 500)])]), D2, sign(0, 0), "reject")
R("multisig.ak:27", "the spent input carries no datum: expect Some fails, both REJECT",
  "sign no datum", sg(sign(0, 0), nodatum=True), None, sign(0, 0), "reject")
R("validation.ak:189-190", "input_index selects a different input than own_ref: both REJECT",
  "sign wrong input index", sctx([inp(OTH_TX, 3, script_addr(), 1_000_000, [(OWN, N, 1)]), OWN_IN], [scont()], [A, Bk], sign(0, 0), D2), D2, sign(0, 0), "reject")
R("validation.ak:189-190", "input_index beyond the inputs: both REJECT",
  "sign input index range", sg(sign(5, 0)), D2, sign(5, 0), "reject")
R("validation.ak:189-190", "output_index beyond the outputs: both REJECT",
  "sign output index range", sg(sign(0, 5)), D2, sign(0, 5), "reject")
R("multisig.ak:28-35", "a redeemer with an unknown constructor: both REJECT",
  "spend unknown redeemer", sg(C.Constr(3, ())), D2, C.Constr(3, ()), "reject")
R("multisig.ak:22-27", "the spent datum is not a MultisigDatum: both REJECT",
  "sign malformed datum", sg(sign(0, 0), datum=C.Constr(0, (C.i(1),))), C.Constr(0, (C.i(1),)), sign(0, 0), "reject")
R("multisig.ak:22-27", "the spent datum has an integer fund_asset_name: both REJECT",
  "sign datum fund name int", sg(sign(0, 0), datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.i(5), C.i(100)))), C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.i(5), C.i(100))), sign(0, 0), "reject")
R("multisig.ak:22-27", "the spent datum threshold is bytes: both REJECT",
  "sign datum threshold bytes", sg(sign(0, 0), datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.b(b"2"), C.b(FP), C.b(FN), C.i(100)))), C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.b(b"2"), C.b(FP), C.b(FN), C.i(100))), sign(0, 0), "reject")
R("multisig.ak:22-27", "the spent datum holds a signer that is not bytes: both REJECT",
  "remove datum signer int", sg(rem(0), outputs=[], mnt=BURN, datum=C.Constr(0, (C.List((C.b(A), C.i(7))), C.i(1), C.b(FP), C.b(FN), C.i(100)))), C.Constr(0, (C.List((C.b(A), C.i(7))), C.i(1), C.b(FP), C.b(FN), C.i(100))), rem(0), "reject")
# ---- spend: Update (validation.ak:240-309) -------------------------
D_NEW = dat(signers=(Bk, Ck), thr=2, lim=5)
R("multisig.ak:31-32", "Update: new signers [B,C] all sign with the old threshold met, value unchanged: both ACCEPT",
  "update accept", sg(upd(0, 0), outputs=[scont(datum=D_NEW)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "accept")
R("validation.ak:273", "Update raising the lovelace: both ACCEPT",
  "update ada grows", sg(upd(0, 0), outputs=[scont(datum=D_NEW, lovelace=12_000_000)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "accept")
R("validation.ak:284-292", "Update with a different spending limit and the same signers: both ACCEPT",
  "update limit change", sg(upd(0, 0), outputs=[scont(datum=dat(lim=7))]), D2, upd(0, 0), "accept")
R("validation.ak:292", "Update lowering the lovelace by one: both REJECT",
  "update ada drops", sg(upd(0, 0), outputs=[scont(datum=D_NEW, lovelace=9_999_999)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "reject")
R("utils.ak:69-71", "a new signer (C) did not sign: both REJECT",
  "update new signer missing", sg(upd(0, 0), outputs=[scont(datum=D_NEW)]), D2, upd(0, 0), "reject")
R("utils.ak:88-96", "the old threshold is not met: both REJECT",
  "update old threshold unmet", sg(upd(0, 0), outputs=[scont(datum=D_NEW)], sigs=(Bk, Ck)), D2, upd(0, 0), "reject")
R("validation.ak:273", "the fund policy changes: both REJECT",
  "update fund policy changed", sg(upd(0, 0), outputs=[scont(datum=dat(fp=OTHER_SCRIPT))]), D2, upd(0, 0), "reject")
R("validation.ak:273", "the fund asset name changes: both REJECT",
  "update fund name changed", sg(upd(0, 0), outputs=[scont(datum=dat(fn=b"OTHER"))]), D2, upd(0, 0), "reject")
R("utils.ak:77", "the new threshold is 0: both REJECT",
  "update new threshold zero", sg(upd(0, 0), outputs=[scont(datum=dat(thr=0))]), D2, upd(0, 0), "reject")
R("utils.ak:77", "the new threshold exceeds the new signer count: both REJECT",
  "update new threshold high", sg(upd(0, 0), outputs=[scont(datum=dat(thr=3))]), D2, upd(0, 0), "reject")
R("utils.ak:65-71", "the new signers are unsorted [C,B]: both REJECT",
  "update new signers unsorted", sg(upd(0, 0), outputs=[scont(datum=dat(signers=(Ck, Bk)))], sigs=(A, Bk, Ck)), D2, upd(0, 0), "reject")
R("validation.ak:288", "the fund quantity changes: out_tl != in_tl, both REJECT",
  "update funds changed", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 499)])]), D2, upd(0, 0), "reject")
R("validation.ak:288", "an extra policy appears in the output value: both REJECT",
  "update extra policy", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 500), (OTHER_SCRIPT, b"x", 1)])]), D2, upd(0, 0), "reject")
R("validation.ak:279", "the output holds two own-policy tokens: both REJECT",
  "update two tokens", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (OWN, N2, 1), (FP, FN, 500)])]), D2, upd(0, 0), "reject")
R("validation.ak:281-282", "the input lacks the token the output carries: both REJECT",
  "update input token missing", sg(upd(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N2, 1), (FP, FN, 500)])]), D2, upd(0, 0), "reject")
R("validation.ak:269", "the output moves to another script: both REJECT",
  "update other script", sg(upd(0, 0), outputs=[scont(addr=script_addr(OTHER_SCRIPT))]), D2, upd(0, 0), "reject")
R("validation.ak:271", "the new datum is not a MultisigDatum: both REJECT",
  "update malformed new datum", sg(upd(0, 0), outputs=[scont(outdatum=inl(C.Constr(0, (C.i(1),))))]), D2, upd(0, 0), "reject")
# ---- spend: Remove (validation.ak:311-345) -------------------------
R("multisig.ak:33-34", "Remove: both signers sign, the token is burnt at -1: both ACCEPT",
  "remove accept", sg(rem(0), outputs=[], mnt=BURN), D2, rem(0), "accept")
R("validation.ak:335-337", "Remove while another policy mints alongside: both ACCEPT",
  "remove other policy mint", sg(rem(0), outputs=[], mnt=mint((OWN, N, -1), (OTHER_SCRIPT, b"x", 3))), D2, rem(0), "accept")
R("validation.ak:317-326", "Remove with own input second of several: both ACCEPT",
  "remove indexed second", sctx([inp(OTH_TX, 3, vkey_addr(), 1_000_000), OWN_IN], [], [A, Bk], rem(1), D2, BURN), D2, rem(1), "accept")
R("validation.ak:337", "Remove without a burn: both REJECT",
  "remove no burn", sg(rem(0), outputs=[]), D2, rem(0), "reject")
R("validation.ak:337", "Remove burning -2: both REJECT",
  "remove burn two", sg(rem(0), outputs=[], mnt=mint((OWN, N, -2))), D2, rem(0), "reject")
R("validation.ak:336", "Remove with two own-policy entries minted: both REJECT",
  "remove two mint entries", sg(rem(0), outputs=[], mnt=mint((OWN, N, -1), (OWN, N2, -1))), D2, rem(0), "reject")
R("validation.ak:337", "Remove minting +1 instead of burning: both REJECT",
  "remove mint plus", sg(rem(0), outputs=[], mnt=mint((OWN, N, 1))), D2, rem(0), "reject")
R("validation.ak:333", "Remove where the input holds the token at quantity 2: both REJECT",
  "remove input token two", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 2)])], mnt=BURN), D2, rem(0), "reject")
R("validation.ak:332", "Remove where the input holds two own-policy tokens: both REJECT",
  "remove input two tokens", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (OWN, N2, 1)])], mnt=BURN), D2, rem(0), "reject")
R("validation.ak:328", "Remove where input_index selects another input: both REJECT",
  "remove wrong input", sctx([inp(OTH_TX, 3, script_addr(), 1_000_000, [(OWN, N, 1)]), OWN_IN], [], [A, Bk], rem(0), D2, BURN), D2, rem(0), "reject")
R("validation.ak:317-326", "Remove where the input sits at a key address: both REJECT",
  "remove key address input", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, vkey_addr(), 10_000_000, [(OWN, N, 1)])], mnt=BURN), D2, rem(0), "reject")
R("validation.ak:329", "Remove where the threshold is not met: both REJECT",
  "remove threshold unmet", sg(rem(0), outputs=[], sigs=(A,), mnt=BURN), D2, rem(0), "reject")
R("validation.ak:326", "Remove with input_index beyond the inputs: both REJECT",
  "remove input index range", sg(rem(4), outputs=[], mnt=BURN), D2, rem(4), "reject")
# ---- other purposes -------------------------------------------------
R("multisig.ak:38-40", "a rewarding purpose reaches else fail: both REJECT",
  "rewarding purpose", C.script_context(C.tx_info(tx_id=SEED_TX), R0, C.rewarding_script_info(OWN)), None, R0, "reject")
R("multisig.ak:38-40", "a certifying purpose reaches else fail: both REJECT",
  "certifying purpose", C.script_context(C.tx_info(tx_id=SEED_TX), R0, C.certifying_script_info(0)), None, R0, "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
