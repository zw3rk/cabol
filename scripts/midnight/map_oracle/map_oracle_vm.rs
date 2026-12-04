// Pinned upstream verify-mode VM execution harness for C1 map insert/read.
//
// Scope: independent upstream operation/VM/check/replay oracle. Calls ONLY
// pinned upstream constructors and the upstream VM (`run_program` with
// `ResultModeVerify`); it never imports the CABOL encoder, builder, or any
// CABOL-expected transcript. Expected outcomes are outcome CLASSES
// (ok vs error variant), never hand-written field vectors.
//
// Upstream pins (recorded independently by this harness, not inherited):
// - ledger revision: b3551952593f44e82308ca4802bfb849453ea199
// - onchain-vm crate version: 3.1.0 (`midnight-onchain-vm`)
// - gas convention: `onchain_vm::cost_model::INITIAL_COST_MODEL` with
//   `gas_limit = None` for measurement (same convention as upstream
//   `onchain-runtime/src/test_utilities.rs`), plus a bounded re-run with
//   `gas_limit = Some(measured)` to confirm determinism and a tiny-limit
//   run to keep `OutOfGas` distinct from semantic rejections.
// - rustc: 1.95.0, edition 2024 (same toolchain as the field_vec oracle).
//
// State model: the contract state is a one-field `Array` whose element 0 is
// the map under test (`Array([Map])`). The first `Idx` path element (empty
// bytes, width 1) addresses array index 0; the second addresses the map key.
// Insert threads state through the VM stack: the insert program runs against
// S0 and its resulting stack top becomes S1 for the read programs. Every
// runtime assertion below checks the outcome class at execution time; any
// deviation fails loudly instead of passing silently.
//
// Build: single `rustc --edition=2024` invocation against the six pinned
// proof-server rlibs (base_crypto, transient_crypto, serde_json, onchain_vm,
// runtime_state, storage) plus the blst native library. No new crates beyond
// the executed field_vec oracle. See README.md for the exact proposed
// command (heavy gate: do not run without controller scheduling).
use base_crypto::cost_model::RunningCost;
use base_crypto::fab::{
    AlignedValue, Alignment, AlignmentAtom, AlignmentSegment, Value, ValueAtom,
};
use onchain_vm::{
    cost_model::INITIAL_COST_MODEL,
    ops::{Key, Op},
    result_mode::ResultModeVerify,
    vm::run_program,
    vm_value::{ValueStrength, VmValue},
};
use serde_json::{json, Value as Json};
use storage::{arena::Sp, db::InMemoryDB, storage::{Array, HashMap}};
use transient_crypto::{curve::Fr, repr::FieldRepr};

type Operation = Op<ResultModeVerify, InMemoryDB>;
type State = runtime_state::state::StateValue<InMemoryDB>;

fn hex(fr: Fr) -> String {
    let text = fr
        .as_le_bytes()
        .iter()
        .rev()
        .map(|b| format!("{b:02x}"))
        .collect::<String>();
    format!(
        "0x{}",
        if text.trim_start_matches('0').is_empty() {
            "0"
        } else {
            text.trim_start_matches('0')
        }
    )
}

fn aligned(parts: Vec<(Vec<u8>, u32)>) -> AlignedValue {
    let value = Value(parts.iter().map(|(v, _)| ValueAtom(v.clone()).normalize()).collect());
    let alignment = Alignment(
        parts
            .iter()
            .map(|(_, width)| AlignmentSegment::Atom(AlignmentAtom::Bytes { length: *width }))
            .collect(),
    );
    AlignedValue::new(value, alignment).expect("fixture must fit pinned upstream alignment")
}

fn fields_hex(ops: &[Operation]) -> Vec<String> {
    // Upstream implements `FieldRepr` for `Vec<Op>` and for single `Op`, but
    // not for `[Op]` slices. Summing per-op vectors equals `Vec::field_vec`
    // (which just concatenates each element's `field_repr`).
    ops.iter().flat_map(|op| op.field_vec()).map(hex).collect()
}

