//! Explicit strict map request (v2) for the C1 Bytes32/Uint64 boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2 (E4 map boundary); brief pins upstream
//! revision `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0, serialized
//! IR 2.0. This module is additive: the frozen v1 `prove-and-verify` contract
//! in `lib.rs` is unchanged. Actual C1 artifacts are not enrolled yet, so every
//! validated request still fails closed downstream in `map_registry` /
//! `map_adapter`. No artifact hashes are invented here.
//!
//! C1 actual source: `test/golden/midnight/map_read_js/map_read_js.cabol`
//! (`MAP-READ-JS`), circuits `insert_and_read` (5 insert ops + 4 read ops) and
//! `read_balance` (4 read ops). The request retains the complete ordered ledger
//! layout and the required call arguments (key/value + claimed read value) so
//! the adapter can validate the requested claim against the actual preimage.
//! The private check body is a RAW tagged-binary `/check` file (`.bin`), never
//! JSON and never committed.

use serde::Deserialize;
use serde_json::Value;
use std::fs;
use std::io::Read;
use std::path::{Component, Path, PathBuf};

use crate::AppError;

/// Strict map request envelope. Only V2 is enrolled.
pub const MAP_REQUEST_FORMAT: &str = "cabol-midnight-map-replay-input";
/// Only V2 decodes as pinned `ProofPreimageVersioned` + `Option<WrappedIr>`.
pub const MAP_REQUEST_VERSION: u8 = 2;
pub const MAP_TARGET: &str = "MIDNIGHT-ZKIR-V1";
/// Exact C1 profile: Bytes32 map key, Uint64 map value.
pub const MAP_PROFILE_C1: &str = "c1-bytes32-uint64-v1";

/// Bound on the map request document itself.
pub const MAP_REQUEST_MAX_BYTES: u64 = 1024 * 1024;
/// Bound on the uncommitted private SDK `/check` body file (raw tagged binary).
pub const MAP_CHECK_BODY_MAX_BYTES: u64 = 16 * 1024 * 1024;

/// Key/value widths of the exact C1 profile.
pub const MAP_KEY_WIDTH_BYTES: usize = 32;
pub const MAP_VALUE_WIDTH_BYTES: usize = 8;

/// The two C1 circuits of `MAP-READ-JS`.
pub const MAP_CIRCUIT_READ: &str = "read_balance";
pub const MAP_CIRCUIT_INSERT_AND_READ: &str = "insert_and_read";

/// Transcript-VM op vocabulary admitted by `src/midnight/transcript_repr.mli`.
const MAP_OP_VOCABULARY: &[&str] = &[
    "dup", "idx", "push", "popeq", "member", "ins", "size", "eq",
];

#[derive(Deserialize)]
#[serde(deny_unknown_fields, rename_all = "camelCase")]
struct MapRequestDocument {
    format: String,
    version: u8,
    target: String,
    profile: String,
    contract: String,
    circuit: String,
    transcript_ops: Vec<Value>,
    ledger_cell_layout: Value,
    ledger_layout: Vec<Value>,
    call_arguments: Value,
    check_body_path: String,
}

/// One ordered ledger-layout row: the complete cell order is retained, never
/// inferred from an untrusted replay name.
#[derive(Debug, Clone)]
pub struct LedgerLayoutRow {
    pub cell: u64,
    pub compact_name: String,
    pub descriptor: String,
}

/// The validated map request: every string/structural invariant holds, but
/// enrollment and artifact existence are checked downstream (fail closed).
#[derive(Debug, Clone)]
pub struct ValidatedMapRequest {
    pub profile: String,
    pub contract: String,
    pub circuit: String,
    pub transcript_ops: Vec<Value>,
    pub cell: u64,
    pub ledger_layout: Vec<LedgerLayoutRow>,
    pub account_key: [u8; MAP_KEY_WIDTH_BYTES],
    /// Present exactly for `insert_and_read`; must equal `claimed_value`.
    pub new_balance: Option<u64>,
    /// The requested read claim, validated against the actual preimage.
    pub claimed_value: u64,
    pub check_body_path: PathBuf,
}

fn map_error(code: &'static str, message: &'static str) -> AppError {
    AppError {
        code,
        message,
    }
}

