"""Plutus V3 ScriptContext batteries for the Top-30 Batch-1+2+3 shootout.

Five upstream contracts (see manifest.json), one language-neutral battery
each. Every CABOL-family compiler is measured on the *same* wire contexts
through pinned pluc, so a verdict mismatch is a defect in a translation,
never a difference in test data. Data shapes follow the ledger's V3
encoding (Constr tags, Maybe/Interval/Value/Address layout) through
scripts/cost/contexts.py, exactly as comparison/v3-bench/vectors.py does.

Two vector groups per workload:

* ``vectors()`` -- business-logic scenarios. These must give the expected
  verdict at BOTH ``-O3`` (checked) and ``-O3 --unchecked`` in every
  language (the headline parity claim of the suite).
* ``structural_vectors()`` -- envelope probes (wrong ScriptInfo purpose).
  These assert only in checked mode; the unchecked verdict is recorded
  in results.json for information, because ``--unchecked`` deliberately
  elides purpose/envelope guard classes. They never gate the exit code.

Wire ABIs (identical across all five family languages)
-------------------------------------------------------
escrow3 (Top-30 #3, HarmonicLabs/pebble two-party-escrow, spending)
  Baked: buyer = 0xaa*28, seller = 0xbb*28, script = 0x31*28,
         price = 75_000_000, deadline = 1_800_000 ms.
  Datum    Constr 0 [Constr state [], I depositTime]
           state tag 0 = Deposited, 1 = Accepted, 2 = Refunded
  Redeemer raw I: 0 = Deposit, 1 = Accept, 2 = Refund.
  Deposit: buyer signed; validity upper bound finite; outputs to the
           escrow script credential sum to exactly price.
  Accept : seller signed; state is Deposited; outputs to the seller
           key sum to exactly price; no output pays the script.
  Refund : buyer signed; state is Deposited; validity lower bound
           finite and strictly past depositTime + deadline; outputs
           to the buyer key sum to exactly price; none to the script.

propose20 (Top-30 #20, cardano-ambassador-tool propose_intent, minting;
  ApproveProposal arm only -- see manifest.json for the narrowing)
  Baked: intent script = 0x44*28, proposal policy = 0x55*28,
         intent token name = "INTENT1" (49 4e 54 45 4e 54 31),
         own policy is the ScriptInfo minting policy (0x66*28 used here).
  Redeemer Constr 0 [] (ApproveProposal)
         | Constr 1 [..] (ProposeProject, out of scope: rejects)
         | Constr 2 []   (RejectProposal, out of scope: rejects)
  ApproveProposal: exactly one input at the intent script address
           carries the intent token under the own policy; the own
           policy burns exactly that token (-1, its only entry) and
           the proposal policy mints exactly it (+1, its only entry).

oracle22 (Top-30 #22, MeshJS/mesh locked-value oracle, spending;
  MintPlutusNFT arm only -- see manifest.json)
  Baked: oracle NFT policy = 0x33*28, empty token name.
  Datum    Constr 0 [count:int, lovelacePrice:int, feeAddress:Address]
  Redeemer Constr 0 [] (MintPlutusNFT) | Constr 1 [] (StopOracle)
  MintPlutusNFT: the own input carries the NFT; exactly one input at
           this script carries it; exactly one output at this script
           carries it, holding lovelace > 0, its inline datum equal
           to the input datum with count incremented by one; at
           least lovelacePrice lovelace is paid to the fee address.
  StopOracle rejects (the upstream arm is commented out).

campaign19 (Top-30 #19, Dyma campaign_policy, minting; Delegate arm
  only -- see manifest.json)
  Baked: state token name = "sKEY1" (73 4b 45 59 31; prefix 's' ++ key),
         shard token name = "hKEY1" (68 4b 45 59 31; prefix 'h' ++ key),
         own policy is the ScriptInfo minting policy (0x77*28 used here).
  Redeemer Constr 0 [] (Delegate) | Constr 1 [] (Create, out of scope)
  Delegate: every mint entry under the own policy is the state token
           burned (-qty < 0) or the shard token (any qty), and some
           input holds at least 1 state token under the own policy.
           Foreign-policy entries are ignored; an empty own mint
           vacuously accepts (upstream ``list.all`` semantics).

identity12 (Top-30 #12, cardano-dev-skills DecentralizedIdentity,
  minting; CreateIdentity arm only -- see manifest.json)
  Baked: policy = 0x69*28 (also the identity output script credential),
         seed TxOutRef = (0xaa*32, 7), identity token name = "iID001".
  Datum (on the identity output) Constr 0 [ownerPkh:bytes28]
  Redeemer Constr 0 [seedIndex:int, outIndex:int] (CreateIdentity;
           the indices are decoded but selection is existential --
           see manifest.json) | Constr 1 [..] (other arms reject)
  CreateIdentity: some spent input is exactly the seed TxOutRef; the
           own policy mints exactly one entry, the identity token
           with quantity 1; exactly one output at the script
           credential (policy) carries that token and an inline
           IdentityDatum (any owner key), holding lovelace > 0 is
           NOT required upstream and not required here.

Batch 3 (permissive, rank null; narrowed arms documented in manifest.json)
-----------------------------------------------------------------------
usdcx_mint (MINTING, CIP-113). Baked pparams policy 0x70*28, token "P".
  Redeemer Constr 0 [] (upstream ignores it; every translation requires
  the unit so the five languages decode one shape).
  First reference input whose value holds "P": its inline datum is
  Constr 0 [logicHash]. A non-inline datum rejects (it does not skip).
  ScriptCredential(logicHash) must occur as a withdrawals key. Amount
  is irrelevant, including 0. A pubkey credential of the same bytes
  does not count.

amm_pool (SPENDING, Swap arm only). Baked t0 = (0xA0*28, "T0"),
  t1 = (0xA1*28, "T1"), fee 997/1000, pool NFT "POOL" under the
  pool script hash. Datum Constr 0 [r0, r1, lp]. Redeemer
  Constr 0 [dir, amountIn, minOut] with dir 1 = t0 in and dir 0 = t1
  in (int, not the upstream boolean). Deposit/Redeem/Close reject.
  out = floor(reserveOut * amountIn * 997 / (reserveIn * 1000 + dx)).
  One continuing output, lp unchanged, output qty equals the new
  reserves, pool NFT quantity 1, product does not fall. Input
  reserves are not re-checked.

vault_v3 (SPENDING). Datum Constr 0 [owner, recovery, status
  Constr 0 Idle | Constr 1 Pending, amount, wait, deadline].
  Redeemer Constr 0 Deposit | 1 Initiate | 2 Finalize | 3 Cancel.
  Exactly one input at the script. Deposit keeps status and the
  keys/wait/deadline and increases lovelace. Initiate (idle, owner
  signs) sets pending and deadline = closed finite upper + wait,
  output lovelace >= input and equal to the new amount.
  Finalize (pending, validity starts strictly after deadline) pays
  the owner at least amount and nothing back to the script.
  Cancel (pending, recovery signs) continues Idle with the same
  owner, recovery, amount and wait, and output lovelace = amount.
  The deadline may change on cancel. ADA-only and stake-part
  equality are not re-checked. Vectors use closed Finite bounds.

pricebet (SPENDING, Scalus). Baked oracle script 0xB1*28, beacon
  "ORACLE" under that policy. Datum Constr 0 [owner, player
  Constr 0 [pkh] | Constr 1 [], deadline, rateNum, rateDen].
  Redeemer Constr 0 [] Join | Constr 1 [refIndex] Win | Constr 2 []
  Timeout. Oracle inline datum is flattened to Constr 0 [num, den, ts].
  Join: empty player, one continuation at the script hash (stake
  part not checked) with 2x lovelace, new player signs, owner /
  deadline / rate unchanged. Win: player signs, not entirely after
  the deadline, reference input at refIndex is the oracle script
  with beacon qty 1, validity entirely after the oracle timestamp,
  and oracle rate beats the bet rate by cross-multiplication.
  Timeout: owner signs, entirely after the deadline.

midgard_sig (SPENDING, narrowed step-02). Datum Constr 0
  [badTxId, witsHash, prover, step]. Continue Constr 0 [vkey, sig,
  preimage]: lengths 32/64, preimage = vkey||sig, blake2b-256
  matches, verifyEd25519Signature is false, step 0, exactly one
  continuation with step 1 and the same tx id, hash and prover.
  Cancel Constr 1 []: prover signs, step 0, no output at the script.
  External finalize/cancel helpers are not in the cached file.
  Keys and signatures come from PyNaCl at import.
"""

from __future__ import annotations

import hashlib
import sys
from dataclasses import dataclass
from pathlib import Path

from nacl.signing import SigningKey

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))

from cost import contexts as C  # noqa: E402

I, B, Constr, List, Map = C.i, C.b, C.Constr, C.List, C.Map


# ---------------------------------------------------------------- constants
BUYER = bytes([0xAA]) * 28
SELLER = bytes([0xBB]) * 28
ESCROW_SCRIPT = bytes([0x31]) * 28
PRICE = 75_000_000
ESCROW_DEADLINE = 1_800_000
DEPOSIT_TIME = 10_000_000

OWN_POLICY = bytes([0x66]) * 28        # propose20 minting policy
INTENT_SCRIPT = bytes([0x44]) * 28
PROPOSAL_POLICY = bytes([0x55]) * 28
INTENT_NAME = bytes.fromhex("494e54454e5431")

ORACLE_POLICY = bytes([0x33]) * 28
ORACLE_SCRIPT = b"H" * 28
FEE_KEY = bytes([0xEE]) * 28
FEE_SCRIPT = bytes([0x53]) * 28
ORACLE_PRICE = 1_000_000

CAMPAIGN_POLICY = bytes([0x77]) * 28
STATE_NAME = b"sKEY1"
SHARD_NAME = b"hKEY1"
STATE_NAME_OTHER = b"sKEY2"

IDENTITY_POLICY = bytes([0x69]) * 28
IDENTITY_NAME = b"iID001"
SEED_TXID = bytes([0xAA]) * 32
SEED_INDEX = 7
IDENTITY_OWNER = bytes([0x4F]) * 28

RANDOM = b"R" * 28
OTHER_POLICY = b"Q" * 28
TXID = b"t" * 32


# ------------------------------------------------------------------ shapes
def addr_pkh(pkh: bytes) -> Constr:
    return Constr(0, (Constr(0, (B(pkh),)), C.nothing()))


def addr_script(h: bytes) -> Constr:
    return Constr(0, (Constr(1, (B(h),)), C.nothing()))


def value(lovelace: int, assets=()) -> Map:
    """Canonical output Value. An absent ADA entry denotes zero lovelace."""
    pairs = [(B(b""), Map(((B(b""), I(lovelace)),)))] if lovelace else []
    by_policy: dict[bytes, list] = {}
    for pol, tok, qty in assets:
        if qty:
            by_policy.setdefault(pol, []).append((tok, qty))
    for pol in sorted(by_policy):
        pairs.append((B(pol), Map(tuple((B(t), I(q)) for t, q in sorted(by_policy[pol])))))
    return Map(tuple(pairs))


def mint_value(*entries) -> Map:
    """entries: (policy, token, qty). Minting maps carry no ADA entry."""
    by_policy: dict[bytes, list] = {}
    for pol, tok, qty in entries:
        by_policy.setdefault(pol, []).append((tok, qty))
    return Map(tuple(
        (B(p), Map(tuple((B(t), I(q)) for t, q in sorted(by_policy[p]))))
        for p in sorted(by_policy)))


def txout(addr, lovelace: int, assets=(), inline=None) -> Constr:
    datum = Constr(2, (inline,)) if inline is not None else Constr(0, ())
    return Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def ref(txid: bytes = TXID, index: int = 0) -> Constr:
    return C.tx_out_ref(txid, index)


def txin(out, r=None) -> Constr:
    return Constr(0, (r if r is not None else ref(0 if False else TXID, 0), out))


def txin_ref(out, r) -> Constr:
    return Constr(0, (r, out))


NEG, POS = Constr(0, ()), Constr(2, ())


def fin(t: int) -> Constr:
    return Constr(1, (I(t),))


def closed(ext) -> Constr:
    return C.bound(ext, True)


def range_(lo, hi) -> Constr:
    return Constr(0, (closed(lo), closed(hi)))


def spending(datum, r=None) -> Constr:
    return Constr(1, (r if r is not None else ref(), C.just(datum)))


def minting(policy: bytes) -> Constr:
    return Constr(0, (B(policy),))


def ctx(*, inputs, outputs=(), rng, sigs=(), redeemer, info, mint=None,
        reference_inputs=(), withdrawals=None) -> Constr:
    tx = C.tx_info(
        inputs=inputs,
        reference_inputs=reference_inputs,
        outputs=outputs,
        validity=rng,
        signatories=list(sigs),
        tx_id=TXID,
        mint=mint,
        withdrawals=withdrawals,
    )
    return C.script_context(tx, redeemer, info)


@dataclass(frozen=True)
class Vector:
    name: str
    accept: bool
    ctx: Constr


# ----------------------------------------------------------------- escrow3
def _escrow_datum(state_tag: int, t: int = DEPOSIT_TIME) -> Constr:
    return Constr(0, (Constr(state_tag, ()), I(t)))


def escrow3_vectors() -> list[Vector]:
    def e(redeemer, sigs, outputs, rng, datum=None):
        d = datum if datum is not None else _escrow_datum(0)
        own = txin(txout(addr_script(ESCROW_SCRIPT), PRICE))
        return ctx(inputs=[own], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=I(redeemer), info=spending(d))

    to_script = [txout(addr_script(ESCROW_SCRIPT), PRICE)]
    to_script_split = [txout(addr_script(ESCROW_SCRIPT), PRICE - 1),
                       txout(addr_script(ESCROW_SCRIPT), 1)]
    to_seller = [txout(addr_pkh(SELLER), PRICE)]
    to_buyer = [txout(addr_pkh(BUYER), PRICE)]
    r_fin_up = range_(NEG, fin(DEPOSIT_TIME + 60_000))
    r_refund_ok = range_(fin(DEPOSIT_TIME + ESCROW_DEADLINE + 1), POS)
    r_refund_at = range_(fin(DEPOSIT_TIME + ESCROW_DEADLINE), POS)

    V = Vector
    return [
        V("E1-deposit-ok", True, e(0, (BUYER,), to_script, r_fin_up)),
        V("E2-deposit-split", True, e(0, (BUYER,), to_script_split, r_fin_up)),
        V("E3-accept-ok", True, e(1, (SELLER,), to_seller, r_fin_up)),
        V("E4-refund-ok", True, e(2, (BUYER,), to_buyer, r_refund_ok)),
        V("R1-deposit-unsigned", False, e(0, (), to_script, r_fin_up)),
        V("R2-deposit-underpaid", False,
          e(0, (BUYER,), [txout(addr_script(ESCROW_SCRIPT), PRICE - 1)], r_fin_up)),
        V("R3-deposit-posinf-upper", False,
          e(0, (BUYER,), to_script, range_(NEG, POS))),
        V("R4-accept-wrong-signer", False, e(1, (BUYER,), to_seller, r_fin_up)),
        V("R5-accept-state-not-deposited", False,
          e(1, (SELLER,), to_seller, r_fin_up, datum=_escrow_datum(1))),
        V("R6-accept-pays-buyer", False, e(1, (SELLER,), to_buyer, r_fin_up)),
        V("R7-accept-leaves-script-output", False,
          e(1, (SELLER,), to_seller + to_script, r_fin_up)),
        V("R8-refund-at-deadline", False, e(2, (BUYER,), to_buyer, r_refund_at)),
        V("R9-refund-neginf-lower", False,
          e(2, (BUYER,), to_buyer, range_(NEG, POS))),
        V("R10-bad-redeemer", False, e(3, (BUYER,), to_script, r_fin_up)),
        V("R11-refund-underpaid", False,
          e(2, (BUYER,), [txout(addr_pkh(BUYER), PRICE - 1)], r_refund_ok)),
    ]


