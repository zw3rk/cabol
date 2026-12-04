(* Negative installed-tree client (lane 88 r26). The retired host-IR
   compile entries must not compile or link through the installed
   [cabol.pascard] package: [Pascard.Ast]/[Lower]/[Script_record]/
   [Datum_bound]/[Pretty] left the installed library with the retired
   host-IR surface, and [compile_program*] went with them. *)

let program = Pascard.Ast.Accept

let operand = Pascard.Lower.Op_none

let () =
  ignore (Pascard.Pretty.of_program program);
  ignore (Pascard.Datum_bound.compile_with operand);
  let out =
    Pascard.compile_program_with_source ~filename:"retired.pascard"
      ~output_file:"retired.uplc" ~source:"program Retired;\nbegin\naccept\nend.\n"
      program
  in
  (match out.Cabol_backend.Compile.artifacts with
  | Some _ -> print_endline "retired-host-ir-artifacts"
  | None -> exit 1)