fn read_bounded(path: &Path, cap: u64) -> Result<Vec<u8>, AppError> {
    let file = fs::File::open(path).map_err(|_| {
        map_error(
            "map-request-read-failed",
            "the map request file could not be opened",
        )
    })?;
    let len = file.metadata().map_err(|_| {
        map_error(
            "map-request-read-failed",
            "the map request file could not be statted",
        )
    })?;
    if len.len() > cap {
        return Err(map_error(
            "map-request-read-failed",
            "the map request file exceeds its size bound",
        ));
    }
    let mut bytes = Vec::new();
    file.take(cap + 1).read_to_end(&mut bytes).map_err(|_| {
        map_error(
            "map-request-read-failed",
            "the map request file could not be read",
        )
    })?;
    if bytes.len() as u64 > cap {
        return Err(map_error(
            "map-request-read-failed",
            "the map request file exceeds its size bound",
        ));
    }
    Ok(bytes)
}

/// Resolve the private check-body reference strictly inside the request
/// directory: no absolute paths, no parent escapes, and a `.bin` suffix (raw
/// tagged-binary `/check` body, never JSON). The file itself stays uncommitted
/// under git-ignored `/build/private/`; only the reference travels in the
/// request.
fn resolve_check_body_path(request_file: &Path, stated: &str) -> Result<PathBuf, AppError> {
    let invalid = || {
        map_error(
            "map-checkbody-path-invalid",
            "the check-body path is not a request-dir-relative .bin path",
        )
    };
    let relative = Path::new(stated);
    if relative.is_absolute()
        || relative
            .components()
            .any(|c| matches!(c, Component::ParentDir))
    {
        return Err(invalid());
    }
    if stated.is_empty() || !stated.ends_with(".bin") {
        return Err(invalid());
    }
    let dir = request_file.parent().ok_or(map_error(
        "map-request-read-failed",
        "the map request path has no parent directory",
    ))?;
    Ok(dir.join(relative))
}

fn check_op_vocabulary(ops: &[Value]) -> Result<(), AppError> {
    if ops.is_empty() {
        return Err(map_error(
            "map-transcript-missing",
            "the map request carries no transcript operations",
        ));
    }
    for op in ops {
        let name = op
            .get("op")
            .and_then(Value::as_str)
            .ok_or(map_error(
                "map-transcript-malformed",
                "a transcript operation names no op",
            ))?;
        if !MAP_OP_VOCABULARY.contains(&name) {
            return Err(map_error(
                "map-transcript-malformed",
                "a transcript operation is outside the enrolled vocabulary",
            ));
        }
    }
    Ok(())
}

fn check_cell_layout(layout: &Value) -> Result<u64, AppError> {
    let malformed = || {
        map_error(
            "map-layout-malformed",
            "the ledger cell layout is not the exact C1 shape",
        )
    };
    let obj = layout.as_object().ok_or_else(malformed)?;
    let cell = obj.get("cell").and_then(Value::as_u64).ok_or_else(malformed)?;
    let key_width = obj
        .get("keyWidth")
        .and_then(Value::as_u64)
        .ok_or_else(malformed)?;
    let value_width = obj
        .get("valueWidth")
        .and_then(Value::as_u64)
        .ok_or_else(malformed)?;
    if key_width as usize != MAP_KEY_WIDTH_BYTES
        || value_width as usize != MAP_VALUE_WIDTH_BYTES
    {
        return Err(malformed());
    }
    Ok(cell)
}

/// Retain the complete ordered ledger layout: strictly ascending cells, each
/// naming its compact name and descriptor, covering the request cell.
fn check_ledger_layout(rows: &[Value], cell: u64) -> Result<Vec<LedgerLayoutRow>, AppError> {
    let malformed = || {
        map_error(
            "map-layout-malformed",
            "the ordered ledger layout is not a complete ascending cell order",
        )
    };
    if rows.is_empty() {
        return Err(malformed());
    }
    let mut out = Vec::with_capacity(rows.len());
    let mut previous: Option<u64> = None;
    for row in rows {
        let obj = row.as_object().ok_or_else(malformed)?;
        let row_cell = obj.get("cell").and_then(Value::as_u64).ok_or_else(malformed)?;
        let compact_name = obj
            .get("compactName")
            .and_then(Value::as_str)
            .ok_or_else(malformed)?;
        let descriptor = obj
            .get("descriptor")
            .and_then(Value::as_str)
            .ok_or_else(malformed)?;
        if compact_name.is_empty() || descriptor.is_empty() {
            return Err(malformed());
        }
        if let Some(prev) = previous {
            if row_cell <= prev {
                return Err(malformed());
            }
        }
        previous = Some(row_cell);
        out.push(LedgerLayoutRow {
            cell: row_cell,
            compact_name: compact_name.to_string(),
            descriptor: descriptor.to_string(),
        });
    }
    if !out.iter().any(|row| row.cell == cell) {
        return Err(malformed());
    }
    Ok(out)
}

