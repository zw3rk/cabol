//! CABOL in-process Midnight proof runner (0.7.0).
//!
//! Honors the frozen `midnight-proof-runner prove-and-verify` CLI contract
//! against the pinned upstream snapshot (b355195, ledger-8, zkir 2.1.0).
//! Supports exactly the certified `PURE-HASH-COMMITMENT` / `commit` proof
//! boundary; anything else fails closed with a machine-readable error.
//!
//! Provenance and pin record:
//! `lode/critical-review/zkir-proof-runner-adapter-2026-09-29/EVIDENCE.md`.
//! Supersedes the archived 0.6.x request-format adapter on branch
//! `feature/midnight-zkir-field-vector-index` (different CLI shape,
//! toy-only boundaries, unpublished envelope).

use base_crypto::data_provider::{FetchMode, MidnightDataProvider, OutputMode};
use base_crypto::hash::persistent_hash;
use midnight_zkir::IrSource;
use rand::distributions::{Distribution, Standard};
use rand::rngs::OsRng;
use serde::Deserialize;
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::borrow::Cow;
use std::fs;
use std::io::{self, Cursor, Read, Write};
use std::path::{Path, PathBuf};
use transient_crypto::curve::Fr;
use transient_crypto::hash::transient_commit;
use transient_crypto::proofs::{
    KeyLocation, PARAMS_VERIFIER, ProofPreimage, ProvingKeyMaterial, Resolver, VerifierKey,
};
use transient_crypto::repr::{FieldRepr, FromFieldRepr};

pub mod map_adapter;
pub mod map_registry;
pub mod map_request;
pub mod shootout;

pub const SELECTED_SOURCE_REF: &str = "b3551952593f44e82308ca4802bfb849453ea199";
pub const SELECTED_ZKIR_VERSION: &str = "2.1.0";
pub const SELECTED_LEDGER_LINE: &str = "8";
pub const TARGET: &str = "MIDNIGHT-ZKIR-V1";

const REPLAY_INPUT_FORMAT: &str = "cabol-midnight-replay-input";
const ERROR_FORMAT: &str = "cabol-midnight-proof-adapter-error";
const SUMMARY_FORMAT: &str = "cabol-midnight-proof-adapter-run-summary";
const SRS_PARAMS_ENV_VAR: &str = "CABOL_MIDNIGHT_SRS_PARAMS";

const COMMIT_CONTRACT: &str = "PURE-HASH-COMMITMENT";
const COMMIT_CIRCUIT: &str = "commit";
const COMMIT_BACKEND_MODE: &str = "official-direct-zkir";
const COMMIT_ENTRY_ARGUMENT: &str = "passing_secret";
const COMMIT_SECRET_BYTES: usize = 32;
const COMMIT_KEY_LOCATION: &str = "commit";

// Certified artifacts: Item 1 dossier digests, re-verified from the live
// audit out dir. Only these digests tie the nominal (contract, circuit)
// pair to the circuit that actually constrains it. Re-certify (and bump
// this adapter) if the circuit is ever re-emitted.
const COMMIT_BZKIR_SHA256: &str =
    "915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66";
const COMMIT_PROVER_KEY_SHA256: &str =
    "45695a20d2bb7d85843329cb9050e198b7f4670ac537ae573338f340fc71951d";
const COMMIT_VERIFIER_KEY_SHA256: &str =
    "873cd0a65dc702459417a9fee908b4267d18f14725fd7a078e3b91cdda6be1e5";
const COMMIT_ZKIR_TEXT_SHA256: &str =
    "d7f8d21a38f4533bfc3a0305730d9efd4bedbba770af8e188561d3ea51deedf6";

// Certified circuit shape, read off the certified .zkir text. Structural
// checks below enforce every one of these; any drift is a loud boundary
// error, never a silent reinterpretation.
const COMMIT_ZKIR_MAJOR: u64 = 2;
const COMMIT_ZKIR_MINOR: u64 = 1;
const COMMIT_NUM_INPUTS: usize = 2;
const COMMIT_INSTRUCTION_COUNT: usize = 17;
const COMMIT_DECLARE_COUNT: usize = 2;
const COMMIT_PERSISTENT_HASH_COUNT: usize = 1;
const COMMIT_HASH_ALIGNMENT: &[(u64, usize)] = &[(10, 1), (32, 2)];
const COMMIT_PI_SKIP_COUNT: usize = 1;
const COMMIT_PI_SKIP_COVER: u64 = 2;
const COMMIT_OUTPUT_COUNT: usize = 2;
const COMMIT_HASH_FIELD_COUNT: usize = 2;
const COMMIT_RETURN_BYTES: usize = 32;
const COMMIT_RETURN_TYPE: &str = "Bytes<32>";

const REPLAY_INPUT_MAX_BYTES: u64 = 1024 * 1024;
const PROOF_INDEX_MAX_BYTES: u64 = 16 * 1024 * 1024;
const ZKIR_TEXT_MAX_BYTES: u64 = 1024 * 1024;
const BZKIR_MAX_BYTES: u64 = 64 * 1024 * 1024;
const PROVER_KEY_MAX_BYTES: u64 = 256 * 1024 * 1024;
const VERIFIER_KEY_MAX_BYTES: u64 = 64 * 1024 * 1024;

