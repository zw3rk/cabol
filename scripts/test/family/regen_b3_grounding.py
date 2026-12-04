#!/usr/bin/env python3
"""Lane 90 r39 B3: ground battery datum records in the sha-verified original.

Applies wire additions/changes (cites into the original's datum type
declaration), encoder cite/def repairs, and normalizes every row's
non_wire flag to a reason from the checker's fixed NON_WIRE_REASONS list,
verified against the shapes derived from the cited original lines.

Usage: regen_b3_grounding.py [--apply]   (default is a dry run that
asserts everything but writes nothing).

The script imports the checker (derive_datum_shapes, check_non_wire_reason,
encoder_cite_names, encoder_cite_ok, read_cite_lines, find_cited_file,
original_tree) so the applied records satisfy the checker by construction;
any row the rules cannot classify aborts the run with the row name.
After --apply, refresh the battery logs with regen_karda_battery_logs.py
per touched unit (it re-proves every row value through pluc), then run
check_karda_corpus_records.py --check.
"""

import importlib.util
import json
import os
import re
import sys

# <root>/scripts/test/family/ -> <root>.
REPO = os.path.normpath(os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
BATT = os.path.join(REPO, "corpus-idiomatic/cardano-2026-08-29/r36-batteries")

_spec = importlib.util.spec_from_file_location(
    "ck", os.path.join(REPO, "scripts/test/family",
                       "check_karda_corpus_records.py"))
ck = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ck)

# unit6 -> (wire cite, expected derived shapes). The writer stores the
# DERIVED shapes (never hand counts); a mismatch with the expected shapes
# below aborts, so a wrong cite cannot slip in.
WIRE_EDITS = {
    "CU-011": ("crowdfund.ak:23-25",
               [{"tag": 0, "fields": ["Map"]}]),
    "CU-021": ("htlc.ak:18-20", []),
    "CU-022": ("HtlcValidator.scala:10-20",
               [{"tag": 0, "fields": ["B", "B", "B", "I"]}]),
    "CU-029": ("simple-transfer.ak:10", []),
    "CU-031": ("funds.ak:22", []),
    "CU-032": ("SimpleWalletTransactions.scala:7-14", []),
    "CU-039": ("vault.ak:26-28",
               [{"tag": 0, "fields": ["I"]}]),
    "CU-041": ("vesting.ak:13-20",
               [{"tag": 0, "fields": ["I", "B", "B"]}]),
    "CU-048": ("types.ak:71-74",
               [{"tag": 0, "fields": ["Constr"]},
                {"tag": 1, "fields": ["Constr"]}]),
    "CU-111": ("simple_script.py:5-41",
               [{"tag": 0, "fields": ["B"]},
                {"tag": 1, "fields": ["List"]},
                {"tag": 2, "fields": ["List"]},
                {"tag": 3, "fields": ["I", "List"]},
                {"tag": 4, "fields": ["I"]},
                {"tag": 5, "fields": ["I"]}]),
    "CU-112": ("vesting.py:5-8",
               [{"tag": 1441327542, "fields": ["B", "I"]}]),
    "CU-127": ("OrderValidator.hs:72-76",
               [{"tag": 0, "fields": ["Constr"]}]),
    "CU-144": ("MultiSig.hs:67-69",
               [{"tag": 0, "fields": []}]),
    "CU-148": ("PubKey.hs:43-45",
               [{"tag": 0, "fields": []}]),
    "CU-212": ("index.pebble:37-38",
               [{"tag": 0, "fields": ["I"]}]),
    "CU-231": ("validator.pluto:49-50",
               [{"tag": "B", "fields": []}]),
    "CU-232": ("Validator.purs:42-43", []),
    "CU-233": ("VestingValidator.java:5",
               [{"tag": 0, "fields": ["Any", "Any"]}]),
    "CU-235": ("validator.imp:1-5",
               [{"tag": "B", "fields": []}]),
    "CU-236": ("real_sc.py:4-6",
               [{"tag": 0, "fields": ["B"]}]),
}

