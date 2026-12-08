# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-113-opshin-example-wrapped-token
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/wrapped_token.py
#   fetched blob sha: 03982c22297e10797c0ea21bf24816e24c92beed (origin: github; bytes fetched at the pinned commit)
#   source sha256: e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# wrapped_token.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the validator never reads a spent datum, wrapped_token.py:67-98; the only datum shape it checks is the inline SomeOutputDatum(b"") a locked output must carry, wrapped_token.py:54-56)
#   redeemer: none (the validator takes the three build parameters and the context only, never a redeemer, wrapped_token.py:67-72)
# WIRE-DATUM: Constr(tags=0;arity=0)|none @ wrapped_token.py:67-98
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ wrapped_token.py:67-72
#   row 1: wrapped_token.py:92
#   row 2: wrapped_token.py:11-21
#   row 3: wrapped_token.py:96-98
#   row 4: wrapped_token.py:49-57
#   row 5: wrapped_token.py:11-21
#   row 6: wrapped_token.py:92
#   row 7: wrapped_token.py:51
#   row 8: wrapped_token.py:52
#   row 9: wrapped_token.py:52-56
#   row 10: wrapped_token.py:51
#   row 11: wrapped_token.py:96-98
#   row 12: wrapped_token.py:96-98
#   row 13: wrapped_token.py:92
#   row 14: wrapped_token.py:96-98
#   row 15: wrapped_token.py:92
#   row 16: wrapped_token.py:96-98
#   row 17: wrapped_token.py:54-56
#   row 18: wrapped_token.py:54-56
#   row 19: wrapped_token.py:54-56
#   row 20: wrapped_token.py:5-8
#   row 21: wrapped_token.py:52-56
#   row 22: wrapped_token.py:51
#   row 23: wrapped_token.py:51
#   row 24: wrapped_token.py:52
#   row 25: wrapped_token.py:52
#   row 26: wrapped_token.py:92
#   row 27: wrapped_token.py:17
#   row 28: wrapped_token.py:78-82
#   row 29: wrapped_token.py:96-98
#   row 30: wrapped_token.py:96-98
#   row 31: wrapped_token.py:82
#   row 32: wrapped_token.py:51
#   row 33: wrapped_token.py:11-21
#   row 34: wrapped_token.py:96-98
#   row 35: wrapped_token.py:96-98
#   row 36: wrapped_token.py:54-56
#   row 37: wrapped_token.py:54-56
#   row 38: wrapped_token.py:92
#   row 39: wrapped_token.py:33-39
#   row 40: wrapped_token.py:24-30
#   row 41: wrapped_token.py:51
#   row 42: wrapped_token.py:83-84
#   row 43: wrapped_token.py:83-84
#!/usr/bin/env python3
"""Value battery CU-113 OpShin wrapped token (adabasic).

Oracle: pinned original OpShin/opshin @ 87081774
(examples/smart_contracts/wrapped_token.py, sha256 match per SOURCE.md);
verdicts hand-derived from the source lines cited on each row.
Parameters (:60-66,67-72): token_policy_id cc*28, token_name MILK,
wrapping_factor 1000000, passed as the --params sidecar written below.
One invariant for both purposes (:96-98): (locked - unlocked) * factor ==
minted (b"w" + token_name under the own policy, :92). Minting: own address
= Address(ScriptCredential(policy), NoStakingCredential()) (:74-77,42-43).
Spending: own input by out-ref, script credential, whole address (:78-82,
24-39). Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
import json as _json
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-113-opshin-example-wrapped-token"
TAG = "cu113"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BASE_POL = bytes.fromhex("cc" * 28)
BASE_NAME = b"MILK"
FACTOR = 1_000_000
# Batteries create their own dirs so the reverify gate passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu113.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"TokenPolicyId": BASE_POL.hex(), "TokenName": BASE_NAME.hex(),
                "WrappingFactor": FACTOR}, f)

OWN = bytes.fromhex("dd" * 28)      # the own script hash = own policy id
OTHER = bytes.fromhex("ee" * 28)
FOREIGN = bytes.fromhex("ff" * 28)
STAKE = bytes.fromhex("ab" * 28)
KEY = bytes.fromhex("3a" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
WNAME = b"w" + BASE_NAME


def val(*entries):
    """entries: (policy, name, qty), grouped by policy in first-seen order."""
    order, groups = [], {}
    for pol, name, q in entries:
        if pol not in groups:
            groups[pol] = []
            order.append(pol)
        groups[pol].append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(groups[p]))) for p in order))


def milk(n, pol=BASE_POL, name=BASE_NAME):
    return val((b"", b"", 2_000_000), (pol, name, n))


def script_addr(h=OWN, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


KEY_ADDR = C.ledger_address(KEY)
OWN_ADDR = script_addr()
EMPTY_INLINE = C.Constr(2, (C.b(b""),))
NO_DATUM = C.Constr(0, ())


def out(addr, value, datum=EMPTY_INLINE):
    return C.Constr(0, (addr, value, datum, C.nothing()))


def tin(txid, ix, addr, value, datum=NO_DATUM):
    return C.Constr(0, (C.tx_out_ref(txid, ix), out(addr, value, datum)))


def mint_of(*entries):
    return val(*entries) if entries else None


def mctx(outs, ins=(), mint=None, policy=OWN, purpose=None):
    """Minting context for the own policy."""
    info = C.tx_info(inputs=list(ins), outputs=list(outs), mint=mint)
    si = purpose if purpose is not None else C.minting_script_info(policy)
    return C.script_context(info, C.Constr(0, ()), si)


def sctx(outs, ins, mint=None, own_ref=(TXID, 0), purpose=None):
    """Spending context: the own input is named by own_ref."""
    info = C.tx_info(inputs=list(ins), outputs=list(outs), mint=mint)
    si = purpose if purpose is not None else C.spending_script_info(own_ref[0], own_ref[1], C.Constr(0, ()))
    return C.script_context(info, C.Constr(0, ()), si)


EMPTY_D = C.Constr(0, ())
OWN_IN = tin(TXID, 0, OWN_ADDR, milk(10))
WR = lambda q, pol=OWN, name=WNAME: (pol, name, q)

cases = [
    ("acc-mint-wrap-three", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:92,96-98 (3-0)*1e6 minted under the own policy
    ("acc-mint-burn-two", mctx([], ins=[tin(TXID, 0, OWN_ADDR, milk(2))], mint=val(WR(-2_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:11-21,96-98 (0-2)*1e6 burned
    ("acc-mint-lock-and-unlock-net", mctx([out(OWN_ADDR, milk(5))], ins=[tin(TXID, 0, OWN_ADDR, milk(2))], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:96-98 (5-2)*1e6
    ("acc-mint-outputs-summed", mctx([out(OWN_ADDR, milk(1)), out(OWN_ADDR, milk(2))], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:49-57 every output at the own address is summed
    ("acc-mint-inputs-summed", mctx([], ins=[tin(TXID, 0, OWN_ADDR, milk(1)), tin(TXID2, 1, OWN_ADDR, milk(3))], mint=val(WR(-4_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:11-21 every input at the own address is summed
    ("acc-mint-nothing-moves", mctx([], mint=val(WR(0, name=b"other"))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:92,96-98 0 == 0 (another name minted under the policy so it runs)
    ("acc-mint-foreign-outputs-ignored", mctx([out(OWN_ADDR, milk(3)), out(script_addr(OTHER), milk(9), NO_DATUM), out(KEY_ADDR, milk(9), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:51 outputs at other addresses are neither counted nor datum-checked
    ("acc-mint-other-token-at-address-not-counted", mctx([out(OWN_ADDR, val((b"", b"", 2_000_000), (BASE_POL, BASE_NAME, 3), (FOREIGN, b"zzz", 99)))], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:52 only (token_policy_id, token_name) counts
    ("acc-mint-zero-token-output-needs-datum-but-has-it", mctx([out(OWN_ADDR, val((b"", b"", 2_000_000))), out(OWN_ADDR, milk(3))], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:52-56 an output at the own address without MILK adds 0 and carries the datum
    ("acc-mint-staking-address-not-own", mctx([out(OWN_ADDR, milk(3)), out(script_addr(OWN, STAKE), milk(7), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "accept", "accept"),  # wrapped_token.py:51 the same script with a staking part is a different address
    ("rej-mint-wrong-amount-too-few", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(2_999_999))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 3000000 expected
    ("rej-mint-wrong-amount-too-many", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(3_000_001))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 3000000 expected
    ("rej-mint-nothing-minted", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(0, name=b"other"))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:92,96-98 wMILK absent counts 0
    ("rej-mint-wrong-sign-on-lock", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(-3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 locking requires a positive mint
    ("rej-mint-unwrapped-name", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(3_000_000, name=BASE_NAME))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:92 the minted name is b"w" + token_name
    ("rej-mint-burn-without-burning", mctx([], ins=[tin(TXID, 0, OWN_ADDR, milk(2))], mint=val(WR(0, name=b"other"))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 unlocking 2 needs -2000000
    ("rej-mint-output-without-datum", mctx([out(OWN_ADDR, milk(3), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:54-56 the datum assert fires on every own-address output
    ("rej-mint-output-datum-hash", mctx([out(OWN_ADDR, milk(3), C.Constr(1, (C.b(bytes.fromhex("11" * 32)),)))], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:54-56 a datum hash is not SomeOutputDatum(b"")
    ("rej-mint-output-wrong-inline-datum", mctx([out(OWN_ADDR, milk(3), C.Constr(2, (C.b(b"\x00"),)))], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:54-56 inline b"00" differs from b""
    ("rej-mint-output-inline-unit-datum", mctx([out(OWN_ADDR, milk(3), C.Constr(2, (C.Constr(0, ()),)))], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:5-8,54-56 an inline Constr 0 [] differs from b""
    ("rej-mint-second-output-without-datum", mctx([out(OWN_ADDR, milk(3)), out(OWN_ADDR, val((b"", b"", 2_000_000)), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:52-56 a second own-address output lacks the datum
    ("rej-mint-lock-at-staking-address", mctx([out(script_addr(OWN, STAKE), milk(3), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:51,96-98 tokens at a staked address are not locked here
    ("rej-mint-lock-at-other-script", mctx([out(script_addr(OTHER), milk(3), NO_DATUM)], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:51 tokens at another script are not locked here
    ("rej-mint-wrong-base-policy", mctx([out(OWN_ADDR, milk(3, pol=FOREIGN))], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:52 another policy is not MILK
    ("rej-mint-wrong-base-name", mctx([out(OWN_ADDR, milk(3, name=b"OTHER"))], mint=val(WR(3_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:52 another name is not MILK
    ("rej-mint-wrapped-under-foreign-policy", mctx([out(OWN_ADDR, milk(3))], mint=val(WR(3_000_000, pol=FOREIGN), WR(0, name=b"other"))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:92 the amount is read under the own policy only
    ("rej-mint-unlock-foreign-input-not-counted", mctx([], ins=[tin(TXID, 0, script_addr(OTHER), milk(2))], mint=val(WR(-2_000_000))), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:17 an input at another script is not unlocked from this contract
    ("acc-spend-unwrap-six", sctx([out(OWN_ADDR, milk(4))], [OWN_IN], mint=val(WR(-6_000_000))), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:78-82,96-98 (4-10)*1e6 under the policy of the spent input
    ("acc-spend-neutral-pass-through", sctx([out(OWN_ADDR, milk(10))], [OWN_IN]), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:96-98 (10-10)*1e6 == 0 minted
    ("acc-spend-wrap-while-spending", sctx([out(OWN_ADDR, milk(13))], [OWN_IN], mint=val(WR(3_000_000))), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:96-98 (13-10)*1e6
    ("acc-spend-own-address-with-staking-part", sctx([out(script_addr(OWN, STAKE), milk(4))], [tin(TXID, 0, script_addr(OWN, STAKE), milk(10))], mint=val(WR(-6_000_000))), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:82 own_addr is the spent input's whole address
    ("acc-spend-no-staking-output-not-counted", sctx([out(script_addr(OWN, STAKE), milk(4)), out(OWN_ADDR, milk(50), NO_DATUM)], [tin(TXID, 0, script_addr(OWN, STAKE), milk(10))], mint=val(WR(-6_000_000))), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:51,82 an output at the plain script address is not own, no datum requirement
    ("acc-spend-second-contract-input-counted", sctx([], [OWN_IN, tin(TXID2, 1, OWN_ADDR, milk(5))], mint=val(WR(-15_000_000))), EMPTY_D, EMPTY_D, "accept", "accept"),  # wrapped_token.py:11-21 every input at the own address is unlocked
    ("rej-spend-burn-too-little", sctx([out(OWN_ADDR, milk(4))], [OWN_IN], mint=val(WR(-5_000_000))), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 -6000000 expected
    ("rej-spend-unwrap-without-burn", sctx([out(OWN_ADDR, milk(0))], [OWN_IN]), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:96-98 unlocking 10 with nothing burned
    ("rej-spend-output-missing-datum", sctx([out(OWN_ADDR, milk(4), NO_DATUM)], [OWN_IN], mint=val(WR(-6_000_000))), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:54-56 the locked-back output lacks the datum
    ("rej-spend-output-datum-hash", sctx([out(OWN_ADDR, milk(4), C.Constr(1, (C.b(bytes.fromhex("11" * 32)),)))], [OWN_IN], mint=val(WR(-6_000_000))), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:54-56 a datum hash fails
    ("rej-spend-wrapped-minted-under-other-policy", sctx([out(OWN_ADDR, milk(4))], [OWN_IN], mint=val(WR(-6_000_000, pol=OTHER))), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:92 the burn is read under own_pid, the script hash of the spent input
    ("rej-spend-own-input-at-key-address", sctx([], [tin(TXID, 0, KEY_ADDR, milk(10))]), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:33-39 a key credential is a NameError
    ("rej-spend-own-input-missing", sctx([out(OWN_ADDR, milk(10))], [tin(TXID2, 1, OWN_ADDR, milk(10))]), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:24-30 own_spent_utxo finds no input
    ("rej-spend-contract-at-staking-part-lock-elsewhere", sctx([out(OWN_ADDR, milk(4))], [tin(TXID, 0, script_addr(OWN, STAKE), milk(10))]), EMPTY_D, EMPTY_D, "reject", "reject"),  # wrapped_token.py:51,82,96-98 locked at the plain address counts 0 while 10 are unlocked
    ("rej-rewarding-purpose", sctx([out(OWN_ADDR, milk(3))], [OWN_IN], mint=val(WR(3_000_000)), purpose=C.rewarding_script_info()), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:83-84 Incorrect purpose given
    ("rej-certifying-purpose", sctx([out(OWN_ADDR, milk(3))], [OWN_IN], mint=val(WR(3_000_000)), purpose=C.certifying_script_info()), None, EMPTY_D, "reject", "reject"),  # wrapped_token.py:83-84 Incorrect purpose given
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
