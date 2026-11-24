# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-094-mesh-marketplace
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak
#   fetched blob sha: 04880bed815dff3e53d36eaa410110b4c3d10ad9 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# marketplace.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: marketplace.ak:9-16 KIND MarketplaceDatum Constr 0 [seller: Address, price: Int, policy: ByteArray, tokenName: ByteArray] (single-constructor)
#   redeemer: marketplace.ak:18-21 KIND MarketplaceRedeemer Buy Constr 0 | Close Constr 1 (nullary variants, declaration order)
#   row 1: marketplace.ak:9-16
#   row 2: marketplace.ak:53-56
#   row 3: marketplace.ak:32-52
#   row 4: marketplace.ak:54-55
#   row 5: marketplace.ak:54
#   row 6: marketplace.ak:55
#   row 7: marketplace.ak:41-45
#   row 8: marketplace.ak:33-39
#   row 9: marketplace.ak:53-56
#   row 10: marketplace.ak:55
#   row 11: marketplace.ak:32-52
#   row 12: marketplace.ak:55
#   row 13: marketplace.ak:55
#   row 14: marketplace.ak:55
#   row 15: marketplace.ak:30
#   row 16: marketplace.ak:51
#   row 17: marketplace.ak:18-21
#   row 18: marketplace.ak:60-62
#   row 19: marketplace.ak:60-62
#!/usr/bin/env python3
"""r25 reviewer battery for CU-094-mesh-marketplace (oracle: orig/marketplace.ak + vodka 0.1.0-beta address/extra_signatories)."""
UNIT = "CU-094-mesh-marketplace"
# ---- shared r25 reviewer harness (independent of the lane batteries) ----
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
H = REPO
R = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
sys.path.insert(0, H + "/scripts/cost")
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = H + "/_build/install/default/bin/adabasic"
SRC = H + "/examples/corpus-idiomatic/cardano-2026-08-29/%s/%s.abas" % (UNIT, UNIT)
WD = R + "/corpus/%s/work" % UNIT
os.makedirs(WD, exist_ok=True)

OWN_TX = bytes.fromhex("ab" * 32)      # spent output's 32-byte TxId
TX_ID = bytes.fromhex("cd" * 32)       # this tx's 32-byte TxId
SCRIPT_HASH = bytes.fromhex("5c" * 28) # this validator's 28-byte script hash
K_A = bytes.fromhex("a1" * 28)
K_B = bytes.fromhex("b2" * 28)
K_C = bytes.fromhex("c3" * 28)
K_X = bytes.fromhex("e5" * 28)

def addr_key(pkh, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing() if stake is None else stake))
def addr_script(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))
def txout(addr, lovelace, datum=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))
def txin(txid, idx, addr, lovelace, datum=None):
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout(addr, lovelace, datum)))

PURPOSES = {
    "minting": lambda: C.minting_script_info(SCRIPT_HASH),
    "rewarding": lambda: C.rewarding_script_info(SCRIPT_HASH),
    "certifying": lambda: C.certifying_script_info(),
    "voting": lambda: C.voting_script_info(),
    "proposing": lambda: C.proposing_script_info(),
}

def ctx(red, datum, signers=(), lo=0, hi=None, inputs=None, outputs=(), purpose=None,
        no_datum=False, validity=None, own_lovelace=5_000_000, own_idx=0):
    if validity is None:
        validity = C.interval_half_open(lo, (lo + 1_000_000) if hi is None else hi)
    if inputs is None:
        inputs = [txin(OWN_TX, own_idx, addr_script(SCRIPT_HASH), own_lovelace,
                       None if no_datum else datum),
                  txin(bytes.fromhex("ee" * 32), 1, addr_key(K_X), 9_000_000)]
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), fee=200_000,
                     validity=validity, signatories=list(signers), tx_id=TX_ID)
    if purpose is not None:
        si = PURPOSES[purpose]()
    else:
        si = C.spending_script_info(OWN_TX, own_idx, None if no_datum else datum)
    return C.script_context(info, red, si)

def first(p):
    return ((p.stderr or "").strip().splitlines() or [""])[0][:220]

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=120)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout:
        return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()):
        return "reject"
    return "UNKNOWN[rc=%d]:%s" % (p.returncode, blob[:200].replace("\n", " "))

