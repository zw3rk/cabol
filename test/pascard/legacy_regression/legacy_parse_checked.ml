(** Test-only RD diagnostic arbitration over the product Menhir parser.

    RD never admits a program after Menhir rejects it. It only replaces an
    unexpected-character diagnostic with the more specific RD diagnostic for
    legacy line input. *)

let of_string_detailed ?(filename = "<input>") source =
  match Parse_checked.menhir_of_string_detailed ~filename source with
  | Ok _ as ok -> ok
  | Error menhir_error as error ->
      if
        (not (String.equal menhir_error.Parse_diag.code "PASC-E1001"))
        || Parse_rd.source_has_begin_kw source
      then error
      else
        match Parse_rd_diag.of_string source with
        | Ok _ -> error
        | Error rd_error ->
            if
              String.trim rd_error.Parse_diag.filename = ""
              || String.equal rd_error.Parse_diag.filename "<input>"
            then Error { rd_error with Parse_diag.filename }
            else Error rd_error
