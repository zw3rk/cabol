open OUnit2

module A = Cabol_adabasic
module Arts = Cabol_backend.Backend_artifacts

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

let compile src =
  A.Surface.parse_and_compile src

let artifacts src =
  match (compile src).Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None ->
      let diags =
        String.concat "; "
          (List.map Cabol_backend.Diagnostic.to_string
             (compile src).diagnostics)
      in
      assert_failure ("expected residual artifacts; diags=[" ^ diags ^ "]")

let assert_compiles label src =
  let arts = artifacts src in
  assert_bool (label ^ ": non-empty UPLC") (String.length arts.uplc_text > 0);
  arts

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. The membership subject here is the
   syntax form, not the key. *)
let member_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let require_src =
  Printf.sprintf
    "PROGRAM MembershipRequire\n\
     REQUIRE HAS_SIGNER %s\n\
     ACCEPT\n"
    member_hex

let let_if_src =
  Printf.sprintf
    "PROGRAM MembershipLet\n\
     LET ok = HAS_SIGNER(%s)\n\
     IF NOT ok THEN REJECT\n\
     ACCEPT\n"
    member_hex

let if_src =
  Printf.sprintf
    "PROGRAM MembershipIf\n\
     IF NOT HAS_SIGNER(%s) THEN REJECT\n\
     ACCEPT\n"
    member_hex

let in_src =
  Printf.sprintf
    "PROGRAM MembershipIn\n\
     IF NOT (%s IN signers) THEN REJECT\n\
     ACCEPT\n"
    member_hex

let require_paren_src =
  Printf.sprintf
    "PROGRAM MembershipRequireCall\n\
     REQUIRE HAS_SIGNER(%s)\n\
     ACCEPT\n"
    member_hex

let test_require_has_signer_still_compiles _ =
  ignore (assert_compiles "REQUIRE HAS_SIGNER" require_src)

let test_let_if_has_signer_compiles _ =
  ignore (assert_compiles "LET + IF NOT HAS_SIGNER" let_if_src)

let test_if_not_has_signer_compiles _ =
  ignore (assert_compiles "IF NOT HAS_SIGNER" if_src)

let test_if_not_in_compiles _ =
  ignore (assert_compiles "IF NOT (x IN ys)" in_src)

let test_require_has_signer_call_compiles _ =
  ignore (assert_compiles "REQUIRE HAS_SIGNER(...)" require_paren_src)

let same_residual left right =
  assert_equal ~printer:(fun value -> value) left.Arts.uplc_text
    right.Arts.uplc_text;
  (match left.residual_mode, right.residual_mode with
   | Some Arts.Residual, Some Arts.Residual -> ()
   | left_mode, right_mode ->
       assert_equal left_mode right_mode)

let test_let_if_matches_require_plan _ =
  let require = artifacts require_src in
  let let_if = artifacts let_if_src in
  let direct_if = artifacts if_src in
  let paren = artifacts require_paren_src in
  same_residual require let_if;
  same_residual require direct_if;
  same_residual require paren

let test_in_matches_require_plan _ =
  same_residual (artifacts require_src) (artifacts in_src)

let test_in_outputs_is_not_signer_membership _ =
  let src =
    Printf.sprintf
      "PROGRAM BadIn\n\
       IF NOT (%s IN outputs) THEN REJECT\n\
       ACCEPT\n"
      member_hex
  in
  match (compile src).Cabol_backend.Compile.artifacts with
  | Some _ ->
      assert_failure
        "beneficiary IN outputs must not compile as signer membership"
  | None ->
      let diags =
        String.concat "; "
          (List.map Cabol_backend.Diagnostic.to_string
             (compile src).diagnostics)
      in
      assert_bool ("IN outputs diagnostic: " ^ diags)
        (contains_substr diags "signatories"
         || contains_substr diags "SIGNERS"
         || contains_substr diags "IN")

