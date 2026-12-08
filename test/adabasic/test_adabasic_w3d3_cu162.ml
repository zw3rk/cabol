(** Wave 3d-3 sweep helper tests (author batch cu162): structured
    deployment parameters. [PARAMETER Xs AS LIST OF <record>] and
    [PARAMETER X AS Data] take Plutus Data CBOR hex through [--param] and
    the [--params] sidecar, the shape of the applied PData argument of the
    original. Each CLI artifact must equal the library's applied artifact at
    [-O3] and at [-O1], and the applied programs run under the pinned
    [pluc]. *)

open OUnit2
open Ab_support

let cli = Sys.getenv "ADABASIC_CLI"

let run ?(stderr_to = "/dev/null") args =
  Sys.command
    (Printf.sprintf "%s %s >/dev/null 2>%s" (Filename.quote cli)
       (String.concat " " (List.map Filename.quote args))
       (Filename.quote stderr_to))

let tmp suffix = Filename.temp_file "adabasic_w3d3_cu162_" suffix

let source =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n"
  ^ {|
TYPE Entry CONSTR 0
  Pid AS Integer
  Val AS Integer
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  PARAMETER Config AS LIST OF Entry
  PARAMETER Blob AS Data
  DIM R AS Integer = Ctx.Redeemer
  DIM Sum AS Integer = 0
  FOR EACH E IN Config
    Sum = Sum + E.Pid * E.Val
  NEXT E
  REQUIRE Sum = 67
  REQUIRE UN_I_DATA(Blob) = R
  ACCEPT
END VALIDATOR|}
  ^ "\nEND CONTRACT\n"

(* [Constr 0 [3, 9], Constr 0 [4, 10]] and the integer 5, as Plutus Data. *)
let config_hex = "9fd8799f0309ffd8799f040affff"
let blob_hex = "05"

let config_data =
  uL [ uC 0 [ uI 3; uI 9 ]; uC 0 [ uI 4; uI 10 ] ]

let spend redeemer =
  ctx_of ~inputs:[ spent_input ] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 0))
    ()

let write path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

let test_cli_matches_library _ =
  let path = tmp ".abas" in
  write path source;
  List.iter
    (fun (flag, level) ->
      let want =
        compile_text ~params:[ ("config", config_data); ("blob", uI 5) ]
          ~filename:path level source
      in
      let out = tmp ".uplc" in
      assert_equal ~printer:string_of_int 0
        (run
           [ "compile"; path; flag; "--param"; "Config=" ^ config_hex;
             "--param"; "Blob=" ^ blob_hex; "-o"; out ]);
      assert_equal ~msg:("--param CBOR equals library artifact " ^ flag) want
        (read_file out);
      let side = tmp ".json" in
      write side
        (Printf.sprintf {|{"Config": "%s", "Blob": "%s"}|} config_hex blob_hex);
      let out2 = tmp ".uplc" in
      assert_equal ~printer:string_of_int 0
        (run [ "compile"; path; flag; "--params"; side; "-o"; out2 ]);
      assert_equal ~msg:("--params sidecar equals library artifact " ^ flag)
        want (read_file out2))
    [ ("-O3", O.O3); ("-O1", O.O1) ]

let test_applied_runs _ =
  let p =
    progs ~params:[ ("config", config_data); ("blob", uI 5) ]
      ~filename:"cu162.abas" source
  in
  check_accept ~label:"redeemer matches the Data parameter" p (spend (uI 5));
  check_reject ~label:"redeemer differs from the Data parameter" p
    (spend (uI 6))

let test_refusals _ =
  let path = tmp ".abas" in
  write path source;
  let err = tmp ".err" in
  assert_equal ~msg:"not hex" ~printer:string_of_int 1
    (run ~stderr_to:err
       [ "compile"; path; "--param"; "Config=zz"; "--param"; "Blob=05" ]);
  assert_bool "names the parameter" (includes (read_file err) "Config");
  assert_equal ~msg:"a LIST parameter needs a Data list" ~printer:string_of_int 1
    (run ~stderr_to:err
       [ "compile"; path; "--param"; "Config=05"; "--param"; "Blob=05" ]);
  assert_bool "list refusal" (includes (read_file err) "Data list")

let suite =
  "adabasic_w3d3_cu162"
  >::: [
        "cli-matches-library" >:: test_cli_matches_library;
        "applied-runs" >:: test_applied_runs;
        "refusals" >:: test_refusals;
      ]

let () = run_test_tt_main suite
