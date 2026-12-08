# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-060-pyth-crosschain-cardano-components):
#   unit: CU-060-pyth-crosschain-cardano-components
#   original: pyth-network/pyth-crosschain @ 465e8dcb5592c57b4909a6cb933d58d6d6b50a43 : lazer/contracts/cardano/validators/pyth_price.ak
#   fetched blob sha: d91b7c5ea3e0b2f5a1dd80115b9fe8bbfd51dabe (origin: github; bytes fetched at the pinned commit)
#   source sha256: e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 pass 3): the source validator is parameterised over
# pyth_id: StateId, the state-NFT policy id (pyth_price.ak:16). `:- param(pyth_id, policy_id)`
# is bound from this sidecar (SUB-PARAM-1); the battery instantiates pyth_id = 41f4 repeated 14 times.
# (CU-060-pyth-crosschain-cardano-components.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 pass 3: tx_ref_input/3 state lookup,
# out_value_data/2 has_nft_strict, strict decode_data of the Pyth state and its interval windows,
# interval.includes arithmetic, certifying_cert/2 and rewarding_script heads, ed25519 verification
# over sliced Wormhole-framed messages).
# WIRE SHAPE (verified row-by-row against the fetched original pyth_price.ak and the library
# code it calls, message.ak and state.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the handlers take no validator datum; the Pyth state record rides a reference input as an inline datum, pyth_price.ak:23)
#   redeemer: withdraw takes updates: List<ByteArray> (pyth_price.ak:22); publish takes Never (pyth_price.ak:17) and ignores the redeemer
#   state: Pyth Constr 0 [Governance, trusted_signers, deprecated_withdraw_scripts, withdraw_script] (pyth_price.ak:23)
# WIRE-DATUM: none @ pyth_price.ak:22
# WIRE-REDEEMER: list | Constr(tags=0;arity=0) | int @ pyth_price.ak:17-22
#   row 1: pyth_price.ak:121-135 (single real price, signer window before 1000: both ACCEPT)
#   row 2: pyth_price.ak:137-151 (signer window before 500 ends under the range: both REJECT)
#   row 3: pyth_price.ak:153-167 (two real prices under before 10000: both ACCEPT)
#   row 4: pyth_price.ak:169-188 (untrusted signer key: both REJECT)
#   row 5: pyth_price.ak:190-198 (no reference inputs: both REJECT)
#   row 6: pyth_price.ak:200-214 (state output without the NFT: both REJECT)
#   row 7: pyth_price.ak:23-40 (generated signer, one update: both ACCEPT)
#   row 8: pyth_price.ak:27-38 (generated signer, two payloads: both ACCEPT)
#   row 9: pyth_price.ak:27-39 (empty updates list for_each: both ACCEPT)
#   row 10: pyth_price.ak:25 (key credential is not Script(hash): both REJECT)
#   row 11: pyth_price.ak:26,47-58 (neither active nor deprecated script: both REJECT)
#   row 12: pyth_price.ak:52-56 (deprecated script, covering window: both ACCEPT)
#   row 13: pyth_price.ak:52-56 (deprecated script, window ends early: both REJECT)
#   row 14: pyth_price.ak:52-56 (covering window recorded for another script: both REJECT)
#   row 15: pyth_price.ak:52-56 (second deprecated entry matches: both ACCEPT)
#   row 16: pyth_price.ak:27-38 (one corrupted signature among two messages, message.ak:49-54: both REJECT)
#   row 17: pyth_price.ak:32-36 (signature over a different payload, message.ak:49-54: both REJECT)
#   row 18: pyth_price.ak:32-36 (bad magic with valid signature, message.ak:65: both REJECT)
#   row 19: pyth_price.ak:32-36 (payload shorter than size field, message.ak:69: both REJECT)
#   row 20: pyth_price.ak:32-36 (trailing byte after payload, message.ak:60 parser run: both REJECT)
#   row 21: pyth_price.ak:32-36 (message shorter than the header, message.ak:63-72: both REJECT)
#   row 22: pyth_price.ak:32-36 (empty message, message.ak:63-72: both REJECT)
#   row 23: pyth_price.ak:27-38 (empty payload with valid signature: both ACCEPT)
#   row 24: pyth_price.ak:32-36 (key field differs from the signer, message.ak:49-54: both REJECT)
#   row 25: pyth_price.ak:27-38 (second trusted key signs: both ACCEPT)
#   row 26: pyth_price.ak:27-38 (signing key not in trusted signers, message.ak:55: both REJECT)
#   row 27: pyth_price.ak:23-24 (state output at a pubkey address, state.ak:24: both REJECT)
#   row 28: pyth_price.ak:23-24 (state output with a datum hash, state.ak:25: both REJECT)
#   row 29: pyth_price.ak:23-24 (state output without a datum, state.ak:25: both REJECT)
#   row 30: pyth_price.ak:23-24 (unrelated reference input first, state.ak:19-31: both ACCEPT)
#   row 31: pyth_price.ak:23-24 (first NFT output at a pubkey address aborts, state.ak:19-31: both REJECT)
#   row 32: pyth_price.ak:23-24 (first NFT output wins over a later bad one: both ACCEPT)
#   row 33: pyth_price.ak:23-24 (first NFT output wins over a later good one: both REJECT)
#   row 34: pyth_price.ak:23-24 (second asset under the policy, has_nft_strict: both REJECT)
#   row 35: pyth_price.ak:23-24 (another policy token beside the NFT, has_nft_strict: both REJECT)
#   row 36: pyth_price.ak:23-24 (non-strict carrier skipped for a strict one: both ACCEPT)
#   row 37: pyth_price.ak:23-24 (NFT quantity two: both REJECT)
#   row 38: pyth_price.ak:23-24 (other asset name: both REJECT)
#   row 39: pyth_price.ak:23-24 (NFT of another policy: both REJECT)
#   row 40: pyth_price.ak:23-24 (extra lovelace is ignored by has_nft_strict: both ACCEPT)
#   row 41: pyth_price.ak:27-38 (first signer entry for the key expired, message.ak:20: both REJECT)
#   row 42: pyth_price.ak:27-38 (first signer entry for the key valid, message.ak:20: both ACCEPT)
#   row 43: pyth_price.ak:27-38 (window upper exclusive at range end, interval.includes: both REJECT)
#   row 44: pyth_price.ak:27-38 (window upper exclusive one past range end: both ACCEPT)
#   row 45: pyth_price.ak:27-38 (window lower after range start: both REJECT)
#   row 46: pyth_price.ak:27-38 (window lower exclusive at range start: both REJECT)
#   row 47: pyth_price.ak:27-38 (window lower exclusive below range start: both ACCEPT)
#   row 48: pyth_price.ak:27-38 (window with infinite upper bound: both ACCEPT)
#   row 49: pyth_price.ak:27-38 (unbounded window: both ACCEPT)
#   row 50: pyth_price.ak:27-38 (range unbounded above, bounded window: both REJECT)
#   row 51: pyth_price.ak:27-38 (range unbounded above, unbounded window: both ACCEPT)
#   row 52: pyth_price.ak:27-38 (empty signer window: both REJECT)
#   row 53: pyth_price.ak:27-38 (empty validity range is always included: both ACCEPT)
#   row 54: pyth_price.ak:23 (signer window that is an integer fails the Pyth cast: both REJECT)
#   row 55: pyth_price.ak:23 (signer window with bad bound type fails the Pyth cast: both REJECT)
#   row 56: pyth_price.ak:23 (deprecated entry not a window fails the Pyth cast: both REJECT)
#   row 57: pyth_price.ak:23 (governance with non-integer chain fails the Pyth cast: both REJECT)
#   row 58: pyth_price.ak:23 (state datum missing withdraw_script: both REJECT)
#   row 59: pyth_price.ak:23 (state datum is an integer: both REJECT)
#   row 60: pyth_price.ak:22 (integer redeemer, updates is a list: both REJECT)
#   row 61: pyth_price.ak:27-38 (update that is not bytes: both REJECT)
#   row 62: pyth_price.ak:22 (constructor redeemer: both REJECT)
#   row 63: pyth_price.ak:17-20 (RegisterCredential certificate: both ACCEPT)
#   row 64: pyth_price.ak:18 (UnregisterCredential certificate: both REJECT)
#   row 65: pyth_price.ak:18 (DelegateCredential certificate: both REJECT)
#   row 66: pyth_price.ak:18 (RegisterAndDelegateCredential certificate: both REJECT)
#   row 67: pyth_price.ak:18 (RegisterStakePool certificate: both REJECT)
#   row 68: pyth_price.ak:17-20 (handler certificate is the script info payload, listed unregistration ignored: both ACCEPT)
#   row 69: pyth_price.ak:17-20 (handler certificate is the script info payload, listed registration ignored: both REJECT)
#   row 70: pyth_price.ak:42-44 (spending purpose: both REJECT)
#   row 71: pyth_price.ak:42-44 (minting purpose: both REJECT)
#   row 72: pyth_price.ak:42-44 (voting purpose: both REJECT)
#   row 73: pyth_price.ak:42-44 (proposing purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-060 Pyth Lazer price validator (FAITHFUL).

