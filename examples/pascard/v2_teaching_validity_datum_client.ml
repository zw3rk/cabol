(** External installed-library client for baseline public [V2_teaching].

    Constructs nullary [Validity_datum] and calls [compile_legs], and probes the
    full 4c769 inferred surface ([P], [R], [RSS], [extract_legs], [hex_bytes])
    — must link against installed [cabol.pascard] after [dune build @install]. *)

module T = Cabol_pascard.V2_teaching

(* Compile-time / link probe: inferred 4c769 aliases must remain installed. *)
module Probe_P = T.P
module Probe_R = T.R
module Probe_RSS = T.RSS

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
  (* Touch [R]/[RSS] so the aliases are load-bearing at link time. *)
  let (_ : Cabol_backend.Compile.compile_outcome) =
    if false then Probe_R.compile_accept_all ()
    else
      Probe_RSS.compile_datum_deadline_signers ~signers:[] ()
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