def escrow3_structural() -> list[Vector]:
    d = _escrow_datum(0)
    own = txin(txout(addr_script(ESCROW_SCRIPT), PRICE))
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[own],
                       outputs=[txout(addr_script(ESCROW_SCRIPT), PRICE)],
                       rng=range_(NEG, fin(DEPOSIT_TIME + 60_000)),
                       sigs=(BUYER,), redeemer=I(0), info=minting(OWN_POLICY)))]


# ---------------------------------------------------------------- propose20
def propose20_vectors() -> list[Vector]:
    intent_in = txin(txout(addr_script(INTENT_SCRIPT), 2_000_000,
                           [(OWN_POLICY, INTENT_NAME, 1)]))
    other_in = txin(txout(addr_pkh(RANDOM), 2_000_000))

    def p(redeemer, mint_entries, inputs=None):
        return ctx(inputs=[intent_in] if inputs is None else inputs,
                   rng=range_(fin(0), POS), redeemer=redeemer,
                   info=minting(OWN_POLICY), mint=mint_value(*mint_entries))

    approve = Constr(0, ())
    ok_mint = [(OWN_POLICY, INTENT_NAME, -1), (PROPOSAL_POLICY, INTENT_NAME, 1)]

    V = Vector
    return [
        V("P1-approve-ok", True, p(approve, ok_mint)),
        V("P1b-approve-with-extra-input", True,
          p(approve, ok_mint, inputs=[intent_in, other_in])),
        V("R1-propose-project-out-of-scope", False,
          p(Constr(1, (I(1), B(RANDOM), B(RANDOM), I(0))), ok_mint)),
        V("R2-reject-proposal-out-of-scope", False, p(Constr(2, ()), ok_mint)),
        V("R3-own-mints-not-burns", False,
          p(approve, [(OWN_POLICY, INTENT_NAME, 1), (PROPOSAL_POLICY, INTENT_NAME, 1)])),
        V("R4-own-burn-wrong-token", False,
          p(approve, [(OWN_POLICY, b"OTHER", -1), (PROPOSAL_POLICY, INTENT_NAME, 1)])),
        V("R5-proposal-wrong-token", False,
          p(approve, [(OWN_POLICY, INTENT_NAME, -1), (PROPOSAL_POLICY, b"OTHER", 1)])),
        V("R6-proposal-mints-nothing", False,
          p(approve, [(OWN_POLICY, INTENT_NAME, -1)])),
        V("R7-extra-token-proposal-policy", False,
          p(approve, ok_mint + [(PROPOSAL_POLICY, b"EXTRA", 1)])),
        V("R8-extra-token-own-policy", False,
          p(approve, ok_mint + [(OWN_POLICY, b"EXTRA", -1)])),
        V("R9-no-intent-input", False, p(approve, ok_mint, inputs=[other_in])),
        V("R10-two-intent-inputs", False,
          p(approve, ok_mint, inputs=[intent_in, intent_in])),
        V("R11-intent-at-wrong-script", False,
          p(approve, ok_mint,
            inputs=[txin(txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                               [(OWN_POLICY, INTENT_NAME, 1)]))])),
    ]


def propose20_structural() -> list[Vector]:
    intent_in = txin(txout(addr_script(INTENT_SCRIPT), 2_000_000,
                           [(OWN_POLICY, INTENT_NAME, 1)]))
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[intent_in], rng=range_(fin(0), POS),
                       redeemer=Constr(0, ()),
                       info=spending(Constr(0, ())),
                       mint=mint_value((OWN_POLICY, INTENT_NAME, -1),
                                       (PROPOSAL_POLICY, INTENT_NAME, 1))))]


# ----------------------------------------------------------------- oracle22
def _oracle_datum(count: int, fee_addr) -> Constr:
    return Constr(0, (I(count), I(ORACLE_PRICE), fee_addr))


def oracle22_vectors() -> list[Vector]:
    fee_addr = addr_pkh(FEE_KEY)
    datum = _oracle_datum(0, fee_addr)
    own_r = ref(TXID, 0)
    own_in = txin(txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                        [(ORACLE_POLICY, b"", 1)]), own_r)
    cont = txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                 [(ORACLE_POLICY, b"", 1)], inline=_oracle_datum(1, fee_addr))
    fee_ok = txout(addr_pkh(FEE_KEY), ORACLE_PRICE)
    mint_nft, stop = Constr(0, ()), Constr(1, ())

    def o(redeemer, outputs, inputs=None, d=None, r=None):
        dd = datum if d is None else d
        return ctx(inputs=[own_in] if inputs is None else inputs,
                   outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=redeemer,
                   info=spending(dd, r if r is not None else own_r))

    def cont_with(count, lovelace=2_000_000, assets=((ORACLE_POLICY, b"", 1),)):
        return txout(addr_script(ORACLE_SCRIPT), lovelace, list(assets),
                     inline=_oracle_datum(count, fee_addr))

    V = Vector
    return [
        V("O1-mint-ok", True, o(mint_nft, [cont, fee_ok])),
        V("O2-mint-fee-overpaid", True,
          o(mint_nft, [cont, txout(addr_pkh(FEE_KEY), ORACLE_PRICE + 5)])),
        V("O3-mint-fee-to-script-cred", True,
          o(mint_nft, [txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                             [(ORACLE_POLICY, b"", 1)],
                             inline=_oracle_datum(1, addr_script(FEE_SCRIPT))),
                       txout(addr_script(FEE_SCRIPT), ORACLE_PRICE)],
            d=_oracle_datum(0, addr_script(FEE_SCRIPT)))),
        V("R1-stop-oracle", False, o(stop, [cont, fee_ok])),
        V("R2-count-not-incremented", False, o(mint_nft, [cont_with(0), fee_ok])),
        V("R3-count-plus-two", False, o(mint_nft, [cont_with(1 + 1), fee_ok])),
        V("R4-fee-underpaid", False,
          o(mint_nft, [cont, txout(addr_pkh(FEE_KEY), ORACLE_PRICE - 1)])),
        V("R5-fee-to-wrong-person", False,
          o(mint_nft, [cont, txout(addr_pkh(RANDOM), ORACLE_PRICE)])),
        V("R6-two-continuing-outputs", False,
          o(mint_nft, [cont, cont, fee_ok])),
        V("R7-no-continuing-output", False, o(mint_nft, [fee_ok])),
        V("R8-own-input-without-nft", False,
          o(mint_nft, [cont, fee_ok],
            inputs=[txin(txout(addr_script(ORACLE_SCRIPT), 2_000_000), own_r)])),
        V("R9-continuing-zero-lovelace", False,
          o(mint_nft, [cont_with(1, lovelace=0), fee_ok])),
        V("R10-wrong-price-in-next-datum", False,
          o(mint_nft, [txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                             [(ORACLE_POLICY, b"", 1)],
                             inline=Constr(0, (I(1), I(ORACLE_PRICE + 1), fee_addr))),
                       fee_ok])),
    ]


def oracle22_structural() -> list[Vector]:
    own_in = txin(txout(addr_script(ORACLE_SCRIPT), 2_000_000,
                        [(ORACLE_POLICY, b"", 1)]))
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[own_in], rng=range_(fin(0), POS),
                       redeemer=Constr(0, ()),
                       info=minting(ORACLE_POLICY)))]


# --------------------------------------------------------------- campaign19
def campaign19_vectors() -> list[Vector]:
    state_in = txin(txout(addr_script(b"C" * 28), 2_000_000,
                          [(CAMPAIGN_POLICY, STATE_NAME, 1)]))
    other_state_in = txin(txout(addr_script(b"C" * 28), 2_000_000,
                                [(CAMPAIGN_POLICY, STATE_NAME_OTHER, 1)]))
    plain_in = txin(txout(addr_pkh(RANDOM), 2_000_000))

    def c(redeemer, mint_entries, inputs=None):
        return ctx(inputs=[state_in] if inputs is None else inputs,
                   rng=range_(fin(0), POS), redeemer=redeemer,
                   info=minting(CAMPAIGN_POLICY), mint=mint_value(*mint_entries))

    delegate, create = Constr(0, ()), Constr(1, ())

    V = Vector
    return [
        V("C1-burn-state-ok", True,
          c(delegate, [(CAMPAIGN_POLICY, STATE_NAME, -1)])),
        V("C2-mint-shard-ok", True,
          c(delegate, [(CAMPAIGN_POLICY, SHARD_NAME, 5)])),
        V("C3-burn-state-and-mint-shard", True,
          c(delegate, [(CAMPAIGN_POLICY, STATE_NAME, -1),
                       (CAMPAIGN_POLICY, SHARD_NAME, 5)])),
        V("C4-foreign-policy-only-vacuous", True,
          c(delegate, [(OTHER_POLICY, b"zz", 7)], inputs=[plain_in])),
        V("R1-state-minted-positive", False,
          c(delegate, [(CAMPAIGN_POLICY, STATE_NAME, 1)])),
        V("R2-state-burn-no-state-input", False,
          c(delegate, [(CAMPAIGN_POLICY, STATE_NAME, -1)], inputs=[plain_in])),
        V("R3-shard-no-state-input", False,
          c(delegate, [(CAMPAIGN_POLICY, SHARD_NAME, 5)], inputs=[plain_in])),
        V("R4-wrong-prefix-token", False,
          c(delegate, [(CAMPAIGN_POLICY, b"xKEY1", -1)])),
        V("R5-state-input-wrong-key", False,
          c(delegate, [(CAMPAIGN_POLICY, STATE_NAME, -1)],
            inputs=[other_state_in])),
        V("R6-create-out-of-scope", False,
          c(create, [(CAMPAIGN_POLICY, STATE_NAME, -1)])),
        V("R7-shard-burn-no-state-input", False,
          c(delegate, [(CAMPAIGN_POLICY, SHARD_NAME, -2)], inputs=[plain_in])),
        V("R8-extra-foreign-plus-bad-own", False,
          c(delegate, [(OTHER_POLICY, b"zz", 1),
                       (CAMPAIGN_POLICY, STATE_NAME, 1)])),
    ]


def campaign19_structural() -> list[Vector]:
    state_in = txin(txout(addr_script(b"C" * 28), 2_000_000,
                          [(CAMPAIGN_POLICY, STATE_NAME, 1)]))
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[state_in], rng=range_(fin(0), POS),
                       redeemer=Constr(0, ()),
                       info=spending(Constr(0, ())),
                       mint=mint_value((CAMPAIGN_POLICY, STATE_NAME, -1))))]


# --------------------------------------------------------------- identity12
SEED_REF = C.tx_out_ref(SEED_TXID, SEED_INDEX)


def identity12_vectors() -> list[Vector]:
    seed_in = txin_ref(txout(addr_pkh(RANDOM), 2_000_000), SEED_REF)
    plain_in = txin(txout(addr_pkh(RANDOM), 2_000_000))
    id_datum = Constr(0, (B(IDENTITY_OWNER),))
    id_out = txout(addr_script(IDENTITY_POLICY), 2_000_000,
                   [(IDENTITY_POLICY, IDENTITY_NAME, 1)], inline=id_datum)

    def i12(redeemer, mint_entries, inputs=None, outputs=None, policy=None):
        return ctx(inputs=[seed_in] if inputs is None else inputs,
                   outputs=[id_out] if outputs is None else outputs,
                   rng=range_(fin(0), POS), redeemer=redeemer,
                   info=minting(IDENTITY_POLICY if policy is None else policy),
                   mint=mint_value(*mint_entries))

    create = Constr(0, (I(0), I(0)))
    ok_mint = [(IDENTITY_POLICY, IDENTITY_NAME, 1)]
    id_out_pk = txout(addr_pkh(RANDOM), 2_000_000,
                      [(IDENTITY_POLICY, IDENTITY_NAME, 1)], inline=id_datum)
    id_out_notoken = txout(addr_script(IDENTITY_POLICY), 2_000_000,
                           inline=id_datum)
    id_out_nodatum = txout(addr_script(IDENTITY_POLICY), 2_000_000,
                           [(IDENTITY_POLICY, IDENTITY_NAME, 1)])
    id_out_baddatum = txout(addr_script(IDENTITY_POLICY), 2_000_000,
                            [(IDENTITY_POLICY, IDENTITY_NAME, 1)],
                            inline=Constr(0, (I(5),)))

    V = Vector
    return [
        V("I1-create-ok", True, i12(create, ok_mint)),
        V("I2-create-with-foreign-mint-and-pkh-output", True,
          i12(create, ok_mint + [(OTHER_POLICY, b"zz", 3)],
              outputs=[id_out, txout(addr_pkh(RANDOM), 1_000_000)])),
        V("R1-no-seed-input", False,
          i12(create, ok_mint, inputs=[plain_in])),
        V("R2-wrong-minting-policy", False,
          i12(create, [(b"\x99" * 28, IDENTITY_NAME, 1)],
              policy=b"\x99" * 28)),
        V("R3-mint-quantity-two", False,
          i12(create, [(IDENTITY_POLICY, IDENTITY_NAME, 2)])),
        V("R4-burn-instead-of-mint", False,
          i12(create, [(IDENTITY_POLICY, IDENTITY_NAME, -1)])),
        V("R5-wrong-token-name", False,
          i12(create, [(IDENTITY_POLICY, b"iOTHER", 1)])),
        V("R6-extra-token-own-policy", False,
          i12(create, ok_mint + [(IDENTITY_POLICY, b"EXTRA", 1)])),
        V("R7-identity-output-at-pk-address", False,
          i12(create, ok_mint, outputs=[id_out_pk])),
        V("R8-identity-output-missing-token", False,
          i12(create, ok_mint, outputs=[id_out_notoken])),
        V("R9-identity-output-no-inline-datum", False,
          i12(create, ok_mint, outputs=[id_out_nodatum])),
        V("R10-two-identity-outputs", False,
          i12(create, ok_mint, outputs=[id_out, id_out])),
        V("R11-other-redeemer-arm", False,
          i12(Constr(1, (I(0), I(0))), ok_mint)),
        V("R12-identity-output-bad-datum-shape", False,
          i12(create, ok_mint, outputs=[id_out_baddatum])),
    ]


def identity12_structural() -> list[Vector]:
    seed_in = txin_ref(txout(addr_pkh(RANDOM), 2_000_000), SEED_REF)
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[seed_in], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(0), I(0))),
                       info=spending(Constr(0, (B(IDENTITY_OWNER),))),
                       mint=mint_value((IDENTITY_POLICY, IDENTITY_NAME, 1))))]


