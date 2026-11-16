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

(* LD-A2 (lane 89): a context-free SPENDING REJECT is refused at check
   time, so the final refusal arrives as the check diagnostic (code
   ABAS-E2401, Typing origin) instead of the old ABAS-LOWER lowering
   wrapper. The test's intent is unchanged: the refusal is final — no
   artifact, exactly one diagnostic, still located at the REJECT. *)
let check_diag_code = "ABAS-E2401"

let check_diag_message =
  "has no supported lowering for a SPENDING validator without CONTEXT"

let assert_exact_e2401 ~label ~filename out ~line ~col_start ~col_end =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected one diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer code") check_diag_code d.code;
      assert_equal ~msg:(label ^ ": origin") Diagnostic.Typing d.origin;
      assert_bool
        (label ^ ": stable message")
        (includes d.message check_diag_message);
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
REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash("%s"))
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
    match out_fc01.Compile.artifacts with Some a -> a | None -> assert_failure "arts"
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

(** Shared-example paths come only from dune:
    1. preferred: [setenv NAME %{dep:exact/path}] on the test stanza, or
    2. fallback: the exact [%{dep:...}] string baked into
       [Ox_source_truth_paths] at build time, resolved as written or
       beside [Sys.executable_name] (dune places deps next to the test
       binary).

    Never rediscover examples from [cwd] or by scanning for filenames. *)
let resolve_baked baked =
  if Sys.file_exists baked then baked
  else
    let beside_exe =
      Filename.concat (Filename.dirname Sys.executable_name) baked
    in
    if Sys.file_exists beside_exe then beside_exe else baked

let require_dep_env ~baked name =
  let baked = resolve_baked baked in
  match Sys.getenv_opt name with
  | Some path when Sys.file_exists path -> path
  | Some path ->
      assert_failure
        (Printf.sprintf "%s points at missing path: %s" name path)
  | None when Sys.file_exists baked ->
      (* [dune exec] does not apply the test stanza [setenv]; the baked
         path is still an exact dune [%{dep:...}] expansion. *)
      baked
  | None ->
      assert_failure
        (Printf.sprintf
           "%s must be set by dune via an exact %%{dep:...} path (or the \
            baked %%{dep} path must exist for dune exec): missing %s"
           name baked)

let fc05_port () =
  require_dep_env ~baked:Ox_source_truth_paths.fc05_port "ADABASIC_FC05_PORT"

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
  (* WO mandates contract-name invariance. Validator-name rename is out of
     scope for this P0: [Basic_context_residual] derives scope from
     [validator.name], so entrypoint renames change UPLC by construction.
     Rename only [FamilyVaultPort] here. *)
  let source = read_file (fc05_port ()) in
  let renamed =
    Str.global_replace (Str.regexp_string "FamilyVaultPort") "RenamedVault"
      source
  in
  assert_bool "contract-name rename changed source text"
    (not (String.equal source renamed));
  assert_bool "validator entrypoint name left unchanged"
    (includes renamed "VALIDATOR Vault SPENDING");
  let out_base = compile_surface source in
  let out = compile_surface renamed in
  let arts_of label out =
    match out.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          (label ^ " must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let arts_base = arts_of "CONTEXT baseline" out_base in
  let arts = arts_of "CONTEXT rename" out in
  assert_equal ~msg:"contract-name-only rename preserves UPLC"
    arts_base.uplc_text arts.uplc_text;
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
  (* Mutate a checked source operand (Claim signer field), not merely the
     runtime ScriptContext. Baseline Claim requires [beneficiary]; the mutant
     requires [custodian] instead. *)
  let source = read_file (fc05_port ()) in
  let mutated =
    Str.global_replace
      (Str.regexp_string "REQUIRE TRANSACTION_SIGNED_BY(beneficiary)")
      "REQUIRE TRANSACTION_SIGNED_BY(custodian)" source
  in
  assert_bool "source operand mutation actually changed text"
    (not (String.equal source mutated));
  let out = compile_surface source in
  let out_m = compile_surface mutated in
  let arts_of label out =
    match out.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          (label ^ " must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let arts = arts_of "FC05 port baseline" out in
  let arts_m = arts_of "FC05 port mutant" out_m in
  assert_bool "source operand mutation changes UPLC"
    (not (String.equal arts.uplc_text arts_m.uplc_text));
  let ben = pkh_string "mut-ben" in
  let cust = pkh_string "mut-cust" in
  let datum_ok =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 4000;
        data_i 25 ]
  in
  let claim = data_constr 0 [] in
  let claim_ctx =
    vault_ctx ~redeemer:claim ~datum:datum_ok
      ~outputs:[ output ~pkh:ben ~lovelace:25 ]
      ~signatories:[ ben ] ~lower:4000
  in
  assert_bool "baseline claim accepts with beneficiary signature"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts claim_ctx));
  assert_bool "mutated claim rejects same beneficiary-only context"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts_m claim_ctx))

