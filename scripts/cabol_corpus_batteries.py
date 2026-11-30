#!/usr/bin/env python3
"""Wire-shape verdict batteries for the CABOL corpus ledger (ADDENDUM 16).

One entry per corpus unit: a list of battery rows. Each row applies the
unit's compiled validator to a Plutus V3 ScriptContext built in the
ORIGINAL's own wire shape (standard ledger encoding, built with
scripts/cost/contexts.py — whose Maybe convention, Just = Constr 0 /
Nothing = Constr 1, matches the ledger's makeIsDataSchemaIndexed
''Maybe [('Just, 0), ('Nothing, 1)] pin) and records the exact original
verdict (expect_original, from source semantics) and the CABOL verdict
(expect_cabol) the runner must reproduce at default and -O1 with the
approved pluc.

Row kinds:
  wire    - on-wire accept/reject in original shape (fidelity evidence)
  purpose - wrong-purpose invocation must reject (LD-C3 narrowing)
  gap     - source-accepting invocation CABOL rejects (disclosed gap proof)

No checked-in blobs: every context is built programmatically so the
evidence is reproducible (same rule as test_cabol_purpose_evidence.py).
"""

import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts", "cost"))
import hashlib  # noqa: E402

import contexts as C  # noqa: E402

# --- named test keys (28-byte payment-key hashes) ---------------------------
K_ALICE = bytes.fromhex("aa" * 28)
K_BOB = bytes.fromhex("bb" * 28)
K_ORACLE = bytes.fromhex("cc" * 28)
K_SELLER = bytes.fromhex("dd" * 28)
K_BIDDER = bytes.fromhex("ee" * 28)
K_ZERO = bytes(28)
K_NOBODY = bytes.fromhex("00" * 27 + "ff")
TXID_A = bytes.fromhex("11" * 32)
TXID_B = bytes.fromhex("22" * 32)
POLICY_P = bytes.fromhex("70" * 28)


K_VAULT = bytes.fromhex("c3" * 28)
K_BUYER = K_BIDDER


def spend(datum=None, redeemer=None, signatories=(), lower=0, inputs=(),
          outputs=(), mint=None, tx_id=TXID_A, out_ref=TXID_A,
          out_index=0, validity=None, tx_extra=None):
    """Spending ScriptContext in original wire shape."""
    kw = dict(signatories=signatories, lower=lower, datum=datum,
              redeemer=(C.i(0) if redeemer is None else redeemer),
              inputs=inputs, outputs=outputs, mint=mint, out_ref=out_ref,
              out_index=out_index, tx_id=tx_id)
    if validity is not None:
        kw["validity"] = validity
    if tx_extra:
        kw.update(tx_extra)
    return C.spending_context(**kw)


def mint(redeemer=None, mint=None, currency=POLICY_P, signatories=(),
         tx_id=TXID_A, inputs=(), outputs=()):
    """Minting ScriptContext in original wire shape."""
    if redeemer is None:
        redeemer = C.i(0)
    return C.purpose_context(
        "minting", redeemer=redeemer,
        info=C.tx_info(mint=mint, signatories=signatories, tx_id=tx_id,
                       inputs=inputs, outputs=outputs),
        currency=currency)


def wrong_purpose(purpose, **kw):
    """A well-formed context of another purpose (must reject)."""
    return C.purpose_context(purpose, **kw)


def row(name, ctx, expect_original, expect_cabol, kind="wire", note=""):
    return {"battery": name, "ctx": ctx, "expect_cabol": expect_cabol,
            "expect_original": expect_original, "kind": kind, "note": note}


def val(lovelace, assets=()):
    """TxOut Value: lovelace plus per-(policy, name, qty) assets."""
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_policy = {}
    for pol, name, qty in assets:
        by_policy.setdefault(pol, []).append((name, qty))
    for pol, items in by_policy.items():
        entries.append(
            (C.b(pol),
             C.Map(tuple((C.b(n), C.i(q)) for n, q in items))))
    return C.Map(tuple(entries))


K_SCRIPT = bytes.fromhex("5c" * 28)


def script_address(h):
    """Enterprise address with a script credential (no staking)."""
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))


def tx_out_value(pkh, value, datum=None, addr=None):
    """TxOut with an explicit Value and optional inline datum."""
    if addr is None:
        addr = C.ledger_address(pkh)
    """TxOut with an explicit Value and optional inline datum."""
    if datum is None:
        od = C.Constr(C.NO_OUTPUT_DATUM_TAG, ())
    else:
        od = C.Constr(2, (datum,))
    return C.Constr(C.TX_OUT_TAG, (addr, value, od, C.nothing()))


def always():
    """Unbounded validity range [-inf, +inf] (Always)."""
    neg = C.Constr(0, ())
    pos = C.Constr(2, ())
    t = C.Constr(1, ())
    return C.Constr(0, (C.Constr(0, (neg, t)), C.Constr(0, (pos, t))))


def tx_in_value(tx_id, index, pkh, value, datum=None, addr=None):
    """TxInInfo with an explicit resolved-output Value/datum."""
    if datum is None:
        out = tx_out_value(pkh, value, None, addr)
    else:
        out = tx_out_value(pkh, value, datum, addr)
    return C.Constr(0, (C.tx_out_ref(tx_id, index), out))


def own_input(value, datum=None):
    """The script's own input at the spending ref (TXID_A#0).

    Sources that locate their own input (find_input /
    resolve_spent_utxo / ownHash) fail on a context without it, so
    every source-accepting spending row of those units must carry
    it (r2 review). Value is unit-plausible; datum is the row's
    datum (the resolved spent output carries it). Execution
    enforces presence: a row missing its own input fails the run
    with a verdict mismatch.
    """
    return tx_in_value(TXID_A, 0, K_VAULT, value, datum)


# Units whose sources locate their own input: every ACCEPT/ACCEPT
# spending row of these units must carry the own input at TXID_A#0
# (r2 review: the recorded context without it is not source-accepting).
# CU-035 is deliberately excluded: its artifact folds the configured
# (policy, asset) total over ALL spent inputs with unconfigured
# placeholders colliding with the lovelace map key, so any
# lovelace-bearing input flips the escape hatch to the guarded branch
# (executed: a 2M-lovelace own input REJECTs both signers at both
# levels; empty/zero inputs ACCEPT). Its source takes the None-branch
# escape on input-free contexts, so the premise does not hold there.
OWN_INPUT_UNITS = frozenset({
    "CU-012-cardano-foundation-template-crowdfund-sc",
    "CU-014-cardano-foundation-template-decentralize",
    "CU-022-cardano-foundation-template-htlc-scalus",
    "CU-039-cardano-foundation-template-vault-aiken",
    "CU-094-mesh-marketplace",
    "CU-097-mesh-swap",
    "CU-105-opshin-example-marketplace",
    "CU-106-opshin-example-micropayments",
    "CU-107-opshin-example-nft-marketplace-validator",
    "CU-112-opshin-example-vesting",
    "CU-127-muesliswap-order-book-contracts",
    "CU-146-plutus-apps-use-case-ping-pong",
    "CU-149-plutus-apps-use-case-sealed-bid-auction",
    "CU-154-plutus-apps-use-case-vesting",
    "CU-234-hebi-example-contracts",
})


def row_has_own_input(ctx):
    """True when the spending context resolves its own input TXID_A#0.

    Static structural check (no execution): the TxInfo inputs list
    must contain a TxInInfo whose out-ref is (TXID_A, 0). The checker
    rule CABOL-CR-014 applies this to every source-accepting row of
    OWN_INPUT_UNITS; the module self-check below fails the import
    when a row loses its own input.
    """
    try:
        txinfo = ctx.fields[0]
        inputs = txinfo.fields[0]
        want = C.tx_out_ref(TXID_A, 0)
        return any(item.fields[0] == want for item in inputs.items)
    except (AttributeError, IndexError, TypeError):
        return False


# Gap rows whose notes assert a CABOL surface capability is missing.
# A note matches when it carries one of these phrases (case-insensitive).
CAP_PROBE_KEYWORDS = (
    "inexpressible",
    "unprobeable",
    "no value probe",
    "no list-of-records spelling",
    "uncomputable",
    "not rendered",
)

# Capability probes (r3, B5.1; lang-lane-common rule 19): one probe per
# missing-capability gap claim. Each entry binds a gap row to the
# capability tag quoted from its note and to a negative probe program
# under scripts/cabol_cap_probes/ that exercises only that capability
# via a valid CABOL CALL "<missing-builtin>" spelling (the locked route
# must refuse it at builtin resolution with "Unknown function"; a
# compiling probe falsifies the claim). The checker (CABOL-CR-013) pins
# this table plus CAP_WAIVERS: every matching gap row needs its probe
# or its waiver, and every probe/waiver needs its matching row.
# R5 honesty revision: the r4 probes used invented COBOL verbs that fail
# at Syntax error regardless of capability (vacuous). R5 probes use valid
# CALL syntax so compilation reaches builtin resolution and fails with
# "Unknown function" (would pass if the builtin shipped). Two syntax-level
# gaps with no CALL spelling live in CAP_WAIVERS instead.
CAP_PROBES = {
    "CAP-01": {
        "unit": "CU-014-cardano-foundation-template-decentralize",
        "battery": "revoke-fail-closed",
        "capability": "reference-input token scan",
        "probe": "CAP-01-reference-input-token-scan.cabol",
        "missing_builtin": "value-of-nth-reference-input-asset",
    },
    "CAP-03": {
        "unit": "CU-183-marlowe-example-zero-coupon-bond-variant",
        "battery": "close-shaped",
        "capability": "continuation tag",
        "probe": "CAP-03-continuation-tag.cabol",
        "missing_builtin": "read-output-datum",
    },
    "CAP-04": {
        "unit": "CU-212-pebble-two-party-escrow",
        "battery": "accept-shaped",
        "capability": "attested datum read",
        "probe": "CAP-04-attested-datum-read.cabol",
        "missing_builtin": "read-attested-datum-field-int",
    },
    "CAP-05": {
        "unit": "CU-214-reward-governance-votes",
        "battery": "claim-shaped",
        "capability": "vote-presence lookup",
        "probe": "CAP-05-vote-presence-lookup.cabol",
        "missing_builtin": "count-tx-votes",
    },
    "CAP-07": {
        "unit": "CU-139-plutus-apps-use-case-simple-escrow",
        "battery": "redeem-fail-closed",
        "capability": "valuePaidTo",
        "probe": "CAP-07-value-paid-to.cabol",
        "missing_builtin": "value-geq",
    },
    "CAP-08": {
        "unit": "CU-234-hebi-example-contracts",
        "battery": "buy-double-spend",
        "capability": "check_single_utxo_spent",
        "probe": "CAP-08-check-paid.cabol",
        "missing_builtin": "count-tx-inputs-at-own-address",
    },
    "CAP-09": {
        "unit": "CU-028-cardano-foundation-template-price-bet-sc",
        "battery": "win-shaped",
        "capability": "no value probe",
        "probe": "CAP-09-beacon-value-probe.cabol",
        "missing_builtin": "value-of-reference-input-asset",
    },
    "CAP-11": {
        "unit": "CU-153-plutus-apps-use-case-uniswap",
        "battery": "swap-shaped",
        "capability": "ordering uncomputable",
        "probe": "CAP-11-lpticker-ordering.cabol",
        "missing_builtin": "token-name-of-nth-input-asset",
    },
}

# Syntax-level capability gaps with no CALL spelling: no builtin name could
# represent them (control-flow / record-type features, not value probes).
# Each waiver binds the gap row and discloses why no probe program can
# falsify it; the checker (CABOL-CR-013) and the bite tests pin this table.
CAP_WAIVERS = {
    "CAP-02": {
        "unit": "CU-082-wingriders-parsing-comparison",
        "battery": "wellformed-evolve",
        "capability": "request walk",
        "reason": "list traversal control-flow (CBL-25): iterating the redeemer-embedded request list with early exit needs loop/dispatch control, not a value probe; no CALL spelling can express a walk",
    },
    "CAP-06": {
        "unit": "CU-094-mesh-marketplace",
        "battery": "buy-dropped",
        "capability": "inputs_at proceeds fee check",
        "reason": "validator-parameter plus own-input-resolution structure (CBL-25): the fee leg needs the owner Address and fee-basis-points validator parameters (undeclared; relocating them changes the encoding and trust model) and the proceeds legs need the resolved own input's lovelace plus the singleton count at the resolved own address (outref resolution has no spelling); no single CALL spelling can express parameter provision or outref resolution",
    },
    "CAP-10": {
        "unit": "CU-047-jpg-store-contracts-v3",
        "battery": "buy-shaped",
        "capability": "no list-of-records spelling",
        "reason": "record-type plus traversal (CBL-25): a datum-embedded list of payout records needs a record type and iteration with output-datum extraction and whole-address equality; no single CALL spelling can express list-of-records",
    },
}

# unit_id -> list of rows ----------------------------------------------------
BATTERIES = {}

# Units whose committed .cabol artifact is refused by the locked compiler
# route, so no executable battery verdicts exist for them. They keep
# their ledger record (artifact sha, files, pins) with empty battery
# rows and class RECORDED GAP; the checker exempts them from the
# artifact-needs-batteries coverage rule (CABOL-CR-012) on the strength
# of this table. Reason strings cite the refusing compiler rule.
UNCOMPILABLE = {
    "CU-063-zklogin-aiken":
        "CBL-82: subscripted read through DYNAMIC group PROOFS "
        "(locked surface refuses; artifact predates the lock)",
    "CU-085-merkleized-validator":
        "CBL-82: subscripted read through DYNAMIC group "
        "DELEGATED-REDEEMERS (locked surface refuses; artifact "
        "predates the lock)",
}

# --- CU-111 opshin simple-script (spending; tree relocated to datum) ---------
# Source: simple_script.py — Script tree was a validator PARAMETER; the
# translation carries it in the spending datum (Just tree).
_SIG0 = lambda k: C.Constr(0, (C.b(k),))          # SIG[pkh] tree
_BOTH_SIG = C.Constr(1, (C.List((_SIG0(K_ALICE), _SIG0(K_BOB))),))


def _cu111_datum_sig():
    return _SIG0(K_ALICE)


