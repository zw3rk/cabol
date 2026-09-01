(** Test-only structured RD / line-oriented parse seam (PASC-0).

    Not installed. Returns [Parse_diag.t] with real line spans. Shares the
    single {!Parse_rd_core} authority with the public string [Parse_rd].
    Structured adapter owns spans via [~text] / [~filename] / [~code]. *)

include Parse_rd_core.Make (struct
  type t = Parse_diag.t

  let fail ?(filename = "<input>") ?(code = "PC-PARSE") ?line ?text msg =
    match line with
    | None -> Parse_diag.io_error ~filename msg
    | Some n ->
        let span =
          match text with
          | Some t when String.length t > 0 -> t
          | _ -> msg
        in
        let col_end = max 2 (String.length span + 1) in
        {
          Parse_diag.code;
          message = msg;
          filename;
          line_start = n;
          line_end = n;
          col_start = 1;
          col_end;
        }

  let io ~filename msg = Parse_diag.io_error ~filename msg
end)
