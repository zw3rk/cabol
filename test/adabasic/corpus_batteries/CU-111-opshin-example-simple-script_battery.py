# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-111-opshin-example-simple-script
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/simple_script.py
#   fetched blob sha: 3c397221ee25a2d86aafd9098dc292d5707e3560 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# simple_script.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: simple_script.py:5-51 KIND Constr 0 [vkeyhash], Constr 1 [scripts], Constr 2 [scripts], Constr 3 [num, scripts], Constr 4 [punixtimestamp], Constr 5 [punixtimestamp] (the Script union, carried as the spending datum: the source takes it as a build parameter, :111-113)
#   redeemer: none (the validator takes the script and the context only, never a redeemer, simple_script.py:113-116)
# WIRE-DATUM: Constr(tags=0|1|2|3|4|5|6;arity=1|2)|none @ simple_script.py:5-51
# WIRE-REDEEMER: Constr(tags=9;arity=1)|int|bytes @ simple_script.py:113-116
#   row 1: simple_script.py:60-61
#   row 2: simple_script.py:60-61
#   row 3: simple_script.py:60-61
#   row 4: simple_script.py:60-61
#   row 5: simple_script.py:100-101
#   row 6: simple_script.py:100-101
#   row 7: simple_script.py:100-101
#   row 8: simple_script.py:100-101
#   row 9: simple_script.py:98-99
#   row 10: simple_script.py:98-99
#   row 11: simple_script.py:98-99
#   row 12: simple_script.py:98-99
#   row 13: simple_script.py:102-103
#   row 14: simple_script.py:104-105
#   row 15: simple_script.py:93-101
#   row 16: simple_script.py:87-88
#   row 17: simple_script.py:87-88
#   row 18: simple_script.py:87-88
#   row 19: simple_script.py:87-88
#   row 20: simple_script.py:84-86
#   row 21: simple_script.py:84-86
#   row 22: simple_script.py:84-86
#   row 23: simple_script.py:84-86
#   row 24: simple_script.py:88-89
#   row 25: simple_script.py:90-91
#   row 26: simple_script.py:62-65
#   row 27: simple_script.py:62-65
#   row 28: simple_script.py:62-65
#   row 29: simple_script.py:66-69
#   row 30: simple_script.py:66-69
#   row 31: simple_script.py:66-69
#   row 32: simple_script.py:70-79
#   row 33: simple_script.py:70-79
#   row 34: simple_script.py:70-79
#   row 35: simple_script.py:70-79
#   row 36: simple_script.py:70-79
#   row 37: simple_script.py:70-79
#   row 38: simple_script.py:70-79
#   row 39: simple_script.py:70-79
#   row 40: simple_script.py:62-79
#   row 41: simple_script.py:62-79
#   row 42: simple_script.py:62-79
#   row 43: simple_script.py:62-79
#   row 44: simple_script.py:62-79
#   row 45: simple_script.py:62-69
#   row 46: simple_script.py:66-69
#   row 47: simple_script.py:62-65
#   row 48: simple_script.py:106-107
#   row 49: simple_script.py:62-65
#   row 50: simple_script.py:62-65
#   row 51: simple_script.py:8
#   row 52: simple_script.py:41
#   row 53: simple_script.py:113-116
#   row 54: simple_script.py:113-116
#   row 55: simple_script.py:111-113
#   row 56: simple_script.py:113-116
#   row 57: simple_script.py:111-113
#   row 58: simple_script.py:62-65,98-99
#   row 59: simple_script.py:62-65,84-86
#!/usr/bin/env python3
"""Battery CU-111 OpShin simple script (Wave 3c-3 open-world re-expression; Wave 3d-2 raw validity, PARTIAL).

Oracle: pinned original examples/smart_contracts/simple_script.py @ 87081774,
validate_script (simple_script.py:54-108) and validator (:113-116). The
verdict column is derived from the cited source lines by an independent
recursive evaluator over the same Data tree: RequireSignature is membership
in the signatories (:60-61), RequireAllOf / RequireAnyOf / RequireMOf count
the children that hold, every child visited (:62-79), RequireBefore and
RequireAfter read the finite upper / lower bound and its closure flag
(:80-105), and any other constructor tag asserts False (:106-107). Dual-verdict
rows: (name, data, datum, redeemer, orig, art); the harness asserts the
artifact behaves as documented at default and -O1.
The artifact reads the Script tree from the spending datum (the source takes
it as a build parameter, :111-113: relocation) and unrolls validate_script to
three levels (the shared lowering rejects a cyclic helper call graph). Wave
3d-2: the time leaves read the RAW validity interval (Ctx.RawValidity: closure
flag, positive/negative infinity), so the former six closure/infinity rows now
match. Disclosed rows (where the original and the artifact differ), all
fail-closed except the relocation row:
- a composite on the third nesting level (:62-79): the static depth bound
  rejects it.
- an extra datum field (:8, :41): the CHOICE decode is arity-exact (no OPEN
  tag-shape on CHOICE arms).
- a datum-less spend and a non-spending purpose (:111-116): the source never
  reads the datum or the purpose; the artifact has no script to read.
- datum script differs from the deployed script (:111-113): the spender
  writes the datum, so the artifact accepts a tree the deployed script would
  reject (the only row where the original rejects and the artifact accepts).
denominators count honored rows only: acc=30/30 rej=22/22 disclosed=7 rows=59.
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
from contexts import Constr
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-111-opshin-example-simple-script"
TAG = "cu111"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
S2 = bytes.fromhex("22" * 28)
S3 = bytes.fromhex("33" * 28)
S4 = bytes.fromhex("44" * 28)
SX = bytes.fromhex("99" * 28)
T = 1700000000000
TXID = bytes.fromhex("aa" * 32)
RED = C.i(0)


def sig(key):
    return Constr(0, (C.b(key),))


def _kids(kids):
    return C.List(tuple(kids))


def allof(*kids):
    return Constr(1, (_kids(kids),))


def anyof(*kids):
    return Constr(2, (_kids(kids),))


def mof(num, *kids):
    return Constr(3, (C.i(num), _kids(kids)))


SIG1, SIG2, SIG3, SIGX = sig(S1), sig(S2), sig(S3), sig(SX)
BEF = Constr(4, (C.i(T),))
AFT = Constr(5, (C.i(T),))
BADTAG = Constr(6, (C.i(0),))
# allof(mof(2, a, b, c), anyof(after(T), d)): a nested instance, two composite levels.
NESTED = allof(mof(2, SIG1, SIG2, SIG3), anyof(AFT, sig(S4)))
MINT = C.minting_script_info(bytes([5]) * 28)


def iv(lo=None, lo_closed=True, hi=None, hi_closed=False):
    """Interval: lo/hi None read as a negative / positive infinite bound."""
    lo_e = Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = Constr(2, ()) if hi is None else C.finite(hi)
    return Constr(C.INTERVAL_TAG, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


ALWAYS = iv()
POSINF_LOWER = Constr(C.INTERVAL_TAG, (C.bound(Constr(2, ()), True), C.bound(Constr(2, ()), True)))
NEGINF_UPPER = Constr(C.INTERVAL_TAG, (C.bound(Constr(0, ()), True), C.bound(Constr(0, ()), True)))


def ctx(script, signers, validity, redeemer, purpose):
    """Spending context carrying `script` as the datum (None: datum-less)."""
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, script)
    return C.script_context(info, redeemer, si)


cases = [
    ("sig held", ctx(SIG1, [S1], ALWAYS, RED, None), SIG1, RED, "accept", "accept"),  # simple_script.py:60-61 the key is among the signatories
    ("sig nobody signs", ctx(SIG1, [], ALWAYS, RED, None), SIG1, RED, "reject", "reject"),  # simple_script.py:60-61 no signatory
    ("sig other key signs", ctx(SIG1, [SX], ALWAYS, RED, None), SIG1, RED, "reject", "reject"),  # simple_script.py:60-61 a different key is not a member
    ("sig held among three signers", ctx(SIG1, [SX, S2, S1], ALWAYS, RED, None), SIG1, RED, "accept", "accept"),  # simple_script.py:60-61 membership, not equality
    ("after open lower T+1", ctx(AFT, [], iv(T + 1, False), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:100-101 open finite lower: L > t
    ("after open lower T", ctx(AFT, [], iv(T, False), RED, None), AFT, RED, "reject", "reject"),  # simple_script.py:100-101 open lower at t is not above t
    ("after open lower T-1", ctx(AFT, [], iv(T - 1, False), RED, None), AFT, RED, "reject", "reject"),  # simple_script.py:100-101 open lower below t
    ("after open lower a day past T", ctx(AFT, [], iv(T + 86400000, False), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:100-101 open lower well past t
    ("after closed lower T+2", ctx(AFT, [], iv(T + 2), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:98-99 closed finite lower: L >= t
    ("after closed lower T+1", ctx(AFT, [], iv(T + 1), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:98-99 closed lower above t (the artifact reads the raw bound)
    ("after closed lower T", ctx(AFT, [], iv(T), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:98-99 closed lower at t (the artifact reads the raw bound)
    ("after closed lower T-1", ctx(AFT, [], iv(T - 1), RED, None), AFT, RED, "reject", "reject"),  # simple_script.py:98-99 closed lower below t
    ("after positive-infinity lower", ctx(AFT, [], POSINF_LOWER, RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:102-103 +inf lower accepts in the source (the artifact reads the raw bound)
    ("after negative-infinity lower", ctx(AFT, [], iv(), RED, None), AFT, RED, "reject", "reject"),  # simple_script.py:104-105 -inf lower rejects
    ("after ignores signers and the upper bound", ctx(AFT, [S1], iv(T + 5, False, T + 99, False), RED, None), AFT, RED, "accept", "accept"),  # simple_script.py:93-101 signers and the upper bound are not read
    ("before open upper T-1", ctx(BEF, [], iv(None, True, T - 1, False), RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:87-88 open finite upper: U < t
    ("before open upper T", ctx(BEF, [], iv(None, True, T, False), RED, None), BEF, RED, "reject", "reject"),  # simple_script.py:87-88 open upper at t is not below t
    ("before open upper T+1", ctx(BEF, [], iv(None, True, T + 1, False), RED, None), BEF, RED, "reject", "reject"),  # simple_script.py:87-88 open upper above t
    ("before open upper a day below T", ctx(BEF, [], iv(None, True, T - 86400000, False), RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:87-88 open upper well below t
    ("before closed upper T-2", ctx(BEF, [], iv(None, True, T - 2, True), RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:84-86 closed finite upper: U <= t
    ("before closed upper T-1", ctx(BEF, [], iv(None, True, T - 1, True), RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:84-86 closed upper below t (the artifact reads the raw bound)
    ("before closed upper T", ctx(BEF, [], iv(None, True, T, True), RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:84-86 closed upper at t (the artifact reads the raw bound)
    ("before closed upper T+1", ctx(BEF, [], iv(None, True, T + 1, True), RED, None), BEF, RED, "reject", "reject"),  # simple_script.py:84-86 closed upper above t
    ("before positive-infinity upper", ctx(BEF, [], iv(), RED, None), BEF, RED, "reject", "reject"),  # simple_script.py:88-89 +inf upper rejects
    ("before negative-infinity upper", ctx(BEF, [], NEGINF_UPPER, RED, None), BEF, RED, "accept", "accept"),  # simple_script.py:90-91 -inf upper accepts in the source (the artifact reads the raw bound)
    ("allof both signers present", ctx(allof(SIG1, SIG2), [S1, S2], ALWAYS, RED, None), allof(SIG1, SIG2), RED, "accept", "accept"),  # simple_script.py:62-65 every child holds
    ("allof second signer missing", ctx(allof(SIG1, SIG2), [S1], ALWAYS, RED, None), allof(SIG1, SIG2), RED, "reject", "reject"),  # simple_script.py:62-65 one child fails
    ("allof empty", ctx(allof(), [], ALWAYS, RED, None), allof(), RED, "accept", "accept"),  # simple_script.py:62-65 all of an empty list is true
    ("anyof one signer present", ctx(anyof(SIG1, SIG2), [S2], ALWAYS, RED, None), anyof(SIG1, SIG2), RED, "accept", "accept"),  # simple_script.py:66-69 one child holds
    ("anyof none present", ctx(anyof(SIG1, SIG2), [SX], ALWAYS, RED, None), anyof(SIG1, SIG2), RED, "reject", "reject"),  # simple_script.py:66-69 no child holds
    ("anyof empty", ctx(anyof(), [S1], ALWAYS, RED, None), anyof(), RED, "reject", "reject"),  # simple_script.py:66-69 any of an empty list is false
    ("mof 2 of 3 with two", ctx(mof(2, SIG1, SIG2, SIG3), [S3, S1], ALWAYS, RED, None), mof(2, SIG1, SIG2, SIG3), RED, "accept", "accept"),  # simple_script.py:70-79 count 2 >= num 2
    ("mof 2 of 3 with one", ctx(mof(2, SIG1, SIG2, SIG3), [S2], ALWAYS, RED, None), mof(2, SIG1, SIG2, SIG3), RED, "reject", "reject"),  # simple_script.py:70-79 count 1 < num 2
    ("mof 3 of 3 with all", ctx(mof(3, SIG1, SIG2, SIG3), [S1, S2, S3], ALWAYS, RED, None), mof(3, SIG1, SIG2, SIG3), RED, "accept", "accept"),  # simple_script.py:70-79 count 3 >= num 3
    ("mof 0 of empty", ctx(mof(0), [], ALWAYS, RED, None), mof(0), RED, "accept", "accept"),  # simple_script.py:70-79 count 0 >= num 0
    ("mof 1 of empty", ctx(mof(1), [], ALWAYS, RED, None), mof(1), RED, "reject", "reject"),  # simple_script.py:70-79 count 0 < num 1
    ("mof negative threshold", ctx(mof(-1, SIG1), [], ALWAYS, RED, None), mof(-1, SIG1), RED, "accept", "accept"),  # simple_script.py:70-79 count 0 >= num -1
    ("mof 3 of signature, after, before: before fails", ctx(mof(3, SIG1, AFT, BEF), [S1], iv(T + 1, False, T + 9, False), RED, None), mof(3, SIG1, AFT, BEF), RED, "reject", "reject"),  # simple_script.py:70-79 RequireBefore rejects an upper above t, count 2 < 3
    ("mof 3 of signature, after, before: all hold", ctx(mof(3, SIG1, AFT, BEF), [S1], iv(T + 1, False, T - 1, False), RED, None), mof(3, SIG1, AFT, BEF), RED, "accept", "accept"),  # simple_script.py:70-79 all three legs hold
    ("nested: mof holds, any-of has no leg", ctx(NESTED, [S1, S2, SX], iv(), RED, None), NESTED, RED, "reject", "reject"),  # simple_script.py:62-79 the any-of leg needs RequireAfter or key d
    ("nested: mof and RequireAfter hold", ctx(NESTED, [S1, S2], iv(T + 5, False), RED, None), NESTED, RED, "accept", "accept"),  # simple_script.py:62-79 mof holds and RequireAfter holds
    ("nested: mof and key d hold", ctx(NESTED, [S1, S3, S4], iv(), RED, None), NESTED, RED, "accept", "accept"),  # simple_script.py:62-79 mof holds and key d signs
    ("nested: mof fails", ctx(NESTED, [S1, S4], iv(T + 5, False), RED, None), NESTED, RED, "reject", "reject"),  # simple_script.py:62-79 only one of three keys signs
    ("nested: RequireAfter too early, no key d", ctx(NESTED, [S1, S2], iv(T - 5, False), RED, None), NESTED, RED, "reject", "reject"),  # simple_script.py:62-79 neither RequireAfter nor key d
    ("two composite levels over a signature", ctx(allof(anyof(SIG1)), [S1], ALWAYS, RED, None), allof(anyof(SIG1)), RED, "accept", "accept"),  # simple_script.py:62-69 root and child composites over a signature
    ("anyof with a malformed child after a held signer", ctx(anyof(SIG1, BADTAG), [S1], ALWAYS, RED, None), anyof(SIG1, BADTAG), RED, "reject", "reject"),  # simple_script.py:66-69 the comprehension visits every child; an unknown tag asserts False
    ("allof with a malformed child", ctx(allof(SIG1, BADTAG), [S1], ALWAYS, RED, None), allof(SIG1, BADTAG), RED, "reject", "reject"),  # simple_script.py:62-65 an unknown child tag asserts False
    ("root unknown constructor tag", ctx(BADTAG, [S1], ALWAYS, RED, None), BADTAG, RED, "reject", "reject"),  # simple_script.py:106-107 any other tag asserts False
    ("three composite levels over a signature", ctx(allof(allof(allof(SIG1))), [S1], ALWAYS, RED, None), allof(allof(allof(SIG1))), RED, "accept", "reject"),  # simple_script.py:62-65 third-level composite, static depth bound (disclosed)
    ("empty composite on the third level", ctx(allof(allof(allof())), [], ALWAYS, RED, None), allof(allof(allof())), RED, "accept", "reject"),  # simple_script.py:62-65 third-level composite, static depth bound (disclosed)
    ("sig with an extra field", ctx(Constr(0, (C.b(S1), C.i(7))), [S1], ALWAYS, RED, None), Constr(0, (C.b(S1), C.i(7))), RED, "accept", "reject"),  # simple_script.py:8 the source reads field 0 only, the strict decode rejects (disclosed)
    ("after with an extra field", ctx(Constr(5, (C.i(T), C.i(7))), [], iv(T + 5, False), RED, None), Constr(5, (C.i(T), C.i(7))), RED, "accept", "reject"),  # simple_script.py:41 the source reads field 0 only, the strict decode rejects (disclosed)
    ("redeemer is never read (constr)", ctx(SIG1, [S1], ALWAYS, C.Constr(9, (C.b(b'x'),)), None), SIG1, C.Constr(9, (C.b(b'x'),)), "accept", "accept"),  # simple_script.py:113-116 validator takes script and context only
    ("redeemer is never read (bytes)", ctx(SIG1, [S1], ALWAYS, C.b(b'unread'), None), SIG1, C.b(b'unread'), "accept", "accept"),  # simple_script.py:113-116 validator takes script and context only
    ("spend without a datum", ctx(None, [S1], ALWAYS, RED, None), None, RED, "accept", "reject"),  # simple_script.py:111-113 the script is a build parameter, never a datum (relocation, disclosed)
    ("minting purpose", ctx(None, [S1], ALWAYS, RED, MINT), None, RED, "accept", "reject"),  # simple_script.py:113-116 the source never reads the purpose (spending vehicle, disclosed)
    ("datum script differs from the deployed script", ctx(SIGX, [SX], ALWAYS, RED, None), SIGX, RED, "reject", "accept"),  # simple_script.py:111-113 deployed script is Sig(S1), the spender-written datum Sig(SX) holds (relocation, disclosed)
    ("allof(after) closed lower T under a composite", ctx(allof(AFT), [], iv(T), RED, None), allof(AFT), RED, "accept", "accept"),  # simple_script.py:62-65,98-99 a closed lower bound at t satisfies a RequireAfter child
    ("allof(allof(before)) closed upper T on the second level", ctx(allof(allof(BEF)), [], iv(None, True, T, True), RED, None), allof(allof(BEF)), RED, "accept", "accept"),  # simple_script.py:62-65,84-86 a closed upper bound at t satisfies a RequireBefore leaf
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
