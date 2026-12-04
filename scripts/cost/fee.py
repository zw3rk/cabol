"""One fee score from on-chain size, CPU and memory.

The score uses the pinned protocol parameters:

    lovelace = size_bytes * txFeePerByte
             + memory * priceMemory
             + cpu * priceSteps

``size_bytes`` is the double-CBOR witness size. A Plutus script travels in
a transaction witness as the flat encoding wrapped twice in a CBOR
bytestring (CIP-57 ``compiledCode``, the same wrap as
``src/common/cip57.ml``). ``txFeePerByte`` prices those bytes.

``fee_ref_script_lovelace`` is the same sum with
``minFeeRefScriptCostPerByte`` in place of ``txFeePerByte``.

Prices are read as decimals from the parameter file, so the score is an
exact decimal and two runs print the same digits. The formula is the one
in ruling 2; it does not add ``txFeeFixed`` and it does not round.
"""

from __future__ import annotations

import hashlib
import json
from decimal import Decimal
from pathlib import Path
from typing import Mapping, Optional, Union


SIZE_BASIS = "double_cbor_witness"
SIZE_BASIS_WHY = (
    "double CBOR wrap of the flat encoding, the bytes of the script "
    "in a transaction witness (CIP-57 compiledCode)"
)

Number = Union[int, str, Decimal]


def repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


def default_parameters_path() -> Path:
    return (
        repo_root()
        / "lode"
        / "critical-review"
        / "ox-d04-live-chain-conformance-2026-09-02"
        / "evidence"
        / "protocol-parameters.json"
    )


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def cbor_bytes_header(length: int) -> bytes:
    """CBOR major-type-2 header. Same cases as ``Cip57.cbor_bs_header``."""
    if length < 0:
        raise ValueError("negative CBOR length")
    if length < 24:
        return bytes([0x40 | length])
    if length < 256:
        return bytes([0x58, length])
    if length < 65536:
        return bytes([0x59, (length >> 8) & 0xFF, length & 0xFF])
    if length < 2**32:
        return bytes(
            [
                0x5A,
                (length >> 24) & 0xFF,
                (length >> 16) & 0xFF,
                (length >> 8) & 0xFF,
                length & 0xFF,
            ]
        )
    raise ValueError("CBOR bytestring longer than 32 bits")


def double_cbor_wrap(flat: bytes) -> bytes:
    """Wrap ``flat`` twice as a CBOR bytestring."""
    inner = cbor_bytes_header(len(flat)) + flat
    return cbor_bytes_header(len(inner)) + inner


def witness_size(flat: bytes) -> int:
    return len(double_cbor_wrap(flat))


def _decimal(value: object) -> Decimal:
    if isinstance(value, Decimal):
        return value
    if isinstance(value, bool) or not isinstance(value, (int, str)):
        raise TypeError(f"not a protocol number: {value!r}")
    return Decimal(value)


def load_parameters(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    raw = json.loads(text, parse_float=Decimal)
    prices = raw["executionUnitPrices"]
    parameters = {
        "path": str(path.resolve()),
        "sha256": sha256_bytes(text.encode("utf-8")),
        "priceMemory": _decimal(prices["priceMemory"]),
        "priceSteps": _decimal(prices["priceSteps"]),
        "txFeePerByte": _decimal(raw["txFeePerByte"]),
        "minFeeRefScriptCostPerByte": _decimal(raw["minFeeRefScriptCostPerByte"]),
    }
    return parameters


def decimal_text(value: Decimal) -> str:
    """Plain decimal digits, no exponent, no trailing zeros."""
    text = format(value, "f")
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    if text in ("", "-0"):
        return "0"
    return text


def fee_lovelace(
    *,
    size_bytes: int,
    memory: int,
    cpu: int,
    per_byte: Number,
    price_memory: Number,
    price_steps: Number,
) -> str:
    """The ruling-2 sum, as a decimal string."""
    total = (
        Decimal(size_bytes) * _decimal(per_byte)
        + Decimal(memory) * _decimal(price_memory)
        + Decimal(cpu) * _decimal(price_steps)
    )
    return decimal_text(total)


def score_row(
    *,
    size_bytes: Optional[int],
    memory: Optional[int],
    cpu: Optional[int],
    parameters: Mapping[str, object],
) -> dict:
    """Both scores, or nulls when a raw metric is missing."""
    base = {
        "size_basis": SIZE_BASIS,
        "size_basis_why": SIZE_BASIS_WHY,
        "parameters_path": parameters["path"],
        "parameters_sha256": parameters["sha256"],
        "price_memory": decimal_text(_decimal(parameters["priceMemory"])),
        "price_steps": decimal_text(_decimal(parameters["priceSteps"])),
        "tx_fee_per_byte": decimal_text(_decimal(parameters["txFeePerByte"])),
        "min_fee_ref_script_cost_per_byte": decimal_text(
            _decimal(parameters["minFeeRefScriptCostPerByte"])
        ),
    }
    if size_bytes is None or memory is None or cpu is None:
        base["fee_lovelace"] = None
        base["fee_ref_script_lovelace"] = None
        return base
    base["fee_lovelace"] = fee_lovelace(
        size_bytes=size_bytes,
        memory=memory,
        cpu=cpu,
        per_byte=parameters["txFeePerByte"],  # type: ignore[arg-type]
        price_memory=parameters["priceMemory"],  # type: ignore[arg-type]
        price_steps=parameters["priceSteps"],  # type: ignore[arg-type]
    )
    base["fee_ref_script_lovelace"] = fee_lovelace(
        size_bytes=size_bytes,
        memory=memory,
        cpu=cpu,
        per_byte=parameters["minFeeRefScriptCostPerByte"],  # type: ignore[arg-type]
        price_memory=parameters["priceMemory"],  # type: ignore[arg-type]
        price_steps=parameters["priceSteps"],  # type: ignore[arg-type]
    )
    return base
