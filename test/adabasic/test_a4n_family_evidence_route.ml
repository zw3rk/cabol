(* FC05/FC06 retained support sources must compile through the same public
   source route as the family evidence emitter.  Parameterized artifacts use
   declared PARAMETER order followed by the ScriptContext:

     Claim  : Beneficiary, Deadline, MinimumPaid, ctx
     Cancel : Custodian, ctx
     Refund : Seller, Deadline, ctx

   PaymentKeyHash parameters are raw UPLC ByteString constants, PosixTime and
   Lovelace parameters are raw UPLC Integer constants, and ctx is UPLC Data. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module F05 = Basic_fc05_residual
module F06 = Basic_fc06_residual

let resolve name relative candidates =
  match Sys.getenv_opt name with
  | Some value when Sys.file_exists value -> value
  | _ ->
      let candidates =
        Filename.concat (Sys.getcwd ()) relative
        :: List.map (Filename.concat (Filename.dirname Sys.argv.(0))) candidates
      in
      (match List.find_opt Sys.file_exists candidates with
       | Some path -> path
       | None -> assert_failure (name ^ " cannot be resolved"))

let cli =
  resolve "ADABASIC_A4N_CLI" "_build/default/src/adabasic/adabasic_main.exe"
    [ "../../src/adabasic/adabasic_main.exe" ]

let claim_path =
  resolve "ADABASIC_A4N_FC05_CLAIM"
    "examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas"
    [ "../../../../examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas" ]

let cancel_path =
  resolve "ADABASIC_A4N_FC05_CANCEL"
    "examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas"
    [ "../../../../examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas" ]

let refund_path =
  resolve "ADABASIC_A4N_FC06_REFUND"
    "examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas"
    [ "../../../../examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas" ]

let read_file path = In_channel.with_open_bin path In_channel.input_all

let sha256 text =
  Digestif.SHA256.(to_hex (digest_string text))

let assert_exact_source label path expected_bytes expected_sha =
  let source = read_file path in
  assert_equal ~msg:(label ^ " source bytes") expected_bytes
    (String.length source);
  assert_equal ~msg:(label ^ " source SHA-256") expected_sha (sha256 source);
  source

let diagnostics_text diagnostics =
  String.concat "; " (List.map Diagnostic.to_string diagnostics)

let artifacts_of label (outcome : Compile.compile_outcome) =
  assert_bool
    (Printf.sprintf "%s has error diagnostics: %s" label
       (diagnostics_text outcome.diagnostics))
    (not (Diagnostic.has_error outcome.diagnostics));
  match outcome.artifacts with
  | None -> assert_failure (label ^ " produced no artifact")
  | Some artifacts ->
      assert_equal ~msg:(label ^ " residual mode")
        (Some Backend_artifacts.Residual) artifacts.residual_mode;
      assert_bool (label ^ " source map")
        (match artifacts.source_map_v3 with
         | Some map -> String.length map > 0
         | None -> false);
      artifacts

module Cli = struct
  type result = { status : int; stdout : string; stderr : string }

  let run args =
    let stdout_path = Filename.temp_file "adabasic-a4n-" ".stdout" in
    let stderr_path = Filename.temp_file "adabasic-a4n-" ".stderr" in
    let command =
      String.concat " " (List.map Filename.quote (cli :: args))
      ^ " >" ^ Filename.quote stdout_path
      ^ " 2>" ^ Filename.quote stderr_path
    in
    let status = Sys.command command in
    let stdout = read_file stdout_path in
    let stderr = read_file stderr_path in
    Sys.remove stdout_path;
    Sys.remove stderr_path;
    { status; stdout; stderr }

  let compile path =
    let output = Filename.temp_file "adabasic-a4n-" ".uplc" in
    Sys.remove output;
    let result = run [ "compile"; path; "-o"; output ] in
    let artifact = if Sys.file_exists output then Some (read_file output) else None in
    Option.iter (fun _ -> Sys.remove output) artifact;
    (result, artifact)
end

let with_final_newline text =
  if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n"
  else text

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

(* Lane 96: only the non-catalog Refund stem keeps the public route. The
   factory-owned Claim/Cancel stems refuse it (see
   assert_factory_stem_refuses below). *)
let assert_public_routes label path expected_bytes expected_sha =
  let source = assert_exact_source label path expected_bytes expected_sha in
  (match Syntax_parser.parse ~filename:path source with
   | Ok _ -> ()
   | Error error ->
       assert_failure (label ^ " parse failed: " ^ Syntax.error_to_string error));
  (match Adabasic_canonical_cli.check_source ~filename:path source with
   | Ok _ -> ()
   | Error error ->
       assert_failure (label ^ " check failed: " ^ Syntax.error_to_string error));
  List.iter
    (fun (command, expected) ->
      let result = Cli.run [ command; path ] in
      assert_equal
        ~msg:
          (Printf.sprintf "%s public %s: stdout=%S stderr=%S" label command
             result.stdout result.stderr)
        expected result.status)
    [ ("parse", 0); ("check", 0) ];
  let surface = artifacts_of (label ^ " Surface")
      (Surface.parse_and_compile source) in
  let library = artifacts_of (label ^ " compile_source")
      (Adabasic_canonical_cli.compile_source ~filename:path source) in
  assert_equal ~msg:(label ^ " Surface/library UPLC")
    surface.uplc_text library.uplc_text;
  let command, command_artifact = Cli.compile path in
  assert_equal
    ~msg:
      (Printf.sprintf "%s public compile: stdout=%S stderr=%S" label
         command.stdout command.stderr)
    0 command.status;
  (match command_artifact with
   | None -> assert_failure (label ^ " public compile wrote no artifact")
   | Some text ->
       assert_equal ~msg:(label ^ " library/command UPLC")
         (with_final_newline library.uplc_text) text);
  let alias =
    artifacts_of (label ^ " compile_source alias")
      (Adabasic_canonical_cli.compile_source
         ~filename:("renamed/path/" ^ Filename.basename path) source)
  in
  assert_equal ~msg:(label ^ " source path cannot select lowering")
    library.uplc_text alias.uplc_text;
  surface

(* Lane 96 (R3-N3 option (a)): the bare public route of a factory-owned
   Claim/Cancel stem refuses with the ABAS-E2401 contract-route hint at the
   VALIDATOR construct span (check == compile). The stem keeps its source
   identity pins; its verdicts move to the enrolled route. *)
let assert_factory_stem_refuses label path expected_bytes expected_sha =
  let source = assert_exact_source label path expected_bytes expected_sha in
  (match Syntax_parser.parse ~filename:path source with
   | Ok _ -> ()
   | Error error ->
       assert_failure (label ^ " parse failed: " ^ Syntax.error_to_string error));
  (match Adabasic_canonical_cli.check_source ~filename:path source with
   | Ok _ -> assert_failure (label ^ " bare check must refuse with ABAS-E2401")
   | Error error ->
       let text = Syntax.error_to_string error in
       assert_bool
         (label ^ " bare check names ABAS-E2401: " ^ text)
         (contains_substr text "[ABAS-E2401]");
       assert_bool
         (label ^ " bare check carries the contract-route hint: " ^ text)
         (contains_substr text "carries PARAMETER bindings for the contract route");
       assert_bool
         (label ^ " bare check at the validator span: " ^ text)
         (contains_substr text ":3:1:"));
  let surface = Surface.parse_and_compile source in
  assert_bool
    (label ^ " bare compile must not produce artifacts")
    (Option.is_none surface.Compile.artifacts);
  (match surface.Compile.diagnostics with
   | diag :: _ ->
       let text = Diagnostic.to_string diag in
       assert_bool
         (label ^ " bare compile names ABAS-E2401: " ^ text)
         (contains_substr text "[ABAS-E2401]");
       assert_bool
         (label ^ " bare compile carries the hint: " ^ text)
         (contains_substr text "carries PARAMETER bindings for the contract route")
   | [] -> assert_failure (label ^ " bare compile carried no diagnostic"));
  List.iter
    (fun (command, expected) ->
      let result = Cli.run [ command; path ] in
      assert_equal
        ~msg:
          (Printf.sprintf "%s public %s: stdout=%S stderr=%S" label command
             result.stdout result.stderr)
        expected result.status)
    [ ("parse", 0); ("check", 1); ("compile", 1) ]

let key name =
  let bytes = Bytes.make 28 '\000' in
  Bytes.blit_string name 0 bytes 0 (min (String.length name) 28);
  bytes

let context ~signatories ~validity_lower ~output_addrs =
  let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs fixture

let foreign_purpose = function
  | U.Constr (tag, fields) ->
      U.Constr
        (tag,
         List.mapi
           (fun index field ->
             if index = 2 then U.Constr (Z.of_int 2, [ U.B (Bytes.of_string "x") ])
             else field)
           fields)
  | data -> data

let public_eval artifacts parameters ctx =
  Eval_reference.run_applied artifacts.Backend_artifacts.uplc_program
    (parameters @ [ U.Data ctx ])

let assert_same_verdict label public typed =
  let public_accept = Eval_reference.is_unit_success public in
  let typed_accept = Eval_reference.is_unit_success typed in
  let public_reject = Eval_reference.is_failure public in
  let typed_reject = Eval_reference.is_failure typed in
  assert_bool
    (Printf.sprintf "%s: public=%s typed=%s" label
       (Eval_reference.string_of_outcome public)
       (Eval_reference.string_of_outcome typed))
    ((public_accept && typed_accept) || (public_reject && typed_reject))

let f05_artifacts label result =
  match result with
  | Error error -> assert_failure (label ^ ": " ^ F05.error_to_string error)
  | Ok compiled -> artifacts_of label (F05.compile_outcome compiled)

let f06_artifacts label result =
  match result with
  | Error error -> assert_failure (label ^ ": " ^ F06.error_to_string error)
  | Ok compiled -> artifacts_of label (F06.compile_outcome compiled)

(* Lane 96: the bare public route of the FC05 Claim stem refuses (see
   assert_factory_stem_refuses); its verdicts move to the enrolled route.
   Parameter liveness is pinned through the factory bindings below. *)
let test_claim_public_parameter_abi _ =
  let source = read_file claim_path in
  assert_factory_stem_refuses "FC05 claim" claim_path 505
    "855eabf59660856b93f87304bf4c462638e12a0805042eca0d13dd24a1dc36d3";
  let ben = key "ben" and other = key "other" in
  let typed =
    f05_artifacts "typed FC05 claim"
      (F05.compile_claim_source ~filename:claim_path ~source ~beneficiary:ben
         ~deadline:(Z.of_int 1000) ~minimum:(Z.of_int 40))
  in
  let check_verdict label accept ctx =
    let got = Eval_reference.evaluate_validator_with_data typed ctx in
    if accept then
      assert_bool
        ("claim/" ^ label ^ ": expected accept, got "
        ^ Eval_reference.string_of_outcome got)
        (Eval_reference.is_unit_success got)
    else
      assert_bool
        ("claim/" ^ label ^ ": expected reject, got "
        ^ Eval_reference.string_of_outcome got)
        (Eval_reference.is_failure got)
  in
  check_verdict "accept" true
    (context ~signatories:[ Bytes.to_string ben ]
       ~validity_lower:1000 ~output_addrs:[ (Bytes.to_string ben, 40) ]);
  check_verdict "wrong signer" false
    (context ~signatories:[ Bytes.to_string other ]
       ~validity_lower:1000 ~output_addrs:[ (Bytes.to_string ben, 40) ]);
  check_verdict "early" false
    (context ~signatories:[ Bytes.to_string ben ]
       ~validity_lower:999 ~output_addrs:[ (Bytes.to_string ben, 40) ]);
  check_verdict "underpaid" false
    (context ~signatories:[ Bytes.to_string ben ]
       ~validity_lower:1000 ~output_addrs:[ (Bytes.to_string ben, 39) ]);
  check_verdict "purpose" false
    (foreign_purpose
       (context ~signatories:[ Bytes.to_string ben ] ~validity_lower:1000
          ~output_addrs:[ (Bytes.to_string ben, 40) ]));
  (* Nine outputs exceed the walk's UP TO 8 bound: the enrolled Claim
     traps (like the reference UP TO 1 overflow case) instead of capping,
     so the record rejects. *)
  check_verdict "bound" false
    (context ~signatories:[ Bytes.to_string ben ]
       ~validity_lower:1000
       ~output_addrs:(List.init 9 (fun _ -> (Bytes.to_string ben, 5))));
  (* The enrolled bindings are live: a second artifact bound to
     (other, 1500, 70) accepts the matching context, while mismatched
     beneficiary/deadline/minimum bindings reject it. *)
  let second =
    context ~signatories:[ Bytes.to_string other ] ~validity_lower:1500
      ~output_addrs:[ (Bytes.to_string other, 70) ]
  in
  let typed_other =
    f05_artifacts "typed FC05 claim other"
      (F05.compile_claim_source ~filename:claim_path ~source ~beneficiary:other
         ~deadline:(Z.of_int 1500) ~minimum:(Z.of_int 70))
  in
  assert_bool "claim parameters are live in declared order"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data typed_other second));
  assert_bool "claim beneficiary is live"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data typed second));
  let typed_deadline =
    f05_artifacts "typed FC05 claim deadline"
      (F05.compile_claim_source ~filename:claim_path ~source ~beneficiary:other
         ~deadline:(Z.of_int 1501) ~minimum:(Z.of_int 70))
  in
  assert_bool "claim deadline is live"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data typed_deadline second));
  let typed_minimum =
    f05_artifacts "typed FC05 claim minimum"
      (F05.compile_claim_source ~filename:claim_path ~source ~beneficiary:other
         ~deadline:(Z.of_int 1500) ~minimum:(Z.of_int 71))
  in
  assert_bool "claim minimum is live"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data typed_minimum second))

