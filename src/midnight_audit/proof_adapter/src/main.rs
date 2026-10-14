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

/// Expected argument count (including the binary) per subcommand. The frozen
/// v1 `prove-and-verify` (7) and the check-only `prove-map-and-verify` (6)
/// counts are preserved; the paired SDK command takes two extra paths (8).
fn cli_arity(command: &str) -> Option<usize> {
    match command {
        "prove-map-and-verify" => Some(6),
        "prove-map-sdk-and-verify" => Some(8),
        "prove-and-verify" => Some(7),
        _ => None,
    }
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
            if argv.len() != cli_arity("prove-map-and-verify").expect("arity is enrolled") {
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
        Some("prove-map-sdk-and-verify") => {
            if argv.len() != cli_arity("prove-map-sdk-and-verify").expect("arity is enrolled") {
                emit_error(&AppError::invalid_cli());
                std::process::exit(2);
            }
            let args =
                cabol_midnight_proof_adapter::map_adapter::ProveMapSdkAndVerifyArgs {
                    request: PathBuf::from(&argv[2]),
                    proof_artifacts: PathBuf::from(&argv[3]),
                    sdk_prove_body: PathBuf::from(&argv[4]),
                    sdk_prove_response: PathBuf::from(&argv[5]),
                    proof_output: PathBuf::from(&argv[6]),
                    verification_output: PathBuf::from(&argv[7]),
                };
            match tokio::spawn(
                cabol_midnight_proof_adapter::map_adapter::prove_map_sdk_and_verify(args),
            )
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
            if argv.len() != cli_arity("prove-and-verify").expect("arity is enrolled") {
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

    #[test]
    fn cli_arities_preserve_frozen_counts_and_add_sdk_pair() {
        // The frozen v1 and check-only counts are unchanged; the paired SDK
        // command takes exactly the two extra capture paths.
        assert_eq!(cli_arity("prove-and-verify"), Some(7));
        assert_eq!(cli_arity("prove-map-and-verify"), Some(6));
        assert_eq!(cli_arity("prove-map-sdk-and-verify"), Some(8));
        assert_eq!(cli_arity("prove-map"), None);
        assert_eq!(cli_arity("--version"), None);
    }
}
