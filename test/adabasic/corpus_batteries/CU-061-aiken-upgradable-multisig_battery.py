# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-061-aiken-upgradable-multisig
#   original: Anastasia-Labs/aiken-upgradable-multisig @ 7cfc472dd01116ad36526ba92ad5d40ff1474458 : validators/multisig.ak
#   fetched blob sha: 6467bf608d8b0b38338738390a2ce1797df86bc3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667 (== SOURCE.md / .abas header)
# DEPLOYMENT: none; the validator carries no parameters (multisig.ak:11).
# LIBRARY: lib/upgradable-multisig/{types.ak, multisig/validation.ak, multisig/utils.ak} at the pinned commit
# define the handlers' bodies; singular_utxo_indexer (aiken-design-patterns v1.2.0) is outside the pinned bytes.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: multisig.ak:22-27 KIND Option<MultisigDatum>: Some(Constr 0 [signers list, threshold, fund_policy_id, fund_asset_name, spending_limit]) (types.ak:7-13)
#   redeemer: multisig.ak:12-35 KIND MintMultisig = InitMultiSig Constr 0 [input_index, output_index] | EndMultiSig Constr 1 [] ; MultisigRedeemer = Sign Constr 0 [i, o] | Update Constr 1 [i, o] | Remove Constr 2 [i] (types.ak:15-24)
# WIRE-DATUM: Constr(tags=0;arity=1|5)|none @ multisig.ak:22-27
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0|1|2) @ multisig.ak:12-35
#   row 1: multisig.ak:14-15
#   row 2: multisig.ak:14-15
#   row 3: multisig.ak:14-15
#   row 4: multisig.ak:14-15
#   row 5: multisig.ak:14-15
#   row 6: multisig.ak:14-15
#   row 7: multisig.ak:14-15
#   row 8: multisig.ak:14-15
#   row 9: multisig.ak:14-15
#   row 10: multisig.ak:14-15
#   row 11: multisig.ak:14-15
#   row 12: multisig.ak:14-15
#   row 13: multisig.ak:14-15
#   row 14: multisig.ak:14-15
#   row 15: multisig.ak:14-15
#   row 16: multisig.ak:14-15
#   row 17: multisig.ak:14-15
#   row 18: multisig.ak:14-15
#   row 19: multisig.ak:14-15
#   row 20: multisig.ak:14-15
#   row 21: multisig.ak:14-15
#   row 22: multisig.ak:14-15
#   row 23: multisig.ak:14-15
#   row 24: multisig.ak:14-15
#   row 25: multisig.ak:14-15
#   row 26: multisig.ak:12-18
#   row 27: multisig.ak:17
#   row 28: multisig.ak:17
#   row 29: multisig.ak:17
#   row 30: multisig.ak:17
#   row 31: multisig.ak:17
#   row 32: multisig.ak:17
#   row 33: multisig.ak:17
#   row 34: multisig.ak:29-30
#   row 35: multisig.ak:29-30
#   row 36: multisig.ak:29-30
#   row 37: multisig.ak:29-30
#   row 38: multisig.ak:29-30
#   row 39: multisig.ak:29-30
#   row 40: multisig.ak:29-30
#   row 41: multisig.ak:29-30
#   row 42: multisig.ak:29-30
#   row 43: multisig.ak:29-30
#   row 44: multisig.ak:29-30
#   row 45: multisig.ak:29-30
#   row 46: multisig.ak:29-30
#   row 47: multisig.ak:29-30
#   row 48: multisig.ak:29-30
#   row 49: multisig.ak:29-30
#   row 50: multisig.ak:29-30
#   row 51: multisig.ak:29-30
#   row 52: multisig.ak:29-30
#   row 53: multisig.ak:29-30
#   row 54: multisig.ak:29-30
#   row 55: multisig.ak:29-30
#   row 56: multisig.ak:27
#   row 57: multisig.ak:29-30
#   row 58: multisig.ak:29-30
#   row 59: multisig.ak:29-30
#   row 60: multisig.ak:28-35
#   row 61: multisig.ak:22-27
#   row 62: multisig.ak:22-27
#   row 63: multisig.ak:22-27
#   row 64: multisig.ak:31-32
#   row 65: multisig.ak:31-32
#   row 66: multisig.ak:31-32
#   row 67: multisig.ak:31-32
#   row 68: multisig.ak:31-32
#   row 69: multisig.ak:31-32
#   row 70: multisig.ak:31-32
#   row 71: multisig.ak:31-32
#   row 72: multisig.ak:31-32
#   row 73: multisig.ak:31-32
#   row 74: multisig.ak:31-32
#   row 75: multisig.ak:31-32
#   row 76: multisig.ak:31-32
#   row 77: multisig.ak:31-32
#   row 78: multisig.ak:31-32
#   row 79: multisig.ak:31-32
#   row 80: multisig.ak:31-32
#   row 81: multisig.ak:33-34
#   row 82: multisig.ak:33-34
#   row 83: multisig.ak:33-34
#   row 84: multisig.ak:33-34
#   row 85: multisig.ak:33-34
#   row 86: multisig.ak:33-34
#   row 87: multisig.ak:33-34
#   row 88: multisig.ak:33-34
#   row 89: multisig.ak:33-34
#   row 90: multisig.ak:33-34
#   row 91: multisig.ak:33-34
#   row 92: multisig.ak:33-34
#   row 93: multisig.ak:33-34
#   row 94: multisig.ak:38-40
#   row 95: multisig.ak:38-40
#!/usr/bin/env python3
"""Value battery CU-061 upgradable multisig (adabasic).

Oracle: pinned validators/multisig.ak @ 7cfc472d with its pinned lib modules
(types.ak, multisig/utils.ak, multisig/validation.ak). One validator, two
handlers: mint (InitMultiSig/EndMultiSig) and spend (Sign/Update/Remove);
every other purpose reaches else fail (multisig.ak:38-40). Each row cites the
multisig.ak handler line; the lib line that decides it is named in the row
comment. singular_utxo_indexer (aiken_design_patterns) is not vendored in the
pinned snapshot: Sign and Update rows exercise it only through the indexed
own-input/own-output shape that validate_remove spells out explicitly
(inputs[input_index] is the spent reference, outputs[output_index] exists).
Signatories are fed in ledger order (ascending), the order the on-chain sweep
assumes. Not carried: rows whose verdict hinges on how deeply the validator
argument cast checks unread datum fields (a non-bytes signer behind a
satisfied threshold, for example).
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=24/24 rej=71/71 disclosed=0 rows=95.
"""
import hashlib
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-061-aiken-upgradable-multisig"
TAG = "cu061"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