Oracle: pinned original lazer/contracts/cardano/validators/pyth_price.ak @ 465e8dcb
(fetched e5f18e6d... bytes) read together with the library code it calls:
pyth-lazer-cardano lib/pyth/message.ak (parse_and_verify, is_trusted),
lib/parser.ak, lib/types/u16.ak; the contracts package lib/state.ak (find) and
validators/pyth_state.ak (config); aiken-lang/stdlib v3.0.0 cardano/assets.ak
(has_nft_strict), aiken/interval.ak (includes, is_empty) and
cardano/certificate.ak (Certificate constructor order).

Every message is a real Wormhole-style Pyth Lazer update: the signed payload
and the ed25519 key are genuine (rows 1-4 reuse the source's own test_signed_price
and test_signer_pubkey, pyth_price.ak:81-85); the other messages are signed here
with PyNaCl ed25519 over deterministic seeds. The artifact is judged on every row
at default and -O1; the original verdict of each row is derived from the cited source.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
from nacl.signing import SigningKey
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-060-pyth-crosschain-cardano-components"
TAG = "cu060"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

# Deployment: pyth_id = the 28-byte state-NFT policy (pyth_price.ak:16).
PYTH_ID = bytes.fromhex("41f4" * 14)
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
REAL_PAYLOAD = REAL_MSG[102:]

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


