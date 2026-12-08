# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-208-helios-time-lock):
#   unit: CU-208-helios-time-lock
#   original: wowica/helios-time-lock @ 877a24b54b6dc087bcc8487e592090e59d8f8973 : validator.hl
#   fetched blob sha: 02b978b5840713748225e9b2e7d5442a4a2b9636 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; the lock and both parties ride the spent datum).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: bare-list datum read positionally,
# closed-bound is_after fence, per-branch signer; no redeemer read).
# WIRE SHAPE (verified row-by-row against the fetched original validator.hl;
# boundary and datum-shape rows mirror the sibling AdaBasic FAITHFUL battery):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: validator.hl:3-7 KIND struct Datum {lockUntil: Time, owner: PubKeyHash, beneficiary: PubKeyHash} (Helios 0.10-0.13 lowers a multi-field struct to a bare Data list of 3)
#   redeemer: none (the Helios main takes no redeemer: the validator.hl:17 signature carries datum and context only)
# WIRE-DATUM: list:3 @ validator.hl:3-7
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=5;arity=0) | bytes @ validator.hl:17
#   row 1: validator.hl:19-20 (after the lock the beneficiary must sign)
#   row 2: validator.hl:19-20 (the beneficiary signature suffices)
#   row 3: validator.hl:19-20 (the owner signature does not unlock after the lock)
#   row 4: validator.hl:19-20 (no signature after the lock)
#   row 5: validator.hl:22-24 (before the lock the owner must sign)
#   row 6: validator.hl:22-24 (the beneficiary signature does not unlock before the lock)
#   row 7: validator.hl:19 (is_after is strict, so the owner branch holds at equality)
#   row 8: validator.hl:19 (is_after is strict, so the beneficiary branch does not hold at equality)
#   row 9: validator.hl:3-7 (the Datum struct has three fields)
#   row 10: validator.hl:17 (main takes no redeemer, so any redeemer keeps the verdict)
#   row 11: validator.hl:17 (main takes no redeemer, so any redeemer keeps the verdict)
#   row 12: validator.hl:19-20 (the parties come from the datum)
#   row 13: validator.hl:19-20 (the datum beneficiary must sign)
#   row 14: validator.hl:22-24 (the datum owner must sign)
#   row 15: validator.hl:19-20 (outputs are unchecked)
#   row 16: validator.hl:17 (a spending validator handles no minting purpose)
#   row 17: validator.hl:17 (a spending validator handles no rewarding purpose)
#   row 18: validator.hl:22-24 (the owner signature suffices)
#!/usr/bin/env python3
"""Battery CU-208-helios-time-lock (FAITHFUL: strict lock with per-branch signer).

Oracle: pinned original validator.hl @ 877a24b5, func main
(validator.hl:17-29). After the lock the beneficiary must sign
(:19-20), otherwise the owner must sign (:22-24); the lock test is
tx.time_range.is_after(lockUntil) (:19), kept through the closed-bound
fence. is_after is strict, so at exact equality the owner branch holds.
Open-ended intervals are outside the battery: is_after is Helios stdlib
outside the pinned bytes, so every row uses closed bounds. The datum
carries the lock and both parties (:3-7); the Helios main takes no
redeemer, so any redeemer keeps the verdict.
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
UNIT = "CU-208-helios-time-lock"
TAG = "cu208"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

O = bytes.fromhex("0a" * 28)
BEN = bytes.fromhex("0b" * 28)
O2 = bytes.fromhex("0c" * 28)
B2 = bytes.fromhex("0d" * 28)
L = 1700000000000
TXID = bytes.fromhex("20" * 32)


def datum(o=O, b=BEN, lock=L):
    return C.List((C.i(lock), C.b(o), C.b(b)))


def iv(lo, hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), False)))


AFTER = iv(L + 1000, L + 2000)
BEFORE = iv(L - 2000, L - 1000)
AT = iv(L, L + 500)
U = C.Constr(0, ())
TAG5 = C.Constr(5, ())
D0 = datum()


def sctx(redeemer, dat, signers, validity, outputs=(), purpose=None):
    info = C.tx_info(inputs=[txin()], outputs=list(outputs),
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


def txin():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),)),
                                     C.Constr(0, ()), C.nothing()))))


def txout():
    addr = C.Constr(0, (C.Constr(0, (C.b(bytes(28)),)), C.nothing()))
    return C.Constr(0, (addr, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(1_000_000)),))),)),
                        C.Constr(0, ()), C.nothing()))


cases = [
    ("after lock, beneficiary signs", sctx(U, D0, [BEN], AFTER), D0, U, "accept", "accept"),  # validator.hl:19-20
    ("after lock, both sign", sctx(U, D0, [O, BEN], AFTER), D0, U, "accept", "accept"),  # validator.hl:19-20
    ("after lock, only the owner signs", sctx(U, D0, [O], AFTER), D0, U, "reject", "reject"),  # validator.hl:19-20
    ("after lock, nobody signs", sctx(U, D0, [], AFTER), D0, U, "reject", "reject"),  # validator.hl:19-20
    ("before lock, owner signs", sctx(U, D0, [O], BEFORE), D0, U, "accept", "accept"),  # validator.hl:22-24
    ("before lock, only the beneficiary signs", sctx(U, D0, [BEN], BEFORE), D0, U, "reject", "reject"),  # validator.hl:22-24
    ("lock exactly at the lower bound, owner signs", sctx(U, D0, [O], AT), D0, U, "accept", "accept"),  # validator.hl:19
    ("lock exactly at the lower bound, beneficiary only", sctx(U, D0, [BEN], AT), D0, U, "reject", "reject"),  # validator.hl:19
    ("datum with two fields", sctx(U, C.List((C.i(L), C.b(O))), [O], BEFORE, purpose=C.spending_script_info(TXID, 0, C.List((C.i(L), C.b(O))))), C.List((C.i(L), C.b(O))), U, "reject", "reject"),  # validator.hl:3-7
    ("tag-5 redeemer after the lock", sctx(TAG5, D0, [BEN], AFTER), D0, TAG5, "accept", "accept"),  # validator.hl:17
    ("bytes redeemer before the lock", sctx(C.b(b"cancel"), D0, [O], BEFORE), D0, C.b(b"cancel"), "accept", "accept"),  # validator.hl:17
    ("datum names other parties, new beneficiary signs", sctx(U, datum(O2, B2), [B2], AFTER, purpose=C.spending_script_info(TXID, 0, datum(O2, B2))), datum(O2, B2), U, "accept", "accept"),  # validator.hl:19-20
    ("datum beneficiary mismatch", sctx(U, D0, [B2], AFTER), D0, U, "reject", "reject"),  # validator.hl:19-20
    ("before lock, datum owner mismatch", sctx(U, D0, [O2], BEFORE), D0, U, "reject", "reject"),  # validator.hl:22-24
    ("after lock with outputs present", sctx(U, D0, [BEN], AFTER, outputs=[txout()]), D0, U, "accept", "accept"),  # validator.hl:19-20
    ("minting purpose", sctx(U, D0, [BEN], AFTER, purpose=C.minting_script_info(bytes(28))), D0, U, "reject", "reject"),  # validator.hl:17
    ("rewarding purpose", sctx(U, D0, [O], BEFORE, purpose=C.rewarding_script_info()), D0, U, "reject", "reject"),  # validator.hl:17
    ("before lock, both sign", sctx(U, D0, [O, BEN], BEFORE), D0, U, "accept", "accept"),  # validator.hl:22-24
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