# --------------------------------------------------------------- Batch 2
# Constants verified with pinned pluc against the Karda originals
# (lane-A generation, /tmp/cabol-v05-laneA/batch2_constants.json).
_H = lambda h: bytes.fromhex(h)  # noqa: E731
HNS_MSG = _H("d07a9dc384e2ee137706359166336cf5e442bcfc2a4f70055e31cd4137afdeac")
HNS_PUB = _H("034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa")
HNS_SIG = _H("a6e5f86f9b436d587397248604d2e40783586958d0f24c0b7cbf93429b5b59212fd7234b8483ba9987cc145939041177b03f34239dc161ff359cf2104f6bdfc6")
HNS_BAD_SIG = _H("a95b4b70200e1f7e7ce77b855ab031bec1af51e4ae7a9f34d3eeaa7e8370c4921726701b607f1e6112a15117a80be9f2d4d1810553ab23855eda57695e242c60")
HNS_OTHER_PUB = _H("02466d7fcae563e5cb09a0d1870bb580344804617879a14949cf22285f1bae3f27")
HNS_OTHER_SIG = _H("294eab891ede3b409dc6ed0534a3e4c5ad85c20249c33a6ebf24f94972b46c681fea774a53ef51bd07dca29e0820eb1b29425882351cedd15e72a15f93494e7f")
HNS_OWNER = _H("a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1")
HNS_NAME = _H("484e53")
HNS_POLICY = _H("21212121212121212121212121212121212121212121212121212121")
SW_PUB = _H("9ac20335eb38768d2052be1dbbc3c8f6178407458e51e6b4ad22f1d91758895b")
SW_OTHER_PUB = _H("5ab4689e400a4a160cf01cd44730845a54768df8547dcdf073d964f109f18c30")
SPEND_TXID = _H("abababababababababababababababababababababababababababababababab")
SPEND_SIG = _H("dea090ea17a48ce233a1a4e1ec2c78e28f61162cfc1de37b0a364048e2127ee7f03e88592a33df6147728d8f57108dfb0ca2f7773309182dd8c39c742a2937bf")
REFUND_SIG = _H("afd888c8b5aec4247b621a0659f645b5b8a235402b4d7419b00f3e93fc53d8259f02bbad553006b46f88a5117687720c40f62afca3fc589a3070cdb1cec54c72")
REFUND_BAD = _H("0ca49804e7dad7ae3cec005338499ee2f4bf4552239077dedf971d5fe1cdf4ac526c07187ff1175c4dc55a506d0b8cad79f304ecdcbc62538f31d10e8619ce5b")
REFUND_DEADLINE = 1700000000000
DIA_PUB = _H("023c72addb4fdf09af94f0c94d7fe92a386a7e70cf8a1d85916386bb2535c7b1b1")
DIA_OTHER_PUB = _H("032c0b7cf95324a07d05398b240174dc0c2be444d96b159aa6c7f7b1e668680991")
DIA_SIG_ADA = _H("8fba4ac9a5f4da3f066d020bc374595063f754d409d5a1597692d6a828e1aafb728d45be90fe3c92696a3cdc4a125c883911da9547cf0257b10565df30db90bb")
DIA_WRONG_SIG = _H("ada07eb7606e370c632326c3cdf10531ca5b443715e37e7b6bb9a6086bc9a3ac4ec3759643fe72bd40a417c311118555311006baaf8f585463838aeadbd1b777")
DIA_SIG_ADA2 = _H("15873d601818019494ca477a3819f0a70d130ea6a925f28db55637a1b1070bd07e04ed9fc13c9dca60a8770bd78c007539bdb314fdd9ee35b3d8f008f17db256")
DIA_INTENT_ADA = _H("06a0c019ddf9465132d4f1496a005eb730ece5ee78d7cf6a48325333f5de25ca")
DIA_INTENT_ADA2 = _H("dc7ba85b4e1578a712f76fd242ca722ac4b12c9ed5f13f75a064587478a73fed")
DIA_PAIR = b"ADA/USD"
DIA_SCRIPT = bytes([0xD1]) * 28
SWAP_SCRIPT = bytes([0x5A]) * 28
ZK_SCRIPT = bytes([0x2A]) * 28
IBC_SCRIPT = bytes([0x1B]) * 28
G1_GEN = _H("97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb")
G1_2PT = _H("a572cbea904d67468808c8eb50a9450c9721db309128012543902d0ac358a62ae28f75bb8f1c7c42c39a8c5529bf0f4e")
G1_8PT = _H("a85ae765588126f5e860d019c0e26235f567a9c0c0b2d8ff30f3e8d436b1082596e5e7462d20f5be3764fd473e57f9cf")
G1_9PT = _H("99cdf3807146e68e041314ca93e1fee0991224ec2a74beb2866816fd0826ce7b6263ee31e953a86d1b72cc2215a57793")
G2_GEN = _H("93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8")
G2_NEG = _H("b3e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8")
DENOM1, DENOM2 = b"transfer/channel-0/uatom", b"transfer/channel-9/uosmo"
VOUCH1 = _H("35bda741df244fac7b2e5640e76e3d469e11a3637e674b09439cb74b")
VOUCH2 = _H("ab6ce5930a48d1d9954a2f75c83be92c8efde8a570e134658adae0a9")
SIB1 = [_H(x) for x in ("0000000000000000000000000000000000000000000000000000000000000000", "356b20f5b1cd75e356a34bc1a3e519a93f88d3c16e2adca3ff40c548a99302aa", "2da0ed6530c1982c1b1371cb7f515f4998017729fe1da117d0d62edf7f53886a", "fa03b586ef12f6e3f4423a3dbc3055f8d5777ba53361ba5cb9b31845162a2467")]
SIB2 = [_H(x) for x in ("ec18eac8d758b1eba52d3c10d39adc6dd9806472cb4ae069635d383d9086a513", "e8bc163c82eee18733288c7d4ac636db3a6deb013ef2d37b68322be20edc45cc", "ad328846aa18b32a335816374511cac1063c704b8c57999e51da9f908290a7a4", "41242b9fae56fad4e6e77dfe33cb18d1c3fc583f988cf25ef9f2d9be0d440bbb")]


def hns_sig_vectors() -> list[Vector]:
    ok_mint = [(HNS_POLICY, HNS_NAME, 1)]
    pay = [txout(addr_pkh(HNS_OWNER), 2_000_000, [(HNS_POLICY, HNS_NAME, 1)])]
    extra = pay + [txout(addr_pkh(bytes([0xEE]) * 28), 1_000_000)]

    def h(pub, sig, mint_entries, outputs):
        return ctx(inputs=[txin(txout(addr_pkh(HNS_OWNER), 2_000_000))],
                   outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=Constr(0, (B(pub), B(sig))),
                   info=minting(HNS_POLICY), mint=mint_value(*mint_entries))

    V = Vector
    return [
        V("H1-ok", True, h(HNS_PUB, HNS_SIG, ok_mint, pay)),
        V("H2-ok-extra-mint-and-output", True, h(HNS_PUB, HNS_SIG, ok_mint + [(b"Q" * 28, b"zz", 3)], extra)),
        V("R1-bad-signature", False, h(HNS_PUB, HNS_BAD_SIG, ok_mint, pay)),
        V("R2-other-key-and-sig", False, h(HNS_OTHER_PUB, HNS_OTHER_SIG, ok_mint, pay)),
        V("R3-mint-two", False, h(HNS_PUB, HNS_SIG, [(HNS_POLICY, HNS_NAME, 2)], [txout(addr_pkh(HNS_OWNER), 2_000_000, [(HNS_POLICY, HNS_NAME, 2)])])),
        V("R4-burn", False, h(HNS_PUB, HNS_SIG, [(HNS_POLICY, HNS_NAME, -1)], pay)),
        V("R5-wrong-token-name", False, h(HNS_PUB, HNS_SIG, [(HNS_POLICY, b"NO", 1)], [txout(addr_pkh(HNS_OWNER), 2_000_000, [(HNS_POLICY, b"NO", 1)])])),
        V("R6-extra-own-token", False, h(HNS_PUB, HNS_SIG, ok_mint + [(HNS_POLICY, b"X", 1)], pay)),
        V("R7-paid-to-wrong-owner", False, h(HNS_PUB, HNS_SIG, ok_mint, [txout(addr_pkh(bytes([0xEE]) * 28), 2_000_000, [(HNS_POLICY, HNS_NAME, 1)])])),
        V("R8-owner-output-missing-token", False, h(HNS_PUB, HNS_SIG, ok_mint, [txout(addr_pkh(HNS_OWNER), 2_000_000)])),
        V("R9-two-owner-outputs", False, h(HNS_PUB, HNS_SIG, ok_mint, pay + [txout(addr_pkh(HNS_OWNER), 1)])),
        V("R10-empty-mint", False, h(HNS_PUB, HNS_SIG, [], pay)),
    ]


def hns_sig_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[txin(txout(addr_pkh(HNS_OWNER), 2_000_000))],
                       outputs=[txout(addr_pkh(HNS_OWNER), 2_000_000, [(HNS_POLICY, HNS_NAME, 1)])],
                       rng=range_(fin(0), POS), redeemer=Constr(0, (B(HNS_PUB), B(HNS_SIG))),
                       info=spending(Constr(0, ())),
                       mint=mint_value((HNS_POLICY, HNS_NAME, 1))))]


def atomic_swap_vectors() -> list[Vector]:
    def s(pk, tag, sig, lo):
        r = ref(SPEND_TXID, 0)
        datum = Constr(0, (B(pk), I(REFUND_DEADLINE)))
        own = txin(txout(addr_script(SWAP_SCRIPT), 2_000_000), r)
        return ctx(inputs=[own], outputs=[txout(addr_pkh(HNS_OWNER), 2_000_000)],
                   rng=range_(lo, POS), redeemer=Constr(tag, (B(sig),)),
                   info=spending(datum, r))

    V = Vector
    return [
        V("S1-spend-ok", True, s(SW_PUB, 0, SPEND_SIG, fin(0))),
        V("S2-refund-ok-after", True, s(SW_PUB, 1, REFUND_SIG, fin(REFUND_DEADLINE + 1))),
        V("S3-refund-ok-at-deadline", True, s(SW_PUB, 1, REFUND_SIG, fin(REFUND_DEADLINE))),
        V("R1-spend-bad-sig", False, s(SW_PUB, 0, REFUND_BAD, fin(0))),
        V("R2-spend-wrong-key", False, s(SW_OTHER_PUB, 0, SPEND_SIG, fin(0))),
        V("R3-spend-with-refund-sig", False, s(SW_PUB, 0, REFUND_SIG, fin(0))),
        V("R4-refund-before-deadline", False, s(SW_PUB, 1, REFUND_SIG, fin(REFUND_DEADLINE - 1))),
        V("R5-refund-neginf", False, s(SW_PUB, 1, REFUND_SIG, NEG)),
        V("R6-refund-bad-sig", False, s(SW_PUB, 1, REFUND_BAD, fin(REFUND_DEADLINE))),
        V("R7-refund-with-spend-sig", False, s(SW_PUB, 1, SPEND_SIG, fin(REFUND_DEADLINE))),
        V("R8-unknown-tag", False, s(SW_PUB, 2, SPEND_SIG, fin(0))),
    ]


def atomic_swap_structural() -> list[Vector]:
    r = ref(SPEND_TXID, 0)
    own = txin(txout(addr_script(SWAP_SCRIPT), 2_000_000), r)
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[own], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (B(SPEND_SIG),)),
                       info=minting(HNS_POLICY)))]


def _dia_datum(price, ts, nonce, ih, signer, locked=2_000_000, pair=DIA_PAIR) -> Constr:
    return Constr(0, (B(pair), I(price), I(ts), I(nonce), B(ih), B(signer), I(locked)))


def _dia_red(price, ts, nonce, expiry, signer, sig, pub) -> Constr:
    return Constr(0, (I(price), I(ts), I(nonce), I(expiry), B(signer), B(sig), B(pub)))


def dia_oracle17_vectors() -> list[Vector]:
    s0, s1, s2 = bytes([0x51]) * 20, bytes([0x52]) * 20, bytes([0x53]) * 20
    d0 = _dia_datum(100, 1000, 1, bytes(32), s0)
    d1 = _dia_datum(110, 2000, 2, DIA_INTENT_ADA, s1)
    red1 = _dia_red(110, 2000, 2, 3000, s1, DIA_SIG_ADA, DIA_PUB)
    d2 = _dia_datum(125, 2500, 3, DIA_INTENT_ADA2, s2)
    red2 = _dia_red(125, 2500, 3, 4000, s2, DIA_SIG_ADA2, DIA_PUB)
    hi1, hi2 = fin(3000 * 1000), fin(4000 * 1000)

    def d(datum, red, out_datum, lovelace, hi):
        r = ref()
        own = txin(txout(addr_script(DIA_SCRIPT), 2_000_000), r)
        cont = txout(addr_script(DIA_SCRIPT), lovelace, inline=out_datum)
        return ctx(inputs=[own], outputs=[cont], rng=range_(fin(0), hi),
                   redeemer=red, info=spending(datum, r))

    V = Vector
    return [
        V("D1-update-ok", True, d(d0, red1, d1, 2_000_000, hi1)),
        V("D2-second-update-ok", True, d(d1, red2, d2, 2_000_000, hi2)),
        V("R1-wrong-signature", False, d(d0, _dia_red(110, 2000, 2, 3000, s1, DIA_WRONG_SIG, DIA_PUB), d1, 2_000_000, hi1)),
        V("R2-other-pubkey", False, d(d0, _dia_red(110, 2000, 2, 3000, s1, DIA_SIG_ADA, DIA_OTHER_PUB), d1, 2_000_000, hi1)),
        V("R3-timestamp-not-advanced", False, d(d0, _dia_red(110, 1000, 2, 3000, s1, DIA_SIG_ADA, DIA_PUB), _dia_datum(110, 1000, 2, DIA_INTENT_ADA, s1), 2_000_000, hi1)),
        V("R4-nonce-not-advanced", False, d(d0, _dia_red(110, 2000, 1, 3000, s1, DIA_SIG_ADA, DIA_PUB), _dia_datum(110, 2000, 1, DIA_INTENT_ADA, s1), 2_000_000, hi1)),
        V("R5-locked-lovelace-changed", False, d(d0, red1, d1, 1_999_999, hi1)),
        V("R6-unbounded-validity", False, d(d0, red1, d1, 2_000_000, POS)),
        V("R7-validity-past-expiry", False, d(d0, red1, d1, 2_000_000, fin(3000 * 1000 + 1))),
        V("R8-pair-changed", False, d(d0, red1, _dia_datum(110, 2000, 2, DIA_INTENT_ADA, s1, pair=b"ADA/EUR"), 2_000_000, hi1)),
        V("R9-negative-price", False, d(d0, _dia_red(-1, 2000, 2, 3000, s1, DIA_SIG_ADA, DIA_PUB), d1, 2_000_000, hi1)),
        V("R10-datum-locked-field", False, d(d0, red1, _dia_datum(110, 2000, 2, DIA_INTENT_ADA, s1, locked=2_000_001), 2_000_000, hi1)),
        V("R11-wrong-intent-hash", False, d(d0, red1, _dia_datum(110, 2000, 2, bytes(32), s1), 2_000_000, hi1)),
        V("R12-wrong-next-signer", False, d(d0, red1, _dia_datum(110, 2000, 2, DIA_INTENT_ADA, s2), 2_000_000, hi1)),
    ]


def dia_oracle17_structural() -> list[Vector]:
    s0, s1 = bytes([0x51]) * 20, bytes([0x52]) * 20
    d0 = _dia_datum(100, 1000, 1, bytes(32), s0)
    r = ref()
    own = txin(txout(addr_script(DIA_SCRIPT), 2_000_000), r)
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[own], rng=range_(fin(0), fin(3000 * 1000)),
                       redeemer=_dia_red(110, 2000, 2, 3000, s1, DIA_SIG_ADA, DIA_PUB),
                       info=minting(HNS_POLICY)))]


def _zk_datum(h, alpha=G1_GEN, beta=G2_GEN, gamma=G2_GEN, delta=G2_NEG, ic0=G1_GEN, ic1=G1_GEN) -> Constr:
    return Constr(0, (I(h), B(alpha), B(beta), B(gamma), B(delta), B(ic0), B(ic1)))


def _zk_ctx(datum, a, b_, c) -> Constr:
    r = ref()
    own = txin(txout(addr_script(ZK_SCRIPT), 2_000_000), r)
    red = Constr(0, (B(a), B(b_), B(c)))
    return ctx(inputs=[own], rng=range_(fin(0), POS), redeemer=red, info=spending(datum, r))


