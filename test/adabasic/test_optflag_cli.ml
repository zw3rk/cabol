(* -O LEVEL / --no-optimize on `adabasic compile` (cost auto-research, step 2).
   The option reaches the locked FC01 route through the shared backend, so
   the emitted UPLC changes with the level. Without the option nothing
   changes: the default output is pinned by comparing with an explicit
   `-O 1` (the default level), not by a digest literal. An invalid level is
   refused in CABOL's words. *)

open OUnit2

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "ADABASIC_OPTFLAG_CLI"
let source = required "ADABASIC_OPTFLAG_SRC"

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_cli args =
  let argv = Array.of_list (cli :: args) in
  let out_c, in_c, err_c =
    Unix.open_process_args_full cli argv (Unix.environment ())
  in
  close_out in_c;
  let stdout = read_all out_c in
  let stderr = read_all err_c in
  let status = status_code (Unix.close_process_full (out_c, in_c, err_c)) in
  (status, stdout, stderr)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(* Compile the locked fixture with [extra] flags; return the UPLC bytes. *)
let compile extra =
  let out = Filename.temp_file "adabasic-optflag-" ".uplc" in
  let status, _stdout, stderr =
    run_cli ([ "compile"; source; "-o"; out ] @ extra)
  in
  let text =
    if status = 0 then Some (In_channel.with_open_bin out In_channel.input_all)
    else None
  in
  Sys.remove out;
  (status, text, stderr)

let ok extra =
  match compile extra with
  | 0, Some text, _ -> text
  | status, _, stderr ->
      assert_failure
        (Printf.sprintf "adabasic compile %s: exit %d: %s"
           (String.concat " " extra) status stderr)

let test_default_unchanged _ =
  let plain = ok [] in
  assert_bool "non-empty" (String.length plain > 0);
  assert_equal ~msg:"no option = -O 1 (the default level)" plain (ok [ "-O"; "1" ])

let test_levels_change_output _ =
  let o0 = ok [ "-O"; "0" ] and o3 = ok [ "-O"; "3" ] in
  assert_bool "-O 0 and -O 3 differ" (o0 <> o3);
  assert_bool "-O 3 is shorter than -O 0" (String.length o3 < String.length o0)

let test_no_optimize_is_o0 _ =
  assert_equal ~msg:"--no-optimize = -O 0" (ok [ "-O"; "0" ])
    (ok [ "--no-optimize" ]);
  assert_equal ~msg:"-O wins over --no-optimize" (ok [ "-O"; "3" ])
    (ok [ "--no-optimize"; "-O"; "3" ])

let test_invalid_level_refused _ =
  let status, text, stderr = compile [ "-O"; "9" ] in
  assert_bool "non-zero exit" (status <> 0);
  assert_equal ~msg:"no output" None text;
  assert_bool ("CABOL wording in: " ^ stderr)
    (contains stderr "Invalid optimization level: 9 (valid: 0-3)");
  let status, _, stderr = compile [ "-O" ] in
  assert_bool "missing level refused" (status <> 0);
  assert_bool ("needs an argument: " ^ stderr)
    (contains stderr "needs an argument")

let () =
  run_test_tt_main
    ("adabasic optflag cli"
     >::: [ "default unchanged" >:: test_default_unchanged;
            "levels change output" >:: test_levels_change_output;
            "--no-optimize is -O 0" >:: test_no_optimize_is_o0;
            "invalid level refused" >:: test_invalid_level_refused ])
