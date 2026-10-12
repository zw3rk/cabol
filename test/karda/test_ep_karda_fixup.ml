(* EP-KARDA fix-up tests.

   R-2: [mintingValidator] takes its purpose from the library's
   MintingScript (tag 0, one field), never from the record the user
   declared. For a declared record of tag 1/3/5 (two fields) the compiled
   script accepts no context at all (fail-closed, six-purpose matrix);
   the library shape is checked first, then the declared record. *)

open OUnit2
open Cabol_backend
open Cabol_karda
module Eval = Eval_reference
module M = Ep_karda_purpose

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let lib ~tag =
  Printf.sprintf
    "module SpendShape;\nimports:`PlutusV3;\n\nFake:PlutusV3.constrType[\n  %d;\n  `a`b!(\n    PlutusV3.PubKeyHash;\n    PlutusV3.POSIXTime\n   )\n ];\n"
    tag

let program =
  "imports:`PlutusV3`SpendShape;\npol:{[tx;subject] 1b};\ncompiledValidator:PlutusV3.mintingValidator[\n  SpendShape.Fake;\n  pol\n ];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let verdicts ~tag =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-fixup-%d-%d" (Unix.getpid ()) tag)
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let lib_path = Filename.concat dir "SpendShape.karda" in
  let path = Filename.concat dir "prog.karda" in
  write_file lib_path (lib ~tag);
  write_file path program;
  let result =
    match Surface.compile_auto ~path program with
    | { Compile.artifacts = Some arts; _ } ->
        List.map
          (fun p ->
            ( M.purpose_name p,
              Eval.is_unit_success
                (Eval.evaluate_validator_with_data arts (M.context_of_purpose p))
            ))
          M.known_purposes
    | _ -> assert_failure "no artifacts"
  in
  (try Sys.remove lib_path; Sys.remove path; Unix.rmdir dir with _ -> ());
  result

let r2_case tag _ =
  List.iter
    (fun (name, accepted) ->
      assert_bool
        (Printf.sprintf
           "mintingValidator, declared record tag %d: %s context must reject"
           tag name)
        (not accepted))
    (verdicts ~tag)

let () =
  run_test_tt_main
    ("ep_karda_fixup"
    >::: [ "r2_declared_tag_1_rejects_all" >:: r2_case 1;
           "r2_declared_tag_3_rejects_all" >:: r2_case 3;
           "r2_declared_tag_5_rejects_all" >:: r2_case 5 ])
