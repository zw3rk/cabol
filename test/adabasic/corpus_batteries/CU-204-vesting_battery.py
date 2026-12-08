# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-204-vesting
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : vesting/contracts/vesting.hl
#   fetched blob sha: fbae6f3e668fc72f1b62abfeae17e0177a7e192c (origin: github; == ledger original.blob_sha)
#   source sha256: 035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against vesting.hl; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: vesting.hl:3-7 KIND struct Datum as a bare 3-item Data list [creator, beneficiary, deadline] (Helios struct ABI, not a Constr)
#   redeemer: vesting.hl:9-12 KIND enum Redeemer Cancel constr 0 | Claim constr 1 (Helios enum ABI)
# WIRE-DATUM: list|none @ vesting.hl:3-7
# WIRE-REDEEMER: Constr(tags=0|1;arity=0) @ vesting.hl:9-12
#   row 1: vesting.hl:9-24
#   row 2: vesting.hl:24
#   row 3: vesting.hl:21
#   row 4: vesting.hl:28-31
#   row 5: vesting.hl:28
#   row 6: vesting.hl:21
#   row 7: vesting.hl:21
#   row 8: vesting.hl:24
#   row 9: vesting.hl:24
#   row 10: vesting.hl:28
#   row 11: vesting.hl:28
#   row 12: vesting.hl:31
#   row 13: vesting.hl:31
#   row 14: vesting.hl:16
#   row 15: vesting.hl:16
#   row 16: vesting.hl:6
#   row 17: vesting.hl:6
#   row 18: vesting.hl:14
#   row 19: vesting.hl:1
#!/usr/bin/env python3
"""Battery CU-204 vesting (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned vesting/contracts/vesting.hl @ 186166e1. The datum is
the Helios struct as a bare 3-item Data list [creator, beneficiary,
deadline] (vesting.hl:3-7); the redeemer is Cancel constr 0 | Claim
constr 1 (vesting.hl:9-12). now is tx.time_range.start (vesting.hl:16):
a -infinity lower bound has no finite time, so both arms reject it.
Cancel (vesting.hl:19-25) needs now < deadline with the creator signed;
Claim (vesting.hl:26-32) needs now > deadline with the beneficiary
signed.

The artifact (open-world AdaBasic SPENDING validator) reads the list
datum positionally (a short list or a byte-string deadline fails the
typed field decode), requires a finite lower bound at or after
-1000000000000000 before dispatching (the -infinity rows reject there),
then checks the strict time inequality per arm with the signer gate.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-204-vesting"
TAG = "cu204"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
CREATOR = bytes([0x11]) * 28
BENEFICIARY = bytes([0x22]) * 28
STRANGER = bytes([0x99]) * 28
DL = 1_000_000
CANCEL = C.Constr(0, ())
CLAIM = C.Constr(1, ())


def datum(creator=CREATOR, beneficiary=BENEFICIARY, deadline=DL):
    dl = C.b(deadline) if isinstance(deadline, bytes) else C.i(deadline)
    return C.List((C.b(creator), C.b(beneficiary), dl))


def short_datum():
    return C.List((C.b(CREATOR), C.b(BENEFICIARY)))


def validity(lower=None, lower_closed=True, upper=None, upper_closed=False):
    if lower is None:
        lo = C.bound(C.Constr(0, ()), True)
    else:
        lo = C.bound(C.finite(lower), lower_closed)
    if upper is None:
        hi = C.bound(C.pos_inf(), True)
    else:
        hi = C.bound(C.finite(upper), upper_closed)
    return C.Constr(0, (lo, hi))


def ctx(redeemer, datum, signers, lower=None, lower_closed=True, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, CREATOR, 5_000_000)],
                     validity=validity(lower, lower_closed),
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("acc-cancel-before-deadline", ctx(CANCEL, datum(), [CREATOR], lower=500), datum(), CANCEL, "accept", "accept"),  # vesting.hl:9-24 redeemer enum Cancel arm now before deadline, creator signs
    ("acc-cancel-extra-signer", ctx(CANCEL, datum(), [CREATOR, STRANGER], lower=500), datum(), CANCEL, "accept", "accept"),  # vesting.hl:24 creator among signatories suffices
    ("acc-cancel-last-tick-before", ctx(CANCEL, datum(), [CREATOR], lower=DL - 1), datum(), CANCEL, "accept", "accept"),  # vesting.hl:21 deadline - 1 is still before
    ("acc-claim-after-deadline", ctx(CLAIM, datum(), [BENEFICIARY], lower=DL + 1), datum(), CLAIM, "accept", "accept"),  # vesting.hl:28-31 now past deadline, beneficiary signs
    ("acc-claim-far-after", ctx(CLAIM, datum(), [BENEFICIARY], lower=DL + 5000), datum(), CLAIM, "accept", "accept"),  # vesting.hl:28 any now past the deadline passes
    ("rej-cancel-at-deadline", ctx(CANCEL, datum(), [CREATOR], lower=DL), datum(), CANCEL, "reject", "reject"),  # vesting.hl:21 now == deadline fails now < deadline
    ("rej-cancel-after-deadline", ctx(CANCEL, datum(), [CREATOR], lower=DL + 1), datum(), CANCEL, "reject", "reject"),  # vesting.hl:21 now past fails now < deadline
    ("rej-cancel-unsigned", ctx(CANCEL, datum(), [], lower=500), datum(), CANCEL, "reject", "reject"),  # vesting.hl:24 creator must sign
    ("rej-cancel-beneficiary-signs", ctx(CANCEL, datum(), [BENEFICIARY], lower=500), datum(), CANCEL, "reject", "reject"),  # vesting.hl:24 Cancel needs the creator
    ("rej-claim-at-deadline", ctx(CLAIM, datum(), [BENEFICIARY], lower=DL), datum(), CLAIM, "reject", "reject"),  # vesting.hl:28 now == deadline fails now > deadline
    ("rej-claim-before-deadline", ctx(CLAIM, datum(), [BENEFICIARY], lower=500), datum(), CLAIM, "reject", "reject"),  # vesting.hl:28 now before fails now > deadline
    ("rej-claim-unsigned", ctx(CLAIM, datum(), [], lower=DL + 1), datum(), CLAIM, "reject", "reject"),  # vesting.hl:31 beneficiary must sign
    ("rej-claim-creator-signs", ctx(CLAIM, datum(), [CREATOR], lower=DL + 1), datum(), CLAIM, "reject", "reject"),  # vesting.hl:31 Claim needs the beneficiary
    ("rej-unbounded-lower-cancel", ctx(CANCEL, datum(), [CREATOR], lower=None), datum(), CANCEL, "reject", "reject"),  # vesting.hl:16 -infinity lower has no finite now
    ("rej-unbounded-lower-claim", ctx(CLAIM, datum(), [BENEFICIARY], lower=None), datum(), CLAIM, "reject", "reject"),  # vesting.hl:16 -infinity lower has no finite now
    ("rej-cancel-short-datum", ctx(CANCEL, short_datum(), [CREATOR], lower=500), short_datum(), CANCEL, "reject", "reject"),  # vesting.hl:6 a two-field list has no deadline
    ("rej-deadline-not-integer", ctx(CANCEL, datum(deadline=b"late"), [CREATOR], lower=500), datum(deadline=b"late"), CANCEL, "reject", "reject"),  # vesting.hl:6 byte-string deadline fails the Time decode
    ("rej-no-datum", ctx(CANCEL, None, [CREATOR], lower=500), None, CANCEL, "reject", "reject"),  # vesting.hl:14 a spend without a datum leaves no datum argument
    ("rej-minting-purpose", ctx(CANCEL, datum(), [CREATOR], lower=500, purpose=C.minting_script_info(bytes([5]) * 28)), datum(), CANCEL, "reject", "reject"),  # vesting.hl:1 spending only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
