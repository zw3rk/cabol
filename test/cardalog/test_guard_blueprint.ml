(* Guard-flags CLI regression (review round 1, F8): the product route
   emits a CIP-57 blueprint annotated with the effective check policy;
   other lowerers keep refusing unchecked classes. *)

open OUnit2

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root
    "_build/default/src/cardalog/cardalog_main.exe"

let fixture =
  Filename.concat project_root
    "test/family/locked_fc01/family_vesting_claim.clog"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let read_file path = In_channel.with_open_bin path In_channel.input_all

let run_cli argv =
  skip_if
    (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  skip_if
    (Sys.command "command -v pluc >/dev/null 2>&1" <> 0)
    "pluc not on PATH";
  let err_path = Filename.temp_file "guard-blueprint" ".stderr" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process cardalog_exe argv Unix.stdin Unix.stdout
          (Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ]
             0o600)
      in
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file err_path))

let test_blueprint_records_policy _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "fix.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "fix.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let uplc = Filename.concat dir "fix.uplc" in
      let blueprint = Filename.concat dir "fix.blueprint.json" in
      let code, _ =
        run_cli
          [| cardalog_exe; "compile"; fixture; "-o"; uplc;
             "--unchecked=purpose"; "--blueprint"; blueprint |]
      in
      assert_equal ~printer:string_of_int 0 code;
      let json = Yojson.Safe.from_file blueprint in
      let open Yojson.Safe.Util in
      assert_equal
        ~printer:(fun names -> String.concat "," names)
        [ "purpose" ]
        (List.map to_string (to_list (member "unchecked" json)));
      let validators = to_list (member "validators" json) in
      assert_equal ~printer:string_of_int 1 (List.length validators);
      let validator = List.hd validators in
      assert_bool "compiledCode" (to_string (member "compiledCode" validator) <> "");
      assert_bool "buildFingerprint"
        (to_string (member "buildFingerprint" json) <> ""))

let test_blueprint_all_on _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "on.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "on.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let uplc = Filename.concat dir "on.uplc" in
      let blueprint = Filename.concat dir "on.blueprint.json" in
      let code, _ =
        run_cli
          [| cardalog_exe; "compile"; fixture; "-o"; uplc; "--blueprint";
             blueprint |]
      in
      assert_equal ~printer:string_of_int 0 code;
      let json = Yojson.Safe.from_file blueprint in
      let open Yojson.Safe.Util in
      assert_equal ~printer:(fun s -> s) "null"
        (Yojson.Safe.to_string (member "unchecked" json)))

let test_blueprint_refusal _ =
  let dir = Filename.temp_file "guard-blueprint" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "other.clog") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "other.uplc") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "other.blueprint.json") with
      | Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let src = Filename.concat dir "other.clog" in
      let oc = open_out src in
      Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
          output_string oc ":- unchecked(purpose).\n");
      let uplc = Filename.concat dir "other.uplc" in
      let blueprint = Filename.concat dir "other.blueprint.json" in
      let code, stderr =
        run_cli
          [| cardalog_exe; "compile"; src; "-o"; uplc; "--blueprint";
             blueprint |]
      in
      assert_bool "refused" (code <> 0);
      assert_bool "code" (contains stderr "CLOG-E2840");
      assert_bool "refusal" (contains stderr "refuses unchecked check classes");
      assert_bool "route" (contains stderr "surface");
      assert_bool "no blueprint" (not (Sys.file_exists blueprint)))

