# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-148-plutus-apps-use-case-pubkey
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PubKey.hs
#   fetched blob sha: 8005a08b463913235f42ef5e6764bdec835e5341 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# PubKey.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: PubKey.hs:45-45 KIND unit () (DatumType PubKeyContract = ())
#   redeemer: PubKey.hs:44-44 KIND unit () (RedeemerType PubKeyContract = ())
#   row 1: PubKey.hs:39
#   row 2: PubKey.hs:39
#   row 3: PubKey.hs:39
#   row 4: PubKey.hs:39
#   row 5: PubKey.hs:44-45
#   row 6: PubKey.hs:39
#   row 7: PubKey.hs:39
#   row 8: PubKey.hs:39
#   row 9: PubKey.hs:39
#   row 10: PubKey.hs:39
#   row 11: PubKey.hs:43-52
#   row 12: PubKey.hs:45
#   row 13: PubKey.hs:44
#   row 14: PubKey.hs:44
#   row 15: PubKey.hs:44
#   row 16: PubKey.hs:44
#!/usr/bin/env python3
"""r25 independent battery: CU-148 plutus-apps PubKey.hs (oracle: orig/PubKey.hs:38-52 mkValidator pk () () ctx = txSignedBy; mkUntypedValidator decodes datum/redeemer as () strictly-by-value via unstableMakeIsData (orig/plutus-tx-IsData-TH.hs:78-121, Instances.hs:21)). Relocation model: parameter pk = datum Owner (disclosed)."""
UNIT = 'CU-148-plutus-apps-use-case-pubkey'
# ---- shared harness (review r25, independent rows) ----
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
H = REPO
R = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
sys.path.insert(0, H + "/scripts/cost")
import contexts as C
from contexts import Constr, b, i
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = H + "/_build/install/default/bin/adabasic"
SRC = H + "/examples/corpus-idiomatic/cardano-2026-08-29/%s/%s.abas" % (UNIT, UNIT)
OUT = R + "/corpus/" + UNIT
LOG = OUT + "/battery.log"
os.makedirs(OUT, exist_ok=True)
logf = open(LOG, "w")
def say(s):
    print(s, flush=True); logf.write(s + "\n"); logf.flush()

def sh(cmd):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=600, cwd=OUT)
    return p.returncode, (p.stderr.strip().splitlines() or [""])[0]

rc, first = sh([EXE, "check", SRC]); say("check rc=%d stderr1=%r" % (rc, first))
ARTS = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = OUT + "/out.%s.uplc" % lvl
    if os.path.exists(out): os.remove(out)
    rc, first = sh([EXE, "compile"] + flag + [SRC, "-o", out])
    ARTS[lvl] = out if os.path.exists(out) else None
    say("compile %s rc=%d artifact=%s stderr1=%r" % (lvl, rc, bool(ARTS[lvl]), first))

def run(uplc, data):
    if uplc is None: return "NO-ARTIFACT"
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=120)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN[rc=%d]:%s" % (p.returncode, blob[:200].replace("\n", " "))

# ---- ledger-realistic builders ----
TXID = bytes.fromhex("a1" * 32)       # spent output's tx id
OTHER_TXID = bytes.fromhex("b2" * 32)
THIS_TX = bytes.fromhex("c3" * 32)
SCRIPT_HASH = bytes.fromhex("5c" * 28)
def key(ch): return bytes([ch]) * 28
def neg_inf(): return Constr(0, ())
def iv(lo, hi=None, lo_closed=True, hi_closed=False):
    lower = C.bound(neg_inf(), True) if lo is None else C.bound(C.finite(lo), lo_closed)
    upper = C.bound(C.pos_inf(), True) if hi is None else C.bound(C.finite(hi), hi_closed)
    return Constr(0, (lower, upper))
def script_addr(h=SCRIPT_HASH): return Constr(0, (Constr(1, (b(h),)), C.nothing()))
def pk_addr(k): return C.ledger_address(k)
def txout(addr, lovelace, datum=None, datum_hash=None):
    if datum is not None: od = Constr(2, (datum,))
    elif datum_hash is not None: od = Constr(1, (b(datum_hash),))
    else: od = Constr(0, ())
    return Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))
def txin(txid, idx, out): return Constr(0, (C.tx_out_ref(txid, idx), out))
def spend_info(datum, txid=TXID, idx=0):
    return C.spending_script_info(txid, idx, datum)
def ctx(*, signers=(), validity=None, redeemer=None, datum=None, own_in_datum="same", extra_inputs=(),
        outputs=None, script_info=None, datums_map=None, own_index_first=False, own_by_hash=None):
    """Spend of (TXID,0) at SCRIPT_HASH. own_in_datum: 'same' -> inline the ScriptInfo datum on the input."""
    if redeemer is None: redeemer = Constr(0, ())
    if validity is None: validity = iv(0)
    if own_by_hash is not None:
        own = txin(TXID, 0, txout(script_addr(), 5_000_000, datum_hash=own_by_hash))
    else:
        odat = datum if own_in_datum == "same" else own_in_datum
        own = txin(TXID, 0, txout(script_addr(), 5_000_000, datum=odat))
    fee_in = txin(OTHER_TXID, 3, txout(pk_addr(key(0xF0)), 20_000_000))
    ins = list(extra_inputs) + ([own] if not own_index_first else [])
    ins = ([own] if own_index_first else []) + ins + [fee_in]
    ins.sort(key=lambda t: (t.fields[0].fields[0].value, t.fields[0].fields[1].value))
    if outputs is None: outputs = [txout(pk_addr(key(0xE0)), 24_000_000)]
    si = script_info if script_info is not None else spend_info(datum)
    rmap = C.Map(((Constr(1, (C.tx_out_ref(TXID, 0),)), redeemer),))
    info = C.tx_info(inputs=ins, outputs=outputs, fee=1_000_000, validity=validity,
                     signatories=sorted(signers), redeemers=rmap,
                     datums=datums_map, tx_id=THIS_TX)
    return C.script_context(info, redeemer, si)

