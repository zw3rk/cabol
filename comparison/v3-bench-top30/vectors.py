"""Plutus V3 ScriptContext batteries for the Top-30 Batch-1+2 shootout.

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
"""

from __future__ import annotations

import sys
from dataclasses import dataclass
from pathlib import Path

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
        reference_inputs=()) -> Constr:
    tx = C.tx_info(
        inputs=inputs,
        reference_inputs=reference_inputs,
        outputs=outputs,
        validity=rng,
        signatories=list(sigs),
        tx_id=TXID,
        mint=mint,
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
}

if __name__ == "__main__":
    for name, fn in WORKLOADS.items():
        vs = fn()
        sv = STRUCTURAL[name]()
        print(name, len(vs), "business vectors,", sum(v.accept for v in vs),
              "accept;", len(sv), "structural")
