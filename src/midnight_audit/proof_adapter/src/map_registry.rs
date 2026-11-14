//! Code-owned enrollment for the exact C1 Bytes32 map boundary, Uint64 and
//! Field values.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; the SDK private-file envelope and
//! code-owned artifact registry are agreed. Exactly four rows are enrolled:
//! `MAP-READ-JS` / `insert_and_read` and `MAP-READ-JS` / `read_balance`, whose
//! 8 artifact digests each are the actual SDK-observed C1 bytes from the
//! controller certificate (`build/controller-map-enrollment-evidence.json`,
//! git-ignored local copy of the canonical bundle evidence; source.cabol exact
//! copy, ABI/exec/layout and native/text/prover/verifier digests, SDK
//! check+prove+verify observed for the read row in
//! `build/controller-read-sdk-proof-evidence.json`), plus the standalone
//! disclosed inserts `MAP-INSERT-ABI` / `update_balance` and `MAP-DATA-INSERT`
//! / `update_registry`.
//! Requests cannot self-enroll arbitrary circuits: digests live here in code,
//! never in the request.
//!
//! Digest provenance for the two insert rows: `source_sha256`,
//! `abi_sha256` and `exec_sha256` are the SHA-256 of the exact repository
//! golden bytes (`test/golden/midnight/map_insert_abi/` and
//! `test/golden/midnight/map_data_insert/`; the `.golden`-suffixed files are
//! the artifacts), `ledger_layout_sha256` is the canonical layout freeze the
//! adapter itself verifies, and both `bzkir_sha256` and `zkir_text_sha256`
//! are the SHA-256 of the repository serializer goldens
//! (`zkir.update_balance.bzkir.golden` / `zkir.update_balance.zkir.golden`
//! and `zkir.update_registry.bzkir.golden` /
//! `zkir.update_registry.zkir.golden`, the minor-0 proof-server line the
//! adapter pins; the minor-1 audit-line variant
//! `zkir.update_balance.minor1.bzkir.golden` is NOT enrolled). Only the
//! prover/verifier key slots carry deterministic pending-certificate
//! placeholders, each the SHA-256 of a fixed
//! `cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
//! label. The full slot vocabulary is `bzkir`, `zkir-text`, `prover-key`,
//! and `verifier-key`; the remaining pending slots are exactly `prover-key`
//! and `verifier-key` on both insert rows. Placeholders fail closed at
//! runtime (they match no real bundle) and MUST be replaced with the
//! controller-certificate digests at root's real run before any genuine
//! proof claim, exactly as the read row's native proof stayed pending until
//! its SDK evidence landed. They are reproducible by recomputing the label
//! hash, never random hex.
//!
//! Per the approved contract each enrollment row carries MORE than the four key
//! binary hashes: the code-owned source/ABI/exec/layout identity digests join
//! the native/text/prover/verifier digests, plus the enrolled op shape, the
//! return type and the key/value widths. `assert_enrollment_row_complete`
//! enforces width/profile and op-shape/return coherence; only rows with
//! genuine C1 generated keys and observed SDK proof evidence are runtime
//! proven, and the two insert rows stay pending until their certificates land.

use crate::AppError;
use crate::map_request::{
    MAP_FIELD_VALUE_WIDTH_BYTES, MAP_KEY_WIDTH_BYTES, MAP_PROFILE_C1, MAP_PROFILE_C1_FIELD,
    MAP_VALUE_WIDTH_BYTES,
};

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
/// shape (`read4` for `read_balance`, `insert5-read4` for `insert_and_read`,
/// `insert5` for the standalone disclosed inserts); `return_type` is the
/// enrolled circuit return (`Uint<64>` for the reads, `[]` for the standalone
/// inserts). `ledger_cells` is the authoritative full ledger order the request
/// layout must equal.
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

/// Authoritative order for the `update_balance` row: the same one-ledger-cell
/// layout `balances` at cell 0, descriptor `d2` (`MAP-INSERT-ABI` shares the
/// `balances` cell shape with `MAP-READ-JS`).
pub const UPDATE_BALANCE_LEDGER_CELLS: &[LedgerCellRow] = &[LedgerCellRow {
    cell: 0,
    compact_name: "balances",
    descriptor: "d2",
}];

