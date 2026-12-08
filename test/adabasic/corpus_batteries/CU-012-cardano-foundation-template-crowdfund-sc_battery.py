# PROVENANCE (Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-012-cardano-foundation-template-crowdfund-sc
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : crowdfund/fullstack/scalus/Crowdfunding.scala
#   fetched blob sha: fc10d5efcd2b12a6c75a6f51a2a3883a7a1e6782 (origin: github; == ledger original.blob_sha)
#   source sha256: b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Crowdfunding.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: Crowdfunding.scala:33-41 KIND CampaignDatum { totalSum, goal, recipient, deadline, withdrawn, donationPolicyId } (Constr 0 arity 6); DonationDatum { donor, amount } (:60-64, Constr 0 arity 2)
#   redeemer: Crowdfunding.scala:76-129 KIND enum Action = Create(goal, recipient, deadline) | Donate(amount, campaignInputIdx, campaignOutputIdx, donationOutputIdx) | Withdraw(campaignInputIdx, campaignOutputIdx, recipientOutputIdx, donationInputIndices) | Reclaim(campaignInputIdx, campaignOutputIdx, donationInputIndices, reclaimerOutputIndices) (tags 0..3)
# WIRE-DATUM: Constr(tags=0;arity=6)|Constr(tags=0;arity=2)|Constr(tags=0;arity=7)|Constr(tags=1;arity=6)|int|none @ Crowdfunding.scala:33-64
# WIRE-REDEEMER: Constr(tags=0;arity=3)|Constr(tags=1;arity=4)|Constr(tags=2;arity=4)|Constr(tags=2;arity=5)|Constr(tags=3;arity=4)|Constr(tags=4;arity=0)|int @ Crowdfunding.scala:76-129
#   row 1: Crowdfunding.scala:262-283
#   row 2: Crowdfunding.scala:263-264
#   row 3: Crowdfunding.scala:367-431
#   row 4: Crowdfunding.scala:376-379
#   row 5: Crowdfunding.scala:376-379
#   row 6: Crowdfunding.scala:382
#   row 7: Crowdfunding.scala:399
#   row 8: Crowdfunding.scala:399
#   row 9: Crowdfunding.scala:386-388
#   row 10: Crowdfunding.scala:385
#   row 11: Crowdfunding.scala:403-406
#   row 12: Crowdfunding.scala:403-406
#   row 13: Crowdfunding.scala:407-410
#   row 14: Crowdfunding.scala:414-417
#   row 15: Crowdfunding.scala:414-417
#   row 16: Crowdfunding.scala:414-417
#   row 17: Crowdfunding.scala:418-421
#   row 18: Crowdfunding.scala:427-430
#   row 19: Crowdfunding.scala:431
#   row 20: Crowdfunding.scala:263-264
#   row 21: Crowdfunding.scala:266-274
#   row 22: Crowdfunding.scala:266-274
#   row 23: Crowdfunding.scala:285-316
#   row 24: Crowdfunding.scala:489-505
#   row 25: Crowdfunding.scala:443-446
#   row 26: Crowdfunding.scala:443-446
#   row 27: Crowdfunding.scala:443-446
#   row 28: Crowdfunding.scala:449-452
#   row 29: Crowdfunding.scala:455-458
#   row 30: Crowdfunding.scala:461
#   row 31: Crowdfunding.scala:625-631
#   row 32: Crowdfunding.scala:471-474
#   row 33: Crowdfunding.scala:471-474
#   row 34: Crowdfunding.scala:475-478
#   row 35: Crowdfunding.scala:669-672
#   row 36: Crowdfunding.scala:669-672
#   row 37: Crowdfunding.scala:659-667
#   row 38: Crowdfunding.scala:661-665
#   row 39: Crowdfunding.scala:661-665
#   row 40: Crowdfunding.scala:503
#   row 41: Crowdfunding.scala:505
#   row 42: Crowdfunding.scala:491-493
#   row 43: Crowdfunding.scala:490
#   row 44: Crowdfunding.scala:304
#   row 45: Crowdfunding.scala:612-618
#   row 46: Crowdfunding.scala:612-618
#   row 47: Crowdfunding.scala:296-307
#   row 48: Crowdfunding.scala:470
#   row 49: Crowdfunding.scala:291
#   row 50: Crowdfunding.scala:317-322
#   row 51: Crowdfunding.scala:319-322
#   row 52: Crowdfunding.scala:319-321
#   row 53: Crowdfunding.scala:319-321
#   row 54: Crowdfunding.scala:256
#   row 55: Crowdfunding.scala:256
#   row 56: Crowdfunding.scala:33-41
#   row 57: Crowdfunding.scala:33-41
#   row 58: Crowdfunding.scala:76-129
#   row 59: Crowdfunding.scala:324-355
#   row 60: Crowdfunding.scala:589-605
#   row 61: Crowdfunding.scala:548-578
#   row 62: Crowdfunding.scala:517-520
#   row 63: Crowdfunding.scala:523-526
#   row 64: Crowdfunding.scala:517-520
#   row 65: Crowdfunding.scala:529
#   row 66: Crowdfunding.scala:544-547
#   row 67: Crowdfunding.scala:548
#   row 68: Crowdfunding.scala:567-570
#   row 69: Crowdfunding.scala:572-575
#   row 70: Crowdfunding.scala:572-575
#   row 71: Crowdfunding.scala:557-559
#   row 72: Crowdfunding.scala:580-581
#   row 73: Crowdfunding.scala:603
#   row 74: Crowdfunding.scala:605
#   row 75: Crowdfunding.scala:584-590
#   row 76: Crowdfunding.scala:566
#   row 77: Crowdfunding.scala:554
#   row 78: Crowdfunding.scala:343
#   row 79: Crowdfunding.scala:356-361
#   row 80: Crowdfunding.scala:358-361
#   row 81: Crowdfunding.scala:363-364
#   row 82: Crowdfunding.scala:76-129
#   row 83: Crowdfunding.scala:76-129
#   row 84: Crowdfunding.scala:253
#   row 85: Crowdfunding.scala:253
#   row 86: Crowdfunding.scala:679-684
#   row 87: Crowdfunding.scala:768-776
#   row 88: Crowdfunding.scala:773-776
#!/usr/bin/env python3
"""Battery CU-012 crowdfund-scalus (Wave 3a open-world re-expression).

Oracle: pinned original Crowdfunding.scala @ cbc86fc5, the SPENDING
handler of CrowdfundingValidator (:255-364 dispatch, :367-431 donate,
:434-505 withdraw, :508-605 reclaim, helpers :612-672). The spend handler
ignores its datum (:256) and reads everything by redeemer index
(inputs.at / outputs.at fail on an out-of-range index). The Validator
trait's other default handlers fail; CrowdfundingValidator overrides mint
(:674-777), which the SPENDING artifact does not model: the rows under
"mint purpose" are disclosed (2 rows). Also disclosed (2 rows): a tag-1
campaign datum and a Withdraw redeemer with a trailing field, which the
derived Scalus decoders accept and the artifact rejects. The campaign datum
with a seventh field matches (CampaignDatum is OPEN, Wave 3d-2).

Scalus library semantics pinned (sources not in the fetched bytes):
isEntirelyAfter(t) accepts a finite lower bound b iff t < b (closed) or
t <= b (open), isEntirelyBefore(t) a finite upper bound b iff b < t
(closed) or b <= t (open), non-finite bounds never; List.exists stops
at the first match; derived FromData ignores the datum tag and trailing
fields of a case class and trailing fields of an enum case. Rows avoid
other derived-decoder corners (field types never read).

Instance: no deployment parameters. Dual-verdict rows carry the
ORIGINAL's verdict and the ARTIFACT's documented verdict; the harness
asserts the artifact behaves as documented at default and -O1.
"""
import collections
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-012-cardano-foundation-template-crowdfund-sc"
TAG = "cu012"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