def zk_password_vectors() -> list[Vector]:
    V = Vector
    return [
        V("Z1-verify-ok", True, _zk_ctx(_zk_datum(7), G1_GEN, G2_GEN, G1_8PT)),
        V("Z2-verify-ok-hash8", True, _zk_ctx(_zk_datum(8), G1_GEN, G2_GEN, G1_9PT)),
        V("R1-wrong-proof-c", False, _zk_ctx(_zk_datum(7), G1_GEN, G2_GEN, G1_GEN)),
        V("R2-wrong-hash-zero", False, _zk_ctx(_zk_datum(0), G1_GEN, G2_GEN, G1_8PT)),
        V("R3-hash-mismatch", False, _zk_ctx(_zk_datum(8), G1_GEN, G2_GEN, G1_8PT)),
        V("R4-wrong-alpha", False, _zk_ctx(_zk_datum(7, alpha=G1_2PT), G1_GEN, G2_GEN, G1_8PT)),
        V("R5-wrong-delta", False, _zk_ctx(_zk_datum(7, delta=G2_GEN), G1_GEN, G2_GEN, G1_8PT)),
        V("R6-wrong-ic1", False, _zk_ctx(_zk_datum(7, ic1=G1_2PT), G1_GEN, G2_GEN, G1_8PT)),
        V("R7-proof-c-for-hash8", False, _zk_ctx(_zk_datum(7), G1_GEN, G2_GEN, G1_9PT)),
        V("R8-wrong-proof-b", False, _zk_ctx(_zk_datum(7), G1_GEN, G2_NEG, G1_8PT)),
        V("R9-wrong-proof-c2", False, _zk_ctx(_zk_datum(7), G1_GEN, G2_GEN, G1_2PT)),
        V("R10-wrong-ic0", False, _zk_ctx(_zk_datum(7, ic0=G1_2PT), G1_GEN, G2_GEN, G1_8PT)),
    ]


def zk_password_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(ZK_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (B(G1_GEN), B(G2_GEN), B(G1_8PT))),
                       info=minting(HNS_POLICY)))]


def _ibc_datum(bucket, seen, root, count) -> Constr:
    return Constr(0, (I(bucket), B(seen), B(root), I(count)))


def _ibc_red(voucher, denom, sibs) -> Constr:
    return Constr(0, (B(voucher), B(denom), *(B(s) for s in sibs)))


def ibc_trace25_vectors() -> list[Vector]:
    d1 = _ibc_datum(3, _H("0000"), _H("c2c14c6c6ff9f73c3a1f3870f15ee1efae4ef285d90e7feaa7fc993e06a17b00"), 0)
    n1 = _ibc_datum(3, _H("0008"), _H("bc1b1a2e952b7f83f57b81668b70e38771d4c54dccdbd2fb0e5c9e0aecfe45cc"), 1)
    red1 = _ibc_red(VOUCH1, DENOM1, SIB1)
    d2 = _ibc_datum(10, _H("0800"), _H("37bce2ecb7208367ae0ba131a0c2500a71f4cccc39ba433b036902b1b53d3630"), 3)
    n2 = _ibc_datum(10, _H("0c00"), _H("f6abe1122e3491f4c47735ed4c83224f9a001b7e4aa5abbe632591e69efe3f91"), 4)
    red2 = _ibc_red(VOUCH2, DENOM2, SIB2)

    def c(datum, red, out_datum):
        r = ref()
        own = txin(txout(addr_script(IBC_SCRIPT), 2_000_000), r)
        cont = txout(addr_script(IBC_SCRIPT), 2_000_000, inline=out_datum)
        return ctx(inputs=[own], outputs=[cont], rng=range_(fin(0), POS),
                   redeemer=red, info=spending(datum, r))

    V = Vector
    return [
        V("I1-insert-ok", True, c(d1, red1, n1)),
        V("I2-insert-ok-second", True, c(d2, red2, n2)),
        V("R1-wrong-bucket", False, c(_ibc_datum(0, _H("0000"), _H("c2c14c6c6ff9f73c3a1f3870f15ee1efae4ef285d90e7feaa7fc993e06a17b00"), 0), red1, n1)),
        V("R2-bit-already-set", False, c(_ibc_datum(3, _H("0008"), _H("c2c14c6c6ff9f73c3a1f3870f15ee1efae4ef285d90e7feaa7fc993e06a17b00"), 0), red1, n1)),
        V("R3-empty-denom", False, c(d1, _ibc_red(VOUCH1, b"", SIB1), n1)),
        V("R4-denom-too-long", False, c(d1, _ibc_red(VOUCH1, b"x" * 257, SIB1), n1)),
        V("R5-short-voucher", False, c(d1, _ibc_red(VOUCH1[:27], DENOM1, SIB1), n1)),
        V("R6-voucher-denom-mismatch", False, c(d1, _ibc_red(VOUCH2, DENOM1, SIB1), n1)),
        V("R7-wrong-old-root", False, c(_ibc_datum(3, _H("0000"), bytes(32), 0), red1, n1)),
        V("R8-shard-full", False, c(_ibc_datum(3, _H("0000"), _H("c2c14c6c6ff9f73c3a1f3870f15ee1efae4ef285d90e7feaa7fc993e06a17b00"), 32), red1, _ibc_datum(3, _H("0008"), _H("bc1b1a2e952b7f83f57b81668b70e38771d4c54dccdbd2fb0e5c9e0aecfe45cc"), 33))),
        V("R9-no-update", False, c(d1, red1, d1)),
        V("R10-count-not-incremented", False, c(d1, red1, _ibc_datum(3, _H("0008"), _H("bc1b1a2e952b7f83f57b81668b70e38771d4c54dccdbd2fb0e5c9e0aecfe45cc"), 0))),
    ]


def ibc_trace25_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(IBC_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=_ibc_red(VOUCH1, DENOM1, SIB1),
                       info=minting(HNS_POLICY)))]



def _rep(byte: int, n: int = 28) -> bytes:
    return bytes([byte]) * n


PPARAMS = _rep(0x70)
P_NAME = b"P"
LOGIC = _rep(0x73)
LOGIC_BAD = _rep(0x74)
LOGIC_OTHER = _rep(0x75)
USDCX_POLICY = _rep(0x71)

T0_POL, T1_POL = _rep(0xA0), _rep(0xA1)
T0_NAME, T1_NAME = b"T0", b"T1"
AMM_SCRIPT = _rep(0xA2)
POOL_NAME = b"POOL"
FEE_NUM, FEE_DEN = 997, 1000

V_OWNER, V_RECOVERY = _rep(0x11), _rep(0x22)
V_SCRIPT = _rep(0xC2)
V_AMOUNT, V_WAIT, V_DEADLINE = 5_000_000, 10_000, 50_000

ORACLE_SCRIPT = _rep(0xB1)
BET_SCRIPT = _rep(0xB2)
BET_OWNER, BET_PLAYER = _rep(0x31), _rep(0x32)
BEACON = b"ORACLE"
BET_LOVELACE = 4_000_000
BET_DEADLINE = 1_000_000
BET_NUM, BET_DEN = 2, 1

MID_SCRIPT, MID_PROVER = _rep(0xD2), _rep(0x44)
_SK = SigningKey(bytes(range(32)))
MID_VK = bytes(_SK.verify_key)
BAD_TX = bytes([0xAB]) * 32
_OTHER = bytes([0xCD]) * 32
GOOD_SIG = _SK.sign(BAD_TX).signature
BAD_SIG = _SK.sign(_OTHER).signature
_THIRD = bytes([0xEF]) * 32
THIRD_SIG = _SK.sign(_THIRD).signature
assert len(MID_VK) == 32 and len(GOOD_SIG) == 64 and len(BAD_SIG) == 64
assert GOOD_SIG != BAD_SIG


def _blake(buf: bytes) -> bytes:
    return hashlib.blake2b(buf, digest_size=32).digest()


def _script_cred(h: bytes) -> Constr:
    return Constr(1, (B(h),))


def _pubkey_cred(h: bytes) -> Constr:
    return Constr(0, (B(h),))


def _wdrl(*pairs: tuple[Constr, int]) -> Map:
    ordered = tuple(sorted(pairs, key=lambda kv: (kv[0].tag, kv[0].fields[0].value)))
    return Map(tuple((cred, I(amt)) for cred, amt in ordered))


def _some(pkh: bytes) -> Constr:
    return Constr(0, (B(pkh),))


def _none() -> Constr:
    return Constr(1, ())


def _idle() -> Constr:
    return Constr(0, ())


def _pending() -> Constr:
    return Constr(1, ())


def _amm_quote(r0: int, r1: int, t0_in: bool, amt: int) -> tuple[int, int, int]:
    dx = amt * FEE_NUM
    if t0_in:
        out = (r1 * dx) // (r0 * FEE_DEN + dx)
        return out, r0 + amt, r1 - out
    out = (r0 * dx) // (r1 * FEE_DEN + dx)
    return out, r0 - out, r1 + amt


def _ref_at(i: int, out) -> Constr:
    return txin_ref(out, ref(TXID, 10 + i))


def _pparams_out(logic: bytes | None, name: bytes = P_NAME, qty: int = 1):
    assets = [(PPARAMS, name, qty)] if qty else []
    inline = Constr(0, (B(logic),)) if logic is not None else None
    return txout(addr_script(_rep(0x72)), 2_000_000, assets, inline)


def usdcx_mint_vectors() -> list[Vector]:
    def u(refs, wdrl, redeemer=Constr(0, ())):
        return ctx(inputs=[txin(txout(addr_pkh(RANDOM), 2_000_000))],
                   rng=range_(fin(0), POS), redeemer=redeemer,
                   info=minting(USDCX_POLICY), reference_inputs=list(refs),
                   withdrawals=wdrl)

    good = _wdrl((_script_cred(LOGIC), 1))
    a1 = u([_ref_at(0, _pparams_out(LOGIC))], good)
    a2 = u([_ref_at(0, txout(addr_script(_rep(0x72)), 2_000_000)),
            _ref_at(1, _pparams_out(LOGIC))], good)
    a3 = u([_ref_at(0, _pparams_out(LOGIC))], _wdrl((_script_cred(LOGIC), 0)))
    a4 = u([_ref_at(0, _pparams_out(LOGIC))],
           _wdrl((_script_cred(LOGIC), 1), (_script_cred(LOGIC_OTHER), 5)))
    r1 = u([_ref_at(0, txout(addr_script(_rep(0x72)), 2_000_000))], good)
    r2 = u([_ref_at(0, _pparams_out(None))], good)
    r3 = u([_ref_at(0, _pparams_out(LOGIC_BAD))], good)
    r4 = u([_ref_at(0, _pparams_out(LOGIC))], _wdrl())
    r5 = u([_ref_at(0, _pparams_out(LOGIC))], _wdrl((_pubkey_cred(LOGIC), 1)))
    r6 = u([_ref_at(0, _pparams_out(LOGIC, name=b"Q"))], good)
    r7 = u([_ref_at(0, _pparams_out(LOGIC_BAD)),
            _ref_at(1, _pparams_out(LOGIC))], good)
    r8 = u([_ref_at(0, _pparams_out(LOGIC))], good, Constr(1, ()))
    V = Vector
    return [
        V("A1-logic-withdrawn", True, a1),
        V("A2-second-ref-holds-nft", True, a2),
        V("A3-zero-withdrawal", True, a3),
        V("A4-extra-script-withdrawal", True, a4),
        V("R1-no-nft", False, r1),
        V("R2-nft-without-inline", False, r2),
        V("R3-hash-mismatch", False, r3),
        V("R4-no-withdrawal", False, r4),
        V("R5-pubkey-same-bytes", False, r5),
        V("R6-wrong-token-name", False, r6),
        V("R7-first-holder-wins", False, r7),
        V("R8-redeemer-not-unit", False, r8),
    ]


def usdcx_mint_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[txin(txout(addr_pkh(RANDOM), 2_000_000))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       info=spending(Constr(0, ())),
                       reference_inputs=[_ref_at(0, _pparams_out(LOGIC))],
                       withdrawals=_wdrl((_script_cred(LOGIC), 1))))]


def _amm_datum(r0, r1, lp) -> Constr:
    return Constr(0, (I(r0), I(r1), I(lp)))


def _amm_out(nr0, nr1, lp, nft=1, lovelace=2_000_000, q0=None, q1=None):
    """Datum reserves stay (nr0, nr1, lp). q0/q1 override the token
    quantities so a short reserve can disagree with a correct datum."""
    assets = [
        (T0_POL, T0_NAME, nr0 if q0 is None else q0),
        (T1_POL, T1_NAME, nr1 if q1 is None else q1),
    ]
    if nft:
        assets.append((AMM_SCRIPT, POOL_NAME, nft))
    return txout(addr_script(AMM_SCRIPT), lovelace, assets, _amm_datum(nr0, nr1, lp))


def amm_pool_vectors() -> list[Vector]:
    def a(r0, r1, lp, direction, amt, min_out, outputs):
        own = txin(txout(addr_script(AMM_SCRIPT), 2_000_000))
        red = Constr(0, (I(direction), I(amt), I(min_out)))
        return ctx(inputs=[own], outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=red, info=spending(_amm_datum(r0, r1, lp)))

    o1, n0, n1 = _amm_quote(1000, 1000, True, 100)
    o2, m0, m1 = _amm_quote(1000, 1000, False, 100)
    o5, p0, p1 = _amm_quote(5000, 2000, True, 250)
    assert (o1, n0, n1) == (90, 1100, 910)
    assert (o2, m0, m1) == (90, 910, 1100)
    assert n0 * n1 >= 1000 * 1000 and p0 * p1 >= 5000 * 2000
    V = Vector
    base_out = [_amm_out(n0, n1, 500)]
    return [
        V("A1-swap-t0-in", True, a(1000, 1000, 500, 1, 100, o1, base_out)),
        V("A2-swap-t1-in", True, a(1000, 1000, 500, 0, 100, o2, [_amm_out(m0, m1, 500)])),
        V("A3-min-out-slack", True, a(1000, 1000, 500, 1, 100, 0, base_out)),
        V("A4-extra-output", True, a(1000, 1000, 500, 1, 100, o1,
                                     base_out + [txout(addr_pkh(RANDOM), 1_000_000)])),
        V("A5-other-reserves", True, a(5000, 2000, 500, 1, 250, o5, [_amm_out(p0, p1, 500)])),
        V("R1-slippage", False, a(1000, 1000, 500, 1, 100, o1 + 1, base_out)),
        V("R2-short-reserve", False, a(1000, 1000, 500, 1, 100, o1,
                                       [_amm_out(n0, n1, 500, q1=n1 - 1)])),
        V("R3-missing-nft", False, a(1000, 1000, 500, 1, 100, o1,
                                     [_amm_out(n0, n1, 500, nft=0)])),
        V("R4-zero-amount", False, a(1000, 1000, 500, 1, 0, 0, [_amm_out(1000, 1000, 500)])),
        V("R5-bad-direction", False, a(1000, 1000, 500, 2, 100, 0, base_out)),
        V("R6-no-continuation", False, a(1000, 1000, 500, 1, 100, o1,
                                         [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R7-two-continuations", False, a(1000, 1000, 500, 1, 100, o1, base_out + base_out)),
        V("R8-lp-changed", False, a(1000, 1000, 500, 1, 100, o1, [_amm_out(n0, n1, 501)])),
        V("R9-not-swap", False,
          ctx(inputs=[txin(txout(addr_script(AMM_SCRIPT), 2_000_000))],
              outputs=base_out, rng=range_(fin(0), POS),
              redeemer=Constr(1, ()), info=spending(_amm_datum(1000, 1000, 500)))),
    ]


def amm_pool_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(AMM_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(1), I(100), I(0))),
                       info=minting(AMM_SCRIPT)))]


def _vault_datum(owner, recovery, status, amount, wait, deadline) -> Constr:
    return Constr(0, (B(owner), B(recovery), status, I(amount), I(wait), I(deadline)))


def _vault_out(status, amount, deadline=V_DEADLINE, owner=V_OWNER, recovery=V_RECOVERY,
               lovelace=None):
    ada = amount if lovelace is None else lovelace
    return txout(addr_script(V_SCRIPT), ada, inline=_vault_datum(
        owner, recovery, status, amount, V_WAIT, deadline))


