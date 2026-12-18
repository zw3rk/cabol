//! Generic live ZK proving for the Midnight shootout workloads.
//!
//! The frozen certified `PURE-HASH-COMMITMENT/commit` boundary in `lib.rs`
//! and the six enrolled map circuits in `map_adapter.rs` are untouched. This
//! module adds a compositional path: `prove-and-verify` dispatched here when
//! the replay does not select the certified commit pair.
//!
//! Authenticity chain (no stub proofs):
//! 1. The bundle compiled in-run by one of the five OCaml frontends supplies
//!    the exec-IR (`contract.midnight-exec.json`), the ABI, and per-circuit
//!    `zkir/<circuit>.bzkir` + `keys/<circuit>.prover|verifier` artifacts.
//!    The requested circuit must exist in both ABI and exec-IR.
//! 2. A generic exec-IR interpreter evaluates the circuit body over the
//!    replay's entry arguments, ledger snapshots, and witness returns.
//!    `fail` steps, checked-Uint underflow/overflow, and negative Uint
//!    inputs are sound refusals (`shootout-semantic-reject`): no proof is
//!    attempted, mirroring the circuit's own guards.
//! 3. Transcript fields are derived in consumption order: direct inputs
//!    from ABI public inputs, public-transcript outputs from every
//!    exec `query-read`/`query-map-read` (field-encoded by wire type),
//!    private transcript from every `witness` step.
//! 4. A local ZKIR simulator (field arithmetic mirroring upstream
//!    `preprocess`) computes declared public inputs, `Output` values, and
//!    enforces every `Assert`/`ConstrainBits`/`LessThan`; failure is a
//!    refusal (`shootout-zkir-check-failed`).
//! 5. The genuine upstream prover runs over the bundle's own bzkir/prover
//!    key via `midnight_zkir::LocalProvingProvider` (which dispatches
//!    V0/V1 circuits through the pinned old pipeline and V2 through the
//!    current one), followed by explicit client-side verification with
//!    the bundle verifier key (old pipeline for V0/V1, current for V2,
//!    exactly as the pinned ledger verifies `ProofVersioned::V2`/`V3`).
//!    `verified:true` is emitted only after that verification passes, with
//!    measured `proveMs`/`verifyMs` and the serialized proof byte length.

use base_crypto::data_provider::{FetchMode, MidnightDataProvider, OutputMode};
use base_crypto::hash::persistent_hash;
use base_crypto::repr::BinaryHashRepr;
use midnight_zkir::{Instruction as ZkI, IrSource};
use rand::SeedableRng;
use rand::rngs::StdRng;
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::borrow::Cow;
use std::collections::BTreeMap;
use std::fs;
use std::io::{self, Cursor, Write};
use std::path::{Path, PathBuf};
use std::time::Instant;
use transient_crypto::curve::Fr;
use transient_crypto::fab::{AlignmentExt, ValueReprAlignedValue};
use transient_crypto::hash::{transient_commit, transient_hash};
use transient_crypto::proofs::{
    KeyLocation, PARAMS_VERIFIER, ProofPreimage, ProvingKeyMaterial, Resolver,
};
use transient_crypto::repr::FieldRepr;

use crate::{AppError, ProveAndVerifyArgs};

type AppResult<T> = Result<T, AppError>;

fn err(code: &'static str, message: &'static str) -> AppError {
    AppError { code, message }
}

fn semantic_reject() -> AppError {
    err(
        "shootout-semantic-reject",
        "the circuit semantics refuse this replay (guard, bounds, or Uint boundary)",
    )
}

fn boundary(code: &'static str, message: &'static str) -> AppError {
    err(code, message)
}

fn read_file_bounded(path: &Path, cap: u64, code: &'static str) -> AppResult<Vec<u8>> {
    let bytes = fs::read(path).map_err(|_| {
        boundary(code, "a required shootout artifact could not be read")
    })?;
    if bytes.len() as u64 > cap {
        return Err(boundary(code, "a shootout artifact exceeds its size bound"));
    }
    Ok(bytes)
}

fn sha256_hex(bytes: &[u8]) -> String {
    let mut hasher = Sha256::new();
    hasher.update(bytes);
    hex::encode(hasher.finalize())
}

// ---------------------------------------------------------------------------
// Replay document (generic shootout shape)
// ---------------------------------------------------------------------------

#[derive(Debug, Clone)]
pub struct ShootoutReplay {
    pub contract: String,
    pub circuit: String,
    pub entry_arguments: Vec<Value>,
    pub ledger_snapshots: Vec<Value>,
    pub witness_returns: Vec<Value>,
}

pub fn read_shootout_replay(path: &Path) -> AppResult<ShootoutReplay> {
    let bytes = read_file_bounded(path, 1024 * 1024, "shootout-replay-read-failed")?;
    let doc: Value = serde_json::from_slice(&bytes).map_err(|_| {
        boundary(
            "shootout-replay-parse-failed",
            "the replay input is not valid JSON",
        )
    })?;
    let bad = || {
        boundary(
            "shootout-replay-malformed",
            "the replay input is not a shootout MIDNIGHT-ZKIR-V1 document",
        )
    };
    if doc.get("format").and_then(Value::as_str) != Some("cabol-midnight-replay-input")
        || doc.get("version").and_then(Value::as_u64) != Some(1)
        || doc.get("target").and_then(Value::as_str) != Some("MIDNIGHT-ZKIR-V1")
        || doc.get("backendMode").and_then(Value::as_str) != Some("official-direct-zkir")
    {
        return Err(bad());
    }
    let contract = doc
        .get("contract")
        .and_then(Value::as_str)
        .ok_or_else(bad)?
        .to_string();
    let circuit = doc
        .get("circuit")
        .and_then(Value::as_str)
        .ok_or_else(bad)?
        .to_string();
    let arr = |key: &str| -> AppResult<Vec<Value>> {
        doc.get(key)
            .and_then(Value::as_array)
            .cloned()
            .ok_or_else(bad)
    };
    Ok(ShootoutReplay {
        contract,
        circuit,
        entry_arguments: arr("entryArguments")?,
        ledger_snapshots: arr("ledgerSnapshots")?,
        witness_returns: arr("witnessReturns")?,
    })
}

// ---------------------------------------------------------------------------
// Typed values and field encoding
// ---------------------------------------------------------------------------

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ExecValue {
    Uint(u64),
    Bool(bool),
    Bytes(Vec<u8>),
    Vector(Vec<u64>),
    Map(BTreeMap<Vec<u8>, u64>),
}

/// Encode bytes as ZKIR input fields: the exact inverse of upstream
/// `bytes_from_field_repr` for a `bytes(N)` alignment atom — the first field
/// carries the trailing `N mod 31` bytes (31 when divisible), each following
/// field carries the preceding 31 bytes little-endian. Unit-tested by
/// round-trip through the pinned decoder below.
pub fn encode_bytes_to_fields(bytes: &[u8]) -> AppResult<Vec<Fr>> {
    if bytes.is_empty() {
        return Err(boundary(
            "shootout-encoding-unsupported",
            "an empty byte value has no field encoding",
        ));
    }
    let mut fields = Vec::new();
    let mut end = bytes.len();
    loop {
        let take = if end > 31 {
            if end == bytes.len() {
                let rem = end % 31;
                if rem == 0 { 31 } else { rem }
            } else {
                31
            }
        } else {
            end
        };
        let start = end - take;
        let chunk = &bytes[start..end];
        let mut padded = vec![0u8; 32];
        padded[..chunk.len()].copy_from_slice(chunk);
        let field = Fr::from_le_bytes(&padded).ok_or_else(|| {
            boundary(
                "shootout-encoding-unsupported",
                "a byte chunk does not encode as a field element",
            )
        })?;
        fields.push(field);
        if start == 0 {
            break;
        }
        end = start;
    }
    Ok(fields)
}