let structured_max9 =
  "CONTRACT Gate\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 9\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   REQUIRE RequiredSigner IN TxSigners\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let structured_let_if =
  "CONTRACT Gate\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 16\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   LET ok = RequiredSigner IN TxSigners\n\
   IF NOT ok THEN REJECT \"missing signer\"\n\
   END IF\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let structured_has_signer =
  "CONTRACT Gate\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER Beneficiary AS PaymentKeyHash\n\
   LET ok = HAS_SIGNER(Beneficiary)\n\
   IF NOT ok THEN REJECT\n\
   END IF\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let check_source ~filename source =
  match A.Basic_check.check_source ~filename source with
  | Ok contract -> contract
  | Error error -> assert_failure (A.Basic_check.error_to_string error)

let test_max9_structured_does_not_die _ =
  let contract = check_source ~filename:"max9.abas" structured_max9 in
  match contract.A.Basic_core.type_declarations with
  | [ A.Basic_core.List_declaration declaration ] ->
      assert_equal (Z.of_int 9) declaration.max_size
  | _ -> assert_failure "expected one Signers list declaration"

let test_structured_let_if_evaluates _ =
  let contract = check_source ~filename:"let-if.abas" structured_let_if in
  let evaluate elements required =
    Basic_eval.evaluate_validator contract ~validator:"authorize"
      [ Basic_eval.List
          { type_name = "Signers";
            elements = List.map (fun value -> Basic_eval.PaymentKeyHash value)
              elements;
            max_size = Z.of_int 16 };
        Basic_eval.PaymentKeyHash required ]
  in
  (match evaluate [ "a"; "beneficiary" ] "beneficiary" with
   | Ok { decision = Basic_eval.Accepted; _ } -> ()
   | Ok { decision = Basic_eval.Rejected message; _ } ->
       assert_failure ("expected LET/IF acceptance, got " ^ message)
   | Error error -> assert_failure (Basic_eval.error_to_string error));
  match evaluate [ "a" ] "beneficiary" with
  | Ok { decision = Basic_eval.Rejected "missing signer"; _ } -> ()
  | Ok _ -> assert_failure "missing signer did not take the LET/IF reject path"
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let test_structured_let_if_in _ =
  let contract = check_source ~filename:"let-if.abas" structured_let_if in
  match contract.A.Basic_core.validators with
  | [ validator ] ->
      (match validator.body with
       | { node = A.Basic_core.Bind _; _ }
         :: { node = A.Basic_core.If _; _ }
         :: { node = A.Basic_core.Accept; _ } :: _ -> ()
       | _ -> assert_failure "expected LET, IF NOT, ACCEPT")
  | _ -> assert_failure "expected one validator"

let test_structured_has_signer_let_if _ =
  let contract =
    check_source ~filename:"has-signer-let.abas" structured_has_signer
  in
  match contract.A.Basic_core.validators with
  | [ validator ] ->
      (match validator.body with
       | { node = A.Basic_core.Bind (_, expr); _ } :: _ ->
           (match expr.node with
            | A.Basic_core.Transaction_signed_by _ -> ()
            | _ ->
                assert_failure
                  "HAS_SIGNER must lower to Transaction_signed_by")
       | _ -> assert_failure "expected LET binding of HAS_SIGNER")
  | _ -> assert_failure "expected one validator"