sys.path.insert(0, os.path.join(REPO, "scripts/cost"))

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

D2 = dat()

D_NEW = dat(signers=(Bk, Ck), thr=2, lim=5)

cases = [
    ("init accept", minit(), None, init(0, 0), "accept", "accept"),  # multisig.ak:14-15 InitMultiSig: seed input, output at the script with the token and a valid datum, +1 mint (multisig.ak:14-15)
    ("init threshold 1", minit(datum=dat(thr=1)), None, init(0, 0), "accept", "accept"),  # multisig.ak:14-15 threshold 1 of 2 signers, both signed (utils.ak:77)
    ("init duplicate signer", minit(datum=dat(signers=(A, A), thr=2), sigs=(A,)), None, init(0, 0), "accept", "accept"),  # multisig.ak:14-15 duplicate datum signers [A,A] with one signatory: the sweep never consumes the match, both ACCEPT (utils.ak:65-71)
    ("init extra signatory", minit(sigs=(A, Bk, Ck)), None, init(0, 0), "accept", "accept"),  # multisig.ak:14-15 an extra signatory beyond the datum signers (utils.ak:63-73)
    ("init indexed second", mctx([SEED_IN, SEED_IN2], [out(vkey_addr(), 1_000_000), out(script_addr(), 2_000_000, [(OWN, N2, 1)], inl(dat()))], mint((OWN, N2, 1)), [A, Bk], init(1, 1)), None, init(1, 1), "accept", "accept"),  # multisig.ak:14-15 indices 1/1 select the second input and output (validation.ak:144-152)
    ("init unsorted signers", minit(datum=dat(signers=(Bk, A))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 datum signers not in signatory order [B,A] (utils.ak:65-71)
    ("init signer missing", minit(sigs=(A,)), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 a datum signer did not sign (utils.ak:69-71)
    ("init threshold zero", minit(datum=dat(thr=0)), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 threshold 0 (utils.ak:77)
    ("init threshold too high", minit(datum=dat(thr=3)), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 threshold above the signer count (utils.ak:77)
    ("init no signers", minit(datum=dat(signers=(), thr=1), sigs=()), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 no datum signers (utils.ak:77)
    ("init wrong token name", minit(mnt=mint((OWN, N2, 1)), assets=[(OWN, N2, 1)]), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the minted token name is not blake2b_256(cbor(input reference)) (validation.ak:158-159)
    ("init mint quantity 2", minit(mnt=mint((OWN, N, 2))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 minting quantity 2 (validation.ak:158)
    ("init two tokens", minit(mnt=mint((OWN, N, 1), (OWN, N2, 1))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 two tokens minted under the policy (validation.ak:158)
    ("init output lacks token", minit(assets=[]), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the output value lacks the token (validation.ak:160-161)
    ("init other script output", minit(out_addr=script_addr(OTHER_SCRIPT)), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the output sits at another script (validation.ak:154)
    ("init key address output", minit(out_addr=vkey_addr()), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the output sits at a public key address (validation.ak:154)
    ("init output no datum", minit(outdatum=NODATUM), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the output has no datum (validation.ak:147-152)
    ("init output datum hash", minit(outdatum=C.Constr(1, (C.b(bytes(32)),))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the output carries a datum hash (validation.ak:147-152)
    ("init malformed datum", minit(datum=C.Constr(0, (C.i(1), C.i(2), C.i(3)))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the inline datum is not a MultisigDatum (validation.ak:163)
    ("init signer not bytes", minit(datum=C.Constr(0, (C.List((C.b(A), C.i(7))), C.i(1), C.b(FP), C.b(FN), C.i(100)))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 a datum signer is an integer: expect fails, both REJECT (validation.ak:163)
    ("init fund policy not bytes", minit(datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.i(5), C.b(FN), C.i(100)))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the datum fund_policy_id is an integer: expect fails, both REJECT (validation.ak:163)
    ("init limit not int", minit(datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.b(FN), C.b(b"x")))), None, init(0, 0), "reject", "reject"),  # multisig.ak:14-15 the datum spending_limit is bytes: expect fails, both REJECT (validation.ak:163)
    ("init input index range", minit(red=init(3, 0)), None, init(3, 0), "reject", "reject"),  # multisig.ak:14-15 input_index beyond the inputs (validation.ak:144-145)
    ("init output index range", minit(red=init(0, 3)), None, init(0, 3), "reject", "reject"),  # multisig.ak:14-15 output_index beyond the outputs (validation.ak:147-152)
    ("init wrong input index", mctx([SEED_IN, SEED_IN2], [out(script_addr(), 2_000_000, [(OWN, N, 1)], inl(dat()))], M1, [A, Bk], init(1, 0)), None, init(1, 0), "reject", "reject"),  # multisig.ak:14-15 the token name derives from a different input than input_index selects (validation.ak:156)
    ("mint unknown redeemer", minit(red=C.Constr(2, ())), None, C.Constr(2, ()), "reject", "reject"),  # multisig.ak:12-18 a mint redeemer with an unknown constructor (multisig.ak:12-18)
    ("end burn", mctx([SEED_IN], [], BURN, [], END), None, END, "accept", "accept"),  # multisig.ak:17 EndMultiSig burning one token at -1 (validation.ak:175-178)
    ("end burn two", mctx([SEED_IN], [], mint((OWN, N, -1), (OWN, N2, -1)), [], END), None, END, "accept", "accept"),  # multisig.ak:17 EndMultiSig burning two tokens, each -1 (validation.ak:175-178)
    ("end empty mint", mctx([SEED_IN], [], C.Map(()), [], END), None, END, "accept", "accept"),  # multisig.ak:17 EndMultiSig with nothing minted: list.all over no tokens is true, both ACCEPT (validation.ak:175-178)
    ("end other policy", mctx([SEED_IN], [], mint((OWN, N, -1), (OTHER_SCRIPT, b"x", 5)), [], END), None, END, "accept", "accept"),  # multisig.ak:17 EndMultiSig with another policy minted alongside: only own tokens count, both ACCEPT (validation.ak:175-178)
    ("end plus one", mctx([SEED_IN], [], mint((OWN, N, 1)), [], END), None, END, "reject", "reject"),  # multisig.ak:17 EndMultiSig with a +1 mint under the policy (validation.ak:177)
    ("end minus two", mctx([SEED_IN], [], mint((OWN, N, -2)), [], END), None, END, "reject", "reject"),  # multisig.ak:17 EndMultiSig with a -2 burn (validation.ak:177)
    ("end mixed", mctx([SEED_IN], [], mint((OWN, N, -1), (OWN, N2, 1)), [], END), None, END, "reject", "reject"),  # multisig.ak:17 EndMultiSig burning one token and minting another (validation.ak:177)
    ("sign accept", sg(sign(0, 0)), D2, sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 Sign: both signers sign, datum and token carried, funds unchanged (multisig.ak:29-30)
    ("sign threshold 1", sg(sign(0, 0), outputs=[scont(datum=dat(thr=1))], sigs=(Bk,), datum=dat(thr=1)), dat(thr=1), sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 Sign with threshold 1 and one of the signers (utils.ak:88-93)
    ("sign duplicate signers", sg(sign(0, 0), outputs=[scont(datum=dat(signers=(A, A)))], sigs=(A,), datum=dat(signers=(A, A))), dat(signers=(A, A)), sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 Sign with duplicate datum signers [A,A], threshold 2 and one signatory: the per-position count reaches 2, both ACCEPT (utils.ak:88-93)
    ("sign threshold zero present", sg(sign(0, 0), outputs=[scont(datum=dat(thr=0))], sigs=(A,), datum=dat(thr=0)), dat(thr=0), sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 Sign with threshold 0 and one datum signer present (utils.ak:88-93)
    ("sign limit boundary", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 400)])]), D2, sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 funds leave exactly at the spending limit (validation.ak:222)
    ("sign funds grow", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 900)])]), D2, sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 funds increase (validation.ak:222)
    ("sign fund drained within limit", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 90)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 the fund asset leaves entirely within the limit (input holds 90) (validation.ak:218-222)
    ("sign no funds", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "accept", "accept"),  # multisig.ak:29-30 neither side holds the fund asset: 0 <= limit, both ACCEPT (validation.ak:218-222)
    ("sign indexed second", sctx([inp(OTH_TX, 3, vkey_addr(), 1_000_000), OWN_IN], [out(vkey_addr(), 1_000_000), scont()], [A, Bk], sign(1, 1), D2), D2, sign(1, 1), "accept", "accept"),  # multisig.ak:29-30 own input is the second of several, the continuation the second output (validation.ak:189-190)
    ("sign threshold unmet", sg(sign(0, 0), sigs=(A,)), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 only one of two required signers signed (utils.ak:88-93)
    ("sign threshold zero absent", sg(sign(0, 0), outputs=[scont(datum=dat(thr=0))], sigs=(Ck,), datum=dat(thr=0)), dat(thr=0), sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 no datum signer signed with threshold 0 (utils.ak:94-96)
    ("sign limit exceeded", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 399)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 funds leave one above the spending limit (validation.ak:222)
    ("sign fund drained over limit", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 101)])], outputs=[scont(assets=[(OWN, N, 1)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the fund asset leaves entirely, 101 over the limit (validation.ak:218-222)
    ("sign datum changed", sg(sign(0, 0), outputs=[scont(datum=dat(thr=1))]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the continuing datum differs (threshold 1) (validation.ak:210-211)
    ("sign other script", sg(sign(0, 0), outputs=[scont(addr=script_addr(OTHER_SCRIPT))]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the continuing output moves to another script (validation.ak:209)
    ("sign key address", sg(sign(0, 0), outputs=[scont(addr=vkey_addr())]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the continuing output moves to a key address (validation.ak:209)
    ("sign no inline datum", sg(sign(0, 0), outputs=[scont(outdatum=NODATUM)]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the continuing output carries no inline datum (validation.ak:203)
    ("sign output token missing", sg(sign(0, 0), outputs=[scont(assets=[(FP, FN, 500)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the output holds no own-policy token (validation.ak:214)
    ("sign output token two", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 2), (FP, FN, 500)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the output holds the token at quantity 2 (validation.ak:214)
    ("sign output two tokens", sg(sign(0, 0), outputs=[scont(assets=[(OWN, N, 1), (OWN, N2, 1), (FP, FN, 500)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the output holds two own-policy tokens (validation.ak:214)
    ("sign input token missing", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(FP, FN, 500)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the input lacks the output's token (validation.ak:216-217)
    ("sign input key address", sg(sign(0, 0), inputs=[inp(OWN_TX, 0, vkey_addr(), 10_000_000, [(OWN, N, 1), (FP, FN, 500)])]), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 the input sits at a key address (validation.ak:193)
    ("sign no datum", sg(sign(0, 0), nodatum=True), None, sign(0, 0), "reject", "reject"),  # multisig.ak:27 the spent input carries no datum: expect Some fails, both REJECT (multisig.ak:27)
    ("sign wrong input index", sctx([inp(OTH_TX, 3, script_addr(), 1_000_000, [(OWN, N, 1)]), OWN_IN], [scont()], [A, Bk], sign(0, 0), D2), D2, sign(0, 0), "reject", "reject"),  # multisig.ak:29-30 input_index selects a different input than own_ref (validation.ak:189-190)
    ("sign input index range", sg(sign(5, 0)), D2, sign(5, 0), "reject", "reject"),  # multisig.ak:29-30 input_index beyond the inputs (validation.ak:189-190)
    ("sign output index range", sg(sign(0, 5)), D2, sign(0, 5), "reject", "reject"),  # multisig.ak:29-30 output_index beyond the outputs (validation.ak:189-190)
    ("spend unknown redeemer", sg(C.Constr(3, ())), D2, C.Constr(3, ()), "reject", "reject"),  # multisig.ak:28-35 a redeemer with an unknown constructor (multisig.ak:28-35)
    ("sign malformed datum", sg(sign(0, 0), datum=C.Constr(0, (C.i(1),))), C.Constr(0, (C.i(1),)), sign(0, 0), "reject", "reject"),  # multisig.ak:22-27 the spent datum is not a MultisigDatum (multisig.ak:22-27)
    ("sign datum fund name int", sg(sign(0, 0), datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.i(5), C.i(100)))), C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.i(2), C.b(FP), C.i(5), C.i(100))), sign(0, 0), "reject", "reject"),  # multisig.ak:22-27 the spent datum has an integer fund_asset_name (multisig.ak:22-27)
    ("sign datum threshold bytes", sg(sign(0, 0), datum=C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.b(b"2"), C.b(FP), C.b(FN), C.i(100)))), C.Constr(0, (C.List((C.b(A), C.b(Bk))), C.b(b"2"), C.b(FP), C.b(FN), C.i(100))), sign(0, 0), "reject", "reject"),  # multisig.ak:22-27 the spent datum threshold is bytes (multisig.ak:22-27)
    ("update accept", sg(upd(0, 0), outputs=[scont(datum=D_NEW)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "accept", "accept"),  # multisig.ak:31-32 Update: new signers [B,C] all sign with the old threshold met, value unchanged (multisig.ak:31-32)
    ("update ada grows", sg(upd(0, 0), outputs=[scont(datum=D_NEW, lovelace=12_000_000)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "accept", "accept"),  # multisig.ak:31-32 Update raising the lovelace (validation.ak:273)
    ("update limit change", sg(upd(0, 0), outputs=[scont(datum=dat(lim=7))]), D2, upd(0, 0), "accept", "accept"),  # multisig.ak:31-32 Update with a different spending limit and the same signers (validation.ak:284-292)
    ("update ada drops", sg(upd(0, 0), outputs=[scont(datum=D_NEW, lovelace=9_999_999)], sigs=(A, Bk, Ck)), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 Update lowering the lovelace by one (validation.ak:292)
    ("update new signer missing", sg(upd(0, 0), outputs=[scont(datum=D_NEW)]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 a new signer (C) did not sign (utils.ak:69-71)
    ("update old threshold unmet", sg(upd(0, 0), outputs=[scont(datum=D_NEW)], sigs=(Bk, Ck)), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the old threshold is not met (utils.ak:88-96)
    ("update fund policy changed", sg(upd(0, 0), outputs=[scont(datum=dat(fp=OTHER_SCRIPT))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the fund policy changes (validation.ak:273)
    ("update fund name changed", sg(upd(0, 0), outputs=[scont(datum=dat(fn=b"OTHER"))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the fund asset name changes (validation.ak:273)
    ("update new threshold zero", sg(upd(0, 0), outputs=[scont(datum=dat(thr=0))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the new threshold is 0 (utils.ak:77)
    ("update new threshold high", sg(upd(0, 0), outputs=[scont(datum=dat(thr=3))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the new threshold exceeds the new signer count (utils.ak:77)
    ("update new signers unsorted", sg(upd(0, 0), outputs=[scont(datum=dat(signers=(Ck, Bk)))], sigs=(A, Bk, Ck)), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the new signers are unsorted [C,B] (utils.ak:65-71)
    ("update funds changed", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 499)])]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the fund quantity changes: out_tl != in_tl, both REJECT (validation.ak:288)
    ("update extra policy", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (FP, FN, 500), (OTHER_SCRIPT, b"x", 1)])]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 an extra policy appears in the output value (validation.ak:288)
    ("update two tokens", sg(upd(0, 0), outputs=[scont(assets=[(OWN, N, 1), (OWN, N2, 1), (FP, FN, 500)])]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the output holds two own-policy tokens (validation.ak:279)
    ("update input token missing", sg(upd(0, 0), inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N2, 1), (FP, FN, 500)])]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the input lacks the token the output carries (validation.ak:281-282)
    ("update other script", sg(upd(0, 0), outputs=[scont(addr=script_addr(OTHER_SCRIPT))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the output moves to another script (validation.ak:269)
    ("update malformed new datum", sg(upd(0, 0), outputs=[scont(outdatum=inl(C.Constr(0, (C.i(1),))))]), D2, upd(0, 0), "reject", "reject"),  # multisig.ak:31-32 the new datum is not a MultisigDatum (validation.ak:271)
    ("remove accept", sg(rem(0), outputs=[], mnt=BURN), D2, rem(0), "accept", "accept"),  # multisig.ak:33-34 Remove: both signers sign, the token is burnt at -1 (multisig.ak:33-34)
    ("remove other policy mint", sg(rem(0), outputs=[], mnt=mint((OWN, N, -1), (OTHER_SCRIPT, b"x", 3))), D2, rem(0), "accept", "accept"),  # multisig.ak:33-34 Remove while another policy mints alongside (validation.ak:335-337)
    ("remove indexed second", sctx([inp(OTH_TX, 3, vkey_addr(), 1_000_000), OWN_IN], [], [A, Bk], rem(1), D2, BURN), D2, rem(1), "accept", "accept"),  # multisig.ak:33-34 Remove with own input second of several (validation.ak:317-326)
    ("remove no burn", sg(rem(0), outputs=[]), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove without a burn (validation.ak:337)
    ("remove burn two", sg(rem(0), outputs=[], mnt=mint((OWN, N, -2))), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove burning -2 (validation.ak:337)
    ("remove two mint entries", sg(rem(0), outputs=[], mnt=mint((OWN, N, -1), (OWN, N2, -1))), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove with two own-policy entries minted (validation.ak:336)
    ("remove mint plus", sg(rem(0), outputs=[], mnt=mint((OWN, N, 1))), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove minting +1 instead of burning (validation.ak:337)
    ("remove input token two", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 2)])], mnt=BURN), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove where the input holds the token at quantity 2 (validation.ak:333)
    ("remove input two tokens", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, script_addr(), 10_000_000, [(OWN, N, 1), (OWN, N2, 1)])], mnt=BURN), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove where the input holds two own-policy tokens (validation.ak:332)
    ("remove wrong input", sctx([inp(OTH_TX, 3, script_addr(), 1_000_000, [(OWN, N, 1)]), OWN_IN], [], [A, Bk], rem(0), D2, BURN), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove where input_index selects another input (validation.ak:328)
    ("remove key address input", sg(rem(0), outputs=[], inputs=[inp(OWN_TX, 0, vkey_addr(), 10_000_000, [(OWN, N, 1)])], mnt=BURN), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove where the input sits at a key address (validation.ak:317-326)
    ("remove threshold unmet", sg(rem(0), outputs=[], sigs=(A,), mnt=BURN), D2, rem(0), "reject", "reject"),  # multisig.ak:33-34 Remove where the threshold is not met (validation.ak:329)
    ("remove input index range", sg(rem(4), outputs=[], mnt=BURN), D2, rem(4), "reject", "reject"),  # multisig.ak:33-34 Remove with input_index beyond the inputs (validation.ak:326)
    ("rewarding purpose", C.script_context(C.tx_info(tx_id=SEED_TX), R0, C.rewarding_script_info(OWN)), None, R0, "reject", "reject"),  # multisig.ak:38-40 a rewarding purpose reaches else fail (multisig.ak:38-40)
    ("certifying purpose", C.script_context(C.tx_info(tx_id=SEED_TX), R0, C.certifying_script_info(0)), None, R0, "reject", "reject"),  # multisig.ak:38-40 a certifying purpose reaches else fail (multisig.ak:38-40)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
