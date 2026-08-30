(** OX source-truth P0 — public canonical route must not select policy by
    contract name or fall through from an owned error to a weaker lowerer. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let signer_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let other_signer_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let signer_bytes = decode_hex signer_hex

let spending_ctx ?(signatories = [ signer_bytes ]) ?(lower = 0) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:lower ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value [])
    ~input_refs:[]
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = String.make 28 '\x00';
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let contract ~name ~purpose ~body =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
VALIDATOR Main %s
%s
END VALIDATOR
END CONTRACT
|}
    name purpose body

let lower_diag_code = "ABAS-LOWER"
let lower_inner = "ABAS-E2401"
let lower_message = "checked validator body has no supported AdaBasic lowering"

let assert_exact_e2401 ~label ~filename out ~line ~col_start ~col_end =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected one diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer code") lower_diag_code d.code;
      assert_equal ~msg:(label ^ ": origin") Diagnostic.Lowering d.origin;
      assert_bool (label ^ ": inner ABAS-E2401") (includes d.message lower_inner);
      assert_bool
        (label ^ ": stable message")
        (includes d.message lower_message);
      (match d.primary with
       | None -> assert_failure (label ^ ": expected primary location")
       | Some loc ->
           assert_equal ~msg:(label ^ ": filename") filename loc.filename;
           assert_equal ~msg:(label ^ ": line") line loc.line_start;
           assert_equal ~msg:(label ^ ": col_start") col_start loc.col_start;
           assert_equal ~msg:(label ^ ": col_end") col_end loc.col_end)

let compile_cli ~filename source =
  Adabasic_canonical_cli.compile_source ~filename source

let compile_surface source = Surface.parse_and_compile source

(* —— 1. Hostile SharedPaidTo REJECT —— *)

let hostile_shared_paid_to =
  contract ~name:"SharedPaidTo" ~purpose:"SPENDING"
    ~body:{|REJECT "always reject"|}

let test_hostile_shared_paid_to_cli _ =
  let out = compile_cli ~filename:"hostile-shared-paid-to.abas" hostile_shared_paid_to in
  assert_exact_e2401 ~label:"cli SharedPaidTo REJECT"
    ~filename:"hostile-shared-paid-to.abas" out ~line:4 ~col_start:1 ~col_end:23

let test_hostile_shared_paid_to_surface _ =
  let out = compile_surface hostile_shared_paid_to in
  assert_exact_e2401 ~label:"surface SharedPaidTo REJECT" ~filename:"<input>" out
    ~line:4 ~col_start:1 ~col_end:23

(* —— 2. FamilyAlwaysAccept REJECT —— *)

let test_family_always_accept_reject _ =
  let src =
    contract ~name:"FamilyAlwaysAccept" ~purpose:"SPENDING"
      ~body:{|REJECT "always reject"|}
  in
  let out = compile_cli ~filename:"family-always-accept-reject.abas" src in
  assert_exact_e2401 ~label:"FamilyAlwaysAccept REJECT"
    ~filename:"family-always-accept-reject.abas" out ~line:4 ~col_start:1
    ~col_end:23

(* —— 3. Fc01Vesting: name must not own a weaker teaching fallthrough ——
   Today F1 rejects the Main/teaching envelope, discards that error, then
   teaching succeeds. Desired: no name-selected FC01 ownership on the
   enrolled route — body-owned teaching must match an honest rename, and a
   rejecting body under the FC01 name must be final E2401 (not a discarded
   envelope error followed by another lowerer). *)

let teaching_signer_source ~name =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8
VALIDATOR Main SPENDING
PARAMETER TxSigners AS Signers
REQUIRE SIGNER_PRESENT(TxSigners, "%s")
ACCEPT
END VALIDATOR
END CONTRACT
|}
    name signer_hex