/// Normalize a byte value to exact width `n`: right-pad with zero bytes when
/// shorter (exec `pad-bytes` semantics), refuse when longer.
pub fn normalize_bytes(bytes: &[u8], n: usize) -> AppResult<Vec<u8>> {
    if bytes.len() > n {
        return Err(semantic_reject());
    }
    let mut out = bytes.to_vec();
    out.resize(n, 0);
    Ok(out)
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WireKind {
    Uint,
    Bool,
    Bytes(usize),
    Vector(usize),
    Map,
}

pub fn wire_kind_of(type_str: &str) -> AppResult<WireKind> {
    let unsupported = || {
        boundary(
            "shootout-boundary-unsupported",
            "a wire type outside the shootout vocabulary was encountered",
        )
    };
    if type_str == "Uint<64>" || type_str == "Uint64" {
        Ok(WireKind::Uint)
    } else if type_str == "Boolean" || type_str == "Bool" {
        Ok(WireKind::Bool)
    } else if let Some(inner) = type_str
        .strip_prefix("Bytes<")
        .and_then(|s| s.strip_suffix('>'))
    {
        let n: usize = inner.parse().map_err(|_| unsupported())?;
        Ok(WireKind::Bytes(n))
    } else if type_str == "Vector<Uint<64>>" {
        // Length lives in the exec descriptor table, resolved by run_exec.
        Ok(WireKind::Vector(0))
    } else if let Some(inner) = type_str
        .strip_prefix("Vector<Uint<64>, ")
        .and_then(|s| s.strip_suffix('>'))
    {
        let n: usize = inner.parse().map_err(|_| unsupported())?;
        Ok(WireKind::Vector(n))
    } else if type_str.starts_with("Map<") {
        Ok(WireKind::Map)
    } else {
        Err(unsupported())
    }
}

/// Encode one typed value as ZKIR transcript/input fields.
pub fn encode_value_fields(value: &ExecValue, kind: WireKind) -> AppResult<Vec<Fr>> {
    match (value, kind) {
        (ExecValue::Uint(n), WireKind::Uint) => Ok(vec![Fr::from(*n)]),
        (ExecValue::Bool(b), WireKind::Bool) => Ok(vec![Fr::from(if *b { 1 } else { 0 })]),
        (ExecValue::Bytes(bytes), WireKind::Bytes(n)) => {
            encode_bytes_to_fields(&normalize_bytes(bytes, n)?)
        }
        (ExecValue::Vector(items), WireKind::Vector(n)) => {
            if items.len() != n {
                return Err(semantic_reject());
            }
            Ok(items.iter().map(|v| Fr::from(*v)).collect())
        }
        _ => Err(boundary(
            "shootout-boundary-unsupported",
            "a value does not match its wire type",
        )),
    }
}

fn parse_i128(text: &str) -> AppResult<i128> {
    text.trim().parse::<i128>().map_err(|_| semantic_reject())
}

fn value_as_u64(value: &Value) -> AppResult<u64> {
    // Canonical replay integer: {"integer": "<decimal>"} (may be negative).
    let raw = value
        .get("integer")
        .ok_or_else(semantic_reject)?;
    let text = match raw {
        Value::String(s) => s.clone(),
        Value::Number(n) => n.to_string(),
        _ => return Err(semantic_reject()),
    };
    let parsed = parse_i128(&text)?;
    if parsed < 0 || parsed > u64::MAX as i128 {
        return Err(semantic_reject());
    }
    Ok(parsed as u64)
}

fn value_as_bytes(value: &Value) -> AppResult<Vec<u8>> {
    let hex_text = value
        .get("bytesHex")
        .and_then(Value::as_str)
        .ok_or_else(semantic_reject)?;
    hex::decode(hex_text.trim()).map_err(|_| semantic_reject())
}

/// Convert one canonical replay JSON value to a typed exec value for `kind`.
/// Negative or out-of-range Uint values are semantic refusals.
pub fn replay_value_to_exec(value: &Value, kind: WireKind) -> AppResult<ExecValue> {
    match kind {
        WireKind::Uint => Ok(ExecValue::Uint(value_as_u64(value)?)),
        WireKind::Bool => {
            if let Some(b) = value.get("boolean").and_then(Value::as_bool) {
                Ok(ExecValue::Bool(b))
            } else {
                let n = value_as_u64(value)?;
                match n {
                    0 => Ok(ExecValue::Bool(false)),
                    1 => Ok(ExecValue::Bool(true)),
                    _ => Err(semantic_reject()),
                }
            }
        }
        WireKind::Bytes(n) => Ok(ExecValue::Bytes(normalize_bytes(
            &value_as_bytes(value)?,
            n,
        )?)),
        WireKind::Vector(n) => {
            let items = value
                .get("vectorInteger")
                .and_then(Value::as_array)
                .ok_or_else(semantic_reject)?;
            let mut out = Vec::with_capacity(items.len());
            for item in items {
                out.push(value_as_u64(
                    &serde_json::json!({"integer": item}),
                )?);
            }
            if out.len() != n {
                return Err(semantic_reject());
            }
            Ok(ExecValue::Vector(out))
        }
        WireKind::Map => {
            let entries = value
                .get("mapEntries")
                .and_then(Value::as_array)
                .ok_or_else(semantic_reject)?;
            let mut map = BTreeMap::new();
            for entry in entries {
                let key_hex = entry
                    .get("keyHex")
                    .and_then(Value::as_str)
                    .ok_or_else(semantic_reject)?;
                let key = hex::decode(key_hex.trim()).map_err(|_| semantic_reject())?;
                let inner = entry.get("value").ok_or_else(semantic_reject)?;
                let amount = value_as_u64(inner)?;
                if map.insert(key, amount).is_some() {
                    return Err(semantic_reject());
                }
            }
            Ok(ExecValue::Map(map))
        }
    }
}

// ---------------------------------------------------------------------------
// Generic exec-IR interpreter
// ---------------------------------------------------------------------------

#[derive(Debug)]
pub struct ExecOutcome {
    pub inputs_fields: Vec<Fr>,
    pub public_transcript_outputs: Vec<Fr>,
    pub private_transcript: Vec<Fr>,
    pub return_value: Option<ExecValue>,
}

#[allow(dead_code)]
struct CellState {
    index: u64,
    compact_name: String,
    descriptor: String,
    kind: WireKind,
    value: ExecValue,
}

fn json_str<'a>(value: &'a Value, key: &str) -> AppResult<&'a str> {
    value
        .get(key)
        .and_then(Value::as_str)
        .ok_or_else(|| boundary("shootout-exec-malformed", "an exec field is missing"))
}

fn constant_to_exec(wire: &Value) -> AppResult<Option<ExecValue>> {
    let constant = match wire.get("constant") {
        Some(c) if !c.is_null() => c,
        _ => return Ok(None),
    };
    let kind = json_str(constant, "kind")?;
    Ok(Some(match kind {
        "uint" => {
            let text = json_str(constant, "value")?;
            let parsed = parse_i128(text)?;
            if parsed < 0 || parsed > u64::MAX as i128 {
                return Err(semantic_reject());
            }
            ExecValue::Uint(parsed as u64)
        }
        "boolean" => ExecValue::Bool(
            constant
                .get("value")
                .and_then(Value::as_bool)
                .ok_or_else(|| boundary("shootout-exec-malformed", "bad boolean constant"))?,
        ),
        "bytes" => {
            let hex_text = json_str(constant, "hex")?;
            ExecValue::Bytes(hex::decode(hex_text.trim()).map_err(|_| {
                boundary("shootout-exec-malformed", "bad bytes constant")
            })?)
        }
        "map-initial" => ExecValue::Map(BTreeMap::new()),
        other => {
            let _ = other;
            return Err(boundary(
                "shootout-boundary-unsupported",
                "an exec constant kind is outside the shootout vocabulary",
            ));
        }
    }))
}

