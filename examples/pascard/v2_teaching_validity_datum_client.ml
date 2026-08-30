(** External installed-library client for baseline public [V2_teaching].

    Constructs nullary [Validity_datum] and calls [compile_legs] — must link
    against installed [cabol.pascard] after [dune build @install]. *)

module T = Cabol_pascard.V2_teaching

let () =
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
