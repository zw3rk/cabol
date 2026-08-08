(** Wave 10 family portfolio observational harness (BE-009 residual SC ports).

    Loads residual SC surfaces from [examples/family/contracts/] and evaluates
    pinned ScriptContext Data scenarios. CABOL full-host ports remain reference
    seeds under [cabol/ref.cabol]; this suite gates FE residual SC product paths. *)

open OUnit2
open Cabol_backend

let root =
  if Sys.file_exists "examples/family/PORTFOLIO.md" then "."
  else
    Filename.dirname (Filename.dirname (Filename.dirname Sys.argv.(0)))

let fam_path parts =
  List.fold_left Filename.concat root ("examples" :: "family" :: parts)

let read_file path =
  In_channel.with_open_text path In_channel.input_all

let sc ~signatories ~validity_lower ~output_addrs =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs fx

let assert_arts ~label out =
  match out.Compile.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: no artifacts: %s" label diags)
  | Some a ->
      assert_bool (label ^ ": residual mode")
        (a.residual_mode = Some Backend_artifacts.Residual
        || a.residual_mode = Some Backend_artifacts.Host_fold
        || a.residual_mode = Some Backend_artifacts.Fixture_residual);
      a

let eval_arts arts sc = Eval_reference.evaluate_validator_with_data arts sc

(** {1 FC01 vesting residual SC ×4 FE} *)

let test_fc01_pascard _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "pascard"; "port.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC01 pascard" out in
  assert_bool "FC01 pascard residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  let sc_sig =
    sc ~signatories:[ "other" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  let sc_early =
    sc ~signatories:[ "ben" ] ~validity_lower:500
      ~output_addrs:[ ("ben", 50) ]
  in
  assert_bool "FC01 pc +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 pc −sig" (Eval_reference.is_failure (eval_arts a sc_sig));
  assert_bool "FC01 pc −early" (Eval_reference.is_failure (eval_arts a sc_early))

let test_fc01_adabasic _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "adabasic"; "port.abas" ])
  in
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  let a = assert_arts ~label:"FC01 adabasic" out in
  assert_bool "FC01 ab residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  let sc_sig =
    sc ~signatories:[ "other" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  assert_bool "FC01 ab +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 ab −sig" (Eval_reference.is_failure (eval_arts a sc_sig))

let test_fc01_cardalog _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "cardalog"; "port.clog" ])
  in
  let out = Cabol_cardalog.Surface.compile src in
  let a = assert_arts ~label:"FC01 cardalog" out in
  assert_bool "FC01 clog residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  assert_bool "FC01 clog +" (Eval_reference.is_unit_success (eval_arts a sc_ok))

let test_fc01_karda _ =
  let src =
    read_file (fam_path [ "contracts"; "FC01-vesting"; "karda"; "port.karda" ])
  in
  let out = Cabol_karda.Surface.compile_auto src in
  let a = assert_arts ~label:"FC01 karda" out in
  assert_bool "FC01 karda residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  let sc_early =
    sc ~signatories:[ "ben" ] ~validity_lower:500
      ~output_addrs:[ ("ben", 50) ]
  in
  assert_bool "FC01 k +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 k −early" (Eval_reference.is_failure (eval_arts a sc_early))

(** {1 FC07 gift residual SC} *)

let test_fc07_all_fe _ =
  let check ~label compile path =
    let src = read_file path in
    let out = compile src in
    let a = assert_arts ~label out in
    assert_bool (label ^ " residual")
      (a.residual_mode = Some Backend_artifacts.Residual);
    let sc_ok =
      sc ~signatories:[ "ben" ] ~validity_lower:2000
        ~output_addrs:[ ("ben", 1) ]
    in
    let sc_bad =
      sc ~signatories:[ "other" ] ~validity_lower:2000
        ~output_addrs:[ ("ben", 1) ]
    in
    assert_bool (label ^ " +")
      (Eval_reference.is_unit_success (eval_arts a sc_ok));
    assert_bool (label ^ " −") (Eval_reference.is_failure (eval_arts a sc_bad))
  in
  check ~label:"FC07 pascard"
    (fun s -> Cabol_pascard.Pascard.compile_source s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "pascard"; "port.pascard" ]);
  check ~label:"FC07 adabasic"
    (fun s -> Cabol_adabasic.Surface.parse_and_compile s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "adabasic"; "port.abas" ]);
  check ~label:"FC07 cardalog"
    (fun s -> Cabol_cardalog.Surface.compile s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "cardalog"; "port.clog" ]);
  check ~label:"FC07 karda"
    (fun s -> Cabol_karda.Surface.compile_auto s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "karda"; "port.karda" ])

(** {1 FC05 vault claim composite + cancel} *)

let test_fc05_vault_claim_pascard _ =
  let src =
    read_file
      (fam_path
         [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "claim.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC05 claim" out in
  assert_bool "FC05 residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
  in
  let sc_pay =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
  in
  assert_bool "FC05 +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC05 −pay" (Eval_reference.is_failure (eval_arts a sc_pay))

let test_fc05_cancel_pascard _ =
  let src =
    read_file
      (fam_path
         [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "cancel.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC05 cancel" out in
  let sc_ok =
    sc ~signatories:[ "cust" ] ~validity_lower:2000
      ~output_addrs:[ ("x", 1) ]
  in
  let sc_bad =
    sc ~signatories:[ "ben" ] ~validity_lower:2000
      ~output_addrs:[ ("x", 1) ]
  in
  assert_bool "cancel +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "cancel −" (Eval_reference.is_failure (eval_arts a sc_bad))

(** Defect files present for N/A contracts. *)
let test_defects_file_exists _ =
  assert_bool "DEFECTS.md"
    (Sys.file_exists (fam_path [ "DEFECTS.md" ]));
  assert_bool "PORTFOLIO.md"
    (Sys.file_exists (fam_path [ "PORTFOLIO.md" ]));
  assert_bool "FC03 N/A"
    (Sys.file_exists
       (fam_path
          [ "contracts"; "FC03-multisig-threshold"; "pascard"; "NOT-APPLICABLE.md"
          ]))

let suite =
  "family-portfolio"
  >::: [
         "FC01 pascard vesting residual −/+" >:: test_fc01_pascard;
         "FC01 adabasic vesting residual −/+" >:: test_fc01_adabasic;
         "FC01 cardalog vesting residual" >:: test_fc01_cardalog;
         "FC01 karda vesting residual −/+" >:: test_fc01_karda;
         "FC07 gift residual ×4 FE" >:: test_fc07_all_fe;
         "FC05 vault claim residual pascard" >:: test_fc05_vault_claim_pascard;
         "FC05 vault cancel residual pascard" >:: test_fc05_cancel_pascard;
         "portfolio docs + N/A markers" >:: test_defects_file_exists;
       ]

let () = run_test_tt_main suite