SH = bytes([0x55]) * 28          # campaign script hash = NFT policy
NFT = b"C" * 32
DPOL = bytes([0x77]) * 28        # donation policy
OTHER_POL = bytes([0x78]) * 28
REC = bytes([0x11]) * 28
DON1 = bytes([0xD1]) * 28
DON2 = bytes([0xD2]) * 28
STR = bytes([0x33]) * 28
GOAL = 10_000_000
DL = 1700000000000
CAMP_TX = bytes.fromhex("a1" * 32)
DA_TX = bytes.fromhex("a2" * 32)
DB_TX = bytes.fromhex("a3" * 32)
WAL_TX = bytes.fromhex("a4" * 32)

STAKE = C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x66]) * 28),)),)))
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
SCRIPT_ADDR_STAKED = C.Constr(0, (C.Constr(1, (C.b(SH),)), STAKE))
PUB = lambda k: C.ledger_address(k)
PUB_STAKED = lambda k: C.Constr(0, (C.pubkey_credential(k), STAKE))
NODATUM = C.Constr(0, ())
inline = lambda d: C.Constr(2, (d,))
HASHED = C.Constr(1, (C.b(bytes([9]) * 32),))
Sc = collections.namedtuple("Sc", "c d r")


def value(lovelace, *toks):
    m = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, entries in toks:
        m.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in entries))))
    return C.Map(tuple(m))


def camp_value(lovelace=2_000_000, qty=1, extra=False, none=False):
    if none:
        return value(lovelace)
    ents = [(NFT, qty)] + ([(b"X", 1)] if extra else [])
    return value(lovelace, (SH, ents))


def don_value(lovelace, qty=1, extra=False, none=False):
    if none:
        return value(lovelace)
    ents = [(b"", qty)] + ([(b"x", 1)] if extra else [])
    return value(lovelace, (DPOL, ents))