def vault_v3_vectors() -> list[Vector]:
    def v(status, redeemer_tag, outputs, rng, sigs, inputs=None, amount=V_AMOUNT,
          deadline=V_DEADLINE):
        own = txin(txout(addr_script(V_SCRIPT), amount))
        ins = inputs if inputs is not None else [own]
        return ctx(inputs=ins, outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=Constr(redeemer_tag, ()),
                   info=spending(_vault_datum(V_OWNER, V_RECOVERY, status, amount, V_WAIT, deadline)))

    idle_in = range_(fin(0), POS)
    init_rng = range_(fin(0), fin(100_000))
    fin_ok = range_(fin(V_DEADLINE + 1), POS)
    fin_eq = range_(fin(V_DEADLINE), POS)
    V = Vector
    return [
        V("A1-deposit-idle", True, v(_idle(), 0, [_vault_out(_idle(), 6_000_000)], idle_in, ())),
        V("A2-deposit-pending", True, v(_pending(), 0, [_vault_out(_pending(), 6_000_000)], idle_in, ())),
        V("A3-initiate", True, v(_idle(), 1, [_vault_out(_pending(), V_AMOUNT, 110_000)],
                                 init_rng, (V_OWNER,))),
        V("A4-finalize", True, v(_pending(), 2, [txout(addr_pkh(V_OWNER), V_AMOUNT)],
                                 fin_ok, ())),
        V("A5-cancel", True, v(_pending(), 3, [_vault_out(_idle(), V_AMOUNT, deadline=60_000)],
                               idle_in, (V_RECOVERY,))),
        V("R1-deposit-flat", False, v(_idle(), 0, [_vault_out(_idle(), V_AMOUNT)], idle_in, ())),
        V("R2-deposit-owner", False, v(_idle(), 0, [_vault_out(_idle(), 6_000_000, owner=_rep(0x19))],
                                       idle_in, ())),
        V("R3-initiate-pending", False, v(_pending(), 1, [_vault_out(_pending(), V_AMOUNT, 110_000)],
                                          init_rng, (V_OWNER,))),
        V("R4-initiate-unsigned", False, v(_idle(), 1, [_vault_out(_pending(), V_AMOUNT, 110_000)],
                                           init_rng, ())),
        V("R5-initiate-deadline", False, v(_idle(), 1, [_vault_out(_pending(), V_AMOUNT, 110_001)],
                                           init_rng, (V_OWNER,))),
        V("R6-finalize-not-after", False, v(_pending(), 2, [txout(addr_pkh(V_OWNER), V_AMOUNT)],
                                            fin_eq, ())),
        V("R7-finalize-back-to-script", False,
          v(_pending(), 2, [txout(addr_pkh(V_OWNER), V_AMOUNT), _vault_out(_idle(), 1)],
            fin_ok, ())),
        V("R8-cancel-owner", False, v(_pending(), 3, [_vault_out(_idle(), V_AMOUNT)],
                                      idle_in, (V_OWNER,))),
        V("R9-two-vault-inputs", False,
          v(_idle(), 0, [_vault_out(_idle(), 6_000_000)], idle_in, (),
            inputs=[txin_ref(txout(addr_script(V_SCRIPT), V_AMOUNT), ref(TXID, 0)),
                    txin_ref(txout(addr_script(V_SCRIPT), V_AMOUNT), ref(TXID, 1))])),
    ]


def vault_v3_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(V_SCRIPT), V_AMOUNT))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       info=minting(V_SCRIPT)))]


def _bet_datum(player, deadline=BET_DEADLINE, num=BET_NUM, den=BET_DEN, owner=BET_OWNER) -> Constr:
    return Constr(0, (B(owner), player, I(deadline), I(num), I(den)))


def _oracle_out(num, den, ts, beacon=1):
    assets = [(ORACLE_SCRIPT, BEACON, beacon)] if beacon else []
    return txout(addr_script(ORACLE_SCRIPT), 2_000_000, assets,
                 Constr(0, (I(num), I(den), I(ts))))


def pricebet_vectors() -> list[Vector]:
    def p(player, redeemer, outputs=(), rng=None, sigs=(), refs=(), lovelace=BET_LOVELACE,
          deadline=BET_DEADLINE, num=BET_NUM, den=BET_DEN):
        own = txin(txout(addr_script(BET_SCRIPT), lovelace))
        return ctx(inputs=[own], outputs=outputs,
                   rng=rng if rng is not None else range_(fin(0), POS),
                   sigs=sigs, redeemer=redeemer,
                   info=spending(_bet_datum(player, deadline, num, den)),
                   reference_inputs=list(refs))

    joined = _bet_datum(_some(BET_PLAYER))
    cont = txout(addr_script(BET_SCRIPT), BET_LOVELACE * 2,
                 inline=_bet_datum(_some(BET_PLAYER)))
    ora = _oracle_out(3, 1, 400_000)
    win = Constr(1, (I(0),))
    V = Vector
    return [
        V("A1-join", True, p(_none(), Constr(0, ()), [cont], sigs=(BET_PLAYER,))),
        V("A2-win", True, p(_some(BET_PLAYER), win, rng=range_(fin(500_000), POS),
                            sigs=(BET_PLAYER,), refs=[_ref_at(0, ora)])),
        V("A3-timeout", True, p(_some(BET_PLAYER), Constr(2, ()),
                                rng=range_(fin(BET_DEADLINE + 1), POS), sigs=(BET_OWNER,))),
        V("A4-win-at-deadline", True, p(_some(BET_PLAYER), win,
                                        rng=range_(fin(BET_DEADLINE), POS),
                                        sigs=(BET_PLAYER,), refs=[_ref_at(0, ora)])),
        V("R1-already-joined", False, p(_some(BET_PLAYER), Constr(0, ()), [cont],
                                        sigs=(BET_PLAYER,))),
        V("R2-not-double", False, p(_none(), Constr(0, ()),
                                    [txout(addr_script(BET_SCRIPT), BET_LOVELACE * 2 - 1,
                                           inline=_bet_datum(_some(BET_PLAYER)))],
                                    sigs=(BET_PLAYER,))),
        V("R3-player-unsigned", False, p(_none(), Constr(0, ()), [cont], sigs=())),
        V("R4-rate-not-greater", False, p(_some(BET_PLAYER), win,
                                          rng=range_(fin(500_000), POS), sigs=(BET_PLAYER,),
                                          refs=[_ref_at(0, _oracle_out(2, 1, 400_000))])),
        V("R5-after-deadline", False, p(_some(BET_PLAYER), win,
                                        rng=range_(fin(BET_DEADLINE + 1), POS),
                                        sigs=(BET_PLAYER,), refs=[_ref_at(0, ora)])),
        V("R6-oracle-not-after", False, p(_some(BET_PLAYER), win,
                                          rng=range_(fin(400_000), POS), sigs=(BET_PLAYER,),
                                          refs=[_ref_at(0, ora)])),
        V("R7-no-beacon", False, p(_some(BET_PLAYER), win, rng=range_(fin(500_000), POS),
                                   sigs=(BET_PLAYER,),
                                   refs=[_ref_at(0, _oracle_out(3, 1, 400_000, beacon=0))])),
        V("R8-no-player", False, p(_none(), win, rng=range_(fin(500_000), POS),
                                   sigs=(BET_PLAYER,), refs=[_ref_at(0, ora)])),
        V("R9-timeout-early", False, p(_some(BET_PLAYER), Constr(2, ()),
                                       rng=range_(fin(BET_DEADLINE), POS), sigs=(BET_OWNER,))),
        V("R10-timeout-player", False, p(_some(BET_PLAYER), Constr(2, ()),
                                         rng=range_(fin(BET_DEADLINE + 1), POS),
                                         sigs=(BET_PLAYER,))),
    ]


def pricebet_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(BET_SCRIPT), BET_LOVELACE))],
                       rng=range_(fin(0), POS), redeemer=Constr(2, ()),
                       sigs=(BET_OWNER,), info=minting(BET_SCRIPT)))]


def _mid_datum(tx, wh, step) -> Constr:
    return Constr(0, (B(tx), B(wh), B(MID_PROVER), I(step)))


def _mid_cont(tx, wh, step=1):
    return txout(addr_script(MID_SCRIPT), 2_000_000, inline=_mid_datum(tx, wh, step))


def midgard_sig_vectors() -> list[Vector]:
    bad_pre = MID_VK + BAD_SIG
    bad_hash = _blake(bad_pre)
    good_pre = MID_VK + GOOD_SIG
    good_hash = _blake(good_pre)
    third_pre = MID_VK + THIRD_SIG
    third_hash = _blake(third_pre)
    wrong_pre = bytes([0x11]) * 96
    wrong_hash = _blake(wrong_pre)

    def m(datum, redeemer, outputs, sigs=()):
        own = txin(txout(addr_script(MID_SCRIPT), 2_000_000))
        return ctx(inputs=[own], outputs=outputs, rng=range_(fin(0), POS),
                   sigs=sigs, redeemer=redeemer, info=spending(datum))

    def cont(vk, sig, pre):
        return Constr(0, (B(vk), B(sig), B(pre)))

    V = Vector
    return [
        V("A1-forged-signature", True,
          m(_mid_datum(BAD_TX, bad_hash, 0), cont(MID_VK, BAD_SIG, bad_pre),
            [_mid_cont(BAD_TX, bad_hash)])),
        V("A2-cancel", True,
          m(_mid_datum(BAD_TX, bad_hash, 0), Constr(1, ()),
            [txout(addr_pkh(MID_PROVER), 2_000_000)], (MID_PROVER,))),
        V("A3-other-invalid-sig", True,
          m(_mid_datum(BAD_TX, third_hash, 0), cont(MID_VK, THIRD_SIG, third_pre),
            [_mid_cont(BAD_TX, third_hash), txout(addr_pkh(MID_PROVER), 1_000_000)])),
        V("R1-valid-signature", False,
          m(_mid_datum(BAD_TX, good_hash, 0), cont(MID_VK, GOOD_SIG, good_pre),
            [_mid_cont(BAD_TX, good_hash)])),
        V("R2-hash-mismatch", False,
          m(_mid_datum(BAD_TX, good_hash, 0), cont(MID_VK, BAD_SIG, bad_pre),
            [_mid_cont(BAD_TX, good_hash)])),
        V("R3-preimage-mismatch", False,
          m(_mid_datum(BAD_TX, wrong_hash, 0), cont(MID_VK, BAD_SIG, wrong_pre),
            [_mid_cont(BAD_TX, wrong_hash)])),
        V("R4-step-already-advanced", False,
          m(_mid_datum(BAD_TX, bad_hash, 1), cont(MID_VK, BAD_SIG, bad_pre),
            [_mid_cont(BAD_TX, bad_hash, 2)])),
        V("R5-continuation-step", False,
          m(_mid_datum(BAD_TX, bad_hash, 0), cont(MID_VK, BAD_SIG, bad_pre),
            [_mid_cont(BAD_TX, bad_hash, 0)])),
        V("R6-continuation-txid", False,
          m(_mid_datum(BAD_TX, bad_hash, 0), cont(MID_VK, BAD_SIG, bad_pre),
            [_mid_cont(_OTHER, bad_hash)])),
        V("R7-cancel-unsigned", False,
          m(_mid_datum(BAD_TX, bad_hash, 0), Constr(1, ()), [])),
        V("R8-cancel-leaves-script", False,
          m(_mid_datum(BAD_TX, bad_hash, 0), Constr(1, ()),
            [_mid_cont(BAD_TX, bad_hash, 0)], (MID_PROVER,))),
        V("R9-no-continuation", False,
          m(_mid_datum(BAD_TX, bad_hash, 0), cont(MID_VK, BAD_SIG, bad_pre),
            [txout(addr_pkh(MID_PROVER), 2_000_000)])),
    ]


def midgard_sig_structural() -> list[Vector]:
    pre = MID_VK + BAD_SIG
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(MID_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (B(MID_VK), B(BAD_SIG), B(pre))),
                       info=minting(MID_SCRIPT)))]


# ---------------------------------------------------------------- Wave 2A
LEND_BOR, LEND_LEN = _rep(0x51), _rep(0x52)
LEND_SCRIPT = _rep(0xC3)
LEND_COLL, LEND_DEBT, LEND_NUM, LEND_DEN, LEND_DL = 30_000_000, 10_000_000, 150, 100, 1_000_000

ORD_POL, ORD_NAME, ORD_SCRIPT = _rep(0xA3), b"ORD", _rep(0xC4)
ORD_MAKER, ORD_NUM, ORD_DEN, ORD_REM, ORD_EXP = _rep(0x61), 300_000, 1, 100, 1_000_000

AUC_SELLER, AUC_B1, AUC_B2 = _rep(0x81), _rep(0x82), _rep(0x83)
AUC_SCRIPT, AUC_ZERO = _rep(0xC5), bytes(28)
AUC_RESERVE, AUC_DL = 10_000_000, 1_000_000

STR_SEN, STR_REC, STR_SCRIPT = _rep(0x91), _rep(0x92), _rep(0xC6)
STR_RATE, STR_START, STR_CAP = 10, 100_000, 10_000_000

SUB_SUB, SUB_MER, SUB_SCRIPT = _rep(0x93), _rep(0x94), _rep(0xC7)
SUB_AMT, SUB_PER, SUB_DUE, SUB_LOCK = 2_000_000, 1_000_000, 500_000, 10_000_000


def _lend_datum(coll, debt, num=LEND_NUM, den=LEND_DEN, dl=LEND_DL):
    return Constr(0, (B(LEND_BOR), B(LEND_LEN), I(coll), I(debt), I(num), I(den), I(dl)))


def _lend_out(coll, debt, lovelace):
    return txout(addr_script(LEND_SCRIPT), lovelace, inline=_lend_datum(coll, debt))


def lend_liquid_vectors() -> list[Vector]:
    def l(debt, redeemer, outputs, rng, sigs, in_lovelace=LEND_COLL, coll=LEND_COLL):
        own = txin(txout(addr_script(LEND_SCRIPT), in_lovelace))
        return ctx(inputs=[own], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=redeemer, info=spending(_lend_datum(coll, debt)))

    idle = range_(fin(0), POS)
    after = range_(fin(LEND_DL + 1), POS)
    V = Vector
    return [
        V("A1-borrow", True, l(LEND_DEBT, Constr(0, (I(1_000_000),)),
            [txout(addr_pkh(LEND_BOR), 1_000_000), _lend_out(LEND_COLL, 11_000_000, 29_000_000)], idle, (LEND_BOR,))),
        V("A2-repay", True, l(LEND_DEBT, Constr(1, (I(2_000_000),)),
            [txout(addr_pkh(LEND_LEN), 2_000_000), _lend_out(LEND_COLL, 8_000_000, 32_000_000)], idle, (LEND_BOR,))),
        V("A3-liquidate", True, l(25_000_000, Constr(2, ()),
            [txout(addr_pkh(LEND_LEN), 25_000_000)], after, ())),
        V("R1-borrow-breaches-ratio", False, l(LEND_DEBT, Constr(0, (I(11_000_000),)),
            [txout(addr_pkh(LEND_BOR), 11_000_000), _lend_out(LEND_COLL, 21_000_000, 19_000_000)], idle, (LEND_BOR,))),
        V("R2-borrow-unsigned", False, l(LEND_DEBT, Constr(0, (I(1_000_000),)),
            [txout(addr_pkh(LEND_BOR), 1_000_000), _lend_out(LEND_COLL, 11_000_000, 29_000_000)], idle, ())),
        V("R3-borrow-short-credit", False, l(LEND_DEBT, Constr(0, (I(1_000_000),)),
            [txout(addr_pkh(LEND_BOR), 999_999), _lend_out(LEND_COLL, 11_000_000, 29_000_000)], idle, (LEND_BOR,))),
        V("R4-repay-over-debt", False, l(LEND_DEBT, Constr(1, (I(10_000_001),)),
            [txout(addr_pkh(LEND_LEN), 10_000_001), _lend_out(LEND_COLL, -1, 40_000_001)], idle, (LEND_BOR,))),
        V("R5-repay-unsigned", False, l(LEND_DEBT, Constr(1, (I(2_000_000),)),
            [txout(addr_pkh(LEND_LEN), 2_000_000), _lend_out(LEND_COLL, 8_000_000, 32_000_000)], idle, ())),
        V("R6-liquidate-healthy", False, l(LEND_DEBT, Constr(2, ()),
            [txout(addr_pkh(LEND_LEN), 10_000_000)], after, ())),
        V("R7-liquidate-early", False, l(25_000_000, Constr(2, ()),
            [txout(addr_pkh(LEND_LEN), 25_000_000)], range_(fin(LEND_DL), POS), ())),
        V("R8-input-not-collateral", False, l(LEND_DEBT, Constr(0, (I(1_000_000),)),
            [txout(addr_pkh(LEND_BOR), 1_000_000), _lend_out(LEND_COLL, 11_000_000, 29_000_000)], idle, (LEND_BOR,),
            in_lovelace=29_000_000)),
        V("R9-borrow-zero", False, l(LEND_DEBT, Constr(0, (I(0),)),
            [_lend_out(LEND_COLL, LEND_DEBT, LEND_COLL)], idle, (LEND_BOR,))),
    ]


