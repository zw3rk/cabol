"""Plutus V3 script contexts as Data, in the text form pluc reads.

Field positions and constructor tags follow src/common/plutus_v3.ml.
The spending shapes follow test/pascard/ep_test_context.ml and the
synthetic skeleton in src/kernel/sc_fixture.ml. The locked vesting
context is the one the 2026-10-13 probe measured: one signatory, a
closed lower bound, and a positive-infinity upper bound.

pluc wants the five Data constructors with an initial capital. The
compilers print them in lower case; src/backend/pluc_process.ml
rewrites those tokens at the subprocess boundary. ``render_arg``
emits the capitalised form directly.
"""

from __future__ import annotations

import hashlib
from dataclasses import dataclass
from typing import Iterator, Optional, Sequence, Tuple, Union


# ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
SCRIPT_CONTEXT_TAG = 0
TX_INFO_INDEX = 0
REDEEMER_INDEX = 1
SCRIPT_INFO_INDEX = 2

# TxInfo = Constr 0 [16 fields]
TX_INFO_TAG = 0
TX_INFO_FIELDS = (
    "inputs",
    "reference_inputs",
    "outputs",
    "fee",
    "mint",
    "tx_certs",
    "wdrl",
    "valid_range",
    "signatories",
    "redeemers",
    "datums",
    "tx_id",
    "votes",
    "proposal_procedures",
    "current_treasury_amount",
    "treasury_donation",
)
TX_INFO_MAP_FIELDS = frozenset({4, 6, 9, 10, 12})

# ScriptInfo constructor tags and field counts.
MINTING_TAG = 0
SPENDING_TAG = 1
REWARDING_TAG = 2
CERTIFYING_TAG = 3
VOTING_TAG = 4
PROPOSING_TAG = 5
PURPOSE_FIELD_COUNTS = {
    "minting": (MINTING_TAG, 1),
    "spending": (SPENDING_TAG, 2),
    "rewarding": (REWARDING_TAG, 1),
    "certifying": (CERTIFYING_TAG, 2),
    "voting": (VOTING_TAG, 1),
    "proposing": (PROPOSING_TAG, 2),
}

# Nested Conway payloads. Outer ScriptInfo tags live in plutus_v3.ml.
# TxCertRegStaking and ProposalProcedure are the shapes in
# test/adabasic/test_xa_governance.ml; the ep_test_context dummies omit
# Maybe Lovelace and the GovernanceAction.
REG_STAKING_TAG = 0
COMMITTEE_VOTER_TAG = 0
PROPOSAL_PROCEDURE_TAG = 0
INFO_ACTION_TAG = 6
LEDGER_TX_ID_LEN = 32
LEDGER_HASH_LEN = 28
PURPOSE_TX_ID = b"t" * LEDGER_TX_ID_LEN
PURPOSE_MINT_CURRENCY = b"p" * LEDGER_HASH_LEN
PURPOSE_REWARD_HASH = b"r" * LEDGER_HASH_LEN
PURPOSE_CERT_HASH = b"c" * LEDGER_HASH_LEN
PURPOSE_VOTER_HASH = b"v" * LEDGER_HASH_LEN
PURPOSE_PROPOSAL_HASH = b"g" * LEDGER_HASH_LEN
PURPOSES = (
    "minting",
    "spending",
    "rewarding",
    "certifying",
    "voting",
    "proposing",
)

# Maybe: Just = Constr 0 [x], Nothing = Constr 1 []
JUST_TAG = 0
NOTHING_TAG = 1

# Interval / Bound / Extended. Bool is Constr 0 [] (false) or Constr 1 [] (true).
INTERVAL_TAG = 0
BOUND_TAG = 0
NEG_INF_TAG = 0
FINITE_TAG = 1
POS_INF_TAG = 2
FALSE_TAG = 0
TRUE_TAG = 1

# TxOut = Constr 0 [address, value, datum, referenceScript]
TX_OUT_TAG = 0
NO_OUTPUT_DATUM_TAG = 0

# Mutations visit every node whose depth is <= this bound. Depth 8 reaches
# a payment key nested inside an input's address and the vesting datum bytes.
MUTATION_DEPTH = 8

Data = Union["Constr", "Integer", "Bytes", "List", "Map"]


@dataclass(frozen=True)
class Constr:
    tag: int
    fields: Tuple[Data, ...]

    def __post_init__(self) -> None:
        object.__setattr__(self, "fields", tuple(self.fields))


@dataclass(frozen=True)
class Integer:
    value: int


@dataclass(frozen=True)
class Bytes:
    value: bytes

    def __post_init__(self) -> None:
        if isinstance(self.value, str):
            object.__setattr__(self, "value", self.value.encode("utf-8"))


@dataclass(frozen=True)
class List:
    items: Tuple[Data, ...]

    def __post_init__(self) -> None:
        object.__setattr__(self, "items", tuple(self.items))


@dataclass(frozen=True)
class Map:
    pairs: Tuple[Tuple[Data, Data], ...]

    def __post_init__(self) -> None:
        object.__setattr__(self, "pairs", tuple(self.pairs))


def render(data: Data) -> str:
    """Render one Data value the way pluc parses an applied constant."""
    if isinstance(data, Constr):
        inner = ", ".join(render(field) for field in data.fields)
        return f"Constr {data.tag} [{inner}]"
    if isinstance(data, Integer):
        return f"I {data.value}"
    if isinstance(data, Bytes):
        return "B #" + data.value.hex()
    if isinstance(data, List):
        inner = ", ".join(render(item) for item in data.items)
        return f"List [{inner}]"
    if isinstance(data, Map):
        inner = ", ".join(
            f"({render(key)}, {render(value)})" for key, value in data.pairs
        )
        return f"Map [{inner}]"
    raise TypeError(f"not a Data value: {type(data).__name__}")