def campaign(total=GOAL, goal=GOAL, rec=REC, dl=DL, wd=0, dpol=DPOL):
    return C.Constr(0, (C.i(total), C.i(goal), C.b(rec), C.i(dl), C.i(wd), C.b(dpol)))


def donation(donor, amount):
    return C.Constr(0, (C.b(donor), C.i(amount)))


def txin(txid, idx, addr, val, datum):
    return (txid, idx, C.Constr(0, (C.tx_out_ref(txid, idx), C.Constr(0, (addr, val, datum, C.nothing())))))


def txout(addr, val, datum=NODATUM):
    return C.Constr(0, (addr, val, datum, C.nothing()))


def camp_in(d=None, addr=SCRIPT_ADDR, val=None, dat="inline"):
    d = campaign() if d is None else d
    dd = inline(d) if dat == "inline" else (HASHED if dat == "hash" else NODATUM)
    return txin(CAMP_TX, 0, addr, camp_value() if val is None else val, dd)


DA_IN = txin(DA_TX, 0, SCRIPT_ADDR, don_value(4_000_000), inline(donation(DON1, 4_000_000)))
DB_IN = txin(DB_TX, 0, SCRIPT_ADDR, don_value(6_000_000), inline(donation(DON2, 6_000_000)))
RA_IN = txin(DA_TX, 0, SCRIPT_ADDR, don_value(5_000_000), inline(donation(DON1, 4_000_000)))
RB_IN = txin(DB_TX, 0, SCRIPT_ADDR, don_value(7_000_000), inline(donation(DON2, 6_000_000)))
WALLET_IN = txin(WAL_TX, 1, PUB(STR), value(5_000_000), NODATUM)

IV = lambda lo: C.interval_half_open(lo, lo + 1_000_000)
HO = lambda lo, hi: C.interval_half_open(lo, hi)
BEFORE = HO(DL - 2_000_000, DL - 1_000_000)
OPEN_LO = lambda t: C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(t), False), C.bound(C.finite(t + 1_000_000), False)))
NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1_000_000), False)))

li = lambda *xs: C.List(tuple(C.i(x) for x in xs))
CREATE = C.Constr(0, (C.i(GOAL), C.b(REC), C.i(DL)))
DONATE = lambda amt, ci, co, do: C.Constr(1, (C.i(amt), C.i(ci), C.i(co), C.i(do)))
WITHDRAW = lambda ci, co, ro, dis: C.Constr(2, (C.i(ci), C.i(co), C.i(ro), li(*dis)))
RECLAIM = lambda ci, co, dis, ros: C.Constr(3, (C.i(ci), C.i(co), li(*dis), li(*ros)))
R4 = C.Constr(4, ())
R_INT = C.i(5)
MINTV = lambda pol, tok, q: C.mint_value(pol, tok, q)
BURN2 = MINTV(DPOL, b"", -2)
BURN1 = MINTV(DPOL, b"", -1)
MINT1 = MINTV(DPOL, b"", 1)


def mk(red, ins, own, outs=(), signers=(), validity=None, mint=None, si=0, purpose=None):
    """Spend of ins[own]; the script-info datum is that input's own inline
    datum unless `si` overrides it (None = datum-less)."""
    txid, idx, data = ins[own]
    dtm = data.fields[1].fields[2]
    d_in = dtm.fields[0] if dtm.tag == 2 else None
    sd = d_in if si == 0 else si
    if purpose is not None:
        sd = None
    info = C.tx_info(inputs=[x[2] for x in ins], outputs=list(outs),
                     signatories=list(signers), mint=mint,
                     validity=validity if validity is not None else IV(5))
    sp = purpose if purpose is not None else C.spending_script_info(txid, idx, sd)
    return Sc(C.script_context(info, red, sp), sd, red)


def donate(amount=3_000_000, camp=None, ci=0, co=0, do=1, new=None, don_out=None,
           mint=MINT1, validity=BEFORE, ins=None, own=0, red=None, signers=(DON1,)):
    camp = campaign(0) if camp is None else camp
    cin = camp_in(camp)
    new = campaign(amount) if new is None else new
    outs = [txout(SCRIPT_ADDR, camp_value(), inline(new) if new is not NODATUM and new is not HASHED else new),
            txout(SCRIPT_ADDR, don_value(amount), inline(donation(DON1, amount))) if don_out is None else don_out]
    red = DONATE(amount, ci, co, do) if red is None else red
    return mk(red, [cin] if ins is None else ins, own, outs, signers, validity, mint)


def withdraw(camp=None, don=(DA_IN, DB_IN), dis=(1, 2), ci=0, co=-1, ro=0, outs=None,
             signers=(REC,), validity=None, mint=BURN2, own=0, cin=None, red=None, si=0):
    camp = campaign() if camp is None else camp
    cin = cin or camp_in(camp)
    red = WITHDRAW(ci, co, ro, dis) if red is None else red
    outs = [txout(PUB(REC), C.ada_value(10_000_000))] if outs is None else outs
    return mk(red, [cin] + list(don), own, outs, signers,
              validity if validity is not None else IV(DL + 1), mint, si)


