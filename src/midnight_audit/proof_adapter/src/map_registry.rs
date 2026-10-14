//! Code-owned enrollment for the exact C1 Bytes32/Uint64 map boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; the SDK private-file envelope and
//! code-owned artifact registry are agreed. Exactly two rows are enrolled:
//! `MAP-READ-JS` / `insert_and_read` and `MAP-READ-JS` / `read_balance`, whose
//! 8 artifact digests each are the actual SDK-observed C1 bytes from the
//! controller certificate (`build/controller-map-enrollment-evidence.json`,
//! git-ignored local copy of the canonical bundle evidence; source.cabol exact
//! copy, ABI/exec/layout and native/text/prover/verifier digests, SDK
//! check+prove+verify observed for the read row in
//! `build/controller-read-sdk-proof-evidence.json`).
//! Requests cannot self-enroll arbitrary circuits: digests live here in code,
//! never in the request. No hashes are invented; both rows carry the genuine
//! C1 generated keys and the actual SDK certificate digests.
//!
//! Per the approved contract each enrollment row carries MORE than the four key
//! binary hashes: the code-owned source/ABI/exec/layout identity digests join
//! the native/text/prover/verifier digests, plus the enrolled op shape, the
//! return type and the key/value widths. `assert_enrollment_row_complete`
//! enforces that width; only rows with genuine C1 generated keys and observed
//! SDK proof evidence are enrolled (`insert_and_read` and `read_balance`).

use crate::AppError;
use crate::map_request::{MAP_KEY_WIDTH_BYTES, MAP_VALUE_WIDTH_BYTES};

/// One authoritative ledger cell row: the exact cell order, compact name and
/// descriptor the enrolled circuit was generated against. The adapter requires
/// the request's complete ordered layout to equal these rows exactly; caller
/// proof-index trust flags never substitute for this code-owned order.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct LedgerCellRow {
    pub cell: u64,
    pub compact_name: &'static str,
    pub descriptor: &'static str,
}

/// One enrolled map boundary: the exact nominal triple plus the certified
/// artifact digests that tie it to the circuit that actually constrains it.
///
/// Digest fields are lowercase hex SHA-256. The first four (`source`, `abi`,
/// `exec`, `ledger_layout`) pin the code-owned contract identity; the next
/// four pin the native circuit binaries. `enrolled_ops` names the exact op
/// shape (`read4` for `read_balance`, `insert5-read4` for `insert_and_read`);
/// `return_type` is the enrolled circuit return (`Uint<64>`). `ledger_cells`
/// is the authoritative full ledger order the request layout must equal.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MapEnrollment {
    pub profile: &'static str,
    pub contract: &'static str,
    pub circuit: &'static str,
    pub key_location: &'static str,
    pub ledger_cells: &'static [LedgerCellRow],
    pub source_sha256: &'static str,
    pub abi_sha256: &'static str,
    pub exec_sha256: &'static str,
    pub ledger_layout_sha256: &'static str,
    pub bzkir_sha256: &'static str,
    pub prover_key_sha256: &'static str,
    pub verifier_key_sha256: &'static str,
    pub zkir_text_sha256: &'static str,
    pub enrolled_ops: &'static str,
    pub return_type: &'static str,
    pub key_width_bytes: usize,
    pub value_width_bytes: usize,
}

/// Authoritative ledger order for the enrolled rows: the full one-ledger-cell
/// layout `balances` at cell 0, descriptor `d2`. Both C1 circuits share this
/// contract layout. The adapter requires the request's complete ordered layout
/// to equal these rows exactly.
pub const INSERT_AND_READ_LEDGER_CELLS: &[LedgerCellRow] = &[LedgerCellRow {
    cell: 0,
    compact_name: "balances",
    descriptor: "d2",
}];

/// Same authoritative order for the `read_balance` row (shared C1 contract
/// layout: cell 0 `balances` `d2`).
pub const READ_BALANCE_LEDGER_CELLS: &[LedgerCellRow] = &[LedgerCellRow {
    cell: 0,
    compact_name: "balances",
    descriptor: "d2",
}];

