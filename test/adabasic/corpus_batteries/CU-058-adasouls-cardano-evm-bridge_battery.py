# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-058-adasouls-cardano-evm-bridge
#   original: AdaSouls/cardano-evm-bridge @ ade81ee7a9215f7aa09b32a56c8e934ff16eed98 : validators/bridge.ak
#   fetched blob sha: 6678106b5f64949662673fc13d14bffd79d92d73 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# bridge.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: bridge.ak:13-13 KIND Option<BridgeDatum> unwrapped by expect Some(BridgeDatum { owner }), BridgeDatum { owner: VerificationKeyHash } (Constr tag 0 arity 1)
#   redeemer: bridge.ak:14-14 KIND SpendRedeemer { provided_owner_hash: VerificationKeyHash } (Constr tag 0 arity 1)
# WIRE-DATUM: Constr(tags=0;arity=1)|none @ bridge.ak:13
# WIRE-REDEEMER: Constr(tags=0|1;arity=1)|int @ bridge.ak:14
#   row 1: bridge.ak:20
#   row 2: bridge.ak:29
#   row 3: bridge.ak:29
#   row 4: bridge.ak:20
#   row 5: bridge.ak:13
#   row 6: bridge.ak:20
#   row 7: bridge.ak:17-20
#   row 8: bridge.ak:29
#   row 9: bridge.ak:20
#   row 10: bridge.ak:20
#   row 11: bridge.ak:13
#   row 12: bridge.ak:13
#   row 13: bridge.ak:14
#   row 14: bridge.ak:14
#   row 15: bridge.ak:14
#   row 16: bridge.ak:23-25
#   row 17: bridge.ak:23-25
#!/usr/bin/env python3
"""Battery CU-058 AdaSouls Cardano-EVM bridge (Wave 3c-3 open-world re-expression, FAITHFUL).

Oracle: pinned original validators/bridge.ak @ ade81ee7, validator bridge spend
(bridge.ak:7-21) plus must_be_signed_by (bridge.ak:28-30). The datum is
Option<BridgeDatum> and expect Some(BridgeDatum { owner }) aborts on None or a
malformed record (:13); the redeemer is the single-constructor SpendRedeemer
{ provided_owner_hash } (:14). The policy is provided_owner_hash == owner
(:20) and the owner in extra_signatories (:28-30); else(_) { fail } (:23-25)
rejects every other purpose. Both legs are checked exactly by the artifact.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=5/5 rej=12/12 disclosed=0 rows=17.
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
UNIT = "CU-058-adasouls-cardano-evm-bridge"
TAG = "cu058"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

O = bytes.fromhex("11" * 28)
O2 = bytes.fromhex("22" * 28)
X = bytes.fromhex("33" * 28)
TXID = bytes.fromhex("aa" * 32)


def R(owner):
    """SpendRedeemer { provided_owner_hash } = Constr 0 [B hash] (bridge.ak:14)."""
    return C.Constr(0, (C.b(owner),))


def datum(owner):
    """BridgeDatum { owner } = Constr 0 [B owner] (bridge.ak:13)."""
    return C.Constr(0, (C.b(owner),))


D0 = datum(O)
D2 = datum(O2)
DINT = C.Constr(0, (C.i(5),))
IV = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(1000), True), C.bound(C.finite(2000), False)))


def txin():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(10_000_000)),))),)),
                                     C.Constr(0, ()), C.nothing()))))


def txout():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(9_000_000)),))),)),
                        C.Constr(0, ()), C.nothing()))


IN = txin()


def sctx(redeemer, dat, signers, outputs=(), purpose=None):
    info = C.tx_info(inputs=[IN], outputs=list(outputs),
                     signatories=list(signers), validity=IV)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


cases = [
    ("accept, owner signs, redeemer matches", sctx(R(O), D0, [O]), D0, R(O), "accept", "accept"),  # bridge.ak:20 provided_owner_hash == owner and the owner signs
    ("accept, owner among several signers", sctx(R(O), D0, [X, O]), D0, R(O), "accept", "accept"),  # bridge.ak:29 list.has finds the owner among extra_signatories
    ("accept, owner listed first of two signers", sctx(R(O), D0, [O, X]), D0, R(O), "accept", "accept"),  # bridge.ak:29 membership is order independent
    ("accept, outputs present are unchecked", sctx(R(O), D0, [O], outputs=[txout()]), D0, R(O), "accept", "accept"),  # bridge.ak:20 the policy reads no outputs
    ("accept, second bridge owner, matching redeemer", sctx(R(O2), D2, [O2]), D2, R(O2), "accept", "accept"),  # bridge.ak:13 the owner comes from the datum
    ("reject, both sign but redeemer names another hash", sctx(R(X), D0, [O, X]), D0, R(X), "reject", "reject"),  # bridge.ak:20 provided_owner_hash != owner rejects even when both sign
    ("reject, redeemer matches but nobody signs", sctx(R(O), D0, []), D0, R(O), "reject", "reject"),  # bridge.ak:17-20 the owner signature is required
    ("reject, redeemer matches but a stranger signs", sctx(R(O), D0, [X]), D0, R(O), "reject", "reject"),  # bridge.ak:29 the signer is not the datum owner
    ("reject, attacker names own hash and signs", sctx(R(X), D0, [X]), D0, R(X), "reject", "reject"),  # bridge.ak:20 attacker hash differs from the datum owner
    ("reject, owner signs but redeemer names another hash", sctx(R(X), D0, [O]), D0, R(X), "reject", "reject"),  # bridge.ak:20 the redeemer equality leg fails
    ("reject, spending datum missing", sctx(R(O), None, [O], purpose=C.spending_script_info(TXID, 0, None)), None, R(O), "reject", "reject"),  # bridge.ak:13 expect Some(BridgeDatum) fails on None
    ("reject, datum owner field is an integer", sctx(R(O), DINT, [O], purpose=C.spending_script_info(TXID, 0, DINT)), DINT, R(O), "reject", "reject"),  # bridge.ak:13 BridgeDatum.owner decodes as a ByteArray
    ("reject, redeemer constructor tag 1", sctx(C.Constr(1, (C.b(O),)), D0, [O]), D0, C.Constr(1, (C.b(O),)), "reject", "reject"),  # bridge.ak:14 SpendRedeemer is the single constructor 0
    ("reject, redeemer field is an integer", sctx(C.Constr(0, (C.i(1),)), D0, [O]), D0, C.Constr(0, (C.i(1),)), "reject", "reject"),  # bridge.ak:14 provided_owner_hash decodes as a ByteArray
    ("reject, redeemer is a bare integer", sctx(C.i(1), D0, [O]), D0, C.i(1), "reject", "reject"),  # bridge.ak:14 the redeemer must decode as SpendRedeemer
    ("reject, minting purpose", sctx(R(O), D0, [O], purpose=C.minting_script_info(bytes(28))), D0, R(O), "reject", "reject"),  # bridge.ak:23-25 else(_) { fail } rejects every non-spend purpose
    ("reject, rewarding purpose", sctx(R(O), D0, [O], purpose=C.rewarding_script_info()), D0, R(O), "reject", "reject"),  # bridge.ak:23-25 else(_) { fail } rejects every non-spend purpose

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
