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

(* ------------------------------------------------------------------ *)
(* R-1: the library lambdas run. A sibling PlutusV3.karda beside the
   source replaces the embedded library; editing a lambda there must change
   the compiled verdict. *)

let project_root =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "fixup test: no project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let replace_once ~what ~sub ~by text =
  let sl = String.length sub in
  let rec find i =
    if i + sl > String.length text then failwith ("missing library text: " ^ what)
    else if String.sub text i sl = sub then i
    else find (i + 1)
  in
  let i = find 0 in
  String.sub text 0 i ^ by
  ^ String.sub text (i + sl) (String.length text - i - sl)

(* Compile the locked fixture beside a (possibly edited) library copy and
   return the verdict on the well-formed spending context (signed by the
   beneficiary, validity lower bound at the deadline). *)
let fixture_accepts ~(edit : string -> string) : bool =
  let fixture =
    read_file
      (Filename.concat project_root
         "test/family/locked_fc01/family_vesting_claim.karda")
  in
  let lib = read_file (Filename.concat project_root "src/karda/lib/PlutusV3.karda") in
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-fixup-lib-%d-%d" (Unix.getpid ()) (Random.bits ()))
  in
  Unix.mkdir dir 0o700;
  let lib_path = Filename.concat dir "PlutusV3.karda" in
  let path = Filename.concat dir "family_vesting_claim.karda" in
  write_file lib_path (edit lib);
  write_file path fixture;
  let verdict =
    match Surface.compile_auto ~path fixture with
    | { Compile.artifacts = Some arts; _ } ->
        Eval.is_unit_success
          (Eval.evaluate_validator_with_data arts
             (M.context_of_purpose ~signatories:[ M.fb M.pkh_a ]
                ~lower:(M.Finite 2000) Cabol_kernel.Script_context.Spending))
    | _ -> assert_failure "fixture did not compile beside the library copy"
  in
  (try Sys.remove lib_path; Sys.remove path; Unix.rmdir dir with _ -> ());
  verdict

let r1_control _ =
  assert_bool "unedited sibling library: the well-formed context accepts"
    (fixture_accepts ~edit:(fun l -> l))

let r1_apply_purpose_check _ =
  assert_bool
    "spendingValidatorApply edited to require script-info tag 0: the \
     well-formed spending context must reject"
    (not
       (fixture_accepts
          ~edit:
            (replace_once ~what:"spendingValidatorApply tag"
               ~sub:"1=constrTag scriptInfo" ~by:"0=constrTag scriptInfo")))

let r1_unwrap_just_tag _ =
  assert_bool
    "unwrapJust edited to require tag 1: the well-formed spending context \
     (a Just datum, tag 0) must reject"
    (not
       (fixture_accepts
          ~edit:
            (replace_once ~what:"unwrapJust tag"
               ~sub:"0=constrTag maybeData" ~by:"1=constrTag maybeData")))

(* R-3: karda eval/cost classify from the checked program, so a spending
   combinator a sibling library declares classifies like spendingValidator;
   a combinator named in a comment or a string does not. *)
let r3_sibling_spending_combinator _ =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-fixup-r3-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let lib_path = Filename.concat dir "PlutusV3.karda" in
  write_file lib_path
    (Locked_lib_text.plutus_v3
    ^ "combinator mineValidator[spending; datum; 2];\n"
    ^ "mineValidator:{[datumType;userFunc]\n"
    ^ "  spendingValidatorApply[datumType;userFunc;]\n };\n");
  let src =
    "imports:`PlutusV3`VestingDatumV1;\nlogic:{[tx;datum]\n  1b\n };\n\
     c:PlutusV3.mineValidator[VestingDatumV1.VestingDatum;logic];\n\
     PlutusV3.exportValidator[`c;c];\n"
  in
  let route = Cabol_karda.Karda_cli_honesty.classify_route ~dir src in
  (try Sys.remove lib_path; Unix.rmdir dir with _ -> ());
  match route with
  | Cabol_karda.Karda_cli_honesty.Teaching_locked _
  | Cabol_karda.Karda_cli_honesty.Teaching_locked_source _ -> ()
  | _ -> assert_failure "sibling spending combinator must classify as locked"

let r3_comment_does_not_classify _ =
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n/ PlutusV3.spendingValidator[x;y]\n\
     logic:{[tx;datum]\n  1b\n };\n\
     c:PlutusV3.mintingValidator[VestingDatumV1.VestingDatum;logic];\n\
     PlutusV3.exportValidator[`c;c];\n"
  in
  match Cabol_karda.Karda_cli_honesty.classify_route src with
  | Cabol_karda.Karda_cli_honesty.Unsupported _ -> ()
  | _ -> assert_failure "a comment naming spendingValidator must not classify"

let () =
  run_test_tt_main
    ("ep_karda_fixup"
    >::: [ "r2_declared_tag_1_rejects_all" >:: r2_case 1;
           "r2_declared_tag_3_rejects_all" >:: r2_case 3;
           "r2_declared_tag_5_rejects_all" >:: r2_case 5;
           "r1_control_unedited_library_accepts" >:: r1_control;
           "r1_edited_apply_purpose_check_rejects" >:: r1_apply_purpose_check;
           "r1_edited_unwrap_just_tag_rejects" >:: r1_unwrap_just_tag;
           "r3_sibling_spending_combinator_classifies"
           >:: r3_sibling_spending_combinator;
           "r3_comment_does_not_classify" >:: r3_comment_does_not_classify ])