def render_arg(data: Data) -> str:
    """The ``--arg`` term pluc applies to a compiled script."""
    return f"(con data ({render(data)}))"


def context_digest(data: Data) -> str:
    """Digest of the argument pluc actually receives."""
    return hashlib.sha256(render_arg(data).encode("utf-8")).hexdigest()


def i(value: int) -> Integer:
    return Integer(value)


def b(value: bytes) -> Bytes:
    return Bytes(value)


def hex_bytes(text: str) -> bytes:
    return bytes.fromhex(text)


def nothing() -> Constr:
    return Constr(NOTHING_TAG, ())


def just(value: Data) -> Constr:
    return Constr(JUST_TAG, (value,))


def boolean(flag: bool) -> Constr:
    return Constr(TRUE_TAG if flag else FALSE_TAG, ())


def pubkey_credential(pkh: bytes) -> Constr:
    """PubKeyCredential = Constr 0 [bytes]."""
    return Constr(0, (b(pkh),))


def tx_out_ref(tx_id: bytes, index: int) -> Constr:
    """TxOutRef = Constr 0 [TxId, Integer]."""
    return Constr(0, (b(tx_id), i(index)))


def finite(time: int) -> Constr:
    return Constr(FINITE_TAG, (i(time),))


def pos_inf() -> Constr:
    return Constr(POS_INF_TAG, ())


def bound(extended: Data, closed: bool) -> Constr:
    return Constr(BOUND_TAG, (extended, boolean(closed)))


def interval_closed_from(lower: int) -> Constr:
    """Probe interval: closed finite lower bound, closed positive infinity."""
    return Constr(
        INTERVAL_TAG,
        (
            bound(finite(lower), True),
            bound(pos_inf(), True),
        ),
    )


def interval_half_open(lower: int, upper: Optional[int] = None) -> Constr:
    """Ledger-shaped interval: closed lower bound, open finite upper bound.

    This is the shape ``data_teaching_valid_range`` builds. The upper
    endpoint defaults to one million past the lower bound.
    """
    if upper is None:
        upper = lower + 1_000_000
    return Constr(
        INTERVAL_TAG,
        (
            bound(finite(lower), True),
            bound(finite(upper), False),
        ),
    )


def ada_value(lovelace: int) -> Map:
    """Map CurrencySymbol (Map TokenName Integer), ADA only."""
    return Map(((b(b""), Map(((b(b""), i(lovelace)),))),))


def mint_value(policy: bytes, token_name: bytes, quantity: int) -> Map:
    return Map(((b(policy), Map(((b(token_name), i(quantity)),))),))


def ledger_address(pkh: bytes) -> Constr:
    """Address = Constr 0 [PubKeyCredential, Nothing]."""
    return Constr(0, (pubkey_credential(pkh), nothing()))


def tx_out(pkh: bytes, lovelace: int) -> Constr:
    return Constr(
        TX_OUT_TAG,
        (ledger_address(pkh), ada_value(lovelace), Constr(NO_OUTPUT_DATUM_TAG, ()), nothing()),
    )


def tx_in(tx_id: bytes, index: int, pkh: bytes, lovelace: int) -> Constr:
    """TxInInfo = Constr 0 [TxOutRef, TxOut]."""
    return Constr(0, (tx_out_ref(tx_id, index), tx_out(pkh, lovelace)))


def empty_map() -> Map:
    return Map(())


def empty_list() -> List:
    return List(())


def tx_info(
    *,
    inputs: Sequence[Data] = (),
    reference_inputs: Sequence[Data] = (),
    outputs: Sequence[Data] = (),
    fee: int = 0,
    mint: Optional[Data] = None,
    certificates: Sequence[Data] = (),
    withdrawals: Optional[Data] = None,
    validity: Optional[Data] = None,
    signatories: Sequence[bytes] = (),
    redeemers: Optional[Data] = None,
    datums: Optional[Data] = None,
    tx_id: bytes = b"",
    votes: Optional[Data] = None,
    proposals: Sequence[Data] = (),
    treasury: Optional[Data] = None,
    donation: Optional[Data] = None,
) -> Constr:
    """TxInfo with the 16 Conway fields. Map fields default to empty maps."""
    if validity is None:
        validity = interval_closed_from(0)
    fields: Tuple[Data, ...] = (
        List(tuple(inputs)),
        List(tuple(reference_inputs)),
        List(tuple(outputs)),
        i(fee),
        empty_map() if mint is None else mint,
        List(tuple(certificates)),
        empty_map() if withdrawals is None else withdrawals,
        validity,
        List(tuple(b(item) for item in signatories)),
        empty_map() if redeemers is None else redeemers,
        empty_map() if datums is None else datums,
        b(tx_id),
        empty_map() if votes is None else votes,
        List(tuple(proposals)),
        nothing() if treasury is None else treasury,
        nothing() if donation is None else donation,
    )
    if len(fields) != 16:
        raise RuntimeError("TxInfo must have 16 fields")
    return Constr(TX_INFO_TAG, fields)


def script_context(info: Data, redeemer: Data, script_info: Data) -> Constr:
    return Constr(SCRIPT_CONTEXT_TAG, (info, redeemer, script_info))


