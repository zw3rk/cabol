//! Explicit `prove-map-and-verify` plumbing for the exact C1 map boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; pinned upstream revision
//! `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0. The frozen v1
//! `prove_and_verify` path in `lib.rs` is untouched (this module duplicates the
//! small helpers it needs rather than modifying v1). This module owns only the
//! map dispatcher: strict v2 request → code-owned enrollment → enrolled
//! artifact digest check → public transcript/layout/key/claim binding against
//! the pinned upstream VM and the actual preimage → pinned tagged check-body
//! decode → genuine upstream `check`/`prove`/client-side `verify`.
//!
//! Status: the code-owned registry enrolls exactly six rows (`MAP-READ-JS` /
//! `insert_and_read` and `MAP-READ-JS` / `read_balance`, actual SDK-observed
//! C1 digests, plus `MAP-INSERT-ABI` / `update_balance` and `MAP-DATA-INSERT`
//! / `update_registry`, plus `MAP-DATA-READ` / `insert_and_read_registry` and
//! `MAP-DATA-READ` / `read_registry`, golden-derived digests with
//! pending-certificate key slots); every other triple still fails closed at
//! `map-enrollment-missing`. The stages
//! after enrollment are REAL upstream calls, not stubs: the enrolled native
//! circuit digest checks, the real source/ABI/exec byte verification with the
//! ABI-derived authoritative ledger order, the typed
//! `(ProofPreimageVersioned, Option<WrappedIr>)` decode, the VM opcode binding,
//! the exact typed-row comparison plus genuine verify-mode `run_program`
//! replay, and the check/`Zkir::prove`/client-verify sequence over the
//! authoritative upstream pis are implemented and unit-tested independently of
//! the registry. No mock proof is ever emitted: `verified:true` leaves this
//! module only after an actual prove+verify with no skipped public inputs.
//!
//! The private check body carries the ACTUAL SDK binding input, communications
//! commitment/opening, and public/private transcripts. This module never
//! regenerates or fabricates them, and never logs witnesses, preimages, keys
//! or randomness.

use base_crypto::cost_model::RunningCost;
use base_crypto::data_provider::{FetchMode, MidnightDataProvider, OutputMode};
use base_crypto::fab::{
    AlignedValue, Alignment, AlignmentAtom, AlignmentSegment, Value as FabricValue, ValueAtom,
};
use ledger::structure::{ProofPreimageVersioned, ProofVersioned};
use midnight_zkir::IrSource;
use onchain_vm::cost_model::INITIAL_COST_MODEL;
use onchain_vm::ops::{Key, Op};
use onchain_vm::result_mode::ResultModeVerify;
use onchain_vm::vm::run_program;
use onchain_vm::vm_value::{ValueStrength, VmValue};
use rand::rngs::OsRng;
use runtime_state::state::StateValue;
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::fs;
use std::io::{Cursor, Read, Write};
use std::path::{Path, PathBuf};
use storage::arena::Sp;
use storage::db::InMemoryDB;
use storage::storage::{Array, HashMap};
use transient_crypto::curve::Fr;
use transient_crypto::fab::AlignedValueExt;
use transient_crypto::proofs::{
    PARAMS_VERIFIER, ProofPreimage, ProvingKeyMaterial, VerifierKey, WrappedIr, Zkir,
};
use transient_crypto::repr::FieldRepr;

use crate::AppError;
use crate::map_registry::LedgerCellRow;
use crate::map_registry::MapEnrollment;
use crate::map_registry::lookup_enrollment;
use crate::map_request::InitialStateEntry;
use crate::map_request::InitialStateValue;
use crate::map_request::MAP_CHECK_BODY_MAX_BYTES;
use crate::map_request::MAP_CIRCUIT_INSERT_AND_READ;
use crate::map_request::MAP_CIRCUIT_INSERT_AND_READ_REGISTRY;
use crate::map_request::MAP_CIRCUIT_READ;
use crate::map_request::MAP_CIRCUIT_READ_REGISTRY;
use crate::map_request::MAP_CIRCUIT_UPDATE_BALANCE;
use crate::map_request::MAP_CIRCUIT_UPDATE_REGISTRY;
use crate::map_request::MAP_ELEMENT_MAX_WIDTH;
use crate::map_request::MAP_FIELD_VALUE_WIDTH_BYTES;
use crate::map_request::MAP_KEY_WIDTH_BYTES;
use crate::map_request::MAP_VALUE_WIDTH_BYTES;
use crate::map_request::ValidatedMapRequest;
use crate::map_request::read_validated_map_request;

/// CLI arguments for the explicit map boundary. The private SDK `/check` body
/// arrives via the request's `checkBodyPath` (uncommitted raw `.bin` file under
/// ignored `/build/private/`); it is never passed on the command line and never
/// logged. `proof_artifacts` is the native proof-index JSON whose parent
/// directory holds the enrolled circuit files (same index layout as v1).
#[derive(Debug, Clone)]
pub struct ProveMapAndVerifyArgs {
    pub request: PathBuf,
    pub proof_artifacts: PathBuf,
    pub proof_output: PathBuf,
    pub verification_output: PathBuf,
}

/// CLI arguments for the explicit paired SDK boundary. Reuses the v2 map
/// request (whose `checkBodyPath` carries the private `/check` body) and adds
/// the private raw SDK `/prove` body plus the captured raw SDK `/prove`
/// reply, both uncommitted `.bin` files under ignored `/build/private/`.
/// Neither payload is passed inline and neither is ever logged.
#[derive(Debug, Clone)]
pub struct ProveMapSdkAndVerifyArgs {
    pub request: PathBuf,
    pub proof_artifacts: PathBuf,
    pub sdk_prove_body: PathBuf,
    pub sdk_prove_response: PathBuf,
    pub proof_output: PathBuf,
    pub verification_output: PathBuf,
}

const SRS_PARAMS_ENV_VAR: &str = "CABOL_MIDNIGHT_SRS_PARAMS";
const MAP_PROOF_INDEX_MAX_BYTES: u64 = 16 * 1024 * 1024;
const MAP_BZKIR_MAX_BYTES: u64 = 64 * 1024 * 1024;
const MAP_PROVER_KEY_MAX_BYTES: u64 = 256 * 1024 * 1024;
const MAP_VERIFIER_KEY_MAX_BYTES: u64 = 64 * 1024 * 1024;
const MAP_ZKIR_TEXT_MAX_BYTES: u64 = 1024 * 1024;
/// Bound on the raw SDK `/prove` body: the original check-sized preimage plus
/// the carried key material (IR, prover key, verifier key) and framing slack.
/// The observed C1 capture is ~149KB; this bound admits it with wide headroom
/// while keeping adversarial payloads small.
const MAP_SDK_PROVE_BODY_MAX_BYTES: u64 = MAP_CHECK_BODY_MAX_BYTES
    + MAP_BZKIR_MAX_BYTES
    + MAP_PROVER_KEY_MAX_BYTES
    + MAP_VERIFIER_KEY_MAX_BYTES
    + 1024 * 1024;
/// Bound on the raw SDK `/prove` reply (tagged `ProofVersioned`, a small
/// native proof plus framing).
const MAP_SDK_RESPONSE_MAX_BYTES: u64 = 16 * 1024 * 1024;

/// Strict code-owned source-bundle names under the proof-index directory.
/// Exact relative names only (no caller control, no absolute/`..`): root
/// places the exact C1 copies here. Root owns the final v2 bundle/index
/// schema; these focused names are the lane-internal proposal.
const MAP_SOURCE_FILENAME: &str = "source.cabol";
const MAP_ABI_FILENAME: &str = "contract.midnight-abi.json";
const MAP_EXEC_FILENAME: &str = "contract.midnight-exec.json";
const MAP_SOURCE_MAX_BYTES: u64 = 1024 * 1024;
const MAP_ABI_MAX_BYTES: u64 = 4 * 1024 * 1024;
const MAP_EXEC_MAX_BYTES: u64 = 8 * 1024 * 1024;

/// Enrolled op-shape names recorded in `MapEnrollment.enrolled_ops`.
const ENROLLED_OPS_READ4: &str = "read4";
const ENROLLED_OPS_INSERT5_READ4: &str = "insert5-read4";
const ENROLLED_OPS_INSERT5: &str = "insert5";

/// The enrolled C1 read return: `Uint<64>` is exactly 8 bytes.
const MAP_RETURN_TYPE: &str = "Uint<64>";
const MAP_RETURN_BYTES: usize = 8;
/// The enrolled C1 DATA-read return: `Field` is exactly 32 bytes, the
/// canonical little-endian BLS12-381 scalar encoding the proof runner
/// carries in `proofRunnerOutputContract` (`returnExactByteLength` 32, the
/// same width the compiler pins for Field in its transcript and proof-field
/// byte-width tables).
const MAP_RETURN_TYPE_FIELD: &str = "Field";
const MAP_RETURN_FIELD_BYTES: usize = 32;
/// The enrolled C1 standalone-insert return: `[]` carries no value bytes.
const MAP_RETURN_TYPE_UNIT: &str = "[]";

fn map_error(code: &'static str, message: &'static str) -> AppError {
    AppError { code, message }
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

fn params_dir_from_env() -> Result<PathBuf, AppError> {
    let dir = std::env::var_os(SRS_PARAMS_ENV_VAR).ok_or(map_error(
        "map-params-env-missing",
        "CABOL_MIDNIGHT_SRS_PARAMS must name the SRS parameter directory",
    ))?;
    let dir = PathBuf::from(dir);
    if !dir.is_dir() {
        return Err(map_error(
            "map-params-dir-invalid",
            "CABOL_MIDNIGHT_SRS_PARAMS does not name a directory",
        ));
    }
    Ok(dir)
}

fn require_no_skips(skips: &[Option<usize>]) -> Result<(), AppError> {
    if skips.iter().any(Option::is_some) {
        return Err(map_error(
            "map-pi-skips-present",
            "the circuit skips public inputs, so no verifiable statement can be derived",
        ));
    }
    Ok(())
}

/// Genuine opcode-byte binding against the pinned upstream VM: the opcodes that
/// carry no aligned values (`dup`, `ins`, `member`, `size`, `eq`) must encode
/// through `Op::<ResultModeVerify, InMemoryDB>::field_vec()` to exactly the
/// bytes `src/midnight/transcript_repr.ml` pins. `idx`/`push`/`popeq` carry
/// paths/values and are validated structurally by the shape check.
fn vm_single_opcode(op: Op<ResultModeVerify, InMemoryDB>, expected: u8) -> Result<(), AppError> {
    let mismatch = || {
        map_error(
            "map-transcript-vm-mismatch",
            "a transcript opcode does not match the pinned upstream VM encoding",
        )
    };
    let fields = op.field_vec();
    if fields.len() != 1 {
        return Err(mismatch());
    }
    let expected = Fr::from_le_bytes(&[expected]).ok_or_else(mismatch)?;
    if fields[0] != expected {
        return Err(mismatch());
    }
    Ok(())
}

fn verify_dup_opcode(n: u64) -> Result<(), AppError> {
    if n > 15 {
        return Err(map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not the enrolled C1 present-read shape",
        ));
    }
    vm_single_opcode(
        Op::<ResultModeVerify, InMemoryDB>::Dup { n: n as u8 },
        0x30 + n as u8,
    )
}

fn verify_ins_opcode(cached: bool, n: u64) -> Result<(), AppError> {
    if n > 15 {
        return Err(map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not the enrolled C1 insert shape",
        ));
    }
    vm_single_opcode(
        Op::<ResultModeVerify, InMemoryDB>::Ins {
            cached,
            n: n as u8,
        },
        (if cached { 0xa0 } else { 0x90 }) + n as u8,
    )
}

fn op_bool(op: &Value, key: &str) -> Option<bool> {
    op.get(key).and_then(Value::as_bool)
}

fn op_u64(op: &Value, key: &str) -> Option<u64> {
    op.get(key).and_then(Value::as_u64)
}

/// Structural check of one C1 present-read program: Dup 0, Idx field,
/// Idx key-as-Value, Popeq uncached. Runs on the request's own ops with the
/// pinned upstream VM underneath for every value-free opcode.
fn check_read_segment(ops: &[Value]) -> Result<(), AppError> {
    let shape = || {
        map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not the enrolled C1 present-read shape",
        )
    };
    if ops.len() != 4 {
        return Err(shape());
    }
    let name = |index: usize| ops[index].get("op").and_then(Value::as_str).unwrap_or("");
    if name(0) != "dup" || name(1) != "idx" || name(2) != "idx" || name(3) != "popeq" {
        return Err(shape());
    }
    verify_dup_opcode(op_u64(&ops[0], "n").unwrap_or(0)).map_err(|_| shape())?;
    if ops[0].get("n").and_then(Value::as_u64).unwrap_or(0) != 0 {
        return Err(shape());
    }
    for index in [1usize, 2] {
        if op_bool(&ops[index], "cached").unwrap_or(false) {
            return Err(shape());
        }
        if op_bool(&ops[index], "pushPath").unwrap_or(false) {
            return Err(shape());
        }
    }
    // The defining map property: a scalar read has exactly one Idx; the C1
    // present read carries the key as a disclosed Value in the second Idx.
    // Requests that omit that second Idx (scalar shape) refuse here, not as maps.
    if op_bool(&ops[3], "cached").unwrap_or(true) {
        return Err(shape());
    }
    Ok(())
}

/// Structural check of one C1 insert program (`map_insert_program`): Idx with
/// pushed path, Push key, Push value into storage, Ins uncached n=1, Ins cached
/// n=1.
fn check_insert_segment(ops: &[Value]) -> Result<(), AppError> {
    let shape = || {
        map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not the enrolled C1 insert shape",
        )
    };
    if ops.len() != 5 {
        return Err(shape());
    }
    let name = |index: usize| ops[index].get("op").and_then(Value::as_str).unwrap_or("");
    if name(0) != "idx"
        || name(1) != "push"
        || name(2) != "push"
        || name(3) != "ins"
        || name(4) != "ins"
    {
        return Err(shape());
    }
    if op_bool(&ops[0], "cached").unwrap_or(false) {
        return Err(shape());
    }
    if !op_bool(&ops[0], "pushPath").unwrap_or(false) {
        return Err(shape());
    }
    if op_bool(&ops[1], "storage").unwrap_or(false) {
        return Err(shape());
    }
    if !op_bool(&ops[2], "storage").unwrap_or(false) {
        return Err(shape());
    }
    if op_bool(&ops[3], "cached").unwrap_or(true) {
        return Err(shape());
    }
    if !op_bool(&ops[4], "cached").unwrap_or(false) {
        return Err(shape());
    }
    for index in [3usize, 4] {
        let n = op_u64(&ops[index], "n").unwrap_or(1);
        if n != 1 {
            return Err(shape());
        }
        verify_ins_opcode(op_bool(&ops[index], "cached").unwrap_or(false), n)
            .map_err(|_| shape())?;
    }
    Ok(())
}

/// Independent public transcript/shape check against the enrolled C1 profile.
///
/// Accepts exactly the C1 present-read shape (4 ops, `read_balance`) or the
/// full C1 insert-then-read shape (5 insert ops followed by 4 read ops,
/// `insert_and_read`) from `src/midnight/transcript_repr.mli`. Anything else —
/// scalar 3-op programs, standalone 5-op insert fragments, cached-Popeq
/// member guards, wrong order — refuses here, never as a map proof.
/// Standalone 5-op inserts (`update_balance`, `update_registry`) never pass
/// through this combined shape; they bind per-circuit below.
pub fn check_c1_public_shape(ops: &[Value]) -> Result<(), AppError> {
    match ops.len() {
        4 => check_read_segment(ops),
        9 => check_insert_segment(&ops[..5]).and_then(|_| check_read_segment(&ops[5..])),
        _ => Err(map_error(
            "map-transcript-shape-unsupported",
            "transcript operations are not an enrolled C1 shape",
        )),
    }
}

/// Post-enrollment per-circuit binding: the op count must match the enrolled op
/// shape for the requested circuit. Reads bind through the combined shape
/// above; standalone inserts bind their own 5-op segment here (a bare 5-op
/// fragment is not a full `insert_and_read` program and never passes as one).
fn check_circuit_shape_binding(
    circuit: &str,
    ops: &[Value],
    enrollment: &MapEnrollment,
) -> Result<(), AppError> {
    let expected = match (circuit, ops.len()) {
        (MAP_CIRCUIT_READ, 4) => {
            check_c1_public_shape(ops)?;
            ENROLLED_OPS_READ4
        }
        (MAP_CIRCUIT_READ_REGISTRY, 4) => {
            check_c1_public_shape(ops)?;
            ENROLLED_OPS_READ4
        }
        (MAP_CIRCUIT_INSERT_AND_READ, 9) => {
            check_c1_public_shape(ops)?;
            ENROLLED_OPS_INSERT5_READ4
        }
        (MAP_CIRCUIT_INSERT_AND_READ_REGISTRY, 9) => {
            check_c1_public_shape(ops)?;
            ENROLLED_OPS_INSERT5_READ4
        }
        (MAP_CIRCUIT_UPDATE_BALANCE, 5) | (MAP_CIRCUIT_UPDATE_REGISTRY, 5) => {
            check_insert_segment(ops)?;
            ENROLLED_OPS_INSERT5
        }
        _ => {
            return Err(map_error(
                "map-transcript-shape-unsupported",
                "transcript operations do not match the requested C1 circuit",
            ));
        }
    };
    if enrollment.enrolled_ops != expected {
        return Err(map_error(
            "map-transcript-shape-unsupported",
            "transcript operations do not match the enrolled op shape",
        ));
    }
    Ok(())
}

/// Typed C1 map program and public ledger state against the pinned upstream
/// VM. This is the exact upstream op type the independent oracle harness
/// executes; the adapter builds both the code-owned expected rows and the
/// request-described program with the same constructors.
type MapOperation = Op<ResultModeVerify, InMemoryDB>;
type MapLedger = StateValue<InMemoryDB>;

/// Build one aligned transcript element from raw bytes and width, exactly as
/// the upstream field encoder packs a single atom.
fn aligned_element(bytes: Vec<u8>, width: u32) -> Result<AlignedValue, AppError> {
    let mismatch = || {
        map_error(
            "map-program-mismatch",
            "a transcript path/payload/result element does not encode",
        )
    };
    if u64::from(width) > MAP_ELEMENT_MAX_WIDTH || bytes.len() as u64 > u64::from(width) {
        return Err(mismatch());
    }
    if width == 0 {
        return Err(mismatch());
    }
    let value = FabricValue(vec![ValueAtom(bytes).normalize()]);
    let alignment = Alignment(vec![AlignmentSegment::Atom(AlignmentAtom::Bytes {
        length: width,
    })]);
    AlignedValue::new(value, alignment).ok_or_else(mismatch)
}

/// Decode one request `{bytes, width}` element into its aligned upstream value.
fn request_element(element: &Value) -> Result<AlignedValue, AppError> {
    let mismatch = || {
        map_error(
            "map-program-mismatch",
            "a transcript path/payload/result element is not exact",
        )
    };
    let bytes_hex = element
        .get("bytes")
        .and_then(Value::as_str)
        .ok_or_else(mismatch)?;
    let width = element
        .get("width")
        .and_then(Value::as_u64)
        .ok_or_else(mismatch)?;
    if width > MAP_ELEMENT_MAX_WIDTH {
        return Err(mismatch());
    }
    let bytes = hex::decode(bytes_hex.trim()).map_err(|_| mismatch())?;
    aligned_element(bytes, width as u32)
}

fn u64_element(value: u64) -> Result<AlignedValue, AppError> {
    aligned_element(
        value.to_le_bytes().to_vec(),
        MAP_VALUE_WIDTH_BYTES as u32,
    )
}

/// One canonical (`< p`) 32-byte disclosed DATA/Field value, packed exactly as
/// the upstream field encoder packs a single 32-byte atom (the same atom shape
/// as a key limb, at the Field value width the `update_registry` /
/// `MAP-DATA-READ` ABIs declare).
fn field_element(value: &[u8; MAP_FIELD_VALUE_WIDTH_BYTES]) -> Result<AlignedValue, AppError> {
    if Fr::from_le_bytes(value).is_none() {
        return Err(map_error(
            "map-callargs-malformed",
            "the disclosed Field value is not a canonical < p element",
        ));
    }
    aligned_element(value.to_vec(), MAP_FIELD_VALUE_WIDTH_BYTES as u32)
}

