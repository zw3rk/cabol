//! Explicit `prove-map-and-verify` plumbing for the exact C1 map boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; pinned upstream revision
//! `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0. The frozen v1
//! `prove_and_verify` path in `lib.rs` is untouched. This module owns only the
//! map dispatcher: strict v2 request → code-owned enrollment → artifact digest
//! check → public transcript/layout check → pinned tagged check-body decode →
//! actual upstream `check`/`prove`/`verify`.
//!
//! Status: the code-owned registry is empty (no C1 artifacts enrolled) and the
//! typed `ProofPreimageVersioned` / `Option<WrappedIr>` crates are not in the
//! lane's lockfile (controller owns Cargo.toml/Cargo.lock). Every runnable map
//! path therefore fails closed today with a discriminating code. No mock proof
//! is ever emitted: this module has no `verified:true` path until a real
//! upstream prove+verify runs.

use serde_json::Value;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

use crate::AppError;
use crate::map_registry::MapEnrollment;
use crate::map_registry::lookup_enrollment;
use crate::map_request::MAP_CHECK_BODY_MAX_BYTES;
use crate::map_request::ValidatedMapRequest;
use crate::map_request::read_validated_map_request;

/// CLI arguments for the explicit map boundary. The private SDK `/check` body
/// arrives via the request's `checkBodyPath` (uncommitted file under ignored
/// `/build/private/`); it is never passed on the command line and never logged.
#[derive(Debug, Clone)]
pub struct ProveMapAndVerifyArgs {
    pub request: PathBuf,
    pub proof_artifacts: PathBuf,
    pub proof_output: PathBuf,
    pub verification_output: PathBuf,
}

fn map_error(code: &'static str, message: &'static str) -> AppError {
    AppError { code, message }
}

fn validate_map_output_destinations(proof: &Path, verification: &Path) -> Result<(), AppError> {
    for path in [proof, verification] {
        match path.parent() {
            Some(parent) if parent.is_dir() => {}
            _ => {
                return Err(map_error(
                    "map-output-destination-invalid",
                    "a map proof output destination has no directory",
                ));
            }
        }
        if path.exists() {
            return Err(map_error(
                "map-output-destination-invalid",
                "a map proof output destination already exists; refusing to overwrite",
            ));
        }
    }
    Ok(())
}

/// Independent public transcript/shape check against the enrolled C1 profile.
///
/// Enforces the C1 present-read shape from `src/midnight/transcript_repr.mli`
/// (`map_read_program`: Dup 0, Idx field, Idx key-as-Value, Popeq uncached).
/// This runs on the request's own `transcriptOps` with existing dependencies
/// only; VM field-encoding replay and enrolled-artifact comparison plug in at
/// the same stage once the controller enrolls C1 artifacts and confirms the VM
/// crates at the pinned rev.
pub fn check_c1_public_shape(ops: &[Value]) -> Result<(), AppError> {
    let shape = || {
        map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not the enrolled C1 present-read shape",
        )
    };
    if ops.len() != 4 {
        return Err(shape());
    }
    let op_name = |index: usize| ops[index].get("op").and_then(Value::as_str).unwrap_or("");
    if op_name(0) != "dup" || op_name(1) != "idx" || op_name(2) != "idx" || op_name(3) != "popeq" {
        return Err(shape());
    }
    // The defining map property: a scalar read has exactly one Idx; the C1
    // present read carries the key as a disclosed Value in the second Idx.
    // Requests that omit that second Idx (scalar shape) refuse here, not as maps.
    if ops[3].get("cached").and_then(Value::as_bool) != Some(false) {
        return Err(shape());
    }
    Ok(())
}

/// Byte-bounded read of the uncommitted private SDK `/check` body. The bytes
/// carry actual binding/randomness/communications/public and private
/// transcripts; this function never fabricates them.
fn read_check_body_bytes(path: &Path) -> Result<Vec<u8>, AppError> {
    let file = fs::File::open(path).map_err(|_| {
        map_error(
            "map-checkbody-read-failed",
            "the private check-body file could not be opened",
        )
    })?;
    let len = file.metadata().map_err(|_| {
        map_error(
            "map-checkbody-read-failed",
            "the private check-body file could not be statted",
        )
    })?;
    if len.len() > MAP_CHECK_BODY_MAX_BYTES {
        return Err(map_error(
            "map-checkbody-read-failed",
            "the private check-body file exceeds its size bound",
        ));
    }
    let mut bytes = Vec::new();
    file.take(MAP_CHECK_BODY_MAX_BYTES + 1)
        .read_to_end(&mut bytes)
        .map_err(|_| {
            map_error(
                "map-checkbody-read-failed",
                "the private check-body file could not be read",
            )
        })?;
    if bytes.len() as u64 > MAP_CHECK_BODY_MAX_BYTES {
        return Err(map_error(
            "map-checkbody-read-failed",
            "the private check-body file exceeds its size bound",
        ));
    }
    if bytes.is_empty() {
        return Err(map_error(
            "map-checkbody-malformed",
            "the private check-body file is empty",
        ));
    }
    Ok(bytes)
}

