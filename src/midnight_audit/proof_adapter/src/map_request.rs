//! Explicit strict map request (v2) for the C1 Bytes32 map boundary, Uint64 and
//! Field values.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2 (E4 map boundary); brief pins upstream
//! revision `b3551952593f44e82308ca4802bfb849453ea199`, ZKIR 2.1.0, serialized
//! IR 2.0. This module is additive: the frozen v1 `prove-and-verify` contract
//! in `lib.rs` is unchanged. The code-owned registry enrolls six rows: the
//! two exact SDK-proved `MAP-READ-JS` circuits, the standalone disclosed
//! inserts `MAP-INSERT-ABI` / `update_balance` and `MAP-DATA-INSERT` /
//! `update_registry`, and the two `MAP-DATA-READ` Field-read circuits
//! `insert_and_read_registry` (5 insert ops + 4 read ops, Field value) and
//! `read_registry` (4 read ops, Field claim); other triples still fail closed
//! downstream. Requests cannot supply enrollment identities.
//!
//! C1 actual sources: `test/golden/midnight/map_read_js/map_read_js.cabol`
//! (`MAP-READ-JS`), circuits `insert_and_read` (5 insert ops + 4 read ops) and
//! `read_balance` (4 read ops); `test/golden/midnight/map_insert_abi/`
//! (`MAP-INSERT-ABI`), circuit `update_balance` (5 insert ops, no read, no
//! return); `test/golden/midnight/map_data_insert/` (`MAP-DATA-INSERT`),
//! circuit `update_registry` (5 insert ops with a 32-byte Field value, no
//! read, no return); `test/golden/midnight/map_data_read/` (`MAP-DATA-READ`),
//! circuits `insert_and_read_registry` (5 Field insert ops + 4 Field read ops)
//! and `read_registry` (4 Field read ops). The request retains the complete
//! ordered ledger layout and the required call arguments (key/value for
//! inserts, key/value + claimed read value for reads, key + 32-byte Field
//! claim for the DATA reads) so the adapter can validate the requested claim
//! against the actual preimage. The private check body is a RAW tagged-binary
//! `/check` file (`.bin`), never JSON and never committed.

use serde::Deserialize;
use serde_json::Value;
use std::fs;
use std::io::Read;
use std::path::{Component, Path, PathBuf};
use transient_crypto::curve::Fr;

use crate::AppError;

/// Strict map request envelope. Only V2 is enrolled.
pub const MAP_REQUEST_FORMAT: &str = "cabol-midnight-map-replay-input";
/// Only V2 decodes as pinned `ProofPreimageVersioned` + `Option<WrappedIr>`.
pub const MAP_REQUEST_VERSION: u8 = 2;
pub const MAP_TARGET: &str = "MIDNIGHT-ZKIR-V1";
/// Exact C1 profile: Bytes32 map key, Uint64 map value.
pub const MAP_PROFILE_C1: &str = "c1-bytes32-uint64-v1";
/// Exact C1 profile: Bytes32 map key, Field (32-byte DATA) map value.
pub const MAP_PROFILE_C1_FIELD: &str = "c1-bytes32-field-v1";

/// Bound on the map request document itself.
pub const MAP_REQUEST_MAX_BYTES: u64 = 1024 * 1024;
/// Bound on the uncommitted private SDK `/check` body file (raw tagged binary).
pub const MAP_CHECK_BODY_MAX_BYTES: u64 = 16 * 1024 * 1024;

/// Key/value widths of the exact C1 profiles: every enrolled map uses a
/// Bytes32 key; Uint64 values are 8 bytes, Field (DATA) values are 32 bytes.
pub const MAP_KEY_WIDTH_BYTES: usize = 32;
pub const MAP_VALUE_WIDTH_BYTES: usize = 8;
pub const MAP_FIELD_VALUE_WIDTH_BYTES: usize = 32;

/// Bound on request-carried public initial ledger entries. C1 needs at most
/// two coexisting pairs; the bound keeps adversarial requests small while the
/// VM decides every semantic outcome.
pub const MAP_INITIAL_STATE_MAX_ENTRIES: usize = 8;

/// Width bound for a single transcript path/payload/result element. C1 uses
/// widths 1 (cell limb), 8 (Uint64 value) and 32 (Bytes32 key, Field value).
pub const MAP_ELEMENT_MAX_WIDTH: u64 = 32;

/// The two C1 circuits of `MAP-READ-JS`.
pub const MAP_CIRCUIT_READ: &str = "read_balance";
pub const MAP_CIRCUIT_INSERT_AND_READ: &str = "insert_and_read";
/// The standalone disclosed integer insert of `MAP-INSERT-ABI`.
pub const MAP_CIRCUIT_UPDATE_BALANCE: &str = "update_balance";
/// The standalone disclosed DATA insert of `MAP-DATA-INSERT`.
pub const MAP_CIRCUIT_UPDATE_REGISTRY: &str = "update_registry";
/// The disclosed DATA insert + same-key Field read of `MAP-DATA-READ`.
pub const MAP_CIRCUIT_INSERT_AND_READ_REGISTRY: &str = "insert_and_read_registry";
/// The present Field read of `MAP-DATA-READ`.
pub const MAP_CIRCUIT_READ_REGISTRY: &str = "read_registry";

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
    public_initial_state: Value,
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

/// One bounded public ledger value: a Uint64 integer for the
/// `c1-bytes32-uint64-v1` profile, a 32-byte Field for the
/// `c1-bytes32-field-v1` profile. The request profile decides which variant
/// validates; cross-kind values refuse at request validation.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InitialStateValue {
    Uint64(u64),
    Field32([u8; 32]),
}