fn initial_to_exec(cell: &Value, kind: WireKind) -> AppResult<ExecValue> {
    let initial = cell.get("initial").cloned().unwrap_or(Value::Null);
    match kind {
        WireKind::Map => Ok(ExecValue::Map(BTreeMap::new())),
        WireKind::Bool => {
            if let Some(b) = initial.get("value").and_then(Value::as_bool) {
                Ok(ExecValue::Bool(b))
            } else {
                Ok(ExecValue::Bool(false))
            }
        }
        WireKind::Bytes(n) => {
            if let Some(hex_text) = initial.get("hex").and_then(Value::as_str) {
                let bytes = hex::decode(hex_text.trim()).map_err(|_| semantic_reject())?;
                Ok(ExecValue::Bytes(normalize_bytes(&bytes, n)?))
            } else {
                Ok(ExecValue::Bytes(vec![0u8; n]))
            }
        }
        WireKind::Uint | WireKind::Vector(_) => {
            if let Some(text) = initial.get("value").and_then(Value::as_str) {
                let parsed = parse_i128(text)?;
                if parsed < 0 || parsed > u64::MAX as i128 {
                    return Err(semantic_reject());
                }
                Ok(ExecValue::Uint(parsed as u64))
            } else {
                Ok(ExecValue::Uint(0))
            }
        }
    }
}

struct Interpreter {
    wires: BTreeMap<String, ExecValue>,
    wire_kinds: BTreeMap<String, WireKind>,
    cells: Vec<CellState>,
    witness: BTreeMap<String, ExecValue>,
    public_outputs: Vec<Fr>,
    private_transcript: Vec<Fr>,
    returned: Option<ExecValue>,
}

impl Interpreter {
    fn wire_value(&self, wire: &str) -> AppResult<ExecValue> {
        self.wires
            .get(wire)
            .cloned()
            .ok_or_else(|| semantic_reject())
    }

    fn cell_mut(&mut self, index: u64) -> AppResult<&mut CellState> {
        self.cells
            .iter_mut()
            .find(|c| c.index == index)
            .ok_or_else(|| boundary("shootout-exec-malformed", "unknown ledger cell"))
    }

    fn eval_operand(&self, operand: &Value) -> AppResult<ExecValue> {
        // Operands are either bare {"wire": id} references or full exprs.
        if operand.get("kind").is_none() {
            if let Some(wire) = operand.get("wire").and_then(Value::as_str) {
                return self.wire_value(wire);
            }
        }
        self.eval_expr(operand)
    }

    fn eval_expr(&self, expr: &Value) -> AppResult<ExecValue> {
        let kind = json_str(expr, "kind")?;
        match kind {
            "reference" => self.wire_value(json_str(expr, "wire")?),
            "uint-literal" => {
                let text = json_str(expr, "value")?;
                let parsed = parse_i128(text)?;
                if parsed < 0 || parsed > u64::MAX as i128 {
                    return Err(semantic_reject());
                }
                Ok(ExecValue::Uint(parsed as u64))
            }
            "boolean-literal" => Ok(ExecValue::Bool(
                expr.get("value")
                    .and_then(Value::as_bool)
                    .ok_or_else(|| boundary("shootout-exec-malformed", "bad boolean literal"))?,
            )),
            "bytes-literal" => {
                let hex_text = json_str(expr, "hex")?;
                Ok(ExecValue::Bytes(
                    hex::decode(hex_text.trim()).map_err(|_| semantic_reject())?,
                ))
            }
            "binary-op" => self.eval_binary(expr),
            "unary-op" => {
                let op = json_str(expr, "operator")?;
                let operand = expr.get("operand").ok_or_else(|| {
                    boundary("shootout-exec-malformed", "unary operand missing")
                })?;
                let value = self.eval_operand(operand)?;
                match (op, value) {
                    ("!", ExecValue::Bool(b)) => Ok(ExecValue::Bool(!b)),
                    ("-", ExecValue::Uint(0)) => Ok(ExecValue::Uint(0)),
                    _ => Err(boundary(
                        "shootout-boundary-unsupported",
                        "a unary operator is outside the shootout vocabulary",
                    )),
                }
            }
            "index-access" => {
                let receiver = expr.get("receiver").ok_or_else(|| {
                    boundary("shootout-exec-malformed", "index receiver missing")
                })?;
                let receiver_wire = receiver.get("wire").and_then(Value::as_str).ok_or_else(
                    || boundary("shootout-exec-malformed", "index receiver wire missing"),
                )?;
                let index_expr = expr.get("index").ok_or_else(|| {
                    boundary("shootout-exec-malformed", "index expression missing")
                })?;
                let index_wire = index_expr
                    .get("wire")
                    .and_then(Value::as_str)
                    .ok_or_else(|| boundary("shootout-exec-malformed", "index wire missing"))?;
                let index_value = self.wire_value(index_wire)?;
                let items = match self.wire_value(receiver_wire)? {
                    ExecValue::Vector(items) => items,
                    _ => return Err(semantic_reject()),
                };
                let index = match index_value {
                    ExecValue::Uint(n) => n as usize,
                    _ => return Err(semantic_reject()),
                };
                items
                    .get(index)
                    .map(|v| ExecValue::Uint(*v))
                    .ok_or_else(semantic_reject)
            }
            "pad-bytes" => {
                let width = expr
                    .get("width")
                    .and_then(Value::as_u64)
                    .ok_or_else(|| boundary("shootout-exec-malformed", "pad width missing"))?
                    as usize;
                let inner = expr.get("value").ok_or_else(|| {
                    boundary("shootout-exec-malformed", "pad value missing")
                })?;
                match self.eval_operand(inner)? {
                    ExecValue::Bytes(bytes) => {
                        Ok(ExecValue::Bytes(normalize_bytes(&bytes, width)?))
                    }
                    _ => Err(semantic_reject()),
                }
            }
            "persistent-hash" => {
                let inputs = expr
                    .get("inputs")
                    .and_then(Value::as_array)
                    .ok_or_else(|| boundary("shootout-exec-malformed", "hash inputs missing"))?;
                let mut material = Vec::new();
                for input in inputs {
                    let wire = input.get("wire").and_then(Value::as_str).ok_or_else(|| {
                        boundary("shootout-exec-malformed", "hash input wire missing")
                    })?;
                    match self.wire_value(wire)? {
                        ExecValue::Bytes(bytes) => material.extend_from_slice(&bytes),
                        _ => return Err(semantic_reject()),
                    }
                }
                Ok(ExecValue::Bytes(persistent_hash(&material).0.to_vec()))
            }
            _ => Err(boundary(
                "shootout-boundary-unsupported",
                "an exec expression kind is outside the shootout vocabulary",
            )),
        }
    }

    fn eval_binary(&self, expr: &Value) -> AppResult<ExecValue> {
        let operator = expr
            .get("operatorKind")
            .and_then(Value::as_str)
            .or_else(|| expr.get("operator").and_then(Value::as_str))
            .ok_or_else(|| boundary("shootout-exec-malformed", "binary operator missing"))?;
        let left = expr
            .get("left")
            .ok_or_else(|| boundary("shootout-exec-malformed", "binary left missing"))?;
        let right = expr
            .get("right")
            .ok_or_else(|| boundary("shootout-exec-malformed", "binary right missing"))?;
        let a = self.eval_operand(left)?;
        let b = self.eval_operand(right)?;
        match operator {
            "add" => match (a, b) {
                (ExecValue::Uint(x), ExecValue::Uint(y)) => x
                    .checked_add(y)
                    .map(ExecValue::Uint)
                    .ok_or_else(semantic_reject),
                _ => Err(semantic_reject()),
            },
            "subtract" => match (a, b) {
                (ExecValue::Uint(x), ExecValue::Uint(y)) => x
                    .checked_sub(y)
                    .map(ExecValue::Uint)
                    .ok_or_else(semantic_reject),
                _ => Err(semantic_reject()),
            },
            "equal" => Ok(ExecValue::Bool(a == b)),
            "not-equal" => Ok(ExecValue::Bool(a != b)),
            "greater-than" => match (a, b) {
                (ExecValue::Uint(x), ExecValue::Uint(y)) => Ok(ExecValue::Bool(x > y)),
                (ExecValue::Bool(x), ExecValue::Bool(y)) => Ok(ExecValue::Bool(x > y)),
                _ => Err(semantic_reject()),
            },
            "less-than" => match (a, b) {
                (ExecValue::Uint(x), ExecValue::Uint(y)) => Ok(ExecValue::Bool(x < y)),
                _ => Err(semantic_reject()),
            },
            _ => Err(boundary(
                "shootout-boundary-unsupported",
                "a binary operator is outside the shootout vocabulary",
            )),
        }
    }

