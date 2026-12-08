# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-060-pyth-crosschain-cardano-components
#   original: pyth-network/pyth-crosschain @ 465e8dcb5592c57b4909a6cb933d58d6d6b50a43 : lazer/contracts/cardano/validators/pyth_price.ak
#   fetched blob sha: d91b7c5ea3e0b2f5a1dd80115b9fe8bbfd51dabe (origin: github; bytes fetched at the pinned commit)
#   source sha256: e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 (== SOURCE.md / .abas header)
# DEPLOYMENT: the source validator is parameterised over pyth_id: StateId, the state-NFT policy id
# (pyth_price.ak:16). The battery binds PythId = 41f4 repeated 14 times (the source's own test_pyth_id,
# pyth_price.ak:111) through the --params sidecar, generated at runtime below.
# LIBRARY: the handlers call modules outside the pinned snapshot. The pyth and pyth/message modules are the
# aiken.lock-pinned dependency pyth-network/pyth-lazer-cardano (aiken.toml: version main), read at revision
# 217b5917228b17f015719b27dd616a75ad6bd800 (the head of main when aiken.lock was generated): lib/pyth.ak:24-36
# (Governance, Pyth), lib/pyth/message.ak:15-23,43-72 (is_trusted, parse_and_verify), lib/parser.ak:25-28,64-70
# (run, bytes), lib/types/u16.ak:27-29 (from_le). lib/state.ak:17-33 (find) and validators/pyth_state.ak:14-15
# (config) are in the pinned snapshot. aiken-lang/stdlib v3.0.0: assets.ak:299-316 (has_nft_strict),
# interval.ak:388-411 (is_empty), :653-664 (includes), :823-879 (compare_bound). Rows 1-6 are the source's own
# tests (pyth_price.ak:121-214, test_signed_price and test_signer_pubkey, :81-85); the other messages are
# signed here with PyNaCl ed25519 over fixed seeds.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the handlers take no validator datum; the Pyth state record rides a reference input as an inline datum, pyth_price.ak:23)
#   redeemer: pyth_price.ak:22-22 KIND withdraw updates: List<ByteArray>; publish takes Never and ignores the redeemer (pyth_price.ak:17)
# WIRE-DATUM: none @ pyth_price.ak:22
# WIRE-REDEEMER: list|Constr(tags=0;arity=0)|int @ pyth_price.ak:17-22
#   row 1: pyth_price.ak:121-135
#   row 2: pyth_price.ak:137-151
#   row 3: pyth_price.ak:153-167
#   row 4: pyth_price.ak:169-188
#   row 5: pyth_price.ak:190-198
#   row 6: pyth_price.ak:200-214
#   row 7: pyth_price.ak:23-40
#   row 8: pyth_price.ak:27-38
#   row 9: pyth_price.ak:27-39
#   row 10: pyth_price.ak:25
#   row 11: pyth_price.ak:26
#   row 12: pyth_price.ak:52-56
#   row 13: pyth_price.ak:52-56
#   row 14: pyth_price.ak:52-56
#   row 15: pyth_price.ak:52-56
#   row 16: pyth_price.ak:27-38
#   row 17: pyth_price.ak:32-36
#   row 18: pyth_price.ak:32-36
#   row 19: pyth_price.ak:32-36
#   row 20: pyth_price.ak:32-36
#   row 21: pyth_price.ak:32-36
#   row 22: pyth_price.ak:32-36
#   row 23: pyth_price.ak:27-38
#   row 24: pyth_price.ak:32-36
#   row 25: pyth_price.ak:27-38
#   row 26: pyth_price.ak:27-38
#   row 27: pyth_price.ak:23-24
#   row 28: pyth_price.ak:23-24
#   row 29: pyth_price.ak:23-24
#   row 30: pyth_price.ak:23-24
#   row 31: pyth_price.ak:23-24
#   row 32: pyth_price.ak:23-24
#   row 33: pyth_price.ak:23-24
#   row 34: pyth_price.ak:23-24
#   row 35: pyth_price.ak:23-24
#   row 36: pyth_price.ak:23-24
#   row 37: pyth_price.ak:23-24
#   row 38: pyth_price.ak:23-24
#   row 39: pyth_price.ak:23-24
#   row 40: pyth_price.ak:23-24
#   row 41: pyth_price.ak:27-38
#   row 42: pyth_price.ak:27-38
#   row 43: pyth_price.ak:27-38
#   row 44: pyth_price.ak:27-38
#   row 45: pyth_price.ak:27-38
#   row 46: pyth_price.ak:27-38
#   row 47: pyth_price.ak:27-38
#   row 48: pyth_price.ak:27-38
#   row 49: pyth_price.ak:27-38
#   row 50: pyth_price.ak:27-38
#   row 51: pyth_price.ak:27-38
#   row 52: pyth_price.ak:27-38
#   row 53: pyth_price.ak:27-38
#   row 54: pyth_price.ak:23
#   row 55: pyth_price.ak:23
#   row 56: pyth_price.ak:23
#   row 57: pyth_price.ak:23
#   row 58: pyth_price.ak:23
#   row 59: pyth_price.ak:23
#   row 60: pyth_price.ak:22
#   row 61: pyth_price.ak:27-38
#   row 62: pyth_price.ak:22
#   row 63: pyth_price.ak:17-20
#   row 64: pyth_price.ak:18
#   row 65: pyth_price.ak:18
#   row 66: pyth_price.ak:18
#   row 67: pyth_price.ak:18
#   row 68: pyth_price.ak:17-20
#   row 69: pyth_price.ak:17-20
#   row 70: pyth_price.ak:42-44
#   row 71: pyth_price.ak:42-44
#   row 72: pyth_price.ak:42-44
#   row 73: pyth_price.ak:42-44
#!/usr/bin/env python3
"""Value battery CU-060 Pyth Lazer price validator (adabasic).

Oracle: pinned original lazer/contracts/cardano/validators/pyth_price.ak @ 465e8dcb
(fetched e5f18e6d... bytes) read together with the library code it calls
(see LIBRARY above). Every message is a real Wormhole-framed Pyth Lazer update:
rows 1-4 reuse the source's own test_signed_price and signer key
(pyth_price.ak:81-85); the other messages are signed here with ed25519 over
deterministic seeds. Every row verdict below is read off the source (cite per
row); none is read off the artifact. A hand-built TxInfo feeds the real Plutus
V3 ScriptContext encoding.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=22/22 rej=51/51 disclosed=0 rows=73.
"""
import json as _json
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
from nacl.signing import SigningKey
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-060-pyth-crosschain-cardano-components"
TAG = "cu060"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

