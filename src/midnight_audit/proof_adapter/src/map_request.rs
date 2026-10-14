//! Explicit strict map request (v2) for the C1 Bytes32/Uint64 boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2 (E4 map boundary); brief pins upstream
//! revision `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0, serialized
//! IR 2.0. This module is additive: the frozen v1 `prove-and-verify` contract
//! in `lib.rs` is unchanged. Actual C1 artifacts are not enrolled yet, so every
//! validated request still fails closed downstream in `map_registry` /
//! `map_adapter`. No artifact hashes are invented here.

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
/// Bound on the uncommitted private SDK `/check` body file.
pub const MAP_CHECK_BODY_MAX_BYTES: u64 = 16 * 1024 * 1024;

/// Key/value widths of the exact C1 profile.
pub const MAP_KEY_WIDTH_BYTES: usize = 32;
pub const MAP_VALUE_WIDTH_BYTES: usize = 8;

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
    check_body_path: String,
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
/// directory: no absolute paths, no parent escapes. The file itself stays
/// uncommitted under git-ignored `/build/private/`; only the reference travels
/// in the request.
fn resolve_check_body_path(request_file: &Path, stated: &str) -> Result<PathBuf, AppError> {
    let relative = Path::new(stated);
    if relative.is_absolute()
        || relative
            .components()
            .any(|c| matches!(c, Component::ParentDir))
    {
        return Err(map_error(
            "map-checkbody-path-invalid",
            "the check-body path is not request-dir-relative",
        ));
    }
    if stated.is_empty() {
        return Err(map_error(
            "map-checkbody-path-invalid",
            "the check-body path is empty",
        ));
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
    let check_body_path = resolve_check_body_path(path, &document.check_body_path)?;
    Ok(ValidatedMapRequest {
        profile: document.profile,
        contract: document.contract,
        circuit: document.circuit,
        transcript_ops: document.transcript_ops,
        cell,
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
            "contract": "LEDGER-MAP-LOOKUP",
            "circuit": "lookup",
            "transcriptOps": [
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false },
                { "op": "idx", "cached": false },
                { "op": "popeq", "cached": false },
            ],
            "ledgerCellLayout": { "cell": 1, "keyWidth": 32, "valueWidth": 8 },
            "checkBodyPath": "check-body.json",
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
    fn minimal_v2_request_validates structurally() {
        let dir = temp_dir("accept");
        let path = write_request(&dir, "request.json", minimal_request(serde_json::json!({})));
        let validated = read_validated_map_request(&path).expect("minimal v2 validates");
        assert_eq!(validated.profile, MAP_PROFILE_C1);
        assert_eq!(validated.cell, 1);
        assert_eq!(validated.transcript_ops.len(), 4);
        assert_eq!(
            validated.check_body_path,
            dir.join("check-body.json")
        );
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
    fn absolute_and_parent_checkbody_paths_refuse() {
        let dir = temp_dir("checkbody");
        for stated in ["/tmp/evil.json", "../evil.json", "sub/../../evil.json"] {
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
                serde_json::json!({ "ledgerCellLayout": { "cell": 1, "keyWidth": 16, "valueWidth": 8 } }),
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