# (unit6 or None for all units, old substring, new substring), applied in
# order. Every substitution must fire at least once or the run aborts.
ENCODER_SUBS = [
    # CU-022: the wire/row cites must include the case-class head line.
    ("CU-022", "HtlcValidator.scala:15-20", "HtlcValidator.scala:14-20"),
    # CU-048: the dispatch-site cite must include the datum fn signature.
    ("CU-048", "nebula.ak:20,22", "nebula.ak:14-20"),
    # CU-039: the Action expectation lives in the spend signature.
    ("CU-039", "`when redeemer is`, vault.ak:38",
     "spend sig takes redeemer: Action, vault.ak:32-33"),
    # CU-011: the arm cites must include the WITHDRAW arm head.
    ("CU-011", "crowdfund.ak:48", "crowdfund.ak:46-48"),
    ("CU-011", "crowdfund.ak:49", "crowdfund.ak:46-49"),
    # CU-111: encoder cites describe a stale revision; move them to the
    # pinned lines (descending order so ranges never double-move), widen
    # the def cite to the full datum span, and name the positional-read
    # mechanism the type_impls cite documents.
    ("CU-111", "simple_script.py:26-30", "simple_script.py:37-41"),
    ("CU-111", "simple_script.py:22-25", "simple_script.py:30-34"),
    ("CU-111", "simple_script.py:16-20", "simple_script.py:23-28"),
    ("CU-111", "simple_script.py:11-14", "simple_script.py:17-20"),
    ("CU-111", "simple_script.py:8-10", "simple_script.py:11-14"),
    ("CU-111", "simple_script.py:5-9", "simple_script.py:5-8"),
    ("CU-111", "RequireSignature / RequireAfter datums "
     "(simple_script.py:5-30); positional tag-only Sig cast "
     "(type_impls.py:596-611)",
     "RequireSignature / RequireAfter datums "
     "(simple_script.py:5-41); positional tag-only Sig cast "
     "via ConstantNthFieldFast (type_impls.py:596-611)"),
    # CU-112: the repo-side cites describe a stale revision; the own-side
    # def cite misses the decorator line.
    ("CU-112", "VestingParams{beneficiary:bytes, deadline:POSIXTime} "
     "with no CONSTR_ID, vesting.py:8-11",
     "VestingParams{beneficiary:bytes, deadline:POSIXTime} "
     "with no CONSTR_ID, vesting.py:5-8"),
    ("CU-112", "VestingParamsDatum { beneficiary: PubKeyHash, "
     "deadline: Integer } (vesting.py:30-35)",
     "VestingParamsDatum { beneficiary: PubKeyHash, "
     "deadline: Integer } (vesting.py:31-38)"),
    ("CU-112", "datum class VestingParams(PlutusData): beneficiary "
     "bytes, deadline POSIXTime (vesting.py:6-8)",
     "datum class VestingParams(PlutusData): beneficiary "
     "bytes, deadline POSIXTime (vesting.py:5-8)"),
    ("CU-112", "no tag/arity check (vesting.py:35; "
     "type_impls.py:596-611)",
     "no tag/arity check via ConstantNthFieldFast (vesting.py:35; "
     "type_impls.py:596-611)"),
    # CU-231: the datum cites must include the binder comment line, and
    # the def must name the bound PubKeyHash.
    ("CU-231", "validator.pluto:50", "validator.pluto:49-50"),
    ("CU-231", "def: def: single beneficiary-signature gate "
     "(validator.pluto)",
     "def: single beneficiary-signature gate; PubKeyHash datum "
     "binder pkh (validator.pluto:49-50)"),
    # CU-233: the Data-passthrough cite must span the boundary dispatch
    # table (DataType -> bool(true) is the no-guard evidence; the
    # RecordType arm enforces tag-0/arity via checkConstructor).
    ("CU-233", "PlutusData fields carry no guard "
     "(StrictBoundaryGenerator.java:166)",
     "PlutusData fields carry no guard, checkConstructor record "
     "boundary (StrictBoundaryGenerator.java:166-170)"),
    ("CU-233", "datum with List deadline (VestingValidator.java:5; "
     "StrictBoundaryGenerator.java:166)",
     "datum with List deadline (VestingValidator.java:5; "
     "StrictBoundaryGenerator.java:166-170)"),
    # CU-235: the envelope cite pins the PlutusScriptV1 program; the bare
    # pluto line number is prose (it names no constructor).
    ("CU-235", "Pinned program validator.pluto:1 (single-line compiled "
     "pluto of validator.imp:1-17",
     "Pinned program validator.pluto (single-line compiled pluto of "
     "validator.imp:1-17; PlutusScriptV1 envelope validator.plutus:1"),
    ("CU-235", "compared with ==d; validator.imp:1-5; validator.pluto "
     "3-arg lambda chain",
     "compared with ==d; pkh/tx_sigs loop over fields(tx_info) "
     "(validator.imp:1-5); validator.pluto 3-arg lambda chain"),
    ("CU-235", "Pinned program validator.pluto (single-line compiled "
     "pluto of validator.imp:1-17;",
     "Pinned program validator.pluto:1 (single-line compiled pluto of "
     "validator.imp:1-17; valid_sigs trace check"),
    ("CU-235", "def: def: PlutusScriptV1 3-arg program, "
     "beneficiary-signature gate (validator.pluto)",
     "def: PlutusScriptV1 3-arg program, beneficiary-signature gate "
     "(validator.plutus:1)"),
    # CU-029: the def must quote the ignored-datum line it cites.
    ("CU-029", "SimpleTransfer datum (receiver); datum ignored",
     "SimpleTransfer datum (receiver); _datum_opt: Option<Data> "
     "ignored (simple-transfer.ak:10); datum ignored"),
    # CU-021: the shared def must name the ignored-datum line so every
    # row's htlc.ak:19 cite resolves to the Option<Data> evidence.
    ("CU-021", "def: HtlcDatum datum; GUESS branch ignores the datum "
     "(htlc.ak:19)",
     "def: HtlcDatum datum; _datum: Option<Data> ignored "
     "(htlc.ak:19); GUESS branch ignores the datum"),
    # CU-148: datum probes must cite the DatumType binding, not the
    # instance head.
    ("CU-148", "() redeemer Constr 0 [], PubKey.hs:43; def:",
     "() redeemer Constr 0 [], PubKey.hs:45; def:"),
    # CU-031: single-line Action cites must span the enum arms.
    ("CU-031", "funds.ak:15-16", "funds.ak:15-17"),
    ("CU-031", "funds.ak:15,17", "funds.ak:15-17"),
]

