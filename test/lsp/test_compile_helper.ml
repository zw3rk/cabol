(** Smoke test for [Compile_helper.compile_to_uplc] — the engine
    behind the LSP's [cabol.compileToUplc] executeCommand. *)

let () =
  let test name path =
    let content = In_channel.with_open_text path In_channel.input_all in
    Printf.printf "=== %s (%s) ===\n" name path;
    match Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content with
    | Ok { uplc; sourcemap } ->
      Printf.printf "  uplc: %d bytes (preview: %s%s)\n"
        (String.length uplc)
        (String.sub uplc 0 (min 60 (String.length uplc)))
        (if String.length uplc > 60 then "..." else "");
      Printf.printf "  sourcemap: %d bytes\n" (String.length sourcemap)
    | Error err ->
      let stage, msg = match err with
        | Cabol_lsp.Compile_helper.Parse_error pe ->
          "parse",
          Printf.sprintf "%s:%d:%d %s" pe.filename pe.line pe.column pe.message
        | Cabol_lsp.Compile_helper.Cps_error m -> "cps", m
        | Cabol_lsp.Compile_helper.Codegen_error m -> "codegen", m
      in
      Printf.printf "  Error (%s): %s\n" stage
        (String.sub msg 0 (min 100 (String.length msg)))
  in
  test "arithmetic_proper (clean)"
    "test/contracts/arithmetic_proper.cabol";
  test "fortuna" "examples/aiken/fortuna.cabol";
  test "stake_validator (CPS error expected)"
    "examples/plutarch/stake_validator.cabol"