fn cell(v: AlignedValue) -> State {
    State::Cell(Sp::new(v))
}

fn cell_zero() -> AlignedValue {
    aligned(vec![(vec![], 1)])
}

fn u64_value(v: u64) -> AlignedValue {
    aligned(vec![(v.to_le_bytes().to_vec(), 8)])
}

fn bytes32_value(bytes: &[u8; 32]) -> AlignedValue {
    aligned(vec![(bytes.to_vec(), 32)])
}

fn ascending_key() -> AlignedValue {
    let mut b = [0u8; 32];
    for (i, x) in b.iter_mut().enumerate() {
        *x = i as u8;
    }
    bytes32_value(&b)
}

fn descending_key() -> AlignedValue {
    let mut b = [0u8; 32];
    for (i, x) in b.iter_mut().enumerate() {
        *x = (31 - i) as u8;
    }
    bytes32_value(&b)
}

fn index(key: Key, push_path: bool) -> Operation {
    Operation::Idx { cached: false, push_path, path: Array::new().push(key) }
}

fn read_prog(key: AlignedValue, claim: AlignedValue) -> Vec<Operation> {
    vec![
        Operation::Dup { n: 0 },
        index(Key::Value(cell_zero()), false),
        index(Key::Value(key), false),
        Operation::Popeq { cached: false, result: claim },
    ]
}

fn insert_prog(key: AlignedValue, value: AlignedValue) -> Vec<Operation> {
    vec![
        index(Key::Value(cell_zero()), true),
        Operation::Push { storage: false, value: cell(key) },
        Operation::Push { storage: true, value: cell(value) },
        Operation::Ins { cached: false, n: 1 },
        Operation::Ins { cached: true, n: 1 },
    ]
}

/// One-field contract state: Array([Map]).
fn empty_state() -> State {
    let arr = Array::new().push(State::Map(HashMap::new()));
    State::Array(arr)
}

fn strong(value: State) -> VmValue<InMemoryDB> {
    VmValue::new(ValueStrength::Strong, value)
}

fn err_variant<E: std::fmt::Debug>(e: &E) -> String {
    let s = format!("{e:?}");
    s.split(|c| c == '(' || c == '{' || c == ' ')
        .next()
        .unwrap_or("Unknown")
        .to_string()
}

/// Run `program` against `state` with the given gas limit; return (ok, detail).
/// `ok` carries the final stack top (threaded state) and measured gas;
/// `err` carries the upstream error variant name only.
fn exec_limited(
    state: &State,
    program: &[Operation],
    gas_limit: Option<RunningCost>,
) -> Result<(State, Json), String> {
    let initial = vec![strong(state.clone())];
    match run_program(&initial, program, gas_limit, &INITIAL_COST_MODEL) {
        Ok(res) => {
            let top = res
                .stack
                .last()
                .map(|v| format!("{:?}", v.value))
                .unwrap_or_else(|| "<empty-stack>".to_string());
            let gas = serde_json::to_value(&res.gas_cost).unwrap_or(Json::Null);
            Ok((res.stack.last().map(|v| v.value.clone()).unwrap_or(State::Null), json!({"stackTop": top, "gasCost": gas})))
        }
        Err(e) => Err(err_variant(&e)),
    }
}

/// Unbounded measurement run (`gas_limit = None`); records `RunningCost`.
fn exec(state: &State, program: &[Operation]) -> Result<(State, Json), String> {
    exec_limited(state, program, None)
}