/// The binding input and the communications commitment always lead the
/// public statement vector; the circuit's own public inputs follow them.
const PUBLIC_STATEMENT_PREFIX_FIELDS: usize = 2;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AppError {
    pub code: &'static str,
    pub message: &'static str,
}

impl AppError {
    fn new(code: &'static str, message: &'static str) -> Self {
        Self { code, message }
    }

    pub fn invalid_cli() -> Self {
        Self::new(
            "cli-arguments-invalid",
            "command-line arguments are invalid",
        )
    }

    pub fn internal_panic() -> Self {
        Self::new(
            "adapter-internal-panic",
            "the proof adapter terminated an internally panicking operation",
        )
    }
}

type AppResult<T> = Result<T, AppError>;

pub fn error_value(error: &AppError) -> Value {
    serde_json::json!({
        "format": ERROR_FORMAT,
        "version": 1,
        "code": error.code,
        "message": error.message,
    })
}

pub fn emit_error(error: &AppError) {
    let value = error_value(error);
    let mut stderr = io::stderr().lock();
    let _ = serde_json::to_writer(&mut stderr, &value);
    let _ = writeln!(stderr);
}

#[derive(Debug, Clone)]
pub struct ProveAndVerifyArgs {
    pub midnight_abi: PathBuf,
    pub proof_artifacts: PathBuf,
    pub replay_input: PathBuf,
    pub proof_output: PathBuf,
    pub verification_output: PathBuf,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields, rename_all = "camelCase")]
struct ReplayEntryValue {
    bytes_hex: String,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields, rename_all = "camelCase")]
struct ReplayEntryArgument {
    compact_name: String,
    value: ReplayEntryValue,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields, rename_all = "camelCase")]
struct ReplayInput {
    format: String,
    version: u8,
    target: String,
    contract: String,
    backend_mode: String,
    circuit: String,
    entry_arguments: Vec<ReplayEntryArgument>,
    ledger_snapshots: Vec<Value>,
    witness_returns: Vec<Value>,
}

/// The validated commit proof boundary: the nominal pair plus the secret.
#[derive(Debug)]
struct CommitBoundary {
    circuit: String,
    secret: [u8; COMMIT_SECRET_BYTES],
}

fn read_bounded(path: &Path, cap: u64, code: &'static str) -> AppResult<Vec<u8>> {
    let file = fs::File::open(path)
        .map_err(|_| AppError::new(code, "a required input file could not be opened"))?;
    let len = file
        .metadata()
        .map_err(|_| AppError::new(code, "a required input file could not be statted"))?
        .len();
    if len > cap {
        return Err(AppError::new(
            code,
            "a required input file exceeds its size bound",
        ));
    }
    let mut bytes = Vec::new();
    file.take(cap + 1)
        .read_to_end(&mut bytes)
        .map_err(|_| AppError::new(code, "a required input file could not be read"))?;
    if bytes.len() as u64 > cap {
        return Err(AppError::new(
            code,
            "a required input file exceeds its size bound",
        ));
    }
    Ok(bytes)
}

fn sha256_hex(bytes: &[u8]) -> String {
    let mut hasher = Sha256::new();
    hasher.update(bytes);
    hex::encode(hasher.finalize())
}

fn md5_hex(bytes: &[u8]) -> String {
    use md5::Digest as _;
    format!("{:x}", md5::Md5::digest(bytes))
}

fn parse_json(bytes: &[u8], code: &'static str) -> AppResult<Value> {
    serde_json::from_slice(bytes)
        .map_err(|_| AppError::new(code, "a required input file is not valid JSON"))
}

fn json_str<'a>(value: &'a Value, key: &str, code: &'static str) -> AppResult<&'a str> {
    value
        .get(key)
        .and_then(Value::as_str)
        .ok_or(AppError::new(code, "a required JSON string field is missing"))
}

fn json_u64(value: &Value, key: &str, code: &'static str) -> AppResult<u64> {
    value
        .get(key)
        .and_then(Value::as_u64)
        .ok_or(AppError::new(code, "a required JSON integer field is missing"))
}

fn json_bool(value: &Value, key: &str, code: &'static str) -> AppResult<bool> {
    value
        .get(key)
        .and_then(Value::as_bool)
        .ok_or(AppError::new(code, "a required JSON boolean field is missing"))
}

fn json_obj<'a>(value: &'a Value, key: &str, code: &'static str) -> AppResult<&'a Value> {
    value
        .get(key)
        .filter(|v| v.is_object())
        .ok_or(AppError::new(code, "a required JSON object field is missing"))
}

fn json_arr<'a>(value: &'a Value, key: &str, code: &'static str) -> AppResult<&'a Vec<Value>> {
    value
        .get(key)
        .and_then(Value::as_array)
        .ok_or(AppError::new(code, "a required JSON array field is missing"))
}

