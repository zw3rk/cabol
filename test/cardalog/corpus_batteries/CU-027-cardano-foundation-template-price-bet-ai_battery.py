# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-027-cardano-foundation-template-price-bet-ai
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : pricebet/onchain/aiken/validators/bet.ak
#   fetched blob sha: bffb8523287ec1fa17ec305aa52d244b9b0cbff0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters). Join/Win/Timeout semantics live in
# the lib module lib/price_bet.ak at the same pinned commit (blob read at
# cbc86fc5: lib/price_bet.ak, lib/oracle_datum.ak); bet.ak is the thin entry.
# SOURCE COPY: v0.2.0 open-world artifact (w3a): Join leg exact; Win and
# Timeout fail-closed.
# WIRE SHAPE (verified row-by-row against bet.ak and lib/price_bet.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PriceBetDatum{owner, player: Option<VKH>, oracle_vkh, target_rate, deadline, bet_amount}
#     = Constr 0 [bytes, Option, bytes, int, int, int] (lib/price_bet.ak:19-26; None = Constr 1 [], Some = Constr 0 [x]); entry takes Option<PriceBetDatum> (bet.ak:10)
#   redeemer: PriceBetRedeemer Join | Win | Timeout = Constr 0 | 1 | 2 [] (lib/price_bet.ak:28-32; bet.ak:11)
#   accept rules: Join (price_bet.ak:53-84), Win (:91-138), Timeout (:143-165); missing datum rejects (bet.ak:15)
# WIRE-DATUM: Constr(tags=0;arity=6) | Constr(tags=0;arity=5) | none @ bet.ak:10
# WIRE-REDEEMER: Constr(tags=0..3;arity=0) @ bet.ak:11
#   row 1: bet.ak:15-16 (valid Join: both ACCEPT)
#   row 2: bet.ak:15-16 (Join, open upper bound exactly the deadline: both ACCEPT)
#   row 3: bet.ak:15-16 (Join, pot exactly twice the stake: both ACCEPT)
#   row 4: bet.ak:15-16 (Join, pot below twice the stake: both REJECT)
#   row 5: bet.ak:15-16 (Join, open upper bound deadline+1: both REJECT)
#   row 6: bet.ak:15-16 (Join, no finite upper bound: both REJECT)
#   row 7: bet.ak:15-16 (Join, signer is not the new player: both REJECT)
#   row 8: bet.ak:15-16 (Join, player not set in new datum: both REJECT)
#   row 9: bet.ak:15-16 (Join, owner changed: both REJECT)
#   row 10: bet.ak:15-16 (Join, deadline changed: both REJECT)
#   row 11: bet.ak:15-16 (Join, spent datum already has a player: both REJECT)
#   row 12: bet.ak:15-16 (Join, two script outputs: both REJECT)
#   row 13: bet.ak:15-16 (Join, no script output: both REJECT)
#   row 14: bet.ak:15-16 (Join, continuing output without inline datum: both REJECT)
#   row 15: bet.ak:15 (missing datum: both REJECT)
#   row 16: bet.ak:11 (redeemer tag 3: both REJECT)
#   row 17: bet.ak:15-16 (Timeout, owner reclaims past deadline with full payout: both ACCEPT)
#   row 18: bet.ak:15-16 (Timeout, lower bound exactly the deadline: both REJECT)
#   row 19: bet.ak:15-16 (Timeout, owner does not sign: both REJECT)
#   row 20: bet.ak:15-16 (Win, price clears target with fresh oracle: both ACCEPT)
#   row 21: bet.ak:15-16 (Join, bet address carries a stake credential on input and output: source ACCEPT; artifact REJECT: disclosed)
#   row 22: bet.ak:15-16 (Join, closed upper bound exactly the deadline: source ACCEPT; artifact REJECT: disclosed)
#   row 23: price_bet.ak:130 (Win, price 40 below the 50 target: both REJECT)
#   row 24: price_bet.ak:108 (Win, no oracle reference input: both REJECT)
#   row 25: price_bet.ak:94 (Win, stranger signs instead of the player: both REJECT)
#   row 26: price_bet.ak:119-122 (Win, payout 199 below the 200 pot: both REJECT)
#   row 27: price_bet.ak:92 (Win, spent datum player None: both REJECT)
#   row 28: price_bet.ak:155-158 (Timeout, payout 199 below the 200 pot: both REJECT)
"""Battery CU-027-cardano-foundation-template-price-bet-ai (PARTIAL: rows 21-22 disclosed).

Oracle: the pinned price-bet source @ cbc86fc5: validators/bet.ak (entry,
`expect Some(datum)`) over lib/price_bet.ak (validate_bet; the lib file and
lib/oracle_datum.ak were read at the same pinned commit and are cited by
line in the row notes below). The Join leg (price_bet.ak:53-84) is expressed
exactly on its wire shape: player None in the spent datum, unique continuing
output with an inline PriceBetDatum identical except player = Some(P), P
signs, pot >= 2 * bet_amount, finite upper bound <= deadline. Rows 1-16 and
18-19 match.

Timeout (price_bet.ak:143-165) is expressed: lower bound strictly past the
deadline, owner signs, payout to the owner's stake-less key address covering
the pot summed over the inputs at the own script hash. Win (price_bet.ak:91-138)
is expressed: player signs, oracle reference input with the datum script hash
as payment credential and a GenericData price map, price >= target, oracle
expiry and bet deadline fences, payout to the player's key address covering
the pot sum. Rows 17 and 20 now match; rows 23-28 are new Win/Timeout reject
rows, all matching.

Disclosed rows (artifact REJECTS what the source ACCEPTS; fail-closed):
  row 21: a bet address carrying a stake credential. The artifact accepts only
    the stake-less script address because the spent input's own address is
    not readable; the source compares whole addresses (:58-60).
  row 22: Join with a CLOSED upper bound exactly equal to the deadline. The
    source compares the raw bound (:80, <= deadline); the strictest library
    fence (validity_ends_before) rejects a closed bound at the deadline.
    Chosen because the looser fence also accepts an open bound at deadline+1,
    which the source rejects (an over-accept).
Open-boundary approximation (unwitnessed by the battery): the fences compare
the effective bound while the source compares the raw bound, so an OPEN bound
exactly at the boundary value decides differently on Win (:124-127, :133-136),
Timeout (:145-148, open lower at the deadline) and Join. Closed bounds are
exact everywhere. No witnessed over-accept (source REJECT / artifact ACCEPT)
row exists; rows 23-28 pin the Win/Timeout reject legs.
Row notes (lib/price_bet.ak lines): 1 :53-84, 2 :80, 3 :76, 4 :76, 5 :80,
6 :81, 7 :70, 8 :67, 9 :71, 10 :74, 11 :54, 12 :61, 13 :61, 14 :63,
15 bet.ak:15, 16 bet.ak:11, 17 :143-165, 18 :146, 19 :150, 20 :91-138,
23 :130, 24 :108, 25 :94, 26 :119-122, 27 :92, 28 :155-158.
28 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-027-cardano-foundation-template-price-bet-ai"
TAG = "cu027"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("11" * 28)
OWNER2 = bytes.fromhex("12" * 28)
ORACLE = bytes.fromhex("22" * 28)
ORACLE2 = bytes.fromhex("23" * 28)
PLAYER = bytes.fromhex("33" * 28)
OTHER = bytes.fromhex("44" * 28)
SCRIPT = bytes.fromhex("dd" * 28)
OTHER_SCRIPT = bytes.fromhex("de" * 28)
STAKE = bytes.fromhex("5a" * 28)
TXID = bytes.fromhex("aa" * 32)
DEADLINE = 1000
RATE = 50
AMOUNT = 100
NONE = C.Constr(1, ())
NOTHING = C.Constr(1, ())


def some(x):
    return C.Constr(0, (C.b(x),))


def bet(owner=OWNER, player=NONE, oracle=ORACLE, rate=RATE, deadline=DEADLINE, amount=AMOUNT):
    return C.Constr(0, (C.b(owner), player, C.b(oracle), C.i(rate), C.i(deadline), C.i(amount)))


JOIN = C.Constr(0, ())
WIN = C.Constr(1, ())
TIMEOUT = C.Constr(2, ())
DATUM = bet()
JOINED = bet(player=some(PLAYER))


def interval(lo=None, lo_closed=True, hi=None, hi_closed=False):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def addr(h=SCRIPT, stake=False):
    st = (C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(STAKE),)),)),)) if stake else NOTHING)
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def ada(n):
    return C.ada_value(n)


def txout(a, val, datum=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (a, val, od, NOTHING))


def txin(index, out):
    return C.Constr(0, (C.tx_out_ref(TXID, index), out))


def ctx(datum, redeemer, outputs, signers, validity, stake=False, reference_inputs=(), purpose=None):
    own = txin(0, txout(addr(stake=stake), ada(200), datum))
    info = C.tx_info(inputs=[own], outputs=list(outputs), signatories=list(signers),
                     validity=validity, tx_id=TXID, reference_inputs=list(reference_inputs))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


GOOD_HI = interval(0, True, 900, False)
CONT = txout(addr(), ada(200), JOINED)


def join_case(name, orig, art, cite, datum=DATUM, outs=None, signers=(PLAYER,), validity=GOOD_HI,
              stake=False, redeemer=JOIN):
    outputs = outs if outs is not None else [CONT]
    return (name, ctx(datum, redeemer, outputs, signers, validity, stake=stake),
            datum, redeemer, orig, art, cite)


def oracle_datum_at(price, expiry=2000):
    return C.Constr(0, (C.Constr(2, (C.Map(((C.i(0), C.i(price)), (C.i(1), C.i(500)), (C.i(2), C.i(expiry)))),)),))


def oracle_ref_at(price, expiry=2000):
    return C.Constr(0, (C.tx_out_ref(bytes.fromhex("bb" * 32), 0),
                        txout(addr(ORACLE), ada(2_000_000), oracle_datum_at(price, expiry))))


oracle_datum = oracle_datum_at(60)
oracle_ref = oracle_ref_at(60)
oracle_ref_40 = oracle_ref_at(40)
WIN_DATUM = bet(player=some(PLAYER))

cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    join_case("Join valid (pot 200 = 2*100, upper 900 < deadline 1000)", "accept", "accept", "price_bet.ak:53-84"),
    join_case("Join open upper bound exactly the deadline", "accept", "accept", "price_bet.ak:80",
              validity=interval(0, True, DEADLINE, False)),
    join_case("Join pot exactly 2 * bet_amount", "accept", "accept", "price_bet.ak:76",
              outs=[txout(addr(), ada(200), JOINED)]),
    join_case("Join pot 199 < 2 * bet_amount", "reject", "reject", "price_bet.ak:76",
              outs=[txout(addr(), ada(199), JOINED)]),
    join_case("Join upper bound deadline+1", "reject", "reject", "price_bet.ak:80",
              validity=interval(0, True, DEADLINE + 1, False)),
    join_case("Join no finite upper bound", "reject", "reject", "price_bet.ak:81",
              validity=interval(0)),
    join_case("Join signer is not the new player", "reject", "reject", "price_bet.ak:70",
              signers=(OTHER,)),
    join_case("Join player still None in the new datum", "reject", "reject", "price_bet.ak:67",
              outs=[txout(addr(), ada(200), DATUM)]),
    join_case("Join owner changed in the new datum", "reject", "reject", "price_bet.ak:71",
              outs=[txout(addr(), ada(200), bet(owner=OWNER2, player=some(PLAYER)))]),
    join_case("Join deadline changed in the new datum", "reject", "reject", "price_bet.ak:74",
              outs=[txout(addr(), ada(200), bet(deadline=DEADLINE + 5, player=some(PLAYER)))]),
    join_case("Join, spent datum already has a player", "reject", "reject", "price_bet.ak:54",
              datum=JOINED),
    join_case("Join, two byte-identical script outputs", "reject", "reject", "price_bet.ak:61",
              outs=[CONT, CONT]),
    join_case("Join, no output at the script address", "reject", "reject", "price_bet.ak:61",
              outs=[txout(addr(OTHER_SCRIPT), ada(200), JOINED)]),
    join_case("Join, continuing output without inline datum", "reject", "reject", "price_bet.ak:63",
              outs=[txout(addr(), ada(200), None)]),
    ("missing spent datum", C.script_context(
        C.tx_info(inputs=[txin(0, txout(addr(), ada(200), DATUM))], outputs=[CONT],
                  signatories=[PLAYER], validity=GOOD_HI, tx_id=TXID),
        JOIN, C.spending_script_info(TXID, 0, None)), None, JOIN,
     "reject", "reject", "bet.ak:15"),
    join_case("redeemer tag 3", "reject", "reject", "bet.ak:11", redeemer=C.Constr(3, ())),
    ("Timeout owner reclaims after the deadline, full payout to owner",
     ctx(DATUM, TIMEOUT, [txout(C.Constr(0, (C.Constr(0, (C.b(OWNER),)), NOTHING)), ada(200))],
         [OWNER], interval(DEADLINE + 1, True)),
     DATUM, TIMEOUT, "accept", "accept", "price_bet.ak:143-165"),
    ("Timeout lower bound exactly the deadline",
     ctx(DATUM, TIMEOUT, [txout(C.Constr(0, (C.Constr(0, (C.b(OWNER),)), NOTHING)), ada(200))],
         [OWNER], interval(DEADLINE, True)),
     DATUM, TIMEOUT, "reject", "reject", "price_bet.ak:146"),
    ("Timeout owner does not sign",
     ctx(DATUM, TIMEOUT, [txout(C.Constr(0, (C.Constr(0, (C.b(OWNER),)), NOTHING)), ada(200))],
         [OTHER], interval(DEADLINE + 1, True)),
     DATUM, TIMEOUT, "reject", "reject", "price_bet.ak:150"),
    ("Win player signs, price 60 >= 50, oracle valid to 2000, upper 900, full payout",
     ctx(WIN_DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(200))],
         [PLAYER], interval(0, True, 900, False), reference_inputs=[oracle_ref]),
     WIN_DATUM, WIN, "accept", "accept", "price_bet.ak:91-138"),
    ("Win price 40 below the 50 target",
     ctx(WIN_DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(200))],
         [PLAYER], interval(0, True, 900, False), reference_inputs=[oracle_ref_40]),
     WIN_DATUM, WIN, "reject", "reject", "price_bet.ak:130"),
    ("Win no oracle reference input",
     ctx(WIN_DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(200))],
         [PLAYER], interval(0, True, 900, False)),
     WIN_DATUM, WIN, "reject", "reject", "price_bet.ak:108"),
    ("Win stranger signs instead of the player",
     ctx(WIN_DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(200))],
         [OTHER], interval(0, True, 900, False), reference_inputs=[oracle_ref]),
     WIN_DATUM, WIN, "reject", "reject", "price_bet.ak:94"),
    ("Win payout 199 below the 200 pot",
     ctx(WIN_DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(199))],
         [PLAYER], interval(0, True, 900, False), reference_inputs=[oracle_ref]),
     WIN_DATUM, WIN, "reject", "reject", "price_bet.ak:119-122"),
    ("Win spent datum player None",
     ctx(DATUM, WIN, [txout(C.Constr(0, (C.Constr(0, (C.b(PLAYER),)), NOTHING)), ada(200))],
         [PLAYER], interval(0, True, 900, False), reference_inputs=[oracle_ref]),
     DATUM, WIN, "reject", "reject", "price_bet.ak:92"),
    ("Timeout payout 199 below the 200 pot",
     ctx(DATUM, TIMEOUT, [txout(C.Constr(0, (C.Constr(0, (C.b(OWNER),)), NOTHING)), ada(199))],
         [OWNER], interval(DEADLINE + 1, True)),
     DATUM, TIMEOUT, "reject", "reject", "price_bet.ak:155-158"),
    join_case("Join, bet address with a stake credential on input and output", "accept", "reject",
              "price_bet.ak:58-60", stake=True,
              outs=[txout(addr(stake=True), ada(200), JOINED)]),
    join_case("Join closed upper bound exactly the deadline", "accept", "reject", "price_bet.ak:80",
              validity=interval(0, True, DEADLINE, True)),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    b = d = disclosed = 0
    fails = 0
    agree = True
    for name, data, datum, redeemer, orig, art, cite in cases:
        ds, rs = B.wire_shape(datum), B.wire_shape(redeemer)
        got = {lvl: (B.run(arts[lvl], data) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (TAG, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    total = len(cases)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    raise SystemExit(0 if ok else 1)
