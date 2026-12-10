# PROVENANCE (lane w3f-cardalog-pa, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-145-plutus-apps-use-case-multisig-state-mach):
#   unit: CU-145-plutus-apps-use-case-multisig-state-mach
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs
#   fetched blob sha: d4a3f1312349e7daa48a1cfc09f9894a993f7d47 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f re-expression): the spend is parameterized by
# Params (MultiSigStateMachine.hs:87-92). `:- param(machine, data)`
# binds the whole record from the sidecar
# CU-145-plutus-apps-use-case-multisig-state-mach.params.json
# (SUB-PARAM-1; deployment configuration, sha256 bound by the checker):
# signatories 11*28, 22*28, 33*28 and required signatures 2. Only the
# spending purpose exists (:249-250); every other purpose rejects.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original
# MultiSigStateMachine.hs; tags from the unstableMakeIsData
# declarations):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum MSState Holding Constr 0 [] | CollectingSignatures Constr 1
#     [Payment, List PaymentPubKeyHash] | Finished Constr 2 []
#     (:95-105); Payment Constr 0 [Value, Address, POSIXTime] (:71-82)
#   redeemer Input ProposePayment Constr 0 [Payment] | AddSignature
#     Constr 1 [PaymentPubKeyHash] | Cancel Constr 2 [] | Pay Constr 3
#     [] (:114-127)
# WIRE-DATUM: Constr(tags=0;arity=0) @ MultiSigStateMachine.hs:95-105 | Constr(tags=1;arity=2) @ MultiSigStateMachine.hs:95-105 | Constr(tags=2;arity=0) @ MultiSigStateMachine.hs:95-105 | int @ MultiSigStateMachine.hs:95-105 | none @ MultiSigStateMachine.hs:95-105
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ MultiSigStateMachine.hs:114-127 | Constr(tags=1;arity=1) @ MultiSigStateMachine.hs:114-127 | Constr(tags=2;arity=0) @ MultiSigStateMachine.hs:114-127 | Constr(tags=3;arity=0) @ MultiSigStateMachine.hs:114-127 | Constr:4:0 (row 46 no fifth Input case) @ MultiSigStateMachine.hs:114-127
# FENCES (pinned machinery: StateMachine/OnChain.hs:114-141,
# Constraints/OnChain/V2.hs:43-125, ValidityInterval.hs:61-110): the tx
# validity interval must be contained in the constraint interval.
# Interval.from admits +Inf lower or finite >= bound at either closure;
# Interval.lessThan admits -Inf upper, finite < bound at any closure,
# or equal and open.
#   row 1: MultiSigStateMachine.hs:197-204 (propose within locked value: both ACCEPT)
#   row 2: MultiSigStateMachine.hs:197-204 (propose mixed assets within value: both ACCEPT)
#   row 3: MultiSigStateMachine.hs:164-165 (propose amount exactly the locked value: both ACCEPT)
#   row 4: MultiSigStateMachine.hs:205-213 (add signature prepended, signed: both ACCEPT)
#   row 5: MultiSigStateMachine.hs:205-213 (add first signature: both ACCEPT)
#   row 6: MultiSigStateMachine.hs:214-221 (cancel at deadline closed: both ACCEPT)
#   row 7: MultiSigStateMachine.hs:215 (cancel lower open at deadline: both ACCEPT)
#   row 8: MultiSigStateMachine.hs:215 (cancel lower after deadline: both ACCEPT)
#   row 9: MultiSigStateMachine.hs:222-237 (pay to Holding with remainder: both ACCEPT)
#   row 10: MultiSigStateMachine.hs:222-237 (pay everything to Finished: both ACCEPT)
#   row 11: MultiSigStateMachine.hs:225-227 (pay upper open at fence: both ACCEPT)
#   row 12: MultiSigStateMachine.hs:176-179 (pay with three signatures: both ACCEPT)
#   row 13: MultiSigStateMachine.hs:197-204 (propose with unrelated signer present: both ACCEPT)
#   row 14: MultiSigStateMachine.hs:164-165 (propose amount above locked ada: both REJECT)
#   row 15: MultiSigStateMachine.hs:164-165 (propose token above locked: both REJECT)
#   row 16: MultiSigStateMachine.hs:201-203 (propose state unchanged: both REJECT)
#   row 17: MultiSigStateMachine.hs:202 (propose with nonempty sig list: both REJECT)
#   row 18: MultiSigStateMachine.hs:197-204 (propose continuation value short: both REJECT)
#   row 19: MultiSigStateMachine.hs:238 (propose from Collecting: both REJECT)
#   row 20: MultiSigStateMachine.hs:238 (propose from Finished: both REJECT)
#   row 21: MultiSigStateMachine.hs:206 (add non-signatory key: both REJECT)
#   row 22: MultiSigStateMachine.hs:206 (add already-collected key: both REJECT)
#   row 23: MultiSigStateMachine.hs:207 (add signature unsigned: both REJECT)
#   row 24: MultiSigStateMachine.hs:210-212 (add appended not prepended: both REJECT)
#   row 25: MultiSigStateMachine.hs:210-212 (add drops collected key: both REJECT)
#   row 26: MultiSigStateMachine.hs:205-213 (add continuation value short: both REJECT)
#   row 27: MultiSigStateMachine.hs:215 (cancel before deadline: both REJECT)
#   row 28: MultiSigStateMachine.hs:215 (cancel lower unbounded: both REJECT)
#   row 29: MultiSigStateMachine.hs:218 (cancel state unchanged: both REJECT)
#   row 30: MultiSigStateMachine.hs:214-221 (cancel continuation value short: both REJECT)
#   row 31: MultiSigStateMachine.hs:238 (cancel from Holding: both REJECT)
#   row 32: MultiSigStateMachine.hs:176-179 (pay with one of two required: both REJECT)
#   row 33: MultiSigStateMachine.hs:176-179 (pay same key collected twice counts once: both REJECT)
#   row 34: MultiSigStateMachine.hs:153-154,176-179 (pay collected keys not signatories: both REJECT)
#   row 35: MultiSigStateMachine.hs:225-227 (pay upper closed at fence: both REJECT)
#   row 36: MultiSigStateMachine.hs:225-227 (pay upper open past fence: both REJECT)
#   row 37: MultiSigStateMachine.hs:228 (pay recipient short one lovelace: both REJECT)
#   row 38: MultiSigStateMachine.hs:228 (pay recipient wrong address: both REJECT)
#   row 39: MultiSigStateMachine.hs:229 (pay continuation value short: both REJECT)
#   row 40: MultiSigStateMachine.hs:232-234 (pay Finished datum while remainder nonzero: both REJECT)
#   row 41: OnChain.hs:129-131 (pay Finished with token remainder, ada zero: both REJECT)
#   row 42: MultiSigStateMachine.hs:238 (pay from Holding: both REJECT)
#   row 43: OnChain.hs:117 (spent datum absent: both REJECT)
#   row 44: MultiSigStateMachine.hs:95-105 (spent datum malformed: both REJECT)
#   row 45: MultiSigStateMachine.hs:95-105 (collected key not bytes: both REJECT)
#   row 46: MultiSigStateMachine.hs:114-127 (unknown input tag: both REJECT)
#   row 47: OnChain.hs:118 (own input missing: both REJECT)
#   row 48: MultiSigStateMachine.hs:249-250 (minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-145-plutus-apps-use-case-multisig-state-mach.

