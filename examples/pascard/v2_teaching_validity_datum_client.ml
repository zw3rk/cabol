(** External installed-library client for baseline public [V2_teaching].

    Constructs nullary [Validity_datum] and calls [compile_legs], and probes
    [P], [R], [extract_legs], and [hex_bytes] against installed
    [cabol.pascard] after [dune build @install]. *)

module T = Cabol_pascard.V2_teaching

module Probe_P = T.P
module Probe_R = T.R

let () =
  (match T.hex_bytes "00" with
  | Some b when Bytes.length b = 1 -> ()
  | _ ->
      prerr_endline "v2_teaching.hex_bytes probe failed";
      exit 1);
  (match T.extract_legs ([] : Probe_P.v2_statement list) with
  | Error _ -> ()
  | Ok _ ->
      prerr_endline "v2_teaching.extract_legs [] should Error";
      exit 1);
  let (_ : Cabol_backend.Compile.compile_outcome) =
    if false then Probe_R.compile_accept_all ()
    else T.compile_legs [ T.Validity_datum ]
  in
  match T.compile_legs [ T.Validity_datum ] with
  | { Cabol_backend.Compile.artifacts = Some _; _ } ->
      print_endline "v2_teaching.Validity_datum compile_legs ok"
  | { diagnostics; _ } ->
      List.iter
        (fun d ->
          prerr_endline (Cabol_backend.Diagnostic.to_string d))
        diagnostics;
      prerr_endline "v2_teaching.Validity_datum compile_legs failed";
      exit 1