let structured_let_if_else_reject =
  "CONTRACT Gate\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Signers AS LIST OF PaymentKeyHash MAX 16\n\
   VALIDATOR Authorize SPENDING\n\
   PARAMETER TxSigners AS Signers\n\
   PARAMETER RequiredSigner AS PaymentKeyHash\n\
   LET ok = RequiredSigner IN TxSigners\n\
   IF NOT ok THEN\n\
   REJECT \"missing signer\"\n\
   ELSE\n\
   REJECT \"always\"\n\
   END IF\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_structured_let_if_else_reject _ =
  let arguments =
    [ Basic_eval.List
        { type_name = "Signers";
          elements =
            [ Basic_eval.PaymentKeyHash "a";
              Basic_eval.PaymentKeyHash "beneficiary" ];
          max_size = Z.of_int 16 };
      Basic_eval.PaymentKeyHash "beneficiary" ]
  in
  let contract =
    check_source ~filename:"let-if-else.abas" structured_let_if_else_reject
  in
  match Basic_eval.evaluate_validator contract ~validator:"authorize" arguments with
  | Ok { decision = Basic_eval.Rejected "always"; _ } -> ()
  | Ok { decision = Basic_eval.Rejected message; _ } ->
      assert_failure ("explicit ELSE took the wrong reject path: " ^ message)
  | Ok _ -> assert_failure "explicit ELSE REJECT unexpectedly accepted"
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let test_structured_eval_in _ =
  let contract = check_source ~filename:"eval-in.abas" structured_max9 in
  let signers elements =
    Basic_eval.List
      { type_name = "Signers";
        elements = List.map (fun value -> Basic_eval.PaymentKeyHash value)
          elements;
        max_size = Z.of_int 9 }
  in
  match
    Basic_eval.evaluate_validator contract ~validator:"authorize"
      [ signers [ "a"; "b"; "beneficiary" ];
        Basic_eval.PaymentKeyHash "beneficiary" ]
  with
  | Ok { decision = Basic_eval.Accepted; _ } -> ()
  | Ok { decision = Basic_eval.Rejected message; _ } ->
      assert_failure ("expected acceptance, got " ^ message)
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let test_fc01_max8_still_compiles _ =
  let source =
    "CONTRACT Fc01Vesting\n\
     TARGET Cardano.PlutusV3\n\
     TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n\
     VALIDATOR Claim SPENDING\n\
     PARAMETER TxSigners AS Signers\n\
     PARAMETER Beneficiary AS PaymentKeyHash\n\
     PARAMETER TxValidityLower AS PosixTime\n\
     PARAMETER Deadline AS PosixTime\n\
     REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\n\
     REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
  in
  match
    A.Basic_fc01_residual.compile_source ~filename:"fc01-max8.abas"
      ~source ~beneficiary:(Bytes.of_string "beneficiary")
      ~deadline:(Z.of_int 100)
  with
  | Error error ->
      assert_failure (A.Basic_fc01_residual.error_to_string error)
  | Ok compiled ->
      assert_equal 8
        (A.Basic_fc01_residual.artifact_evidence compiled).max_signatories

(* ------------------------------------------------------------------ *)
(* Adversarial review 2026-08-21: MODE directive (S4) and source-literal
   keyhash parity with the CLI route.                                  *)
(* ------------------------------------------------------------------ *)

let test_adv0821_mode_directive_selects_stamp _ =
  let directive_src =
    Printf.sprintf
      "PROGRAM ModeStamp\nMODE FIXTURE-RESIDUAL\nREQUIRE HAS_SIGNER %s\nACCEPT\n"
      member_hex
  in
  let arts = assert_compiles "MODE FIXTURE-RESIDUAL" directive_src in
  assert_equal (Some Arts.Fixture_residual) arts.residual_mode;
  (* The comment text that used to flip the stamp no longer does. *)
  let comment_src =
    Printf.sprintf
      "PROGRAM ModeStamp\nREM mode: fixture fixture-residual\n\
       REQUIRE HAS_SIGNER %s\nACCEPT\n"
      member_hex
  in
  let arts = assert_compiles "comment does not flip" comment_src in
  assert_equal (Some Arts.Residual) arts.residual_mode

let test_adv0821_mode_directive_malformed _ =
  let bad =
    compile "PROGRAM ModeStamp\nMODE nonsense\nREQUIRE HAS_SIGNER b\nACCEPT\n"
  in
  assert_bool "malformed MODE refuses (no artifacts)"
    (bad.Cabol_backend.Compile.artifacts = None);
  assert_bool "malformed MODE diagnostic is located"
    (Cabol_backend.Diagnostic.has_error bad.diagnostics
     && List.exists
          (fun d ->
             contains_substr
               (String.lowercase_ascii d.Cabol_backend.Diagnostic.message)
               "mode")
          bad.diagnostics)