fn read_replay_input(path: &Path) -> AppResult<ReplayInput> {
    let bytes = read_bounded(path, REPLAY_INPUT_MAX_BYTES, "replay-input-read-failed")?;
    serde_json::from_slice(&bytes).map_err(|_| {
        AppError::new(
            "replay-input-parse-failed",
            "the replay input is not a valid v1 replay-input document",
        )
    })
}

fn validate_commit_boundary(replay: &ReplayInput) -> AppResult<CommitBoundary> {
    if replay.format != REPLAY_INPUT_FORMAT
        || replay.version != 1
        || replay.target != TARGET
        || replay.backend_mode != COMMIT_BACKEND_MODE
    {
        return Err(AppError::new(
            "replay-input-contract-mismatch",
            "the replay input is not an official-direct-zkir MIDNIGHT-ZKIR-V1 v1 document",
        ));
    }
    if replay.contract != COMMIT_CONTRACT || replay.circuit != COMMIT_CIRCUIT {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "contract and circuit must select the certified commit proof boundary",
        ));
    }
    if !replay.ledger_snapshots.is_empty() || !replay.witness_returns.is_empty() {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "the commit boundary carries no ledger snapshots or witness returns",
        ));
    }
    if replay.entry_arguments.len() != 1 {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "the commit boundary carries exactly one entry argument",
        ));
    }
    let argument = &replay.entry_arguments[0];
    if argument.compact_name != COMMIT_ENTRY_ARGUMENT {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "the commit boundary entry argument must be passing_secret",
        ));
    }
    let secret = hex::decode(argument.value.bytes_hex.trim()).map_err(|_| {
        AppError::new(
            "replay-input-entry-malformed",
            "the passing_secret bytesHex does not decode",
        )
    })?;
    if secret.len() != COMMIT_SECRET_BYTES {
        return Err(AppError::new(
            "replay-input-entry-malformed",
            "passing_secret must be exactly 32 bytes",
        ));
    }
    let mut fixed = [0u8; COMMIT_SECRET_BYTES];
    fixed.copy_from_slice(&secret);
    Ok(CommitBoundary {
        circuit: replay.circuit.clone(),
        secret: fixed,
    })
}

struct VerifiedArtifacts {
    bzkir: Vec<u8>,
    prover_key: Vec<u8>,
    verifier_key: Vec<u8>,
    zkir_text: Vec<u8>,
}

fn resolve_index_path(out_dir: &Path, stated: &str) -> AppResult<PathBuf> {
    let relative = Path::new(stated);
    if relative.is_absolute()
        || relative
            .components()
            .any(|c| matches!(c, std::path::Component::ParentDir))
    {
        return Err(AppError::new(
            "proof-index-path-invalid",
            "a proof-index artifact path is not out-dir-relative",
        ));
    }
    Ok(out_dir.join(relative))
}

fn read_verified_index_artifact(
    row: &Value,
    key: &str,
    out_dir: &Path,
    cap: u64,
    certified_sha256: &str,
    expected_generation_status: &str,
) -> AppResult<Vec<u8>> {
    let entry = json_obj(row, key, "proof-index-artifact-missing")?;
    let stated_path = json_str(entry, "path", "proof-index-artifact-missing")?;
    let byte_length = json_u64(entry, "byteLength", "proof-index-artifact-missing")? as usize;
    let stated_md5 = json_str(entry, "contentDigest", "proof-index-artifact-missing")?;
    let algorithm = json_str(entry, "digestAlgorithm", "proof-index-artifact-missing")?;
    if algorithm != "md5" {
        return Err(AppError::new(
            "proof-index-artifact-digest-mismatch",
            "a proof-index artifact names an unverifiable digest algorithm",
        ));
    }
    if !json_bool(entry, "present", "proof-index-artifact-missing")?
        || !json_bool(entry, "trustedForCurrentCompile", "proof-index-artifact-missing")?
        || json_bool(entry, "stale", "proof-index-artifact-missing")?
        || json_str(entry, "generationStatus", "proof-index-artifact-missing")?
            != expected_generation_status
    {
        return Err(AppError::new(
            "proof-index-artifact-untrusted",
            "a proof-index artifact is not trusted for the current compile",
        ));
    }
    let path = resolve_index_path(out_dir, stated_path)?;
    let bytes = read_bounded(&path, cap, "proof-index-artifact-read-failed")?;
    if bytes.len() != byte_length || md5_hex(&bytes) != stated_md5 {
        return Err(AppError::new(
            "proof-index-artifact-digest-mismatch",
            "a proof-index artifact does not match its recorded digest",
        ));
    }
    if sha256_hex(&bytes) != certified_sha256 {
        return Err(AppError::new(
            "adapter-certified-artifact-mismatch",
            "an artifact is not the certified commit-circuit artifact",
        ));
    }
    Ok(bytes)
}

