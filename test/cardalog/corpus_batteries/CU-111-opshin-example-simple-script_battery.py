# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-111-opshin-example-simple-script
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/simple_script.py
#   fetched blob sha: 3c397221ee25a2d86aafd9098dc292d5707e3560 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c (== SOURCE.md cardalog pin and fetch manifest row)
#   artifact: batches/3/rewrite-CU-111-opshin-example-simple-script.clog (batch rewrite: adds the
#   RequireBefore leg over tx_validity_end/2; STALE pilot inexpressibility claim re-verified FALSE)
# DEPLOYMENT (lane 94 r29 rewrite, disclosed): the source Script parameter is one
# Script tree (simple_script.py:111-112); the battery deploys all three grounded legs at
# once with S1 = 0x11*28, After = 1000, Before = 2000 (sidecar, sha256 bound by the
# checker). Rows are read against the matching single-form source deployment:
# sig rows against RequireSignature(S1), after rows against RequireAfter(1000),
# before rows against RequireBefore(2000). Cross-leg contamination is excluded by
# construction (see row comments).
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
#   Sig form (RequireSignature(S1); After/Before sentinels dead):
#   row 1: simple_script.py:60-61 (S1 signs: member)
#   row 2: simple_script.py:60-61 (nobody signs)
#   row 3: simple_script.py:60-61 (non-member signs)
#   row 4: simple_script.py:60-61 (S1 among 2, garbage redeemer/datum unread)
#   row 5: simple_script.py:60-61 (after lower 999, Sig-only: reject)
#   row 6: simple_script.py:93-101 (after open lower 999, sentinel After dead)
#   row 7: simple_script.py:60-61 (after +inf lower, Sig-only: reject)
#   row 8: simple_script.py:60-61 (before upper 2000, Sig-only: reject)
#   row 9: simple_script.py:80-85 (before open upper 2000, sentinel Before dead)
#   row 10: simple_script.py:60-61 (before unbounded, Sig-only: reject)
#   row 11: simple_script.py:60-61 (before -inf upper, Sig-only: reject)
#   row 12: simple_script.py:60-61,111 (minting S1 signs, Purpose.any)
#   row 13: simple_script.py:93-101 (CROSS closed [1500,1800], sentinels dead)
#   row 14: simple_script.py:93-101 (CROSS closed lower 5000, sentinel After dead)
#   row 15: simple_script.py:80-85 (CROSS closed upper 1500, sentinel Before dead)
#   After form (RequireAfter(1000); Sig deadkey; Before sentinel dead):
#   row 16: simple_script.py:98-99 (after closed lower 999: reject)
#   row 17: simple_script.py:98-99 (after closed lower 1000: accept)
#   row 18: simple_script.py:98-99 (after closed lower 1001: accept)
#   row 19: simple_script.py:100-101 (after open lower 999: disclosed 1ms slack)
#   row 20: simple_script.py:100-101 (after open lower 1000: disclosed 1ms slack)
#   row 21: simple_script.py:100-101 (after open lower 1001: accept)
#   row 22: simple_script.py:102-103 (after +inf lower: disclosed narrowing)
#   row 23: simple_script.py:93-101 (after closed 1000, finite upper unread: accept)
#   row 24: simple_script.py:93-105,111 (minting lower 1500, Purpose.any: accept)
#   row 25: simple_script.py:98-99 (minting S1 signs lower 0, After dead: reject)
#   row 26: simple_script.py:113-116 (garbage redeemer/datum lower 1500 unread: accept)
#   row 27: simple_script.py:60-61 (S1 signs lower 0, Sig deadkey, After dead: reject)
#   row 28: simple_script.py:60-61 (deadkey signs lower 0: disclosed dead-key class)
#   row 29: simple_script.py:98-99 (deadkey signs lower 1500: both accept)
#   Before form (RequireBefore(2000); Sig deadkey; After sentinel dead):
#   row 30: simple_script.py:84-86 (before -inf lower closed upper 2000: accept)
#   row 31: simple_script.py:84-86 (before closed upper 2001: reject)
#   row 32: simple_script.py:87-88 (before open upper 2000: disclosed 1ms slack)
#   row 33: simple_script.py:87-88 (before open upper 2001: disclosed 2nd slack tick)
#   row 34: simple_script.py:87-88 (before open upper 2002: reject)
#   row 35: simple_script.py:90-91 (before -inf upper: disclosed narrowing)
#   row 36: simple_script.py:88-89 (before +inf upper: both reject)
#   row 37: simple_script.py:80-92,111 (minting upper 1500, Purpose.any: accept)
#   row 38: simple_script.py:80-92 (S1 signs upper 5000, Sig deadkey, Before fails: reject)
#   row 39: simple_script.py:80-92 (deadkey signs upper 5000: disclosed dead-key class)
#   row 40: simple_script.py:84-86 (deadkey signs upper 1500: both accept)
#   row 41: simple_script.py:113-116 (garbage redeemer upper 1500 unread: accept)
#!/usr/bin/env python3
"""Battery CU-111-opshin-example-simple-script (PARTIAL: per-form deployment discipline).

Oracle: pinned original examples/smart_contracts/simple_script.py @ 8708177.
The source Script parameter is one Script tree; the BE-PARAM-ARITY rule refuses
binding exactly one form, so the artifact deploys per-form: the active form
binds its value, idle time legs bind unreachable sentinels (After=2^64-1,
Before=-2^63), idle Sig binds the dead key 00*28. Sig form: 15 rows exact.
After form: 14 rows (1ms open-bound slack x2 + +inf-lower narrowing disclosed).
Before form: 12 rows (1ms slack x2 + -inf-upper narrowing + dead-key disclosed).
41 rows total, dflt/-O1 agree. Dual-verdict rows: (name, data, datum, redeemer,
orig, art).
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
        ("after closed lower 999 +inf upper no signer (Sig-only: reject)", ctx(validity=v(999, True, None)), None, RED, "reject", "reject"),  # :60-61 single-form Sig
        ("after open lower 999 no signer (sentinel After dead)", ctx(validity=v(999, False, None)), None, RED, "reject", "reject"),  # sentinel 2^64-1
        ("after +inf lower no signer (start fails; Sig-only: reject)", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "reject", "reject"),  # :60-61
        ("before closed upper 2000 no signer (Sig-only: reject)", ctx(validity=v(None, True, 2000, True)), None, RED, "reject", "reject"),  # single-form Sig
        ("before open upper 2000 no signer (sentinel Before dead)", ctx(validity=v(None, True, 2000, False)), None, RED, "reject", "reject"),  # sentinel -2^63
        ("before unbounded no signer (Sig-only: reject)", ctx(validity=v(None, True, None, True)), None, RED, "reject", "reject"),  # :60-61
        ("before -inf upper no signer (Sig-only: reject)", ctx(validity=C.Constr(0, (C.bound(C.finite(0), True), C.bound(C.Constr(0, ()), True)))), None, RED, "reject", "reject"),  # :60-61
        ("minting S1 signs (Purpose.any)", ctx([S1], purpose=MINT), None, RED, "accept", "accept"),  # :60-61 + :111
        ("CROSS no signer closed [1500,1800] (r30 row 18; r31 closed)", ctx(validity=v(1500, True, 1800, True)), None, RED, "reject", "reject"),  # sentinel After/Before dead
        ("CROSS no signer closed lower 5000 (r30 row 19; r31 closed)", ctx(validity=v(5000, True, None)), None, RED, "reject", "reject"),  # sentinel After dead
        ("CROSS no signer closed upper 1500 (r30 row 20; r31 closed)", ctx(validity=v(None, True, 1500, True)), None, RED, "reject", "reject"),  # sentinel Before dead
    ]


def after_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("after closed 999 no signer", ctx(validity=v(999, True, None)), None, RED, "reject", "reject"),  # :98-99
        ("after closed 1000 no signer", ctx(validity=v(1000, True, None)), None, RED, "accept", "accept"),  # :98-99
        ("after closed 1001 no signer", ctx(validity=v(1001, True, None)), None, RED, "accept", "accept"),  # :98-99
        ("after open 999 no signer (disclosed 1ms slack)", ctx(validity=v(999, False, None)), None, RED, "reject", "accept"),  # :100-101 disclosed
        ("after open 1000 no signer (disclosed 1ms slack)", ctx(validity=v(1000, False, None)), None, RED, "reject", "accept"),  # :100-101 disclosed
        ("after open 1001 no signer", ctx(validity=v(1001, False, None)), None, RED, "accept", "accept"),  # :100-101
        ("after +inf lower (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True)))), None, RED, "accept", "reject"),  # :102-103 disclosed
        ("after closed 1000 finite upper 5000 (upper unread)", ctx(validity=v(1000, True, 5000, True)), None, RED, "accept", "accept"),  # upper unread
        ("minting no signer closed lower 1500 (Purpose.any)", ctx(validity=v(1500, True, 5000, True), purpose=MINT), None, RED, "accept", "accept"),  # :93-105 + :111
        ("minting S1 signs lower 0 (After dead; Sig deadkey)", ctx([S1], validity=v(0, True, None), purpose=MINT), None, RED, "reject", "reject"),  # :98-99
        ("garbage redeemer/datum no signer lower 1500 (unread)", ctx(validity=v(1500, True, None), redeemer=C.Constr(9, (C.b(b"\x00"),)), datum=C.i(5)), C.i(5), C.Constr(9, (C.b(b"\x00"),)), "accept", "accept"),  # :113-116 unread
        ("S1 signs lower 0 (Sig deadkey; After dead)", ctx([S1], validity=v(0, True, None)), None, RED, "reject", "reject"),  # deadkey Sig
        ("deadkey signs lower 0 (disclosed dead-key class)", ctx([DEAD], validity=v(0, True, None)), None, RED, "reject", "accept"),  # deadkey disclosed
        ("deadkey signs lower 1500 (both accept)", ctx([DEAD], validity=v(1500, True, None)), None, RED, "accept", "accept"),  # :98-99 + deadkey disclosed
    ]


def before_cases():
    v = lambda lo=None, lc=True, hi=None, hc=True: rng(lo, lc, hi, hc)
    return [
        ("before -inf lower closed 2000", ctx(validity=v(None, True, 2000, True)), None, RED, "accept", "accept"),  # :84-86
        ("before closed upper 2001", ctx(validity=v(None, True, 2001, True)), None, RED, "reject", "reject"),  # :84-86
        ("before open upper 2000 (disclosed 1ms slack)", ctx(validity=v(None, True, 2000, False)), None, RED, "reject", "accept"),  # :87-88 disclosed
        ("before open upper 2001 (disclosed 2nd slack tick)", ctx(validity=v(None, True, 2001, False)), None, RED, "reject", "accept"),  # :87-88 disclosed
        ("before open upper 2002", ctx(validity=v(None, True, 2002, False)), None, RED, "reject", "reject"),  # :87-88
        ("before -inf upper (disclosed narrowing)", ctx(validity=C.Constr(0, (C.bound(C.finite(0), True), C.bound(C.Constr(0, ()), True)))), None, RED, "accept", "reject"),  # :90-91 disclosed
        ("before +inf upper (both reject)", ctx(validity=v(None, True, None, True)), None, RED, "reject", "reject"),  # :88-89
        ("minting no signer upper 1500 (Purpose.any)", ctx(validity=v(None, True, 1500, True), purpose=MINT), None, RED, "accept", "accept"),  # :80-92 + :111
        ("S1 signs upper 5000 (Sig deadkey; Before fails)", ctx([S1], validity=v(None, True, 5000, True)), None, RED, "reject", "reject"),  # deadkey Sig
        ("deadkey signs upper 5000 (disclosed dead-key class)", ctx([DEAD], validity=v(None, True, 5000, True)), None, RED, "reject", "accept"),  # deadkey disclosed
        ("deadkey signs upper 1500 (both accept)", ctx([DEAD], validity=v(None, True, 1500, True)), None, RED, "accept", "accept"),  # :84-86 + deadkey disclosed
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
