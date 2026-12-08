# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-052-cip-113-programmable-tokens-core):
#   unit: CU-052-cip-113-programmable-tokens-core
#   original: cardano-foundation/cip113-programmable-tokens @ 9db7e0629a1509cc9d41d069f0ef0ed251601173 : validators/issuance_mint.ak
#   fetched blob sha: 7d3297e80bc0375355d5dc7a1de0354501316bc2 (origin: github)
#   source sha256: eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the four validator parameters (issuance_mint.ak:20-37) are
# `:- param` values bound from the sidecar (CU-052-cip-113-programmable-tokens-core.params.json,
# sha256 bound by the checker) in declaration order: programmable_logic_base = Script(ab*28),
# registry_node_cs = c1*28, minting_logic_cred = Script(ee*28), params_policy = c2*28.
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): one minting entry clause;
# the withdrawal proof, the registry-node check (strict NFT, inline RegistryNode cast),
# no_escape custody over every output, and the delegate decision (coordination UTxO by
# strict NFT, transfer and third_party redeemers read with tx_redeemer_lookup/3 under the
# Withdraw(Credential) purpose); source traps are rendered as gates that leave no
# succeeding clause.
# WIRE SHAPE (verified row-by-row against the fetched original issuance_mint.ak):
# ENCODER (original type definitions fixing tag/arity/field order): MintingRegistryProof RefInput{index} = Constr 0 [I], OutputIndex{index} = Constr 1 [I] (types.ak:115-118; the redeemer cast and `when redeemer is` at issuance_mint.ak:39,87-126)
#   minting purpose: Mint(own_policy) = Constr 0 [B policy] (issuance_mint.ak:39); no datum
#   delegate redeemers are read from tx.redeemers keyed Withdraw(Credential) = Constr 2 [Credential]
#     (issuance_mint.ak:296,319): TransferRedeemer = Constr 0 [I params_idx, List<RegistryProof>]
#     (types.ak:27-31), RegistryProof TokenExists = Constr 0 [I], TokenDoesNotExist = Constr 1 [I]
#     (types.ak:10-15), ThirdPartyRedeemer = Constr 0 [I, I registry_node_idx, I] (types.ak:53-60);
#     the coordination datum is a Constr whose fields 2 and 3 are Credentials (params.ak:131-143);
#     RegistryNode = Constr 0 [key, next, 4 Credentials, global_state_cs] (registry_node.ak:51-80)
# WIRE-DATUM: none @ issuance_mint.ak:39
# WIRE-REDEEMER: Constr(tags=0..1;arity=1) @ issuance_mint.ak:87-126 | Constr(tags=2;arity=1) @ issuance_mint.ak:87-126 | Constr(tags=1;arity=0) @ issuance_mint.ak:88 | int @ issuance_mint.ak:39
#   (row X01 negative control: tag 2; row X02: bare integer; row X03: OutputIndex without its index field)
#   row 1: issuance_mint.ak:87-105, issuance_mint.ak:128-135 (OutputIndex: node at 0, PLB output holds the mint, withdrawal present: both ACCEPT)
#   row 2: issuance_mint.ak:45-51, issuance_mint.ak:133 (OutputIndex: no withdrawal at all: both REJECT)
#   row 3: issuance_mint.ak:48-50 (OutputIndex: withdrawal keyed by another credential: both REJECT)
#   row 4: issuance_mint.ak:49 (OutputIndex: minting-logic key credential (Constr 0) not the Script parameter: both REJECT)
#   row 5: issuance_mint.ak:45-51 (OutputIndex: several withdrawals, the logic credential second: both ACCEPT)
#   row 6: issuance_mint.ak:101-102 (OutputIndex: index beyond the outputs: both REJECT)
#   row 7: issuance_mint.ak:101-102 (OutputIndex: negative index: both REJECT)
#   row 8: issuance_mint.ak:103, issuance_mint.ak:194 (OutputIndex: index names the PLB output, not the node: both REJECT)
#   row 9: issuance_mint.ak:194 (OutputIndex: node NFT asset name is another policy id: both REJECT)
#   row 10: issuance_mint.ak:194 (OutputIndex: node NFT under another registry policy: both REJECT)
#   row 11: issuance_mint.ak:194 (OutputIndex: node NFT quantity 2: both REJECT)
#   row 12: issuance_mint.ak:194 (OutputIndex: node holds a second token under the registry policy: both REJECT)
#   row 13: issuance_mint.ak:194 (OutputIndex: node holds a token of another policy as well: both REJECT)
#   row 14: issuance_mint.ak:196-197 (OutputIndex: node datum key is another policy id: both REJECT)
#   row 15: issuance_mint.ak:195 (OutputIndex: node has no datum: both REJECT)
#   row 16: issuance_mint.ak:195 (OutputIndex: node datum by hash: both REJECT)
#   row 17: issuance_mint.ak:196 (OutputIndex: node datum is not a RegistryNode (bad credential tag): both REJECT)
#   row 18: issuance_mint.ak:196 (OutputIndex: node datum with only six fields: both REJECT)
#   row 19: issuance_mint.ak:196-197 (OutputIndex: node datum key is an integer: both REJECT)
#   row 20: issuance_mint.ak:162-175 (OutputIndex: burn only, no output holds the policy: both ACCEPT)
#   row 21: issuance_mint.ak:172 (OutputIndex: minted tokens at a key address: both REJECT)
#   row 22: issuance_mint.ak:162-174 (OutputIndex: escape on a later output after a clean PLB output: both REJECT)
#   row 23: issuance_mint.ak:162-164 (OutputIndex: identical escaping outputs are both counted: both REJECT)
#   row 24: issuance_mint.ak:166 (OutputIndex: PLB output without a stake credential: both REJECT)
#   row 25: issuance_mint.ak:166 (OutputIndex: PLB output with a pointer stake credential: both REJECT)
#   row 26: issuance_mint.ak:170, assets.ak:231-235 (OutputIndex: PLB output with a datum hash: both REJECT)
#   row 27: issuance_mint.ak:170, assets.ak:231-235 (OutputIndex: PLB output with an inline datum: both ACCEPT)
#   row 28: issuance_mint.ak:170, assets.ak:235 (OutputIndex: PLB output with a reference script: both REJECT)
#   row 29: issuance_mint.ak:165, issuance_mint.ak:172 (OutputIndex: key-credential address with the PLB hash is not the PLB: both REJECT)
#   row 30: issuance_mint.ak:171-173 (OutputIndex: key-address output with a pointer stake and no policy tokens: both ACCEPT)
#   row 31: issuance_mint.ak:171-173 (OutputIndex: key-address output with a datum hash and reference script, no policy tokens: both ACCEPT)
#   row 32: issuance_mint.ak:166 (OutputIndex: PLB output with a Script stake credential: both ACCEPT)
#   row 33: issuance_mint.ak:165-170 (OutputIndex: two PLB outputs, the second without a stake credential: both REJECT)
#   row 34: issuance_mint.ak:88-105 (OutputIndex: delegate redeemers do not relax the output path: both REJECT)
#   row 35: issuance_mint.ak:196 (OutputIndex: node datum next field is an integer: both REJECT)
#   row 36: issuance_mint.ak:196 (OutputIndex: node datum unfracking credential has a bytes tag: both REJECT)
#   row 37: issuance_mint.ak:196 (OutputIndex: node datum global_state_cs is an integer: both REJECT)
#   row 38: issuance_mint.ak:107-124, issuance_mint.ak:229-240 (RefInput: node at ref 0, no coordination UTxO, clean custody: both ACCEPT)
#   row 39: issuance_mint.ak:123, issuance_mint.ak:172 (RefInput: no coordination UTxO, minted tokens at a key address: both REJECT)
#   row 40: issuance_mint.ak:45-51, issuance_mint.ak:133 (RefInput: no withdrawal: both REJECT)
#   row 41: issuance_mint.ak:109-110 (RefInput: index beyond the reference inputs: both REJECT)
#   row 42: issuance_mint.ak:109-112 (RefInput: node reference input at index 1: both ACCEPT)
#   row 43: issuance_mint.ak:110-112, issuance_mint.ak:194 (RefInput: index 0 names a plain reference input, node at 1: both REJECT)
#   row 44: issuance_mint.ak:194 (RefInput: node NFT name is another policy id: both REJECT)
#   row 45: issuance_mint.ak:196-197 (RefInput: node datum key is another policy id: both REJECT)
#   row 46: issuance_mint.ak:195 (RefInput: node reference input has a datum hash: both REJECT)
#   row 47: issuance_mint.ak:109-110 (RefInput: negative index: both REJECT)
#   row 48: issuance_mint.ak:247-253, issuance_mint.ak:343-350 (delegate (a): Withdraw(transfer) with TokenExists(0) covers an escaping mint: both ACCEPT)
#   row 49: issuance_mint.ak:343-350, issuance_mint.ak:123 (delegate (a): proofs name another node index, escaping mint: both REJECT)
#   row 50: issuance_mint.ak:343-350, issuance_mint.ak:123 (delegate (a): proofs name another node index, clean custody: both ACCEPT)
#   row 51: issuance_mint.ak:348-349 (delegate (a): TokenDoesNotExist(0) is not TokenExists(0), escaping mint: both REJECT)
#   row 52: issuance_mint.ak:349 (delegate (a): TokenExists(0) among several proofs, escaping mint: both ACCEPT)
#   row 53: issuance_mint.ak:349 (delegate (a): empty proofs, escaping mint: both REJECT)
#   row 54: issuance_mint.ak:349, issuance_mint.ak:123 (delegate (a): empty proofs, clean custody: both ACCEPT)
#   row 55: issuance_mint.ak:228-264 (delegate (a): the transfer validator is not invoked, escaping mint: both REJECT)
#   row 56: issuance_mint.ak:319-322 (delegate (a): the redeemer sits under a key-credential Withdraw purpose: both REJECT)
#   row 57: issuance_mint.ak:319-326 (delegate (a): the redeemer sits under another credential: both REJECT)
#   row 58: issuance_mint.ak:326 (delegate (a): the redeemer sits under a Spend purpose, not Withdraw: both REJECT)
#   row 59: issuance_mint.ak:317-326 (delegate (a): another entry first, then the covering Withdraw entry: both ACCEPT)
#   row 60: issuance_mint.ak:321 (delegate (a): malformed proof (Constr 2) in the transfer redeemer, clean custody: both REJECT)
#   row 61: issuance_mint.ak:321 (delegate (a): malformed proof after a matching one, escaping mint: both REJECT)
#   row 62: issuance_mint.ak:321 (delegate (a): transfer redeemer without the proofs field, clean custody: both REJECT)
#   row 63: issuance_mint.ak:321 (delegate (a): proofs field not a list, clean custody: both REJECT)
#   row 64: issuance_mint.ak:321 (delegate (a): proof index not an integer, clean custody: both REJECT)
#   row 65: issuance_mint.ak:321 (delegate (a): transfer redeemer is not a Constr, clean custody: both REJECT)
#   row 66: issuance_mint.ak:321 (delegate (a): params_idx of the transfer redeemer is not an integer, clean custody: both REJECT)
#   row 67: issuance_mint.ak:273-282 (delegate (b): third_party registry_node_idx == index, escaping mint: both ACCEPT)
#   row 68: issuance_mint.ak:280-281 (delegate (b): registry_node_idx names another node, escaping mint: both REJECT)
#   row 69: issuance_mint.ak:281, issuance_mint.ak:123 (delegate (b): registry_node_idx names another node, clean custody: both ACCEPT)
#   row 70: issuance_mint.ak:292-306 (delegate (b): the third_party validator is not invoked, escaping mint: both REJECT)
#   row 71: issuance_mint.ak:247-262 (delegate (b) after (a) misses: transfer proofs elsewhere, third_party covers: both ACCEPT)
#   row 72: issuance_mint.ak:298 (delegate (b): third_party redeemer with two fields, clean custody: both REJECT)
#   row 73: issuance_mint.ak:298 (delegate (b): third_party redeemer with a bytes field, clean custody: both REJECT)
#   row 74: issuance_mint.ak:247-262 (delegate (a) covers: a malformed third_party redeemer is never read: both ACCEPT)
#   row 75: issuance_mint.ak:298 (delegate (a) misses, malformed third_party redeemer, clean custody: both REJECT)
#   row 76: issuance_mint.ak:298 (delegate (b): third_party redeemer is not a Constr, no transfer redeemer, clean custody: both REJECT)
#   row 77: issuance_mint.ak:229-238 (coordination NFT has an extra token (not strict), delegate redeemer present, escaping mint: both REJECT)
#   row 78: issuance_mint.ak:229-238 (coordination NFT quantity 2 (not strict), escaping mint: both REJECT)
#   row 79: issuance_mint.ak:229-238 (coordination NFT under another name (not located), escaping mint: both REJECT)
#   row 80: issuance_mint.ak:229-240, issuance_mint.ak:123 (coordination NFT of another policy (not located), clean custody: both ACCEPT)
#   row 81: issuance_mint.ak:229-238, issuance_mint.ak:343-350 (coordination UTxO at ref 0 and node at ref 1 (index 1), delegate covers: both ACCEPT)
#   row 82: issuance_mint.ak:229-241 (only the FIRST coordination UTxO counts: its delegate has no redeemer, escaping mint: both REJECT)
#   row 83: issuance_mint.ak:229-253 (first coordination UTxO's delegate covers (second ignored): both ACCEPT)
#   row 84: issuance_mint.ak:242 (coordination datum is a datum hash, clean custody: both REJECT)
#   row 85: issuance_mint.ak:242 (coordination has no datum, clean custody: both REJECT)
#   row 86: issuance_mint.ak:242 (coordination datum is an integer (unconstr_fields), clean custody: both REJECT)
#   row 87: issuance_mint.ak:248 (coordination datum with two fields (transfer_cred missing), clean custody: both REJECT)
#   row 88: issuance_mint.ak:247-253 (coordination datum with three fields, (a) covers (field 3 never read): both ACCEPT)
#   row 89: issuance_mint.ak:257-261 (coordination datum with three fields, (a) misses (field 3 missing), clean custody: both REJECT)
#   row 90: issuance_mint.ak:248 (transfer_cred field is an integer, clean custody: both REJECT)
#   row 91: issuance_mint.ak:248 (transfer_cred field has an invalid credential tag, clean custody: both REJECT)
#   row 92: issuance_mint.ak:247-253 (third_party_cred field is invalid but (a) covers (field 3 never read): both ACCEPT)
#   row 93: issuance_mint.ak:257-261 (third_party_cred field is invalid and (a) misses, clean custody: both REJECT)
#   row 94: issuance_mint.ak:88-105 (delegate inspection needs no params ref input at the node's own path (OutputIndex ignores it): both ACCEPT)
#   row 95: issuance_mint.ak:111-112 (delegate covers but the node key is wrong: both REJECT)
#   row 96: issuance_mint.ak:133 (delegate covers but no minting-logic withdrawal: both REJECT)
#   row 97: issuance_mint.ak:87-126 (redeemer tag 2 (neither proof constructor): both REJECT)
#   row 98: issuance_mint.ak:39, issuance_mint.ak:87 (redeemer is a bare integer: both REJECT)
#   row 99: issuance_mint.ak:88, issuance_mint.ak:101 (redeemer OutputIndex without the index field: both REJECT)
#   row 100: issuance_mint.ak:138-140 (spending purpose (else fail): both REJECT)
"""Battery CU-052-cip-113-programmable-tokens-core (FAITHFUL; issuance_mint).

Oracle: the pinned original validators/issuance_mint.ak @ 9db7e062 with its
library files (lib/types.ak, lib/registry_node.ak, lib/assets.ak, lib/utils.ak,
validators/programmable_logic/params.ak) and aiken-lang/stdlib v3.1.0
(assets.has_nft_strict, assets.tokens, dict.is_empty). Every verdict below is
read from the cited original lines, never from what the artifact does.

The four validator parameters (issuance_mint.ak:20-37) are bound from the
sidecar (CU-052-cip-113-programmable-tokens-core.params.json) in declaration
order: programmable_logic_base = Script(ab*28), registry_node_cs = c1*28,
minting_logic_cred = Script(ee*28), params_policy = c2*28.

Trap rows: where the source TRAPS (an `expect` that cannot hold on the way to
the delegate decision), the whole transaction rejects even though the
fallback no_escape would pass; those rows have an escape-free output set so
that a script falling through to no_escape would wrongly accept.

Corners outside the battery: a Constr with more fields than the type has (the
casts of RegistryNode, TransferRedeemer and ThirdPartyRedeemer) is read
strictly by the artifact; the source's Aiken casts are taken as exact too but
no row feeds an over-long Constr.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-052-cip-113-programmable-tokens-core"
TAG = "cu052"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "issuance_mint.ak"

OWNP = "0f" * 28      # own policy id (minting purpose payload)
RNCS = "c1" * 28      # registry_node_cs parameter
PP = "c2" * 28        # params_policy parameter
PLBH = "ab" * 28      # programmable_logic_base (Script) parameter
MLH = "ee" * 28       # minting_logic_cred (Script) parameter
TRH = "31" * 28       # transfer_cred of the coordination datum
TPH = "32" * 28       # third_party_cred of the coordination datum
UNH = "34" * 28
UPH = "35" * 28
NXT = "ff" * 28
PARAMS_TN = "50726f746f636f6c506172616d73"   # "ProtocolParams"

SCR = lambda h: "Constr 1 [B #%s]" % h
KEY = lambda h: "Constr 0 [B #%s]" % h
MINTP = "Constr 0 [B #%s]" % OWNP
WD = "Map [(%s, I 0)]" % SCR(MLH)

NODE_DATUM = ("Constr 0 [B #%s, B #%s, %s, %s, %s, %s, B #]"
              % (OWNP, NXT, SCR(MLH), SCR(TRH), SCR(TPH), KEY("")))
COORD_FIELDS = [("B #%s" % RNCS), SCR(PLBH), SCR(TRH), SCR(TPH), SCR(UNH), SCR(UPH), "I 1000"]
COORD_DATUM = "Constr 0 [%s]" % ", ".join(COORD_FIELDS)

STAKE_INLINE = "Constr 0 [Constr 0 [%s]]" % KEY("99" * 28)
STAKE_PTR = "Constr 0 [Constr 1 [I 1, I 2, I 3]]"
STAKE_NONE = "Constr 1 []"
NOREF = "Constr 1 []"
SOMEREF = "Constr 0 [B #%s]" % ("77" * 28)


def mkout(addr_data, extra=None, datum="Constr 0 []", refscript=NOREF, lov=2000000):
    v = {("", ""): lov}
    v.update(extra or {})
    return "Constr 0 [%s, %s, %s, %s]" % (addr_data, value(v), datum, refscript)


def plb_addr(stake=STAKE_INLINE, script=True):
    return "Constr 0 [%s, %s]" % ((SCR(PLBH) if script else KEY(PLBH)), stake)


def plain_addr(h=BEN, stake=STAKE_NONE):
    return "Constr 0 [%s, %s]" % (KEY(h), stake)


MINTED = {(OWNP, TN): 5}
NODE_OUT = mkout(addr(SH, script=True), {(RNCS, OWNP): 1}, datum="Constr 2 [%s]" % NODE_DATUM)
PLB_OUT = mkout(plb_addr(), MINTED)
ESC_OUT = mkout(plain_addr(), MINTED)
FEEIN = txin(OTHER, 1, mkout(plain_addr(), None, lov=9000000))


def inline(d):
    return "Constr 2 [%s]" % d


def node_out(extra=None, datum=None, addr_=None):
    return mkout(addr_ or addr(SH, script=True),
                 extra if extra is not None else {(RNCS, OWNP): 1},
                 datum=datum if datum is not None else inline(NODE_DATUM))


def ref_in(txid, idx, out):
    return txin(txid, idx, out)


R0, R1, R2 = "81" * 32, "82" * 32, "83" * 32
NODE_REF = ref_in(R0, 0, node_out())


def coord_out(extra=None, datum=None, fields=None):
    d = datum if datum is not None else (inline("Constr 0 [%s]" % ", ".join(fields)) if fields is not None else inline(COORD_DATUM))
    return mkout(addr(SH, script=True), extra if extra is not None else {(PP, PARAMS_TN): 1}, datum=d)


COORD_REF = ref_in(R1, 0, coord_out())

OUT_PROOF = lambda i: "Constr 1 [I %d]" % i
REF_PROOF = lambda i: "Constr 0 [I %d]" % i

WD_KEY = lambda h, script=True: "Constr 2 [%s]" % (SCR(h) if script else KEY(h))
TE = lambda i: "Constr 0 [I %d]" % i          # TokenExists
TNE = lambda i: "Constr 1 [I %d]" % i         # TokenDoesNotExist


def transfer_rd(*proofs):
    return "Constr 0 [I 0, List [%s]]" % ", ".join(proofs)


def tp_rd(idx):
    return "Constr 0 [I 0, I %d, I 0]" % idx


def rds(*pairs):
    return "Map [%s]" % ", ".join("(%s, %s)" % p for p in pairs)


def c(red, outputs, refs=(), wdrl=WD, redeemers="Map []", purpose=MINTP):
    return (ctxv(inputs=[FEEIN], outputs=outputs, redeemer=red, purpose=purpose, ref_inputs=list(refs),
                 wdrl=wdrl, redeemers=redeemers, mint=MINTED), None, red)


# Row construction: (name, orig verdict, art verdict, fed, cite). The artifact
# verdict equals the original's on every row.
rows = []


def row(name, verdict, fed, cite):
    v = verdict.capitalize()
    rows.append((name, v, v, fed, cite))



# ---- exact-value shorthand ------------------------------------------------
OI = lambda i=0: OUT_PROOF(i)
RI = lambda i=0: REF_PROOF(i)
CLEAN = [PLB_OUT]
ESC = [PLB_OUT, ESC_OUT]
A_COVERS = rds((WD_KEY(TRH), transfer_rd(TE(0))))
TP_COVERS = rds((WD_KEY(TPH), tp_rd(0)))

# ---- OutputIndex: node as output, local custody --------------------------------
row("O01 OutputIndex: node at 0, PLB output holds the mint, withdrawal present", "accept",
    c(OI(0), [NODE_OUT, PLB_OUT]), ORIG + ":87-105,128-135")
row("O02 OutputIndex: no withdrawal at all", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT], wdrl="Map []"), ORIG + ":45-51,133")
row("O03 OutputIndex: withdrawal keyed by another credential", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT], wdrl="Map [(%s, I 0)]" % SCR(OTHER[:56])), ORIG + ":48-50")
row("O04 OutputIndex: minting-logic key credential (Constr 0) not the Script parameter", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT], wdrl="Map [(%s, I 0)]" % KEY(MLH)), ORIG + ":49")
row("O05 OutputIndex: several withdrawals, the logic credential second", "accept",
    c(OI(0), [NODE_OUT, PLB_OUT], wdrl="Map [(%s, I 0), (%s, I 0)]" % (KEY("12" * 28), SCR(MLH))), ORIG + ":45-51")
row("O06 OutputIndex: index beyond the outputs", "reject",
    c(OI(5), [NODE_OUT, PLB_OUT]), ORIG + ":101-102")
row("O07 OutputIndex: negative index", "reject",
    c(OI(-1), [NODE_OUT, PLB_OUT]), ORIG + ":101-102")
row("O08 OutputIndex: index names the PLB output, not the node", "reject",
    c(OI(1), [NODE_OUT, PLB_OUT]), ORIG + ":103,194")
row("O09 OutputIndex: node NFT asset name is another policy id", "reject",
    c(OI(0), [node_out({(RNCS, "01" * 28): 1}), PLB_OUT]), ORIG + ":194")
row("O10 OutputIndex: node NFT under another registry policy", "reject",
    c(OI(0), [node_out({("c3" * 28, OWNP): 1}), PLB_OUT]), ORIG + ":194")
row("O11 OutputIndex: node NFT quantity 2", "reject",
    c(OI(0), [node_out({(RNCS, OWNP): 2}), PLB_OUT]), ORIG + ":194")
row("O12 OutputIndex: node holds a second token under the registry policy", "reject",
    c(OI(0), [node_out({(RNCS, OWNP): 1, (RNCS, "05"): 1}), PLB_OUT]), ORIG + ":194")
row("O13 OutputIndex: node holds a token of another policy as well", "reject",
    c(OI(0), [node_out({(RNCS, OWNP): 1, ("c4" * 28, "06"): 1}), PLB_OUT]), ORIG + ":194")
row("O14 OutputIndex: node datum key is another policy id", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace(OWNP, "02" * 28, 1))), PLB_OUT]), ORIG + ":196-197")
row("O15 OutputIndex: node has no datum", "reject",
    c(OI(0), [node_out(datum="Constr 0 []"), PLB_OUT]), ORIG + ":195")
row("O16 OutputIndex: node datum by hash", "reject",
    c(OI(0), [node_out(datum="Constr 1 [B #%s]" % DH), PLB_OUT]), ORIG + ":195")
row("O17 OutputIndex: node datum is not a RegistryNode (bad credential tag)", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace(SCR(TRH), "Constr 2 [B #%s]" % TRH))), PLB_OUT]), ORIG + ":196")
row("O18 OutputIndex: node datum with only six fields", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace(", B #]", "]"))), PLB_OUT]), ORIG + ":196")
row("O19 OutputIndex: node datum key is an integer", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace("B #%s" % OWNP, "I 7", 1))), PLB_OUT]), ORIG + ":196-197")
row("O20 OutputIndex: burn only, no output holds the policy", "accept",
    c(OI(0), [NODE_OUT]), ORIG + ":162-175")
row("O21 OutputIndex: minted tokens at a key address", "reject",
    c(OI(0), [NODE_OUT, ESC_OUT]), ORIG + ":172")
row("O22 OutputIndex: escape on a later output after a clean PLB output", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT, ESC_OUT]), ORIG + ":162-174")
row("O23 OutputIndex: identical escaping outputs are both counted", "reject",
    c(OI(0), [NODE_OUT, ESC_OUT, ESC_OUT]), ORIG + ":162-164")
row("O24 OutputIndex: PLB output without a stake credential", "reject",
    c(OI(0), [NODE_OUT, mkout(plb_addr(STAKE_NONE), MINTED)]), ORIG + ":166")
row("O25 OutputIndex: PLB output with a pointer stake credential", "reject",
    c(OI(0), [NODE_OUT, mkout(plb_addr(STAKE_PTR), MINTED)]), ORIG + ":166")
row("O26 OutputIndex: PLB output with a datum hash", "reject",
    c(OI(0), [NODE_OUT, mkout(plb_addr(), MINTED, datum="Constr 1 [B #%s]" % DH)]), ORIG + ":170, assets.ak:231-235")
row("O27 OutputIndex: PLB output with an inline datum", "accept",
    c(OI(0), [NODE_OUT, mkout(plb_addr(), MINTED, datum=inline("Constr 0 []"))]), ORIG + ":170, assets.ak:231-235")
row("O28 OutputIndex: PLB output with a reference script", "reject",
    c(OI(0), [NODE_OUT, mkout(plb_addr(), MINTED, refscript=SOMEREF)]), ORIG + ":170, assets.ak:235")
row("O29 OutputIndex: key-credential address with the PLB hash is not the PLB", "reject",
    c(OI(0), [NODE_OUT, mkout(plb_addr(script=False), MINTED)]), ORIG + ":165,172")
row("O30 OutputIndex: key-address output with a pointer stake and no policy tokens", "accept",
    c(OI(0), [NODE_OUT, PLB_OUT, mkout(plain_addr(stake=STAKE_PTR), {("c5" * 28, "07"): 3})]), ORIG + ":171-173")
row("O31 OutputIndex: key-address output with a datum hash and reference script, no policy tokens", "accept",
    c(OI(0), [NODE_OUT, PLB_OUT, mkout(plain_addr(), None, datum="Constr 1 [B #%s]" % DH, refscript=SOMEREF)]), ORIG + ":171-173")
row("O32 OutputIndex: PLB output with a Script stake credential", "accept",
    c(OI(0), [NODE_OUT, mkout(plb_addr("Constr 0 [Constr 0 [%s]]" % SCR("98" * 28)), MINTED)]), ORIG + ":166")
row("O33 OutputIndex: two PLB outputs, the second without a stake credential", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT, mkout(plb_addr(STAKE_NONE), MINTED)]), ORIG + ":165-170")
row("O34 OutputIndex: delegate redeemers do not relax the output path", "reject",
    c(OI(0), [NODE_OUT, ESC_OUT], refs=[COORD_REF], redeemers=A_COVERS), ORIG + ":88-105")
row("O35 OutputIndex: node datum next field is an integer", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace("B #%s" % NXT, "I 7", 1))), PLB_OUT]), ORIG + ":196")
row("O36 OutputIndex: node datum unfracking credential has a bytes tag", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace(KEY(""), "Constr 0 [I 7]"))), PLB_OUT]), ORIG + ":196")
row("O37 OutputIndex: node datum global_state_cs is an integer", "reject",
    c(OI(0), [node_out(datum=inline(NODE_DATUM.replace(", B #]", ", I 0]"))), PLB_OUT]), ORIG + ":196")

# ---- RefInput: node as reference input ------------------------------------------------
row("F01 RefInput: node at ref 0, no coordination UTxO, clean custody", "accept",
    c(RI(0), CLEAN, refs=[NODE_REF]), ORIG + ":107-124,229-240")
row("F02 RefInput: no coordination UTxO, minted tokens at a key address", "reject",
    c(RI(0), ESC, refs=[NODE_REF]), ORIG + ":123,172")
row("F03 RefInput: no withdrawal", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF], wdrl="Map []"), ORIG + ":45-51,133")
row("F04 RefInput: index beyond the reference inputs", "reject",
    c(RI(3), CLEAN, refs=[NODE_REF]), ORIG + ":109-110")
row("F05 RefInput: node reference input at index 1", "accept",
    c(RI(1), CLEAN, refs=[ref_in(R2, 0, mkout(plain_addr())), NODE_REF]), ORIG + ":109-112")
row("F06 RefInput: index 0 names a plain reference input, node at 1", "reject",
    c(RI(0), CLEAN, refs=[ref_in(R2, 0, mkout(plain_addr())), NODE_REF]), ORIG + ":110-112,194")
row("F07 RefInput: node NFT name is another policy id", "reject",
    c(RI(0), CLEAN, refs=[ref_in(R0, 0, node_out({(RNCS, "01" * 28): 1}))]), ORIG + ":194")
row("F08 RefInput: node datum key is another policy id", "reject",
    c(RI(0), CLEAN, refs=[ref_in(R0, 0, node_out(datum=inline(NODE_DATUM.replace(OWNP, "02" * 28, 1))))]), ORIG + ":196-197")
row("F09 RefInput: node reference input has a datum hash", "reject",
    c(RI(0), CLEAN, refs=[ref_in(R0, 0, node_out(datum="Constr 1 [B #%s]" % DH))]), ORIG + ":195")
row("F10 RefInput: negative index", "reject",
    c(RI(-1), CLEAN, refs=[NODE_REF]), ORIG + ":109-110")

# ---- RefInput: delegate (a) the transfer validator ------------------------------------
BOTH = [NODE_REF, COORD_REF]
row("D01 delegate (a): Withdraw(transfer) with TokenExists(0) covers an escaping mint", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=A_COVERS), ORIG + ":247-253,343-350")
row("D02 delegate (a): proofs name another node index, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(1))))), ORIG + ":343-350,123")
row("D03 delegate (a): proofs name another node index, clean custody", "accept",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(1))))), ORIG + ":343-350,123")
row("D04 delegate (a): TokenDoesNotExist(0) is not TokenExists(0), escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TNE(0))))), ORIG + ":348-349")
row("D05 delegate (a): TokenExists(0) among several proofs, escaping mint", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TNE(3), TE(2), TE(0))))), ORIG + ":349")
row("D06 delegate (a): empty proofs, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd()))), ORIG + ":349")
row("D07 delegate (a): empty proofs, clean custody", "accept",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd()))), ORIG + ":349,123")
row("D08 delegate (a): the transfer validator is not invoked, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH), ORIG + ":228-264")
row("D09 delegate (a): the redeemer sits under a key-credential Withdraw purpose", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH, script=False), transfer_rd(TE(0))))), ORIG + ":319-322")
row("D10 delegate (a): the redeemer sits under another credential", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY("36" * 28), transfer_rd(TE(0))))), ORIG + ":319-326")
row("D11 delegate (a): the redeemer sits under a Spend purpose, not Withdraw", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds(("Constr 1 [Constr 0 [B #%s, I 0]]" % ("84" * 32), transfer_rd(TE(0))))), ORIG + ":326")
row("D12 delegate (a): another entry first, then the covering Withdraw entry", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=rds(("Constr 0 [B #%s]" % OWNP, "I 0"), (WD_KEY(TRH), transfer_rd(TE(0))))), ORIG + ":317-326")
row("D13 delegate (a): malformed proof (Constr 2) in the transfer redeemer, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd("Constr 2 [I 0]")))), ORIG + ":321")
row("D14 delegate (a): malformed proof after a matching one, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(0), "Constr 2 [I 0]")))), ORIG + ":321")
row("D15 delegate (a): transfer redeemer without the proofs field, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), "Constr 0 [I 0]"))), ORIG + ":321")
row("D16 delegate (a): proofs field not a list, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), "Constr 0 [I 0, I 5]"))), ORIG + ":321")
row("D17 delegate (a): proof index not an integer, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), "Constr 0 [I 0, List [Constr 0 [B #aa]]]"))), ORIG + ":321")
row("D18 delegate (a): transfer redeemer is not a Constr, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), "I 5"))), ORIG + ":321")
row("D19 delegate (a): params_idx of the transfer redeemer is not an integer, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), "Constr 0 [B #aa, List []]"))), ORIG + ":321")

# ---- RefInput: delegate (b) the third_party validator ---------------------------------
row("P01 delegate (b): third_party registry_node_idx == index, escaping mint", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=TP_COVERS), ORIG + ":273-282")
row("P02 delegate (b): registry_node_idx names another node, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TPH), tp_rd(4)))), ORIG + ":280-281")
row("P03 delegate (b): registry_node_idx names another node, clean custody", "accept",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TPH), tp_rd(4)))), ORIG + ":281,123")
row("P04 delegate (b): the third_party validator is not invoked, escaping mint", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY("37" * 28), tp_rd(0)))), ORIG + ":292-306")
row("P05 delegate (b) after (a) misses: transfer proofs elsewhere, third_party covers", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(9))), (WD_KEY(TPH), tp_rd(0)))), ORIG + ":247-262")
row("P06 delegate (b): third_party redeemer with two fields, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TPH), "Constr 0 [I 0, I 0]"))), ORIG + ":298")
row("P07 delegate (b): third_party redeemer with a bytes field, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TPH), "Constr 0 [I 0, I 0, B #aa]"))), ORIG + ":298")
row("P08 delegate (a) covers: a malformed third_party redeemer is never read", "accept",
    c(RI(0), ESC, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(0))), (WD_KEY(TPH), "Constr 0 [I 0]"))), ORIG + ":247-262")
row("P09 delegate (a) misses, malformed third_party redeemer, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TRH), transfer_rd(TE(7))), (WD_KEY(TPH), "Constr 0 [I 0]"))), ORIG + ":298")
row("P10 delegate (b): third_party redeemer is not a Constr, no transfer redeemer, clean custody", "reject",
    c(RI(0), CLEAN, refs=BOTH, redeemers=rds((WD_KEY(TPH), "B #aa"))), ORIG + ":298")

# ---- coordination UTxO location and datum ---------------------------------------------
row("C01 coordination NFT has an extra token (not strict), delegate redeemer present, escaping mint", "reject",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out({(PP, PARAMS_TN): 1, ("c6" * 28, "08"): 1}))], redeemers=A_COVERS), ORIG + ":229-238")
row("C02 coordination NFT quantity 2 (not strict), escaping mint", "reject",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out({(PP, PARAMS_TN): 2}))], redeemers=A_COVERS), ORIG + ":229-238")
row("C03 coordination NFT under another name (not located), escaping mint", "reject",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out({(PP, "50726f746f636f6c506172616d"): 1}))], redeemers=A_COVERS), ORIG + ":229-238")
row("C04 coordination NFT of another policy (not located), clean custody", "accept",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out({("c7" * 28, PARAMS_TN): 1}))], redeemers=A_COVERS), ORIG + ":229-240,123")
row("C05 coordination UTxO at ref 0 and node at ref 1 (index 1), delegate covers", "accept",
    c(RI(1), ESC, refs=[COORD_REF, ref_in(R0, 0, node_out())], redeemers=rds((WD_KEY(TRH), transfer_rd(TE(1))))), ORIG + ":229-238,343-350")
row("C06 only the FIRST coordination UTxO counts: its delegate has no redeemer, escaping mint", "reject",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:2] + [SCR("38" * 28)] + COORD_FIELDS[3:])),
                        ref_in(R2, 0, coord_out())], redeemers=A_COVERS), ORIG + ":229-241")
row("C07 first coordination UTxO's delegate covers (second ignored)", "accept",
    c(RI(0), ESC, refs=[NODE_REF, COORD_REF, ref_in(R2, 0, coord_out(fields=COORD_FIELDS[:2] + [SCR("38" * 28)] + COORD_FIELDS[3:]))],
      redeemers=A_COVERS), ORIG + ":229-253")
row("C08 coordination datum is a datum hash, clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(datum="Constr 1 [B #%s]" % DH))]), ORIG + ":242")
row("C09 coordination has no datum, clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(datum="Constr 0 []"))]), ORIG + ":242")
row("C10 coordination datum is an integer (unconstr_fields), clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(datum=inline("I 5")))]), ORIG + ":242")
row("C11 coordination datum with two fields (transfer_cred missing), clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:2]))]), ORIG + ":248")
row("C12 coordination datum with three fields, (a) covers (field 3 never read)", "accept",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:3]))], redeemers=A_COVERS), ORIG + ":247-253")
row("C13 coordination datum with three fields, (a) misses (field 3 missing), clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:3]))]), ORIG + ":257-261")
row("C14 transfer_cred field is an integer, clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:2] + ["I 5"] + COORD_FIELDS[3:]))]), ORIG + ":248")
row("C15 transfer_cred field has an invalid credential tag, clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:2] + ["Constr 2 [B #%s]" % TRH] + COORD_FIELDS[3:]))]), ORIG + ":248")
row("C16 third_party_cred field is invalid but (a) covers (field 3 never read)", "accept",
    c(RI(0), ESC, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:3] + ["I 5"] + COORD_FIELDS[4:]))], redeemers=A_COVERS), ORIG + ":247-253")
row("C17 third_party_cred field is invalid and (a) misses, clean custody", "reject",
    c(RI(0), CLEAN, refs=[NODE_REF, ref_in(R1, 0, coord_out(fields=COORD_FIELDS[:3] + ["I 5"] + COORD_FIELDS[4:]))]), ORIG + ":257-261")
row("C18 delegate inspection needs no params ref input at the node's own path (OutputIndex ignores it)", "accept",
    c(OI(0), [NODE_OUT, PLB_OUT], refs=[ref_in(R1, 0, coord_out(datum=inline("I 5")))]), ORIG + ":88-105")

# ---- node check on the delegated path, redeemer and purpose shape ----------------------
row("N01 delegate covers but the node key is wrong", "reject",
    c(RI(0), ESC, refs=[ref_in(R0, 0, node_out(datum=inline(NODE_DATUM.replace(OWNP, "02" * 28, 1)))), COORD_REF], redeemers=A_COVERS), ORIG + ":111-112")
row("N02 delegate covers but no minting-logic withdrawal", "reject",
    c(RI(0), ESC, refs=BOTH, redeemers=A_COVERS, wdrl="Map []"), ORIG + ":133")
row("X01 redeemer tag 2 (neither proof constructor)", "reject",
    c("Constr 2 [I 0]", [NODE_OUT, PLB_OUT]), ORIG + ":87-126")
row("X02 redeemer is a bare integer", "reject",
    c("I 0", [NODE_OUT, PLB_OUT]), ORIG + ":39,87")
row("X03 redeemer OutputIndex without the index field", "reject",
    c("Constr 1 []", [NODE_OUT, PLB_OUT]), ORIG + ":88,101")
row("X04 spending purpose (else fail)", "reject",
    c(OI(0), [NODE_OUT, PLB_OUT], purpose=spend(OWN, 0, None)), ORIG + ":138-140")

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