/// The first enrolled map boundary: `MAP-READ-JS` / `insert_and_read` under
/// profile `c1-bytes32-uint64-v1`. All 8 digests are the actual
/// SDK-observed C1 bundle bytes (controller certificate, git-ignored local
/// copy at `build/controller-map-enrollment-evidence.json`):
/// source/ABI/exec/layout identity plus native/text/prover/verifier.
/// `key_location` is `insert_and_read` per the genuine SDK capture metadata;
/// the certificate itself carries no `key_location` field (reported in the
/// lane result note; the SDK key id is the authority here). Op shape
/// `insert5-read4` (5 insert ops + 4 read ops), return `Uint<64>`, widths
/// 32/8. This row is unchanged by the `read_balance` enrollment below.
pub const INSERT_AND_READ_ENROLLMENT: MapEnrollment = MapEnrollment {
    profile: "c1-bytes32-uint64-v1",
    contract: "MAP-READ-JS",
    circuit: "insert_and_read",
    key_location: "insert_and_read",
    ledger_cells: INSERT_AND_READ_LEDGER_CELLS,
    source_sha256: "7f42f474d5d53e793920b858209e6eb09fee1c4d80bf43be065aaeebafd4fe65",
    abi_sha256: "804d82ddc1768fe5dbd1c42751ecb085f904352f2cc54282c6b022be2d9db80c",
    exec_sha256: "130c547497e4e93327e4ec785b12e969e3fb79a9bdb1d9ab80f77f6e901a387c",
    ledger_layout_sha256: "4d3cfeb99068b04b1c87440ba9bdd7bcbd93398fd5b719bdd5e5cb1f912e52ae",
    bzkir_sha256: "bdd7a7bdf8c3d236199f2880ceb1f54dea469ecb3fd0a4cc043929f79910dc03",
    prover_key_sha256: "6f1855b10f120389fbe538e4278780c54cd92c5f75c0e127effb0eef1e4866ba",
    verifier_key_sha256: "4d83962f1e9e54bb1f9b7527f662a4858953bad0d446162bc24a434448242973",
    zkir_text_sha256: "f5fca0ed73005823dc6000af68acd116a88e4ae8d9bbd046e5d62cd574bea77a",
    enrolled_ops: "insert5-read4",
    return_type: "Uint<64>",
    key_width_bytes: MAP_KEY_WIDTH_BYTES,
    value_width_bytes: MAP_VALUE_WIDTH_BYTES,
};

/// The second enrolled map boundary: `MAP-READ-JS` / `read_balance` under
/// profile `c1-bytes32-uint64-v1`. Source/ABI/exec/layout identity digests are
/// SAME as the insert row (shared C1 contract bundle); the four circuit-row
/// digests are the actual `read_balance` bytes from the same controller
/// certificate (real ZKIR compile: bzkir/text plus generated prover/verifier
/// keys). `key_location` is `read_balance` per the genuine SDK key id. Op
/// shape `read4`, return `Uint<64>`, widths 32/8, full ledger cell 0
/// `balances` `d2`. SDK check+prove+verify for this row is observed in the
/// git-ignored local copy at `build/controller-read-sdk-proof-evidence.json`;
/// the native Rust read proof through the adapter is still pending until the
/// root real run.
pub const READ_BALANCE_ENROLLMENT: MapEnrollment = MapEnrollment {
    profile: "c1-bytes32-uint64-v1",
    contract: "MAP-READ-JS",
    circuit: "read_balance",
    key_location: "read_balance",
    ledger_cells: READ_BALANCE_LEDGER_CELLS,
    source_sha256: "7f42f474d5d53e793920b858209e6eb09fee1c4d80bf43be065aaeebafd4fe65",
    abi_sha256: "804d82ddc1768fe5dbd1c42751ecb085f904352f2cc54282c6b022be2d9db80c",
    exec_sha256: "130c547497e4e93327e4ec785b12e969e3fb79a9bdb1d9ab80f77f6e901a387c",
    ledger_layout_sha256: "4d3cfeb99068b04b1c87440ba9bdd7bcbd93398fd5b719bdd5e5cb1f912e52ae",
    bzkir_sha256: "a38ddb3857dbed7c52e44f27a630bace2caa044f1708799954bd4f5350da239d",
    prover_key_sha256: "e3abf00ee0655dcd4099193f861e6ca9789fc899178fea3642a6c2a8f4738676",
    verifier_key_sha256: "c9fb6e02f590106b527efc1f7e4720d8bc03243d1c4668fed50c817285e3fac0",
    zkir_text_sha256: "22854f90447f787c9793adc7ada8b792fe95d4ca4d221c4fbb682bc06c0d770a",
    enrolled_ops: "read4",
    return_type: "Uint<64>",
    key_width_bytes: MAP_KEY_WIDTH_BYTES,
    value_width_bytes: MAP_VALUE_WIDTH_BYTES,
};

