(** Emit the approved family machine diagnostic protocol from backend diagnostics. *)

open Diagnostic

(** Machine-protocol span for the first located error. Stored
    [loc] columns are 0-based (canonical for the family); the family
    protocol span is 1-based, so convert [col_start + 1] /
    [max (col_start + 1) col_end]. Without the conversion every
    column-0 error failed the protocol span's [> 0] bound and was
    silently dropped (Wave P0). *)
let stderr_line diags =
  List.find_map
    (fun diagnostic ->
      match (diagnostic.severity, diagnostic.primary) with
      | Error, Some loc ->
          let column_start = loc.col_start + 1 in
          Cabol_family_evidence.Family_diagnostic_cli.stderr_line
            ~code:diagnostic.code ~line_start:loc.line_start
            ~column_start
            ~line_end:loc.line_end
            ~column_end:(max column_start loc.col_end)
      | Error, None | (Warning | Info | Hint), _ -> None)
    diags

let emit_failure ~empty_stdout diags =
  (* L18: the old [if empty_stdout then (flush stdout; print_string "")] arm
     printed an empty string — a no-op kept only for symmetry; removed. *)
  if empty_stdout then flush stdout;
  match stderr_line diags with
  | Some line ->
      prerr_string line;
      true
  | None -> (
      (* Unlocated (or otherwise unencodable) errors must never print
         empty output: fall back to the first error's rendered text. *)
      match
        List.find_opt (fun d -> d.severity = Error) diags
      with
      | None -> false
      | Some d ->
          prerr_endline (Diagnostic.to_string d);
          true)