BATTERIES["CU-111-opshin-example-simple-script"] = [
    row("sig-present",
        spend(datum=_cu111_datum_sig(), signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "Constr 0 SIG arm exact: owner signature present"),
    row("sig-absent",
        spend(datum=_cu111_datum_sig(), signatories=(K_BOB,)),
        "REJECT", "REJECT", "wire",
        "Constr 0 SIG arm exact: owner signature missing"),
    row("allof-tree-fail-closed",
        spend(datum=_BOTH_SIG, signatories=(K_ALICE, K_BOB)),
        "ACCEPT", "REJECT", "gap",
        "Constr 1 ALLOF: source accepts with both sigs; translation "
        "fail-closed (LIMITATIONS recorded gap)"),
    row("missing-datum",
        spend(datum=None, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "source ignores datum (tree was a parameter); translation "
        "requires Just (boundary strengthening)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-148 plutus pubkey (spending; authorized key relocated to datum) ----
# Source: mkValidator with the key as a validator PARAMETER and () datum;
# translation carries Just(authorized pkh) in the spending datum.
BATTERIES["CU-148-plutus-apps-use-case-pubkey"] = [
    row("owner-spend-datum-key",
        spend(datum=C.just(C.b(K_ALICE)), redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "sole signer gate exact once the relocated key is present "
        "(datum value is itself Just pkh, so the wire carries "
        "Just (Just pkh))"),
    row("stranger-spend",
        spend(datum=C.just(C.b(K_ALICE)), redeemer=C.Constr(0, ()),
              signatories=(K_BOB,)),
        "REJECT", "REJECT", "wire",
        "txSignedBy fails for a non-authorized signer"),
    row("unit-datum-original-shape",
        spend(datum=C.Constr(0, ()), redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "original () datum: source accepts (key was a parameter); "
        "translation rejects (key relocated to datum; ADDENDUM 16 "
        "rewrite: typed script parameters)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-001 anonymous-data (spending; fail-closed, dual-purpose source) -----
# Source accepts well-formed commits and valid reveals; the artifact
# accepts no invocation of any purpose (mint arm unrendered, LD-C3).
BATTERIES["CU-001-cardano-foundation-template-anonymous-da"] = [
    row("commit-shaped-spend",
        spend(datum=C.b(b"commitment-bytes"),
              redeemer=C.b(b"reveal-nonce"),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "well-formed commit/reveal-shaped spend: source accepts, "
        "artifact fail-closed (LIMITATIONS CU-001 shape)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: only the spending entry is rendered"),
]

# --- CU-025 payment-split aiken (spending; unconditional REJECT body) -------
BATTERIES["CU-025-cardano-foundation-template-payment-spli"] = [
    row("equal-split-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE),
                                        C.List((C.b(K_BOB),)))),
              redeemer=C.b(b"msg"),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "equal-split-shaped spend: source accepts, single REJECT body"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-026 payment-split scalus (spending; unconditional REJECT body) ------
_CU026_DATUM = C.Constr(0, (C.List((C.b(K_ALICE), C.b(K_BOB))),))


BATTERIES["CU-026-cardano-foundation-template-payment-spli"] = [
    row("equal-split-shaped",
        spend(datum=_CU026_DATUM, redeemer=C.i(0)),
        "ACCEPT", "REJECT", "gap",
        "equal-split-shaped spend: source accepts, single REJECT body"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-055 cardano-options (spending; all five arms fail closed) -----------
BATTERIES["CU-055-cardano-options"] = [
    row("proposal-close-shaped",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "ProposalDatum/CloseOrUpdateProposal-shaped: source accepts, "
        "all arms fail closed behind datum-shape expects"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-059 charli3 oracle (spending; every arm rejects, placeholders) ------
BATTERIES["CU-059-charli3-pull-oracle-contracts"] = [
    row("aggstate-shaped",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "AggState-shaped arm: source conditionally accepts; every arm "
        "rejects (unpinned WS-OWN-HASH placeholders)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-060 pyth crosschain (rewarding; reject-all) --------------------------
# Source accepts fully-verified zero-withdrawals; artifact accepts nothing.
_PYTH_CRED = C.Constr(1, (C.b(K_ALICE),))
BATTERIES["CU-060-pyth-crosschain-cardano-components"] = [
    row("zero-withdrawal",
        C.purpose_context(
            "rewarding",
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A),
            pkh=K_ALICE),
        "ACCEPT", "REJECT", "gap",
        "fully-verified zero-withdrawal: source accepts, artifact "
        "reject-all (CBL-28(b))"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "rewarding-only artifact rejects spending invocations"),
]


def mint_two(policy, n1, q1, n2, q2):
    """Mint Value with two token names under one policy."""
    inner = C.Map(((C.b(n1), C.i(q1)), (C.b(n2), C.i(q2))))
    return C.Map((((C.b(policy), inner),)))


def tx_out_inline(pkh, lovelace, datum):
    """TxOut carrying an inline datum (OutputDatum = Constr 2 [datum])."""
    return C.Constr(C.TX_OUT_TAG,
                    (C.ledger_address(pkh), C.ada_value(lovelace),
                     C.Constr(2, (datum,)), C.nothing()))


def tx_in_inline(tx_id, index, pkh, lovelace, datum):
    """TxInInfo whose resolved output carries an inline datum."""
    return C.Constr(0, (C.tx_out_ref(tx_id, index),
                        tx_out_inline(pkh, lovelace, datum)))

# --- CU-007 bet-aiken (spending; WS-OWN-HASH placeholder fail-closed) -------
# Source-accepting JOIN/ANNOUNCE shapes reject as-shipped: the token census
# reads 0 while WS-OWN-HASH is unresolved (LIMITATIONS CU-007 banner).
_CU007_DATUM_OPEN = C.Constr(0, (C.b(K_ALICE), C.b(b""),
                                         C.b(K_ORACLE), C.i(1000)))
_CU007_DATUM_JOINED = C.Constr(0, (C.b(K_ALICE), C.b(K_BOB),
                                          C.b(K_ORACLE), C.i(1000)))
BATTERIES["CU-007-cardano-foundation-template-bet-aiken"] = [
    row("valid-join",
        spend(datum=_CU007_DATUM_OPEN, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 500)),
        "ACCEPT", "REJECT", "gap",
        "JOIN legs exact modulo token identity; placeholder census "
        "reads 0 so the arm rejects as-shipped"),
    row("zero-lovelace-win",
        spend(datum=_CU007_DATUM_JOINED,
              redeemer=C.Constr(1, (C.b(K_BOB),)),
              signatories=(K_ORACLE,), lower=2000),
        "ACCEPT", "REJECT", "gap",
        "source accepts a 0-lovelace payout; proxy requires payout>0"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: mint arm unrendered, rejects at TAG 1 boundary"),
]

# --- CU-008 bet-scalus (spending; WS-OWN-HASH placeholder fail-closed) ------
_CU008_DATUM_OPEN = C.Constr(0, (C.b(K_ALICE), C.b(b""),
                                         C.b(K_ORACLE), C.i(1000)))
BATTERIES["CU-008-cardano-foundation-template-bet-scalus"] = [
    row("valid-join",
        spend(datum=_CU008_DATUM_OPEN, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 500)),
        "ACCEPT", "REJECT", "gap",
        "JOIN re-expressed modulo token legs; placeholder census "
        "reads 0 so the arm rejects as-shipped"),
    row("player2-timeout",
        spend(datum=_CU008_DATUM_OPEN, redeemer=C.Constr(2, ()),
              signatories=(K_BOB,), lower=2000),
        "ACCEPT", "REJECT", "gap",
        "TIMEOUT signer tightened fail-closed to P1 as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: mint arm unrendered"),
]

# --- CU-010 constant-product pool (spending; pool/token placeholders) -------
_CU010_DATUM = C.Constr(0, (C.i(1000), C.i(1000), C.i(100)))
BATTERIES["CU-010-cardano-foundation-template-constant-pro"] = [
    row("valid-swap",
        spend(datum=_CU010_DATUM,
              redeemer=C.Constr(2, (C.b(b"t0"), C.i(100), C.i(90)))),
        "ACCEPT", "REJECT", "gap",
        "invariant-keeping swap: source accepts; pool/token cells "
        "unpinned so the arm rejects as-shipped"),
    row("valid-deposit",
        spend(datum=_CU010_DATUM,
              redeemer=C.Constr(0, (C.i(100), C.i(100)))),
        "ACCEPT", "REJECT", "gap",
        "mint endpoint dropped (LD-C3): deposit cannot complete"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-011 crowdfund-aiken (spending; WS-OWN-HASH placeholder) -------------
_CU011_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.i(1000), C.i(500),
         C.List((C.Constr(0, (C.b(K_BOB), C.i(100))),))))
BATTERIES["CU-011-cardano-foundation-template-crowdfund-ai"] = [
    row("valid-donate",
        spend(datum=_CU011_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 200)),
        "ACCEPT", "REJECT", "gap",
        "pot-growing donate: source accepts; census reads 0 while "
        "WS-OWN-HASH is unresolved"),
    row("valid-reclaim",
        spend(datum=_CU011_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_BOB,), lower=1000),
        "ACCEPT", "REJECT", "gap",
        "RECLAIM arm reject-all (disclosed)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-013 decentralize-aiken (spending; WS-OWN-HASH placeholder) ----------
_CU013_DATUM = C.Constr(0, (C.b(K_ALICE), C.b(b"delegates-opaque")))
BATTERIES["CU-013-cardano-foundation-template-decentralize"] = [
    row("owner-rotation",
        spend(datum=_CU013_DATUM,
              redeemer=C.Constr(0, (C.b(K_BOB),)),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "owner-signed rotation: source accepts; address keying needs "
        "WS-OWN-HASH so the arm rejects as-shipped"),
    row("double-add",
        spend(datum=_CU013_DATUM,
              redeemer=C.Constr(1, (C.b(K_BOB), C.b(b"e"))),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "two-delegate add in one tx: source rejects on the length leg; "
        "the artifact rejects at the fail-closed own-input census "
        "(unresolved WS-OWN-HASH), never reaching the arm"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-016 editable-nft (spending; WS-OWN-HASH placeholder) ----------------
_CU016_DATUM = C.Constr(0, (C.b(b"token-id"), C.b(b"data"), C.Constr(1, ())))

BATTERIES["CU-016-cardano-foundation-template-editable-nft"] = [
    row("valid-unsealed-edit",
        spend(datum=_CU016_DATUM,
              redeemer=C.Constr(0, (C.i(0), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "unsealed edit: source accepts; token census needs "
        "WS-OWN-HASH so arms reject as-shipped"),
    row("valid-burn",
        spend(datum=_CU016_DATUM,
              redeemer=C.Constr(1, (C.i(0),))),
        "ACCEPT", "REJECT", "gap",
        "Burn spend arm fail-closed: mint quantity -1 legs for ref and user names (CBL-28b)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-017 escrow-aiken (spending; CancelTrade/Initiation exact) -----------
# Initiation = Constr 0 [initiator-Address, assets]; initiator Address =
# Constr 0 [Constr 0 [pkh], Constr 1 []] (pubkey, no staking).
_CU017_INITIATOR = C.Constr(
    0, (C.Constr(0, (C.b(K_ALICE),)), C.Constr(1, ())))
_CU017_INITIATION = C.Constr(0, (_CU017_INITIATOR, C.Map(())))
_CU017_DATUM = _CU017_INITIATION
_CU017_ACTIVE = C.Constr(
    1, (_CU017_INITIATOR, C.Map(()), C.b(K_BOB), C.Map(())))
BATTERIES["CU-017-cardano-foundation-template-escrow-aiken"] = [
    row("cancel-initiation",
        spend(datum=_CU017_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              inputs=(tx_in_inline(TXID_A, 3, K_VAULT, 2000,
                                   _CU017_INITIATION),),
              outputs=(), out_index=3),
        "ACCEPT", "ACCEPT", "wire",
        "CancelTrade over Initiation: one input at own address, no "
        "continuing output, inline Initiation datum, initiator signs"),
    row("cancel-wrong-signer",
        spend(datum=_CU017_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BOB,),
              inputs=(tx_in_inline(TXID_A, 3, K_VAULT, 2000,
                                   _CU017_INITIATION),),
              outputs=(), out_index=3),
        "REJECT", "REJECT", "wire",
        "initiator signature missing"),
row("cancel-active-escrow-fail-closed",
        spend(datum=_CU017_ACTIVE,
              redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              inputs=(tx_in_inline(TXID_A, 3, K_VAULT, 2000,
                                   _CU017_ACTIVE),),
              outputs=(), out_index=3),
        "ACCEPT", "REJECT", "gap",
        "ActiveEscrow cancel repays BOTH deposits (value legs "
        "unrendered): source accepts, arm fail-closed rung b"),
    row("deposit-fail-closed",
        spend(datum=_CU017_DATUM, redeemer=C.Constr(0, (C.b(K_BOB),
                                                        C.Map(()),)),
              signatories=(K_ALICE,),
              inputs=(tx_in_inline(TXID_A, 3, K_VAULT, 2000,
                                   _CU017_INITIATION),),
              outputs=(), out_index=3),
        "ACCEPT", "REJECT", "gap",
        "RecipientDeposit: no signature required by source but "
        "deposit legs unverifiable; arm rejects (rung b)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-018 escrow-scalus (spending; all three arms exact) ------------------
# Config = Constr 0 [seller, buyer, escrow, init].
_CU018_CONFIG = C.Constr(
    0, (C.b(K_SELLER), C.b(K_BIDDER), C.i(2000), C.i(1000)))
_CU018_DATUM = _CU018_CONFIG
BATTERIES["CU-018-cardano-foundation-template-escrow-scalu"] = [
    row("deposit",
        spend(datum=_CU018_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BIDDER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1000),),
              outputs=(tx_out_inline(K_VAULT, 3000, _CU018_CONFIG),
                       C.tx_out(K_BIDDER, 5000))),
        "ACCEPT", "ACCEPT", "wire",
        "unfunded contract takes buyer deposit; funded amount and "
        "preserved inline datum exact"),
    row("deposit-wrong-signer",
        spend(datum=_CU018_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_SELLER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1000),),
              outputs=(tx_out_inline(K_VAULT, 3000, _CU018_CONFIG),
                       C.tx_out(K_BIDDER, 5000))),
        "REJECT", "REJECT", "wire",
        "buyer signature missing"),
    row("deposit-tagged-datum",
        spend(datum=C.Constr(1, (C.b(K_SELLER), C.b(K_BIDDER),
                                        C.i(2000), C.i(1000))),
              redeemer=C.Constr(0, ()),
              signatories=(K_BIDDER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1000),),
              outputs=(tx_out_inline(K_VAULT, 3000, _CU018_CONFIG),
                       C.tx_out(K_BIDDER, 5000))),
        "ACCEPT", "REJECT", "gap",
        "tag-1 datum with identical fields: source decoder ignores "
        "tag/tail; surface requires TAG 0 (ADDENDUM 2 strictness)"),
    row("deposit-wrong-amount",
        spend(datum=_CU018_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BIDDER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1000),),
              outputs=(tx_out_inline(K_VAULT, 2500, _CU018_CONFIG),
                       C.tx_out(K_BIDDER, 5000))),
        "REJECT", "REJECT", "wire",
        "contract output underfunded"),
    row("pay",
        spend(datum=_CU018_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BIDDER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 3000),),
              outputs=(C.tx_out(K_SELLER, 3000), C.tx_out(K_BIDDER, 100))),
        "ACCEPT", "ACCEPT", "wire",
        "buyer releases funded contract to seller; seller paid "
        "escrow+init exactly"),
    row("refund",
        spend(datum=_CU018_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_SELLER,),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 3000),),
              outputs=(C.tx_out(K_SELLER, 100), C.tx_out(K_BUYER, 2000))),
        "ACCEPT", "ACCEPT", "wire",
        "seller refunds funded contract to buyer; buyer paid escrow "
        "exactly"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-022 htlc-scalus (spending; timeout/reveal exact on-ledger) ---------
_CU022_PRE = bytes.fromhex("ab" * 32)
_CU022_IMG = hashlib.sha3_256(_CU022_PRE).digest()
_CU022_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.b(K_BOB), C.b(_CU022_IMG), C.i(1000)))
BATTERIES["CU-022-cardano-foundation-template-htlc-scalus"] = [
    row("valid-timeout",
        spend(datum=_CU022_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,), lower=1000,
              inputs=(own_input(val(2000000), _CU022_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "range starts at/after timeout and committer signs"),
    row("early-timeout",
        spend(datum=_CU022_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,), lower=500),
        "REJECT", "REJECT", "wire",
        "range starts before timeout"),
    row("valid-reveal",
        spend(datum=_CU022_DATUM,
              redeemer=C.Constr(1, (C.b(_CU022_PRE),)),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 999),
              inputs=(own_input(val(2000000), _CU022_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "range ends by timeout, receiver signs, sha3 matches"),
    row("wrong-preimage",
        spend(datum=_CU022_DATUM,
              redeemer=C.Constr(1, (C.b(bytes.fromhex("cd" * 32)),)),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 999)),
        "REJECT", "REJECT", "wire",
        "sha3 mismatch rejects"),
    row("long-preimage",
        spend(datum=_CU022_DATUM,
              redeemer=C.Constr(1, (C.b(bytes.fromhex("ab" * 64)),)),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "REJECT", "gap",
        "64-byte preimage: source hashes any length; surface binds "
        "32 bytes (LIMITATIONS disclosed strengthening)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-092 mesh gift-card (minting; card-name/auth-utxo deployment cells) --
# As-shipped the card name is empty: VALUE SPACES lowers to the empty
# bytestring (not 32 spaces), and the mint/burn probes read that name.
_CU092BLANK = b""
BATTERIES["CU-092-mesh-gift-card"] = [
    row("mint-blank-card",
        mint(redeemer=C.Constr(0, ()),
             mint=C.mint_value(POLICY_P, _CU092BLANK, 1),
             currency=POLICY_P,
             inputs=(C.tx_in(bytes(32), 0, K_ALICE, 2000000),)),
        "ACCEPT", "ACCEPT", "wire",
        "authorising UTxO spent, blank card minted at +1 (as-shipped "
        "instance: empty name, zero auth ref)"),
    row("burn-blank-card",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, _CU092BLANK, -1),
             currency=POLICY_P),
        "ACCEPT", "ACCEPT", "wire",
        "blank card burned at -1"),
    row("mint-wrong-name",
        mint(redeemer=C.Constr(0, ()),
             mint=C.mint_value(POLICY_P, b"other-name", 1),
             currency=POLICY_P,
             inputs=(C.tx_in(bytes(32), 0, K_ALICE, 2000000),)),
        "REJECT", "REJECT", "wire",
        "card-name probe reads 0 for other names"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-108 opshin nft minting (minting; weaker: name/seed legs dropped) ----
BATTERIES["CU-108-opshin-example-nft-minting-policy"] = [
    row("over-mint-qty",
        mint(redeemer=C.Constr(0, (C.b(TXID_A), C.i(5))),
             mint=C.mint_value(POLICY_P, b"nft1", 100),
             currency=POLICY_P),
        "REJECT", "ACCEPT", "gap",
        "quantity 100: source requires exactly 1; name/seed/quantity "
        "legs dropped so the artifact accepts (disclosed weakening)"),
    row("ref-idx-too-large",
        mint(redeemer=C.Constr(0, (C.b(TXID_A), C.i(300))),
             mint=C.mint_value(POLICY_P, b"nft1", 1),
             currency=POLICY_P),
        "REJECT", "REJECT", "wire",
        "reference index >= 256 rejects on both"),
    row("two-names",
        mint(redeemer=C.Constr(0, (C.b(TXID_A), C.i(5))),
             mint=mint_two(POLICY_P, b"nft1", 1, b"nft2", 1),
             currency=POLICY_P),
        "REJECT", "REJECT", "wire",
        "two names under the policy reject on both"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-062 payment-subscription (minting; Init fail-closed, Terminate exact)
BATTERIES["CU-062-payment-subscription"] = [
    row("terminate",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, b"subscription", -1),
             currency=POLICY_P),
        "ACCEPT", "ACCEPT", "wire",
        "exactly one entry, subscription token at -1: decision for "
        "decision with validation.ak 214-220"),
    row("terminate-mint-instead-of-burn",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, b"subscription", 1),
             currency=POLICY_P),
        "REJECT", "REJECT", "wire",
        "termination must burn"),
    row("init-fail-closed",
        mint(redeemer=C.Constr(0, (C.i(0), C.i(0), C.i(0))),
             mint=C.mint_value(POLICY_P, b"subscription", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "Init: subscriber/service/schedule legs have no locked "
        "spelling; arm fails closed rung b"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-020 factory-scalus (minting; Create placeholder-gated) -------------
BATTERIES["CU-020-cardano-foundation-template-factory-scal"] = [
    row("valid-create",
        mint(redeemer=C.Constr(0, (C.b(b"tag"), C.b(b"seed"))),
             mint=C.mint_value(POLICY_P, b"product", 1),
             currency=POLICY_P, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "creator-signed single-name create: product-output leg needs "
        "WS-PRODUCT-HASH so the arm rejects as-shipped"),
    row("valid-destroy",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, b"product", -1),
             currency=POLICY_P),
        "ACCEPT", "ACCEPT", "wire",
        "exactly one name burned; quantity leg dropped (banner gap)"),
    row("destroy-wrong-qty-still-accepts",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, b"product", -5),
             currency=POLICY_P),
        "REJECT", "ACCEPT", "gap",
        "-5 burn: source requires -1; quantity leg dropped so the "
        "artifact accepts (disclosed weakening)"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "total on spending validator; LD-C3 mint boundary"),
]

# --- CU-095 mesh nft-minting-machine (minting; reject-all) -------------------
BATTERIES["CU-095-mesh-nft-minting-machine"] = [
    row("mint-shaped",
        mint(redeemer=C.Constr(0, ()),
             mint=C.mint_value(POLICY_P, b"nft1", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "LP mint-shaped invocation: source conditionally accepts; "
        "artifact reject-all (CBL-28(b))"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-005 auction-aiken (spending; BID and END exact on every leg) --------
_CU005_SELLER = K_SELLER
_CU005_EXP = 1000
_CU005_POL = POLICY_P
_CU005_NAME = b"auction-item"
_CU005_ASSET = (_CU005_POL, _CU005_NAME, 1)


def _cu005_datum(bidder, bid):
    return C.Constr(
        0, (C.b(_CU005_SELLER), C.b(bidder), C.i(bid), C.i(_CU005_EXP),
            C.b(_CU005_POL), C.b(_CU005_NAME)))


def _cu005_new_datum(bidder, bid):
    return C.Constr(
        0, (C.b(_CU005_SELLER), C.b(bidder), C.i(bid), C.i(_CU005_EXP),
            C.b(_CU005_POL), C.b(_CU005_NAME)))


_CU005_FIRST = _cu005_datum(b"", 0)
_CU005_FIRST_NEW = _cu005_new_datum(K_BIDDER, 500)
_CU005_FIRST_VAL = val(2000, (_CU005_ASSET,))
BATTERIES["CU-005-cardano-foundation-template-auction-aike"] = [
    row("valid-first-bid",
        spend(datum=_CU005_FIRST, redeemer=C.Constr(0, ()),
              signatories=(K_BIDDER,),
              validity=C.interval_half_open(0, 999),
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_VAULT, _CU005_FIRST_VAL,
                                    _CU005_FIRST_NEW),)),
        "ACCEPT", "ACCEPT", "wire",
        "first bid: open window, one continuation with rebuilt datum, "
        "higher bid, asset both sides, bidder signs, no ada drain"),
    row("unsigned-bid",
        spend(datum=_CU005_FIRST, redeemer=C.Constr(0, ()),
              signatories=(K_SELLER,),
              validity=C.interval_half_open(0, 999),
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_VAULT, _CU005_FIRST_VAL,
                                    _CU005_FIRST_NEW),)),
        "REJECT", "REJECT", "wire",
        "new bidder signature missing"),
    row("late-bid",
        spend(datum=_CU005_FIRST, redeemer=C.Constr(0, ()),
              signatories=(K_BIDDER,), lower=2000,
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_VAULT, _CU005_FIRST_VAL,
                                    _CU005_FIRST_NEW),)),
        "REJECT", "REJECT", "wire",
        "bidding window closed"),
    row("valid-settle-sold",
        spend(datum=_cu005_datum(K_BIDDER, 500), redeemer=C.Constr(2, ()),
              lower=2000,
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_BIDDER, val(1500, (_CU005_ASSET,))),
                       C.tx_out(K_SELLER, 600))),
        "ACCEPT", "ACCEPT", "wire",
        "expired; one asset output to winner enterprise address; "
        "seller paid at least the highest bid; no continuation"),
    row("valid-settle-unsold",
        spend(datum=_cu005_datum(b"", 0), redeemer=C.Constr(2, ()),
              signatories=(K_SELLER,), lower=2000,
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_SELLER, val(1500, (_CU005_ASSET,))),)),
        "ACCEPT", "ACCEPT", "wire",
        "unsold: item back to seller enterprise address with "
        "seller signature"),
    row("early-settle",
        spend(datum=_cu005_datum(K_BIDDER, 500), redeemer=C.Constr(2, ()),
              lower=500,
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU005_FIRST_VAL),),
              outputs=(tx_out_value(K_BIDDER, val(1500, (_CU005_ASSET,))),
                       C.tx_out(K_SELLER, 600))),
        "REJECT", "REJECT", "wire",
        "auction not yet expired"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: minting START rejects at TAG 1 boundary"),
]

# --- CU-112 opshin vesting (spending; beneficiary + deadline exact) ---------
_CU112_DATUM = C.Constr(0, (C.b(K_ALICE), C.i(1000)))
BATTERIES["CU-112-opshin-example-vesting"] = [
    row("claim",
        spend(datum=_CU112_DATUM, signatories=(K_ALICE,), lower=1000,
              inputs=(own_input(val(2000000), _CU112_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary signs at/after deadline"),
    row("early-claim",
        spend(datum=_CU112_DATUM, signatories=(K_ALICE,), lower=500),
        "REJECT", "REJECT", "wire",
        "deadline fence rejects"),
    row("stranger-claim",
        spend(datum=_CU112_DATUM, signatories=(K_BOB,), lower=1000),
        "REJECT", "REJECT", "wire",
        "beneficiary signature missing"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-204 vesting (spending; cancel/claim exact per redeemer) --------------
_CU204_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.b(K_BOB), C.i(1000)))
BATTERIES["CU-204-vesting"] = [
    row("claim",
        spend(datum=_CU204_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(1001, 2000)),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary claims post-deadline"),
    row("claim-at-deadline",
        spend(datum=_CU204_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(1000, 2000)),
        "REJECT", "REJECT", "wire",
        "Helios start > deadline is false at the boundary: "
        "claim at exactly the deadline rejects on both"),
    row("claim-early",
        spend(datum=_CU204_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 999)),
        "REJECT", "REJECT", "wire",
        "deadline not passed"),
    row("cancel",
        spend(datum=_CU204_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "ACCEPT", "wire",
        "creator cancels pre-deadline"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-208 helios time-lock (spending; beneficiary/owner fence paths) ------
_CU208_DATUM = C.Constr(
    0, (C.i(1000), C.b(K_ALICE), C.b(K_BOB)))
BATTERIES["CU-208-helios-time-lock"] = [
    row("beneficiary-after-lock",
        spend(datum=_CU208_DATUM, signatories=(K_BOB,), lower=1001),
        "ACCEPT", "ACCEPT", "wire",
        "strictly after lock: beneficiary path"),
    row("owner-before-lock",
        spend(datum=_CU208_DATUM, signatories=(K_ALICE,), lower=500),
        "ACCEPT", "ACCEPT", "wire",
        "fence not passed: owner path"),
    row("infinite-range",
        spend(datum=_CU208_DATUM, signatories=(K_BOB,), validity=always()),
        "ACCEPT", "REJECT", "gap",
        "unbounded range: source accepts; artifact strictly "
        "stronger on infinite bounds"),
    row("owner-after-lock",
        spend(datum=_CU208_DATUM, signatories=(K_ALICE,), lower=1001),
        "REJECT", "REJECT", "wire",
        "beneficiary signature missing past the fence"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-233 julc vesting (spending; beneficiary + deadline exact) ------------
_CU233_DATUM = C.Constr(0, (C.b(K_ALICE), C.i(1000)))
BATTERIES["CU-233-julc-java-examples"] = [
    row("claim",
        spend(datum=_CU233_DATUM, signatories=(K_ALICE,), lower=1000),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary claims at/after deadline"),
    row("stranger-claim",
        spend(datum=_CU233_DATUM, signatories=(K_BOB,), lower=1000),
        "REJECT", "REJECT", "wire",
        "beneficiary signature missing"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-231 pluto assembler gift (spending; keyhash sig gate) ---------------
_CU231_DATUM = C.Constr(0, (C.b(K_ALICE),))
BATTERIES["CU-231-pluto-assembler-examples"] = [
    row("claim",
        spend(datum=_CU231_DATUM, signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary signs"),
    row("stranger-claim",
        spend(datum=_CU231_DATUM, signatories=(K_BOB,)),
        "REJECT", "REJECT", "wire",
        "beneficiary signature missing"),
    row("bare-bytestring-datum",
        spend(datum=C.b(K_ALICE), signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "bare-bytestring datum: source reads the key; surface "
        "requires the Constr wrapper (boundary fail-closed)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-235 imperator gift (spending; keyhash sig gate) ---------------------
_CU235_DATUM = C.Constr(0, (C.b(K_ALICE),))
BATTERIES["CU-235-imperator-proof-of-concept-contracts"] = [
    row("claim",
        spend(datum=_CU235_DATUM, signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary signs"),
    row("bare-bytestring-datum",
        spend(datum=C.b(K_ALICE), signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "bare-bytestring datum: source reads the key; surface "
        "requires the Constr wrapper (boundary fail-closed)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-236 pyscc cancel (spending; owner sig gate, redeemer-blind) --------
# The original is a pyscc prototype with no executable toolchain here, so
# expect_original is source-semantics-derived, never measured; the
# CancelRedeemer = Constr 0 [] annotation is decoded by the source but
# ignored by the artifact (disclosed in LIMITATIONS ## cabol). The
# malformed-redeemer row records that weakening instead of claiming
# exactness, so the unit is PARTIAL, not FAITHFUL.
_CU236_DATUM = C.Constr(0, (C.b(K_ALICE),))
BATTERIES["CU-236-pyscc-prototype-example"] = [
    row("owner-cancel",
        spend(datum=_CU236_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "owner cancels"),
    row("stranger-cancel",
        spend(datum=_CU236_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,)),
        "REJECT", "REJECT", "wire",
        "owner signature missing"),
    row("malformed-redeemer",
        spend(datum=_CU236_DATUM, redeemer=C.Constr(9, ()),
              signatories=(K_ALICE,)),
        "REJECT", "ACCEPT", "gap",
        "malformed redeemer: source decodes CancelRedeemer and "
        "rejects; artifact accepts any Data redeemer (disclosed "
        "weakening)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-144 plutus multisig (spending; N-of-5 threshold exact) --------------
_CU144_SIGS = (K_ALICE, K_BOB, K_ORACLE, K_SELLER, K_BIDDER)
_CU144_DATUM_2 = C.Constr(
    0, (C.List(tuple(C.b(k) for k in _CU144_SIGS)), C.i(2)))
BATTERIES["CU-144-plutus-apps-use-case-multisig"] = [
    row("quorum-met",
        spend(datum=_CU144_DATUM_2, signatories=(K_ALICE, K_BOB)),
        "ACCEPT", "ACCEPT", "wire",
        "2 of 5 present meets threshold 2"),
    row("quorum-missed",
        spend(datum=_CU144_DATUM_2, signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "1 of 5 below threshold 2"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-012 crowdfund-scalus (spending; WITHDRAW core exact) ----------------
_CU012_DATUM = C.Constr(
    0, (C.i(1000), C.i(1000), C.b(K_ALICE), C.i(1000), C.i(0),
        C.b(POLICY_P)))
_CU012_WD = C.Constr(2, (C.i(0), C.i(0), C.i(0), C.i(0)))
BATTERIES["CU-012-cardano-foundation-template-crowdfund-sc"] = [
    row("valid-withdraw",
        spend(datum=_CU012_DATUM, redeemer=_CU012_WD,
              signatories=(K_ALICE,), lower=2000,
              inputs=(own_input(val(1000), _CU012_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "post-deadline, goal met, recipient signs: conjunction exact"),
    row("goal-unmet-withdraw",
        spend(datum=C.Constr(
            0, (C.i(500), C.i(1000), C.b(K_ALICE), C.i(1000), C.i(0),
                C.b(POLICY_P))),
              redeemer=_CU012_WD, signatories=(K_ALICE,), lower=2000),
        "REJECT", "REJECT", "wire",
        "funding goal not reached"),
    row("valid-donate-fail-closed",
        spend(datum=_CU012_DATUM,
              redeemer=C.Constr(1, (C.i(100), C.i(0), C.i(0), C.i(0))),
              validity=C.interval_half_open(0, 999),
              mint=C.mint_value(POLICY_P, b"", 1)),
        "ACCEPT", "REJECT", "gap",
        "valid donate: diagnostics pass, continuation legs gapped "
        "so the arm fail-closes (rung b)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: CREATE rejects at TAG 1 boundary"),
]

# --- CU-014 decentralize-scalus (spending; transfer sigs exact) -------------
_CU014_DATUM = C.Constr(0, (C.b(K_ALICE),))
BATTERIES["CU-014-cardano-foundation-template-decentralize"] = [
    row("valid-transfer",
        spend(datum=_CU014_DATUM,
              redeemer=C.Constr(0, (C.b(K_BOB),)),
              signatories=(K_ALICE, K_BOB),
              inputs=(own_input(val(2000000), _CU014_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "dual-signature authorization core: current + new owner sign"),
    row("single-signer-transfer",
        spend(datum=_CU014_DATUM,
              redeemer=C.Constr(0, (C.b(K_BOB),)),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "new-owner signature missing"),
    row("revoke-fail-closed",
        spend(datum=_CU014_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "revoke-delegate: authority via reference-input token scan "
        "inexpressible; arm fail-closed (r5 narrowing: "
        "sum-reference-input-value-of-asset fold exists, but nth "
        "positional scan CALL value-of-nth-reference-input-asset is "
        "missing; r6: shipping the nth scan alone would not close "
        "the arm — credential, token, datum, and seed legs stay)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: minting never reaches entry"),
]

# --- CU-023 lottery-aiken (spending; placeholder fail-closed) ---------------
_CU023_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.b(K_BOB), C.b(TXID_A), C.b(TXID_B), C.b(b""),
         C.b(b""), C.i(1000), C.i(100)))
BATTERIES["CU-023-cardano-foundation-template-lottery-aike"] = [
    row("valid-reveal1",
        spend(datum=_CU023_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "REJECT", "gap",
        "reveal legs restated but token census reads 0 while "
        "WS-OWN-HASH is unresolved"),
    row("valid-timeout",
        spend(datum=_CU023_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,), lower=2000),
        "ACCEPT", "REJECT", "gap",
        "timeout legs exact but placeholder census forces reject "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-024 lottery-scalus (spending; placeholder fail-closed) --------------
_CU024_DATUM = C.Constr(
    0, (C.b(TXID_A), C.b(TXID_B), C.i(1000), C.Constr(0, ())))
BATTERIES["CU-024-cardano-foundation-template-lottery-scal"] = [
    row("valid-first-reveal",
        spend(datum=_CU024_DATUM,
              redeemer=C.Constr(0, (C.b(b"preimage1"),)),
              signatories=(K_ALICE,),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "REJECT", "gap",
        "reveal legs restated but censuses read 0 while "
        "WS-OWN-HASH is unresolved"),
    row("split-timeout-pay",
        spend(datum=_CU024_DATUM, redeemer=C.Constr(3, (C.b(b"pre"),)),
              signatories=(K_ALICE,), lower=2000,
              outputs=(C.tx_out(K_ALICE, 400), C.tx_out(K_BOB, 400))),
        "REJECT", "REJECT", "wire",
        "pot split over two outputs: source rejects the split; the "
        "artifact rejects at the fail-closed own-input census "
        "(unresolved WS-OWN-HASH), never reaching the timeout arm"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-056 cardano-swaps (spending; WS-OWN-HASH placeholder fail-closed) ---
_CU056_DATUM = C.Constr(
    0, tuple([C.i(0)] * 6 + [C.b(bytes(28))] * 3 + [C.i(0)] * 3))
BATTERIES["CU-056-cardano-swaps"] = [
    row("valid-take-asset1",
        spend(datum=_CU056_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "correct-price TakeAsset1: approval/census legs need "
        "WS-OWN-HASH so the arm rejects as-shipped"),
    row("wrong-price",
        spend(datum=_CU056_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "price-flux leg rejects regardless of placeholder state"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-061 upgradable-multisig (spending; threshold exact, value dropped) --
_CU061_SIGS = (K_ALICE, K_BOB, K_ORACLE, K_SELLER, K_BIDDER)
_CU061_DATUM = C.Constr(
    0, (C.List(tuple(C.b(k) for k in _CU061_SIGS)), C.i(2),
        C.b(POLICY_P), C.b(b"fund"), C.i(1000)))
# Continuation output for the source-accepting SIGN invocation: the
# script credential is a stand-in (the deployed hash is unknowable
# pre-deploy); the artifact ignores outputs (FILLER), so this only
# makes the source side of the wire test true.
_CU061_SCRIPT_ADDR = C.Constr(
    0, (C.Constr(1, (C.b(bytes.fromhex("9e" * 28)),)), C.nothing()))
_CU061_CONTINUATION = tx_out_value(
    None, val(2000000, ((POLICY_P, b"fund", 1),)),
    _CU061_DATUM, addr=_CU061_SCRIPT_ADDR)
BATTERIES["CU-061-aiken-upgradable-multisig"] = [
    row("threshold-met",
        spend(datum=_CU061_DATUM,
              redeemer=C.Constr(0, (C.i(0), C.i(0))),
              signatories=(K_ALICE, K_BOB),
              outputs=(_CU061_CONTINUATION,)),
        "ACCEPT", "ACCEPT", "wire",
        "threshold leg exact once met (continuation output present)"),
    row("threshold-missed",
        spend(datum=_CU061_DATUM,
              redeemer=C.Constr(0, (C.i(0), C.i(0))),
              signatories=(K_ALICE,),
              outputs=(_CU061_CONTINUATION,)),
        "REJECT", "REJECT", "wire",
        "below threshold rejects on both"),
    row("threshold-only-no-continuation",
        spend(datum=_CU061_DATUM,
              redeemer=C.Constr(0, (C.i(0), C.i(0))),
              signatories=(K_ALICE, K_BOB), outputs=()),
        "REJECT", "ACCEPT", "gap",
        "no continuation output: source rejects; value legs "
        "dropped so threshold alone accepts (disclosed)"),
    row("mint-init-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "Init/End mint entry unrendered; LD-C3 boundary"),
]

# --- CU-081 cardano-ctf bank (spending; fail-open corners disclosed) ---------
BATTERIES["CU-081-cardano-ctf-aiken-challenges"] = [
    row("malformed-invocation",
        spend(datum=None, redeemer=C.i(0)),
        "REJECT", "REJECT", "wire",
        "missing datum rejects on both; guards fail-open"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-082 wingriders parsing (spending; fail-closed dispatch) -------------
_CU082_DATUM = C.Constr(
    0, (C.b(bytes(28)), C.b(bytes(28)), C.b(bytes(28)), C.b(b"")))
BATTERIES["CU-082-wingriders-parsing-comparison"] = [
    row("wellformed-evolve",
        spend(datum=_CU082_DATUM, redeemer=C.Constr(0, (C.i(0),))),
        "ACCEPT", "REJECT", "gap",
        "well-formed evolution: source accepts; request walk "
        "inexpressible so dispatch fail-closes (r5 waiver CAP-02: list "
        "traversal control-flow, no CALL spelling; see B.CAP_WAIVERS)"),
    row("missing-datum",
        spend(datum=None, redeemer=C.Constr(0, (C.i(0),))),
        "REJECT", "REJECT", "wire",
        "OPTIONAL decode rejects absence on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-083 withdraw-zero-stake (spending; coupled-hash placeholder) ---------
BATTERIES["CU-083-withdraw-zero-stake-validator"] = [
    row("indexed-present",
        spend(datum=None, redeemer=C.Constr(0, (C.i(0), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "indexed redeemer + Script(coupled-hash) withdrawal: source "
        "accepts; WS-WITHDRAW-SCRIPT-HASH unpinned so the arm "
        "rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-084 tx-level minting (spending; coupled-policy placeholder) ---------
BATTERIES["CU-084-transaction-level-minting"] = [
    row("coupled-mint-present",
        spend(datum=None, redeemer=C.i(0),
              mint=C.mint_value(POLICY_P, b"t", 1)),
        "ACCEPT", "REJECT", "gap",
        "coupled-policy mint present: source accepts; placeholder "
        "policy id unpinned so the probe rejects as-shipped"),
    row("no-coupled-mint",
        spend(datum=None, redeemer=C.i(0),
              mint=C.mint_value(bytes(28), b"t", 1)),
        "REJECT", "REJECT", "wire",
        "mint lacks the coupled-policy key on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-085 merkleized validator (spending; delegate-hash placeholder) ------
# CU-085-merkleized-validator: no executable rows; the committed
# artifact is refused by the locked route (see UNCOMPILABLE).
# Recorded as RECORDED GAP with artifact sha and no batteries.

# --- CU-086 parameter validation (spending; param-hash placeholder) ---------
BATTERIES["CU-086-parameter-validation"] = [
    row("hash-match",
        spend(datum=None,
              redeemer=C.Constr(0, (C.b(b"param"), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "digest(param) equals deployed hash: source accepts; "
        "WS-PARAM-HASH unpinned so the gate rejects as-shipped"),
    row("hash-mismatch",
        spend(datum=None,
              redeemer=C.Constr(0, (C.b(b"other"), C.i(0)))),
        "REJECT", "REJECT", "wire",
        "digest mismatch rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-143 plutus governance (spending; prefix-then-reject arms) -----------
_CU143_DATUM = C.Constr(
    0, (C.i(0), C.b(bytes(28)), C.Constr(1, ())))


def _cu143_row(name, redeemer, eo, ec, kind, note):
    return row(name,
               spend(datum=_CU143_DATUM, redeemer=redeemer,
                     signatories=(K_ALICE,)),
               eo, ec, kind, note)


BATTERIES["CU-143-plutus-apps-use-case-governance"] = [
    _cu143_row("mint-step", C.Constr(0, ()), "ACCEPT", "REJECT", "gap",
               "MINT arm enforces expressible prefix then rejects "
               "(strictly stronger)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-145 multisig state machine (spending; prefix-then-reject) ------------
BATTERIES["CU-145-plutus-apps-use-case-multisig-state-mach"] = [
    row("pay-step",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(3, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "Pay arm enforces full expressible prefix then rejects on "
        "keyed gaps (strictly stronger)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-149 sealed-bid auction (spending; payout admits, rest reject) -------
BATTERIES["CU-149-plutus-apps-use-case-sealed-bid-auction"] = [
    row("no-bid-payout",
        spend(datum=C.Constr(0, (C.List(()),)),
              redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000),
                                C.Constr(0, (C.List(()),))),)),
        "ACCEPT", "ACCEPT", "wire",
        "no-bid payout decision-exact as deployed: Ongoing [] "
        "state with the Payout input (source 202)"),
    row("place-bid-fail-closed",
        spend(datum=C.Constr(0, (C.List(()),)),
              redeemer=C.Constr(0, (C.i(100), C.b(K_BOB))),
              signatories=(K_BOB,)),
        "ACCEPT", "REJECT", "gap",
        "valid PLACE: source accepts; arm strictly stronger "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-150 stablecoin (spending; prefix-then-reject arms) ------------------
BATTERIES["CU-150-plutus-apps-use-case-stablecoin"] = [
    row("mint-step",
        spend(datum=C.Constr(
            0, (C.i(1000), C.i(0), C.i(0), C.b(POLICY_P))),
              redeemer=C.Constr(0, (C.i(0), C.i(0))),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "arm enforces full expressible prefix then rejects on "
        "keyed gaps (strictly stronger)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-157 anastasia yield farming (spending; mixed corners) ----------------
BATTERIES["CU-157-anastasia-yield-farming"] = [
    row("malformed-invocation",
        spend(datum=None, redeemer=C.Constr(0, ())),
        "REJECT", "REJECT", "wire",
        "missing datum rejects on both; core behavior per "
        "LIMITATIONS mixed corners"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-159 open-oracle platform (minting; both arms fail-closed) -----------
BATTERIES["CU-159-cardano-open-oracle-protocol"] = [
    row("mint-shaped",
        mint(redeemer=C.Constr(1, ()),
             mint=C.mint_value(POLICY_P, b"fs", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "Mint arm rejects after expressible prefix (keyed "
        "fail-closed, no ACCEPT path)"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-160 wsc programmable token (spending; fail-closed) ------------------
BATTERIES["CU-160-wsc-programmable-token-proof-of-concept"] = [
    row("spend-via-global",
        spend(datum=None, redeemer=C.Constr(0, (C.i(0),))),
        "ACCEPT", "REJECT", "gap",
        "as-shipped accepts nothing (fail-closed)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-115 teddyswap uada (rewarding; hash-gated) --------------------------
BATTERIES["CU-115-teddyswap-uada"] = [
    row("contract-interaction",
        C.purpose_context(
            "rewarding",
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A),
            pkh=K_ALICE,
            redeemer=C.Constr(2, (C.i(0), C.i(1)))),
        "ACCEPT", "REJECT", "gap",
        "interaction-shaped reward: auth/payout legs need the "
        "resolved hash; rejects as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "rewarding-only entry rejects spending"),
]

# --- Marlowe units (spending; state-machine close/deposit arms) --------------
# State encodings per unit audit; close = highest-tag redeemer. Predictions
# below follow each unit's net-acceptance claim; the runner verifies.


def _marlowe_row(name, state, redeemer, eo, ec, kind, note,
                  signatories=(), validity=None, lower=2000):
    return row(name,
               spend(datum=state, redeemer=redeemer,
                     signatories=signatories, lower=lower,
                     validity=validity),
               eo, ec, kind, note)


def _mstate(tag, *fields):
    return C.Constr(tag, fields)

BATTERIES["CU-169-marlowe-example-zero-coupon-bond"] = [
    _marlowe_row("s0-timeout-close", _mstate(0, C.i(1000)),
                 C.Constr(2, ()), "ACCEPT", "ACCEPT", "wire",
                 "S0 timeout close decision-exact (valid-from at "
                 "WS-LEND-BY; timeout <= startTime fires; finite "
                 "close window, the locked tx-valid-to probe "
                 "requires a Finite upper bound)",
                 lower=1929587625000,
                 validity=C.interval_half_open(1929587625000,
                                               1929587626000)),
    _marlowe_row("s1-timeout-close", _mstate(1, C.i(1000)),
                 C.Constr(2, ()), "ACCEPT", "ACCEPT", "wire",
                 "S1 timeout close decision-exact (valid-from at "
                 "WS-REPAY-BY; timeout <= startTime fires; finite "
                 "close window, the locked tx-valid-to probe "
                 "requires a Finite upper bound)",
                 lower=1961123625000,
                 validity=C.interval_half_open(1961123625000,
                                               1961123626000)),
    _marlowe_row("lender-deposit", _mstate(0, C.i(1000)),
                 C.Constr(0, (C.i(1), C.b(K_ALICE), C.i(50))),
                 "ACCEPT", "REJECT", "gap",
                 "Lender-deposit fail-closed after expressible prefix: role-payout pin continuation tag unreadable"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-170-marlowe-example-escrow"] = [
    _marlowe_row("case-close", _mstate(0, C.i(1000)),
                 C.Constr(0, ()), "ACCEPT", "REJECT", "gap",
                 "as-shipped every arm rejects (strictly stronger)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-171-marlowe-example-contract-for-difference"] = [
    _marlowe_row("c4-close", _mstate(3, C.i(1000), C.i(100)),
                 C.Constr(4, ()), "ACCEPT", "REJECT", "gap",
                 "S3 close: source refunds both margins; the "
                 "refund-delivery leg is keyed fail-closed "
                 "(settlement/funded-close refunds unreadable), so "
                 "the arm rejects as-shipped"),
    _marlowe_row("deposit", _mstate(0, C.i(1000)),
                 C.Constr(0, ()), "ACCEPT", "REJECT", "gap",
                 "deposit: multi-input collapsed to one redeemer input; tag numbering flattened"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-172-marlowe-example-atomic-swap"] = [
    _marlowe_row("stage1-close", C.Constr(0, (C.i(1), C.i(1000))),
                 C.Constr(2, ()), "ACCEPT", "ACCEPT", "wire",
                 "stage-1 close exact (state tag 0 carries "
                 "stage+minTime; valid-from at WS-OFFER-BY; "
                 "finite close window, the locked tx-valid-to "
                 "probe requires a Finite upper bound)",
                 lower=1929587625000,
                 validity=C.interval_half_open(1929587625000,
                                               1929587626000)),
    _marlowe_row("swap-step", _mstate(0, C.i(1000)),
                 C.Constr(0, ()), "ACCEPT", "REJECT", "gap",
                 "swap/stage-2 strictly stronger"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-174-marlowe-example-escrow-with-collateral"] = [
    _marlowe_row("s1-close", _mstate(1, C.i(1000)),
                 C.Constr(7, ()), "ACCEPT", "REJECT", "gap",
                 "S1 close: continuation state tag unreadable; payout datum pin per-payee split unreadable"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-175-marlowe-example-guaranteed-coupon-bond"] = [
    _marlowe_row("t1-close", _mstate(0, C.i(1000)),
                 C.Constr(4, ()), "ACCEPT", "ACCEPT", "wire",
                 "T1 close exact (state 0 guarantee-open; Constr "
                 "4 is the timeout close; valid-from at WS-T1; "
                 "finite close window, the locked tx-valid-to "
                 "probe requires a Finite upper bound)",
                 lower=1929587625000,
                 validity=C.interval_half_open(1929587625000,
                                               1929587626000)),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# S0 party-margin deposit: account/party carry the Party role, token is
# ADA, quantity is the 20 ADA margin (yaml 51-61); the validity window
# closes before WS-DEPOSIT-BY so the When still stands.
_CU176_DEPOSIT = C.Constr(0, (C.Constr(1, (C.b(b"PartyRoleToken"),)),
                              C.Constr(1, (C.b(b"PartyRoleToken"),)),
                              C.Constr(0, (C.b(b""), C.b(b""))),
                              C.i(20000000)))
BATTERIES["CU-176-marlowe-example-cfd-with-oracle"] = [
    _marlowe_row("s0-step", _mstate(0, C.i(1000)),
                 _CU176_DEPOSIT, "ACCEPT", "REJECT", "gap",
                 "S0 party-deposit: source funds the margin; the "
                 "advancing arm rejects fail-closed after its "
                 "expressible prefix (party role-token "
                 "authorization unfilled as-shipped)",
                 validity=C.interval_half_open(1000, 2000)),
    _marlowe_row("later-step", _mstate(3, C.i(1000), C.i(100)),
                 C.Constr(4, ()), "ACCEPT", "REJECT", "gap",
                 "later steps strictly stronger as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-181-marlowe-example"] = [
    _marlowe_row("close-shaped",
                 _mstate(0, C.i(1000)), C.Constr(2, ()),
                 "ACCEPT", "REJECT", "gap",
                 "strictly stronger: rejects every tx"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-182-marlowe-example-financial-swap"] = [
    _marlowe_row("stage1-close", C.Constr(0, (C.i(1), C.i(1000))),
                 C.Constr(2, ()), "ACCEPT", "ACCEPT", "wire",
                 "twin of CU-172 stage-1 close (state tag 0 "
                 "carries stage+minTime; valid-from at "
                 "WS-OFFER-BY; finite close window, the locked "
                 "tx-valid-to probe requires a Finite upper "
                 "bound)",
                 lower=1929587625000,
                 validity=C.interval_half_open(1929587625000,
                                               1929587626000)),
    _marlowe_row("notify-corner", _mstate(0, C.i(1000)),
                 C.Constr(0, ()), "ACCEPT", "REJECT", "gap",
                 "INotify corner strictly stronger"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

BATTERIES["CU-183-marlowe-example-zero-coupon-bond-variant"] = [
    _marlowe_row("close-shaped",
                 _mstate(0, C.i(1000), C.i(2000)), C.Constr(1, ()),
                 "ACCEPT", "REJECT", "gap",
                 "close-shaped: payout delivery to role-payout validator inexpressible; continuation tag unprobeable (r5 narrowing: data-constr-tag plus read-output-datum-field-* exist, but whole output datum read CALL read-output-datum is missing)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-201 nft-mint (minting; auth-census placeholder) ----------------------
BATTERIES["CU-201-nft-mint"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"nft1", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "single-name mint: auth ref consumed per source; expected rejected by pre-lock route (LOCK fails parse)"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-203 nft-multisig (minting; name placeholder) -------------------------
BATTERIES["CU-203-nft-multisig"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"nft1", 1),
             currency=POLICY_P, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "multisig mint: source accepts; WS-NFT-NAME unfilled so "
        "the arm rejects as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-205 donation (spending; split placeholder) ---------------------------
BATTERIES["CU-205-donation"] = [
    row("valid-spend",
        spend(datum=C.Constr(
            0, (C.i(0), C.i(100), C.List((C.b(K_ALICE),)))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "Spend-shaped: payout proxy value-paid-to-pubkey diverges on multi-output same-key payments; tokens unconstrained"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-207 gimbalabs faucet (spending; token-symbol placeholder) ------------
BATTERIES["CU-207-gimbalabs-helios-faucet"] = [
    row("valid-withdraw",
        spend(datum=C.Constr(0, (C.i(100), C.i(0))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "withdraw-shaped: WS-ACCESS-TOKEN-SYMBOL unfilled so the "
        "arm rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-210 helios escrow (spending; treasury placeholder) -------------------
BATTERIES["CU-210-helios-escrow"] = [
    row("complete-shaped",
        spend(datum=C.Constr(0, tuple([C.i(0)] * 8)),
              redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "complete-shaped: WS-TREASURY-PKH unfilled so arms reject "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-211 pebble linear vesting (spending; WEAKER: superset) ---------------
# Datum is the five-field Vesting state (beneficiary, start, end,
# total, claimed); the source additionally keys acceptance on the own
# input balance (lockedNow) and the continuation re-lock, which the
# artifact drops (LIMITATIONS ## cabol net-WEAKER relation).
_CU211_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.i(0), C.i(1000), C.i(1000), C.i(0)))
_CU211_FULL_INPUTS = (tx_in_value(TXID_A, 0, K_VAULT, val(1000)),)
BATTERIES["CU-211-pebble-linear-vesting"] = [
    row("drain-claim",
        spend(datum=_CU211_DATUM,
              redeemer=C.Constr(0, (C.i(1000),)),
              signatories=(K_ALICE,), lower=5000,
              inputs=_CU211_FULL_INPUTS),
        "ACCEPT", "ACCEPT", "wire",
        "full-drain claim: lockedNow == amount so remaining is 0 "
        "and the source needs no continuation; exact"),
    row("partial-claim-no-continuation",
        spend(datum=_CU211_DATUM,
              redeemer=C.Constr(0, (C.i(100),)),
              signatories=(K_ALICE,), lower=5000,
              inputs=_CU211_FULL_INPUTS),
        "REJECT", "ACCEPT", "gap",
        "partial claim without continuation outputs: source demands "
        "the continuation re-lock (index.pebble 77-102); output legs "
        "dropped so the artifact accepts (disclosed weakening)"),
    row("over-claim",
        spend(datum=_CU211_DATUM,
              redeemer=C.Constr(0, (C.i(999999),)),
              signatories=(K_ALICE,), lower=5000,
              inputs=_CU211_FULL_INPUTS),
        "REJECT", "REJECT", "wire",
        "claim above unlocked rejects on both; the amount cap is "
        "enforced"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-212 pebble two-party escrow (spending; fail-closed as-shipped) --------
# Escrow state is Constr 0 [deadline]; buyer/seller keys stay deployment
# placeholders, so no signature verifies and every arm rejects
# (LIMITATIONS ## cabol). The unit is a RECORDED GAP: no preserved ACCEPT.
_CU212_DATUM = C.Constr(0, (C.i(1000),))
BATTERIES["CU-212-pebble-two-party-escrow"] = [
    row("settle-shaped",
        spend(datum=_CU212_DATUM,
              redeemer=C.Constr(2, ()),
              signatories=(K_ALICE, K_BOB)),
        "ACCEPT", "REJECT", "gap",
        "settle-shaped with both parties: source accepts; buyer/seller "
        "keys stay deployment placeholders so no signature verifies "
        "and the arm rejects fail-closed as-shipped"),
    row("accept-shaped",
        spend(datum=_CU212_DATUM,
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "accept leg 5 payment pinned by inline TxOutRef tag; attested datum read inexpressible; terminal fail-closed (r5 narrowing: read-input/datum-field-* by script hash exist, but by-outref read CALL read-attested-datum-field-int is missing)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-213 masterpiece (mint+spend; mint weaker, spend closed) --------------
BATTERIES["CU-213-cardano-masterpiece"] = [
    row("spend-shaped",
        spend(datum=C.Constr(0, (C.b(b"state"),)),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "spend-shaped: genesis legs dropped at LD-C3 boundary; every mint rejects at boundary decode"),
    row("spending-purpose-on-mint-entry",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "mint entry rejects spending invocations"),
]

# --- CU-214 reward-governance-votes (spending; acceptance empty) -------------
BATTERIES["CU-214-reward-governance-votes"] = [
    row("claim-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE), C.i(0))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "claim-shaped: vote-presence lookup votes probe inexpressible; keyed fail-closed leg rejects every claim (r5 narrowing: count-tx-withdrawals census exists, but votes census CALL count-tx-votes is missing; r6: shipping the votes census alone would not close the claim — voter/action binding and record keying stay)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-087 utxo-indexer (spending; empty-index accepts as-shipped) ----------
BATTERIES["CU-087-utxo-indexer"] = [
    row("empty-index",
        spend(datum=None,
              redeemer=C.List(())),
        "ACCEPT", "ACCEPT", "wire",
        "empty Pairs list: count+ascent legs exact"),
    row("ascending-pairs",
        spend(datum=None,
              redeemer=C.List((C.Constr(0, (C.i(0), C.i(1))),
                               C.Constr(0, (C.i(2), C.i(3)))))),
        "ACCEPT", "REJECT", "gap",
        "ascending pairs: validation_logic legs need WS-OWN-HASH; "
        "only empty-index accepts as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-088 linked list (spending; fixed legs exact, gaps disclosed) ---------
_CU088_ELEM = C.Constr(0, (C.i(5), C.Constr(1, ())))
_CU088_DATUM = _CU088_ELEM
BATTERIES["CU-088-linked-list"] = [
    row("no-mint-update",
        spend(datum=_CU088_DATUM, redeemer=C.Constr(1, ()),
              outputs=(tx_out_inline(K_VAULT, 1000, _CU088_ELEM),)),
        "ACCEPT", "REJECT", "gap",
        "no-mint update with preserved element: source accepts; the "
        "list-credential census at the unresolved WS-LIST-SCRIPT "
        "placeholder reads 0 so the arm rejects as-shipped"),
    row("add-step",
        spend(datum=_CU088_DATUM, redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "AddOrRemove: credential legs need WS-LIST-SCRIPT/WS-LIST-"
        "POLICY so the arm rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-089 validity-range handling (spending; classifier gate) --------------
BATTERIES["CU-089-validity-range-handling"] = [
    row("closed-range",
        spend(datum=None, redeemer=C.i(0),
              validity=C.interval_half_open(100, 200)),
        "REJECT", "ACCEPT", "gap",
        "ClosedRange: source classifier has no acceptance; gate "
        "accepts exactly ClosedRange"),
    row("always-range",
        spend(datum=None, redeemer=C.i(0),
              validity=always()),
        "REJECT", "REJECT", "wire",
        "unbounded range rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-094 mesh marketplace (spending; Close exact, Buy dropped) ------------
_CU094_ADDR = C.Constr(
    0, (C.Constr(0, (C.b(K_ALICE),)), C.Constr(1, ())))
_CU094_DATUM = C.Constr(
    0, (_CU094_ADDR, C.i(1000), C.b(b""), C.b(b"name")))
BATTERIES["CU-094-mesh-marketplace"] = [
    row("seller-close",
        spend(datum=_CU094_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000), _CU094_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "VerificationKey-seller listing closed by seller signature"),
    row("stranger-close",
        spend(datum=_CU094_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_BOB,)),
        "REJECT", "REJECT", "wire",
        "seller signature missing"),
    row("buy-dropped",
        spend(datum=_CU094_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,)),
        "ACCEPT", "REJECT", "gap",
        "Buy leg fails closed: payment verification inputs_at proceeds fee check inexpressible (r6: whole-address equality ships via CALL data-equals, so the r5 address-equals story is retracted; the honest gap is the validator-parameter fee leg plus own-input resolution, which has no CALL spelling — r6 waiver CAP-06: validator-parameter plus own-input-resolution structure; see B.CAP_WAIVERS)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-097 mesh swap (spending; Cancel exact, Swap dropped) ------------------
_CU097_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.Map(()), C.Map(())))
BATTERIES["CU-097-mesh-swap"] = [
    row("initiator-cancel",
        spend(datum=_CU097_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000), _CU097_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "Cancel accept set identical to the source success path"),
    row("swap-dropped",
        spend(datum=_CU097_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "every source-accepted Swap rejects (arm dropped)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-103 opshin liquidity pool (spending; total rejection) -----------------
BATTERIES["CU-103-opshin-example-liquidity-pool"] = [
    row("swap-shaped",
        spend(datum=C.Constr(
            0, (C.i(0), C.i(0), C.i(0), C.i(0))),
              redeemer=C.Constr(1, ())),
        "ACCEPT", "REJECT", "gap",
        "licensed swap: source accepts; no ACCEPT path exists by "
        "policy (CU-104 shape)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-104 opshin LP minting (minting; pool-NFT placeholder) ------------------
BATTERIES["CU-104-opshin-example-lp-minting-policy"] = [
    row("lp-mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"lp", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "pool-NFT-carrying mint: source accepts; WS-POOL-NFT-CS "
        "unpinned so the probe mismatches as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-105 opshin marketplace (spending; Unlist exact, Buy stronger) ---------
_CU105_ADDR = C.Constr(
    0, (C.Constr(0, (C.b(K_ALICE),)), C.Constr(1, ())))
_CU105_DATUM = C.Constr(0, (C.i(500), _CU105_ADDR, C.b(K_ALICE)))
BATTERIES["CU-105-opshin-example-marketplace"] = [
    row("owner-unlist",
        spend(datum=_CU105_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000), _CU105_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "Unlist exact modulo the lost count==1 guard"),
    row("buy-stronger",
        spend(datum=_CU105_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,)),
        "ACCEPT", "REJECT", "gap",
        "Buy strictly stronger: source-accepted purchase rejects"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-133 math bounty (spending; square gate exact, integer redeemer) ------
_CU133_DATUM = C.Constr(0, (C.i(1296),))
BATTERIES["CU-133-plutus-cardano-samples"] = [
    row("correct-guess",
        spend(datum=_CU133_DATUM, redeemer=C.i(36)),
        "ACCEPT", "ACCEPT", "wire",
        "36 squared equals the datum target"),
    row("wrong-guess",
        spend(datum=_CU133_DATUM, redeemer=C.i(37)),
        "REJECT", "REJECT", "wire",
        "37 squared misses the target"),
    row("missing-datum",
        spend(datum=None, redeemer=C.i(36)),
        "REJECT", "REJECT", "wire",
        "source pattern fails on Nothing; boundary rejects"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-134 plutus scaffold (minting; token-name placeholder) ----------------
BATTERIES["CU-134-plutus-scaffold"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"tok", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "scaffold mint: source accepts; WS-TOKEN-NAME unpinned so "
        "every arm rejects as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-135 plutus auction (spending; placeholder reject-all) -----------------
BATTERIES["CU-135-plutus-apps-use-case-auction"] = [
    row("bid-shaped",
        spend(datum=C.Constr(
            0, (C.Constr(0, (C.i(0), C.b(K_ALICE))),)),
              redeemer=C.Constr(0, (C.i(100), C.b(K_BOB)))),
        "ACCEPT", "REJECT", "gap",
        "BID-shaped: source accepts; WS-OWN-HASH/WS-TT-POLICY "
        "unpinned so all invocations reject as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-136 plutus crowdfunding (spending; both arms exact) -------------------
_CU136_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.i(1000), C.i(2000), C.b(K_BOB)))
BATTERIES["CU-136-plutus-apps-use-case-crowdfunding"] = [
    row("valid-collect",
        spend(datum=_CU136_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(1000, 1500)),
        "ACCEPT", "ACCEPT", "wire",
        "in-window collection with owner signature"),
    row("collect-upper-at-deadline",
        spend(datum=_CU136_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(1000, 2000)),
        "ACCEPT", "ACCEPT", "wire",
        "upper-exclusive bound ending at the collection deadline is "
        "contained in the closed collection range "
        "(ValidityInterval.interval); source and artifact accept"),
    row("valid-refund",
        spend(datum=_CU136_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              validity=C.interval_half_open(2000, 2500)),
        "ACCEPT", "ACCEPT", "wire",
        "post-collection refund with contributor signature"),
    row("early-refund",
        spend(datum=_CU136_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              validity=C.interval_half_open(1500, 1800)),
        "REJECT", "REJECT", "wire",
        "collection deadline not reached"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-137 plutus currency (minting; ref-txid placeholder) -------------------
BATTERIES["CU-137-plutus-apps-use-case-currency"] = [
    row("mint-shaped",
        mint(redeemer=C.Constr(0, ()),
             mint=C.mint_value(POLICY_P, b"tok", 5),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "forged-value mint: source accepts; WS-REF-TX-ID unpinned "
        "so the designated-spend scan rejects as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-138 plutus escrow (spending; bare-pkh datum, Redeem dropped) ---------
BATTERIES["CU-138-plutus-apps-use-case-escrow"] = [
    row("redeem-shaped",
        spend(datum=C.b(K_ALICE),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "deadline-matching deposit redeem: source accepts; every "
        "Redeem rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-139 simple escrow (spending; Refund exact, Redeem fail-closed) --------
# paying/expecting are honest empty Values (Plutus Value is a nested
# map; r6 honest-datum fix — the source decodes these, so the
# redeem-fail-closed ACCEPT expectation is genuinely source-shaped).
_CU139_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.Map(()), C.Map(()), C.i(1000)))
BATTERIES["CU-139-plutus-apps-use-case-simple-escrow"] = [
    row("valid-refund",
        spend(datum=_CU139_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=1000),
        "ACCEPT", "ACCEPT", "wire",
        "payee-signed refund at/after deadline"),
    row("early-refund",
        spend(datum=_CU139_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=500),
        "REJECT", "REJECT", "wire",
        "refund before deadline"),
    row("redeem-fail-closed",
        spend(datum=_CU139_DATUM, redeemer=C.Constr(0, ()),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "REJECT", "gap",
        "in-window redeem: source accepts once paid; valuePaidTo "
        "leg inexpressible so the arm fail-closes (r6 narrowing: "
        "the pubkey aggregation CALL value-paid-to-pubkey ships, "
        "but the multi-asset geq against the datum Value CALL "
        "value-geq is missing)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-141 guessing game (spending; digest placeholder fail-closed) ---------
import hashlib as _hl
_CU141_GUESS = b"guess-32-bytes-padded" + b"!" * 11
_CU141_DIGEST = _hl.sha256(_CU141_GUESS).digest()
BATTERIES["CU-141-plutus-apps-use-case-game"] = [
    row("correct-guess",
        spend(datum=C.b(_CU141_DIGEST),
              redeemer=C.b(_CU141_GUESS)),
        "ACCEPT", "REJECT", "gap",
        "redeemer hashes to the datum digest: source accepts; "
        "WS-GUESS-HASH unpinned so the arm rejects as-shipped"),
    row("wrong-guess",
        spend(datum=C.b(_CU141_DIGEST),
              redeemer=C.b(b"wrong-32-bytes-padded" + b"?" * 11)),
        "REJECT", "REJECT", "wire",
        "digest mismatch rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-142 game state machine (spending; placeholder reject-all) ------------
BATTERIES["CU-142-plutus-apps-use-case-game-state-machine"] = [
    row("move-shaped",
        spend(datum=C.Constr(0, (C.i(0),)),
              redeemer=C.Constr(0, (C.b(b"mv"),))),
        "ACCEPT", "REJECT", "gap",
        "MINT-TOKEN fails closed keyed to continuation-datum tag; asset map legs unrendered"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-146 ping-pong (spending; Stop identical, steps stronger) --------------
BATTERIES["CU-146-plutus-apps-use-case-ping-pong"] = [
    row("stop",
        spend(datum=C.Constr(2, ()),
              redeemer=C.Constr(2, ()),
              inputs=(own_input(val(2000000), C.Constr(2, ())),)),
        "ACCEPT", "ACCEPT", "wire",
        "Stop path decision-identical"),
    row("ping-step",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(1, ())),
        "ACCEPT", "REJECT", "gap",
        "stepping paths strictly stronger (census 0 as-shipped)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-147 prism (spending; placeholder fail-closed as-shipped) --------------
# WS-HOLDER-KEY/WS-AUTHORITY-KEY are unresolved VALUE SPACES deployment
# placeholders, so both signature legs fail closed as-shipped: the
# artifact accepts nothing a real holder could submit. The rows bind the
# as-shipped posture (CU-142 placeholder reject-all precedent).
BATTERIES["CU-147-plutus-apps-use-case-prism"] = [
    row("holder-present",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "holder-signed Present: source accepts the transition "
        "modulo S5 continuity; the signature leg compares "
        "against the unresolved WS-HOLDER-KEY deployment "
        "placeholder, so the arm rejects fail-closed "
        "as-shipped"),
    row("unsigned-present",
        spend(datum=C.Constr(0, ()),
              redeemer=C.Constr(0, ())),
        "REJECT", "REJECT", "wire",
        "unsigned Present: no holder signature, so the source "
        "rejects; the artifact rejects as-shipped"),
    row("missing-datum",
        spend(datum=None, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "missing datum rejects as source"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-152 token account (spending; datum-token census exact) ---------------
_CU152_DATUM = C.Constr(0, (C.b(POLICY_P), C.b(b"tok")))
BATTERIES["CU-152-plutus-apps-use-case-token-account"] = [
    row("token-consuming",
        spend(datum=_CU152_DATUM, redeemer=C.Constr(0, ()),
              inputs=(tx_in_value(
                  TXID_A, 0, K_VAULT, val(2000, ((POLICY_P, b"tok", 3),))),)),
        "ACCEPT", "ACCEPT", "wire",
        "tx consumes three datum tokens"),
    row("tokenless",
        spend(datum=_CU152_DATUM, redeemer=C.Constr(0, ()),
              inputs=(C.tx_in(TXID_A, 0, K_VAULT, 2000),)),
        "REJECT", "REJECT", "wire",
        "no datum token consumed rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-153 uniswap (spending; swap ~exact, factory legs stronger) -----------
BATTERIES["CU-153-plutus-apps-use-case-uniswap"] = [
    row("swap-shaped",
        spend(datum=C.Constr(
            1, (C.b(POLICY_P), C.i(1000))),
              redeemer=C.Constr(2, ())),
        "ACCEPT", "REJECT", "gap",
        "swap-shaped: lpTicker ordering uncomputable; validateLiquidityMinting not rendered (r5 narrowing: LT-BYTES/LE-BYTES ordering exists, but token-name enumeration CALL token-name-of-nth-input-asset is missing)"),
    row("create-factory-shaped",
        spend(datum=C.Constr(
            0, (C.b(POLICY_P),)),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "create/close-factory strictly stronger as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "minting rejects at TAG 1"),
]

# --- CU-154 plutus vesting (spending; fully-vested exact) --------------------
# VestingParams carried in the spending datum (banner: Constr 0
# [d1, a1, d2, a2, owner]); the owner must sign.
_CU154_DATUM = C.Constr(
    0, (C.i(1000), C.i(100), C.i(2000), C.i(200), C.b(K_ALICE)))
BATTERIES["CU-154-plutus-apps-use-case-vesting"] = [
    row("fully-vested",
        spend(datum=_CU154_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,), lower=2000,
              inputs=(own_input(val(2000000), _CU154_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "owner-signed spend at/after both tranches"),
    row("partial-vest",
        spend(datum=_CU154_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,), lower=1500),
        "ACCEPT", "REJECT", "gap",
        "partial claim: source releases tranche one; artifact "
        "accepts only the fully-vested shape"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "non-spending rejects at TAG 1"),
]

# --- CU-161 smart tokens (any purpose; N-spend legs necessary) ---------------
BATTERIES["CU-161-plinth-plutarch-comparison-smart-tokens-"] = [
    row("transfer-shaped",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.List(()), C.Map(())))),
        "ACCEPT", "REJECT", "gap",
        "TransferAct-shaped: source conditionally accepts; "
        "rendered legs are necessary conditions only"),
    row("malformed-redeemer",
        spend(datum=None, redeemer=C.Constr(5, ())),
        "REJECT", "REJECT", "wire",
        "unknown union arm rejects on both"),
]

# --- CU-162 guardrail (proposing; tag-2 withdrawals exact) ------------------
BATTERIES["CU-162-plinth-plutarch-comparison-guardrail-pro"] = [
    row("treasury-withdrawals",
        C.purpose_context(
            "proposing",
            redeemer=C.Constr(0, ()),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A),
            procedure=C.proposal_procedure(
                action=C.Constr(2, (C.Map(()), C.nothing())))),
        "ACCEPT", "ACCEPT", "wire",
        "tag-2 TreasuryWithdrawals (map + script hash) the "
        "source accepts; the action rides the ScriptInfo "
        "ProposalProcedure with a unit redeemer"),
    row("parameter-change",
        C.purpose_context(
            "proposing", redeemer=C.Constr(0, ()),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A)),
        "ACCEPT", "REJECT", "gap",
        "compliant ParameterChange: source accepts; arm rejects "
        "every ParameterChange (disclosed)"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "proposing-only entry rejects spending"),
]

# --- CU-163 crowdfund comparison (spending; shapes unresolved) ----------------
BATTERIES["CU-163-plinth-plutarch-comparison-crowdfund-spe"] = [
    row("malformed-invocation",
        spend(datum=None, redeemer=C.Constr(0, ())),
        "REJECT", "REJECT", "wire",
        "missing datum rejects on both; Donate/Withdraw/Reclaim "
        "corners per LIMITATIONS sibling sections"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-164 vesting comparison (spending; fail-closed) ------------------------
BATTERIES["CU-164-plinth-plutarch-comparison-vesting-spend"] = [
    row("release-shaped",
        spend(datum=C.Constr(0, (C.i(1000),)),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "compliant release: source accepts; fail-closed CBL-28(b) "
        "accepts nothing"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-165 sundaeswap comparison (minting; placeholder fail-closed) ---------
BATTERIES["CU-165-plinth-plutarch-comparison-sundaeswap-nf"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"lp", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "rendered mint: source accepts; WS-OWN-HASH unpinned so "
        "settings-output probes fail-closed as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-166 certifying comparison (certifying; integer redeemer) -------------
# The default certifying ctx carries a registration certificate (tag 0),
# which the source accepts unconditionally without consulting the
# expiration redeemer; the rows below pin explicit certificates so each
# exercises its named arm. Delegation targets DRep AlwaysAbstain
# (delegatee tag 1 + DRep tag 1); the malformed row carries a
# certificate tag outside the source-hardcoded 0..3.
_CU166_ABSTAIN_VOTE = C.Constr(
    2, (C.pubkey_credential(K_ALICE),
        C.Constr(1, (C.Constr(1, ()),))))
BATTERIES["CU-166-plinth-plutarch-comparison-certifying-vo"] = [
    row("vote-delegation",
        C.purpose_context(
            "certifying", redeemer=C.i(1),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A),
            certificate=_CU166_ABSTAIN_VOTE),
        "ACCEPT", "ACCEPT", "wire",
        "delegation-to-abstain vote: source accepts; abstain "
        "arm exact"),
    row("malformed-tag",
        C.purpose_context(
            "certifying", redeemer=C.i(1),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A),
            certificate=C.Constr(4, ())),
        "REJECT", "REJECT", "wire",
        "certificate tag outside 0..3 rejects on both"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "certifying-only entry rejects spending"),
]

# --- CU-167 voting comparison (voting; total==1 exact subset) ----------------
BATTERIES["CU-167-plinth-plutarch-comparison-voting-hot-co"] = [
    row("total-one",
        C.purpose_context(
            "voting", redeemer=C.Constr(0, ()),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A,
                           inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1),))),
        "ACCEPT", "ACCEPT", "wire",
        "single input carrying exactly 1: the accepted subset"),
    row("total-two",
        C.purpose_context(
            "voting", redeemer=C.Constr(0, ()),
            info=C.tx_info(signatories=(K_ALICE,), tx_id=TXID_A,
                           inputs=(C.tx_in(TXID_A, 0, K_VAULT, 1),
                                   C.tx_in(TXID_A, 1, K_VAULT, 1)))),
        "ACCEPT", "REJECT", "gap",
        "two ones: source accepts (some input carries 1); "
        "artifact accepts only total==1"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "total reject non-voting; source errors"),
]

# --- CU-225 hydrozoa (spending; Resolve recorded gap, Vote stronger) -----
# VoteDatum is Constr 0 [key, link, voteStatus] with integer key/link.
_CU225_DATUM = C.Constr(0, (C.i(0), C.i(0), C.i(0)))
# A source-accepting Resolve carries a real 28-byte headMp: the own
# (vote) input holds exactly one non-ADA asset under _CU225_HEADMP
# (Hydrozoa source 553-554 onlyNonAdaAsset; the source reads headMp
# off the own input's token policy, so POLICY_P 70x28 would fail with
# ResolveTreasurySpent) and the spent treasury input holds the CIP-67
# head beacon (source 558-572 ResolveTreasurySpent) under an Unresolved
# datum (source 575-579) whose headMp matches the vote's (source 584).
# The shipped artifact keys both legs to the unresolved WS-HEAD-POLICY
# / WS-TREASURY-SCRIPT empty placeholders (VALUE SPACES), so it
# ACCEPTs only placeholder-keyed contexts — which the source rejects —
# and REJECTs every source-accepting context here with "TREASURY DATUM
# MUST MATCH VOTE HEAD POLICY". Honest class: RECORDED GAP (r4/r5
# review; r5 puts the own input under _CU225_HEADMP).
_CU225_HEADMP = bytes.fromhex("68" * 28)
_CU225_BEACON = bytes.fromhex("01349900") + bytes(28)
_CU225_TREASURY_DATUM = C.Constr(0, (C.b(_CU225_HEADMP), C.i(1000),
                                      C.i(1)))
_CU225_TREASURY_IN = tx_in_value(
    TXID_B, 1, K_ALICE,
    val(2000000, ((_CU225_HEADMP, _CU225_BEACON, 1),)),
    _CU225_TREASURY_DATUM,
    addr=script_address(b""))
BATTERIES["CU-225-hydrozoa"] = [
    row("resolve",
        spend(datum=_CU225_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000,
                                     ((_CU225_HEADMP, b"vote", 1),)),
                                 _CU225_DATUM),
                      _CU225_TREASURY_IN,)),
        "ACCEPT", "REJECT", "gap",
        "Resolve recorded gap: source-accepting Resolve carries a "
        "real 28-byte headMp (own input with one non-ADA asset, "
        "treasury holding the CIP-67 head beacon); the artifact "
        "compares the treasury headMp to the unresolved "
        "WS-HEAD-POLICY empty placeholder and rejects"),
    row("vote-shaped",
        spend(datum=_CU225_DATUM,
              redeemer=C.Constr(0, (C.b(K_ALICE),)),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "Vote/Tally strictly stronger as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-226 bifrost bridge (minting; oracle placeholder) --------------------
BATTERIES["CU-226-bifrost-bridge"] = [
    row("peg-in-shaped",
        mint(redeemer=C.Constr(0, tuple([C.i(0)] * 7)),
             mint=C.mint_value(POLICY_P, b"peg", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "peg-in request: WS-ORACLE-HASH unfilled so the arm "
        "rejects as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-227 scalus hello (minting; admin-key placeholder) --------------------
BATTERIES["CU-227-scalus-starter-hello-cardano"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"hello", 1),
             currency=POLICY_P, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "hello mint: MintingConfig relocated to VALUE SPACES placeholders; config-to-redeemer relocation rejected"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-228 scalus merkle tree (spending; root placeholder) ------------------
BATTERIES["CU-228-scalus-merkle-tree"] = [
    row("member-proof",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.b(b"elem"), C.List(()),))),
        "ACCEPT", "REJECT", "gap",
        "member-proof: root deployment-time VALUE SPACES placeholder; datum relocation rejected as trust-model change"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-229 merkle-patricia (spending; root placeholder) ---------------------
BATTERIES["CU-229-scalus-merkle-patricia-forestry"] = [
    row("op-shaped",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.i(0), C.b(b"k"), C.b(b"v"), C.i(0),
                      C.List(()),))),
        "ACCEPT", "REJECT", "gap",
        "in-bounds op: exact in-bounds; WS-ROOT unfilled (empty "
        "forest) so the arm rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-230 bilinear accumulators (spending; mode placeholder) ---------------
BATTERIES["CU-230-scalus-bilinear-accumulators"] = [
    row("verify-shaped",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.i(0), C.List(()), C.b(bytes(48)),
                      C.b(bytes(48)), C.i(1), C.List(()),
                      C.List(()),))),
        "ACCEPT", "REJECT", "gap",
        "honest in-capacity verify: WS-VERIFY-MODE unfilled so "
        "the arm rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-232 purus gift (spending; pkh placeholder, both empty) ---------------
BATTERIES["CU-232-purus-example-contracts"] = [
    row("claim-shaped",
        spend(datum=None, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "as-shipped neither accepts (both empty); filled weaker"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-234 hebi marketplace (spending; Buy keyed fail-closed) ---------------
# Listing = Constr 0 [price, vendor Address, owner]; the vendor address
# names K_SELLER so the buy row pays the vendor on-wire.
_CU234_LISTING = C.Constr(
    0, (C.i(1000),
        C.Constr(0, (C.pubkey_credential(K_SELLER), C.nothing())),
        C.b(K_ALICE)))
BATTERIES["CU-234-hebi-example-contracts"] = [
    row("buy-shaped",
        spend(datum=_CU234_LISTING,
              redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              inputs=(own_input(val(2000000), _CU234_LISTING),),
              outputs=(C.tx_out(K_SELLER, 3000),)),
        "ACCEPT", "ACCEPT", "wire",
        "Buy exact on the single-own-UTxO slice: the paid check "
        "renders via CALL "
        "count-tx-outputs-at-address-with-lovelace-at-least (r6); "
        "the lost single-own-UTxO guard is disclosed in the banner "
        "and recorded under buy-double-spend"),
    row("buy-double-spend",
        spend(datum=_CU234_LISTING,
              redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              inputs=(own_input(val(2000000), _CU234_LISTING),
                      tx_in_value(TXID_B, 0, K_VAULT, val(2000000),
                                  _CU234_LISTING)),
              outputs=(C.tx_out(K_SELLER, 3000),)),
        "REJECT", "ACCEPT", "gap",
        "Buy with two own-address inputs: the source rejects via "
        "check_single_utxo_spent while the artifact accepts, so the "
        "single-own-UTxO guard is inexpressible (r6: the at-script "
        "and at-address counts key by other names; the resolved own "
        "address has no CALL spelling)"),
    row("unlist-shaped",
        spend(datum=_CU234_LISTING,
              redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000), _CU234_LISTING),)),
        "ACCEPT", "ACCEPT", "wire",
        "Unlist ~exact: seller closes own listing"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-057 fluidswaps (spending; Claim exact minus ETH framing) -------------
BATTERIES["CU-057-fluidswaps"] = [
    row("cancel-shaped",
        spend(datum=None, redeemer=C.Constr(1, ()), signatories=(K_ALICE,),
              lower=2000),
        "ACCEPT", "REJECT", "gap",
        "expired owner-signed cancel: source accepts; WS-OWNER-PKH "
        "stays the VALUE SPACES deployment placeholder so the "
        "signature leg rejects as-shipped (fail-closed)"),
    row("claim-eth-framed",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.b(b"preimage"), C.b(b"eth-sig"))),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "ETH-framed signature leg dropped; hash/preimage core "
        "restated"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-058 evm bridge (spending; hash gate exact) ----------------------------
BATTERIES["CU-058-adasouls-cardano-evm-bridge"] = [
    row("matching-owner",
        spend(datum=C.Constr(0, (C.b(K_ALICE),)),
              redeemer=C.Constr(0, (C.b(K_ALICE),)),
              signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "provided owner hash equals datum owner; 28-byte leaves "
        "width-exact"),
    row("mismatched-owner",
        spend(datum=C.Constr(0, (C.b(K_ALICE),)),
              redeemer=C.Constr(0, (C.b(K_BOB),)),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "hash mismatch rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-063 zklogin (spending; Groth16 fail-closed) --------------------------
# CU-063-zklogin-aiken: no executable rows; the committed artifact is
# refused by the locked route (see UNCOMPILABLE). Recorded as
# RECORDED GAP with artifact sha and no batteries.

# --- CU-064 ambassador validators (spending; total reject) -------------------
BATTERIES["CU-064-cardano-ambassador-tool-validators"] = [
    row("burn-shaped",
        spend(datum=None, redeemer=C.Constr(0, ()),
              mint=C.mint_value(POLICY_P, b"amb", -1)),
        "ACCEPT", "REJECT", "gap",
        "well-formed single-token burn: source accepts; artifact "
        "rejects every invocation"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-106 micropayments (spending; TearDown exact, Micropayments fail) ------
_CU106_DATUM = C.Constr(
    0, (C.i(100), C.b(K_ALICE), C.i(100), C.b(K_BOB), C.i(1)))
BATTERIES["CU-106-opshin-example-micropayments"] = [
    row("teardown",
        spend(datum=_CU106_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE, K_BOB),
              outputs=(C.tx_out(K_ALICE, 100), C.tx_out(K_BOB, 100)),
              inputs=(own_input(val(2000000), _CU106_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "bilateral teardown with both balances paid out"),
    row("micropayments-shaped",
        spend(datum=_CU106_DATUM,
              redeemer=C.Constr(
                  0, (C.List((C.Constr(0, (C.i(10), C.b(K_BOB))),)),)),
              signatories=(K_ALICE, K_BOB)),
        "ACCEPT", "REJECT", "gap",
        "payment-set leg needs WS-OWN-HASH; arm rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-107 nft marketplace (spending; Cancel exact, Buy stronger) ------------
_CU107_DATUM = C.Constr(
    0, (C.i(500), C.b(K_ALICE), C.b(K_BOB)))
BATTERIES["CU-107-opshin-example-nft-marketplace-validator"] = [
    row("cancel",
        spend(datum=_CU107_DATUM, redeemer=C.i(1),
              signatories=(K_BOB,),
              inputs=(own_input(val(2000000), _CU107_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "Cancel leg exact: cancel key signs"),
    row("buy-shaped",
        spend(datum=_CU107_DATUM, redeemer=C.i(0),
              signatories=(K_BOB,)),
        "ACCEPT", "REJECT", "gap",
        "Buy strictly stronger: source-accepted purchase rejects"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-110 pool validator (spending; placeholder fail-closed) ----------------
BATTERIES["CU-110-opshin-example-pool-validator"] = [
    row("swap-shaped",
        spend(datum=C.Constr(
            0, (C.i(0), C.i(0), C.i(0), C.b(POLICY_P), C.i(0),
                C.i(0))),
              redeemer=C.i(0)),
        "ACCEPT", "REJECT", "gap",
        "swap-shaped: WS-OWN-HASH unfilled so the arm rejects "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-113 wrapped token (minting; fail-open until filled) ------------------
BATTERIES["CU-113-opshin-example-wrapped-token"] = [
    row("wrapped-mint",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"wrapped", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "valid wrapped mint: source accepts; WS-WRAPPING-FACTOR "
        "stays the unresolved VALUE 0 deployment placeholder so the "
        "zero-factor guard rejects as-shipped (fail-closed)"),
    row("unwrapped-mint",
        mint(redeemer=C.i(0),
             mint=C.mint_value(bytes(28), b"other", 1),
             currency=POLICY_P),
        "REJECT", "REJECT", "wire",
        "unwrapped foreign mint rejected on both: source refuses the "
        "foreign mint, and the artifact rejects at the zero-factor "
        "guard before any census"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-114 steak protocol (spending; placeholder fail-closed) ----------------
BATTERIES["CU-114-steak-protocol"] = [
    row("step-shaped",
        spend(datum=None, redeemer=C.Constr(2, ())),
        "ACCEPT", "REJECT", "gap",
        "Reject-all posture: every arm ends in keyed fail-closed REJECT; no ACCEPT path by policy"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-053 cip-113 platform (minting; manager/node placeholders) ------------
BATTERIES["CU-053-cip-113-programmable-tokens-platform"] = [
    row("init-with-ref",
        mint(redeemer=C.Constr(0, ()),
             mint=C.mint_value(POLICY_P, b"node", 1),
             currency=POLICY_P,
             inputs=(C.tx_in(TXID_A, 7, K_ALICE, 2000000),)),
        "ACCEPT", "REJECT", "gap",
        "one-shot Init consumes the reference UTxO: source accepts; "
        "WS-NODE-SCRIPT stays the deployment placeholder unpinned so "
        "the node census rejects as-shipped (fail-closed)"),
    row("insert-shaped",
        mint(redeemer=C.Constr(1, (C.b(b"key1"),)),
             mint=C.mint_value(POLICY_P, b"node", 1),
             currency=POLICY_P, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "Insert: WS-MANAGER-PKH unpinned so the sig gate fails "
        "as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-116 token verification (minting; no net sentence) --------------------
BATTERIES["CU-116-muesliswap-on-chain-token-verification"] = [
    row("malformed-invocation",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"trusted", 1),
             currency=POLICY_P),
        "REJECT", "REJECT", "wire",
        "trusted token minted with no script output to hold it: the "
        "source refuses the escaping token and the artifact rejects "
        "on the out == in + mint aggregate"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-117 permissioned vesting (spending; CLAIM stronger, REFUND same) ------
_CU117_DATUM = C.Constr(
    0, (C.b(K_ALICE), C.b(K_BOB), C.b(K_VAULT), C.i(10), C.i(1000),
        C.i(5)))
BATTERIES["CU-117-vesting-permissioned-oracle"] = [
    row("claim-shaped",
        spend(datum=_CU117_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_BOB,), lower=1000),
        "ACCEPT", "REJECT", "gap",
        "source-valid claim: artifact CLAIM strictly stronger"),
    row("refund-shaped",
        spend(datum=_CU117_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "REFUND identical to source"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-118 ai inference payments (spending; placeholder fail-closed) ---------
BATTERIES["CU-118-smart-contracts-for-ai-inference-payments"] = [
    row("unlock-shaped",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.b(K_BOB), C.i(1000), C.i(0), C.i(100),
                C.i(0), C.i(0))),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "UnlockPayment-shaped: WS-OWN-HASH unpinned so "
        "address-keyed probes reject as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-123 plinth auction (spending; bid conjunction, payout dropped) --------
_CU123_DATUM = C.Constr(
    0, (C.b(K_SELLER), C.b(POLICY_P), C.b(b"name"), C.i(100),
        C.i(1000), C.i(0)))
BATTERIES["CU-123-plinth-template-auction"] = [
    row("valid-bid",
        spend(datum=_CU123_DATUM,
              redeemer=C.Constr(
                  0, (C.Constr(0, (C.i(200), C.b(K_BIDDER))),))),
        "ACCEPT", "REJECT", "gap",
        "higher bid with full continuation: source accepts; the "
        "continuing-output census at the unresolved WS-OWN-HASH "
        "placeholder reads 0 so the artifact rejects as-shipped"),
    row("payout-shaped",
        spend(datum=_CU123_DATUM, redeemer=C.Constr(1, ()),
              lower=2000),
        "ACCEPT", "REJECT", "gap",
        "Payout arm dropped: source-accepted payout rejects"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-124 plinth faucet (spending; placeholder fail-closed) ----------------
BATTERIES["CU-124-plinth-faucet-validator"] = [
    row("withdraw-shaped",
        spend(datum=C.Constr(
            0, (C.i(100), C.b(b"tok"), C.b(POLICY_P),
                C.b(POLICY_P))),
              redeemer=C.Constr(0, (C.b(K_ALICE), C.b(b"tok")))),
        "ACCEPT", "REJECT", "gap",
        "withdraw-shaped: WS-OWN-HASH unpinned so the arm "
        "rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-125 hydra head (spending; Claim runs, Recover never) ------------------
_CU125_DATUM = C.Constr(
    0, (C.b(POLICY_P), C.i(1000), C.Map(())))


def _cu125_claim_ctx():
    """Source-shaped Claim: head token spent, matching head redeemer,
    finite validity within the deadline. spend() cannot set the
    redeemers map, so the context is built directly."""
    ref = C.tx_out_ref(TXID_A, 0)
    inner = C.Constr(0, (C.i(0), C.i(0), ref))
    head_rd = C.Constr(0, (inner,))
    purpose_key = C.Constr(1, (ref, C.nothing()))
    info = C.tx_info(
        inputs=(tx_in_value(
            TXID_A, 0, K_VAULT,
            val(2000000, ((POLICY_P, b"HydraHeadV2", 1),))),),
        validity=C.interval_half_open(0, 999),
        tx_id=TXID_A,
        redeemers=C.Map(((purpose_key, head_rd),)))
    return C.script_context(
        info, C.Constr(0, ()),
        C.spending_script_info(TXID_A, 0, _CU125_DATUM))


BATTERIES["CU-125-hydra-on-chain-scripts"] = [
    row("claim-shaped",
        _cu125_claim_ctx(),
        "ACCEPT", "ACCEPT", "wire",
        "source-shaped Claim accepts"),
    row("recover-shaped",
        spend(datum=_CU125_DATUM,
              redeemer=C.Constr(1, (C.i(0),)),
              lower=2000),
        "ACCEPT", "REJECT", "gap",
        "Recover never accepts (sorted commit hash not computed)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-127 order book (spending; Cancel exact, FullMatch placeholder) -------
_CU127_DATUM = C.Constr(
    0, (C.Constr(
        0, (C.b(K_ALICE), C.b(POLICY_P), C.b(bytes(32)), C.i(100))),))
BATTERIES["CU-127-muesliswap-order-book-contracts"] = [
    row("creator-cancel",
        spend(datum=_CU127_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,),
              inputs=(own_input(val(2000000), _CU127_DATUM),)),
        "ACCEPT", "ACCEPT", "wire",
        "CancelOrder exact with WS-OWN-HASH resolved or not "
        "(Cancel unaffected)"),
    row("full-match-shaped",
        spend(datum=_CU127_DATUM,
              redeemer=C.Constr(1, (C.i(100), C.i(100)))),
        "ACCEPT", "REJECT", "gap",
        "FullMatch sums need WS-OWN-HASH; rejects as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-128 pool contracts (spending; placeholder fail-closed) ---------------
BATTERIES["CU-128-muesliswap-pool-contracts"] = [
    row("swap-shaped",
        spend(datum=C.Constr(
            0, (C.i(0), C.i(0), C.i(1000), C.i(30))),
              redeemer=C.Constr(1, (C.i(100), C.i(90)))),
        "ACCEPT", "REJECT", "gap",
        "ApplyPool fails closed at dispatch: pairwise order walk batcher-signature mint-delta datum-immutability unrendered"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-129 myield (minting; fail-closed corners) -----------------------------
BATTERIES["CU-129-muesliswap-myield-contracts"] = [
    row("mint-shaped",
        mint(redeemer=C.i(0),
             mint=C.mint_value(POLICY_P, b"myield", 100),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "myield mint: fail-closed corners reject as-shipped"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-130 spectrum dex (spending; placeholder fail-closed) -----------------
BATTERIES["CU-130-spectrum-finance-cardano-dex"] = [
    row("action-shaped",
        spend(datum=C.Constr(
            0, (C.i(0), C.i(0), C.i(0), C.i(0), C.i(30), C.i(0),
                C.i(0))),
              redeemer=C.Constr(0, (C.i(0), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "dex action: WS-OWN-HASH unpinned so arms reject "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-131 littercoin (spending; total reject) -------------------------------
BATTERIES["CU-131-littercoin"] = [
    row("add-ada-shaped",
        spend(datum=C.Constr(0, (C.i(1000), C.i(0))),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "AddAda-shaped: strictly stronger everywhere, no "
        "fail-open corners"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-132 catalyst options (spending; placeholder fail-closed) -------------
_CU132_DATUM = C.Constr(
    0, (C.Constr(0, (C.b(TXID_A), C.i(0))),
        C.Constr(0, (C.b(POLICY_P), C.b(b"tok"))),
        C.i(100), C.i(200), C.i(150),
        C.Constr(0, ()), C.Constr(0, ()),
        C.Constr(0, (C.i(1), C.i(1))), C.b(K_ALICE)))
BATTERIES["CU-132-cardano-options-catalyst-milestone"] = [
    row("execute-shaped",
        spend(datum=_CU132_DATUM,
              redeemer=C.Constr(0, (C.i(100),))),
        "ACCEPT", "REJECT", "gap",
        "Execute-shaped: own input by oref census strengthening; WS-FEE-REF-HASH address-keyed read"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]




# --- CU-006 auction-scalus (spending; BID exact, END fail-closed) ------------
# Datum Constr 0 [seller, highest-bidder Maybe, bid, exp, item].
# BID Constr 1 [amount, bidder, inputIdx, outputIdx, refundIdx].
_CU006_SCRIPT = script_address(K_SCRIPT)
_CU006_OPEN = C.Constr(
    0, (C.b(K_SELLER), C.Constr(1, ()), C.i(0), C.i(1000), C.b(b"nft1")))


def _cu006_new_datum(bidder, bid):
    return C.Constr(
        0, (C.b(K_SELLER), C.Constr(0, (C.b(bidder),)), C.i(bid),
            C.i(1000), C.b(b"nft1")))


_CU006_OPEN_VAL = val(2000, ((K_SCRIPT, b"nft1", 1),))
BATTERIES["CU-006-cardano-foundation-template-auction-scal"] = [
    row("valid-first-bid",
        spend(datum=_CU006_OPEN,
              redeemer=C.Constr(
                  1, (C.i(500), C.b(K_BIDDER), C.i(0), C.i(0), C.i(0))),
              signatories=(K_BIDDER,),
              validity=C.interval_half_open(0, 999),
              inputs=(tx_in_value(TXID_A, 0, K_VAULT, _CU006_OPEN_VAL,
                                  C.Constr(
                                      0, (C.b(K_SELLER), C.Constr(1, ()),
                                          C.i(0), C.i(1000), C.b(b"nft1"))),
                                  addr=_CU006_SCRIPT),),
              outputs=(tx_out_value(K_VAULT, _CU006_OPEN_VAL,
                                    _cu006_new_datum(K_BIDDER, 500),
                                    addr=_CU006_SCRIPT),)),
        "ACCEPT", "ACCEPT", "wire",
        "first bid: open window, bidder signs and outbids, indexed "
        "continuation carries the rebuilt datum, one NFT, no drain"),
    row("self-bid",
        spend(datum=_CU006_OPEN,
              redeemer=C.Constr(
                  1, (C.i(500), C.b(K_SELLER), C.i(0), C.i(0), C.i(0))),
              signatories=(K_SELLER,),
              validity=C.interval_half_open(0, 999),
              inputs=(tx_in_value(
                  TXID_A, 0, K_VAULT, _CU006_OPEN_VAL,
                  C.Constr(0, (C.b(K_SELLER), C.Constr(1, ()),
                               C.i(0), C.i(1000), C.b(b"nft1"))),
                  addr=_CU006_SCRIPT),),
              outputs=(tx_out_value(K_VAULT, _CU006_OPEN_VAL,
                                    _cu006_new_datum(K_SELLER, 500),
                                    addr=_CU006_SCRIPT),)),
        "REJECT", "REJECT", "wire",
        "bidder must not be the seller"),
    row("end-fail-closed",
        spend(datum=_cu006_new_datum(K_BIDDER, 500),
              redeemer=C.Constr(2, (C.i(0), C.i(0), C.i(0))),
              lower=2000,
              inputs=(tx_in_value(
                  TXID_A, 0, K_VAULT, _CU006_OPEN_VAL,
                  _cu006_new_datum(K_BIDDER, 500), addr=_CU006_SCRIPT),)),
        "ACCEPT", "REJECT", "gap",
        "END arm fail-closed (settlement sums not restated)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: START valid only for minting; spending rejects"),
]

# --- CU-019 factory-aiken (spending; mismatch-tag0 total reject) --------------
BATTERIES["CU-019-cardano-foundation-template-factory-aike"] = [
    row("create-shaped",
        spend(datum=None,
              redeemer=C.Constr(
                  0, (C.b(POLICY_P), C.b(b"product1"))),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "product authorization: source accepts; tag0-vector "
        "mismatch rejects every spend as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-021 htlc-aiken (spending; guess/timeout exact on 32B) -----------------
_CU021_DIGEST = hashlib.sha256(bytes.fromhex("ab" * 32)).digest()
_CU021_DATUM = C.Constr(
    0, (C.b(_CU021_DIGEST), C.i(1000), C.b(K_ALICE)))
BATTERIES["CU-021-cardano-foundation-template-htlc-aiken"] = [
    row("valid-guess",
        spend(datum=_CU021_DATUM,
              redeemer=C.Constr(0, (C.b(bytes.fromhex("ab" * 32)),))),
        "ACCEPT", "ACCEPT", "wire",
        "sha256 preimage matches; no signature or time constraint"),
    row("wrong-guess",
        spend(datum=_CU021_DATUM,
              redeemer=C.Constr(0, (C.b(bytes.fromhex("cd" * 32)),))),
        "REJECT", "REJECT", "wire",
        "preimage does not hash to the commitment"),
    row("long-guess",
        spend(datum=_CU021_DATUM,
              redeemer=C.Constr(0, (C.b(bytes.fromhex("ab" * 64)),))),
        "ACCEPT", "REJECT", "gap",
        "64-byte preimage: source hashes any length; surface "
        "binds 32 bytes"),
    row("valid-withdraw",
        spend(datum=_CU021_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=1001),
        "ACCEPT", "ACCEPT", "wire",
        "strictly after expiration with owner signature"),
    row("early-withdraw",
        spend(datum=_CU021_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=1000),
        "REJECT", "REJECT", "wire",
        "STRICT valid_after excludes the expiration bound"),
    row("missing-datum-guess",
        spend(datum=None,
              redeemer=C.Constr(0, (C.b(bytes.fromhex("ab" * 32)),))),
        "ACCEPT", "REJECT", "gap",
        "source ignores datum (judges redeemer alone); translation "
        "requires the datum (CBL-30)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-027 price-bet-aiken (spending; join-shaped placeholder gap) -----------
BATTERIES["CU-027-cardano-foundation-template-price-bet-ai"] = [
    row("join-shaped",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.b(b""), C.b(K_ORACLE), C.i(100),
                C.i(1000))),
              redeemer=C.Constr(0, ()),
              signatories=(K_BOB,),
              validity=C.interval_half_open(0, 999)),
        "ACCEPT", "REJECT", "gap",
        "JOIN-shaped: pot-doubling and field preservation modulo WS-OWN-HASH censuses; unresolved hash rejects every arm (placeholder)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-028 price-bet-scalus (spending; WIN beacon fail-closed) ---------------
BATTERIES["CU-028-cardano-foundation-template-price-bet-sc"] = [
    row("win-shaped",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.b(b""), C.b(K_ORACLE), C.i(100),
                C.i(1000))),
              redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "player-signed WIN: beacon quantityOf leg has no value "
        "probe (forgery CU-028.mismatch-tag1) (r5 narrowing: spent/sum "
        "folds exist, but positional single reference-input read CALL "
        "value-of-reference-input-asset is missing)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-029 simple-transaction (spending; receiver gate, zero instance) ------
BATTERIES["CU-029-cardano-foundation-template-simple-trans"] = [
    row("receiver-signs",
        spend(datum=None, signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "deployed-receiver signs: source accepts; RECEIVER stays the "
        "VALUE SPACES deployment placeholder (empty as-shipped) so no "
        "signatory matches and the arm rejects fail-closed"),
    row("stranger-spends",
        spend(datum=None, signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "receiver signature missing on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-030 simple-transaction (spending; unconditional REJECT) ---------------
BATTERIES["CU-030-cardano-foundation-template-simple-trans"] = [
    row("receiver-shaped",
        spend(datum=None, signatories=(K_ZERO,)),
        "ACCEPT", "REJECT", "gap",
        "reject-all: no source acceptance preserved"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-031 simple-wallet (spending; Withdraw exact, ExecuteTx closed) --------
BATTERIES["CU-031-cardano-foundation-template-simple-walle"] = [
    row("owner-withdraw",
        spend(datum=None, redeemer=C.Constr(0, ()),
              signatories=(K_ZERO,)),
        "ACCEPT", "REJECT", "gap",
        "owner-signed Withdraw sweep: WS-OWNER unfilled so the "
        "arm rejects as-shipped"),
    row("execute-shaped",
        spend(datum=None, redeemer=C.Constr(1, ()),
              signatories=(K_ZERO,)),
        "ACCEPT", "REJECT", "gap",
        "ExecuteTx fail-closed rung b"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-032 simple-wallet (spending; N-of-5 threshold exact) ------------------
_CU032_SIGS = (K_ZERO, K_ALICE, K_BOB, K_ORACLE, K_SELLER)
_CU032_DATUM = C.Constr(
    0, (C.List(tuple(C.b(k) for k in _CU032_SIGS)), C.i(3)))
BATTERIES["CU-032-cardano-foundation-template-simple-walle"] = [
    row("quorum-met",
        spend(datum=_CU032_DATUM,
              signatories=(K_ZERO, K_ALICE, K_BOB)),
        "ACCEPT", "ACCEPT", "wire",
        "3 of 5 owners sign meets threshold 3"),
    row("quorum-missed",
        spend(datum=_CU032_DATUM, signatories=(K_ZERO, K_ALICE)),
        "REJECT", "REJECT", "wire",
        "2 of 5 below threshold 3"),
    row("missing-datum",
        spend(datum=None, signatories=(K_ZERO, K_ALICE, K_BOB)),
        "REJECT", "REJECT", "wire",
        "wallet datum required on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-033 storage-aiken (spending; both sides reject everything) -----------
BATTERIES["CU-033-cardano-foundation-template-storage-aike"] = [
    row("any-invocation",
        spend(datum=C.Constr(0, (C.i(1),)),
              redeemer=C.i(0), signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "source never reads the datum and every path fails; "
        "artifact rejects every invocation (empty relation)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-035 token-transfer (spending; receiver gate, zero instance) ----------
BATTERIES["CU-035-cardano-foundation-template-token-transf"] = [
    row("receiver-signs",
        spend(datum=None, signatories=(K_ZERO,)),
        "ACCEPT", "ACCEPT", "wire",
        "no spent input carries the target asset, so both take the "
        "accept-everyone escape hatch (source None branch; artifact "
        "WS-TARGET-SPENT 0) without reaching the signature gate"),
    row("stranger-spends",
        spend(datum=None, signatories=(K_ALICE,)),
        "ACCEPT", "ACCEPT", "wire",
        "no spent input carries the target asset, so a stranger also "
        "passes the escape hatch on both (source None branch; artifact "
        "WS-TARGET-SPENT 0)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-037 upgradable-proxy (spending; both arms fail-closed) ----------------
BATTERIES["CU-037-cardano-foundation-template-upgradable-p"] = [
    row("upgrade-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE),)),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "owner-signed upgrade: arms fail-closed (unresolved "
        "delegate linkage)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-038 upgradable-proxy (spending; reject-all) ---------------------------
BATTERIES["CU-038-cardano-foundation-template-upgradable-p"] = [
    row("upgrade-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE),)),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "strictly stronger: every owner-signed upgrade rejects; "
        "datum/redeemer-shape rejections identical"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-039 vault-aiken (spending; schedule/cancel exact) --------------------
_CU039_DATUM = C.Constr(0, (C.b(K_ALICE), C.i(100), C.i(100)))
_CU039_IN = tx_in_value(TXID_A, 0, K_VAULT, val(5000))
_CU039_WD_OUT = tx_out_inline(K_VAULT, 5000, C.Constr(0, (C.i(50),)))
_CU039_PLAIN_OUT = C.tx_out(K_VAULT, 5000)
BATTERIES["CU-039-cardano-foundation-template-vault-aiken"] = [
    row("valid-withdraw",
        spend(datum=_CU039_DATUM, redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,), lower=150,
              inputs=(_CU039_IN,),
              outputs=(_CU039_WD_OUT,)),
        "ACCEPT", "ACCEPT", "wire",
        "conservation holds, reschedule lock in the past, owner "
        "signs"),
    row("valid-cancel",
        spend(datum=_CU039_DATUM, redeemer=C.Constr(2, ()),
              signatories=(K_ALICE,),
              inputs=(_CU039_IN,),
              outputs=(_CU039_PLAIN_OUT,)),
        "ACCEPT", "ACCEPT", "wire",
        "abort: conservation holds, owner signs"),
    row("valid-finalize",
        spend(datum=_CU039_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=201,
              inputs=(_CU039_IN,)),
        "ACCEPT", "ACCEPT", "wire",
        "strictly after wait+lock with owner signature"),
    row("early-finalize",
        spend(datum=_CU039_DATUM, redeemer=C.Constr(1, ()),
              signatories=(K_ALICE,), lower=200),
        "REJECT", "REJECT", "wire",
        "cool-down not elapsed"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]


BATTERIES["CU-040-cardano-foundation-template-vault-scalus"] = [
    row("deposit-shaped",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.i(100), C.i(100))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "ACCEPT", "REJECT", "gap",
        "compliant deposit: source accepts; input census and "
        "amount legs reject as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-041 vesting-aiken (spending; beneficiary + lock exact) ---------------
_CU041_DATUM = C.Constr(
    0, (C.i(1000), C.b(K_ALICE), C.b(K_BOB)))
BATTERIES["CU-041-cardano-foundation-template-vesting-aike"] = [
    row("beneficiary-claim",
        spend(datum=_CU041_DATUM, signatories=(K_BOB,), lower=1001),
        "ACCEPT", "ACCEPT", "wire",
        "beneficiary claims strictly after lock"),
    row("early-claim",
        spend(datum=_CU041_DATUM, signatories=(K_BOB,), lower=500),
        "REJECT", "REJECT", "wire",
        "lock not elapsed"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-042 vesting-scalus (spending; reject-all) -----------------------------
BATTERIES["CU-042-cardano-foundation-template-vesting-scal"] = [
    row("release-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE), C.i(1000))),
              signatories=(K_ALICE,), lower=2000),
        "ACCEPT", "REJECT", "gap",
        "artifact accepts nothing (CU-017 adabasic shape)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-043 sundaeswap v3 (minting; pool mint/burn arms) -----------------------
BATTERIES["CU-043-sundaeswap-v3-contracts"] = [
    row("lp-mint-shaped",
        mint(redeemer=C.Constr(0, (C.i(0),)),
             mint=C.mint_value(POLICY_P, b"lp", 100),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "pool mint-shaped: spend entry PoolScoop dropped subject; A-reserve raw reserve comparison"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]

# --- CU-044 minswap v2 (spending; pool action arms) -----------------------------
BATTERIES["CU-044-minswap-dex-v2"] = [
    row("action-shaped",
        spend(datum=C.Constr(0, (C.i(0), C.i(0))),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "pool action arms fail-closed: validate_pool_batching dropped; settings NFT gate dropped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-045 minswap stableswap (spending; pool arms) ----------------------------
BATTERIES["CU-045-minswap-stableswap"] = [
    row("action-shaped",
        spend(datum=C.Constr(0, (C.i(0), C.i(0))),
              redeemer=C.Constr(0, (C.i(0), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "pool action: NFT/input/output census legs fail-closed "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-046 sundaeswap freezer (spending; owner-key arm) -------------------------
BATTERIES["CU-046-sundaeswap-yield-farming-v2-freezer"] = [
    row("owner-shaped",
        spend(datum=C.Constr(
            0, (C.Constr(0, (C.b(K_ALICE),)), C.Map(()))),
              redeemer=C.Constr(0, (C.b(K_ALICE),))),
        "ACCEPT", "REJECT", "gap",
        "owner-key arm: multisig tree legs unrendered, rejects "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-047 jpg-store (spending; Buy fail-closed) ---------------------------------
BATTERIES["CU-047-jpg-store-contracts-v3"] = [
    row("buy-shaped",
        spend(datum=C.Constr(0, (C.i(100),)),
              redeemer=C.Constr(0, (C.i(0),))),
        "ACCEPT", "REJECT", "gap",
        "Buy: payout/output-datum legs fail-closed (no "
        "list-of-records spelling) (r5 waiver CAP-10: record-type plus "
        "traversal, no CALL spelling; see B.CAP_WAIVERS)"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-048 nebula (spending; sell needs bid datum) -------------------------------
BATTERIES["CU-048-nebula"] = [
    row("sell-shaped",
        spend(datum=C.Constr(0, (C.b(K_ALICE), C.i(100))),
              redeemer=C.Constr(0, ())),
        "ACCEPT", "REJECT", "gap",
        "Sell: bid-datum and credential legs fail-closed "
        "as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-050 whirlpool (spending; owner + NFT legs) ----------------------------------
BATTERIES["CU-050-projected-nft-whirlpool"] = [
    row("owner-shaped",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.i(0))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,),
              inputs=(tx_in_value(
                  TXID_A, 0, K_VAULT,
                  val(2000, ((POLICY_P, b"owner", 1),))),)),
        "ACCEPT", "REJECT", "gap",
        "owner signs with the owner NFT spent: source accepts; the "
        "own-input census at the unresolved WS-OWN-HASH placeholder "
        "reads 0 so the artifact rejects as-shipped (fail-closed)"),
    row("no-nft",
        spend(datum=C.Constr(
            0, (C.b(K_ALICE), C.i(0))),
              redeemer=C.Constr(0, ()),
              signatories=(K_ALICE,)),
        "REJECT", "REJECT", "wire",
        "owner NFT missing rejects on both"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-051 encoins (spending; beacon/census reject-all) -----------------------------
BATTERIES["CU-051-encoins-core-aiken"] = [
    row("spend-shaped",
        spend(datum=C.Constr(0, (C.b(b"beacon"),)),
              redeemer=C.Constr(0, (C.i(0), C.i(0), C.i(0)))),
        "ACCEPT", "REJECT", "gap",
        "reject-all (CU-001 shape): census and condition-1 legs "
        "fail-closed as-shipped"),
    row("minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"),
]

# --- CU-052 cip-113 core (minting; unverified mint fail-closed) -----------------------
BATTERIES["CU-052-cip-113-programmable-tokens-core"] = [
    row("mint-shaped",
        mint(redeemer=C.Constr(0, (C.i(0),)),
             mint=C.mint_value(POLICY_P, b"tok", 1),
             currency=POLICY_P),
        "ACCEPT", "REJECT", "gap",
        "unverified mint: no ACCEPT path exists by policy"),
    row("spending-purpose",
        wrong_purpose("spending"),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose minting boundary"),
]


def _self_check_own_inputs():
    """Fail the import when a source-accepting row loses its own input.

    Every ACCEPT/ACCEPT row of OWN_INPUT_UNITS must resolve TXID_A#0
    (r2 review); execution would catch a regression as a verdict
    mismatch, and this static check catches it at import time.
    """
    bad = ["%s/%s" % (uid, r["battery"])
           for uid in sorted(OWN_INPUT_UNITS)
           for r in BATTERIES.get(uid, [])
           if r.get("expect_original") == "ACCEPT"
           and r.get("expect_cabol") == "ACCEPT"
           and not row_has_own_input(r.get("ctx"))]
    if bad:
        raise ImportError("rows missing their own input at TXID_A#0: "
                          + ", ".join(bad))


_self_check_own_inputs()
