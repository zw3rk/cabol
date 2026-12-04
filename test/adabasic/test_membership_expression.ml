open OUnit2

module A = Cabol_adabasic
let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

(* FAM-1 (lane 96): the flip is armed — an older-route source retires
   on the Surface facade with the located ABAS-SURFACE-RETIRED diagnostic
   naming the forward CONTRACT model (vesting_fc01.abas), no artifact. *)
let compile src =
  A.Surface.parse_and_compile src

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. The membership subject here is the
   syntax form, not the key. *)
let member_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let assert_retired label src =
  let out = compile src in
  assert_bool
    (label ^ ": must not produce artifacts")
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  (match out.Cabol_backend.Compile.diagnostics with
  | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.line_start;
      assert_bool
        (label ^ ": names the forward model")
        (List.exists
           (fun (d : Cabol_backend.Diagnostic.t) ->
             contains_substr
               (Cabol_backend.Diagnostic.to_string d)
               "vesting_fc01.abas")
           out.Cabol_backend.Compile.diagnostics)
  | _ -> assert_failure (label ^ ": retirement carried no diagnostic"))

(* Lane 96: the retired construct is not always the file head — a MODE legs
   program retires located at the MODE statement (line 2). Same strength:
   exact code, exact located line, forward model named, no artifacts. *)
let assert_retired_at_line label line src =
  let out = compile src in
  assert_bool
    (label ^ ": must not produce artifacts")
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  (match out.Cabol_backend.Compile.diagnostics with
  | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the retired construct"
        ~printer:string_of_int line loc.Cabol_backend.Diagnostic.line_start;
      assert_bool
        (label ^ ": names the forward model")
        (List.exists
           (fun (d : Cabol_backend.Diagnostic.t) ->
             contains_substr
               (Cabol_backend.Diagnostic.to_string d)
               "vesting_fc01.abas")
           out.Cabol_backend.Compile.diagnostics)
  | _ -> assert_failure (label ^ ": retirement carried no diagnostic"))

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
  assert_retired "REQUIRE HAS_SIGNER" require_src

let test_let_if_has_signer_compiles _ =
  assert_retired "LET + IF NOT HAS_SIGNER" let_if_src

let test_if_not_has_signer_compiles _ =
  assert_retired "IF NOT HAS_SIGNER" if_src

let test_if_not_in_compiles _ =
  assert_retired "IF NOT (x IN ys)" in_src

let test_require_has_signer_call_compiles _ =
  assert_retired "REQUIRE HAS_SIGNER(...)" require_paren_src

let test_in_outputs_is_not_signer_membership _ =
  assert_retired "IN outputs" (
    Printf.sprintf
      "PROGRAM BadIn\n\
       IF NOT (%s IN outputs) THEN REJECT\n\
       ACCEPT\n"
      member_hex)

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

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. The
   structured LET/IF/IN sources below spell uncompilable bodies (public
   check refuses them with compile's E2401 triple), so they typecheck
   without the route-admission step instead of claiming public-check
   acceptance. Refusal pins use [A.Basic_check.check_source] directly. *)
let check_source ~filename source =
  match A.Basic_check.check_source_for_eval ~filename source with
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

(* Lane 96 item 3 (R3-N3 option (a)): the single-validator LET/IF body over
   the HAS_SIGNER call form has no supported lowering — a bare compile of
   this source fails with exactly ABAS-E2401 (the chain outcome) — so check
   refuses with the same code at the same validator-construct span, and the
   Surface facade refuses identically (check == compile). *)
