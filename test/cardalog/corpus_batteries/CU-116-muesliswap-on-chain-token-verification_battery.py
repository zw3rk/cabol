# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-116-muesliswap-on-chain-token-verification):
#   unit: CU-116-muesliswap-on-chain-token-verification
#   original: MuesliSwapTeam/onchain-token-verification @ 2714c9955eff7b6f08110949bbdf08b142bffeb7 : onchain_token_verification/contracts/token_trust.py
#   fetched blob sha: 21a4e606ea5ef14668a02200f190631ce4187b78 (origin: software-heritage; bytes fetched at the pinned commit)
#   source sha256: cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none; the validator carries no parameters (token_trust.py:15).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 2:
# minting and spending clauses, positional datum read via un_constr_fields,
# per-output count_all folds, tx_datum_by_hash, tx_mint_data keys).
# WIRE SHAPE (verified row-by-row against the fetched original token_trust.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Registration Constr [subject Token, signer PubKeyHash, metadata Union[CIP68Datum, Nothing]]
#   (token_trust.py:5-9; OpShin derives the constructor id of an undeclared
#   CONSTR_ID from the class, so any tag is declared; only field 1 is read);
#   successor datums are Registrations too (inline or by datum hash, :35-45);
#   redeemer: _r NoRedeemer @ token_trust.py:15 (ignored Data)
# WIRE-DATUM: Constr(tags=0..4294967295;arity=3) @ token_trust.py:5-9 | none @ token_trust.py:15 | Constr:0:1 (row 22 malformed datum arity 1) @ token_trust.py:5-9
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ token_trust.py:15
#   row 1: token_trust.py:20-25 (Spend: signer signs, no outputs: both ACCEPT)
#   row 2: token_trust.py:28-48 (Spend: the trusted token and a successor datum with a signing signer return to the own address: both ACCEPT)
#   row 3: token_trust.py:21-23 (Spend: the datum signer did not sign: both REJECT)
#   row 4: token_trust.py:32-33 (Spend: the trusted token leaves to another address: both REJECT)
#   row 5: token_trust.py:32 (Spend: a zero quantity of the trusted token elsewhere is not a hit: both ACCEPT)
#   row 6: token_trust.py:32 (Spend: another token name under pid leaves: both ACCEPT)
#   row 7: token_trust.py:32 (Spend: the trusted name under another policy leaves: both ACCEPT)
#   row 8: token_trust.py:35-45 (Spend: an output at the own address without a datum: both REJECT)
#   row 9: token_trust.py:37-41 (Spend: an own-address output whose datum hash has no witness resolves to Nothing: both REJECT)
#   row 10: token_trust.py:37-41 (Spend: an own-address output whose datum hash resolves to a signing Registration: both ACCEPT)
#   row 11: token_trust.py:46-48 (Spend: the resolved successor signer neither signs nor mints: both REJECT)
#   row 12: token_trust.py:46-48 (Spend: the successor signer is another signatory: both ACCEPT)
#   row 13: token_trust.py:46-48 (Spend: the successor signer is a key of the mint field: both ACCEPT)
#   row 14: token_trust.py:46-48 (Spend: the successor signer neither signs nor mints: both REJECT)
#   row 15: token_trust.py:28-48 (Spend: two own-address outputs, the second with a bad successor: both REJECT)
#   row 16: token_trust.py:28-48 (Spend: two identical good own-address outputs, none deduplicated: both ACCEPT)
#   row 17: token_trust.py:33 (Spend: the trusted token goes to the own credential with a staking part: another address, both REJECT)
#   row 18: token_trust.py:35 (Spend: an output at the own credential with a staking part carries no trusted token: not the own address, both ACCEPT)
#   row 19: token_trust.py:46 (Spend: the successor datum has no signer field: both REJECT)
#   row 20: token_trust.py:46 (Spend: the successor signer is an integer: both REJECT)
#   row 21: token_trust.py:15 (Spend: the spent input carries no datum: both REJECT)
#   row 22: token_trust.py:22 (Spend: the spent datum has no signer field: both REJECT)
#   row 23: token_trust.py:24 (Spend: the own reference is not among the inputs: both REJECT)
#   row 24: token_trust.py:24-25 (Spend: the own input is at a key address, so pid is the key hash: no trusted token anywhere, both ACCEPT)
#   row 25: token_trust.py:17-19 (Mint: nothing locked, no outputs: both ACCEPT)
#   row 26: token_trust.py:33 (Mint: the trusted token minted to a key address: both REJECT)
#   row 27: token_trust.py:33-48 (Mint: the trusted token locked at Script(policy) with a signing successor: both ACCEPT)
#   row 28: token_trust.py:46-48 (Mint: the locked successor signer is the minting policy itself (a mint key): both ACCEPT)
#   row 29: token_trust.py:46-48 (Mint: the locked successor signer neither signs nor mints: both REJECT)
#   row 30: token_trust.py:35-45 (Mint: an output at Script(policy) without a datum: both REJECT)
#   row 31: token_trust.py:18,33 (Mint: the trusted token at Script(policy) with a staking part is another address: both REJECT)
#   row 32: token_trust.py:35 (Mint: a staked output at the policy credential without the token is not the own address: both ACCEPT)
#   row 33: token_trust.py:26-27 (A certifying purpose reaches assert False: both REJECT)
#   row 34: token_trust.py:26-27 (A rewarding purpose reaches assert False: both REJECT)
#!/usr/bin/env python3
"""Battery CU-116 MuesliSwap token trust (FAITHFUL on the pinned source).

Oracle: pinned token_trust.py @ 2714c995. One OpShin validator for the
minting and spending purposes; the cip68/util imports are not vendored in
the pinned snapshot (own_address = Script(pid) with no staking part,
policy_id_from_address = the payment credential hash are the earlier
notes on util.py:4-11). Rows use only those two readings.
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
UNIT = "CU-116-muesliswap-on-chain-token-verification"
TAG = "cu116"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

SH = bytes.fromhex("11" * 28)      # the script hash of the spent registry input = pid on spend
P = bytes.fromhex("22" * 28)       # the minting policy id
SIG = bytes.fromhex("a1" * 28)
SIG2 = bytes.fromhex("a2" * 28)
STRANGER = bytes.fromhex("a3" * 28)
OTHER_P = bytes.fromhex("33" * 28)
USER = bytes.fromhex("44" * 28)
TRUSTED = b"trusted"
OWN_TX = bytes.fromhex("0a" * 32)
DHASH = bytes.fromhex("dd" * 32)
STAKE = C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("77" * 28)),)),)),))


def saddr(h, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else stake))


def kaddr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def val(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def reg(signer=SIG, tag=0, arity3=True):
    token = C.Constr(0, (C.b(OTHER_P), C.b(b"TOK")))
    if arity3:
        return C.Constr(tag, (token, C.b(signer) if isinstance(signer, bytes) else signer, C.Constr(1, ())))
    return C.Constr(tag, (token,))


def inl(d):
    return C.Constr(2, (d,))


def out(a, lovelace, assets=(), datum=None):
    return C.Constr(0, (a, val(lovelace, assets), C.Constr(0, ()) if datum is None else datum, C.nothing()))


def inp(a, idx=0, assets=()):
    return C.Constr(0, (C.tx_out_ref(OWN_TX, idx), out(a, 5_000_000, assets)))


def datum_map(*pairs):
    return C.Map(tuple((C.b(h), d) for h, d in pairs))


def mint(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))


def sctx(outputs, sigs=(SIG,), d=None, datums=None, mnt=None, inputs=None, ref=(OWN_TX, 0), nodatum=False):
    d = reg() if d is None else d
    info = C.tx_info(inputs=[inp(saddr(SH))] if inputs is None else inputs, outputs=outputs,
                     signatories=list(sigs), datums=datums, mint=mnt, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, C.Constr(0, ()), C.spending_script_info(ref[0], ref[1], None if nodatum else d))


def mctx(outputs, sigs=(), datums=None, mnt=None):
    info = C.tx_info(outputs=outputs, signatories=list(sigs), datums=datums, mint=mnt, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, C.Constr(0, ()), C.minting_script_info(P))


R0 = C.Constr(0, ())
rows = []


def R(cite, desc, name, data, dt, v):
    rows.append((cite, desc, name, data, dt, R0, v))


D = reg()
TOK = [(SH, TRUSTED, 1)]
# ---- spending ----
R("token_trust.py:20-25", "Spend: signer signs, no outputs: both ACCEPT",
  "spend no outputs", sctx([]), D, "accept")
R("token_trust.py:28-48", "Spend: the trusted token and a successor datum with a signing signer return to the own address: both ACCEPT",
  "spend relock", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg()))]), D, "accept")
R("token_trust.py:21-23", "Spend: the datum signer did not sign: both REJECT",
  "spend unsigned", sctx([], sigs=(STRANGER,)), D, "reject")
R("token_trust.py:32-33", "Spend: the trusted token leaves to another address: both REJECT",
  "spend token leaves", sctx([out(kaddr(USER), 2_000_000, TOK)]), D, "reject")
R("token_trust.py:32", "Spend: a zero quantity of the trusted token elsewhere is not a hit: both ACCEPT",
  "spend token zero", sctx([out(kaddr(USER), 2_000_000, [(SH, TRUSTED, 0)])]), D, "accept")
R("token_trust.py:32", "Spend: another token name under pid leaves: both ACCEPT",
  "spend other name", sctx([out(kaddr(USER), 2_000_000, [(SH, b"other", 4)])]), D, "accept")
R("token_trust.py:32", "Spend: the trusted name under another policy leaves: both ACCEPT",
  "spend other policy", sctx([out(kaddr(USER), 2_000_000, [(OTHER_P, TRUSTED, 4)])]), D, "accept")
R("token_trust.py:35-45", "Spend: an output at the own address without a datum: both REJECT",
  "spend own no datum", sctx([out(saddr(SH), 2_000_000, TOK)]), D, "reject")
R("token_trust.py:37-41", "Spend: an own-address output whose datum hash has no witness resolves to Nothing: both REJECT",
  "spend hash unresolved", sctx([out(saddr(SH), 2_000_000, TOK, C.Constr(1, (C.b(DHASH),)))]), D, "reject")
R("token_trust.py:37-41", "Spend: an own-address output whose datum hash resolves to a signing Registration: both ACCEPT",
  "spend hash resolved", sctx([out(saddr(SH), 2_000_000, TOK, C.Constr(1, (C.b(DHASH),)))], datums=datum_map((DHASH, reg()))), D, "accept")
R("token_trust.py:46-48", "Spend: the resolved successor signer neither signs nor mints: both REJECT",
  "spend hash stranger", sctx([out(saddr(SH), 2_000_000, TOK, C.Constr(1, (C.b(DHASH),)))], datums=datum_map((DHASH, reg(STRANGER)))), D, "reject")
R("token_trust.py:46-48", "Spend: the successor signer is another signatory: both ACCEPT",
  "spend successor other signer", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg(SIG2)))], sigs=(SIG, SIG2)), D, "accept")
R("token_trust.py:46-48", "Spend: the successor signer is a key of the mint field: both ACCEPT",
  "spend successor mint key", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg(OTHER_P)))], mnt=mint((OTHER_P, b"m", 1))), D, "accept")
R("token_trust.py:46-48", "Spend: the successor signer neither signs nor mints: both REJECT",
  "spend successor stranger", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg(STRANGER)))]), D, "reject")
R("token_trust.py:28-48", "Spend: two own-address outputs, the second with a bad successor: both REJECT",
  "spend two outputs one bad", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg())), out(saddr(SH), 2_000_000, (), inl(reg(STRANGER)))]), D, "reject")
R("token_trust.py:28-48", "Spend: two identical good own-address outputs, none deduplicated: both ACCEPT",
  "spend two good outputs", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg())), out(saddr(SH), 2_000_000, TOK, inl(reg()))]), D, "accept")
R("token_trust.py:33", "Spend: the trusted token goes to the own credential with a staking part: another address, both REJECT",
  "spend token staked address", sctx([out(saddr(SH, stake=STAKE), 2_000_000, TOK, inl(reg()))]), D, "reject")
R("token_trust.py:35", "Spend: an output at the own credential with a staking part carries no trusted token: not the own address, both ACCEPT",
  "spend staked no token", sctx([out(saddr(SH, stake=STAKE), 2_000_000)]), D, "accept")
R("token_trust.py:46", "Spend: the successor datum has no signer field: both REJECT",
  "spend successor short datum", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg(arity3=False)))]), D, "reject")
R("token_trust.py:46", "Spend: the successor signer is an integer: both REJECT",
  "spend successor int signer", sctx([out(saddr(SH), 2_000_000, TOK, inl(reg(C.i(5))))]), D, "reject")
R("token_trust.py:15", "Spend: the spent input carries no datum: both REJECT",
  "spend no datum", sctx([], nodatum=True), None, "reject")
R("token_trust.py:22", "Spend: the spent datum has no signer field: both REJECT",
  "spend short datum", sctx([], d=reg(arity3=False)), reg(arity3=False), "reject")
R("token_trust.py:24", "Spend: the own reference is not among the inputs: both REJECT",
  "spend own absent", sctx([], ref=(OWN_TX, 9)), D, "reject")
R("token_trust.py:24-25", "Spend: the own input is at a key address, so pid is the key hash: no trusted token anywhere, both ACCEPT",
  "spend key address input", sctx([], inputs=[inp(kaddr(SH))]), D, "accept")
# ---- minting ----
R("token_trust.py:17-19", "Mint: nothing locked, no outputs: both ACCEPT",
  "mint no outputs", mctx([]), None, "accept")
R("token_trust.py:33", "Mint: the trusted token minted to a key address: both REJECT",
  "mint token to key", mctx([out(kaddr(USER), 2_000_000, [(P, TRUSTED, 1)])], mnt=mint((P, TRUSTED, 1))), None, "reject")
R("token_trust.py:33-48", "Mint: the trusted token locked at Script(policy) with a signing successor: both ACCEPT",
  "mint lock signed", mctx([out(saddr(P), 2_000_000, [(P, TRUSTED, 1)], inl(reg()))], sigs=(SIG,), mnt=mint((P, TRUSTED, 1))), None, "accept")
R("token_trust.py:46-48", "Mint: the locked successor signer is the minting policy itself (a mint key): both ACCEPT",
  "mint lock policy signer", mctx([out(saddr(P), 2_000_000, [(P, TRUSTED, 1)], inl(reg(P)))], mnt=mint((P, TRUSTED, 1))), None, "accept")
R("token_trust.py:46-48", "Mint: the locked successor signer neither signs nor mints: both REJECT",
  "mint lock stranger", mctx([out(saddr(P), 2_000_000, [(P, TRUSTED, 1)], inl(reg(STRANGER)))], mnt=mint((P, TRUSTED, 1))), None, "reject")
R("token_trust.py:35-45", "Mint: an output at Script(policy) without a datum: both REJECT",
  "mint lock no datum", mctx([out(saddr(P), 2_000_000, [(P, TRUSTED, 1)])], mnt=mint((P, TRUSTED, 1))), None, "reject")
R("token_trust.py:18,33", "Mint: the trusted token at Script(policy) with a staking part is another address: both REJECT",
  "mint lock staked", mctx([out(saddr(P, stake=STAKE), 2_000_000, [(P, TRUSTED, 1)], inl(reg()))], sigs=(SIG,), mnt=mint((P, TRUSTED, 1))), None, "reject")
R("token_trust.py:35", "Mint: a staked output at the policy credential without the token is not the own address: both ACCEPT",
  "mint staked no token", mctx([out(saddr(P, stake=STAKE), 2_000_000)]), None, "accept")
R("token_trust.py:26-27", "A certifying purpose reaches assert False: both REJECT",
  "certifying purpose", C.script_context(C.tx_info(tx_id=OWN_TX), R0, C.certifying_script_info(0)), None, "reject")
R("token_trust.py:26-27", "A rewarding purpose reaches assert False: both REJECT",
  "rewarding purpose", C.script_context(C.tx_info(tx_id=OWN_TX), R0, C.rewarding_script_info(P)), None, "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
