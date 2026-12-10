"""Shared ScriptContext builders for the Marlowe-contract CardaLog batteries.

The Marlowe units (CU-169/170/171/172/174/175/176/181/182/183) have no
on-chain validator in their pinned originals: the original is a marlowe-cli
test driver (or a Haskell contract term) whose embedded Marlowe contract
the Marlowe interpreter validator runs. These helpers build the
Marlowe-shaped wire values (Input list, Party, Token, role payout datum)
and the ledger-shaped inputs/outputs the unit batteries feed. They hold no
verdicts; every verdict lives in the unit battery next to its cite.
"""
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C  # noqa: E402

CUR = bytes([0xAB]) * 28       # runtime-minted role currency (deployment)
PAYOUT = bytes([0xCD]) * 28    # role payout script hash (deployment)
OWN = bytes([0x06]) * 28       # the Marlowe contract script hash
SUBMITTER = bytes([0x51]) * 28  # the creator's pubkey (minLovelace refund)
OTHER = bytes([0x77]) * 28
TXID = bytes([0xAA]) * 32

ADA = C.Constr(0, (C.b(b""), C.b(b"")))


def role(name):
    """Party = Role name (Constr 1 [bytes])."""
    return C.Constr(1, (C.b(name),))


def deposit(acct, party, amount, token=ADA):
    """One NormalInput carrying IDeposit account party token amount."""
    return C.Constr(0, (C.Constr(0, (acct, party, token, C.i(amount))),))


def choice(owner_name, name, num):
    """One NormalInput carrying IChoice (choice id, chosen number)."""
    cid = C.Constr(0, (C.b(name), role(owner_name)))
    return C.Constr(0, (C.Constr(1, (cid, C.i(num))),))


def notify():
    return C.Constr(0, (C.Constr(2, ()),))


def inputs(*items):
    return C.List(tuple(items))


def stage(tag, *fields):
    """Model datum: the contract stage constructor with its fields."""
    return C.Constr(tag, tuple(fields))


def sub_stage(tag, *extra):
    """Model datum: stage tag, extra fields, then the submitter pkh."""
    return C.Constr(tag, tuple(extra) + (C.b(SUBMITTER),))


def marlowe_datum(timeout, cur=CUR, min_time=0, contract_close=False, continuation=None, cases=()):
    """Real MarloweData datum: Constr 0 [params, state, contract].

    params = Constr 0 [rolesCurrency]; state = Constr 0 [accounts;
    choices; bound; minTime] with empty maps and the given minTime;
    contract = When Constr 3 [cases []; timeout; Close] (or Close
    Constr 0 when contract_close)."""
    params = C.Constr(0, (C.b(cur),))
    state = C.Constr(0, (C.Map(()), C.Map(()), C.Map(()), C.i(min_time)))
    if contract_close:
        contract = C.Constr(0, ())
    else:
        cont = continuation if continuation is not None else C.Constr(0, ())
        contract = C.Constr(3, (C.List(tuple(cases)), C.i(timeout), cont))
    return C.Constr(0, (params, state, contract))


def merkleized(content, h=bytes([0x99]) * 32, cont=None):
    """One MerkleizedInput (Constr 1) [content; hash; continuation]."""
    return C.Constr(1, (content, C.b(h), cont if cont is not None else C.Constr(0, ())))


def value(lovelace, tokens=()):
    # Real Value shape: one outer-map entry per currency, tokens grouped
    # under it. Duplicate currency keys would hide every token after the
    # first from a map lookup (found live in CU-170 row 61).
    by_cur = {}
    for cur, name, qty in tokens:
        by_cur.setdefault(cur, []).append((C.b(name), C.i(qty)))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for cur, entries in by_cur.items():
        pairs.append((C.b(cur), C.Map(tuple(entries))))
    return C.Map(tuple(pairs))


def script_addr(h=OWN):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def pkh_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def txout(addr, val, datum=None):
    d = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, val, d, C.nothing()))


def own_input(stage_datum, lovelace=2_000_000, idx=0):
    return C.Constr(0, (C.tx_out_ref(TXID, idx),
                        txout(script_addr(), value(lovelace), stage_datum)))


def wallet_input(token_names=(), lovelace=60_000_000, cur=CUR, idx=7):
    toks = [(cur, n, 1) for n in token_names]
    return C.Constr(0, (C.tx_out_ref(TXID, idx),
                        txout(pkh_addr(OTHER), value(lovelace, toks))))


def payout(role_name, lovelace, cur=CUR, h=PAYOUT, name_override=None):
    """Role payout output: script output with inline (currency, role name)."""
    d = C.Constr(0, (C.b(cur), C.b(role_name)))
    return txout(script_addr(h), value(lovelace), d)


def continuation(stage_datum, lovelace=2_000_000, h=OWN):
    return txout(script_addr(h), value(lovelace), stage_datum)


def refund(lovelace=2_000_000, h=SUBMITTER):
    return txout(pkh_addr(h), value(lovelace))


def account_role(name):
    """AccountId (Role name, ADA token): Constr 0 [Party, Token]."""
    return C.Constr(0, (role(name), ADA))


def account_addr(pkh=SUBMITTER):
    """AccountId (Address (network 1, PubKeyCredential pkh), ADA)."""
    cred = C.Constr(0, (C.b(pkh),))
    party = C.Constr(0, (C.i(1), cred))
    return C.Constr(0, (party, ADA))


def when_contract(timeout, cases=(), cont=None):
    """Contract When: Constr 3 [cases, timeout, continuation]."""
    return C.Constr(3, (C.List(tuple(cases)), C.i(timeout),
                        C.Constr(0, ()) if cont is None else cont))


def close_contract():
    """Contract Close: Constr 0 []."""
    return C.Constr(0, ())


def let_contract(name, value, cont):
    """Contract Let: Constr 4 [id bytes, value Data, continuation]."""
    return C.Constr(4, (C.b(name), value, cont))


def marlowe_data(accounts, contract, choices=(), bound=None, min_time=0, cur=CUR):
    """Real MarloweData: Constr 0 [Params, State, Contract].

    Params = Constr 0 [rolesCurrency]; State = Constr 0 [accounts map,
    choices map, boundValues (opaque here), minTime int]. ``accounts`` and
    ``choices`` are sequences of (key Data, amount int) pairs.
    """
    params = C.Constr(0, (C.b(cur),))

    def _pairs(seq):
        return tuple((k, C.i(v) if isinstance(v, int) else v) for k, v in seq)

    state = C.Constr(0, (C.Map(_pairs(accounts)), C.Map(_pairs(choices)),
                         C.Map(()) if bound is None else bound, C.i(min_time)))
    return C.Constr(0, (params, state, contract))


def choice_key(name, owner_name):
    """ChoiceId (name, Role owner) as a state-map key."""
    return C.Constr(0, (C.b(name), role(owner_name)))


def rng(lo, hi, lo_closed=True, hi_closed=True):
    """Validity interval with finite bounds (None = unbounded side)."""
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def ctx(stage_datum, redeemer, validity, extra_inputs=(), outputs=(),
        purpose=None, datum_present=True):
    info = C.tx_info(inputs=[own_input(stage_datum)] + list(extra_inputs),
                     outputs=list(outputs), validity=validity)
    sd = stage_datum if datum_present else None
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, redeemer, si)