REASON_PRIORITY = ("unwired-probe", "tag-variant", "extra-field",
                   "fewer-field", "field-kind", "bare-instead-of-constr",
                   "constr-instead-of-bare", "bare-kind")


def unit_files():
    out = {}
    for f in sorted(os.listdir(BATT)):
        if f.startswith("CU-") and f.endswith(".json") and \
                ".prefail." not in f:
            out[f[:6]] = os.path.join(BATT, f)
    return out


def ledger_originals():
    """unit6 -> (repo, commit, path) from the ledger original column."""
    out = {}
    lp = os.path.join(REPO, "corpus-idiomatic/cardano-2026-08-29",
                      "karda-r31-ledger.jsonl")
    for line in open(lp):
        if not line.strip():
            continue
        r = json.loads(line)
        m = re.match(r"^([^@:]+)@([^@:]+):(.*)$",
                     r.get("original") or "")
        if m:
            out[r["unit"][:6]] = (m.group(1), m.group(2), m.group(3))
    return out


def normshape(s):
    return (s.get("tag"), tuple(s.get("fields", [])))


def main(argv):
    apply = "--apply" in argv
    only = [a.split("=", 1)[1] for a in argv if a.startswith("--only=")]
    files = unit_files()
    originals = ledger_originals()
    cache = ck.originals_cache_dir(REPO)
    changed = []
    done = []
    for u6 in sorted(set(list(WIRE_EDITS) + [u for u, _, _ in
                                              ENCODER_SUBS if u])):
        if only and u6 not in only:
            continue
        done.append(u6)
        p = files[u6]
        raw = open(p, encoding="utf-8").read()
        j = json.loads(raw)
        nl = "\n" if raw.endswith("\n") else ""
        indent = None
        for cand in (1, 2, 4):
            if json.dumps(j, indent=cand) + nl == raw:
                indent = cand
                break
        assert indent is not None, "%s: indent not detected" % u6
        repo, commit, spath = originals[u6]
        tree = ck.original_tree(cache, repo, commit)
        assert tree is not None, "%s: no originals cache" % u6
        base = os.path.basename(spath)

        # 1. Wire: set the cite, derive from the cached lines, store the
        # derived shapes; abort unless they equal the expected set.
        if u6 in WIRE_EDITS:
            wcite, expected = WIRE_EDITS[u6]
            wfile = ck.find_cited_file(tree, wcite.split(":")[0],
                                       oracle_path=spath)
            assert wfile is not None, "%s: wire file unresolvable" % u6
            ok, frag = ck.cited_lines_ok(wfile, wcite)
            assert ok, "%s: wire cite: %s" % (u6, frag)
            dok, dshapes = ck.derive_datum_shapes(
                frag, os.path.splitext(wfile)[1])
            assert dok, "%s: wire cite derives nothing: %s" % (u6, dshapes)
            assert sorted(map(normshape, dshapes)) == \
                sorted(map(normshape, expected)), \
                "%s: derived %r != expected %r" % (u6, dshapes, expected)
            j["wire"] = {"cite": wcite, "shapes": dshapes}
        wire = j.get("wire")
        assert wire is not None, "%s: no wire after edit" % u6
        wcite = wire["cite"]
        wfile = ck.find_cited_file(tree, wcite.split(":")[0],
                                   oracle_path=spath)
        ok, frag = ck.read_cite_lines(wfile, wcite)
        assert ok, "%s: wire cite reread: %s" % (u6, frag)
        dok, derived = ck.derive_datum_shapes(
            frag, os.path.splitext(wfile)[1])
        assert dok, "%s: rederive failed" % u6

        # 2. Encoder substitutions.
        for u, old, new in ENCODER_SUBS:
            if u is not None and u != u6:
                continue
            n = sum(r.get("encoder", "").count(old) for r in j["rows"])
            assert n >= 1, "%s: sub missed: %r" % (u6, old[:70])
            for r in j["rows"]:
                if old in (r.get("encoder") or ""):
                    r["encoder"] = r["encoder"].replace(old, new)
            changed.append((u6, "enc-sub", old[:50], n))

        # 3. Row datum shapes: match (drop flag) or fixed reason.
        for r in j["rows"]:
            shape = r.get("datum_shape")
            if not isinstance(shape, dict):
                continue
            norm = {"tag": shape.get("tag"),
                    "fields": list(shape.get("fields", []))}
            if any(norm["tag"] == d.get("tag") and
                   ck._kinds_match(norm["fields"], d.get("fields", []))
                   for d in derived):
                if r.get("non_wire"):
                    changed.append((u6, "drop-flag", r["name"],
                                    r["non_wire"][:40]))
                    del r["non_wire"]
                continue
            hit = None
            for reason in REASON_PRIORITY:
                if ck.check_non_wire_reason(reason, norm,
                                            derived) is None:
                    hit = reason
                    break
            assert hit is not None, \
                "%s row %s shape %r: no reason holds" % (u6, r["name"],
                                                         norm)
            newflag = "%s; %s" % (hit, wcite)
            if r.get("non_wire") != newflag:
                changed.append((u6, "non-wire", r["name"],
                                "%s -> %s" % (r.get("non_wire"), newflag)))
                r["non_wire"] = newflag

        # 4. Encoder names on every datum-carrying row's cites.
        for r in j["rows"]:
            if r.get("datum_shape") is None:
                continue
            enc = r.get("encoder", "") or ""
            strict, alln = ck.encoder_cite_names(enc)
            for cite in ck.all_cites(enc):
                fp = ck.find_cited_file(tree, cite.split(":")[0],
                                        oracle_path=spath)
                assert fp is not None, "%s %s: cite file gone" % (
                    u6, r["name"])
                library = os.path.basename(cite.split(":")[0]) != base
                ok, why = ck.encoder_cite_ok(
                    fp, cite, alln if library else strict)
                assert ok, "%s row %s encoder cite %s: %s" % (
                    u6, r["name"], cite, why)

        if apply:
            with open(p, "w") as f:
                json.dump(j, f, indent=indent)
                f.write(nl)

    for c in changed:
        print("%s %s %s %s" % c)
    print("%s: %d units, %d edits" %
          ("WROTE" if apply else "DRY-RUN", len(done),
           len(changed)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
