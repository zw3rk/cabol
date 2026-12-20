(** Standalone [spada] CLI: [spada parse|check <file> [--json]].
    Executable-only deps ([unix]/[yojson]) live here so [cabol.spada]
    stays browser-clean. *)
module D = Cabol_backend.Diagnostic

let read_file path =
  try In_channel.with_open_bin path In_channel.input_all
  with Sys_error msg ->
    Printf.eprintf "spada: cannot read %s: %s\n%!" path msg;
    exit 1

let diag_json (d : D.t) =
  let loc_json =
    match d.D.primary with
    | None -> `Null
    | Some l ->
        `Assoc
          [ ("filename", `String l.D.filename);
            ("line_start", `Int l.D.line_start);
            ("line_end", `Int l.D.line_end);
            ("col_start", `Int l.D.col_start);
            ("col_end", `Int l.D.col_end) ]
  in
  `Assoc
    [ ("code", `String d.D.code);
      ("severity", `String (D.string_of_severity d.D.severity));
      ("message", `String d.D.message);
      ("primary", loc_json) ]

let print_diags json ds =
  if json then
    print_endline
      (Yojson.Safe.to_string (`List (List.map diag_json ds)))
  else
    List.iter (fun d -> print_endline (D.to_string d)) ds

let () =
  let argv = Array.to_list Sys.argv in
  let json = List.mem "--json" argv in
  let args = List.filter (fun a -> a <> "--json") argv in
  match args with
  | [ _; "parse"; path ] ->
      let source = read_file path in
      (match Cabol_spada.Spada.parse_source ~path source with
       | Error ds -> print_diags json ds; exit 1
       | Ok pkg ->
           let text = Cabol_spada.Spada.Pp.to_string pkg in
           if json then
             print_endline
               (Yojson.Safe.to_string
                  (`Assoc [ ("ok", `Bool true); ("pretty", `String text) ]))
           else print_string text)
  | [ _; "check"; path ] ->
      let source = read_file path in
      let ds, _ck = Cabol_spada.Spada.check_source ~path source in
      let fds =
        match Cabol_spada.Spada.parse_source ~path source with
        | Error _ -> []
        | Ok _ ->
            (match Cabol_spada.Spada.check_source ~path source with
             | _, Some ck -> Cabol_spada.Spada.flow_program ck
             | _, None -> [])
      in
      let all = ds @ fds in
      print_diags json all;
      if D.has_error all then exit 1 else if not json then print_endline "ok"
  | [ _; "parse" ] | [ _; "check" ] ->
      prerr_endline "usage: spada (parse|check) <file> [--json]";
      exit 2
  | _ ->
      prerr_endline "usage: spada (parse|check) <file> [--json]";
      exit 2
