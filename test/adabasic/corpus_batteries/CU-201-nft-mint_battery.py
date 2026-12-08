# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-201-nft-mint
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft/contracts/nft.hl
#   fetched blob sha: dc8d0ee250af6a911e4afff6c501702c639532b4 (origin: github; bytes fetched at the pinned commit)
#   source sha256: aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy takes no datum: main(_, ctx) at nft.hl:13 binds only the ignored redeemer and the context)
#   redeemer: nft.hl:3-5 KIND enum Redeemer { Init } = Constr 0 [] (single constructor, bound to _ at nft.hl:13 and never read)
# WIRE-DATUM: none @ nft.hl:13
# WIRE-REDEEMER: Constr(tags=0;arity=0)|bytes|int @ nft.hl:3-5
#   row 1: nft.hl:22-27
#   row 2: nft.hl:24-27
#   row 3: nft.hl:24-27
#   row 4: nft.hl:24-27
#   row 5: nft.hl:3-5
#   row 6: nft.hl:13
#   row 7: nft.hl:24-27
#   row 8: nft.hl:24-27
#   row 9: nft.hl:9-10
#   row 10: nft.hl:9-10
#   row 11: nft.hl:7-10
#   row 12: nft.hl:7-10
#   row 13: nft.hl:7-10
#   row 14: nft.hl:7-10
#   row 15: nft.hl:7-10
#   row 16: nft.hl:22-23
#   row 17: nft.hl:22-23
#   row 18: nft.hl:11
#   row 19: nft.hl:22-23
#   row 20: nft.hl:22-23
#   row 21: nft.hl:22-23
#   row 22: nft.hl:15
#   row 23: nft.hl:22-23
#   row 24: nft.hl:1
#   row 25: nft.hl:1
#   row 26: nft.hl:1
#!/usr/bin/env python3
"""Value battery CU-201 Helios one-shot NFT (nft.hl) (adabasic).

Oracle: pinned original nft.hl @ 186166e1 (Helios, fed Plutus V3 contexts;
Value equality is quantity-wise, read at HeliosLang/compiler 35440c89).
main(_, ctx) accepts iff tx.minted == Value::new(AssetClass(own policy,
empty name), 1) (nft.hl:22-23) and some input has output id
TxOutputId(TxId(#abc123), 0) (nft.hl:24-27). The authority is the source's
own 3-byte literal #abc123 and index 0 (nft.hl:7-10), so rows feed inputs
with the literal 3-byte id. The Init redeemer is never read (nft.hl:13),
and any non-minting purpose has no current minting policy (nft.hl:15).

Dual-verdict rows: each row carries the ORIGINAL's verdict (nft.hl, one
cite per row) and the ARTIFACT's documented verdict; the harness asserts
the artifact behaves as documented at default and -O1. Every row agrees (no
disclosed difference).

NOT BATTERY-WITNESSED (not claimed): a zero-quantity mint entry (equal to
an absent one under Helios Value equality, ledger-unreachable; the artifact
is zero-tolerant like the source); duplicate-key Value maps.
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-201-nft-mint"
TAG = "cu201"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

P = bytes.fromhex("0a" * 28)           # the policy under test (own policy)
F = bytes.fromhex("ee" * 28)           # a foreign policy
BEN = bytes.fromhex("b0" * 28)
AUTH_ID = bytes.fromhex("abc123")      # the source's own 3-byte literal (nft.hl:7)
RD = C.Constr(0, ())                   # Init (nft.hl:3-5), never read


def mint(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


def ctx(mnt, ins, purpose=None, red=RD):
    info = C.tx_info(inputs=list(ins), outputs=[C.tx_out(BEN, 2_000_000)], mint=mnt)
    si = C.minting_script_info(P) if purpose is None else purpose
    return C.script_context(info, red, si)


AUTH = C.tx_in(AUTH_ID, 0, BEN, 5_000_000)
AUTH1 = C.tx_in(AUTH_ID, 1, BEN, 5_000_000)
AUTH2 = C.tx_in(AUTH_ID, 2, BEN, 5_000_000)
NEAR = C.tx_in(bytes.fromhex("abc124"), 0, BEN, 5_000_000)
OFF = C.tx_in(bytes.fromhex("abc122"), 0, BEN, 5_000_000)
PREFIX = C.tx_in(bytes.fromhex("abc1"), 0, BEN, 5_000_000)
PADDED = C.tx_in(AUTH_ID + bytes(29), 0, BEN, 5_000_000)
LONG = C.tx_in(bytes.fromhex("ac" * 32), 0, BEN, 5_000_000)
NORM = C.tx_in(bytes.fromhex("dd" * 32), 0, BEN, 5_000_000)
OK = mint((P, [(b"", 1)]))
SPEND_P = C.spending_script_info(AUTH_ID, 0, None)
REWARD_P = C.rewarding_script_info()

cases = [
    ("acc-honest-mint", ctx(OK, [NORM, AUTH]), None, RD, "accept", "accept"),  # nft.hl:22-27 one unit of the empty name under the own policy and the authority input spent
    ("acc-pinned-input-only", ctx(OK, [AUTH]), None, RD, "accept", "accept"),  # nft.hl:24-27 the authority input alone satisfies the any()
    ("acc-pinned-input-first", ctx(OK, [AUTH, NORM]), None, RD, "accept", "accept"),  # nft.hl:24-27 any() matches at the first position
    ("acc-pinned-input-last", ctx(OK, [NORM, NEAR, AUTH]), None, RD, "accept", "accept"),  # nft.hl:24-27 any() matches at the last of three inputs
    ("acc-redeemer-ignored-bytes", ctx(OK, [AUTH], red=C.b(b"\xff")), None, C.b(b"\xff"), "accept", "accept"),  # nft.hl:3-5 the Init redeemer is bound to _ at :13 and never read, so a bytes redeemer is fine
    ("acc-redeemer-ignored-int", ctx(OK, [AUTH], red=C.i(7)), None, C.i(7), "accept", "accept"),  # nft.hl:13 the redeemer is bound to _ and never read
    ("rej-no-pinned-input", ctx(OK, [NORM]), None, RD, "reject", "reject"),  # nft.hl:24-27 the correct mint but no authority input
    ("rej-no-inputs", ctx(OK, []), None, RD, "reject", "reject"),  # nft.hl:24-27 any() over no inputs is false
    ("rej-pinned-txid-wrong-index", ctx(OK, [AUTH1]), None, RD, "reject", "reject"),  # nft.hl:9-10,24-27 abc123#1 is not the authority output id
    ("rej-pinned-txid-index-two", ctx(OK, [NORM, AUTH2]), None, RD, "reject", "reject"),  # nft.hl:9-10,24-27 abc123#2 is not the authority output id
    ("rej-txid-near-miss", ctx(OK, [NEAR]), None, RD, "reject", "reject"),  # nft.hl:7-10,24-27 abc124#0 is not abc123#0
    ("rej-txid-one-nibble-off", ctx(OK, [OFF]), None, RD, "reject", "reject"),  # nft.hl:7-10,24-27 abc122#0 is not abc123#0
    ("rej-txid-prefix-only", ctx(OK, [PREFIX]), None, RD, "reject", "reject"),  # nft.hl:7-10,24-27 the id abc1 is only a prefix of the authority
    ("rej-txid-padded-32-bytes", ctx(OK, [PADDED]), None, RD, "reject", "reject"),  # nft.hl:7-10,24-27 a longer id that starts with abc123 is another id
    ("rej-txid-32-byte-look-alike", ctx(OK, [LONG]), None, RD, "reject", "reject"),  # nft.hl:7-10,24-27 a 32-byte look-alike id is not the 3-byte authority
    ("rej-mint-two-units", ctx(mint((P, [(b"", 2)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 two units, not Value::new(.., 1)
    ("rej-mint-burn", ctx(mint((P, [(b"", -1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 a burn of one unit is not +1
    ("rej-mint-other-name", ctx(mint((P, [(b"A", 1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:11,17-23 the token name must be the empty TN
    ("rej-mint-two-names", ctx(mint((P, [(b"", 1), (b"A", 1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 a second name under the own policy breaks Value equality
    ("rej-mint-extra-foreign-token", ctx(mint((P, [(b"", 1)]), (F, [(b"", 1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 a foreign entry breaks the whole-Value equality
    ("rej-mint-extra-foreign-burn", ctx(mint((P, [(b"", 1)]), (F, [(b"", -1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 a foreign burn entry breaks the whole-Value equality
    ("rej-mint-foreign-policy-only", ctx(mint((F, [(b"", 1)])), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:15,22-23 the own policy is absent
    ("rej-mint-empty", ctx(mint(), [AUTH]), None, RD, "reject", "reject"),  # nft.hl:22-23 an empty mint is not Value::new(.., 1)
    ("rej-spending-purpose", ctx(OK, [AUTH], purpose=C.spending_script_info(bytes.fromhex("dd" * 32), 0, None)), None, RD, "reject", "reject"),  # nft.hl:1,15 a minting-only script has no current minting policy under a spending purpose
    ("rej-spending-purpose-pinned-input-is-spent-ref", ctx(OK, [AUTH], purpose=SPEND_P), None, RD, "reject", "reject"),  # nft.hl:1,15 the authority input is the spent ref, still no minting policy
    ("rej-rewarding-purpose", ctx(OK, [AUTH], purpose=REWARD_P), None, RD, "reject", "reject"),  # nft.hl:1,15 a minting-only script has no current minting policy under a rewarding purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
