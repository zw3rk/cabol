# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-113-opshin-example-wrapped-token):
#   unit: CU-113-opshin-example-wrapped-token
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/wrapped_token.py
#   fetched blob sha: 03982c22297e10797c0ea21bf24816e24c92beed (origin: github; bytes fetched at the pinned commit)
#   source sha256: e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over (token_policy_id,
# token_name, wrapping_factor) (wrapped_token.py:67-71); the build line
# (wrapped_token.py:60-66) names the preprod MILK instance, which the
# battery instantiates: policy ae810731...1099, name "MILK" (4d494c4b),
# factor 1000000. `:- param(token_policy_id, bytes)`, `:- param(token_name,
# bytes)` and `:- param(wrapping_factor, integer)` are bound from this
# sidecar in declaration order (SUB-PARAM-1; deployment configuration,
# never source literals).
# (CU-113-opshin-example-wrapped-token.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: sum_all folds over
# outputs/inputs at the contract address, own_out_ref/3 + tx_input/3 own
# input resolution, tx_mint_qty/4 of append_bytes('w', name), per-output
# empty-inline-datum zero count).
# WIRE SHAPE (verified row-by-row against the fetched original wrapped_token.py):
# ENCODER (original shapes fixing tag/arity/field order):
#   datum: Empty(PlutusData) CONSTR_ID 0 = Constr 0 [] (wrapped_token.py:5-8); never read by the validator
#   redeemer: none read (parameterized 3-virtual-param shape, wrapped_token.py:60-71); the ledger context carries an ignored Data
#   accept rule: (all_locked - all_unlocked) * wrapping_factor == all_minted (wrapped_token.py:96-98),
#     with the per-output inline empty-bytes datum assert (wrapped_token.py:54-56)
# WIRE-DATUM: Constr(tags=0;arity=0) @ wrapped_token.py:5-8 | none @ wrapped_token.py:73-84
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ wrapped_token.py:67-71
#   row 1: wrapped_token.py:96-98 (spend: unlock 5 MILK, burn 5*factor wMILK: both ACCEPT)
#   row 2: wrapped_token.py:96-98 (spend: unlock 5 MILK, burn only 4*factor: both REJECT)
#   row 3: wrapped_token.py:46-57,96-98 (spend: relock 7 MILK against 5 unlocked, mint 2*factor: both ACCEPT)
#   row 4: wrapped_token.py:54-56 (spend: balanced, output at the script address with the Empty datum instead of b"": both REJECT)
#   row 5: wrapped_token.py:54-56 (spend: balanced, output at the script address without datum: both REJECT)
#   row 6: wrapped_token.py:54-56 (spend: balanced, output at the script address with a datum hash: both REJECT)
#   row 7: wrapped_token.py:51-56 (spend: balanced, a MILK-free output at the script address with a wrong datum: both REJECT)
#   row 8: wrapped_token.py:51 (spend: unlocked MILK paid to another address is not locked: both ACCEPT)
#   row 9: wrapped_token.py:50-52 (spend: two identical locking outputs, no deduplication: both ACCEPT)
#   row 10: wrapped_token.py:92 (spend: balanced mint under another policy: both REJECT)
#   row 11: wrapped_token.py:92 (spend: balanced mint of another token name: both REJECT)
#   row 12: wrapped_token.py:96-98 (spend: nothing moves, nothing minted: both ACCEPT)
#   row 13: wrapped_token.py:97 (spend: minted not scaled by the wrapping factor: both REJECT)
#   row 14: wrapped_token.py:51 (spend: lock at the same credential with a staking part is a different address: both REJECT)
#   row 15: wrapped_token.py:35-39 (spend: own input at a key credential, no script policy id: both REJECT)
#   row 16: wrapped_token.py:24-30 (spend: own out-ref not among the inputs: both REJECT)
#   row 17: wrapped_token.py:16-20 (spend: another input at the script address counts as unlocked: both ACCEPT)
#   row 18: wrapped_token.py:17 (spend: a key-address input holding MILK does not count as unlocked: both REJECT)
#   row 19: wrapped_token.py:74-77,96-98 (mint: lock 4 MILK at Address(Script(policy), none), mint 4*factor: both ACCEPT)
#   row 20: wrapped_token.py:96-98 (mint: lock 4 MILK, mint 3*factor: both REJECT)
#   row 21: wrapped_token.py:12-20,96-98 (mint: burn 5*factor against a 5 MILK input at the script address: both ACCEPT)
#   row 22: wrapped_token.py:43,51 (mint: lock at an address with a staking part, not NoStakingCredential: both REJECT)
#   row 23: wrapped_token.py:54-56 (mint: lock with the wrong inline datum: both REJECT)
#   row 24: wrapped_token.py:51 (mint: lock at another script hash: both REJECT)
#   row 25: wrapped_token.py:83-84 (rewarding purpose: both REJECT)
#   row 26: wrapped_token.py:83-84 (voting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-113 OpShin wrapped token (FAITHFUL).