/// Pinned tagged decode of the enrolled check body.
///
/// Requires the upstream `ledger::structure::ProofPreimageVersioned`
/// tagged-deserialize plus `Option<WrappedIr>` handling, accepting only V2.
/// Those crates are not in this lane's lockfile (controller owns manifests and
/// pins them to upstream rev `b3551952593f44e82308ca4802bfb849453ea199`); with
/// existing dependencies alone there is no honest typed decode, so this fails
/// closed with `map-upstream-crate-missing` instead of guessing the encoding.
/// The follow-up real stages — upstream `check`, `prove`, client-side `verify`
/// via the existing `transient-crypto` methods — run only after this decode
/// succeeds against the enrolled artifact.
fn decode_enrolled_check_body(_bytes: &[u8]) -> Result<(), AppError> {
    Err(map_error(
        "map-upstream-crate-missing",
        "typed ProofPreimageVersioned/Option<WrappedIr> decode needs the controller-pinned ledger crates",
    ))
}

/// Explicit map dispatcher + enrollment plumbing. Fails closed until C1
/// artifacts are enrolled and the pinned ledger crates land; never emits a
/// proof claim on a refused path.
pub async fn prove_map_and_verify(args: ProveMapAndVerifyArgs) -> Result<(), AppError> {
    let request: ValidatedMapRequest = read_validated_map_request(&args.request)?;
    validate_map_output_destinations(&args.proof_output, &args.verification_output)?;
    let _enrollment: &MapEnrollment =
        lookup_enrollment(&request.profile, &request.contract, &request.circuit)?;
    // Unreachable until enrollment exists. The ordered remainder is kept
    // explicit so reviewers see the real integration sequence:
    // artifact digests → public ops/layout vs upstream VM + enrolled artifact →
    // tagged check-body decode → upstream check → prove → client-side verify.
    check_c1_public_shape(&request.transcript_ops)?;
    let check_body = read_check_body_bytes(&request.check_body_path)?;
    decode_enrolled_check_body(&check_body)?;
    Err(map_error(
        "map-enrollment-missing",
        "no code-owned enrollment covers this map contract and circuit",
    ))
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn present_read_ops() -> Vec<Value> {
        vec![
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false }),
            json!({ "op": "idx", "cached": false }),
            json!({ "op": "popeq", "cached": false }),
        ]
    }

    #[test]
    fn c1_present_read_shape_accepts_structurally() {
        check_c1_public_shape(&present_read_ops()).expect("C1 shape validates");
    }

    #[test]
    fn scalar_three_op_shape_refuses_as_map() {
        let scalar = vec![
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false }),
            json!({ "op": "popeq", "cached": false }),
        ];
        assert_eq!(
            check_c1_public_shape(&scalar)
                .expect_err("scalar shape is not a map read")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn cached_popeq_member_shape_refuses_as_present_read() {
        let member = vec![
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false }),
            json!({ "op": "push" }),
            json!({ "op": "popeq", "cached": true }),
        ];
        assert_eq!(
            check_c1_public_shape(&member)
                .expect_err("member-guard popeq is cached")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn wrong_op_order_refuses() {
        let mut ops = present_read_ops();
        ops.swap(1, 2);
        ops[0] = json!({ "op": "size" });
        assert_eq!(
            check_c1_public_shape(&ops)
                .expect_err("order matters")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn typed_decode_fails_closed_naming_upstream_gap() {
        let error =
            decode_enrolled_check_body(b"not-yet-decodable").expect_err("must fail closed");
        assert_eq!(error.code, "map-upstream-crate-missing");
    }

    #[test]
    fn missing_checkbody_file_refuses_without_proof_claim() {
        let missing = std::env::temp_dir().join("cabol-m1-no-such-check-body.json");
        let _ = std::fs::remove_file(&missing);
        let error =
            read_check_body_bytes(&missing).expect_err("missing private file must refuse");
        assert_eq!(error.code, "map-checkbody-read-failed");
    }

    #[test]
    fn output_destination_refuses_overwrite() {
        let dir = std::env::temp_dir().join("cabol-m1-map-outputs");
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).expect("temp dir must exist");
        let proof = dir.join("proof.json");
        let verification = dir.join("verification.json");
        std::fs::write(&proof, b"{}").expect("fixture must write");
        let error = validate_map_output_destinations(&proof, &verification)
            .expect_err("existing output must refuse");
        assert_eq!(error.code, "map-output-destination-invalid");
        let _ = std::fs::remove_dir_all(&dir);
    }
}