fn resolve_commit_artifacts(
    index: &Value,
    boundary: &CommitBoundary,
    out_dir: &Path,
) -> AppResult<VerifiedArtifacts> {
    let artifacts = json_obj(
        index,
        "officialDirectProofArtifacts",
        "proof-index-circuit-missing",
    )?;
    let circuits = json_arr(artifacts, "circuits", "proof-index-circuit-missing")?;
    let row = circuits
        .iter()
        .filter(|row| row.is_object())
        .find(|row| {
            row.get("circuit")
                .and_then(Value::as_str)
                .is_some_and(|name| name == boundary.circuit)
        })
        .ok_or(AppError::new(
            "proof-index-circuit-missing",
            "the proof index names no artifact row for the replay circuit",
        ))?;
    let bzkir = read_verified_index_artifact(
        row,
        "binaryZkir",
        out_dir,
        BZKIR_MAX_BYTES,
        COMMIT_BZKIR_SHA256,
        "generated-current",
    )?;
    let prover_key = read_verified_index_artifact(
        row,
        "proverKey",
        out_dir,
        PROVER_KEY_MAX_BYTES,
        COMMIT_PROVER_KEY_SHA256,
        "generated-current",
    )?;
    let verifier_key = read_verified_index_artifact(
        row,
        "verifierKey",
        out_dir,
        VERIFIER_KEY_MAX_BYTES,
        COMMIT_VERIFIER_KEY_SHA256,
        "generated-current",
    )?;
    // The text ZKIR is serializer-promoted, not proof-tool-generated.
    let zkir_text = read_verified_index_artifact(
        row,
        "textZkir",
        out_dir,
        ZKIR_TEXT_MAX_BYTES,
        COMMIT_ZKIR_TEXT_SHA256,
        "promoted-current",
    )?;
    check_return_boundary(index, boundary)?;
    Ok(VerifiedArtifacts {
        bzkir,
        prover_key,
        verifier_key,
        zkir_text,
    })
}

/// Defense in depth: the adapter emits a 32-byte hash digest as the return
/// value, so the proof index must actually expect `Bytes<32>` for this
/// circuit. CABOL re-validates the emitted value; this fails fast with
/// adapter-side evidence if the contract ever drifts.
fn check_return_boundary(index: &Value, boundary: &CommitBoundary) -> AppResult<()> {
    let runner = json_obj(
        index,
        "officialDirectProofRunner",
        "proof-index-circuit-missing",
    )?;
    let contract = json_obj(
        runner,
        "proofRunnerOutputContract",
        "proof-index-circuit-missing",
    )?;
    let circuits = json_arr(contract, "circuits", "proof-index-circuit-missing")?;
    let row = circuits
        .iter()
        .filter(|row| row.is_object())
        .find(|row| {
            row.get("compactName")
                .and_then(Value::as_str)
                .is_some_and(|name| name == boundary.circuit)
        })
        .ok_or(AppError::new(
            "proof-index-circuit-missing",
            "the proof index names no output row for the replay circuit",
        ))?;
    if !row
        .get("returnValuePresent")
        .and_then(Value::as_bool)
        .unwrap_or(false)
    {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "the commit boundary must present a return value",
        ));
    }
    let expected = json_obj(row, "returnValue", "proof-index-circuit-missing")?;
    let return_type = json_str(expected, "returnType", "proof-index-circuit-missing")?;
    let return_len = json_u64(
        expected,
        "returnExactByteLength",
        "proof-index-circuit-missing",
    )? as usize;
    if return_type != COMMIT_RETURN_TYPE || return_len != COMMIT_RETURN_BYTES {
        return Err(AppError::new(
            "request-boundary-unsupported",
            "the commit boundary return value must be Bytes<32>",
        ));
    }
    Ok(())
}

