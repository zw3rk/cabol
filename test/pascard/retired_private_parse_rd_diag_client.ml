(* Negative installed-tree client for the retired structured RD parser CMI. *)

let () =
  match
    Cabol_pascard__Parse_rd_diag.of_string
      "program Legacy\nparams ctx\naccept\n"
  with
  | Ok _ -> print_endline "private-parse-rd-diag-ok"
  | Error error ->
      prerr_endline (Cabol_pascard__Parse_diag.to_string error);
      exit 1