/// State-free case runner: no captured `cases`/`pass`, so later direct
/// `cases.push` / `pass` writes cannot conflict (E0499/E0506/E0503).
/// outcome: "ok" | "err:<Variant>"; expect_ok selects the asserted class
/// and expect_err pins the exact upstream variant for negatives (None for
/// positives). An unrelated error variant fails the case at execution time;
/// `OutOfGas` can never satisfy a semantic negative (these runs use
/// gas_limit None, so it is impossible here and flagged as a defect).
fn run_case(
    name: &str,
    program: Vec<Operation>,
    state: &State,
    expect_ok: bool,
    expect_err: Option<&str>,
    note: &str,
) -> (Json, bool) {
    let fields = fields_hex(&program);
    // Bounded re-run input: measured run first (gas_limit None inside exec).
    let (outcome, detail) = match exec(state, &program) {
        Ok((_, d)) => ("ok".to_string(), d),
        Err(v) => (format!("err:{v}"), Json::Null),
    };
    let variant_ok = if expect_ok {
        expect_err.is_none() && outcome == "ok"
    } else {
        match expect_err {
            Some(v) => v != "OutOfGas" && outcome == format!("err:{v}"),
            None => outcome != "ok",
        }
    };
    // Resource/semantic separation: a gas failure must never masquerade
    // as a semantic verdict. These runs use gas_limit None, so OutOfGas
    // is impossible here; flag it as a defect if ever seen.
    let clean = !outcome.contains("OutOfGas");
    let passed = variant_ok && clean;
    let case = json!({
        "name": name,
        "operations": program,
        "fieldsHex": fields,
        "outcome": outcome,
        "expectOk": expect_ok,
        "expectErr": expect_err,
        "passed": passed,
        "detail": detail,
        "note": note,
    });
    (case, passed)
}