Oracle: pinned examples/smart_contracts/wrapped_token.py @ 87081774.
Minting and spending are valid iff (locked - unlocked) * wrapping_factor
equals the own policy's mint of b"w" ++ token_name, locked/unlocked summed
over the outputs/inputs at the contract address, and every output at that
address carries the inline datum b"".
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
UNIT = "CU-113-opshin-example-wrapped-token"
TAG = "cu113"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

MILK_POLICY = bytes.fromhex("ae810731b5d21c0d182d89c60a1eff7095dffd1c0dce8707a8611099")
MILK = bytes.fromhex("4d494c4b")
WNAME = b"w" + MILK
FACTOR = 1_000_000
SH = bytes.fromhex("33" * 28)
SH_OTHER = bytes.fromhex("34" * 28)
OTHER_POLICY = bytes.fromhex("44" * 28)
KEY = bytes.fromhex("55" * 28)
OWN_TX = bytes.fromhex("aa" * 32)
OTHER_TX = bytes.fromhex("ab" * 32)
TXID = bytes.fromhex("bb" * 32)

SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
SCRIPT_ADDR_OTHER = C.Constr(0, (C.Constr(1, (C.b(SH_OTHER),)), C.nothing()))
SCRIPT_ADDR_STAKED = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.just(C.Constr(0, (C.pubkey_credential(KEY),)))))
KEY_ADDR = C.ledger_address(KEY)
EMPTY_DATUM = C.Constr(0, ())


def milk(n):
    ada = (C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),)))
    if n == 0:
        return C.Map((ada,))
    return C.Map((ada, (C.b(MILK_POLICY), C.Map(((C.b(MILK), C.i(n)),)))))


def inline_empty():
    return C.Constr(2, (C.b(b""),))


def txout(addr, n, dat=None):
    return C.Constr(0, (addr, milk(n), C.Constr(0, ()) if dat is None else dat, C.nothing()))


def lock(addr, n, dat=None):
    return txout(addr, n, inline_empty() if dat is None else dat)


