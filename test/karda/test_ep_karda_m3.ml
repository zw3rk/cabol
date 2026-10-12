(* EP-KARDA M3 — modules in source and [constrType].

   [imports:] resolves to a file ([X.karda] beside the importing file, else
   the embedded library, else Family_datums). A library file declares
   [module X;] and nominal checked data types with [constrType]. Evidence
   is verdicts on concrete contexts through [Surface.compile_auto] plus
   [Eval_reference], with files in temporary directories for the
   file-resolution legs. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module M = Ep_karda_purpose
module Purpose = Cabol_kernel.Script_context
module FD = Family_datums

let karda_project_root =
  let rec search dir =
    let candidate = Filename.concat dir "dune-project" in
    if Sys.file_exists candidate then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "karda test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let with_temp_dir f =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-ep-m3-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  Fun.protect
    ~finally:(fun () ->
      (try
         Array.iter
           (fun entry ->
             if entry <> "." && entry <> ".." then
               Sys.remove (Filename.concat dir entry))
           (Sys.readdir dir)
       with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () -> f dir)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_verdict ~label ~expect arts ctx =
  let outcome = eval arts ctx in
  let good =
    if expect then Eval.is_unit_success outcome else Eval.is_failure outcome
  in
  assert_bool
    (Printf.sprintf "%s: expected %s, got %s" label
       (if expect then "accept" else "reject")
       (Eval.string_of_outcome outcome))
    good

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* The embedded library text is the lib file's bytes                  *)
(* ------------------------------------------------------------------ *)

let test_embedded_pin _ =
  let lib_path =
    Filename.concat karda_project_root "src/karda/lib/VestingDatumV1.karda"
  in
  assert_equal ~msg:"embedded VestingDatumV1 pins src/karda/lib bytes"
    (read_file lib_path) Locked_lib_text.vesting_datum_v1

(* ------------------------------------------------------------------ *)
(* The fixture compiles against the source module, verdicts kept      *)
(* ------------------------------------------------------------------ *)

let test_fixture_matrix _ =
  let label = "m3-fixture" in
  let path = "test/family/locked_fc01/family_vesting_claim.karda" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path (read_file (Filename.concat karda_project_root path)))
  in
  let good =
    M.context_of_purpose
      ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
      ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) Purpose.Spending
  in
  assert_verdict ~label:(label ^ "/spending") ~expect:true arts good;
  let others =
    List.filter_map
      (fun p ->
        if p = Purpose.Spending then None
        else
          Some
            ( M.purpose_name p,
              M.context_of_purpose
                ~datum:
                  (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
                ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) p ))
      M.known_purposes
  in
  List.iter
    (fun (name, ctx) ->
      assert_verdict ~label:(label ^ "/" ^ name) ~expect:false arts ctx)
    others;
  assert_verdict ~label:(label ^ "/malformed") ~expect:false arts
    (M.malformed_context ~signatories:[ M.fb M.pkh_a ] ())

(* ------------------------------------------------------------------ *)
(* A datum module Family_datums does not hold                         *)
(* ------------------------------------------------------------------ *)

let my_datum_lib =
  "/ temp-dir datum module (not in Family_datums)\n"
  ^ "module MyDatum;\n"
  ^ "imports:`PlutusV3;\n"
  ^ "MyRecord:PlutusV3.constrType[\n"
  ^ "  5;\n"
  ^ "  `owner`count!(\n"
  ^ "    PlutusV3.PubKeyHash;\n"
  ^ "    PlutusV3.POSIXTime\n"
  ^ "   )\n"
  ^ " ];\n"

let my_datum_program =
  "imports:`PlutusV3`MyDatum;\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  require[\"unauthorized\";(datum`owner) in tx`signatories];\n"
  ^ "  require[\"too early\";tx[`validity;`from]>=datum`count];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  MyDatum.MyRecord;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let my_record ~tag fields = U.Constr (Z.of_int tag, fields)

let test_temp_dir_module _ =
  assert_bool "MyDatum must not be in Family_datums"
    (FD.find "MyDatum" = None);
  with_temp_dir (fun dir ->
      write_file (Filename.concat dir "MyDatum.karda") my_datum_lib;
      let prog = Filename.concat dir "prog.karda" in
      write_file prog my_datum_program;
      let label = "temp-mod" in
      let arts =
        artifacts_of ~label
          (compile_auto ~path:prog (read_file prog))
      in
      let good_datum =
        my_record ~tag:5 [ M.fb M.pkh_a; U.I (Z.of_int 2000) ]
      in
      let ctx_of datum =
        M.context_of_purpose ~datum:(Some datum)
          ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
          Purpose.Spending
      in
      assert_verdict ~label:(label ^ "/accept") ~expect:true arts
        (ctx_of good_datum);
      (* A wrong constructor index rejects. *)
      assert_verdict ~label:(label ^ "/wrong-tag") ~expect:false arts
        (ctx_of (my_record ~tag:6 [ M.fb M.pkh_a; U.I (Z.of_int 2000) ]));
      (* A wrong arity rejects. *)
      assert_verdict ~label:(label ^ "/wrong-arity") ~expect:false arts
        (ctx_of (my_record ~tag:5 [ M.fb M.pkh_a ]));
      (* Fields read positionally: swapped payloads reject. *)
      assert_verdict ~label:(label ^ "/swapped") ~expect:false arts
        (ctx_of (my_record ~tag:5 [ U.I (Z.of_int 2000); M.fb M.pkh_a ])))

(* ------------------------------------------------------------------ *)
(* A sibling file shadows the embedded library                        *)
(* ------------------------------------------------------------------ *)

