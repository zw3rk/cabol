open Test_spec

type options = {
  file : string;
  cases : int;
  seed : int64;
  max_shrinks : int;
  level : Cabol_common.Optimization_level.t option;
  pluc : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

let default_seed = 42L

let usage_line tool =
  Printf.sprintf
    "Usage: %s test FILE [--cases N] [--seed N] [--max-shrinks N] \
     [--unchecked[=CLASS,...] | --checked=CLASS|all] [-O LEVEL | --no-optimize] [--pluc]"
    tool

let value_options = [ "--cases"; "--seed"; "--max-shrinks"; "-O" ]

let parse_int_opt name s =
  match int_of_string_opt s with
  | Some n -> Ok n
  | None -> Error (Printf.sprintf "%s expects an integer, got %S" name s)

let parse_args ~tool args =
  match
    Cabol_common.Check_policy.consume ~tool:(tool ^ " test")
      ~value_options args
  with
  | Error status -> Error status
  | Ok (check_cli, args) -> (
      match Cabol_common.Cli_common.partition ~value_options args with
      | Error msg ->
          prerr_endline msg;
          Error 2
      | Ok p -> (
          let known name =
            List.mem name
              [ "--cases"; "--seed"; "--max-shrinks"; "-O"; "-O0"; "-O1"; "-O2";
                "-O3"; "--no-optimize"; "--pluc" ]
          in
          let bad_int =
            List.find_map
              (fun opt ->
                match Cabol_common.Cli_common.last_opt opt p with
                | None -> None
                | Some s -> (
                    match parse_int_opt opt s with
                    | Ok _ -> None
                    | Error e -> Some e))
              [ "--cases"; "--seed"; "--max-shrinks" ]
          in
          match (List.find_opt (fun (n, _) -> not (known n)) p.options, bad_int) with
          | Some (unknown, _), _ ->
              prerr_endline (Printf.sprintf "%s test: unknown flag %S" tool unknown);
              prerr_endline (usage_line tool);
              Error 2
          | _, Some msg ->
              prerr_endline (Printf.sprintf "%s test: %s" tool msg);
              Error 2
          | _, None -> (
              match
                ( Cabol_common.Cli_common.single_file p,
                  Cabol_common.Cli_common.level_of_options p.options )
              with
              | Error msg, _ ->
                  prerr_endline (Printf.sprintf "%s test: %s" tool msg);
                  prerr_endline (usage_line tool);
                  Error 2
              | _, Error msg ->
                  prerr_endline msg;
                  Error 2
              | Ok file, Ok level ->
                  let int_of opt ~default =
                    match Cabol_common.Cli_common.last_opt opt p with
                    | None -> default
                    | Some s -> (
                        match int_of_string_opt s with Some n -> n | None -> default)
                  in
                  let seed =
                    match Cabol_common.Cli_common.last_opt "--seed" p with
                    | None -> default_seed
                    | Some s -> (
                        match Int64.of_string_opt s with
                        | Some v -> v
                        | None -> (
                            match int_of_string_opt s with
                            | Some n -> Int64.of_int n
                            | None -> default_seed))
                  in
                  let cases = int_of "--cases" ~default:100 in
                  let max_shrinks = int_of "--max-shrinks" ~default:500 in
                  if cases < 0 || max_shrinks < 0 then (
                    prerr_endline
                      (Printf.sprintf
                         "%s test: --cases/--max-shrinks must be non-negative" tool);
                    Error 2)
                  else
                    Ok
                      {
                        file;
                        cases;
                        seed;
                        max_shrinks;
                        level;
                        pluc = Cabol_common.Cli_common.opt_present "--pluc" p;
                        check_cli;
                      })) )

let strip_source lang source =
  match extract lang source with
  | Ok (stripped, _) -> Ok stripped
  | Error e -> Error e

let read_file path =
  try
    let ic = open_in_bin path in
    Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
        Ok (really_input_string ic (in_channel_length ic)))
  with Sys_error msg -> Error msg

let run_with_compile ~tool lang opts ~compile =
  match read_file opts.file with
  | Error msg ->
      prerr_endline (Printf.sprintf "%s test: %s" tool msg);
      2
  | Ok source -> (
      match extract lang source with
      | Error msg ->
          prerr_endline (Printf.sprintf "%s test: %s" tool msg);
          2
      | Ok (stripped, spec) ->
          if not (has_tests spec) then (
            prerr_endline
              (Printf.sprintf "%s test: no inline tests in %s" tool opts.file);
            2)
          else
            match compile opts.level opts.check_cli stripped with
            | None -> 1
            | Some arts ->
                let cfg : Test_runner.config =
                  {
                    cases = opts.cases;
                    seed = opts.seed;
                    max_shrinks = opts.max_shrinks;
                    pluc = opts.pluc;
                  }
                in
                let res = Test_runner.run lang arts spec cfg in
                List.iter print_endline (Test_runner.summary_lines lang cfg res);
                if res.cases_failed = 0 then 0 else 1)


let with_stripped_file lang ~path ~f =
  match read_file path with
  | Error _ -> Ok (f path)
  | Ok source -> (
      match extract lang source with
      | Error e -> Error e
      | Ok (stripped, spec) ->
          if not (has_tests spec) then Ok (f path)
          else begin
            let dir = Filename.dirname path in
            let base = Filename.basename path in
            (* O_EXCL create: never follow a pre-planted symlink at the
               predictable temp name (would clobber its target). *)
            let rec create_tmp attempt =
              let suffix =
                if attempt = 0 then "" else Printf.sprintf "-%d" attempt
              in
              let candidate =
                Filename.concat dir
                  (Printf.sprintf ".teststrip-%d%s-%s" (Unix.getpid ()) suffix base)
              in
              match
                (try
                   Some
                     (Unix.openfile candidate
                        [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
                        0o600)
                 with Unix.Unix_error (Unix.EEXIST, _, _) -> None)
              with
              | Some fd -> (candidate, fd)
              | None ->
                  if attempt >= 100 then
                    failwith "cabol test: cannot create temp file"
                  else create_tmp (attempt + 1)
            in
            let tmp, tmp_fd = create_tmp 0 in
            let oc = Unix.out_channel_of_descr tmp_fd in
            output_string oc stripped;
            close_out oc;
            Fun.protect
              ~finally:(fun () -> if Sys.file_exists tmp then Sys.remove tmp)
              (fun () -> Ok (f tmp))
          end)