/// One bounded public initial-state entry: a map key plus its public value.
/// Carries only public ledger data from SDK lineage; never witnesses or
/// private transcripts. The adapter threads these entries through the exact
/// upstream insert program to rebuild the verify-mode replay state.
#[derive(Debug, Clone)]
pub struct InitialStateEntry {
    pub key: [u8; MAP_KEY_WIDTH_BYTES],
    pub value: InitialStateValue,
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
    pub initial_state: Vec<InitialStateEntry>,
    pub account_key: [u8; MAP_KEY_WIDTH_BYTES],
    /// Present exactly for `insert_and_read` (where it must equal
    /// `claimed_value`) and `update_balance` (standalone integer insert, no
    /// claim). Absent for reads and DATA inserts.
    pub new_balance: Option<u64>,
    /// The disclosed DATA value: present exactly for `update_registry`.
    /// Bound by ABI compact name `payload` (argument 0); callers pass it
    /// under the `payload` key regardless of declaration order.
    pub payload: Option<[u8; MAP_FIELD_VALUE_WIDTH_BYTES]>,
    /// The requested read claim, validated against the actual preimage.
    /// Present exactly for the read circuits; standalone inserts carry no
    /// claim and no `popeq` output.
    pub claimed_value: Option<u64>,
    /// The requested 32-byte Field read claim, validated canonical (`< p`)
    /// against the actual preimage. Present exactly for the `MAP-DATA-READ`
    /// circuits `read_registry` and `insert_and_read_registry`; every other
    /// circuit (including the integer reads and standalone inserts) carries
    /// no Field claim.
    pub claimed_field_value: Option<[u8; MAP_FIELD_VALUE_WIDTH_BYTES]>,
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

fn op_bool_field(op: &Value, key: &str) -> Result<bool, AppError> {
    op.get(key).and_then(Value::as_bool).ok_or(map_error(
        "map-transcript-malformed",
        "a transcript operation misses a required boolean flag",
    ))
}

fn op_u64_field(op: &Value, key: &str) -> Result<u64, AppError> {
    op.get(key).and_then(Value::as_u64).ok_or(map_error(
        "map-transcript-malformed",
        "a transcript operation misses a required arity",
    ))
}

/// Validate one `{bytes, width}` transcript element: exact keys, hex bytes
/// that fit the stated width, width within the C1 element bound.
fn check_op_element(element: &Value) -> Result<(), AppError> {
    let malformed = || {
        map_error(
            "map-transcript-malformed",
            "a transcript path/payload/result element is not an exact bytes/width pair",
        )
    };
    let obj = element.as_object().ok_or_else(malformed)?;
    if obj.len() != 2 {
        return Err(malformed());
    }
    let bytes = obj.get("bytes").and_then(Value::as_str).ok_or_else(malformed)?;
    let width = obj.get("width").and_then(Value::as_u64).ok_or_else(malformed)?;
    if width == 0 || width > MAP_ELEMENT_MAX_WIDTH {
        return Err(malformed());
    }
    let decoded = hex::decode(bytes.trim()).map_err(|_| malformed())?;
    if decoded.len() as u64 > width {
        return Err(malformed());
    }
    Ok(())
}

/// Validate per-op required fields so the adapter can build the exact typed
/// upstream program from the request: paths on `idx`, values on `push`,
/// expected results on `popeq`, arities on `dup`/`ins`, flags everywhere the
/// C1 shape reads them. Value-free atoms (`member`, `size`, `eq`) carry no
/// payload; the C1 shape check refuses them downstream.
fn check_op_details(ops: &[Value]) -> Result<(), AppError> {
    for op in ops {
        let name = op
            .get("op")
            .and_then(Value::as_str)
            .ok_or(map_error(
                "map-transcript-malformed",
                "a transcript operation names no op",
            ))?;
        match name {
            "dup" => {
                op_u64_field(op, "n")?;
            }
            "idx" => {
                op_bool_field(op, "cached")?;
                op_bool_field(op, "pushPath")?;
                let path = op.get("path").and_then(Value::as_array).ok_or(map_error(
                    "map-transcript-malformed",
                    "an idx operation carries no exact key path",
                ))?;
                if path.is_empty() {
                    return Err(map_error(
                        "map-transcript-malformed",
                        "an idx operation carries no exact key path",
                    ));
                }
                for element in path {
                    check_op_element(element)?;
                }
            }
            "push" => {
                op_bool_field(op, "storage")?;
                check_op_element(op.get("value").ok_or(map_error(
                    "map-transcript-malformed",
                    "a push operation carries no exact value",
                ))?)?;
            }
            "popeq" => {
                op_bool_field(op, "cached")?;
                check_op_element(op.get("result").ok_or(map_error(
                    "map-transcript-malformed",
                    "a popeq operation carries no exact expected result",
                ))?)?;
            }
            "ins" => {
                op_bool_field(op, "cached")?;
                op_u64_field(op, "n")?;
            }
            "member" | "size" | "eq" => {}
            _ => {
                return Err(map_error(
                    "map-transcript-malformed",
                    "a transcript operation is outside the enrolled vocabulary",
                ));
            }
        }
    }
    Ok(())
}

/// Parse one bounded public ledger value for the request profile: the uint64
/// profile accepts JSON numbers or decimal strings (exactly the legacy
/// shape), the Field profile accepts exactly 64-hex-char canonical (`< p`)
/// 32-byte Field elements. Cross-kind or non-canonical values refuse here,
/// before any VM replay.
fn parse_initial_value(value: &Value, profile: &str) -> Option<InitialStateValue> {
    if profile == MAP_PROFILE_C1_FIELD {
        parse_key_hex(value)
            .filter(is_canonical_field)
            .map(InitialStateValue::Field32)
    } else if profile == MAP_PROFILE_C1 {
        parse_u64_field(value).map(InitialStateValue::Uint64)
    } else {
        None
    }
}

/// Validate the bounded public initial ledger state: `{entries:
/// [{key,value}]}` with at most `MAP_INITIAL_STATE_MAX_ENTRIES` entries,
/// exact 32-byte keys, profile-kind values and no duplicate keys.
/// This is public SDK-lineage state only; witnesses never validate here.
fn check_public_initial_state(
    state: &Value,
    profile: &str,
) -> Result<Vec<InitialStateEntry>, AppError> {
    let malformed = || {
        map_error(
            "map-initial-state-malformed",
            "the public initial ledger state is not a bounded key/value entry list",
        )
    };
    let obj = state.as_object().ok_or_else(malformed)?;
    if obj.len() != 1 {
        return Err(malformed());
    }
    let entries = obj.get("entries").and_then(Value::as_array).ok_or_else(malformed)?;
    if entries.len() > MAP_INITIAL_STATE_MAX_ENTRIES {
        return Err(malformed());
    }
    let mut out = Vec::with_capacity(entries.len());
    for entry in entries {
        let obj = entry.as_object().ok_or_else(malformed)?;
        if obj.len() != 2 {
            return Err(malformed());
        }
        let key = obj.get("key").and_then(parse_key_hex).ok_or_else(malformed)?;
        let value = obj
            .get("value")
            .and_then(|value| parse_initial_value(value, profile))
            .ok_or_else(malformed)?;
        if out.iter().any(|seen: &InitialStateEntry| seen.key == key) {
            return Err(malformed());
        }
        out.push(InitialStateEntry { key, value });
    }
    Ok(out)
}

fn check_cell_layout(layout: &Value, profile: &str) -> Result<u64, AppError> {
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
    // The cell widths follow the request profile: 32/8 for the Uint64
    // profile, 32/32 for the Field profile. Validation order guarantees the
    // profile is already one of the two enrolled ones here.
    let expected_value_width = if profile == MAP_PROFILE_C1_FIELD {
        MAP_FIELD_VALUE_WIDTH_BYTES
    } else {
        MAP_VALUE_WIDTH_BYTES
    };
    if key_width as usize != MAP_KEY_WIDTH_BYTES
        || value_width as usize != expected_value_width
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

/// Canonical BLS12-381 base-field modulus, little-endian bytes:
/// `0x73eda753299d7d483339d80809a1d80553bda402fffe5bfeffffffff00000001`.
/// `Fr::from_le_bytes` enforces exactly this bound (returns `None` for
/// `>= p`); the byte constant pins the enforced modulus for review and for
/// the boundary test below.
#[cfg(test)]
const BLS12_381_FR_MODULUS_LE: [u8; MAP_FIELD_VALUE_WIDTH_BYTES] = [
    0x01, 0x00, 0x00, 0x00, 0xff, 0xff, 0xff, 0xff, 0xfe, 0x5b, 0xfe, 0xff,
    0x02, 0xa4, 0xbd, 0x53, 0x05, 0xd8, 0xa1, 0x09, 0x08, 0xd8, 0x39, 0x33,
    0x48, 0x7d, 0x9d, 0x29, 0x53, 0xa7, 0xed, 0x73,
];

/// Check one 32-byte little-endian Field claim for canonicity: exactly the
/// upstream `Fr::from_le_bytes` bound (`< p`). Non-canonical `>= p` values
/// never validate, on any circuit.
fn is_canonical_field(bytes: &[u8; MAP_FIELD_VALUE_WIDTH_BYTES]) -> bool {
    Fr::from_le_bytes(bytes).is_some()
}

/// The retained call arguments: account key plus exactly the value/claim
/// slots the requested circuit declares. Integer read circuits carry the
/// claimed read value; standalone inserts carry their written value and no
/// claim; DATA read circuits carry the 32-byte Field claim (and the
/// insert+read circuit additionally its equal written payload).
struct CallArguments {
    account_key: [u8; MAP_KEY_WIDTH_BYTES],
    new_balance: Option<u64>,
    payload: Option<[u8; MAP_FIELD_VALUE_WIDTH_BYTES]>,
    claimed_value: Option<u64>,
    claimed_field_value: Option<[u8; MAP_FIELD_VALUE_WIDTH_BYTES]>,
}

/// Retain the required call arguments per circuit. Known keys (`accountKey`,
/// `claimedValue`, `newBalance`, `insertValue`, `payload`,
/// `claimedFieldValue`) are validated whenever present, even on circuits that
/// do not consume them: a present-but-malformed value refuses with
/// `map-callargs-malformed` on every circuit, while unknown extra keys remain
/// ignored.
/// - `read_balance` (and any unenrolled circuit, which refuses downstream):
///   `accountKey` + `claimedValue`, no `newBalance` — exactly the legacy
///   shape; no `claimedFieldValue`.
/// - `insert_and_read`: `accountKey` + `newBalance` + `claimedValue` with the
///   write equal to the claim — exactly the legacy shape; no
///   `claimedFieldValue`.
/// - `update_balance`: `accountKey` + exactly one of `newBalance` (canonical,
///   matching the ABI compact name) or `insertValue` (accepted alias); no
///   `claimedValue` (there is no `popeq` output), no DATA `payload`, and no
///   `claimedFieldValue`.
/// - `update_registry`: `accountKey` + `payload` (the 32-byte disclosed DATA
///   value, ABI argument 0, passed under the `payload` key regardless of
///   declaration order); no `claimedValue`, no integer value slot, and no
///   `claimedFieldValue`.
/// - `read_registry`: `accountKey` + `claimedFieldValue` (64 hex chars
///   encoding a canonical `< p` 32-byte Field element); no `claimedValue`,
///   no `newBalance`/`insertValue`, no `payload`.
/// - `insert_and_read_registry`: `accountKey` + `payload` + `claimedFieldValue`
///   with `payload == claimedFieldValue` (hence canonical `< p`); no
///   `claimedValue`, no `newBalance`/`insertValue`.
fn check_call_arguments(arguments: &Value, circuit: &str) -> Result<CallArguments, AppError> {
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
    let optional_u64 = |key: &str| match obj.get(key) {
        None => Ok(None),
        Some(value) => parse_u64_field(value).map(Some).ok_or_else(malformed),
    };
    let claimed_value = optional_u64("claimedValue")?;
    let new_balance = optional_u64("newBalance")?;
    let insert_value = optional_u64("insertValue")?;
    // Both `payload` and `claimedFieldValue` validate on EVERY circuit when
    // present: exactly 64 hex chars encoding a canonical `< p` 32-byte Field
    // element. Non-canonical `>= p` values refuse here, before any per-circuit
    // slot check.
    let payload = match obj.get("payload") {
        None => None,
        Some(value) => {
            let bytes = parse_key_hex(value).ok_or_else(malformed)?;
            if !is_canonical_field(&bytes) {
                return Err(malformed());
            }
            Some(bytes)
        }
    };
    let claimed_field_value = match obj.get("claimedFieldValue") {
        None => None,
        Some(value) => {
            let bytes = parse_key_hex(value).ok_or_else(malformed)?;
            if !is_canonical_field(&bytes) {
                return Err(malformed());
            }
            Some(bytes)
        }
    };
    if circuit == MAP_CIRCUIT_INSERT_AND_READ {
        if claimed_field_value.is_some() {
            return Err(malformed());
        }
        match (new_balance, claimed_value) {
            (Some(written), Some(claim)) if written == claim => Ok(CallArguments {
                account_key,
                new_balance,
                payload: None,
                claimed_value,
                claimed_field_value: None,
            }),
            _ => Err(malformed()),
        }
    } else if circuit == MAP_CIRCUIT_UPDATE_BALANCE {
        if claimed_value.is_some() || payload.is_some() || claimed_field_value.is_some() {
            return Err(malformed());
        }
        let written = match (new_balance, insert_value) {
            (Some(value), None) => value,
            (None, Some(value)) => value,
            _ => return Err(malformed()),
        };
        Ok(CallArguments {
            account_key,
            new_balance: Some(written),
            payload: None,
            claimed_value: None,
            claimed_field_value: None,
        })
    } else if circuit == MAP_CIRCUIT_UPDATE_REGISTRY {
        if claimed_value.is_some()
            || new_balance.is_some()
            || insert_value.is_some()
            || claimed_field_value.is_some()
        {
            return Err(malformed());
        }
        let payload = payload.ok_or_else(malformed)?;
        Ok(CallArguments {
            account_key,
            new_balance: None,
            payload: Some(payload),
            claimed_value: None,
            claimed_field_value: None,
        })
    } else if circuit == MAP_CIRCUIT_READ {
        if claimed_field_value.is_some() {
            return Err(malformed());
        }
        match (claimed_value, new_balance) {
            (Some(_), None) => Ok(CallArguments {
                account_key,
                new_balance: None,
                payload: None,
                claimed_value,
                claimed_field_value: None,
            }),
            _ => Err(malformed()),
        }
    } else if circuit == MAP_CIRCUIT_READ_REGISTRY {
        if claimed_value.is_some()
            || new_balance.is_some()
            || insert_value.is_some()
            || payload.is_some()
        {
            return Err(malformed());
        }
        let claimed = claimed_field_value.ok_or_else(malformed)?;
        Ok(CallArguments {
            account_key,
            new_balance: None,
            payload: None,
            claimed_value: None,
            claimed_field_value: Some(claimed),
        })
    } else if circuit == MAP_CIRCUIT_INSERT_AND_READ_REGISTRY {
        if claimed_value.is_some() || new_balance.is_some() || insert_value.is_some() {
            return Err(malformed());
        }
        let payload = payload.ok_or_else(malformed)?;
        let claimed = claimed_field_value.ok_or_else(malformed)?;
        // The written payload must equal the read claim; both are the same
        // canonical Field element, so `payload` is canonical `< p` here.
        if payload != claimed {
            return Err(malformed());
        }
        Ok(CallArguments {
            account_key,
            new_balance: None,
            payload: Some(payload),
            claimed_value: None,
            claimed_field_value: Some(claimed),
        })
    } else {
        match (claimed_value, new_balance) {
            (Some(_), None) => Ok(CallArguments {
                account_key,
                new_balance: None,
                payload: None,
                claimed_value,
                claimed_field_value: None,
            }),
            _ => Err(malformed()),
        }
    }
}

/// Read and strictly validate a v2 map request. Enrollment, artifact digests,
/// and the typed check-body decode happen downstream in `map_adapter` and fail
/// closed for unenrolled triples.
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
    if document.profile != MAP_PROFILE_C1 && document.profile != MAP_PROFILE_C1_FIELD {
        return Err(map_error(
            "map-request-profile-unsupported",
            "the map request profile must be an enrolled C1 Bytes32 map profile",
        ));
    }
    if document.contract.is_empty() || document.circuit.is_empty() {
        return Err(map_error(
            "map-request-boundary-unsupported",
            "the map request names no contract and circuit pair",
        ));
    }
    check_op_vocabulary(&document.transcript_ops)?;
    check_op_details(&document.transcript_ops)?;
    let cell = check_cell_layout(&document.ledger_cell_layout, &document.profile)?;
    let ledger_layout = check_ledger_layout(&document.ledger_layout, cell)?;
    let initial_state =
        check_public_initial_state(&document.public_initial_state, &document.profile)?;
    let call = check_call_arguments(&document.call_arguments, &document.circuit)?;
    let check_body_path = resolve_check_body_path(path, &document.check_body_path)?;
    Ok(ValidatedMapRequest {
        profile: document.profile,
        contract: document.contract,
        circuit: document.circuit,
        transcript_ops: document.transcript_ops,
        cell,
        ledger_layout,
        initial_state,
        account_key: call.account_key,
        new_balance: call.new_balance,
        payload: call.payload,
        claimed_value: call.claimed_value,
        claimed_field_value: call.claimed_field_value,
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
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "", "width": 1 }] },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 }] },
                { "op": "popeq", "cached": false,
                  "result": { "bytes": "0a00000000000000", "width": 8 } },
            ],
            "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 8 },
            "ledgerLayout": [
                { "cell": 0, "compactName": "balances", "descriptor": "d2" }
            ],
            "publicInitialState": { "entries": [
                { "key": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                  "value": "10" }
            ] },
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
                { "op": "idx", "cached": false, "pushPath": true,
                  "path": [{ "bytes": "", "width": 1 }] },
                { "op": "push", "storage": false,
                  "value": { "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 } },
                { "op": "push", "storage": true,
                  "value": { "bytes": "0a00000000000000", "width": 8 } },
                { "op": "ins", "cached": false, "n": 1 },
                { "op": "ins", "cached": true, "n": 1 },
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "", "width": 1 }] },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 }] },
                { "op": "popeq", "cached": false,
                  "result": { "bytes": "0a00000000000000", "width": 8 } },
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
        assert_eq!(validated.initial_state.len(), 1);
        assert_eq!(
            validated.initial_state[0].value,
            InitialStateValue::Uint64(10)
        );
        assert_eq!(validated.ledger_layout.len(), 1);
        assert_eq!(validated.ledger_layout[0].compact_name, "balances");
        assert_eq!(validated.claimed_value, Some(10));
        assert!(validated.new_balance.is_none());
        assert!(validated.payload.is_none());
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
        assert_eq!(validated.claimed_value, Some(10));
        assert!(validated.payload.is_none());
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
    fn op_detail_gaps_refuse_at_request_validation() {
        let dir = temp_dir("op-details");
        // idx without a path.
        let no_path = write_request(
            &dir,
            "no-path.json",
            minimal_request(serde_json::json!({ "transcriptOps": [
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false, "pushPath": false },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 }] },
                { "op": "popeq", "cached": false,
                  "result": { "bytes": "0a00000000000000", "width": 8 } },
            ] })),
        );
        assert_eq!(
            read_validated_map_request(&no_path)
                .expect_err("idx without path must refuse")
                .code,
            "map-transcript-malformed"
        );
        // push without a value.
        let no_value = write_request(
            &dir,
            "no-value.json",
            insert_and_read_request(),
        );
        let mut document: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(&no_value).expect("fixture reads"))
                .expect("fixture parses");
        document["transcriptOps"][1] = serde_json::json!({ "op": "push", "storage": false });
        std::fs::write(&no_value, serde_json::to_string(&document).expect("fixture writes"))
            .expect("fixture rewrites");
        assert_eq!(
            read_validated_map_request(&no_value)
                .expect_err("push without value must refuse")
                .code,
            "map-transcript-malformed"
        );
        // popeq without a result.
        let no_result = write_request(
            &dir,
            "no-result.json",
            minimal_request(serde_json::json!({ "transcriptOps": [
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "", "width": 1 }] },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 }] },
                { "op": "popeq", "cached": false },
            ] })),
        );
        assert_eq!(
            read_validated_map_request(&no_result)
                .expect_err("popeq without result must refuse")
                .code,
            "map-transcript-malformed"
        );
        // Oversize element: 2 bytes do not fit width 1.
        let oversize = write_request(
            &dir,
            "oversize.json",
            minimal_request(serde_json::json!({ "transcriptOps": [
                { "op": "dup", "n": 0 },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "aabb", "width": 1 }] },
                { "op": "idx", "cached": false, "pushPath": false,
                  "path": [{ "bytes": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "width": 32 }] },
                { "op": "popeq", "cached": false,
                  "result": { "bytes": "0a00000000000000", "width": 8 } },
            ] })),
        );
        assert_eq!(
            read_validated_map_request(&oversize)
                .expect_err("oversize element must refuse")
                .code,
            "map-transcript-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn initial_state_bounds_refuse() {
        let dir = temp_dir("initial-state");
        let key = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        // Duplicate keys.
        let dupe = write_request(
            &dir,
            "dupe.json",
            minimal_request(serde_json::json!({ "publicInitialState": { "entries": [
                { "key": key, "value": "10" },
                { "key": key, "value": "11" },
            ] } })),
        );
        assert_eq!(
            read_validated_map_request(&dupe)
                .expect_err("duplicate keys must refuse")
                .code,
            "map-initial-state-malformed"
        );
        // Too many entries.
        let mut entries = Vec::new();
        for index in 0..=MAP_INITIAL_STATE_MAX_ENTRIES {
            entries.push(serde_json::json!({
                "key": format!("{:062x}{:02x}", 0, index),
                "value": "1",
            }));
        }
        let wide = write_request(
            &dir,
            "wide.json",
            minimal_request(serde_json::json!({ "publicInitialState": { "entries": entries } })),
        );
        assert_eq!(
            read_validated_map_request(&wide)
                .expect_err("over-wide state must refuse")
                .code,
            "map-initial-state-malformed"
        );
        // Missing entries key.
        let missing = write_request(
            &dir,
            "missing.json",
            minimal_request(serde_json::json!({ "publicInitialState": { "pairs": [] } })),
        );
        assert_eq!(
            read_validated_map_request(&missing)
                .expect_err("missing entries must refuse")
                .code,
            "map-initial-state-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    const REQUEST_AB_KEY: &str =
        "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";

    fn field_hex() -> String {
        "2a".repeat(32)
    }

    fn insert5_ops(value_hex: &str, value_width: u64) -> serde_json::Value {
        serde_json::json!([
            { "op": "idx", "cached": false, "pushPath": true,
              "path": [{ "bytes": "", "width": 1 }] },
            { "op": "push", "storage": false,
              "value": { "bytes": REQUEST_AB_KEY, "width": 32 } },
            { "op": "push", "storage": true,
              "value": { "bytes": value_hex, "width": value_width } },
            { "op": "ins", "cached": false, "n": 1 },
            { "op": "ins", "cached": true, "n": 1 },
        ])
    }

    fn update_balance_request(call_args: serde_json::Value) -> serde_json::Value {
        minimal_request(serde_json::json!({
            "contract": "MAP-INSERT-ABI",
            "circuit": MAP_CIRCUIT_UPDATE_BALANCE,
            "transcriptOps": insert5_ops("0a00000000000000", 8),
            "callArguments": call_args,
        }))
    }

    fn update_registry_request(call_args: serde_json::Value) -> serde_json::Value {
        let payload = field_hex();
        minimal_request(serde_json::json!({
            "profile": MAP_PROFILE_C1_FIELD,
            "contract": "MAP-DATA-INSERT",
            "circuit": MAP_CIRCUIT_UPDATE_REGISTRY,
            "transcriptOps": insert5_ops(&payload, 32),
            "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 32 },
            "ledgerLayout": [
                { "cell": 0, "compactName": "registry", "descriptor": "d2" }
            ],
            "publicInitialState": { "entries": [
                { "key": REQUEST_AB_KEY, "value": payload }
            ] },
            "callArguments": call_args,
        }))
    }

    #[test]
    fn update_balance_request_validates_standalone_insert() {
        let dir = temp_dir("update-balance");
        let path = write_request(
            &dir,
            "request.json",
            update_balance_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "newBalance": "10",
            })),
        );
        let validated = read_validated_map_request(&path).expect("update_balance validates");
        assert_eq!(validated.profile, MAP_PROFILE_C1);
        assert_eq!(validated.contract, "MAP-INSERT-ABI");
        assert_eq!(validated.circuit, MAP_CIRCUIT_UPDATE_BALANCE);
        assert_eq!(validated.transcript_ops.len(), 5);
        assert_eq!(validated.new_balance, Some(10));
        assert!(validated.payload.is_none());
        assert!(validated.claimed_value.is_none());
        assert_eq!(validated.ledger_layout[0].compact_name, "balances");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn update_balance_insert_value_alias_validates() {
        // `insertValue` is the accepted alias for the canonical `newBalance`.
        let dir = temp_dir("update-alias");
        let path = write_request(
            &dir,
            "request.json",
            update_balance_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "insertValue": "10",
            })),
        );
        let validated = read_validated_map_request(&path).expect("insertValue alias validates");
        assert_eq!(validated.new_balance, Some(10));
        assert!(validated.claimed_value.is_none());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn update_balance_rejects_claim_payload_and_dual_values() {
        let dir = temp_dir("update-reject");
        for (name, args) in [
            // A claimed value has no meaning without a `popeq` output.
            (
                "claim.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "newBalance": "10",
                    "claimedValue": "10",
                }),
            ),
            // A DATA payload has no meaning on the integer circuit.
            (
                "payload.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "newBalance": "10",
                    "payload": field_hex(),
                }),
            ),
            // Both value spellings at once is ambiguous.
            (
                "dual.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "newBalance": "10",
                    "insertValue": "10",
                }),
            ),
            // Neither value spelling present.
            (
                "missing.json",
                serde_json::json!({ "accountKey": REQUEST_AB_KEY }),
            ),
        ] {
            let path = write_request(&dir, name, update_balance_request(args));
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("bad update_balance args must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn update_registry_request_validates_standalone_data_insert() {
        let dir = temp_dir("update-registry");
        let payload = field_hex();
        let path = write_request(
            &dir,
            "request.json",
            update_registry_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "payload": payload,
            })),
        );
        let validated = read_validated_map_request(&path).expect("update_registry validates");
        assert_eq!(validated.profile, MAP_PROFILE_C1_FIELD);
        assert_eq!(validated.contract, "MAP-DATA-INSERT");
        assert_eq!(validated.circuit, MAP_CIRCUIT_UPDATE_REGISTRY);
        assert_eq!(validated.transcript_ops.len(), 5);
        assert!(validated.new_balance.is_none());
        assert!(validated.claimed_value.is_none());
        let stored = validated.payload.expect("payload must validate");
        assert_eq!(hex::encode(&stored[..]), payload);
        assert_eq!(validated.ledger_layout[0].compact_name, "registry");
        assert_eq!(validated.ledger_layout[0].descriptor, "d2");
        assert_eq!(
            validated.initial_state[0].value,
            InitialStateValue::Field32(stored)
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn update_registry_rejects_wrong_slots() {
        let dir = temp_dir("registry-reject");
        let payload = field_hex();
        for (name, args) in [
            // Integer slots have no meaning on the DATA circuit.
            (
                "new-balance.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": payload,
                    "newBalance": "10",
                }),
            ),
            (
                "claim.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": payload,
                    "claimedValue": "10",
                }),
            ),
            // Missing or short payload.
            (
                "missing.json",
                serde_json::json!({ "accountKey": REQUEST_AB_KEY }),
            ),
            (
                "short.json",
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": "ab",
                }),
            ),
        ] {
            let path = write_request(&dir, name, update_registry_request(args));
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("bad update_registry args must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn profile_gated_widths_and_values_refuse_cross_kind() {
        let dir = temp_dir("profile-widths");
        // A 32-byte cell width on the Uint64 profile is not the C1 shape.
        let wide = write_request(
            &dir,
            "wide.json",
            minimal_request(
                serde_json::json!({ "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 32 } }),
            ),
        );
        assert_eq!(
            read_validated_map_request(&wide)
                .expect_err("wide layout on uint profile must refuse")
                .code,
            "map-layout-malformed"
        );
        // A 64-hex-char value on the Uint64 profile is not a u64.
        let payload = field_hex();
        let hex_value = write_request(
            &dir,
            "hex-value.json",
            minimal_request(serde_json::json!({ "publicInitialState": { "entries": [
                { "key": REQUEST_AB_KEY, "value": payload }
            ] } })),
        );
        assert_eq!(
            read_validated_map_request(&hex_value)
                .expect_err("field value on uint profile must refuse")
                .code,
            "map-initial-state-malformed"
        );
        // An 8-byte cell width on the Field profile is not the C1 DATA shape.
        let narrow = write_request(
            &dir,
            "narrow.json",
            update_registry_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "payload": field_hex(),
            })),
        );
        let mut document: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(&narrow).expect("fixture reads"))
                .expect("fixture parses");
        document["ledgerCellLayout"] =
            serde_json::json!({ "cell": 0, "keyWidth": 32, "valueWidth": 8 });
        std::fs::write(&narrow, serde_json::to_string(&document).expect("fixture writes"))
            .expect("fixture rewrites");
        assert_eq!(
            read_validated_map_request(&narrow)
                .expect_err("narrow layout on field profile must refuse")
                .code,
            "map-layout-malformed"
        );
        // A decimal value on the Field profile is not a 32-byte Field.
        let mut decimal = update_registry_request(serde_json::json!({
            "accountKey": REQUEST_AB_KEY,
            "payload": field_hex(),
        }));
        decimal["publicInitialState"] =
            serde_json::json!({ "entries": [{ "key": REQUEST_AB_KEY, "value": "10" }] });
        let decimal_path = write_request(&dir, "decimal.json", decimal);
        assert_eq!(
            read_validated_map_request(&decimal_path)
                .expect_err("decimal value on field profile must refuse")
                .code,
            "map-initial-state-malformed"
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    const FIELD_TEN_HEX: &str =
        "0a00000000000000000000000000000000000000000000000000000000000000";
    /// `p - 1`: the largest canonical Field element (little-endian).
    const FIELD_P_MINUS_ONE_HEX: &str =
        "00000000fffffffffe5bfeff02a4bd5305d8a10908d83933487d9d2953a7ed73";
    /// `p` itself: non-canonical, must refuse.
    const FIELD_P_HEX: &str =
        "01000000fffffffffe5bfeff02a4bd5305d8a10908d83933487d9d2953a7ed73";

    fn field_read_ops(claim_hex: &str) -> serde_json::Value {
        serde_json::json!([
            { "op": "dup", "n": 0 },
            { "op": "idx", "cached": false, "pushPath": false,
              "path": [{ "bytes": "", "width": 1 }] },
            { "op": "idx", "cached": false, "pushPath": false,
              "path": [{ "bytes": REQUEST_AB_KEY, "width": 32 }] },
            { "op": "popeq", "cached": false,
              "result": { "bytes": claim_hex, "width": 32 } },
        ])
    }

    fn read_registry_request(call_args: serde_json::Value) -> serde_json::Value {
        minimal_request(serde_json::json!({
            "profile": MAP_PROFILE_C1_FIELD,
            "contract": "MAP-DATA-READ",
            "circuit": MAP_CIRCUIT_READ_REGISTRY,
            "transcriptOps": field_read_ops(FIELD_TEN_HEX),
            "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 32 },
            "ledgerLayout": [
                { "cell": 0, "compactName": "registry", "descriptor": "d2" }
            ],
            "publicInitialState": { "entries": [
                { "key": REQUEST_AB_KEY, "value": FIELD_TEN_HEX }
            ] },
            "callArguments": call_args,
        }))
    }

    fn insert_and_read_registry_request(
        payload_hex: &str,
        claim_hex: &str,
        call_args: serde_json::Value,
    ) -> serde_json::Value {
        let mut insert = insert5_ops(payload_hex, 32).as_array().cloned().unwrap_or_default();
        insert.extend(field_read_ops(claim_hex).as_array().cloned().unwrap_or_default());
        minimal_request(serde_json::json!({
            "profile": MAP_PROFILE_C1_FIELD,
            "contract": "MAP-DATA-READ",
            "circuit": MAP_CIRCUIT_INSERT_AND_READ_REGISTRY,
            "transcriptOps": serde_json::Value::Array(insert),
            "ledgerCellLayout": { "cell": 0, "keyWidth": 32, "valueWidth": 32 },
            "ledgerLayout": [
                { "cell": 0, "compactName": "registry", "descriptor": "d2" }
            ],
            "publicInitialState": { "entries": [] },
            "callArguments": call_args,
        }))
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

    #[test]
    fn documented_modulus_matches_upstream_canonical_bound() {
        // The pinned LE modulus decodes to nothing (`>= p` refuses); one
        // less is the largest canonical Field element and matches the
        // `p - 1` test vector exactly.
        assert!(!is_canonical_field(&BLS12_381_FR_MODULUS_LE));
        let mut max = BLS12_381_FR_MODULUS_LE;
        max[0] = 0x00;
        assert!(is_canonical_field(&max));
        assert_eq!(hex::encode(max), FIELD_P_MINUS_ONE_HEX);
    }

    #[test]
    fn read_registry_request_validates_field_claim() {
        let dir = temp_dir("read-registry");
        let path = write_request(
            &dir,
            "request.json",
            read_registry_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "claimedFieldValue": FIELD_TEN_HEX,
            })),
        );
        let validated = read_validated_map_request(&path).expect("read_registry validates");
        assert_eq!(validated.profile, MAP_PROFILE_C1_FIELD);
        assert_eq!(validated.contract, "MAP-DATA-READ");
        assert_eq!(validated.circuit, MAP_CIRCUIT_READ_REGISTRY);
        assert_eq!(validated.transcript_ops.len(), 4);
        assert!(validated.new_balance.is_none());
        assert!(validated.payload.is_none());
        assert!(validated.claimed_value.is_none());
        let claimed = validated.claimed_field_value.expect("field claim must validate");
        assert_eq!(hex::encode(&claimed[..]), FIELD_TEN_HEX);
        assert_eq!(validated.ledger_layout[0].compact_name, "registry");
        assert_eq!(
            validated.initial_state[0].value,
            InitialStateValue::Field32(claimed)
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn insert_and_read_registry_request_validates_equal_field_values() {
        let dir = temp_dir("insert-read-registry");
        let path = write_request(
            &dir,
            "request.json",
            insert_and_read_registry_request(
                FIELD_TEN_HEX,
                FIELD_TEN_HEX,
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": FIELD_TEN_HEX,
                    "claimedFieldValue": FIELD_TEN_HEX,
                }),
            ),
        );
        let validated =
            read_validated_map_request(&path).expect("insert_and_read_registry validates");
        assert_eq!(validated.circuit, MAP_CIRCUIT_INSERT_AND_READ_REGISTRY);
        assert_eq!(validated.transcript_ops.len(), 9);
        assert!(validated.new_balance.is_none());
        assert!(validated.claimed_value.is_none());
        let stored = validated.payload.expect("payload must validate");
        let claimed = validated
            .claimed_field_value
            .expect("field claim must validate");
        assert_eq!(stored, claimed);
        assert_eq!(hex::encode(&stored[..]), FIELD_TEN_HEX);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn field_claim_boundary_p_minus_one_accepts_p_refuses() {
        // `p - 1` is canonical; `p` itself and anything larger are not.
        // `ab*32` (non-canonical top byte `0xab >= 0x74`) refuses too.
        let dir = temp_dir("field-canonical");
        let ff = "ff".repeat(32);
        let ab = "ab".repeat(32);
        for (name, hex, ok) in [
            ("p-minus-one.json", FIELD_P_MINUS_ONE_HEX, true),
            ("ten.json", FIELD_TEN_HEX, true),
            ("p.json", FIELD_P_HEX, false),
            ("ff.json", ff.as_str(), false),
            ("ab.json", ab.as_str(), false),
        ] {
            let path = write_request(
                &dir,
                name,
                read_registry_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "claimedFieldValue": hex,
                })),
            );
            if ok {
                let validated = read_validated_map_request(&path)
                    .unwrap_or_else(|_| panic!("{hex} must validate"));
                assert_eq!(
                    hex::encode(&validated.claimed_field_value.expect("claim set")[..]),
                    hex
                );
            } else {
                assert_eq!(
                    read_validated_map_request(&path)
                        .expect_err("non-canonical claim must refuse")
                        .code,
                    "map-callargs-malformed"
                );
            }
        }
        // Short and non-hex claims refuse as well, on the read circuit.
        let non_hex = "zz".repeat(32);
        for (name, hex) in [("short.json", "ab"), ("nonhex.json", non_hex.as_str())] {
            let path = write_request(
                &dir,
                name,
                read_registry_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "claimedFieldValue": hex,
                })),
            );
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("malformed claim must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn non_canonical_field_claim_refuses_on_any_circuit() {
        // A `>= p` `claimedFieldValue` refuses even on circuits that never
        // consume it: validation runs before the per-circuit slot check.
        let dir = temp_dir("field-any-circuit");
        let non_canonical = "ab".repeat(32);
        let canonical = field_hex();
        for (name, document) in [
            (
                "read.json",
                minimal_request(serde_json::json!({ "callArguments": {
                    "accountKey": REQUEST_AB_KEY,
                    "claimedValue": "10",
                    "claimedFieldValue": non_canonical,
                } })),
            ),
            (
                "insert-read.json",
                insert_and_read_request(),
            ),
            (
                "update-balance.json",
                update_balance_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "newBalance": "10",
                })),
            ),
            (
                "update-registry.json",
                update_registry_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": canonical,
                })),
            ),
        ] {
            let mut document = document;
            if name != "read.json" {
                document["callArguments"]["claimedFieldValue"] =
                    serde_json::Value::String(non_canonical.clone());
            }
            let path = write_request(&dir, name, document);
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("non-canonical field claim must refuse anywhere")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn non_canonical_field_payload_and_initial_state_refuse() {
        let dir = temp_dir("field-payload-canonical");
        let ff = "ff".repeat(32);
        let ab = "ab".repeat(32);
        for (tag, bad) in [("p", FIELD_P_HEX), ("ff", ff.as_str()), ("ab", ab.as_str())] {
            let mut bad_payload_req = update_registry_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "payload": bad,
            }));
            bad_payload_req["transcriptOps"] = insert5_ops(bad, 32);
            let p1 = write_request(&dir, &format!("payload-{tag}.json"), bad_payload_req);
            assert_eq!(
                read_validated_map_request(&p1)
                    .expect_err("non-canonical payload must refuse")
                    .code,
                "map-callargs-malformed"
            );

            let mut bad_init_req = update_registry_request(serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "payload": FIELD_P_MINUS_ONE_HEX,
            }));
            bad_init_req["transcriptOps"] = insert5_ops(FIELD_P_MINUS_ONE_HEX, 32);
            bad_init_req["publicInitialState"] = serde_json::json!({
                "entries": [{ "key": REQUEST_AB_KEY, "value": bad }]
            });
            let p2 = write_request(&dir, &format!("init-{tag}.json"), bad_init_req);
            assert_eq!(
                read_validated_map_request(&p2)
                    .expect_err("non-canonical initial Field32 state must refuse")
                    .code,
                "map-initial-state-malformed"
            );
        }

        let mut max_ok = update_registry_request(serde_json::json!({
            "accountKey": REQUEST_AB_KEY,
            "payload": FIELD_P_MINUS_ONE_HEX,
        }));
        max_ok["transcriptOps"] = insert5_ops(FIELD_P_MINUS_ONE_HEX, 32);
        max_ok["publicInitialState"] = serde_json::json!({
            "entries": [{ "key": REQUEST_AB_KEY, "value": FIELD_P_MINUS_ONE_HEX }]
        });
        let p_ok = write_request(&dir, "p-minus-one-ok.json", max_ok);
        let validated =
            read_validated_map_request(&p_ok).expect("p - 1 payload and initial state validate");
        assert_eq!(
            hex::encode(validated.payload.expect("payload set")),
            FIELD_P_MINUS_ONE_HEX
        );
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn canonical_field_claim_still_refuses_on_foreign_circuits() {
        // A well-formed canonical claim on a circuit that does not consume
        // it refuses with the same code (wrong slot, not malformed bytes).
        let dir = temp_dir("field-foreign");
        let cases: Vec<(&str, serde_json::Value)> = vec![
            (
                "read-balance.json",
                minimal_request(serde_json::json!({ "callArguments": {
                    "accountKey": REQUEST_AB_KEY,
                    "claimedValue": "10",
                    "claimedFieldValue": FIELD_TEN_HEX,
                } })),
            ),
            (
                "insert-and-read.json",
                minimal_request(serde_json::json!({
                    "circuit": MAP_CIRCUIT_INSERT_AND_READ,
                    "callArguments": {
                        "accountKey": REQUEST_AB_KEY,
                        "newBalance": "10",
                        "claimedValue": "10",
                        "claimedFieldValue": FIELD_TEN_HEX,
                    },
                })),
            ),
            (
                "update-balance.json",
                update_balance_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "newBalance": "10",
                    "claimedFieldValue": FIELD_TEN_HEX,
                })),
            ),
            (
                "update-registry.json",
                update_registry_request(serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": field_hex(),
                    "claimedFieldValue": FIELD_TEN_HEX,
                })),
            ),
        ];
        for (name, document) in cases {
            let path = write_request(&dir, name, document);
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("foreign field claim must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_registry_rejects_wrong_slots() {
        let dir = temp_dir("read-registry-reject");
        let base = || {
            serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "claimedFieldValue": FIELD_TEN_HEX,
            })
        };
        let mut cases: Vec<(&str, serde_json::Value)> = Vec::new();
        // Missing claim.
        cases.push(("missing.json", serde_json::json!({ "accountKey": REQUEST_AB_KEY })));
        // Integer claim slot.
        let mut claim = base();
        claim["claimedValue"] = serde_json::json!("10");
        cases.push(("claim.json", claim));
        // Integer value slots.
        let mut balance = base();
        balance["newBalance"] = serde_json::json!("10");
        cases.push(("balance.json", balance));
        let mut insert = base();
        insert["insertValue"] = serde_json::json!("10");
        cases.push(("insert.json", insert));
        // DATA payload slot.
        let mut payload = base();
        payload["payload"] = serde_json::json!(FIELD_TEN_HEX);
        cases.push(("payload.json", payload));
        for (name, args) in cases {
            let path = write_request(&dir, name, read_registry_request(args));
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("bad read_registry args must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn insert_and_read_registry_rejects_mismatch_and_wrong_slots() {
        let dir = temp_dir("insert-read-registry-reject");
        // Payload/claim mismatch.
        let mismatch = write_request(
            &dir,
            "mismatch.json",
            insert_and_read_registry_request(
                FIELD_TEN_HEX,
                FIELD_P_MINUS_ONE_HEX,
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": FIELD_TEN_HEX,
                    "claimedFieldValue": FIELD_P_MINUS_ONE_HEX,
                }),
            ),
        );
        assert_eq!(
            read_validated_map_request(&mismatch)
                .expect_err("mismatched field claim must refuse")
                .code,
            "map-callargs-malformed"
        );
        // Missing payload.
        let missing = write_request(
            &dir,
            "missing.json",
            insert_and_read_registry_request(
                FIELD_TEN_HEX,
                FIELD_TEN_HEX,
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "claimedFieldValue": FIELD_TEN_HEX,
                }),
            ),
        );
        assert_eq!(
            read_validated_map_request(&missing)
                .expect_err("missing payload must refuse")
                .code,
            "map-callargs-malformed"
        );
        // Missing claim.
        let no_claim = write_request(
            &dir,
            "no-claim.json",
            insert_and_read_registry_request(
                FIELD_TEN_HEX,
                FIELD_TEN_HEX,
                serde_json::json!({
                    "accountKey": REQUEST_AB_KEY,
                    "payload": FIELD_TEN_HEX,
                }),
            ),
        );
        assert_eq!(
            read_validated_map_request(&no_claim)
                .expect_err("missing field claim must refuse")
                .code,
            "map-callargs-malformed"
        );
        // Integer slots have no meaning on the DATA insert+read circuit.
        for (name, key) in [
            ("claimed.json", "claimedValue"),
            ("balance.json", "newBalance"),
            ("insert.json", "insertValue"),
        ] {
            let mut args = serde_json::json!({
                "accountKey": REQUEST_AB_KEY,
                "payload": FIELD_TEN_HEX,
                "claimedFieldValue": FIELD_TEN_HEX,
            });
            args[key] = serde_json::json!("10");
            let path = write_request(
                &dir,
                name,
                insert_and_read_registry_request(FIELD_TEN_HEX, FIELD_TEN_HEX, args),
            );
            assert_eq!(
                read_validated_map_request(&path)
                    .expect_err("integer slot must refuse")
                    .code,
                "map-callargs-malformed"
            );
        }
        let _ = std::fs::remove_dir_all(&dir);
    }
}