def spending_script_info(
    tx_id: bytes = b"c01tx",
    index: int = 0,
    datum: Optional[Data] = None,
) -> Constr:
    """Spending = Constr 1 [TxOutRef, Maybe Datum].

    The default reference is the legacy five-byte id kept for the locked
    vesting measurements. A well-formed purpose seed passes a 32-byte TxId.
    """
    maybe = nothing() if datum is None else just(datum)
    return Constr(SPENDING_TAG, (tx_out_ref(tx_id, index), maybe))


def minting_script_info(currency: bytes) -> Constr:
    """Minting = Constr 0 [CurrencySymbol]."""
    return Constr(MINTING_TAG, (b(currency),))


def rewarding_script_info(pkh: bytes = PURPOSE_REWARD_HASH) -> Constr:
    """Rewarding = Constr 2 [PubKeyCredential]. The hash is 28 bytes."""
    return Constr(REWARDING_TAG, (pubkey_credential(pkh),))


def tx_cert_reg_staking(pkh: bytes = PURPOSE_CERT_HASH) -> Constr:
    """TxCertRegStaking = Constr 0 [Credential, Maybe Lovelace]."""
    return Constr(REG_STAKING_TAG, (pubkey_credential(pkh), nothing()))


def certifying_script_info(
    index: int = 0,
    certificate: Optional[Data] = None,
) -> Constr:
    """Certifying = Constr 3 [Integer, TxCert]."""
    if certificate is None:
        certificate = tx_cert_reg_staking()
    return Constr(CERTIFYING_TAG, (i(index), certificate))


def voting_script_info(voter: Optional[Data] = None) -> Constr:
    """Voting = Constr 4 [CommitteeVoter]. CommitteeVoter = Constr 0 [Credential]."""
    if voter is None:
        voter = Constr(COMMITTEE_VOTER_TAG, (pubkey_credential(PURPOSE_VOTER_HASH),))
    return Constr(VOTING_TAG, (voter,))


def info_action() -> Constr:
    """GovernanceAction InfoAction = Constr 6 []."""
    return Constr(INFO_ACTION_TAG, ())


def proposal_procedure(
    deposit: int = 0,
    pkh: bytes = PURPOSE_PROPOSAL_HASH,
    action: Optional[Data] = None,
) -> Constr:
    """ProposalProcedure = Constr 0 [deposit, Credential, GovernanceAction]."""
    if action is None:
        action = info_action()
    return Constr(PROPOSAL_PROCEDURE_TAG, (i(deposit), pubkey_credential(pkh), action))


def proposing_script_info(
    index: int = 0,
    procedure: Optional[Data] = None,
) -> Constr:
    """Proposing = Constr 5 [Integer, ProposalProcedure]."""
    if procedure is None:
        procedure = proposal_procedure()
    return Constr(PROPOSING_TAG, (i(index), procedure))


def script_info_for(purpose: str, **kwargs: object) -> Constr:
    builders = {
        "minting": minting_script_info,
        "spending": spending_script_info,
        "rewarding": rewarding_script_info,
        "certifying": certifying_script_info,
        "voting": voting_script_info,
        "proposing": proposing_script_info,
    }
    if purpose not in builders:
        raise KeyError(purpose)
    return builders[purpose](**kwargs)  # type: ignore[arg-type]


def purpose_context(
    purpose: str,
    *,
    info: Optional[Data] = None,
    redeemer: Optional[Data] = None,
    **script_kwargs: object,
) -> Constr:
    """A well-formed context whose ScriptInfo has ``purpose``."""
    if info is None:
        info = tx_info(tx_id=b"t" * 32)
    if redeemer is None:
        redeemer = i(0)
    if purpose == "minting" and "currency" not in script_kwargs:
        script_kwargs["currency"] = PURPOSE_MINT_CURRENCY
    if purpose == "spending" and "tx_id" not in script_kwargs:
        script_kwargs["tx_id"] = PURPOSE_TX_ID
    return script_context(info, redeemer, script_info_for(purpose, **script_kwargs))


# Locked vesting fixture. Beneficiary and signatory are 28 bytes of 'b'.
VESTING_BENEFICIARY = b"b" * 28
VESTING_OTHER = b"x" * 28
VESTING_DEADLINE = 1000
VESTING_LOWER = 2000
VESTING_TX_ID = b"t" * 32
# Historical five-byte out-ref from the locked vesting measurement.
# A ledger TxId is 32 bytes. This value stays so those rows stay reproducible.
VESTING_OUT_REF = b"c01tx"


def vesting_datum(
    beneficiary: bytes = VESTING_BENEFICIARY,
    deadline: int = VESTING_DEADLINE,
) -> Constr:
    """VestingDatum = Constr 0 [beneficiary, deadline]."""
    return Constr(0, (b(beneficiary), i(deadline)))


def vesting_tx_info(
    *,
    signatories: Sequence[bytes] = (VESTING_BENEFICIARY,),
    lower: int = VESTING_LOWER,
    inputs: Sequence[Data] = (),
    outputs: Sequence[Data] = (),
    mint: Optional[Data] = None,
    fee: int = 0,
) -> Constr:
    return tx_info(
        inputs=inputs,
        outputs=outputs,
        fee=fee,
        mint=mint,
        validity=interval_closed_from(lower),
        signatories=signatories,
        tx_id=VESTING_TX_ID,
    )