def reclaim(camp=None, don=(RA_IN, RB_IN), dis=(1, 2), ros=(0, 1), ci=0, co=-1, outs=None,
            validity=None, mint=BURN2, own=0, cin=None):
    camp = campaign(GOAL, 2 * GOAL) if camp is None else camp
    cin = cin or camp_in(camp)
    red = RECLAIM(ci, co, dis, ros)
    outs = [txout(PUB(DON1), C.ada_value(5_000_000)), txout(PUB(DON2), C.ada_value(7_000_000))] if outs is None else outs
    return mk(red, [cin] + list(don), own, outs, (),
              validity if validity is not None else IV(DL + 1), mint)


def camp_out(d, val=None, addr=SCRIPT_ADDR):
    return txout(addr, camp_value() if val is None else val, d if d in (NODATUM, HASHED) else inline(d))


S01 = donate()
S02 = donate(ins=[WALLET_IN, camp_in(campaign(0))], own=1, ci=1)
S03 = donate(signers=())
S04 = donate(validity=HO(DL - 1_000_000, DL))
S05 = donate(validity=IV(DL))
S06 = donate(amount=0)
S07 = donate(new=campaign(4_000_000))
S08 = donate(new=campaign(3_000_000, goal=GOAL + 1))
S09 = donate(new=HASHED)
S10 = donate(co=5)
S11 = donate(don_out=txout(PUB(STR), don_value(3_000_000), inline(donation(DON1, 3_000_000))))
S12 = donate(don_out=txout(SCRIPT_ADDR_STAKED, don_value(3_000_000), inline(donation(DON1, 3_000_000))))
S13 = donate(don_out=txout(SCRIPT_ADDR, don_value(2_999_999), inline(donation(DON1, 3_000_000))))
S14 = donate(mint=None)
S15 = donate(mint=MINTV(DPOL, b"", 2))
S16 = donate(mint=MINTV(OTHER_POL, b"", 1))
S17 = donate(don_out=txout(SCRIPT_ADDR, value(3_000_000), inline(donation(DON1, 3_000_000))))
S18 = donate(don_out=txout(SCRIPT_ADDR, don_value(3_000_000), inline(donation(DON1, 2_000_000))))
S19 = donate(don_out=txout(SCRIPT_ADDR, don_value(3_000_000), NODATUM))
S20 = donate(ins=[camp_in(campaign(0)), WALLET_IN], ci=1)
S21 = donate(ins=[camp_in(campaign(0), addr=PUB(STR))])
S22 = donate(ins=[camp_in(campaign(0), dat="hash")])
S23 = withdraw()
S24 = withdraw(don=(DA_IN,), dis=(1,), co=1, outs=[txout(PUB(REC), C.ada_value(4000000)), camp_out(campaign(wd=4_000_000))], mint=BURN1)
S25 = withdraw(validity=OPEN_LO(DL))
S26 = withdraw(validity=IV(DL))
S27 = withdraw(validity=NEGINF)
S28 = withdraw(camp=campaign(9_000_000))
S29 = withdraw(signers=(STR,))
S30 = withdraw(dis=(2, 1))
S31 = withdraw(dis=(1, 1), mint=MINTV(DPOL, b"", -2))
S32 = withdraw(outs=[txout(PUB(STR), C.ada_value(10000000))])
S33 = withdraw(outs=[txout(PUB_STAKED(REC), C.ada_value(10000000))])
S34 = withdraw(outs=[txout(PUB(REC), C.ada_value(9999999))])
S35 = withdraw(mint=None)
S36 = withdraw(mint=BURN1)
S37 = withdraw(don=(txin(DA_TX, 0, SCRIPT_ADDR, don_value(4_000_000, none=True), inline(donation(DON1, 4_000_000))), DB_IN))
S38 = withdraw(don=(txin(DA_TX, 0, SCRIPT_ADDR, don_value(4_000_000, qty=2), inline(donation(DON1, 4_000_000))), DB_IN))
S39 = withdraw(don=(txin(DA_TX, 0, SCRIPT_ADDR, don_value(4_000_000, extra=True), inline(donation(DON1, 4_000_000))), DB_IN))
S40 = withdraw(don=(DA_IN,), dis=(1,), co=1, outs=[txout(PUB(REC), C.ada_value(4000000)), camp_out(campaign(wd=3_000_000))], mint=BURN1)
S41 = withdraw(don=(DA_IN,), dis=(1,), co=1, outs=[txout(PUB(REC), C.ada_value(4000000)), camp_out(campaign(wd=4_000_000), val=camp_value(none=True))], mint=BURN1)
S42 = withdraw(don=(DA_IN,), dis=(1,), co=1, outs=[txout(PUB(REC), C.ada_value(4000000)), camp_out(HASHED)], mint=BURN1)
S43 = withdraw(don=(DA_IN,), dis=(1,), co=9, outs=[txout(PUB(REC), C.ada_value(4000000)), camp_out(campaign(wd=4_000_000))], mint=BURN1)
S44 = withdraw(cin=camp_in(val=camp_value(none=True)))
S45 = withdraw(cin=camp_in(val=camp_value(extra=True)))
S46 = withdraw(cin=camp_in(val=camp_value(qty=2)))
S47 = withdraw(cin=camp_in(addr=PUB(STR)))
S48 = withdraw(ro=9)
S49 = withdraw(ci=9)
S50 = withdraw(own=1)
S51 = withdraw(own=1, dis=(2,))
S52 = withdraw(own=1, dis=(9, 1))
S53 = withdraw(own=1, dis=(1, 9))
S54 = withdraw(si=None)
S55 = withdraw(si=C.i(3))
S56 = withdraw(cin=camp_in(C.Constr(1, campaign().fields)))
S57 = withdraw(cin=camp_in(C.Constr(0, campaign().fields + (C.i(0),))))
S58 = withdraw(red=C.Constr(2, (C.i(0), C.i(-1), C.i(0), li(1, 2), C.i(0))))
S59 = reclaim()
S60 = reclaim(dis=(2,), ros=(0,), co=1, outs=[txout(PUB(DON2), C.ada_value(7000000)), camp_out(campaign(GOAL, 2 * GOAL, wd=6_000_000))], mint=BURN1)
S61 = reclaim(outs=[txout(PUB(DON2), C.ada_value(7000000)), txout(PUB(DON1), C.ada_value(5000000))], ros=(1, 0))
S62 = reclaim(validity=OPEN_LO(DL))
S63 = reclaim(camp=campaign(GOAL, GOAL))
S64 = reclaim(validity=IV(DL))
S65 = reclaim(dis=(2, 1), ros=(0, 1))
S66 = reclaim(ros=(0,))
S67 = reclaim(ros=(0, 0))
S68 = reclaim(outs=[txout(PUB(DON2), C.ada_value(5000000)), txout(PUB(DON2), C.ada_value(7000000))])
S69 = reclaim(outs=[txout(PUB(DON1), C.ada_value(5000001)), txout(PUB(DON2), C.ada_value(7000000))])
S70 = reclaim(outs=[txout(PUB(DON1), C.ada_value(4999999)), txout(PUB(DON2), C.ada_value(7000000))])
S71 = reclaim(don=(txin(DA_TX, 0, SCRIPT_ADDR, don_value(5_000_000), HASHED), RB_IN))
S72 = reclaim(mint=None)
S73 = reclaim(dis=(2,), ros=(0,), co=1, outs=[txout(PUB(DON2), C.ada_value(7000000)), camp_out(campaign(GOAL, 2 * GOAL, wd=5_000_000))], mint=BURN1)
S74 = reclaim(dis=(2,), ros=(0,), co=1, outs=[txout(PUB(DON2), C.ada_value(7000000)), camp_out(campaign(GOAL, 2 * GOAL, wd=6_000_000), val=camp_value(none=True))], mint=BURN1)
S75 = reclaim(don=(RA_IN, txin(DB_TX, 0, SCRIPT_ADDR, don_value(7_000_000), inline(donation(DON2, 5_000_000)))), co=9)
S76 = reclaim(ros=(0, 9))
S77 = reclaim(dis=(1, 9))
S78 = reclaim(cin=camp_in(campaign(GOAL, 2 * GOAL), val=camp_value(none=True)))
S79 = reclaim(own=1)
S80 = reclaim(own=1, dis=(2,), ros=(1,))
S81 = mk(CREATE, [camp_in()], 0, [], (REC,))
S82 = mk(R4, [camp_in()], 0)
S83 = mk(R_INT, [camp_in()], 0)
S84 = mk(WITHDRAW(0, -1, 0, [1]), [camp_in(), DA_IN], 0, [], (REC,), purpose=C.rewarding_script_info())
S85 = mk(WITHDRAW(0, -1, 0, [1]), [camp_in(), DA_IN], 0, [], (REC,), purpose=C.certifying_script_info())
S86 = mk(WITHDRAW(0, -1, 0, [1]), [camp_in()], 0, [], (), mint=MINTV(SH, NFT, -1), purpose=C.minting_script_info(SH))
S87 = mk(RECLAIM(0, -1, [1], [0]), [camp_in()], 0, [], (), purpose=C.minting_script_info(SH))
S88 = mk(DONATE(1, 0, 0, 1), [camp_in()], 0, [], (), mint=MINTV(SH, NFT, 1), purpose=C.minting_script_info(SH))

