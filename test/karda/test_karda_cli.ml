(** Wave 2d — the [karda] executable: [compile] (default [-O3], [-O1],
    [--no-optimize], [-o], [--map-output], [--params] sidecars,
    [--lenient-lengths]), [check], the five-file public profile, located
    failures and the Midnight route. *)

open OUnit2
open Karda_test_support

let cu005, _ = example "english_auction_cu005.karda"
let fc05, _ = example "fc05_vault_claim_cancel.karda"
let always, _ = example "always_accept.karda"

let test_version_and_help _ =
  let code, out, _ = run_exe [ "version" ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "version line" (includes out "karda " && includes out "language_id=karda");
  let code, _, err = run_exe [ "help" ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "usage mentions --params" (includes err "--params")

let test_compile_with_map _ =
  let d = scratch_dir "kc" in
  let uplc = Filename.concat d "out.uplc" and map = Filename.concat d "out.map" in
  let code, out, err = run_exe [ "compile"; cu005; "-o"; uplc; "--map-output"; map ] in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "stamp line" (includes out "stamp=" && includes out " ok");
  assert_bool "uplc written" (String.length (read_file uplc) > 1000);
  let m = read_file map in
  assert_bool "Source Map v3" (includes m "\"version\":3" || includes m "\"version\": 3");
  assert_bool "map names the source" (includes m "english_auction_cu005.karda");
  (* The artifact the CLI wrote accepts the golden first bid under pluc. *)
  let program = read_file uplc in
  let bidder = Bytes.make 28 'A' in
  let datum =
    uC 0 [ uB (Bytes.make 28 'S'); uB policy_b; uB token_b; uI 100; uI 1000; uC 1 [] ]
  in
  let ctx =
    ctx_of ~inputs:[ spent_input ]
      ~outputs:
        [ txout (addr_script script_h) 150 [ (policy_b, token_b, 1) ]
            (Some (uC 0 [ uB (Bytes.make 28 'S'); uB policy_b; uB token_b; uI 100; uI 1000;
                          uC 0 [ uC 0 [ uB bidder; uI 150 ] ] ])) ]
      ~range:(interval (bound neginf true) (bound (finite 999) true))
      ~sigs:[ bidder ] ~redeemer:(uC 0 [ uB bidder; uI 150 ])
      ~scriptinfo:(scriptinfo_spending spent_ref datum) ()
  in
  assert_pluc_accept ~label:"cli artifact accepts the first bid" program ctx

let test_levels _ =
  let d = scratch_dir "kl" in
  let size args =
    let p = Filename.concat d (String.concat "" (List.map (fun s -> if s = "-" then "_" else s) args) ^ ".uplc") in
    let code, _, err = run_exe ([ "compile"; cu005; "-o"; p ] @ args) in
    assert_equal ~msg:err ~printer:string_of_int 0 code;
    String.length (read_file p)
  in
  let o3 = size [] and o1 = size [ "-O"; "1" ] and o0 = size [ "--no-optimize" ] in
  assert_bool "O3 differs from O1" (o3 <> o1);
  assert_bool "-O1 is larger than O3" (o1 > o3);
  assert_bool "--no-optimize is the -O0 artifact" (o0 > o1)

let test_params_flag _ =
  let d = scratch_dir "kp" in
  let side = Filename.concat d "dep.json" in
  let oc = open_out side in
  output_string oc
    (sidecar_json
       [ ("ben", cbor_bytes (key28 'B')); ("custodian", cbor_bytes (key28 'C'));
         ("minimum", cbor_int 60); ("deadline", cbor_int 1000) ]);
  close_out oc;
  let out_applied = Filename.concat d "applied.uplc" in
  let code, _, err = run_exe [ "compile"; fc05; "--params"; side; "-o"; out_applied ] in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "applied: no audit warning" (not (includes err "BE-PARAM-AUDIT"));
  (* Unapplied: the curried audit form, with its honesty warning. *)
  let out_audit = Filename.concat d "audit.uplc" in
  let code, _, err = run_exe [ "compile"; fc05; "-o"; out_audit ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "audit form warns" (includes err "BE-PARAM-AUDIT");
  assert_bool "audit form differs from the applied instance"
    (read_file out_audit <> read_file out_applied);
  (* Bad sidecar values fail closed with a located diagnostic. *)
  let bad = Filename.concat d "bad.json" in
  let oc = open_out bad in
  output_string oc
    (sidecar_json
       [ ("ben", cbor_bytes (Bytes.make 27 'z')); ("custodian", cbor_bytes (key28 'C'));
         ("minimum", cbor_int 60); ("deadline", cbor_int 1000) ]);
  close_out oc;
  let code, _, err = run_exe [ "compile"; fc05; "--params"; bad; "-o"; Filename.concat d "x.uplc" ] in
  assert_bool "bad value: nonzero exit" (code <> 0);
  assert_bool "bad value: BE-PARAM-TYPE" (includes err "BE-PARAM-TYPE");
  assert_bool "no artifact written" (not (Sys.file_exists (Filename.concat d "x.uplc")));
  let code, _, err = run_exe [ "compile"; fc05; "--params"; Filename.concat d "missing.json" ] in
  assert_bool "unreadable sidecar" (code <> 0 && includes err "cannot read --params")

let test_failures_are_clean _ =
  let code, _, err = run_exe [ "compile"; "/nonexistent/x.karda" ] in
  assert_bool "unreadable source" (code <> 0 && includes err "cannot read");
  let code, _, err = run_exe [ "compile"; cu005; "--map-output"; "/tmp/x.map" ] in
  assert_bool "--map-output needs -o" (code <> 0 && includes err "--map-output requires -o");
  let code, out, _ = run_exe [ "eval"; "--datum"; "d87980"; always ] in
  assert_bool "eval is the run alias" (code = 0 && includes out "Success");
  let code, _, err = run_exe [ "frobnicate" ] in
  assert_bool "unknown command" (code <> 0 && includes err "unknown command");
  let code, out, _ = run_exe [ "check"; cu005 ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "check prints ok" (includes out "ok");
  let code, _, err = run_exe [ "check"; always ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "R1 warning surfaces on check" (includes err "CIR-W-R1R2")

let test_lenient_flag _ =
  let d = scratch_dir "kn" in
  let strict = Filename.concat d "s.uplc" and lenient = Filename.concat d "l.uplc" in
  let code, _, _ = run_exe [ "compile"; cu005; "-o"; strict ] in
  assert_equal ~printer:string_of_int 0 code;
  let code, _, _ = run_exe [ "compile"; cu005; "--lenient-lengths"; "-o"; lenient ] in
  assert_equal ~printer:string_of_int 0 code;
  assert_bool "lenient drops the length assertions"
    (String.length (read_file lenient) < String.length (read_file strict))

let test_public_profile _ =
  let d = scratch_dir "kpp" in
  let f n = Filename.concat d n in
  let profile source =
    [ "compile"; "--family-diagnostic"; "--source"; source; "--out"; f "pretty.uplc";
      "--compact-out"; f "compact.uplc"; "--map"; f "m.map"; "--fingerprint"; f "fp.txt";
      "--blueprint"; f "bp.json" ]
  in
  let code, out, err = run_exe (profile cu005) in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_equal ~msg:"empty stdout" "" out;
  List.iter
    (fun n -> assert_bool (n ^ " published") (Sys.file_exists (f n) && String.length (read_file (f n)) > 0))
    [ "pretty.uplc"; "compact.uplc"; "m.map"; "fp.txt"; "bp.json" ];
  assert_bool "non-stub blueprint" (includes (read_file (f "bp.json")) "\"kardaStub\":false");
  (* A parameterized source is not deployable without a sidecar: exit 2. *)
  let code, out, err = run_exe (profile fc05) in
  assert_equal ~printer:string_of_int 2 code;
  assert_equal ~msg:"empty stdout" "" out;
  assert_bool "explains SUB-PARAM-1" (includes err "SUB-PARAM-1")

let midnight_boolean =
  Filename.concat project_root "test/midnight_family/karda/boolean_transition.karda"

let test_midnight_route _ =
  if not (Sys.file_exists midnight_boolean) then skip_if true "midnight fixture not present";
  let code, out, err = run_exe [ "check"; midnight_boolean ] in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "midnight check passes" (includes out "Check passed")

let suite =
  "karda_cli"
  >::: [ "version-help" >:: test_version_and_help;
         "compile-with-map" >:: test_compile_with_map;
         "levels" >:: test_levels; "params-flag" >:: test_params_flag;
         "clean-failures" >:: test_failures_are_clean;
         "lenient-flag" >:: test_lenient_flag;
         "public-profile" >:: test_public_profile;
         "midnight-route" >:: test_midnight_route ]

let () = run_test_tt_main suite
