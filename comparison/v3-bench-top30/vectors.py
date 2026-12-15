"""Plutus V3 ScriptContext batteries for the Top-30 Batch-1 shootout.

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


WORKLOADS = {
    "escrow3": escrow3_vectors,
    "propose20": propose20_vectors,
    "oracle22": oracle22_vectors,
    "campaign19": campaign19_vectors,
    "identity12": identity12_vectors,
}

STRUCTURAL = {
    "escrow3": escrow3_structural,
    "propose20": propose20_structural,
    "oracle22": oracle22_structural,
    "campaign19": campaign19_structural,
    "identity12": identity12_structural,
}

if __name__ == "__main__":
    for name, fn in WORKLOADS.items():
        vs = fn()
        sv = STRUCTURAL[name]()
        print(name, len(vs), "business vectors,", sum(v.accept for v in vs),
              "accept;", len(sv), "structural")