let test_structured_has_signer_let_if _ =
  (match
     A.Basic_check.check_source ~filename:"has-signer-let.abas"
       structured_has_signer
   with
   | Ok _ -> assert_failure "expected ABAS-E2401 refusal of HAS_SIGNER body"
   | Error error ->
       let s = A.Basic_check.error_to_string error in
       assert_bool "check names ABAS-E2401" (contains_substr s "[ABAS-E2401]");
       assert_bool "refusal located at the validator construct"
         (contains_substr s "has-signer-let.abas:3:1"));
  (* The facade echoes the chain envelope: ABAS-LOWER wraps the ABAS-E2401
     hint (the a1a-established `[ABAS-LOWER] [ABAS-E2401]` shape). *)
  let out = compile structured_has_signer in
  assert_bool "compile must not produce artifacts"
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  (match out.Cabol_backend.Compile.diagnostics with
  | ({ Cabol_backend.Diagnostic.code; primary = Some loc; _ } as diag) :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-LOWER" code;
      assert_bool "compile names ABAS-E2401"
        (contains_substr
           (Cabol_backend.Diagnostic.to_string diag)
           "[ABAS-E2401]");
      assert_equal ~msg:"compile refusal at the validator construct"
        ~printer:string_of_int 3 loc.Cabol_backend.Diagnostic.line_start
  | _ -> assert_failure "compile carried no diagnostic")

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
  assert_retired "MODE FIXTURE-RESIDUAL legs"
    (Printf.sprintf
      "PROGRAM ModeStamp\nMODE FIXTURE-RESIDUAL\nREQUIRE HAS_SIGNER %s\nACCEPT\n"
      member_hex);
  assert_retired "comment MODE legs"
    (Printf.sprintf
      "PROGRAM ModeStamp\nREM mode: fixture fixture-residual\n\
       REQUIRE HAS_SIGNER %s\nACCEPT\n"
      member_hex)

let test_adv0821_mode_directive_malformed _ =
  (* Lane 96: retirement is located at the MODE construct (line 2), not the
     PROGRAM head — the MODE statement is the retired legs route. *)
  assert_retired_at_line "malformed MODE legs" 2
    "PROGRAM ModeStamp\nMODE nonsense\nREQUIRE HAS_SIGNER b\nACCEPT\n"

let test_adv0821_keyhash_parity _ =
  let keyhash =
    "00112233445566778899aabbccddeeff00112233445566778899aabb"
  in
  assert_retired "56-hex keyhash legs"
    ("PROGRAM KeyhashGate\nDATUM beneficiary AS KEYHASH\n\
      REQUIRE HAS_SIGNER DATUM.beneficiary\n\
      REQUIRE HAS_SIGNER " ^ keyhash ^ "\nACCEPT\n");
  assert_retired "garbage keyhash legs"
    ("PROGRAM KeyhashGate\nDATUM beneficiary AS KEYHASH\n\
      REQUIRE HAS_SIGNER DATUM.beneficiary\n\
      REQUIRE HAS_SIGNER " ^ String.make 56 'z' ^ "\nACCEPT\n");
  assert_retired "bare label legs"
    "PROGRAM MembershipRequire\n\
     REQUIRE HAS_SIGNER beneficiary\n\
     ACCEPT\n"

let suite =
  "membership_expression"
  >::: [ "REQUIRE HAS_SIGNER retires"
         >:: test_require_has_signer_still_compiles;
         "LET + IF NOT HAS_SIGNER retires" >:: test_let_if_has_signer_compiles;
         "IF NOT HAS_SIGNER retires" >:: test_if_not_has_signer_compiles;
         "IF NOT (x IN ys) retires" >:: test_if_not_in_compiles;
         "REQUIRE HAS_SIGNER(...) retires"
         >:: test_require_has_signer_call_compiles;
         "adv0821 S4: MODE legs retire"
         >:: test_adv0821_mode_directive_selects_stamp;
         "adv0821 S4: malformed MODE legs retire"
         >:: test_adv0821_mode_directive_malformed;
         "adv0821 keyhash legs retire"
         >:: test_adv0821_keyhash_parity;
         "LET/IF legs retire"
         >:: test_let_if_has_signer_compiles;
         "IN legs retire"
         >:: test_if_not_in_compiles;
         "IN outputs retires"
         >:: test_in_outputs_is_not_signer_membership;
         "MAX 9 structured IN-membership checks" >:: test_max9_structured_does_not_die;
         "structured LET/IF IN checks" >:: test_structured_let_if_in;
         "structured LET/IF evaluates"
         >:: test_structured_let_if_evaluates;
         "structured LET/IF ELSE rejects"
         >:: test_structured_let_if_else_reject;
         "structured HAS_SIGNER LET checks" >:: test_structured_has_signer_let_if;
         "structured IN evaluates" >:: test_structured_eval_in;
         "FC01 MAX 8 still compiles" >:: test_fc01_max8_still_compiles ]

let () = run_test_tt_main suite