let test_fc01_teaching_body_matches_rename _ =
  let fc01 = teaching_signer_source ~name:"Fc01Vesting" in
  let renamed = teaching_signer_source ~name:"HonestSignerBody" in
  let out_fc01 = compile_cli ~filename:"fc01-teaching.abas" fc01 in
  let out_renamed = compile_cli ~filename:"honest-teaching.abas" renamed in
  let uplc name out =
    match out.Compile.artifacts with
    | Some arts -> arts.Backend_artifacts.uplc_text
    | None ->
        assert_failure
          (name ^ " must compile as body-owned teaching: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let u_fc01 = uplc "Fc01Vesting" out_fc01 in
  let u_renamed = uplc "HonestSignerBody" out_renamed in
  assert_equal ~msg:"Fc01Vesting teaching body == renamed body UPLC" u_renamed
    u_fc01;
  let arts =
    match out_fc01.artifacts with Some a -> a | None -> assert_failure "arts"
  in
  assert_bool "body signer accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "wrong signer rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~signatories:[ decode_hex other_signer_hex ] ())))

let test_fc01_reject_is_final_e2401 _ =
  let src =
    contract ~name:"Fc01Vesting" ~purpose:"SPENDING"
      ~body:{|REJECT "always reject"|}
  in
  let out = compile_cli ~filename:"fc01-reject.abas" src in
  assert_exact_e2401 ~label:"Fc01Vesting REJECT" ~filename:"fc01-reject.abas" out
    ~line:4 ~col_start:1 ~col_end:23
(* —— 4. Honest [ACCEPT]: body-owned, purpose-gated, rename-stable —— *)

let accept_body = "ACCEPT"

let test_honest_accept_rename_and_purpose _ =
  let src = contract ~name:"HonestAccept" ~purpose:"SPENDING" ~body:accept_body in
  let renamed =
    contract ~name:"RenamedAccept" ~purpose:"SPENDING" ~body:accept_body
  in
  let out = compile_cli ~filename:"honest-accept.abas" src in
  let out_r = compile_cli ~filename:"renamed-accept.abas" renamed in
  let arts_of label out =
    match out.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          (label ^ " must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let arts = arts_of "HonestAccept" out in
  let arts_r = arts_of "RenamedAccept" out_r in
  assert_equal ~msg:"rename preserves UPLC" arts.uplc_text arts_r.uplc_text;
  assert_bool "spending context accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "minting context rejects (purpose gate)"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

(* —— 5–7. CONTEXT rename + source mutation + comment non-interference —— *)

let fc05_port =
  let rel = "examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas" in
  match Sys.getenv_opt "ADABASIC_FC05_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let read_file path = In_channel.with_open_text path In_channel.input_all

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw =
    Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label)
  in
  String.sub raw 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let output ~pkh ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let vault_ctx ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         {
           tx_id = "source-truth-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "";
         })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let test_context_rename_preserves_policy _ =
  let source = read_file fc05_port in
  let renamed =
    source
    |> Str.global_replace (Str.regexp_string "FamilyVaultPort") "RenamedVault"
    |> Str.global_replace (Str.regexp_string "VALIDATOR Vault SPENDING")
         "VALIDATOR RenamedPolicy SPENDING"
  in
  let out = compile_surface renamed in
  let arts =
    match out.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          ("CONTEXT rename must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let ben = pkh_string "rename-ben" in
  let cust = pkh_string "rename-cust" in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 4000;
        data_i 25 ]
  in
  let claim = data_constr 0 [] in
  assert_bool "renamed claim accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (vault_ctx ~redeemer:claim ~datum
             ~outputs:[ output ~pkh:ben ~lovelace:25 ]
             ~signatories:[ ben ] ~lower:4000)));
  assert_bool "renamed claim rejects wrong signer"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (vault_ctx ~redeemer:claim ~datum
             ~outputs:[ output ~pkh:ben ~lovelace:25 ]
             ~signatories:[ cust ] ~lower:4000)))