let test_sibling_shadows_embedded _ =
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "VestingDatumV1.karda")
        ("/ sibling shadows the embedded VestingDatumV1 with tag 7\n"
       ^ "module VestingDatumV1;\n"
       ^ "imports:`PlutusV3;\n"
       ^ "VestingDatum:PlutusV3.constrType[\n"
       ^ "  7;\n"
       ^ "  `beneficiary`deadline!(\n"
       ^ "    PlutusV3.PubKeyHash;\n"
       ^ "    PlutusV3.POSIXTime\n"
       ^ "   )\n"
       ^ " ];\n");
      let prog = Filename.concat dir "prog.karda" in
      write_file prog
        ("imports:`PlutusV3`VestingDatumV1;\n"
       ^ "claimLogic:{[tx;datum]\n"
       ^ "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
       ^ "  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n"
       ^ "  1b\n"
       ^ " };\n"
       ^ "compiledValidator:PlutusV3.spendingValidator[\n"
       ^ "  VestingDatumV1.VestingDatum;\n"
       ^ "  claimLogic\n"
       ^ " ];\n"
       ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n");
      let label = "shadow" in
      let arts =
        artifacts_of ~label (compile_auto ~path:prog (read_file prog))
      in
      let ctx_of datum =
        M.context_of_purpose ~datum:(Some datum)
          ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
          Purpose.Spending
      in
      (* Tag 7 (the sibling) accepts; tag 0 (embedded/FD) rejects. *)
      assert_verdict ~label:(label ^ "/sibling-tag") ~expect:true arts
        (ctx_of
           (U.Constr
              (Z.of_int 7, [ M.fb M.pkh_a; U.I (Z.of_int 2000) ])));
      assert_verdict ~label:(label ^ "/embedded-tag") ~expect:false arts
        (ctx_of (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000)))

(* ------------------------------------------------------------------ *)
(* Library shape refusals (each through a sibling file)               *)
(* ------------------------------------------------------------------ *)

let assert_lib_refusal ~label ~code ~contains lib_text =
  with_temp_dir (fun dir ->
      write_file (Filename.concat dir "MyDatum.karda") lib_text;
      let prog = Filename.concat dir "prog.karda" in
      write_file prog my_datum_program;
      match compile_auto ~path:prog (read_file prog) with
      | Ok outcome when outcome.artifacts <> None ->
          assert_failure (label ^ ": expected refusal, compiled cleanly")
      | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
      | Error message ->
          assert_bool
            (label ^ ": expected code " ^ code ^ " in: " ^ message)
            (contains_sub ~sub:code message);
          assert_bool
            (label ^ ": expected " ^ contains ^ " in: " ^ message)
            (contains_sub ~sub:contains message))

let test_lib_dup_keys _ =
  assert_lib_refusal ~label:"lib-dup-keys" ~code:"KARD-E2906"
    ~contains:"unique"
    ("module MyDatum;\n" ^ "imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner`owner!(\n"
   ^ "    PlutusV3.PubKeyHash;\n"
   ^ "    PlutusV3.POSIXTime\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_arity_mismatch _ =
  assert_lib_refusal ~label:"lib-arity" ~code:"KARD-E2906"
    ~contains:"same number"
    ("module MyDatum;\n" ^ "imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.PubKeyHash;\n"
   ^ "    PlutusV3.POSIXTime\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_unknown_scalar _ =
  assert_lib_refusal ~label:"lib-scalar" ~code:"KARD-E2906"
    ~contains:"unknown scalar type"
    ("module MyDatum;\n" ^ "imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.Nope\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_name_mismatch _ =
  assert_lib_refusal ~label:"lib-name" ~code:"KARD-E2906"
    ~contains:"declares module Other"
    ("module Other;\n" ^ "imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.PubKeyHash\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_missing_module _ =
  assert_lib_refusal ~label:"lib-no-module" ~code:"KARD-E2906"
    ~contains:"must start with"
    ("imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.PubKeyHash\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_negative_tag _ =
  assert_lib_refusal ~label:"lib-neg-tag" ~code:"KARD-E2906"
    ~contains:"non-negative"
    ("module MyDatum;\n" ^ "imports:`PlutusV3;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  -1;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.PubKeyHash\n"
   ^ "   )\n" ^ " ];\n")

let test_lib_transitive_import _ =
  assert_lib_refusal ~label:"lib-transitive" ~code:"KARD-E2906"
    ~contains:"not importable here"
    ("module MyDatum;\n" ^ "imports:`PlutusV3`MyDatum;\n"
   ^ "MyRecord:PlutusV3.constrType[\n" ^ "  5;\n"
   ^ "  `owner!(\n"
   ^ "    PlutusV3.PubKeyHash\n"
   ^ "   )\n" ^ " ];\n")

let test_unknown_module _ =
  assert_refusal ~label:"unknown-module" ~code:"KARD-E2810"
    ~contains:"unknown datum module"
    ("imports:`PlutusV3`NoSuchModuleV1;\n"
   ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  NoSuchModuleV1.Nope;\n" ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let suite =
  "ep-karda-m3"
  >::: [ "embedded-pin" >:: test_embedded_pin;
         "fixture-matrix" >:: test_fixture_matrix;
         "temp-dir-module" >:: test_temp_dir_module;
         "sibling-shadows-embedded" >:: test_sibling_shadows_embedded;
         "lib-dup-keys" >:: test_lib_dup_keys;
         "lib-arity-mismatch" >:: test_lib_arity_mismatch;
         "lib-unknown-scalar" >:: test_lib_unknown_scalar;
         "lib-name-mismatch" >:: test_lib_name_mismatch;
         "lib-missing-module" >:: test_lib_missing_module;
         "lib-negative-tag" >:: test_lib_negative_tag;
         "lib-transitive-import" >:: test_lib_transitive_import;
         "unknown-module" >:: test_unknown_module ]

let _ = run_test_tt_main suite
