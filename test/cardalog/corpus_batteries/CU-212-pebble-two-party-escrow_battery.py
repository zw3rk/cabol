# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-212-pebble-two-party-escrow):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github)
#   source sha256: 01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: buyer (0x11*28) and seller (0x22*28) are contract parameters
# (index.pebble:30-31) bound as `:- param` values from the sidecar
# (CU-212-pebble-two-party-escrow.params.json); the price (:32) feeds only the
# accept leg, which the artifact does not express.
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): escrow/1 datum and
# escrow_action redeemer as `:- data` types with strict casts; accept, refund
# and settle clauses plus the recover fallback, which reads the spent output's
# datum (inline, by hash through the witness set, or absent) and accepts a
# Constr 0 redeemer when that datum is not a Constr 0 state (see docstring).
# WIRE SHAPE (verified row-by-row against the fetched original index.pebble):
# ENCODER (original type definitions fixing tag/arity/field order): Escrow state + accept/refund/settle/recover endpoints (index.pebble:37-95)
#   datum: Escrow state (deadline, Constr 0 [I deadline]); recover reads
#     a missing/malformed datum (escrow.ts:16-17, index.pebble:92-95)
#   redeemer: Constr tag selects accept = 0 / refund = 1 / settle = 2
#   accept (:41-70): seller signs, range ends at/before the raw deadline
#     boundary (isInclusive ignored), some seller output pays >= price,
#     exactly one own-credential input, spent-ref inline-datum pin
#   refund (:73-82): buyer signs, finite lower bound strictly after deadline
#   settle (:85-89): both sign; datum still parsed
#   recover (:92-95): a missing or malformed datum is claimable
# WIRE-DATUM: Constr(tags=0;arity=1) @ index.pebble:92-95 | Constr:1:1 (row 30 other constructor) @ index.pebble:92-95 | none @ index.pebble:92-95 | int @ index.pebble:92-95 | bytes @ index.pebble:92-95
#   (row 12 feeds int datum; row 21 feeds absent datum; row 30 Constr 1; row 31 bytes; rows 32-33 hashed datums)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0) @ index.pebble:37-40 | Constr(tags=3;arity=0) @ index.pebble:37-95
#   (row 22 negative control: redeemer tag 3, no 4th method: both REJECT)
#   row 1: index.pebble:41-70 (accept, seller, closed upper D: both ACCEPT)
#   row 2: index.pebble:49-50 (accept, closed upper D+1: both REJECT)
#   row 3: index.pebble:49-50 (accept, open upper D+1: both REJECT, raw fence)
#   row 4: index.pebble:49-50 (accept, open upper D: both ACCEPT)
#   row 5: index.pebble:48-49 (accept, +inf upper, Finite destructure: both REJECT)
#   row 6: index.pebble:64 (accept, pay price-1: both REJECT)
#   row 7: index.pebble:45 (accept, buyer signs: both REJECT)
#   row 8: index.pebble:66-69 (accept, pay without ref-tag: both REJECT)
#   row 9: index.pebble:68 (accept, wrong ref-tag: both REJECT)
#   row 10: index.pebble:54-56 (accept, sibling own-credential input: both REJECT)
#   row 11: index.pebble:61-64 (accept, first short 2nd full: both REJECT)
#   row 12: index.pebble:92-95 (accept tag + malformed datum I 5, recover: both ACCEPT)
#   row 13: index.pebble:73-82 (refund, buyer, closed lower D+1: both ACCEPT)
#   row 14: index.pebble:81 (refund, closed lower D: both REJECT)
#   row 15: index.pebble:80-81 (refund, open lower D: both REJECT, raw fence)
#   row 16: index.pebble:80 (refund, -inf lower, Finite destructure: both REJECT)
#   row 17: index.pebble:76 (refund, seller signs: both REJECT)
#   row 18: index.pebble:85-89 (settle, both sign: both ACCEPT)
#   row 19: index.pebble:88 (settle, buyer only: both REJECT)
#   row 20: index.pebble:87 (settle, seller only: both REJECT)
#   row 21: index.pebble:92-95 (recover, absent datum: both ACCEPT)
#   row 22: index.pebble:37-95 (redeemer Constr 3, no 4th method: both REJECT)
#   row 23: index.pebble:37-95 (minting purpose, spend-only: both REJECT)
#   row 24: index.pebble:61-69 (accept, tag on 2nd output: both REJECT)
#   row 25: index.pebble:69 (accept, tag index 1: both REJECT)
#   row 26: index.pebble:66 (accept, hashed datum on payout: both REJECT)
#   row 27: index.pebble:80-81 (refund, buyer, closed lower D+2: both ACCEPT)
#   row 28: index.pebble:80-81 (refund, buyer, open lower D+1: both ACCEPT)
#   row 29: index.pebble:92-95 (recover, absent datum, nobody signs: both ACCEPT)
#   row 30: index.pebble:92-95 (recover, Constr 1 datum, Constr 0 redeemer: both ACCEPT)
#   row 31: index.pebble:92-95 (recover, bytes datum, Constr 0 redeemer: both ACCEPT)
#   row 32: index.pebble:92-95 (recover, hashed non-state datum with witness: both ACCEPT)
#   row 33: index.pebble:92-95 (recover, datum hash without witness: both ACCEPT)
#   row 34: index.pebble:92-95 (malformed datum under refund redeemer: both REJECT, no other fallback)
#   row 35: index.pebble:92-95 (absent datum under settle redeemer: both REJECT, no other fallback)
#   row 36: index.pebble:73-82 (refund via datum hash, buyer, closed lower D+1: both ACCEPT)
#   row 37: index.pebble:76 (refund via datum hash, seller signs: both REJECT)
"""Battery CU-212-pebble-two-party-escrow (FAITHFUL; recover via the spent output datum).

Oracle: pinned original index.pebble @ 9f1ee2ed. Accept compares the raw finite
upper bound with <= deadline (:49-50). Refund compares the raw finite lower
bound with > deadline (:73-82). Settle requires both signatures (:85-89).
Recover (:92-95) fires when the datum does not parse as an Escrow state (a
present datum of another shape, or none at all) and accepts the Constr 0
redeemer. The artifact reads the datum the ledger hands the script from the
spent output: inline, by hash through the witness set, or absent; a Constr 0
datum is a state, everything else (and an unresolved hash) takes recover. The
fixtures keep the spent output datum equal to the ScriptInfo datum, as the
ledger does. Corners outside the battery: a Constr 0 datum whose field is not
an integer decodes strictly and rejects where the source may recover.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-212-pebble-two-party-escrow"
TAG = "cu212"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "index.pebble"

BU, SE = "11" * 28, "22" * 28
DL = 1000000
PRICE = 5000000
ACC, REF, SET = "Constr 0 []", "Constr 1 []", "Constr 2 []"
GOOD = "Constr 0 [I %d]" % DL
TAGD = "Constr 2 [Constr 0 [B #%s, I 0]]" % OWN
OWNIN = txin(OWN, 0, txout(SH, 10000000, script=True, datum="Constr 2 [%s]" % GOOD))
SIBIN = txin(OTHER, 3, txout(SH, 10000000, script=True, datum="Constr 2 [%s]" % GOOD))
FEEIN = txin(OTHER, 1, txout(BEN, 9000000))


def pay(amt, datum=TAGD, who=SE):
    return txout(who, amt, datum=datum)


def own_in(datum, hashed=False):
    """The spent output carries the datum the ledger hands the script."""
    if datum is None:
        d = "Constr 0 []"
    elif hashed:
        d = "Constr 1 [B #%s]" % DH
    else:
        d = "Constr 2 [%s]" % datum
    return txin(OWN, 0, txout(SH, 10000000, script=True, datum=d))


def c(red, sigs, validity, outputs=None, inputs=None, datum=GOOD, purpose=None, hashed=False, witness=True):
    return (ctxv(inputs=inputs or [own_in(datum, hashed), FEEIN],
                 outputs=outputs if outputs is not None else [pay(PRICE)],
                 sigs=sigs, redeemer=red, validity=validity, purpose=purpose or spend(OWN, 0, datum),
                 datums="Map [(B #%s, %s)]" % (DH, datum) if hashed and datum and witness else "Map []"),
            datum, red)


win = rngv(fin(DL - 500), True, fin(DL), True)

rows = [
  ("A1 accept: seller, closed upper D, tagged pay = price", "Accept", "Accept", c(ACC, [SE], win), ORIG + ":41-70"),
  ("A2 accept: closed upper D+1", "Reject", "Reject", c(ACC, [SE], rngv(fin(DL - 500), True, fin(DL + 1), True)), ORIG + ":49-50"),
  ("A3 accept: open upper D+1", "Reject", "Reject", c(ACC, [SE], rngv(fin(DL - 500), True, fin(DL + 1), False)), ORIG + ":49-50 raw boundary"),
  ("A4 accept: open upper D", "Accept", "Accept", c(ACC, [SE], rngv(fin(DL - 500), True, fin(DL), False)), ORIG + ":49-50 raw boundary"),
  ("A5 accept: +inf upper", "Reject", "Reject", c(ACC, [SE], rngv(fin(DL - 500), True)), ORIG + ":48-49 Finite destructure"),
  ("A6 accept: pay price-1", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE - 1)]), ORIG + ":64"),
  ("A7 accept: buyer signs not seller", "Reject", "Reject", c(ACC, [BU], win), ORIG + ":45"),
  ("A8 accept: pay without ref-tag datum", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE, datum="Constr 0 []")]), ORIG + ":66-69"),
  ("A9 accept: wrong ref-tag (other txid)", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE, datum="Constr 2 [Constr 0 [B #%s, I 0]]" % OTHER)]), ORIG + ":68"),
  ("A10 accept: sibling own-credential input", "Reject", "Reject", c(ACC, [SE], win, inputs=[OWNIN, SIBIN, FEEIN]), ORIG + ":54-56"),
  ("A11 accept: first seller output short, 2nd full", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(1000000), pay(PRICE)]), ORIG + ":61-64 find=first"),
  ("A12 accept tag + malformed datum I 5 [recover]", "Accept", "Accept", c(ACC, [SE], win, datum="I 5"), ORIG + ":92-95 recover"),
  ("R1 refund: buyer, closed lower D+1", "Accept", "Accept", c(REF, [BU], rngv(fin(DL + 1), True)), ORIG + ":73-82"),
  ("R2 refund: closed lower D", "Reject", "Reject", c(REF, [BU], rngv(fin(DL), True)), ORIG + ":81"),
  ("R3 refund: open lower D", "Reject", "Reject", c(REF, [BU], rngv(fin(DL), False)), ORIG + ":80-81 raw boundary"),
  ("R4 refund: -inf lower", "Reject", "Reject", c(REF, [BU], ALWAYS), ORIG + ":80 Finite destructure"),
  ("R5 refund: seller signs not buyer", "Reject", "Reject", c(REF, [SE], rngv(fin(DL + 1), True)), ORIG + ":76"),
  ("S1 settle: both sign, any time", "Accept", "Accept", c(SET, [SE, BU], ALWAYS, outputs=[]), ORIG + ":85-89"),
  ("S2 settle: buyer only", "Reject", "Reject", c(SET, [BU], ALWAYS), ORIG + ":88"),
  ("S3 settle: seller only", "Reject", "Reject", c(SET, [SE], ALWAYS), ORIG + ":87"),
  ("V1 recover: absent datum, Constr 0", "Accept", "Accept", c(ACC, [], ALWAYS, datum=None, purpose=spend(OWN, 0, None)), ORIG + ":92-95 missing datum"),
  ("M1 redeemer Constr 3 [], valid datum, both sign", "Reject", "Reject", c("Constr 3 []", [SE, BU], ALWAYS), ORIG + ":37-95 no 4th method"),
  ("M2 minting purpose, both sign, settle", "Reject", "Reject", c(SET, [SE, BU], ALWAYS, purpose="Constr 0 [B #%s]" % CS), ORIG + ":spend-only"),
  ("A13 accept: tag on 2nd seller output, payment on 1st", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE, datum="Constr 0 []"), pay(1, datum=TAGD)]), ORIG + ":61-69 tag+price on first"),
  ("A14 accept: tag index 1 (wrong)", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE, datum="Constr 2 [Constr 0 [B #%s, I 1]]" % OWN)]), ORIG + ":69"),
  ("A15 accept: hashed datum on payout", "Reject", "Reject", c(ACC, [SE], win, outputs=[pay(PRICE, datum="Constr 1 [B #%s]" % DH)]), ORIG + ":66 InlineDatum destructure"),
  ("R6 refund: buyer, closed lower D+2", "Accept", "Accept", c(REF, [BU], rngv(fin(DL + 2), True)), ORIG + ":80-81"),
  ("R7 refund: buyer, open lower D+1", "Accept", "Accept", c(REF, [BU], rngv(fin(DL + 1), False)), ORIG + ":80-81 raw boundary"),
  ("V2 recover: absent datum, Constr 0, nobody signs", "Accept", "Accept", c(ACC, [], ALWAYS, datum=None, purpose=spend(OWN, 0, None)), ORIG + ":92-95 missing datum"),
  ("V3 recover: wrong-tag datum Constr 1, Constr 0", "Accept", "Accept", c(ACC, [], ALWAYS, datum="Constr 1 [I 5]"), ORIG + ":92-95 other constructor"),
  ("V4 recover: bytes datum, Constr 0", "Accept", "Accept", c(ACC, [], ALWAYS, datum="B #aa"), ORIG + ":92-95 non-Constr datum"),
  ("V5 recover: hashed non-state datum, Constr 0", "Accept", "Accept", c(ACC, [], ALWAYS, datum="I 5", hashed=True), ORIG + ":92-95 datum by hash"),
  ("V6 recover: hash with no witness, Constr 0", "Accept", "Accept", c(ACC, [], ALWAYS, datum="I 5", hashed=True, witness=False), ORIG + ":92-95 unresolved hash"),
  ("V7 malformed datum I 5 under refund redeemer", "Reject", "Reject", c(REF, [BU], rngv(fin(DL + 1), True), datum="I 5"), ORIG + ":92-95 no other fallback endpoint"),
  ("V8 absent datum under settle redeemer", "Reject", "Reject", c(SET, [SE, BU], ALWAYS, datum=None, purpose=spend(OWN, 0, None)), ORIG + ":92-95 no other fallback endpoint"),
  ("H1 refund via datum hash: buyer, closed lower D+1", "Accept", "Accept", c(REF, [BU], rngv(fin(DL + 1), True), hashed=True), ORIG + ":73-82 datum by hash"),
  ("H2 refund via datum hash: seller signs not buyer", "Reject", "Reject", c(REF, [SE], rngv(fin(DL + 1), True), hashed=True), ORIG + ":76 datum by hash"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