    fn exec_steps(&mut self, steps: &[Value]) -> AppResult<()> {
        for step in steps {
            let kind = json_str(step, "step")?;
            match kind {
                "eval" => {
                    let into = json_str(step, "into")?.to_string();
                    let expr = step.get("expr").ok_or_else(|| {
                        boundary("shootout-exec-malformed", "eval expression missing")
                    })?;
                    let value = self.eval_expr(expr)?;
                    self.wires.insert(into, value);
                }
                "assign" => {
                    let target = json_str(step, "targetWire")?.to_string();
                    let source = json_str(step, "valueWire")?;
                    let value = self.wire_value(source)?;
                    self.wires.insert(target, value);
                }
                "if" => {
                    let cond_wire = json_str(step, "conditionWire")?;
                    let cond = self.wire_value(cond_wire)?;
                    let branch = match cond {
                        ExecValue::Bool(true) => step.get("then"),
                        ExecValue::Bool(false) => step.get("else"),
                        _ => return Err(semantic_reject()),
                    };
                    if let Some(branch) = branch.and_then(Value::as_array) {
                        self.exec_steps(branch)?;
                    }
                }
                "fail" => return Err(semantic_reject()),
                "query-read" => {
                    let cell_index = step
                        .get("cell")
                        .and_then(Value::as_u64)
                        .ok_or_else(|| boundary("shootout-exec-malformed", "cell missing"))?;
                    let into = json_str(step, "into")?.to_string();
                    let (value, kind) = {
                        let cell = self.cell_mut(cell_index)?;
                        (cell.value.clone(), cell.kind)
                    };
                    self.public_outputs
                        .extend(encode_value_fields(&value, kind)?);
                    self.wires.insert(into, value);
                }
                "query-write" => {
                    let cell_index = step
                        .get("cell")
                        .and_then(Value::as_u64)
                        .ok_or_else(|| boundary("shootout-exec-malformed", "cell missing"))?;
                    let source = json_str(step, "valueWire")?;
                    let value = self.wire_value(source)?;
                    self.cell_mut(cell_index)?.value = value;
                }
                "query-map-read" => {
                    let cell_index = step
                        .get("cell")
                        .and_then(Value::as_u64)
                        .ok_or_else(|| boundary("shootout-exec-malformed", "cell missing"))?;
                    let key_wire = json_str(step, "keyWire")?;
                    let key = match self.wire_value(key_wire)? {
                        ExecValue::Bytes(bytes) => bytes,
                        _ => return Err(semantic_reject()),
                    };
                    let into = json_str(step, "into")?.to_string();
                    let cell = self.cell_mut(cell_index)?;
                    let map = match &cell.value {
                        ExecValue::Map(map) => map.clone(),
                        _ => return Err(semantic_reject()),
                    };
                    let value = ExecValue::Uint(map.get(&key).copied().unwrap_or(0));
                    self.public_outputs
                        .extend(encode_value_fields(&value, WireKind::Uint)?);
                    self.wires.insert(into, value);
                }
                "query-map-insert" => {
                    let cell_index = step
                        .get("cell")
                        .and_then(Value::as_u64)
                        .ok_or_else(|| boundary("shootout-exec-malformed", "cell missing"))?;
                    let key_wire = json_str(step, "keyWire")?;
                    let key = match self.wire_value(key_wire)? {
                        ExecValue::Bytes(bytes) => bytes,
                        _ => return Err(semantic_reject()),
                    };
                    let value_wire = json_str(step, "valueWire")?;
                    let value = match self.wire_value(value_wire)? {
                        ExecValue::Uint(n) => n,
                        _ => return Err(semantic_reject()),
                    };
                    let cell = self.cell_mut(cell_index)?;
                    match &mut cell.value {
                        ExecValue::Map(map) => {
                            map.insert(key, value);
                        }
                        _ => return Err(semantic_reject()),
                    }
                }
                "witness" => {
                    let target = json_str(step, "compactTarget")?.to_string();
                    let into = json_str(step, "into")?.to_string();
                    let value = self
                        .witness
                        .get(&target)
                        .cloned()
                        .ok_or_else(semantic_reject)?;
                    let kind = self
                        .wire_kinds
                        .get(&into)
                        .copied()
                        .ok_or_else(|| boundary("shootout-exec-malformed", "witness wire kind missing"))?;
                    self.private_transcript
                        .extend(encode_value_fields(&value, kind)?);
                    self.wires.insert(into, value);
                }
                "return" => {
                    match step.get("wire") {
                        Some(wire) if !wire.is_null() => {
                            let wire_name = wire.as_str().ok_or_else(|| {
                                boundary("shootout-exec-malformed", "return wire is not a string")
                            })?;
                            self.returned = Some(self.wire_value(wire_name)?);
                        }
                        _ => self.returned = None,
                    }
                    return Ok(());
                }
                _ => {
                    return Err(boundary(
                        "shootout-boundary-unsupported",
                        "an exec step is outside the shootout vocabulary",
                    ));
                }
            }
        }
        Ok(())
    }
}