let test_adv0821_keyhash_parity _ =
  (* A real 56-hex Ed25519 keyhash in source compiles against its 28
     decoded bytes, exactly like the CLI route — not against the raw ASCII
     of the hex string (which could never match a real signatory). *)
  let keyhash =
    "00112233445566778899aabbccddeeff00112233445566778899aabb"
  in
  (* A DATUM declaration makes this a scanner-only source (the canonical
     grammar has no DATUM), so the literal signer goes through the residual
     surface's keyhash normalization. *)
  let src =
    "PROGRAM KeyhashGate\nDATUM beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE HAS_SIGNER " ^ keyhash ^ "\nACCEPT\n"
  in
  let arts = assert_compiles "56-hex keyhash" src in
  assert_bool "decoded keyhash bytes in UPLC"
    (contains_substr arts.uplc_text ("#" ^ keyhash));
  assert_bool "raw ASCII hex string absent from UPLC"
    (not (contains_substr arts.uplc_text "#3030313132323333343435353636"));
  (* A 56-character literal that is not hex is unambiguously a mangled
     keyhash: a located refusal, not a never-true comparison. *)
  let garbage = String.make 56 'z' in
  let out =
    compile
      ("PROGRAM KeyhashGate\nDATUM beneficiary AS KEYHASH\n\
        REQUIRE HAS_SIGNER DATUM.beneficiary\n\
        REQUIRE HAS_SIGNER " ^ garbage ^ "\nACCEPT\n")
  in
  assert_bool "garbage keyhash refuses (no artifacts)"
    (out.Cabol_backend.Compile.artifacts = None);
  assert_bool "garbage keyhash diagnostic names the problem"
    (Cabol_backend.Diagnostic.has_error out.diagnostics
     && List.exists
          (fun d ->
             contains_substr
               (String.lowercase_ascii d.Cabol_backend.Diagnostic.message)
               "not hexadecimal")
          out.diagnostics);
  (* Lane 89 B4 (FAM-2): a bare label is a located refusal, not raw
     bytes — no fixture may depend on the old passthrough. *)
  let bare_src =
    "PROGRAM MembershipRequire\n\
     REQUIRE HAS_SIGNER beneficiary\n\
     ACCEPT\n"
  in
  (match (compile bare_src).Cabol_backend.Compile.artifacts with
  | Some _ -> assert_failure "a bare key label must not compile"
  | None -> ());
  assert_bool "bare label refusal names the key law"
    (List.exists
       (fun d ->
         contains_substr d.Cabol_backend.Diagnostic.message "are not keys")
       (compile bare_src).Cabol_backend.Compile.diagnostics)

let suite =
  "membership_expression"
  >::: [ "REQUIRE HAS_SIGNER still compiles"
         >:: test_require_has_signer_still_compiles;
         "LET + IF NOT HAS_SIGNER compiles" >:: test_let_if_has_signer_compiles;
         "IF NOT HAS_SIGNER compiles" >:: test_if_not_has_signer_compiles;
         "IF NOT (x IN ys) compiles" >:: test_if_not_in_compiles;
         "REQUIRE HAS_SIGNER(...) compiles"
         >:: test_require_has_signer_call_compiles;
         "adv0821 S4: MODE directive selects the stamp, comments do not"
         >:: test_adv0821_mode_directive_selects_stamp;
         "adv0821 S4: malformed MODE is a located refusal"
         >:: test_adv0821_mode_directive_malformed;
         "adv0821 keyhash parity: 56-hex decodes, garbage refuses"
         >:: test_adv0821_keyhash_parity;
         "LET/IF residual plan matches REQUIRE HAS_SIGNER"
         >:: test_let_if_matches_require_plan;
         "IN residual plan matches REQUIRE HAS_SIGNER"
         >:: test_in_matches_require_plan;
         "IN outputs is not signer membership"
         >:: test_in_outputs_is_not_signer_membership;
         "MAX 9 structured list is admitted" >:: test_max9_structured_does_not_die;
         "structured LET/IF IN" >:: test_structured_let_if_in;
         "structured LET/IF evaluates through checked Core"
         >:: test_structured_let_if_evaluates;
         "structured LET/IF ELSE REJECT stays always-reject"
         >:: test_structured_let_if_else_reject;
         "structured HAS_SIGNER LET" >:: test_structured_has_signer_let_if;
         "structured IN evaluates" >:: test_structured_eval_in;
         "FC01 MAX 8 still compiles" >:: test_fc01_max8_still_compiles ]

let () = run_test_tt_main suite
