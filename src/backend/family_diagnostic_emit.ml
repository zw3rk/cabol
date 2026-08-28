(** Emit the approved family machine diagnostic protocol from backend diagnostics. *)

open Diagnostic

let stderr_line diags =
  match
    List.find_opt
      (fun diagnostic -> diagnostic.severity = Error)
      diags
  with
  | None -> None
  | Some diagnostic -> (
      match diagnostic.primary with
      | None -> None
      | Some loc ->
          Cabol_family_evidence.Family_diagnostic_cli.stderr_line
            ~code:diagnostic.code ~line_start:loc.line_start
            ~column_start:loc.col_start ~line_end:loc.line_end
            ~column_end:loc.col_end)

let emit_failure ~empty_stdout diags =
  if empty_stdout then (
    flush stdout;
    print_string "")
  else ();
  match stderr_line diags with
  | None -> false
  | Some line ->
      prerr_string line;
      true
