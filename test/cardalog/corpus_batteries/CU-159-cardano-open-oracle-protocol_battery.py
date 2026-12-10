# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-159-cardano-open-oracle-protocol):
#   unit: CU-159-cardano-open-oracle-protocol
#   original: mlabs-haskell/cardano-open-oracle-protocol @ 5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf : coop-plutus/src/Coop/Plutus.hs
#   fetched blob sha: 9930fbad65536005a1ceffee0b29707495f5c86a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original Plutus.hs;
# fsV ignores datum and redeemer outright at Plutus.hs:41):
# ENCODER (original type definitions fixing tag/arity/field order; fsV ignores datum and redeemer):
#   datum unread @ Plutus.hs:41
#   redeemer unread @ Plutus.hs:41
# WIRE-DATUM: Constr:0:1 @ Plutus.hs:41 | none @ Plutus.hs:41
# WIRE-REDEEMER: Constr:0:0 @ Plutus.hs:41 | Constr:1:1 @ Plutus.hs:41
#   row 1: Plutus.hs:39-43 (burn single token, all conditions: ACCEPT)
#   row 2: Plutus.hs:42 (burn quantity five: ACCEPT)
#   row 3: Plutus.hs:42 (burn large quantity: ACCEPT)
#   row 4: Plutus.hs:42 (lovelace rides along with the burn: ACCEPT)
#   row 5: Plutus.hs:41 (datum absent: ACCEPT)
#   row 6: Plutus.hs:41 (redeemer ignored: ACCEPT)
#   row 7: Plutus.hs:39-43 (no signature or validity check: ACCEPT)
#   row 8: Plutus.hs:39-43 (outputs not examined: ACCEPT)
#   row 9: Plutus.hs:42 (foreign mint alongside: ACCEPT)
#   row 10: Plutus.hs:42 (other token of same policy minted: ACCEPT)
#   row 11: Plutus.hs:42 (second input same token not burned: ACCEPT)
#   row 12: Plutus.hs:42 (foreign input with two assets ignored: ACCEPT)
#   row 13: Plutus.hs:42 (no mint: REJECT)
#   row 14: Plutus.hs:42 (mint positive: REJECT)
#   row 15: Plutus.hs:42 (burn too few: REJECT)
#   row 16: Plutus.hs:42 (burn too many: REJECT)
#   row 17: Plutus.hs:42 (burn other token name: REJECT)
#   row 18: Plutus.hs:42 (burn other policy: REJECT)
#   row 19: Plutus.hs:42 (only ADA spent: REJECT)
#   row 20: Plutus.hs:42 (only ADA spent, foreign burn: REJECT)
#   row 21: Plutus.hs:42 (two policies spent: REJECT)
#   row 22: Plutus.hs:42 (two token names spent: REJECT)
#   row 23: Plutus.hs:42 (own input missing: REJECT)
#   row 24: Plutus.hs:42 (own input ADA only, other input burned: REJECT)
#   row 25: Plutus.hs:39-43 (minting purpose twin: REJECT)
#!/usr/bin/env python3
"""Battery CU-159-cardano-open-oracle-protocol.

Oracle: pinned coop-plutus/src/Coop/Plutus.hs @ 5f8f97e1 (fsV spending
validator, Plutus.hs:39-43; pmustBurnOwnSingletonValue in Aux.hs).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-159-cardano-open-oracle-protocol"
TAG = "cu159"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

CS = bytes.fromhex("c1" * 28)
TN = b"FS"
FC = bytes.fromhex("d2" * 28)
FN = b"other"
OWN_TX = bytes.fromhex("35" * 32)
OTHER_TX = bytes.fromhex("36" * 32)
S1 = bytes.fromhex("11" * 28)
DATUM = C.Constr(0, (C.b(b"fs"),))


def value(lovelace, toks=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by = {}
    for p, n, q in toks:
        by.setdefault(p, []).append((n, q))
    for p in sorted(by):
        pairs.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(by[p])))))
    return C.Map(tuple(pairs))


def pk_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def txout(addr, val):
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


def tin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def mint_map(entries):
    by = {}
    for p, n, q in entries:
        by.setdefault(p, []).append((n, q))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in by[p]))) for p in by))


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def spend(own_val=None, mint=None, red=None, datum=DATUM, extra_inputs=(),
          outs=(), signers=(S1,), validity=None, in_ref=(OWN_TX, 0), purpose=None):
    own_val = value(2_000_000, ((CS, TN, 1),)) if own_val is None else own_val
    own_in = tin(in_ref[0], in_ref[1], txout(pk_addr(S1), own_val))
    info = C.tx_info(inputs=[own_in] + list(extra_inputs),
                     outputs=list(outs), mint=mint,
                     validity=rng(1000, True, 5000, True) if validity is None else validity,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(OWN_TX, 0, datum)
    red = C.Constr(0, ()) if red is None else red
    return C.script_context(info, red, si), datum, red


def burn(q=1, cs=CS, tn=TN):
    return mint_map([(cs, tn, -q)])


rows = []


def R(name, triple, orig):
    data, dt, rd = triple
    rows.append((name, data, dt, rd, orig, orig))


R("burn single token", spend(mint=burn(1)), "accept")
R("burn quantity five", spend(own_val=value(2_000_000, ((CS, TN, 5),)), mint=burn(5)), "accept")
R("burn large quantity", spend(own_val=value(2_000_000, ((CS, TN, 12345678901),)), mint=burn(12345678901)), "accept")
R("ada amount rides along", spend(own_val=value(7_000_000, ((CS, TN, 1),)), mint=burn(1)), "accept")
R("datum absent", spend(mint=burn(1), datum=None), "accept")
R("redeemer ignored", spend(mint=burn(1), red=C.Constr(1, (C.i(7),))), "accept")
R("no signature or validity check", spend(mint=burn(1), signers=(), validity=rng(9000, True, 9999, True)), "accept")
R("outputs not examined", spend(mint=burn(1), outs=[txout(pk_addr(S1), value(1_000_000))]), "accept")
R("foreign mint alongside", spend(mint=mint_map([(CS, TN, -1), (FC, FN, 3)])), "accept")
R("other token same policy minted", spend(mint=mint_map([(CS, TN, -1), (CS, b"zz", 2)])), "accept")
R("second input same token not burned",
  spend(mint=burn(1), extra_inputs=[tin(OTHER_TX, 0, txout(pk_addr(S1), value(2_000_000, ((CS, TN, 1),))))]), "accept")
R("foreign input with two assets",
  spend(mint=burn(1), extra_inputs=[tin(OTHER_TX, 1, txout(pk_addr(S1), value(2_000_000, ((FC, FN, 1), (FC, b"x", 2)))))]), "accept")
R("no mint", spend(mint=None), "reject")
R("mint positive", spend(mint=mint_map([(CS, TN, 1)])), "reject")
R("burn too few", spend(own_val=value(2_000_000, ((CS, TN, 5),)), mint=burn(4)), "reject")
R("burn too many", spend(own_val=value(2_000_000, ((CS, TN, 5),)), mint=burn(6)), "reject")
R("burn other token name", spend(mint=burn(1, tn=b"zz")), "reject")
R("burn other policy", spend(mint=burn(1, cs=FC)), "reject")
R("only ada spent", spend(own_val=value(2_000_000), mint=burn(1)), "reject")
R("only ada spent foreign burn", spend(own_val=value(2_000_000), mint=burn(1, cs=FC, tn=FN)), "reject")
R("two policies spent",
  spend(own_val=value(2_000_000, ((CS, TN, 1), (FC, FN, 1))), mint=mint_map([(CS, TN, -1), (FC, FN, -1)])), "reject")
R("two token names spent",
  spend(own_val=value(2_000_000, ((CS, TN, 1), (CS, b"zz", 1))), mint=mint_map([(CS, TN, -1), (CS, b"zz", -1)])), "reject")
R("own input missing", spend(mint=burn(1), in_ref=(OWN_TX, 1)), "reject")
R("own ada only other input burned",
  spend(own_val=value(2_000_000), mint=burn(1),
        extra_inputs=[tin(OTHER_TX, 0, txout(pk_addr(S1), value(2_000_000, ((CS, TN, 1),))))]), "reject")
R("minting purpose twin", spend(mint=burn(1), purpose=C.minting_script_info(CS)), "reject")

cases = [(n, d, dt, rd, v, a) for (n, d, dt, rd, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