Oracle: pinned MultiSigStateMachine.hs @ dbafa0ffdc (transition
:195-238 over SM.mkValidator :249-250) plus the pinned state-machine
machinery. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-145-plutus-apps-use-case-multisig-state-mach"
TAG = "cu145"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

S1 = bytes.fromhex("11" * 28)
S2 = bytes.fromhex("22" * 28)
S3 = bytes.fromhex("33" * 28)
S9 = bytes.fromhex("99" * 28)
RECIP = bytes.fromhex("dd" * 28)
SH = bytes.fromhex("5c" * 28)
TOKPOL = bytes.fromhex("ab" * 28)
TXID = bytes.fromhex("ef" * 32)
OTHER_TX = bytes.fromhex("32" * 32)
TOK = (TOKPOL, b"MS", 7)
INADA = 5_000_000
DEADLINE = 2000
NEG_INF = C.Constr(0, ())


def key_addr(pkh):
    return C.Constr(0, (C.pubkey_credential(pkh), C.nothing()))


def sc_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


SCRIPT = sc_addr(SH)
RECIP_ADDR = key_addr(RECIP)


def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    for pol in sorted(inner):
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in inner[pol]))))
    return C.Map(tuple(pairs))


def interval(lo, hi=("pos",)):
    def bound(x):
        if x[0] == "neg":
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (bound(lo), bound(hi)))