fn key_element(key: &[u8; MAP_KEY_WIDTH_BYTES]) -> Result<AlignedValue, AppError> {
    aligned_element(key.to_vec(), MAP_KEY_WIDTH_BYTES as u32)
}

/// The C1 cell limb: empty bytes at width 1 addresses array index 0 of the
/// one-field contract state (same construction as the oracle harness).
fn cell_limb_element() -> Result<AlignedValue, AppError> {
    aligned_element(Vec::new(), 1)
}

fn cell_state(value: AlignedValue) -> MapLedger {
    MapLedger::Cell(Sp::new(value))
}

fn index_operation(cached: bool, push_path: bool, path: Vec<AlignedValue>) -> MapOperation {
    let mut array: Array<Key, InMemoryDB> = Array::new();
    for element in path {
        array = array.push(Key::Value(element));
    }
    MapOperation::Idx {
        cached,
        push_path,
        path: array,
    }
}

/// The code-owned exact C1 present-read row: `Dup 0`, cell-limb `Idx`, key
/// `Idx`, claim `Popeq` — the same constructors the independent oracle
/// harness executes. Both `read4` and `insert5-read4` circuits end here.
fn expected_read_program(
    key: &[u8; MAP_KEY_WIDTH_BYTES],
    claim: u64,
) -> Result<Vec<MapOperation>, AppError> {
    Ok(vec![
        MapOperation::Dup { n: 0 },
        index_operation(false, false, vec![cell_limb_element()?]),
        index_operation(false, false, vec![key_element(key)?]),
        MapOperation::Popeq {
            cached: false,
            result: u64_element(claim)?,
        },
    ])
}

/// The code-owned exact C1 insert row: path-pushing `Idx`, key `Push`, value
/// `Push` into storage, uncached then cached `Ins` — same constructors.
fn expected_insert_program(
    key: &[u8; MAP_KEY_WIDTH_BYTES],
    value: u64,
) -> Result<Vec<MapOperation>, AppError> {
    Ok(vec![
        index_operation(false, true, vec![cell_limb_element()?]),
        MapOperation::Push {
            storage: false,
            value: cell_state(key_element(key)?),
        },
        MapOperation::Push {
            storage: true,
            value: cell_state(u64_element(value)?),
        },
        MapOperation::Ins {
            cached: false,
            n: 1,
        },
        MapOperation::Ins {
            cached: true,
            n: 1,
        },
    ])
}

/// The code-owned exact C1 DATA insert row (`update_registry`): the same
/// insert shape with a 32-byte Field value pushed into storage — disclosed
/// `USAGE DATA` lowers as a Field 32-byte value slot in the value `push`.
fn expected_insert_field_program(
    key: &[u8; MAP_KEY_WIDTH_BYTES],
    value: &[u8; MAP_FIELD_VALUE_WIDTH_BYTES],
) -> Result<Vec<MapOperation>, AppError> {
    Ok(vec![
        index_operation(false, true, vec![cell_limb_element()?]),
        MapOperation::Push {
            storage: false,
            value: cell_state(key_element(key)?),
        },
        MapOperation::Push {
            storage: true,
            value: cell_state(field_element(value)?),
        },
        MapOperation::Ins {
            cached: false,
            n: 1,
        },
        MapOperation::Ins {
            cached: true,
            n: 1,
        },
    ])
}

/// The adapter-built verification read for a standalone DATA insert: the
/// exact C1 present-read row with a 32-byte Field claim. This read is not a
/// circuit claim (the insert circuits return `[]`); the replay runs it in
/// verify mode against the post-insert state to prove the entry landed.
fn expected_read_field_program(
    key: &[u8; MAP_KEY_WIDTH_BYTES],
    claim: &[u8; MAP_FIELD_VALUE_WIDTH_BYTES],
) -> Result<Vec<MapOperation>, AppError> {
    Ok(vec![
        MapOperation::Dup { n: 0 },
        index_operation(false, false, vec![cell_limb_element()?]),
        index_operation(false, false, vec![key_element(key)?]),
        MapOperation::Popeq {
            cached: false,
            result: field_element(claim)?,
        },
    ])
}

/// Build the typed upstream program the REQUEST describes. Every op name,
/// flag, arity, path, payload and expected result binds here; the field
/// comparison below refuses anything that is not the exact code-owned row.
fn request_program_from_ops(ops: &[Value]) -> Result<Vec<MapOperation>, AppError> {
    let mismatch = || {
        map_error(
            "map-program-mismatch",
            "a transcript operation is not the exact enrolled C1 operation",
        )
    };
    ops.iter()
        .map(|op| {
            let bool_flag =
                |key: &str| op.get(key).and_then(Value::as_bool).ok_or_else(mismatch);
            let arity = |key: &str| {
                op.get(key)
                    .and_then(Value::as_u64)
                    .ok_or_else(mismatch)
                    .and_then(|n| u8::try_from(n).map_err(|_| mismatch()))
            };
            match op.get("op").and_then(Value::as_str).ok_or_else(mismatch)? {
                "dup" => Ok(MapOperation::Dup { n: arity("n")? }),
                "idx" => {
                    let path = op
                        .get("path")
                        .and_then(Value::as_array)
                        .ok_or_else(mismatch)?;
                    if path.is_empty() {
                        return Err(mismatch());
                    }
                    let mut limbs = Vec::with_capacity(path.len());
                    for element in path {
                        limbs.push(request_element(element)?);
                    }
                    Ok(index_operation(
                        bool_flag("cached")?,
                        bool_flag("pushPath")?,
                        limbs,
                    ))
                }
                "push" => Ok(MapOperation::Push {
                    storage: bool_flag("storage")?,
                    value: cell_state(request_element(op.get("value").ok_or_else(mismatch)?)?),
                }),
                "popeq" => Ok(MapOperation::Popeq {
                    cached: bool_flag("cached")?,
                    result: request_element(op.get("result").ok_or_else(mismatch)?)?,
                }),
                "ins" => Ok(MapOperation::Ins {
                    cached: bool_flag("cached")?,
                    n: arity("n")?,
                }),
                "member" => Ok(MapOperation::Member),
                "size" => Ok(MapOperation::Size),
                "eq" => Ok(MapOperation::Eq),
                _ => Err(mismatch()),
            }
        })
        .collect()
}

/// Exact row comparison through the pinned upstream VM encoding: both programs
/// must produce identical `field_vec` sequences. Reordered limbs, duplicated
/// key limbs, wrong-cell paths, altered push payloads/flags and rewritten
/// popeq results all change the encoding and refuse here — membership of
/// isolated values in preimage vectors is never sufficient on its own.
fn check_program_matches_expected(
    request: &[MapOperation],
    expected: &[MapOperation],
) -> Result<(), AppError> {
    let encode = |program: &[MapOperation]| {
        program
            .iter()
            .flat_map(|op| op.field_vec())
            .collect::<Vec<Fr>>()
    };
    if encode(request) != encode(expected) {
        return Err(map_error(
            "map-program-mismatch",
            "the transcript program is not the exact enrolled C1 row",
        ));
    }
    Ok(())
}

/// Bind the request's complete ordered ledger layout to the code-owned
/// enrollment order: same length, same cells, same compact names, same
/// descriptors. Caller proof-index trust flags never substitute for this
/// code-owned comparison.
fn check_ledger_layout_binding(
    request: &ValidatedMapRequest,
    enrollment: &MapEnrollment,
) -> Result<(), AppError> {
    let mismatch = || {
        map_error(
            "map-ledger-layout-mismatch",
            "the request ledger layout is not the enrolled map layout",
        )
    };
    // Replay assumes one exact map at cell 0: a multi-cell enrollment can
    // never bind, even when the request repeats its rows exactly.
    if enrollment.ledger_cells.len() != 1 || enrollment.ledger_cells[0].cell != 0 {
        return Err(mismatch());
    }
    if request.ledger_layout.len() != enrollment.ledger_cells.len() {
        return Err(mismatch());
    }
    for (row, enrolled) in request
        .ledger_layout
        .iter()
        .zip(enrollment.ledger_cells.iter())
    {
        if row.cell != enrolled.cell
            || row.compact_name != enrolled.compact_name
            || row.descriptor != enrolled.descriptor
        {
            return Err(mismatch());
        }
    }
    Ok(())
}

/// Canonical freeze of a ledger order: `<cell>:<compactName>:<descriptor>;`
/// concatenated in order, SHA-256 hex. The controller enrolls
/// `ledger_layout_sha256` with exactly this form; any rename, reorder,
/// truncation or descriptor drift changes the digest and refuses.
fn canonical_ledger_layout_sha256(cells: &[LedgerCellRow]) -> String {
    let mut repr = String::new();
    for row in cells {
        repr.push_str(&format!("{}:{}:{};", row.cell, row.compact_name, row.descriptor));
    }
    sha256_hex(repr.as_bytes())
}

/// The single ledger shape this adapter replays: one exact map at cell 0.
/// Verify-mode replay hardcodes a one-field contract state addressed through
/// the cell-0 limb, so any other ledger shape — including a second cell —
/// must refuse rather than replay against the wrong state.
const MAP_LEDGER_COMPACT_TYPE_UINT64: &str = "Map<Bytes<32>, Uint<64>>";
const MAP_LEDGER_COMPACT_TYPE_FIELD: &str = "Map<Bytes<32>, Field>";

/// The exact ledger map type the enrolled row replays: derived from the
/// code-owned key/value widths, never from caller layouts. The Uint64 profile
/// replays `Map<Bytes<32>, Uint<64>>`, the Field profile
/// `Map<Bytes<32>, Field>`; anything else refuses.
fn expected_ledger_map_type(enrollment: &MapEnrollment) -> Result<&'static str, AppError> {
    match (
        enrollment.key_width_bytes,
        enrollment.value_width_bytes,
    ) {
        (MAP_KEY_WIDTH_BYTES, MAP_VALUE_WIDTH_BYTES) => Ok(MAP_LEDGER_COMPACT_TYPE_UINT64),
        (MAP_KEY_WIDTH_BYTES, MAP_FIELD_VALUE_WIDTH_BYTES) => Ok(MAP_LEDGER_COMPACT_TYPE_FIELD),
        _ => Err(map_error(
            "map-ledger-layout-mismatch",
            "the enrolled boundary names no supported single-map layout",
        )),
    }
}

/// Authoritative ledger order from the enrolled ABI bytes: ALL-AND-ONLY the
/// `storage == "ledger"` rows of ABI `declarationAbi.storage[]`, in ABI
/// order, each with its `compactName` and `compactType`. Linkage arguments
/// (`account_key`, `new_balance`), working cells and witnesses are never
/// ledger cells and are excluded here; caller layouts never substitute.
fn abi_storage_order(abi_bytes: &[u8]) -> Result<Vec<(String, String)>, AppError> {
    let bundle = || {
        map_error(
            "map-artifact-missing",
            "the enrolled ABI bundle does not carry the pinned ledger order",
        )
    };
    let value: Value = serde_json::from_slice(abi_bytes).map_err(|_| bundle())?;
    let declaration = value
        .get("declarationAbi")
        .and_then(Value::as_object)
        .ok_or_else(bundle)?;
    let storage = declaration
        .get("storage")
        .and_then(Value::as_array)
        .ok_or_else(bundle)?;
    if storage.is_empty() {
        return Err(bundle());
    }
    let mut out = Vec::new();
    for entry in storage {
        let obj = entry.as_object().ok_or_else(bundle)?;
        let class = obj
            .get("storage")
            .and_then(Value::as_str)
            .ok_or_else(bundle)?;
        if class != "ledger" {
            continue;
        }
        let compact = obj
            .get("compactName")
            .and_then(Value::as_str)
            .ok_or_else(bundle)?;
        let compact_type = obj
            .get("compactType")
            .and_then(Value::as_str)
            .ok_or_else(bundle)?;
        if compact.is_empty() || compact_type.is_empty() {
            return Err(bundle());
        }
        out.push((compact.to_string(), compact_type.to_string()));
    }
    if out.is_empty() {
        return Err(bundle());
    }
    Ok(out)
}

/// Enforce the single supported ledger shape on the bundle-derived order:
/// exactly one ledger row, the exact C1 map type, at cell/index 0. A
/// multi-cell bundle or a non-map ledger cell refuses here even when every
/// name matches, because replay assumes this shape.
fn check_supported_ledger_shape(
    abi_order: &[(String, String)],
    exec_rows: &[(u64, String, String)],
    enrollment: &MapEnrollment,
) -> Result<(), AppError> {
    let mismatch = || {
        map_error(
            "map-ledger-layout-mismatch",
            "the enrolled bundle layout is not the supported single-map layout",
        )
    };
    if abi_order.len() != 1 || exec_rows.len() != 1 || enrollment.ledger_cells.len() != 1 {
        return Err(mismatch());
    }
    if abi_order[0].1 != expected_ledger_map_type(enrollment)? {
        return Err(mismatch());
    }
    if exec_rows[0].0 != 0 || enrollment.ledger_cells[0].cell != 0 {
        return Err(mismatch());
    }
    Ok(())
}

/// Exec cell rows from the enrolled exec bytes: `cells[]` with exact
/// `{index, compactName, descriptor}` per row, in file order.
fn exec_cell_rows(exec_bytes: &[u8]) -> Result<Vec<(u64, String, String)>, AppError> {
    let bundle = || {
        map_error(
            "map-artifact-missing",
            "the enrolled exec bundle does not carry the pinned cell rows",
        )
    };
    let value: Value = serde_json::from_slice(exec_bytes).map_err(|_| bundle())?;
    let cells = value
        .get("cells")
        .and_then(Value::as_array)
        .ok_or_else(bundle)?;
    if cells.is_empty() {
        return Err(bundle());
    }
    let mut out = Vec::with_capacity(cells.len());
    for entry in cells {
        let obj = entry.as_object().ok_or_else(bundle)?;
        let index = obj
            .get("index")
            .and_then(Value::as_u64)
            .ok_or_else(bundle)?;
        let compact = obj
            .get("compactName")
            .and_then(Value::as_str)
            .ok_or_else(bundle)?;
        let descriptor = obj
            .get("descriptor")
            .and_then(Value::as_str)
            .ok_or_else(bundle)?;
        if compact.is_empty() || descriptor.is_empty() {
            return Err(bundle());
        }
        out.push((index, compact.to_string(), descriptor.to_string()));
    }
    Ok(out)
}

/// Real byte verification of the code-owned contract identity: the actual
/// `source.cabol` / ABI / exec files under the proof-index directory must
/// hash to the enrolled digests, the ABI order and exec rows must agree
/// with each other and equal the enrolled `ledger_cells` exactly, and the
/// canonical layout freeze must equal `ledger_layout_sha256`. Runs before
/// any check/prove/verify; every mismatch fails closed. No hashes are
/// invented here: only the two enrolled rows reach this.
fn verify_enrolled_source_identity(
    out_dir: &Path,
    enrollment: &MapEnrollment,
) -> Result<(), AppError> {
    let source = read_bounded(
        &out_dir.join(MAP_SOURCE_FILENAME),
        MAP_SOURCE_MAX_BYTES,
        "the enrolled map source artifact could not be read",
    )?;
    verify_artifact_digest(
        &source,
        enrollment.source_sha256,
        "the map source artifact is not the enrolled contract source",
    )?;
    let abi = read_bounded(
        &out_dir.join(MAP_ABI_FILENAME),
        MAP_ABI_MAX_BYTES,
        "the enrolled map ABI artifact could not be read",
    )?;
    verify_artifact_digest(
        &abi,
        enrollment.abi_sha256,
        "the map ABI artifact is not the enrolled contract ABI",
    )?;
    let exec = read_bounded(
        &out_dir.join(MAP_EXEC_FILENAME),
        MAP_EXEC_MAX_BYTES,
        "the enrolled map exec artifact could not be read",
    )?;
    verify_artifact_digest(
        &exec,
        enrollment.exec_sha256,
        "the map exec artifact is not the enrolled contract exec",
    )?;
    let abi_order = abi_storage_order(&abi)?;
    let exec_rows = exec_cell_rows(&exec)?;
    // The replay assumes one exact map at cell 0: enforce that supported
    // shape before the name/descriptor equality below.
    check_supported_ledger_shape(&abi_order, &exec_rows, enrollment)?;
    let mismatch = || {
        map_error(
            "map-ledger-layout-mismatch",
            "the enrolled bundle layout is not the enrolled map layout",
        )
    };
    if abi_order.len() != exec_rows.len() || exec_rows.len() != enrollment.ledger_cells.len() {
        return Err(mismatch());
    }
    for (index, ((abi_name, _), (exec_index, exec_name, exec_descriptor))) in abi_order
        .iter()
        .zip(exec_rows.iter())
        .enumerate()
    {
        let enrolled: &LedgerCellRow = &enrollment.ledger_cells[index];
        if abi_name != exec_name
            || abi_name != enrolled.compact_name
            || *exec_index != enrolled.cell
            || *exec_name != enrolled.compact_name
            || *exec_descriptor != enrolled.descriptor
        {
            return Err(mismatch());
        }
    }
    if canonical_ledger_layout_sha256(enrollment.ledger_cells) != enrollment.ledger_layout_sha256 {
        return Err(mismatch());
    }
    Ok(())
}

/// The empty C1 contract state: a one-field array holding an empty map, the
/// same state model the independent oracle harness executes.
fn empty_ledger() -> MapLedger {
    let map: HashMap<AlignedValue, MapLedger, InMemoryDB> = HashMap::new();
    let array: Array<MapLedger, InMemoryDB> = Array::new().push(MapLedger::Map(map));
    MapLedger::Array(array)
}

/// Thread the bounded public entries through the exact upstream insert program
/// to rebuild the verify-mode replay state. Every entry executes; the VM
/// decides the outcome. The program variant follows the entry value kind:
/// Uint64 entries run the integer insert, Field entries the DATA insert.
fn build_initial_ledger(entries: &[InitialStateEntry]) -> Result<MapLedger, AppError> {
    let failed = || {
        map_error(
            "map-replay-failed",
            "the public initial ledger state does not replay",
        )
    };
    let mut state = empty_ledger();
    for entry in entries {
        let program = match &entry.value {
            InitialStateValue::Uint64(value) => expected_insert_program(&entry.key, *value)?,
            InitialStateValue::Field32(value) => expected_insert_field_program(&entry.key, value)?,
        };
        let initial = vec![VmValue::new(ValueStrength::Strong, state)];
        match run_program(&initial, &program, None, &INITIAL_COST_MODEL) {
            Ok(results) => {
                state = results
                    .stack
                    .last()
                    .map(|cell| cell.value.clone())
                    .ok_or_else(failed)?;
            }
            Err(_) => return Err(failed()),
        }
    }
    Ok(state)
}

/// Execute one public program in verify mode with the pinned cost model: an
/// unbounded measurement run must accept, and the exact measured bound must
/// accept identically (the oracle harness gas convention). The upstream VM
/// alone decides; any refusal fails closed.
fn exec_verify_replay(
    state: &MapLedger,
    program: &[MapOperation],
) -> Result<RunningCost, AppError> {
    let failed = || {
        map_error(
            "map-replay-failed",
            "the verify-mode replay of the public transcript refused",
        )
    };
    let initial = vec![VmValue::new(ValueStrength::Strong, state.clone())];
    let measured = match run_program(&initial, program, None, &INITIAL_COST_MODEL) {
        Ok(results) => results.gas_cost,
        Err(_) => return Err(failed()),
    };
    let bounded = vec![VmValue::new(ValueStrength::Strong, state.clone())];
    match run_program(&bounded, program, Some(measured), &INITIAL_COST_MODEL) {
        Ok(_) => Ok(measured),
        Err(_) => Err(map_error(
            "map-replay-failed",
            "the bounded verify-mode replay gas re-run refused",
        )),
    }
}

