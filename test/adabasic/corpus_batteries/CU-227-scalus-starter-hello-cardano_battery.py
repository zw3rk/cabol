# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-227-scalus-starter-hello-cardano
#   original: scalus3/scalus-starter @ 8b2a87ea971a12155c55b54ef99d6a785b64e420 : src/main/scala/starter/MintingPolicy.scala
#   fetched blob sha: 98121e9eda07160f4f89f0386b573c76e0343376 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# MintingPolicy.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy carries no datum: MintingPolicy.scala:114-119 mint takes param, redeemer, policyId and tx)
#   redeemer: none (the redeemer is never read: MintingPolicy.scala:114-121 mint ignores its redeemer argument)
# WIRE-DATUM: none @ MintingPolicy.scala:114-119
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int|bytes @ MintingPolicy.scala:114-121
#   row 1: MintingPolicy.scala:85-87
#   row 2: MintingPolicy.scala:85-86
#   row 3: MintingPolicy.scala:92
#   row 4: MintingPolicy.scala:91-92
#   row 5: MintingPolicy.scala:88-90
#   row 6: MintingPolicy.scala:88-90
#   row 7: MintingPolicy.scala:86
#   row 8: MintingPolicy.scala:81
#   row 9: MintingPolicy.scala:97
#   row 10: MintingPolicy.scala:114-121
#   row 11: MintingPolicy.scala:114-121
#   row 12: MintingPolicy.scala:87
#   row 13: MintingPolicy.scala:85-94
#   row 14: MintingPolicy.scala:85-94
#   row 15: MintingPolicy.scala:86
#   row 16: MintingPolicy.scala:93-94
#   row 17: MintingPolicy.scala:87
#   row 18: MintingPolicy.scala:92
#   row 19: MintingPolicy.scala:92
#   row 20: MintingPolicy.scala:91
#   row 21: MintingPolicy.scala:91
#   row 22: MintingPolicy.scala:97
#   row 23: MintingPolicy.scala:97
#   row 24: MintingPolicy.scala:97
#   row 25: MintingPolicy.scala:114
#   row 26: MintingPolicy.scala:114
#!/usr/bin/env python3
"""Battery CU-227 Scalus starter hello-cardano minting policy (Wave 3d-3).

Oracle: pinned src/main/scala/starter/MintingPolicy.scala @ 8b2a87ea.
DataParameterizedValidator.mint (MintingPolicy.scala:114-122) decodes the
MintingConfig(adminPubKeyHash, tokenName) script parameter (:24-28,
:120-121) and runs mintingPolicy (:73-98): the own-policy mint entries
must be exactly one (tx.mint.tokens(ownPolicyId).toList matched against
Cons((tokName, amount), Nil), :81-86, else :93-94), its name is the
configured tokenName (:87), a positive amount needs a finite upper
validity bound at or before mintDeadline = 1893456000000 (:90-92; a burn
skips it), and the transaction is signed by the admin key (:97). The
redeemer is never read.

Instance: adminPubKeyHash = 0xa1 * 28, tokenName = "HelloCardano", own
policy = 0x4d * 28. The deployment values travel in the --params sidecar
(generated here at runtime).

The artifact (open-world AdaBasic MINTING validator) scans the flattened
mint entries for the own policy, reads the raw upper validity bound
only on a positive amount, and tests the signer set.

Dual-verdict rows: each row carries the ORIGINAL's verdict (one
MintingPolicy.scala cite per row) and the ARTIFACT's documented verdict;
the harness asserts the artifact behaves as documented at default and
-O1. Off-battery: two entries of the same name under the own policy
(a ledger-unreachable duplicate key).
"""
import json as _json
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-227-scalus-starter-hello-cardano"
TAG = "cu227"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
ADMIN = bytes([0xA1]) * 28
OTHER = bytes([0xB2]) * 28
POLICY = bytes([0x4D]) * 28
FOREIGN = bytes([0x4E]) * 28
NAME = b"HelloCardano"
OTHER_NAME = b"Other"
DL = 1_893_456_000_000
# Batteries create their own dirs so the reverify gate passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu227.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"AdminPkh": ADMIN.hex(), "TokenName": NAME.hex()}, f)

RED = C.Constr(0, ())
MINT_SI = C.minting_script_info(POLICY)


def mint(*entries):
    """entries: (policy, name, qty) grouped by policy into the mint Value."""
    pols = []
    for pol, name, qty in entries:
        for p in pols:
            if p[0] == pol:
                p[1].append((name, qty))
                break
        else:
            pols.append((pol, [(name, qty)]))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in pols))


def validity(upper="pos", upper_closed=True):
    lo = C.bound(C.Constr(0, ()), True)
    if upper == "neg":
        hi = C.bound(C.Constr(0, ()), True)
    elif upper == "pos":
        hi = C.bound(C.pos_inf(), True)
    else:
        hi = C.bound(C.finite(upper), upper_closed)
    return C.Constr(0, (lo, hi))


def ctx(m, upper=1000, upper_closed=True, signers=(ADMIN,), red=RED, purpose=None):
    info = C.tx_info(mint=m, validity=validity(upper, upper_closed),
                     signatories=list(signers))
    return C.script_context(info, red, MINT_SI if purpose is None else purpose)


