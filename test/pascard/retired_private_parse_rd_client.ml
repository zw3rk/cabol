(* Negative installed-tree client for the retired RD parser CMI. *)

let () =
  match Cabol_pascard__Parse_rd.of_string "program Legacy\nparams ctx\naccept\n" with
  | Ok _ -> print_endline "private-parse-rd-ok"
  | Error message ->
      prerr_endline message;
      exit 1