def fin(t, closed=True):
    return ("fin", t, closed)


def payment(ada, toks=((TOKPOL, b"MS", 3),), recip=RECIP_ADDR, deadline=DEADLINE):
    return C.Constr(0, (value(ada, toks), recip, C.i(deadline)))


PMT1 = payment(2_000_000, ())
PMT2 = payment(2_000_000)
PMTFULL = payment(5_000_000, (TOK,))
PMTADA = payment(5_000_000, ())
HOLDING = C.Constr(0, ())
FINISHED = C.Constr(2, ())


def collecting(pmt, pks):
    return C.Constr(1, (pmt, C.List(tuple(C.b(p) for p in pks))))


def propose(pmt):
    return C.Constr(0, (pmt,))


def addsig(pk):
    return C.Constr(1, (C.b(pk),))


CANCEL = C.Constr(2, ())
PAY = C.Constr(3, ())


def txout(addr, lovelace, assets=(), datum=None):
    slot = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, value(lovelace, assets), slot, C.nothing()))


def cont_out(datum, ada=INADA, assets=(TOK,)):
    return txout(SCRIPT, ada, assets, datum)


def spend(datum, redeemer, outputs, lo=("neg",), hi=fin(1999), signers=(),
          ada=INADA, assets=(TOK,), slot_datum="auto", ref_tx=TXID, info=None):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0),
                       txout(SCRIPT, ada, assets, datum if isinstance(datum, C.Constr) else None)))
    held = datum if slot_datum == "auto" else slot_datum
    si = info if info is not None else C.spending_script_info(ref_tx, 0, held)
    ti = C.tx_info(inputs=[own], outputs=list(outputs), validity=interval(lo, hi),
                   signatories=list(signers), tx_id=TXID)
    return C.script_context(ti, redeemer, si)


def row(name, data, datum, redeemer, verdict):
    return (name, data, datum, redeemer, verdict, verdict)


def pay_outs(amt_ada=2_000_000, amt_toks=(), recip_ada=None):
    return [txout(RECIP_ADDR, amt_ada if recip_ada is None else recip_ada, amt_toks)]


