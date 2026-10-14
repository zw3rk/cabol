use cabol_midnight_proof_adapter::{
    AppError, ProveAndVerifyArgs, SELECTED_LEDGER_LINE, SELECTED_SOURCE_REF,
    SELECTED_ZKIR_VERSION, TARGET, emit_error, prove_and_verify,
};
use std::path::PathBuf;

const LONG_VERSION: &str = concat!(
    env!("CARGO_PKG_VERSION"),
    "\npinned upstream snapshot\nselectedSourceRef: ",
    "b3551952593f44e82308ca4802bfb849453ea199",
    "\nselectedZkirVersion: 2.1.0",
    "\nselectedLedgerLine: 8",
    "\ntarget: MIDNIGHT-ZKIR-V1"
);

fn version_text() -> String {
    let _ = (
        SELECTED_SOURCE_REF,
        SELECTED_ZKIR_VERSION,
        SELECTED_LEDGER_LINE,
        TARGET,
    );
    format!("cabol-midnight-proof-adapter {LONG_VERSION}\n")
}

#[tokio::main]
async fn main() {
    std::panic::set_hook(Box::new(|_| {}));

    let argv: Vec<String> = std::env::args().collect();
    match argv.get(1).map(String::as_str) {
        Some("--version") | Some("-V") => {
            print!("{}", version_text());
        }
        Some("prove-map-and-verify") => {
            if argv.len() != 6 {
                emit_error(&AppError::invalid_cli());
                std::process::exit(2);
            }
            let args = cabol_midnight_proof_adapter::map_adapter::ProveMapAndVerifyArgs {
                request: PathBuf::from(&argv[2]),
                proof_artifacts: PathBuf::from(&argv[3]),
                proof_output: PathBuf::from(&argv[4]),
                verification_output: PathBuf::from(&argv[5]),
            };
            match tokio::spawn(cabol_midnight_proof_adapter::map_adapter::prove_map_and_verify(
                args,
            ))
            .await
            {
                Ok(Ok(())) => {}
                Ok(Err(error)) => {
                    emit_error(&error);
                    std::process::exit(1);
                }
                Err(_) => {
                    emit_error(&AppError::internal_panic());
                    std::process::exit(1);
                }
            }
        }
        Some("prove-and-verify") => {
            if argv.len() != 7 {
                emit_error(&AppError::invalid_cli());
                std::process::exit(2);
            }
            let args = ProveAndVerifyArgs {
                midnight_abi: PathBuf::from(&argv[2]),
                proof_artifacts: PathBuf::from(&argv[3]),
                replay_input: PathBuf::from(&argv[4]),
                proof_output: PathBuf::from(&argv[5]),
                verification_output: PathBuf::from(&argv[6]),
            };
            match tokio::spawn(prove_and_verify(args)).await {
                Ok(Ok(())) => {}
                Ok(Err(error)) => {
                    emit_error(&error);
                    std::process::exit(1);
                }
                Err(_) => {
                    emit_error(&AppError::internal_panic());
                    std::process::exit(1);
                }
            }
        }
        _ => {
            emit_error(&AppError::invalid_cli());
            std::process::exit(2);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn version_output_reports_package_identity() {
        let text = version_text();
        assert!(text.starts_with("cabol-midnight-proof-adapter 0.7.0\n"));
        assert!(text.contains("selectedSourceRef: b3551952593f44e82308ca4802bfb849453ea199"));
        assert!(text.contains("selectedZkirVersion: 2.1.0"));
    }
}