def lend_liquid_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(LEND_SCRIPT), LEND_COLL))],
                       rng=range_(fin(0), POS), redeemer=Constr(2, ()),
                       info=minting(LEND_SCRIPT)))]


def _ord_datum(rem, num=ORD_NUM, den=ORD_DEN, exp=ORD_EXP):
    return Constr(0, (B(ORD_MAKER), I(num), I(den), I(rem), I(exp)))


def _ord_cont(left, tokqty=None):
    q = left if tokqty is None else tokqty
    assets = [(ORD_POL, ORD_NAME, q)] if q else []
    return txout(addr_script(ORD_SCRIPT), 2_000_000, assets, _ord_datum(left))


def _ord_in():
    return txin(txout(addr_script(ORD_SCRIPT), 2_000_000, [(ORD_POL, ORD_NAME, ORD_REM)]))


def order_fill_vectors() -> list[Vector]:
    def o(redeemer, outputs, rng, sigs=(), rem=ORD_REM):
        return ctx(inputs=[_ord_in()], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=redeemer, info=spending(_ord_datum(rem)))

    open_rng = range_(fin(0), fin(ORD_EXP))
    after = range_(fin(ORD_EXP + 1), POS)
    V = Vector
    return [
        V("A1-fill", True, o(Constr(0, (I(10),)),
            [txout(addr_pkh(ORD_MAKER), 3_000_000), _ord_cont(90)], open_rng)),
        V("A2-fill-all", True, o(Constr(0, (I(100),)),
            [txout(addr_pkh(ORD_MAKER), 30_000_000), _ord_cont(0)], open_rng)),
        V("A3-cancel-after-expiry", True, o(Constr(1, ()),
            [txout(addr_pkh(ORD_MAKER), 2_000_000, [(ORD_POL, ORD_NAME, 100)])], after, (ORD_MAKER,))),
        V("R1-fill-over-remaining", False, o(Constr(0, (I(101),)),
            [txout(addr_pkh(ORD_MAKER), 30_300_000), _ord_cont(-1)], open_rng)),
        V("R2-fill-zero", False, o(Constr(0, (I(0),)),
            [_ord_cont(100)], open_rng)),
        V("R3-fill-underpay", False, o(Constr(0, (I(10),)),
            [txout(addr_pkh(ORD_MAKER), 2_999_999), _ord_cont(90)], open_rng)),
        V("R4-fill-after-expiry", False, o(Constr(0, (I(10),)),
            [txout(addr_pkh(ORD_MAKER), 3_000_000), _ord_cont(90)], range_(fin(0), fin(ORD_EXP + 1)))),
        V("R5-fill-infinite-validity", False, o(Constr(0, (I(10),)),
            [txout(addr_pkh(ORD_MAKER), 3_000_000), _ord_cont(90)], range_(fin(0), POS))),
        V("R6-cancel-early", False, o(Constr(1, ()),
            [txout(addr_pkh(ORD_MAKER), 2_000_000, [(ORD_POL, ORD_NAME, 100)])], range_(fin(ORD_EXP), POS), (ORD_MAKER,))),
        V("R7-cancel-unsigned", False, o(Constr(1, ()),
            [txout(addr_pkh(ORD_MAKER), 2_000_000, [(ORD_POL, ORD_NAME, 100)])], after, ())),
        V("R8-cancel-leaves-order", False, o(Constr(1, ()),
            [txout(addr_pkh(ORD_MAKER), 2_000_000, [(ORD_POL, ORD_NAME, 100)]), _ord_cont(100)], after, (ORD_MAKER,))),
        V("R9-continuation-token-wrong", False, o(Constr(0, (I(10),)),
            [txout(addr_pkh(ORD_MAKER), 3_000_000), _ord_cont(90, tokqty=91)], open_rng)),
    ]


def order_fill_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[_ord_in()], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(10),)), info=minting(ORD_SCRIPT)))]


def _auc_datum(high, bidder, locked):
    return Constr(0, (B(AUC_SELLER), I(AUC_RESERVE), I(AUC_DL), I(high), B(bidder), I(locked)))


def _auc_out(high, bidder, locked, lovelace):
    return txout(addr_script(AUC_SCRIPT), lovelace, inline=_auc_datum(high, bidder, locked))


def auction_bid_vectors() -> list[Vector]:
    def a(high, bidder, locked, redeemer, outputs, rng, sigs):
        own = txin(txout(addr_script(AUC_SCRIPT), locked))
        return ctx(inputs=[own], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=redeemer, info=spending(_auc_datum(high, bidder, locked)))

    open_rng = range_(fin(0), fin(AUC_DL))
    after = range_(fin(AUC_DL + 1), POS)
    bid1 = Constr(0, (I(10_000_000), B(AUC_B1)))
    cont1 = _auc_out(10_000_000, AUC_B1, 10_000_000, 10_000_000)
    V = Vector
    return [
        V("A1-first-bid", True, a(0, AUC_ZERO, 2_000_000, bid1, [cont1], open_rng, (AUC_B1,))),
        V("A2-outbid-refunds-first", True, a(10_000_000, AUC_B1, 10_000_000,
            Constr(0, (I(15_000_000), B(AUC_B2))),
            [txout(addr_pkh(AUC_B1), 10_000_000), _auc_out(15_000_000, AUC_B2, 15_000_000, 15_000_000)],
            open_rng, (AUC_B2,))),
        V("A3-settle", True, a(15_000_000, AUC_B2, 15_000_000, Constr(1, ()),
            [txout(addr_pkh(AUC_SELLER), 15_000_000)], after, (AUC_SELLER,))),
        V("A4-cancel-no-bids", True, a(0, AUC_ZERO, 2_000_000, Constr(2, ()),
            [txout(addr_pkh(AUC_SELLER), 2_000_000)], after, (AUC_SELLER,))),
        V("R1-bid-below-reserve", False, a(0, AUC_ZERO, 2_000_000, Constr(0, (I(9_999_999), B(AUC_B1))),
            [_auc_out(9_999_999, AUC_B1, 9_999_999, 9_999_999)], open_rng, (AUC_B1,))),
        V("R2-bid-not-higher", False, a(10_000_000, AUC_B1, 10_000_000, bid1,
            [txout(addr_pkh(AUC_B1), 10_000_000), cont1], open_rng, (AUC_B1,))),
        V("R3-bid-unsigned", False, a(0, AUC_ZERO, 2_000_000, bid1, [cont1], open_rng, ())),
        V("R4-bid-after-deadline", False, a(0, AUC_ZERO, 2_000_000, bid1, [cont1],
            range_(fin(0), fin(AUC_DL + 1)), (AUC_B1,))),
        V("R5-bid-no-refund", False, a(10_000_000, AUC_B1, 10_000_000,
            Constr(0, (I(15_000_000), B(AUC_B2))),
            [_auc_out(15_000_000, AUC_B2, 15_000_000, 15_000_000)], open_rng, (AUC_B2,))),
        V("R6-settle-early", False, a(15_000_000, AUC_B2, 15_000_000, Constr(1, ()),
            [txout(addr_pkh(AUC_SELLER), 15_000_000)], range_(fin(AUC_DL), POS), (AUC_SELLER,))),
        V("R7-settle-below-reserve", False, a(5_000_000, AUC_B1, 5_000_000, Constr(1, ()),
            [txout(addr_pkh(AUC_SELLER), 5_000_000)], after, (AUC_SELLER,))),
        V("R8-settle-unsigned", False, a(15_000_000, AUC_B2, 15_000_000, Constr(1, ()),
            [txout(addr_pkh(AUC_SELLER), 15_000_000)], after, ())),
        V("R9-cancel-with-bids", False, a(10_000_000, AUC_B1, 10_000_000, Constr(2, ()),
            [txout(addr_pkh(AUC_SELLER), 10_000_000)], after, (AUC_SELLER,))),
        V("R10-continuation-lovelace-wrong", False, a(0, AUC_ZERO, 2_000_000, bid1,
            [_auc_out(10_000_000, AUC_B1, 10_000_000, 9_999_999)], open_rng, (AUC_B1,))),
    ]


def auction_bid_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(AUC_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS), redeemer=Constr(1, ()),
                       sigs=(AUC_SELLER,), info=minting(AUC_SCRIPT)))]


def _str_datum(cap, claimed):
    return Constr(0, (B(STR_SEN), B(STR_REC), I(STR_RATE), I(STR_START), I(cap), I(claimed)))


def _str_out(cap, claimed, lovelace):
    return txout(addr_script(STR_SCRIPT), lovelace, inline=_str_datum(cap, claimed))


def stream_pay_vectors() -> list[Vector]:
    def st(cap, claimed, redeemer, outputs, rng, sigs):
        own = txin(txout(addr_script(STR_SCRIPT), cap))
        return ctx(inputs=[own], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=redeemer, info=spending(_str_datum(cap, claimed)))

    V = Vector
    return [
        V("A1-claim-vested", True, st(STR_CAP, 0, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 1_000_000), _str_out(9_000_000, 1_000_000, 9_000_000)],
            range_(fin(200_000), POS), (STR_REC,))),
        V("A2-claim-after-end", True, st(STR_CAP, 0, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 10_000_000), _str_out(0, 10_000_000, 0)],
            range_(fin(2_000_000), POS), (STR_REC,))),
        V("A3-close-after-end", True, st(STR_CAP, 9_000_000, Constr(1, ()),
            [txout(addr_pkh(STR_REC), 1_000_000)],
            range_(fin(1_100_000), POS), (STR_SEN,))),
        V("R1-claim-before-start", False, st(STR_CAP, 0, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 1_000_000), _str_out(9_000_000, 1_000_000, 9_000_000)],
            range_(fin(99_999), POS), (STR_REC,))),
        V("R2-claim-nothing-new", False, st(9_000_000, 1_000_000, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 1_000_000), _str_out(8_000_000, 2_000_000, 8_000_000)],
            range_(fin(200_000), POS), (STR_REC,))),
        V("R3-claim-unsigned", False, st(STR_CAP, 0, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 1_000_000), _str_out(9_000_000, 1_000_000, 9_000_000)],
            range_(fin(200_000), POS), ())),
        V("R4-claim-underpaid", False, st(STR_CAP, 0, Constr(0, ()),
            [txout(addr_pkh(STR_REC), 999_999), _str_out(9_000_000, 1_000_000, 9_000_000)],
            range_(fin(200_000), POS), (STR_REC,))),
        V("R5-close-early", False, st(STR_CAP, 9_000_000, Constr(1, ()),
            [txout(addr_pkh(STR_REC), 1_000_000)],
            range_(fin(1_099_999), POS), (STR_SEN,))),
        V("R6-close-unsigned", False, st(STR_CAP, 9_000_000, Constr(1, ()),
            [txout(addr_pkh(STR_REC), 1_000_000)],
            range_(fin(1_100_000), POS), ())),
    ]


def stream_pay_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(STR_SCRIPT), STR_CAP))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       info=minting(STR_SCRIPT)))]


def _sub_datum(due, rounds, locked):
    return Constr(0, (B(SUB_SUB), B(SUB_MER), I(SUB_AMT), I(SUB_PER), I(due), I(rounds), I(locked)))


def _sub_out(due, rounds, locked, lovelace):
    return txout(addr_script(SUB_SCRIPT), lovelace, inline=_sub_datum(due, rounds, locked))


def subs_pay_vectors() -> list[Vector]:
    def sb(due, rounds, locked, redeemer, outputs, rng, sigs):
        own = txin(txout(addr_script(SUB_SCRIPT), locked))
        return ctx(inputs=[own], outputs=outputs, rng=rng, sigs=sigs,
                   redeemer=redeemer, info=spending(_sub_datum(due, rounds, locked)))

    paid = [txout(addr_pkh(SUB_MER), SUB_AMT), _sub_out(1_500_000, 1, 8_000_000, 8_000_000)]
    V = Vector
    return [
        V("A1-pay-due", True, sb(SUB_DUE, 0, SUB_LOCK, Constr(0, ()), paid,
            range_(fin(SUB_DUE), POS), (SUB_SUB,))),
        V("A2-pay-second", True, sb(1_500_000, 1, 8_000_000, Constr(0, ()),
            [txout(addr_pkh(SUB_MER), SUB_AMT), _sub_out(2_500_000, 2, 6_000_000, 6_000_000)],
            range_(fin(1_500_000), POS), (SUB_SUB,))),
        V("A3-cancel", True, sb(SUB_DUE, 0, SUB_LOCK, Constr(1, ()),
            [txout(addr_pkh(SUB_SUB), SUB_LOCK)], range_(fin(0), POS), (SUB_SUB,))),
        V("R1-pay-early", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(0, ()), paid,
            range_(fin(SUB_DUE - 1), POS), (SUB_SUB,))),
        V("R2-pay-unsigned", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(0, ()), paid,
            range_(fin(SUB_DUE), POS), ())),
        V("R3-pay-underpaid", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(0, ()),
            [txout(addr_pkh(SUB_MER), SUB_AMT - 1), _sub_out(1_500_000, 1, 8_000_000, 8_000_000)],
            range_(fin(SUB_DUE), POS), (SUB_SUB,))),
        V("R4-pay-insufficient-locked", False, sb(SUB_DUE, 0, 1_000_000, Constr(0, ()),
            [txout(addr_pkh(SUB_MER), SUB_AMT), _sub_out(1_500_000, 1, -1_000_000, 0)],
            range_(fin(SUB_DUE), POS), (SUB_SUB,))),
        V("R5-cancel-unsigned", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(1, ()),
            [txout(addr_pkh(SUB_SUB), SUB_LOCK)], range_(fin(0), POS), ())),
        V("R6-cancel-underpaid", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(1, ()),
            [txout(addr_pkh(SUB_SUB), SUB_LOCK - 1)], range_(fin(0), POS), (SUB_SUB,))),
        V("R7-continuation-rounds-wrong", False, sb(SUB_DUE, 0, SUB_LOCK, Constr(0, ()),
            [txout(addr_pkh(SUB_MER), SUB_AMT), _sub_out(1_500_000, 0, 8_000_000, 8_000_000)],
            range_(fin(SUB_DUE), POS), (SUB_SUB,))),
    ]


def subs_pay_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(SUB_SCRIPT), SUB_LOCK))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       sigs=(SUB_SUB,), info=minting(SUB_SCRIPT)))]


# ----------------------------------------------------------------- amm_swap
AMMSW_SCRIPT = bytes([0xD1]) * 28
TA_POL = bytes([0xB0]) * 28
TB_POL = bytes([0xB1]) * 28
TA_NAME = b"TA"
TB_NAME = b"TB"
SW_TRADER = bytes([0xD2]) * 28
SW_R0, SW_R1, SW_ADA = 1000, 2000, 2_000_000


def _sw_datum(r0, r1):
    return Constr(0, (I(r0), I(r1)))


def _sw_in(r0=SW_R0, r1=SW_R1):
    return txin(txout(addr_script(AMMSW_SCRIPT), SW_ADA,
                      [(TA_POL, TA_NAME, r0), (TB_POL, TB_NAME, r1)]))


def _sw_cont(n0, n1, ada=SW_ADA, q1=None):
    return txout(addr_script(AMMSW_SCRIPT), ada,
                 [(TA_POL, TA_NAME, n0), (TB_POL, TB_NAME, n1 if q1 is None else q1)],
                 inline=_sw_datum(n0, n1))