/// Enrolled map boundaries. Exactly two rows (`insert_and_read` unchanged
/// first, `read_balance` second); every other triple fails closed with
/// `map-enrollment-missing`.
pub fn enrolled_map_boundaries() -> &'static [MapEnrollment] {
    &[INSERT_AND_READ_ENROLLMENT, READ_BALANCE_ENROLLMENT]
}

fn hex_digest_complete(digest: &str) -> bool {
    digest.len() == 64 && digest.bytes().all(|byte| byte.is_ascii_hexdigit())
}

/// Enforce the approved enrollment width: every digest present and well-formed,
/// the op shape and return type named, and the C1 key/value widths exact.
/// Called by the adapter after every successful lookup; unit-tested below with
/// synthetic test-only rows that are never enrolled.
pub fn assert_enrollment_row_complete(row: &MapEnrollment) -> Result<(), AppError> {
    let incomplete = AppError {
        code: "map-enrollment-incomplete",
        message: "the code-owned enrollment row is not a complete C1 identity",
    };
    if row.profile.is_empty()
        || row.contract.is_empty()
        || row.circuit.is_empty()
        || row.key_location.is_empty()
        || row.ledger_cells.is_empty()
    {
        return Err(incomplete);
    }
    for digest in [
        row.source_sha256,
        row.abi_sha256,
        row.exec_sha256,
        row.ledger_layout_sha256,
        row.bzkir_sha256,
        row.prover_key_sha256,
        row.verifier_key_sha256,
        row.zkir_text_sha256,
    ] {
        if !hex_digest_complete(digest) {
            return Err(incomplete);
        }
    }
    if row.enrolled_ops.is_empty() || row.return_type.is_empty() {
        return Err(incomplete);
    }
    if row.key_width_bytes != MAP_KEY_WIDTH_BYTES
        || row.value_width_bytes != MAP_VALUE_WIDTH_BYTES
    {
        return Err(incomplete);
    }
    Ok(())
}