def withdraw_purpose(cred=None):
    return C.Constr(C.REWARDING_TAG, (C.Constr(1, (C.b(WITHDRAW),)) if cred is None else cred,))


def wctx(updates, refs, validity=None, cred=None, redeemer=None):
    """Withdraw (rewarding) context: redeemer is the List<ByteArray> of updates."""
    red = C.List(tuple(C.b(u) for u in updates)) if redeemer is None else redeemer
    info = C.tx_info(reference_inputs=refs, tx_id=TXID,
                     validity=TX_RANGE if validity is None else validity)
    return C.script_context(info, red, withdraw_purpose(cred)), red


def row(name, ctxred, orig):
    data, red = ctxred
    return (name, data, None, red, orig, orig)


REG = C.Constr(0, (C.Constr(0, (C.b(KEYHASH),)), C.nothing()))
UNREG = C.Constr(1, (C.Constr(0, (C.b(KEYHASH),)), C.nothing()))
DELEG = C.Constr(2, (C.Constr(0, (C.b(KEYHASH),)), C.Constr(0, (C.b(KEYHASH),))))
REG_DELEG = C.Constr(3, (C.Constr(0, (C.b(KEYHASH),)), C.Constr(0, (C.b(KEYHASH),)), C.i(2_000_000)))
POOL_REG = C.Constr(7, (C.b(KEYHASH), C.b(KEYHASH)))
NEVER = C.Constr(0, ())