def vesting_context(
    *,
    signatories: Sequence[bytes] = (VESTING_BENEFICIARY,),
    lower: int = VESTING_LOWER,
    deadline: int = VESTING_DEADLINE,
    beneficiary: bytes = VESTING_BENEFICIARY,
    redeemer: Optional[Data] = None,
    datum: Optional[Data] = None,
    inputs: Sequence[Data] = (),
    outputs: Sequence[Data] = (),
    mint: Optional[Data] = None,
    purpose: str = "spending",
) -> Constr:
    """Spending context for the locked vesting fixtures, probe-shaped."""
    info = vesting_tx_info(
        signatories=signatories,
        lower=lower,
        inputs=inputs,
        outputs=outputs,
        mint=mint,
    )
    if redeemer is None:
        redeemer = i(0)
    if purpose == "spending":
        if datum is None:
            datum = vesting_datum(beneficiary, deadline)
        script = spending_script_info(VESTING_OUT_REF, 0, datum)
    elif purpose == "minting":
        script = minting_script_info(b"p" * 28)
    else:
        script = script_info_for(purpose)
    return script_context(info, redeemer, script)


def spending_context(
    *,
    signatories: Sequence[bytes] = (),
    lower: int = 0,
    datum: Optional[Data] = None,
    redeemer: Optional[Data] = None,
    outputs: Sequence[Data] = (),
    inputs: Sequence[Data] = (),
    mint: Optional[Data] = None,
    out_ref: bytes = VESTING_OUT_REF,
    out_index: int = 0,
    tx_id: bytes = VESTING_TX_ID,
    validity: Optional[Data] = None,
) -> Constr:
    """General spending context: datum, signatories, range, inputs, outputs, mint."""
    info = tx_info(
        inputs=inputs,
        outputs=outputs,
        mint=mint,
        validity=interval_closed_from(lower) if validity is None else validity,
        signatories=signatories,
        tx_id=tx_id,
    )
    if redeemer is None:
        redeemer = i(0)
    return script_context(
        info,
        redeemer,
        spending_script_info(out_ref, out_index, datum),
    )


# --- canonical literals used by the family contracts ---

OWNER_HEX = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"
CUSTODIAN_HEX = "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"
SIGNER_A = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
SIGNER_B = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
SIGNER_C = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
AUTHORITY_TX = bytes.fromhex("11" * 32)
# The CABOL FC04 reference names this 32-byte authority TxId (CBL-88 repair).
CABOL_MINT_AUTH = bytes.fromhex(
    "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2"
)
HELLO = b"Hello, World!"
HELLO_PADDED = b"Hello, World!" + b" " * 7
POLICY = b"p" * 28
OPEN_SESAME = b"open-sesame"
C32_PREIMAGE = b"c32-r6-preimage"


def family_credential(name: str) -> bytes:
    """First 28 bytes of sha256("c32.credential:" + name)."""
    digest = hashlib.sha256(f"c32.credential:{name}".encode("utf-8")).digest()
    return digest[:28]


def padded_key(name: str) -> bytes:
    """28-byte key: the name bytes, then zero bytes. Used by the FC05 stems."""
    raw = name.encode("utf-8")
    return raw[:28].ljust(28, b"\x00")


def sha256(data: bytes) -> bytes:
    return hashlib.sha256(data).digest()


# The 13 malformed shapes. Names follow the probe's datum row, excluding
# the accepting ``just`` cell. Order is the probe's order.
MALFORMED_NAMES = (
    "maybe_nothing",
    "maybe_nothing_extra",
    "maybe_tag_2",
    "maybe_just_extra",
    "maybe_just_empty",
    "maybe_integer",
    "datum_tag_1",
    "datum_extra_field",
    "datum_missing_field",
    "datum_integer",
    "reference_tag_1",
    "reference_extra_field",
    "reference_integer",
)


def _replace_script_info(ctx: Constr, script_info: Data) -> Constr:
    return Constr(ctx.tag, (ctx.fields[0], ctx.fields[1], script_info))


def _spending_parts(ctx: Constr) -> Tuple[Data, Constr]:
    script_info = ctx.fields[SCRIPT_INFO_INDEX]
    if not isinstance(script_info, Constr) or len(script_info.fields) != 2:
        raise ValueError("malformed shapes need a 2-field spending ScriptInfo")
    return script_info.fields[0], script_info


def _with_maybe(ctx: Constr, maybe: Data) -> Constr:
    ref, script_info = _spending_parts(ctx)
    return _replace_script_info(ctx, Constr(script_info.tag, (ref, maybe)))


def _with_datum(ctx: Constr, datum: Data) -> Constr:
    _, script_info = _spending_parts(ctx)
    maybe = script_info.fields[1]
    if not isinstance(maybe, Constr) or not maybe.fields:
        raise ValueError("datum shapes need a Just wrapper with a datum")
    return _with_maybe(ctx, Constr(maybe.tag, (datum,)))


def _with_ref(ctx: Constr, ref: Data) -> Constr:
    _, script_info = _spending_parts(ctx)
    return _replace_script_info(
        ctx, Constr(script_info.tag, (ref, script_info.fields[1]))
    )