/// Full public replay for the requested circuit from the SAME validated typed
/// programs the transcript binding already checked: execute them in verify
/// mode against the request-carried public initial state. Inserts thread
/// state into the read; the read must accept with the claimed value.
/// Standalone inserts verify their own post-state through the adapter-built
/// read-back (the circuit returns `[]`, so no request claim exists to check).
/// The returned gas always covers the FULL circuit program — the 4-op read,
/// the whole 9-op insert+read, or the standalone 5-op insert — never just a
/// trailing segment.
fn replay_validated_programs(
    request: &ValidatedMapRequest,
    programs: &TypedMapPrograms,
) -> Result<RunningCost, AppError> {
    let state = build_initial_ledger(&request.initial_state)?;
    match programs {
        TypedMapPrograms::Read { actual } => exec_verify_replay(&state, actual),
        TypedMapPrograms::InsertAndRead { insert, read } => {
            let inserted = vec![VmValue::new(ValueStrength::Strong, state.clone())];
            let next = match run_program(&inserted, insert, None, &INITIAL_COST_MODEL) {
                Ok(results) => results
                    .stack
                    .last()
                    .map(|cell| cell.value.clone())
                    .ok_or_else(|| {
                        map_error(
                            "map-replay-failed",
                            "the insert replay left no threaded state",
                        )
                    })?,
                Err(_) => {
                    return Err(map_error(
                        "map-replay-failed",
                        "the insert replay refused",
                    ));
                }
            };
            // The threaded read must accept against the post-insert state;
            // its gas is a segment check only. The reported bound below
            // measures the full nine-op program from the initial state.
            exec_verify_replay(&next, read)?;
            exec_verify_replay(&state, &programs.full())
        }
        TypedMapPrograms::Insert { insert, read_back } => {
            let inserted = vec![VmValue::new(ValueStrength::Strong, state.clone())];
            let next = match run_program(&inserted, insert, None, &INITIAL_COST_MODEL) {
                Ok(results) => results
                    .stack
                    .last()
                    .map(|cell| cell.value.clone())
                    .ok_or_else(|| {
                        map_error(
                            "map-replay-failed",
                            "the insert replay left no threaded state",
                        )
                    })?,
                Err(_) => {
                    return Err(map_error(
                        "map-replay-failed",
                        "the insert replay refused",
                    ));
                }
            };
            // The post-state must carry the written entry: the adapter-built
            // read-back accepts against it in verify mode. A lying transcript
            // (or a tampered written value) refuses here, never as a proof.
            // The reported bound below measures the full five-op program from
            // the initial state.
            exec_verify_replay(&next, read_back)?;
            exec_verify_replay(&state, &programs.full())
        }
    }
}

/// Byte-bounded read of the uncommitted private SDK `/check` body (raw tagged
/// binary). The bytes carry actual binding/randomness/communications/public and
/// private transcripts; this function never fabricates them.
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

/// Pinned tagged decode of the enrolled check body: the exact upstream `/check`
/// shape `(ProofPreimageVersioned, Option<WrappedIr>)` from
/// `proof-server/src/endpoints.rs`. Tagged framing is enforced by
/// `serialize::tagged_deserialize`; guessed JSON ABIs are never attempted.
/// Decode failures are honest framing errors; no bytes are ever logged.
fn decode_check_body(
    bytes: &[u8],
) -> Result<(ProofPreimageVersioned, Option<WrappedIr>), AppError> {
    serialize::tagged_deserialize::<(ProofPreimageVersioned, Option<WrappedIr>)>(
        &mut &bytes[..],
    )
    .map_err(|_| {
        map_error(
            "map-checkbody-malformed",
            "the private check-body is not a tagged (ProofPreimageVersioned, Option<WrappedIr>) body",
        )
    })
}

/// Accept only the enrolled preimage version. The upstream discriminant for V2
/// is `1`; the old `0` discriminant already refuses inside deserialization.
fn accept_v2_preimage(
    versioned: ProofPreimageVersioned,
) -> Result<std::sync::Arc<ProofPreimage>, AppError> {
    match versioned {
        ProofPreimageVersioned::V2(inner) => Ok(inner),
        _ => Err(map_error(
            "map-preimage-version-unsupported",
            "only V2 proof preimages are enrolled",
        )),
    }
}

/// Byte-bounded read of a private raw SDK file (prove body or prove reply).
/// Carries actual binding material; this function never fabricates bytes and
/// never logs them.
fn read_sdk_bytes(path: &Path, cap: u64, what_read: &'static str) -> Result<Vec<u8>, AppError> {
    let (read_failed, malformed) = match what_read {
        "prove-body" => ("map-sdkprove-read-failed", "map-sdkprove-malformed"),
        _ => ("map-sdkreply-read-failed", "map-sdkreply-malformed"),
    };
    let file = fs::File::open(path).map_err(|_| {
        map_error(
            read_failed,
            "the private SDK file could not be opened",
        )
    })?;
    let len = file.metadata().map_err(|_| {
        map_error(
            read_failed,
            "the private SDK file could not be statted",
        )
    })?;
    if len.len() > cap {
        return Err(map_error(
            read_failed,
            "the private SDK file exceeds its size bound",
        ));
    }
    let mut bytes = Vec::new();
    file.take(cap + 1).read_to_end(&mut bytes).map_err(|_| {
        map_error(
            read_failed,
            "the private SDK file could not be read",
        )
    })?;
    if bytes.len() as u64 > cap {
        return Err(map_error(
            read_failed,
            "the private SDK file exceeds its size bound",
        ));
    }
    if bytes.is_empty() {
        return Err(map_error(malformed, "the private SDK file is empty"));
    }
    Ok(bytes)
}

/// Pinned typed decode of the SDK `/prove` body: the exact upstream shape
/// `(ProofPreimageVersioned, Option<ProvingKeyMaterial>, Option<Fr>)` from
/// `proof-server/src/endpoints.rs` (`prove`, pinned revision `b355195`).
/// Key material is REQUIRED: a `None` body never falls back to built-in
/// resolver keys (requests cannot self-enroll circuits). The version must be
/// V2. Decode failures are honest framing errors; no bytes are ever logged.
fn decode_sdk_prove_body(
    bytes: &[u8],
) -> Result<
    (
        ProofPreimageVersioned,
        std::sync::Arc<ProofPreimage>,
        ProvingKeyMaterial,
        Option<Fr>,
    ),
    AppError,
> {
    let (versioned, material, binding_override) = serialize::tagged_deserialize::<(
        ProofPreimageVersioned,
        Option<ProvingKeyMaterial>,
        Option<Fr>,
    )>(&mut &bytes[..])
    .map_err(|_| {
        map_error(
            "map-sdkprove-malformed",
            "the SDK prove body is not a tagged (ProofPreimageVersioned, Option<ProvingKeyMaterial>, Option<Fr>) body",
        )
    })?;
    let ppi = match &versioned {
        ProofPreimageVersioned::V2(inner) => inner.clone(),
        _ => {
            return Err(map_error(
                "map-preimage-version-unsupported",
                "only V2 proof preimages are enrolled",
            ));
        }
    };
    let material = material.ok_or(map_error(
        "map-sdkprove-keymaterial-missing",
        "the SDK prove body carries no proving key material",
    ))?;
    Ok((versioned, ppi, material, binding_override))
}

/// Bind the SDK pair: the raw original PPI inside the `/prove` body must
/// tagged-serialize EXACTLY to the `/check` PPI before any override is
/// applied. The typed pair probe pins this equality on the actual captures;
/// a mismatched pair refuses here, never as a proof.
fn check_sdk_pair_matches(
    check: &ProofPreimageVersioned,
    sdk: &ProofPreimageVersioned,
) -> Result<(), AppError> {
    let mut expected = Vec::new();
    serialize::tagged_serialize(check, &mut expected).map_err(|_| {
        map_error(
            "map-sdkprove-pair-mismatch",
            "the SDK prove preimage is not the checked preimage",
        )
    })?;
    let mut actual = Vec::new();
    serialize::tagged_serialize(sdk, &mut actual).map_err(|_| {
        map_error(
            "map-sdkprove-pair-mismatch",
            "the SDK prove preimage is not the checked preimage",
        )
    })?;
    if expected != actual {
        return Err(map_error(
            "map-sdkprove-pair-mismatch",
            "the SDK prove preimage is not the checked preimage",
        ));
    }
    Ok(())
}

/// Bind the carried key material to the already-verified enrolled artifacts:
/// all three byte strings (IR, prover key, verifier key) must EQUAL the
/// enrolled circuit bytes. Requests cannot self-enroll key material.
fn check_sdk_key_material(
    material: &ProvingKeyMaterial,
    artifacts: &VerifiedMapArtifacts,
) -> Result<(), AppError> {
    if material.ir_source != artifacts.bzkir {
        return Err(map_error(
            "map-sdkprove-ir-mismatch",
            "the SDK key material IR is not the enrolled map-circuit IR",
        ));
    }
    if material.prover_key != artifacts.prover_key {
        return Err(map_error(
            "map-sdkprove-prover-key-mismatch",
            "the SDK key material prover key is not the enrolled prover key",
        ));
    }
    if material.verifier_key != artifacts.verifier_key {
        return Err(map_error(
            "map-sdkprove-verifier-key-mismatch",
            "the SDK key material verifier key is not the enrolled verifier key",
        ));
    }
    Ok(())
}

/// Apply exactly the upstream `/prove` binding override: clone the original
/// PPI and assign ONLY `binding_input` from the actual `Some(Fr)` override,
/// as `proof-server/src/endpoints.rs` does. No value is invented and no
/// cryptographic math is hand-rolled here. A `None` override is authentic
/// (the server proves the original PPI) and is preserved as-is. Returns the
/// effective preimage plus whether an override was applied.
fn apply_sdk_binding_override(
    ppi: &ProofPreimage,
    binding_override: Option<Fr>,
) -> (ProofPreimage, bool) {
    match binding_override {
        Some(binding_input) => {
            let mut effective = ppi.clone();
            effective.binding_input = binding_input;
            (effective, true)
        }
        None => (ppi.clone(), false),
    }
}

/// Strict version/type decode of the captured SDK `/prove` reply: the tagged
/// `ledger::structure::ProofVersioned` with only V2 admitted. Decode failures
/// are honest framing errors; no bytes are ever logged.
fn decode_sdk_prove_response(bytes: &[u8]) -> Result<ProofVersioned, AppError> {
    let versioned =
        serialize::tagged_deserialize::<ProofVersioned>(&mut &bytes[..]).map_err(|_| {
            map_error(
                "map-sdkreply-malformed",
                "the SDK prove reply is not a tagged ProofVersioned reply",
            )
        })?;
    if matches!(versioned, ProofVersioned::V2(_)) {
        Ok(versioned)
    } else {
        Err(map_error(
            "map-sdkreply-version-unsupported",
            "only V2 SDK proofs are enrolled",
        ))
    }
}

/// Encode one typed program exactly as the pinned upstream bridge builds the
/// SDK preimage (`onchain-runtime-wasm/src/primitives.rs`, function
/// `proof_data_into_serialized_preimage`): public transcript inputs are the
/// concatenation of `Op::<ResultModeVerify, _>::field_repr` over the ACTUAL
/// operations in order, and public transcript outputs are the concatenation
/// of each `Popeq` result's `value_only_field_repr` in order. Count, order
/// and every vector element bind; membership of isolated key/value fields in
/// the preimage vectors is never sufficient.
fn transcript_vectors(program: &[MapOperation]) -> (Vec<Fr>, Vec<Fr>) {
    let mut inputs = Vec::new();
    for op in program {
        op.field_repr(&mut inputs);
    }
    let mut outputs = Vec::new();
    for op in program {
        if let MapOperation::Popeq { result, .. } = op {
            result.value_only_field_repr(&mut outputs);
        }
    }
    (inputs, outputs)
}

/// The request's typed program(s), validated exactly against the code-owned
/// C1 rows. ONE value threads through transcript binding AND verify-mode
/// replay, so the requested program can never differ from the proven and
/// replayed one: the same `Vec<MapOperation>` enters all three stages.
enum TypedMapPrograms {
    Read {
        actual: Vec<MapOperation>,
    },
    InsertAndRead {
        insert: Vec<MapOperation>,
        read: Vec<MapOperation>,
    },
    /// A standalone disclosed insert (`update_balance`, `update_registry`):
    /// the requested 5-op insert plus the adapter-built verification read
    /// (`read_back`), which the replay runs against the post-insert state to
    /// prove the entry landed. The circuit itself returns `[]`.
    Insert {
        insert: Vec<MapOperation>,
        read_back: Vec<MapOperation>,
    },
}

impl TypedMapPrograms {
    /// The full proven program in execution order: the 4-op read, the 5-op
    /// insert followed by the 4-op read, or the standalone 5-op insert.
    fn full(&self) -> Vec<MapOperation> {
        match self {
            TypedMapPrograms::Read { actual } => actual.clone(),
            TypedMapPrograms::InsertAndRead { insert, read } => {
                insert.iter().chain(read.iter()).cloned().collect()
            }
            TypedMapPrograms::Insert { insert, .. } => insert.clone(),
        }
    }
}

/// Build the request's typed program(s) from its ops and `callArguments` and
/// compare each segment exactly against the code-owned C1 rows (the same
/// `field_vec` equality the row tests pin). A reordered/duplicated limb,
/// wrong cell, altered push payload/flag or rewritten popeq result refuses
/// here with `map-program-mismatch`, before any proof call.
fn validated_typed_programs(
    request: &ValidatedMapRequest,
) -> Result<TypedMapPrograms, AppError> {
    let unsupported = || {
        map_error(
            "map-request-boundary-unsupported",
            "the requested map circuit has no enrolled typed row",
        )
    };
    if request.circuit == MAP_CIRCUIT_READ {
        let claim = request.claimed_value.ok_or_else(unsupported)?;
        let expected = expected_read_program(&request.account_key, claim)?;
        let actual = request_program_from_ops(&request.transcript_ops)?;
        check_program_matches_expected(&actual, &expected)?;
        Ok(TypedMapPrograms::Read { actual })
    } else if request.circuit == MAP_CIRCUIT_INSERT_AND_READ {
        let written = request.new_balance.ok_or_else(unsupported)?;
        let claim = request.claimed_value.ok_or_else(unsupported)?;
        if request.transcript_ops.len() != 9 {
            return Err(unsupported());
        }
        let expected_insert = expected_insert_program(&request.account_key, written)?;
        let expected_read = expected_read_program(&request.account_key, claim)?;
        let actual_insert = request_program_from_ops(&request.transcript_ops[..5])?;
        let actual_read = request_program_from_ops(&request.transcript_ops[5..])?;
        check_program_matches_expected(&actual_insert, &expected_insert)?;
        check_program_matches_expected(&actual_read, &expected_read)?;
        Ok(TypedMapPrograms::InsertAndRead {
            insert: actual_insert,
            read: actual_read,
        })
    } else if request.circuit == MAP_CIRCUIT_UPDATE_BALANCE {
        let written = request.new_balance.ok_or_else(unsupported)?;
        if request.transcript_ops.len() != 5 {
            return Err(unsupported());
        }
        let expected_insert = expected_insert_program(&request.account_key, written)?;
        let actual_insert = request_program_from_ops(&request.transcript_ops)?;
        check_program_matches_expected(&actual_insert, &expected_insert)?;
        let read_back = expected_read_program(&request.account_key, written)?;
        Ok(TypedMapPrograms::Insert {
            insert: actual_insert,
            read_back,
        })
    } else if request.circuit == MAP_CIRCUIT_UPDATE_REGISTRY {
        let payload = request.payload.ok_or_else(unsupported)?;
        if request.transcript_ops.len() != 5 {
            return Err(unsupported());
        }
        let expected_insert = expected_insert_field_program(&request.account_key, &payload)?;
        let actual_insert = request_program_from_ops(&request.transcript_ops)?;
        check_program_matches_expected(&actual_insert, &expected_insert)?;
        let read_back = expected_read_field_program(&request.account_key, &payload)?;
        Ok(TypedMapPrograms::Insert {
            insert: actual_insert,
            read_back,
        })
    } else if request.circuit == MAP_CIRCUIT_READ_REGISTRY {
        let claim = request.claimed_field_value.ok_or_else(unsupported)?;
        let expected = expected_read_field_program(&request.account_key, &claim)?;
        let actual = request_program_from_ops(&request.transcript_ops)?;
        check_program_matches_expected(&actual, &expected)?;
        Ok(TypedMapPrograms::Read { actual })
    } else if request.circuit == MAP_CIRCUIT_INSERT_AND_READ_REGISTRY {
        let written = request.payload.ok_or_else(unsupported)?;
        let claim = request.claimed_field_value.ok_or_else(unsupported)?;
        if request.transcript_ops.len() != 9 {
            return Err(unsupported());
        }
        let expected_insert = expected_insert_field_program(&request.account_key, &written)?;
        let expected_read = expected_read_field_program(&request.account_key, &claim)?;
        let actual_insert = request_program_from_ops(&request.transcript_ops[..5])?;
        let actual_read = request_program_from_ops(&request.transcript_ops[5..])?;
        check_program_matches_expected(&actual_insert, &expected_insert)?;
        check_program_matches_expected(&actual_read, &expected_read)?;
        Ok(TypedMapPrograms::InsertAndRead {
            insert: actual_insert,
            read: actual_read,
        })
    } else {
        Err(unsupported())
    }
}

/// Bind the request to the ACTUAL preimage through the exact upstream
/// encoders: the full validated program's input/output vectors must EQUAL the
/// preimage's public transcript vectors element for element. A reordered,
/// duplicated, truncated or extended preimage vector refuses even when every
/// requested key/value field is still present somewhere in it; a requested
/// program that differs from the proven one refuses even when its key/value
/// memberships are unchanged. Standalone inserts carry no `popeq`, so their
/// preimage outputs must be exactly empty. Fails closed before any proving and
/// never rebuilds transcripts from assumptions. The SDK opening, binding input
/// and communications commitment in the preimage are preserved untouched.
fn check_claim_binding(
    programs: &TypedMapPrograms,
    ppi: &ProofPreimage,
) -> Result<(), AppError> {
    let full = programs.full();
    let (inputs, outputs) = transcript_vectors(&full);
    if ppi.public_transcript_inputs != inputs {
        return Err(map_error(
            "map-program-mismatch",
            "the preimage transcript inputs are not the requested program's exact inputs",
        ));
    }
    if ppi.public_transcript_outputs != outputs {
        return Err(map_error(
            "map-claim-mismatch",
            "the preimage transcript outputs are not the requested claim's exact outputs",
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

fn verify_artifact_digest(bytes: &[u8], expected_sha256: &str, what: &'static str) -> Result<(), AppError> {
    if sha256_hex(bytes) != expected_sha256 {
        return Err(map_error(
            "map-artifact-digest-mismatch",
            what,
        ));
    }
    Ok(())
}

struct VerifiedMapArtifacts {
    bzkir: Vec<u8>,
    prover_key: Vec<u8>,
    verifier_key: Vec<u8>,
    zkir_text: Vec<u8>,
}

fn read_bounded(path: &Path, cap: u64, what: &'static str) -> Result<Vec<u8>, AppError> {
    let file = fs::File::open(path).map_err(|_| {
        map_error(
            "map-artifact-read-failed",
            what,
        )
    })?;
    let len = file.metadata().map_err(|_| {
        map_error(
            "map-artifact-read-failed",
            what,
        )
    })?;
    if len.len() > cap {
        return Err(map_error(
            "map-artifact-read-failed",
            what,
        ));
    }
    let mut bytes = Vec::new();
    file.take(cap + 1).read_to_end(&mut bytes).map_err(|_| {
        map_error(
            "map-artifact-read-failed",
            what,
        )
    })?;
    if bytes.len() as u64 > cap {
        return Err(map_error(
            "map-artifact-read-failed",
            what,
        ));
    }
    Ok(bytes)
}

fn resolve_index_path(out_dir: &Path, stated: &str) -> Result<PathBuf, AppError> {
    let relative = Path::new(stated);
    if relative.is_absolute()
        || relative
            .components()
            .any(|c| matches!(c, std::path::Component::ParentDir))
    {
        return Err(map_error(
            "map-artifact-path-invalid",
            "a proof-index artifact path is not out-dir-relative",
        ));
    }
    Ok(out_dir.join(relative))
}

fn json_str<'a>(value: &'a Value, key: &str) -> Result<&'a str, AppError> {
    value.get(key).and_then(Value::as_str).ok_or(map_error(
        "map-artifact-missing",
        "a proof-index artifact field is missing",
    ))
}

fn json_u64(value: &Value, key: &str) -> Result<u64, AppError> {
    value.get(key).and_then(Value::as_u64).ok_or(map_error(
        "map-artifact-missing",
        "a proof-index artifact field is missing",
    ))
}

fn json_bool(value: &Value, key: &str) -> Result<bool, AppError> {
    value.get(key).and_then(Value::as_bool).ok_or(map_error(
        "map-artifact-missing",
        "a proof-index artifact field is missing",
    ))
}

fn json_obj<'a>(value: &'a Value, key: &str) -> Result<&'a Value, AppError> {
    value.get(key).filter(|v| v.is_object()).ok_or(map_error(
        "map-artifact-missing",
        "a proof-index artifact object is missing",
    ))
}

