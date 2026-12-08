# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-016-cardano-foundation-template-editable-nft
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : editable-nft/fullstack/scalus/EditableNftValidator.scala
#   fetched blob sha: 1bc02c7cd3b543ff68eda24bd6d461d41f57a1fc (origin: github; bytes fetched at the pinned commit)
#   source sha256: bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# EditableNftValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: EditableNftValidator.scala:13-18 KIND case class ReferenceNftDatum(tokenId: ByteString, data: ByteString, isSealed: Boolean) (Constr 0 arity 3)
#   redeemer: EditableNftValidator.scala:34-37 KIND enum SpendRedeemer = Spend(userNftInputIndex, refNftOutputIndex) (Constr 0 arity 2) | Burn(userNftInputIndex) (Constr 1 arity 1)
# WIRE-DATUM: Constr(tags=0;arity=3)|none @ EditableNftValidator.scala:13-18
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1;arity=1)|Constr(tags=1;arity=0) @ EditableNftValidator.scala:29-37
#   row 1: EditableNftValidator.scala:13-18
#   row 2: EditableNftValidator.scala:155-157
#   row 3: EditableNftValidator.scala:157
#   row 4: EditableNftValidator.scala:160
#   row 5: EditableNftValidator.scala:138-141
#   row 6: EditableNftValidator.scala:137
#   row 7: EditableNftValidator.scala:144
#   row 8: EditableNftValidator.scala:146
#   row 9: EditableNftValidator.scala:150-152
#   row 10: EditableNftValidator.scala:143
#   row 11: EditableNftValidator.scala:137-141
#   row 12: EditableNftValidator.scala:34-37
#   row 13: EditableNftValidator.scala:168-169
#   row 14: EditableNftValidator.scala:166-167
#   row 15: EditableNftValidator.scala:162-170
#   row 16: EditableNftValidator.scala:166-169
#   row 17: EditableNftValidator.scala:125
#   row 18: EditableNftValidator.scala:136-148
#   row 19: EditableNftValidator.scala:62-100
#   row 20: EditableNftValidator.scala:107-110
#   row 21: EditableNftValidator.scala:107-110
#   row 22: EditableNftValidator.scala:128-130
#   row 23: EditableNftValidator.scala:67
#   row 24: EditableNftValidator.scala:70
#   row 25: EditableNftValidator.scala:80-85
#   row 26: EditableNftValidator.scala:74-76
#   row 27: EditableNftValidator.scala:83-84
#   row 28: EditableNftValidator.scala:92
#   row 29: EditableNftValidator.scala:98
#   row 30: EditableNftValidator.scala:92-98
#   row 31: EditableNftValidator.scala:58-112
#   row 32: EditableNftValidator.scala:107-110
#   row 33: EditableNftValidator.scala:107-110
#!/usr/bin/env python3
"""Battery CU-016 editable NFT (Wave 3a open-world re-expression, PARTIAL).

Oracle: pinned original EditableNftValidator.scala @ cbc86fc5, a
DataParameterizedValidator whose mint (:58-112) and spend (:118-173)
legs share one script hash. The artifact is the spending script: the own
input's script hash is the policy id (:128-130); the datum is required
(:125); redeemer Spend(userIdx, refIdx) needs the user NFT at inputs[userIdx]
(:137-141), a continuation at outputs[refIdx] with the same address, the
ref NFT quantity 1 and an inline ReferenceNftDatum (:143-152) that is
byte-equal when sealed (:155-157) and keeps tokenId otherwise (:158-160);
redeemer Burn needs both tokens burned (:162-170). The seed parameter
(:59) is read only by the mint leg.

Minting-purpose rows run the same ScriptContexts through the mint leg
(redeemer MintRedeemer.Mint = Constr 0 [seedIndex, refOutIndex], Burn =
Constr 1 []): the CASE MINTING arm spends the seed (:67), keeps the ref
output at this script with an inline datum (:70-85), and mints exactly
one ref NFT and one user NFT (:92-98); any other action may only burn
(:107-110). Instance under test: seed = (0x16*32, 0) applied through
the --params sidecar; policy (own script hash) = 0xab*28.
"""
import json as _json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-016-cardano-foundation-template-editable-nft"
TAG = "cu016"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu016.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"SeedTxId": bytes.fromhex("16" * 32).hex(), "SeedIdx": 0}, _f)

