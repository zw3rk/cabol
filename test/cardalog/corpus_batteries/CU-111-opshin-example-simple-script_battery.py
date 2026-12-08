# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-111-opshin-example-simple-script
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/simple_script.py
#   fetched blob sha: 3c397221ee25a2d86aafd9098dc292d5707e3560 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c (== SOURCE.md cardalog pin and fetch manifest row)
#   artifact: batches/3/rewrite-CU-111-opshin-example-simple-script.clog (batch rewrite: adds the
#   RequireBefore leg over tx_validity_end/2; STALE pilot inexpressibility claim re-verified FALSE)
# DEPLOYMENT (w3a open-world re-expression): the source Script parameter is one
# Script tree (simple_script.py:111-112). The artifact binds it as the single
# `:- param(deployed_script, script)` value in the ORIGINAL wire shape
# (RequireSignature = Constr 0 [vkh], RequireBefore = Constr 4 [t],
# RequireAfter = Constr 5 [t]); one sidecar per form (sha256 bound by the
# checker, SIDECARS below): sig = RequireSignature(0x11*28), after =
# RequireAfter(1000), before = RequireBefore(2000). Rows are read against the
# matching single-form source deployment (sig rows 1-15, after rows 16-29,
# before rows 30-41). Rows that carry the other forms' time ranges or signers
# are cross-form contexts: the source script ignores what its form does not read.
# WIRE SHAPE (verified row-by-row against the fetched original simple_script.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the source declares no spent datum: validator takes only
#   script, signatories, validity_range, simple_script.py:54-55,113-116)
#   redeemer: never read (only signatories and validity_range are touched, :113-116);
#   the battery feeds i(0) as the inert redeemer
#   validator core: validate_script(script, signatories, valid_range) (:54-116)
#   sig accept: script.vkeyhash in signatories (:60-61)
#   after accept: Finite closed lower L with L >= t (:93-101); open lower L with L > t
#   (:99-100); +inf lower accepts (:102-103); -inf lower rejects (:104-105)
#   before accept: Finite closed upper U with U <= t (:80-85); open upper U with U < t
#   (:84-85); +inf upper rejects (:88-89); -inf upper accepts (:90-91)
# WIRE-DATUM: none | int @ simple_script.py:54-55
#   (the source takes no spent datum; the battery feeds none, plus int 5 on
#   the unread-datum rows proving the value is ignored)
# WIRE-REDEEMER: int | Constr(tags=9;arity=1) @ simple_script.py:113-116
#   (the source never reads the redeemer; the battery feeds inert i(0),
#   plus an unread Constr payload row proving the value is ignored)
#   Sig form (RequireSignature(S1)):
#   row 1: simple_script.py:60-61 (S1 signs: member)
#   row 2: simple_script.py:60-61 (nobody signs)
#   row 3: simple_script.py:60-61 (non-member signs)
#   row 4: simple_script.py:60-61 (S1 among 2, garbage redeemer/datum unread)
#   row 5: simple_script.py:60-61 (after lower 999, Sig-only: reject)
#   row 6: simple_script.py:93-101 (after open lower 999)
#   row 7: simple_script.py:60-61 (after +inf lower, Sig-only: reject)
#   row 8: simple_script.py:60-61 (before upper 2000, Sig-only: reject)
#   row 9: simple_script.py:80-85 (before open upper 2000)
#   row 10: simple_script.py:60-61 (before unbounded, Sig-only: reject)
#   row 11: simple_script.py:60-61 (before -inf upper, Sig-only: reject)
#   row 12: simple_script.py:60-61,111 (minting S1 signs, Purpose.any)
#   row 13: simple_script.py:93-101 (CROSS closed [1500,1800])
#   row 14: simple_script.py:93-101 (CROSS closed lower 5000)
#   row 15: simple_script.py:80-85 (CROSS closed upper 1500)
#   row 16: simple_script.py:60-61,111 (rewarding S1 signs, Purpose.any: source accepts, artifact rejects, disclosed)
#   row 17: simple_script.py:60-61,111 (certifying S1 signs, Purpose.any: source accepts, artifact rejects, disclosed)
#   row 18: simple_script.py:60-61,111 (voting S1 signs, Purpose.any: source accepts, artifact rejects, disclosed)
#   row 19: simple_script.py:60-61,111 (proposing S1 signs, Purpose.any: source accepts, artifact rejects, disclosed)
#   After form (RequireAfter(1000)):
#   row 20: simple_script.py:98-99 (after closed lower 999: reject)
#   row 21: simple_script.py:98-99 (after closed lower 1000: accept)
#   row 22: simple_script.py:98-99 (after closed lower 1001: accept)
#   row 23: simple_script.py:100-101 (after open lower 999: reject)
#   row 24: simple_script.py:100-101 (after open lower 1000: reject)
#   row 25: simple_script.py:100-101 (after open lower 1001: accept)
#   row 26: simple_script.py:102-103 (after +inf lower: accept)
#   row 27: simple_script.py:93-101 (after closed 1000, finite upper unread: accept)
#   row 28: simple_script.py:93-105,111 (minting lower 1500, Purpose.any: accept)
#   row 29: simple_script.py:98-99 (minting S1 signs lower 0, After dead: reject)
#   row 30: simple_script.py:113-116 (garbage redeemer/datum lower 1500 unread: accept)
#   row 31: simple_script.py:60-61 (S1 signs lower 0, After form: reject)
#   row 32: simple_script.py:60-61 (unrelated key signs lower 0: reject)
#   row 33: simple_script.py:98-99 (unrelated key signs lower 1500: both accept)
#   Before form (RequireBefore(2000)):
#   row 34: simple_script.py:84-86 (before -inf lower closed upper 2000: accept)
#   row 35: simple_script.py:84-86 (before closed upper 2001: reject)
#   row 36: simple_script.py:87-88 (before open upper 2000: reject)
#   row 37: simple_script.py:87-88 (before open upper 2001: reject)
#   row 38: simple_script.py:87-88 (before open upper 2002: reject)
#   row 39: simple_script.py:90-91 (before -inf upper: accept)
#   row 40: simple_script.py:88-89 (before +inf upper: both reject)
#   row 41: simple_script.py:80-92,111 (minting upper 1500, Purpose.any: accept)
#   row 42: simple_script.py:80-92 (S1 signs upper 5000, Before form fails: reject)
#   row 43: simple_script.py:80-92 (unrelated key signs upper 5000: reject)
#   row 44: simple_script.py:84-86 (unrelated key signs upper 1500: both accept)
#   row 45: simple_script.py:113-116 (garbage redeemer upper 1500 unread: accept)
#   row 46: simple_script.py:62-65 (AllOf[Sig S1, After 1000, Before 2000]: S1 signs, lower 1000, open upper 1999: accept)
#   row 47: simple_script.py:62-65 (AllOf: S1 signs, lower 999: reject)
#   row 48: simple_script.py:62-65 (AllOf: nobody signs, window ok: reject)
#   row 49: simple_script.py:78-91 (AllOf: S1 signs, open upper 2000: reject)
#   row 50: simple_script.py:84-86 (AllOf: S1 signs, closed upper 2000, lower 1000: accept)
#   row 51: simple_script.py:111-116 (AllOf: minting purpose, all legs true: accept)
#   row 52: simple_script.py:66-69 (AnyOf[Sig S1, After 1000]: S1 signs, lower 0: accept)
#   row 53: simple_script.py:66-69 (AnyOf: nobody signs, lower 1000: accept)
#   row 54: simple_script.py:66-69 (AnyOf: nobody signs, lower 999: reject)
#   row 55: simple_script.py:102-103 (AnyOf: nobody signs, +inf lower: accept)
#   row 56: simple_script.py:104-105 (AnyOf: nobody signs, -inf lower: reject)
#   row 57: simple_script.py:70-77 (MOf(2,[Sig S1, After 1000, Before 2000]): S1 signs and lower 1000, upper +inf: accept)
#   row 58: simple_script.py:70-77 (MOf: S1 signs only (lower 0, upper +inf): reject)
#   row 59: simple_script.py:70-77 (MOf: nobody signs, after and before hold: accept)
#   row 60: simple_script.py:70-77 (MOf: nobody signs, only after holds: reject)
#   row 61: simple_script.py:70-77 (MOf: S1 signs and closed upper 2000, lower 0: accept)
#   row 62: simple_script.py:70-77 (MOf: all three hold: accept)
#   row 63: simple_script.py:62-77 (AllOf[AnyOf[Sig S1, Sig SX], MOf(1,[After 1000, Before 500])]: SX signs, lower 1000: source accepts, artifact rejects, disclosed)
#   row 64: simple_script.py:62-77 (nested script: nobody signs, lower 1000: both REJECT)
#   row 65: simple_script.py:62-77 (nested script: S1 signs, lower 0, upper +inf: both REJECT)
#   row 66: simple_script.py:62-77 (nested script: S1 signs, lower 0, closed upper 400: source accepts, artifact rejects, disclosed)
#   row 67: simple_script.py:62-77 (nested script: S1 signs, -inf lower, +inf upper: both REJECT)
#   row 68: simple_script.py:106-107 (AnyOf[Sig S1, constructor 6]: S1 signs: the eager child evaluation aborts (assert False): both REJECT)
#   row 69: simple_script.py:106-107 (AnyOf[Sig S1, constructor 6]: nobody signs: both REJECT)
#!/usr/bin/env python3
"""Battery CU-111-opshin-example-simple-script (PARTIAL: nested composites and four purposes).

Oracle: pinned original examples/smart_contracts/simple_script.py @ 8708177.
The source Script parameter is one Script tree; the artifact binds one tree
per deployment in the original Constr wire shape (one sidecar per form) and
evaluates it with the unrolled rule over tx_signed_by/2 and the raw validity
interval (tx_validity/2): RequireSignature, RequireAllOf, RequireAnyOf,
RequireMOf, RequireBefore, RequireAfter, for the spending and minting purposes
(the source validator is purpose-agnostic, :113-116). Open/closed flags and
infinite bounds are read exactly (:79-105).
69 rows, dflt/-O1 agree. Dual-verdict rows: (name, data, datum, redeemer,
orig, art). Disclosed differences (fail-closed only): rows 16-19, the source
validator is purpose-agnostic (:113-116) and the artifact has entry clauses for
spending and minting only, so rewarding, certifying, voting and proposing
contexts reject; rows 63 and 66, a script with a composite nested below the top
composite: the artifact unrolls validate_script to one composite level (no
recursion), so it rejects the deeper tree that the source evaluates and
accepts.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-111-opshin-example-simple-script"
TAG = "cu111"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECARS = {
    "sig": os.path.join(W, "test/cardalog/corpus_batteries",
                        "CU-111-opshin-example-simple-script.sig.params.json"),
    "after": os.path.join(W, "test/cardalog/corpus_batteries",
                          "CU-111-opshin-example-simple-script.after.params.json"),
    "before": os.path.join(W, "test/cardalog/corpus_batteries",
                           "CU-111-opshin-example-simple-script.before.params.json"),
}
for _f in ("allof", "anyof", "mof", "nested", "badchild"):
    SIDECARS[_f] = os.path.join(W, "test/cardalog/corpus_batteries",
                                "CU-111-opshin-example-simple-script.%s.params.json" % _f)

S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
DEAD = bytes(28)
TXID = bytes.fromhex("aa" * 32)
RED = C.i(0)
MINT = C.minting_script_info(bytes([5]) * 28)


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


ALWAYS = rng()


def ctx(signers=(), validity=None, redeemer=RED, datum=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     signatories=list(signers),
                     validity=ALWAYS if validity is None else validity)
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, datum))
    return C.script_context(info, redeemer, si)


def sig_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("sig S1 signs always-range", ctx([S1]), None, RED, "accept", "accept"),  # :60-61
        ("sig nobody signs always-range", ctx(), None, RED, "reject", "reject"),  # :60-61
        ("sig other key signs", ctx([SX]), None, RED, "reject", "reject"),  # :60-61
        ("sig S1 among 2 garbage redeemer datum present", ctx([SX, S1], redeemer=C.Constr(9, (C.b(b"\x00"),)), datum=C.i(5)), C.i(5), C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :60-61 redeemer/datum unread
        ("after closed lower 999 +inf upper no signer (Sig form: reject)", ctx(validity=v(999, True, None)), None, RED, "reject", "reject"),  # :60-61 single-form Sig
        ("after open lower 999 no signer ", ctx(validity=v(999, False, None)), None, RED, "reject", "reject"),  # :100-101 open lower
        ("after +inf lower no signer (start fails; Sig-only: reject)", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "reject", "reject"),  # :60-61
        ("before closed upper 2000 no signer (Sig form: reject)", ctx(validity=v(None, True, 2000, True)), None, RED, "reject", "reject"),  # single-form Sig
        ("before open upper 2000 no signer ", ctx(validity=v(None, True, 2000, False)), None, RED, "reject", "reject"),  # :87-88 open upper
        ("before unbounded no signer (Sig form: reject)", ctx(validity=v(None, True, None, True)), None, RED, "reject", "reject"),  # :60-61
        ("before -inf upper no signer (Sig form: reject)", ctx(validity=C.Constr(0, (C.bound(C.finite(0), True), C.bound(C.Constr(0, ()), True)))), None, RED, "reject", "reject"),  # :60-61
        ("minting S1 signs (Purpose.any)", ctx([S1], purpose=MINT), None, RED, "accept", "accept"),  # :60-61 + :111
        ("CROSS no signer closed [1500,1800]", ctx(validity=v(1500, True, 1800, True)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
        ("CROSS no signer closed lower 5000", ctx(validity=v(5000, True, None)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
        ("CROSS no signer closed upper 1500", ctx(validity=v(None, True, 1500, True)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
        ("rewarding S1 signs (Purpose.any; disclosed)", ctx([S1], purpose=C.rewarding_script_info()), None, RED, "accept", "reject"),  # :60-61 + :111
        ("certifying S1 signs (Purpose.any; disclosed)", ctx([S1], purpose=C.certifying_script_info()), None, RED, "accept", "reject"),  # :60-61 + :111
        ("voting S1 signs (Purpose.any; disclosed)", ctx([S1], purpose=C.voting_script_info()), None, RED, "accept", "reject"),  # :60-61 + :111
        ("proposing S1 signs (Purpose.any; disclosed)", ctx([S1], purpose=C.proposing_script_info()), None, RED, "accept", "reject"),  # :60-61 + :111
    ]


def after_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("after closed 999 no signer", ctx(validity=v(999, True, None)), None, RED, "reject", "reject"),  # :98-99
        ("after closed 1000 no signer", ctx(validity=v(1000, True, None)), None, RED, "accept", "accept"),  # :98-99
        ("after closed 1001 no signer", ctx(validity=v(1001, True, None)), None, RED, "accept", "accept"),  # :98-99
        ("after open 999 no signer", ctx(validity=v(999, False, None)), None, RED, "reject", "reject"),  # :100-101
        ("after open 1000 no signer", ctx(validity=v(1000, False, None)), None, RED, "reject", "reject"),  # :100-101
        ("after open 1001 no signer", ctx(validity=v(1001, False, None)), None, RED, "accept", "accept"),  # :100-101
        ("after +inf lower (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "accept", "accept"),  # :102-103 disclosed
        ("after closed 1000 finite upper 5000 (upper unread)", ctx(validity=v(1000, True, 5000, True)), None, RED, "accept", "accept"),  # upper unread
        ("minting no signer closed lower 1500 (Purpose.any)", ctx(validity=v(1500, True, 5000, True), purpose=MINT), None, RED, "accept", "accept"),  # :93-105 + :111
        ("minting S1 signs lower 0", ctx([S1], validity=v(0, True, None), purpose=MINT), None, RED, "reject", "reject"),  # :98-99
        ("garbage redeemer/datum no signer lower 1500 (unread)", ctx(validity=v(1500, True, None), redeemer=C.Constr(9, (C.b(b"\x00"),)), datum=C.i(5)), C.i(5), C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :113-116 unread
        ("S1 signs lower 0", ctx([S1], validity=v(0, True, None)), None, RED, "reject", "reject"),  # :98-99 / :84-86 time leg decides
        ("unrelated key signs lower 0", ctx([DEAD], validity=v(0, True, None)), None, RED, "reject", "reject"),  # signer unread by the time legs
        ("unrelated key signs lower 1500 (both accept)", ctx([DEAD], validity=v(1500, True, None)), None, RED, "accept", "accept"),  # :98-99
    ]


def before_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("before -inf lower closed 2000", ctx(validity=v(None, True, 2000, True)), None, RED, "accept", "accept"),  # :84-86
        ("before closed upper 2001", ctx(validity=v(None, True, 2001, True)), None, RED, "reject", "reject"),  # :84-86
        ("before open upper 2000", ctx(validity=v(None, True, 2000, False)), None, RED, "reject", "reject"),  # :87-88
        ("before open upper 2001", ctx(validity=v(None, True, 2001, False)), None, RED, "reject", "reject"),  # :87-88
        ("before open upper 2002", ctx(validity=v(None, True, 2002, False)), None, RED, "reject", "reject"),  # :87-88
        ("before -inf upper (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.finite(0), True), C.bound(C.Constr(0, ()), True)))), None, RED, "accept", "accept"),  # :90-91 disclosed
        ("before +inf upper (both reject)", ctx(validity=v(None, True, None, True)), None, RED, "reject", "reject"),  # :88-89
        ("minting no signer upper 1500 (Purpose.any)", ctx(validity=v(None, True, 1500, True), purpose=MINT), None, RED, "accept", "accept"),  # :80-92 + :111
        ("S1 signs upper 5000", ctx([S1], validity=v(None, True, 5000, True)), None, RED, "reject", "reject"),  # :98-99 / :84-86 time leg decides
        ("unrelated key signs upper 5000", ctx([DEAD], validity=v(None, True, 5000, True)), None, RED, "reject", "reject"),  # signer unread by the time legs
        ("unrelated key signs upper 1500 (both accept)", ctx([DEAD], validity=v(None, True, 1500, True)), None, RED, "accept", "accept"),  # :84-86
        ("garbage redeemer no signer upper 1500 (unread)", ctx(validity=v(None, True, 1500, True), redeemer=C.Constr(9, (C.b(b"\x00"),))), None, C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :113-116 unread
    ]




def _v(lo=None, lc=True, hi=None, hc=True):
    return rng(lo, lc, hi, hc)


def allof_cases():
    return [
        ("allof S1 lower 1000 open upper 1999", ctx([S1], validity=_v(1000, True, 1999, False)), None, RED, "accept", "accept"),  # :62-65
        ("allof S1 lower 999", ctx([S1], validity=_v(999, True, 1999, False)), None, RED, "reject", "reject"),  # :62-65, :98-99
        ("allof nobody window ok", ctx(validity=_v(1000, True, 1999, False)), None, RED, "reject", "reject"),  # :60-61
        ("allof S1 open upper 2000", ctx([S1], validity=_v(1000, True, 2000, False)), None, RED, "reject", "reject"),  # :87-88
        ("allof S1 closed upper 2000", ctx([S1], validity=_v(1000, True, 2000, True)), None, RED, "accept", "accept"),  # :84-86
        ("allof minting purpose", ctx([S1], validity=_v(1000, True, 1999, False), purpose=MINT), None, RED, "accept", "accept"),  # :111-116
    ]


def anyof_cases():
    return [
        ("anyof S1 lower 0", ctx([S1], validity=_v(0, True, None)), None, RED, "accept", "accept"),  # :66-69
        ("anyof nobody lower 1000", ctx(validity=_v(1000, True, None)), None, RED, "accept", "accept"),  # :66-69
        ("anyof nobody lower 999", ctx(validity=_v(999, True, None)), None, RED, "reject", "reject"),  # :66-69
        ("anyof nobody +inf lower", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "accept", "accept"),  # :102-103
        ("anyof nobody -inf lower", ctx(validity=_v(None, True, None)), None, RED, "reject", "reject"),  # :104-105
    ]


def mof_cases():
    return [
        ("mof S1 and after, upper +inf", ctx([S1], validity=_v(1000, True, None)), None, RED, "accept", "accept"),  # :70-77
        ("mof S1 only", ctx([S1], validity=_v(0, True, None)), None, RED, "reject", "reject"),  # :70-77
        ("mof nobody after and before", ctx(validity=_v(1000, True, 1500, False)), None, RED, "accept", "accept"),  # :70-77
        ("mof nobody only after", ctx(validity=_v(1000, True, None)), None, RED, "reject", "reject"),  # :70-77
        ("mof S1 and before closed 2000", ctx([S1], validity=_v(0, True, 2000, True)), None, RED, "accept", "accept"),  # :70-77
        ("mof all three", ctx([S1], validity=_v(1000, True, 1500, False)), None, RED, "accept", "accept"),  # :70-77
    ]


def nested_cases():
    return [
        ("nested SX lower 1000 (source ACCEPT; artifact rejects the nested composite, disclosed)", ctx([SX], validity=_v(1000, True, None)), None, RED, "accept", "reject"),  # :62-77
        ("nested nobody lower 1000", ctx(validity=_v(1000, True, None)), None, RED, "reject", "reject"),  # :62-77
        ("nested S1 lower 0 upper +inf", ctx([S1], validity=_v(0, True, None)), None, RED, "reject", "reject"),  # :62-77
        ("nested S1 lower 0 closed upper 400 (source ACCEPT; disclosed)", ctx([S1], validity=_v(0, True, 400, True)), None, RED, "accept", "reject"),  # :62-77
        ("nested S1 -inf lower +inf upper", ctx([S1], validity=_v(None, True, None)), None, RED, "reject", "reject"),  # :62-77
    ]


def badchild_cases():
    return [
        ("badchild S1 signs (eager child evaluation aborts)", ctx([S1]), None, RED, "reject", "reject"),  # :106-107
        ("badchild nobody", ctx(), None, RED, "reject", "reject"),  # :106-107
    ]


FORMS = (("sig", sig_cases), ("after", after_cases), ("before", before_cases),
         ("allof", allof_cases), ("anyof", anyof_cases), ("mof", mof_cases),
         ("nested", nested_cases), ("badchild", badchild_cases))

# Module-level cases for the checker's live rules (K1/K5): the per-form
# tables concatenated in ROW order.
cases = [c for _f, _fn in FORMS for c in _fn()]


def run_all(tag, unit, forms):
    """Run per-form case tables against per-form artifacts; one BATTERY-RESULT."""
    b = d = disclosed = 0
    agree = True
    fails = 0
    total = 0
    for form, cases, arts in forms:
        for name, data, datum, redeemer, orig, art in cases:
            total += 1
            ds, rs = B.wire_shape(datum), B.wire_shape(redeemer)
            got = {lvl: (B.run(arts[lvl], data) if arts[lvl]
                         else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
            flag = ""
            if got["dflt"] != got["o1"]:
                agree = False
                flag += " DFLT-O1-SPLIT"
            if got["dflt"] != art or got["o1"] != art:
                fails += 1
                flag += " ART-MISMATCH"
            if orig == "accept" and art == "accept":
                b += 1
            elif orig == "reject" and art == "reject":
                d += 1
            else:
                disclosed += 1
            print("ROW %s-%s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
                  "artifact_verdict=%s dflt=%s o1=%s%s"
                  % (tag, form, name, ds, rs, orig, art, got["dflt"],
                     got["o1"], flag),
                  flush=True)
    ok = (fails == 0 and agree)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (unit, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    return 0 if ok else 1


if __name__ == "__main__":
    forms = []
    for form, fn in FORMS:
        cases = fn()
        arts = B.compile_levels(EXE, SRC, ART + "-" + form, UNIT, TAG, W,
                                extra=("--params", SIDECARS[form]))
        forms.append((form, cases, arts))
    raise SystemExit(run_all(TAG, UNIT, forms))
