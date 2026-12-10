# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-012-cardano-foundation-template-crowdfund-sc):
#   unit: CU-012-cardano-foundation-template-crowdfund-sc
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : crowdfund/fullstack/scalus/Crowdfunding.scala
#   fetched blob sha: fc10d5efcd2b12a6c75a6f51a2a3883a7a1e6782 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1 (== ledger pin)
# DEPLOYMENT: no deployment parameters; the script hash is read from the own
# purpose (spending) or the minting policy id, so no params sidecar is needed.
# SOURCE COPY: v0.2.0 open-world artifact rendering the main CrowdfundingValidator
# (mint Create/burn, spend Donate/Withdraw/Reclaim). The separate
# DonationMintingPolicy script in the same file is not rendered (disclosed rows).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum (spending ScriptInfo datum = the campaign datum when present; donation-input
#   rows carry the DonationDatum): CampaignDatum = Constr 0 [totalSum, goal, recipient,
#   deadline, withdrawn, donationPolicyId] @ Crowdfunding.scala:33-41; DonationDatum =
#   Constr 0 [donor, amount] @ Crowdfunding.scala:60-64
#   redeemer: Action = Create Constr 0 [goal, recipient, deadline] @ Crowdfunding.scala:76 |
#   Donate Constr 1 [amount, campaignInputIdx, campaignOutputIdx, donationOutputIdx] @
#   Crowdfunding.scala:88-93 | Withdraw Constr 2 [campaignInputIdx, campaignOutputIdx,
#   recipientOutputIdx, donationInputIndices list] @ Crowdfunding.scala:104-109 | Reclaim
#   Constr 3 [campaignInputIdx, campaignOutputIdx, donationInputIndices list,
#   reclaimerOutputIndices list] @ Crowdfunding.scala:120-125
# WIRE-DATUM: Constr:0:6 | Constr:0:2 | none @ Crowdfunding.scala:33-64
# WIRE-REDEEMER: Constr:0:3 | Constr:1:4 | Constr:2:4 | Constr:3:4 | int @ Crowdfunding.scala:76-125
#   row 1: Crowdfunding.scala:367-431 (donate valid before deadline, campaign continues with total increased, donation output holds token and amount: both ACCEPT)
#   row 2: Crowdfunding.scala:367-431 (donate valid with no ScriptInfo datum (source reads the resolved input datum): both ACCEPT)
#   row 3: Crowdfunding.scala:383-386 (donate with open upper bound at the deadline (effective bound below it): both ACCEPT)
#   row 4: Crowdfunding.scala:383-386 (donate after the deadline: both REJECT)
#   row 5: Crowdfunding.scala:383-386 (donate with closed upper bound at the deadline: both REJECT)
#   row 6: Crowdfunding.scala:382 (donate of amount 0: both REJECT)
#   row 7: Crowdfunding.scala:264 (donate whose campaignInputIdx names the wallet input, not the own input: both REJECT)
#   row 8: Crowdfunding.scala:266-274 (donate spending a campaign input carrying only a datum hash: both REJECT)
#   row 9: Crowdfunding.scala:266-274 (donate spending a pubkey-address input with inline datum: both REJECT)
#   row 10: Crowdfunding.scala:392-404 (donate continuation increases totalSum by amount-1: both REJECT)
#   row 11: Crowdfunding.scala:395-403 (donate continuation changes the goal: both REJECT)
#   row 12: Crowdfunding.scala:392-394 (donate continuation carries only a datum hash: both REJECT)
#   row 13: Crowdfunding.scala:407-413 (donate donation output goes to a pubkey address: both REJECT)
#   row 14: Crowdfunding.scala:411-413 (donate donation output holds amount-1 lovelace: both REJECT)
#   row 15: Crowdfunding.scala:414-418 (donate mints no donation token: both REJECT)
#   row 16: Crowdfunding.scala:419-422 (donate token minted but not held by the donation output: both REJECT)
#   row 17: Crowdfunding.scala:424-431 (donate DonationDatum amount differs from the redeemer amount: both REJECT)
#   row 18: Crowdfunding.scala:424-431 (donate donation output carries only a datum hash: both REJECT)
#   row 19: Crowdfunding.scala:379-381 (donate campaignOutputIdx beyond the outputs: both REJECT)
#   row 20: Crowdfunding.scala:434-502 (withdraw valid after deadline at goal, recipient signed and paid in full, tokens burned, campaign closes: both ACCEPT)
#   row 21: Crowdfunding.scala:490-502 (withdraw partial, continuation carries only the increased withdrawn (1M + 2M) and the NFT: both ACCEPT)
#   row 22: Crowdfunding.scala:444-448 (withdraw before the deadline: both REJECT)
#   row 23: Crowdfunding.scala:451-453 (withdraw with totalSum below the goal: both REJECT)
#   row 24: Crowdfunding.scala:456-458 (withdraw without the recipient signature: both REJECT)
#   row 25: Crowdfunding.scala:461 (withdraw with donation indices not strictly ascending: both REJECT)
#   row 26: Crowdfunding.scala:461 (withdraw with a duplicated donation index: both REJECT)
#   row 27: Crowdfunding.scala:461 (withdraw with a donation index beyond the inputs: both REJECT)
#   row 28: Crowdfunding.scala:470-476 (withdraw paying a non-recipient pubkey address: both REJECT)
#   row 29: Crowdfunding.scala:473-476 (withdraw paying the recipient one lovelace short: both REJECT)
#   row 30: Crowdfunding.scala:655-672 (withdraw burning only one of two donation tokens: both REJECT)
#   row 31: Crowdfunding.scala:660-668 (withdraw consuming a donation input without its donation token: both REJECT)
#   row 32: Crowdfunding.scala:615-625 (withdraw spending a campaign input without the campaign NFT: both REJECT)
#   row 33: Crowdfunding.scala:495-502 (withdraw partial continuation with the wrong withdrawn total: both REJECT)
#   row 34: Crowdfunding.scala:326-330 (withdraw spent at a listed donation input (membership only): both ACCEPT)
#   row 35: Crowdfunding.scala:326-330 (withdraw spent at a donation input absent from the list: both REJECT)
#   row 36: Crowdfunding.scala:504-588 (reclaim valid after deadline below goal, donors repaid exact UTxO values, tokens burned, campaign closes: both ACCEPT)
#   row 37: Crowdfunding.scala:584-588 (reclaim partial, continuation carries only the increased withdrawn (1M + 2M amounts) and the NFT: both ACCEPT)
#   row 38: Crowdfunding.scala:512-515 (reclaim before the deadline: both REJECT)
#   row 39: Crowdfunding.scala:518-520 (reclaim when the goal was reached: both REJECT)
#   row 40: Crowdfunding.scala:529 (reclaim with donation indices not strictly ascending: both REJECT)
#   row 41: Crowdfunding.scala:544-546 (reclaim with fewer reclaimer outputs than donations: both REJECT)
#   row 42: Crowdfunding.scala:540-551 (reclaim reusing one reclaimer output index for both donations: both REJECT)
#   row 43: Crowdfunding.scala:553-579 (reclaim paying the second donor at the first donor's paired output: both REJECT)
#   row 44: Crowdfunding.scala:553-579 (reclaim paying a donor one lovelace short of the UTxO value: both REJECT)
#   row 45: Crowdfunding.scala:556-563 (reclaim consuming a donation input carrying only a datum hash: both REJECT)
#   row 46: Crowdfunding.scala:655-672 (reclaim burning only one of two donation tokens: both REJECT)
#   row 47: Crowdfunding.scala:586-588 (reclaim partial continuation with the wrong withdrawn total: both REJECT)
#   row 48: Crowdfunding.scala:361-365 (reclaim spent at a listed donation input (membership only): both ACCEPT)
#   row 49: Crowdfunding.scala:361-365 (reclaim spent at a donation input absent from the list: both REJECT)
#   row 50: Crowdfunding.scala:686-767 (create valid, NFT named by the serialised first input ref, one script output with the initial datum: both ACCEPT)
#   row 51: Crowdfunding.scala:734-741 (create with the campaign output at index 1 behind a wallet output: both ACCEPT)
#   row 52: Crowdfunding.scala:694-697 (create without the recipient signature: both REJECT)
#   row 53: Crowdfunding.scala:700-702 (create with goal 0: both REJECT)
#   row 54: Crowdfunding.scala:703-705 (create with closed upper bound at the deadline: both REJECT)
#   row 55: Crowdfunding.scala:709-730 (create minting a token not named by the first input ref hash: both REJECT)
#   row 56: Crowdfunding.scala:719-724 (create minting quantity 2 of the campaign token: both REJECT)
#   row 57: Crowdfunding.scala:720-730 (create minting a second token type under the policy: both REJECT)
#   row 58: Crowdfunding.scala:734-738 (create with two outputs at the script address: both REJECT)
#   row 59: Crowdfunding.scala:741-744 (create script output without the minted NFT: both REJECT)
#   row 60: Crowdfunding.scala:747-767 (create initial datum with totalSum 1: both REJECT)
#   row 61: Crowdfunding.scala:747-767 (create initial datum goal differs from the redeemer: both REJECT)
#   row 62: Crowdfunding.scala:734-738 (create script output carrying a staking credential: both REJECT)
#   row 63: Crowdfunding.scala:706-708 (create consuming no input: both REJECT)
#   row 64: Crowdfunding.scala:768-777 (burn arm with the campaign token burned: both ACCEPT)
#   row 65: Crowdfunding.scala:768-777 (burn arm with no mint entries under the policy (vacuous forall): both ACCEPT)
#   row 66: Crowdfunding.scala:768-777 (burn arm with a positive mint under the policy: both REJECT)
#   row 67: Crowdfunding.scala:178-181 (donation policy donate-mint valid shape (campaign input inline, policy matches, before deadline, one token): original ACCEPTS, artifact rejects fail-closed, disclosed)
#   row 68: Crowdfunding.scala:229-244 (donation policy burn with the campaign input carrying only a datum hash: original REJECTS, artifact accepts (burn arm only), disclosed)
#   row 69: Crowdfunding.scala:353 (spend with the Create redeemer (mint-only action): both REJECT)
#   row 70: Crowdfunding.scala:255-283 (spend with an integer redeemer: both REJECT)
#   row 71: Crowdfunding.scala:674-677 (mint with an integer redeemer: both REJECT)
#   row 72: Crowdfunding.scala:255-677 (rewarding purpose has no clause: both REJECT)
#!/usr/bin/env python3
"""Battery CU-012-cardano-foundation-template-crowdfund-sc (PARTIAL).

Oracle: the pinned Crowdfunding.scala @ cbc86fc5 (CrowdfundingValidator
:253-777 and DonationMintingPolicy :144-244), read at the source lines
cited per row. The artifact renders the main CrowdfundingValidator
(mint Create/burn and spend Donate/Withdraw/Reclaim); the separate
DonationMintingPolicy script is not rendered (two disclosed rows).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts", "cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-012-cardano-foundation-template-crowdfund-sc"
TAG = "cu012"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

SH = bytes([0x06]) * 28          # main script hash / campaign NFT policy
DONPOL = bytes([0x0D]) * 28      # donation policy id (in the datum)
RECIP = bytes([0x0E]) * 28
DONOR1 = bytes([0x11]) * 28
DONOR2 = bytes([0x12]) * 28
OTHER = bytes([0x77]) * 28
DL = 2_000_000
NFTNAME = b"campaign1"
DATUMHASH = bytes([0xAB]) * 32


def txid(b):
    return bytes([b]) * 32


def sc(h):
    return C.Constr(1, (C.b(h),))


def pk(h):
    return C.Constr(0, (C.b(h),))


def saddr(h=SH, stake=None):
    return C.Constr(0, (sc(h), C.nothing() if stake is None else stake))


def paddr(h):
    return C.Constr(0, (pk(h), C.nothing()))


def val(lov, toks=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    grouped = {}
    for pol, name, q in toks:
        grouped.setdefault(pol, []).append((C.b(name), C.i(q)))
    for pol, items in grouped.items():
        pairs.append((C.b(pol), C.Map(tuple(items))))
    return C.Map(tuple(pairs))


def mintmap(toks=()):
    grouped = {}
    for pol, name, q in toks:
        grouped.setdefault(pol, []).append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(pol), C.Map(tuple(items))) for pol, items in grouped.items()))


def txout(addr, v, datum):
    # datum: Data (inline) | ("hash", bytes32) | None (no datum)
    if datum is None:
        d = C.Constr(0, ())
    elif isinstance(datum, tuple):
        d = C.Constr(1, (C.b(datum[1]),))
    else:
        d = C.Constr(2, (datum,))
    return C.Constr(0, (addr, v, d, C.nothing()))


def txin(refb, out, refidx=0):
    return C.Constr(0, (C.tx_out_ref(txid(refb), refidx), out))


def campaign(total=1_000_000, goal=4_000_000, recip=RECIP, deadline=DL, withdrawn=0, donpol=DONPOL):
    return C.Constr(0, (C.i(total), C.i(goal), C.b(recip), C.i(deadline), C.i(withdrawn), C.b(donpol)))


def donation(donor, amount):
    return C.Constr(0, (C.b(donor), C.i(amount)))


def camp_in(refb=0x20, datum=None, lov=2_000_000, nft=True):
    toks = [(SH, NFTNAME, 1)] if nft else []
    d = campaign() if datum is None else datum
    return txin(refb, txout(saddr(), val(lov, toks), d))


def don_in(refb, donor, amount, lov=None, token=True, datum=True):
    toks = [(DONPOL, b"", 1)] if token else []
    d = donation(donor, amount) if datum else ("hash", DATUMHASH)
    return txin(refb, txout(saddr(), val(amount if lov is None else lov, toks), d))


def wallet_in(refb=0x30, lov=9_000_000):
    return txin(refb, txout(paddr(OTHER), val(lov), None))


def rng(lo, hi, lo_closed=True, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


BEFORE = rng(DL - 5000, DL - 1)
AFTER = rng(DL + 1, DL + 5000)


def ctx(inputs, outputs, redeemer, own_refb, validity, mint=(), signers=(),
        datum="campaign", purpose=None, refidx=0):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), validity=validity,
                     mint=mintmap(mint), signatories=list(signers))
    if purpose is not None:
        si = purpose
    else:
        d = campaign() if datum == "campaign" else datum
        si = C.spending_script_info(txid(own_refb), refidx, d)
    return C.script_context(info, redeemer, si)


def spend_ctx(inputs, outputs, redeemer, own_refb, validity, mint=(), signers=(), datum="campaign"):
    return ctx(inputs, outputs, redeemer, own_refb, validity, mint, signers, datum)


def mint_ctx(inputs, outputs, redeemer, policy, validity, mint=(), signers=()):
    return ctx(inputs, outputs, redeemer, 0, validity, mint, signers,
               purpose=C.minting_script_info(policy))


def r_create(goal=4_000_000, recip=RECIP, deadline=DL):
    return C.Constr(0, (C.i(goal), C.b(recip), C.i(deadline)))


def r_donate(amount=500_000, ci=1, co=1, do=2):
    return C.Constr(1, (C.i(amount), C.i(ci), C.i(co), C.i(do)))


def r_withdraw(ci=0, co=1, ro=0, dins=(1, 2)):
    return C.Constr(2, (C.i(ci), C.i(co), C.i(ro), C.List(tuple(C.i(x) for x in dins))))


def r_reclaim(ci=0, co=1, dins=(1, 2), routs=(0, 1)):
    return C.Constr(3, (C.i(ci), C.i(co), C.List(tuple(C.i(x) for x in dins)),
                        C.List(tuple(C.i(x) for x in routs))))


rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


S = "Crowdfunding.scala"
CUR = campaign()


def donate_outs(new_total=1_500_000, camp_datum=None, don_lov=1_500_000, don_amount=500_000,
                don_addr=None, don_token=True, camp_nft=True, don_datum_kind="inline"):
    ctoks = [(SH, NFTNAME, 1)] if camp_nft else []
    cd = campaign(total=new_total) if camp_datum is None else camp_datum
    cout = txout(saddr(), val(3_000_000, ctoks), cd) if cd != "hash" else \
        txout(saddr(), val(3_000_000, ctoks), ("hash", DATUMHASH))
    dtoks = [(DONPOL, b"", 1)] if don_token else []
    dd = donation(DONOR1, don_amount) if don_datum_kind == "inline" else ("hash", DATUMHASH)
    dout = txout(don_addr if don_addr is not None else saddr(), val(don_lov, dtoks), dd)
    return [txout(paddr(OTHER), val(1_000_000), None), cout, dout]


def donate_ctx(rd=None, outs=None, validity=BEFORE, mint=((DONPOL, b"", 1),),
               cins=None, datum="campaign"):
    ins = [wallet_in(), camp_in()] if cins is None else cins
    return spend_ctx(ins, donate_outs() if outs is None else outs,
                     r_donate() if rd is None else rd, 0x20, validity, mint=mint, datum=datum)


# ---- Donate spend (:262-283, :367-431) --------------------------------------
rd = r_donate()
R(S + ":367-431", "donate valid before deadline, campaign continues with total increased, donation output holds token and amount: both ACCEPT",
  "donate valid", donate_ctx(), CUR, rd, "accept")
R(S + ":367-431", "donate valid with no ScriptInfo datum (source reads the resolved input datum): both ACCEPT",
  "donate no script datum", donate_ctx(datum=None), None, rd, "accept")
R(S + ":383-386", "donate with open upper bound at the deadline (effective bound below it): both ACCEPT",
  "donate open upper at DL", donate_ctx(validity=rng(DL - 5000, DL, True, False)), CUR, rd, "accept")
R(S + ":383-386", "donate after the deadline: both REJECT",
  "donate after DL", donate_ctx(validity=AFTER), CUR, rd, "reject")
R(S + ":383-386", "donate with closed upper bound at the deadline: both REJECT",
  "donate closed upper at DL", donate_ctx(validity=rng(DL - 5000, DL)), CUR, rd, "reject")
R(S + ":382", "donate of amount 0: both REJECT",
  "donate amount 0", donate_ctx(rd=r_donate(amount=0)), CUR, r_donate(amount=0), "reject")
R(S + ":264", "donate whose campaignInputIdx names the wallet input, not the own input: both REJECT",
  "donate wrong own input", donate_ctx(rd=r_donate(ci=0)), CUR, r_donate(ci=0), "reject")
R(S + ":266-274", "donate spending a campaign input carrying only a datum hash: both REJECT",
  "donate datum-hash input", donate_ctx(cins=[wallet_in(), camp_in(datum=("hash", DATUMHASH))]), CUR, rd, "reject")
R(S + ":266-274", "donate spending a pubkey-address input with inline datum: both REJECT",
  "donate pk-address input",
  donate_ctx(cins=[wallet_in(), txin(0x20, txout(paddr(OTHER), val(2_000_000, [(SH, NFTNAME, 1)]), campaign()))]),
  CUR, rd, "reject")
R(S + ":392-404", "donate continuation increases totalSum by amount-1: both REJECT",
  "donate total short", donate_ctx(outs=donate_outs(new_total=1_499_999)), CUR, rd, "reject")
R(S + ":395-403", "donate continuation changes the goal: both REJECT",
  "donate goal changed",
  donate_ctx(outs=donate_outs(camp_datum=campaign(total=1_500_000, goal=9_000_000))), CUR, rd, "reject")
R(S + ":392-394", "donate continuation carries only a datum hash: both REJECT",
  "donate continuation hash datum", donate_ctx(outs=donate_outs(camp_datum="hash")), CUR, rd, "reject")
R(S + ":407-413", "donate donation output goes to a pubkey address: both REJECT",
  "donate output wrong address", donate_ctx(outs=donate_outs(don_addr=paddr(DONOR1))), CUR, rd, "reject")
R(S + ":411-413", "donate donation output holds amount-1 lovelace: both REJECT",
  "donate output short lovelace", donate_ctx(outs=donate_outs(don_lov=499_999)), CUR, rd, "reject")
R(S + ":414-418", "donate mints no donation token: both REJECT",
  "donate no mint", donate_ctx(mint=()), CUR, rd, "reject")
R(S + ":419-422", "donate token minted but not held by the donation output: both REJECT",
  "donate token elsewhere", donate_ctx(outs=donate_outs(don_token=False)), CUR, rd, "reject")
R(S + ":424-431", "donate DonationDatum amount differs from the redeemer amount: both REJECT",
  "donate datum amount wrong", donate_ctx(outs=donate_outs(don_amount=400_000)), CUR, rd, "reject")
R(S + ":424-431", "donate donation output carries only a datum hash: both REJECT",
  "donate datum hash kind", donate_ctx(outs=donate_outs(don_datum_kind="hash")), CUR, rd, "reject")
R(S + ":379-381", "donate campaignOutputIdx beyond the outputs: both REJECT",
  "donate output idx oob", donate_ctx(rd=r_donate(co=9)), CUR, r_donate(co=9), "reject")

# ---- Withdraw spend (:285-330, :434-502) ------------------------------------
def withdraw_ctx(rd=None, outs=None, validity=AFTER, mint=((DONPOL, b"", -2),),
                 signers=(RECIP,), cins=None, datum=None, camp=None):
    cd = campaign(total=5_000_000, goal=4_000_000) if camp is None else camp
    ins = [txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), cd)),
           don_in(0x21, DONOR1, 2_000_000), don_in(0x22, DONOR2, 3_000_000)] if cins is None else cins
    o = [txout(paddr(RECIP), val(5_000_000), None),
         txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), campaign(total=5_000_000, goal=4_000_000))] if outs is None else outs
    return spend_ctx(ins, o, r_withdraw() if rd is None else rd, 0x20, validity,
                     mint=mint, signers=signers, datum=datum)


FULL5 = campaign(total=5_000_000, goal=4_000_000)
rd = r_withdraw()
R(S + ":434-502", "withdraw valid after deadline at goal, recipient signed and paid in full, tokens burned, campaign closes: both ACCEPT",
  "withdraw full", withdraw_ctx(datum=FULL5), FULL5, rd, "accept")
PART6 = campaign(total=6_000_000, goal=4_000_000, withdrawn=1_000_000)
rdp = r_withdraw()
CONT3 = campaign(total=6_000_000, goal=4_000_000, withdrawn=3_000_000)
R(S + ":490-502", "withdraw partial, continuation carries only the increased withdrawn (1M + 2M) and the NFT: both ACCEPT",
  "withdraw partial",
  withdraw_ctx(camp=PART6, datum=PART6,
               outs=[txout(paddr(RECIP), val(2_000_000), None),
                     txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), CONT3)],
               mint=((DONPOL, b"", -1),),
               cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), PART6)),
                     don_in(0x21, DONOR1, 2_000_000)],
               rd=r_withdraw(dins=(1,))),
  PART6, r_withdraw(dins=(1,)), "accept")
R(S + ":444-448", "withdraw before the deadline: both REJECT",
  "withdraw before DL", withdraw_ctx(validity=BEFORE, datum=FULL5), FULL5, rd, "reject")
R(S + ":451-453", "withdraw with totalSum below the goal: both REJECT",
  "withdraw goal missed",
  withdraw_ctx(camp=campaign(total=3_000_000, goal=4_000_000), datum=campaign(total=3_000_000, goal=4_000_000)),
  campaign(total=3_000_000, goal=4_000_000), rd, "reject")
R(S + ":456-458", "withdraw without the recipient signature: both REJECT",
  "withdraw unsigned", withdraw_ctx(signers=(), datum=FULL5), FULL5, rd, "reject")
R(S + ":461", "withdraw with donation indices not strictly ascending: both REJECT",
  "withdraw descending indices", withdraw_ctx(rd=r_withdraw(dins=(2, 1)), datum=FULL5), FULL5, r_withdraw(dins=(2, 1)), "reject")
R(S + ":461", "withdraw with a duplicated donation index: both REJECT",
  "withdraw duplicate indices", withdraw_ctx(rd=r_withdraw(dins=(1, 1)), datum=FULL5), FULL5, r_withdraw(dins=(1, 1)), "reject")
R(S + ":461", "withdraw with a donation index beyond the inputs: both REJECT",
  "withdraw index oob", withdraw_ctx(rd=r_withdraw(dins=(1, 9)), datum=FULL5), FULL5, r_withdraw(dins=(1, 9)), "reject")
R(S + ":470-476", "withdraw paying a non-recipient pubkey address: both REJECT",
  "withdraw wrong recipient addr",
  withdraw_ctx(datum=FULL5, outs=[txout(paddr(OTHER), val(5_000_000), None),
                                  txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULL5)]),
  FULL5, rd, "reject")
R(S + ":473-476", "withdraw paying the recipient one lovelace short: both REJECT",
  "withdraw recipient short",
  withdraw_ctx(datum=FULL5, outs=[txout(paddr(RECIP), val(4_999_999), None),
                                  txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULL5)]),
  FULL5, rd, "reject")
R(S + ":655-672", "withdraw burning only one of two donation tokens: both REJECT",
  "withdraw under-burned", withdraw_ctx(mint=((DONPOL, b"", -1),), datum=FULL5), FULL5, rd, "reject")
R(S + ":660-668", "withdraw consuming a donation input without its donation token: both REJECT",
  "withdraw donation no token",
  withdraw_ctx(datum=FULL5, cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULL5)),
                                  don_in(0x21, DONOR1, 2_000_000, token=False), don_in(0x22, DONOR2, 3_000_000)]),
  FULL5, rd, "reject")
R(S + ":615-625", "withdraw spending a campaign input without the campaign NFT: both REJECT",
  "withdraw campaign no NFT",
  withdraw_ctx(datum=FULL5, cins=[txin(0x20, txout(saddr(), val(2_000_000), FULL5)),
                                  don_in(0x21, DONOR1, 2_000_000), don_in(0x22, DONOR2, 3_000_000)]),
  FULL5, rd, "reject")
R(S + ":495-502", "withdraw partial continuation with the wrong withdrawn total: both REJECT",
  "withdraw partial wrong datum",
  withdraw_ctx(camp=PART6, datum=PART6,
               outs=[txout(paddr(RECIP), val(2_000_000), None),
                     txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]),
                           campaign(total=6_000_000, goal=4_000_000, withdrawn=2_999_999))],
               mint=((DONPOL, b"", -1),),
               cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), PART6)),
                     don_in(0x21, DONOR1, 2_000_000)],
               rd=r_withdraw(dins=(1,))),
  PART6, r_withdraw(dins=(1,)), "reject")
# donation-input leg (:326-330)
R(S + ":326-330", "withdraw spent at a listed donation input (membership only): both ACCEPT",
  "withdraw donation leg",
  spend_ctx([txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULL5)),
             don_in(0x21, DONOR1, 2_000_000), don_in(0x22, DONOR2, 3_000_000)],
            [], r_withdraw(), 0x21, AFTER, datum=donation(DONOR1, 2_000_000)),
  donation(DONOR1, 2_000_000), rd, "accept")
R(S + ":326-330", "withdraw spent at a donation input absent from the list: both REJECT",
  "withdraw donation leg absent",
  spend_ctx([txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULL5)),
             don_in(0x21, DONOR1, 2_000_000), don_in(0x22, DONOR2, 3_000_000)],
            [], r_withdraw(dins=(2,)), 0x21, AFTER, datum=donation(DONOR1, 2_000_000)),
  donation(DONOR1, 2_000_000), r_withdraw(dins=(2,)), "reject")

# ---- Reclaim spend (:332-365, :504-588) -------------------------------------
def reclaim_ctx(rd=None, outs=None, validity=AFTER, mint=((DONPOL, b"", -2),),
                cins=None, datum=None, camp=None):
    cd = campaign(total=3_000_000, goal=4_000_000) if camp is None else camp
    ins = [txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), cd)),
           don_in(0x21, DONOR1, 1_000_000, lov=1_500_000), don_in(0x22, DONOR2, 2_000_000, lov=2_500_000)] if cins is None else cins
    o = [txout(paddr(DONOR1), val(1_500_000), None), txout(paddr(DONOR2), val(2_500_000), None),
         txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), cd)] if outs is None else outs
    return spend_ctx(ins, o, r_reclaim() if rd is None else rd, 0x20, validity,
                     mint=mint, datum=datum)


FULLR = campaign(total=3_000_000, goal=4_000_000)
rd = r_reclaim()
R(S + ":504-588", "reclaim valid after deadline below goal, donors repaid exact UTxO values, tokens burned, campaign closes: both ACCEPT",
  "reclaim full", reclaim_ctx(datum=FULLR), FULLR, rd, "accept")
PART6R = campaign(total=4_000_000, goal=5_000_000, withdrawn=1_000_000)
CONT3R = campaign(total=4_000_000, goal=5_000_000, withdrawn=3_000_000)
R(S + ":584-588", "reclaim partial, continuation carries only the increased withdrawn (1M + 2M amounts) and the NFT: both ACCEPT",
  "reclaim partial",
  reclaim_ctx(camp=PART6R, datum=PART6R, rd=r_reclaim(co=2, dins=(1, 2), routs=(0, 1)),
              outs=[txout(paddr(DONOR1), val(1_500_000), None), txout(paddr(DONOR2), val(2_500_000), None),
                    txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), CONT3R)],
              cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), PART6R)),
                    don_in(0x21, DONOR1, 1_000_000, lov=1_500_000), don_in(0x22, DONOR2, 1_000_000, lov=2_500_000)]),
  PART6R, r_reclaim(co=2, dins=(1, 2), routs=(0, 1)), "accept")
R(S + ":512-515", "reclaim before the deadline: both REJECT",
  "reclaim before DL", reclaim_ctx(validity=BEFORE, datum=FULLR), FULLR, rd, "reject")
GOALMET = campaign(total=4_000_000, goal=4_000_000)
R(S + ":518-520", "reclaim when the goal was reached: both REJECT",
  "reclaim goal met", reclaim_ctx(camp=GOALMET, datum=GOALMET), GOALMET, rd, "reject")
R(S + ":529", "reclaim with donation indices not strictly ascending: both REJECT",
  "reclaim descending indices", reclaim_ctx(rd=r_reclaim(dins=(2, 1), routs=(0, 1)), datum=FULLR), FULLR, r_reclaim(dins=(2, 1), routs=(0, 1)), "reject")
R(S + ":544-546", "reclaim with fewer reclaimer outputs than donations: both REJECT",
  "reclaim length mismatch", reclaim_ctx(rd=r_reclaim(dins=(1, 2), routs=(0,)), datum=FULLR), FULLR, r_reclaim(dins=(1, 2), routs=(0,)), "reject")
R(S + ":540-551", "reclaim reusing one reclaimer output index for both donations: both REJECT",
  "reclaim reused output", reclaim_ctx(rd=r_reclaim(dins=(1, 2), routs=(0, 0)), datum=FULLR), FULLR, r_reclaim(dins=(1, 2), routs=(0, 0)), "reject")
R(S + ":553-579", "reclaim paying the second donor at the first donor's paired output: both REJECT",
  "reclaim wrong donor",
  reclaim_ctx(datum=FULLR, outs=[txout(paddr(DONOR2), val(1_500_000), None), txout(paddr(DONOR2), val(2_500_000), None),
                                 txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULLR)]),
  FULLR, rd, "reject")
R(S + ":553-579", "reclaim paying a donor one lovelace short of the UTxO value: both REJECT",
  "reclaim donor short",
  reclaim_ctx(datum=FULLR, outs=[txout(paddr(DONOR1), val(1_499_999), None), txout(paddr(DONOR2), val(2_500_000), None),
                                 txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULLR)]),
  FULLR, rd, "reject")
R(S + ":556-563", "reclaim consuming a donation input carrying only a datum hash: both REJECT",
  "reclaim donation hash datum",
  reclaim_ctx(datum=FULLR, cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULLR)),
                                 don_in(0x21, DONOR1, 1_000_000, lov=1_500_000, datum=False),
                                 don_in(0x22, DONOR2, 2_000_000, lov=2_500_000)]),
  FULLR, rd, "reject")
R(S + ":655-672", "reclaim burning only one of two donation tokens: both REJECT",
  "reclaim under-burned", reclaim_ctx(mint=((DONPOL, b"", -1),), datum=FULLR), FULLR, rd, "reject")
R(S + ":586-588", "reclaim partial continuation with the wrong withdrawn total: both REJECT",
  "reclaim partial wrong datum",
  reclaim_ctx(camp=PART6R, datum=PART6R, rd=r_reclaim(co=2, dins=(1, 2), routs=(0, 1)),
              outs=[txout(paddr(DONOR1), val(1_500_000), None), txout(paddr(DONOR2), val(2_500_000), None),
                    txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]),
                          campaign(total=4_000_000, goal=5_000_000, withdrawn=2_999_999))],
              cins=[txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), PART6R)),
                    don_in(0x21, DONOR1, 1_000_000, lov=1_500_000), don_in(0x22, DONOR2, 1_000_000, lov=2_500_000)]),
  PART6R, r_reclaim(co=2, dins=(1, 2), routs=(0, 1)), "reject")
R(S + ":361-365", "reclaim spent at a listed donation input (membership only): both ACCEPT",
  "reclaim donation leg",
  spend_ctx([txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULLR)),
             don_in(0x21, DONOR1, 1_000_000, lov=1_500_000), don_in(0x22, DONOR2, 2_000_000, lov=2_500_000)],
            [], r_reclaim(), 0x21, AFTER, datum=donation(DONOR1, 1_000_000)),
  donation(DONOR1, 1_000_000), rd, "accept")
R(S + ":361-365", "reclaim spent at a donation input absent from the list: both REJECT",
  "reclaim donation leg absent",
  spend_ctx([txin(0x20, txout(saddr(), val(2_000_000, [(SH, NFTNAME, 1)]), FULLR)),
             don_in(0x21, DONOR1, 1_000_000, lov=1_500_000), don_in(0x22, DONOR2, 2_000_000, lov=2_500_000)],
            [], r_reclaim(dins=(2,)), 0x21, AFTER, datum=donation(DONOR1, 1_000_000)),
  donation(DONOR1, 1_000_000), r_reclaim(dins=(2,)), "reject")

# ---- Mint Create / burn (:674-777) -------------------------------------------
SEEDTX = txid(0x40)
CID = hashlib.blake2b(bytes.fromhex("d8799f5820") + SEEDTX + bytes([0]) + bytes.fromhex("ff"),
                      digest_size=32).digest()
INITD = campaign(total=0, goal=4_000_000, recip=RECIP, withdrawn=0)


def create_out(datum=None, name=None, qty=1, addr=None):
    dd = INITD if datum is None else datum
    return txout(saddr() if addr is None else addr,
                 val(2_000_000, [(SH, CID if name is None else name, qty)]), dd)


def create_ctx(rd=None, outs=None, validity=BEFORE, mint=((SH, CID, 1),),
               signers=(RECIP,), cins=None):
    ins = [txin(0x40, txout(paddr(RECIP), val(9_000_000), None))] if cins is None else cins
    return mint_ctx(ins, [create_out()] if outs is None else outs,
                    r_create() if rd is None else rd, SH, validity, mint=mint, signers=signers)


rd = r_create()
R(S + ":686-767", "create valid, NFT named by the serialised first input ref, one script output with the initial datum: both ACCEPT",
  "create valid", create_ctx(), None, rd, "accept")
R(S + ":734-741", "create with the campaign output at index 1 behind a wallet output: both ACCEPT",
  "create output idx1",
  create_ctx(outs=[txout(paddr(OTHER), val(1_000_000), None), create_out()]), None, rd, "accept")
R(S + ":694-697", "create without the recipient signature: both REJECT",
  "create unsigned", create_ctx(signers=()), None, rd, "reject")
R(S + ":700-702", "create with goal 0: both REJECT",
  "create goal 0", create_ctx(rd=r_create(goal=0)), None, r_create(goal=0), "reject")
R(S + ":703-705", "create with closed upper bound at the deadline: both REJECT",
  "create at DL", create_ctx(validity=rng(DL - 5000, DL)), None, rd, "reject")
R(S + ":709-730", "create minting a token not named by the first input ref hash: both REJECT",
  "create wrong name", create_ctx(mint=((SH, b"wrongname", 1),)), None, rd, "reject")
R(S + ":719-724", "create minting quantity 2 of the campaign token: both REJECT",
  "create qty 2", create_ctx(mint=((SH, CID, 2),)), None, rd, "reject")
R(S + ":720-730", "create minting a second token type under the policy: both REJECT",
  "create second token", create_ctx(mint=((SH, CID, 1), (SH, b"extra", 1))), None, rd, "reject")
R(S + ":734-738", "create with two outputs at the script address: both REJECT",
  "create two script outputs", create_ctx(outs=[create_out(), create_out()]), None, rd, "reject")
R(S + ":741-744", "create script output without the minted NFT: both REJECT",
  "create output no NFT", create_ctx(outs=[create_out(name=b"other")]), None, rd, "reject")
R(S + ":747-767", "create initial datum with totalSum 1: both REJECT",
  "create datum total 1",
  create_ctx(outs=[create_out(datum=campaign(total=1, goal=4_000_000, recip=RECIP, withdrawn=0))]),
  None, rd, "reject")
R(S + ":747-767", "create initial datum goal differs from the redeemer: both REJECT",
  "create datum goal mismatch",
  create_ctx(outs=[create_out(datum=campaign(total=0, goal=5_000_000, recip=RECIP, withdrawn=0))]),
  None, rd, "reject")
R(S + ":734-738", "create script output carrying a staking credential: both REJECT",
  "create output with stake",
  create_ctx(outs=[create_out(addr=saddr(stake=C.just(C.Constr(0, (pk(OTHER),)))))]), None, rd, "reject")
R(S + ":706-708", "create consuming no input: both REJECT",
  "create no inputs", create_ctx(cins=[]), None, rd, "reject")
R(S + ":768-777", "burn arm with the campaign token burned: both ACCEPT",
  "mint burn",
  mint_ctx([wallet_in()], [], r_withdraw(), SH, AFTER, mint=((SH, CID, -1),)), None, r_withdraw(), "accept")
R(S + ":768-777", "burn arm with no mint entries under the policy (vacuous forall): both ACCEPT",
  "mint burn vacuous",
  mint_ctx([wallet_in()], [], r_withdraw(), SH, AFTER, mint=()), None, r_withdraw(), "accept")
R(S + ":768-777", "burn arm with a positive mint under the policy: both REJECT",
  "mint positive in burn arm",
  mint_ctx([wallet_in()], [], r_withdraw(), SH, AFTER, mint=((SH, CID, 1),)), None, r_withdraw(), "reject")

# ---- DonationMintingPolicy (separate script, NOT rendered) -------------------
R(S + ":178-181", "donation policy donate-mint valid shape (campaign input inline, policy matches, before deadline, one token): original ACCEPTS, artifact rejects fail-closed, disclosed",
  "donationpolicy donate mint",
  mint_ctx([camp_in()], [], r_donate(amount=500_000, ci=0, co=0, do=0), DONPOL, BEFORE,
           mint=((DONPOL, b"", 1),)),
  None, r_donate(amount=500_000, ci=0, co=0, do=0), "accept", "reject")
R(S + ":229-244", "donation policy burn with the campaign input carrying only a datum hash: original REJECTS, artifact accepts (burn arm only), disclosed",
  "donationpolicy burn no datum",
  mint_ctx([camp_in(datum=("hash", DATUMHASH))], [], r_withdraw(), DONPOL, AFTER,
           mint=((DONPOL, b"", -1),)),
  None, r_withdraw(), "reject", "accept")

# ---- shapes and purposes ------------------------------------------------------
R(S + ":353", "spend with the Create redeemer (mint-only action): both REJECT",
  "create in spend", spend_ctx([camp_in()], [], r_create(), 0x20, BEFORE, datum=CUR), CUR, r_create(), "reject")
R(S + ":255-283", "spend with an integer redeemer: both REJECT",
  "spend int redeemer", spend_ctx([camp_in()], [], C.i(5), 0x20, BEFORE, datum=CUR), CUR, C.i(5), "reject")
R(S + ":674-677", "mint with an integer redeemer: both REJECT",
  "mint int redeemer",
  mint_ctx([wallet_in()], [], C.i(5), SH, BEFORE, mint=((SH, CID, 1),)), None, C.i(5), "reject")
R(S + ":255-677", "rewarding purpose has no clause: both REJECT",
  "rewarding purpose",
  ctx([camp_in()], [], r_donate(), 0x20, BEFORE, purpose=C.rewarding_script_info()),
  CUR, r_donate(), "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