def malformed_vesting(ctx: Constr) -> Tuple[Tuple[str, Constr], ...]:
    """The 13 malformed datum, Maybe, and spent-reference shapes.

    Each one changes a single node of an accepting spending context.
    """
    _, script_info = _spending_parts(ctx)
    maybe = script_info.fields[1]
    ref = script_info.fields[0]
    if not isinstance(maybe, Constr) or not maybe.fields:
        raise ValueError("the accepting context's datum is not Just")
    if not isinstance(ref, Constr):
        raise ValueError("the accepting context's reference is not a constructor")
    datum = maybe.fields[0]
    if not isinstance(datum, Constr):
        raise ValueError("the accepting datum is not a constructor")
    shapes = (
        ("maybe_nothing", _with_maybe(ctx, Constr(NOTHING_TAG, ()))),
        ("maybe_nothing_extra", _with_maybe(ctx, Constr(NOTHING_TAG, (i(0),)))),
        ("maybe_tag_2", _with_maybe(ctx, Constr(2, maybe.fields))),
        ("maybe_just_extra", _with_maybe(ctx, Constr(maybe.tag, maybe.fields + (i(0),)))),
        ("maybe_just_empty", _with_maybe(ctx, Constr(JUST_TAG, ()))),
        ("maybe_integer", _with_maybe(ctx, i(0))),
        ("datum_tag_1", _with_datum(ctx, Constr(1, datum.fields))),
        ("datum_extra_field", _with_datum(ctx, Constr(datum.tag, datum.fields + (i(0),)))),
        ("datum_missing_field", _with_datum(ctx, Constr(datum.tag, datum.fields[:-1]))),
        ("datum_integer", _with_datum(ctx, i(0))),
        ("reference_tag_1", _with_ref(ctx, Constr(1, ref.fields))),
        ("reference_extra_field", _with_ref(ctx, Constr(ref.tag, ref.fields + (i(0),)))),
        ("reference_integer", _with_ref(ctx, i(0))),
    )
    names = tuple(name for name, _ in shapes)
    if names != MALFORMED_NAMES:
        raise RuntimeError("malformed shape names drifted from MALFORMED_NAMES")
    return shapes


def _wrong_kind(data: Data) -> Data:
    if isinstance(data, Integer):
        return Bytes(b"")
    return Integer(0)


def _local_mutations(data: Data) -> Tuple[Tuple[str, Data], ...]:
    """Mutations of this node only, in a fixed order.

    Applicable kinds: wrong kind on every node; wrong tag, missing field
    and extra field on a constructor; missing and extra on a list or a
    map; off-by-one on an integer; flipped byte on a non-empty bytestring.
    """
    found = [("wrong_kind", _wrong_kind(data))]
    if isinstance(data, Constr):
        found.append(("wrong_tag", Constr(data.tag + 1, data.fields)))
        if data.fields:
            found.append(("missing_field", Constr(data.tag, data.fields[:-1])))
        found.append(("extra_field", Constr(data.tag, data.fields + (i(0),))))
    elif isinstance(data, List):
        if data.items:
            found.append(("missing_field", List(data.items[:-1])))
        found.append(("extra_field", List(data.items + (i(0),))))
    elif isinstance(data, Map):
        if data.pairs:
            found.append(("missing_field", Map(data.pairs[:-1])))
        found.append(("extra_field", Map(data.pairs + ((i(0), i(0)),))))
    elif isinstance(data, Integer):
        found.append(("off_by_one", Integer(data.value + 1)))
    elif isinstance(data, Bytes) and data.value:
        flipped = bytes([data.value[0] ^ 0x01]) + data.value[1:]
        found.append(("flipped_byte", Bytes(flipped)))
    return tuple(found)


def _child_slots(data: Data) -> Tuple[Tuple[str, Data], ...]:
    if isinstance(data, Constr):
        return tuple((str(index), field) for index, field in enumerate(data.fields))
    if isinstance(data, List):
        return tuple((f"[{index}]", item) for index, item in enumerate(data.items))
    if isinstance(data, Map):
        slots = []
        for index, (key, value) in enumerate(data.pairs):
            slots.append((f"[{index}].key", key))
            slots.append((f"[{index}].value", value))
        return tuple(slots)
    return ()


def _replace_child(data: Data, slot: str, child: Data) -> Data:
    if isinstance(data, Constr):
        index = int(slot)
        fields = list(data.fields)
        fields[index] = child
        return Constr(data.tag, tuple(fields))
    if isinstance(data, List):
        index = int(slot[1:-1])
        items = list(data.items)
        items[index] = child
        return List(tuple(items))
    if isinstance(data, Map):
        index_text, part = slot.split("]")
        index = int(index_text[1:])
        pairs = list(data.pairs)
        key, value = pairs[index]
        if part == ".key":
            pairs[index] = (child, value)
        else:
            pairs[index] = (key, child)
        return Map(tuple(pairs))
    raise TypeError(slot)


def mutate(
    data: Data,
    *,
    max_depth: int = MUTATION_DEPTH,
    prefix: str = "root",
) -> Tuple[Tuple[str, Data], ...]:
    """Every bounded-depth mutation of ``data``, in walk order.

    A node at depth ``d`` (the root is 0) is mutated when ``d <= max_depth``.
    Children are visited only when ``d < max_depth``. Names are
    ``{path}:{kind}`` and the order is preorder: the node's own mutations,
    then each child in index order.
    """
    found: list[Tuple[str, Data]] = []

    def walk(node: Data, path: str, depth: int) -> Iterator[Tuple[str, Data]]:
        for kind, replacement in _local_mutations(node):
            yield f"{path}:{kind}", replacement
        if depth >= max_depth:
            return
        for slot, child in _child_slots(node):
            if slot.startswith("["):
                child_path = f"{path}{slot}"
            else:
                child_path = f"{path}.{slot}"
            for name, mutated_child in walk(child, child_path, depth + 1):
                yield name, _replace_child(node, slot, mutated_child)

    found.extend(walk(data, prefix, 0))
    return tuple(found)


def node_paths(data: Data, *, max_depth: int = MUTATION_DEPTH, prefix: str = "root") -> Tuple[str, ...]:
    """Paths of every node visited by :func:`mutate`, in the same order."""
    paths: list[str] = []

    def walk(node: Data, path: str, depth: int) -> None:
        paths.append(path)
        if depth >= max_depth:
            return
        for slot, child in _child_slots(node):
            if slot.startswith("["):
                child_path = f"{path}{slot}"
            else:
                child_path = f"{path}.{slot}"
            walk(child, child_path, depth + 1)

    walk(data, prefix, 0)
    return tuple(paths)