def _sw_paid(qty):
    return txout(addr_pkh(SW_TRADER), SW_ADA, [(TB_POL, TB_NAME, qty)])


def amm_swap_vectors() -> list[Vector]:
    def sw(amt_in, amt_out, min_out, outputs, sigs=(SW_TRADER,), r0=SW_R0, r1=SW_R1):
        return ctx(inputs=[_sw_in(r0, r1)], outputs=outputs,
                   rng=range_(fin(0), POS),
                   redeemer=Constr(0, (I(amt_in), I(amt_out), I(min_out), B(SW_TRADER))),
                   sigs=sigs, info=spending(_sw_datum(r0, r1)))

    V = Vector
    return [
        V("A1-swap-exact-fee-boundary", True, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1819)])),
        V("A2-swap-with-surplus", True, sw(100, 100, 90, [_sw_paid(100), _sw_cont(1100, 1900)])),
        V("A3-trader-overpaid", True, sw(100, 181, 0, [_sw_paid(200), _sw_cont(1100, 1819)])),
        V("R1-k-breaks-by-one", False, sw(100, 182, 0, [_sw_paid(182), _sw_cont(1100, 1818)])),
        V("R2-trader-underpaid", False, sw(100, 181, 181, [_sw_paid(180), _sw_cont(1100, 1819)])),
        V("R3-below-min-out", False, sw(100, 181, 182, [_sw_paid(181), _sw_cont(1100, 1819)])),
        V("R4-unsigned", False, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1819)], sigs=())),
        V("R5-zero-in", False, sw(0, 181, 0, [_sw_paid(181), _sw_cont(1000, 1819)])),
        V("R6-zero-out", False, sw(100, 0, 0, [_sw_cont(1100, 2000)])),
        V("R7-continuation-datum-wrong", False, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1820, q1=1819)])),
        V("R8-continuation-qty-wrong", False, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1819, q1=1818)])),
        V("R9-two-continuations", False, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1819), _sw_cont(1100, 1819)])),
        V("R10-continuation-lovelace-wrong", False, sw(100, 181, 181, [_sw_paid(181), _sw_cont(1100, 1819, ada=SW_ADA - 1)])),
    ]


def amm_swap_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[_sw_in()], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(100), I(181), I(0), B(SW_TRADER))),
                       sigs=(SW_TRADER,), info=minting(AMMSW_SCRIPT)))]


# ------------------------------------------------------------------ lp_mint
LP_POL = bytes([0xD3]) * 28
LP_POOL_SCRIPT = bytes([0xD4]) * 28
LP_POOL_POL = bytes([0xD5]) * 28
LP_POOL_NAME = b"POOLNFT"
LP_NAME = b"LP"


def _lp_pool_in(assets):
    return txin(txout(addr_script(LP_POOL_SCRIPT), 2_000_000, assets))


def lp_mint_vectors() -> list[Vector]:
    nft_in = _lp_pool_in([(LP_POOL_POL, LP_POOL_NAME, 1)])
    lp_in = _lp_pool_in([(LP_POL, LP_NAME, 500)])
    plain_in = txin(txout(addr_pkh(RANDOM), 2_000_000))

    def lp(tag, amt, mint_entries, inputs, outputs):
        return ctx(inputs=inputs, outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=Constr(tag, (I(amt),)), info=minting(LP_POL),
                   mint=mint_value(*mint_entries))

    V = Vector
    return [
        V("A1-mint", True, lp(0, 500, [(LP_POL, LP_NAME, 500)], [nft_in],
                              [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
        V("A2-burn", True, lp(1, 200, [(LP_POL, LP_NAME, -200)], [lp_in],
                              [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R1-mint-zero", False, lp(0, 0, [(LP_POL, LP_NAME, 0)], [nft_in],
                                   [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 0)])])),
        V("R2-mint-qty-mismatch", False, lp(0, 500, [(LP_POL, LP_NAME, 499)], [nft_in],
                                           [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
        V("R3-mint-no-pool-nft", False, lp(0, 500, [(LP_POL, LP_NAME, 500)], [plain_in],
                                          [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
        V("R4-mint-extra-entry", False, lp(0, 500, [(LP_POL, LP_NAME, 500), (LP_POL, b"OTHER", 1)], [nft_in],
                                          [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
        V("R5-mint-output-qty-wrong", False, lp(0, 500, [(LP_POL, LP_NAME, 500)], [nft_in],
                                               [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 499)])])),
        V("R6-mint-output-not-at-pool", False, lp(0, 500, [(LP_POL, LP_NAME, 500)], [nft_in],
                                                 [txout(addr_pkh(RANDOM), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
        V("R7-burn-mints-positive", False, lp(1, 200, [(LP_POL, LP_NAME, 200)], [lp_in],
                                             [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R8-burn-exceeds-input", False, lp(1, 200, [(LP_POL, LP_NAME, -200)],
                                            [_lp_pool_in([(LP_POL, LP_NAME, 100)])],
                                            [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R9-burn-leaves-lp-at-pool", False, lp(1, 200, [(LP_POL, LP_NAME, -200)], [lp_in],
                                                [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 50)])])),
        V("R10-bad-redeemer-tag", False, lp(2, 500, [(LP_POL, LP_NAME, 500)], [nft_in],
                                           [txout(addr_script(LP_POOL_SCRIPT), 2_000_000, [(LP_POL, LP_NAME, 500)])])),
    ]


def lp_mint_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[_lp_pool_in([(LP_POOL_POL, LP_POOL_NAME, 1)])],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(500),)),
                       info=spending(Constr(0, ())),
                       mint=mint_value((LP_POL, LP_NAME, 500))))]


# -------------------------------------------------------------- oracle_feed
OF_SCRIPT = bytes([0xD6]) * 28
OF_O1 = bytes([0xD7]) * 28
OF_O2 = bytes([0xD8]) * 28
OF_O3 = bytes([0xD9]) * 28
OF_PRICE, OF_TS, OF_SEQ, OF_WIN = 100, 1_000_000, 7, 60_000


def _of_datum(price, ts, seq):
    return Constr(0, (I(price), I(ts), I(seq)))


def oracle_feed_vectors() -> list[Vector]:
    def of(new_price, new_ts, new_seq, outputs, sigs, rng=None, price=OF_PRICE, ts=OF_TS, seq=OF_SEQ):
        r = rng if rng is not None else range_(fin(new_ts), fin(new_ts + OF_WIN))
        return ctx(inputs=[txin(txout(addr_script(OF_SCRIPT), 2_000_000))],
                   outputs=outputs, rng=r,
                   redeemer=Constr(0, (I(new_price), I(new_ts), I(new_seq))),
                   sigs=sigs, info=spending(_of_datum(price, ts, seq)))

    def cont(p, t, s):
        return txout(addr_script(OF_SCRIPT), 2_000_000, inline=_of_datum(p, t, s))

    nt = OF_TS + 100_000
    V = Vector
    return [
        V("A1-update-quorum2", True, of(105, nt, 8, [cont(105, nt, 8)], (OF_O1, OF_O2))),
        V("A2-update-quorum3", True, of(99, nt, 8, [cont(99, nt, 8)], (OF_O1, OF_O2, OF_O3))),
        V("A3-update-exact-window-end", True, of(105, nt, 8, [cont(105, nt, 8)], (OF_O2, OF_O3))),
        V("R1-quorum-one", False, of(105, nt, 8, [cont(105, nt, 8)], (OF_O1,))),
        V("R2-ts-not-advancing", False, of(105, OF_TS, 8, [cont(105, OF_TS, 8)], (OF_O1, OF_O2),
                                          rng=range_(fin(OF_TS), fin(OF_TS + OF_WIN)))),
        V("R3-seq-skip", False, of(105, nt, 9, [cont(105, nt, 9)], (OF_O1, OF_O2))),
        V("R4-upper-past-window", False, of(105, nt, 8, [cont(105, nt, 8)], (OF_O1, OF_O2),
                                           rng=range_(fin(nt), fin(nt + OF_WIN + 1)))),
        V("R5-lower-before-ts", False, of(105, nt, 8, [cont(105, nt, 8)], (OF_O1, OF_O2),
                                         rng=range_(fin(nt - 1), fin(nt + OF_WIN)))),
        V("R6-infinite-upper", False, of(105, nt, 8, [cont(105, nt, 8)], (OF_O1, OF_O2),
                                        rng=range_(fin(nt), POS))),
        V("R7-zero-price", False, of(0, nt, 8, [cont(0, nt, 8)], (OF_O1, OF_O2))),
        V("R8-continuation-price-wrong", False, of(105, nt, 8, [cont(106, nt, 8)], (OF_O1, OF_O2))),
        V("R9-two-continuations", False, of(105, nt, 8, [cont(105, nt, 8), cont(105, nt, 8)], (OF_O1, OF_O2))),
        V("R10-unsigned", False, of(105, nt, 8, [cont(105, nt, 8)], ())),
    ]


def oracle_feed_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(OF_SCRIPT), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(105), I(OF_TS + 100_000), I(8))),
                       sigs=(OF_O1, OF_O2), info=minting(OF_SCRIPT)))]


# ----------------------------------------------------------------- gov_vote
GV_SCRIPT_HASH = bytes([0xDB]) * 28
GV_HOT = bytes([0xDC]) * 28
GV_OTHER = bytes([0x99]) * 28


def _cred_script(h):
    return Constr(1, (B(h),))


def _cred_pubkey(h):
    return Constr(0, (B(h),))


def gov_vote_vectors() -> list[Vector]:
    dummy = txin(txout(addr_pkh(RANDOM), 2_000_000))

    def gv(choice, who, voter, sigs=(GV_HOT,)):
        return ctx(inputs=[dummy], rng=range_(fin(0), POS),
                   redeemer=Constr(0, (I(choice), who)), sigs=sigs,
                   info=Constr(4, (voter,)))

    drep_ok = Constr(1, (_cred_script(GV_SCRIPT_HASH),))
    V = Vector
    return [
        V("A1-yay", True, gv(1, _cred_script(GV_SCRIPT_HASH), drep_ok)),
        V("A2-abstain", True, gv(2, _cred_script(GV_SCRIPT_HASH), drep_ok)),
        V("A3-nay", True, gv(0, _cred_script(GV_SCRIPT_HASH), drep_ok)),
        V("R1-choice-three", False, gv(3, _cred_script(GV_SCRIPT_HASH), drep_ok)),
        V("R2-choice-negative", False, gv(-1, _cred_script(GV_SCRIPT_HASH), drep_ok)),
        V("R3-committee-voter", False, gv(1, _cred_script(GV_SCRIPT_HASH), Constr(0, (_cred_script(GV_SCRIPT_HASH),)))),
        V("R4-pool-voter", False, gv(1, _cred_script(GV_SCRIPT_HASH), Constr(2, (B(GV_SCRIPT_HASH),)))),
        V("R5-drep-pubkey-cred", False, gv(1, _cred_script(GV_SCRIPT_HASH), Constr(1, (_cred_pubkey(GV_SCRIPT_HASH),)))),
        V("R6-drep-wrong-script", False, gv(1, _cred_script(GV_SCRIPT_HASH), Constr(1, (_cred_script(GV_OTHER),)))),
        V("R7-who-mismatch", False, gv(1, _cred_script(GV_OTHER), drep_ok)),
        V("R8-unsigned-hot", False, gv(1, _cred_script(GV_SCRIPT_HASH), drep_ok, sigs=())),
        V("R9-who-pubkey", False, gv(1, _cred_pubkey(GV_SCRIPT_HASH), drep_ok)),
    ]


def gov_vote_structural() -> list[Vector]:
    dummy = txin(txout(addr_pkh(RANDOM), 2_000_000))
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[dummy], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(1), _cred_script(GV_SCRIPT_HASH))),
                       sigs=(GV_HOT,), info=spending(Constr(0, ()))))]


# ------------------------------------------------------------- stake_reward
SR_SCRIPT_HASH = bytes([0xDD]) * 28
SR_OWNER = bytes([0xDE]) * 28
SR_OTHER = bytes([0x99]) * 28


def stake_reward_vectors() -> list[Vector]:
    dummy = txin(txout(addr_pkh(RANDOM), 2_000_000))

    def sr(amt, cred, wdrl_cred, wdrl_amt=5_000_000, sigs=(SR_OWNER,)):
        wdrls = Map(((wdrl_cred, I(wdrl_amt)),))
        return ctx(inputs=[dummy], rng=range_(fin(0), POS),
                   redeemer=Constr(0, (I(amt),)), sigs=sigs,
                   info=Constr(2, (cred,)), withdrawals=wdrls)

    ok = _cred_script(SR_SCRIPT_HASH)
    V = Vector
    return [
        V("A1-withdraw-partial", True, sr(3_000_000, ok, ok)),
        V("A2-withdraw-exact", True, sr(5_000_000, ok, ok)),
        V("R1-zero-amount", False, sr(0, ok, ok)),
        V("R2-amount-above-withdrawal", False, sr(6_000_000, ok, ok)),
        V("R3-unsigned-owner", False, sr(3_000_000, ok, ok, sigs=())),
        V("R4-pubkey-credential", False, sr(3_000_000, _cred_pubkey(SR_OWNER), _cred_pubkey(SR_OWNER))),
        V("R5-wrong-script-cred", False, sr(3_000_000, _cred_script(SR_OTHER), _cred_script(SR_OTHER))),
        V("R6-no-withdrawal-for-cred", False, sr(3_000_000, ok, _cred_script(SR_OTHER))),
    ]


def stake_reward_structural() -> list[Vector]:
    dummy = txin(txout(addr_pkh(RANDOM), 2_000_000))
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[dummy], rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(3_000_000),)), sigs=(SR_OWNER,),
                       info=spending(Constr(0, ())),
                       withdrawals=Map(((_cred_script(SR_SCRIPT_HASH), I(5_000_000)),))))]


# ------------------------------------------------------------- bridge_mint
BR_POL = bytes([0xE0]) * 28
BR_G1 = bytes([0xE1]) * 28
BR_G2 = bytes([0xE2]) * 28
BR_G3 = bytes([0xE3]) * 28
BR_DEST = bytes([0xF1]) * 28
BR_WRAP = b"WRAP"


def bridge_mint_vectors() -> list[Vector]:
    plain_in = txin(txout(addr_pkh(RANDOM), 2_000_000))
    held_in = txin(txout(addr_pkh(RANDOM), 2_000_000, [(BR_POL, BR_WRAP, 500)]))

    def br(redeemer, mint_entries, inputs, outputs, sigs=()):
        return ctx(inputs=inputs, outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=redeemer, sigs=sigs, info=minting(BR_POL),
                   mint=mint_value(*mint_entries))

    def dest_out(qty, who=BR_DEST):
        return txout(addr_pkh(who), 2_000_000, [(BR_POL, BR_WRAP, qty)])

    V = Vector
    return [
        V("A1-mint-quorum2", True, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 500)], [plain_in], [dest_out(500)], (BR_G1, BR_G2))),
        V("A2-mint-quorum3-overpay", True, br(Constr(0, (I(100), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 100)], [plain_in], [dest_out(150)], (BR_G1, BR_G2, BR_G3))),
        V("A3-burn", True, br(Constr(1, (I(200),)), [(BR_POL, BR_WRAP, -200)],
            [held_in], [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R1-quorum-one", False, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 500)], [plain_in], [dest_out(500)], (BR_G1,))),
        V("R2-mint-zero", False, br(Constr(0, (I(0), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 0)], [plain_in], [txout(addr_pkh(BR_DEST), 2_000_000)], (BR_G1, BR_G2))),
        V("R3-mint-qty-mismatch", False, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 499)], [plain_in], [dest_out(500)], (BR_G1, BR_G2))),
        V("R4-dest-underpaid", False, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 500)], [plain_in], [dest_out(499)], (BR_G1, BR_G3))),
        V("R5-dest-wrong-pkh", False, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 500)], [plain_in], [dest_out(500, RANDOM)], (BR_G2, BR_G3))),
        V("R6-burn-exceeds-input", False, br(Constr(1, (I(200),)), [(BR_POL, BR_WRAP, -200)],
            [txin(txout(addr_pkh(RANDOM), 2_000_000, [(BR_POL, BR_WRAP, 100)]))],
            [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R7-burn-positive", False, br(Constr(1, (I(200),)), [(BR_POL, BR_WRAP, 200)],
            [held_in], [txout(addr_pkh(RANDOM), 2_000_000)])),
        V("R8-mint-extra-entry", False, br(Constr(0, (I(500), B(BR_DEST))),
            [(BR_POL, BR_WRAP, 500), (BR_POL, b"OTHER", 1)], [plain_in], [dest_out(500)], (BR_G1, BR_G2))),
        V("R9-bad-redeemer-tag", False, br(Constr(2, (I(500),)), [(BR_POL, BR_WRAP, 500)],
            [plain_in], [dest_out(500)], (BR_G1, BR_G2))),
    ]