cases = [
    ("donate valid", S01.c, S01.d, S01.r, "accept", "accept"),  # Crowdfunding.scala:262-283 Donate happy path (:367-431)
    ("donate wallet input first", S02.c, S02.d, S02.r, "accept", "accept"),  # Crowdfunding.scala:263-264 inputs.at(campaignInputIdx)
    ("donate no signers needed", S03.c, S03.d, S03.r, "accept", "accept"),  # Crowdfunding.scala:367-431 no signature leg
    ("donate upper bound open at deadline", S04.c, S04.d, S04.r, "accept", "accept"),  # Crowdfunding.scala:376-379 isEntirelyBefore open bound <= time
    ("donate validity reaches the deadline", S05.c, S05.d, S05.r, "reject", "reject"),  # Crowdfunding.scala:376-379 isEntirelyBefore
    ("donate amount zero", S06.c, S06.d, S06.r, "reject", "reject"),  # Crowdfunding.scala:382 amount > 0
    ("donate new total wrong", S07.c, S07.d, S07.r, "reject", "reject"),  # Crowdfunding.scala:399 expected datum totalSum + amount
    ("donate goal changed in output datum", S08.c, S08.d, S08.r, "reject", "reject"),  # Crowdfunding.scala:399 only totalSum may change
    ("donate campaign output datum hash", S09.c, S09.d, S09.r, "reject", "reject"),  # Crowdfunding.scala:386-388 inline datum required
    ("donate campaign output index out of range", S10.c, S10.d, S10.r, "reject", "reject"),  # Crowdfunding.scala:385 outputs.at
    ("donate donation output at a pubkey", S11.c, S11.d, S11.r, "reject", "reject"),  # Crowdfunding.scala:403-406 address == fromScriptHash
    ("donate donation output with a stake part", S12.c, S12.d, S12.r, "reject", "reject"),  # Crowdfunding.scala:403-406 fromScriptHash has no stake part
    ("donate donation output lovelace below amount", S13.c, S13.d, S13.r, "reject", "reject"),  # Crowdfunding.scala:407-410 lovelace >= amount
    ("donate nothing minted", S14.c, S14.d, S14.r, "reject", "reject"),  # Crowdfunding.scala:414-417 quantityOf == 1
    ("donate two tokens minted", S15.c, S15.d, S15.r, "reject", "reject"),  # Crowdfunding.scala:414-417 quantityOf == 1
    ("donate token of another policy minted", S16.c, S16.d, S16.r, "reject", "reject"),  # Crowdfunding.scala:414-417 donation policy from the datum
    ("donate token missing from donation output", S17.c, S17.d, S17.r, "reject", "reject"),  # Crowdfunding.scala:418-421 token in the donation output
    ("donate donation datum amount wrong", S18.c, S18.d, S18.r, "reject", "reject"),  # Crowdfunding.scala:427-430 DonationDatum amount
    ("donate donation output without datum", S19.c, S19.d, S19.r, "reject", "reject"),  # Crowdfunding.scala:431 inline DonationDatum required
    ("donate input index is not the spent input", S20.c, S20.d, S20.r, "reject", "reject"),  # Crowdfunding.scala:263-264 input.outRef == txOutRef
    ("donate campaign input at a pubkey", S21.c, S21.d, S21.r, "reject", "reject"),  # Crowdfunding.scala:266-274 script credential required
    ("donate campaign input datum hash", S22.c, S22.d, S22.r, "reject", "reject"),  # Crowdfunding.scala:266-274 inline datum required
    ("withdraw full valid", S23.c, S23.d, S23.r, "accept", "accept"),  # Crowdfunding.scala:285-316 Withdraw full payout (:485-487)
    ("withdraw partial valid", S24.c, S24.d, S24.r, "accept", "accept"),  # Crowdfunding.scala:489-505 partial withdrawal
    ("withdraw open lower bound at deadline", S25.c, S25.d, S25.r, "accept", "accept"),  # Crowdfunding.scala:443-446 isEntirelyAfter open bound <= time
    ("withdraw lower bound = deadline", S26.c, S26.d, S26.r, "reject", "reject"),  # Crowdfunding.scala:443-446 isEntirelyAfter closed bound strict
    ("withdraw lower bound NegInf", S27.c, S27.d, S27.r, "reject", "reject"),  # Crowdfunding.scala:443-446 non-finite bound fails
    ("withdraw goal not reached", S28.c, S28.d, S28.r, "reject", "reject"),  # Crowdfunding.scala:449-452 totalSum >= goal
    ("withdraw recipient unsigned", S29.c, S29.d, S29.r, "reject", "reject"),  # Crowdfunding.scala:455-458 recipient must sign
    ("withdraw indices descending", S30.c, S30.d, S30.r, "reject", "reject"),  # Crowdfunding.scala:461 requireStrictlyAscending
    ("withdraw duplicate indices", S31.c, S31.d, S31.r, "reject", "reject"),  # Crowdfunding.scala:625-631 strictly ascending
    ("withdraw payout to a stranger", S32.c, S32.d, S32.r, "reject", "reject"),  # Crowdfunding.scala:471-474 address == fromPubKeyHash(recipient)
    ("withdraw payout with a stake part", S33.c, S33.d, S33.r, "reject", "reject"),  # Crowdfunding.scala:471-474 fromPubKeyHash has no stake part
    ("withdraw payout below the total", S34.c, S34.d, S34.r, "reject", "reject"),  # Crowdfunding.scala:475-478 lovelace >= totalWithdrawn
    ("withdraw tokens not burned", S35.c, S35.d, S35.r, "reject", "reject"),  # Crowdfunding.scala:669-672 all donation tokens burned
    ("withdraw one of two tokens burned", S36.c, S36.d, S36.r, "reject", "reject"),  # Crowdfunding.scala:669-672 all donation tokens burned
    ("withdraw donation input without a token", S37.c, S37.d, S37.r, "reject", "reject"),  # Crowdfunding.scala:659-667 exactly one donation token
    ("withdraw donation input token quantity 2", S38.c, S38.d, S38.r, "reject", "reject"),  # Crowdfunding.scala:661-665 quantity one
    ("withdraw donation input with a second token type", S39.c, S39.d, S39.r, "reject", "reject"),  # Crowdfunding.scala:661-665 tokens.size == 1
    ("withdraw partial output datum wrong", S40.c, S40.d, S40.r, "reject", "reject"),  # Crowdfunding.scala:503 only withdrawn may change
    ("withdraw partial output without the NFT", S41.c, S41.d, S41.r, "reject", "reject"),  # Crowdfunding.scala:505 NFT preserved
    ("withdraw partial output datum hash", S42.c, S42.d, S42.r, "reject", "reject"),  # Crowdfunding.scala:491-493 inline datum required
    ("withdraw partial output index out of range", S43.c, S43.d, S43.r, "reject", "reject"),  # Crowdfunding.scala:490 outputs.at
    ("withdraw campaign input without the NFT", S44.c, S44.d, S44.r, "reject", "reject"),  # Crowdfunding.scala:304 verifyCampaignNftPresent
    ("withdraw campaign input with two NFT types", S45.c, S45.d, S45.r, "reject", "reject"),  # Crowdfunding.scala:612-618 exactly one NFT type
    ("withdraw campaign input NFT quantity 2", S46.c, S46.d, S46.r, "reject", "reject"),  # Crowdfunding.scala:612-618 quantity one
    ("withdraw campaign input at a pubkey", S47.c, S47.d, S47.r, "reject", "reject"),  # Crowdfunding.scala:296-307 script credential required
    ("withdraw recipient output index out of range", S48.c, S48.d, S48.r, "reject", "reject"),  # Crowdfunding.scala:470 outputs.at
    ("withdraw campaign input index out of range", S49.c, S49.d, S49.r, "reject", "reject"),  # Crowdfunding.scala:291 inputs.at
    ("withdraw spend of a listed donation UTxO", S50.c, S50.d, S50.r, "accept", "accept"),  # Crowdfunding.scala:317-322 donation UTxO listed
    ("withdraw spend of an unlisted donation UTxO", S51.c, S51.d, S51.r, "reject", "reject"),  # Crowdfunding.scala:319-322 donation UTxO must be listed
    ("withdraw listed donation after an out-of-range index", S52.c, S52.d, S52.r, "reject", "reject"),  # Crowdfunding.scala:319-321 inputs.at(idx) fails first
    ("withdraw listed donation before an out-of-range index", S53.c, S53.d, S53.r, "accept", "accept"),  # Crowdfunding.scala:319-321 exists stops at the first match
    ("withdraw script-info datum none", S54.c, S54.d, S54.r, "accept", "accept"),  # Crowdfunding.scala:256 datum ignored
    ("withdraw script-info datum integer", S55.c, S55.d, S55.r, "accept", "accept"),  # Crowdfunding.scala:256 datum ignored
    ("withdraw campaign datum with constructor tag 1", S56.c, S56.d, S56.r, "accept", "reject"),  # Crowdfunding.scala:33-41 derived FromData ignores the datum tag; artifact decodes tag 0 only
    ("withdraw campaign datum with a seventh field", S57.c, S57.d, S57.r, "accept", "accept"),  # Crowdfunding.scala:33-41 derived FromData ignores trailing fields; CampaignDatum is declared OPEN (Wave 3d-2)
    ("withdraw redeemer with a trailing field", S58.c, S58.d, S58.r, "accept", "reject"),  # Crowdfunding.scala:76-129 derived FromData ignores trailing fields; artifact decodes arity 4 exactly
    ("reclaim full valid", S59.c, S59.d, S59.r, "accept", "accept"),  # Crowdfunding.scala:324-355 Reclaim full refund (:585-587)
    ("reclaim partial valid", S60.c, S60.d, S60.r, "accept", "accept"),  # Crowdfunding.scala:589-605 partial reclaim
    ("reclaim reclaimer indices swapped", S61.c, S61.d, S61.r, "accept", "accept"),  # Crowdfunding.scala:548-578 distinct indices, any order
    ("reclaim open lower bound at deadline", S62.c, S62.d, S62.r, "accept", "accept"),  # Crowdfunding.scala:517-520 isEntirelyAfter open bound <= time
    ("reclaim goal reached", S63.c, S63.d, S63.r, "reject", "reject"),  # Crowdfunding.scala:523-526 totalSum < goal
    ("reclaim lower bound = deadline", S64.c, S64.d, S64.r, "reject", "reject"),  # Crowdfunding.scala:517-520 isEntirelyAfter closed bound strict
    ("reclaim donation indices descending", S65.c, S65.d, S65.r, "reject", "reject"),  # Crowdfunding.scala:529 requireStrictlyAscending
    ("reclaim fewer reclaimer outputs than donations", S66.c, S66.d, S66.r, "reject", "reject"),  # Crowdfunding.scala:544-547 equal lengths
    ("reclaim duplicate reclaimer index", S67.c, S67.d, S67.r, "reject", "reject"),  # Crowdfunding.scala:548 requireDistinct
    ("reclaim payout to the wrong donor", S68.c, S68.d, S68.r, "reject", "reject"),  # Crowdfunding.scala:567-570 address == fromPubKeyHash(donor)
    ("reclaim payout above the utxo lovelace", S69.c, S69.d, S69.r, "reject", "reject"),  # Crowdfunding.scala:572-575 exact lovelace
    ("reclaim payout below the utxo lovelace", S70.c, S70.d, S70.r, "reject", "reject"),  # Crowdfunding.scala:572-575 exact lovelace
    ("reclaim donation input datum hash", S71.c, S71.d, S71.r, "reject", "reject"),  # Crowdfunding.scala:557-559 inline DonationDatum required
    ("reclaim tokens not burned", S72.c, S72.d, S72.r, "reject", "reject"),  # Crowdfunding.scala:580-581 donation tokens burned
    ("reclaim partial output datum wrong", S73.c, S73.d, S73.r, "reject", "reject"),  # Crowdfunding.scala:603 only withdrawn may change
    ("reclaim partial output without the NFT", S74.c, S74.d, S74.r, "reject", "reject"),  # Crowdfunding.scala:605 NFT preserved
    ("reclaim datum amounts below the total", S75.c, S75.d, S75.r, "reject", "reject"),  # Crowdfunding.scala:584-590 partial branch outputs.at
    ("reclaim reclaimer output index out of range", S76.c, S76.d, S76.r, "reject", "reject"),  # Crowdfunding.scala:566 outputs.at
    ("reclaim donation input index out of range", S77.c, S77.d, S77.r, "reject", "reject"),  # Crowdfunding.scala:554 inputs.at
    ("reclaim campaign input without the NFT", S78.c, S78.d, S78.r, "reject", "reject"),  # Crowdfunding.scala:343 verifyCampaignNftPresent
    ("reclaim spend of a listed donation UTxO", S79.c, S79.d, S79.r, "accept", "accept"),  # Crowdfunding.scala:356-361 donation UTxO listed
    ("reclaim spend of an unlisted donation UTxO", S80.c, S80.d, S80.r, "reject", "reject"),  # Crowdfunding.scala:358-361 donation UTxO must be listed
    ("create redeemer on a spend", S81.c, S81.d, S81.r, "reject", "reject"),  # Crowdfunding.scala:363-364 Create is mint-only
    ("redeemer Constr 4", S82.c, S82.d, S82.r, "reject", "reject"),  # Crowdfunding.scala:76-129 no such action
    ("redeemer integer", S83.c, S83.d, S83.r, "reject", "reject"),  # Crowdfunding.scala:76-129 to[Action] on a non-Constr
    ("withdraw under rewarding purpose", S84.c, S84.d, S84.r, "reject", "reject"),  # Crowdfunding.scala:253 Validator default handlers fail
    ("withdraw under certifying purpose", S85.c, S85.d, S85.r, "reject", "reject"),  # Crowdfunding.scala:253 Validator default handlers fail
    ("mint purpose Withdraw redeemer burning the campaign NFT", S86.c, S86.d, S86.r, "accept", "reject"),  # Crowdfunding.scala:679-684 non-Create mint falls to handleBurn (:768-776); artifact is SPENDING only
    ("mint purpose Reclaim redeemer with nothing minted", S87.c, S87.d, S87.r, "accept", "reject"),  # Crowdfunding.scala:768-776 forall over an empty token map; artifact is SPENDING only
    ("mint purpose Donate redeemer minting under the policy", S88.c, S88.d, S88.r, "reject", "reject"),  # Crowdfunding.scala:773-776 only burning is allowed
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