/// Run the exec-IR circuit for `circuit` over the replay. Wire kinds come
/// from the exec wire table; ledger cells/descriptors from the exec header.
pub fn run_exec(
    exec_doc: &Value,
    circuit: &str,
    replay: &ShootoutReplay,
) -> AppResult<ExecOutcome> {
    let circuits = exec_doc
        .get("circuits")
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-exec-malformed", "exec has no circuits array"))?;
    let circ = circuits
        .iter()
        .find(|c| c.get("compactName").and_then(Value::as_str) == Some(circuit))
        .ok_or_else(|| {
            boundary(
                "shootout-circuit-missing",
                "the exec-IR names no such circuit",
            )
        })?;
    let wires_list = circ
        .get("wires")
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-exec-malformed", "circuit has no wires"))?;
    let mut wire_kinds: BTreeMap<String, WireKind> = BTreeMap::new();
    let mut wires: BTreeMap<String, ExecValue> = BTreeMap::new();
    for wire in wires_list {
        let id = json_str(wire, "id")?.to_string();
        let type_str = json_str(wire, "type")?;
        let kind = wire_kind_of(type_str)?;
        wire_kinds.insert(id.clone(), kind);
        if let Some(value) = constant_to_exec(wire)? {
            wires.insert(id, value);
        }
    }
    // Ledger cells with snapshot overrides.
    let descriptors: BTreeMap<String, WireKind> = exec_doc
        .get("descriptors")
        .and_then(Value::as_array)
        .map(|list| {
            let mut out = BTreeMap::new();
            for d in list {
                if let (Some(id), Some(ct)) = (
                    d.get("id").and_then(Value::as_str),
                    d.get("compactType").and_then(Value::as_str),
                ) {
                    if let Ok(kind) = wire_kind_of(ct) {
                        let kind = match kind {
                            WireKind::Vector(0) => WireKind::Vector(
                                d.get("length").and_then(Value::as_u64).unwrap_or(0) as usize,
                            ),
                            other => other,
                        };
                        out.insert(id.to_string(), kind);
                    }
                }
            }
            out
        })
        .unwrap_or_default();
    // Resolve bare Vector<Uint<64>> wire kinds through the descriptor table
    // and seed ledger-role wires from snapshot-overridden cell state.
    for wire in wires_list {
        let id = json_str(wire, "id")?.to_string();
        if let Some(WireKind::Vector(0)) = wire_kinds.get(&id).copied() {
            if let Some(desc) = wire.get("descriptor").and_then(Value::as_str) {
                if let Some(kind) = descriptors.get(desc).copied() {
                    wire_kinds.insert(id.clone(), kind);
                }
            }
        }
    }
    let cells_list = exec_doc
        .get("cells")
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-exec-malformed", "exec has no cells"))?;
    let mut cells: Vec<CellState> = Vec::new();
    for cell in cells_list {
        let index = cell
            .get("index")
            .and_then(Value::as_u64)
            .ok_or_else(|| boundary("shootout-exec-malformed", "cell index missing"))?;
        let compact_name =
            json_str(cell, "compactName")?.to_string();
        let descriptor = json_str(cell, "descriptor")?.to_string();
        let kind = descriptors.get(&descriptor).copied().ok_or_else(|| {
            boundary("shootout-exec-malformed", "cell descriptor kind missing")
        })?;
        let mut value = initial_to_exec(cell, kind)?;
        for snapshot in &replay.ledger_snapshots {
            if snapshot.get("compactName").and_then(Value::as_str) == Some(&compact_name) {
                let inner = snapshot.get("value").ok_or_else(semantic_reject)?;
                value = replay_value_to_exec(inner, kind)?;
            }
        }
        cells.push(CellState {
            index,
            compact_name,
            descriptor,
            kind,
            value,
        });
    }
    // Seed ledger-role wires (e.g. map references) from cell state.
    for wire in wires_list {
        if wire.get("role").and_then(Value::as_str) == Some("ledger") {
            let id = json_str(wire, "id")?.to_string();
            let desc = wire.get("descriptor").and_then(Value::as_str).unwrap_or("");
            if let Some(cell) = cells.iter().find(|c| c.descriptor == desc) {
                wires.insert(id, cell.value.clone());
            }
        }
    }
    // Witness returns (Bytes32 in every shootout workload).
    let mut witness: BTreeMap<String, ExecValue> = BTreeMap::new();
    for ret in &replay.witness_returns {
        let name = ret
            .get("compactName")
            .and_then(Value::as_str)
            .ok_or_else(semantic_reject)?
            .to_string();
        let inner = ret.get("value").ok_or_else(semantic_reject)?;
        witness.insert(
            name,
            replay_value_to_exec(inner, WireKind::Bytes(32))?,
        );
    }
    // Entry arguments bound to public-input wires in exec order.
    let public_inputs = circ
        .get("publicInputs")
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-exec-malformed", "circuit has no public inputs"))?
        .clone();
    let mut inputs_fields: Vec<Fr> = Vec::new();
    let mut seen_args: Vec<String> = Vec::new();
    for input in &public_inputs {
        let name = json_str(input, "compactName")?.to_string();
        let wire_id = json_str(input, "wire")?.to_string();
        let kind = wire_kinds.get(&wire_id).copied().ok_or_else(|| {
            boundary("shootout-exec-malformed", "public input wire kind missing")
        })?;
        let argument = replay
            .entry_arguments
            .iter()
            .find(|a| a.get("compactName").and_then(Value::as_str) == Some(&name))
            .ok_or_else(semantic_reject)?;
        seen_args.push(name.clone());
        let inner = argument.get("value").ok_or_else(semantic_reject)?;
        let value = replay_value_to_exec(inner, kind)?;
        inputs_fields.extend(encode_value_fields(&value, kind)?);
        wires.insert(wire_id, value);
    }
    for argument in &replay.entry_arguments {
        let name = argument
            .get("compactName")
            .and_then(Value::as_str)
            .unwrap_or("");
        if !seen_args.iter().any(|seen| seen == name) {
            return Err(semantic_reject());
        }
    }
    let body = circ
        .get("body")
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-exec-malformed", "circuit has no body"))?
        .clone();
    let mut interp = Interpreter {
        wires,
        wire_kinds,
        cells,
        witness,
        public_outputs: Vec::new(),
        private_transcript: Vec::new(),
        returned: None,
    };
    interp.exec_steps(&body)?;
    Ok(ExecOutcome {
        inputs_fields,
        public_transcript_outputs: interp.public_outputs,
        private_transcript: interp.private_transcript,
        return_value: interp.returned,
    })
}

// ---------------------------------------------------------------------------
// ZKIR simulator (mirrors upstream `preprocess` for the shootout subset)
// ---------------------------------------------------------------------------

pub struct ZkirSim {
    /// Full public statement: [binding, (commitment), ...declares].
    pub pis: Vec<Fr>,
    /// Declared public inputs that are not pi-skipped, in order. This is
    /// exactly the `public_transcript_inputs` the prover recomputes.
    pub active_declares: Vec<Fr>,
    pub outputs: Vec<Fr>,
}

fn zkir_reject() -> AppError {
    err(
        "shootout-zkir-check-failed",
        "the ZKIR circuit constraints refuse this preimage",
    )
}

fn fr_bits(value: &Fr, constrain: Option<u32>) -> AppResult<Vec<bool>> {
    let bytes = value.as_le_bytes();
    let mut bits: Vec<bool> = bytes
        .iter()
        .flat_map(|byte| {
            [0x01u8, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80]
                .into_iter()
                .map(move |mask| byte & mask != 0)
        })
        .collect();
    if let Some(n) = constrain {
        let n = n as usize;
        if n >= bits.len() {
            return Err(zkir_reject());
        }
        if bits[n..].iter().any(|b| *b) {
            return Err(zkir_reject());
        }
        bits.truncate(n);
    }
    Ok(bits)
}

fn fr_from_bits<I: DoubleEndedIterator<Item = bool>>(bits: I) -> Fr {
    bits.rev()
        .fold(Fr::from(0), |acc, bit| acc * Fr::from(2) + Fr::from(if bit { 1 } else { 0 }))
}

fn fr_cmp(a: &Fr, b: &Fr) -> std::cmp::Ordering {
    let ab = a.as_le_bytes();
    let bb = b.as_le_bytes();
    for i in (0..32).rev() {
        match ab[i].cmp(&bb[i]) {
            std::cmp::Ordering::Equal => continue,
            other => return other,
        }
    }
    std::cmp::Ordering::Equal
}