(* —— Filename-only invariance: same source bytes, different ~filename ——
   Existing rename / comment tests also rewrite CONTRACT names or insert
   REM lines. This case keeps the source buffer byte-identical. *)

let filename_invariant_source =
  contract ~name:"FilenameInvariant" ~purpose:"SPENDING" ~body:"ACCEPT"

let test_filename_only_invariance _ =
  let out_a = compile_cli ~filename:"alpha.abas" filename_invariant_source in
  let out_b =
    compile_cli ~filename:"nested/beta-other.abas" filename_invariant_source
  in
  let arts_of label out =
    match out.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          (label ^ " must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  let arts_a = arts_of "filename alpha" out_a in
  let arts_b = arts_of "filename beta" out_b in
  assert_equal ~msg:"filename-only: byte-identical UPLC" arts_a.uplc_text
    arts_b.uplc_text;
  assert_bool "filename-only alpha accepts Spending"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts_a (spending_ctx ())));
  assert_bool "filename-only beta accepts Spending"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts_b (spending_ctx ())));
  assert_bool "filename-only alpha rejects Minting"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts_a (minting_ctx ())));
  assert_bool "filename-only beta rejects Minting"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts_b (minting_ctx ())))

let test_comment_mutation_preserves_uplc _ =
  let src = teaching_signer_source ~name:"HonestSignerBody" in
  let commented =
    "REM noise must not change policy\n" ^ src ^ "\n' trailing comment\n"
  in
  let out = compile_cli ~filename:"signer.abas" src in
  let out_c = compile_cli ~filename:"signer-commented.abas" commented in
  match out.Compile.artifacts, out_c.Compile.artifacts with
  | Some a, Some b ->
      assert_equal ~msg:"comment mutation preserves UPLC" a.uplc_text b.uplc_text
  | _ -> assert_failure "both comment variants must compile"

(* —— 8. Zero / multi / mixed-CONTEXT ownership is final —— *)

(* These shapes fail before any validator body check (empty envelope,
   multi-validator routing) so the lowering wrapper still owns them. *)
let lower_diag_code = "ABAS-LOWER"

let assert_final_lower ~label ~filename source =
  let out = compile_cli ~filename source in
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer ABAS-LOWER") lower_diag_code d.code;
      assert_equal ~msg:(label ^ ": origin lowering") Diagnostic.Lowering
        d.origin;
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the lowering message is bare. *)
      assert_bool (label ^ ": bare message")
        (not (includes d.message "[ABAS-"));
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
  (* EP-ADABASIC M2 flips this pin on purpose: a trivial SPENDING
     CONTEXT body (lone ACCEPT) now compiles through the general
     lowering (WO-EP-ADABASIC M2: trivial programs compile) — a
     purpose-guarded accept, not a CTX-CORE refusal. *)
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
  match out.Compile.artifacts with
  | None ->
      assert_failure "trivial CONTEXT now compiles: expected artifacts"
  | Some arts ->
      assert_bool "trivial CONTEXT accepts spending"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
      assert_bool "trivial CONTEXT rejects minting"
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

(* —— Shared product examples: body-owned policies (WO step 7) ——
   Paths come only from dune %{dep:...} env or the baked %{dep} string
   resolved beside [Sys.executable_name] — never from cwd or filename
   rediscovery. *)

let always_accept_path () =
  require_dep_env ~baked:Ox_source_truth_paths.always_accept
    "ADABASIC_ALWAYS_ACCEPT"

let shared_signer_path () =
  require_dep_env ~baked:Ox_source_truth_paths.shared_signer
    "ADABASIC_SHARED_SIGNER"

let shared_valid_from_path () =
  require_dep_env ~baked:Ox_source_truth_paths.shared_valid_from
    "ADABASIC_SHARED_VALID_FROM"

let legacy_shared_paid_to_path () =
  require_dep_env ~baked:Ox_source_truth_paths.legacy_shared_paid_to
    "ADABASIC_LEGACY_SHARED_PAID_TO"

let legacy_shared_signer_count_path () =
  require_dep_env ~baked:Ox_source_truth_paths.legacy_shared_signer_count
    "ADABASIC_LEGACY_SHARED_SIGNER_COUNT"