def pctx(cert, certs=None, purpose=None):
    """Publish (certifying) context: the certificate rides the ScriptInfo."""
    info = C.tx_info(certificates=[cert] if certs is None else certs, tx_id=TXID)
    si = C.certifying_script_info(0, cert) if purpose is None else purpose
    return C.script_context(info, NEVER, si), NEVER


S1 = [(KEY1, before(1000))]
SIGNED = carrier(S1)

cases = [
    # -- withdraw, the source's own tests (pyth_price.ak:121-214) --
    row("single real price accepts", wctx([REAL_MSG], [carrier([(REAL_KEY, before(1000))])]), "accept"),
    row("signer window ends before the range rejects", wctx([REAL_MSG], [carrier([(REAL_KEY, before(500))])]), "reject"),
    row("two prices accept", wctx([REAL_MSG, REAL_MSG], [carrier([(REAL_KEY, before(10000))])]), "accept"),
    row("untrusted signer key rejects", wctx([REAL_MSG], [carrier([(bytes([0xaa]) * 32, before(10000))])]), "reject"),
    row("no reference inputs rejects", wctx([REAL_MSG], []), "reject"),
    row("state output without the NFT rejects",
        wctx([REAL_MSG], [ref_in(NO_NFT, pyth_state([(REAL_KEY, before(10000))]))]), "reject"),
    # -- withdraw, reading the handler and the library code --
    row("generated signer, one update accepts", wctx([MSG_A], [SIGNED]), "accept"),
    row("generated signer, two payloads accept", wctx([MSG_A, MSG_B], [SIGNED]), "accept"),
    row("no updates accepts", wctx([], [SIGNED]), "accept"),
    row("key credential withdrawal rejects",
        wctx([MSG_A], [SIGNED], cred=C.Constr(0, (C.b(WITHDRAW),))), "reject"),
    row("neither active nor deprecated script rejects",
        wctx([MSG_A], [SIGNED], cred=C.Constr(1, (C.b(ELSEWHERE),))), "reject"),
    row("deprecated script whose window covers the range accepts",
        wctx([MSG_A], [carrier(S1, active=ELSEWHERE, deprecated=[(between(0, 2000), WITHDRAW)])]), "accept"),
    row("deprecated script whose window ends early rejects",
        wctx([MSG_A], [carrier(S1, active=ELSEWHERE, deprecated=[(before(500), WITHDRAW)])]), "reject"),
    row("covering window recorded for another script rejects",
        wctx([MSG_A], [carrier(S1, active=ELSEWHERE, deprecated=[(between(0, 2000), RETIRED)])]), "reject"),
    row("second deprecated entry matches accepts",
        wctx([MSG_A], [carrier(S1, active=ELSEWHERE,
                               deprecated=[(between(0, 2000), RETIRED), (after(0), WITHDRAW)])]), "accept"),
    row("one message with a corrupted signature rejects",
        wctx([MSG_A, message(SK1, PAYLOAD_B, sig=bytes(64))], [SIGNED]), "reject"),
    row("signature over a different payload rejects",
        wctx([message(SK1, PAYLOAD_A, sig=SK1.sign(PAYLOAD_B).signature)], [SIGNED]), "reject"),
    row("bad magic with a valid signature rejects",
        wctx([message(SK1, PAYLOAD_A, magic=bytes.fromhex("c9011a82"))], [SIGNED]), "reject"),
    row("payload shorter than its size field rejects",
        wctx([message(SK1, PAYLOAD_A[:-1], size=len(PAYLOAD_A))], [SIGNED]), "reject"),
    row("payload longer than its size field rejects",
        wctx([message(SK1, PAYLOAD_A, trailing=b"\x00")], [SIGNED]), "reject"),
    row("message shorter than the header rejects", wctx([MSG_A[:60]], [SIGNED]), "reject"),
    row("empty message rejects", wctx([b""], [SIGNED]), "reject"),
    row("empty payload with a valid signature accepts", wctx([message(SK1, b"")], [SIGNED]), "accept"),
    row("signer key on a pubkey shifted by one byte rejects",
        wctx([message(SK1, PAYLOAD_A, key=KEY1[1:] + KEY1[:1])], [SIGNED]), "reject"),
    row("signed by a second key that is trusted accepts",
        wctx([MSG_K2], [carrier([(KEY1, before(1000)), (KEY2, before(1000))])]), "accept"),
    row("signed by a key that is not listed rejects", wctx([MSG_K2], [SIGNED]), "reject"),
    # -- state lookup (lib/state.ak:17-33, assets.has_nft_strict) --
    row("state output at a pubkey address rejects",
        wctx([MSG_A], [ref_in(NFT, pyth_state(S1), addr=key_addr())]), "reject"),
    row("state output with a datum hash rejects",
        wctx([MSG_A], [ref_in(NFT, out_datum=C.Constr(1, (C.b(bytes(32)),)))]), "reject"),
    row("state output without a datum rejects",
        wctx([MSG_A], [ref_in(NFT, out_datum=C.Constr(0, ()))]), "reject"),
    row("unrelated reference input before the state output accepts",
        wctx([MSG_A], [ref_in(NO_NFT, C.i(0), addr=key_addr(), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), "accept"),
    row("first NFT output at a pubkey address aborts the lookup",
        wctx([MSG_A], [ref_in(NFT, pyth_state(S1), addr=key_addr(), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), "reject"),
    row("first NFT output wins over a later bad one",
        wctx([MSG_A], [ref_in(NFT, pyth_state(S1), idx=0), ref_in(NFT, pyth_state(S1), addr=key_addr(), idx=1)]), "accept"),
    row("first NFT output wins over a later good one",
        wctx([MSG_A], [ref_in(NFT, pyth_state([(KEY1, before(500))]), idx=0), ref_in(NFT, pyth_state(S1), idx=1)]), "reject"),
    row("NFT with a second asset of the same policy is not strict",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(STATE_NFT, 1), (b"Pyth Ops", 1)])]), pyth_state(S1))]), "reject"),
    row("NFT beside another policy's token is not strict",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(STATE_NFT, 1)]), (OTHER_POLICY, [(b"x", 1)])]), pyth_state(S1))]), "reject"),
    row("non-strict carrier is skipped for a later strict one",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(STATE_NFT, 1), (b"Pyth Ops", 1)])]), pyth_state([(KEY1, before(500))]), idx=0),
                       ref_in(NFT, pyth_state(S1), idx=1)]), "accept"),
    row("NFT quantity two rejects",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(STATE_NFT, 2)])]), pyth_state(S1))]), "reject"),
    row("other asset name rejects",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(b"Pyth Ops", 1)])]), pyth_state(S1))]), "reject"),
    row("NFT of another policy rejects",
        wctx([MSG_A], [ref_in(value([(OTHER_POLICY, [(STATE_NFT, 1)])]), pyth_state(S1))]), "reject"),
    row("NFT with more lovelace accepts",
        wctx([MSG_A], [ref_in(value([(PYTH_ID, [(STATE_NFT, 1)])], lovelace=50_000_000), pyth_state(S1))]), "accept"),
    # -- trusted signers (message.ak:15-23, interval.includes) --
    row("first entry for the key wins when it is expired",
        wctx([MSG_A], [carrier([(KEY1, before(500)), (KEY1, before(1000))])]), "reject"),
    row("first entry for the key wins when it is valid",
        wctx([MSG_A], [carrier([(KEY1, before(1000)), (KEY1, before(500))])]), "accept"),
    row("signer window upper exclusive at the range end rejects",
        wctx([MSG_A], [carrier([(KEY1, interval(bnd(neg()), bnd(fin(1000), False)))])]), "reject"),
    row("signer window upper exclusive one past the range end accepts",
        wctx([MSG_A], [carrier([(KEY1, interval(bnd(neg()), bnd(fin(1001), False)))])]), "accept"),
    row("signer window starting after the range start rejects",
        wctx([MSG_A], [carrier([(KEY1, between(1, 2000))])]), "reject"),
    row("signer window lower exclusive at the range start rejects",
        wctx([MSG_A], [carrier([(KEY1, interval(bnd(fin(0), False), bnd(fin(2000))))])]), "reject"),
    row("signer window lower exclusive below the range start accepts",
        wctx([MSG_A], [carrier([(KEY1, interval(bnd(fin(-1), False), bnd(fin(2000))))])]), "accept"),
    row("signer window with an infinite upper bound accepts",
        wctx([MSG_A], [carrier([(KEY1, after(0))])]), "accept"),
    row("unbounded signer window accepts", wctx([MSG_A], [carrier([(KEY1, ALWAYS)])]), "accept"),
    row("range unbounded above needs an unbounded signer window",
        wctx([MSG_A], [carrier(S1)], validity=after(0)), "reject"),
    row("range unbounded above under an unbounded signer window accepts",
        wctx([MSG_A], [carrier([(KEY1, ALWAYS)])], validity=after(0)), "accept"),
    row("empty signer window rejects",
        wctx([MSG_A], [carrier([(KEY1, between(2000, 1000))])]), "reject"),
    row("empty validity range is included by any window",
        wctx([MSG_A], [carrier([(KEY1, before(500))])], validity=between(2000, 1000)), "accept"),
    # -- the Pyth cast (pyth_price.ak:23) checks the whole record --
    row("signer window that is an integer rejects",
        wctx([MSG_A], [ref_in(NFT, pyth_state(None, signers_data=C.Map(((C.b(KEY1), C.i(7)),))))]), "reject"),
    row("signer window with a bad bound type rejects",
        wctx([MSG_A], [carrier([(KEY1, interval(bnd(C.Constr(5, ())), bnd(fin(2000))))])]), "reject"),
    row("deprecated entry that is not a window rejects",
        wctx([MSG_A], [ref_in(NFT, pyth_state(S1, deprecated_data=C.Map(((C.i(7), C.b(RETIRED)),))))]), "reject"),
    row("governance with a non-integer chain rejects",
        wctx([MSG_A], [ref_in(NFT, pyth_state(S1, gov=governance(chain=C.b(b"x"))))]), "reject"),
    row("state datum short of withdraw_script rejects",
        wctx([MSG_A], [ref_in(NFT, C.Constr(0, (governance(), C.Map(((C.b(KEY1), before(1000)),)), C.Map(()))))]), "reject"),
    row("state datum that is an integer rejects", wctx([MSG_A], [ref_in(NFT, C.i(0))]), "reject"),
    # -- the redeemer (pyth_price.ak:22) --
    row("integer redeemer rejects", wctx([], [SIGNED], redeemer=C.i(0)), "reject"),
    row("update that is not bytes rejects", wctx([], [SIGNED], redeemer=C.List((C.i(1),))), "reject"),
    row("constructor redeemer rejects", wctx([], [SIGNED], redeemer=C.Constr(0, ())), "reject"),
    # -- publish (pyth_price.ak:17-20) --
    row("register credential certificate accepts", pctx(REG), "accept"),
    row("unregister credential certificate rejects", pctx(UNREG), "reject"),
    row("delegate credential certificate rejects", pctx(DELEG), "reject"),
    row("register and delegate certificate rejects", pctx(REG_DELEG), "reject"),
    row("pool registration certificate rejects", pctx(POOL_REG), "reject"),
    row("registration in the script info beats the transaction list", pctx(REG, certs=[UNREG]), "accept"),
    row("deregistration in the script info loses to a listed registration", pctx(UNREG, certs=[REG]), "reject"),
    # -- every other purpose fails (pyth_price.ak:42-44) --
    row("spending purpose rejects", pctx(REG, purpose=C.spending_script_info(TXID, 0)), "reject"),
    row("minting purpose rejects", pctx(REG, purpose=C.minting_script_info(PYTH_ID)), "reject"),
    row("voting purpose rejects", pctx(REG, purpose=C.voting_script_info()), "reject"),
    row("proposing purpose rejects", pctx(REG, purpose=C.proposing_script_info()), "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