cases = [
    # ---- accepts (rows 1-13) ----
    row("propose within locked value",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []))]),
        HOLDING, propose(PMT1), "accept"),
    row("propose mixed assets within value",
        spend(HOLDING, propose(PMT2), [cont_out(collecting(PMT2, []))]),
        HOLDING, propose(PMT2), "accept"),
    row("propose amount exactly locked value",
        spend(HOLDING, propose(PMTFULL), [cont_out(collecting(PMTFULL, []))]),
        HOLDING, propose(PMTFULL), "accept"),
    row("add signature prepended signed",
        spend(collecting(PMT1, [S1]), addsig(S2),
              [cont_out(collecting(PMT1, [S2, S1]))], signers=[S2]),
        collecting(PMT1, [S1]), addsig(S2), "accept"),
    row("add first signature",
        spend(collecting(PMT1, []), addsig(S3),
              [cont_out(collecting(PMT1, [S3]))], signers=[S3]),
        collecting(PMT1, []), addsig(S3), "accept"),
    row("cancel at deadline closed",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING)], lo=fin(DEADLINE)),
        collecting(PMT1, [S1]), CANCEL, "accept"),
    row("cancel lower open at deadline",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING)], lo=fin(DEADLINE, False)),
        collecting(PMT1, [S1]), CANCEL, "accept"),
    row("cancel lower after deadline",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING)], lo=fin(2500)),
        collecting(PMT1, [S1]), CANCEL, "accept"),
    row("pay to holding with remainder",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1998)),
        collecting(PMT1, [S1, S2]), PAY, "accept"),
    row("pay everything to finished",
        spend(collecting(PMTFULL, [S1, S2]), PAY,
              pay_outs(5_000_000, (TOK,)), hi=fin(1998)),
        collecting(PMTFULL, [S1, S2]), PAY, "accept"),
    row("pay upper open at fence",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1999, False)),
        collecting(PMT1, [S1, S2]), PAY, "accept"),
    row("pay with three signatures",
        spend(collecting(PMT1, [S1, S2, S3]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1998)),
        collecting(PMT1, [S1, S2, S3]), PAY, "accept"),
    row("propose with unrelated signer present",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []))], signers=[S9]),
        HOLDING, propose(PMT1), "accept"),
    # ---- rejects (rows 14-48) ----
    row("propose amount above locked ada",
        spend(HOLDING, propose(payment(6_000_000, ())), [cont_out(collecting(payment(6_000_000, ()), []))]),
        HOLDING, propose(payment(6_000_000, ())), "reject"),
    row("propose token above locked",
        spend(HOLDING, propose(payment(0, ((TOKPOL, b"MS", 8),))), [cont_out(collecting(payment(0, ((TOKPOL, b"MS", 8),)), []))]),
        HOLDING, propose(payment(0, ((TOKPOL, b"MS", 8),))), "reject"),
    row("propose state unchanged",
        spend(HOLDING, propose(PMT1), [cont_out(HOLDING)]),
        HOLDING, propose(PMT1), "reject"),
    row("propose with nonempty sig list",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, [S1]))]),
        HOLDING, propose(PMT1), "reject"),
    row("propose continuation value short",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []), ada=4_999_999)]),
        HOLDING, propose(PMT1), "reject"),
    row("propose from collecting",
        spend(collecting(PMT1, [S1]), propose(PMT2), [cont_out(collecting(PMT2, []))]),
        collecting(PMT1, [S1]), propose(PMT2), "reject"),
    row("propose from finished",
        spend(FINISHED, propose(PMT1), [cont_out(collecting(PMT1, []))]),
        FINISHED, propose(PMT1), "reject"),
    row("add non-signatory key",
        spend(collecting(PMT1, [S1]), addsig(S9),
              [cont_out(collecting(PMT1, [S9, S1]))], signers=[S9]),
        collecting(PMT1, [S1]), addsig(S9), "reject"),
    row("add already-collected key",
        spend(collecting(PMT1, [S1]), addsig(S1),
              [cont_out(collecting(PMT1, [S1, S1]))], signers=[S1]),
        collecting(PMT1, [S1]), addsig(S1), "reject"),
    row("add signature unsigned",
        spend(collecting(PMT1, [S1]), addsig(S2),
              [cont_out(collecting(PMT1, [S2, S1]))]),
        collecting(PMT1, [S1]), addsig(S2), "reject"),
    row("add appended not prepended",
        spend(collecting(PMT1, [S1]), addsig(S2),
              [cont_out(collecting(PMT1, [S1, S2]))], signers=[S2]),
        collecting(PMT1, [S1]), addsig(S2), "reject"),
    row("add drops collected key",
        spend(collecting(PMT1, [S1]), addsig(S2),
              [cont_out(collecting(PMT1, [S2]))], signers=[S2]),
        collecting(PMT1, [S1]), addsig(S2), "reject"),
    row("add continuation value short",
        spend(collecting(PMT1, [S1]), addsig(S2),
              [cont_out(collecting(PMT1, [S2, S1]), ada=4_999_999)], signers=[S2]),
        collecting(PMT1, [S1]), addsig(S2), "reject"),
    row("cancel before deadline",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING)], lo=fin(1999)),
        collecting(PMT1, [S1]), CANCEL, "reject"),
    row("cancel lower unbounded",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING)], lo=("neg",)),
        collecting(PMT1, [S1]), CANCEL, "reject"),
    row("cancel state unchanged",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(collecting(PMT1, [S1]))], lo=fin(DEADLINE)),
        collecting(PMT1, [S1]), CANCEL, "reject"),
    row("cancel continuation value short",
        spend(collecting(PMT1, [S1]), CANCEL, [cont_out(HOLDING, ada=4_999_999)], lo=fin(DEADLINE)),
        collecting(PMT1, [S1]), CANCEL, "reject"),
    row("cancel from holding",
        spend(HOLDING, CANCEL, [cont_out(HOLDING)], lo=fin(DEADLINE)),
        HOLDING, CANCEL, "reject"),
    row("pay with one of two required",
        spend(collecting(PMT1, [S1]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1999)),
        collecting(PMT1, [S1]), PAY, "reject"),
    row("pay same key collected twice",
        spend(collecting(PMT1, [S1, S1]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1999)),
        collecting(PMT1, [S1, S1]), PAY, "reject"),
    row("pay collected keys not signatories",
        spend(collecting(PMT1, [S9, bytes.fromhex("88" * 28)]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1999)),
        collecting(PMT1, [S9, bytes.fromhex("88" * 28)]), PAY, "reject"),
    row("pay upper closed at fence",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1999)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay upper open past fence",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(2000, False)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay recipient short one lovelace",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000)] + pay_outs(recip_ada=1_999_999), hi=fin(1998)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay recipient wrong address",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=3_000_000), txout(key_addr(S9), 2_000_000)], hi=fin(1998)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay continuation value short",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(HOLDING, ada=2_999_999)] + pay_outs(), hi=fin(1998)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay finished datum while remainder nonzero",
        spend(collecting(PMT1, [S1, S2]), PAY,
              [cont_out(FINISHED, ada=3_000_000)] + pay_outs(), hi=fin(1998)),
        collecting(PMT1, [S1, S2]), PAY, "reject"),
    row("pay finished with token remainder",
        spend(collecting(PMTADA, [S1, S2]), PAY,
              pay_outs(5_000_000, ()), hi=fin(1998)),
        collecting(PMTADA, [S1, S2]), PAY, "reject"),
    row("pay from holding",
        spend(HOLDING, PAY, [cont_out(HOLDING, ada=3_000_000)] + pay_outs(), hi=fin(1998)),
        HOLDING, PAY, "reject"),
    row("spent datum absent",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []))], slot_datum=None),
        HOLDING, propose(PMT1), "reject"),
    row("spent datum malformed",
        spend(C.i(7), propose(PMT1), [cont_out(collecting(PMT1, []))]),
        C.i(7), propose(PMT1), "reject"),
    row("collected key not bytes",
        spend(C.Constr(1, (PMT1, C.List((C.i(5),)))), addsig(S2),
              [cont_out(collecting(PMT1, [S2, S1]))], signers=[S2]),
        C.Constr(1, (PMT1, C.List((C.i(5),)))), addsig(S2), "reject"),
    row("unknown input tag",
        spend(HOLDING, C.Constr(4, ()), [cont_out(HOLDING)]),
        HOLDING, C.Constr(4, ()), "reject"),
    row("own input missing",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []))], ref_tx=OTHER_TX),
        HOLDING, propose(PMT1), "reject"),
    row("minting purpose",
        spend(HOLDING, propose(PMT1), [cont_out(collecting(PMT1, []))],
              info=C.minting_script_info(TOKPOL)),
        HOLDING, propose(PMT1), "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