(* Lane 96: the bare public route of the FC05 Cancel stem refuses (see
   assert_factory_stem_refuses); its verdicts move to the enrolled route.
   Custodian liveness is pinned through the factory binding below. *)
let test_cancel_public_parameter_abi _ =
  let source = read_file cancel_path in
  assert_factory_stem_refuses "FC05 cancel" cancel_path 190
    "f6e693bee70da7281a7c033d426112e0a27e584adf1d5909c80218551073cd34";
  let cust = key "cust" and other = key "other" in
  let typed =
    f05_artifacts "typed FC05 cancel"
      (F05.compile_cancel_source ~filename:cancel_path ~source ~custodian:cust)
  in
  let check_verdict label accept ctx =
    let got = Eval_reference.evaluate_validator_with_data typed ctx in
    if accept then
      assert_bool
        ("cancel/" ^ label ^ ": expected accept, got "
        ^ Eval_reference.string_of_outcome got)
        (Eval_reference.is_unit_success got)
    else
      assert_bool
        ("cancel/" ^ label ^ ": expected reject, got "
        ^ Eval_reference.string_of_outcome got)
        (Eval_reference.is_failure got)
  in
  check_verdict "accept" true
    (context ~signatories:[ Bytes.to_string cust ]
       ~validity_lower:0 ~output_addrs:[]);
  check_verdict "wrong signer" false
    (context ~signatories:[ Bytes.to_string other ]
       ~validity_lower:0 ~output_addrs:[]);
  check_verdict "purpose" false
    (foreign_purpose
       (context ~signatories:[ Bytes.to_string cust ] ~validity_lower:0
          ~output_addrs:[]));
  (* The enrolled custodian binding is live: an artifact bound to the other
     custodian accepts the other-signed context. *)
  let typed_other =
    f05_artifacts "typed FC05 cancel other"
      (F05.compile_cancel_source ~filename:cancel_path ~source ~custodian:other)
  in
  let other_ctx =
    context ~signatories:[ Bytes.to_string other ] ~validity_lower:0
      ~output_addrs:[]
  in
  assert_bool "cancel parameter is live"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data typed_other other_ctx))