def named_context(name: str) -> Constr:
    """The accepting and rejecting contexts the manifest refers to by name."""
    if name not in NAMED_CONTEXTS:
        raise KeyError(name)
    return NAMED_CONTEXTS[name]()


def _output(pkh: bytes, lovelace: int) -> Constr:
    return tx_out(pkh, lovelace)


def _authority_input() -> Constr:
    return tx_in(AUTHORITY_TX, 0, b"a" * 28, 1)


def _hello(message: bytes, signer: bytes) -> Constr:
    return spending_context(
        signatories=(signer,),
        lower=0,
        datum=Constr(0, (b(hex_bytes(OWNER_HEX)),)),
        redeemer=b(message),
    )


def _gift(beneficiary: bytes, signer: bytes) -> Constr:
    return spending_context(
        signatories=(signer,),
        datum=Constr(0, (b(beneficiary),)),
        redeemer=i(0),
    )


def _multisig(signers: Sequence[bytes]) -> Constr:
    return spending_context(signatories=signers, redeemer=i(0))


def _mint(
    quantity: int,
    *,
    with_input: bool = True,
    extra_token: bool = False,
    authority: bytes = AUTHORITY_TX,
    token_name: bytes = b"nft",
) -> Constr:
    pairs = [(b(token_name), i(quantity))]
    if extra_token:
        pairs.append((b(b"extra"), i(0)))
    mint = Map(((b(POLICY), Map(tuple(pairs))),))
    inputs = (tx_in(authority, 0, b"a" * 28, 1),) if with_input else ()
    info = tx_info(
        inputs=inputs,
        mint=mint,
        validity=interval_closed_from(0),
        tx_id=VESTING_TX_ID,
    )
    return script_context(info, i(0), minting_script_info(POLICY))


def _cabol_multisig(present: int) -> Constr:
    """CABOL FC03 datum: a list of five 28-byte keys and a threshold of 2."""
    keys = (
        hex_bytes(SIGNER_A),
        hex_bytes(SIGNER_B),
        hex_bytes(SIGNER_C),
        b"d" * 28,
        b"e" * 28,
    )
    datum = Constr(0, (List(tuple(b(key) for key in keys)), i(2)))
    return spending_context(signatories=keys[:present], datum=datum)


def _vault_datum(beneficiary: bytes, custodian: bytes, deadline: int = 1000, minimum: int = 40) -> Constr:
    return Constr(0, (b(beneficiary), b(custodian), i(deadline), i(minimum)))


def _vault_claim(beneficiary: bytes, custodian: bytes, *, paid: int = 40, lower: int = 1000) -> Constr:
    return spending_context(
        signatories=(beneficiary,),
        lower=lower,
        datum=_vault_datum(beneficiary, custodian),
        redeemer=Constr(0, ()),
        outputs=(_output(beneficiary, paid),),
    )


def _vault_cancel(beneficiary: bytes, custodian: bytes) -> Constr:
    return spending_context(
        signatories=(custodian,),
        lower=0,
        datum=_vault_datum(beneficiary, custodian),
        redeemer=Constr(1, ()),
    )


def _literal_paid(signer: bytes, *, paid: int = 50, lower: int = 2000) -> Constr:
    """FC05 claim stem: the signer bytes are the literal name, paid to that address."""
    return spending_context(
        signatories=(signer,),
        lower=lower,
        outputs=(_output(signer, paid),),
        redeemer=i(0),
    )


def _htlc_datum(seller: bytes, buyer: bytes, digest: bytes, deadline: int = 1000) -> Constr:
    return Constr(0, (b(seller), b(buyer), b(digest), i(deadline)))


def _htlc_claim(seller: bytes, buyer: bytes, preimage: bytes, deadline: int = 1000) -> Constr:
    return spending_context(
        signatories=(buyer,),
        lower=0,
        datum=_htlc_datum(seller, buyer, sha256(preimage), deadline),
        redeemer=Constr(0, (b(preimage),)),
    )


def _htlc_refund(seller: bytes, buyer: bytes, preimage: bytes, *, lower: int, deadline: int = 1000) -> Constr:
    return spending_context(
        signatories=(seller,),
        lower=lower,
        datum=_htlc_datum(seller, buyer, sha256(preimage), deadline),
        redeemer=Constr(1, ()),
    )


def _bytes_redeemer(signer: bytes, preimage: bytes) -> Constr:
    """A program that hashes the redeemer bytes and checks one signatory."""
    return spending_context(signatories=(signer,), redeemer=b(preimage))


def with_script_info(ctx: Constr, script_info: Data) -> Constr:
    """Same TxInfo and redeemer, different ScriptInfo."""
    info, redeemer, _script = ctx.fields
    return script_context(info, redeemer, script_info)


def rewarding_context(
    *,
    pkh: bytes = PURPOSE_REWARD_HASH,
    signatories: Sequence[bytes] = (),
    redeemer: Optional[Data] = None,
) -> Constr:
    """Rewarding script context. The credential is PubKeyCredential of ``pkh``."""
    if redeemer is None:
        redeemer = i(0)
    return script_context(
        tx_info(signatories=signatories, tx_id=PURPOSE_TX_ID),
        redeemer,
        rewarding_script_info(pkh),
    )


def _reward_cabol() -> Constr:
    """Redeemer Constr 0 [raw stake-key hash] matches the pubkey credential."""
    return rewarding_context(
        signatories=(PURPOSE_REWARD_HASH,),
        redeemer=Constr(0, (b(PURPOSE_REWARD_HASH),)),
    )