fn json_arr<'a>(value: &'a Value, key: &str) -> Result<&'a Vec<Value>, AppError> {
    value.get(key).and_then(Value::as_array).ok_or(map_error(
        "map-artifact-missing",
        "a proof-index artifact array is missing",
    ))
}

fn read_verified_map_artifact(
    row: &Value,
    key: &str,
    out_dir: &Path,
    cap: u64,
    expected_sha256: &str,
    expected_generation_status: &str,
) -> Result<Vec<u8>, AppError> {
    let entry = json_obj(row, key)?;
    let stated_path = json_str(entry, "path")?;
    let byte_length = json_u64(entry, "byteLength")? as usize;
    let stated_md5 = json_str(entry, "contentDigest")?;
    let algorithm = json_str(entry, "digestAlgorithm")?;
    if algorithm != "md5" {
        return Err(map_error(
            "map-artifact-digest-mismatch",
            "a proof-index artifact names an unverifiable digest algorithm",
        ));
    }
    if !json_bool(entry, "present")?
        || !json_bool(entry, "trustedForCurrentCompile")?
        || json_bool(entry, "stale")?
        || json_str(entry, "generationStatus")? != expected_generation_status
    {
        return Err(map_error(
            "map-artifact-untrusted",
            "a proof-index artifact is not trusted for the current compile",
        ));
    }
    let path = resolve_index_path(out_dir, stated_path)?;
    let bytes = read_bounded(
        &path,
        cap,
        "a proof-index artifact could not be read",
    )?;
    if bytes.len() != byte_length || md5_hex(&bytes) != stated_md5 {
        return Err(map_error(
            "map-artifact-digest-mismatch",
            "a proof-index artifact does not match its recorded digest",
        ));
    }
    verify_artifact_digest(
        &bytes,
        expected_sha256,
        "an artifact is not the enrolled map-circuit artifact",
    )?;
    Ok(bytes)
}

/// Resolve the enrolled circuit artifacts through the native proof index (same
/// index layout as v1): per-circuit rows under `officialDirectProofArtifacts`,
/// SHA-256 checked against the CODE-OWNED enrollment row — never against
/// request-supplied digests — plus the enrolled return boundary (`Uint<64>`
/// or `Field`).
fn resolve_map_artifacts(
    index: &Value,
    enrollment: &MapEnrollment,
    out_dir: &Path,
) -> Result<VerifiedMapArtifacts, AppError> {
    let missing = || {
        map_error(
            "map-artifact-missing",
            "the proof index names no artifact row for the enrolled map circuit",
        )
    };
    let artifacts = json_obj(index, "officialDirectProofArtifacts").map_err(|_| missing())?;
    let circuits = json_arr(artifacts, "circuits").map_err(|_| missing())?;
    let row = circuits
        .iter()
        .filter(|row| row.is_object())
        .find(|row| {
            row.get("circuit")
                .and_then(Value::as_str)
                .is_some_and(|name| name == enrollment.circuit)
        })
        .ok_or_else(missing)?;
    let bzkir = read_verified_map_artifact(
        row,
        "binaryZkir",
        out_dir,
        MAP_BZKIR_MAX_BYTES,
        enrollment.bzkir_sha256,
        "generated-current",
    )?;
    let prover_key = read_verified_map_artifact(
        row,
        "proverKey",
        out_dir,
        MAP_PROVER_KEY_MAX_BYTES,
        enrollment.prover_key_sha256,
        "generated-current",
    )?;
    let verifier_key = read_verified_map_artifact(
        row,
        "verifierKey",
        out_dir,
        MAP_VERIFIER_KEY_MAX_BYTES,
        enrollment.verifier_key_sha256,
        "generated-current",
    )?;
    let zkir_text = read_verified_map_artifact(
        row,
        "textZkir",
        out_dir,
        MAP_ZKIR_TEXT_MAX_BYTES,
        enrollment.zkir_text_sha256,
        "promoted-current",
    )?;
    check_map_return_boundary(index, enrollment)?;
    Ok(VerifiedMapArtifacts {
        bzkir,
        prover_key,
        verifier_key,
        zkir_text,
    })
}

/// Defense in depth: the adapter emits the enrolled return value, so the proof
/// index must actually expect the enrolled return type for this circuit.
/// Integer reads (`Uint<64>`) must present an 8-byte return; DATA reads
/// (`Field`) must present a 32-byte return (the canonical scalar encoding);
/// standalone inserts (`[]`) must present NO return value, with the byte
/// length absent or zero (the OCaml emitter records no byte length for `[]`).
fn check_map_return_boundary(index: &Value, enrollment: &MapEnrollment) -> Result<(), AppError> {
    let missing = || {
        map_error(
            "map-artifact-missing",
            "the proof index names no output row for the enrolled map circuit",
        )
    };
    let runner = json_obj(index, "officialDirectProofRunner").map_err(|_| missing())?;
    let contract = json_obj(runner, "proofRunnerOutputContract").map_err(|_| missing())?;
    let circuits = json_arr(contract, "circuits").map_err(|_| missing())?;
    let row = circuits
        .iter()
        .filter(|row| row.is_object())
        .find(|row| {
            row.get("compactName")
                .and_then(Value::as_str)
                .is_some_and(|name| name == enrollment.circuit)
        })
        .ok_or_else(missing)?;
    let present = row
        .get("returnValuePresent")
        .and_then(Value::as_bool)
        .unwrap_or(false);
    let expected = json_obj(row, "returnValue").map_err(|_| missing())?;
    let return_type = json_str(expected, "returnType").map_err(|_| missing())?;
    if enrollment.return_type == MAP_RETURN_TYPE_UNIT {
        if present {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "the enrolled map insert boundary must present no return value",
            ));
        }
        if return_type != MAP_RETURN_TYPE_UNIT {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "the enrolled map insert boundary return value must be []",
            ));
        }
        let len_ok = match expected.get("returnExactByteLength") {
            None | Some(Value::Null) => true,
            Some(Value::Number(length)) => length.as_u64() == Some(0),
            _ => false,
        };
        if !len_ok {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "the enrolled map insert boundary return value must be []",
            ));
        }
        return Ok(());
    }
    if !present {
        return Err(map_error(
            "map-request-boundary-unsupported",
            "the enrolled map boundary must present a return value",
        ));
    }
    let return_len = json_u64(expected, "returnExactByteLength").map_err(|_| missing())? as usize;
    if enrollment.return_type == MAP_RETURN_TYPE_FIELD {
        if return_type != MAP_RETURN_TYPE_FIELD
            || return_type != enrollment.return_type
            || return_len != MAP_RETURN_FIELD_BYTES
        {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "the enrolled map boundary return value must be Field",
            ));
        }
        return Ok(());
    }
    if return_type != enrollment.return_type
        || return_type != MAP_RETURN_TYPE
        || return_len != MAP_RETURN_BYTES
    {
        return Err(map_error(
            "map-request-boundary-unsupported",
            "the enrolled map boundary return value must be Uint<64>",
        ));
    }
    Ok(())
}

/// The adapter-emitted return bytes for the enrolled circuit: the 8-byte
/// little-endian claim for `Uint<64>` reads, the 32-byte canonical Field
/// claim for `Field` reads, empty for `[]` standalone inserts (which carry
/// no `popeq` output and no claimed value).
fn proof_return_bytes(
    request: &ValidatedMapRequest,
    enrollment: &MapEnrollment,
) -> Result<Vec<u8>, AppError> {
    if enrollment.return_type == MAP_RETURN_TYPE_UNIT {
        if request.claimed_value.is_some() || request.claimed_field_value.is_some() {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "a standalone map insert carries no claimed return value",
            ));
        }
        return Ok(Vec::new());
    }
    if enrollment.return_type == MAP_RETURN_TYPE {
        if request.claimed_field_value.is_some() {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "an integer map read carries no Field claim",
            ));
        }
        let claimed = request.claimed_value.ok_or(map_error(
            "map-request-boundary-unsupported",
            "the enrolled read boundary must carry a claimed value",
        ))?;
        return Ok(claimed.to_le_bytes().to_vec());
    }
    if enrollment.return_type == MAP_RETURN_TYPE_FIELD {
        if request.claimed_value.is_some() {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "a Field map read carries no integer claim",
            ));
        }
        let claimed = request.claimed_field_value.ok_or(map_error(
            "map-request-boundary-unsupported",
            "the enrolled Field read boundary must carry a claimed Field value",
        ))?;
        // Defense in depth: the Field claim must be a canonical `< p`
        // scalar even though request validation already enforces it.
        if Fr::from_le_bytes(&claimed).is_none() {
            return Err(map_error(
                "map-request-boundary-unsupported",
                "the enrolled Field read boundary claim is not canonical",
            ));
        }
        return Ok(claimed.to_vec());
    }
    Err(map_error(
        "map-request-boundary-unsupported",
        "the enrolled map boundary names no supported return type",
    ))
}

/// Explicit map dispatcher + enrollment plumbing. Fails closed until C1
/// artifacts are enrolled; never emits a proof claim on a refused path. Past
/// enrollment every stage is a genuine upstream call: enrolled digest checks,
/// tagged decode, `check`, exact-row comparison plus verify-mode replay,
/// `Zkir::prove` (returning the authoritative pis) and explicit client-side
/// `verify` of those pis, which is the authoritative proof check.
pub async fn prove_map_and_verify(args: ProveMapAndVerifyArgs) -> Result<(), AppError> {
    let request: ValidatedMapRequest = read_validated_map_request(&args.request)?;
    validate_map_output_destinations(&args.proof_output, &args.verification_output)?;
    let enrollment: &MapEnrollment =
        lookup_enrollment(&request.profile, &request.contract, &request.circuit)?;
    check_circuit_shape_binding(&request.circuit, &request.transcript_ops, enrollment)?;
    let params_dir = params_dir_from_env()?;
    let out_dir = args.proof_artifacts.parent().ok_or(map_error(
        "map-artifact-missing",
        "the proof artifacts path has no parent directory",
    ))?;
    let index_bytes = read_bounded(
        &args.proof_artifacts,
        MAP_PROOF_INDEX_MAX_BYTES,
        "the proof index could not be read",
    )?;
    let index: Value = serde_json::from_slice(&index_bytes).map_err(|_| {
        map_error(
            "map-artifact-missing",
            "the proof index is not valid JSON",
        )
    })?;
    let artifacts = resolve_map_artifacts(&index, enrollment, out_dir)?;
    // Code-owned contract identity binds before any proof call: the actual
    // source/ABI/exec bytes under the proof-index directory must hash to
    // the enrolled digests and yield the enrolled ledger order.
    verify_enrolled_source_identity(out_dir, enrollment)?;
    let check_body = read_check_body_bytes(&request.check_body_path)?;
    let (versioned, wrapped_ir) = decode_check_body(&check_body)?;
    let ppi = accept_v2_preimage(versioned)?;
    // The enrolled IR is authoritative: a `None` body never falls back to
    // built-in resolver keys (requests cannot self-enroll circuits), and a
    // mismatched body refuses instead of proving the wrong circuit.
    let ir_bytes = wrapped_ir
        .map(|wrapped| wrapped.0)
        .ok_or(map_error(
            "map-ir-missing",
            "the check body carries no enrolled circuit IR",
        ))?;
    if ir_bytes != artifacts.bzkir {
        return Err(map_error(
            "map-ir-mismatch",
            "the check-body IR is not the enrolled map-circuit IR",
        ));
    }
    if ppi.key_location.0.as_ref() != enrollment.key_location {
        return Err(map_error(
            "map-key-location-mismatch",
            "the preimage key location is not the enrolled map location",
        ));
    }
    let ir = IrSource::load_from_tagged(Cursor::new(&artifacts.bzkir[..])).map_err(|_| {
        map_error(
            "map-ir-parse-failed",
            "the enrolled Midnight ZKIR artifact is invalid",
        )
    })?;
    require_no_skips(&ppi.check(&ir).map_err(|_| {
        map_error(
            "map-preimage-check-failed",
            "the proof preimage does not satisfy the enrolled circuit",
        )
    })?)?;
    let programs = validated_typed_programs(&request)?;
    check_claim_binding(&programs, &ppi)?;
    check_ledger_layout_binding(&request, enrollment)?;
    let replay_gas = replay_validated_programs(&request, &programs)?;

    let mut params =
        MidnightDataProvider::new(FetchMode::Synchronous, OutputMode::Log, Vec::new()).map_err(
            |_| {
                map_error(
                    "map-params-provider-init-failed",
                    "the Midnight parameter provider could not be initialized",
                )
            },
        )?;
    params.dir = params_dir;
    // Prove through the circuit IR itself so the returned statement is the
    // AUTHORITATIVE upstream pis vector (binding input, IR-enabled
    // communications commitment, then DeclarePubInput-selected inputs, per
    // `zkir/src/ir_vm.rs` preprocess). `ProofPreimage::prove` resolves keys
    // through a caller resolver but discards those pis; a reconstructed
    // binding+communications+transcripts statement is NOT the statement and
    // must never verify here. The SDK opening in the preimage is preserved
    // as-is. Every byte below borrows the verified artifacts; nothing moves,
    // so the enrolled key identity cannot split between proving and verifying.
    let prover_key =
        IrSource::load_prover_key_from_tagged(Cursor::new(&artifacts.prover_key[..])).map_err(
            |_| {
                map_error(
                    "map-prover-key-parse-failed",
                    "the enrolled prover key does not deserialize",
                )
            },
        )?;
    let (proof, pis, prove_skips) = ir
        .prove(OsRng, &params, prover_key, &ppi)
        .await
        .map_err(|_| {
            map_error(
                "map-proof-failed",
                "Midnight proof generation failed",
            )
        })?;
    require_no_skips(&prove_skips)?;

    // Explicit client-side verification of the AUTHORITATIVE pis returned by
    // `Zkir::prove` with the enrolled verifier key and the static verifier
    // set (good to k=14). `Zkir::prove` does NOT self-verify; this explicit
    // verification is the authoritative proof check.
    // No reconstructed statement ever verifies here.
    let verifier_key =
        serialize::tagged_deserialize::<VerifierKey>(&mut &artifacts.verifier_key[..]).map_err(
            |_| {
                map_error(
                    "map-verifier-key-parse-failed",
                    "the enrolled verifier key does not deserialize",
                )
            },
        )?;
    // The enrolled text ZKIR is digest-verified above and its digest is
    // reported in the run summary; deeper circuit-shape analysis plugs in here
    // once the first genuine C1 bundle lands (the upstream `check` above
    // already constrains the preimage against the enrolled binary IR).
    verifier_key
        .verify(&PARAMS_VERIFIER, &proof, pis.iter().copied())
        .map_err(|_| {
            map_error(
                "map-verification-failed",
                "the generated proof does not verify against its statement",
            )
        })?;

    let mut proof_bytes = Vec::new();
    serialize::tagged_serialize(&proof, &mut proof_bytes).map_err(|_| {
        map_error(
            "map-proof-serialization-failed",
            "the verified Midnight proof could not be serialized",
        )
    })?;
    let proof_digest = sha256_hex(&proof_bytes);

    let claim_bytes = proof_return_bytes(&request, enrollment)?;
    let proof_output = serde_json::json!({
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
        "proof": hex::encode(&proof_bytes),
        "returnValue": { "value": { "bytesHex": hex::encode(&claim_bytes) } },
    });
    let verification_output = serde_json::json!({
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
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
                map_error(
                    "map-output-write-failed",
                    "a map proof output file could not be created",
                )
            })?;
        serde_json::to_writer(&mut file, document).map_err(|_| {
            map_error(
                "map-output-write-failed",
                "a map proof output file could not be written",
            )
        })?;
        writeln!(file).map_err(|_| {
            map_error(
                "map-output-write-failed",
                "a map proof output file could not be written",
            )
        })?;
    }

    let summary = serde_json::json!({
        "format": "cabol-midnight-map-run-summary",
        "version": 1,
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
        "proofDigestSha256": proof_digest,
        "statementDigestSha256": statement_digest_hex(&pis),
        "replayGasCost": serde_json::to_value(&replay_gas).unwrap_or(Value::Null),
        "piSkips": prove_skips,
        "bindingSource": "sdk-check-body",
        "communicationsPreserved": ppi.communications_commitment.is_some(),
        "zkirTextSha256": sha256_hex(&artifacts.zkir_text),
        "artifactsVerified": true,
        "verified": true,
    });
    println!(
        "{}",
        serde_json::to_string(&summary).expect("in-memory JSON must serialize")
    );
    Ok(())
}