let test_refund_public_parameter_abi _ =
  let source = read_file refund_path in
  let public =
    assert_public_routes "FC06 refund" refund_path 277
      "0a392d46bb8276c9d0ffe7f7bae25f903a4aed9bb4ebc53587bce8089eb11d5f"
  in
  let seller = key "seller" and other = key "other" in
  let typed =
    f06_artifacts "typed FC06 refund"
      (F06.compile_refund_source ~filename:refund_path ~source ~seller
         ~deadline:(Z.of_int 1000))
  in
  List.iter
    (fun (label, ctx) ->
      assert_same_verdict ("refund/" ^ label)
        (public_eval public
           [ U.ByteString seller; U.Integer (Z.of_int 1000) ] ctx)
        (Eval_reference.evaluate_validator_with_data typed ctx))
    [ ("accept", context ~signatories:[ Bytes.to_string seller ]
         ~validity_lower:1000 ~output_addrs:[]);
      ("early", context ~signatories:[ Bytes.to_string seller ]
         ~validity_lower:999 ~output_addrs:[]);
      ("wrong signer", context ~signatories:[ Bytes.to_string other ]
         ~validity_lower:1000 ~output_addrs:[]);
      ("purpose", foreign_purpose
         (context ~signatories:[ Bytes.to_string seller ] ~validity_lower:1000
            ~output_addrs:[])) ];
  let second =
    context ~signatories:[ Bytes.to_string other ] ~validity_lower:2000
      ~output_addrs:[]
  in
  assert_bool "refund parameters are live in declared order"
    (Eval_reference.is_unit_success
       (public_eval public
          [ U.ByteString other; U.Integer (Z.of_int 2000) ] second));
  assert_bool "refund seller is live"
    (Eval_reference.is_failure
       (public_eval public
          [ U.ByteString seller; U.Integer (Z.of_int 2000) ] second));
  assert_bool "refund deadline is live"
    (Eval_reference.is_failure
       (public_eval public
          [ U.ByteString other; U.Integer (Z.of_int 2001) ] second))