def build():
    out = []
    ck = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=WD)
    out.append("check rc=%d | %s | %s" % (ck.returncode, (ck.stdout.strip().splitlines() or [""])[0][:200], first(ck)))
    arts = {}
    for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
        f = os.path.join(WD, "%s.uplc" % lvl)
        if os.path.exists(f):
            os.remove(f)
        p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", f], capture_output=True, text=True,
                           timeout=300, cwd=WD)
        arts[lvl] = f if (p.returncode == 0 and os.path.exists(f)) else None
        out.append("compile %s rc=%d artifact=%s | %s" % (lvl, p.returncode, bool(arts[lvl]), first(p)))
    return arts, out

def main(rows):
    arts, out = build()
    lines = list(out)
    mism = acc_bad = 0
    for name, src, cite, data, note in rows:
        got = {l: (run(arts[l], data) if arts[l] else "NO-ARTIFACT") for l in ("dflt", "o1")}
        if got["dflt"] == src and got["o1"] == src:
            cls = "MATCH"
        elif note:
            cls = note[0] + "(" + note[1] + ")"
        else:
            cls = "MISMATCH"
            mism += 1
        if src == "reject" and "accept" in (got["dflt"], got["o1"]):
            cls += " ACCEPT-OF-SOURCE-REJECT"
            acc_bad += 1
        if got["dflt"] != got["o1"]:
            cls += " DFLT/O1-SPLIT"
        lines.append("%s\tsource=%s [%s]\tdflt=%s\to1=%s\t%s" % (name, src, cite, got["dflt"], got["o1"], cls))
    lines.append("ROWS=%d UNDISCLOSED-MISMATCHES=%d ACCEPT-OF-SOURCE-REJECT=%d" % (len(rows), mism, acc_bad))
    lines.append("BATTERY-RESULT: CU-094-mesh-marketplace %s rows=%d undisclosed_mismatches=%d accept_of_source_reject=%d" % ("PASS" if mism == 0 and acc_bad == 0 else "FAIL", len(rows), mism, acc_bad))
    txt = "\n".join(lines) + "\n"
    with open(os.path.join(R, "CU-094-battery.log"), "w") as fh:
        fh.write(txt)
    print(txt)
# ---- end harness ----
# Source instance params (marketplace.ak:23): owner = key address of K_C, fee_percentage_basis_point = 250.
# Source datum (marketplace.ak:9-16): MarketplaceDatum{seller: Address, price, policy, tokenName} = Constr 0 [4 fields].
# Unit schema (family_datums_data.ml MarketplaceDatumV1): Constr 0 [owner PKH, fee Int, seller PKH, price, policy, tokenName].
P = 10_000_000; FEE_BP = 250; L = 2_000_000
POL = bytes.fromhex("90" * 28)
BUY = C.Constr(0, ()); CLOSE = C.Constr(1, ())
def src_dat(seller_addr=None, policy=POL):
    return C.Constr(0, (addr_key(K_A) if seller_addr is None else seller_addr, C.i(P), C.b(policy), C.b(b"tok")))
def sch_dat(seller=K_A, owner=K_C, fee=FEE_BP):
    return C.Constr(0, (C.b(owner), C.i(fee), C.b(seller), C.i(P), C.b(POL), C.b(b"tok")))