let examples_adabasic_dir () =
  Filename.dirname (always_accept_path ())

let compile_example_path path =
  let source = read_file path in
  let out = compile_cli ~filename:path source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (Printf.sprintf "%s must compile: %s" path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

(** Public [adabasic check] for archived CHECK-ONLY fixtures. Library
    [check_source] alone is not enough — the review requires the real CLI.
    Prefer the dune-generated realpath build dep so [dune exec] from a clean
    archive builds and locates [adabasic_main.exe]; env remains an override. *)
let ox_cli =
  match Sys.getenv_opt "ADABASIC_OX_CLI" with
  | Some path -> path
  | None ->
      let path = Ox_cli_path_source_truth.path in
      if not (Sys.file_exists path) then
        failwith ("ox-source-truth: missing CLI build dep: " ^ path);
      path

let run_public_check path =
  assert_bool ("adabasic CLI missing at " ^ ox_cli) (Sys.file_exists ox_cli);
  let stdout_path = Filename.temp_file "adabasic-ox-check-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-ox-check-" ".stderr" in
  let read p = In_channel.with_open_bin p In_channel.input_all in
  let remove p = try Sys.remove p with Sys_error _ -> () in
  let close_fd fd = try Unix.close fd with Unix.Unix_error _ -> () in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let argv = [| ox_cli; "check"; path |] in
  let pid = Unix.create_process ox_cli argv Unix.stdin stdout_fd stderr_fd in
  close_fd stdout_fd;
  close_fd stderr_fd;
  let _, status = Unix.waitpid [] pid in
  let code =
    match status with
    | Unix.WEXITED c -> c
    | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
  in
  let stdout = read stdout_path in
  let stderr = read stderr_path in
  remove stdout_path;
  remove stderr_path;
  (code, stdout, stderr)

let test_shared_product_layout _ =
  List.iter
    (fun (label, path) ->
      assert_bool (Printf.sprintf "product example %s present" label)
        (Sys.file_exists path))
    [ ("always_accept", always_accept_path ());
      ("shared_signer", shared_signer_path ());
      ("shared_valid_from", shared_valid_from_path ()) ];
  let always_source = read_file (always_accept_path ()) in
  assert_bool "always_accept uses its approved contract identity"
    (includes always_source "CONTRACT AlwaysAccept\n");
  assert_bool "always_accept does not claim shared-corpus membership"
    (not (includes always_source "CONTRACT SharedAlwaysAccept\n"));
  let product_dir = examples_adabasic_dir () in
  List.iter
    (fun name ->
      let product = Filename.concat product_dir (name ^ ".abas") in
      assert_bool
        (Printf.sprintf "%s.abas must not remain a product example" name)
        (not (Sys.file_exists product)))
    [ "shared_paid_to"; "shared_signer_count" ];
  assert_bool "shared_paid_to archived under legacy/"
    (Sys.file_exists (legacy_shared_paid_to_path ()));
  assert_bool "shared_signer_count archived under legacy/"
    (Sys.file_exists (legacy_shared_signer_count_path ()));
  List.iter
    (fun (label, path) ->
      let source = read_file path in
      assert_bool (label ^ ": canonical ' comments (not %)")
        (String.length source > 0
        && source.[0] = '\''
        && (not (includes source "\n% "))
        && (not (String.length source >= 2 && source.[0] = '%')));
      assert_bool (label ^ ": historical CHECK-ONLY banner")
        (includes source "CHECK-ONLY" || includes source "HISTORICAL");
      (match Adabasic_canonical_cli.check_source ~filename:path source with
      | Ok _ -> ()
      | Error error ->
          assert_failure
            (Printf.sprintf "%s must pass library check: %s" label
               (Syntax.error_to_string error)));
      let code, stdout, stderr = run_public_check path in
      assert_equal ~msg:(label ^ " public adabasic check exit 0")
        ~printer:string_of_int 0 code;
      assert_bool
        (Printf.sprintf "%s public check prints ok (out=%S err=%S)" label
           stdout stderr)
        (includes stdout "ok:" || includes stdout "ok "))
    [ ("legacy shared_paid_to", legacy_shared_paid_to_path ());
      ("legacy shared_signer_count", legacy_shared_signer_count_path ()) ]

(* EP-ADABASIC M1: always_accept migrated to the R1 form — it accepts
   in any role. This pin flipped on purpose. *)
let test_always_accept_accepts_any_role _ =
  let arts = compile_example_path (always_accept_path ()) in
  assert_bool "always-accept accepts Spending"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "always-accept accepts Minting (R1: no purpose, no context)"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

let test_shared_signer_enforces_literal _ =
  let arts = compile_example_path (shared_signer_path ()) in
  assert_bool "shared_signer accepts teaching keyhash"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "shared_signer rejects other keyhash"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~signatories:[ decode_hex other_signer_hex ] ())))

