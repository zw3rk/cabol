# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-112-opshin-example-vesting
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/vesting.py
#   fetched blob sha: 2f3f9bab877b85c0c7f505ced9beefb668dc355c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vesting.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: vesting.py:5-8 KIND VestingParams(PlutusData) {beneficiary: bytes, deadline: POSIXTime} (OpShin record hash tag, Constr 1441327542 arity 2)
#   redeemer: none (the validator takes only the ScriptContext, vesting.py:31; the redeemer inside it is never read)
# WIRE-DATUM: Constr(tags=0|1|1441327542;arity=1|2|3)|int|none @ vesting.py:5-8
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int|bytes @ vesting.py:31-33
#   row 1: vesting.py:11-12,15-20
#   row 2: vesting.py:11-12,15-20
#   row 3: vesting.py:15-20
#   row 4: vesting.py:15-20
#   row 5: vesting.py:15-20
#   row 6: vesting.py:15-20
#   row 7: vesting.py:15-20
#   row 8: vesting.py:15-20
#   row 9: vesting.py:15-20
#   row 10: vesting.py:11-12
#   row 11: vesting.py:11-12
#   row 12: vesting.py:11-12
#   row 13: vesting.py:11-12
#   row 14: vesting.py:35
#   row 15: vesting.py:35
#   row 16: vesting.py:35
#   row 17: vesting.py:34
#   row 18: vesting.py:34-36
#   row 19: vesting.py:31
#   row 20: vesting.py:31
#   row 21: vesting.py:33
#   row 22: vesting.py:33
#   row 23: vesting.py:33
#   row 24: vesting.py:33
#   row 25: vesting.py:5-8
#   row 26: vesting.py:5-8
#   row 27: vesting.py:5-8
#   row 28: vesting.py:5-8
#   row 29: vesting.py:5-8
#   row 30: vesting.py:5-8
#   row 31: vesting.py:5-8
#   row 32: vesting.py:5-8
#   row 33: vesting.py:5-8
#   row 34: vesting.py:5-8
#   row 35: vesting.py:35
#   row 36: vesting.py:15-20
#   row 37: vesting.py:15-20
#!/usr/bin/env python3
"""Battery CU-112 OpShin vesting (Wave 3d-3, FAITHFUL: 0 disclosed rows).

Oracle: pinned original examples/smart_contracts/vesting.py @ 87081774,
validator (vesting.py:31-38): the purpose must be Spending (:33); the
datum is resolved from the spent input's resolved output (own_spent_utxo,
:34; resolve_datum_unsafe, :35: inline datum, else the tx datums entry of
a datum hash, else failure); the beneficiary must be among the
signatories (:11-12,36); and the whole validity range must lie in
make_from(deadline) (:15-20,28,37), i.e. contains() of the OpShin
interval library (interval.py:67-83 at the pinned commit): the lower
bound of the range must not precede [deadline (closed lower, ties order
open after closed), the upper side is always satisfied (PosInf closed).
The redeemer is never read (:31).

The prelude of the pinned commit is the Plutus V3 api (opshin/prelude.py
imports opshin.ledger.api_v3), so every row is fed through the V3
ScriptContext the original itself decodes; rows carry the resolved input
datum (inline or hash + tx datums map) the original reads, plus the same
datum in the ScriptInfo the artifact reads.

The datum record tag is usually the OpShin record hash tag 1441327542
(not spelled in the source bytes: derived by the compiler; value-checked
by the PasCard and Karda siblings of this unit), but the original reads
fields positionally with no tag check at all (type_impls.py:596-611
ConstantNthFieldFast). The artifact gates tags 0, 1 and 1441327542
explicitly via UN_CONSTR_TAG and retags the positional fields into the
OPEN `VestingParams` (the CU-234/CU-024 idiom): beneficiary-signed datums
of tag 0, tag 1, tag 0 with a trailing field, and tag 0 by hash accept
exactly like the original. Disclosed differences: none (0 rows). The
lower-bound test reads Ctx.RawValidity, so the open lower bound at
deadline-1 and the PosInf lower bound match the source's compare walk.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-112-opshin-example-vesting"
TAG = "cu112"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BEN = bytes.fromhex("11" * 28)
STR = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("bb" * 32)
OTHER_TXID = bytes.fromhex("cc" * 32)
HASH = bytes.fromhex("dd" * 32)
DEADLINE = 1000
HTAG = 1441327542


def vd(ben=BEN, deadline=DEADLINE, tag=HTAG):
    return C.Constr(tag, (C.b(ben), C.i(deadline)))


D = vd()
U = C.Constr(0, ())


def lower(lo, closed=True, upper=None):
    """Interval with a finite lower bound; upper PosInf closed unless given."""
    up = C.bound(C.pos_inf(), True) if upper is None else upper
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), closed), up))


def out(datum_field):
    return C.Constr(C.TX_OUT_TAG, (C.ledger_address(BEN), C.ada_value(5_000_000), datum_field, C.nothing()))


NO_DATUM = C.Constr(C.NO_OUTPUT_DATUM_TAG, ())


def inline(d):
    return C.Constr(2, (d,))


def by_hash(h=HASH):
    return C.Constr(1, (C.b(h),))


def txin(txid, idx, datum_field):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out(datum_field)))


def sctx(signers, validity, datum=D, redeemer=U, purpose=None, mode="inline", extra_inputs=()):
    """Spending context: the resolved own input carries the datum the
    original reads (vesting.py:34-35); the ScriptInfo carries the same one."""
    datums = None
    if datum is None:
        field = NO_DATUM
    elif mode == "inline":
        field = inline(datum)
    else:
        field = by_hash()
        datums = C.Map(((C.b(HASH), datum),))
    info = C.tx_info(inputs=list(extra_inputs) + [txin(TXID, 0, field)],
                     signatories=list(signers), validity=validity, datums=datums)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


AFTER = lower(DEADLINE + 4000)
AT = lower(DEADLINE)
BEFORE = lower(DEADLINE - 1)
HALF = lower(DEADLINE, True, C.bound(C.finite(DEADLINE + 9000), False))
NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.pos_inf(), True)))
POSINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True)))


cases = [
    ("beneficiary signs, closed lower bound after deadline", sctx([BEN], AFTER), D, U, "accept", "accept"),  # vesting.py:11-12,15-20 beneficiary signs, range after the deadline
    ("beneficiary signs, closed lower bound at deadline", sctx([BEN], AT), D, U, "accept", "accept"),  # vesting.py:11-12,15-20 closed lower bound ties at the deadline
    ("closed lower bound one before deadline", sctx([BEN], BEFORE), D, U, "reject", "reject"),  # vesting.py:15-20 range starts before the deadline
    ("ledger-shaped half-open range at deadline", sctx([BEN], HALF), D, U, "accept", "accept"),  # vesting.py:15-20 finite upper bound does not matter (PosInf closed contains it)
    ("open lower bound at deadline", sctx([BEN], lower(DEADLINE, False)), D, U, "accept", "accept"),  # vesting.py:15-20 open lower bound at the deadline orders after the closed one
    ("open lower bound one after deadline", sctx([BEN], lower(DEADLINE + 1, False)), D, U, "accept", "accept"),  # vesting.py:15-20 open lower bound after the deadline
    ("open lower bound two before deadline", sctx([BEN], lower(DEADLINE - 2, False)), D, U, "reject", "reject"),  # vesting.py:15-20 lower bound earlier than the deadline
    ("negative-infinite lower bound", sctx([BEN], NEGINF), D, U, "reject", "reject"),  # vesting.py:15-20 range reaches back before the deadline
    ("closed lower bound far after deadline", sctx([BEN], lower(DEADLINE * 1000)), D, U, "accept", "accept"),  # vesting.py:15-20 later range
    ("stranger signs after deadline", sctx([STR], AFTER), D, U, "reject", "reject"),  # vesting.py:11-12 beneficiary missing
    ("nobody signs after deadline", sctx([], AFTER), D, U, "reject", "reject"),  # vesting.py:11-12 no signatory
    ("stranger and beneficiary both sign", sctx([STR, BEN], AFTER), D, U, "accept", "accept"),  # vesting.py:11-12 membership test
    ("stranger signs before deadline", sctx([STR], BEFORE), D, U, "reject", "reject"),  # vesting.py:11-12 neither leg holds
    ("datum by hash resolved from tx datums, beneficiary signs", sctx([BEN], AFTER, mode="hash"), D, U, "accept", "accept"),  # vesting.py:35 resolve_datum_unsafe reads tx datums for a hash
    ("datum by hash, stranger signs", sctx([STR], AFTER, mode="hash"), D, U, "reject", "reject"),  # vesting.py:35 hash-resolved datum, beneficiary missing
    ("no datum attached", sctx([BEN], AFTER, datum=None), None, U, "reject", "reject"),  # vesting.py:35 resolve_datum_unsafe asserts a datum
    ("own input found after another input", sctx([BEN], AFTER, extra_inputs=[txin(OTHER_TXID, 3, inline(vd(STR, DEADLINE * 100)))]), D, U, "accept", "accept"),  # vesting.py:34 own_spent_utxo scans inputs by out_ref
    ("own datum governs, other input datum ignored", sctx([STR], AFTER, extra_inputs=[txin(OTHER_TXID, 3, inline(vd(STR)))]), D, U, "reject", "reject"),  # vesting.py:34-36 only the own input datum counts
    ("int redeemer", sctx([BEN], AFTER, redeemer=C.i(7)), D, C.i(7), "accept", "accept"),  # vesting.py:31 redeemer never read
    ("bytes redeemer", sctx([BEN], AFTER, redeemer=C.b(b"x")), D, C.b(b"x"), "accept", "accept"),  # vesting.py:31 redeemer never read
    ("minting purpose", sctx([BEN], AFTER, purpose=C.minting_script_info(bytes([5]) * 28)), D, U, "reject", "reject"),  # vesting.py:33 assert isinstance(purpose, Spending)
    ("rewarding purpose", sctx([BEN], AFTER, purpose=C.rewarding_script_info()), D, U, "reject", "reject"),  # vesting.py:33 non-Spending purpose
    ("certifying purpose", sctx([BEN], AFTER, purpose=C.certifying_script_info()), D, U, "reject", "reject"),  # vesting.py:33 non-Spending purpose
    ("proposing purpose", sctx([BEN], AFTER, purpose=C.proposing_script_info()), D, U, "reject", "reject"),  # vesting.py:33 non-Spending purpose
    ("integer datum", sctx([BEN], AFTER, datum=C.i(5)), C.i(5), U, "reject", "reject"),  # vesting.py:5-8 datum is not a VestingParams record
    ("beneficiary field is an integer", sctx([BEN], AFTER, datum=C.Constr(HTAG, (C.i(1), C.i(DEADLINE)))), C.Constr(HTAG, (C.i(1), C.i(DEADLINE))), U, "reject", "reject"),  # vesting.py:5-8 beneficiary: bytes
    ("deadline field is bytes", sctx([BEN], AFTER, datum=C.Constr(HTAG, (C.b(BEN), C.b(b"x")))), C.Constr(HTAG, (C.b(BEN), C.b(b"x"))), U, "reject", "reject"),  # vesting.py:5-8 deadline: POSIXTime
    ("one-field datum", sctx([BEN], AFTER, datum=C.Constr(HTAG, (C.b(BEN),))), C.Constr(HTAG, (C.b(BEN),)), U, "reject", "reject"),  # vesting.py:5-8 deadline field missing
    ("swapped field order", sctx([BEN], AFTER, datum=C.Constr(HTAG, (C.i(DEADLINE), C.b(BEN)))), C.Constr(HTAG, (C.i(DEADLINE), C.b(BEN))), U, "reject", "reject"),  # vesting.py:5-8 field order beneficiary then deadline
    ("tag-0 datum, stranger signs", sctx([STR], AFTER, datum=vd(tag=0)), vd(tag=0), U, "reject", "reject"),  # vesting.py:5-8 the signature leg fails whatever the tag
    ("tag-0 datum, beneficiary signs (disclosed strictness)", sctx([BEN], AFTER, datum=vd(tag=0)), vd(tag=0), U, "accept", "accept"),  # vesting.py:5-8 fields read by position, tag unchecked; artifact gates tags 0/1/1441327542 and retags positionally
    ("tag-1 datum, beneficiary signs (disclosed strictness)", sctx([BEN], AFTER, datum=vd(tag=1)), vd(tag=1), U, "accept", "accept"),  # vesting.py:5-8 fields read by position, tag unchecked; artifact gates tags 0/1/1441327542 and retags positionally
    ("record tag with trailing field (OPEN positional read)", sctx([BEN], AFTER, datum=C.Constr(HTAG, (C.b(BEN), C.i(DEADLINE), C.i(0)))), C.Constr(HTAG, (C.b(BEN), C.i(DEADLINE), C.i(0))), U, "accept", "accept"),  # vesting.py:5-8 positional read, no arity check; artifact decodes exact arity
    ("tag-0 datum with trailing field (disclosed strictness)", sctx([BEN], AFTER, datum=C.Constr(0, (C.b(BEN), C.i(DEADLINE), C.i(0)))), C.Constr(0, (C.b(BEN), C.i(DEADLINE), C.i(0))), U, "accept", "accept"),  # vesting.py:5-8 positional read, no tag check; artifact gates tags 0/1/1441327542 and retags positionally
    ("tag-0 datum by hash (disclosed strictness)", sctx([BEN], AFTER, datum=vd(tag=0), mode="hash"), vd(tag=0), U, "accept", "accept"),  # vesting.py:35 hash-resolved datum with an off tag; artifact gates tags 0/1/1441327542 and retags positionally
    ("open lower bound one before deadline (raw bound, ledger-unreachable)", sctx([BEN], lower(DEADLINE - 1, False)), D, U, "reject", "reject"),  # vesting.py:15-20 compare walk orders deadline-1 before the deadline; the fence reads effective lower bound t+1
    ("positive-infinite lower bound (raw bound, ledger-unreachable)", sctx([BEN], POSINF), D, U, "accept", "accept"),  # vesting.py:15-20 degenerate PosInf lower bound compares after the deadline; the fence rejects a non-finite lower bound
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