def bridge_mint_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[txin(txout(addr_pkh(RANDOM), 2_000_000))],
                       rng=range_(fin(0), POS),
                       redeemer=Constr(0, (I(500), B(BR_DEST))),
                       sigs=(BR_G1, BR_G2), info=spending(Constr(0, ())),
                       mint=mint_value((BR_POL, BR_WRAP, 500))))]


# ------------------------------------------------------------- royalty_mkt
ROY_SCRIPT = bytes([0xE8]) * 28
ROY_SELLER = bytes([0xF2]) * 28
ROY_RECIP = bytes([0xF3]) * 28
ROY_PRICE, ROY_PCT, ROY_LOCK = 10_000_000, 10, 2_000_000


def _roy_datum(price=ROY_PRICE, pct=ROY_PCT, locked=ROY_LOCK):
    return Constr(0, (B(ROY_SELLER), B(ROY_RECIP), I(price), I(pct), I(locked)))


def royalty_mkt_vectors() -> list[Vector]:
    def roy(redeemer, outputs, sigs=(), datum=None, ninputs=1):
        ins = [txin(txout(addr_script(ROY_SCRIPT), ROY_LOCK))] * ninputs
        return ctx(inputs=ins, outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=redeemer, sigs=sigs,
                   info=spending(datum if datum is not None else _roy_datum()))

    buy = [txout(addr_pkh(ROY_SELLER), 9_000_000), txout(addr_pkh(ROY_RECIP), 1_000_000)]
    V = Vector
    return [
        V("A1-buy-exact", True, roy(Constr(0, ()), buy)),
        V("A2-buy-overpay", True, roy(Constr(0, ()),
            [txout(addr_pkh(ROY_SELLER), 10_000_000), txout(addr_pkh(ROY_RECIP), 1_500_000)])),
        V("A3-cancel", True, roy(Constr(1, ()), [txout(addr_pkh(ROY_SELLER), ROY_LOCK)], (ROY_SELLER,))),
        V("R1-seller-underpaid", False, roy(Constr(0, ()),
            [txout(addr_pkh(ROY_SELLER), 8_999_999), txout(addr_pkh(ROY_RECIP), 1_000_000)])),
        V("R2-royalty-underpaid", False, roy(Constr(0, ()),
            [txout(addr_pkh(ROY_SELLER), 9_000_000), txout(addr_pkh(ROY_RECIP), 999_999)])),
        V("R3-pct-over-100", False, roy(Constr(0, ()), buy, datum=_roy_datum(pct=101))),
        V("R4-price-zero", False, roy(Constr(0, ()), buy, datum=_roy_datum(price=0))),
        V("R5-cancel-unsigned", False, roy(Constr(1, ()), [txout(addr_pkh(ROY_SELLER), ROY_LOCK)])),
        V("R6-cancel-underpaid", False, roy(Constr(1, ()), [txout(addr_pkh(ROY_SELLER), ROY_LOCK - 1)], (ROY_SELLER,))),
        V("R7-buy-back-at-script", False, roy(Constr(0, ()),
            buy + [txout(addr_script(ROY_SCRIPT), ROY_LOCK)])),
        V("R8-bad-redeemer-tag", False, roy(Constr(2, ()), buy)),
        V("R9-two-script-inputs", False, roy(Constr(0, ()), buy, ninputs=2)),
    ]


def royalty_mkt_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(ROY_SCRIPT), ROY_LOCK))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       info=minting(ROY_SCRIPT)))]


# ------------------------------------------------------------ dao_treasury
DAO_SCRIPT = bytes([0xE9]) * 28
DAO_C1 = bytes([0xE4]) * 28
DAO_C2 = bytes([0xE5]) * 28
DAO_C3 = bytes([0xE6]) * 28
DAO_RECIP = bytes([0xF4]) * 28
DAO_AMT, DAO_DL, DAO_LOCK = 5_000_000, 1_000_000, 20_000_000


def _dao_datum(amount=DAO_AMT, deadline=DAO_DL, locked=DAO_LOCK):
    return Constr(0, (B(DAO_RECIP), I(amount), I(deadline), I(locked)))


def dao_treasury_vectors() -> list[Vector]:
    def dao(redeemer, outputs, sigs=(), rng=None, datum=None):
        r = rng if rng is not None else range_(fin(DAO_DL + 1), POS)
        return ctx(inputs=[txin(txout(addr_script(DAO_SCRIPT), DAO_LOCK))],
                   outputs=outputs, rng=r, redeemer=redeemer, sigs=sigs,
                   info=spending(datum if datum is not None else _dao_datum()))

    V = Vector
    return [
        V("A1-execute-quorum2", True, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT)], (DAO_C1, DAO_C2))),
        V("A2-execute-quorum3-overpay", True, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT + 1_000_000)], (DAO_C1, DAO_C2, DAO_C3))),
        V("A3-cancel-quorum2", True, dao(Constr(1, ()),
            [txout(addr_pkh(DAO_C1), DAO_LOCK)], (DAO_C2, DAO_C3), rng=range_(fin(0), POS))),
        V("R1-quorum-one", False, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT)], (DAO_C1,))),
        V("R2-execute-at-deadline", False, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT)], (DAO_C1, DAO_C2),
            rng=range_(fin(DAO_DL), POS))),
        V("R3-execute-underpaid", False, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT - 1)], (DAO_C1, DAO_C3))),
        V("R4-amount-zero", False, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT)], (DAO_C1, DAO_C2),
            datum=_dao_datum(amount=0))),
        V("R5-cancel-quorum-one", False, dao(Constr(1, ()),
            [txout(addr_pkh(DAO_C1), DAO_LOCK)], (DAO_C1,), rng=range_(fin(0), POS))),
        V("R6-cancel-underpaid", False, dao(Constr(1, ()),
            [txout(addr_pkh(DAO_C1), DAO_LOCK - 1)], (DAO_C1, DAO_C2), rng=range_(fin(0), POS))),
        V("R7-execute-back-at-script", False, dao(Constr(0, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT), txout(addr_script(DAO_SCRIPT), DAO_LOCK)],
            (DAO_C1, DAO_C2))),
        V("R8-bad-redeemer-tag", False, dao(Constr(2, ()),
            [txout(addr_pkh(DAO_RECIP), DAO_AMT)], (DAO_C1, DAO_C2))),
    ]


def dao_treasury_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(DAO_SCRIPT), DAO_LOCK))],
                       rng=range_(fin(DAO_DL + 1), POS), redeemer=Constr(0, ()),
                       sigs=(DAO_C1, DAO_C2), info=minting(DAO_SCRIPT)))]


# -------------------------------------------------------------- thread_nft
TH_POL = bytes([0xEA]) * 28
TH_OWNER = bytes([0xE7]) * 28
TH_SEED_TXID = bytes([0xAA]) * 32
TH_SEED_IDX = 7
TH_NAME = b"THREAD"


def thread_nft_vectors() -> list[Vector]:
    plain_out = txout(addr_pkh(RANDOM), 2_000_000)
    seed_in = txin_ref(plain_out, ref(TH_SEED_TXID, TH_SEED_IDX))
    plain_in = txin(plain_out)

    def th(tag, mint_entries, inputs, sigs=(), refs=()):
        return ctx(inputs=inputs, outputs=[plain_out], rng=range_(fin(0), POS),
                   redeemer=Constr(tag, ()), sigs=sigs, info=minting(TH_POL),
                   mint=mint_value(*mint_entries), reference_inputs=refs)

    V = Vector
    return [
        V("A1-mint-seed", True, th(0, [(TH_POL, TH_NAME, 1)], [seed_in])),
        V("A2-burn-owner", True, th(1, [(TH_POL, TH_NAME, -1)], [plain_in], (TH_OWNER,))),
        V("R1-mint-wrong-seed-index", False, th(0, [(TH_POL, TH_NAME, 1)],
            [txin_ref(plain_out, ref(TH_SEED_TXID, 0))])),
        V("R2-mint-qty-two", False, th(0, [(TH_POL, TH_NAME, 2)], [seed_in])),
        V("R3-mint-no-entry", False, th(0, [], [seed_in])),
        V("R4-burn-unsigned", False, th(1, [(TH_POL, TH_NAME, -1)], [plain_in])),
        V("R5-burn-qty-minus-two", False, th(1, [(TH_POL, TH_NAME, -2)], [plain_in], (TH_OWNER,))),
        V("R6-mint-extra-entry", False, th(0, [(TH_POL, TH_NAME, 1), (TH_POL, b"OTHER", 1)], [seed_in])),
        V("R7-seed-only-as-reference", False, th(0, [(TH_POL, TH_NAME, 1)], [plain_in], refs=[seed_in])),
        V("R8-bad-redeemer-tag", False, th(2, [(TH_POL, TH_NAME, 1)], [seed_in])),
    ]


def thread_nft_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-spending", False,
                   ctx(inputs=[txin_ref(txout(addr_pkh(RANDOM), 2_000_000),
                                         ref(TH_SEED_TXID, TH_SEED_IDX))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       info=spending(Constr(0, ())),
                       mint=mint_value((TH_POL, TH_NAME, 1))))]


# ------------------------------------------------------------- batch_order
BA_SCRIPT = bytes([0xEB]) * 28
BA_OWNER = bytes([0xF5]) * 28
BA_BATCHER = bytes([0xF6]) * 28
BA_MINOUT, BA_MAXFEE, BA_LOCK = 5_000_000, 200_000, 10_000_000


def _ba_datum(minout=BA_MINOUT, maxfee=BA_MAXFEE, locked=BA_LOCK):
    return Constr(0, (B(BA_OWNER), B(BA_BATCHER), I(minout), I(maxfee), I(locked)))


def batch_order_vectors() -> list[Vector]:
    def ba(redeemer, outputs, sigs=(), datum=None):
        return ctx(inputs=[txin(txout(addr_script(BA_SCRIPT), BA_LOCK))],
                   outputs=outputs, rng=range_(fin(0), POS),
                   redeemer=redeemer, sigs=sigs,
                   info=spending(datum if datum is not None else _ba_datum()))

    V = Vector
    return [
        V("A1-fill-exact-fee", True, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT), txout(addr_pkh(BA_BATCHER), BA_MAXFEE)],
            (BA_BATCHER,))),
        V("A2-fill-zero-fee", True, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT)], (BA_BATCHER,))),
        V("A3-cancel", True, ba(Constr(1, ()), [txout(addr_pkh(BA_OWNER), BA_LOCK)], (BA_OWNER,))),
        V("R1-fill-unsigned", False, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT), txout(addr_pkh(BA_BATCHER), BA_MAXFEE)])),
        V("R2-owner-underpaid", False, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT - 1), txout(addr_pkh(BA_BATCHER), BA_MAXFEE)],
            (BA_BATCHER,))),
        V("R3-fee-over-cap", False, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT), txout(addr_pkh(BA_BATCHER), BA_MAXFEE + 1)],
            (BA_BATCHER,))),
        V("R4-cancel-unsigned", False, ba(Constr(1, ()), [txout(addr_pkh(BA_OWNER), BA_LOCK)])),
        V("R5-cancel-underpaid", False, ba(Constr(1, ()),
            [txout(addr_pkh(BA_OWNER), BA_LOCK - 1)], (BA_OWNER,))),
        V("R6-fill-back-at-script", False, ba(Constr(0, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT), txout(addr_script(BA_SCRIPT), BA_LOCK)],
            (BA_BATCHER,))),
        V("R7-bad-redeemer-tag", False, ba(Constr(2, ()),
            [txout(addr_pkh(BA_OWNER), BA_MINOUT)], (BA_BATCHER,))),
    ]


def batch_order_structural() -> list[Vector]:
    return [Vector("S1-wrong-purpose-minting", False,
                   ctx(inputs=[txin(txout(addr_script(BA_SCRIPT), BA_LOCK))],
                       rng=range_(fin(0), POS), redeemer=Constr(0, ()),
                       sigs=(BA_BATCHER,), info=minting(BA_SCRIPT)))]


WORKLOADS = {
    "escrow3": escrow3_vectors,
    "propose20": propose20_vectors,
    "oracle22": oracle22_vectors,
    "campaign19": campaign19_vectors,
    "identity12": identity12_vectors,
    "hns_sig": hns_sig_vectors,
    "atomic_swap": atomic_swap_vectors,
    "dia_oracle17": dia_oracle17_vectors,
    "zk_password": zk_password_vectors,
    "ibc_trace25": ibc_trace25_vectors,
    "usdcx_mint": usdcx_mint_vectors,
    "amm_pool": amm_pool_vectors,
    "vault_v3": vault_v3_vectors,
    "pricebet": pricebet_vectors,
    "midgard_sig": midgard_sig_vectors,
    "lend_liquid": lend_liquid_vectors,
    "order_fill": order_fill_vectors,
    "auction_bid": auction_bid_vectors,
    "stream_pay": stream_pay_vectors,
    "subs_pay": subs_pay_vectors,
    "amm_swap": amm_swap_vectors,
    "lp_mint": lp_mint_vectors,
    "oracle_feed": oracle_feed_vectors,
    "gov_vote": gov_vote_vectors,
    "stake_reward": stake_reward_vectors,
    "bridge_mint": bridge_mint_vectors,
    "royalty_mkt": royalty_mkt_vectors,
    "dao_treasury": dao_treasury_vectors,
    "thread_nft": thread_nft_vectors,
    "batch_order": batch_order_vectors,
}

STRUCTURAL = {
    "escrow3": escrow3_structural,
    "propose20": propose20_structural,
    "oracle22": oracle22_structural,
    "campaign19": campaign19_structural,
    "identity12": identity12_structural,
    "hns_sig": hns_sig_structural,
    "atomic_swap": atomic_swap_structural,
    "dia_oracle17": dia_oracle17_structural,
    "zk_password": zk_password_structural,
    "ibc_trace25": ibc_trace25_structural,
    "usdcx_mint": usdcx_mint_structural,
    "amm_pool": amm_pool_structural,
    "vault_v3": vault_v3_structural,
    "pricebet": pricebet_structural,
    "midgard_sig": midgard_sig_structural,
    "lend_liquid": lend_liquid_structural,
    "order_fill": order_fill_structural,
    "auction_bid": auction_bid_structural,
    "stream_pay": stream_pay_structural,
    "subs_pay": subs_pay_structural,
    "amm_swap": amm_swap_structural,
    "lp_mint": lp_mint_structural,
    "oracle_feed": oracle_feed_structural,
    "gov_vote": gov_vote_structural,
    "stake_reward": stake_reward_structural,
    "bridge_mint": bridge_mint_structural,
    "royalty_mkt": royalty_mkt_structural,
    "dao_treasury": dao_treasury_structural,
    "thread_nft": thread_nft_structural,
    "batch_order": batch_order_structural,
}

if __name__ == "__main__":
    for name, fn in WORKLOADS.items():
        vs = fn()
        sv = STRUCTURAL[name]()
        print(name, len(vs), "business vectors,", sum(v.accept for v in vs),
              "accept;", len(sv), "structural")