(** Checked [LIST OF PaymentKeyHash MAX 8] must bound the live signatory walk.
    Within-bound matching succeeds; a matching key only in ninth position must
    reject (overflow before membership), not silently succeed via an unbounded
    walk. *)
let test_shared_signer_max8_bound _ =
  let arts = compile_example_path (shared_signer_path ()) in
  let filler = String.make 28 '\x01' in
  let within_bound =
    [ filler; filler; filler; filler; filler; filler; filler; signer_bytes ]
  in
  let ninth_matching =
    [ filler; filler; filler; filler; filler; filler; filler; filler;
      signer_bytes ]
  in
  assert_bool "MAX 8 within-bound matching signer accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~signatories:within_bound ())));
  assert_bool "MAX 8 overflows before ninth matching signer"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (spending_ctx ~signatories:ninth_matching ())))

(** Supported signer REQUIRE then unsupported REJECT: E2401 primary must name
    the REJECT (first unsupported statement), not the earlier REQUIRE.
    The validator is parameterized, so the LD-A2 check post-pass exempts
    it and the refusal stays lowering-shaped (ABAS-LOWER wrapper). *)
let assert_exact_e2401_lowering ~label ~filename out ~line ~col_start ~col_end =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected one diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer code") "ABAS-LOWER" d.code;
      assert_equal ~msg:(label ^ ": origin") Diagnostic.Lowering d.origin;
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the lowering message is bare. *)
      assert_bool (label ^ ": bare message")
        (not (includes d.message "[ABAS-"));
      assert_bool (label ^ ": stable message")
        (includes d.message
           "checked validator body has no supported AdaBasic lowering");
      (match d.primary with
      | None -> assert_failure (label ^ ": expected primary location")
      | Some loc ->
          assert_equal ~msg:(label ^ ": filename") filename loc.filename;
          assert_equal ~msg:(label ^ ": line") line loc.line_start;
          assert_equal ~msg:(label ^ ": col_start") col_start loc.col_start;
          assert_equal ~msg:(label ^ ": col_end") col_end loc.col_end)

let test_signer_require_then_reject_e2401_at_reject _ =
  let src =
    Printf.sprintf
      {|CONTRACT SignerThenReject
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8
VALIDATOR Main SPENDING
PARAMETER TxSigners AS Signers
REQUIRE SIGNER_PRESENT(TxSigners, PaymentKeyHash("%s"))
REJECT "unsupported after require"
END VALIDATOR
END CONTRACT
|}
      signer_hex
  in
  let out = compile_cli ~filename:"signer-then-reject.abas" src in
  (* REJECT line is 7; columns cover the REJECT statement. *)
  assert_exact_e2401_lowering ~label:"signer REQUIRE then REJECT"
    ~filename:"signer-then-reject.abas" out ~line:7 ~col_start:1 ~col_end:35

let test_shared_valid_from_enforces_deadline _ =
  let arts = compile_example_path (shared_valid_from_path ()) in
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
         "filename-only invariance preserves UPLC"
         >:: test_filename_only_invariance;
         "comment mutation preserves UPLC" >:: test_comment_mutation_preserves_uplc;
         "zero-validator ownership is final" >:: test_zero_validator_final;
         "multi-validator ownership is final" >:: test_multi_validator_final;
         "mixed-CONTEXT ownership is final" >:: test_mixed_context_final;
         "trivial CONTEXT compiles (general lowering)"
         >:: test_malformed_context_owned_lowering;
         "shared product layout is source-truthful"
         >:: test_shared_product_layout;
         "always_accept accepts in any role (R1)"
         >:: test_always_accept_accepts_any_role;
         "shared_signer enforces teaching keyhash"
         >:: test_shared_signer_enforces_literal;
         "shared_signer MAX 8 bounds live signatory walk"
         >:: test_shared_signer_max8_bound;
         "signer REQUIRE then REJECT points E2401 at REJECT"
         >:: test_signer_require_then_reject_e2401_at_reject;
         "shared_valid_from enforces deadline"
         >:: test_shared_valid_from_enforces_deadline;
       ]

let () = run_test_tt_main suite
