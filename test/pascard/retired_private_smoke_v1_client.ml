(* Negative installed-tree client. The retired v1 compiler must not compile
   or link through the installed [.private] directory. *)

let source =
  "program Legacy\n\
   params ctx\n\
   purpose spending\n\
   require-tx-signed-by beneficiary\n\
   accept\n"

let () =
  let outcome = Cabol_pascard__Smoke.compile_source_v1 source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some _ -> print_endline "private-v1-artifacts"
  | None -> exit 1