(* Lane 67r3 N8(i): TxInfo-envelope flat-encoding regression guard. r1 B1
   (the gate-body duplication that pluc refused to flat-encode at -O0/-O1)
   escaped every gate because no shipped test compiled the locked fixture
   at -O0/-O1 and flat-encoded the result. This test compiles the locked
   FC01 fixture (read-only; never edited) and one boundary_id vesting
   variant at -O0, -O1, -O2 and default with --blueprint, and asserts that
   flat bytes (via the fixed pluc), the double-CBOR blueprint coherence,
   and the blueprint file are produced. It also asserts the pluc nesting
   headroom measured with the r2 reviewer's wrap probe: the artifact
   wrapped in N extra [(lam z BODY) (con integer 1)] layers must still
   flat-encode. Floors were pinned at the lane-67 values (O0: 1, O1: 12,
   O2: 169, default: 337); lane 71 landed the DEBT recipe that skips the
   duplicate gate walk, so the floors are re-pinned at the new measured
   minima over both sources (O0: 85, O1: 96, O2: 232, default: 371).
   Lane 71r4 (review r3 N1): CU-125 is now the thinnest tracked locked
   program, so it is covered as a third source with its own floor row
   (default: 327, O0: 11, O1: 19, O2: 171) instead of lowering the
   shared floors. Lane 91 r7 re-pins the CU-125 row to (327, 6, 14,
   171): the E3013 explicit-empty clauses cost wrap headroom at -O0
   and -O1. *)

let pluc_dir = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin"
let pluc_fixed = Filename.concat pluc_dir "pluc"

let boundary_owner_wins =
  Filename.concat project_root "test/cardalog/boundary_id/owner_wins.clog"

let cu125 =
  Filename.concat project_root
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog"

let envelope_sources =
  [ ("family_vesting_claim", fixture); ("owner_wins", boundary_owner_wins);
    ("CU-125", cu125) ]

let envelope_levels =
  [ ("default", []); ("-O0", [ "-O"; "0" ]); ("-O1", [ "-O"; "1" ]);
    ("-O2", [ "-O"; "2" ]) ]

(* Extra wrap layers that must still flat-encode (floor, 2026-11-12;
   lane-71 re-pin: minima over both sources after the gate-walk skip;
   lane-71r4: CU-125 carries its own floor row, measured with the r3
   reviewer's wrap probe; the shared floors still cover the fixture
   and owner_wins. Lane 91 r7 (B4/E3013): CU-125's two intentional
   empty helpers carry explicit `1 = 0` clauses, so the unoptimized
   levels lose wrap headroom (O0: 11 -> 6, O1: 19 -> 14, measured with
   the same probe 2026-11-16); default and O2 absorb the clauses. *)
let headroom_floor source = function
  | "default" -> if source = "CU-125" then 327 else 371
  | "-O0" -> if source = "CU-125" then 6 else 85
  | "-O1" -> if source = "CU-125" then 14 else 96
  | "-O2" -> if source = "CU-125" then 171 else 232
  | level -> assert_failure ("unknown level " ^ level)

let env_with_pluc () =
  let env = Unix.environment () in
  let has =
    match Sys.getenv_opt "PATH" with
    | None -> false
    | Some path -> List.mem pluc_dir (String.split_on_char ':' path)
  in
  if has || not (Sys.file_exists pluc_fixed) then env
  else
    Array.append [| "PATH=" ^ pluc_dir ^ ":"
                    ^ Option.value ~default:"" (Sys.getenv_opt "PATH") |]
      (Array.of_list
         (List.filter
            (fun entry -> not (String.starts_with ~prefix:"PATH=" entry))
            (Array.to_list env)))

let run_cli_env argv =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let err_path = Filename.temp_file "txinfo-guard" ".stderr" in
  let err_fd =
    Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process_env cardalog_exe argv (env_with_pluc ()) Unix.stdin
          Unix.stdout err_fd
      in
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal
      in
      (code, read_file err_path))

let pluc_flat label pluc uplc_path =
  let flat_path = Filename.temp_file "txinfo-guard" ".flat" in
  let out_fd =
    Unix.openfile flat_path [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Sys.remove flat_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process pluc
          [| pluc; "--echo"; "--output-format"; "flat"; uplc_path |]
          Unix.stdin out_fd Unix.stderr
      in
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | Unix.WEXITED code ->
          assert_failure
            (Printf.sprintf "%s: pluc flat-encode exited %d" label code)
      | Unix.WSIGNALED signal | Unix.WSTOPPED signal ->
          assert_failure
            (Printf.sprintf "%s: pluc flat-encode killed by signal %d" label
               signal));
      let flat = read_file flat_path in
      assert_bool (label ^ ": pluc emitted empty flat bytes")
        (String.length flat > 0);
      flat)