POLICY = bytes.fromhex("ab" * 28)
OTHER_POLICY = bytes.fromhex("ac" * 28)
OWNER = bytes.fromhex("0a" * 28)
STRANGER = bytes.fromhex("99" * 28)
TOKEN_ID = b"nft-1"
OTHER_ID = b"nft-2"
REF_LABEL = bytes.fromhex("000643b0")
USER_LABEL = bytes.fromhex("000de140")
REF_NAME = REF_LABEL + TOKEN_ID
USER_NAME = USER_LABEL + TOKEN_ID
SEED_TXID = bytes.fromhex("16" * 32)
OWN_TXID = bytes.fromhex("17" * 32)
USER_TXID = bytes.fromhex("18" * 32)


def script_address(h=POLICY):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def value(entries, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_cs = {}
    for (cs, tn), q in entries.items():
        by_cs.setdefault(cs, []).append((tn, q))
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by_cs[cs])))))
    return C.Map(tuple(pairs))


def datum(token_id=TOKEN_ID, content=b"v1", sealed=False):
    return C.Constr(0, (C.b(token_id), C.b(content), C.Constr(1 if sealed else 0, ())))


def out(address, val, dat=None, kind="inline"):
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (address, val, od, C.nothing()))


def txin(txid, idx, o):
    return C.Constr(0, (C.tx_out_ref(txid, idx), o))


REF_VAL = value({(POLICY, REF_NAME): 1})
USER_VAL = value({(POLICY, USER_NAME): 1})
OWN_IN = txin(OWN_TXID, 0, out(script_address(), REF_VAL, datum()))
USER_IN = txin(USER_TXID, 0, out(C.ledger_address(OWNER), USER_VAL))
PLAIN_IN = txin(USER_TXID, 1, out(C.ledger_address(OWNER), value({})))
SEED_IN = txin(SEED_TXID, 0, out(C.ledger_address(OWNER), value({})))
CONT_OK = out(script_address(), REF_VAL, datum(content=b"v2"))

SPEND = lambda u, r: C.Constr(0, (C.i(u), C.i(r)))
BURN_S = lambda u: C.Constr(1, (C.i(u),))
MINT_R = lambda s, r: C.Constr(0, (C.i(s), C.i(r)))
BURN_M = C.Constr(1, ())
MINTING = C.minting_script_info(POLICY)


def mint_of(*entries):
    by = {}
    for pol, name, q in entries:
        by.setdefault(pol, []).append((name, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for pol, toks in sorted(by.items())))


def sctx(inputs, outputs, redeemer, dat, mint=None, signers=(OWNER,), purpose=None):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                     mint=mint if mint is not None else C.empty_map(),
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(OWN_TXID, 0, dat)
    return C.script_context(info, redeemer, si)


D0 = datum()
DS = datum(sealed=True)
BURN_MINT = mint_of((POLICY, REF_NAME, -1), (POLICY, USER_NAME, -1))