# Deployment: pyth_id = the 28-byte state-NFT policy (pyth_price.ak:16).
PYTH_ID = bytes.fromhex("41f4" * 14)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu060.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"PythId": PYTH_ID.hex()}, _f)

STATE_NFT = b"Pyth State"
OTHER_POLICY = bytes.fromhex("77" * 28)
WITHDRAW = bytes.fromhex("3174d2a3" * 7)
RETIRED = bytes.fromhex("9e" * 28)
ELSEWHERE = bytes.fromhex("5a" * 28)
HOME = bytes.fromhex("66" * 28)
KEYHASH = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("bb" * 32)
MAGIC = bytes.fromhex("b9011a82")

# The source's own signed price update and its signer (pyth_price.ak:81-85).
REAL_MSG = bytes.fromhex(
    "b9011a82e5cddee2c1bd364c8c57e1c98a6a28d194afcad410ff412226c8b2ae931ff59a57147cb47c7307afc2a0a1abec4dd7e835a5b7113cf5aeac13a745c6bed6c600"
    "74313a6525edf99936aa1477e94c72bc5cc617b21745f5f03296f3154461f214"
    "1c00"
    "75d3c7931c9773f30a240600010102000000010000e1f50500000000")
REAL_KEY = bytes.fromhex("74313a6525edf99936aa1477e94c72bc5cc617b21745f5f03296f3154461f214")

SK1 = SigningKey(bytes([1]) * 32)
SK2 = SigningKey(bytes([2]) * 32)
KEY1 = bytes(SK1.verify_key)
KEY2 = bytes(SK2.verify_key)
PAYLOAD_A = bytes.fromhex("75d3c793") + bytes(range(24))
PAYLOAD_B = bytes.fromhex("75d3c793") + bytes(range(100, 140))