/// Explicit paired SDK dispatcher: the SAME native checks as
/// `prove_map_and_verify` (enrollment, all 8 artifact/source/layout digests,
/// exact typed full-op vectors, upstream `check`, verify-mode VM replay),
/// then the captured SDK pair: typed `/prove`-body decode with REQUIRED key
/// material, exact tagged original-PPI equality against the `/check` PPI,
/// exact-enrollment key location, all-three key-material byte equalities
/// against the already-verified artifacts, and the upstream-only binding
/// override (clone + assign `binding_input`, `None` preserved). The native
/// `Zkir::prove` over the effective preimage returns the AUTHORITATIVE
/// pis/skips; the enrolled verifier key verifies the NATIVE proof and ALSO
/// the CAPTURED SDK `ProofVersioned::V2` proof against those SAME pis. An
/// SDK proof that does not verify refuses with a distinct code BEFORE any
/// output or summary is written. Never logs payloads, witnesses, keys or
/// randomness; the summary carries digests and booleans only.
pub async fn prove_map_sdk_and_verify(args: ProveMapSdkAndVerifyArgs) -> Result<(), AppError> {
    let request: ValidatedMapRequest = read_validated_map_request(&args.request)?;
    validate_map_output_destinations(&args.proof_output, &args.verification_output)?;
    let enrollment: &MapEnrollment =
        lookup_enrollment(&request.profile, &request.contract, &request.circuit)?;
    check_circuit_shape_binding(&request.circuit, &request.transcript_ops, enrollment)?;
    let params_dir = params_dir_from_env()?;
    let out_dir = args.proof_artifacts.parent().ok_or(map_error(
        "map-artifact-missing",
        "the proof artifacts path has no parent directory",
    ))?;
    let index_bytes = read_bounded(
        &args.proof_artifacts,
        MAP_PROOF_INDEX_MAX_BYTES,
        "the proof index could not be read",
    )?;
    let index: Value = serde_json::from_slice(&index_bytes).map_err(|_| {
        map_error(
            "map-artifact-missing",
            "the proof index is not valid JSON",
        )
    })?;
    let artifacts = resolve_map_artifacts(&index, enrollment, out_dir)?;
    // Code-owned contract identity binds before any proof call: the actual
    // source/ABI/exec bytes under the proof-index directory must hash to
    // the enrolled digests and yield the enrolled ledger order.
    verify_enrolled_source_identity(out_dir, enrollment)?;
    let check_body = read_check_body_bytes(&request.check_body_path)?;
    let (check_versioned, wrapped_ir) = decode_check_body(&check_body)?;
    let ppi = accept_v2_preimage(check_versioned.clone())?;
    // The enrolled IR is authoritative: a `None` body never falls back to
    // built-in resolver keys (requests cannot self-enroll circuits), and a
    // mismatched body refuses instead of proving the wrong circuit.
    let ir_bytes = wrapped_ir
        .map(|wrapped| wrapped.0)
        .ok_or(map_error(
            "map-ir-missing",
            "the check body carries no enrolled circuit IR",
        ))?;
    if ir_bytes != artifacts.bzkir {
        return Err(map_error(
            "map-ir-mismatch",
            "the check-body IR is not the enrolled map-circuit IR",
        ));
    }
    if ppi.key_location.0.as_ref() != enrollment.key_location {
        return Err(map_error(
            "map-key-location-mismatch",
            "the preimage key location is not the enrolled map location",
        ));
    }
    let ir = IrSource::load_from_tagged(Cursor::new(&artifacts.bzkir[..])).map_err(|_| {
        map_error(
            "map-ir-parse-failed",
            "the enrolled Midnight ZKIR artifact is invalid",
        )
    })?;
    require_no_skips(&ppi.check(&ir).map_err(|_| {
        map_error(
            "map-preimage-check-failed",
            "the proof preimage does not satisfy the enrolled circuit",
        )
    })?)?;
    let programs = validated_typed_programs(&request)?;
    check_claim_binding(&programs, &ppi)?;
    check_ledger_layout_binding(&request, enrollment)?;
    let replay_gas = replay_validated_programs(&request, &programs)?;

    // Paired SDK capture: bounded raw reads, strict pinned-tuple decode.
    let sdk_body = read_sdk_bytes(&args.sdk_prove_body, MAP_SDK_PROVE_BODY_MAX_BYTES, "prove-body")?;
    let (sdk_versioned, sdk_ppi, sdk_material, binding_override) =
        decode_sdk_prove_body(&sdk_body)?;
    // The `/prove` original PPI must be the checked PPI, byte for byte,
    // before the override is applied.
    check_sdk_pair_matches(&check_versioned, &sdk_versioned)?;
    if sdk_ppi.key_location.0.as_ref() != enrollment.key_location {
        return Err(map_error(
            "map-key-location-mismatch",
            "the SDK preimage key location is not the enrolled map location",
        ));
    }
    check_sdk_key_material(&sdk_material, &artifacts)?;
    // Exactly the upstream override: clone and assign ONLY `binding_input`.
    let (effective_ppi, binding_override_applied) =
        apply_sdk_binding_override(&sdk_ppi, binding_override);

    let mut params =
        MidnightDataProvider::new(FetchMode::Synchronous, OutputMode::Log, Vec::new()).map_err(
            |_| {
                map_error(
                    "map-params-provider-init-failed",
                    "the Midnight parameter provider could not be initialized",
                )
            },
        )?;
    params.dir = params_dir;
    // Prove through the circuit IR itself so the returned statement is the
    // AUTHORITATIVE upstream pis vector. The effective preimage carries the
    // actual SDK binding override, exactly as the upstream server proves it.
    // Every byte below borrows the verified artifacts; nothing moves, so the
    // enrolled key identity cannot split between proving and verifying.
    let prover_key =
        IrSource::load_prover_key_from_tagged(Cursor::new(&artifacts.prover_key[..])).map_err(
            |_| {
                map_error(
                    "map-prover-key-parse-failed",
                    "the enrolled prover key does not deserialize",
                )
            },
        )?;
    let (proof, pis, prove_skips) = ir
        .prove(OsRng, &params, prover_key, &effective_ppi)
        .await
        .map_err(|_| {
            map_error(
                "map-proof-failed",
                "Midnight proof generation failed",
            )
        })?;
    require_no_skips(&prove_skips)?;

    // Explicit client-side verification of the AUTHORITATIVE pis returned by
    // `Zkir::prove` with the enrolled verifier key and the static verifier
    // set (good to k=14). No reconstructed statement ever verifies here.
    let verifier_key =
        serialize::tagged_deserialize::<VerifierKey>(&mut &artifacts.verifier_key[..]).map_err(
            |_| {
                map_error(
                    "map-verifier-key-parse-failed",
                    "the enrolled verifier key does not deserialize",
                )
            },
        )?;
    verifier_key
        .verify(&PARAMS_VERIFIER, &proof, pis.iter().copied())
        .map_err(|_| {
            map_error(
                "map-verification-failed",
                "the generated proof does not verify against its statement",
            )
        })?;

    // The captured SDK reply must verify against those SAME authoritative
    // pis with the SAME enrolled verifier key. A non-verifying SDK proof
    // refuses here with a distinct code, before any output or summary.
    let sdk_reply =
        read_sdk_bytes(&args.sdk_prove_response, MAP_SDK_RESPONSE_MAX_BYTES, "prove-response")?;
    let sdk_versioned_proof = decode_sdk_prove_response(&sdk_reply)?;
    let sdk_proof = match &sdk_versioned_proof {
        ProofVersioned::V2(inner) => inner,
        _ => {
            return Err(map_error(
                "map-sdkreply-version-unsupported",
                "only V2 SDK proofs are enrolled",
            ));
        }
    };
    verifier_key
        .verify(&PARAMS_VERIFIER, sdk_proof, pis.iter().copied())
        .map_err(|_| {
            map_error(
                "map-sdkproof-mismatch",
                "the captured SDK proof does not verify against the proven statement",
            )
        })?;

    let mut proof_bytes = Vec::new();
    serialize::tagged_serialize(&proof, &mut proof_bytes).map_err(|_| {
        map_error(
            "map-proof-serialization-failed",
            "the verified Midnight proof could not be serialized",
        )
    })?;
    let proof_digest = sha256_hex(&proof_bytes);

    let claim_bytes = proof_return_bytes(&request, enrollment)?;
    let proof_output = serde_json::json!({
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
        "proof": hex::encode(&proof_bytes),
        "returnValue": { "value": { "bytesHex": hex::encode(&claim_bytes) } },
    });
    let verification_output = serde_json::json!({
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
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
                map_error(
                    "map-output-write-failed",
                    "a map proof output file could not be created",
                )
            })?;
        serde_json::to_writer(&mut file, document).map_err(|_| {
            map_error(
                "map-output-write-failed",
                "a map proof output file could not be written",
            )
        })?;
        writeln!(file).map_err(|_| {
            map_error(
                "map-output-write-failed",
                "a map proof output file could not be written",
            )
        })?;
    }

    // The check-only summary meaning is unchanged: this paired summary binds
    // the SDK prove payload instead. Digests and booleans only — never the
    // actual binding scalar, preimage fields, or proof bytes.
    let summary = serde_json::json!({
        "format": "cabol-midnight-map-run-summary",
        "version": 1,
        "contract": request.contract,
        "circuit": request.circuit,
        "profile": request.profile,
        "proofDigestSha256": proof_digest,
        "statementDigestSha256": statement_digest_hex(&pis),
        "replayGasCost": serde_json::to_value(&replay_gas).unwrap_or(Value::Null),
        "piSkips": prove_skips,
        "bindingSource": "sdk-prove-payload",
        "pairedCheckVerified": true,
        "sdkProofVerified": true,
        "bindingOverrideApplied": binding_override_applied,
        "communicationsPreserved": effective_ppi.communications_commitment.is_some(),
        "zkirTextSha256": sha256_hex(&artifacts.zkir_text),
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
    use crate::map_request::InitialStateEntry;
    use serde_json::json;
    use std::sync::Arc;
    use transient_crypto::proofs::KeyLocation;

    const AB_KEY_HEX: &str =
        "abababababababababababababababababababababababababababababababab";
    const TEN_LE_HEX: &str = "0a00000000000000";
    const ELEVEN_LE_HEX: &str = "0b00000000000000";

    fn cell_path() -> Value {
        json!([{ "bytes": "", "width": 1 }])
    }

    fn key_path() -> Value {
        json!([{ "bytes": AB_KEY_HEX, "width": 32 }])
    }

    fn present_read_ops() -> Vec<Value> {
        vec![
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": cell_path() }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": key_path() }),
            json!({ "op": "popeq", "cached": false,
                    "result": { "bytes": TEN_LE_HEX, "width": 8 } }),
        ]
    }

    fn insert_and_read_ops() -> Vec<Value> {
        vec![
            json!({ "op": "idx", "cached": false, "pushPath": true, "path": cell_path() }),
            json!({ "op": "push", "storage": false,
                    "value": { "bytes": AB_KEY_HEX, "width": 32 } }),
            json!({ "op": "push", "storage": true,
                    "value": { "bytes": TEN_LE_HEX, "width": 8 } }),
            json!({ "op": "ins", "cached": false, "n": 1 }),
            json!({ "op": "ins", "cached": true, "n": 1 }),
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": cell_path() }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": key_path() }),
            json!({ "op": "popeq", "cached": false,
                    "result": { "bytes": TEN_LE_HEX, "width": 8 } }),
        ]
    }

    fn test_fr(byte: u8) -> Fr {
        Fr::from_le_bytes(&[byte]).expect("single bytes always encode")
    }

    /// The exact upstream vectors for the honest C1 present read (ab key,
    /// claim 10), built with the same encoders the adapter checks: the
    /// pinned `field_repr` bridge, never the deleted handmade key helpers.
    fn honest_vectors() -> (Vec<Fr>, Vec<Fr>) {
        let program =
            expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        transcript_vectors(&program)
    }

    fn ppi_with(inputs: Vec<Fr>, outputs: Vec<Fr>) -> ProofPreimage {
        ProofPreimage {
            inputs: vec![test_fr(9)],
            private_transcript: vec![test_fr(1)],
            public_transcript_inputs: inputs,
            public_transcript_outputs: outputs,
            binding_input: test_fr(2),
            communications_commitment: Some((test_fr(3), test_fr(4))),
            key_location: KeyLocation(std::borrow::Cow::Borrowed("test-only")),
        }
    }

    fn synthetic_ppi() -> ProofPreimage {
        let (inputs, outputs) = honest_vectors();
        ppi_with(inputs, outputs)
    }

    fn honest_programs() -> TypedMapPrograms {
        validated_typed_programs(&synthetic_request()).expect("honest request validates")
    }

    fn synthetic_request() -> ValidatedMapRequest {
        ValidatedMapRequest {
            profile: crate::map_request::MAP_PROFILE_C1.to_string(),
            contract: "MAP-READ-JS".to_string(),
            circuit: MAP_CIRCUIT_READ.to_string(),
            transcript_ops: present_read_ops(),
            cell: 0,
            ledger_layout: vec![crate::map_request::LedgerLayoutRow {
                cell: 0,
                compact_name: "balances".to_string(),
                descriptor: "d2".to_string(),
            }],
            initial_state: vec![InitialStateEntry {
                key: [0xabu8; MAP_KEY_WIDTH_BYTES],
                value: InitialStateValue::Uint64(10),
            }],
            account_key: [0xabu8; MAP_KEY_WIDTH_BYTES],
            new_balance: None,
            payload: None,
            claimed_value: Some(10),
            claimed_field_value: None,
            check_body_path: PathBuf::from("check-body.bin"),
        }
    }

    fn synthetic_enrollment() -> MapEnrollment {
        // Test-only enrollment row: clearly synthetic digests, never enrolled
        // in the code-owned registry (which enrolls only the six real C1
        // rows).
        const DIGEST: &str =
            "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
        const CELLS: &[crate::map_registry::LedgerCellRow] =
            &[crate::map_registry::LedgerCellRow {
                cell: 0,
                compact_name: "balances",
                descriptor: "d2",
            }];
        MapEnrollment {
            profile: crate::map_request::MAP_PROFILE_C1,
            contract: "MAP-READ-JS-TEST",
            circuit: MAP_CIRCUIT_READ,
            key_location: "test-only-location",
            ledger_cells: CELLS,
            source_sha256: DIGEST,
            abi_sha256: DIGEST,
            exec_sha256: DIGEST,
            ledger_layout_sha256: DIGEST,
            bzkir_sha256: DIGEST,
            prover_key_sha256: DIGEST,
            verifier_key_sha256: DIGEST,
            zkir_text_sha256: DIGEST,
            enrolled_ops: "read4",
            return_type: "Uint<64>",
            key_width_bytes: MAP_KEY_WIDTH_BYTES,
            value_width_bytes: MAP_VALUE_WIDTH_BYTES,
        }
    }

    #[test]
    fn c1_present_read_shape_accepts_structurally() {
        check_c1_public_shape(&present_read_ops()).expect("C1 read shape validates");
    }

    #[test]
    fn c1_insert_and_read_nine_op_shape_accepts() {
        check_c1_public_shape(&insert_and_read_ops()).expect("C1 insert+read validates");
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
    fn insert_only_five_op_fragment_refuses() {
        let fragment = insert_and_read_ops()[..5].to_vec();
        assert_eq!(
            check_c1_public_shape(&fragment)
                .expect_err("insert-only is not a full C1 circuit")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn wrong_insert_arity_refuses() {
        let mut ops = insert_and_read_ops();
        ops[3] = json!({ "op": "ins", "cached": false, "n": 2 });
        assert_eq!(
            check_c1_public_shape(&ops)
                .expect_err("wrong ins arity must refuse")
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
    fn upstream_vm_opcode_bytes_match_transcript_repr() {
        verify_dup_opcode(0).expect("dup 0 is 0x30");
        verify_ins_opcode(false, 1).expect("uncached ins 1 is 0x91");
        verify_ins_opcode(true, 1).expect("cached ins 1 is 0xa1");
        vm_single_opcode(Op::<ResultModeVerify, InMemoryDB>::Member, 0x18)
            .expect("member is 0x18");
        vm_single_opcode(Op::<ResultModeVerify, InMemoryDB>::Size, 0x04)
            .expect("size is 0x04");
        vm_single_opcode(Op::<ResultModeVerify, InMemoryDB>::Eq, 0x02).expect("eq is 0x02");
    }

    #[test]
    fn tagged_check_body_round_trips_v2_with_ir() {
        let ppi = synthetic_ppi();
        let versioned = ProofPreimageVersioned::V2(Arc::new(ppi.clone()));
        let body = (versioned, Some(WrappedIr(b"test-ir-bytes".to_vec())));
        let mut bytes = Vec::new();
        serialize::tagged_serialize(&body, &mut bytes).expect("tagged body serializes");
        let (decoded, ir) = decode_check_body(&bytes).expect("tagged body decodes");
        let inner = accept_v2_preimage(decoded).expect("V2 accepts");
        assert_eq!(*inner, ppi);
        assert_eq!(ir.expect("ir present").0, b"test-ir-bytes".to_vec());
    }

    #[test]
    fn tagged_check_body_round_trips_v2_without_ir() {
        let versioned = ProofPreimageVersioned::V2(Arc::new(synthetic_ppi()));
        let body: (ProofPreimageVersioned, Option<WrappedIr>) = (versioned, None);
        let mut bytes = Vec::new();
        serialize::tagged_serialize(&body, &mut bytes).expect("tagged body serializes");
        let (_, ir) = decode_check_body(&bytes).expect("tagged body decodes");
        assert!(ir.is_none());
    }

    #[test]
    fn json_and_garbage_bodies_refuse_as_malformed() {
        // `WrappedIr` implements no `Debug`, so `expect_err` cannot be used
        // on the decode result: match explicitly and keep the rejection.
        for bytes in [b"{}".as_slice(), b"not-tagged".as_slice(), b"".as_slice()] {
            let error = match decode_check_body(bytes) {
                Err(error) => error,
                Ok(_) => panic!("non-tagged bodies must refuse"),
            };
            assert_eq!(error.code, "map-checkbody-malformed");
        }
    }

    #[test]
    fn skipped_public_inputs_refuse_before_any_statement() {
        require_no_skips(&[None, None]).expect("clean skips accept");
        let error = require_no_skips(&[None, Some(0)])
            .expect_err("skipped inputs must refuse: no verifiable statement exists");
        assert_eq!(error.code, "map-pi-skips-present");
    }

    #[test]
    fn honest_request_program_matches_exact_c1_rows() {
        let key = [0xabu8; MAP_KEY_WIDTH_BYTES];
        let read = request_program_from_ops(&present_read_ops())
            .expect("honest read ops build a typed program");
        check_program_matches_expected(&read, &expected_read_program(&key, 10).expect("row builds"))
            .expect("honest read matches the exact row");
        let all = request_program_from_ops(&insert_and_read_ops())
            .expect("honest insert+read ops build");
        check_program_matches_expected(
            &all[..5],
            &expected_insert_program(&key, 10).expect("insert row builds"),
        )
        .expect("honest insert matches the exact row");
        check_program_matches_expected(
            &all[5..],
            &expected_read_program(&key, 10).expect("read row builds"),
        )
        .expect("honest trailing read matches the exact row");
    }

    #[test]
    fn swapped_key_limbs_refuse_as_program_mismatch() {
        let mut ops = present_read_ops();
        ops.swap(1, 2);
        let expected =
            expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        let error = check_program_matches_expected(
            &request_program_from_ops(&ops).expect("swapped limbs still build"),
            &expected,
        )
        .expect_err("reordered limbs must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn missing_key_limb_refuses_as_program_mismatch() {
        // The key limb is replaced by a second cell limb: the requested key no
        // longer appears in the program at all.
        let mut ops = present_read_ops();
        ops[2] = ops[1].clone();
        let expected =
            expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        let error = check_program_matches_expected(
            &request_program_from_ops(&ops).expect("key-less limbs still build"),
            &expected,
        )
        .expect_err("missing key limb must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn wrong_cell_same_key_value_refuses_as_program_mismatch() {
        // Same key and claimed value, but the cell limb is replaced by the key
        // limb: the N1 two-map regression at the typed-program level.
        let mut ops = present_read_ops();
        ops[1] = ops[2].clone();
        let expected =
            expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        let error = check_program_matches_expected(
            &request_program_from_ops(&ops).expect("wrong-cell ops still build"),
            &expected,
        )
        .expect_err("wrong cell must refuse despite unchanged key/value");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn altered_push_payload_refuses_as_program_mismatch() {
        let mut ops = insert_and_read_ops();
        ops[2] = json!({ "op": "push", "storage": true,
                         "value": { "bytes": ELEVEN_LE_HEX, "width": 8 } });
        let expected =
            expected_insert_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        let error = check_program_matches_expected(
            &request_program_from_ops(&ops[..5]).expect("altered payload still builds"),
            &expected,
        )
        .expect_err("altered push payload must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn altered_push_flags_refuse_at_shape() {
        // Flipping the key-push storage flag breaks the C1 insert shape before
        // any typed comparison runs.
        let mut ops = insert_and_read_ops();
        ops[1] = json!({ "op": "push", "storage": true,
                         "value": { "bytes": AB_KEY_HEX, "width": 32 } });
        assert_eq!(
            check_c1_public_shape(&ops)
                .expect_err("flipped storage flag must refuse")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn rewritten_popeq_result_refuses_as_program_mismatch() {
        let mut ops = present_read_ops();
        ops[3] = json!({ "op": "popeq", "cached": false,
                         "result": { "bytes": ELEVEN_LE_HEX, "width": 8 } });
        let expected =
            expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        let error = check_program_matches_expected(
            &request_program_from_ops(&ops).expect("rewritten result still builds"),
            &expected,
        )
        .expect_err("rewritten popeq result must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn ledger_layout_binding_requires_exact_enrollment_order() {
        let enrollment = synthetic_enrollment();
        check_ledger_layout_binding(&synthetic_request(), &enrollment)
            .expect("exact layout binds");
        let mut renamed = synthetic_request();
        renamed.ledger_layout[0].descriptor = "d9".to_string();
        assert_eq!(
            check_ledger_layout_binding(&renamed, &enrollment)
                .expect_err("renamed descriptor must refuse")
                .code,
            "map-ledger-layout-mismatch"
        );
        let mut truncated = synthetic_request();
        truncated.ledger_layout.clear();
        assert_eq!(
            check_ledger_layout_binding(&truncated, &enrollment)
                .expect_err("truncated layout must refuse")
                .code,
            "map-ledger-layout-mismatch"
        );
    }

    /// Replay a request through the same two stages the pipeline runs:
    /// exact typed validation (shared with transcript binding) then
    /// verify-mode execution of those same programs.
    fn replay_request(request: &ValidatedMapRequest) -> Result<RunningCost, AppError> {
        let programs = validated_typed_programs(request)?;
        replay_validated_programs(request, &programs)
    }

    #[test]
    fn replay_accepts_present_read_against_public_state() {
        // Genuine verify-mode VM execution of the request program against the
        // request-carried public state: the honest read accepts.
        replay_request(&synthetic_request()).expect("honest present read replays");
    }

    #[test]
    fn replay_accepts_insert_and_read_with_threaded_state() {
        // The insert threads state into the read through the real VM: an empty
        // initial state plus the exact 9-op row accepts with the claim. The
        // reported gas covers the full nine-op program, not the read alone.
        let mut request = synthetic_request();
        request.circuit = MAP_CIRCUIT_INSERT_AND_READ.to_string();
        request.transcript_ops = insert_and_read_ops();
        request.initial_state.clear();
        request.new_balance = Some(10);
        replay_request(&request).expect("honest insert+read replays");
    }

    #[test]
    fn replay_refuses_absent_key_read() {
        // Honest program, empty public state: the VM finds no entry and the
        // replay fails closed without any proof claim.
        let mut request = synthetic_request();
        request.initial_state.clear();
        let error = replay_request(&request)
            .expect_err("absent-key read must refuse");
        assert_eq!(error.code, "map-replay-failed");
    }

    #[test]
    fn replay_refuses_wrong_claim_before_execution() {
        // The popeq result no longer equals the code-owned row for the claimed
        // value: the comparison refuses before the VM ever runs.
        let mut request = synthetic_request();
        request.transcript_ops = present_read_ops();
        request.transcript_ops[3] = json!({ "op": "popeq", "cached": false,
            "result": { "bytes": ELEVEN_LE_HEX, "width": 8 } });
        let error = replay_request(&request)
            .expect_err("wrong-claim program must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn transcript_binding_accepts_exact_vectors() {
        check_claim_binding(&honest_programs(), &synthetic_ppi())
            .expect("exact vectors bind");
    }

    #[test]
    fn reordered_inputs_refuse_with_membership_unchanged() {
        // Every requested field is still present, but the order differs from
        // the proven program: count/order/vector equality refuses.
        let (mut inputs, outputs) = honest_vectors();
        inputs.swap(0, 1);
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("reordered inputs must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn duplicated_input_refuses_with_membership_unchanged() {
        // A duplicated first field keeps every membership true and only
        // breaks the count: still refuses.
        let (mut inputs, outputs) = honest_vectors();
        let first = inputs.first().expect("honest inputs are non-empty").clone();
        inputs.push(first);
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("duplicated input must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn truncated_input_refuses() {
        let (mut inputs, outputs) = honest_vectors();
        inputs.pop();
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("truncated inputs must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn extended_inputs_refuse_despite_membership_superset() {
        // The preimage carries every requested field plus one more: a
        // membership check would pass, exact equality refuses.
        let (mut inputs, outputs) = honest_vectors();
        inputs.push(test_fr(7));
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("extended inputs must refuse");
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn truncated_output_refuses() {
        let (inputs, mut outputs) = honest_vectors();
        outputs.pop();
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("truncated outputs must refuse");
        assert_eq!(error.code, "map-claim-mismatch");
    }

    #[test]
    fn extended_output_refuses() {
        let (inputs, mut outputs) = honest_vectors();
        outputs.push(test_fr(11));
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, outputs))
            .expect_err("extended outputs must refuse");
        assert_eq!(error.code, "map-claim-mismatch");
    }

    #[test]
    fn altered_output_refuses_against_exact_vectors() {
        // The outputs carry the claim-11 encoding instead of claim 10: the
        // lying claim refuses at the output comparison.
        let (inputs, _) = honest_vectors();
        let claim11 = expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 11)
            .expect("row builds");
        let (_, wrong_outputs) = transcript_vectors(&claim11);
        let error = check_claim_binding(&honest_programs(), &ppi_with(inputs, wrong_outputs))
            .expect_err("altered output must refuse");
        assert_eq!(error.code, "map-claim-mismatch");
    }

    #[test]
    fn wrong_key_request_refuses_before_preimage_comparison() {
        // A zeroed account key no longer matches the code-owned row built
        // from the request itself: the typed validation refuses before the
        // preimage vectors are ever compared.
        let mut request = synthetic_request();
        request.account_key = [0x00u8; MAP_KEY_WIDTH_BYTES];
        let error = match validated_typed_programs(&request) {
            Ok(_) => panic!("wrong key must refuse"),
            Err(error) => error,
        };
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn wrong_claim_request_refuses_before_preimage_comparison() {
        // Claiming 11 while the transcript proves 10 breaks the request
        // against its own code-owned row before any preimage is consulted.
        let mut request = synthetic_request();
        request.claimed_value = Some(11);
        let error = match validated_typed_programs(&request) {
            Ok(_) => panic!("lying claim must refuse"),
            Err(error) => error,
        };
        assert_eq!(error.code, "map-program-mismatch");
    }

    #[test]
    fn wrong_cell_request_refuses_against_honest_preimage() {
        // Same key and claimed value, but the cell limb is replaced by the
        // key limb: every key/value field is still present in the honest
        // preimage, yet the requested program differs from the proven one.
        let mut request = synthetic_request();
        request.transcript_ops[1] = request.transcript_ops[2].clone();
        let error = match validated_typed_programs(&request) {
            Ok(_) => panic!("wrong cell must refuse despite unchanged key/value"),
            Err(error) => error,
        };
        assert_eq!(error.code, "map-program-mismatch");
    }

    const FIELD_PAYLOAD_HEX: &str = "3434343434343434343434343434343434343434343434343434343434343434";

    fn insert5_request_ops(value_hex: &str, value_width: u64) -> Vec<Value> {
        vec![
            json!({ "op": "idx", "cached": false, "pushPath": true, "path": cell_path() }),
            json!({ "op": "push", "storage": false,
                    "value": { "bytes": AB_KEY_HEX, "width": 32 } }),
            json!({ "op": "push", "storage": true,
                    "value": { "bytes": value_hex, "width": value_width } }),
            json!({ "op": "ins", "cached": false, "n": 1 }),
            json!({ "op": "ins", "cached": true, "n": 1 }),
        ]
    }

    fn update_balance_request() -> ValidatedMapRequest {
        let mut request = synthetic_request();
        request.contract = "MAP-INSERT-ABI".to_string();
        request.circuit = MAP_CIRCUIT_UPDATE_BALANCE.to_string();
        request.transcript_ops = insert5_request_ops(TEN_LE_HEX, 8);
        request.initial_state.clear();
        request.new_balance = Some(10);
        request.claimed_value = None;
        request
    }

    fn field_payload() -> [u8; MAP_FIELD_VALUE_WIDTH_BYTES] {
        [0x34u8; MAP_FIELD_VALUE_WIDTH_BYTES]
    }

    #[test]
    fn field_element_refuses_non_canonical_bytes() {
        assert_eq!(
            field_element(&[0xcdu8; MAP_FIELD_VALUE_WIDTH_BYTES])
                .expect_err("non-canonical >= p bytes must refuse")
                .code,
            "map-callargs-malformed"
        );
        assert!(field_element(&field_payload()).is_ok());
    }

    fn update_registry_request() -> ValidatedMapRequest {
        let mut request = synthetic_request();
        request.profile = crate::map_request::MAP_PROFILE_C1_FIELD.to_string();
        request.contract = "MAP-DATA-INSERT".to_string();
        request.circuit = MAP_CIRCUIT_UPDATE_REGISTRY.to_string();
        request.transcript_ops = insert5_request_ops(FIELD_PAYLOAD_HEX, 32);
        request.initial_state.clear();
        request.new_balance = None;
        request.payload = Some(field_payload());
        request.claimed_value = None;
        request.ledger_layout = vec![crate::map_request::LedgerLayoutRow {
            cell: 0,
            compact_name: "registry".to_string(),
            descriptor: "d2".to_string(),
        }];
        request
    }

    fn update_balance_enrollment() -> &'static MapEnrollment {
        &crate::map_registry::UPDATE_BALANCE_ENROLLMENT
    }

    fn update_registry_enrollment() -> &'static MapEnrollment {
        &crate::map_registry::UPDATE_REGISTRY_ENROLLMENT
    }

    #[test]
    fn insert5_segment_accepts_both_value_widths_at_shape() {
        // The standalone insert segment (idx{pushPath}, push key, push value,
        // ins, ins{cached} — 0x70/0x10/0x11/0x91/0xA1) validates for both the
        // 8-byte integer and the 32-byte Field value pushes.
        check_insert_segment(&insert5_request_ops(TEN_LE_HEX, 8))
            .expect("uint insert5 segment validates");
        check_insert_segment(&insert5_request_ops(FIELD_PAYLOAD_HEX, 32))
            .expect("field insert5 segment validates");
        // Flipped storage flag on the value push breaks the shape.
        let mut bad = insert5_request_ops(TEN_LE_HEX, 8);
        bad[2] = json!({ "op": "push", "storage": false,
                         "value": { "bytes": TEN_LE_HEX, "width": 8 } });
        assert_eq!(
            check_insert_segment(&bad)
                .expect_err("flipped storage must refuse")
                .code,
            "map-transcript-shape-unsupported"
        );
        // Missing pushed path breaks the shape.
        let mut bad = insert5_request_ops(TEN_LE_HEX, 8);
        bad[0] = json!({ "op": "idx", "cached": false, "pushPath": false,
                         "path": cell_path() });
        assert_eq!(
            check_insert_segment(&bad)
                .expect_err("missing pushPath must refuse")
                .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn standalone_insert_binding_accepts_per_circuit_five_ops() {
        check_circuit_shape_binding(
            MAP_CIRCUIT_UPDATE_BALANCE,
            &insert5_request_ops(TEN_LE_HEX, 8),
            update_balance_enrollment(),
        )
        .expect("update_balance binds its five ops");
        check_circuit_shape_binding(
            MAP_CIRCUIT_UPDATE_REGISTRY,
            &insert5_request_ops(FIELD_PAYLOAD_HEX, 32),
            update_registry_enrollment(),
        )
        .expect("update_registry binds its five ops");
    }

    #[test]
    fn standalone_insert_binding_refuses_cross_circuit_counts() {
        // Nine ops are not a standalone insert, even for the insert circuits.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_UPDATE_BALANCE,
                &insert_and_read_ops(),
                update_balance_enrollment(),
            )
            .expect_err("nine ops are not update_balance")
            .code,
            "map-transcript-shape-unsupported"
        );
        // Five ops are not an insert_and_read program, even with its row.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_INSERT_AND_READ,
                &insert5_request_ops(TEN_LE_HEX, 8),
                &crate::map_registry::INSERT_AND_READ_ENROLLMENT,
            )
            .expect_err("five ops are not insert_and_read")
            .code,
            "map-transcript-shape-unsupported"
        );
        // Five honest ops against the wrong enrolled op shape refuse.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_UPDATE_BALANCE,
                &insert5_request_ops(TEN_LE_HEX, 8),
                &crate::map_registry::READ_BALANCE_ENROLLMENT,
            )
            .expect_err("op-shape mismatch must refuse")
            .code,
            "map-transcript-shape-unsupported"
        );
    }

    #[test]
    fn honest_update_balance_program_matches_insert_row() {
        let request = update_balance_request();
        let programs = validated_typed_programs(&request).expect("honest update validates");
        let (inputs, outputs) = transcript_vectors(&programs.full());
        assert_eq!(programs.full().len(), 5);
        assert!(outputs.is_empty(), "standalone inserts carry no popeq output");
        assert!(!inputs.is_empty());
        // The request program equals the code-owned insert row exactly.
        let expected =
            expected_insert_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 10).expect("row builds");
        check_program_matches_expected(&programs.full(), &expected)
            .expect("honest update matches the exact row");
    }

    #[test]
    fn honest_update_registry_program_matches_field_insert_row() {
        let request = update_registry_request();
        let programs = validated_typed_programs(&request).expect("honest registry validates");
        let (inputs, outputs) = transcript_vectors(&programs.full());
        assert_eq!(programs.full().len(), 5);
        assert!(outputs.is_empty(), "DATA inserts carry no popeq output");
        assert!(!inputs.is_empty());
        let expected =
            expected_insert_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &field_payload())
                .expect("row builds");
        check_program_matches_expected(&programs.full(), &expected)
            .expect("honest registry matches the exact field row");
    }

    #[test]
    fn standalone_insert_tampers_refuse_before_any_proof() {
        // `TypedMapPrograms` implements no `Debug`, so rejections surface
        // through the same explicit match the read-circuit tamper tests use,
        // never through `expect_err`.
        let typed_error = |request: &ValidatedMapRequest, what: &'static str| match validated_typed_programs(
            request,
        ) {
            Ok(_) => panic!("{what}"),
            Err(error) => error,
        };
        // Wrong key: the transcript no longer matches the request's own row.
        let mut request = update_balance_request();
        request.transcript_ops[1] = json!({ "op": "push", "storage": false,
            "value": { "bytes": ELEVEN_LE_HEX, "width": 8 } });
        assert_eq!(
            typed_error(&request, "wrong-key program must refuse").code,
            "map-program-mismatch"
        );
        // Wrong value: the push no longer equals the written balance.
        let mut request = update_balance_request();
        request.transcript_ops[2] = json!({ "op": "push", "storage": true,
            "value": { "bytes": ELEVEN_LE_HEX, "width": 8 } });
        assert_eq!(
            typed_error(&request, "wrong-value program must refuse").code,
            "map-program-mismatch"
        );
        // Wrong DATA payload: 32-byte value replaced by another.
        let mut request = update_registry_request();
        let mut other = field_payload();
        other[0] ^= 0xff;
        request.transcript_ops[2] = json!({ "op": "push", "storage": true,
            "value": { "bytes": hex::encode(&other[..]), "width": 32 } });
        assert_eq!(
            typed_error(&request, "wrong-payload program must refuse").code,
            "map-program-mismatch"
        );
        // Missing written value: no typed row can be built.
        let mut request = update_balance_request();
        request.new_balance = None;
        assert_eq!(
            typed_error(&request, "missing write must refuse").code,
            "map-request-boundary-unsupported"
        );
        let mut request = update_registry_request();
        request.payload = None;
        assert_eq!(
            typed_error(&request, "missing payload must refuse").code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn replay_accepts_standalone_inserts_and_verifies_post_state() {
        // Genuine verify-mode VM execution: the honest integer insert accepts
        // from an empty initial state and the read-back proves the entry.
        replay_request(&update_balance_request()).expect("honest update replays");
        // Same for the DATA insert with its 32-byte Field value.
        replay_request(&update_registry_request()).expect("honest registry replays");
        // Field initial-state threading: a pre-existing Field entry survives
        // alongside the newly inserted one.
        let mut threaded = update_registry_request();
        threaded.initial_state = vec![InitialStateEntry {
            key: [0x01u8; MAP_KEY_WIDTH_BYTES],
            value: InitialStateValue::Field32([0x02u8; MAP_FIELD_VALUE_WIDTH_BYTES]),
        }];
        replay_request(&threaded).expect("threaded registry replays");
    }

    #[test]
    fn replay_refuses_lying_read_back_for_standalone_insert() {
        // The insert program is honest, but the read-back claims a different
        // value: the post-state check refuses, proving the verification is
        // real and not a replay of the request's own transcript.
        let request = update_balance_request();
        let programs = validated_typed_programs(&request).expect("honest update validates");
        let lying = match programs {
            TypedMapPrograms::Insert { insert, .. } => TypedMapPrograms::Insert {
                insert,
                read_back: expected_read_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], 11)
                    .expect("lying read builds"),
            },
            _ => panic!("expected an Insert program"),
        };
        assert_eq!(
            replay_validated_programs(&request, &lying)
                .expect_err("lying read-back must refuse")
                .code,
            "map-replay-failed"
        );
        // Same for the DATA insert with a tampered Field read-back.
        let request = update_registry_request();
        let programs = validated_typed_programs(&request).expect("honest registry validates");
        let mut lying_payload = field_payload();
        lying_payload[0] ^= 0xff;
        let lying = match programs {
            TypedMapPrograms::Insert { insert, .. } => TypedMapPrograms::Insert {
                insert,
                read_back: expected_read_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &lying_payload)
                    .expect("lying field read builds"),
            },
            _ => panic!("expected an Insert program"),
        };
        assert_eq!(
            replay_validated_programs(&request, &lying)
                .expect_err("lying field read-back must refuse")
                .code,
            "map-replay-failed"
        );
    }

    #[test]
    fn standalone_insert_claim_binding_requires_empty_outputs() {
        // The honest 5-op program binds with exactly empty outputs.
        let programs =
            validated_typed_programs(&update_balance_request()).expect("honest update validates");
        let (inputs, outputs) = transcript_vectors(&programs.full());
        assert!(outputs.is_empty());
        check_claim_binding(&programs, &ppi_with(inputs.clone(), vec![]))
            .expect("empty outputs bind");
        // Any output at all refuses, even with exact inputs.
        assert_eq!(
            check_claim_binding(&programs, &ppi_with(inputs, vec![test_fr(9)]))
                .expect_err("non-empty outputs must refuse")
                .code,
            "map-claim-mismatch"
        );
    }

    #[test]
    fn ledger_map_type_follows_enrolled_widths() {
        assert_eq!(
            expected_ledger_map_type(update_balance_enrollment()).expect("uint row types"),
            "Map<Bytes<32>, Uint<64>>"
        );
        assert_eq!(
            expected_ledger_map_type(update_registry_enrollment()).expect("field row types"),
            "Map<Bytes<32>, Field>"
        );
        let mut bad = crate::map_registry::READ_BALANCE_ENROLLMENT;
        bad.value_width_bytes = 16;
        assert_eq!(
            expected_ledger_map_type(&bad)
                .expect_err("unsupported widths must refuse")
                .code,
            "map-ledger-layout-mismatch"
        );
    }

    #[test]
    fn enrolled_source_bundle_verifies_data_insert_layout() {
        // The exact DATA bundle shape: one Field ledger map plus linkage
        // arguments; the Field row binds the layout.
        let dir = bundle_dir("data-insert");
        let source = b"test-data-contract-source";
        let abi = test_abi_bytes(&[
            ("registry", "Map<Bytes<32>, Field>", "ledger"),
            ("payload", "Field", "linkage"),
            ("account_key", "Bytes<32>", "linkage"),
        ]);
        let exec = test_exec_bytes(&[(0, "registry", "d2")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "registry",
            descriptor: "d2",
        }]);
        let enrollment = MapEnrollment {
            profile: crate::map_request::MAP_PROFILE_C1_FIELD,
            contract: "MAP-DATA-INSERT-TEST",
            circuit: MAP_CIRCUIT_UPDATE_REGISTRY,
            key_location: "test-only-location",
            ledger_cells: cells,
            source_sha256: leak_str(sha256_hex(source)),
            abi_sha256: leak_str(sha256_hex(&abi)),
            exec_sha256: leak_str(sha256_hex(&exec)),
            ledger_layout_sha256: leak_str(canonical_ledger_layout_sha256(cells)),
            bzkir_sha256: leak_str(sha256_hex(b"test-bzkir")),
            prover_key_sha256: leak_str(sha256_hex(b"test-prover-key")),
            verifier_key_sha256: leak_str(sha256_hex(b"test-verifier-key")),
            zkir_text_sha256: leak_str(sha256_hex(b"test-zkir-text")),
            enrolled_ops: "insert5",
            return_type: "[]",
            key_width_bytes: MAP_KEY_WIDTH_BYTES,
            value_width_bytes: MAP_FIELD_VALUE_WIDTH_BYTES,
        };
        write_bundle(&dir, source, &abi, &exec);
        verify_enrolled_source_identity(&dir, &enrollment).expect("DATA bundle verifies");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn uint_bundle_refuses_against_field_enrollment() {
        // Same names and cells, but a Uint64 ledger type under a Field
        // enrollment: the supported-shape rule refuses before name checks.
        let dir = bundle_dir("uint-vs-field");
        let source = b"test-data-contract-source";
        let abi = test_abi_bytes(&[("registry", "Map<Bytes<32>, Uint<64>>", "ledger")]);
        let exec = test_exec_bytes(&[(0, "registry", "d2")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "registry",
            descriptor: "d2",
        }]);
        let enrollment = MapEnrollment {
            profile: crate::map_request::MAP_PROFILE_C1_FIELD,
            contract: "MAP-DATA-INSERT-TEST",
            circuit: MAP_CIRCUIT_UPDATE_REGISTRY,
            key_location: "test-only-location",
            ledger_cells: cells,
            source_sha256: leak_str(sha256_hex(source)),
            abi_sha256: leak_str(sha256_hex(&abi)),
            exec_sha256: leak_str(sha256_hex(&exec)),
            ledger_layout_sha256: leak_str(canonical_ledger_layout_sha256(cells)),
            bzkir_sha256: leak_str(sha256_hex(b"test-bzkir")),
            prover_key_sha256: leak_str(sha256_hex(b"test-prover-key")),
            verifier_key_sha256: leak_str(sha256_hex(b"test-verifier-key")),
            zkir_text_sha256: leak_str(sha256_hex(b"test-zkir-text")),
            enrolled_ops: "insert5",
            return_type: "[]",
            key_width_bytes: MAP_KEY_WIDTH_BYTES,
            value_width_bytes: MAP_FIELD_VALUE_WIDTH_BYTES,
        };
        write_bundle(&dir, source, &abi, &exec);
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("uint bundle under field enrollment must refuse");
        assert_eq!(error.code, "map-ledger-layout-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    fn runner_output_index(circuit: &str, present: bool, return_type: &str, len: Value) -> Value {
        json!({
            "officialDirectProofArtifacts": { "circuits": [] },
            "officialDirectProofRunner": {
                "proofRunnerOutputContract": {
                    "circuits": [
                        { "compactName": circuit,
                          "returnValuePresent": present,
                          "returnValue": {
                              "returnType": return_type,
                              "returnExactByteLength": len,
                          } },
                    ],
                },
            },
        })
    }

    #[test]
    fn unit_return_boundary_requires_absent_return_value() {
        let enrollment = update_balance_enrollment();
        // The OCaml emitter records no byte length for `[]`: Null binds.
        check_map_return_boundary(
            &runner_output_index("update_balance", false, "[]", Value::Null),
            enrollment,
        )
        .expect("absent [] return binds");
        // A zero length binds as well; anything else refuses.
        check_map_return_boundary(
            &runner_output_index("update_balance", false, "[]", json!(0)),
            enrollment,
        )
        .expect("zero-length [] return binds");
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("update_balance", false, "[]", json!(8)),
                enrollment,
            )
            .expect_err("nonzero length must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("update_balance", true, "[]", Value::Null),
                enrollment,
            )
            .expect_err("presented [] return must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("update_balance", false, "Uint<64>", Value::Null),
                enrollment,
            )
            .expect_err("wrong return type must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn uint_return_boundary_still_requires_eight_bytes() {
        // The read boundary behavior is unchanged by the `[]` support.
        let enrollment = &crate::map_registry::READ_BALANCE_ENROLLMENT;
        check_map_return_boundary(
            &runner_output_index("read_balance", true, "Uint<64>", json!(8)),
            enrollment,
        )
        .expect("eight-byte Uint<64> return binds");
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("read_balance", false, "Uint<64>", json!(8)),
                enrollment,
            )
            .expect_err("absent read return must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn proof_return_bytes_follow_enrolled_return_type() {
        // Reads emit the 8-byte little-endian claim; inserts emit nothing.
        let read = synthetic_request();
        let read_row = &crate::map_registry::READ_BALANCE_ENROLLMENT;
        assert_eq!(
            proof_return_bytes(&read, read_row).expect("read return encodes"),
            10u64.to_le_bytes().to_vec()
        );
        let update = update_balance_request();
        assert_eq!(
            proof_return_bytes(&update, update_balance_enrollment())
                .expect("insert return is empty"),
            Vec::<u8>::new()
        );
        let registry = update_registry_request();
        assert_eq!(
            proof_return_bytes(&registry, update_registry_enrollment())
                .expect("DATA insert return is empty"),
            Vec::<u8>::new()
        );
        // A claim on an insert row refuses; a missing claim on a read refuses.
        let mut lying = update;
        lying.claimed_value = Some(10);
        assert_eq!(
            proof_return_bytes(&lying, update_balance_enrollment())
                .expect_err("insert claim must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
        let mut claimless = read;
        claimless.claimed_value = None;
        assert_eq!(
            proof_return_bytes(&claimless, read_row)
                .expect_err("claimless read must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn enrolled_update_source_digest_rejects_tampered_bytes() {
        // The code-owned digest never matches altered bundle bytes: the same
        // fail-closed byte check the runtime runs before any proof call.
        let error = verify_artifact_digest(
            b"tampered-contract-source",
            update_balance_enrollment().source_sha256,
            "must refuse",
        )
        .expect_err("tampered update source must refuse");
        assert_eq!(error.code, "map-artifact-digest-mismatch");
        let error = verify_artifact_digest(
            b"tampered-contract-source",
            update_registry_enrollment().source_sha256,
            "must refuse",
        )
        .expect_err("tampered registry source must refuse");
        assert_eq!(error.code, "map-artifact-digest-mismatch");
    }

    #[test]
    fn artifact_digest_verification_is_exact() {
        let bytes = b"enrolled-artifact-bytes";
        let digest = sha256_hex(bytes);
        verify_artifact_digest(bytes, &digest, "must accept").expect("exact digest accepts");
        let error = verify_artifact_digest(b"other-bytes", &digest, "must refuse")
            .expect_err("wrong bytes must refuse");
        assert_eq!(error.code, "map-artifact-digest-mismatch");
    }

    #[test]
    fn missing_checkbody_file_refuses_without_proof_claim() {
        let missing = std::env::temp_dir().join("cabol-m1-no-such-check-body.bin");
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

    fn leak_str(text: String) -> &'static str {
        Box::leak(text.into_boxed_str())
    }

    fn leak_cells(rows: Vec<crate::map_registry::LedgerCellRow>) -> &'static [crate::map_registry::LedgerCellRow] {
        Box::leak(rows.into_boxed_slice())
    }

    fn test_abi_bytes(order: &[(&str, &str, &str)]) -> Vec<u8> {
        let storage: Vec<Value> = order
            .iter()
            .map(|(name, ctype, class)| {
                json!({ "compactName": name, "compactType": ctype, "storage": class })
            })
            .collect();
        serde_json::to_vec(&json!({ "declarationAbi": { "storage": storage } }))
            .expect("test ABI must serialize")
    }

    fn test_exec_bytes(rows: &[(u64, &str, &str)]) -> Vec<u8> {
        let cells: Vec<Value> = rows
            .iter()
            .map(|(index, name, descriptor)| {
                json!({ "index": index, "compactName": name, "descriptor": descriptor })
            })
            .collect();
        serde_json::to_vec(&json!({ "cells": cells })).expect("test exec must serialize")
    }

    fn bundle_enrollment(
        source: &[u8],
        abi: &[u8],
        exec: &[u8],
        cells: &'static [crate::map_registry::LedgerCellRow],
    ) -> MapEnrollment {
        MapEnrollment {
            profile: crate::map_request::MAP_PROFILE_C1,
            contract: "MAP-READ-JS-TEST",
            circuit: MAP_CIRCUIT_READ,
            key_location: "test-only-location",
            ledger_cells: cells,
            source_sha256: leak_str(sha256_hex(source)),
            abi_sha256: leak_str(sha256_hex(abi)),
            exec_sha256: leak_str(sha256_hex(exec)),
            ledger_layout_sha256: leak_str(canonical_ledger_layout_sha256(cells)),
            bzkir_sha256: leak_str(sha256_hex(b"test-bzkir")),
            prover_key_sha256: leak_str(sha256_hex(b"test-prover-key")),
            verifier_key_sha256: leak_str(sha256_hex(b"test-verifier-key")),
            zkir_text_sha256: leak_str(sha256_hex(b"test-zkir-text")),
            enrolled_ops: "read4",
            return_type: "Uint<64>",
            key_width_bytes: MAP_KEY_WIDTH_BYTES,
            value_width_bytes: MAP_VALUE_WIDTH_BYTES,
        }
    }

    fn write_bundle(dir: &Path, source: &[u8], abi: &[u8], exec: &[u8]) {
        std::fs::write(dir.join(MAP_SOURCE_FILENAME), source).expect("source must write");
        std::fs::write(dir.join(MAP_ABI_FILENAME), abi).expect("ABI must write");
        std::fs::write(dir.join(MAP_EXEC_FILENAME), exec).expect("exec must write");
    }

    fn bundle_dir(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("cabol-m1-map-bundle-{name}"));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).expect("bundle dir must exist");
        dir
    }

    #[test]
    fn canonical_layout_freeze_pins_exact_cell_order() {
        // Locks the documented freeze form `<cell>:<compact>:<descriptor>;`.
        let cells = [crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }];
        assert_eq!(
            canonical_ledger_layout_sha256(&cells),
            sha256_hex(b"0:balances:d2;")
        );
    }

    #[test]
    fn abi_storage_order_keeps_ledger_only_in_abi_order() {
        // The real C1 ABI mixes linkage arguments and working cells around
        // the one ledger map; only `storage == "ledger"` rows survive, in
        // ABI order. An unused second ledger row is kept here (order check),
        // while the bundle verifier below still refuses multi-cell layouts.
        let abi = test_abi_bytes(&[
            ("domain_separator", "Bytes<10>", "working"),
            ("balances", "Map<Bytes<32>, Uint<64>>", "ledger"),
            ("account_key", "Bytes<32>", "linkage"),
            ("new_balance", "Uint<64>", "linkage"),
            ("spare", "Uint<64>", "ledger"),
            ("secret_key", "Bytes<32>", "witness"),
        ]);
        let order = abi_storage_order(&abi).expect("ledger rows derive");
        let names: Vec<&str> = order.iter().map(|(name, _)| name.as_str()).collect();
        assert_eq!(names, vec!["balances", "spare"]);
        assert_eq!(order[0].1, "Map<Bytes<32>, Uint<64>>");
    }

    #[test]
    fn linkage_only_abi_refuses_as_missing_ledger_order() {
        let abi = test_abi_bytes(&[
            ("account_key", "Bytes<32>", "linkage"),
            ("new_balance", "Uint<64>", "linkage"),
        ]);
        let error = abi_storage_order(&abi).expect_err("no ledger row must refuse");
        assert_eq!(error.code, "map-artifact-missing");
    }

    #[test]
    fn enrolled_source_bundle_verifies_against_exact_bytes() {
        let dir = bundle_dir("accept");
        let source = b"test-contract-source";
        // The exact C1 bundle shape: one ledger map plus linkage arguments
        // (and a working cell); only the ledger row binds the layout.
        let abi = test_abi_bytes(&[
            ("balances", "Map<Bytes<32>, Uint<64>>", "ledger"),
            ("account_key", "Bytes<32>", "linkage"),
            ("new_balance", "Uint<64>", "linkage"),
        ]);
        let exec = test_exec_bytes(&[(0, "balances", "d2")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }]);
        let enrollment = bundle_enrollment(source, &abi, &exec, cells);
        write_bundle(&dir, source, &abi, &exec);
        verify_enrolled_source_identity(&dir, &enrollment).expect("exact bundle verifies");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn tampered_source_bytes_refuse_as_digest_mismatch() {
        let dir = bundle_dir("tamper");
        let source = b"test-contract-source";
        let abi = test_abi_bytes(&[("balances", "Map<Bytes<32>, Uint<64>>", "ledger")]);
        let exec = test_exec_bytes(&[(0, "balances", "d2")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }]);
        let enrollment = bundle_enrollment(source, &abi, &exec, cells);
        write_bundle(&dir, b"test-contract-sourcE", &abi, &exec);
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("tampered source must refuse");
        assert_eq!(error.code, "map-artifact-digest-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn multicell_bundle_layout_refuses_despite_matching_names() {
        // Replay assumes exactly one map at cell 0, so a two-ledger-cell
        // bundle refuses even when ABI, exec and enrollment agree with each
        // other on names, order and digests: the shape rule fires first.
        let dir = bundle_dir("multicell");
        let source = b"test-contract-source";
        let abi = test_abi_bytes(&[
            ("balances", "Map<Bytes<32>, Uint<64>>", "ledger"),
            ("other", "Map<Bytes<32>, Uint<64>>", "ledger"),
            ("account_key", "Bytes<32>", "linkage"),
        ]);
        let exec = test_exec_bytes(&[(0, "balances", "d2"), (1, "other", "d9")]);
        let cells = leak_cells(vec![
            crate::map_registry::LedgerCellRow {
                cell: 0,
                compact_name: "balances",
                descriptor: "d2",
            },
            crate::map_registry::LedgerCellRow {
                cell: 1,
                compact_name: "other",
                descriptor: "d9",
            },
        ]);
        let enrollment = bundle_enrollment(source, &abi, &exec, cells);
        write_bundle(&dir, source, &abi, &exec);
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("second ledger cell must refuse");
        assert_eq!(error.code, "map-ledger-layout-mismatch");
        // Same two-cell bundle, but enrollment rows truncated: length skew
        // refuses as a layout mismatch rather than verifying.
        let short = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }]);
        let short_enrollment = bundle_enrollment(source, &abi, &exec, short);
        let error = verify_enrolled_source_identity(&dir, &short_enrollment)
            .expect_err("length skew must refuse");
        assert_eq!(error.code, "map-ledger-layout-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn non_map_ledger_type_refuses_despite_single_cell() {
        // One ledger cell at index 0, but a scalar type instead of the exact
        // C1 map: the supported-shape rule refuses before name checks.
        let dir = bundle_dir("scalarmap");
        let source = b"test-contract-source";
        let abi = test_abi_bytes(&[("balances", "Uint<64>", "ledger")]);
        let exec = test_exec_bytes(&[(0, "balances", "d1")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d1",
        }]);
        let enrollment = bundle_enrollment(source, &abi, &exec, cells);
        write_bundle(&dir, source, &abi, &exec);
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("non-map ledger type must refuse");
        assert_eq!(error.code, "map-ledger-layout-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn renamed_bundle_descriptor_refuses_as_layout_mismatch() {
        // Same names and order, but the exec descriptor drifts from the
        // enrollment: byte digests re-enrolled to isolate the field check.
        let dir = bundle_dir("descriptor");
        let source = b"test-contract-source";
        let abi = test_abi_bytes(&[("balances", "Map<Bytes<32>, Uint<64>>", "ledger")]);
        let exec = test_exec_bytes(&[(0, "balances", "d9")]);
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }]);
        let enrollment = bundle_enrollment(source, &abi, &exec, cells);
        write_bundle(&dir, source, &abi, &exec);
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("renamed descriptor must refuse");
        assert_eq!(error.code, "map-ledger-layout-mismatch");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn sdk_prove_body_round_trips_with_actual_override_shape() {
        // The exact upstream `/prove` tuple: the original PPI, `Some` key
        // material, and the actual `Some(Fr)` binding override. No proof is
        // claimed here — only the typed decode and the clone-and-assign
        // override are exercised.
        let ppi = synthetic_ppi();
        let versioned = ProofPreimageVersioned::V2(Arc::new(ppi.clone()));
        let material = ProvingKeyMaterial {
            prover_key: b"test-prover-key".to_vec(),
            verifier_key: b"test-verifier-key".to_vec(),
            ir_source: b"test-ir-bytes".to_vec(),
        };
        let body = (versioned, Some(material), Some(test_fr(5)));
        let mut bytes = Vec::new();
        serialize::tagged_serialize(&body, &mut bytes).expect("SDK body serializes");
        let (sdk_versioned, sdk_ppi, decoded_material, override_fr) =
            decode_sdk_prove_body(&bytes).expect("SDK body decodes");
        assert_eq!(*sdk_ppi, ppi);
        assert_eq!(decoded_material.prover_key, b"test-prover-key".to_vec());
        assert_eq!(decoded_material.verifier_key, b"test-verifier-key".to_vec());
        assert_eq!(decoded_material.ir_source, b"test-ir-bytes".to_vec());
        assert_eq!(override_fr, Some(test_fr(5)));
        // The tagged original PPI equals the checked PPI before the override.
        let check = ProofPreimageVersioned::V2(Arc::new(ppi.clone()));
        check_sdk_pair_matches(&check, &sdk_versioned).expect("honest pair binds");
        // Exactly the upstream effect: ONLY `binding_input` changes.
        let (effective, applied) = apply_sdk_binding_override(&sdk_ppi, override_fr);
        assert!(applied);
        assert_eq!(effective.binding_input, test_fr(5));
        assert_eq!(effective.public_transcript_inputs, ppi.public_transcript_inputs);
        assert_eq!(effective.public_transcript_outputs, ppi.public_transcript_outputs);
        assert_eq!(effective.inputs, ppi.inputs);
        assert_eq!(
            effective.communications_commitment,
            ppi.communications_commitment
        );
    }

    #[test]
    fn sdk_absent_override_is_preserved_without_invention() {
        // A `None` override is an authentic call shape: the server proves the
        // original PPI, so the adapter must preserve it exactly.
        let ppi = synthetic_ppi();
        let versioned = ProofPreimageVersioned::V2(Arc::new(ppi.clone()));
        let material = ProvingKeyMaterial {
            prover_key: b"test-prover-key".to_vec(),
            verifier_key: b"test-verifier-key".to_vec(),
            ir_source: b"test-ir-bytes".to_vec(),
        };
        let body: (
            ProofPreimageVersioned,
            Option<ProvingKeyMaterial>,
            Option<Fr>,
        ) = (versioned, Some(material), None);
        let mut bytes = Vec::new();
        serialize::tagged_serialize(&body, &mut bytes).expect("SDK body serializes");
        let (_, sdk_ppi, _, override_fr) =
            decode_sdk_prove_body(&bytes).expect("None-override body decodes");
        assert!(override_fr.is_none());
        let (effective, applied) = apply_sdk_binding_override(&sdk_ppi, override_fr);
        assert!(!applied);
        assert_eq!(effective, ppi);
    }

    #[test]
    fn sdk_missing_key_material_refuses_without_self_enrollment() {
        let versioned = ProofPreimageVersioned::V2(Arc::new(synthetic_ppi()));
        let body: (
            ProofPreimageVersioned,
            Option<ProvingKeyMaterial>,
            Option<Fr>,
        ) = (versioned, None, Some(test_fr(5)));
        let mut bytes = Vec::new();
        serialize::tagged_serialize(&body, &mut bytes).expect("SDK body serializes");
        // `ProvingKeyMaterial` implements no `Debug`, so `expect_err` cannot
        // be used on the decode result: match explicitly and keep the
        // rejection, as the check-body tests do for `WrappedIr`.
        let error = match decode_sdk_prove_body(&bytes) {
            Err(error) => error,
            Ok(_) => panic!("absent key material must refuse"),
        };
        assert_eq!(error.code, "map-sdkprove-keymaterial-missing");
    }

    #[test]
    fn mismatched_sdk_pair_refuses_before_override() {
        // Same key material shape, but the `/prove` PPI carries a different
        // transcript vector than the checked PPI: the pair refuses even
        // though every requested field is still present somewhere.
        let check = ProofPreimageVersioned::V2(Arc::new(synthetic_ppi()));
        let (mut inputs, outputs) = honest_vectors();
        inputs.push(test_fr(7));
        let sdk = ProofPreimageVersioned::V2(Arc::new(ppi_with(inputs, outputs)));
        let error = check_sdk_pair_matches(&check, &sdk)
            .expect_err("mismatched pair must refuse");
        assert_eq!(error.code, "map-sdkprove-pair-mismatch");
    }

    fn test_artifacts() -> VerifiedMapArtifacts {
        VerifiedMapArtifacts {
            bzkir: b"test-ir-bytes".to_vec(),
            prover_key: b"test-prover-key".to_vec(),
            verifier_key: b"test-verifier-key".to_vec(),
            zkir_text: b"test-zkir-text".to_vec(),
        }
    }

    fn test_material() -> ProvingKeyMaterial {
        ProvingKeyMaterial {
            prover_key: b"test-prover-key".to_vec(),
            verifier_key: b"test-verifier-key".to_vec(),
            ir_source: b"test-ir-bytes".to_vec(),
        }
    }

    #[test]
    fn sdk_key_material_bytes_must_equal_enrolled_artifacts() {
        let artifacts = test_artifacts();
        check_sdk_key_material(&test_material(), &artifacts).expect("exact material binds");
        let mut wrong_ir = test_material();
        wrong_ir.ir_source = b"other-ir".to_vec();
        assert_eq!(
            check_sdk_key_material(&wrong_ir, &artifacts)
                .expect_err("wrong IR must refuse")
                .code,
            "map-sdkprove-ir-mismatch"
        );
        let mut wrong_prover = test_material();
        wrong_prover.prover_key = b"other-prover-key".to_vec();
        assert_eq!(
            check_sdk_key_material(&wrong_prover, &artifacts)
                .expect_err("wrong prover key must refuse")
                .code,
            "map-sdkprove-prover-key-mismatch"
        );
        let mut wrong_verifier = test_material();
        wrong_verifier.verifier_key = b"other-verifier-key".to_vec();
        assert_eq!(
            check_sdk_key_material(&wrong_verifier, &artifacts)
                .expect_err("wrong verifier key must refuse")
                .code,
            "map-sdkprove-verifier-key-mismatch"
        );
    }

    #[test]
    fn malformed_sdk_body_and_reply_refuse_as_framing_errors() {
        // Guessed JSON ABIs, raw check-body tuples, and garbage never decode
        // as the pinned SDK shapes; no bytes are ever logged.
        let check_body_tuple = (
            ProofPreimageVersioned::V2(Arc::new(synthetic_ppi())),
            Some(WrappedIr(b"test-ir-bytes".to_vec())),
        );
        let mut check_bytes = Vec::new();
        serialize::tagged_serialize(&check_body_tuple, &mut check_bytes)
            .expect("check body serializes");
        for bytes in [b"{}".as_slice(), b"not-tagged".as_slice(), &check_bytes[..]] {
            let error = match decode_sdk_prove_body(bytes) {
                Err(error) => error,
                Ok(_) => panic!("non-prove bodies must refuse"),
            };
            assert_eq!(error.code, "map-sdkprove-malformed");
        }
        for bytes in [b"{}".as_slice(), b"not-tagged".as_slice(), b"".as_slice()] {
            let error = match decode_sdk_prove_response(bytes) {
                Err(error) => error,
                Ok(_) => panic!("non-tagged replies must refuse"),
            };
            assert_eq!(error.code, "map-sdkreply-malformed");
        }
    }

    #[test]
    fn missing_sdk_files_refuse_without_proof_claim() {
        let missing = std::env::temp_dir().join("cabol-m1-no-such-sdk-prove-body.bin");
        let _ = std::fs::remove_file(&missing);
        let error = read_sdk_bytes(&missing, MAP_SDK_PROVE_BODY_MAX_BYTES, "prove-body")
            .expect_err("missing SDK body must refuse");
        assert_eq!(error.code, "map-sdkprove-read-failed");
        let missing_reply = std::env::temp_dir().join("cabol-m1-no-such-sdk-reply.bin");
        let _ = std::fs::remove_file(&missing_reply);
        let error = read_sdk_bytes(&missing_reply, MAP_SDK_RESPONSE_MAX_BYTES, "prove-response")
            .expect_err("missing SDK reply must refuse");
        assert_eq!(error.code, "map-sdkreply-read-failed");
    }

    #[test]
    fn missing_bundle_file_refuses_without_proof_claim() {
        let dir = bundle_dir("missing");
        std::fs::write(dir.join(MAP_SOURCE_FILENAME), b"test-contract-source")
            .expect("source must write");
        let cells = leak_cells(vec![crate::map_registry::LedgerCellRow {
            cell: 0,
            compact_name: "balances",
            descriptor: "d2",
        }]);
        let enrollment = bundle_enrollment(
            b"test-contract-source",
            &test_abi_bytes(&[("balances", "Map<Bytes<32>, Uint<64>>", "ledger")]),
            &test_exec_bytes(&[(0, "balances", "d2")]),
            cells,
        );
        let error = verify_enrolled_source_identity(&dir, &enrollment)
            .expect_err("absent ABI must refuse");
        assert_eq!(error.code, "map-artifact-read-failed");
        let _ = std::fs::remove_dir_all(&dir);
    }

    /// Canonical Field claim 10 as 32-byte little-endian bytes.
    fn field_ten() -> [u8; MAP_FIELD_VALUE_WIDTH_BYTES] {
        let mut claim = [0u8; MAP_FIELD_VALUE_WIDTH_BYTES];
        claim[0] = 10;
        claim
    }

    fn field_ten_hex() -> String {
        hex::encode(field_ten())
    }

    fn field_present_read_ops() -> Vec<Value> {
        vec![
            json!({ "op": "dup", "n": 0 }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": cell_path() }),
            json!({ "op": "idx", "cached": false, "pushPath": false, "path": key_path() }),
            json!({ "op": "popeq", "cached": false,
                    "result": { "bytes": field_ten_hex(), "width": 32 } }),
        ]
    }

    fn field_insert_and_read_ops() -> Vec<Value> {
        let mut ops = insert5_request_ops(&field_ten_hex(), 32);
        ops.extend(field_present_read_ops());
        ops
    }

    fn read_registry_request() -> ValidatedMapRequest {
        let mut request = synthetic_request();
        request.profile = crate::map_request::MAP_PROFILE_C1_FIELD.to_string();
        request.contract = "MAP-DATA-READ".to_string();
        request.circuit = MAP_CIRCUIT_READ_REGISTRY.to_string();
        request.transcript_ops = field_present_read_ops();
        request.initial_state = vec![InitialStateEntry {
            key: [0xabu8; MAP_KEY_WIDTH_BYTES],
            value: InitialStateValue::Field32(field_ten()),
        }];
        request.new_balance = None;
        request.payload = None;
        request.claimed_value = None;
        request.claimed_field_value = Some(field_ten());
        request.ledger_layout = vec![crate::map_request::LedgerLayoutRow {
            cell: 0,
            compact_name: "registry".to_string(),
            descriptor: "d2".to_string(),
        }];
        request
    }

    fn insert_and_read_registry_request() -> ValidatedMapRequest {
        let mut request = read_registry_request();
        request.circuit = MAP_CIRCUIT_INSERT_AND_READ_REGISTRY.to_string();
        request.transcript_ops = field_insert_and_read_ops();
        request.initial_state.clear();
        request.payload = Some(field_ten());
        request
    }

    fn honest_field_vectors() -> (Vec<Fr>, Vec<Fr>) {
        let program = expected_read_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &field_ten())
            .expect("field row builds");
        transcript_vectors(&program)
    }

    fn honest_field_programs() -> TypedMapPrograms {
        validated_typed_programs(&read_registry_request()).expect("honest field read validates")
    }

    #[test]
    fn field_circuit_shape_binding_accepts_enrolled_counts() {
        check_circuit_shape_binding(
            MAP_CIRCUIT_READ_REGISTRY,
            &field_present_read_ops(),
            &crate::map_registry::READ_REGISTRY_ENROLLMENT,
        )
        .expect("read_registry binds its four ops");
        check_circuit_shape_binding(
            MAP_CIRCUIT_INSERT_AND_READ_REGISTRY,
            &field_insert_and_read_ops(),
            &crate::map_registry::INSERT_AND_READ_REGISTRY_ENROLLMENT,
        )
        .expect("insert_and_read_registry binds its nine ops");
    }

    #[test]
    fn field_circuit_shape_binding_refuses_cross_circuit_counts() {
        // Five ops are not a present Field read, even for the read row.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_READ_REGISTRY,
                &insert5_request_ops(&field_ten_hex(), 32),
                &crate::map_registry::READ_REGISTRY_ENROLLMENT,
            )
            .expect_err("five ops are not read_registry")
            .code,
            "map-transcript-shape-unsupported"
        );
        // Nine ops are not a standalone DATA insert, even for the DATA row.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_UPDATE_REGISTRY,
                &field_insert_and_read_ops(),
                &crate::map_registry::UPDATE_REGISTRY_ENROLLMENT,
            )
            .expect_err("nine ops are not update_registry")
            .code,
            "map-transcript-shape-unsupported"
        );
        // Four honest ops against the wrong enrolled op shape refuse.
        assert_eq!(
            check_circuit_shape_binding(
                MAP_CIRCUIT_READ_REGISTRY,
                &field_present_read_ops(),
                &crate::map_registry::INSERT_AND_READ_REGISTRY_ENROLLMENT,
            )
            .expect_err("op-shape mismatch must refuse")
            .code,
            "map-transcript-shape-unsupported"
        );
        // The op-count shape is width-agnostic: nine honest Field ops bind
        // the integer insert+read shape, and the cross-profile refusal lands
        // at the exact typed-row comparison instead.
        check_circuit_shape_binding(
            MAP_CIRCUIT_INSERT_AND_READ,
            &field_insert_and_read_ops(),
            &crate::map_registry::INSERT_AND_READ_ENROLLMENT,
        )
        .expect("nine field ops bind the nine-op shape");
        let mut cross_profile = insert_and_read_registry_request();
        cross_profile.circuit = MAP_CIRCUIT_INSERT_AND_READ.to_string();
        cross_profile.new_balance = Some(10);
        cross_profile.claimed_value = Some(10);
        cross_profile.payload = None;
        cross_profile.claimed_field_value = None;
        match validated_typed_programs(&cross_profile) {
            Ok(_) => panic!("field ops against uint rows must refuse"),
            Err(error) => assert_eq!(error.code, "map-program-mismatch"),
        }
    }

    #[test]
    fn honest_field_read_program_matches_exact_row() {
        let request = read_registry_request();
        let programs = validated_typed_programs(&request).expect("honest field read validates");
        let expected = expected_read_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &field_ten())
            .expect("row builds");
        check_program_matches_expected(&programs.full(), &expected)
            .expect("honest field read matches the exact row");
    }

    #[test]
    fn honest_field_insert_and_read_program_matches_exact_rows() {
        let request = insert_and_read_registry_request();
        let programs =
            validated_typed_programs(&request).expect("honest field insert+read validates");
        assert_eq!(programs.full().len(), 9);
        let expected_insert =
            expected_insert_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &field_ten())
                .expect("insert row builds");
        let expected_read =
            expected_read_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &field_ten())
                .expect("read row builds");
        check_program_matches_expected(&programs.full()[..5], &expected_insert)
            .expect("honest field insert matches the exact row");
        check_program_matches_expected(&programs.full()[5..], &expected_read)
            .expect("honest trailing field read matches the exact row");
    }

    #[test]
    fn replay_accepts_field_read_against_public_state() {
        // Genuine verify-mode VM execution of the Field request program
        // against the request-carried public Field state: the honest read
        // (with a public initial state containing Field32 entries) accepts.
        replay_request(&read_registry_request()).expect("honest field read replays");
    }

    #[test]
    fn replay_accepts_field_insert_and_read_with_threaded_state() {
        // The Field insert threads state into the read through the real VM:
        // an empty initial state plus the exact 9-op Field row accepts with
        // the claim. The reported gas covers the full nine-op program.
        replay_request(&insert_and_read_registry_request())
            .expect("honest field insert+read replays");
        // A pre-existing Field entry survives alongside the newly inserted one.
        let mut threaded = insert_and_read_registry_request();
        threaded.initial_state = vec![InitialStateEntry {
            key: [0x01u8; MAP_KEY_WIDTH_BYTES],
            value: InitialStateValue::Field32([0x02u8; MAP_FIELD_VALUE_WIDTH_BYTES]),
        }];
        replay_request(&threaded).expect("threaded field insert+read replays");
    }

    #[test]
    fn replay_refuses_absent_key_field_read() {
        // Honest Field program, empty public state: the VM finds no entry and
        // the replay fails closed without any proof claim.
        let mut request = read_registry_request();
        request.initial_state.clear();
        let error = replay_request(&request)
            .expect_err("absent-key field read must refuse");
        assert_eq!(error.code, "map-replay-failed");
    }

    #[test]
    fn field_tampers_refuse_before_any_proof() {
        // `TypedMapPrograms` implements no `Debug`, so rejections surface
        // through an explicit match, never through `expect_err`.
        let typed_error = |request: &ValidatedMapRequest, what: &'static str| match validated_typed_programs(
            request,
        ) {
            Ok(_) => panic!("{what}"),
            Err(error) => error,
        };
        // Tampered popeq result: the transcript no longer equals the
        // request's own Field row.
        let mut request = read_registry_request();
        let mut lying = field_ten();
        lying[0] = 11;
        request.transcript_ops[3] = json!({ "op": "popeq", "cached": false,
            "result": { "bytes": hex::encode(&lying[..]), "width": 32 } });
        assert_eq!(
            typed_error(&request, "tampered field popeq must refuse").code,
            "map-program-mismatch"
        );
        // Mismatched claimedFieldValue: the claim no longer equals the
        // transcript result.
        let mut request = read_registry_request();
        request.claimed_field_value = Some(lying);
        assert_eq!(
            typed_error(&request, "mismatched field claim must refuse").code,
            "map-program-mismatch"
        );
        // Tampered insert payload on the insert+read circuit.
        let mut request = insert_and_read_registry_request();
        request.transcript_ops[2] = json!({ "op": "push", "storage": true,
            "value": { "bytes": hex::encode(&lying[..]), "width": 32 } });
        assert_eq!(
            typed_error(&request, "tampered field payload must refuse").code,
            "map-program-mismatch"
        );
        // Missing Field claim: no typed row can be built.
        let mut request = read_registry_request();
        request.claimed_field_value = None;
        assert_eq!(
            typed_error(&request, "missing field claim must refuse").code,
            "map-request-boundary-unsupported"
        );
        let mut request = insert_and_read_registry_request();
        request.payload = None;
        assert_eq!(
            typed_error(&request, "missing field payload must refuse").code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn field_transcript_binding_accepts_exact_vectors() {
        let (inputs, outputs) = honest_field_vectors();
        check_claim_binding(&honest_field_programs(), &ppi_with(inputs, outputs))
            .expect("exact field vectors bind");
    }

    #[test]
    fn field_altered_output_refuses_against_exact_vectors() {
        // The outputs carry a different Field claim: the lying claim refuses
        // at the output comparison with `map-claim-mismatch`.
        let (inputs, _) = honest_field_vectors();
        let mut lying = field_ten();
        lying[0] ^= 0xff;
        let lying_row =
            expected_read_field_program(&[0xabu8; MAP_KEY_WIDTH_BYTES], &lying)
                .expect("lying row builds");
        let (_, wrong_outputs) = transcript_vectors(&lying_row);
        let error = check_claim_binding(&honest_field_programs(), &ppi_with(inputs, wrong_outputs))
            .expect_err("altered field output must refuse");
        assert_eq!(error.code, "map-claim-mismatch");
    }

    #[test]
    fn field_return_boundary_requires_thirty_two_bytes() {
        // The proof-runner output contract for a Field return carries the
        // 32-byte canonical scalar length, mirroring the 8-byte Uint<64>
        // convention.
        let read = &crate::map_registry::READ_REGISTRY_ENROLLMENT;
        check_map_return_boundary(
            &runner_output_index("read_registry", true, "Field", json!(32)),
            read,
        )
        .expect("thirty-two-byte Field return binds");
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("read_registry", false, "Field", json!(32)),
                read,
            )
            .expect_err("absent Field return must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("read_registry", true, "Uint<64>", json!(8)),
                read,
            )
            .expect_err("wrong return type must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("read_registry", true, "Field", json!(8)),
                read,
            )
            .expect_err("wrong byte length must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
        let insert_read = &crate::map_registry::INSERT_AND_READ_REGISTRY_ENROLLMENT;
        check_map_return_boundary(
            &runner_output_index("insert_and_read_registry", true, "Field", json!(32)),
            insert_read,
        )
        .expect("insert+read Field return binds");
        // The integer read boundary still requires eight bytes.
        let uint_read = &crate::map_registry::READ_BALANCE_ENROLLMENT;
        assert_eq!(
            check_map_return_boundary(
                &runner_output_index("read_balance", true, "Field", json!(32)),
                uint_read,
            )
            .expect_err("Field return on uint row must refuse")
            .code,
            "map-request-boundary-unsupported"
        );
    }

    #[test]
    fn field_proof_return_bytes_follow_enrolled_return_type() {
        // Field reads emit the 32-byte canonical claim.
        let read = read_registry_request();
        let read_row = &crate::map_registry::READ_REGISTRY_ENROLLMENT;
        assert_eq!(
            proof_return_bytes(&read, read_row).expect("field return encodes"),
            field_ten().to_vec()
        );
        let insert_read = insert_and_read_registry_request();
        let insert_read_row = &crate::map_registry::INSERT_AND_READ_REGISTRY_ENROLLMENT;
        assert_eq!(
            proof_return_bytes(&insert_read, insert_read_row).expect("insert+read encodes"),
            field_ten().to_vec()
        );
        // An integer claim on a Field row refuses; a Field claim on an
        // integer row refuses; a missing Field claim refuses.
        let mut integer_claim = read_registry_request();
        integer_claim.claimed_value = Some(10);
        assert_eq!(
            proof_return_bytes(&integer_claim, read_row)
                .expect_err("integer claim on field row must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
        let mut field_on_uint = synthetic_request();
        field_on_uint.claimed_field_value = Some(field_ten());
        assert_eq!(
            proof_return_bytes(&field_on_uint, &crate::map_registry::READ_BALANCE_ENROLLMENT)
                .expect_err("field claim on uint row must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
        let mut claimless = read_registry_request();
        claimless.claimed_field_value = None;
        assert_eq!(
            proof_return_bytes(&claimless, read_row)
                .expect_err("claimless field read must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
        // A non-canonical Field claim refuses even when present.
        let mut non_canonical = read_registry_request();
        non_canonical.claimed_field_value = Some([0xffu8; MAP_FIELD_VALUE_WIDTH_BYTES]);
        assert_eq!(
            proof_return_bytes(&non_canonical, read_row)
                .expect_err("non-canonical field claim must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
        // A Field claim on a standalone insert refuses.
        let mut insert_claim = update_balance_request();
        insert_claim.claimed_field_value = Some(field_ten());
        assert_eq!(
            proof_return_bytes(&insert_claim, update_balance_enrollment())
                .expect_err("field claim on insert must refuse")
                .code,
            "map-request-boundary-unsupported"
        );
    }

    fn golden_bundle_dir(family: &str) -> PathBuf {
        let manifest = env!("CARGO_MANIFEST_DIR");
        PathBuf::from(format!("{manifest}/../../../test/golden/midnight/{family}"))
    }

    #[test]
    fn enrolled_source_bundle_verifies_map_data_read_goldens() {
        // The exact committed `MAP-DATA-READ` bundle bytes verify against
        // the two code-owned Field-read enrollment rows: source/ABI/exec
        // digest checks plus the authoritative single-map `registry`/`d2`
        // layout binding.
        for enrollment in [
            &crate::map_registry::READ_REGISTRY_ENROLLMENT,
            &crate::map_registry::INSERT_AND_READ_REGISTRY_ENROLLMENT,
        ] {
            let dir = bundle_dir("data-read-golden");
            let golden = golden_bundle_dir("map_data_read");
            let source =
                std::fs::read(golden.join("map_data_read.cabol")).expect("golden source reads");
            let abi = std::fs::read(golden.join("contract.midnight-abi.json.golden"))
                .expect("golden ABI reads");
            let exec = std::fs::read(golden.join("contract.midnight-exec.json.golden"))
                .expect("golden exec reads");
            write_bundle(&dir, &source, &abi, &exec);
            verify_enrolled_source_identity(&dir, enrollment)
                .expect("MAP-DATA-READ golden bundle verifies");
            // A tampered source byte fails closed at the digest check.
            let mut tampered = source.clone();
            tampered[0] ^= 0xff;
            std::fs::write(dir.join(MAP_SOURCE_FILENAME), &tampered)
                .expect("tampered source must write");
            let error = verify_enrolled_source_identity(&dir, enrollment)
                .expect_err("tampered golden source must refuse");
            assert_eq!(error.code, "map-artifact-digest-mismatch");
            let _ = std::fs::remove_dir_all(&dir);
        }
    }
}