PAY_OK = [txout(addr_key(K_A), P + L), txout(addr_key(K_C), P * FEE_BP // 10000)]
DIS_BUY = ("DISCLOSED", "header 'Buy stays REJECT (value legs inexpressible, disclosed gap)' / LIMITATIONS 'Buy arm fails closed'")
DIS_SCH = ("DISCLOSED", "artifact-only accept: source REJECTs any non-4-field datum at typed decode (marketplace.ak:30); 6-field relocated datum is undecodable by the source")
SRC_SHAPE = ("CHECK-DISCLOSURE", "source-shaped Address-seller datum; header claims 'Shape mirrors the source datum: Seller Address...'")
ROWS = [
  # ---- source-shaped datum (marketplace.ak:9-16) ----
  ("close src-datum seller-signed", "accept", "marketplace.ak:53-56 address_pub_key+key_signed", ctx(CLOSE, src_dat(), [K_A], lo=100, own_lovelace=L), SRC_SHAPE),
  ("close src-datum seller(+stake)-signed [B,A]", "accept", "marketplace.ak:53-56", ctx(CLOSE, src_dat(C.Constr(0, (C.Constr(0, (C.b(K_A),)), C.just(C.Constr(0, (C.Constr(0, (C.b(K_X),)),)))))), [K_B, K_A], lo=100, own_lovelace=L), SRC_SHAPE),
  ("buy src-datum proceeds+fee paid", "accept", "marketplace.ak:32-52 one script input, seller>=P+L, owner>=P*bp/10000", ctx(BUY, src_dat(), [K_B], lo=100, outputs=PAY_OK, own_lovelace=L), DIS_BUY),
  ("close src-datum policy=K_B signer K_B (seller K_A unsigned)", "reject", "marketplace.ak:54-55 seller key not signed", ctx(CLOSE, src_dat(policy=K_B), [K_B], lo=100, own_lovelace=L), None),
  ("close src-datum seller script-address, signer=its hash", "reject", "marketplace.ak:54 address_pub_key None -> expect fails", ctx(CLOSE, src_dat(addr_script(K_A)), [K_A], lo=100, own_lovelace=L), None),
  ("close src-datum wrong signer", "reject", "marketplace.ak:55", ctx(CLOSE, src_dat(), [K_B], lo=100, own_lovelace=L), None),
  ("buy src-datum seller underpaid (P+L-1)", "reject", "marketplace.ak:41-45 value_geq", ctx(BUY, src_dat(), [K_B], lo=100, outputs=[txout(addr_key(K_A), P + L - 1), PAY_OK[1]], own_lovelace=L), None),
  ("buy src-datum two script inputs", "reject", "marketplace.ak:33-39 inputs_at single", ctx(BUY, src_dat(), [K_B], lo=100, outputs=PAY_OK, own_lovelace=L,
        inputs=[txin(OWN_TX, 0, addr_script(SCRIPT_HASH), L, src_dat()), txin(bytes.fromhex("dd" * 32), 0, addr_script(SCRIPT_HASH), L, src_dat())]), None),
  # ---- unit-schema datum (owner/fee relocated, seller narrowed to PKH) ----
  ("close sch-datum seller-signed", "disclosed", "marketplace.ak:53-56 (mapping seller=key addr K_A)", ctx(CLOSE, sch_dat(), [K_A], lo=100, own_lovelace=L), DIS_SCH),
  ("close sch-datum signers [B,C,A]", "disclosed", "marketplace.ak:55 list.has", ctx(CLOSE, sch_dat(), [K_B, K_C, K_A], lo=100, own_lovelace=L), DIS_SCH),
  ("buy sch-datum proceeds+fee paid", "accept", "marketplace.ak:32-52 (mapping)", ctx(BUY, sch_dat(), [K_B], lo=100, outputs=PAY_OK, own_lovelace=L), DIS_BUY),
  ("close sch-datum wrong signer K_B", "reject", "marketplace.ak:55", ctx(CLOSE, sch_dat(), [K_B], lo=100, own_lovelace=L), None),
  ("close sch-datum no signers", "reject", "marketplace.ak:55", ctx(CLOSE, sch_dat(), [], lo=100, own_lovelace=L), None),
  ("close sch-datum owner-field K_C signs (seller K_A not)", "reject", "marketplace.ak:55 seller only", ctx(CLOSE, sch_dat(), [K_C], lo=100, own_lovelace=L), None),
  ("close no datum", "reject", "marketplace.ak:30 expect Some(datum)", ctx(CLOSE, sch_dat(), [K_A], lo=100, no_datum=True, own_lovelace=L), None),
  ("buy sch-datum no payment", "reject", "marketplace.ak:51", ctx(BUY, sch_dat(), [K_B], lo=100, own_lovelace=L), None),
  ("redeemer Constr 2 [] seller-signed", "reject", "MarketplaceRedeemer decode fails", ctx(C.Constr(2, ()), sch_dat(), [K_A], lo=100, own_lovelace=L), None),
  ("close minting purpose seller-signed", "reject", "marketplace.ak:60-62 else fail", ctx(CLOSE, sch_dat(), [K_A], lo=100, purpose="minting"), None),
  ("close certifying purpose seller-signed", "reject", "marketplace.ak:60-62 else fail", ctx(CLOSE, sch_dat(), [K_A], lo=100, purpose="certifying"), None),
]
main(ROWS)
