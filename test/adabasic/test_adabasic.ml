(** AdaBasic smoke + BasicIR tests (Gate 4 prototype / PARALLEL-FE A1).

    Asserts the prototype package can produce UPLC via smoke and via
    host-folded [Basic_ir] REQUIRE programs. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

let test_compile_smoke_artifacts _ =
  let out = Adabasic.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "adabasic smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "adabasic smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "adabasic smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Adabasic.smoke_program () in
  assert_equal ~printer:(fun s -> s) "AdaBasic-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** A1: DIM x=5; REQUIRE x > 0 → accept compile. *)
let test_basic_ir_require_positive_ok _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-ok" ~x:5 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-ok" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "basic_ir ok: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "basic_ir ok: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "basic_ir ok: no Error" (not (Diagnostic.has_error out.diagnostics))

(** A1: DIM x=0; REQUIRE x > 0 → reject CPS (still compiles to UPLC Error term). *)
let test_basic_ir_require_positive_fail _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-fail" ~x:0 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps ->
      (* Body should be TError path — still a well-formed program. *)
      assert_equal ~printer:(fun s -> s) "AdaBasic-req-fail" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "basic_ir fail: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some arts ->
      assert_bool "basic_ir fail: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "basic_ir fail: no Error diagnostics from compiler"
    (not (Diagnostic.has_error out.diagnostics))

(** A2: INT surface maps to Kernel.Types.Lovelace (Z-backed). *)
let test_basic_types_int_kernel _ =
  let l = Basic_types.int_to_kernel_lovelace 42 in
  assert_equal ~printer:string_of_int 42 (Basic_types.lovelace_to_int l);
  match Basic_types.map_surface Basic_types.empty_table Basic_types.Int with
  | Ok Basic_types.KInt -> ()
  | Ok _ -> assert_failure "expected KInt"
  | Error m -> assert_failure m

(** A2: Status ENUM tags; unknown tag rejected. *)
let test_basic_types_enum_table _ =
  let tt = Basic_types.fixture_status_enum () in
  assert_bool "Ok in Status"
    (Basic_types.enum_tag_ok tt ~enum_name:"Status" ~tag:"Ok");
  assert_bool "Weird not in Status"
    (not (Basic_types.enum_tag_ok tt ~enum_name:"Status" ~tag:"Weird"));
  (match Basic_types.map_surface tt (Basic_types.Enum "Status") with
  | Ok (Basic_types.KEnum_tag "Status") -> ()
  | Ok _ -> assert_failure "expected KEnum_tag Status"
  | Error m -> assert_failure m);
  match
    Basic_types.check_init tt ~surface:(Basic_types.Enum "Status")
      ~init_kind:(Basic_types.KEnum_tag "Weird")
  with
  | Ok () -> assert_failure "expected tag check to fail"
  | Error _ -> ()

(** A2: typed Dim INT + Status ENUM still host-folds and compiles. *)
let test_basic_ir_typed_dim_enum_ok _ =
  let p = Basic_ir.typed_dim_status_ok ~name:"AdaBasic-typed-ok" ~amount:7 in
  (match Basic_ir.to_cps p with
  | Error m -> assert_failure ("to_cps: " ^ m)
  | Ok cps -> assert_equal ~printer:(fun s -> s) "AdaBasic-typed-ok" cps.name);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "typed dim: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "typed dim: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "typed dim: no Error" (not (Diagnostic.has_error out.diagnostics))

(** A3: failed Require carries stable ABAS-REQUIRE host message. *)
let test_basic_ir_require_fail_stable_message _ =
  let p = Basic_ir.require_positive ~name:"AdaBasic-req-fail-msg" ~x:0 in
  let expected = Basic_ir.require_fail_message "REQUIRE x > 0 failed" in
  assert_equal ~printer:(fun s -> s) "ABAS-REQUIRE: REQUIRE x > 0 failed"
    expected;
  (match Basic_ir.fold_reject_message p with
  | Error m -> assert_failure m
  | Ok None -> assert_failure "expected Some reject message"
  | Ok (Some msg) ->
      assert_equal ~printer:(fun s -> s) expected msg);
  (match Basic_ir.explain p with
  | Error m -> assert_failure m
  | Ok lines ->
      let joined = String.concat "\n" lines in
      let has =
        List.exists
          (fun line ->
            String.equal line ("REQUIRE failed → " ^ expected)
            ||
            let len_e = String.length expected in
            let len_l = String.length line in
            let rec scan i =
              if i + len_e > len_l then false
              else if String.sub line i len_e = expected then true
              else scan (i + 1)
            in
            scan 0)
          lines
      in
      assert_bool ("explain must contain stable message; got:\n" ^ joined) has);
  let out = Basic_ir.compile_program p in
  (match out.artifacts with
  | None -> assert_failure "A3 reject path must still produce artifacts"
  | Some arts ->
      assert_bool "A3 uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "A3 no compiler Error" (not (Diagnostic.has_error out.diagnostics))

let suite =
  "adabasic"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "basic_ir REQUIRE x>0 (x=5) accept" >:: test_basic_ir_require_positive_ok;
         "basic_ir REQUIRE x>0 (x=0) reject" >:: test_basic_ir_require_positive_fail;
         "basic_types INT → Kernel.Lovelace" >:: test_basic_types_int_kernel;
         "basic_types Status ENUM table" >:: test_basic_types_enum_table;
         "basic_ir typed Dim INT+ENUM accept" >:: test_basic_ir_typed_dim_enum_ok;
         "basic_ir REQUIRE fail stable ABAS-REQUIRE message"
         >:: test_basic_ir_require_fail_stable_message;
       ]

let () = run_test_tt_main suite
