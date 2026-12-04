(* EP-ADABASIC M1: the purpose is a checked property.

   - R1 (no purpose line): pure programs check and compile; the script
     ignores its argument (accepts under all six purposes and a
     malformed script info). Every context read is a located error.
   - R2 (ANY CONTEXT): transaction and redeemer reads are refused at
     check (LD-A2, lane 89: ABAS-E2401 at the construct's span — only
     validity reads lower); purpose-specific reads and narrowing are
     located errors. (Lowering lands in M2; compile surfaces the same
     check-time E2401.)
   - Named purposes: the read table is enforced at check. The two
     recorded defects flip: a wrong narrowing in an IF arm is refused,
     and REWARD_WITHDRAWN_PRESENT() in a SPENDING validator is refused.
   - The migrated examples/adabasic/always_accept.abas (R1) compiles
     and accepts under all six purposes and a malformed script info.
   - format and explain print the new forms. *)

open OUnit2

module Parser = Cabol_adabasic.Syntax_parser
module Ast = Cabol_adabasic.Syntax_ast
module Check = Cabol_adabasic.Basic_check
module Core = Cabol_adabasic.Basic_core
module Format = Cabol_adabasic.Syntax_format
module Explain = Cabol_adabasic.Basic_core_explain
module Syntax = Cabol_adabasic.Syntax
module Compile = Cabol_backend.Compile
module Ctx = Ep_purpose_context

let signer_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "ep m1 test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let always_accept_path =
  Filename.concat project_root "examples/adabasic/always_accept.abas"

let read_file path = In_channel.with_open_text path In_channel.input_all

let parse_ok ~filename source =
  match Parser.parse ~filename source with
  | Ok program -> program
  | Error error ->
      assert_failure
        (Printf.sprintf "parse unexpectedly failed: %s"
           (Parser.error_to_string error))

let check_ok ~filename source =
  match Check.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "check unexpectedly failed: %s"
           (Syntax.error_to_string error))

let check_error ~filename source =
  match Check.check_source ~filename source with
  | Ok _ -> assert_failure "check unexpectedly succeeded"
  | Error error -> error

let expect_check_error ~label ~code ~line source =
  let error = check_error ~filename:"m1.abas" source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code error.code;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
    error.span.start.line

(* ------------------------------------------------------------------ *)
(* R1 parses and checks                                                 *)

let r1_accept =
  "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_r1_parses _ =
  let program = parse_ok ~filename:"m1.abas" r1_accept in
  assert_equal 1 (List.length program.validators);
  let validator = List.hd program.validators in
  assert_equal None validator.Ast.purpose;
  assert_equal None validator.Ast.context

let r1_logic =
  String.concat "\n"
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "FUNCTION Positive(X AS Integer) AS Boolean";
      "  RETURN X > 0";
      "END FUNCTION";
      "VALIDATOR Main";
      "LET A = 3";
      "COMPUTE B AS Integer = A * 2";
      "REQUIRE Positive(B)";
      "IF 1 < 2 THEN";
      "  ACCEPT";
      "ELSE";
      "  REJECT \"no\"";
      "END IF";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let test_r1_pure_checks _ =
  ignore (check_ok ~filename:"m1.abas" r1_accept);
  ignore (check_ok ~filename:"m1.abas" r1_logic)

(* ------------------------------------------------------------------ *)
(* R1 refuses every kind of read                                        *)

