//! Code-owned enrollment for the exact C1 Bytes32/Uint64 map boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; the SDK private-file envelope and
//! code-owned artifact registry are agreed, but actual C1 artifacts are not
//! enrolled yet. This registry therefore ships EMPTY and every lookup fails
//! closed with `map-enrollment-missing`. Requests cannot self-enroll arbitrary
//! circuits: digests live here in code, never in the request. Do not invent
//! artifact hashes; the controller enrolls real C1 digests when they exist.
//!
//! Per the approved contract each enrollment row carries MORE than the four key
//! binary hashes: the code-owned source/ABI/exec/layout identity digests join
//! the native/text/prover/verifier digests, plus the enrolled op shape, the
//! return type and the key/value widths. `assert_enrollment_row_complete`
//! enforces that width; the registry stays empty until genuine C1 generated
//! keys exist.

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

/// Enrolled map boundaries. Intentionally empty: no C1 artifacts are enrolled
/// yet, so every map prove path fails closed until the controller enrolls the
/// real C1 Bytes32/Uint64 digests here.
pub fn enrolled_map_boundaries() -> &'static [MapEnrollment] {
    &[]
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
    fn registry_ships_empty_and_fails_closed() {
        assert!(
            enrolled_map_boundaries().is_empty(),
            "no C1 artifacts are enrolled yet; fail closed"
        );
    }

    #[test]
    fn known_shape_lookup_still_refuses_without_enrollment() {
        let error =
            lookup_enrollment(MAP_PROFILE_C1, "MAP-READ-JS", "read_balance")
                .expect_err("unenrolled triple must refuse");
        assert_eq!(error.code, "map-enrollment-missing");
    }

    #[test]
    fn arbitrary_circuits_cannot_self_enroll() {
        for (contract, circuit) in [
            ("PURE-HASH-COMMITMENT", "commit"),
            ("ANYTHING", "anything"),
            ("", ""),
        ] {
            let error = lookup_enrollment(MAP_PROFILE_C1, contract, circuit)
                .expect_err("nothing is enrolled");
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