/// Simulate the ZKIR instruction stream over concrete transcript fields.
/// `commitment` may be a placeholder on the first pass (outputs and
/// declares do not depend on it); the caller recomputes the real
/// communications commitment from `outputs` and re-runs.
pub fn simulate_zkir(
    ir: &IrSource,
    inputs: &[Fr],
    public_outputs: &[Fr],
    private_transcript: &[Fr],
    binding_input: Fr,
    commitment: Option<Fr>,
) -> AppResult<ZkirSim> {
    if inputs.len() != ir.num_inputs as usize {
        return Err(boundary(
            "shootout-boundary-unsupported",
            "direct input field count does not match the circuit",
        ));
    }
    let mut memory: Vec<Fr> = inputs.to_vec();
    let idx = |memory: &[Fr], i: u32| -> AppResult<Fr> {
        memory.get(i as usize).copied().ok_or_else(zkir_reject)
    };
    let idx_bool = |memory: &[Fr], i: u32| -> AppResult<bool> {
        let value = idx(memory, i)?;
        if value == Fr::from(0) {
            Ok(false)
        } else if value == Fr::from(1) {
            Ok(true)
        } else {
            Err(zkir_reject())
        }
    };
    let mut pis: Vec<Fr> = vec![binding_input];
    if ir.do_communications_commitment {
        pis.push(commitment.unwrap_or(Fr::from(0)));
    }
    let mut active_declares: Vec<Fr> = Vec::new();
    let mut outputs: Vec<Fr> = Vec::new();
    let mut pub_out_idx = 0usize;
    let mut priv_idx = 0usize;
    for ins in ir.instructions.iter() {
        match ins {
            ZkI::Add { a, b } => memory.push(idx(&memory, *a)? + idx(&memory, *b)?),
            ZkI::Mul { a, b } => memory.push(idx(&memory, *a)? * idx(&memory, *b)?),
            ZkI::Neg { a } => memory.push(-idx(&memory, *a)?),
            ZkI::Not { a } => memory.push(Fr::from(if idx_bool(&memory, *a)? { 0 } else { 1 })),
            ZkI::Copy { var } => memory.push(idx(&memory, *var)?),
            ZkI::LoadImm { imm } => memory.push(*imm),
            ZkI::ConstrainBits { var, bits } => {
                drop(fr_bits(&idx(&memory, *var)?, Some(*bits))?);
            }
            ZkI::ConstrainEq { a, b } => {
                if idx(&memory, *a)? != idx(&memory, *b)? {
                    return Err(zkir_reject());
                }
            }
            ZkI::ConstrainToBoolean { var } => {
                let _ = idx_bool(&memory, *var)?;
            }
            ZkI::Assert { cond } => {
                if !idx_bool(&memory, *cond)? {
                    return Err(zkir_reject());
                }
            }
            ZkI::TestEq { a, b } => {
                memory.push(Fr::from(if idx(&memory, *a)? == idx(&memory, *b)? {
                    1
                } else {
                    0
                }));
            }
            ZkI::LessThan { a, b, bits } => {
                let av = fr_from_bits(fr_bits(&idx(&memory, *a)?, Some(*bits))?.into_iter());
                let bv = fr_from_bits(fr_bits(&idx(&memory, *b)?, Some(*bits))?.into_iter());
                memory.push(Fr::from(match fr_cmp(&av, &bv) {
                    std::cmp::Ordering::Less => 1,
                    _ => 0,
                }));
            }
            ZkI::CondSelect { bit, a, b } => {
                let value = if idx_bool(&memory, *bit)? {
                    idx(&memory, *a)?
                } else {
                    idx(&memory, *b)?
                };
                memory.push(value);
            }
            ZkI::DivModPowerOfTwo { var, bits } => {
                let all = fr_bits(&idx(&memory, *var)?, None)?;
                let bits_usize = *bits as usize;
                let high = fr_from_bits(all[bits_usize..].iter().copied());
                let low = fr_from_bits(all[..bits_usize].iter().copied());
                memory.push(high);
                memory.push(low);
            }
            ZkI::ReconstituteField {
                divisor,
                modulus,
                bits,
            } => {
                drop(fr_bits(&idx(&memory, *modulus)?, Some(*bits))?);
                let power = (0..*bits).fold(Fr::from(1), |acc, _| acc * Fr::from(2));
                let value = power * idx(&memory, *divisor)? + idx(&memory, *modulus)?;
                memory.push(value);
            }
            ZkI::TransientHash { inputs: hash_inputs } => {
                let values: Vec<Fr> = hash_inputs
                    .iter()
                    .map(|i| idx(&memory, *i))
                    .collect::<AppResult<Vec<_>>>()?;
                memory.push(transient_hash(&values));
            }
            ZkI::PersistentHash {
                alignment,
                inputs: hash_inputs,
            } => {
                let values: Vec<Fr> = hash_inputs
                    .iter()
                    .map(|i| idx(&memory, *i))
                    .collect::<AppResult<Vec<_>>>()?;
                let aligned = alignment.parse_field_repr(&values).ok_or_else(zkir_reject)?;
                let mut repr: Vec<u8> = Vec::new();
                ValueReprAlignedValue(aligned).binary_repr(&mut repr);
                let digest = persistent_hash(&repr);
                memory.extend(digest.field_vec());
            }
            ZkI::PublicInput { guard } => {
                let value = match guard {
                    Some(g) if !idx_bool(&memory, *g)? => Fr::from(0),
                    _ => {
                        let value = public_outputs
                            .get(pub_out_idx)
                            .copied()
                            .ok_or_else(zkir_reject)?;
                        pub_out_idx += 1;
                        value
                    }
                };
                memory.push(value);
            }
            ZkI::PrivateInput { guard } => match guard {
                Some(g) if !idx_bool(&memory, *g)? => memory.push(Fr::from(0)),
                _ => {
                    let value = private_transcript
                        .get(priv_idx)
                        .copied()
                        .ok_or_else(zkir_reject)?;
                    priv_idx += 1;
                    memory.push(value);
                }
            },
            ZkI::DeclarePubInput { var } => {
                let value = idx(&memory, *var)?;
                pis.push(value);
                active_declares.push(value);
            }
            ZkI::PiSkip { guard, count } => match guard {
                Some(g) if !idx_bool(&memory, *g)? => {
                    let count = *count as usize;
                    if count > active_declares.len() {
                        return Err(zkir_reject());
                    }
                    let keep = active_declares.len() - count;
                    active_declares.truncate(keep);
                }
                _ => {}
            },
            ZkI::Output { var } => outputs.push(idx(&memory, *var)?),
            ZkI::EcAdd { .. }
            | ZkI::EcMul { .. }
            | ZkI::EcMulGenerator { .. }
            | ZkI::HashToCurve { .. } => {
                return Err(boundary(
                    "shootout-boundary-unsupported",
                    "an elliptic-curve ZKIR instruction is outside the shootout subset",
                ));
            }
        }
    }
    if pub_out_idx != public_outputs.len() || priv_idx != private_transcript.len() {
        return Err(boundary(
            "shootout-boundary-unsupported",
            "transcript field counts do not match the circuit consumption",
        ));
    }
    Ok(ZkirSim {
        pis,
        active_declares,
        outputs,
    })
}

// ---------------------------------------------------------------------------
// Bundle resolution + genuine prove/verify
// ---------------------------------------------------------------------------

struct BundleResolver {
    circuit: String,
    material: ProvingKeyMaterial,
}

impl Resolver for BundleResolver {
    async fn resolve_key(&self, key: KeyLocation) -> io::Result<Option<ProvingKeyMaterial>> {
        if key.0.as_ref() == self.circuit {
            Ok(Some(self.material.clone()))
        } else {
            Ok(None)
        }
    }
}

fn bundle_dir(args: &ProveAndVerifyArgs) -> PathBuf {
    if args.proof_artifacts.is_dir() {
        args.proof_artifacts.clone()
    } else if let Some(parent) = args.midnight_abi.parent() {
        parent.to_path_buf()
    } else {
        args.proof_artifacts.clone()
    }
}

fn params_dir() -> AppResult<PathBuf> {
    if let Some(dir) = std::env::var_os("CABOL_MIDNIGHT_SRS_PARAMS") {
        let dir = PathBuf::from(dir);
        if dir.is_dir() {
            return Ok(dir);
        }
        return Err(err(
            "shootout-params-dir-invalid",
            "CABOL_MIDNIGHT_SRS_PARAMS does not name a directory",
        ));
    }
    let fallback = PathBuf::from(std::env::var("HOME").unwrap_or_default())
        .join(".cache/midnight/zk-params");
    if fallback.is_dir() {
        return Ok(fallback);
    }
    Err(err(
        "shootout-params-env-missing",
        "CABOL_MIDNIGHT_SRS_PARAMS must name the SRS parameter directory",
    ))
}

