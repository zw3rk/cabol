# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-087-utxo-indexer):
#   unit: CU-087-utxo-indexer
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/multi-utxo-indexer.ak
#   fetched blob sha: e3476b9f30b4a964a41a98988bd53109143d22d4 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3f rewrite): the library helper one_to_one_no_redeemer takes
# indices, spending_script_hash, inputs, outputs and validation_logic
# (multi-utxo-indexer.ak:18-24). The battery instantiates a spending validator
# over it with spending_script_hash = the validator's own script hash
# (OWN = 0x87*28, resolved from the spent output reference), the index plan
# `indices` carried in the spend redeemer as IndexPlan(Pairs) (Constr 0 [Map],
# a consumer choice, the library takes a plain Pairs argument) and
# validation_logic = the constant-true callback. The oracle below is a
# line-by-line port of the original foldl4 walk (:25-55).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f: map_entry plan
# folds, count_all over tx_input/in_output/out_script_hash).
# WIRE SHAPE (verified row-by-row against the fetched original multi-utxo-indexer.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the helper takes no datum; the consumer's spent datum is unread @ multi-utxo-indexer.ak:18-24;
#   redeemer: indices: Pairs<Int, Int> @ multi-utxo-indexer.ak:19 (a list of
#   Pair(in1, out1) integer pairs, Data Map; the consumer wraps it as Constr 0 [Map];
#   malformed rows feed a bare integer and a non-integer pair value)
# WIRE-DATUM: Constr(tags=0;arity=0) @ multi-utxo-indexer.ak:18-24 | none @ multi-utxo-indexer.ak:18-24
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ multi-utxo-indexer.ak:19 | int (malformed non-record plan) @ multi-utxo-indexer.ak:19
#   row 1: multi-utxo-indexer.ak:34-41 (one own input at position 0 paired with output 0: both ACCEPT)
#   row 2: multi-utxo-indexer.ak:34-50 (own inputs at positions 0 and 2 around a key input, paired with outputs 0 and 1: both ACCEPT)
#   row 3: multi-utxo-indexer.ak:34-50 (own inputs at positions 1 and 3, output indices 0 and 2 skipping output 1: both ACCEPT)
#   row 4: multi-utxo-indexer.ak:34-50 (a foreign script input is skipped without a pair: both ACCEPT)
#   row 5: multi-utxo-indexer.ak:34-50 (a key-credential input with the own hash bytes is not Script(hash) and needs no pair: both ACCEPT)
#   row 6: multi-utxo-indexer.ak:34-50 (a reference input at the own script does not count as a spent input: both ACCEPT)
#   row 7: multi-utxo-indexer.ak:18-24 (a unit datum on the spent input is not read: both ACCEPT)
#   row 8: multi-utxo-indexer.ak:36 (two own inputs but one pair: the plan is exhausted, both REJECT)
#   row 9: multi-utxo-indexer.ak:54 (one own input but two pairs: leftover pair, both REJECT)
#   row 10: multi-utxo-indexer.ak:38 (the pair names a key input position: i != in1, both REJECT)
#   row 11: multi-utxo-indexer.ak:38 (input positions listed in descending order: both REJECT)
#   row 12: multi-utxo-indexer.ak:38 (output positions not ascending: out1 = out0, both REJECT)
#   row 13: multi-utxo-indexer.ak:39 (the output position is beyond the outputs: expect Some fails, both REJECT)
#   row 14: multi-utxo-indexer.ak:38 (a negative output position: out1 > -1 fails, both REJECT)
#   row 15: multi-utxo-indexer.ak:36 (an empty plan with an own input: both REJECT)
#   row 16: multi-utxo-indexer.ak:19 (a plan pair value is bytes, not an integer: both REJECT)
#   row 17: multi-utxo-indexer.ak:19 (the redeemer is a bare integer, not the plan record: both REJECT)
#   row 18: multi-utxo-indexer.ak:18-24 (a minting purpose is not a spending consumer: both REJECT)
#   row 19: multi-utxo-indexer.ak:38 (duplicate input position in the plan: in1 = in0, both REJECT)
#!/usr/bin/env python3
"""Battery CU-087 utxo-indexer (PARTIAL: one_to_one_no_redeemer, constant-true callback).

Oracle: pinned lib/aiken-design-patterns/multi-utxo-indexer.ak @ dab05940,
one_to_one_no_redeemer (:18-56), ported literally as `oracle` below: walk
the inputs with position i; for each input at Script(own) consume the next
(in1, out1) pair requiring i == in1 && in1 > in0 && out1 > out0 (seeds -1),
the output at out1 must exist, validation_logic is True; leftover pairs
fail. one_to_one_with_redeemer (:68-132) is not instantiated.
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
UNIT = "CU-087-utxo-indexer"
TAG = "cu087"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWN = bytes.fromhex("87" * 28)
FOREIGN = bytes.fromhex("88" * 28)
KEYH = bytes.fromhex("77" * 28)
R0 = C.Constr(0, ())


def addr(cred_tag, h):
    # Address { payment_credential: Constr cred_tag [hash], stake_credential: None }
    return C.Constr(0, (C.Constr(cred_tag, (C.b(h),)), C.Constr(1, ())))


def out(cred_tag, h, lovelace=2_000_000):
    return C.Constr(0, (addr(cred_tag, h), C.ada_value(lovelace), C.Constr(0, ()), C.Constr(1, ())))


def inp(ix, cred_tag, h):
    return C.Constr(0, (C.tx_out_ref(bytes([0x10 + ix]) * 32, ix), out(cred_tag, h)))


S, K, F = ("script", 1, OWN), ("key", 0, KEYH), ("foreign", 1, FOREIGN)
SCRIPT_OWN = (1, OWN)
KEY_OWN_BYTES = (0, OWN)


def mk_inputs(kinds):
    return [inp(ix, t, h) for ix, (_n, t, h) in enumerate(kinds)]


def plan(pairs):
    return C.Constr(0, (C.Map(tuple((C.i(a), C.i(b)) for a, b in pairs)),))


def oracle(kinds, n_outputs, pairs):
    """Literal port of the original walk (multi-utxo-indexer.ak:25-55)."""
    remaining = list(pairs)
    in0 = out0 = -1
    for i, (_n, t, h) in enumerate(kinds):
        if (t, h) == (1, OWN):
            if not remaining:
                return "reject"
            in1, out1 = remaining[0]
            if i == in1 and in1 > in0 and out1 > out0:
                if not (0 <= out1 < n_outputs):
                    return "reject"
                remaining = remaining[1:]
                in0, out0 = in1, out1
            else:
                return "reject"
    return "accept" if not remaining else "reject"


def ctx(kinds, n_outputs, red, datum=None, own_ix=None, ref_inputs=(), purpose_minting=False):
    ins = mk_inputs(kinds)
    if own_ix is None:
        own_ix = next(ix for ix, (_n, t, h) in enumerate(kinds) if (t, h) == (1, OWN))
    outputs = [out(0, KEYH, 3_000_000 + k) for k in range(n_outputs)]
    info = C.tx_info(inputs=ins, reference_inputs=list(ref_inputs), outputs=outputs,
                     tx_id=bytes.fromhex("ee" * 32))
    if purpose_minting:
        sinfo = C.minting_script_info(OWN)
    else:
        sinfo = C.spending_script_info(bytes([0x10 + own_ix]) * 32, own_ix, datum)
    return C.script_context(info, red, sinfo)


rows = []


def R(cite, desc, name, kinds, n_out, pairs, datum=None, red=None, v=None, **kw):
    red = plan(pairs) if red is None else red
    verdict = v if v is not None else oracle(kinds, n_out, pairs)
    rows.append((cite, desc, name, ctx(kinds, n_out, red, datum, **kw), datum, red, verdict))


W1 = "multi-utxo-indexer.ak:34-41"
W2 = "multi-utxo-indexer.ak:34-50"
R(W1, "one own input at position 0 paired with output 0: both ACCEPT",
  "single pair", [S], 1, [(0, 0)])
R(W2, "own inputs at positions 0 and 2 around a key input, paired with outputs 0 and 1: both ACCEPT",
  "two pairs with key between", [S, K, S], 2, [(0, 0), (2, 1)])
R(W2, "own inputs at positions 1 and 3, output indices 0 and 2 skipping output 1: both ACCEPT",
  "gapped outputs", [K, S, K, S], 3, [(1, 0), (3, 2)])
R(W2, "a foreign script input is skipped without a pair: both ACCEPT",
  "foreign script skipped", [S, F], 1, [(0, 0)])
R(W2, "a key-credential input with the own hash bytes is not Script(hash) and needs no pair: both ACCEPT",
  "key credential with own hash", [S, ("keyown", 0, OWN)], 1, [(0, 0)])
R(W2, "a reference input at the own script does not count as a spent input: both ACCEPT",
  "reference input ignored", [S], 1, [(0, 0)], ref_inputs=[inp(5, 1, OWN)])
R("multi-utxo-indexer.ak:18-24", "a unit datum on the spent input is not read: both ACCEPT",
  "datum ignored", [S], 1, [(0, 0)], datum=R0)
R("multi-utxo-indexer.ak:36", "two own inputs but one pair: the plan is exhausted, both REJECT",
  "plan exhausted", [S, S], 2, [(0, 0)])
R("multi-utxo-indexer.ak:54", "one own input but two pairs: leftover pair, both REJECT",
  "leftover pair", [S], 2, [(0, 0), (1, 1)])
R("multi-utxo-indexer.ak:38", "the pair names a key input position: i != in1, both REJECT",
  "pair at key input", [K, S], 1, [(0, 0)], own_ix=1)
R("multi-utxo-indexer.ak:38", "input positions listed in descending order: both REJECT",
  "descending inputs", [S, S], 2, [(1, 0), (0, 1)])
R("multi-utxo-indexer.ak:38", "output positions not ascending: out1 = out0, both REJECT",
  "outputs not ascending", [S, S], 2, [(0, 1), (1, 1)])
R("multi-utxo-indexer.ak:39", "the output position is beyond the outputs: expect Some fails, both REJECT",
  "output out of range", [S], 1, [(0, 5)])
R("multi-utxo-indexer.ak:38", "a negative output position: out1 > -1 fails, both REJECT",
  "negative output", [S], 1, [(0, -1)])
R("multi-utxo-indexer.ak:36", "an empty plan with an own input: both REJECT",
  "empty plan", [S], 1, [])
rows.append(("multi-utxo-indexer.ak:19", "a plan pair value is bytes, not an integer: both REJECT",
             "pair value bytes",
             ctx([S], 1, C.Constr(0, (C.Map(((C.i(0), C.b(b"x")),)),))), None,
             C.Constr(0, (C.Map(((C.i(0), C.b(b"x")),)),)), "reject"))
rows.append(("multi-utxo-indexer.ak:19", "the redeemer is a bare integer, not the plan record: both REJECT",
             "redeemer not record", ctx([S], 1, C.i(0)), None, C.i(0), "reject"))
rows.append(("multi-utxo-indexer.ak:18-24", "a minting purpose is not a spending consumer: both REJECT",
             "minting purpose", ctx([S], 1, plan([(0, 0)]), purpose_minting=True), None, plan([(0, 0)]), "reject"))
R("multi-utxo-indexer.ak:38", "duplicate input position in the plan: in1 = in0, both REJECT",
  "duplicate input position", [S, S], 2, [(0, 0), (0, 1)])

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
