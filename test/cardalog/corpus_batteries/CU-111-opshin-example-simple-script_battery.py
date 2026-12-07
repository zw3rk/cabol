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
#   row 12: simple_script.py:60-61,111 (minting S1 signs, Purpose.any; artifact is a spending script, disclosed)
#   row 13: simple_script.py:93-101 (CROSS closed [1500,1800])
#   row 14: simple_script.py:93-101 (CROSS closed lower 5000)
#   row 15: simple_script.py:80-85 (CROSS closed upper 1500)
#   After form (RequireAfter(1000)):
#   row 16: simple_script.py:98-99 (after closed lower 999: reject)
#   row 17: simple_script.py:98-99 (after closed lower 1000: source accepts, artifact rejects, disclosed)
#   row 18: simple_script.py:98-99 (after closed lower 1001: source accepts, artifact rejects, disclosed)
#   row 19: simple_script.py:100-101 (after open lower 999: reject)
#   row 20: simple_script.py:100-101 (after open lower 1000: reject)
#   row 21: simple_script.py:100-101 (after open lower 1001: accept)
#   row 22: simple_script.py:102-103 (after +inf lower: source accepts, artifact rejects, disclosed)
#   row 23: simple_script.py:93-101 (after closed 1000, finite upper unread: source accepts, artifact rejects, disclosed)
#   row 24: simple_script.py:93-105,111 (minting lower 1500, Purpose.any: accept)
#   row 25: simple_script.py:98-99 (minting S1 signs lower 0, After dead: reject)
#   row 26: simple_script.py:113-116 (garbage redeemer/datum lower 1500 unread: accept)
#   row 27: simple_script.py:60-61 (S1 signs lower 0, After form: reject)
#   row 28: simple_script.py:60-61 (unrelated key signs lower 0: reject)
#   row 29: simple_script.py:98-99 (unrelated key signs lower 1500: both accept)
#   Before form (RequireBefore(2000)):
#   row 30: simple_script.py:84-86 (before -inf lower closed upper 2000: source accepts, artifact rejects, disclosed)
#   row 31: simple_script.py:84-86 (before closed upper 2001: reject)
#   row 32: simple_script.py:87-88 (before open upper 2000: reject)
#   row 33: simple_script.py:87-88 (before open upper 2001: reject)
#   row 34: simple_script.py:87-88 (before open upper 2002: reject)
#   row 35: simple_script.py:90-91 (before -inf upper: source accepts, artifact rejects, disclosed)
#   row 36: simple_script.py:88-89 (before +inf upper: both reject)
#   row 37: simple_script.py:80-92,111 (minting upper 1500, Purpose.any: accept)
#   row 38: simple_script.py:80-92 (S1 signs upper 5000, Before form fails: reject)
#   row 39: simple_script.py:80-92 (unrelated key signs upper 5000: reject)
#   row 40: simple_script.py:84-86 (unrelated key signs upper 1500: both accept)
#   row 41: simple_script.py:113-116 (garbage redeemer upper 1500 unread: accept)
#!/usr/bin/env python3
"""Battery CU-111-opshin-example-simple-script (PARTIAL: signature/after/before forms; all/any/m-of lists and non-spending purposes not expressed).

Oracle: pinned original examples/smart_contracts/simple_script.py @ 8708177.
The source Script parameter is one Script tree; the artifact binds one
RequireSignature / RequireAfter / RequireBefore value per deployment in the
original Constr wire shape and evaluates it with one clause per constructor
over validity_starts_at_or_after/2, validity_ends_before/2 (with t-1) and
tx_signed_by/2. The validity relations compare the effective closed bound
(an open bound counts as L+1 / U-1) and fail on an infinite constrained side.
41 rows, dflt/-O1 agree. Dual-verdict rows: (name, data, datum, redeemer,
orig, art). Disclosed differences:
- rows 12, 24, 37: the source validator is purpose-agnostic (:113-116); the
  artifact is a spending script, so minting-purpose contexts reject
  (fail-closed).
- row 22 (+inf lower under RequireAfter, source accepts :102-103) and row 35
  (-inf upper under RequireBefore, source accepts :90-91): the validity
  relations do not accept an infinite constrained side (fail-closed).
- row 30: closed upper U=t under RequireBefore (-inf lower, closed 2000): the
  source accepts U <= t for a closed bound (:84-86); validity_ends_before(t-1)
  is exact for the ledger-shaped OPEN upper bound (U < t) and rejects closed
  U in {t-1, t} (fail-closed; the ledger never builds a closed upper bound).
- rows 17, 18 and 23 (closed lower bound 1000 / 1001 under RequireAfter(1000),
  source accepts :98-99): the surface cannot see the open/closed flag and
  validity_starts_at_or_after/2 normalises an open lower bound L to L+1, so
  the clause asks for t+2 to keep every open bound the source rejects
  (rows 19 and 20, open 999 / 1000, reject on both sides; row 21, open 1001,
  accepts on both sides) out; closed bounds t and t+1 are therefore rejected
  (fail-closed). A closed lower bound >= t+2 accepts on both sides.
Not expressed: RequireAllOf / RequireAnyOf / RequireMOf (List[Script] fields,
:17-36, :62-77); a deployment of those forms has no value in the artifact's
Script datatype.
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
        ("minting S1 signs (Purpose.any)", ctx([S1], purpose=MINT), None, RED, "accept", "reject"),  # :60-61 + :111
        ("CROSS no signer closed [1500,1800]", ctx(validity=v(1500, True, 1800, True)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
        ("CROSS no signer closed lower 5000", ctx(validity=v(5000, True, None)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
        ("CROSS no signer closed upper 1500", ctx(validity=v(None, True, 1500, True)), None, RED, "reject", "reject"),  # no signer: Sig form rejects
    ]


def after_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("after closed 999 no signer", ctx(validity=v(999, True, None)), None, RED, "reject", "reject"),  # :98-99
        ("after closed 1000 no signer", ctx(validity=v(1000, True, None)), None, RED, "accept", "reject"),  # :98-99
        ("after closed 1001 no signer", ctx(validity=v(1001, True, None)), None, RED, "accept", "reject"),  # :98-99
        ("after open 999 no signer", ctx(validity=v(999, False, None)), None, RED, "reject", "reject"),  # :100-101
        ("after open 1000 no signer", ctx(validity=v(1000, False, None)), None, RED, "reject", "reject"),  # :100-101
        ("after open 1001 no signer", ctx(validity=v(1001, False, None)), None, RED, "accept", "accept"),  # :100-101
        ("after +inf lower (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "accept", "reject"),  # :102-103 disclosed
        ("after closed 1000 finite upper 5000 (upper unread)", ctx(validity=v(1000, True, 5000, True)), None, RED, "accept", "reject"),  # upper unread
        ("minting no signer closed lower 1500 (Purpose.any)", ctx(validity=v(1500, True, 5000, True), purpose=MINT), None, RED, "accept", "reject"),  # :93-105 + :111
        ("minting S1 signs lower 0", ctx([S1], validity=v(0, True, None), purpose=MINT), None, RED, "reject", "reject"),  # :98-99
        ("garbage redeemer/datum no signer lower 1500 (unread)", ctx(validity=v(1500, True, None), redeemer=C.Constr(9, (C.b(b"\x00"),)), datum=C.i(5)), C.i(5), C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :113-116 unread
        ("S1 signs lower 0", ctx([S1], validity=v(0, True, None)), None, RED, "reject", "reject"),  # :98-99 / :84-86 time leg decides
        ("unrelated key signs lower 0", ctx([DEAD], validity=v(0, True, None)), None, RED, "reject", "reject"),  # signer unread by the time legs
        ("unrelated key signs lower 1500 (both accept)", ctx([DEAD], validity=v(1500, True, None)), None, RED, "accept", "accept"),  # :98-99
    ]


def before_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("before -inf lower closed 2000", ctx(validity=v(None, True, 2000, True)), None, RED, "accept", "reject"),  # :84-86
        ("before closed upper 2001", ctx(validity=v(None, True, 2001, True)), None, RED, "reject", "reject"),  # :84-86
        ("before open upper 2000", ctx(validity=v(None, True, 2000, False)), None, RED, "reject", "reject"),  # :87-88
        ("before open upper 2001", ctx(validity=v(None, True, 2001, False)), None, RED, "reject", "reject"),  # :87-88
        ("before open upper 2002", ctx(validity=v(None, True, 2002, False)), None, RED, "reject", "reject"),  # :87-88
        ("before -inf upper (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.finite(0), True), C.bound(C.Constr(0, ()), True)))), None, RED, "accept", "reject"),  # :90-91 disclosed
        ("before +inf upper (both reject)", ctx(validity=v(None, True, None, True)), None, RED, "reject", "reject"),  # :88-89
        ("minting no signer upper 1500 (Purpose.any)", ctx(validity=v(None, True, 1500, True), purpose=MINT), None, RED, "accept", "reject"),  # :80-92 + :111
        ("S1 signs upper 5000", ctx([S1], validity=v(None, True, 5000, True)), None, RED, "reject", "reject"),  # :98-99 / :84-86 time leg decides
        ("unrelated key signs upper 5000", ctx([DEAD], validity=v(None, True, 5000, True)), None, RED, "reject", "reject"),  # signer unread by the time legs
        ("unrelated key signs upper 1500 (both accept)", ctx([DEAD], validity=v(None, True, 1500, True)), None, RED, "accept", "accept"),  # :84-86
        ("garbage redeemer no signer upper 1500 (unread)", ctx(validity=v(None, True, 1500, True), redeemer=C.Constr(9, (C.b(b"\x00"),))), None, C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :113-116 unread
    ]


# Module-level cases for the checker's live rules (K1/K5): the per-form
# tables concatenated in ROW order (sig, after, before).
cases = sig_cases() + after_cases() + before_cases()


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
    for form, cases in (("sig", sig_cases()), ("after", after_cases()),
                        ("before", before_cases())):
        arts = B.compile_levels(EXE, SRC, ART + "-" + form, UNIT, TAG, W,
                                extra=("--params", SIDECARS[form]))
        forms.append((form, cases, arts))
    raise SystemExit(run_all(TAG, UNIT, forms))
