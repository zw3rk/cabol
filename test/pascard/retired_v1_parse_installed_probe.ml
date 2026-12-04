(* Negative installed-API probe for remaining v1 / Parse seams (Sol 2026-09-02).

   After the repair this file must fail to compile against installed
   [cabol.pascard] in both bytecode and native mode. The focused suite
   asserts that failure. Do not "fix" this probe by restoring retired
   symbols. *)

module P = Cabol_pascard.Pascard

let _ = P.compile_source_v1

let _ = P.compile_file_v1

let _ = P.compile_surface_claim_when

let _ = P.eval_surface_claim_when

let _ = P.Parse.of_string

let _ = P.Parse.of_file

let _ = P.Parse.menhir_of_string

let _ = Cabol_pascard.Parse.of_string

let _ = Cabol_pascard.Parse.of_file

let _ = Cabol_pascard.Parse.menhir_of_string

let () =
  let _ =
    P.compile_source_v1 "program Legacy\nparams ctx\nrequire-tx-signed-by ben\naccept\n"
  in
  let _ = P.Parse.menhir_of_string "program Legacy\nparams ctx\naccept\n" in
  let _ =
    Cabol_pascard.Parse.menhir_of_string "program Legacy\nparams ctx\naccept\n"
  in
  print_endline "retired v1/Parse symbols unexpectedly compiled"