/// Parses the certified .zkir text, enforces the certified circuit shape,
/// and returns the persistent-hash domain-separation bytes derived from the
/// circuit's own `load_imm` table (never hardcoded).
fn analyze_commit_circuit(zkir_text: &[u8]) -> AppResult<Vec<u8>> {
    let document = parse_json(zkir_text, "circuit-analysis-failed")?;
    let unsupported = || {
        AppError::new(
            "circuit-boundary-unsupported",
            "the .zkir text is not the certified commit circuit shape",
        )
    };
    let version = document.get("version").ok_or_else(unsupported)?;
    if json_u64(version, "major", "circuit-analysis-failed").map_err(|_| unsupported())?
        != COMMIT_ZKIR_MAJOR
        || json_u64(version, "minor", "circuit-analysis-failed").map_err(|_| unsupported())?
            != COMMIT_ZKIR_MINOR
    {
        return Err(unsupported());
    }
    if !document
        .get("do_communications_commitment")
        .and_then(Value::as_bool)
        .unwrap_or(false)
    {
        return Err(unsupported());
    }
    if document.get("num_inputs").and_then(Value::as_u64).unwrap_or(0) as usize
        != COMMIT_NUM_INPUTS
    {
        return Err(unsupported());
    }
    let instructions = document
        .get("instructions")
        .and_then(Value::as_array)
        .ok_or_else(unsupported)?;
    if instructions.len() != COMMIT_INSTRUCTION_COUNT {
        return Err(unsupported());
    }
    // Index `load_imm` values and `copy` aliases by the variable they
    // define, mirroring VM memory layout: the two inputs occupy vars 0-1,
    // most ops push exactly one variable, `persistent_hash` pushes exactly
    // two (a 32-byte digest is two fields), and the assertion/observation
    // ops push none.
    let mut immediates: Vec<Option<Vec<u8>>> = vec![None; COMMIT_NUM_INPUTS];
    let mut copy_source: Vec<Option<u64>> = vec![None; COMMIT_NUM_INPUTS];
    let mut declares: Vec<u64> = Vec::new();
    let mut hashes: Vec<&Value> = Vec::new();
    let mut skips: Vec<&Value> = Vec::new();
    let mut outputs = 0usize;
    for instruction in instructions {
        let op = instruction
            .get("op")
            .and_then(Value::as_str)
            .ok_or_else(unsupported)?;
        let pushes = match op {
            "constrain_bits" | "constrain_eq" | "constrain_to_boolean" | "assert"
            | "declare_pub_input" | "pi_skip" | "output" => 0,
            "persistent_hash" => COMMIT_HASH_FIELD_COUNT,
            _ => 1,
        };
        if op == "load_imm" {
            let imm = instruction
                .get("imm")
                .and_then(Value::as_str)
                .ok_or_else(unsupported)?;
            let bytes = hex::decode(imm).map_err(|_| unsupported())?;
            immediates.push(Some(bytes));
            copy_source.push(None);
        } else {
            if op == "copy" {
                let source = instruction
                    .get("var")
                    .and_then(Value::as_u64)
                    .ok_or_else(unsupported)?;
                if source as usize >= immediates.len() {
                    return Err(unsupported());
                }
                immediates.push(None);
                copy_source.push(Some(source));
            } else {
                for _ in 0..pushes {
                    immediates.push(None);
                    copy_source.push(None);
                }
            }
        }
        match op {
            "declare_pub_input" => declares.push(
                instruction
                    .get("var")
                    .and_then(Value::as_u64)
                    .ok_or_else(unsupported)?,
            ),
            "persistent_hash" => hashes.push(instruction),
            "pi_skip" => skips.push(instruction),
            "output" => outputs += 1,
            _ => {}
        }
    }
    // Resolve one variable through `copy` aliases to its ultimate source.
    let resolve_alias = |mut var: usize| -> Option<usize> {
        let mut hops = 0usize;
        while hops <= immediates.len() {
            match copy_source.get(var).and_then(|entry| *entry) {
                Some(source) => {
                    var = source as usize;
                    hops += 1;
                }
                None => return Some(var),
            }
        }
        None
    };
    if declares.len() != COMMIT_DECLARE_COUNT || declares != vec![0, 1] {
        return Err(unsupported());
    }
    if hashes.len() != COMMIT_PERSISTENT_HASH_COUNT {
        return Err(unsupported());
    }
    if skips.len() != COMMIT_PI_SKIP_COUNT {
        return Err(unsupported());
    }
    if outputs != COMMIT_OUTPUT_COUNT {
        return Err(unsupported());
    }
    let skip = skips[0];
    if skip.get("count").and_then(Value::as_u64).unwrap_or(0) != COMMIT_PI_SKIP_COVER {
        return Err(unsupported());
    }
    // The skip guard must be a constant-true immediate: only then is the
    // op an assertion (skip `None`) rather than a real skip.
    let guard_var = skip.get("guard").and_then(Value::as_u64);
    match guard_var {
        Some(var) => {
            let bytes = immediates
                .get(var as usize)
                .and_then(|entry| entry.as_ref())
                .ok_or_else(unsupported)?;
            if Fr::from_le_bytes(bytes).is_none_or(|field| field != Fr::from(1)) {
                return Err(unsupported());
            }
        }
        None => return Err(unsupported()),
    }
    // The hash alignment must be exactly [bytes(10), bytes(32)] over three
    // input variables; the separator is whatever the first input's immediate
    // carries (derived, not hardcoded).
    let hash = hashes[0];
    let alignment = hash
        .get("alignment")
        .and_then(Value::as_array)
        .ok_or_else(unsupported)?;
    if alignment.len() != COMMIT_HASH_ALIGNMENT.len() {
        return Err(unsupported());
    }
    for (atom, (length, _fields)) in alignment.iter().zip(COMMIT_HASH_ALIGNMENT.iter()) {
        let tag = atom.get("tag").and_then(Value::as_str).unwrap_or("");
        let value = atom.get("value").ok_or_else(unsupported)?;
        let value_tag = value.get("tag").and_then(Value::as_str).unwrap_or("");
        let value_length = value.get("length").and_then(Value::as_u64).unwrap_or(0);
        if tag != "atom" || value_tag != "bytes" || value_length != *length {
            return Err(unsupported());
        }
    }
    let inputs = hash
        .get("inputs")
        .and_then(Value::as_array)
        .ok_or_else(unsupported)?;
    if inputs.len() != 3 {
        return Err(unsupported());
    }
    let separator_var = resolve_alias(inputs[0].as_u64().ok_or_else(unsupported)? as usize)
        .ok_or_else(unsupported)?;
    let separator = immediates
        .get(separator_var)
        .and_then(|entry| entry.clone())
        .ok_or_else(unsupported)?;
    if separator.len() != COMMIT_HASH_ALIGNMENT[0].0 as usize {
        return Err(unsupported());
    }
    // The hashed secret must be exactly the two circuit inputs, in order
    // (through `copy` aliases).
    let first = resolve_alias(inputs[1].as_u64().ok_or_else(unsupported)? as usize)
        .ok_or_else(unsupported)?;
    let second = resolve_alias(inputs[2].as_u64().ok_or_else(unsupported)? as usize)
        .ok_or_else(unsupported)?;
    if first != 0 || second != 1 {
        return Err(unsupported());
    }
    Ok(separator)
}