def message(sk, payload, magic=MAGIC, sig=None, size=None, trailing=b"", key=None):
    """One update: magic(4) sig(64) key(32) u16-le size payload (message.ak:63-72)."""
    signature = sk.sign(payload).signature if sig is None else sig
    vk = bytes(sk.verify_key) if key is None else key
    n = len(payload) if size is None else size
    return magic + signature + vk + n.to_bytes(2, "little") + payload + trailing


MSG_A = message(SK1, PAYLOAD_A)
MSG_B = message(SK1, PAYLOAD_B)
MSG_K2 = message(SK2, PAYLOAD_A)


# ---- Data builders ---------------------------------------------------------
def neg():
    return C.Constr(C.NEG_INF_TAG, ())


def fin(t):
    return C.finite(t)


def pos():
    return C.pos_inf()


def bnd(ext, closed=True):
    return C.bound(ext, closed)


def interval(lo, hi):
    return C.Constr(C.INTERVAL_TAG, (lo, hi))


def before(n):
    return interval(bnd(neg()), bnd(fin(n)))


def after(n):
    return interval(bnd(fin(n)), bnd(pos()))


def between(a, b):
    return interval(bnd(fin(a)), bnd(fin(b)))


ALWAYS = interval(bnd(neg()), bnd(pos()))
TX_RANGE = between(0, 1000)  # interval.between(0, 1000), pyth_price.ak:69


def governance(chain=C.i(1)):
    return C.Constr(0, (C.b(b""), chain, C.b(b""), C.i(0)))


def pyth_state(signers, deprecated=(), active=WITHDRAW, gov=None, signers_data=None,
               deprecated_data=None):
    s = C.Map(tuple((C.b(k), w) for k, w in signers)) if signers_data is None else signers_data
    d = C.Map(tuple((w, C.b(h)) for w, h in deprecated)) if deprecated_data is None else deprecated_data
    return C.Constr(0, (governance() if gov is None else gov, s, d, C.b(active)))


def value(entries=None, lovelace=2_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for policy, names in (entries or []):
        pairs.append((C.b(policy), C.Map(tuple((C.b(n), C.i(q)) for n, q in names))))
    return C.Map(tuple(pairs))


NFT = value([(PYTH_ID, [(STATE_NFT, 1)])])
NO_NFT = value()


def script_addr(h=HOME):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def key_addr(h=KEYHASH):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def ref_in(val, datum=None, addr=None, idx=0, out_datum=None):
    """A reference input; datum is carried inline unless out_datum overrides."""
    od = C.Constr(2, (datum,)) if out_datum is None else out_datum
    out = C.Constr(0, (script_addr() if addr is None else addr, val, od, C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, idx), out))


def carrier(signers, **kw):
    return ref_in(NFT, pyth_state(signers, **kw))


def UL(updates):
    """The withdraw redeemer: List<ByteArray> of updates (pyth_price.ak:22)."""
    return C.List(tuple(C.b(u) for u in updates))


def wctx(red, refs, validity=None, cred=None):
    """Withdraw (rewarding) context: the redeemer is fed by the row."""
    wcred = C.Constr(1, (C.b(WITHDRAW),)) if cred is None else cred
    info = C.tx_info(reference_inputs=refs, tx_id=TXID,
                     validity=TX_RANGE if validity is None else validity)
    return C.script_context(info, red, C.Constr(C.REWARDING_TAG, (wcred,)))


NEVER = C.Constr(0, ())
REG = C.Constr(0, (C.Constr(0, (C.b(KEYHASH),)), C.nothing()))
UNREG = C.Constr(1, (C.Constr(0, (C.b(KEYHASH),)), C.nothing()))
DELEG = C.Constr(2, (C.Constr(0, (C.b(KEYHASH),)), C.Constr(0, (C.b(KEYHASH),))))
REG_DELEG = C.Constr(3, (C.Constr(0, (C.b(KEYHASH),)), C.Constr(0, (C.b(KEYHASH),)), C.i(2_000_000)))
POOL_REG = C.Constr(7, (C.b(KEYHASH), C.b(KEYHASH)))


def pctx(cert, certs=None, purpose=None):
    """Publish (certifying) context: the certificate rides the ScriptInfo."""
    info = C.tx_info(certificates=[cert] if certs is None else certs, tx_id=TXID)
    si = C.certifying_script_info(0, cert) if purpose is None else purpose
    return C.script_context(info, NEVER, si)