def _reward_cabol_other() -> Constr:
    """Same redeemer and signers; the stake credential is a different key."""
    return rewarding_context(
        pkh=VESTING_OTHER,
        signatories=(PURPOSE_REWARD_HASH,),
        redeemer=Constr(0, (b(PURPOSE_REWARD_HASH),)),
    )


def _reward_adabasic() -> Constr:
    """Payload Constr 0 [PubKeyCredential]. The script pays that key."""
    credential = pubkey_credential(PURPOSE_REWARD_HASH)
    return rewarding_context(
        signatories=(PURPOSE_REWARD_HASH,),
        redeemer=Constr(0, (credential,)),
    )


def _reward_adabasic_other() -> Constr:
    """Same payload; the rewarding credential is a different key."""
    credential = pubkey_credential(PURPOSE_REWARD_HASH)
    return rewarding_context(
        pkh=VESTING_OTHER,
        signatories=(PURPOSE_REWARD_HASH,),
        redeemer=Constr(0, (credential,)),
    )


def _reward_signed() -> Constr:
    """The reward key is a signatory. Redeemer is unused."""
    return rewarding_context(signatories=(PURPOSE_REWARD_HASH,))


def _reward_spending(accepting: Constr) -> Constr:
    return with_script_info(accepting, spending_script_info(PURPOSE_TX_ID, 0))


# CABOL FC06 redeemer is Constr 0 [action bytes, preimage bytes]. The
# action is the unpadded word CLAIM or REFUND. Seller and buyer are
# 28-byte payment key hashes; the hashlock is sha256 of the preimage.
HTLC_CABOL_SELLER = b"s" * 28
HTLC_CABOL_BUYER = b"b" * 28


def _htlc_cabol(action: bytes, signer: bytes, preimage: bytes, *, lower: int) -> Constr:
    datum = Constr(
        0,
        (
            b(HTLC_CABOL_SELLER),
            b(HTLC_CABOL_BUYER),
            b(sha256(C32_PREIMAGE)),
            i(1000),
        ),
    )
    return spending_context(
        signatories=(signer,),
        lower=lower,
        datum=datum,
        redeemer=Constr(0, (b(action), b(preimage))),
    )


