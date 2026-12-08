# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-207-gimbalabs-helios-faucet
#   original: gimbalabs/ppbl-2024-helios-examples @ 59037411336a80e8e48555a0b6173aa5ff55dddd : contracts/faucet.hl
#   fetched blob sha: 07b2cbf8241b915e33f630b7ac444c6ff18101e4 (origin: github; bytes fetched at the pinned commit)
#   source sha256: aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# faucet.hl; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: faucet.hl:3-6 KIND struct Datum {withdrawalAmount: Int, faucetTokenName: ByteArray} as a bare 2-item Data list (Helios struct ABI, not a Constr)
#   redeemer: faucet.hl:8-13 KIND enum Redeemer Withdraw {senderPkh, accessTokenName} = Constr 0 with 2 fields (Helios enum ABI)
# WIRE-DATUM: list|Constr(tags=0;arity=2)|none @ faucet.hl:3-6
# WIRE-REDEEMER: Constr(tags=0|1;arity=1|2)|int @ faucet.hl:8-13
#   row 1: faucet.hl:38-53
#   row 2: faucet.hl:21
#   row 3: faucet.hl:44-45
#   row 4: faucet.hl:21
#   row 5: faucet.hl:37
#   row 6: faucet.hl:42-43
#   row 7: faucet.hl:21
#   row 8: faucet.hl:22
#   row 9: faucet.hl:40-46
#   row 10: faucet.hl:40-46
#   row 11: faucet.hl:26-30
#   row 12: faucet.hl:32-36
#   row 13: faucet.hl:37
#   row 14: faucet.hl:43
#   row 15: faucet.hl:38
#   row 16: faucet.hl:38
#   row 17: faucet.hl:39
#   row 18: faucet.hl:37
#   row 19: faucet.hl:37
#   row 20: faucet.hl:44
#   row 21: faucet.hl:44
#   row 22: faucet.hl:45
#   row 23: faucet.hl:45
#   row 24: faucet.hl:43
#   row 25: faucet.hl:46
#   row 26: faucet.hl:32-36
#   row 27: faucet.hl:42
#   row 28: faucet.hl:42-43
#   row 29: faucet.hl:40
#   row 30: faucet.hl:22
#   row 31: faucet.hl:50
#   row 32: faucet.hl:50
#   row 33: faucet.hl:52
#   row 34: faucet.hl:52
#   row 35: faucet.hl:50
#   row 36: faucet.hl:59
#   row 37: faucet.hl:8-13
#   row 38: faucet.hl:35
#   row 39: faucet.hl:37
#   row 40: faucet.hl:5
#   row 41: faucet.hl:4
#   row 42: faucet.hl:5
#   row 43: faucet.hl:3-6
#   row 44: faucet.hl:20
#   row 45: faucet.hl:22
#   row 46: faucet.hl:21
#   row 47: faucet.hl:1
#!/usr/bin/env python3
"""Battery CU-207 Gimbalabs Helios faucet (Wave 3d-3 open-world re-expression).

Oracle: pinned contracts/faucet.hl @ 59037411. The datum is the Helios
struct Datum as a bare 2-item Data list [withdrawalAmount,
faucetTokenName] (faucet.hl:3-6); the redeemer is the single-variant enum
Withdraw = Constr 0 [senderPkh, accessTokenName] (faucet.hl:8-13). Both
token symbols are the empty bytes of the pinned source (faucet.hl:15-16),
so the faucet and the access asset classes live under the empty policy.
main (faucet.hl:18-61): get_current_validator_hash and get_current_input
(faucet.hl:20,22) fail unless the spent input exists at a script address;
Withdraw (faucet.hl:25-58) needs exactly one output locked by the own
script and at least one output sent to the sender (faucet.hl:38-39), reads
four Value.get quantities (faucet.hl:40-43; get errors on an absent asset
class) and requires SPV1 in - out = withdrawalAmount, SPV2 sender head
holds withdrawalAmount, SPV3 sender head holds exactly 1 access token
(faucet.hl:44-46) and SPV4 an inline datum on the continuing output equal
to the spent datum (faucet.hl:47-53); every other redeemer constructor is
`else => false` (faucet.hl:59).

The artifact (open-world AdaBasic SPENDING validator) reads both list
positions, scans for the own input by out-ref, counts the script-locked
and pubkey-sent outputs, and reads each quantity through a presence-
checked lookup.

Dual-verdict rows: each row carries the ORIGINAL's verdict (one
faucet.hl cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
Off-battery (never labelled with an unverified verdict): trailing extra
datum or redeemer fields (the artifact reads positions only), an asset
present with quantity zero, and a duplicated own out-ref in the input
list (ledger-unreachable shapes).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-207-gimbalabs-helios-faucet"
TAG = "cu207"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
SCRIPT = bytes([0x5C]) * 28
OTHER_SCRIPT = bytes([0x5D]) * 28
SENDER = bytes([0x21]) * 28
OTHER_KEY = bytes([0x22]) * 28
FAC = b"FAC"
ACC = b"ACC"
BCC = b"BCC"


def V(assets):
    """assets: list of (policy, token, qty) -> Value map (grouped by policy)."""
    pols = []
    for pol, tok, qty in assets:
        for p in pols:
            if p[0] == pol:
                p[1].append((tok, qty))
                break
        else:
            pols.append((pol, [(tok, qty)]))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks)))
                       for pol, toks in pols))


def pk(h):
    return C.Constr(0, (C.b(h),))


def sc(h):
    return C.Constr(1, (C.b(h),))


def txout(cred, value, datum=None, stake=False):
    stk = (C.just(C.Constr(0, (pk(bytes([0x55]) * 28),)))
           if stake else C.nothing())
    return C.Constr(0, (C.Constr(0, (cred, stk)), value,
                        datum if datum is not None else C.Constr(0, ()),
                        C.nothing()))


def inline(d):
    return C.Constr(2, (d,))


def datum(amount=100, name=FAC):
    return C.List((C.i(amount), C.b(name)))


def red(sender=SENDER, access=ACC):
    return C.Constr(0, (C.b(sender), C.b(access)))


D = datum()
R = red()
FAC_IN = 1000
OWN_VAL = V([(b"", b"", 2_000_000), (b"", FAC, FAC_IN)])


def own_in(cred=None, value=None, ix=0, txid=TXID):
    return C.Constr(0, (C.tx_out_ref(txid, ix),
                        txout(sc(SCRIPT) if cred is None else cred,
                              OWN_VAL if value is None else value, inline(D))))


def contract_out(fac=900, datum_=None, stake=False, script=SCRIPT, extra=(), ada=2_000_000):
    assets = [(b"", b"", ada)] + ([(b"", FAC, fac)] if fac is not None else []) + list(extra)
    return txout(sc(script), V(assets), inline(D) if datum_ is None else datum_, stake=stake)


def sender_out(fac=100, acc=1, who=SENDER, stake=False, script=False, access=ACC):
    assets = [(b"", b"", 1_500_000)]
    if fac is not None:
        assets.append((b"", FAC, fac))
    if acc is not None:
        assets.append((b"", access, acc))
    return txout(sc(who) if script else pk(who), V(assets), stake=stake)


def ctx(redeemer, dat, outputs, inputs=None, purpose=None):
    ins = [own_in()] if inputs is None else inputs
    info = C.tx_info(inputs=ins, outputs=list(outputs))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


GOOD = [contract_out(), sender_out()]
cases = [
    ("acc-honest-withdraw", ctx(R, D, GOOD), D, R, "accept", "accept"),  # faucet.hl:38-53 one contract output, one sender output; in-out = 100 = withdrawalAmount, sender gets 100 and 1 access token, datum returned unchanged inline
    ("acc-sender-output-first", ctx(R, D, [sender_out(), contract_out()]), D, R, "accept", "accept"),  # faucet.hl:21,37 outputs_locked_by and outputs_sent_to filter independently of order
    ("acc-other-withdrawal-amount", ctx(red(), datum(250), [contract_out(750, datum_=inline(datum(250))), sender_out(250)]), datum(250), R, "accept", "accept"),  # faucet.hl:44-45 amount 250 from 1000 leaves 750, sender gets 250
    ("acc-contract-output-staking-part", ctx(R, D, [contract_out(stake=True), sender_out()]), D, R, "accept", "accept"),  # faucet.hl:21 outputs_locked_by tests only the script credential, not the staking part
    ("acc-sender-output-staking-part", ctx(R, D, [contract_out(), sender_out(stake=True)]), D, R, "accept", "accept"),  # faucet.hl:37 outputs_sent_to tests only the pubkey credential
    ("acc-second-sender-output-ignored", ctx(R, D, [contract_out(), sender_out(), sender_out(fac=None, acc=None)]), D, R, "accept", "accept"),  # faucet.hl:42-43 only txOutputsPkh.head is read, a later sender output is irrelevant
    ("acc-foreign-outputs-ignored", ctx(R, D, [txout(pk(OTHER_KEY), V([(b"", b"", 3_000_000)])), contract_out(), txout(sc(OTHER_SCRIPT), V([(b"", b"", 3_000_000)])), sender_out()]), D, R, "accept", "accept"),  # faucet.hl:21,37 outputs at other keys and other scripts are not counted
    ("acc-second-script-input-irrelevant", ctx(R, D, GOOD, inputs=[own_in(ix=7), own_in()]), D, R, "accept", "accept"),  # faucet.hl:22 only get_current_input is read, other inputs even at the own script are not inspected
    ("acc-contract-output-ada-not-checked", ctx(R, D, [contract_out(ada=1), sender_out()]), D, R, "accept", "accept"),  # faucet.hl:40-46 only the faucet asset class is compared, lovelace on the contract output is free
    ("acc-extra-tokens-allowed", ctx(R, D, [contract_out(extra=[(b"", BCC, 5)]), sender_out()]), D, R, "accept", "accept"),  # faucet.hl:40-46 the contract output may carry additional tokens, only the faucet asset class is counted
    ("acc-different-token-name", ctx(R, datum(100, b"XYZ"), [txout(sc(SCRIPT), V([(b"", b"", 2_000_000), (b"", b"XYZ", 900)]), inline(datum(100, b"XYZ"))), txout(pk(SENDER), V([(b"", b"", 1_500_000), (b"", b"XYZ", 100), (b"", ACC, 1)]))], inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), txout(sc(SCRIPT), V([(b"", b"", 2_000_000), (b"", b"XYZ", 1000)]), inline(datum(100, b"XYZ")))))]), datum(100, b"XYZ"), R, "accept", "accept"),  # faucet.hl:26-30 faucetTokenName comes from the datum
    ("acc-redeemer-access-name-other", ctx(red(access=BCC), D, [contract_out(), sender_out(access=BCC)]), D, red(access=BCC), "accept", "accept"),  # faucet.hl:32-36 accessTokenName comes from the redeemer
    ("acc-sender-other-key", ctx(red(sender=OTHER_KEY), D, [contract_out(), sender_out(who=OTHER_KEY)]), D, red(sender=OTHER_KEY), "accept", "accept"),  # faucet.hl:37 senderPkh is the redeemer's key
    ("acc-ada-access-token", ctx(red(access=b""), D, [contract_out(), txout(pk(SENDER), V([(b"", b"", 1), (b"", FAC, 100)]))]), D, red(access=b""), "accept", "accept"),  # faucet.hl:43,46 an empty accessTokenName names the lovelace asset class, the sender output then carries lovelace 1
    ("rej-two-contract-outputs", ctx(R, D, [contract_out(), contract_out(), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:38 txOutputsContract.length == 1 fails
    ("rej-no-contract-output", ctx(R, D, [sender_out()]), D, R, "reject", "reject"),  # faucet.hl:38 no continuing output, length == 0
    ("rej-no-sender-output", ctx(R, D, [contract_out()]), D, R, "reject", "reject"),  # faucet.hl:39 txOutputsPkh.length >= 1 fails
    ("rej-sender-output-at-other-key", ctx(R, D, [contract_out(), sender_out(who=OTHER_KEY)]), D, R, "reject", "reject"),  # faucet.hl:37 outputs_sent_to(senderPkh) finds nothing for another key
    ("rej-sender-hash-as-script-credential", ctx(R, D, [contract_out(), sender_out(script=True)]), D, R, "reject", "reject"),  # faucet.hl:37 an output whose SCRIPT credential has the sender hash is not sent to the pubkey
    ("rej-contract-output-drains-too-much", ctx(R, D, [contract_out(899), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:44 SPV1 in - out = 101 != 100
    ("rej-contract-output-drains-too-little", ctx(R, D, [contract_out(901), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:44 SPV1 in - out = 99 != 100
    ("rej-sender-gets-too-little", ctx(R, D, [contract_out(), sender_out(fac=99)]), D, R, "reject", "reject"),  # faucet.hl:45 SPV2 sender receives 99 != 100
    ("rej-sender-gets-too-much", ctx(R, D, [contract_out(), sender_out(fac=101)]), D, R, "reject", "reject"),  # faucet.hl:45 SPV2 sender receives 101 != 100
    ("rej-no-access-token", ctx(R, D, [contract_out(), sender_out(acc=None)]), D, R, "reject", "reject"),  # faucet.hl:43 the sender output lacks the access token, Value.get errors
    ("rej-two-access-tokens", ctx(R, D, [contract_out(), sender_out(acc=2)]), D, R, "reject", "reject"),  # faucet.hl:46 SPV3 accessTokenPkhOut == 1 fails for 2
    ("rej-wrong-access-token-name", ctx(R, D, [contract_out(), sender_out(access=BCC)]), D, R, "reject", "reject"),  # faucet.hl:32-36,43 the redeemer names ACC but the sender holds only BCC
    ("rej-sender-output-without-faucet-token", ctx(R, D, [contract_out(), sender_out(fac=None)]), D, R, "reject", "reject"),  # faucet.hl:42 the head sender output has no faucet token, Value.get errors
    ("rej-head-sender-output-incomplete", ctx(R, D, [contract_out(), sender_out(fac=None, acc=1), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:42-43 head selects the FIRST sender output, a complete second one does not help
    ("rej-contract-output-without-faucet-token", ctx(R, D, [contract_out(fac=None), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:40 the continuing output has no faucet token, Value.get errors
    ("rej-own-input-without-faucet-token", ctx(R, D, GOOD, inputs=[own_in(value=V([(b"", b"", 2_000_000)]))]), D, R, "reject", "reject"),  # faucet.hl:22,41 the spent input has no faucet token, Value.get errors
    ("rej-datum-changed-amount", ctx(R, D, [contract_out(datum_=inline(datum(101))), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:50 SPV4 datumOut != datumIn
    ("rej-datum-changed-token-name", ctx(R, D, [contract_out(datum_=inline(datum(100, b"OTH"))), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:50 SPV4 datumOut != datumIn, token name differs
    ("rej-continuing-output-datum-hash", ctx(R, D, [contract_out(datum_=C.Constr(1, (C.b(bytes([0xAB]) * 32),))), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:52 a datum-hash output is not Inline
    ("rej-continuing-output-no-datum", ctx(R, D, [contract_out(datum_=C.Constr(0, ())), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:52 a datum-less output is not Inline
    ("rej-continuing-output-datum-extra-field", ctx(R, D, [contract_out(datum_=inline(C.List((C.i(100), C.b(FAC), C.i(0))))), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:50 an inline datum with a third field is not equal to datumIn
    ("rej-redeemer-wrong-tag", ctx(C.Constr(1, (C.b(SENDER), C.b(ACC))), D, GOOD), D, C.Constr(1, (C.b(SENDER), C.b(ACC))), "reject", "reject"),  # faucet.hl:59 the only variant is tag 0, tag 1 hits else => false
    ("rej-redeemer-integer", ctx(C.i(0), D, GOOD), D, C.i(0), "reject", "reject"),  # faucet.hl:8-13 a non-constr redeemer cannot be switched on
    ("rej-redeemer-missing-access-name", ctx(C.Constr(0, (C.b(SENDER),)), D, GOOD), D, C.Constr(0, (C.b(SENDER),)), "reject", "reject"),  # faucet.hl:35 red.accessTokenName is read and the field is absent
    ("rej-redeemer-pkh-not-bytes", ctx(C.Constr(0, (C.i(5), C.b(ACC))), D, GOOD), D, C.Constr(0, (C.i(5), C.b(ACC))), "reject", "reject"),  # faucet.hl:37 red.senderPkh is read as a PubKeyHash and an Integer is not bytes
    ("rej-datum-too-short", ctx(R, C.List((C.i(100),)), GOOD), C.List((C.i(100),)), R, "reject", "reject"),  # faucet.hl:5,29 faucetTokenName is read and a one-item datum list has none
    ("rej-datum-amount-not-integer", ctx(R, C.List((C.b(b"ten"), C.b(FAC))), GOOD), C.List((C.b(b"ten"), C.b(FAC))), R, "reject", "reject"),  # faucet.hl:4,44 withdrawalAmount is read as an Int
    ("rej-datum-name-not-bytes", ctx(R, C.List((C.i(100), C.i(7))), GOOD), C.List((C.i(100), C.i(7))), R, "reject", "reject"),  # faucet.hl:5,29 faucetTokenName is read as a ByteArray
    ("rej-datum-constr-not-list", ctx(R, C.Constr(0, (C.i(100), C.b(FAC))), GOOD), C.Constr(0, (C.i(100), C.b(FAC))), R, "reject", "reject"),  # faucet.hl:3-6 the Helios struct Datum is a bare list, a Constr is not a list
    ("rej-own-input-at-key-address", ctx(R, D, GOOD, inputs=[own_in(cred=pk(SCRIPT))]), D, R, "reject", "reject"),  # faucet.hl:20 get_current_validator_hash fails when the spent input is at a pubkey address
    ("rej-own-input-missing", ctx(R, D, GOOD, inputs=[own_in(ix=3)]), D, R, "reject", "reject"),  # faucet.hl:22 get_current_input finds no input for the ScriptInfo out-ref
    ("rej-contract-output-at-other-script", ctx(R, D, [contract_out(script=OTHER_SCRIPT), sender_out()]), D, R, "reject", "reject"),  # faucet.hl:21 an output at another script hash is not locked by the own validator
    ("rej-minting-purpose", ctx(R, D, GOOD, purpose=C.minting_script_info(bytes([5]) * 28)), D, R, "reject", "reject"),  # faucet.hl:1 spending validator only, get_current_input fails outside spending
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
