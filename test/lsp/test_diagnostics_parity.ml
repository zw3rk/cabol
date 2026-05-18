(** Smoke test: analyze_document surfaces the same error classes that
    [cabol compile] does — at minimum, the validator chain runs and
    doesn't crash on representative contracts. *)

let () =
  let test name path =
    let content = In_channel.with_open_text path In_channel.input_all in
    let (_prog, diags) =
      Cabol_lsp.Diagnostics.analyze_document ~filename:path content
    in
    Printf.printf "%s: %d diagnostic(s)\n" name (List.length diags);
    List.iter (fun d ->
      let r = d.Lsp.Types.Diagnostic.range in
      let sev = match d.severity with
        | Some Lsp.Types.DiagnosticSeverity.Error -> "ERROR"
        | Some Warning -> "WARN"
        | Some Information -> "INFO"
        | Some Hint -> "HINT"
        | None -> "?"
      in
      Printf.printf "  [%s] %s:%d:%d  %s\n" sev
        (Option.value d.source ~default:"?")
        (r.start.line + 1) (r.start.character + 1) d.message
    ) diags
  in
  test "well-formed (arithmetic_proper)"
    "test/contracts/arithmetic_proper.cabol";
  test "fortuna" "examples/aiken/fortuna.cabol";
  test "TALLYING-OCCURS bug (stake_validator)"
    "examples/plutarch/stake_validator.cabol";
  test "syntax error (aiken/multisig)"
    "examples/aiken/multisig.cabol"