fn parse_u64_field(value: &Value) -> Option<u64> {
    match value {
        Value::Number(number) => number.as_u64(),
        Value::String(text) => text.parse::<u64>().ok(),
        _ => None,
    }
}

fn parse_key_hex(value: &Value) -> Option<[u8; MAP_KEY_WIDTH_BYTES]> {
    let text = value.as_str()?;
    let bytes = hex::decode(text.trim()).ok()?;
    if bytes.len() != MAP_KEY_WIDTH_BYTES {
        return None;
    }
    let mut key = [0u8; MAP_KEY_WIDTH_BYTES];
    key.copy_from_slice(&bytes);
    Some(key)
}

/// Retain the required call arguments: the 32-byte account key plus the claimed
/// read value; `newBalance` is present exactly for `insert_and_read` and must
/// equal the claim (the insert writes what the read returns).
fn check_call_arguments(
    arguments: &Value,
    circuit: &str,
) -> Result<([u8; MAP_KEY_WIDTH_BYTES], Option<u64>, u64), AppError> {
    let malformed = || {
        map_error(
            "map-callargs-malformed",
            "the call arguments are not the exact C1 key/value/claim shape",
        )
    };
    let obj = arguments.as_object().ok_or_else(malformed)?;
    let account_key = obj
        .get("accountKey")
        .and_then(parse_key_hex)
        .ok_or_else(malformed)?;
    let claimed_value = obj
        .get("claimedValue")
        .and_then(parse_u64_field)
        .ok_or_else(malformed)?;
    let new_balance = match obj.get("newBalance") {
        None => None,
        Some(value) => Some(parse_u64_field(value).ok_or_else(malformed)?),
    };
    let wants_insert = circuit == MAP_CIRCUIT_INSERT_AND_READ;
    match (wants_insert, new_balance) {
        (true, Some(written)) if written == claimed_value => {}
        (false, None) => {}
        _ => return Err(malformed()),
    }
    Ok((account_key, new_balance, claimed_value))
}