/// Look up the code-owned enrollment for a validated request triple. Missing
/// enrollments refuse; the request's own strings never enroll anything.
pub fn lookup_enrollment(
    profile: &str,
    contract: &str,
    circuit: &str,
) -> Result<&'static MapEnrollment, AppError> {
    let row = enrolled_map_boundaries()
        .iter()
        .find(|row| {
            row.profile == profile && row.contract == contract && row.circuit == circuit
        })
        .ok_or(AppError {
            code: "map-enrollment-missing",
            message: "no code-owned enrollment covers this map contract and circuit",
        })?;
    assert_enrollment_row_complete(row)?;
    Ok(row)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::map_request::MAP_PROFILE_C1;

    const SYNTHETIC_DIGEST: &str =
        "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

    const SYNTHETIC_CELLS: &[LedgerCellRow] = &[LedgerCellRow {
        cell: 0,
        compact_name: "balances",
        descriptor: "d2",
    }];

    fn synthetic_row() -> MapEnrollment {
        // Test-only identity: clearly synthetic, never enrolled.
        MapEnrollment {
            profile: MAP_PROFILE_C1,
            contract: "MAP-READ-JS-TEST",
            circuit: "read_balance",
            key_location: "test-only-location",
            ledger_cells: SYNTHETIC_CELLS,
            source_sha256: SYNTHETIC_DIGEST,
            abi_sha256: SYNTHETIC_DIGEST,
            exec_sha256: SYNTHETIC_DIGEST,
            ledger_layout_sha256: SYNTHETIC_DIGEST,
            bzkir_sha256: SYNTHETIC_DIGEST,
            prover_key_sha256: SYNTHETIC_DIGEST,
            verifier_key_sha256: SYNTHETIC_DIGEST,
            zkir_text_sha256: SYNTHETIC_DIGEST,
            enrolled_ops: "read4",
            return_type: "Uint<64>",
            key_width_bytes: MAP_KEY_WIDTH_BYTES,
            value_width_bytes: MAP_VALUE_WIDTH_BYTES,
        }
    }

    #[test]
    fn registry_enrolls_both_sdk_proven_c1_rows_insert_first() {
        // Both `insert_and_read` and `read_balance` carry actual SDK-observed
        // C1 digests; the insert row is unchanged and stays first.
        let rows = enrolled_map_boundaries();
        assert_eq!(rows.len(), 2, "exactly two C1 rows are enrolled");
        let insert = &rows[0];
        assert_eq!(insert.profile, MAP_PROFILE_C1);
        assert_eq!(insert.contract, "MAP-READ-JS");
        assert_eq!(insert.circuit, "insert_and_read");
        assert_eq!(insert.key_location, "insert_and_read");
        assert_eq!(insert.enrolled_ops, "insert5-read4");
        assert_eq!(insert.return_type, "Uint<64>");
        assert_eq!(
            insert.ledger_cells,
            INSERT_AND_READ_LEDGER_CELLS,
            "authoritative full ledger order: one row, cell 0 balances d2"
        );
        assert_enrollment_row_complete(insert).expect("insert row is complete");
        let read = &rows[1];
        assert_eq!(read.profile, MAP_PROFILE_C1);
        assert_eq!(read.contract, "MAP-READ-JS");
        assert_eq!(read.circuit, "read_balance");
        assert_eq!(read.key_location, "read_balance");
        assert_eq!(read.enrolled_ops, "read4");
        assert_eq!(read.return_type, "Uint<64>");
        assert_eq!(
            read.ledger_cells,
            READ_BALANCE_LEDGER_CELLS,
            "read row full ledger: cell 0 balances d2"
        );
        // Shared contract identity: source/ABI/exec/layout SAME as insert.
        assert_eq!(read.source_sha256, insert.source_sha256);
        assert_eq!(read.abi_sha256, insert.abi_sha256);
        assert_eq!(read.exec_sha256, insert.exec_sha256);
        assert_eq!(read.ledger_layout_sha256, insert.ledger_layout_sha256);
        assert_enrollment_row_complete(read).expect("read row is complete");
    }

    #[test]
    fn known_insert_row_lookup_succeeds_complete() {
        let row = lookup_enrollment(MAP_PROFILE_C1, "MAP-READ-JS", "insert_and_read")
            .expect("enrolled triple must resolve");
        assert_eq!(row.source_sha256.len(), 64);
        assert_enrollment_row_complete(row).expect("enrolled row is complete");
    }

    #[test]
    fn known_read_row_lookup_succeeds_complete() {
        // The read row is enrolled from the actual SDK certificate; the native
        // Rust read proof through the adapter is still pending root's real run.
        let row = lookup_enrollment(MAP_PROFILE_C1, "MAP-READ-JS", "read_balance")
            .expect("enrolled read triple must resolve");
        assert_eq!(row.enrolled_ops, "read4");
        assert_eq!(row.key_location, "read_balance");
        assert_enrollment_row_complete(row).expect("enrolled read row is complete");
    }

    #[test]
    fn unknown_contract_or_circuit_still_refuses() {
        // Both known triples aside, nothing else is enrolled: requests
        // cannot self-enroll arbitrary circuits.
        for (contract, circuit) in [
            ("MAP-READ-JS", "anything"),
            ("PURE-HASH-COMMITMENT", "commit"),
            ("ANYTHING", "anything"),
            ("", ""),
        ] {
            let error = lookup_enrollment(MAP_PROFILE_C1, contract, circuit)
                .expect_err("unenrolled triple must refuse");
            assert_eq!(error.code, "map-enrollment-missing");
        }
    }

    #[test]
    fn complete_synthetic_row_passes_width_check() {
        assert_enrollment_row_complete(&synthetic_row()).expect("synthetic row is complete");
    }

    #[test]
    fn short_digest_row_refuses_as_incomplete() {
        let mut row = synthetic_row();
        row.bzkir_sha256 = "ab";
        let error =
            assert_enrollment_row_complete(&row).expect_err("short digest must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
    }

    #[test]
    fn wrong_width_row_refuses_as_incomplete() {
        let mut row = synthetic_row();
        row.key_width_bytes = 16;
        let error =
            assert_enrollment_row_complete(&row).expect_err("wrong width must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
    }

    #[test]
    fn cell_less_row_refuses_as_incomplete() {
        let mut row = synthetic_row();
        row.ledger_cells = &[];
        let error =
            assert_enrollment_row_complete(&row).expect_err("cell-less row must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
    }
}
