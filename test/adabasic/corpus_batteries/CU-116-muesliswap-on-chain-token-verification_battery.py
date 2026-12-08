# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-116-muesliswap-on-chain-token-verification
#   original: MuesliSwapTeam/onchain-token-verification @ 2714c9955eff7b6f08110949bbdf08b142bffeb7 : onchain_token_verification/contracts/token_trust.py
#   fetched blob sha: 21a4e606ea5ef14668a02200f190631ce4187b78 (origin: swh; bytes fetched at the pinned commit)
#   source sha256: cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# token_trust.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unknown (Registration's field types Token and CIP68Datum are imported from onchain_token_verification/contracts/cip68.py at token_trust.py:1-2; that module and util.py are imported dependencies outside the fetched row bytes and not vendored in the pinned snapshot, so the Token and metadata shapes and the Registration constructor tag are modelled; only field 1 (the signer bytes) is ever read, token_trust.py:22,46)
#   redeemer: none (the validator takes a NoRedeemer it never reads, token_trust.py:15)
# WIRE-DATUM: Constr(tags=0|5;arity=3|1)|int|none @ token_trust.py:5-9
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ token_trust.py:15
#   row 1: token_trust.py:17-19
#   row 2: token_trust.py:46-48
#   row 3: token_trust.py:37-41
#   row 4: token_trust.py:28
#   row 5: token_trust.py:32-35
#   row 6: token_trust.py:28-48
#   row 7: token_trust.py:32
#   row 8: token_trust.py:32
#   row 9: token_trust.py:35-48
#   row 10: token_trust.py:32-33
#   row 11: token_trust.py:28-33
#   row 12: token_trust.py:44-45
#   row 13: token_trust.py:39-41
#   row 14: token_trust.py:46-48
#   row 15: token_trust.py:47
#   row 16: token_trust.py:35-45
#   row 17: token_trust.py:33
#   row 18: token_trust.py:33
#   row 19: token_trust.py:46
#   row 20: token_trust.py:8
#   row 21: token_trust.py:20-25
#   row 22: token_trust.py:29-31
#   row 23: token_trust.py:24
#   row 24: token_trust.py:5-9
#   row 25: token_trust.py:46-48
#   row 26: token_trust.py:37-41
#   row 27: token_trust.py:46-47
#   row 28: token_trust.py:21-23
#   row 29: token_trust.py:32-33
#   row 30: token_trust.py:24
#   row 31: token_trust.py:44-45
#   row 32: token_trust.py:39-41
#   row 33: token_trust.py:46-48
#   row 34: token_trust.py:33
#   row 35: token_trust.py:15
#   row 36: token_trust.py:5-9
#   row 37: token_trust.py:8
#   row 38: token_trust.py:26-27
#   row 39: token_trust.py:26-27
#!/usr/bin/env python3
"""Value battery CU-116 MuesliSwap token trust (adabasic).

Oracle: pinned original MuesliSwapTeam/onchain-token-verification @ 2714c995
(onchain_token_verification/contracts/token_trust.py, sha256 match per
SOURCE.md); verdicts hand-derived from the source lines cited on each row.
The imported helpers (cip68.py, util.py) are outside the fetched bytes and
are modelled: own_address(pid) = Address(Script(pid), no staking part),
resolve_spent_utxo = the input named by the spent out-ref and
policy_id_from_address = the payment credential hash. The datum
Registration { subject, signer, metadata } is read positionally (only field 1
is used). Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-116-muesliswap-on-chain-token-verification"
TAG = "cu116"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

POLICY = bytes.fromhex("0a" * 28)      # minting policy = own script hash
OTHER = bytes.fromhex("0b" * 28)
SIGNER = bytes.fromhex("51" * 28)
SIGNER2 = bytes.fromhex("52" * 28)
STAKE = bytes.fromhex("ab" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
TRUSTED = b"trusted"
DHASH = bytes.fromhex("ee" * 32)


def val(*entries):
    order, groups = [], {}
    for pol, name, q in entries:
        if pol not in groups:
            groups[pol] = []
            order.append(pol)
        groups[pol].append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(groups[p]))) for p in order))


def addr(h=POLICY, stake=None, script=True):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    cred = C.Constr(1, (C.b(h),)) if script else C.pubkey_credential(h)
    return C.Constr(0, (cred, st))


OWN_ADDR = addr()
OTHER_ADDR = addr(OTHER)
SUBJECT = C.Constr(0, (C.b(b"\x01" * 28), C.b(b"tok")))
NOTHING = C.Constr(1, ())


def reg(signer=SIGNER, tag=0):
    return C.Constr(tag, (SUBJECT, C.b(signer), NOTHING))


def inline(d):
    return C.Constr(2, (d,))


def out(a, value, datum_field):
    return C.Constr(0, (a, value, datum_field, C.nothing()))


ADA = (b"", b"", 2_000_000)
TOKEN = val(ADA, (POLICY, TRUSTED, 1))
PLAIN = val(ADA)
NO_DATUM = C.Constr(0, ())
GOOD = inline(reg())
UNIT_R = C.Constr(0, ())
OWN_REF = C.tx_out_ref(TXID, 0)


def mctx(outs, signers=(SIGNER,), mint=None, datums=None, purpose=None):
    info = C.tx_info(outputs=list(outs), signatories=list(signers),
                     mint=mint if mint is not None else val((POLICY, TRUSTED, 1)),
                     datums=datums)
    si = purpose if purpose is not None else C.minting_script_info(POLICY)
    return C.script_context(info, UNIT_R, si)


def sctx(outs, datum=None, signers=(SIGNER,), own_addr=OWN_ADDR, mint=None,
         datums=None, own_ref=(TXID, 0), inputs=None):
    d = reg() if datum is None else datum
    own_in = C.Constr(0, (OWN_REF, out(own_addr, TOKEN, inline(reg() if datum is False else d))))
    info = C.tx_info(inputs=inputs if inputs is not None else [own_in],
                     outputs=list(outs), signatories=list(signers),
                     mint=mint, datums=datums)
    si = C.spending_script_info(own_ref[0], own_ref[1], None if datum is False else d)
    return C.script_context(info, UNIT_R, si)


D_REG = reg()
BY_HASH = C.Map(((C.b(DHASH), reg()),))
HASHED = C.Constr(1, (C.b(DHASH),))

cases = [
    ("acc-mint-token-to-own-address-signer-signs", mctx([out(OWN_ADDR, TOKEN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:17-19,32-33,46-48 token at own_addr, successor signer signs
    ("acc-mint-signer-is-a-minting-policy-key", mctx([out(OWN_ADDR, TOKEN, inline(reg(OTHER)))], signers=[], mint=val((POLICY, TRUSTED, 1), (OTHER, b"x", 1))), None, UNIT_R, "accept", "accept"),  # token_trust.py:46-48 signer in mint.keys()
    ("acc-mint-hash-datum-resolved", mctx([out(OWN_ADDR, TOKEN, HASHED)], datums=BY_HASH), None, UNIT_R, "accept", "accept"),  # token_trust.py:37-41 datum hash resolved in tx_info.data
    ("acc-mint-burn-no-outputs", mctx([], mint=val((POLICY, TRUSTED, -1))), None, UNIT_R, "accept", "accept"),  # token_trust.py:28 loop over no outputs
    ("acc-mint-other-outputs-ignored", mctx([out(OTHER_ADDR, PLAIN, NO_DATUM), out(OWN_ADDR, TOKEN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:32-35 outputs elsewhere without the token need no datum
    ("acc-mint-two-own-outputs-both-valid", mctx([out(OWN_ADDR, TOKEN, GOOD), out(OWN_ADDR, PLAIN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:28-48 every own output is checked
    ("acc-mint-zero-quantity-elsewhere", mctx([out(OTHER_ADDR, val(ADA, (POLICY, TRUSTED, 0)), NO_DATUM), out(OWN_ADDR, TOKEN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:32 only a positive quantity must sit at own_addr
    ("acc-mint-foreign-policy-trusted-name-elsewhere", mctx([out(OTHER_ADDR, val(ADA, (OTHER, TRUSTED, 5)), NO_DATUM), out(OWN_ADDR, TOKEN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:32 the token is (own pid, trusted)
    ("acc-mint-own-output-without-token-still-needs-datum-and-has-it", mctx([out(OWN_ADDR, PLAIN, GOOD)]), None, UNIT_R, "accept", "accept"),  # token_trust.py:35-48 an own-address output with a datum
    ("rej-mint-token-sent-elsewhere", mctx([out(OTHER_ADDR, TOKEN, NO_DATUM)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:32-33 Sending tokens to wrong address
    ("rej-mint-token-split-one-copy-elsewhere", mctx([out(OWN_ADDR, TOKEN, GOOD), out(OTHER_ADDR, TOKEN, NO_DATUM)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:28-33 every output is checked
    ("rej-mint-own-output-no-datum", mctx([out(OWN_ADDR, TOKEN, NO_DATUM)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:44-45 Outputs to contract address need a datum
    ("rej-mint-own-output-hash-unresolved", mctx([out(OWN_ADDR, TOKEN, HASHED)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:39-41,46 data.get(hash, Nothing()) has no signer
    ("rej-mint-successor-signer-unsigned", mctx([out(OWN_ADDR, TOKEN, inline(reg(SIGNER2)))]), None, UNIT_R, "reject", "reject"),  # token_trust.py:46-48 signer neither a signatory nor a mint key
    ("rej-mint-signer-equals-token-name-not-policy", mctx([out(OWN_ADDR, TOKEN, inline(reg(TRUSTED)))], signers=[]), None, UNIT_R, "reject", "reject"),  # token_trust.py:47 mint.keys() are policy ids, not token names
    ("rej-mint-second-own-output-bad", mctx([out(OWN_ADDR, TOKEN, GOOD), out(OWN_ADDR, PLAIN, NO_DATUM)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:35-45 a second own output lacks the datum
    ("rej-mint-token-at-staked-own-address", mctx([out(addr(POLICY, STAKE), TOKEN, GOOD)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:33 the whole Address must equal own_addr
    ("rej-mint-token-at-key-address-same-hash", mctx([out(addr(POLICY, script=False), TOKEN, GOOD)]), None, UNIT_R, "reject", "reject"),  # token_trust.py:33 a key credential is not own_addr
    ("rej-mint-successor-signer-not-bytes", mctx([out(OWN_ADDR, TOKEN, inline(C.Constr(0, (SUBJECT, C.i(5), NOTHING))))]), None, UNIT_R, "reject", "reject"),  # token_trust.py:46 signer is a PubKeyHash
    ("rej-mint-successor-datum-has-one-field", mctx([out(OWN_ADDR, TOKEN, inline(C.Constr(0, (SUBJECT,))))]), None, UNIT_R, "reject", "reject"),  # token_trust.py:8,46 no field 1 to read
    ("acc-spend-continue-with-successor", sctx([out(OWN_ADDR, TOKEN, GOOD)]), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:20-25,28-48 datum signer signs, successor valid
    ("acc-spend-burn-no-outputs", sctx([]), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:29-31 tokens not sent to the contract are burned
    ("acc-spend-own-address-with-staking-part", sctx([out(addr(POLICY, STAKE), TOKEN, GOOD)], own_addr=addr(POLICY, STAKE)), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:24 own_addr is the spent input's whole address
    ("acc-spend-datum-tag-agnostic", sctx([out(OWN_ADDR, TOKEN, GOOD)], datum=reg(tag=5)), reg(tag=5), UNIT_R, "accept", "accept"),  # token_trust.py:5-9,22 field 1 read positionally, no tag check (opshin type_impls.py:596-611)
    ("acc-spend-successor-signer-is-a-mint-key", sctx([out(OWN_ADDR, TOKEN, inline(reg(OTHER)))], mint=val((OTHER, b"x", 1))), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:46-48 signer in mint.keys()
    ("acc-spend-hash-datum-successor", sctx([out(OWN_ADDR, TOKEN, HASHED)], datums=BY_HASH), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:37-41 hash resolved in tx_info.data
    ("acc-spend-successor-signer-differs-but-signs", sctx([out(OWN_ADDR, TOKEN, inline(reg(SIGNER2)))], signers=[SIGNER, SIGNER2]), D_REG, UNIT_R, "accept", "accept"),  # token_trust.py:46-47 successor signer is a signatory
    ("rej-spend-datum-signer-absent", sctx([out(OWN_ADDR, TOKEN, GOOD)], signers=[SIGNER2]), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:21-23 Designated signer is not present
    ("rej-spend-token-moved-to-other-address", sctx([out(OTHER_ADDR, TOKEN, NO_DATUM)]), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:32-33 Sending tokens to wrong address
    ("rej-spend-own-input-missing", sctx([out(OWN_ADDR, TOKEN, GOOD)], own_ref=(TXID2, 3)), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:24 resolve_spent_utxo finds no input
    ("rej-spend-successor-no-datum", sctx([out(OWN_ADDR, TOKEN, NO_DATUM)]), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:44-45 Outputs to contract address need a datum
    ("rej-spend-successor-hash-unresolved", sctx([out(OWN_ADDR, TOKEN, HASHED)]), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:39-41,46 Nothing() has no signer
    ("rej-spend-successor-signer-unsigned", sctx([out(OWN_ADDR, TOKEN, inline(reg(SIGNER2)))]), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:46-48 successor signer neither signs nor mints
    ("rej-spend-token-at-plain-address-while-own-staked", sctx([out(OWN_ADDR, TOKEN, GOOD)], own_addr=addr(POLICY, STAKE)), D_REG, UNIT_R, "reject", "reject"),  # token_trust.py:33 the plain script address is not the staked own_addr
    ("rej-spend-no-datum", sctx([out(OWN_ADDR, TOKEN, GOOD)], datum=False), None, UNIT_R, "reject", "reject"),  # token_trust.py:15,22 the datum is required
    ("rej-spend-datum-not-constr", sctx([out(OWN_ADDR, TOKEN, GOOD)], datum=C.i(7)), C.i(7), UNIT_R, "reject", "reject"),  # token_trust.py:5-9,22 the datum is a Registration
    ("rej-spend-datum-one-field", sctx([out(OWN_ADDR, TOKEN, GOOD)], datum=C.Constr(0, (SUBJECT,))), C.Constr(0, (SUBJECT,)), UNIT_R, "reject", "reject"),  # token_trust.py:8,22 no field 1 (signer)
    ("rej-rewarding-purpose", mctx([out(OWN_ADDR, TOKEN, GOOD)], purpose=C.rewarding_script_info()), None, UNIT_R, "reject", "reject"),  # token_trust.py:26-27 Wrong purpose
    ("rej-certifying-purpose", mctx([out(OWN_ADDR, TOKEN, GOOD)], purpose=C.certifying_script_info()), None, UNIT_R, "reject", "reject"),  # token_trust.py:26-27 Wrong purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
