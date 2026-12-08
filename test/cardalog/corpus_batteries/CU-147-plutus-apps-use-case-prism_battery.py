# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-147-plutus-apps-use-case-prism):
#   unit: CU-147-plutus-apps-use-case-prism
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs
#   fetched blob sha: 383029d279290627a97c88f7fd4772fc48c95573 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 pass 3): the source validator is parameterised over the
# UserCredential record (StateMachine.hs:49-60). `:- param(holder, pkh)`,
# `:- param(authority, pkh)`, `:- param(cred_sym, bytes)` and
# `:- param(cred_name, bytes)` are bound from this sidecar in declaration
# order (SUB-PARAM-1); the battery instantiates holder = 99*28,
# authority = aa*28, cred_sym = cc*28, cred_name = credname.
# (CU-147-plutus-apps-use-case-prism.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: tx_mint_qty/4 burn, tx_signed_by/2).
# WIRE SHAPE (verified row-by-row against the fetched original StateMachine.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: IDState = Active Constr 0 [] | Revoked Constr 1 [] (StateMachine.hs:36-40)
#   redeemer: IDAction = PresentCredential Constr 0 [] | RevokeCredential Constr 1 [] (StateMachine.hs:42-46)
#   (an integer, an absent datum and a tag-2 redeemer ride the negative rows)
# WIRE-DATUM: Constr(tags=0..1;arity=0) | int @ StateMachine.hs:36-40 | none (row 12 absent datum) @ StateMachine.hs:64
# WIRE-REDEEMER: Constr(tags=0..2;arity=0) | int @ StateMachine.hs:42-46
#   row 1: StateMachine.hs:71-76 (revoke: authority signs and burns the token: both ACCEPT)
#   row 2: StateMachine.hs:73 (revoke: authority among several signers: both ACCEPT)
#   row 3: StateMachine.hs:74 (revoke: nothing minted: both REJECT)
#   row 4: StateMachine.hs:74 (revoke: burn of two units: both REJECT)
#   row 5: StateMachine.hs:74 (revoke: mints one instead of burning: both REJECT)
#   row 6: StateMachine.hs:74 (revoke: burns another token name: both REJECT)
#   row 7: StateMachine.hs:74 (revoke: burns the name under another policy: both REJECT)
#   row 8: StateMachine.hs:73 (revoke: holder signs instead of the authority: both REJECT)
#   row 9: StateMachine.hs:73 (revoke: unsigned: both REJECT)
#   row 10: StateMachine.hs:65-77 (revoke from a Revoked state: both REJECT)
#   row 11: StateMachine.hs:42-46 (unknown redeemer constructor: both REJECT)
#   row 12: StateMachine.hs:64 (absent datum: both REJECT)
#   row 13: StateMachine.hs:36-40 (integer datum: both REJECT)
#   row 14: StateMachine.hs:42-46 (integer redeemer: both REJECT)
#   row 15: StateMachine.hs:66-68 (present: nobody signs: both REJECT)
#   row 16: StateMachine.hs:87-94 (minting purpose twin: both REJECT)
#   row 17: StateMachine.hs:66-69 (present: holder signs, Active re-locked with the same value: both ACCEPT)
#   row 18: StateMachine.hs:66-69 (present: holder among several signers, continuing output first: both ACCEPT)
#   row 19: StateMachine.hs:68 (present: authority signs instead of the holder: both REJECT)
#   row 20: StateMachine.hs:66-69 (present: re-locked lovelace short; via OnChain.hs:132-139: both REJECT)
#   row 21: StateMachine.hs:66-69 (present: credential token not carried over; via OnChain.hs:132-139: both REJECT)
#   row 22: StateMachine.hs:66-69 (present: another asset of the spent value dropped; via OnChain.hs:132-139: both REJECT)
#   row 23: StateMachine.hs:66-69 (present: every asset of the spent value re-locked; via OnChain.hs:132-139: both ACCEPT)
#   row 24: StateMachine.hs:66-69 (present: surplus value re-locked; via OnChain.hs:132-139: both ACCEPT)
#   row 25: StateMachine.hs:66-69 (present: value split over two outputs at the address; via OnChain.hs:132-139: both ACCEPT)
#   row 26: StateMachine.hs:66-69 (present: value paid to another address; via OnChain.hs:132-139: both REJECT)
#   row 27: StateMachine.hs:66-69 (present: no Active datum on any output; via OnChain.hs:132-139: both REJECT)
#   row 28: StateMachine.hs:66-69 (present: Revoked datum on the re-locked output; via OnChain.hs:132-139: both REJECT)
#   row 29: StateMachine.hs:66-69 (present: datum half on a separate output; via OnChain.hs:132-139: both ACCEPT)
#   row 30: StateMachine.hs:66-69 (present: Revoked datum first, Active datum on a later output; via OnChain.hs:132-139: both ACCEPT)
#   row 31: StateMachine.hs:77 (present from a Revoked state: both REJECT)
#   row 32: StateMachine.hs:66-69 (present: two inputs at the own script hash; via OnChain.hs:117-118: both REJECT)
#!/usr/bin/env python3
"""Battery CU-147 Prism credential state machine (FAITHFUL).

Oracle: pinned StateMachine.hs @ dbafa0ffdc. Both live arms are rendered:
(Active, RevokeCredential) (:71-76) and (Active, PresentCredential) (:66-69,
holder signs, the spent value is re-locked at the spent address with an Active
inline datum, read as the two framework halves of OnChain.hs:132-139 exactly
as the CU-146 cell reads them). The constraint checker is not in the pinned
file; that reading is the disclosed family oracle assumption.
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
UNIT = "CU-147-plutus-apps-use-case-prism"
TAG = "cu147"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

AUTH = bytes.fromhex("aa" * 28)
HOLDER = bytes.fromhex("99" * 28)
OTHER = bytes.fromhex("55" * 28)
CRED = bytes.fromhex("cc" * 28)
OTHER_CRED = bytes.fromhex("dd" * 28)
NAME = b"credname"
TXID = bytes.fromhex("ef" * 32)
ACTIVE = C.Constr(0, ())
REVOKED = C.Constr(1, ())
PRESENT = C.Constr(0, ())
REVOKE = C.Constr(1, ())
TOKEN_VALUE = [(CRED, NAME, 1)]


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("33" * 28)),)), C.nothing()))


def txout(assets=(), datum=None):
    d = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (SCRIPT_ADDR, value(2_000_000, assets), d, C.nothing()))


def mint_of(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


def ctx(signers, mint=None, datum=ACTIVE, redeemer=REVOKE, outputs=(), info=None, spent=TOKEN_VALUE, more_inputs=()):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(spent, datum)))
    ti = C.tx_info(inputs=[own, *more_inputs], outputs=list(outputs), signatories=list(signers),
                   mint=mint, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, datum)
    return (C.script_context(ti, redeemer, si), datum, redeemer)


BURN = mint_of((CRED, [(NAME, -1)]))


def row(name, triple, verdict, art=None):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, art or verdict)


cases = [
    row("revoke: authority signs and burns the token", ctx([AUTH], BURN), "accept"),  # StateMachine.hs:71-76
    row("revoke: authority among several signers", ctx([OTHER, AUTH, HOLDER], BURN), "accept"),  # StateMachine.hs:73
    row("revoke: nothing minted", ctx([AUTH]), "reject"),  # StateMachine.hs:74
    row("revoke: burn of two units", ctx([AUTH], mint_of((CRED, [(NAME, -2)]))), "reject"),  # StateMachine.hs:74
    row("revoke: mints one instead of burning", ctx([AUTH], mint_of((CRED, [(NAME, 1)]))), "reject"),  # StateMachine.hs:74
    row("revoke: burns another token name", ctx([AUTH], mint_of((CRED, [(b'other', -1)]))), "reject"),  # StateMachine.hs:74
    row("revoke: burns the name under another policy", ctx([AUTH], mint_of((OTHER_CRED, [(NAME, -1)]))), "reject"),  # StateMachine.hs:74
    row("revoke: holder signs instead of the authority", ctx([HOLDER], BURN), "reject"),  # StateMachine.hs:73
    row("revoke: unsigned", ctx([], BURN), "reject"),  # StateMachine.hs:73
    row("revoke from a Revoked state", ctx([AUTH], BURN, datum=REVOKED), "reject"),  # StateMachine.hs:65-77
    row("unknown redeemer constructor", ctx([AUTH], BURN, redeemer=C.Constr(2, ())), "reject"),  # StateMachine.hs:42-46
    row("absent datum", ctx([AUTH], BURN, datum=None), "reject"),  # StateMachine.hs:64
    row("integer datum", ctx([AUTH], BURN, datum=C.i(0)), "reject"),  # StateMachine.hs:36-40
    row("integer redeemer", ctx([AUTH], BURN, redeemer=C.i(1)), "reject"),  # StateMachine.hs:42-46
    row("present: nobody signs", ctx([], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE)]), "reject"),  # StateMachine.hs:66-68
    row("minting purpose twin", ctx([AUTH], BURN, info=C.minting_script_info(CRED)), "reject"),  # StateMachine.hs:87-94
    row("present: holder signs, Active re-locked with the same value", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE)]), "accept"),  # StateMachine.hs:66-69
    row("present: holder among several signers, continuing output first", ctx([OTHER, HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE), C.tx_out(OTHER, 1_000_000)]), "accept"),  # StateMachine.hs:66-69
    row("present: authority signs instead of the holder", ctx([AUTH], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE)]), "reject"),  # StateMachine.hs:68
    row("present: re-locked lovelace short", ctx([HOLDER], None, redeemer=PRESENT, outputs=[C.Constr(0, (SCRIPT_ADDR, value(1_999_999, TOKEN_VALUE), C.Constr(2, (ACTIVE,)), C.nothing()))]), "reject"),  # OnChain.hs:132-139 value half
    row("present: credential token not carried over", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout((), ACTIVE)]), "reject"),  # OnChain.hs:132-139 value half
    row("present: another asset of the spent value dropped", ctx([HOLDER], None, redeemer=PRESENT, spent=TOKEN_VALUE + [(OTHER_CRED, b"x", 3)], outputs=[txout(TOKEN_VALUE, ACTIVE)]), "reject"),  # OnChain.hs:132-139 value half
    row("present: every asset of the spent value re-locked", ctx([HOLDER], None, redeemer=PRESENT, spent=TOKEN_VALUE + [(OTHER_CRED, b"x", 3)], outputs=[txout(TOKEN_VALUE + [(OTHER_CRED, b"x", 3)], ACTIVE)]), "accept"),  # OnChain.hs:132-139
    row("present: surplus value re-locked", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE + [(OTHER_CRED, b"y", 9)], ACTIVE)]), "accept"),  # OnChain.hs:132-139 leq
    row("present: value split over two outputs at the address", ctx([HOLDER], None, redeemer=PRESENT, outputs=[C.Constr(0, (SCRIPT_ADDR, value(1_000_000, TOKEN_VALUE), C.Constr(2, (ACTIVE,)), C.nothing())), C.Constr(0, (SCRIPT_ADDR, value(1_000_000), C.Constr(0, ()), C.nothing()))]), "accept"),  # OnChain.hs:132-139 sum
    row("present: value paid to another address", ctx([HOLDER], None, redeemer=PRESENT, outputs=[C.Constr(0, (C.ledger_address(OTHER), value(2_000_000, TOKEN_VALUE), C.Constr(0, ()), C.nothing()))]), "reject"),  # OnChain.hs:132-139 address
    row("present: no Active datum on any output", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, None)]), "reject"),  # OnChain.hs:132-139 datum half
    row("present: Revoked datum on the re-locked output", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, REVOKED)]), "reject"),  # OnChain.hs:132-139 datum half
    row("present: datum half on a separate output", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, None), C.Constr(0, (C.ledger_address(OTHER), value(1_000_000), C.Constr(2, (ACTIVE,)), C.nothing()))]), "accept"),  # OnChain.hs:132-139 anywhere
    row("present: Revoked datum first, Active datum on a later output", ctx([HOLDER], None, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, REVOKED), txout((), ACTIVE)]), "accept"),  # OnChain.hs:132-139 anywhere
    row("present from a Revoked state", ctx([HOLDER], None, datum=REVOKED, redeemer=PRESENT, outputs=[txout(TOKEN_VALUE, ACTIVE)]), "reject"),  # StateMachine.hs:77
    row("present: two inputs at the own script hash", ctx([HOLDER], None, redeemer=PRESENT, more_inputs=[C.Constr(0, (C.tx_out_ref(bytes.fromhex("ab" * 32), 1), txout((), ACTIVE)))], outputs=[txout(TOKEN_VALUE, ACTIVE)]), "reject"),  # OnChain.hs:117-118 single spent input
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
