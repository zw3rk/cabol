# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-033-cardano-foundation-template-storage-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : storage/onchain/aiken/validators/storage.ak
#   fetched blob sha: d095ad6e9c738ec54d85b5211eabff743eba76b8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# storage.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: unknown (RegistryDatum imported from lib/storage/types.ak at storage.ak:6; the type body lives outside the fetched row bytes; the import IS pinned at cbc86fc5 per review-r29 orig-deps/URLS.txt, so the row encodings below reuse the exact fetched-type shape)
#   redeemer: storage.ak:11-11 KIND any Data (spend takes _redeemer: Data, ignored; arm hard-fails)
# WIRE-DATUM: Constr(tags=0;arity=4)|bytes|none @ storage.ak:11
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ storage.ak:11
#   row 1: storage.ak:11-13
#   row 2: storage.ak:11-13
#   row 3: storage.ak:11-13
#   row 4: storage.ak:11-13
#   row 5: storage.ak:11-13
#   row 6: storage.ak:11-12
#   row 7: storage.ak:15-17
#   row 8: storage.ak:15-17
#   row 9: storage.ak:15-17
#   row 10: storage.ak:15-17
# ORIGINAL-NO-ACCEPT: storage.ak:11-17 spend arm unconditional fail, else arm fails all non-spend purposes (full path storage/onchain/aiken/validators/storage.ak)
#!/usr/bin/env python3
"""Battery CU-033-cardano-foundation-template-storage-aike (PARTIAL: original accepts nothing).
Oracle: pinned original storage/onchain/aiken/validators/storage.ak @ cbc86fc5 (fetched
704 bytes) + lib/storage/types.ak (same repo, same pinned commit; RegistryDatum shape
Constr 0 [snapshot_id, SnapshotType, commitment_hash, published_at] per review-r29
orig-deps). The spend arm is a hard-coded fail ("Storage UTxOs are immutable", storage.ak:12)
and the else(_) arm fails every non-spend purpose (:15-17); the artifact's single REJECT
under SPENDING CONTEXT accepts nothing on either side. Net acceptance relation: identical.
PARTIAL (not FAITHFUL) rests on the unmapped else(_) arm: non-spend purposes reject at the
SPENDING CONTEXT boundary with the distinct "Invalid purpose" message dropped (ABA-07,
LIMITATIONS.md adabasic) -- not on datum encoding (RegistryDatum is pinned at cbc86fc5
and the source discards the datum) and not on acceptance, which matches exactly.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-033-cardano-foundation-template-storage-aike"
TAG = "cu033"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-033-cardano-foundation-template-storage-aike")

TXID = bytes.fromhex("aa" * 32)
OWNER = bytes([7]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
REWARD = C.rewarding_script_info()
CERT = C.certifying_script_info()
VOTE = C.voting_script_info()
PROP = C.proposing_script_info()
# Original-shaped RegistryDatum (lib/storage/types.ak, same pinned commit;
# review-r29 S1/S2 encodings): Constr 0 [snapshot_id, SnapshotType, commitment, published_at].
REG_DAILY = C.Constr(0, (C.b(b"2025-12-19"), C.Constr(0, ()), C.b(bytes(range(32))), C.i(1734566400000)))
REG_MONTHLY = C.Constr(0, (C.b(b"2025-12"), C.Constr(1, ()), C.b(b"\x11" * 32), C.i(1733011200000)))
REDEEM0 = C.Constr(0, ())
HASH_BYTES = C.b(b"\x55" * 32)

def ctx(signers, datum=REG_DAILY, redeemer=REDEEM0, lo=500, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("owner-signed spend Daily datum (source REJECT hard-coded fail)", ctx([OWNER]), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:11-13
    ("multi-signer spend Monthly datum (source REJECT hard-coded fail)", ctx([OWNER, bytes([8]) * 28], datum=REG_MONTHLY), REG_MONTHLY, REDEEM0, "reject", "reject"),  # storage.ak:11-13
    ("spend hash-bytes datum (source REJECT not-a-record)", ctx([OWNER], datum=HASH_BYTES), HASH_BYTES, REDEEM0, "reject", "reject"),  # storage.ak:11-13
    ("spend datum-less (source REJECT Option None)", ctx([OWNER], datum=None), None, REDEEM0, "reject", "reject"),  # storage.ak:11-13
    ("spend redeemer I 0 (source REJECT hard-coded fail)", ctx([OWNER], redeemer=C.i(0)), REG_DAILY, C.i(0), "reject", "reject"),  # storage.ak:11-12
    ("unsigned spend (source REJECT hard-coded fail)", ctx([]), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:11-13
    ("owner-signed minting-purpose (source REJECT else-arm)", ctx([OWNER], purpose=MINT), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:15-17
    ("owner-signed rewarding-purpose (source REJECT else-arm)", ctx([OWNER], purpose=REWARD), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:15-17
    ("owner-signed certifying-purpose (source REJECT else-arm)", ctx([OWNER], purpose=CERT), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:15-17
    ("owner-signed voting-purpose (source REJECT else-arm)", ctx([OWNER], purpose=VOTE), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:15-17
    ("owner-signed proposing-purpose (source REJECT else-arm)", ctx([OWNER], purpose=PROP), REG_DAILY, REDEEM0, "reject", "reject"),  # storage.ak:15-17
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