cases = [
    ("unsealed edit: data changes, tokenId kept", sctx([OWN_IN, USER_IN], [CONT_OK], SPEND(1, 0), D0), D0, SPEND(1, 0), "accept", "accept"),  # EditableNftValidator.scala:13-18 ReferenceNftDatum decodes, :137-160 spend checks hold
    ("sealed, continuation identical", sctx([OWN_IN, USER_IN], [out(script_address(), REF_VAL, DS)], SPEND(1, 0), DS), DS, SPEND(1, 0), "accept", "accept"),  # EditableNftValidator.scala:155-157 whole datum equal
    ("sealed, data changed", sctx([OWN_IN, USER_IN], [out(script_address(), REF_VAL, datum(content=b"v2", sealed=True))], SPEND(1, 0), DS), DS, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:157 SealedNftImmutable
    ("unsealed, tokenId changed", sctx([OWN_IN, USER_IN], [out(script_address(), REF_VAL, datum(token_id=OTHER_ID))], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:160 TokenIdImmutable
    ("input at userIdx holds no user NFT", sctx([OWN_IN, PLAIN_IN], [CONT_OK], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:138-141 hasUserToken fails
    ("userIdx out of range", sctx([OWN_IN, USER_IN], [CONT_OK], SPEND(5, 0), D0), D0, SPEND(5, 0), "reject", "reject"),  # EditableNftValidator.scala:137 inputs.at fails
    ("continuation at a pubkey address", sctx([OWN_IN, USER_IN], [out(C.ledger_address(OWNER), REF_VAL, datum(content=b"v2"))], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:144 newOutput.address === scriptAddress
    ("continuation without the ref NFT", sctx([OWN_IN, USER_IN], [out(script_address(), value({}), datum(content=b"v2"))], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:145-146 quantityOf = 0
    ("continuation datum is a hash, not inline", sctx([OWN_IN, USER_IN], [out(script_address(), REF_VAL, datum(content=b"v2"), kind="hash")], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:150-152 ContinuationMustHaveInlineDatum
    ("refIdx out of range", sctx([OWN_IN, USER_IN], [CONT_OK], SPEND(1, 3), D0), D0, SPEND(1, 3), "reject", "reject"),  # EditableNftValidator.scala:143 outputs.at fails
    ("user NFT in the own input itself", sctx([txin(OWN_TXID, 0, out(script_address(), value({(POLICY, REF_NAME): 1, (POLICY, USER_NAME): 1}), datum()))], [CONT_OK], SPEND(0, 0), D0), D0, SPEND(0, 0), "accept", "accept"),  # EditableNftValidator.scala:137-141 any input may hold the user NFT
    ("burn both tokens", sctx([OWN_IN, USER_IN], [], BURN_S(1), D0, mint=BURN_MINT), D0, BURN_S(1), "accept", "accept"),  # EditableNftValidator.scala:34-37 SpendRedeemer.Burn decodes, :162-170 both quantityOf = -1
    ("burn only the reference NFT", sctx([OWN_IN, USER_IN], [], BURN_S(1), D0, mint=mint_of((POLICY, REF_NAME, -1))), D0, BURN_S(1), "reject", "reject"),  # EditableNftValidator.scala:168-169 MustBurnUserNft
    ("burn only the user NFT", sctx([OWN_IN, USER_IN], [], BURN_S(1), D0, mint=mint_of((POLICY, USER_NAME, -1))), D0, BURN_S(1), "reject", "reject"),  # EditableNftValidator.scala:166-167 MustBurnRefNft
    ("burn both plus an unrelated mint", sctx([OWN_IN, USER_IN], [], BURN_S(7), D0, mint=mint_of((POLICY, REF_NAME, -1), (POLICY, USER_NAME, -1), (OTHER_POLICY, b"x", 4))), D0, BURN_S(7), "accept", "accept"),  # EditableNftValidator.scala:162-170 input index unused, other policies unchecked
    ("burn quantity -2 of the ref NFT", sctx([OWN_IN, USER_IN], [], BURN_S(1), D0, mint=mint_of((POLICY, REF_NAME, -2), (POLICY, USER_NAME, -1))), D0, BURN_S(1), "reject", "reject"),  # EditableNftValidator.scala:166-167 quantityOf = -2
    ("spend without datum", sctx([OWN_IN, USER_IN], [CONT_OK], SPEND(1, 0), None), None, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:125 getOrFail(DatumRequired)
    ("signers irrelevant: stranger signs a valid edit", sctx([OWN_IN, USER_IN], [CONT_OK], SPEND(1, 0), D0, signers=(STRANGER,)), D0, SPEND(1, 0), "accept", "accept"),  # EditableNftValidator.scala:136-148 ownership is the user NFT, not a signature
    ("minting purpose: valid Mint (seed, ref output, +1/+1)", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "accept", "accept"),  # EditableNftValidator.scala:62-100 seed spent, ref output at the script with inline datum, +1 ref and +1 user minted
    ("minting purpose: Burn redeemer with a burn only", sctx([OWN_IN], [], BURN_M, None, mint=BURN_MINT, purpose=MINTING), None, BURN_M, "accept", "accept"),  # EditableNftValidator.scala:107-110 no positive mint under the policy
    ("minting purpose: Burn redeemer that mints", sctx([OWN_IN], [], BURN_M, None, mint=mint_of((POLICY, REF_NAME, 1)), purpose=MINTING), None, BURN_M, "reject", "reject"),  # EditableNftValidator.scala:107-110 BurnMustNotMint
    ("own input at a pubkey address", sctx([txin(OWN_TXID, 0, out(C.ledger_address(OWNER), REF_VAL, datum())), USER_IN], [CONT_OK], SPEND(1, 0), D0), D0, SPEND(1, 0), "reject", "reject"),  # EditableNftValidator.scala:128-130 ExpectedScriptCredential
    ("minting purpose: Mint with the seed at the wrong index", sctx([PLAIN_IN, SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:67 the input at the seed index must be the seed
    ("minting purpose: Mint with refOutIndex out of range", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 3), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 3), "reject", "reject"),  # EditableNftValidator.scala:70 outputs.at fails
    ("minting purpose: Mint with the ref output at a pubkey address", sctx([SEED_IN], [out(C.ledger_address(OWNER), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:80-85 ref output must be at the script credential
    ("minting purpose: Mint with a hashed ref datum", sctx([SEED_IN], [out(script_address(), REF_VAL, datum(), kind="hash")], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:74-76 ref output must have inline datum
    ("minting purpose: Mint with no ref NFT in the ref output", sctx([SEED_IN], [out(script_address(), value({}), datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:83-84 ref output must hold the ref NFT
    ("minting purpose: Mint with two ref NFTs minted", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 2), (POLICY, USER_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:92 exactly one ref NFT
    ("minting purpose: Mint with no user NFT minted", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1)), purpose=MINTING), None, MINT_R(0, 0), "reject", "reject"),  # EditableNftValidator.scala:98 exactly one user NFT
    ("minting purpose: Mint with an extra own-policy token", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1), (POLICY, b"extra", 5)), purpose=MINTING), None, MINT_R(0, 0), "accept", "accept"),  # EditableNftValidator.scala:92-98 the Mint branch has no nothing-else check
    ("minting purpose: Mint with a foreign policy mint", sctx([SEED_IN], [out(script_address(), REF_VAL, datum())], MINT_R(0, 0), None, mint=mint_of((POLICY, REF_NAME, 1), (POLICY, USER_NAME, 1), (OTHER_POLICY, b"x", 4)), purpose=MINTING), None, MINT_R(0, 0), "accept", "accept"),  # EditableNftValidator.scala:58-112 other policies unchecked
    ("minting purpose: Burn with a zero quantity", sctx([OWN_IN], [], BURN_M, None, mint=mint_of((POLICY, REF_NAME, 0)), purpose=MINTING), None, BURN_M, "accept", "accept"),  # EditableNftValidator.scala:107-110 non-positive quantities burn
    ("minting purpose: Burn with a foreign positive only", sctx([OWN_IN], [], BURN_M, None, mint=mint_of((OTHER_POLICY, b"x", 4)), purpose=MINTING), None, BURN_M, "accept", "accept"),  # EditableNftValidator.scala:107-110 other policies unchecked
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