S1 = [(KEY1, before(1000))]
SIGNED = carrier(S1)
R_REAL = UL([REAL_MSG])
R_REAL2 = UL([REAL_MSG, REAL_MSG])
R_A = UL([MSG_A])
R_AB = UL([MSG_A, MSG_B])
R_NONE = UL([])
SEVEN = C.Constr(0, (governance(), C.Map(((C.b(KEY1), before(1000)),)), C.Map(())))
CORRUPT = message(SK1, PAYLOAD_B, sig=bytes(64))
WRONGSIG = message(SK1, PAYLOAD_A, sig=SK1.sign(PAYLOAD_B).signature)
BADMAGIC = message(SK1, PAYLOAD_A, magic=bytes.fromhex("c9011a82"))
SHORTP = message(SK1, PAYLOAD_A[:-1], size=len(PAYLOAD_A))
TRAIL = message(SK1, PAYLOAD_A, trailing=b"\x00")
EMPTYP = message(SK1, b"")
SHIFTK = message(SK1, PAYLOAD_A, key=KEY1[1:] + KEY1[:1])
R_CORRUPT = UL([MSG_A, CORRUPT])
R_WRONGSIG = UL([WRONGSIG])
R_BADMAGIC = UL([BADMAGIC])
R_SHORTP = UL([SHORTP])
R_TRAIL = UL([TRAIL])
R_SHORTH = UL([MSG_A[:60]])
R_EMPTYM = UL([b""])
R_EMPTYP = UL([EMPTYP])
R_SHIFTK = UL([SHIFTK])
R_K2 = UL([MSG_K2])
SK_ASSETS = value([(PYTH_ID, [(STATE_NFT, 1), (b"Pyth Ops", 1)])])
KS2 = [(KEY1, before(1000)), (KEY2, before(1000))]
UNKNOWN_KEY = bytes([0xaa]) * 32