NAMED_CONTEXTS = {
    "vesting_claim": lambda: vesting_context(),
    # Lane 61r2: wider/narrower datum variants for the B1 survey rows.
    # The datum is user data; only the program's own declared shape
    # decides. A 3-field datum exercises the declared-width envelope;
    # a 1-field datum exercises subset reads.
    "vesting_claim_datum3": lambda: vesting_context(
        datum=Constr(
            0, (b(VESTING_BENEFICIARY), i(VESTING_DEADLINE), i(7))
        )
    ),
    "vesting_claim_datum1": lambda: vesting_context(
        datum=Constr(0, (b(VESTING_BENEFICIARY),))
    ),
    "vesting_unsigned": lambda: vesting_context(signatories=(VESTING_OTHER,)),
    "vesting_early": lambda: vesting_context(lower=999),
    "vesting_at_deadline": lambda: vesting_context(lower=VESTING_DEADLINE),
    "spending_empty": lambda: spending_context(),
    "fc00_byte": lambda: spending_context(datum=b(b"x"), redeemer=b(b"x")),
    "purpose_minting": lambda: purpose_context("minting"),
    "purpose_rewarding": lambda: purpose_context("rewarding"),
    "multisig_two": lambda: _multisig((hex_bytes(SIGNER_A), hex_bytes(SIGNER_B))),
    "multisig_one": lambda: _multisig((hex_bytes(SIGNER_A),)),
    "multisig_all": lambda: _multisig(
        (hex_bytes(SIGNER_A), hex_bytes(SIGNER_B), hex_bytes(SIGNER_C))
    ),
    "hello_ok": lambda: _hello(HELLO, hex_bytes(OWNER_HEX)),
    "hello_padded": lambda: _hello(HELLO_PADDED, hex_bytes(OWNER_HEX)),
    "hello_bad_message": lambda: _hello(b"Goodbye", hex_bytes(OWNER_HEX)),
    "hello_unsigned": lambda: _hello(HELLO, VESTING_OTHER),
    "hello_datum_owner": lambda: spending_context(
        signatories=(hex_bytes(OWNER_HEX),),
        datum=Constr(0, (b(hex_bytes(OWNER_HEX)),)),
        redeemer=b(HELLO),
    ),
    "hello_constr": lambda: spending_context(
        signatories=(hex_bytes(OWNER_HEX),),
        datum=Constr(0, (b(hex_bytes(OWNER_HEX)),)),
        redeemer=Constr(0, (b(HELLO),)),
    ),
    "hello_padded_constr": lambda: spending_context(
        signatories=(hex_bytes(OWNER_HEX),),
        datum=Constr(0, (b(hex_bytes(OWNER_HEX)),)),
        redeemer=Constr(0, (b(HELLO_PADDED),)),
    ),
    "refund_custodian": lambda: spending_context(
        signatories=(hex_bytes(CUSTODIAN_HEX),)
    ),
    "refund_other": lambda: spending_context(signatories=(VESTING_OTHER,)),
    "refund_padded_seller": lambda: spending_context(
        signatories=(padded_key("seller"),), lower=1000
    ),
    "refund_padded_early": lambda: spending_context(
        signatories=(padded_key("seller"),), lower=999
    ),
    "gift_locked": lambda: _gift(VESTING_BENEFICIARY, VESTING_BENEFICIARY),
    "gift_unsigned": lambda: _gift(VESTING_BENEFICIARY, VESTING_OTHER),
    "gift_family": lambda: _gift(family_credential("ben"), family_credential("ben")),
    "gift_literal": lambda: _gift(b"ben", b"ben"),
    "mint_one": lambda: _mint(1),
    "mint_no_input": lambda: _mint(1, with_input=False),
    "mint_zero": lambda: _mint(0),
    "mint_two": lambda: _mint(2),
    "mint_cabol_auth": lambda: _mint(1, authority=CABOL_MINT_AUTH),
    "cabol_multisig": lambda: _cabol_multisig(2),
    "cabol_multisig_one": lambda: _cabol_multisig(1),
    "vault_family_claim": lambda: _vault_claim(family_credential("ben"), family_credential("cust")),
    "vault_family_cancel": lambda: _vault_cancel(family_credential("ben"), family_credential("cust")),
    "vault_family_underpaid": lambda: _vault_claim(
        family_credential("ben"), family_credential("cust"), paid=39
    ),
    "vault_family_early": lambda: _vault_claim(
        family_credential("ben"), family_credential("cust"), lower=999
    ),
    "vault_family_wrong_signer": lambda: spending_context(
        signatories=(family_credential("cust"),),
        lower=1000,
        datum=_vault_datum(family_credential("ben"), family_credential("cust")),
        redeemer=Constr(0, ()),
        outputs=(_output(family_credential("ben"), 40),),
    ),
    "vault_literal_claim": lambda: _literal_paid(b"ben"),
    "vault_literal_underpaid": lambda: _literal_paid(b"ben", paid=5),
    "vault_literal_unsigned": lambda: _literal_paid(b"cust"),
    "vault_padded_claim": lambda: _literal_paid(padded_key("ben")),
    "vault_padded_cancel": lambda: spending_context(signatories=(padded_key("cust"),)),
    "vault_literal_cancel": lambda: spending_context(signatories=(b"cust",)),
    # FAM-2 frozen keys for the PasCard FC05 stems, which declare the frozen
    # family credentials (const cust / ben). The Karda/CardaLog literal
    # stems keep the teaching-atom contexts above.
    "vault_frozen_claim": lambda: _literal_paid(family_credential("ben")),
    "vault_frozen_cancel": lambda: spending_context(
        signatories=(family_credential("cust"),)
    ),
    "htlc_family_claim": lambda: _htlc_claim(
        family_credential("seller"), family_credential("buyer"), C32_PREIMAGE
    ),
    "htlc_family_refund": lambda: _htlc_refund(
        family_credential("seller"),
        family_credential("buyer"),
        C32_PREIMAGE,
        lower=1001,
    ),
    "htlc_family_refund_at": lambda: _htlc_refund(
        family_credential("seller"),
        family_credential("buyer"),
        C32_PREIMAGE,
        lower=1000,
    ),
    "htlc_family_bad_preimage": lambda: spending_context(
        signatories=(family_credential("buyer"),),
        datum=_htlc_datum(
            family_credential("seller"),
            family_credential("buyer"),
            sha256(C32_PREIMAGE),
        ),
        redeemer=Constr(0, (b(b"guess"),)),
    ),
    "htlc_bytes_open_sesame": lambda: _bytes_redeemer(b"buyer", OPEN_SESAME),
    "htlc_bytes_open_sesame_a1": lambda: _bytes_redeemer(hex_bytes(SIGNER_A), OPEN_SESAME),
    "htlc_bytes_wrong": lambda: _bytes_redeemer(b"buyer", b"guess"),
    "refund_seller_2000": lambda: spending_context(
        signatories=(b"seller",),
        lower=2000,
        datum=Constr(0, (b(b"seller"), i(1000))),
    ),
    "htlc_cabol_claim": lambda: _htlc_cabol(
        b"CLAIM", HTLC_CABOL_BUYER, C32_PREIMAGE, lower=0
    ),
    "htlc_cabol_refund": lambda: _htlc_cabol(
        b"REFUND", HTLC_CABOL_SELLER, C32_PREIMAGE, lower=2000
    ),
    "htlc_cabol_bad": lambda: _htlc_cabol(
        b"CLAIM", HTLC_CABOL_BUYER, b"guess", lower=0
    ),
    "htlc_cabol_unsigned": lambda: _htlc_cabol(
        b"CLAIM", HTLC_CABOL_SELLER, C32_PREIMAGE, lower=0
    ),
    "htlc_cabol_refund_at": lambda: _htlc_cabol(
        b"REFUND", HTLC_CABOL_SELLER, C32_PREIMAGE, lower=1000
    ),
    "refund_seller_early": lambda: spending_context(
        signatories=(b"seller",),
        lower=999,
        datum=Constr(0, (b(b"seller"), i(1000))),
    ),
    # REWARDING accept checks. The hash is PURPOSE_REWARD_HASH (28 bytes of 'r').
    "reward_cabol": _reward_cabol,
    "reward_cabol_other": _reward_cabol_other,
    "reward_cabol_spending": lambda: _reward_spending(_reward_cabol()),
    "reward_pascard": lambda: rewarding_context(),
    "reward_pascard_other": lambda: rewarding_context(pkh=VESTING_OTHER),
    "reward_pascard_spending": lambda: _reward_spending(rewarding_context()),
    "reward_adabasic": _reward_adabasic,
    "reward_adabasic_other": _reward_adabasic_other,
    "reward_adabasic_spending": lambda: _reward_spending(_reward_adabasic()),
    "reward_signed": _reward_signed,
    "reward_unsigned": lambda: rewarding_context(),
    "reward_signed_spending": lambda: _reward_spending(_reward_signed()),
}