let r1_with_context body =
  String.concat "\n"
    ([
       "CONTRACT T";
       "TARGET PlutusV3";
       "VALIDATOR Main";
       "CONTEXT Ctx AS SCRIPTCONTEXT";
     ]
    @ body
    @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let test_r1_refuses_transaction_read _ =
  expect_check_error ~label:"R1 tx read" ~code:"ABAS-E2310" ~line:5
    (r1_with_context
       [
         "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ signer_hex
         ^ "\"))";
         "ACCEPT";
       ])

let test_r1_refuses_redeemer_read _ =
  expect_check_error ~label:"R1 redeemer read" ~code:"ABAS-E2310" ~line:5
    (r1_with_context
       [ "REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"hi\")"; "ACCEPT" ])

let test_r1_refuses_context_field _ =
  expect_check_error ~label:"R1 context field" ~code:"ABAS-E2310" ~line:5
    (r1_with_context [ "REQUIRE Ctx.ValidityEnd <= 100"; "ACCEPT" ])

let test_r1_refuses_narrowing _ =
  expect_check_error ~label:"R1 narrowing" ~code:"ABAS-E2310" ~line:5
    (r1_with_context
       [ "WITH Ctx.SCRIPT AS SPENDING"; "  ACCEPT"; "END WITH" ])

let test_r1_refuses_datum_dim _ =
  expect_check_error ~label:"R1 datum DIM" ~code:"ABAS-E2310" ~line:6
    (String.concat "\n"
       [
         "CONTRACT T";
         "TARGET PlutusV3";
         "USES VestingDatumV1";
         "VALIDATOR Main";
         "CONTEXT Ctx AS SCRIPTCONTEXT";
         "DIM ClaimDatum AS VestingDatum = Ctx.Datum";
         "ACCEPT";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

let test_r1_refuses_function_call_read _ =
  (* A FUNCTION that reads the transaction cannot smuggle the read into
     an R1 validator through a call. *)
  expect_check_error ~label:"R1 call read" ~code:"ABAS-E2310" ~line:8
    (String.concat "\n"
       [
         "CONTRACT T";
         "TARGET PlutusV3";
         "FUNCTION Signed(Who AS PaymentKeyHash) AS Boolean";
         "  RETURN TRANSACTION_SIGNED_BY(Who)";
         "END FUNCTION";
         "VALIDATOR Main";
         "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex
        ^ "\")";
         "REQUIRE Signed(Ben)";
         "ACCEPT";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

(* ------------------------------------------------------------------ *)
(* R1 compiles: the script ignores its argument. Scope (user decision  *)
(* 2026-11-11): no-purpose scripts are exempt from ruling 18's         *)
(* ledger-context checks — R1 compiles to (lam ctx (con unit ())) and  *)
(* accepts any argument.                                               *)

let test_r1_accept_matrix _ =
  let arts = Ctx.compile_ok "R1 ACCEPT" ~filename:"m1.abas" r1_accept in
  Ctx.accept_all_six_plus_malformed arts "R1 ACCEPT"

let test_r1_logic_matrix _ =
  let arts = Ctx.compile_ok "R1 logic" ~filename:"m1.abas" r1_logic in
  Ctx.accept_all_six_plus_malformed arts "R1 logic"

let test_r1_reject_matrix _ =
  let src =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR Main\nREJECT \"no\"\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let arts = Ctx.compile_ok "R1 REJECT" ~filename:"m1.abas" src in
  Ctx.reject_all_six_plus_malformed arts "R1 REJECT"

let test_migrated_always_accept _ =
  assert_bool "migrated sample exists" (Sys.file_exists always_accept_path);
  let source = read_file always_accept_path in
  let program = parse_ok ~filename:"always_accept.abas" source in
  let validator = List.hd program.validators in
  assert_equal None validator.Ast.purpose;
  ignore (check_ok ~filename:"always_accept.abas" source);
  let arts =
    Ctx.compile_ok "always_accept" ~filename:"always_accept.abas" source
  in
  Ctx.accept_all_six_plus_malformed arts "always_accept"

(* ------------------------------------------------------------------ *)
(* R2 parses; tx/redeemer reads check                                   *)

let r2_body =
  String.concat "\n"
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "  ANY CONTEXT Ctx";
      "  REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ signer_hex ^ "\"))";
      "  REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"hi\")";
      "  ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let test_r2_parses _ =
  let program = parse_ok ~filename:"m1.abas" r2_body in
  let validator = List.hd program.validators in
  assert_equal (Some Ast.Any) validator.Ast.purpose;
  (match validator.Ast.context with
  | Some context -> assert_equal "Ctx" context.spelling
  | None -> assert_failure "ANY CONTEXT lost the context name")

let test_r2_tx_reads_refused_at_check _ =
  (* LD-A2 (lane 89): the R2 transaction reads have no lowering, so check
     refuses the first one at its span — compile never runs. *)
  let error = check_error ~filename:"m1.abas" r2_body in
  assert_equal ~msg:"R2 tx read refusal code" "ABAS-E2401" error.code;
  assert_equal ~msg:"R2 tx read refusal line" 5 error.span.start.line;
  assert_bool "refusal names the construct"
    (contains ~needle:"TRANSACTION_SIGNED_BY" error.message);
  assert_bool "refusal names the replacement"
    (contains ~needle:"Ctx.Signers" error.message)

let test_r2_refuses_purpose_read _ =
  expect_check_error ~label:"R2 reward read" ~code:"ABAS-E2311" ~line:5
    (String.concat "\n"
       [
         "CONTRACT T";
         "TARGET PlutusV3";
         "VALIDATOR V";
         "  ANY CONTEXT Ctx";
         "  REQUIRE REWARD_WITHDRAWN_PRESENT()";
         "  ACCEPT";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

let test_r2_refuses_narrowing _ =
  (* Role branching under R2 is out of scope: narrowing is refused. *)
  expect_check_error ~label:"R2 narrowing" ~code:"ABAS-E2311" ~line:5
    (String.concat "\n"
       [
         "CONTRACT T";
         "TARGET PlutusV3";
         "VALIDATOR V";
         "  ANY CONTEXT Ctx";
         "  WITH Ctx.SCRIPT AS SPENDING";
         "    ACCEPT";
         "  END WITH";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

let test_r2_refuses_datum_dim _ =
  expect_check_error ~label:"R2 datum DIM" ~code:"ABAS-E2311" ~line:6
    (String.concat "\n"
       [
         "CONTRACT T";
         "TARGET PlutusV3";
         "USES VestingDatumV1";
         "VALIDATOR V";
         "  ANY CONTEXT Ctx";
         "  DIM ClaimDatum AS VestingDatum = Ctx.Datum";
         "  ACCEPT";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

let test_r2_compile_is_e2401_in_m1 _ =
  (* LD-A2 (lane 89): R2 transaction reads are refused at check, so compile
     surfaces the same check-time E2401 (no artifacts). *)
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename:"m1.abas"
      r2_body
  in
  assert_equal None out.Compile.artifacts;
  let text = Ctx.diagnostics_text out.Compile.diagnostics in
  assert_bool ("R2 compile reports E2401: " ^ text)
    (contains ~needle:"ABAS-E2401" text)

(* ------------------------------------------------------------------ *)
(* Named purposes: the table is enforced                                *)

let named_source purpose lines =
  String.concat "\n"
    ([
       "CONTRACT T";
       "TARGET PlutusV3";
       "VALIDATOR V " ^ purpose;
       "CONTEXT Ctx AS SCRIPTCONTEXT";
     ]
    @ lines
    @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let test_named_tx_reads_allowed_everywhere _ =
  (* Transaction reads are not purpose-specific: a redeemer read checks
     under SPENDING too. A signer leg never enrolls under MINTING
     (DEBT-ABAS-LD-A2-RESIDUAL item 2, closed by lane 99 item 3): check
     refuses with the same located diagnostic compile gives — the chain
     envelope at the validator span — instead of passing. *)
  let error =
    check_error ~filename:"m1.abas"
      (named_source "MINTING"
         [
           "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ signer_hex
           ^ "\"))";
           "ACCEPT";
         ])
  in
  assert_equal ~msg:"MINTING signer: code" ~printer:(fun s -> s) "ABAS-LOWER"
    error.Syntax.code;
  assert_equal ~msg:"MINTING signer: line" ~printer:string_of_int 3
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:"MINTING signer: message" ~printer:(fun s -> s)
    "[ABAS-E2402] checked validator purpose has no supported AdaBasic \
     lowering"
    error.Syntax.message;
  ignore
    (check_ok ~filename:"m1.abas"
       (named_source "SPENDING" [ "REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"hi\")";
         "ACCEPT" ]))

(* Lane 99 r5 N1: a payload-free body of only the purpose's own family
   legs is refused by check with the exact route triple compile reports
   (decided check == compile law). The own-read half of the table is
   therefore pinned on WITH PAYLOAD bodies carrying the same own reads;
   the old payload-free bodies keep exact refusal pins below. The
   neighbouring wrong-read test keeps the E2312 pins. *)
let own_payload_source purpose record fields leg =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "TYPE " ^ record ^ " AS RECORD" ]
    @ fields
    @ [ "END TYPE";
        "VALIDATOR V " ^ purpose;
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH PAYLOAD AS " ^ record;
        "REQUIRE " ^ leg;
        "ACCEPT";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let reward_payload_source =
  own_payload_source "REWARDING" "RewardPayload"
    [ "PayTo AS Credential"; "StakeKey AS PaymentKeyHash"; "Min AS Integer" ]
    "REWARD_WITHDRAWN_PRESENT()"

let vote_payload_source =
  own_payload_source "VOTING" "VotePayload" [ "Who AS Credential" ]
    "VOTER_IS_COMMITTEE()"

let own_refuse_message purpose legs route_code =
  Printf.sprintf
    "[%s] a %s CONTEXT validator decodes its policy payload with \
     WITH PAYLOAD AS <record> and states %s REQUIRE legs before ACCEPT"
    route_code purpose legs

let expect_own_refusal ~label ~purpose ~legs ~route_code source =
  let error = check_error ~filename:"m1.abas" source in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) "ABAS-LOWER"
    error.Syntax.code;
  assert_equal ~msg:(label ^ ": line") ~printer:string_of_int 3
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:(label ^ ": column") ~printer:string_of_int 1
    error.Syntax.span.Syntax.start.Syntax.column;
  let message = own_refuse_message purpose legs route_code in
  assert_equal ~msg:(label ^ ": message") ~printer:(fun s -> s) message
    error.Syntax.message;
  (* Compile runs check first, so the same triple surfaces there. *)
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename:"m1.abas"
      source
  in
  assert_equal None out.Compile.artifacts;
  let expected = Printf.sprintf "m1.abas:3:1: error: [ABAS-LOWER] %s" message in
  assert_equal ~msg:(label ^ ": compile triple") ~printer:(fun s -> s) expected
    (Ctx.diagnostics_text out.Compile.diagnostics)

let test_named_own_reads_check _ =
  (* Own reads check through the payload route with the same legs. *)
  ignore (check_ok ~filename:"m1.abas" reward_payload_source);
  ignore (check_ok ~filename:"m1.abas" vote_payload_source);
  (* The old payload-free bodies keep their exact refusal triple. *)
  expect_own_refusal ~label:"rewarding own reads" ~purpose:"REWARDING"
    ~legs:"REWARD_*" ~route_code:"ABAS-XR-CORE"
    (named_source "REWARDING"
       [ "REQUIRE REWARD_WITHDRAWN_PRESENT()"; "ACCEPT" ]);
  expect_own_refusal ~label:"voting own reads" ~purpose:"VOTING"
    ~legs:"VOTER_*" ~route_code:"ABAS-XA-CORE"
    (named_source "VOTING" [ "REQUIRE VOTER_IS_COMMITTEE()"; "ACCEPT" ])

let test_named_wrong_reads_refused _ =
  (* Defect flip 1: REWARD_WITHDRAWN_PRESENT() checked in SPENDING. *)
  expect_check_error ~label:"reward in spending" ~code:"ABAS-E2312" ~line:5
    (named_source "SPENDING" [ "REQUIRE REWARD_WITHDRAWN_PRESENT()"; "ACCEPT" ]);
  expect_check_error ~label:"voter in spending" ~code:"ABAS-E2312" ~line:5
    (named_source "SPENDING" [ "REQUIRE VOTER_IS_COMMITTEE()"; "ACCEPT" ]);
  expect_check_error ~label:"proposal in minting" ~code:"ABAS-E2312" ~line:5
    (named_source "MINTING"
       [ "REQUIRE PROPOSAL_DEPOSIT_AT_LEAST(10)"; "ACCEPT" ]);
  expect_check_error ~label:"cert in rewarding" ~code:"ABAS-E2312" ~line:5
    (named_source "REWARDING" [ "REQUIRE CERT_AT_INDEX(0)"; "ACCEPT" ])

let test_named_if_arm_narrowing_refused _ =
  (* Defect flip 2: WITH Ctx.SCRIPT AS SPENDING inside an IF arm of a
     MINTING validator passed check (the Spending default). *)
  let error =
    check_error ~filename:"m1.abas"
      (named_source "MINTING"
         [
           "IF 1 < 2 THEN";
           "  WITH Ctx.SCRIPT AS SPENDING";
           "    ACCEPT";
           "  END WITH";
           "ELSE";
           "  REJECT \"no\"";
           "END IF";
         ])
  in
  assert_equal ~msg:"IF-arm narrowing: code" ~printer:(fun s -> s)
    "ABAS-E-NARROW" error.code;
  assert_equal ~msg:"IF-arm narrowing: line" ~printer:string_of_int 6
    error.span.start.line

let test_named_matching_narrowing_checks _ =
  ignore
    (check_ok ~filename:"m1.abas"
       (named_source "MINTING"
          [ "WITH Ctx.SCRIPT AS MINTING"; "  ACCEPT"; "END WITH" ]))

(* ------------------------------------------------------------------ *)
(* format and explain print the new forms                               *)

let test_format_new_forms _ =
  let r1 = Format.format (parse_ok ~filename:"m1.abas" r1_accept) in
  assert_bool ("format renders the R1 header: " ^ r1)
    (contains ~needle:"VALIDATOR Main\n" r1);
  assert_bool ("format renders no purpose for R1: " ^ r1)
    (not (contains ~needle:"SPENDING" r1));
  let r2 = Format.format (parse_ok ~filename:"m1.abas" r2_body) in
  assert_bool ("format renders the R2 line: " ^ r2)
    (contains ~needle:"ANY CONTEXT Ctx" r2);
  (* Both re-parse to the same shape. *)
  let reparsed_r1 = parse_ok ~filename:"m1.abas" r1 in
  assert_equal None (List.hd reparsed_r1.validators).Ast.purpose;
  let reparsed_r2 = parse_ok ~filename:"m1.abas" r2 in
  assert_equal (Some Ast.Any)
    (List.hd reparsed_r2.validators).Ast.purpose

let r2_validity_body =
  String.concat "\n"
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "  ANY CONTEXT Ctx";
      "  REQUIRE Ctx.ValidityStart >= 10";
      "  ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let test_explain_new_forms _ =
  let r1 = Explain.render (check_ok ~filename:"m1.abas" r1_accept) in
  assert_bool ("explain names the missing purpose: " ^ r1)
    (contains ~needle:"no purpose" (String.lowercase_ascii r1)
    || contains ~needle:"NONE" r1);
  let r2 = Explain.render (check_ok ~filename:"m1.abas" r2_validity_body) in
  assert_bool ("explain names ANY: " ^ r2) (contains ~needle:"ANY" r2)

(* ------------------------------------------------------------------ *)

let suite =
  "EP-ADABASIC M1 (checked purpose)"
  >::: [
         "R1 parses" >:: test_r1_parses;
         "R1 pure programs check" >:: test_r1_pure_checks;
         "R1 refuses transaction reads" >:: test_r1_refuses_transaction_read;
         "R1 refuses redeemer reads" >:: test_r1_refuses_redeemer_read;
         "R1 refuses context fields" >:: test_r1_refuses_context_field;
         "R1 refuses narrowing" >:: test_r1_refuses_narrowing;
         "R1 refuses datum DIM" >:: test_r1_refuses_datum_dim;
         "R1 refuses function-call reads" >:: test_r1_refuses_function_call_read;
         "R1 ACCEPT matrix" >:: test_r1_accept_matrix;
         "R1 logic matrix" >:: test_r1_logic_matrix;
         "R1 REJECT matrix" >:: test_r1_reject_matrix;
         "migrated always_accept matrix" >:: test_migrated_always_accept;
         "R2 parses" >:: test_r2_parses;
         "R2 tx reads refused at check (LD-A2)"
         >:: test_r2_tx_reads_refused_at_check;
         "R2 refuses purpose reads" >:: test_r2_refuses_purpose_read;
         "R2 refuses narrowing" >:: test_r2_refuses_narrowing;
         "R2 refuses datum DIM" >:: test_r2_refuses_datum_dim;
         "R2 compile is E2401 in M1" >:: test_r2_compile_is_e2401_in_m1;
         "named: tx reads allowed everywhere"
         >:: test_named_tx_reads_allowed_everywhere;
         "named: own reads check" >:: test_named_own_reads_check;
         "named: wrong reads refused" >:: test_named_wrong_reads_refused;
         "named: IF-arm narrowing refused"
         >:: test_named_if_arm_narrowing_refused;
         "named: matching narrowing checks"
         >:: test_named_matching_narrowing_checks;
         "format prints the new forms" >:: test_format_new_forms;
         "explain prints the new forms" >:: test_explain_new_forms;
       ]

let () = run_test_tt_main suite