fn main() {
    let asc = ascending_key();
    let desc = descending_key();
    let v42 = u64_value(42);
    let v43 = u64_value(43);
    let vmax = u64_value(u64::MAX);
    let v171205 = u64_value(171205);

    let mut cases: Vec<Json> = Vec::new();
    let mut pass = true;

    // S0: empty map. Insert ascending->max, then read back from S1.
    let s0 = empty_state();
    let insert = insert_prog(asc.clone(), vmax.clone());
    let insert_fields = fields_hex(&insert);
    let s1 = match exec(&s0, &insert) {
        Ok((s, d)) => {
            cases.push(json!({
                "name": "c1-insert-ascending-max",
                "operations": insert,
                "fieldsHex": insert_fields,
                "outcome": "ok",
                "expectOk": true,
                "passed": true,
                "detail": d,
                "note": "positive insert; resulting stack top threads into S1",
            }));
            s
        }
        Err(v) => {
            pass = false;
            cases.push(json!({
                "name": "c1-insert-ascending-max",
                "operations": insert,
                "fieldsHex": insert_fields,
                "outcome": format!("err:{v}"),
                "expectOk": true,
                "passed": false,
                "detail": Json::Null,
                "note": "POSITIVE insert failed: harness or state model wrong",
            }));
            s0.clone()
        }
    };

    // C1 present read (positive) and descending/171205 second pair.
    {
        let (case, passed) = run_case(
            "c1-read-ascending-max",
            read_prog(asc.clone(), vmax.clone()),
            &s1,
            true,
            None,
            "positive present read against post-insert state",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // Second insert keeps its OWN program, field vector, and actual exec
    // outcome/detail from THAT execution (never global pass state or a
    // later read's reconstructed expectation).
    let second_insert = insert_prog(desc.clone(), v171205.clone());
    let second_fields = fields_hex(&second_insert);
    let s2 = match exec(&s1, &second_insert) {
        Ok((s, d)) => {
            cases.push(json!({
                "name": "c1-second-insert-descending-171205",
                "operations": second_insert,
                "fieldsHex": second_fields,
                "outcome": "ok",
                "expectOk": true,
                "passed": true,
                "detail": d,
                "note": "second pair populates S2; outcome asserted by following read",
            }));
            s
        }
        Err(v) => {
            pass = false;
            cases.push(json!({
                "name": "c1-second-insert-descending-171205",
                "operations": second_insert,
                "fieldsHex": second_fields,
                "outcome": format!("err:{v}"),
                "expectOk": true,
                "passed": false,
                "detail": Json::Null,
                "note": "SECOND INSERT failed: harness or state model wrong",
            }));
            s1.clone()
        }
    };
    {
        let (case, passed) = run_case(
            "c1-read-descending-171205",
            read_prog(desc.clone(), v171205.clone()),
            &s2,
            true,
            None,
            "positive present read of second pair",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // First pair must still read correctly after the second insert.
    {
        let (case, passed) = run_case(
            "c1-reread-ascending-max",
            read_prog(asc.clone(), vmax.clone()),
            &s2,
            true,
            None,
            "repeated-insert control: distinct pairs coexist",
        );
        cases.push(case);
        pass = pass && passed;
    }

    // Bounded gas-convention control on the SAME positive present-read
    // program: re-running it with `Some(measured RunningCost)` must accept
    // identically (determinism); a tiny limit must fail distinctly with
    // `OutOfGas` (resource control, never a semantic verdict). Direct
    // `cases.push` / `pass` writes only; no captured closures.
    {
        let gas_prog = read_prog(asc.clone(), vmax.clone());
        let gas_fields = fields_hex(&gas_prog);
        let measured: Option<RunningCost> = match exec(&s1, &gas_prog) {
            Ok((_, d)) => {
                serde_json::from_value(d.get("gasCost").cloned().unwrap_or(Json::Null)).ok()
            }
            Err(_) => None,
        };
        match measured {
            Some(limit) => {
                match exec_limited(&s1, &gas_prog, Some(limit)) {
                    Ok((_, d)) => {
                        cases.push(json!({
                            "name": "gas-reread-measured-limit",
                            "operations": gas_prog.clone(),
                            "fieldsHex": gas_fields.clone(),
                            "outcome": "ok",
                            "expectOk": true,
                            "passed": true,
                            "detail": d,
                            "gasControl": "measured-limit",
                            "note": "same present-read program with gas_limit Some(measured) accepts identically",
                        }));
                    }
                    Err(v) => {
                        pass = false;
                        cases.push(json!({
                            "name": "gas-reread-measured-limit",
                            "operations": gas_prog.clone(),
                            "fieldsHex": gas_fields.clone(),
                            "outcome": format!("err:{v}"),
                            "expectOk": true,
                            "passed": false,
                            "detail": Json::Null,
                            "gasControl": "measured-limit",
                            "note": "DEFECT: exact measured limit must accept (determinism)",
                        }));
                    }
                }
                match exec_limited(&s1, &gas_prog, Some(RunningCost::ZERO)) {
                    Err(v) if v == "OutOfGas" => {
                        cases.push(json!({
                            "name": "gas-tiny-limit-out-of-gas",
                            "operations": gas_prog,
                            "fieldsHex": gas_fields,
                            "outcome": "err:OutOfGas",
                            "expectOk": false,
                            "passed": true,
                            "detail": Json::Null,
                            "gasControl": "tiny-limit",
                            "note": "resource control: tiny limit yields OutOfGas, distinct from semantic rejections",
                        }));
                    }
                    Ok((_, d)) => {
                        pass = false;
                        cases.push(json!({
                            "name": "gas-tiny-limit-out-of-gas",
                            "operations": gas_prog,
                            "fieldsHex": gas_fields,
                            "outcome": "ok",
                            "expectOk": false,
                            "passed": false,
                            "detail": d,
                            "gasControl": "tiny-limit",
                            "note": "DEFECT: tiny limit must not accept; OutOfGas expected",
                        }));
                    }
                    Err(v) => {
                        pass = false;
                        cases.push(json!({
                            "name": "gas-tiny-limit-out-of-gas",
                            "operations": gas_prog,
                            "fieldsHex": gas_fields,
                            "outcome": format!("err:{v}"),
                            "expectOk": false,
                            "passed": false,
                            "detail": Json::Null,
                            "gasControl": "tiny-limit",
                            "note": "DEFECT: tiny limit must yield OutOfGas, not another variant",
                        }));
                    }
                }
            }
            None => {
                pass = false;
                cases.push(json!({
                    "name": "gas-reread-measured-limit",
                    "operations": gas_prog,
                    "fieldsHex": gas_fields,
                    "outcome": "err:MeasureFailed",
                    "expectOk": true,
                    "passed": false,
                    "detail": Json::Null,
                    "gasControl": "measured-limit",
                    "note": "DEFECT: unbounded measure run or gasCost round-trip failed",
                }));
            }
        }
    }

    // Wrong-claim control: popeq lie (claim 43, state holds 42).
    let s43base = match exec(&s0, &insert_prog(asc.clone(), v42.clone())) {
        Ok((s, _)) => s,
        Err(_) => {
            pass = false;
            s0.clone()
        }
    };
    {
        let (case, passed) = run_case(
            "c1-read-wrong-claim-43-for-42",
            read_prog(asc.clone(), v43.clone()),
            &s43base,
            false,
            Some("ReadMismatch"),
            "must reject: claimed != actual (pinned ReadMismatch)",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // Wrong-state control: honest claim 42 replayed against k=43 state.
    let s43 = match exec(&s0, &insert_prog(asc.clone(), v43.clone())) {
        Ok((s, _)) => s,
        Err(_) => {
            pass = false;
            s0.clone()
        }
    };
    {
        let (case, passed) = run_case(
            "c1-read-vs-wrong-value-state",
            read_prog(asc.clone(), v42.clone()),
            &s43,
            false,
            Some("ReadMismatch"),
            "must reject: ledger state holds 43, transcript claims 42 (pinned ReadMismatch)",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // Absent-key control: honest claim against the empty map.
    {
        let (case, passed) = run_case(
            "c1-read-vs-absent-key-state",
            read_prog(asc.clone(), v42.clone()),
            &s0,
            false,
            Some("ExpectedCell"),
            "must reject: absent key yields Null, never the claimed cell (pinned ExpectedCell)",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // Wrong-cell control: field index 1 in a one-field state.
    let wrong_cell_key = aligned(vec![(vec![1], 1)]);
    {
        let (case, passed) = run_case(
            "c1-read-wrong-cell-index-1",
            vec![
                Operation::Dup { n: 0 },
                index(Key::Value(wrong_cell_key), false),
                index(Key::Value(asc.clone()), false),
                Operation::Popeq { cached: false, result: vmax.clone() },
            ],
            &s1,
            false,
            Some("TypeError"),
            "must reject: out-of-range cell binding (pinned TypeError, never Ok)",
        );
        cases.push(case);
        pass = pass && passed;
    }
    // Wrong-order control: key index before field index.
    {
        let (case, passed) = run_case(
            "c1-read-wrong-op-order",
            vec![
                Operation::Dup { n: 0 },
                index(Key::Value(asc.clone()), false),
                index(Key::Value(cell_zero()), false),
                Operation::Popeq { cached: false, result: vmax.clone() },
            ],
            &s1,
            false,
            Some("Decode"),
            "must reject: swapped index order cannot resolve (pinned Decode, never Ok)",
        );
        cases.push(case);
        pass = pass && passed;
    }

    println!(
        "{}",
        serde_json::to_string_pretty(&json!({
            "oracle": "upstream run_program<ResultModeVerify,InMemoryDB> with INITIAL_COST_MODEL (verify-mode VM execution, not field_vec)",
            "ledgerRevision": "b3551952593f44e82308ca4802bfb849453ea199",
            "onchainVm": "midnight-onchain-vm 3.1.0",
            "gasConvention": "onchain_vm::cost_model::INITIAL_COST_MODEL, gas_limit None (measured); gasControl rows re-run Some(measured) and tiny-limit",
            "fieldEncoding": "canonical hexadecimal unsigned field elements",
            "cabolEncoder": "not imported; no CABOL-expected outputs used",
            "allPassed": pass,
            "cases": cases,
        }))
        .unwrap()
    );
    if !pass {
        std::process::exit(1);
    }
}