let replace_literal before after text =
  Str.global_replace (Str.regexp_string before) after text

let test_renames_cannot_select_lowering _ =
  (* Lane 96: renames keep lowering name-blind — but only the non-catalog
     Refund stem still lowers under both spellings. The factory-owned
     Claim/Cancel originals refuse the bare public route (ABAS-E2401); their
     renamed twins (non-catalog names, same body) still compile through the
     structural plans and keep the BASE verdicts, which the renamed side pins
     explicitly. *)
  let accept_rename label path old_contract new_contract old_validator
      new_validator parameters ctx =
    let original = read_file path in
    let renamed =
      original
      |> replace_literal old_contract new_contract
      |> replace_literal old_validator new_validator
    in
    (match Surface.parse_and_compile original with
     | out when Option.is_some out.Compile.artifacts ->
         assert_failure (label ^ " original must refuse with ABAS-E2401")
     | out -> (
         match out.Compile.diagnostics with
         | diag :: _ ->
             let text = Diagnostic.to_string diag in
             assert_bool
               (label ^ " original names ABAS-E2401: " ^ text)
               (contains_substr text "[ABAS-E2401]")
         | [] -> assert_failure (label ^ " original carried no diagnostic")));
    let renamed_artifacts =
      artifacts_of (label ^ " renamed") (Surface.parse_and_compile renamed)
    in
    let got =
      Eval_reference.string_of_outcome
        (public_eval renamed_artifacts parameters ctx)
    in
    assert_equal ~msg:(label ^ " renamed behavior") ~printer:(fun x -> x)
      "Success(unit)" got
  in
  accept_rename "claim" claim_path "FamilyVaultClaim" "RenamedContract"
    "VALIDATOR Claim SPENDING" "VALIDATOR RenamedValidator SPENDING"
    [ U.ByteString (key "ben"); U.Integer (Z.of_int 1000);
      U.Integer (Z.of_int 40) ]
    (context ~signatories:[ Bytes.to_string (key "ben") ]
       ~validity_lower:1000
       ~output_addrs:[ (Bytes.to_string (key "ben"), 40) ]);
  accept_rename "cancel" cancel_path "FamilyVaultCancel" "OtherContract"
    "VALIDATOR Cancel SPENDING" "VALIDATOR OtherValidator SPENDING"
    [ U.ByteString (key "cust") ]
    (context ~signatories:[ Bytes.to_string (key "cust") ]
       ~validity_lower:0 ~output_addrs:[]);
  (* The non-catalog Refund stem lowers identically under both spellings. *)
  let original = read_file refund_path in
  let renamed =
    original
    |> replace_literal "FamilyHashlockRefund" "ThirdContract"
    |> replace_literal "VALIDATOR Refund SPENDING"
         "VALIDATOR ThirdValidator SPENDING"
  in
  let original_artifacts =
    artifacts_of "refund original" (Surface.parse_and_compile original)
  in
  let renamed_artifacts =
    artifacts_of "refund renamed" (Surface.parse_and_compile renamed)
  in
  assert_equal ~msg:"refund rename UPLC identity" original_artifacts.uplc_text
    renamed_artifacts.uplc_text;
  assert_same_verdict "refund rename behavior"
    (public_eval original_artifacts
       [ U.ByteString (key "seller"); U.Integer (Z.of_int 1000) ]
       (context ~signatories:[ Bytes.to_string (key "seller") ]
          ~validity_lower:1000 ~output_addrs:[]))
    (public_eval renamed_artifacts
       [ U.ByteString (key "seller"); U.Integer (Z.of_int 1000) ]
       (context ~signatories:[ Bytes.to_string (key "seller") ]
          ~validity_lower:1000 ~output_addrs:[]))