/// Encodes the 32-byte secret as the two circuit inputs, the exact inverse
/// of the VM's `bytes_from_field_repr` for `bytes(32)`: the first field
/// carries the last byte, the second the leading 31 bytes little-endian.
/// (Unit-tested below against the pinned forward function.)
fn encode_secret(secret: &[u8; COMMIT_SECRET_BYTES]) -> AppResult<(Fr, Fr)> {
    let low = Fr::from_le_bytes(&secret[COMMIT_SECRET_BYTES - 1..]).ok_or(AppError::new(
        "secret-encoding-failed",
        "the entry secret does not encode as circuit inputs",
    ))?;
    let high = Fr::from_le_bytes(&secret[..COMMIT_SECRET_BYTES - 1]).ok_or(
        AppError::new(
            "secret-encoding-failed",
            "the entry secret does not encode as circuit inputs",
        ),
    )?;
    Ok((low, high))
}

struct FileResolver {
    key_location: &'static str,
    material: ProvingKeyMaterial,
}

impl Resolver for FileResolver {
    async fn resolve_key(&self, key: KeyLocation) -> io::Result<Option<ProvingKeyMaterial>> {
        if key.0.as_ref() == self.key_location {
            Ok(Some(self.material.clone()))
        } else {
            Ok(None)
        }
    }
}

fn params_dir_from_env() -> AppResult<PathBuf> {
    let dir = std::env::var_os(SRS_PARAMS_ENV_VAR).ok_or(AppError::new(
        "params-env-missing",
        "CABOL_MIDNIGHT_SRS_PARAMS must name the SRS parameter directory",
    ))?;
    let dir = PathBuf::from(dir);
    if !dir.is_dir() {
        return Err(AppError::new(
            "params-dir-invalid",
            "CABOL_MIDNIGHT_SRS_PARAMS does not name a directory",
        ));
    }
    Ok(dir)
}

fn validate_output_destinations(proof: &Path, verification: &Path) -> AppResult<()> {
    for path in [proof, verification] {
        match path.parent() {
            Some(parent) if parent.is_dir() => {}
            _ => {
                return Err(AppError::new(
                    "adapter-output-destination-invalid",
                    "a proof output destination has no directory",
                ));
            }
        }
        if path.exists() {
            return Err(AppError::new(
                "adapter-output-destination-invalid",
                "a proof output destination already exists; refusing to overwrite",
            ));
        }
    }
    Ok(())
}

fn require_no_skips(skips: &[Option<usize>]) -> AppResult<()> {
    if skips.iter().any(Option::is_some) {
        return Err(AppError::new(
            "pi-skips-present",
            "the circuit skips public inputs, so no verifiable statement can be derived",
        ));
    }
    Ok(())
}

fn statement_digest_hex(statement: &[Fr]) -> String {
    let mut bytes = Vec::with_capacity(statement.len() * 32);
    for field in statement {
        bytes.extend_from_slice(&field.as_le_bytes());
    }
    sha256_hex(&bytes)
}