def txin(tx, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


def mint(q, policy=SH, name=WNAME):
    if q == 0:
        return C.Map(())
    return C.Map(((C.b(policy), C.Map(((C.b(name), C.i(q)),))),))


OWN_IN = txin(OWN_TX, 0, txout(SCRIPT_ADDR, 5, inline_empty()))
RED = C.Constr(0, ())


def spend(inputs, outputs, minted, ref=(OWN_TX, 0), dat=EMPTY_DATUM):
    tx = C.tx_info(inputs=list(inputs), outputs=list(outputs), mint=minted, tx_id=TXID)
    return C.script_context(tx, RED, C.spending_script_info(ref[0], ref[1], dat))


def minting(inputs, outputs, minted):
    tx = C.tx_info(inputs=list(inputs), outputs=list(outputs), mint=minted, tx_id=TXID)
    return C.script_context(tx, RED, C.minting_script_info(SH))


def row(name, data, orig, dat=EMPTY_DATUM):
    return (name, data, dat, RED, orig, orig)


cases = [
    row("spend unlock 5 burn 5*factor", spend([OWN_IN], [], mint(-5 * FACTOR)), "accept"),
    row("spend unlock 5 burn 4*factor", spend([OWN_IN], [], mint(-4 * FACTOR)), "reject"),
    row("spend relock 7 mint 2*factor", spend([OWN_IN], [lock(SCRIPT_ADDR, 7)], mint(2 * FACTOR)), "accept"),
    row("spend output with Empty datum instead of b''", spend([OWN_IN], [lock(SCRIPT_ADDR, 7, C.Constr(2, (C.Constr(0, ()),)))], mint(2 * FACTOR)), "reject"),
    row("spend output without datum", spend([OWN_IN], [lock(SCRIPT_ADDR, 7, C.Constr(0, ()))], mint(2 * FACTOR)), "reject"),
    row("spend output with datum hash", spend([OWN_IN], [lock(SCRIPT_ADDR, 7, C.Constr(1, (C.b(bytes.fromhex("12" * 32)),)))], mint(2 * FACTOR)), "reject"),
    row("spend milk-free output with wrong datum", spend([OWN_IN], [lock(SCRIPT_ADDR, 0, C.Constr(0, ()))], mint(-5 * FACTOR)), "reject"),
    row("spend unlocked milk paid elsewhere", spend([OWN_IN], [txout(KEY_ADDR, 5)], mint(-5 * FACTOR)), "accept"),
    row("spend two identical locking outputs", spend([OWN_IN], [lock(SCRIPT_ADDR, 3), lock(SCRIPT_ADDR, 3)], mint(1 * FACTOR)), "accept"),
    row("spend balanced mint under another policy", spend([OWN_IN], [], mint(-5 * FACTOR, policy=OTHER_POLICY)), "reject"),
    row("spend balanced mint of another name", spend([OWN_IN], [], mint(-5 * FACTOR, name=b"wMILK2")), "reject"),
    row("spend nothing moves", spend([txin(OWN_TX, 0, txout(SCRIPT_ADDR, 0, inline_empty()))], [], mint(0)), "accept"),
    row("spend minted not scaled", spend([OWN_IN], [], mint(-5)), "reject"),
    row("spend lock at staked address", spend([OWN_IN], [lock(SCRIPT_ADDR_STAKED, 5)], mint(0)), "reject"),
    row("spend own input at key credential", spend([txin(OWN_TX, 0, txout(KEY_ADDR, 0))], [], mint(0)), "reject"),
    row("spend own out-ref absent", spend([OWN_IN], [], mint(-5 * FACTOR), ref=(OTHER_TX, 9)), "reject"),
    row("spend second script input counts as unlocked", spend([OWN_IN, txin(OTHER_TX, 1, txout(SCRIPT_ADDR, 3, inline_empty()))], [], mint(-8 * FACTOR)), "accept"),
    row("spend key-address input holds milk, not unlocked", spend([OWN_IN, txin(OTHER_TX, 1, txout(KEY_ADDR, 3))], [], mint(-8 * FACTOR)), "reject"),
    row("mint lock 4 mint 4*factor", minting([], [lock(SCRIPT_ADDR, 4)], mint(4 * FACTOR)), "accept", dat=None),
    row("mint lock 4 mint 3*factor", minting([], [lock(SCRIPT_ADDR, 4)], mint(3 * FACTOR)), "reject", dat=None),
    row("mint burn 5*factor against script input", minting([OWN_IN], [], mint(-5 * FACTOR)), "accept", dat=None),
    row("mint lock at staked address", minting([], [lock(SCRIPT_ADDR_STAKED, 4)], mint(4 * FACTOR)), "reject", dat=None),
    row("mint lock with wrong inline datum", minting([], [lock(SCRIPT_ADDR, 4, C.Constr(2, (C.b(b"x"),)))], mint(4 * FACTOR)), "reject", dat=None),
    row("mint lock at another script hash", minting([], [lock(SCRIPT_ADDR_OTHER, 4)], mint(4 * FACTOR)), "reject", dat=None),
    row("rewarding purpose", C.script_context(C.tx_info(tx_id=TXID), RED, C.rewarding_script_info()), "reject", dat=None),
    row("voting purpose", C.script_context(C.tx_info(tx_id=TXID), RED, C.voting_script_info()), "reject", dat=None),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