ROWS = []
def row(name, src, cite, data, tag=None):
    ROWS.append((name, src, cite, data, tag))

def finish():
    counts = {}
    for name, src, cite, data, tag in ROWS:
        d = run(ARTS["dflt"], data); o = run(ARTS["o1"], data)
        if d == src and o == src: cls = "MATCH"
        elif src == "disclosed": cls = "DISCLOSED"
        elif tag: cls = tag + ("" if d == o else "+DFLT/O1-SPLIT")
        else: cls = "MISMATCH" + ("" if d == o else "+DFLT/O1-SPLIT")
        counts[cls] = counts.get(cls, 0) + 1
        say("%s\tsource=%s (%s)\tdflt=%s\to1=%s\t%s" % (name, src, cite, d, o, cls))
    say("SUMMARY rows=%d %s" % (len(ROWS), " ".join("%s=%d" % kv for kv in sorted(counts.items()))))
    bad = sum(n for k, n in counts.items() if k not in ("MATCH", "DISCLOSED")); split = sum(n for k, n in counts.items() if "SPLIT" in k); say("BATTERY-RESULT: CU-148-plutus-apps-use-case-pubkey %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if bad == 0 and split == 0 else "FAIL", len(ROWS), bad, split == 0))
# ---- end harness ----
K = key(0x31); OTH = key(0x32); NEAR = key(0x31)[:27] + b"\x00"
UNIT_R = Constr(0, ())
# Original-shaped datum AND redeemer: unit () = Constr 0 [] (DatumType
# and RedeemerType are both (), PubKey.hs:44-45). The relocated key hash
# the artifact decodes is NOT source-shaped; rows that depend on it are
# disclosed (artifact rejects at decode where the source runs its param).
U = Constr(0, ())
D = U
many = [key(0x40 + n) for n in range(19)] + [K]
row("P1 K signs [0,+inf]", "disclosed", "PubKey.hs:39 txSignedBy", ctx(signers=[K], validity=iv(0), datum=D))
row("P2 K among 3 signers", "disclosed", "PubKey.hs:39", ctx(signers=[OTH, K, key(0x01)], validity=iv(100, 200), datum=D))
row("P3 K 20th of 20 signers", "disclosed", "PubKey.hs:39", ctx(signers=many, validity=iv(100, 200), datum=D))
row("P4 K signs, NegInf..+inf, multi-input/outputs", "disclosed", "PubKey.hs:39 no time guard; unit datum", ctx(signers=[K], validity=iv(None), datum=D, extra_inputs=[txin(OTHER_TXID, 0, txout(script_addr(), 7_000_000, datum=U))], outputs=[txout(pk_addr(K), 1), txout(pk_addr(OTH), 2)]))
row("P5 K signs, non-unit redeemer Constr 0 [I 5] (source REJECT strict decode)", "reject", "TH.hs:83-101 nullary () args unread", ctx(signers=[K], validity=iv(0), datum=D, redeemer=Constr(0, (i(5),))), tag="DECIDED(redeemer-shape)")
row("N1 no signers", "reject", "PubKey.hs:39", ctx(signers=[], validity=iv(0), datum=D))
row("N2 other signer only", "reject", "PubKey.hs:39", ctx(signers=[OTH], validity=iv(0), datum=D))
row("N3 near-miss signer", "reject", "PubKey.hs:39", ctx(signers=[NEAR], validity=iv(0), datum=D))
row("N4 19 others, K absent", "reject", "PubKey.hs:39", ctx(signers=many[:19], validity=iv(0), datum=D))
row("N5 unit datum, K signs (source ACCEPTS: datum ignored, param key)", "disclosed", "PubKey.hs:39; datum ignored by source", ctx(signers=[K], validity=iv(0), datum=U, extra_inputs=[txin(OTHER_TXID, 0, txout(script_addr(), 7_000_000, datum=U))]))
row("N6 minting purpose", "reject", "spend-typed :43-52", C.script_context(ctx(signers=[K], datum=D).fields[0], UNIT_R, C.minting_script_info(SCRIPT_HASH)))
row("N7 datum-less spend", "reject", "PubKey.hs:45 DatumType () required (V2)", ctx(signers=[K], datum=None, own_in_datum=None))
# malformed redeemer: source decodes () strictly (mkUntypedValidator applies unsafeFromBuiltinData to the redeemer, PlutusTx call-by-value)
row("M1 K signs, redeemer I 0", "reject", "PubKey.hs:44,50-52; TH.hs:117-118 unsafeDataAsConstr on I", ctx(signers=[K], datum=D, redeemer=i(0)), tag="LAX-UNREAD-REDEEMER")
row("M2 K signs, redeemer Constr 1 []", "reject", "PubKey.hs:44; TH.hs:101,114 index!=0 -> traceError", ctx(signers=[K], datum=D, redeemer=Constr(1, ())), tag="LAX-UNREAD-REDEEMER")
row("M3 K signs, redeemer B \"\"", "reject", "PubKey.hs:44; TH.hs:117", ctx(signers=[K], datum=D, redeemer=b(b"")), tag="LAX-UNREAD-REDEEMER")
row("M4 K signs, redeemer List []", "reject", "PubKey.hs:44; TH.hs:117", ctx(signers=[K], datum=D, redeemer=C.List(())), tag="LAX-UNREAD-REDEEMER")
finish()