let test_context_operand_mutation_changes_behavior _ =
  let source = read_file fc05_port in
  let out = compile_surface source in
  let arts =
    match out.artifacts with
    | Some a -> a
    | None -> assert_failure "FC05 port must compile"
  in
  let ben = pkh_string "mut-ben" in
  let cust = pkh_string "mut-cust" in
  let datum_ok =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 4000;
        data_i 25 ]
  in
  let claim = data_constr 0 [] in
  assert_bool "baseline claim accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (vault_ctx ~redeemer:claim ~datum:datum_ok
             ~outputs:[ output ~pkh:ben ~lovelace:25 ]
             ~signatories:[ ben ] ~lower:4000)));
  assert_bool "underpayment rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (vault_ctx ~redeemer:claim ~datum:datum_ok
             ~outputs:[ output ~pkh:ben ~lovelace:24 ]
             ~signatories:[ ben ] ~lower:4000)))

let test_comment_mutation_preserves_uplc _ =
  let src = teaching_signer_source ~name:"HonestSignerBody" in
  let commented =
    "REM noise must not change policy\n" ^ src ^ "\n' trailing comment\n"
  in
  let out = compile_cli ~filename:"signer.abas" src in
  let out_c = compile_cli ~filename:"signer-commented.abas" commented in
  match out.artifacts, out_c.artifacts with
  | Some a, Some b ->
      assert_equal ~msg:"comment mutation preserves UPLC" a.uplc_text b.uplc_text
  | _ -> assert_failure "both comment variants must compile"

(* —— 8. Zero / multi / mixed-CONTEXT ownership is final —— *)

let assert_final_lower ~label ~filename source =
  let out = compile_cli ~filename source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer ABAS-LOWER") lower_diag_code d.code;
      assert_equal ~msg:(label ^ ": origin lowering") Diagnostic.Lowering
        d.origin;
      assert_bool (label ^ ": inner ABAS-E2401") (includes d.message lower_inner);
      assert_bool (label ^ ": has primary") (Option.is_some d.primary)

let test_zero_validator_final _ =
  let src =
    {|CONTRACT Empty
TARGET Cardano.PlutusV3
END CONTRACT
|}
  in
  assert_final_lower ~label:"zero validators" ~filename:"empty.abas" src

let test_multi_validator_final _ =
  let src =
    {|CONTRACT Multi
TARGET Cardano.PlutusV3
VALIDATOR A SPENDING
ACCEPT
END VALIDATOR
VALIDATOR B SPENDING
ACCEPT
END VALIDATOR
END CONTRACT
|}
  in
  assert_final_lower ~label:"multi validators" ~filename:"multi.abas" src

let test_mixed_context_final _ =
  let src =
    {|CONTRACT Mixed
TARGET Cardano.PlutusV3
VALIDATOR WithCtx SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
ACCEPT
END VALIDATOR
VALIDATOR Bare SPENDING
ACCEPT
END VALIDATOR
END CONTRACT
|}
  in
  assert_final_lower ~label:"mixed CONTEXT" ~filename:"mixed.abas" src