M1 = mint((POLICY, NAME, 1))
cases = [
    ("acc-mint-valid", ctx(M1), None, RED, "accept", "accept"),  # MintingPolicy.scala:85-87,90-92,97 singleton own-policy entry with the configured name, positive amount with finite upper bound 1000 <= deadline, admin signs
    ("acc-mint-qty-two", ctx(mint((POLICY, NAME, 2))), None, RED, "accept", "accept"),  # MintingPolicy.scala:85-86 a multi-quantity singleton, amount 2 carries no quantity-one rule
    ("acc-mint-open-upper-at-deadline", ctx(M1, upper=DL, upper_closed=False), None, RED, "accept", "accept"),  # MintingPolicy.scala:92 upper bound DL open: the raw bound DL <= DL
    ("acc-mint-closed-upper-at-deadline", ctx(M1, upper=DL, upper_closed=True), None, RED, "accept", "accept"),  # MintingPolicy.scala:91-92 upper bound DL closed: the closure flag is not consulted, DL <= DL
    ("acc-burn-valid", ctx(mint((POLICY, NAME, -1)), upper="pos"), None, RED, "accept", "accept"),  # MintingPolicy.scala:88-90 burn (amount -1): the deadline check is skipped, the name matches, admin signs
    ("acc-burn-late", ctx(mint((POLICY, NAME, -5)), upper=DL + 10**9), None, RED, "accept", "accept"),  # MintingPolicy.scala:88-90 burn after the deadline stays allowed
    ("acc-mint-zero-qty-entry", ctx(mint((POLICY, NAME, 0)), upper="pos"), None, RED, "accept", "accept"),  # MintingPolicy.scala:86,90 a present zero-quantity entry with the configured name is a singleton, amount 0 is not > 0 so no fence
    ("acc-mint-foreign-policy-ignored", ctx(mint((FOREIGN, b"Zed", 7), (POLICY, NAME, 1))), None, RED, "accept", "accept"),  # MintingPolicy.scala:81 entries under another policy are invisible to tokens(ownPolicyId)
    ("acc-mint-admin-among-signers", ctx(M1, signers=(OTHER, ADMIN)), None, RED, "accept", "accept"),  # MintingPolicy.scala:97 isSignedBy is membership in the signatories
    ("acc-redeemer-ignored-integer", ctx(M1, red=C.i(42)), None, C.i(42), "accept", "accept"),  # MintingPolicy.scala:114-121 mint never reads the redeemer
    ("acc-redeemer-ignored-bytes", ctx(M1, red=C.b(b"anything")), None, C.b(b"anything"), "accept", "accept"),  # MintingPolicy.scala:114-121 mint never reads the redeemer
    ("rej-mint-wrong-name", ctx(mint((POLICY, OTHER_NAME, 1))), None, RED, "reject", "reject"),  # MintingPolicy.scala:87 the single entry's name is not the configured name
    ("rej-mint-missing", ctx(mint((FOREIGN, b"Zed", 1))), None, RED, "reject", "reject"),  # MintingPolicy.scala:85-94 no own-policy entry: tokens(own) is empty, not Cons(_, Nil)
    ("rej-mint-empty-value", ctx(mint()), None, RED, "reject", "reject"),  # MintingPolicy.scala:85-94 an empty mint field has no own-policy entry
    ("rej-mint-two-entries", ctx(mint((POLICY, NAME, 1), (POLICY, OTHER_NAME, 1))), None, RED, "reject", "reject"),  # MintingPolicy.scala:86,93-94 two token names under the own policy: not a singleton
    ("rej-burn-two-entries", ctx(mint((POLICY, NAME, -1), (POLICY, OTHER_NAME, -1))), None, RED, "reject", "reject"),  # MintingPolicy.scala:93-94 two entries under the own policy fail for a burn too
    ("rej-burn-wrong-name", ctx(mint((POLICY, OTHER_NAME, -1))), None, RED, "reject", "reject"),  # MintingPolicy.scala:87 a burn of another token name fails the name check
    ("rej-mint-late-open-upper", ctx(M1, upper=DL + 1, upper_closed=False), None, RED, "reject", "reject"),  # MintingPolicy.scala:92 upper bound DL+1 open: the raw bound DL+1 > DL
    ("rej-mint-late-closed-upper", ctx(M1, upper=DL + 1, upper_closed=True), None, RED, "reject", "reject"),  # MintingPolicy.scala:92 upper bound DL+1 closed: DL+1 > DL
    ("rej-mint-infinite-upper", ctx(M1, upper="pos"), None, RED, "reject", "reject"),  # MintingPolicy.scala:91 a +inf upper bound fails finiteOrFail
    ("rej-mint-neginf-upper", ctx(M1, upper="neg"), None, RED, "reject", "reject"),  # MintingPolicy.scala:91 a -inf upper bound fails finiteOrFail
    ("rej-mint-unsigned", ctx(M1, signers=()), None, RED, "reject", "reject"),  # MintingPolicy.scala:97 the admin did not sign
    ("rej-mint-wrong-signer", ctx(M1, signers=(OTHER,)), None, RED, "reject", "reject"),  # MintingPolicy.scala:97 another key signed, not the admin
    ("rej-burn-unsigned", ctx(mint((POLICY, NAME, -1)), signers=()), None, RED, "reject", "reject"),  # MintingPolicy.scala:97 a burn still needs the admin signature
    ("rej-spending-purpose-twin", ctx(M1, purpose=C.spending_script_info(bytes([7]) * 32, 0, None)), None, RED, "reject", "reject"),  # MintingPolicy.scala:114 DataParameterizedValidator.mint handles the minting purpose only
    ("rej-rewarding-purpose-twin", ctx(M1, purpose=C.rewarding_script_info()), None, RED, "reject", "reject"),  # MintingPolicy.scala:114 only the minting purpose reaches mint
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