let test_parse_check_and_malformed_diagnostic _ =
  (* Lane 96: the factory-owned Claim/Cancel stems refuse the bare public
     check (ABAS-E2401); the Refund stem and parsing keep working. *)
  List.iter
    (fun (label, path, bytes, digest, check_status) ->
      ignore (assert_exact_source label path bytes digest);
      let parsed = Cli.run [ "parse"; path ] in
      let checked = Cli.run [ "check"; path ] in
      assert_equal ~msg:(label ^ " public parse") 0 parsed.status;
      assert_equal ~msg:(label ^ " public check") check_status checked.status)
    [ ("FC05 claim", claim_path, 505,
       "855eabf59660856b93f87304bf4c462638e12a0805042eca0d13dd24a1dc36d3", 1);
      ("FC05 cancel", cancel_path, 190,
       "f6e693bee70da7281a7c033d426112e0a27e584adf1d5909c80218551073cd34", 1);
      ("FC06 refund", refund_path, 277,
       "0a392d46bb8276c9d0ffe7f7bae25f903a4aed9bb4ebc53587bce8089eb11d5f", 0) ];
  let filename = "malformed-a4n.abas" in
  let malformed =
    {|CONTRACT Malformed
TARGET Cardano.PlutusV3
VALIDATOR Broken SPENDING
PARAMETER Holder AS PaymentKeyHash
REQUIRE @
ACCEPT
END VALIDATOR
END CONTRACT
|}
  in
  let error =
    match Adabasic_canonical_cli.check_source ~filename malformed with
    | Ok _ -> assert_failure "malformed source passed check"
    | Error error -> error
  in
  assert_equal ~msg:"malformed filename" filename error.span.start.filename;
  assert_equal ~msg:"malformed line" 5 error.span.start.line;
  assert_bool "malformed code is AdaBasic-owned"
    (String.starts_with ~prefix:"ABAS-E" error.code);
  let outcome =
    Adabasic_canonical_cli.compile_source ~filename malformed
  in
  assert_equal ~msg:"malformed has no artifact" None outcome.artifacts;
  match outcome.diagnostics with
  | [] -> assert_failure "malformed compile produced no diagnostic"
  | diagnostic :: _ ->
      (* MENV: precise code wins on every route; the generic ABAS-CHECK
         envelope is retired. *)
      assert_equal ~msg:"public compatibility envelope"
        "ABAS-E-UNSUPPORTED-CHAR" diagnostic.code;
      assert_equal ~msg:"parser origin" Diagnostic.Parser diagnostic.origin;
      (match diagnostic.primary with
       | None -> assert_failure "malformed diagnostic has no primary location"
       | Some primary ->
           assert_equal filename primary.filename;
           assert_equal 5 primary.line_start)

let suite =
  "a4n-family-evidence-route"
  >::: [ "claim public parameter ABI" >:: test_claim_public_parameter_abi;
         "cancel public parameter ABI" >:: test_cancel_public_parameter_abi;
         "refund public parameter ABI" >:: test_refund_public_parameter_abi;
         "renames cannot select lowering" >:: test_renames_cannot_select_lowering;
         "parse check and malformed diagnostic"
         >:: test_parse_check_and_malformed_diagnostic ]

let () = run_test_tt_main suite
