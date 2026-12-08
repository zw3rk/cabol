# PROVENANCE (Wave 3d-3 pass 3, open-world re-expression; mechanically checked):
#   unit: CU-143-plutus-apps-use-case-governance
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Governance.hs
#   fetched blob sha: 31cb6f3dbbf7ba653132691c8d5331fdf85af4af (origin: github; bytes fetched at the pinned commit)
#   source sha256: 82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is applied to Params (Governance.hs:125-132,
# :161-163). `:- param(initial_holders, data)` (a list of Addresses, :128) and
# `:- param(required_votes, integer)` (:130) are bound from this sidecar in
# declaration order (SUB-PARAM-1); the battery instantiates three holders
# (pubkey addresses 11*28, 22*28, 33*28) and required_votes = 2
# (CU-143-plutus-apps-use-case-governance.params.json, sha256 bound by the
# checker). baseTokenName (:126) is off-chain only and has no clause.
# SOURCE COPY: v0.2.0 open-world artifact (the whole transition, :183-208, plus
# the state-machine S5 continuation, OnChain.hs:132-139, read as the two halves
# of V2.hs:69-76 exactly as CU-146/CU-147 read them).
# ORACLE (read from the pinned sources, not from the artifact): the machine has
# no thread token and isFinal _ = False (:152-154), so every step is S5-checked
# with stateValue = the spent value (OnChain.hs:109-112,132-139); mustPayToAddress
# is `leq` against valuePaidTo over every output at the whole Address
# (V2.hs:111-125, Contexts.hs:39-42); mustMintValue is one valueOf == quantity
# check per (policy, token) (V2.hs:106-109, TxConstraints.hs:782-809);
# mustValidateInTimeRange (lessThan (deadline - 1)) is
# `Interval (-inf,True) (deadline-1,False) contains` the validity range
# (V2.hs:84-86, ValidityInterval.hs:81-83,112-113). The constraint checker lives
# outside the pinned file: it was fetched at the same commit and read this session.
# WIRE SHAPE (verified row-by-row against the fetched original Governance.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: GovState{law, mph, voting} = Constr 0 [Law, MintingPolicyHash, Maybe Voting] (Governance.hs:96-102, unstableMakeIsData :253);
#     Law = Constr 0 [bytes] (:73, :247); Voting = Constr 0 [Proposal, Map TokenName Bool] (:89-92, :251);
#     Proposal = Constr 0 [Law, TokenName, POSIXTime] (:78-85, :249); Maybe: Just = Constr 0 [x], Nothing = Constr 1 []; Bool: False = Constr 0, True = Constr 1
#   redeemer: GovInput = MintTokens [TokenName] (Constr 0) | ProposeChange Address Proposal (Constr 1) | AddVote Address TokenName Bool (Constr 2) | FinishVoting (Constr 3) | Check (Constr 4) (Governance.hs:104-111, :255)
# WIRE-DATUM: Constr(tags=0;arity=3) @ Governance.hs:96-102 | int (row 65 integer datum) @ Governance.hs:96-102 | none (row 66 absent datum) @ Governance.hs:157-158
# WIRE-REDEEMER: Constr(tags=0..4;arity=0..3) @ Governance.hs:104-111 | Constr(tags=5;arity=0) (row 63 unknown constructor) @ Governance.hs:208 | int (row 64 integer redeemer) @ Governance.hs:104-111
#   row 1: Governance.hs:187-191 (mint: three holders paid their token, each minted once, state re-locked: both ACCEPT)
#   row 2: Governance.hs:187 (mint: allowed from the open-voting state too (any-state head): both ACCEPT)
#   row 3: Governance.hs:190 (mint: two names for three holders, zip truncates: both ACCEPT)
#   row 4: Governance.hs:190 (mint: four names for three holders, the fourth is never paid or minted: both ACCEPT)
#   row 5: Governance.hs:188-191 (mint: no names at all, empty total, only the re-lock: both ACCEPT)
#   row 6: Governance.hs:188-191 (mint: duplicate name minted as the merged total of two: both ACCEPT)
#   row 7: Governance.hs:191 (mint: unrelated mint of another policy is not constrained: both ACCEPT)
#   row 8: Governance.hs:191 (mint: an unrelated output with an integer inline datum does not abort the check: both ACCEPT)
#   row 9: Governance.hs:185,191 (mint: spent extra asset re-locked with the state: both ACCEPT)
#   row 10: Governance.hs:185,191 (mint: spent extra asset dropped from the re-locked value: both REJECT)
#   row 11: Governance.hs:189 (mint: the second holder is never paid: both REJECT)
#   row 12: Governance.hs:175-177,189 (mint: a holder is paid a token of another policy: both REJECT)
#   row 13: Governance.hs:191 (mint: one token minted twice instead of once: both REJECT)
#   row 14: Governance.hs:191 (mint: nothing minted: both REJECT)
#   row 15: Governance.hs:188-191 (mint: duplicate name minted only once: both REJECT)
#   row 16: Governance.hs:191 (mint: re-locked datum has another law: both REJECT)
#   row 17: Governance.hs:185,191 (mint: re-locked lovelace short of the spent value: both REJECT)
#   row 18: Governance.hs:191 (mint: state re-locked with a datum hash instead of an inline datum: both REJECT)
#   row 19: Governance.hs:193-195 (propose: owner paid the proposal token, voting opened with an empty map: both ACCEPT)
#   row 20: Governance.hs:194 (propose: owner not paid the voting token: both REJECT)
#   row 21: Governance.hs:194 (propose: owner paid another token than the proposal name: both REJECT)
#   row 22: Governance.hs:195 (propose: state left without voting: both REJECT)
#   row 23: Governance.hs:195 (propose: re-locked proposal has another deadline: both REJECT)
#   row 24: Governance.hs:195 (propose: re-locked votes map is not empty: both REJECT)
#   row 25: Governance.hs:195 (propose: re-locked state changed the law: both REJECT)
#   row 26: Governance.hs:195 (propose: re-locked state changed the policy hash: both REJECT)
#   row 27: Governance.hs:185,195 (propose: new state paid to another script address, value not re-locked: both REJECT)
#   row 28: Governance.hs:193,208 (propose: rejected while voting is already open: both REJECT)
#   row 29: Governance.hs:197-202 (vote: first vote appended to the empty map: both ACCEPT)
#   row 30: Governance.hs:198 (vote: an earlier vote of the same token is replaced in place: both ACCEPT)
#   row 31: Governance.hs:198 (vote: replacement keeps the entry position among several: both ACCEPT)
#   row 32: Governance.hs:198 (vote: a new token is appended last: both ACCEPT)
#   row 33: Governance.hs:198 (vote: duplicate keys, the first entry is replaced: both ACCEPT)
#   row 34: Governance.hs:199,201 (vote: upper bound one below the deadline, open: both ACCEPT)
#   row 35: Governance.hs:199,201 (vote: upper bound two below the deadline, closed: both ACCEPT)
#   row 36: Governance.hs:198 (vote: new entry prepended instead of appended: both REJECT)
#   row 37: Governance.hs:198 (vote: replaced entry moved to the end: both REJECT)
#   row 38: Governance.hs:198 (vote: votes map left unchanged: both REJECT)
#   row 39: Governance.hs:198 (vote: an extra entry slipped into the map: both REJECT)
#   row 40: Governance.hs:198 (vote: duplicate keys, the second entry replaced instead: both REJECT)
#   row 41: Governance.hs:199,201 (vote: upper bound at the deadline minus one, closed: both REJECT)
#   row 42: Governance.hs:199,201 (vote: upper bound at the deadline, open: both REJECT)
#   row 43: Governance.hs:199,201 (vote: unbounded validity range: both REJECT)
#   row 44: Governance.hs:200 (vote: voter not paid the voting token: both REJECT)
#   row 45: Governance.hs:200 (vote: voter paid another token than the voted name: both REJECT)
#   row 46: Governance.hs:202 (vote: re-locked state changed the law: both REJECT)
#   row 47: Governance.hs:202 (vote: re-locked state changed the proposal: both REJECT)
#   row 48: Governance.hs:107 (vote: malformed vote value in the redeemer: both REJECT)
#   row 49: Governance.hs:197,208 (vote: rejected while no voting is open: both REJECT)
#   row 50: Governance.hs:205-206 (finish: two ayes meet the threshold, the proposal's law is adopted: both ACCEPT)
#   row 51: Governance.hs:205-206 (finish: duplicate-key entries both count as ayes: both ACCEPT)
#   row 52: Governance.hs:205-206 (finish: one aye misses the threshold, the old law is kept: both ACCEPT)
#   row 53: Governance.hs:204-206 (finish: no votes, the old law is kept, no deadline fence: both ACCEPT)
#   row 54: Governance.hs:185,206 (finish: value and datum halves on separate outputs: both ACCEPT)
#   row 55: Governance.hs:206 (finish: threshold met but the old law is kept: both REJECT)
#   row 56: Governance.hs:206 (finish: threshold missed but the proposal's law is adopted: both REJECT)
#   row 57: Governance.hs:206 (finish: voting left open after the count: both REJECT)
#   row 58: Governance.hs:206 (finish: re-locked state changed the policy hash: both REJECT)
#   row 59: Governance.hs:206 (finish: no continuing output at all: both REJECT)
#   row 60: Governance.hs:204,208 (finish: rejected while no voting is open: both REJECT)
#   row 61: Governance.hs:91,205 (finish: a malformed vote entry in the spent datum: both REJECT)
#   row 62: Governance.hs:109,208 (check redeemer has no transition: both REJECT)
#   row 63: Governance.hs:104-111 (unknown redeemer constructor: both REJECT)
#   row 64: Governance.hs:104-111 (integer redeemer: both REJECT)
#   row 65: Governance.hs:96-102 (integer datum: both REJECT)
#   row 66: Governance.hs:157-158 (absent datum: both REJECT)
#   row 67: Governance.hs:73,96-102 (law field is not a Law record: both REJECT)
#   row 68: Governance.hs:157-158 (spent output reference is not among the inputs: both REJECT)
#   row 69: Governance.hs:156-166 (minting purpose twin (the forwarding policy is another script): both REJECT)
#!/usr/bin/env python3
"""Battery CU-143 plutus-apps governance state machine (FAITHFUL).

Oracle: pinned Governance.hs @ dbafa0ff (fetched 82638baf... bytes) plus the
state-machine framework it runs under (OnChain.hs, Constraints/OnChain/V2.hs,
fetched at the same commit). All four transitions are rendered: MintTokens
(:187-191), ProposeChange (:193-195), AddVote (:197-202), FinishVoting
(:204-206); Check and every unmatched (state, input) pair fall to the
catch-all (:208) and reject. Every accept row carries the continuation the
framework demands (spent value re-locked at the spent address, next state
inline on some output); the reject rows pin each constraint separately.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-143-plutus-apps-use-case-governance"
TAG = "cu143"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

TXID = bytes.fromhex("aa" * 32)
SH = bytes.fromhex("5c" * 28)
OTHER_SH = bytes.fromhex("6d" * 28)
MPH = bytes.fromhex("ee" * 28)
OTHER_MPH = bytes.fromhex("dd" * 28)
G1, G2, G3, G4 = b"gov1", b"gov2", b"gov3", b"gov4"
LAW1 = b"law-1"
DEADLINE = 1000
SPENT_LOV = 2_000_000
H1 = C.ledger_address(bytes.fromhex("11" * 28))
H2 = C.ledger_address(bytes.fromhex("22" * 28))
H3 = C.ledger_address(bytes.fromhex("33" * 28))
OWNER = C.ledger_address(bytes.fromhex("44" * 28))
SA = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
OTHER_SA = C.Constr(0, (C.Constr(1, (C.b(OTHER_SH),)), C.nothing()))
MINT = C.minting_script_info(MPH)
EXTRA = {(OTHER_MPH, b"x"): 5}


def law(b):
    return C.Constr(0, (C.b(b),))


def prop(law_bytes=b"law-2", tn=G1, dl=DEADLINE):
    return C.Constr(0, (law(law_bytes), C.b(tn), C.i(dl)))


PROP = prop()


def votes_map(votes):
    return C.Map(tuple((C.b(k), C.boolean(v)) for k, v in votes))


def gov(law_bytes, mph, voting):
    """GovState; voting is None or (proposal Data, [(name, bool)])."""
    v = C.nothing() if voting is None else C.just(
        C.Constr(0, (voting[0], votes_map(voting[1]))))
    return C.Constr(0, (law(law_bytes), C.b(mph), v))


def gov_raw_votes(pairs):
    """GovState with open voting whose votes map is given as raw Data pairs."""
    return C.Constr(0, (law(LAW1), C.b(MPH), C.just(C.Constr(0, (PROP, C.Map(tuple(pairs)))))))


def open_with(votes):
    return gov(LAW1, MPH, (PROP, votes))


S0 = gov(LAW1, MPH, None)
S_OPEN = open_with([])
V3 = [(G1, True), (G2, True), (G3, False)]


def mint(*names):
    return C.Constr(0, (C.List(tuple(C.b(n) for n in names)),))


def propose(owner, p):
    return C.Constr(1, (owner, p))


def vote(owner, tn, v):
    return C.Constr(2, (owner, C.b(tn), C.boolean(v)))


def finish():
    return C.Constr(3, ())


def value(lov, assets=None):
    """Value Data: ada plus {(policy, token): quantity}."""
    by_policy = {}
    for (policy, tn), q in (assets or {}).items():
        by_policy.setdefault(policy, []).append((C.b(tn), C.i(q)))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for policy, entries in by_policy.items():
        pairs.append((C.b(policy), C.Map(tuple(entries))))
    return C.Map(tuple(pairs))


def txout(addr, val, datum=None, hashed=False):
    if datum is None:
        d = C.Constr(0, ())
    elif hashed:
        d = C.Constr(1, (C.b(bytes.fromhex("77" * 32)),))
    else:
        d = C.Constr(2, (datum,))
    return C.Constr(0, (addr, val, d, C.nothing()))


def cont(datum, addr=SA, lov=SPENT_LOV, extra=None, hashed=False):
    """The re-locked state: spent value at the spent address, state inline."""
    return txout(addr, value(lov, extra), datum, hashed)


def cont_value(lov):
    return txout(SA, value(lov))


def plain_datum(datum):
    return txout(OWNER, value(1_000_000), datum)


def plain(addr, n):
    return txout(addr, value(1_000_000), C.i(n))


def pay(addr, tn, q=1, mph=MPH):
    return txout(addr, value(1_500_000, {(mph, tn): q}))


def mint_map(quantities, extra=None):
    merged = {(MPH, tn): q for tn, q in quantities.items()}
    merged.update(extra or {})
    by_policy = {}
    for (policy, tn), q in merged.items():
        by_policy.setdefault(policy, []).append((C.b(tn), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(e))) for p, e in by_policy.items()))


def win(lo, hi, closed):
    """Ledger-shaped validity range: closed finite lower, finite upper."""
    return C.Constr(0, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), closed)))


def case(datum, redeemer, outs=(), mint=None, validity=None, spent_extra=None,
         ref_index=0, purpose=None):
    spent = txout(SA, value(SPENT_LOV, spent_extra), datum)
    spent_in = C.Constr(0, (C.tx_out_ref(TXID, 0), spent))
    info = C.tx_info(inputs=[spent_in], outputs=list(outs), mint=mint,
                     validity=validity if validity is not None else win(0, 500, False))
    si = purpose if purpose is not None else C.spending_script_info(TXID, ref_index, datum)
    return C.script_context(info, redeemer, si), datum, redeemer


def mk(name, c, verdict):
    data, datum, redeemer = c
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    mk('mint: three holders paid their token, each minted once, state re-locked', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'accept'),  # Governance.hs:187-191
    mk('mint: allowed from the open-voting state too (any-state head)', case(S_OPEN, mint(G1, G2, G3), outs=[cont(S_OPEN), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'accept'),  # Governance.hs:187
    mk('mint: two names for three holders, zip truncates', case(S0, mint(G1, G2), outs=[cont(S0), pay(H1, G1), pay(H2, G2)], mint=mint_map({G1: 1, G2: 1})), 'accept'),  # Governance.hs:190
    mk('mint: four names for three holders, the fourth is never paid or minted', case(S0, mint(G1, G2, G3, G4), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'accept'),  # Governance.hs:190
    mk('mint: no names at all, empty total, only the re-lock', case(S0, mint(), outs=[cont(S0)]), 'accept'),  # Governance.hs:188-191
    mk('mint: duplicate name minted as the merged total of two', case(S0, mint(G1, G1, G2), outs=[cont(S0), pay(H1, G1), pay(H2, G1), pay(H3, G2)], mint=mint_map({G1: 2, G2: 1})), 'accept'),  # Governance.hs:188-191
    mk('mint: unrelated mint of another policy is not constrained', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1}, extra={(OTHER_MPH, b'zz'): 4})), 'accept'),  # Governance.hs:191
    mk('mint: an unrelated output with an integer inline datum does not abort the check', case(S0, mint(G1, G2, G3), outs=[plain(H1, 7), cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'accept'),  # Governance.hs:191
    mk('mint: spent extra asset re-locked with the state', case(S0, mint(G1, G2, G3), outs=[cont(S0, extra=EXTRA), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1}), spent_extra=EXTRA), 'accept'),  # Governance.hs:185,191
    mk('mint: spent extra asset dropped from the re-locked value', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1}), spent_extra=EXTRA), 'reject'),  # Governance.hs:185,191
    mk('mint: the second holder is never paid', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'reject'),  # Governance.hs:189
    mk('mint: a holder is paid a token of another policy', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3, mph=OTHER_MPH)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'reject'),  # Governance.hs:175-177,189
    mk('mint: one token minted twice instead of once', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 2, G2: 1, G3: 1})), 'reject'),  # Governance.hs:191
    mk('mint: nothing minted', case(S0, mint(G1, G2, G3), outs=[cont(S0), pay(H1, G1), pay(H2, G2), pay(H3, G3)]), 'reject'),  # Governance.hs:191
    mk('mint: duplicate name minted only once', case(S0, mint(G1, G1, G2), outs=[cont(S0), pay(H1, G1), pay(H2, G1), pay(H3, G2)], mint=mint_map({G1: 1, G2: 1})), 'reject'),  # Governance.hs:188-191
    mk('mint: re-locked datum has another law', case(S0, mint(G1, G2, G3), outs=[cont(gov(b'law-9', MPH, None)), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'reject'),  # Governance.hs:191
    mk('mint: re-locked lovelace short of the spent value', case(S0, mint(G1, G2, G3), outs=[cont(S0, lov=1_000_000), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'reject'),  # Governance.hs:185,191
    mk('mint: state re-locked with a datum hash instead of an inline datum', case(S0, mint(G1, G2, G3), outs=[cont(S0, hashed=True), pay(H1, G1), pay(H2, G2), pay(H3, G3)], mint=mint_map({G1: 1, G2: 1, G3: 1})), 'reject'),  # Governance.hs:191
    mk('propose: owner paid the proposal token, voting opened with an empty map', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (PROP, []))), pay(OWNER, G1)]), 'accept'),  # Governance.hs:193-195
    mk('propose: owner not paid the voting token', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (PROP, [])))]), 'reject'),  # Governance.hs:194
    mk('propose: owner paid another token than the proposal name', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (PROP, []))), pay(OWNER, G2)]), 'reject'),  # Governance.hs:194
    mk('propose: state left without voting', case(S0, propose(OWNER, PROP), outs=[cont(S0), pay(OWNER, G1)]), 'reject'),  # Governance.hs:195
    mk('propose: re-locked proposal has another deadline', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (prop(dl=999), []))), pay(OWNER, G1)]), 'reject'),  # Governance.hs:195
    mk('propose: re-locked votes map is not empty', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (PROP, [(G1, True)]))), pay(OWNER, G1)]), 'reject'),  # Governance.hs:195
    mk('propose: re-locked state changed the law', case(S0, propose(OWNER, PROP), outs=[cont(gov(b'law-9', MPH, (PROP, []))), pay(OWNER, G1)]), 'reject'),  # Governance.hs:195
    mk('propose: re-locked state changed the policy hash', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, OTHER_MPH, (PROP, []))), pay(OWNER, G1)]), 'reject'),  # Governance.hs:195
    mk('propose: new state paid to another script address, value not re-locked', case(S0, propose(OWNER, PROP), outs=[cont(gov(LAW1, MPH, (PROP, [])), addr=OTHER_SA), pay(OWNER, G1)]), 'reject'),  # Governance.hs:185,195
    mk('propose: rejected while voting is already open', case(S_OPEN, propose(OWNER, PROP), outs=[cont(S_OPEN), pay(OWNER, G1)]), 'reject'),  # Governance.hs:193,208
    mk('vote: first vote appended to the empty map', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'accept'),  # Governance.hs:197-202
    mk('vote: an earlier vote of the same token is replaced in place', case(open_with([(G1, False)]), vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'accept'),  # Governance.hs:198
    mk('vote: replacement keeps the entry position among several', case(open_with([(G1, True), (G2, False)]), vote(OWNER, G2, True), outs=[cont(open_with([(G1, True), (G2, True)])), pay(OWNER, G2)], validity=win(0, 900, False)), 'accept'),  # Governance.hs:198
    mk('vote: a new token is appended last', case(open_with([(G1, True)]), vote(OWNER, G2, False), outs=[cont(open_with([(G1, True), (G2, False)])), pay(OWNER, G2)], validity=win(0, 900, False)), 'accept'),  # Governance.hs:198
    mk('vote: duplicate keys, the first entry is replaced', case(open_with([(G1, False), (G1, True)]), vote(OWNER, G1, True), outs=[cont(open_with([(G1, True), (G1, True)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'accept'),  # Governance.hs:198
    mk('vote: upper bound one below the deadline, open', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 999, False)), 'accept'),  # Governance.hs:199,201
    mk('vote: upper bound two below the deadline, closed', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 998, True)), 'accept'),  # Governance.hs:199,201
    mk('vote: new entry prepended instead of appended', case(open_with([(G1, True)]), vote(OWNER, G2, False), outs=[cont(open_with([(G2, False), (G1, True)])), pay(OWNER, G2)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:198
    mk('vote: replaced entry moved to the end', case(open_with([(G1, False), (G2, False)]), vote(OWNER, G1, True), outs=[cont(open_with([(G2, False), (G1, True)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:198
    mk('vote: votes map left unchanged', case(open_with([(G1, False)]), vote(OWNER, G1, True), outs=[cont(open_with([(G1, False)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:198
    mk('vote: an extra entry slipped into the map', case(open_with([(G1, True)]), vote(OWNER, G2, False), outs=[cont(open_with([(G1, True), (G2, False), (G3, False)])), pay(OWNER, G2)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:198
    mk('vote: duplicate keys, the second entry replaced instead', case(open_with([(G1, False), (G1, True)]), vote(OWNER, G1, False), outs=[cont(open_with([(G1, False), (G1, False)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:198
    mk('vote: upper bound at the deadline minus one, closed', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 999, True)), 'reject'),  # Governance.hs:199,201
    mk('vote: upper bound at the deadline, open', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 1000, False)), 'reject'),  # Governance.hs:199,201
    mk('vote: unbounded validity range', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=C.interval_closed_from(0)), 'reject'),  # Governance.hs:199,201
    mk('vote: voter not paid the voting token', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)]))], validity=win(0, 900, False)), 'reject'),  # Governance.hs:200
    mk('vote: voter paid another token than the voted name', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(open_with([(G1, True)])), pay(OWNER, G2)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:200
    mk('vote: re-locked state changed the law', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(gov(b'law-9', MPH, (PROP, [(G1, True)]))), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:202
    mk('vote: re-locked state changed the proposal', case(S_OPEN, vote(OWNER, G1, True), outs=[cont(gov(LAW1, MPH, (prop(dl=999), [(G1, True)]))), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:202
    mk('vote: malformed vote value in the redeemer', case(S_OPEN, C.Constr(2, (OWNER, C.b(G1), C.Constr(2, ()))), outs=[cont(open_with([(G1, True)])), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:107
    mk('vote: rejected while no voting is open', case(S0, vote(OWNER, G1, True), outs=[cont(S0), pay(OWNER, G1)], validity=win(0, 900, False)), 'reject'),  # Governance.hs:197,208
    mk("finish: two ayes meet the threshold, the proposal's law is adopted", case(open_with(V3), finish(), outs=[cont(gov(b'law-2', MPH, None))]), 'accept'),  # Governance.hs:205-206
    mk('finish: duplicate-key entries both count as ayes', case(open_with([(G1, True), (G1, True)]), finish(), outs=[cont(gov(b'law-2', MPH, None))]), 'accept'),  # Governance.hs:205-206
    mk('finish: one aye misses the threshold, the old law is kept', case(open_with([(G1, True), (G2, False), (G3, False)]), finish(), outs=[cont(gov(LAW1, MPH, None))]), 'accept'),  # Governance.hs:205-206
    mk('finish: no votes, the old law is kept, no deadline fence', case(S_OPEN, finish(), outs=[cont(gov(LAW1, MPH, None))]), 'accept'),  # Governance.hs:204-206
    mk('finish: value and datum halves on separate outputs', case(open_with(V3), finish(), outs=[cont_value(lov=1_000_000), cont_value(lov=1_000_000), plain_datum(gov(b'law-2', MPH, None))]), 'accept'),  # Governance.hs:185,206
    mk('finish: threshold met but the old law is kept', case(open_with(V3), finish(), outs=[cont(gov(LAW1, MPH, None))]), 'reject'),  # Governance.hs:206
    mk("finish: threshold missed but the proposal's law is adopted", case(open_with([(G1, True), (G2, False), (G3, False)]), finish(), outs=[cont(gov(b'law-2', MPH, None))]), 'reject'),  # Governance.hs:206
    mk('finish: voting left open after the count', case(open_with(V3), finish(), outs=[cont(gov(b'law-2', MPH, (PROP, V3)))]), 'reject'),  # Governance.hs:206
    mk('finish: re-locked state changed the policy hash', case(open_with(V3), finish(), outs=[cont(gov(b'law-2', OTHER_MPH, None))]), 'reject'),  # Governance.hs:206
    mk('finish: no continuing output at all', case(open_with(V3), finish(), outs=[]), 'reject'),  # Governance.hs:206
    mk('finish: rejected while no voting is open', case(S0, finish(), outs=[cont(S0)]), 'reject'),  # Governance.hs:204,208
    mk('finish: a malformed vote entry in the spent datum', case(gov_raw_votes([(C.b(G1), C.boolean(True)), (C.b(G2), C.Constr(2, ()))]), finish(), outs=[cont(gov(b'law-1', MPH, None))]), 'reject'),  # Governance.hs:91,205
    mk('check redeemer has no transition', case(S0, C.Constr(4, ()), outs=[cont(S0)]), 'reject'),  # Governance.hs:109,208
    mk('unknown redeemer constructor', case(S0, C.Constr(5, ()), outs=[cont(S0)]), 'reject'),  # Governance.hs:104-111
    mk('integer redeemer', case(S0, C.i(3), outs=[cont(S0)]), 'reject'),  # Governance.hs:104-111
    mk('integer datum', case(C.i(3), finish(), outs=[cont(S0)]), 'reject'),  # Governance.hs:96-102
    mk('absent datum', case(None, finish(), outs=[cont(S0)]), 'reject'),  # Governance.hs:157-158
    mk('law field is not a Law record', case(C.Constr(0, (C.b(b'law-1'), C.b(MPH), C.nothing())), finish(), outs=[cont(S0)]), 'reject'),  # Governance.hs:73,96-102
    mk('spent output reference is not among the inputs', case(S_OPEN, finish(), outs=[cont(gov(LAW1, MPH, None))], ref_index=7), 'reject'),  # Governance.hs:157-158
    mk('minting purpose twin (the forwarding policy is another script)', case(S0, mint(), outs=[cont(S0)], purpose=MINT), 'reject'),  # Governance.hs:156-166
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