pub async fn prove_and_verify(args: ProveAndVerifyArgs) -> AppResult<()> {
    // Dispatch: the certified commit pair keeps the frozen v1 path below
    // bit-for-bit; every other (contract, circuit) selects the generic
    // shootout ZKIR path over the bundle compiled in-run by a frontend.
    // Peek at the nominal pair without committing to the v1 shape, whose
    // entry-argument schema cannot describe shootout replays.
    {
        let peek_bytes = read_bounded(
            &args.replay_input,
            REPLAY_INPUT_MAX_BYTES,
            "replay-input-read-failed",
        )?;
        let peek = parse_json(&peek_bytes, "replay-input-parse-failed")?;
        let is_commit = peek.get("contract").and_then(Value::as_str) == Some(COMMIT_CONTRACT)
            && peek.get("circuit").and_then(Value::as_str) == Some(COMMIT_CIRCUIT);
        if !is_commit {
            return crate::shootout::prove_shootout_and_verify(args).await;
        }
    }
    let replay = read_replay_input(&args.replay_input)?;
    let boundary = validate_commit_boundary(&replay)?;
    validate_output_destinations(&args.proof_output, &args.verification_output)?;
    let params_dir = params_dir_from_env()?;
    let out_dir = args.midnight_abi.parent().ok_or(AppError::new(
        "cli-arguments-invalid",
        "the midnight ABI path has no parent directory",
    ))?;
    let index_bytes = read_bounded(
        &args.proof_artifacts,
        PROOF_INDEX_MAX_BYTES,
        "proof-index-read-failed",
    )?;
    let index = parse_json(&index_bytes, "proof-index-parse-failed")?;
    let artifacts = resolve_commit_artifacts(&index, &boundary, out_dir)?;
    let separator = analyze_commit_circuit(&artifacts.zkir_text)?;

    let (input_low, input_high) = encode_secret(&boundary.secret)?;

    let mut hash_input = separator;
    hash_input.extend_from_slice(&boundary.secret);
    let digest = persistent_hash(&hash_input);
    let digest_fields = digest.field_vec();
    if digest_fields.len() != COMMIT_HASH_FIELD_COUNT {
        return Err(AppError::new(
            "circuit-boundary-unsupported",
            "the commit digest is not two circuit fields",
        ));
    }
    let (output_low, output_high) = (digest_fields[0], digest_fields[1]);
    // Cross-check the packing against the pinned inverse: the fields must
    // reconstitute the digest bytes exactly.
    let reconstituted =
        <[u8; COMMIT_RETURN_BYTES]>::from_field_repr(&digest_fields).ok_or(
            AppError::new(
                "return-value-mismatch",
                "the circuit outputs do not reconstitute the digest",
            ),
        )?;
    if reconstituted != digest.0 {
        return Err(AppError::new(
            "return-value-mismatch",
            "the circuit outputs do not reconstitute the digest",
        ));
    }

    // Fresh randomness for the binding input and the communications
    // opening (policy `rust-os-rng`, mirroring 0.6.0): the v1 replay
    // contract carries no transaction context to bind, so the proof is
    // self-contained. The VM re-derives the outputs from the inputs and
    // checks this commitment during proving: a wrong commitment fails
    // loudly there, never silently.
    let communication_randomness: Fr = Standard.sample(&mut OsRng);
    let communication_commitment = transient_commit(
        &[input_low, input_high, output_low, output_high][..],
        communication_randomness,
    );
    let binding_input: Fr = Standard.sample(&mut OsRng);

    let preimage = ProofPreimage {
        inputs: vec![input_low, input_high],
        private_transcript: Vec::new(),
        public_transcript_inputs: vec![input_low, input_high],
        public_transcript_outputs: Vec::new(),
        binding_input,
        communications_commitment: Some((communication_commitment, communication_randomness)),
        key_location: KeyLocation(Cow::Borrowed(COMMIT_KEY_LOCATION)),
    };

    let ir = IrSource::load_from_tagged(Cursor::new(&artifacts.bzkir)).map_err(|_| {
        AppError::new(
            "bzkir-parse-failed",
            "the tagged Midnight ZKIR artifact is invalid",
        )
    })?;
    require_no_skips(&preimage.check(&ir).map_err(|_| {
        AppError::new(
            "preimage-check-failed",
            "the proof preimage does not satisfy the circuit",
        )
    })?)?;

    let verifier_key =
        serialize::tagged_deserialize::<VerifierKey>(&mut &artifacts.verifier_key[..]).map_err(
            |_| {
                AppError::new(
                    "verifier-key-parse-failed",
                    "the verifier key does not deserialize",
                )
            },
        )?;

    let mut params =
        MidnightDataProvider::new(FetchMode::Synchronous, OutputMode::Log, Vec::new()).map_err(
            |_| {
                AppError::new(
                    "params-provider-init-failed",
                    "the Midnight parameter provider could not be initialized",
                )
            },
        )?;
    params.dir = params_dir;
    let resolver = FileResolver {
        key_location: COMMIT_KEY_LOCATION,
        material: ProvingKeyMaterial {
            prover_key: artifacts.prover_key,
            verifier_key: artifacts.verifier_key,
            ir_source: artifacts.bzkir,
        },
    };
    let (proof, prove_skips) = preimage
        .prove::<IrSource>(OsRng, &params, &resolver)
        .await
        .map_err(|_| {
            AppError::new(
                "proof-failed",
                "Midnight proof generation or self-verification failed",
            )
        })?;
    require_no_skips(&prove_skips)?;

    // Explicit client-side verification against the derived statement:
    // binding, communications commitment, then the circuit's public
    // inputs. Parameters are the static verifier set (good to k=14;
    // the commit circuit is k=13), compiled in from the pinned tree.
    let statement = vec![
        binding_input,
        communication_commitment,
        input_low,
        input_high,
    ];
    debug_assert_eq!(
        statement.len(),
        PUBLIC_STATEMENT_PREFIX_FIELDS + COMMIT_NUM_INPUTS
    );
    verifier_key
        .verify(&PARAMS_VERIFIER, &proof, statement.iter().copied())
        .map_err(|_| {
            AppError::new(
                "verification-failed",
                "the generated proof does not verify against its statement",
            )
        })?;

    let mut proof_bytes = Vec::new();
    serialize::tagged_serialize(&proof, &mut proof_bytes).map_err(|_| {
        AppError::new(
            "proof-serialization-failed",
            "the verified Midnight proof could not be serialized",
        )
    })?;
    let proof_digest = sha256_hex(&proof_bytes);

    let proof_output = serde_json::json!({
        "circuit": boundary.circuit,
        "proof": hex::encode(&proof_bytes),
        "returnValue": { "value": { "bytesHex": hex::encode(digest.0) } },
    });
    let verification_output = serde_json::json!({
        "circuit": boundary.circuit,
        "verified": true,
    });
    for (path, document) in [
        (&args.proof_output, &proof_output),
        (&args.verification_output, &verification_output),
    ] {
        let mut file = fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(path)
            .map_err(|_| {
                AppError::new(
                    "adapter-output-write-failed",
                    "a proof output file could not be created",
                )
            })?;
        serde_json::to_writer(&mut file, document).map_err(|_| {
            AppError::new(
                "adapter-output-write-failed",
                "a proof output file could not be written",
            )
        })?;
        writeln!(file).map_err(|_| {
            AppError::new(
                "adapter-output-write-failed",
                "a proof output file could not be written",
            )
        })?;
    }

    let summary = serde_json::json!({
        "format": SUMMARY_FORMAT,
        "version": 1,
        "circuit": boundary.circuit,
        "proofDigestSha256": proof_digest,
        "statementDigestSha256": statement_digest_hex(&statement),
        "piSkips": prove_skips,
        "bindingSource": "rust-os-rng-fresh",
        "communicationsRandomness": "rust-os-rng-fresh",
        "artifactsVerified": true,
        "verified": true,
    });
    println!(
        "{}",
        serde_json::to_string(&summary).expect("in-memory JSON must serialize")
    );
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use transient_crypto::repr::bytes_from_field_repr;

    #[test]
    fn secret_packing_round_trips_through_pinned_decoder() {
        // The freeze-golden secret exercises every byte value 0x00..0x1f.
        let mut secret = [0u8; COMMIT_SECRET_BYTES];
        for (index, byte) in secret.iter_mut().enumerate() {
            *byte = index as u8;
        }
        let (low, high) = encode_secret(&secret).expect("32 bytes always encode");
        let fields = [low, high];
        let mut view = &fields[..];
        let bytes =
            bytes_from_field_repr(&mut view, COMMIT_SECRET_BYTES).expect("packing inverts");
        assert_eq!(bytes, secret.to_vec());
        assert!(view.is_empty());
        let _ = fields;
    }

    #[test]
    fn replay_validation_accepts_minimal_commit_input() {
        let document = serde_json::json!({
            "format": REPLAY_INPUT_FORMAT,
            "version": 1,
            "target": TARGET,
            "contract": COMMIT_CONTRACT,
            "backendMode": COMMIT_BACKEND_MODE,
            "circuit": COMMIT_CIRCUIT,
            "entryArguments": [
                { "compactName": COMMIT_ENTRY_ARGUMENT,
                  "value": { "bytesHex": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" } }
            ],
            "ledgerSnapshots": [],
            "witnessReturns": [],
        });
        let replay: ReplayInput =
            serde_json::from_value(document).expect("minimal input parses");
        let boundary = validate_commit_boundary(&replay).expect("minimal input validates");
        assert_eq!(boundary.circuit, COMMIT_CIRCUIT);
        assert_eq!(boundary.secret[0], 0x00);
        assert_eq!(boundary.secret[31], 0x1f);
    }

    #[test]
    fn replay_validation_rejects_unknown_contract() {
        let document = serde_json::json!({
            "format": REPLAY_INPUT_FORMAT,
            "version": 1,
            "target": TARGET,
            "contract": "SOMETHING-ELSE",
            "backendMode": COMMIT_BACKEND_MODE,
            "circuit": COMMIT_CIRCUIT,
            "entryArguments": [
                { "compactName": COMMIT_ENTRY_ARGUMENT,
                  "value": { "bytesHex": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f" } }
            ],
            "ledgerSnapshots": [],
            "witnessReturns": [],
        });
        let replay: ReplayInput =
            serde_json::from_value(document).expect("shape parses");
        let error = validate_commit_boundary(&replay).expect_err("contract must reject");
        assert_eq!(error.code, "request-boundary-unsupported");
    }

    #[test]
    fn error_envelope_shape_is_stable() {
        let value = error_value(&AppError::invalid_cli());
        assert_eq!(
            value.get("format").and_then(Value::as_str),
            Some(ERROR_FORMAT)
        );
        assert_eq!(value.get("version").and_then(Value::as_u64), Some(1));
        assert_eq!(
            value.get("code").and_then(Value::as_str),
            Some("cli-arguments-invalid")
        );
    }
}
