# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source contract is parameterised over buyer, seller and
# price (index.pebble: contract parameters; one script address per pair). The battery
# instantiates buyer 0x11.. / seller 0x22.. (enrolled source facts, FC06/CU-144 precedent;
# key hashes stay out of sidecars per SUB-PARAM-1) with price 5000000
# (rewrite-CU-212-pebble-two-party-escrow.params.json sidecar, CBOR integer).
# The legs are uniform over deployments.
# SOURCE COPY: batch copy rewrite-CU-212-pebble-two-party-escrow.clog (repo artifact
# with buyer/seller params enrolled as facts and the accept leg fenced by the now-locked
# tx_validity_end/2 + To <= Deadline - the pilot "no upper-bound relation" claim is FALSE,
# rewritten not gapped) plus authored escrow_v1.clog (escrow/1 deadline datum) and the
# price sidecar. The repo copy checks but cannot deploy its key params; the batch copy
# checks and compiles default and -O1.
# WIRE SHAPE (verified row-by-row against the fetched original index.pebble):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Escrow{deadline: int} = Constr 0 [deadline] (state Escrow, single int field)
#   redeemer: accept = Constr 0 | refund = Constr 1 | settle = Constr 2 (offchain/escrow.ts:12-16,45-47);
#     recover shares Constr 0 with accept (the bare fallback, :92-95)
#   validator core: accept - seller signs, txLatest <= deadline, exactly one own input,
#   seller output >= price pinned by the spent-ref inline datum (:41-70); refund - buyer
#   signs, txEarliest > deadline (:73-82); settle - both sign (:85-89); recover - datum
#   does not parse (:92-95, escrow.ts:16-17)
# WIRE-DATUM: Constr(tags=0;arity=1) @ index.pebble (state Escrow)
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) @ offchain/escrow.ts:12-16
#   row 1: index.pebble:41-70 (seller signs, tagged payment, in-window: both ACCEPT)
#   row 2: index.pebble:49-50 (upper bound past deadline: both REJECT)
#   row 3: index.pebble:49-50 (infinite upper bound: Finite destructure fails: both REJECT)
#   row 4: index.pebble:49-50 (opened upper at deadline+1: source raw-bound REJECTS, artifact To=deadline ACCEPTS: disclosed 1-tick slack)
#   row 5: index.pebble:45 (stranger signs: both REJECT)
#   row 6: index.pebble:61-64 (seller output short of price: both REJECT)
#   row 7: index.pebble:54-56 (bundled sibling input: source REJECTS, artifact ACCEPTS: disclosed)
#   row 8: index.pebble:66-69 (payment without the ref-tag datum: source REJECTS, artifact ACCEPTS: disclosed)
#   row 9: index.pebble:61-64 (first seller output short, split payment: source REJECTS, artifact ACCEPTS: disclosed)
#   row 10: index.pebble:73-82 (buyer signs after deadline: both ACCEPT)
#   row 11: index.pebble:80-81 (refund at deadline: both REJECT)
#   row 12: index.pebble:80-81 (opened lower at deadline: source raw-bound REJECTS, artifact From=deadline+1 ACCEPTS: disclosed)
#   row 13: index.pebble:85-89 (both sign: both ACCEPT)
#   row 14: index.pebble:87-88 (one signs: both REJECT)
#   row 15: index.pebble:92-95, escrow.ts:16-17 (malformed datum: source recover ACCEPTS, artifact REJECTS: disclosed)
#   row 16: index.pebble (minting purpose: not this spending script: both REJECT)
#!/usr/bin/env python3
"""Battery CU-212-pebble-two-party-escrow (PARTIAL).

Oracle: pinned original examples/two-party-escrow/src/index.pebble
@ 9f1ee2e (fetched 01a193df... bytes, blob 00b80153...). Accept needs
the seller signature, an upper bound within the deadline, exactly one
own input and a ref-tagged seller payment >= price (:41-70); refund
needs the buyer signature past the deadline (:73-82); settle needs
both signatures (:85-89); recover accepts unparsable datums (:92-95).

The r29 rewrite enrolls the deployed pair as facts, binds the price
from the sidecar, and fences accept with tx_validity_end/2. Rows 1-3,
5-6, 10-11, 13-14 and 16 match exactly. Rows 4 and 12 are DISCLOSED
1-tick opened-bound slack (the source compares the raw boundary
ignoring isInclusive). Rows 7-9 are DISCLOSED accept-more weakenings
(exactly-one-own-input, ref-tag datum pin and first-match selection
have no locked spelling). Row 15 is DISCLOSED fail-closed recover.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-212-pebble-two-party-escrow"
TAG = "cu212"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/8"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-212-pebble-two-party-escrow.params.json")

BUYER = bytes.fromhex("11" * 28)
SELLER = bytes.fromhex("22" * 28)
OTHER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
DEADLINE = 1_000_000
PRICE = 5_000_000
MINT = C.minting_script_info(bytes([5]) * 28)

ACCEPT = C.Constr(0, ())
REFUND = C.Constr(1, ())
SETTLE = C.Constr(2, ())


def escrow_datum():
    return C.Constr(0, (C.i(DEADLINE),))


def closed(lo, hi):
    return C.Constr(0, (C.Constr(0, (C.Constr(1, (C.i(lo),)), C.boolean(True))),
                        C.Constr(0, (C.Constr(1, (C.i(hi),)), C.boolean(True)))))


def opened_upper(upper):
    return C.Constr(0, (C.bound(C.finite(900_000), True),
                        C.bound(C.finite(upper), False)))


def opened_lower(lower):
    return C.Constr(0, (C.bound(C.finite(lower), False),
                        C.bound(C.pos_inf(), True)))


def tagged_out(pkh, lovelace, txid, index):
    refdata = C.Constr(0, (C.b(txid), C.i(index)))
    return C.Constr(0, (C.ledger_address(pkh), C.ada_value(lovelace),
                        C.Constr(2, (refdata,)), C.nothing()))


def ctx(signers, validity, redeemer, datum=None, outputs=(), inputs=None, purpose=None):
    info = C.tx_info(inputs=list(inputs) if inputs is not None else [C.tx_in(TXID2, 0, BUYER, 9_000_000)],
                     outputs=list(outputs),
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, escrow_datum() if datum is None else datum)
    return C.script_context(info, redeemer, si)


ONE_IN = [C.tx_in(TXID2, 0, BUYER, 9_000_000)]
TWO_IN = [C.tx_in(TXID2, 0, BUYER, 9_000_000), C.tx_in(TXID, 1, BUYER, 9_000_000)]
GOOD_PAY = [tagged_out(SELLER, PRICE, TXID, 0)]

cases = [
    ("accept valid tagged payment in window (source ACCEPT)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=GOOD_PAY), escrow_datum(), ACCEPT, "accept", "accept"),  # index.pebble:41-70
    ("accept upper past deadline (source REJECT)", ctx([SELLER], closed(900_000, DEADLINE + 1), ACCEPT, outputs=GOOD_PAY), escrow_datum(), ACCEPT, "reject", "reject"),  # index.pebble:49-50
    ("accept infinite upper (source REJECT no-finite-bound)", ctx([SELLER], C.interval_closed_from(900_000), ACCEPT, outputs=GOOD_PAY), escrow_datum(), ACCEPT, "reject", "reject"),  # index.pebble:49-50
    ("accept opened upper at deadline+1 (source REJECT; artifact ACCEPT: disclosed)", ctx([SELLER], opened_upper(DEADLINE + 1), ACCEPT, outputs=GOOD_PAY), escrow_datum(), ACCEPT, "reject", "accept"),  # index.pebble:49-50
    ("accept stranger signs (source REJECT)", ctx([OTHER], closed(900_000, DEADLINE), ACCEPT, outputs=GOOD_PAY), escrow_datum(), ACCEPT, "reject", "reject"),  # index.pebble:45
    ("accept short payment (source REJECT)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=[tagged_out(SELLER, PRICE - 1, TXID, 0)]), escrow_datum(), ACCEPT, "reject", "reject"),  # index.pebble:61-64
    ("accept bundled sibling input (source REJECT; artifact ACCEPT: disclosed)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=GOOD_PAY, inputs=TWO_IN), escrow_datum(), ACCEPT, "reject", "accept"),  # index.pebble:54-56
    ("accept untagged payment (source REJECT; artifact ACCEPT: disclosed)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=[C.tx_out(SELLER, PRICE)]), escrow_datum(), ACCEPT, "reject", "accept"),  # index.pebble:66-69
    ("accept split first-short payment (source REJECT; artifact ACCEPT: disclosed)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=[C.tx_out(SELLER, PRICE - 1)] + GOOD_PAY), escrow_datum(), ACCEPT, "reject", "accept"),  # index.pebble:61-64
    ("refund buyer after deadline (source ACCEPT)", ctx([BUYER], C.interval_closed_from(DEADLINE + 1), REFUND), escrow_datum(), REFUND, "accept", "accept"),  # index.pebble:73-82
    ("refund at deadline (source REJECT)", ctx([BUYER], C.interval_closed_from(DEADLINE), REFUND), escrow_datum(), REFUND, "reject", "reject"),  # index.pebble:80-81
    ("refund opened lower at deadline (source REJECT; artifact ACCEPT: disclosed)", ctx([BUYER], opened_lower(DEADLINE), REFUND), escrow_datum(), REFUND, "reject", "accept"),  # index.pebble:80-81
    ("settle both sign (source ACCEPT)", ctx([BUYER, SELLER], closed(0, DEADLINE + 5_000_000), SETTLE), escrow_datum(), SETTLE, "accept", "accept"),  # index.pebble:85-89
    ("settle one signs (source REJECT)", ctx([BUYER], closed(0, DEADLINE + 5_000_000), SETTLE), escrow_datum(), SETTLE, "reject", "reject"),  # index.pebble:87-88
    ("recover malformed datum (source ACCEPT; artifact REJECT: disclosed)", ctx([BUYER], closed(0, DEADLINE), ACCEPT, datum=C.b(b"junk")), C.b(b"junk"), ACCEPT, "accept", "reject"),  # index.pebble:92-95
    ("minting purpose (source REJECT not-spending; artifact REJECT)", ctx([SELLER], closed(900_000, DEADLINE), ACCEPT, outputs=GOOD_PAY, purpose=MINT), escrow_datum(), ACCEPT, "reject", "reject"),  # index.pebble
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