/// Read and strictly validate a v2 map request. Enrollment, artifact digests,
/// and the typed check-body decode happen downstream in `map_adapter` and fail
/// closed until real C1 artifacts are enrolled.
pub fn read_validated_map_request(path: &Path) -> Result<ValidatedMapRequest, AppError> {
    let bytes = read_bounded(path, MAP_REQUEST_MAX_BYTES)?;
    let document: MapRequestDocument = serde_json::from_slice(&bytes).map_err(|_| {
        map_error(
            "map-request-parse-failed",
            "the map request is not a valid v2 map-request document",
        )
    })?;
    if document.format != MAP_REQUEST_FORMAT {
        return Err(map_error(
            "map-dispatcher-mismatch",
            "not a v2 map request; use prove-and-verify for the v1 boundary",
        ));
    }
    if document.version != MAP_REQUEST_VERSION {
        return Err(map_error(
            "map-request-version-unsupported",
            "only v2 map requests are enrolled",
        ));
    }
    if document.target != MAP_TARGET {
        return Err(map_error(
            "map-request-boundary-unsupported",
            "the map request target must be MIDNIGHT-ZKIR-V1",
        ));
    }
    if document.profile != MAP_PROFILE_C1 {
        return Err(map_error(
            "map-request-profile-unsupported",
            "the map request profile must be the exact C1 Bytes32/Uint64 profile",
        ));
    }
    if document.contract.is_empty() || document.circuit.is_empty() {
        return Err(map_error(
            "map-request-boundary-unsupported",
            "the map request names no contract and circuit pair",
        ));
    }
    check_op_vocabulary(&document.transcript_ops)?;
    let cell = check_cell_layout(&document.ledger_cell_layout)?;
    let ledger_layout = check_ledger_layout(&document.ledger_layout, cell)?;
    let (account_key, new_balance, claimed_value) =
        check_call_arguments(&document.call_arguments, &document.circuit)?;
    let check_body_path = resolve_check_body_path(path, &document.check_body_path)?;
    Ok(ValidatedMapRequest {
        profile: document.profile,
        contract: document.contract,
        circuit: document.circuit,
        transcript_ops: document.transcript_ops,
        cell,
        ledger_layout,
        account_key,
        new_balance,
        claimed_value,
        check_body_path,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn minimal_request(stated: serde_json::Value) -> serde_json::Value {
        let mut base = serde_json::json!({
            "format": MAP_REQUEST_FORMAT,
            "version": MAP_REQUEST_VERSION,
            "target": MAP_TARGET,
            "profile": MAP_PROFILE_C1,
            "contract": "MAP-READ-JS",
            "circuit": MAP_CIRCUIT_READ,
            "transcriptOps": [
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false },
                { "op": "idx", "cached": false },
                { "op": "popeq", "cached": false },
            ],
            "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 8 },
            "ledgerLayout": [
                { "cell": 0, "compactName": "balances", "descriptor": "d2" }
            ],
            "callArguments": {
                "accountKey": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                "claimedValue": "10"
            },
            "checkBodyPath": "check-body.bin",
        });
        if let (Some(map), Some(extra)) = (
            base.as_object_mut(),
            stated.as_object(),
        ) {
            for (key, value) in extra {
                map.insert(key.clone(), value.clone());
            }
        }
        base
    }

    fn insert_and_read_request() -> serde_json::Value {
        minimal_request(serde_json::json!({
            "circuit": MAP_CIRCUIT_INSERT_AND_READ,
            "transcriptOps": [
                { "op": "idx", "cached": false, "pushPath": true },
                { "op": "push" },
                { "op": "push", "storage": true },
                { "op": "ins", "cached": false, "n": 1 },
                { "op": "ins", "cached": true, "n": 1 },
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false },
                { "op": "idx", "cached": false },
                { "op": "popeq", "cached": false },
            ],
            "callArguments": {
                "accountKey": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                "newBalance": "10",
                "claimedValue": "10"
            },
        }))
    }

    fn write_request(dir: &Path, name: &str, document: serde_json::Value) -> PathBuf {
        let path = dir.join(name);
        std::fs::write(
            &path,
            serde_json::to_string(&document).expect("request must serialize"),
        )
        .expect("request must write");
        path
    }

    fn temp_dir(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("cabol-m1-map-request-{name}"));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).expect("temp dir must exist");
        dir
    }

    #[test]
    fn minimal_v2_request_validates_structurally() {
        let dir = temp_dir("accept");
        let path = write_request(&dir, "request.json", minimal_request(serde_json::json!({})));
        let validated = read_validated_map_request(&path).expect("minimal v2 validates");
        assert_eq!(validated.profile, MAP_PROFILE_C1);
        assert_eq!(validated.cell, 0);
        assert_eq!(validated.transcript_ops.len(), 4);
        assert_eq!(validated.ledger_layout.len(), 1);
        assert_eq!(validated.ledger_layout[0].compact_name, "balances");
        assert_eq!(validated.claimed_value, 10);
        assert!(validated.new_balance.is_none());
        assert_eq!(
            validated.check_body_path,
            dir.join("check-body.bin")
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn insert_and_read_request_validates_with_nine_ops() {
        let dir = temp_dir("insert-read");
        let path = write_request(&dir, "request.json", insert_and_read_request());
        let validated = read_validated_map_request(&path).expect("insert_and_read validates");
        assert_eq!(validated.circuit, MAP_CIRCUIT_INSERT_AND_READ);
        assert_eq!(validated.transcript_ops.len(), 9);
        assert_eq!(validated.new_balance, Some(10));
        assert_eq!(validated.claimed_value, 10);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn v1_format_is_dispatched_not_reinterpreted() {
        let dir = temp_dir("dispatcher");
        let path = write_request(
            &dir,
            "request.json",
            minimal_request(serde_json::json!({ "format": "cabol-midnight-replay-input" })),
        );
        let error = read_validated_map_request(&path).expect_err("v1 format must refuse");
        assert_eq!(error.code, "map-dispatcher-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn wrong_version_profile_and_target_refuse() {
        let dir = temp_dir("versions");
        for (patch, code) in [
            (serde_json::json!({ "version": 1 }), "map-request-version-unsupported"),
            (
                serde_json::json!({ "profile": "c1-bytes32-uint64-v9" }),
                "map-request-profile-unsupported",
            ),
            (
                serde_json::json!({ "target": "MIDNIGHT-ZKIR-V9" }),
                "map-request-boundary-unsupported",
            ),
        ] {
            let path = write_request(&dir, "request.json", minimal_request(patch));
            let error = read_validated_map_request(&path).expect_err("must refuse");
            assert_eq!(error.code, code);
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn empty_transcript_and_unknown_op_refuse() {
        let dir = temp_dir("transcript");
        let empty = write_request(
            &dir,
            "empty.json",
            minimal_request(serde_json::json!({ "transcriptOps": [] })),
        );
        assert_eq!(
            read_validated_map_request(&empty)
                .expect_err("empty ops must refuse")
                .code,
            "map-transcript-missing"
        );
        let ckpt = write_request(
            &dir,
            "ckpt.json",
            minimal_request(serde_json::json!({ "transcriptOps": [{ "op": "ckpt" }] })),
        );
        assert_eq!(
            read_validated_map_request(&ckpt)
                .expect_err("ckpt must refuse")
                .code,
            "map-transcript-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn absolute_parent_and_non_bin_checkbody_paths_refuse() {
        let dir = temp_dir("checkbody");
        for stated in ["/tmp/evil.bin", "../evil.bin", "sub/../../evil.bin", "check-body.json", "check-body"] {
            let path = write_request(
                &dir,
                "request.json",
                minimal_request(serde_json::json!({ "checkBodyPath": stated })),
            );
            let error = read_validated_map_request(&path).expect_err("path must refuse");
            assert_eq!(error.code, "map-checkbody-path-invalid");
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn wrong_key_width_layout_refuses() {
        let dir = temp_dir("layout");
        let path = write_request(
            &dir,
            "request.json",
            minimal_request(
                serde_json::json!({ "ledgerCellLayout": { "cell": 0, "keyWidth": 16, "valueWidth": 8 } }),
            ),
        );
        assert_eq!(
            read_validated_map_request(&path)
                .expect_err("width must refuse")
                .code,
            "map-layout-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn unordered_or_coverless_ledger_layout_refuses() {
        let dir = temp_dir("layout-order");
        let unordered = write_request(
            &dir,
            "unordered.json",
            minimal_request(serde_json::json!({ "ledgerLayout": [
                { "cell": 1, "compactName": "other", "descriptor": "d9" },
                { "cell": 0, "compactName": "balances", "descriptor": "d2" },
            ] })),
        );
        assert_eq!(
            read_validated_map_request(&unordered)
                .expect_err("order matters")
                .code,
            "map-layout-malformed"
        );
        let coverless = write_request(
            &dir,
            "coverless.json",
            minimal_request(serde_json::json!({ "ledgerLayout": [
                { "cell": 1, "compactName": "other", "descriptor": "d9" },
            ] })),
        );
        assert_eq!(
            read_validated_map_request(&coverless)
                .expect_err("layout must cover the cell")
                .code,
            "map-layout-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn malformed_call_arguments_refuse() {
        let dir = temp_dir("callargs");
        // Short key.
        let short_key = write_request(
            &dir,
            "short.json",
            minimal_request(serde_json::json!({ "callArguments": {
                "accountKey": "00ff",
                "claimedValue": "10"
            } })),
        );
        assert_eq!(
            read_validated_map_request(&short_key)
                .expect_err("short key must refuse")
                .code,
            "map-callargs-malformed"
        );
        // newBalance on a read circuit.
        let stray_write = write_request(
            &dir,
            "stray.json",
            minimal_request(serde_json::json!({ "callArguments": {
                "accountKey": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                "newBalance": "10",
                "claimedValue": "10"
            } })),
        );
        assert_eq!(
            read_validated_map_request(&stray_write)
                .expect_err("stray newBalance must refuse")
                .code,
            "map-callargs-malformed"
        );
        // Claim/write mismatch on insert_and_read.
        let mismatch = write_request(
            &dir,
            "mismatch.json",
            minimal_request(serde_json::json!({
                "circuit": MAP_CIRCUIT_INSERT_AND_READ,
                "callArguments": {
                    "accountKey": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                    "newBalance": "10",
                    "claimedValue": "11"
                }
            })),
        );
        assert_eq!(
            read_validated_map_request(&mismatch)
                .expect_err("mismatched claim must refuse")
                .code,
            "map-callargs-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn unknown_fields_refuse_strictly() {
        let dir = temp_dir("strict");
        let path = write_request(
            &dir,
            "request.json",
            minimal_request(serde_json::json!({ "selfEnrolledDigest": "ab".repeat(32) })),
        );
        assert!(
            read_validated_map_request(&path).is_err(),
            "self-enrolled fields must not parse"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }
}