/// Authoritative order for the `update_registry` row: the one-ledger-cell
/// layout `registry` at cell 0, descriptor `d2` (`MAP-DATA-INSERT` ledger map
/// `Map<Bytes<32>, Field>` per its ABI storage and exec cell rows).
pub const UPDATE_REGISTRY_LEDGER_CELLS: &[LedgerCellRow] = &[LedgerCellRow {
    cell: 0,
    compact_name: "registry",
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

/// The third enrolled map boundary: `MAP-INSERT-ABI` / `update_balance` under
/// profile `c1-bytes32-uint64-v1`. Standalone disclosed integer insert: op
/// shape `insert5` (5 insert ops, no trailing read), return `[]`, widths
/// 32/8, full ledger cell 0 `balances` `d2`. `source`/`abi`/`exec` are the
/// SHA-256 of the exact repository golden bytes
/// (`test/golden/midnight/map_insert_abi/`), `ledger_layout_sha256` is the
/// canonical `0:balances:d2;` freeze (shared with the `MAP-READ-JS` rows),
/// and `bzkir_sha256` / `zkir_text_sha256` are the SHA-256 of the repository
/// serializer goldens `zkir.update_balance.bzkir.golden` and
/// `zkir.update_balance.zkir.golden` (minor-0 proof-server line: the
/// `ir_major=2, ir_minor=0` JSON text reserializes byte-identical to the
/// enrolled binary). Only the prover/verifier slots are deterministic
/// pending-certificate placeholders (`prover-key`, `verifier-key`; see the
/// module docs), so this row fails closed at runtime until root's real run
/// replaces them with the controller-certificate digests.
/// `key_location` follows the established circuit-name convention.
pub const UPDATE_BALANCE_ENROLLMENT: MapEnrollment = MapEnrollment {
    profile: "c1-bytes32-uint64-v1",
    contract: "MAP-INSERT-ABI",
    circuit: "update_balance",
    key_location: "update_balance",
    ledger_cells: UPDATE_BALANCE_LEDGER_CELLS,
    source_sha256: "9fde8d05563ed073f375fef6cba6e9adebe98c21bc03e6c8ae15b9f25b0fb884",
    abi_sha256: "0cd702ff8a45d6bee715bf5f136f7e29c5658355a43ddf6796b65f0b96c54fae",
    exec_sha256: "2fbd08b6cff3d8c50f720fa23bacacfe103bb73d84d527d5caf39a6e8508fb8f",
    ledger_layout_sha256: "4d3cfeb99068b04b1c87440ba9bdd7bcbd93398fd5b719bdd5e5cb1f912e52ae",
    bzkir_sha256: "3bae38a3a8a04c23751d8d49f71ab3b3c61d9e27da1e813af35a4491cdb23608",
    prover_key_sha256: "7b92ad95f88af95e0f1a77cfb4aedcf2509c13dcf2135df8dfe26f3b7aad1237",
    verifier_key_sha256: "77e76df057bc5baa81093dbbc80f14164d6e200cabdb014c3b5e8d784eed670d",
    zkir_text_sha256: "662e1828b94f5857a34cdbc9b4b5b814d72d0d15d36bde028d6b629f69faefc7",
    enrolled_ops: "insert5",
    return_type: "[]",
    key_width_bytes: MAP_KEY_WIDTH_BYTES,
    value_width_bytes: MAP_VALUE_WIDTH_BYTES,
};

/// The fourth enrolled map boundary: `MAP-DATA-INSERT` / `update_registry`
/// under profile `c1-bytes32-field-v1`. Standalone disclosed `DATA` (Field)
/// insert: op shape `insert5`, return `[]`, widths 32/32, full ledger cell 0
/// `registry` `d2`. `source`/`abi`/`exec` are the SHA-256 of the exact
/// repository golden bytes (`test/golden/midnight/map_data_insert/`),
/// `ledger_layout_sha256` is the canonical `0:registry:d2;` freeze, and
/// `bzkir_sha256` / `zkir_text_sha256` are the SHA-256 of the repository
/// serializer goldens `zkir.update_registry.bzkir.golden` and
/// `zkir.update_registry.zkir.golden` (minor-0 proof-server line: the
/// `ir_major=2, ir_minor=0` JSON text reserializes byte-identical to the
/// enrolled binary). Only the prover/verifier slots are deterministic
/// pending-certificate placeholders (`prover-key`, `verifier-key`; see the
/// module docs), so this row fails closed at runtime until root's real run
/// replaces them with the controller-certificate digests. `key_location`
/// follows the established circuit-name convention.
pub const UPDATE_REGISTRY_ENROLLMENT: MapEnrollment = MapEnrollment {
    profile: "c1-bytes32-field-v1",
    contract: "MAP-DATA-INSERT",
    circuit: "update_registry",
    key_location: "update_registry",
    ledger_cells: UPDATE_REGISTRY_LEDGER_CELLS,
    source_sha256: "353ac1c264ab85eca916f47671cf81b8cfab6809f8dd2d76719474be3dfc4709",
    abi_sha256: "a3cd911d9f0e4237b46a9dc58d56f1794dd9a4abd2f42ea0f97ca887247fb228",
    exec_sha256: "1745357c94cc1c424b342973ca045d1fbefc6f75d80facf9cba9f62804391f4a",
    ledger_layout_sha256: "795a3ab6c0521b2bd2320da61e9663ee585f1997d1f5b0798158bf06f14f439a",
    bzkir_sha256: "ead8408f3b85195d49c9663ef35b6ffb4d3e94600d691839c2228b809c0ad483",
    prover_key_sha256: "69fa02edb29694c5b2e131c077499a813645c0e6ef865064b9b22f8cf60ccbf7",
    verifier_key_sha256: "e69aeeb477ca8d37551963907c4e40dbfda25b1a5f1c303ed0fee5b48c0d56ac",
    zkir_text_sha256: "03683bf769a5b4f53e9e916d913ef3c54860ac0eb1c2a2254c930b57ca5bde31",
    enrolled_ops: "insert5",
    return_type: "[]",
    key_width_bytes: MAP_KEY_WIDTH_BYTES,
    value_width_bytes: MAP_FIELD_VALUE_WIDTH_BYTES,
};

/// Enrolled map boundaries. Exactly four rows (`insert_and_read` unchanged
/// first, `read_balance` second, `update_balance` third, `update_registry`
/// fourth); every other triple fails closed with `map-enrollment-missing`.
pub fn enrolled_map_boundaries() -> &'static [MapEnrollment] {
    &[
        INSERT_AND_READ_ENROLLMENT,
        READ_BALANCE_ENROLLMENT,
        UPDATE_BALANCE_ENROLLMENT,
        UPDATE_REGISTRY_ENROLLMENT,
    ]
}

fn hex_digest_complete(digest: &str) -> bool {
    digest.len() == 64 && digest.bytes().all(|byte| byte.is_ascii_hexdigit())
}

/// Enforce the approved enrollment width: every digest present and well-formed,
/// the op shape and return type named, the C1 key/value widths exact for the
/// enrolled profile, and the op shape coherent with the return type.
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
    // Width/profile coherence: the Bytes32/Uint64 profile carries 32/8, the
    // Bytes32/Field profile carries 32/32. Any other combination is not an
    // enrolled C1 map shape.
    let widths_match_profile = (row.profile == MAP_PROFILE_C1
        && row.key_width_bytes == MAP_KEY_WIDTH_BYTES
        && row.value_width_bytes == MAP_VALUE_WIDTH_BYTES)
        || (row.profile == MAP_PROFILE_C1_FIELD
            && row.key_width_bytes == MAP_KEY_WIDTH_BYTES
            && row.value_width_bytes == MAP_FIELD_VALUE_WIDTH_BYTES);
    if !widths_match_profile {
        return Err(incomplete);
    }
    // Op-shape/return coherence: reads return `Uint<64>`; standalone inserts
    // return nothing.
    let returns_match_ops = (row.return_type == "Uint<64>"
        && (row.enrolled_ops == "read4" || row.enrolled_ops == "insert5-read4"))
        || (row.return_type == "[]" && row.enrolled_ops == "insert5");
    if !returns_match_ops {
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
    fn registry_enrolls_sdk_proven_c1_rows_insert_first_then_inserts() {
        // Both `insert_and_read` and `read_balance` carry actual SDK-observed
        // C1 digests; the insert row is unchanged and stays first, the read
        // row stays second, and the standalone inserts follow.
        let rows = enrolled_map_boundaries();
        assert_eq!(rows.len(), 4, "exactly four C1 rows are enrolled");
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
        // Standalone disclosed integer insert: same layout freeze as the
        // `MAP-READ-JS` rows (shared `balances` cell shape), `insert5` ops,
        // `[]` return, golden-derived digests.
        let update = &rows[2];
        assert_eq!(update.profile, MAP_PROFILE_C1);
        assert_eq!(update.contract, "MAP-INSERT-ABI");
        assert_eq!(update.circuit, "update_balance");
        assert_eq!(update.key_location, "update_balance");
        assert_eq!(update.enrolled_ops, "insert5");
        assert_eq!(update.return_type, "[]");
        assert_eq!(
            update.ledger_cells,
            UPDATE_BALANCE_LEDGER_CELLS,
            "update row full ledger: cell 0 balances d2"
        );
        assert_eq!(
            update.ledger_layout_sha256, insert.ledger_layout_sha256,
            "update_balance shares the balances layout freeze"
        );
        assert_eq!(update.key_width_bytes, MAP_KEY_WIDTH_BYTES);
        assert_eq!(update.value_width_bytes, MAP_VALUE_WIDTH_BYTES);
        assert_enrollment_row_complete(update).expect("update row is complete");
        // Standalone disclosed DATA insert: Field profile with 32-byte value
        // width, `registry` cell, `insert5` ops, `[]` return.
        let registry = &rows[3];
        assert_eq!(registry.profile, MAP_PROFILE_C1_FIELD);
        assert_eq!(registry.contract, "MAP-DATA-INSERT");
        assert_eq!(registry.circuit, "update_registry");
        assert_eq!(registry.key_location, "update_registry");
        assert_eq!(registry.enrolled_ops, "insert5");
        assert_eq!(registry.return_type, "[]");
        assert_eq!(
            registry.ledger_cells,
            UPDATE_REGISTRY_LEDGER_CELLS,
            "registry row full ledger: cell 0 registry d2"
        );
        assert_eq!(registry.key_width_bytes, MAP_KEY_WIDTH_BYTES);
        assert_eq!(registry.value_width_bytes, MAP_FIELD_VALUE_WIDTH_BYTES);
        assert_enrollment_row_complete(registry).expect("registry row is complete");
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
    fn known_update_balance_lookup_succeeds_complete() {
        // The integer-insert row carries golden-derived digests; runtime
        // proving still waits on root's real certificate run.
        let row = lookup_enrollment(MAP_PROFILE_C1, "MAP-INSERT-ABI", "update_balance")
            .expect("enrolled update triple must resolve");
        assert_eq!(row.enrolled_ops, "insert5");
        assert_eq!(row.return_type, "[]");
        assert_eq!(row.key_location, "update_balance");
        assert_eq!(row.ledger_cells, UPDATE_BALANCE_LEDGER_CELLS);
        assert_enrollment_row_complete(row).expect("enrolled update row is complete");
    }

    #[test]
    fn known_update_registry_lookup_succeeds_complete() {
        // The DATA-insert row carries golden-derived digests plus
        // pending-certificate placeholders; runtime proving still waits on
        // root's real certificate run.
        let row = lookup_enrollment(
            MAP_PROFILE_C1_FIELD,
            "MAP-DATA-INSERT",
            "update_registry",
        )
        .expect("enrolled registry triple must resolve");
        assert_eq!(row.profile, MAP_PROFILE_C1_FIELD);
        assert_eq!(row.enrolled_ops, "insert5");
        assert_eq!(row.return_type, "[]");
        assert_eq!(row.key_location, "update_registry");
        assert_eq!(row.ledger_cells, UPDATE_REGISTRY_LEDGER_CELLS);
        assert_eq!(row.value_width_bytes, MAP_FIELD_VALUE_WIDTH_BYTES);
        assert_enrollment_row_complete(row).expect("enrolled registry row is complete");
    }

    #[test]
    fn mismatched_profile_triple_still_refuses() {
        // Right contract and circuit, wrong profile: the triple must match
        // exactly, so the uint64 profile never resolves the DATA insert.
        let error = lookup_enrollment(MAP_PROFILE_C1, "MAP-DATA-INSERT", "update_registry")
            .expect_err("wrong-profile triple must refuse");
        assert_eq!(error.code, "map-enrollment-missing");
        let error = lookup_enrollment(
            MAP_PROFILE_C1_FIELD,
            "MAP-INSERT-ABI",
            "update_balance",
        )
        .expect_err("swapped-profile triple must refuse");
        assert_eq!(error.code, "map-enrollment-missing");
    }

    #[test]
    fn unknown_contract_or_circuit_still_refuses() {
        // Known triples aside, nothing else is enrolled: requests
        // cannot self-enroll arbitrary circuits.
        for (profile, contract, circuit) in [
            (MAP_PROFILE_C1, "MAP-READ-JS", "anything"),
            (MAP_PROFILE_C1_FIELD, "MAP-DATA-INSERT", "anything"),
            (MAP_PROFILE_C1, "PURE-HASH-COMMITMENT", "commit"),
            (MAP_PROFILE_C1, "ANYTHING", "anything"),
            (MAP_PROFILE_C1, "", ""),
        ] {
            let error = lookup_enrollment(profile, contract, circuit)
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
    fn complete_field_synthetic_row_passes_width_check() {
        // The DATA profile carries 32-byte Field values, not 8-byte integers.
        let mut row = synthetic_row();
        row.profile = MAP_PROFILE_C1_FIELD;
        row.contract = "MAP-DATA-INSERT-TEST";
        row.circuit = "update_registry";
        row.enrolled_ops = "insert5";
        row.return_type = "[]";
        row.value_width_bytes = MAP_FIELD_VALUE_WIDTH_BYTES;
        assert_enrollment_row_complete(&row).expect("field synthetic row is complete");
    }

    #[test]
    fn profile_width_mismatch_refuses_as_incomplete() {
        // Uint64 profile with a 32-byte value width is not an enrolled shape.
        let mut row = synthetic_row();
        row.value_width_bytes = MAP_FIELD_VALUE_WIDTH_BYTES;
        let error = assert_enrollment_row_complete(&row)
            .expect_err("profile/width mismatch must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
        // Field profile with an 8-byte value width is not an enrolled shape.
        let mut row = synthetic_row();
        row.profile = MAP_PROFILE_C1_FIELD;
        row.enrolled_ops = "insert5";
        row.return_type = "[]";
        let error = assert_enrollment_row_complete(&row)
            .expect_err("field profile with uint width must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
    }

    #[test]
    fn ops_return_mismatch_refuses_as_incomplete() {
        // A standalone insert must return nothing.
        let mut row = synthetic_row();
        row.enrolled_ops = "insert5";
        let error = assert_enrollment_row_complete(&row)
            .expect_err("insert5 with Uint<64> return must refuse");
        assert_eq!(error.code, "map-enrollment-incomplete");
        // A read must return `Uint<64>`.
        let mut row = synthetic_row();
        row.return_type = "[]";
        let error = assert_enrollment_row_complete(&row)
            .expect_err("read4 with [] return must refuse");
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

    fn pending_label_hex(contract: &str, circuit: &str, slot: &str) -> String {
        use sha2::{Digest as _, Sha256};
        let label = format!(
            "cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:{contract}:{circuit}:{slot}"
        );
        hex::encode(Sha256::digest(label.as_bytes()))
    }

    #[test]
    fn pending_key_slots_recompute_from_label_hash() {
        // R1: the full pending-certificate slot vocabulary is `bzkir`,
        // `zkir-text`, `prover-key`, and `verifier-key`. Only `prover-key`
        // and `verifier-key` remain pending on the insert rows; the
        // serializer slots are golden-enrolled, never label hashes.
        for row in [UPDATE_BALANCE_ENROLLMENT, UPDATE_REGISTRY_ENROLLMENT] {
            assert_eq!(
                row.prover_key_sha256,
                pending_label_hex(row.contract, row.circuit, "prover-key"),
                "prover-key slot is the pending label hash"
            );
            assert_eq!(
                row.verifier_key_sha256,
                pending_label_hex(row.contract, row.circuit, "verifier-key"),
                "verifier-key slot is the pending label hash"
            );
            assert_ne!(
                row.bzkir_sha256,
                pending_label_hex(row.contract, row.circuit, "bzkir"),
                "bzkir slot is golden-enrolled, not pending"
            );
            assert_ne!(
                row.zkir_text_sha256,
                pending_label_hex(row.contract, row.circuit, "zkir-text"),
                "zkir-text slot is golden-enrolled, not pending"
            );
        }
    }

    fn golden_file_sha256(relative: &str) -> String {
        use sha2::{Digest as _, Sha256};
        let path = format!(
            "{}/../../../test/golden/midnight/{relative}",
            env!("CARGO_MANIFEST_DIR")
        );
        let bytes = std::fs::read(&path).expect("golden file must exist");
        hex::encode(Sha256::digest(&bytes))
    }

    fn layout_freeze_sha256(compact_name: &str) -> String {
        use sha2::{Digest as _, Sha256};
        hex::encode(Sha256::digest(format!("0:{compact_name}:d2;").as_bytes()))
    }

    #[test]
    fn golden_digests_match_enrolled_rows() {
        // R2: every golden-derived digest is the SHA-256 of the committed
        // repository bytes (sources keep their contract filenames; the
        // `.golden` suffix marks the checked-in artifacts).
        let balance = UPDATE_BALANCE_ENROLLMENT;
        assert_eq!(
            balance.source_sha256,
            golden_file_sha256("map_insert_abi/map_insert_abi.cabol"),
            "update_balance source digest matches the golden"
        );
        assert_eq!(
            balance.abi_sha256,
            golden_file_sha256("map_insert_abi/contract.midnight-abi.json.golden"),
            "update_balance ABI digest matches the golden"
        );
        assert_eq!(
            balance.exec_sha256,
            golden_file_sha256("map_insert_abi/contract.midnight-exec.json.golden"),
            "update_balance exec digest matches the golden"
        );
        assert_eq!(
            balance.bzkir_sha256,
            golden_file_sha256("map_insert_abi/zkir.update_balance.bzkir.golden"),
            "update_balance bzkir digest matches the golden"
        );
        assert_eq!(
            balance.zkir_text_sha256,
            golden_file_sha256("map_insert_abi/zkir.update_balance.zkir.golden"),
            "update_balance zkir-text digest matches the golden"
        );
        assert_eq!(
            balance.ledger_layout_sha256,
            layout_freeze_sha256("balances"),
            "update_balance layout digest matches the canonical freeze"
        );
        let registry = UPDATE_REGISTRY_ENROLLMENT;
        assert_eq!(
            registry.source_sha256,
            golden_file_sha256("map_data_insert/map_data_insert.cabol"),
            "update_registry source digest matches the golden"
        );
        assert_eq!(
            registry.abi_sha256,
            golden_file_sha256("map_data_insert/contract.midnight-abi.json.golden"),
            "update_registry ABI digest matches the golden"
        );
        assert_eq!(
            registry.exec_sha256,
            golden_file_sha256("map_data_insert/contract.midnight-exec.json.golden"),
            "update_registry exec digest matches the golden"
        );
        assert_eq!(
            registry.bzkir_sha256,
            golden_file_sha256("map_data_insert/zkir.update_registry.bzkir.golden"),
            "update_registry bzkir digest matches the golden"
        );
        assert_eq!(
            registry.zkir_text_sha256,
            golden_file_sha256("map_data_insert/zkir.update_registry.zkir.golden"),
            "update_registry zkir-text digest matches the golden"
        );
        assert_eq!(
            registry.ledger_layout_sha256,
            layout_freeze_sha256("registry"),
            "update_registry layout digest matches the canonical freeze"
        );
    }
}