cases = [
    # -- withdraw, the source's own tests (pyth_price.ak:121-214) --
    ("single real price accepts", wctx(R_REAL, [carrier([(REAL_KEY, before(1000))])]), None, R_REAL, "accept", "accept"),  # pyth_price.ak:121-135 validate_single_price
    ("signer window ends before the range rejects", wctx(R_REAL, [carrier([(REAL_KEY, before(500))])]), None, R_REAL, "reject", "reject"),  # pyth_price.ak:137-151 validate_outdated_signer
    ("two prices accept", wctx(R_REAL2, [carrier([(REAL_KEY, before(10000))])]), None, R_REAL2, "accept", "accept"),  # pyth_price.ak:153-167 validate_multiple_prices
    ("untrusted signer key rejects", wctx(R_REAL, [carrier([(UNKNOWN_KEY, before(10000))])]), None, R_REAL, "reject", "reject"),  # pyth_price.ak:169-188 validate_wrong_signer
    ("no reference inputs rejects", wctx(R_REAL, []), None, R_REAL, "reject", "reject"),  # pyth_price.ak:190-198 validate_no_signer_set
    ("state output without the NFT rejects", wctx(R_REAL, [ref_in(NO_NFT, pyth_state([(REAL_KEY, before(10000))]))]), None, R_REAL, "reject", "reject"),  # pyth_price.ak:200-214 validate_missing_nft
    # -- withdraw, reading the handler and the library code --
    ("generated signer, one update accepts", wctx(R_A, [SIGNED]), None, R_A, "accept", "accept"),  # pyth_price.ak:23-40 a genuine signature by a trusted key
    ("generated signer, two payloads accept", wctx(R_AB, [SIGNED]), None, R_AB, "accept", "accept"),  # pyth_price.ak:27-38 every update is verified
    ("no updates accepts", wctx(R_NONE, [SIGNED]), None, R_NONE, "accept", "accept"),  # pyth_price.ak:27-39 list.for_each over an empty list
    ("key credential withdrawal rejects", wctx(R_A, [SIGNED], cred=C.Constr(0, (C.b(WITHDRAW),))), None, R_A, "reject", "reject"),  # pyth_price.ak:25 expect Script(hash) = credential
    ("neither active nor deprecated script rejects", wctx(R_A, [SIGNED], cred=C.Constr(1, (C.b(ELSEWHERE),))), None, R_A, "reject", "reject"),  # pyth_price.ak:26 is_active_withdraw_script (:47-58)
    ("deprecated script whose window covers the range accepts", wctx(R_A, [carrier(S1, active=ELSEWHERE, deprecated=[(between(0, 2000), WITHDRAW)])]), None, R_A, "accept", "accept"),  # pyth_price.ak:52-56 deprecated entry covers the range
    ("deprecated script whose window ends early rejects", wctx(R_A, [carrier(S1, active=ELSEWHERE, deprecated=[(before(500), WITHDRAW)])]), None, R_A, "reject", "reject"),  # pyth_price.ak:52-56 interval.includes fails
    ("covering window recorded for another script rejects", wctx(R_A, [carrier(S1, active=ELSEWHERE, deprecated=[(between(0, 2000), RETIRED)])]), None, R_A, "reject", "reject"),  # pyth_price.ak:52-56 deprecated == hash fails
    ("second deprecated entry matches accepts", wctx(R_A, [carrier(S1, active=ELSEWHERE, deprecated=[(between(0, 2000), RETIRED), (after(0), WITHDRAW)])]), None, R_A, "accept", "accept"),  # pyth_price.ak:52-56 list.any over the deprecated entries
    ("one message with a corrupted signature rejects", wctx(R_CORRUPT, [SIGNED]), None, R_CORRUPT, "reject", "reject"),  # pyth_price.ak:27-38 message.ak:49-54 every update must verify
    ("signature over a different payload rejects", wctx(R_WRONGSIG, [SIGNED]), None, R_WRONGSIG, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:49-54 signature is over the payload
    ("bad magic with a valid signature rejects", wctx(R_BADMAGIC, [SIGNED]), None, R_BADMAGIC, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:65 expect magic
    ("payload shorter than its size field rejects", wctx(R_SHORTP, [SIGNED]), None, R_SHORTP, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:69 parser.bytes(size)
    ("payload longer than its size field rejects", wctx(R_TRAIL, [SIGNED]), None, R_TRAIL, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:60 parser.run needs full consumption
    ("message shorter than the header rejects", wctx(R_SHORTH, [SIGNED]), None, R_SHORTH, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:63-72 header parse fails
    ("empty message rejects", wctx(R_EMPTYM, [SIGNED]), None, R_EMPTYM, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:64 parser.bytes(4) on empty
    ("empty payload with a valid signature accepts", wctx(R_EMPTYP, [SIGNED]), None, R_EMPTYP, "accept", "accept"),  # pyth_price.ak:27-38 a zero-length payload parses and verifies
    ("signer key on a pubkey shifted by one byte rejects", wctx(R_SHIFTK, [SIGNED]), None, R_SHIFTK, "reject", "reject"),  # pyth_price.ak:32-36 message.ak:49-54 the signature fails under another key
    ("signed by a second key that is trusted accepts", wctx(R_K2, [carrier(KS2)]), None, R_K2, "accept", "accept"),  # pyth_price.ak:27-38 message.ak:55 trusted second signer
    ("signed by a key that is not listed rejects", wctx(R_K2, [SIGNED]), None, R_K2, "reject", "reject"),  # pyth_price.ak:27-38 message.ak:55 is_trusted false
    # -- state lookup (lib/state.ak:17-33, assets.has_nft_strict) --
    ("state output at a pubkey address rejects", wctx(R_A, [ref_in(NFT, pyth_state(S1), addr=key_addr())]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 state.ak:24 expect Script(_)
    ("state output with a datum hash rejects", wctx(R_A, [ref_in(NFT, out_datum=C.Constr(1, (C.b(bytes(32)),)))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 state.ak:25 expect InlineDatum
    ("state output without a datum rejects", wctx(R_A, [ref_in(NFT, out_datum=C.Constr(0, ()))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 state.ak:25 expect InlineDatum
    ("unrelated reference input before the state output accepts", wctx(R_A, [ref_in(NO_NFT, C.i(0), addr=key_addr(), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), None, R_A, "accept", "accept"),  # pyth_price.ak:23-24 state.ak:19-31 find_map skips non-NFT inputs
    ("first NFT output at a pubkey address aborts the lookup", wctx(R_A, [ref_in(NFT, pyth_state(S1), addr=key_addr(), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 state.ak:19-31 the first NFT carrier decides
    ("first NFT output wins over a later bad one", wctx(R_A, [ref_in(NFT, pyth_state(S1), idx=0), ref_in(NFT, pyth_state(S1), addr=key_addr(), idx=1)]), None, R_A, "accept", "accept"),  # pyth_price.ak:23-24 state.ak:19-31 find_map stops at the first match
    ("first NFT output wins over a later good one", wctx(R_A, [ref_in(NFT, pyth_state([(KEY1, before(500))]), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 state.ak:19-31 the later carrier is never tried
    ("NFT with a second asset of the same policy is not strict", wctx(R_A, [ref_in(SK_ASSETS, pyth_state(S1))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 assets.has_nft_strict
    ("NFT beside another policy's token is not strict", wctx(R_A, [ref_in(value([(PYTH_ID, [(STATE_NFT, 1)]), (OTHER_POLICY, [(b"x", 1)])]), pyth_state(S1))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 assets.has_nft_strict
    ("non-strict carrier is skipped for a later strict one", wctx(R_A, [ref_in(SK_ASSETS, pyth_state([(KEY1, before(500))]), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), None, R_A, "accept", "accept"),  # pyth_price.ak:23-24 state.ak:22 non-strict carriers are skipped
    ("NFT quantity two rejects", wctx(R_A, [ref_in(value([(PYTH_ID, [(STATE_NFT, 2)])]), pyth_state(S1))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 assets.has_nft_strict quantity one
    ("other asset name rejects", wctx(R_A, [ref_in(value([(PYTH_ID, [(b"Pyth Ops", 1)])]), pyth_state(S1))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 the asset is "Pyth State"
    ("NFT of another policy rejects", wctx(R_A, [ref_in(value([(OTHER_POLICY, [(STATE_NFT, 1)])]), pyth_state(S1))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23-24 the policy is pyth_id
    ("NFT with more lovelace accepts", wctx(R_A, [ref_in(value([(PYTH_ID, [(STATE_NFT, 1)])], lovelace=50_000_000), pyth_state(S1))]), None, R_A, "accept", "accept"),  # pyth_price.ak:23-24 assets.has_nft_strict ignores the lovelace amount
    # -- trusted signers (message.ak:15-23, interval.includes) --
    ("first entry for the key wins when it is expired", wctx(R_A, [carrier([(KEY1, before(500)), (KEY1, before(1000))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 message.ak:20 pairs.get_first
    ("first entry for the key wins when it is valid", wctx(R_A, [carrier([(KEY1, before(1000)), (KEY1, before(500))])]), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 message.ak:20 pairs.get_first
    ("signer window upper exclusive at the range end rejects", wctx(R_A, [carrier([(KEY1, interval(bnd(neg()), bnd(fin(1000), False)))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 interval.includes upper bound normalised to 999
    ("signer window upper exclusive one past the range end accepts", wctx(R_A, [carrier([(KEY1, interval(bnd(neg()), bnd(fin(1001), False)))])]), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes upper bound normalised to 1000
    ("signer window starting after the range start rejects", wctx(R_A, [carrier([(KEY1, between(1, 2000))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 interval.includes lower bound
    ("signer window lower exclusive at the range start rejects", wctx(R_A, [carrier([(KEY1, interval(bnd(fin(0), False), bnd(fin(2000))))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 interval.includes lower bound normalised to 1
    ("signer window lower exclusive below the range start accepts", wctx(R_A, [carrier([(KEY1, interval(bnd(fin(-1), False), bnd(fin(2000))))])]), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes lower bound normalised to 0
    ("signer window with an infinite upper bound accepts", wctx(R_A, [carrier([(KEY1, after(0))])]), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes positive infinity upper
    ("unbounded signer window accepts", wctx(R_A, [carrier([(KEY1, ALWAYS)])]), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes both bounds infinite
    ("range unbounded above needs an unbounded signer window", wctx(R_A, [carrier(S1)], validity=after(0)), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 interval.includes a finite upper cannot cover +inf
    ("range unbounded above under an unbounded signer window accepts", wctx(R_A, [carrier([(KEY1, ALWAYS)])], validity=after(0)), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes +inf covers +inf
    ("empty signer window rejects", wctx(R_A, [carrier([(KEY1, between(2000, 1000))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:27-38 interval.includes is_empty(self)
    ("empty validity range is included by any window", wctx(R_A, [carrier([(KEY1, before(500))])], validity=between(2000, 1000)), None, R_A, "accept", "accept"),  # pyth_price.ak:27-38 interval.includes is_empty(other)
    # -- the Pyth cast (pyth_price.ak:23) checks the whole record --
    ("signer window that is an integer rejects", wctx(R_A, [ref_in(NFT, pyth_state(None, signers_data=C.Map(((C.b(KEY1), C.i(7)),))))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth checks every signer entry
    ("signer window with a bad bound type rejects", wctx(R_A, [carrier([(KEY1, interval(bnd(C.Constr(5, ())), bnd(fin(2000))))])]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth checks the interval bound type
    ("deprecated entry that is not a window rejects", wctx(R_A, [ref_in(NFT, pyth_state(S1, deprecated_data=C.Map(((C.i(7), C.b(RETIRED)),))))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth checks every deprecated entry
    ("governance with a non-integer chain rejects", wctx(R_A, [ref_in(NFT, pyth_state(S1, gov=governance(chain=C.b(b"x"))))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth checks governance.emitter_chain
    ("state datum short of withdraw_script rejects", wctx(R_A, [ref_in(NFT, SEVEN)]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth needs all four fields
    ("state datum that is an integer rejects", wctx(R_A, [ref_in(NFT, C.i(0))]), None, R_A, "reject", "reject"),  # pyth_price.ak:23 expect pyth: Pyth needs a constructor
    # -- the redeemer (pyth_price.ak:22) --
    ("integer redeemer rejects", wctx(C.i(0), [SIGNED]), None, C.i(0), "reject", "reject"),  # pyth_price.ak:22 updates is a List<ByteArray>
    ("update that is not bytes rejects", wctx(C.List((C.i(1),)), [SIGNED]), None, C.List((C.i(1),)), "reject", "reject"),  # pyth_price.ak:27-38 each update is a ByteArray
    ("constructor redeemer rejects", wctx(C.Constr(0, ()), [SIGNED]), None, C.Constr(0, ()), "reject", "reject"),  # pyth_price.ak:22 updates is a List<ByteArray>
    # -- publish (pyth_price.ak:17-20) --
    ("register credential certificate accepts", pctx(REG), None, NEVER, "accept", "accept"),  # pyth_price.ak:17-20 expect RegisterCredential { .. }
    ("unregister credential certificate rejects", pctx(UNREG), None, NEVER, "reject", "reject"),  # pyth_price.ak:18 UnregisterCredential is not RegisterCredential
    ("delegate credential certificate rejects", pctx(DELEG), None, NEVER, "reject", "reject"),  # pyth_price.ak:18 DelegateCredential is not RegisterCredential
    ("register and delegate certificate rejects", pctx(REG_DELEG), None, NEVER, "reject", "reject"),  # pyth_price.ak:18 RegisterAndDelegateCredential is not RegisterCredential
    ("pool registration certificate rejects", pctx(POOL_REG), None, NEVER, "reject", "reject"),  # pyth_price.ak:18 RegisterStakePool is not RegisterCredential
    ("registration in the script info beats the transaction list", pctx(REG, certs=[UNREG]), None, NEVER, "accept", "accept"),  # pyth_price.ak:17-20 the handler certificate is the script info payload
    ("deregistration in the script info loses to a listed registration", pctx(UNREG, certs=[REG]), None, NEVER, "reject", "reject"),  # pyth_price.ak:17-20 the handler certificate is the script info payload
    # -- every other purpose fails (pyth_price.ak:42-44) --
    ("spending purpose rejects", pctx(REG, purpose=C.spending_script_info(TXID, 0)), None, NEVER, "reject", "reject"),  # pyth_price.ak:42-44 else(_) fail
    ("minting purpose rejects", pctx(REG, purpose=C.minting_script_info(PYTH_ID)), None, NEVER, "reject", "reject"),  # pyth_price.ak:42-44 else(_) fail
    ("voting purpose rejects", pctx(REG, purpose=C.voting_script_info()), None, NEVER, "reject", "reject"),  # pyth_price.ak:42-44 else(_) fail
    ("proposing purpose rejects", pctx(REG, purpose=C.proposing_script_info()), None, NEVER, "reject", "reject"),  # pyth_price.ak:42-44 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
