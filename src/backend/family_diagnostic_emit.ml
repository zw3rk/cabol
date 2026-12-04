(** Emit the approved family machine diagnostic protocol from backend diagnostics. *)

open Diagnostic

let stderr_line diags =
  List.find_map
    (fun diagnostic ->
      match (diagnostic.severity, diagnostic.primary) with
      | Error, Some loc ->
          Cabol_family_evidence.Family_diagnostic_cli.stderr_line
            ~code:diagnostic.code ~line_start:loc.line_start
            ~column_start:loc.col_start ~line_end:loc.line_end
            ~column_end:loc.col_end
      | Error, None | (Warning | Info | Hint), _ -> None)
    diags

let emit_failure ~empty_stdout diags =
  (* L18: the old [if empty_stdout then (flush stdout; print_string "")] arm
     printed an empty string — a no-op kept only for symmetry; removed. *)
  if empty_stdout then flush stdout;
  match stderr_line diags with
  | None -> false
  | Some line ->
      prerr_string line;
      true
