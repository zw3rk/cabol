# PROVENANCE (Wave 3d-3 pass 3, checked against the sha-verified orig-cache entry CU-163-plinth-plutarch-comparison-crowdfund-spe):
#   unit: CU-163-plinth-plutarch-comparison-crowdfund-spe
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Crowdfund/Contracts/Crowdfund.hs
#   fetched blob sha: b765cef3cee31236a2d08629442aeadb989d3fe0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 pass 3: map_entry folds over the wallets, count_all/sum_all
# over inputs and outputs, tx_validity/2 raw interval, positional first-quantity lovelace read).
# WIRE SHAPE (verified row-by-row against the fetched original Crowdfund.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: CrowdfundDatum = Constr 0 [recipient, goal, deadline, wallets] (PCrowdfundDatum{pcfRecipient, pcfGoal, pcfDeadline, pcfWallets}, Crowdfund.hs:201, :276)
#   redeemer: Donate = Constr 0 [amount, donor] (PDonate{pdonateAmount, pdonateDonor}, Crowdfund.hs:343) | Withdraw = Constr 1 [] | Reclaim = Constr 2 [] (Crowdfund.hs:351-353)
#   script info: spending with a Just datum (PSpendingScript _ (PDJust datum), Crowdfund.hs:365-370); no datum and every other purpose are perror (Crowdfund.hs:371-372)
# WIRE-DATUM: Constr(tags=0;arity=4) @ Crowdfund.hs:201 | Constr:0:3 (row 107 three-field datum) @ Crowdfund.hs:334 | none (row 105 absent datum) @ Crowdfund.hs:371
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ Crowdfund.hs:343 | Constr(tags=1..2;arity=0) @ Crowdfund.hs:351-353 | Constr:3:0 (row 102 no fourth constructor) @ Crowdfund.hs:342-355 | int (row 103 integer redeemer) @ Crowdfund.hs:369
#   row 1: Crowdfund.hs:182-242 (donate: new donor D3 appends 50: both ACCEPT)
#   row 2: Crowdfund.hs:220-222 (donate: existing donor D1 adds 25 (100 -> 125): both ACCEPT)
#   row 3: Crowdfund.hs:220-222 (donate: existing donor D2 (second entry) adds 60: both ACCEPT)
#   row 4: Crowdfund.hs:214-216 - filter keeps non-donor order (donate: new donor entry placed first: both ACCEPT)
#   row 5: Crowdfund.hs:214-216 (donate: donor's own entry moves, others stay in order: both ACCEPT)
#   row 6: Crowdfund.hs:214-216 - order-sensitive list equality (donate: non-donor entries swapped: both REJECT)
#   row 7: Crowdfund.hs:230-233 (donate: lovelace out short of pot + amount: both REJECT)
#   row 8: Crowdfund.hs:230-233 (donate: lovelace out above pot + amount: both REJECT)
#   row 9: Crowdfund.hs:194 (donate: two contract outputs: both REJECT)
#   row 10: Crowdfund.hs:194 (donate: no contract output: both REJECT)
#   row 11: Crowdfund.hs:173-176 - non-inline datum (donate: continuing datum by hash: both REJECT)
#   row 12: Crowdfund.hs:173-176 - non-inline datum (donate: continuing output without datum: both REJECT)
#   row 13: Crowdfund.hs:234-235 (donate: recipient changed: both REJECT)
#   row 14: Crowdfund.hs:236-237 (donate: goal changed: both REJECT)
#   row 15: Crowdfund.hs:238-239 (donate: deadline changed: both REJECT)
#   row 16: Crowdfund.hs:214-216 (donate: non-donor wallet value altered: both REJECT)
#   row 17: Crowdfund.hs:214-216 (donate: non-donor wallet dropped: both REJECT)
#   row 18: Crowdfund.hs:214-216 (donate: extra non-donor wallet added: both REJECT)
#   row 19: Crowdfund.hs:221 (donate: new donor entry != amount: both REJECT)
#   row 20: Crowdfund.hs:222 (donate: existing donor entry != previous + amount: both REJECT)
#   row 21: Crowdfund.hs:223 (donate: donor entry missing from the output wallets: both REJECT)
#   row 22: Crowdfund.hs:227-229 (donate: donor does not sign: both REJECT)
#   row 23: Crowdfund.hs:126-135 - any signatory (donate: donor among several signers: both ACCEPT)
#   row 24: Crowdfund.hs:227-229 (donate: no signers: both REJECT)
#   row 25: Crowdfund.hs:123 - t < deadline (donate: lower bound at the deadline: both REJECT)
#   row 26: Crowdfund.hs:123 - raw t, closure ignored (donate: open lower bound at deadline-1: both ACCEPT)
#   row 27: Crowdfund.hs:124 - non-finite is False (donate: lower bound -inf: both REJECT)
#   row 28: Crowdfund.hs:124 - non-finite is False (donate: lower bound +inf: both REJECT)
#   row 29: Crowdfund.hs:222 - no sign check (donate: zero amount for an existing donor: both ACCEPT)
#   row 30: Crowdfund.hs:222 - no sign check (donate: negative amount for an existing donor: both ACCEPT)
#   row 31: Crowdfund.hs:149-168 - filter removes every donor entry, plookup is first match (donate: duplicate donor key in input, first entry is previous: both ACCEPT)
#   row 32: Crowdfund.hs:222 - plookup is first match (donate: duplicate donor key in input, entry sums both: both REJECT)
#   row 33: Crowdfund.hs:214-216 - filter drops all donor entries (donate: duplicate donor key in output, first entry is read: both ACCEPT)
#   row 34: Crowdfund.hs:137-144 - psumWallets unI (donate: wallet value is not an integer: both REJECT)
#   row 35: Crowdfund.hs:336-339 (donate: contract input lovelace differs from the wallet sum: both REJECT)
#   row 36: Crowdfund.hs:69-81 - full-address filter (donate: output at the same script with a different staking part is not a contract output: both ACCEPT)
#   row 37: Crowdfund.hs:194 - no contract output (donate: the continuing output sits at a different staking part: both REJECT)
#   row 38: Crowdfund.hs:69-81 (donate: other outputs are ignored: both ACCEPT)
#   row 39: Crowdfund.hs:332 - contractInputs, Crowdfund.hs:336-339 (donate: two contract inputs raise the lovelace gate: both REJECT)
#   row 40: Crowdfund.hs:175 - output datum field reads (donate: continuing datum is not a CrowdfundDatum: both REJECT)
#   row 41: Crowdfund.hs:343-349 - pfromData donor (donate: donor in the redeemer is not bytes: both REJECT)
#   row 42: Crowdfund.hs:343-349 - pfromData amount (donate: amount in the redeemer is not an integer: both REJECT)
#   row 43: Crowdfund.hs:248-260 (withdraw: recipient signs, lower bound at the deadline, pot >= goal: both ACCEPT)
#   row 44: Crowdfund.hs:257-258 (withdraw: lower bound after the deadline: both ACCEPT)
#   row 45: Crowdfund.hs:123 - , Crowdfund.hs:257-258 (withdraw: lower bound at deadline-1: both REJECT)
#   row 46: Crowdfund.hs:123 - raw t, closure ignored (withdraw: open lower bound at deadline-1: both REJECT)
#   row 47: Crowdfund.hs:124 - , Crowdfund.hs:257-258 (withdraw: lower bound -inf passes pnot: both ACCEPT)
#   row 48: Crowdfund.hs:124 - , Crowdfund.hs:257-258 (withdraw: lower bound +inf passes pnot: both ACCEPT)
#   row 49: Crowdfund.hs:254-256 (withdraw: recipient does not sign: both REJECT)
#   row 50: Crowdfund.hs:254-256 (withdraw: no signers: both REJECT)
#   row 51: Crowdfund.hs:126-135 (withdraw: recipient among several signers: both ACCEPT)
#   row 52: Crowdfund.hs:259-260 (withdraw: pot below goal: both REJECT)
#   row 53: Crowdfund.hs:259-260 (withdraw: pot equals goal: both ACCEPT)
#   row 54: Crowdfund.hs:336-339 (withdraw: contract input lovelace below the wallet sum: both REJECT)
#   row 55: Crowdfund.hs:336-339 (withdraw: contract input lovelace above the wallet sum: both REJECT)
#   row 56: Crowdfund.hs:97-106 - , Crowdfund.hs:332 (withdraw: two contract inputs add up to the wallet sum: both ACCEPT)
#   row 57: Crowdfund.hs:97-106 - , Crowdfund.hs:336-339 (withdraw: two contract inputs overshoot the wallet sum: both REJECT)
#   row 58: Crowdfund.hs:248-260 (withdraw: outputs are not examined: both ACCEPT)
#   row 59: Crowdfund.hs:137-144 (withdraw: duplicate wallet keys are summed: both ACCEPT)
#   row 60: Crowdfund.hs:137-144 - , Crowdfund.hs:259-260 (withdraw: negative wallet value lowers the pot: both REJECT)
#   row 61: Crowdfund.hs:137-144 - , Crowdfund.hs:259-260 (withdraw: negative wallet value, pot still >= goal: both ACCEPT)
#   row 62: Crowdfund.hs:137-144 (withdraw: a non-integer wallet value traps: both REJECT)
#   row 63: Crowdfund.hs:83-95 - positional pgetLovelace (withdraw: lovelace is the first policy entry, not ADA: both ACCEPT)
#   row 64: Crowdfund.hs:83-95 - positional pgetLovelace (withdraw: ADA second, first entry's quantity wrong: both REJECT)
#   row 65: Crowdfund.hs:83-95 (withdraw: empty value reads as 0 lovelace: both REJECT)
#   row 66: Crowdfund.hs:83-95 - , Crowdfund.hs:137-144 (withdraw: empty wallets, empty value, zero goal: both ACCEPT)
#   row 67: Crowdfund.hs:83-95 (withdraw: only the first token of the first policy counts: both ACCEPT)
#   row 68: Crowdfund.hs:137-144 - psumWallets reads values only (withdraw: a non-bytes wallet key is never read: both ACCEPT)
#   row 69: Crowdfund.hs:266-316 (reclaim: first donor leaves, wallets rebuilt without it: both ACCEPT)
#   row 70: Crowdfund.hs:282-313 (reclaim: second donor leaves: both ACCEPT)
#   row 71: Crowdfund.hs:285-286 (reclaim: lower bound at the deadline: both ACCEPT)
#   row 72: Crowdfund.hs:285-286 (reclaim: lower bound before the deadline: both REJECT)
#   row 73: Crowdfund.hs:123 - raw t (reclaim: open lower bound at deadline-1: both REJECT)
#   row 74: Crowdfund.hs:124 - , Crowdfund.hs:285-286 (reclaim: lower bound -inf passes pnot: both ACCEPT)
#   row 75: Crowdfund.hs:282-283 (reclaim: signer is not a donor: both REJECT)
#   row 76: Crowdfund.hs:280-283 - phead (reclaim: the first signatory is not a donor: both REJECT)
#   row 77: Crowdfund.hs:280-283 - phead (reclaim: the first signatory is a donor, others are ignored: both ACCEPT)
#   row 78: Crowdfund.hs:281 - phead of empty (reclaim: no signatories: both REJECT)
#   row 79: Crowdfund.hs:312-313 (reclaim: the signer's entry stays in the wallets: both REJECT)
#   row 80: Crowdfund.hs:304-305 (reclaim: lovelace out above input minus withdrawn: both REJECT)
#   row 81: Crowdfund.hs:304-305 (reclaim: lovelace out below input minus withdrawn: both REJECT)
#   row 82: Crowdfund.hs:312-313 - order-sensitive (reclaim: remaining wallets reordered: both REJECT)
#   row 83: Crowdfund.hs:312-313 (reclaim: remaining wallets kept in order: both ACCEPT)
#   row 84: Crowdfund.hs:312-313 (reclaim: a remaining wallet value altered: both REJECT)
#   row 85: Crowdfund.hs:306-307 (reclaim: recipient changed: both REJECT)
#   row 86: Crowdfund.hs:308-309 (reclaim: goal changed: both REJECT)
#   row 87: Crowdfund.hs:310-311 (reclaim: deadline changed: both REJECT)
#   row 88: Crowdfund.hs:289-291 (reclaim: two contract outputs: both REJECT)
#   row 89: Crowdfund.hs:289-291 (reclaim: no contract output with two wallets: both REJECT)
#   row 90: Crowdfund.hs:173-176 (reclaim: continuing datum by hash: both REJECT)
#   row 91: Crowdfund.hs:173-176 (reclaim: continuing output without a datum: both REJECT)
#   row 92: Crowdfund.hs:316 (reclaim: one wallet closes with no contract output: both ACCEPT)
#   row 93: Crowdfund.hs:316 (reclaim: one wallet but a contract output remains: both REJECT)
#   row 94: Crowdfund.hs:285-286 (reclaim: one wallet before the deadline: both REJECT)
#   row 95: Crowdfund.hs:336-339 (reclaim: the lovelace gate fails: both REJECT)
#   row 96: Crowdfund.hs:282-284 - , Crowdfund.hs:168 filter drops every entry (reclaim: duplicate signer key, plookup is first match: both ACCEPT)
#   row 97: Crowdfund.hs:282-284 - , Crowdfund.hs:304-305 (reclaim: duplicate signer key, withdrawing both entries: both REJECT)
#   row 98: Crowdfund.hs:288 - , Crowdfund.hs:313 filter drops every entry (reclaim: two entries for the one donor close to an empty ledger: both ACCEPT)
#   row 99: Crowdfund.hs:312-313 (reclaim: the output wallets still hold a signer entry: both REJECT)
#   row 100: Crowdfund.hs:266-316 (reclaim: payouts to the donor are not examined: both ACCEPT)
#   row 101: Crowdfund.hs:289-291 - no contract output (reclaim: continuing output at a different staking part: both REJECT)
#   row 102: Crowdfund.hs:342-355 - no fourth constructor (redeemer Constr 3: both REJECT)
#   row 103: Crowdfund.hs:369 - redeemer coercion (redeemer is an integer: both REJECT)
#   row 104: Crowdfund.hs:372 (minting purpose: both REJECT)
#   row 105: Crowdfund.hs:371 - PDNothing (spending without a datum: both REJECT)
#   row 106: Crowdfund.hs:37-52 - pfindOwnInput (own input absent from the inputs: both REJECT)
#   row 107: Crowdfund.hs:334 - pcfWallets (datum with only three fields: both REJECT)
#   row 108: Crowdfund.hs:144 - pto map (datum wallets field is not a map: both REJECT)
"""Battery CU-163-plinth-plutarch-comparison-crowdfund-spe (FAITHFUL).

Oracle: pinned Crowdfund.hs @ e215326611 (Plutarch). Every verdict is read off the
original source (cite per row). Donate (:182-242), Withdraw (:248-260) and Reclaim
(:266-316) run behind the common gate (:322-340): the contract input lovelace
(positional pgetLovelace, :83-95) must equal the sum of the datum wallet values.
pmustStartBeforeTimeout (:118-124) is the raw finite lower bound strictly below the
deadline; Withdraw/Reclaim take its negation, so a non-finite lower bound passes.
Dual-verdict rows: (name, verdict, fed, cite); original and artifact verdicts are
the same on every row (zero disclosed).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-163-plinth-plutarch-comparison-crowdfund-spe"
TAG = "cu163"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "Crowdfund.hs"

DL = 1000000
GOAL = 250
REC = "ee" * 28
D1, D2, D3, D4 = "d1" * 28, "d2" * 28, "d3" * 28, "d4" * 28
CA = addr(SH, script=True)
# the same payment script with a staking credential: a different full address
CA_STAKED = "Constr 0 [Constr 1 [B #%s], Constr 0 [Constr 0 [Constr 0 [B #%s]]]]" % (SH, "5a" * 28)
DONATE = lambda amt, who: "Constr 0 [I %d, B #%s]" % (amt, who)
WD, RC = "Constr 1 []", "Constr 2 []"
PAYIN = txin(OTHER, 1, txout(BEN, 9000000))


def inl(d):
    return "Constr 2 [%s]" % d


def wal(entries):
    return "Map [%s]" % ", ".join(
        "(B #%s, %s)" % (k, ("I %d" % v) if isinstance(v, int) else v) for k, v in entries)


def dat(w, rec=REC, goal=GOAL, dl=DL):
    return "Constr 0 [B #%s, I %d, I %d, %s]" % (rec, goal, dl, wal(w))


def pot(w):
    return sum(v for _, v in w if isinstance(v, int))


def tout(address, ada, datum, rawvalue=None):
    return "Constr 0 [%s, %s, %s, Constr 1 []]" % (
        address, rawvalue or value({("", ""): ada}), datum)


def cont(w, ada, rec=REC, goal=GOAL, dl=DL, address=CA, datum=None):
    """A contract output carrying an inline CrowdfundDatum."""
    return tout(address, ada, datum if datum is not None else inl(dat(w, rec, goal, dl)))


def mk(red, w, sigs, validity, outs=(), datum=None, own_ada=None, extra_in=(), purpose=None,
       own_value=None, goal=GOAL, own_idx=0):
    d = datum if datum is not None else dat(w, goal=goal)
    ada = pot(w) if own_ada is None else own_ada
    own = txin(OWN, own_idx, tout(CA, ada, inl(d), own_value))
    return (ctxv(inputs=[own, PAYIN] + list(extra_in), outputs=list(outs), sigs=sigs, redeemer=red,
                 validity=validity, purpose=purpose or spend(OWN, 0, d)),
            d, red)


def sib(ada):
    """A second input at the contract address."""
    return txin(OTHER, 4, tout(CA, ada, inl("Constr 0 []")))


W0 = [(D1, 100), (D2, 200)]
LATE = rngv(fin(DL + 1), True)
EARLY = rngv(fin(DL - 1), True)
OPEN_EARLY = rngv(fin(DL - 1), False)
AT = rngv(fin(DL), True)
HI = rngv(NEGINF, True, POSINF_V, True)


def donate(w_in, w_out, amt, who, sigs=None, validity=EARLY, ada=None, **kw):
    return mk(DONATE(amt, who), w_in, [who] if sigs is None else sigs, validity,
              outs=[cont(w_out, pot(w_in) + amt if ada is None else ada)], **kw)


ADD3 = W0 + [(D3, 50)]
rows_src = [
  # ---- Donate (:182-242)
  ("D1 donate: new donor D3 appends 50", "Accept", donate(W0, ADD3, 50, D3), ORIG + ":182-242"),
  ("D2 donate: existing donor D1 adds 25 (100 -> 125)", "Accept", donate(W0, [(D1, 125), (D2, 200)], 25, D1), ORIG + ":220-222"),
  ("D3 donate: existing donor D2 (second entry) adds 60", "Accept", donate(W0, [(D1, 100), (D2, 260)], 60, D2), ORIG + ":220-222"),
  ("D4 donate: new donor entry placed first", "Accept", donate(W0, [(D3, 50)] + W0, 50, D3), ORIG + ":214-216 filter keeps non-donor order"),
  ("D5 donate: donor's own entry moves, others stay in order", "Accept", donate(W0, [(D2, 200), (D1, 125)], 25, D1), ORIG + ":214-216"),
  ("D6 donate: non-donor entries swapped", "Reject", donate(W0 + [(D3, 5)], [(D2, 200), (D1, 100), (D3, 15)], 10, D3), ORIG + ":214-216 order-sensitive list equality"),
  ("D7 donate: lovelace out short of pot + amount", "Reject", donate(W0, ADD3, 50, D3, ada=340), ORIG + ":230-233"),
  ("D8 donate: lovelace out above pot + amount", "Reject", donate(W0, ADD3, 50, D3, ada=351), ORIG + ":230-233"),
  ("D9 donate: two contract outputs", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 340), cont(ADD3, 10)]), ORIG + ":194"),
  ("D10 donate: no contract output", "Reject", mk(DONATE(50, D3), W0, [D3], EARLY, outs=[]), ORIG + ":194"),
  ("D11 donate: continuing datum by hash", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[tout(CA, 350, "Constr 1 [B #%s]" % DH)]), ORIG + ":173-176 non-inline datum"),
  ("D12 donate: continuing output without datum", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[tout(CA, 350, "Constr 0 []")]), ORIG + ":173-176 non-inline datum"),
  ("D13 donate: recipient changed", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 350, rec="ff" * 28)]), ORIG + ":234-235"),
  ("D14 donate: goal changed", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 350, goal=GOAL + 1)]), ORIG + ":236-237"),
  ("D15 donate: deadline changed", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 350, dl=DL + 1)]), ORIG + ":238-239"),
  ("D16 donate: non-donor wallet value altered", "Reject", donate(W0, [(D1, 101), (D2, 200), (D3, 50)], 50, D3), ORIG + ":214-216"),
  ("D17 donate: non-donor wallet dropped", "Reject", donate(W0, [(D1, 100), (D3, 50)], 50, D3), ORIG + ":214-216"),
  ("D18 donate: extra non-donor wallet added", "Reject", donate(W0, ADD3 + [(D4, 1)], 50, D3), ORIG + ":214-216"),
  ("D19 donate: new donor entry != amount", "Reject", donate(W0, W0 + [(D3, 40)], 50, D3), ORIG + ":221"),
  ("D20 donate: existing donor entry != previous + amount", "Reject", donate(W0, [(D1, 130), (D2, 200)], 25, D1), ORIG + ":222"),
  ("D21 donate: donor entry missing from the output wallets", "Reject", donate(W0, W0, 50, D3), ORIG + ":223"),
  ("D22 donate: donor does not sign", "Reject", donate(W0, ADD3, 50, D3, sigs=[D1]), ORIG + ":227-229"),
  ("D23 donate: donor among several signers", "Accept", donate(W0, ADD3, 50, D3, sigs=[D1, D3, D2]), ORIG + ":126-135 any signatory"),
  ("D24 donate: no signers", "Reject", donate(W0, ADD3, 50, D3, sigs=[]), ORIG + ":227-229"),
  ("D25 donate: lower bound at the deadline", "Reject", donate(W0, ADD3, 50, D3, validity=AT), ORIG + ":123 t < deadline"),
  ("D26 donate: open lower bound at deadline-1", "Accept", donate(W0, ADD3, 50, D3, validity=OPEN_EARLY), ORIG + ":123 raw t, closure ignored"),
  ("D27 donate: lower bound -inf", "Reject", donate(W0, ADD3, 50, D3, validity=ALWAYS), ORIG + ":124 non-finite is False"),
  ("D28 donate: lower bound +inf", "Reject", donate(W0, ADD3, 50, D3, validity=rngv(POSINF_V, True, POSINF_V, True)), ORIG + ":124 non-finite is False"),
  ("D29 donate: zero amount for an existing donor", "Accept", donate(W0, W0, 0, D1), ORIG + ":222 no sign check"),
  ("D30 donate: negative amount for an existing donor", "Accept", donate(W0, [(D1, 70), (D2, 200)], -30, D1), ORIG + ":222 no sign check"),
  ("D31 donate: duplicate donor key in input, first entry is previous", "Accept",
   donate(W0 + [(D1, 7)], [(D1, 110), (D2, 200)], 10, D1), ORIG + ":149-168 filter removes every donor entry, plookup is first match"),
  ("D32 donate: duplicate donor key in input, entry sums both", "Reject",
   donate(W0 + [(D1, 7)], [(D1, 117), (D2, 200)], 10, D1), ORIG + ":222 plookup is first match"),
  ("D33 donate: duplicate donor key in output, first entry is read", "Accept",
   donate(W0 + [(D1, 7)], [(D1, 110), (D2, 200), (D1, 5)], 10, D1), ORIG + ":214-216 filter drops all donor entries"),
  ("D34 donate: wallet value is not an integer", "Reject",
   donate(W0 + [(D4, "B #aa")], ADD3 + [(D4, "B #aa")], 50, D3), ORIG + ":137-144 psumWallets unI"),
  ("D35 donate: contract input lovelace differs from the wallet sum", "Reject",
   donate(W0, ADD3, 50, D3, own_ada=301, ada=350), ORIG + ":336-339"),
  ("D36 donate: output at the same script with a different staking part is not a contract output", "Accept",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 350), tout(CA_STAKED, 5, "Constr 0 []")]), ORIG + ":69-81 full-address filter"),
  ("D37 donate: the continuing output sits at a different staking part", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[cont(ADD3, 350, address=CA_STAKED)]), ORIG + ":194 no contract output"),
  ("D38 donate: other outputs are ignored", "Accept",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[txout(BEN, 7), cont(ADD3, 350), txout(REC, 3)]), ORIG + ":69-81"),
  ("D39 donate: two contract inputs raise the lovelace gate", "Reject",
   donate(W0, ADD3, 50, D3, extra_in=[sib(50)], ada=350), ORIG + ":332 contractInputs, :336-339"),
  ("D40 donate: continuing datum is not a CrowdfundDatum", "Reject",
   mk(DONATE(50, D3), W0, [D3], EARLY, outs=[tout(CA, 350, inl("Constr 0 [I 1]"))]), ORIG + ":175 output datum field reads"),
  ("D41 donate: donor in the redeemer is not bytes", "Reject",
   mk("Constr 0 [I 50, I 7]", W0, [D3], EARLY, outs=[cont(ADD3, 350)]), ORIG + ":343-349 pfromData donor"),
  ("D42 donate: amount in the redeemer is not an integer", "Reject",
   mk("Constr 0 [B #aa, B #%s]" % D3, W0, [D3], EARLY, outs=[cont(ADD3, 350)]), ORIG + ":343-349 pfromData amount"),
  # ---- Withdraw (:248-260)
  ("W1 withdraw: recipient signs, lower bound at the deadline, pot >= goal", "Accept", mk(WD, W0, [REC], AT), ORIG + ":248-260"),
  ("W2 withdraw: lower bound after the deadline", "Accept", mk(WD, W0, [REC], LATE), ORIG + ":257-258"),
  ("W3 withdraw: lower bound at deadline-1", "Reject", mk(WD, W0, [REC], EARLY), ORIG + ":123, :257-258"),
  ("W4 withdraw: open lower bound at deadline-1", "Reject", mk(WD, W0, [REC], OPEN_EARLY), ORIG + ":123 raw t, closure ignored"),
  ("W5 withdraw: lower bound -inf passes pnot", "Accept", mk(WD, W0, [REC], ALWAYS), ORIG + ":124, :257-258"),
  ("W6 withdraw: lower bound +inf passes pnot", "Accept", mk(WD, W0, [REC], rngv(POSINF_V, True, POSINF_V, True)), ORIG + ":124, :257-258"),
  ("W7 withdraw: recipient does not sign", "Reject", mk(WD, W0, [D1], AT), ORIG + ":254-256"),
  ("W8 withdraw: no signers", "Reject", mk(WD, W0, [], AT), ORIG + ":254-256"),
  ("W9 withdraw: recipient among several signers", "Accept", mk(WD, W0, [D1, REC, D2], AT), ORIG + ":126-135"),
  ("W10 withdraw: pot below goal", "Reject", mk(WD, W0, [REC], AT, goal=301), ORIG + ":259-260"),
  ("W11 withdraw: pot equals goal", "Accept", mk(WD, W0, [REC], AT, goal=300), ORIG + ":259-260"),
  ("W12 withdraw: contract input lovelace below the wallet sum", "Reject", mk(WD, W0, [REC], AT, own_ada=299), ORIG + ":336-339"),
  ("W13 withdraw: contract input lovelace above the wallet sum", "Reject", mk(WD, W0, [REC], AT, own_ada=301), ORIG + ":336-339"),
  ("W14 withdraw: two contract inputs add up to the wallet sum", "Accept",
   mk(WD, [(D1, 100), (D2, 250)], [REC], AT, own_ada=300, extra_in=[sib(50)]), ORIG + ":97-106, :332"),
  ("W15 withdraw: two contract inputs overshoot the wallet sum", "Reject", mk(WD, W0, [REC], AT, extra_in=[sib(1)]), ORIG + ":97-106, :336-339"),
  ("W16 withdraw: outputs are not examined", "Accept", mk(WD, W0, [REC], AT, outs=[cont(W0, 300), txout(REC, 1)]), ORIG + ":248-260"),
  ("W17 withdraw: duplicate wallet keys are summed", "Accept", mk(WD, [(D1, 100), (D1, 150)], [REC], AT, goal=250), ORIG + ":137-144"),
  ("W18 withdraw: negative wallet value lowers the pot", "Reject", mk(WD, [(D1, 500), (D2, -100)], [REC], AT, goal=401), ORIG + ":137-144, :259-260"),
  ("W19 withdraw: negative wallet value, pot still >= goal", "Accept", mk(WD, [(D1, 500), (D2, -100)], [REC], AT, goal=400), ORIG + ":137-144, :259-260"),
  ("W20 withdraw: a non-integer wallet value traps", "Reject", mk(WD, W0 + [(D3, "B #aa")], [REC], AT), ORIG + ":137-144"),
  ("W21 withdraw: lovelace is the first policy entry, not ADA", "Accept",
   mk(WD, W0, [REC], AT, own_ada=300,
      own_value="Map [(B #%s, Map [(B #ab, I 300)]), (B #, Map [(B #, I 5)])]" % ("01" * 28)), ORIG + ":83-95 positional pgetLovelace"),
  ("W22 withdraw: ADA second, first entry's quantity wrong", "Reject",
   mk(WD, W0, [REC], AT, own_ada=300,
      own_value="Map [(B #%s, Map [(B #ab, I 7)]), (B #, Map [(B #, I 300)])]" % ("01" * 28)), ORIG + ":83-95 positional pgetLovelace"),
  ("W23 withdraw: empty value reads as 0 lovelace", "Reject", mk(WD, W0, [REC], AT, own_value="Map []"), ORIG + ":83-95"),
  ("W24 withdraw: empty wallets, empty value, zero goal", "Accept", mk(WD, [], [REC], AT, goal=0, own_value="Map []"), ORIG + ":83-95, :137-144"),
  ("W25 withdraw: only the first token of the first policy counts", "Accept",
   mk(WD, W0, [REC], AT, own_ada=300,
      own_value="Map [(B #, Map [(B #, I 300), (B #ab, I 9)]), (B #%s, Map [(B #ab, I 5)])]" % ("01" * 28)), ORIG + ":83-95"),
  ("W26 withdraw: a non-bytes wallet key is never read", "Accept",
   mk(WD, [], [REC], AT, own_ada=300, datum="Constr 0 [B #%s, I %d, I %d, Map [(B #%s, I 100), (I 5, I 200)]]" % (REC, GOAL, DL, D1)), ORIG + ":137-144 psumWallets reads values only"),
  # ---- Reclaim (:266-316)
  ("C1 reclaim: first donor leaves, wallets rebuilt without it", "Accept", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 200)]), ORIG + ":266-316"),
  ("C2 reclaim: second donor leaves", "Accept", mk(RC, W0, [D2], LATE, outs=[cont([(D1, 100)], 100)]), ORIG + ":282-313"),
  ("C3 reclaim: lower bound at the deadline", "Accept", mk(RC, W0, [D1], AT, outs=[cont([(D2, 200)], 200)]), ORIG + ":285-286"),
  ("C4 reclaim: lower bound before the deadline", "Reject", mk(RC, W0, [D1], EARLY, outs=[cont([(D2, 200)], 200)]), ORIG + ":285-286"),
  ("C5 reclaim: open lower bound at deadline-1", "Reject", mk(RC, W0, [D1], OPEN_EARLY, outs=[cont([(D2, 200)], 200)]), ORIG + ":123 raw t"),
  ("C6 reclaim: lower bound -inf passes pnot", "Accept", mk(RC, W0, [D1], ALWAYS, outs=[cont([(D2, 200)], 200)]), ORIG + ":124, :285-286"),
  ("C7 reclaim: signer is not a donor", "Reject", mk(RC, W0, [D3], LATE, outs=[cont(W0, 300)]), ORIG + ":282-283"),
  ("C8 reclaim: the first signatory is not a donor", "Reject", mk(RC, W0, [D3, D1], LATE, outs=[cont([(D2, 200)], 200)]), ORIG + ":280-283 phead"),
  ("C9 reclaim: the first signatory is a donor, others are ignored", "Accept", mk(RC, W0, [D1, D3], LATE, outs=[cont([(D2, 200)], 200)]), ORIG + ":280-283 phead"),
  ("C10 reclaim: no signatories", "Reject", mk(RC, W0, [], LATE, outs=[cont([(D2, 200)], 200)]), ORIG + ":281 phead of empty"),
  ("C11 reclaim: the signer's entry stays in the wallets", "Reject", mk(RC, W0, [D1], LATE, outs=[cont(W0, 200)]), ORIG + ":312-313"),
  ("C12 reclaim: lovelace out above input minus withdrawn", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 250)]), ORIG + ":304-305"),
  ("C13 reclaim: lovelace out below input minus withdrawn", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 150)]), ORIG + ":304-305"),
  ("C14 reclaim: remaining wallets reordered", "Reject",
   mk(RC, W0 + [(D3, 30)], [D1], LATE, outs=[cont([(D3, 30), (D2, 200)], 230)]), ORIG + ":312-313 order-sensitive"),
  ("C15 reclaim: remaining wallets kept in order", "Accept",
   mk(RC, W0 + [(D3, 30)], [D1], LATE, outs=[cont([(D2, 200), (D3, 30)], 230)]), ORIG + ":312-313"),
  ("C16 reclaim: a remaining wallet value altered", "Reject", mk(RC, W0 + [(D3, 30)], [D1], LATE, outs=[cont([(D2, 200), (D3, 31)], 230)]), ORIG + ":312-313"),
  ("C17 reclaim: recipient changed", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 200, rec="ff" * 28)]), ORIG + ":306-307"),
  ("C18 reclaim: goal changed", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 200, goal=GOAL + 1)]), ORIG + ":308-309"),
  ("C19 reclaim: deadline changed", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 200, dl=DL + 1)]), ORIG + ":310-311"),
  ("C20 reclaim: two contract outputs", "Reject", mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 100), cont([(D2, 200)], 100)]), ORIG + ":289-291"),
  ("C21 reclaim: no contract output with two wallets", "Reject", mk(RC, W0, [D1], LATE, outs=[]), ORIG + ":289-291"),
  ("C22 reclaim: continuing datum by hash", "Reject", mk(RC, W0, [D1], LATE, outs=[tout(CA, 200, "Constr 1 [B #%s]" % DH)]), ORIG + ":173-176"),
  ("C23 reclaim: continuing output without a datum", "Reject", mk(RC, W0, [D1], LATE, outs=[tout(CA, 200, "Constr 0 []")]), ORIG + ":173-176"),
  ("C24 reclaim: one wallet closes with no contract output", "Accept", mk(RC, [(D1, 300)], [D1], LATE, outs=[txout(D1, 300)]), ORIG + ":316"),
  ("C25 reclaim: one wallet but a contract output remains", "Reject", mk(RC, [(D1, 300)], [D1], LATE, outs=[cont([], 0)]), ORIG + ":316"),
  ("C26 reclaim: one wallet before the deadline", "Reject", mk(RC, [(D1, 300)], [D1], EARLY, outs=[]), ORIG + ":285-286"),
  ("C27 reclaim: the lovelace gate fails", "Reject", mk(RC, W0, [D1], LATE, own_ada=301, outs=[cont([(D2, 200)], 201)]), ORIG + ":336-339"),
  ("C28 reclaim: duplicate signer key, plookup is first match", "Accept",
   mk(RC, W0 + [(D1, 50)], [D1], LATE, outs=[cont([(D2, 200)], 250)]), ORIG + ":282-284, :168 filter drops every entry"),
  ("C29 reclaim: duplicate signer key, withdrawing both entries", "Reject",
   mk(RC, W0 + [(D1, 50)], [D1], LATE, outs=[cont([(D2, 200)], 200)]), ORIG + ":282-284, :304-305"),
  ("C30 reclaim: two entries for the one donor close to an empty ledger", "Accept",
   mk(RC, [(D1, 100), (D1, 50)], [D1], LATE, outs=[cont([], 50)]), ORIG + ":288, :313 filter drops every entry"),
  ("C31 reclaim: the output wallets still hold a signer entry", "Reject",
   mk(RC, W0 + [(D3, 30)], [D1], LATE, outs=[cont([(D2, 200), (D3, 30), (D1, 100)], 230)]), ORIG + ":312-313"),
  ("C32 reclaim: payouts to the donor are not examined", "Accept",
   mk(RC, W0, [D1], LATE, outs=[txout(D1, 100), cont([(D2, 200)], 200)]), ORIG + ":266-316"),
  ("C33 reclaim: continuing output at a different staking part", "Reject",
   mk(RC, W0, [D1], LATE, outs=[cont([(D2, 200)], 200, address=CA_STAKED)]), ORIG + ":289-291 no contract output"),
  # ---- entry (:361-372) and dispatch
  ("M1 redeemer Constr 3", "Reject", mk("Constr 3 []", W0, [REC], AT), ORIG + ":342-355 no fourth constructor"),
  ("M2 redeemer is an integer", "Reject", mk("I 1", W0, [REC], AT), ORIG + ":369 redeemer coercion"),
  ("M3 minting purpose", "Reject", mk(WD, W0, [REC], AT, purpose="Constr 0 [B #%s]" % CS), ORIG + ":372"),
  ("M4 spending without a datum", "Reject", (ctxv(inputs=[txin(OWN, 0, tout(CA, 300, "Constr 0 []")), PAYIN], outputs=[], sigs=[REC],
                                                  redeemer=WD, validity=AT, purpose=spend(OWN, 0, None)), None, WD), ORIG + ":371 PDNothing"),
  ("M5 own input absent from the inputs", "Reject", mk(WD, W0, [REC], AT, own_idx=5), ORIG + ":37-52 pfindOwnInput"),
  ("M6 datum with only three fields", "Reject", mk(WD, W0, [REC], AT, datum="Constr 0 [B #%s, I 250, I %d]" % (REC, DL)), ORIG + ":334 pcfWallets"),
  ("M7 datum wallets field is not a map", "Reject", mk(WD, W0, [REC], AT, datum="Constr 0 [B #%s, I 250, I %d, I 5]" % (REC, DL)), ORIG + ":144 pto map"),
]

# (name, original verdict, artifact verdict, fed, cite): the verdicts are equal on every row.
rows = [(n, o.lower(), o.lower(), fed, cmt) for (n, o, fed, cmt) in rows_src]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, rows, arts))
