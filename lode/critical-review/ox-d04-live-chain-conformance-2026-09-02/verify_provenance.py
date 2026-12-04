#!/usr/bin/env python3
"""Deterministically verify the captured OX-D04 authority bundle.

This script does not replace Mithril certificate verification.  The README
gives the exact official-client command for that network operation.  It proves
that the transported raw CBOR hashes to every certified transaction id and
that the checked-in derivation inputs and outputs have not changed.
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any


DOSSIER = Path(__file__).resolve().parent
EVIDENCE = DOSSIER / "evidence"
ROOT = DOSSIER.parents[2]
CONTEXTS = ROOT / "test/kernel/fixtures/ox-d04-live-chain"

RAW_TRANSACTIONS = {
    "020dc2e7902bd9ef4e0d3bfa1d84062715d7888957a2f1aea920ceb4eb7681f6": (
        1103,
        "905b41b784ec04827ae57537afb8cb17bbed5da14cc9ee963ae612d9b8ff38ba",
    ),
    "0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e": (
        1751,
        "dff1d057d1de1d548e9ac5f36de23bd8fe3ff3c0ff30519c805bb11da20af3a5",
    ),
    "45b2db056e3ab3c2b97ac504f342c9e783fae1701f05bfe6259efb9e04d39b7d": (
        4953,
        "bd0d81de126dd331deea1ca948d75275d835f2cf10f23d304cc3b956cb2ed385",
    ),
    "52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0": (
        11154,
        "897700b5e081986c15d50cbc60d73b3364af1b1586fce1ed328946439f46c3df",
    ),
    "a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a": (
        7742,
        "2c03fdedb4ecd14d60d3c8c461de347663fb50221103a82ab695795fd158d052",
    ),
    "c930219ac8124cfffefe07eb577f6895d962a5ce03759ccc77ef86d20e417eae": (
        2084,
        "7326476e381d1624d7356a55a9dc33fd081a4863d6ae6da1569de6470c9e9827",
    ),
    "ca50ae63a4e887487d73955b785a031838b5920282a0011993df5bc31d489a00": (
        10436,
        "b690e5e5ef579c717cc554420c7d587558c8a10561c63c84edac837a4f2ea5a0",
    ),
    "d9b26b73fb3e4b82d300024ee76db14b6a8811b70bc1c2b1b5fde7c0758639e5": (
        7789,
        "6322da528353115332d675db5ada064ede8d66dac8705decec6da9b0aa62e284",
    ),
    "e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6": (
        1695,
        "04be607a5335748380816b1ad3a35c83c4180d06c63a0d723cfda514e0ee3074",
    ),
}

SIGNED_INCLUSIONS = {
    "52248549703460f1c2538d1ecdb9dbba0749f98983576bcc956f348c246ac4f0": (
        "e2758fa45cf181671a24a540ca57ebb0466f6f773991e03bd09ac36270effce3",
        4308112,
        112271908,
    ),
    "ca50ae63a4e887487d73955b785a031838b5920282a0011993df5bc31d489a00": (
        "c0fd211bff9de215907988c8611d91c57f81a757d0edb9df947bd23a857ff369",
        4362763,
        113784834,
    ),
    "c930219ac8124cfffefe07eb577f6895d962a5ce03759ccc77ef86d20e417eae": (
        "329332f23af0136a545ac679ea7a7ae4346ac4266ba8df42ab99a366892dc611",
        4364226,
        113825841,
    ),
    "45b2db056e3ab3c2b97ac504f342c9e783fae1701f05bfe6259efb9e04d39b7d": (
        "10e43151965ee2550aad588ff5a70e23f279db060ae3f2d47c5ca29d5fc34a99",
        4372151,
        114036837,
    ),
    "d9b26b73fb3e4b82d300024ee76db14b6a8811b70bc1c2b1b5fde7c0758639e5": (
        "9068e4055158892f45953ad643e7bafabb497622b04a7673d0cae8c6ca935a5a",
        5125591,
        132584165,
    ),
    "020dc2e7902bd9ef4e0d3bfa1d84062715d7888957a2f1aea920ceb4eb7681f6": (
        "af9fd5d4ab233d96994a978a316bad0094a3ff2e9f7fe3216ec2371347986b97",
        5125780,
        132588275,
    ),
    "a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a": (
        "dda22727f1434509a08a258329b3cfb9a2c40c9b876582e143d25565ee0840b0",
        5125782,
        132588417,
    ),
    "0f4b2614c3093a6d0bd3c7b1e1fbffc67e6d1d0bdbaa3cc35b41791b0f0f2c5e": (
        "a4c6500f717c05e019098d56849efdb0944c2414c75fcc9513f5a5a7f3f79920",
        5125831,
        132589387,
    ),
    "e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6": (
        "6139c229cb8618715de75ebfb72518e54520ad82b4eff665907d49b2d75addf5",
        5125842,
        132589745,
    ),
}

CONTEXT_FIXTURES = {
    "a4d04d-spending-0.cborhex": (
        2729,
        "ae5761f6bb12bfe63bb8256a28ebb31548c618bf2aa928984d3fc6ae7daa7a20",
    ),
    "e9b92d-minting-0.cborhex": (
        3044,
        "5d0547c412a7292fce62587423686d7739274bb3eb61cd3fc9ece215ff3beebd",
    ),
    "e9b92d-minting-1.cborhex": (
        3044,
        "f03201dfcecde1a0901a78c58e32ebadd86282d7a58e7aa75640fa00e937cc00",
    ),
    "e9b92d-rewarding-0.cborhex": (
        3474,
        "e4c82dd722303898d1afc2b2cf53e7b9404e575a58c4b5af04e31e14f56f60ce",
    ),
    "e9b92d-spending-1.cborhex": (
        3130,
        "abf2e9b1d1a9d6786d8bc04cfd2baf344f98d8bf16ee067c23fedbca93671448",
    ),
}

OFFICIAL_BLOCKS = {
    "a4d04d-block.cborhex": (
        "dda22727f1434509a08a258329b3cfb9a2c40c9b876582e143d25565ee0840b0",
        5125782,
        132588417,
        "a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a",
        0,
    ),
    "e9b92d-block.cborhex": (
        "6139c229cb8618715de75ebfb72518e54520ad82b4eff665907d49b2d75addf5",
        5125842,
        132589745,
        "e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6",
        8,
    ),
}


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def require(condition: bool, message: str) -> None:
    """Fail qualification explicitly, including under ``python -O``."""
    if not condition:
        raise ValueError(f"OX-D04 provenance mismatch: {message}")


def cbor_head(data: bytes, offset: int) -> tuple[int, int | None, int]:
    if offset >= len(data):
        raise ValueError("truncated CBOR header")
    initial = data[offset]
    major, additional = initial >> 5, initial & 31
    offset += 1
    if additional < 24:
        return major, additional, offset
    width = {24: 1, 25: 2, 26: 4, 27: 8}.get(additional)
    if width is None:
        return major, None, offset
    end = offset + width
    if end > len(data):
        raise ValueError("truncated CBOR argument")
    return major, int.from_bytes(data[offset:end], "big"), end


def skip_cbor_item(data: bytes, offset: int) -> int:
    major, argument, cursor = cbor_head(data, offset)
    if major in (0, 1, 7):
        return cursor
    if major in (2, 3):
        if argument is None:
            while cursor < len(data) and data[cursor] != 255:
                cursor = skip_cbor_item(data, cursor)
            if cursor == len(data):
                raise ValueError("unterminated indefinite string")
            return cursor + 1
        end = cursor + argument
        if end > len(data):
            raise ValueError("truncated CBOR string")
        return end
    if major == 4:
        if argument is None:
            while cursor < len(data) and data[cursor] != 255:
                cursor = skip_cbor_item(data, cursor)
            if cursor == len(data):
                raise ValueError("unterminated indefinite array")
            return cursor + 1
        for _ in range(argument):
            cursor = skip_cbor_item(data, cursor)
        return cursor
    if major == 5:
        if argument is None:
            while cursor < len(data) and data[cursor] != 255:
                cursor = skip_cbor_item(data, skip_cbor_item(data, cursor))
            if cursor == len(data):
                raise ValueError("unterminated indefinite map")
            return cursor + 1
        for _ in range(argument):
            cursor = skip_cbor_item(data, skip_cbor_item(data, cursor))
        return cursor
    if major == 6:
        return skip_cbor_item(data, cursor)
    raise ValueError(f"unsupported CBOR major type {major} at {offset}")


def transaction_body(raw_transaction: bytes) -> bytes:
    major, length, body_start = cbor_head(raw_transaction, 0)
    if major != 4 or length not in (3, 4):
        raise ValueError("transaction must be a three- or four-field CBOR array")
    return raw_transaction[body_start : skip_cbor_item(raw_transaction, body_start)]


def array_items(data: bytes, offset: int) -> list[tuple[int, int]]:
    major, length, cursor = cbor_head(data, offset)
    if major != 4:
        raise ValueError(f"expected CBOR array at {offset}")
    items: list[tuple[int, int]] = []
    if length is None:
        while cursor < len(data) and data[cursor] != 255:
            end = skip_cbor_item(data, cursor)
            items.append((cursor, end))
            cursor = end
        if cursor == len(data):
            raise ValueError("unterminated indefinite array")
        return items
    for _ in range(length):
        end = skip_cbor_item(data, cursor)
        items.append((cursor, end))
        cursor = end
    return items


def uint_item(data: bytes, item: tuple[int, int]) -> int:
    start, end = item
    major, value, cursor = cbor_head(data, start)
    if major != 0 or value is None or cursor != end:
        raise ValueError(f"expected unsigned integer at {start}")
    return value


def bytes_item(data: bytes, item: tuple[int, int]) -> bytes:
    start, end = item
    major, length, cursor = cbor_head(data, start)
    if major != 2 or length is None or cursor + length != end:
        raise ValueError(f"expected definite byte string at {start}")
    return data[cursor:end]


def indexed_auxiliary_data(data: bytes, item: tuple[int, int]) -> dict[int, bytes]:
    start, _end = item
    major, length, cursor = cbor_head(data, start)
    if major != 5 or length is None:
        raise ValueError("block auxiliary data must be a definite map")
    values: dict[int, bytes] = {}
    for _ in range(length):
        key_end = skip_cbor_item(data, cursor)
        key = uint_item(data, (cursor, key_end))
        value_end = skip_cbor_item(data, key_end)
        values[key] = data[key_end:value_end]
        cursor = value_end
    return values


def verify_official_block(
    path: Path,
    expected_block_hash: str,
    expected_block_number: int,
    expected_slot: int,
    expected_transaction_id: str,
    expected_transaction_index: int,
    transported: dict[str, bytes],
) -> None:
    encoded = bytes.fromhex(path.read_text())
    outer = array_items(encoded, 0)
    require(len(outer) == 2, f"{path.name}: hard-fork wrapper must have two fields")
    require(
        uint_item(encoded, outer[0]) == 7,
        f"{path.name}: hard-fork era tag is not Conway (7)",
    )
    block = array_items(encoded, outer[1][0])
    require(len(block) == 5, f"{path.name}: Conway block must have five fields")
    require(
        outer[1][1] == len(encoded),
        f"{path.name}: trailing bytes after Conway block",
    )

    header_bytes = encoded[block[0][0] : block[0][1]]
    require(
        hashlib.blake2b(header_bytes, digest_size=32).hexdigest()
        == expected_block_hash,
        f"{path.name}: block-header hash",
    )
    header = array_items(encoded, block[0][0])
    require(len(header) >= 1, f"{path.name}: empty block header")
    header_body = array_items(encoded, header[0][0])
    require(len(header_body) >= 8, f"{path.name}: truncated block-header body")
    require(
        uint_item(encoded, header_body[0]) == expected_block_number,
        f"{path.name}: block number",
    )
    require(
        uint_item(encoded, header_body[1]) == expected_slot,
        f"{path.name}: slot",
    )

    # Official Alonzo/Conway segregated-witness block-body hash: hash each of
    # the four encoded groups, concatenate those hashes, then hash once more.
    expected_body_hash = bytes_item(encoded, header_body[7])
    body_parts = [encoded[start:end] for start, end in block[1:]]
    body_part_hashes = b"".join(
        hashlib.blake2b(part, digest_size=32).digest() for part in body_parts
    )
    require(
        hashlib.blake2b(body_part_hashes, digest_size=32).digest()
        == expected_body_hash,
        f"{path.name}: segregated-witness block-body commitment",
    )

    bodies = array_items(encoded, block[1][0])
    witnesses = array_items(encoded, block[2][0])
    require(
        len(bodies) == len(witnesses),
        f"{path.name}: transaction body/witness cardinality",
    )
    index = expected_transaction_index
    require(
        0 <= index < len(bodies),
        f"{path.name}: target transaction index {index} is absent",
    )
    body_start, body_end = bodies[index]
    require(
        hashlib.blake2b(
            encoded[body_start:body_end], digest_size=32
        ).hexdigest()
        == expected_transaction_id,
        f"{path.name}: target transaction-body identity",
    )

    invalid = {uint_item(encoded, item) for item in array_items(encoded, block[4][0])}
    auxiliary = indexed_auxiliary_data(encoded, block[3])
    witness_start, witness_end = witnesses[index]
    reconstructed = b"".join(
        (
            bytes([0x84]),
            encoded[body_start:body_end],
            encoded[witness_start:witness_end],
            bytes([0xF4 if index in invalid else 0xF5]),
            auxiliary.get(index, bytes([0xF6])),
        )
    )
    require(
        expected_transaction_id in transported,
        f"{path.name}: target transaction is absent from transport",
    )
    require(
        reconstructed == transported[expected_transaction_id],
        f"{path.name}: reconstructed target transaction bytes",
    )


def load_certification() -> dict[str, tuple[str, int, int]]:
    records = [json.loads(line) for line in (EVIDENCE / "mithril-certify-v2.jsonl").read_text().splitlines()]
    results = [record for record in records if "certified_transactions" in record]
    if len(results) != 1 or results[0]["non_certified_transactions"] != []:
        raise ValueError("captured Mithril result is incomplete")
    certified = results[0]["certified_transactions"]
    if not isinstance(certified, list) or len(certified) != 9:
        raise ValueError("captured Mithril result must contain exactly nine rows")
    hashes = [record["transaction_hash"] for record in certified]
    if len(set(hashes)) != 9:
        raise ValueError(
            "captured Mithril result must contain nine unique transaction hashes"
        )
    return {
        record["transaction_hash"]: (
            record["block_hash"],
            record["block_number"],
            record["slot_number"],
        )
        for record in certified
    }


def preprod_posix_time(slot: int) -> int:
    relative = slot * 20 if slot < 86400 else (86400 * 20) + (slot - 86400)
    return 1654041600 + relative


def verify() -> None:
    rows: list[dict[str, Any]] = json.loads(
        (EVIDENCE / "raw-transactions.koios-transport.json").read_text()
    )
    require(
        len(rows) == len(RAW_TRANSACTIONS),
        "transport must contain exactly nine transaction rows",
    )
    transported = {row["tx_hash"]: bytes.fromhex(row["cbor"]) for row in rows}
    require(
        len(transported) == len(rows),
        "transport contains duplicate transaction hashes",
    )
    require(
        set(transported) == set(RAW_TRANSACTIONS),
        "transport transaction-id set",
    )
    for transaction_id, (expected_length, expected_sha256) in RAW_TRANSACTIONS.items():
        raw = transported[transaction_id]
        require(
            (len(raw), sha256(raw)) == (expected_length, expected_sha256),
            f"{transaction_id}: full transported transaction bytes",
        )
        require(
            hashlib.blake2b(transaction_body(raw), digest_size=32).hexdigest()
            == transaction_id,
            f"{transaction_id}: transaction-body identity",
        )

    for name, block in OFFICIAL_BLOCKS.items():
        verify_official_block(EVIDENCE / name, *block, transported)

    require(
        load_certification() == SIGNED_INCLUSIONS,
        "Mithril signed-inclusion set",
    )
    require(
        preprod_posix_time(
            SIGNED_INCLUSIONS[
                "a4d04df82d7ee75090a670d5972a5f2e39471a502f709f4469d4c21afeb6c83a"
            ][2]
        )
        == 1788271617,
        "a4d04d inclusion slot/time conversion",
    )
    require(
        preprod_posix_time(
            SIGNED_INCLUSIONS[
                "e9b92de3376f0d75cd1ababc2be8b729f7c571ff44d246d5db4d6788663748f6"
            ][2]
        )
        == 1788272945,
        "e9b92d inclusion slot/time conversion",
    )

    byron = json.loads((EVIDENCE / "byron-genesis.json").read_text())
    shelley = json.loads((EVIDENCE / "shelley-genesis.json").read_text())
    require(byron["startTime"] == 1654041600, "Byron genesis startTime")
    require(
        byron["blockVersionData"]["slotDuration"] == "20000",
        "Byron genesis slotDuration",
    )
    require(
        shelley["systemStart"] == "2022-06-01T00:00:00Z",
        "Shelley genesis systemStart",
    )
    require(shelley["epochLength"] == 432000, "Shelley genesis epochLength")
    require(shelley["slotLength"] == 1, "Shelley genesis slotLength")

    tip = json.loads((EVIDENCE / "protocol-parameters-tip.json").read_text())
    require(
        (tip["epoch"], tip["slot"], tip["slotInEpoch"])
        == (310, 132584502, 306102),
        "protocol-parameter query tip",
    )
    require(
        86400 + ((tip["epoch"] - 4) * 432000) + tip["slotInEpoch"]
        == tip["slot"],
        "hybrid Byron/Shelley epoch trace",
    )

    parameters = json.loads((EVIDENCE / "protocol-parameters.json").read_text())
    require(
        parameters["protocolVersion"] == {"major": 11, "minor": 0},
        "protocol version",
    )
    require(
        {name: len(model) for name, model in parameters["costModels"].items()}
        == {"PlutusV1": 332, "PlutusV2": 332, "PlutusV3": 350},
        "cost-model names and lengths",
    )

    for name, (expected_length, expected_sha256) in CONTEXT_FIXTURES.items():
        context = bytes.fromhex((CONTEXTS / name).read_text().strip())
        require(
            (len(context), sha256(context)) == (expected_length, expected_sha256),
            f"{name}: official-ledger context bytes",
        )


if __name__ == "__main__":
    verify()
    print(
        "OX-D04 provenance: 9 certified transaction bodies, 2 official full "
        "transactions, and 5 derived V3 contexts OK"
    )