let assert_blueprint_coherent label blueprint_path flat =
  let json =
    try Yojson.Safe.from_file blueprint_path
    with Sys_error msg -> assert_failure (label ^ ": no blueprint: " ^ msg)
  in
  let open Yojson.Safe.Util in
  let code =
    match json with
    | `Assoc _ -> (
        match to_list (member "validators" json) with
        | [ validator ] -> to_string (member "compiledCode" validator)
        | _ -> assert_failure (label ^ ": blueprint must contain one validator"))
    | _ -> assert_failure (label ^ ": blueprint root must be an object")
  in
  assert_bool (label ^ ": empty compiledCode") (code <> "");
  assert_equal
    ~msg:(label ^ ": blueprint compiledCode is exact double-CBOR")
    (Cabol_common.Cip57.double_cbor_wrap_hex (Bytes.of_string flat))
    code

let split_program label uplc_text =
  let text = String.trim uplc_text in
  let prefix = "(program " in
  if
    String.length text <= String.length prefix
    || String.sub text 0 (String.length prefix) <> prefix
  then assert_failure (label ^ ": uplc is not a (program ...) form");
  let rest =
    String.sub text (String.length prefix)
      (String.length text - String.length prefix)
  in
  let space =
    try String.index rest ' '
    with Not_found -> assert_failure (label ^ ": program has no version")
  in
  let ver = String.sub rest 0 space in
  let body =
    String.sub rest (space + 1) (String.length rest - space - 1) |> String.trim
  in
  if body = "" || body.[String.length body - 1] <> ')' then
    assert_failure (label ^ ": program body is unbalanced");
  (ver, String.sub body 0 (String.length body - 1))

let wrap_layers body layers =
  let acc = ref body in
  for i = layers - 1 downto 0 do
    acc := Printf.sprintf "[(lam ztxguard%d %s) (con integer 1)]" i !acc
  done;
  !acc

let assert_headroom label pluc ver body floor =
  let wrapped = Printf.sprintf "(program %s %s)" ver (wrap_layers body floor) in
  let path = Filename.temp_file "txinfo-guard" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc wrapped);
      ignore
        (pluc_flat
           (label ^ ": +" ^ string_of_int floor ^ " wrap layers")
           pluc path))

let test_txinfo_envelope_flat_headroom _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let pluc =
    if Sys.file_exists pluc_fixed then pluc_fixed
    else (
      skip_if
        (Sys.command "command -v pluc >/dev/null 2>&1" <> 0)
        "pluc not on PATH";
      "pluc")
  in
  let dir = Filename.temp_file "txinfo-guard" "" in
  (try Sys.remove dir with Sys_error _ -> ());
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try
         Array.iter
           (fun name ->
             try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
           (Sys.readdir dir)
       with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      List.iter
        (fun (source_name, src) ->
          List.iter
            (fun (level, flags) ->
              let label = source_name ^ "/" ^ level in
              let uplc =
                Filename.concat dir (source_name ^ "." ^ level ^ ".uplc")
              in
              let blueprint =
                Filename.concat dir
                  (source_name ^ "." ^ level ^ ".blueprint.json")
              in
              let code, stderr =
                run_cli_env
                  (Array.of_list
                     ([ cardalog_exe; "compile"; src; "-o"; uplc ] @ flags
                     @ [ "--blueprint"; blueprint ]))
              in
              assert_equal ~msg:(label ^ ": compile: " ^ stderr)
                ~printer:string_of_int 0 code;
              let uplc_text = read_file uplc in
              assert_bool (label ^ ": empty uplc")
                (String.length uplc_text > 0);
              let flat = pluc_flat (label ^ ": flat") pluc uplc in
              assert_blueprint_coherent label blueprint flat;
              let ver, body = split_program label uplc_text in
              assert_headroom label pluc ver body
                (headroom_floor source_name level))
            envelope_levels)
        envelope_sources)

let suite =
  "guard blueprint"
  >::: [
         "records policy" >:: test_blueprint_records_policy;
         "all on" >:: test_blueprint_all_on;
         "refusal" >:: test_blueprint_refusal;
         "txinfo envelope flat headroom"
         >:: test_txinfo_envelope_flat_headroom;
       ]

let () = run_test_tt_main suite