let test_malformed_context_owned_lowering _ =
  (* CONTEXT residual failure must be final with Lowering origin — not a
     Parser-origin ABAS-CHECK fallthrough. *)
  let src =
    {|CONTRACT BadCtx
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
ACCEPT
END VALIDATOR
END CONTRACT
|}
  in
  let out = compile_cli ~filename:"bad-ctx.abas" src in
  assert_bool "malformed CONTEXT: no artifacts" (out.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure "malformed CONTEXT: expected diagnostic"
  | d :: rest ->
      assert_equal ~msg:"malformed CONTEXT: only one diagnostic" [] rest;
      assert_equal ~msg:"malformed CONTEXT: outer ABAS-LOWER" lower_diag_code
        d.code;
      assert_equal ~msg:"malformed CONTEXT: origin lowering"
        Diagnostic.Lowering d.origin;
      assert_bool "malformed CONTEXT: retains CTX core detail"
        (includes d.message "ABAS-CTX-CORE");
      assert_bool "malformed CONTEXT: has primary" (Option.is_some d.primary)

(* —— Shared product examples: body-owned policies (WO step 7) —— *)

let examples_adabasic_dir =
  let rel = "examples/adabasic" in
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    Filename.concat
      (Filename.dirname Sys.argv.(0))
      (Filename.concat "../../../../" rel)

let example_abas name = Filename.concat examples_adabasic_dir (name ^ ".abas")

let compile_example_file name =
  let path = example_abas name in
  assert_bool (path ^ " exists") (Sys.file_exists path);
  let source = read_file path in
  let out = compile_cli ~filename:path source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (Printf.sprintf "%s must compile: %s" name
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let test_shared_product_layout _ =
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "product example %s.abas present" name)
        (Sys.file_exists (example_abas name)))
    [ "always_accept"; "shared_signer"; "shared_valid_from" ];
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "%s.abas must not remain a product example" name)
        (not (Sys.file_exists (example_abas name)));
      let legacy =
        Filename.concat examples_adabasic_dir
          (Filename.concat "legacy" (name ^ ".abas"))
      in
      assert_bool
        (Printf.sprintf "%s archived under legacy/" name)
        (Sys.file_exists legacy))
    [ "shared_paid_to"; "shared_signer_count" ]

let test_always_accept_purpose_gate _ =
  let arts = compile_example_file "always_accept" in
  assert_bool "always-accept accepts Spending"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "always-accept rejects Minting"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

let test_shared_signer_enforces_literal _ =
  let arts = compile_example_file "shared_signer" in
  assert_bool "shared_signer accepts teaching keyhash"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "shared_signer rejects other keyhash"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~signatories:[ decode_hex other_signer_hex ] ())))

let test_shared_valid_from_enforces_deadline _ =
  let arts = compile_example_file "shared_valid_from" in
  assert_bool "shared_valid_from accepts at deadline"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~lower:1000 ())));
  assert_bool "shared_valid_from rejects below deadline"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~lower:999 ())))

let suite =
  "ox-source-truth-p0"
  >::: [
         "hostile SharedPaidTo REJECT via compile_source" >:: test_hostile_shared_paid_to_cli;
         "hostile SharedPaidTo REJECT via Surface.parse_and_compile"
         >:: test_hostile_shared_paid_to_surface;
         "FamilyAlwaysAccept REJECT is E2401" >:: test_family_always_accept_reject;
         "Fc01Vesting teaching body is rename-equivalent"
         >:: test_fc01_teaching_body_matches_rename;
         "Fc01Vesting REJECT is final E2401" >:: test_fc01_reject_is_final_e2401;
         "honest ACCEPT rename + purpose gate"
         >:: test_honest_accept_rename_and_purpose;
         "CONTEXT rename preserves policy" >:: test_context_rename_preserves_policy;
         "CONTEXT operand mutation changes behavior"
         >:: test_context_operand_mutation_changes_behavior;
         "comment mutation preserves UPLC" >:: test_comment_mutation_preserves_uplc;
         "zero-validator ownership is final" >:: test_zero_validator_final;
         "multi-validator ownership is final" >:: test_multi_validator_final;
         "mixed-CONTEXT ownership is final" >:: test_mixed_context_final;
         "malformed CONTEXT is owned lowering"
         >:: test_malformed_context_owned_lowering;
         "shared product layout is source-truthful"
         >:: test_shared_product_layout;
         "always_accept purpose-gates"
         >:: test_always_accept_purpose_gate;
         "shared_signer enforces teaching keyhash"
         >:: test_shared_signer_enforces_literal;
         "shared_valid_from enforces deadline"
         >:: test_shared_valid_from_enforces_deadline;
       ]

let () = run_test_tt_main suite
