(** Cost-trace driver: UPLC program + Data argument -> trace JSON.

    Usage: cost-trace PROG.uplc --arg '(con data ...)'
    Prints one JSON object on stdout (see [Eval_cost.yojson_of_trace]
    plus the applied argument count). The outcome field records unit,
    check, unsupported, or value results; parse and file errors exit
    nonzero on stderr. This is the observational backend of
    [scripts/cost/attribute.py]; costing itself happens there. *)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      really_input_string ic n)

let () =
  let arg = ref None in
  let prog = ref None in
  let i = ref 1 in
  while !i < Array.length Sys.argv do
    (match Sys.argv.(!i) with
    | "--arg" ->
        incr i;
        if !i >= Array.length Sys.argv then (
          prerr_endline "cost-trace: --arg needs a value";
          exit 2);
        arg := Some Sys.argv.(!i)
    | s when String.length s > 0 && s.[0] = '-' ->
        prerr_endline ("cost-trace: unknown option " ^ s);
        exit 2
    | s -> (
        match !prog with
        | None -> prog := Some s
        | Some _ ->
            prerr_endline "cost-trace: one program file expected";
            exit 2));
    incr i
  done;
  let prog_path =
    match !prog with
    | None ->
        prerr_endline "cost-trace: usage: cost-trace PROG.uplc --arg TERM";
        exit 2
    | Some p -> p
  in
  let arg_text =
    match !arg with
    | None ->
        prerr_endline "cost-trace: usage: cost-trace PROG.uplc --arg TERM";
        exit 2
    | Some a -> a
  in
  let program =
    try Uplc_text.parse_program_text (read_file prog_path) with
    | Uplc_text.Parse_error msg ->
        prerr_endline ("cost-trace: program parse error: " ^ msg);
        exit 2
    | Sys_error msg ->
        prerr_endline ("cost-trace: " ^ msg);
        exit 2
  in
  let argument =
    try Uplc_text.parse_arg_text arg_text with
    | Uplc_text.Parse_error msg ->
        prerr_endline ("cost-trace: argument parse error: " ^ msg);
        exit 2
  in
  let trace = Cabol_backend.Eval_cost.run_program program [ argument ] in
  let json =
    match Cabol_backend.Eval_cost.yojson_of_trace trace with
    | `Assoc fields -> `Assoc (("args", `Int 1) :: fields)
    | other -> other
  in
  print_string (Yojson.Safe.to_string json);
  print_newline ()
