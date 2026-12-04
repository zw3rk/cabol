// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0

use base_crypto::time::Timestamp;
use ledger::error::MalformedTransaction;
use ledger::structure::{LedgerState, ProofMarker, Transaction};
use ledger::verify::{ProofVerificationMode, WellFormedStrictness};
use serialize::tagged_deserialize;
use std::fs::File;
use std::io::Read;
use std::path::Path;
use std::process::ExitCode;
use std::str::FromStr;
use storage::db::InMemoryDB;
use transient_crypto::commitment::PureGeneratorPedersen;

const SOURCE_REVISION: &str = "615be91b079ed8df4026c1fd75352ea6d49de1a4";
const FORMAT: &str = "cabol-midnight-native-verification";
const MAX_STATE_BYTES: u64 = 128 * 1024 * 1024;
const MAX_TRANSACTION_BYTES: u64 = 64 * 1024 * 1024;

type NativeTransaction = Transaction<(), ProofMarker, PureGeneratorPedersen, InMemoryDB>;
type NativeLedgerState = LedgerState<InMemoryDB>;

fn emit_error(reason: &'static str, contract_call_count: Option<usize>) -> i32 {
    match contract_call_count {
        Some(count) => println!(
            "{{\"format\":\"{FORMAT}\",\"version\":1,\"sourceRevision\":\"{SOURCE_REVISION}\",\"status\":\"error\",\"reason\":\"{reason}\",\"contractCallCount\":{count}}}"
        ),
        None => println!(
            "{{\"format\":\"{FORMAT}\",\"version\":1,\"sourceRevision\":\"{SOURCE_REVISION}\",\"status\":\"error\",\"reason\":\"{reason}\"}}"
        ),
    }
    2
}

fn read_capped(path: &str, cap: u64, failure: &'static str) -> Result<Vec<u8>, &'static str> {
    let file = File::open(Path::new(path)).map_err(|_| failure)?;
    if file.metadata().map_err(|_| failure)?.len() > cap {
        return Err(failure);
    }
    let mut bytes = Vec::new();
    file.take(cap + 1)
        .read_to_end(&mut bytes)
        .map_err(|_| failure)?;
    if bytes.len() as u64 > cap {
        return Err(failure);
    }
    Ok(bytes)
}

fn deserialize<T: serialize::Deserializable + serialize::Tagged>(bytes: &[u8]) -> Result<T, ()> {
    tagged_deserialize(bytes).map_err(|_| ())
}

fn run(args: &[String]) -> i32 {
    if args.len() == 1 && args[0] == "--version" {
        println!(
            "{{\"format\":\"{FORMAT}\",\"version\":1,\"sourceRevision\":\"{SOURCE_REVISION}\",\"status\":\"identity\",\"ledgerVersion\":\"8.0.3\",\"proofVerifying\":true}}"
        );
        return 0;
    }
    if args.len() != 3 {
        return emit_error("invalid-arguments", None);
    }

    let timestamp = match u64::from_str(&args[2]) {
        Ok(seconds) => Timestamp::from_secs(seconds),
        Err(_) => return emit_error("invalid-timestamp", None),
    };
    let state_bytes = match read_capped(&args[0], MAX_STATE_BYTES, "state-input") {
        Ok(bytes) => bytes,
        Err(reason) => return emit_error(reason, None),
    };
    let tx_bytes = match read_capped(&args[1], MAX_TRANSACTION_BYTES, "transaction-input") {
        Ok(bytes) => bytes,
        Err(reason) => return emit_error(reason, None),
    };
    let state: NativeLedgerState = match deserialize(&state_bytes) {
        Ok(value) => value,
        Err(()) => return emit_error("state-deserialization", None),
    };
    let tx: NativeTransaction = match deserialize(&tx_bytes) {
        Ok(value) => value,
        Err(()) => return emit_error("transaction-deserialization", None),
    };

    let contract_call_count = tx.calls().count();
    if contract_call_count == 0 {
        return emit_error("transaction-has-no-contract-call", Some(0));
    }

    let mut strictness = WellFormedStrictness::default();
    strictness.enforce_balancing = false;
    strictness.verify_native_proofs = true;
    strictness.verify_contract_proofs = true;
    strictness.verify_signatures = false;
    strictness.enforce_limits = true;
    strictness.proof_verification_mode = ProofVerificationMode::Real;
    match tx.well_formed(&state, strictness, timestamp) {
        Ok(verified) => {
            let verified_contract_calls = verified.calls().count();
            println!(
                "{{\"format\":\"{FORMAT}\",\"version\":1,\"sourceRevision\":\"{SOURCE_REVISION}\",\"status\":\"verified\",\"contractProofsVerified\":{verified_contract_calls}}}"
            );
            0
        }
        Err(MalformedTransaction::InvalidProof(_)) => {
            println!(
                "{{\"format\":\"{FORMAT}\",\"version\":1,\"sourceRevision\":\"{SOURCE_REVISION}\",\"status\":\"rejected\",\"reason\":\"invalid-proof\",\"contractCallCount\":{contract_call_count}}}"
            );
            1
        }
        Err(_) => emit_error("malformed-transaction", Some(contract_call_count)),
    }
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    ExitCode::from(run(&args) as u8)
}