fn validate_outputs(proof: &Path, verification: &Path) -> AppResult<()> {
    for path in [proof, verification] {
        match path.parent() {
            Some(parent) if parent.is_dir() => {}
            _ => {
                return Err(err(
                    "shootout-output-destination-invalid",
                    "a proof output destination has no directory",
                ));
            }
        }
        if path.exists() {
            return Err(err(
                "shootout-output-destination-invalid",
                "a proof output destination already exists; refusing to overwrite",
            ));
        }
    }
    Ok(())
}

fn return_value_json(value: &Option<ExecValue>) -> Value {
    match value {
        Some(ExecValue::Uint(n)) => serde_json::json!({"integer": n.to_string()}),
        Some(ExecValue::Bool(b)) => serde_json::json!({"boolean": b}),
        Some(ExecValue::Bytes(bytes)) => serde_json::json!({"bytesHex": hex::encode(bytes)}),
        Some(ExecValue::Vector(items)) => {
            serde_json::json!({"vectorInteger": items.iter().map(|v| v.to_string()).collect::<Vec<_>>()})
        }
        Some(ExecValue::Map(_)) | None => Value::Null,
    }
}

/// Generic shootout prove-and-verify. See module docs for the chain.
pub async fn prove_shootout_and_verify(args: ProveAndVerifyArgs) -> AppResult<()> {
    let replay = read_shootout_replay(&args.replay_input)?;
    validate_outputs(&args.proof_output, &args.verification_output)?;
    let dir = bundle_dir(&args);
    // ABI enrollment: the circuit must be named by the compiled ABI.
    let abi_bytes = read_file_bounded(
        &args.midnight_abi,
        16 * 1024 * 1024,
        "shootout-abi-read-failed",
    )?;
    let abi_doc: Value = serde_json::from_slice(&abi_bytes).map_err(|_| {
        boundary("shootout-abi-parse-failed", "the ABI is not valid JSON")
    })?;
    let abi_circuits = abi_doc
        .get("contractInterface")
        .and_then(|c| c.get("circuits"))
        .and_then(Value::as_array)
        .ok_or_else(|| boundary("shootout-abi-malformed", "the ABI names no circuits"))?;
    if !abi_circuits
        .iter()
        .any(|c| c.get("compactName").and_then(Value::as_str) == Some(&replay.circuit))
    {
        return Err(boundary(
            "shootout-circuit-missing",
            "the ABI names no such circuit for this language bundle",
        ));
    }
    // Exec-IR semantics.
    let exec_bytes = read_file_bounded(
        &dir.join("contract.midnight-exec.json"),
        16 * 1024 * 1024,
        "shootout-exec-read-failed",
    )?;
    let exec_doc: Value = serde_json::from_slice(&exec_bytes).map_err(|_| {
        boundary("shootout-exec-parse-failed", "the exec-IR is not valid JSON")
    })?;
    let outcome = run_exec(&exec_doc, &replay.circuit, &replay)?;
    // Bundle circuit artifacts (pinned convention, verified by the ABI name).
    let bzkir = read_file_bounded(
        &dir.join("zkir").join(format!("{}.bzkir", replay.circuit)),
        64 * 1024 * 1024,
        "shootout-bzkir-read-failed",
    )?;
    let prover_key = read_file_bounded(
        &dir.join("keys").join(format!("{}.prover", replay.circuit)),
        256 * 1024 * 1024,
        "shootout-prover-key-read-failed",
    )?;
    let verifier_key_bytes = read_file_bounded(
        &dir.join("keys").join(format!("{}.verifier", replay.circuit)),
        64 * 1024 * 1024,
        "shootout-verifier-key-read-failed",
    )?;
    let ir = IrSource::load_from_tagged(Cursor::new(&bzkir)).map_err(|_| {
        boundary("shootout-bzkir-parse-failed", "the bzkir artifact is invalid")
    })?;
    // Fresh binding input / communications randomness (rust-os-rng policy
    // via StdRng entropy): the replay carries no transaction context.
    let mut entropy_rng = StdRng::from_entropy();
    use rand::RngCore as _;
    let random_fr = |rng: &mut StdRng| -> Fr {
        loop {
            let mut bytes = [0u8; 32];
            rng.fill_bytes(&mut bytes);
            if let Some(field) = Fr::from_le_bytes(&bytes) {
                return field;
            }
        }
    };
    let binding_input = random_fr(&mut entropy_rng);
    let comm_randomness = random_fr(&mut entropy_rng);
    // First simulation pass derives outputs; commitment follows.
    let first = simulate_zkir(
        &ir,
        &outcome.inputs_fields,
        &outcome.public_transcript_outputs,
        &outcome.private_transcript,
        binding_input,
        None,
    )?;
    let (commitment, preimage_public_inputs, statement_pis) =
        if ir.do_communications_commitment {
            let mut comm_inputs = outcome.inputs_fields.clone();
            comm_inputs.extend(first.outputs.iter().copied());
            let commitment = transient_commit(&comm_inputs, comm_randomness);
            let second = simulate_zkir(
                &ir,
                &outcome.inputs_fields,
                &outcome.public_transcript_outputs,
                &outcome.private_transcript,
                binding_input,
                Some(commitment),
            )?;
            if second.outputs != first.outputs || second.active_declares != first.active_declares
            {
                return Err(zkir_reject());
            }
            (Some((commitment, comm_randomness)), second.active_declares, second.pis)
        } else {
            (None, first.active_declares, first.pis)
        };
    let preimage = ProofPreimage {
        inputs: outcome.inputs_fields.clone(),
        private_transcript: outcome.private_transcript.clone(),
        public_transcript_inputs: preimage_public_inputs,
        public_transcript_outputs: outcome.public_transcript_outputs.clone(),
        binding_input,
        communications_commitment: commitment,
        key_location: KeyLocation(Cow::Owned(replay.circuit.clone())),
    };
    let params_dir = params_dir()?;
    let mut params =
        MidnightDataProvider::new(FetchMode::Synchronous, OutputMode::Log, Vec::new())
            .map_err(|_| {
                err(
                    "shootout-params-provider-init-failed",
                    "the Midnight parameter provider could not be initialized",
                )
            })?;
    params.dir = params_dir;
    let resolver = BundleResolver {
        circuit: replay.circuit.clone(),
        material: ProvingKeyMaterial {
            prover_key,
            verifier_key: verifier_key_bytes.clone(),
            ir_source: bzkir.clone(),
        },
    };
    // Genuine upstream check + prove over the bundle's own circuit/keys,
    // mirroring the certified commit path in lib.rs. `check` refuses any
    // constraint violation before proving is attempted.
    preimage.check(&ir).map_err(|_| zkir_reject())?;
    let prove_start = Instant::now();
    let (proof, _prove_skips) = preimage
        .prove::<IrSource>(rand::rngs::OsRng, &params, &resolver)
        .await
        .map_err(|_| zkir_reject())?;
    let prove_ms = prove_start.elapsed().as_secs_f64() * 1000.0;
    // Explicit client-side verification against the simulated statement.
    let verify_start = Instant::now();
    let verifier_key = serialize::tagged_deserialize::<transient_crypto::proofs::VerifierKey>(
        &mut &verifier_key_bytes[..],
    )
    .map_err(|_| {
        err(
            "shootout-verifier-key-parse-failed",
            "the verifier key does not deserialize",
        )
    })?;
    let verified = verifier_key.verify(
        &PARAMS_VERIFIER,
        &proof,
        statement_pis.iter().copied(),
    );
    let verify_ms = verify_start.elapsed().as_secs_f64() * 1000.0;
    verified.map_err(|_| {
        err(
            "shootout-verification-failed",
            "the generated proof does not verify against its statement",
        )
    })?;
    let mut proof_bytes = Vec::new();
    serialize::tagged_serialize(&proof, &mut proof_bytes).map_err(|_| {
        err(
            "shootout-proof-serialization-failed",
            "the verified Midnight proof could not be serialized",
        )
    })?;
    let proof_digest = sha256_hex(&proof_bytes);
    let statement_digest = {
        let mut bytes = Vec::with_capacity(statement_pis.len() * 32);
        for field in &statement_pis {
            bytes.extend_from_slice(&field.as_le_bytes());
        }
        sha256_hex(&bytes)
    };
    let proof_output = serde_json::json!({
        "circuit": replay.circuit,
        "proof": hex::encode(&proof_bytes),
        "proofBytes": proof_bytes.len(),
        "returnValue": { "value": return_value_json(&outcome.return_value) },
    });
    let verification_output = serde_json::json!({
        "circuit": replay.circuit,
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
            .map_err(|_| err("shootout-output-write-failed", "a proof output could not be created"))?;
        serde_json::to_writer(&mut file, document).map_err(|_| {
            err("shootout-output-write-failed", "a proof output could not be written")
        })?;
        writeln!(file).map_err(|_| {
            err("shootout-output-write-failed", "a proof output could not be written")
        })?;
    }
    let summary = serde_json::json!({
        "format": crate::SUMMARY_FORMAT,
        "version": 1,
        "circuit": replay.circuit,
        "contract": replay.contract,
        "proofDigestSha256": proof_digest,
        "statementDigestSha256": statement_digest,
        "proofBytes": proof_bytes.len(),
        "proveMs": prove_ms,
        "verifyMs": verify_ms,
        "artifactsVerified": true,
        "verified": true,
        "mode": "shootout-generic-zkir",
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
    fn bytes32_encoding_round_trips_through_pinned_decoder() {
        let mut bytes = [0u8; 32];
        for (i, b) in bytes.iter_mut().enumerate() {
            *b = (i * 7 + 1) as u8;
        }
        let fields = encode_bytes_to_fields(&bytes).expect("encodes");
        assert_eq!(fields.len(), 2);
        let mut view = &fields[..];
        let decoded = bytes_from_field_repr(&mut view, 32).expect("decodes");
        assert_eq!(decoded, bytes.to_vec());
        assert!(view.is_empty());
    }

    #[test]
    fn bytes64_encoding_round_trips_through_pinned_decoder() {
        let bytes: Vec<u8> = (0u8..64).collect();
        let fields = encode_bytes_to_fields(&bytes).expect("encodes");
        assert_eq!(fields.len(), 3);
        let mut view = &fields[..];
        let decoded = bytes_from_field_repr(&mut view, 64).expect("decodes");
        assert_eq!(decoded, bytes);
        assert!(view.is_empty());
    }

    #[test]
    fn negative_uint_replay_value_refuses() {
        let value = serde_json::json!({"integer": "-1"});
        let error = replay_value_to_exec(&value, WireKind::Uint).expect_err("negative refuses");
        assert_eq!(error.code, "shootout-semantic-reject");
    }

    #[test]
    fn counter_exec_accepts_in_bounds_and_refuses_above() {
        // Synthetic exec-IR mirroring SHOOTOUT-COUNTER/set_counter.
        let exec: Value = serde_json::json!({
            "cells": [{"index": 0, "compactName": "counter", "descriptor": "d0",
                       "initial": {"kind": "uint", "value": "0"}}],
            "descriptors": [{"id": "d0", "compactType": "Uint<64>", "kind": "uint"},
                            {"id": "d1", "compactType": "Boolean", "kind": "boolean"}],
            "circuits": [{
                "compactName": "set_counter",
                "publicInputs": [{"compactName": "new_value", "wire": "w1"}],
                "wires": [
                    {"id": "w1", "type": "Uint<64>", "constant": null},
                    {"id": "w2", "type": "Uint<64>", "constant": null},
                    {"id": "w3", "type": "Boolean", "constant": null},
                    {"id": "w4", "type": "Uint<64>", "constant": null}
                ],
                "body": [
                    {"step": "eval", "into": "w4", "expr": {"kind": "uint-literal", "value": "1000"}},
                    {"step": "eval", "into": "w3", "expr": {"operatorKind": "greater-than", "kind": "binary-op", "operator": ">", "left": {"wire": "w1"}, "right": {"wire": "w4"}}},
                    {"step": "if", "conditionWire": "w3", "then": [{"step": "fail", "code": "CTR-BOUNDS-001"}], "else": []},
                    {"step": "query-write", "cell": 0, "descriptor": "d0", "valueWire": "w1"},
                    {"step": "return", "wire": null}
                ]
            }]
        });
        let mk = |n: &str| ShootoutReplay {
            contract: "SHOOTOUT-COUNTER".into(),
            circuit: "set_counter".into(),
            entry_arguments: vec![serde_json::json!({
                "compactName": "new_value", "value": {"integer": n}})],
            ledger_snapshots: vec![],
            witness_returns: vec![],
        };
        let accepted = run_exec(&exec, "set_counter", &mk("42")).expect("42 accepts");
        assert_eq!(accepted.inputs_fields.len(), 1);
        let refused = run_exec(&exec, "set_counter", &mk("1001")).expect_err("1001 refuses");
        assert_eq!(refused.code, "shootout-semantic-reject");
    }

    #[test]
    fn debit_exec_refuses_overdraft() {
        // Synthetic exec-IR mirroring MAP-ACCOUNTING/debit shape.
        let exec: Value = serde_json::json!({
            "cells": [{"index": 0, "compactName": "balances", "descriptor": "d2",
                       "initial": {"kind": "map-initial"}}],
            "descriptors": [{"id": "d0", "compactType": "Bytes<32>", "kind": "bytes"},
                            {"id": "d1", "compactType": "Uint<64>", "kind": "uint"},
                            {"id": "d2", "compactType": "Map<Bytes<32>, Uint<64>>", "kind": "map"}],
            "circuits": [{
                "compactName": "debit",
                "publicInputs": [
                    {"compactName": "account_key", "wire": "w1"},
                    {"compactName": "amount", "wire": "w2"}],
                "wires": [
                    {"id": "w1", "type": "Bytes<32>", "constant": null},
                    {"id": "w2", "type": "Uint<64>", "constant": null},
                    {"id": "w3", "type": "Uint<64>", "constant": null},
                    {"id": "w4", "type": "Uint<64>", "constant": null}
                ],
                "body": [
                    {"step": "query-map-read", "cell": 0, "descriptor": "d2", "keyWire": "w1", "into": "w3"},
                    {"step": "eval", "into": "w4", "expr": {"operatorKind": "subtract", "kind": "binary-op", "operator": "-", "left": {"wire": "w3"}, "right": {"wire": "w2"}}},
                    {"step": "query-map-insert", "cell": 0, "descriptor": "d2", "keyWire": "w1", "valueWire": "w4"},
                    {"step": "return", "wire": "w4"}
                ]
            }]
        });
        let key = "00".repeat(31) + "01";
        let mk = |amount: &str| ShootoutReplay {
            contract: "MAP-ACCOUNTING".into(),
            circuit: "debit".into(),
            entry_arguments: vec![
                serde_json::json!({"compactName": "account_key", "value": {"bytesHex": key}}),
                serde_json::json!({"compactName": "amount", "value": {"integer": amount}}),
            ],
            ledger_snapshots: vec![serde_json::json!({
                "compactName": "balances",
                "value": {"mapEntries": [{"keyHex": key, "value": {"integer": "100"}}]}})],
            witness_returns: vec![],
        };
        let accepted = run_exec(&exec, "debit", &mk("40")).expect("40 accepts");
        // inputs: key (2 fields) + amount (1); reads: balance + (final read is
        // the insert target read in real bodies; here one read) = 1 field.
        assert_eq!(accepted.inputs_fields.len(), 3);
        assert_eq!(accepted.public_transcript_outputs.len(), 1);
        let refused = run_exec(&exec, "debit", &mk("150")).expect_err("overdraft refuses");
        assert_eq!(refused.code, "shootout-semantic-reject");
    }
}
