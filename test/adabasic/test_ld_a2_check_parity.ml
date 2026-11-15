(* LD-A2 (lane 89): check/compile parity.

   - R1 (no purpose): only SHA2_256_EQ lacks lowering; it is refused at
     check, at its span. Everything else that checks still compiles.
   - R2 (ANY CONTEXT): transaction reads, the redeemer read, SHA2, bare
     context-field reads and MATCH have no lowering; check refuses each
     at the construct's span (ABAS-E2401), including through FUNCTION
     callees (which inline at lowering). Validity reads, IN-membership,
     control flow and user FUNCTIONs still check and compile.
   - SPENDING without CONTEXT: only ACCEPT and a single signer/validity
     REQUIRE before ACCEPT lower; anything else is refused at check at
     the first statement's span. Parameterized SPENDING bodies stay
     exempt (factory command hint and MA-arithmetic plan territory)
     except the single-REQUIRE out-of-range validity literal (ABAS-E2403)
     and the single non-literal SHA2 REQUIRE (ABAS-E2401), which reach
     the structural route's located sites with or without parameters.
   - Non-SPENDING named purposes without CONTEXT: only the core
     enrolled legs (GEN-5 mint-only, GEN-7 empty ACCEPT on the four
     purposes, GEN-11 inlinings) lower; anything else is refused at
     check at the validator span (ABAS-E2402), with or without
     parameters.
   - Parameterized ANY validators never lower (the general route
     declines parameters, the context route only supports SPENDING):
     listed reads and MATCH/WITH are refused at the construct's span
     (ABAS-E2401) and anything else at the validator span; ANY without
     CONTEXT is refused at the validator span with or without
     parameters.
   - CONTEXT validators keep their route: bare reads and bare MATCH fail
     at compile, but ABAS-CTX-CORE now carries the construct's position
     instead of 1:1. Lane 96 r2 carves flat paid REQUIRE legs out: they
     check and compile (decision 1); flat signer bodies keep the refusal. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Check = Cabol_adabasic.Basic_check
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Syntax = Cabol_adabasic.Syntax

let key_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0
let digest_hex = "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"

let source heads body =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3" ] @ heads @ body
    @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let r1_source = source [ "VALIDATOR Main" ]
let r2_source = source [ "VALIDATOR V"; "  ANY CONTEXT Ctx" ]
let spn_source = source [ "VALIDATOR V SPENDING" ]

let spc_source =
  source [ "VALIDATOR V SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT" ]

let check_error ~filename src =
  match Check.check_source ~filename src with
  | Ok _ -> assert_failure (filename ^ ": check unexpectedly succeeded")
  | Error error -> error

let check_ok ~filename src =
  match Check.check_source ~filename src with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (filename ^ ": check failed: " ^ Syntax.error_to_string error)

let compile_ok ~filename src =
  let out = Canonical.compile_source ~filename src in
  assert_bool
    (filename ^ ": expected artifacts")
    (Option.is_some out.Compile.artifacts);
  out

let compile_none ~filename src =
  let out = Canonical.compile_source ~filename src in
  assert_bool
    (filename ^ ": expected no artifacts")
    (Option.is_none out.Compile.artifacts);
  String.concat "; " (List.map Diagnostic.to_string out.Compile.diagnostics)

let expect_refusal ~label ~code ~line ~needle src =
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": code") code error.Syntax.code;
  assert_equal ~msg:(label ^ ": line") line error.Syntax.span.start.line;
  assert_bool
    (label ^ ": message names " ^ needle)
    (contains ~needle error.Syntax.message);
  (* The same refusal surfaces through compile (check runs first). *)
  let text = compile_none ~filename:"ld-a2.abas" src in
  assert_bool
    (label ^ ": compile surfaces " ^ code)
    (contains ~needle:code text)

(* B3: the out-of-range literal law points at the literal token itself;
   pin the column as well as the line. *)
let expect_refusal_at ~label ~code ~line ~column ~needle src =
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": code") code error.Syntax.code;
  assert_equal ~msg:(label ^ ": line") line error.Syntax.span.start.line;
  assert_equal ~msg:(label ^ ": column") column
    error.Syntax.span.start.column;
  assert_bool
    (label ^ ": message names " ^ needle)
    (contains ~needle error.Syntax.message);
  let text = compile_none ~filename:"ld-a2.abas" src in
  assert_bool
    (label ^ ": compile surfaces " ^ code)
    (contains ~needle:code text)

(* ------------------------------------------------------------------ *)
(* R1: only SHA2 lacks lowering                                        *)

let test_r1_sha2_refused _ =
  expect_refusal ~label:"R1 sha2" ~code:"ABAS-E2401" ~line:4
    ~needle:"SHA2_256_EQ"
    (r1_source
       [ Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "ACCEPT" ])

let test_r1_parity_ok _ =
  let src = r1_source [ "REQUIRE 1 = 2"; "ACCEPT" ] in
  ignore (check_ok ~filename:"ld-a2.abas" src);
  ignore (compile_ok ~filename:"ld-a2.abas" src)

(* ------------------------------------------------------------------ *)
(* R2: transaction reads, redeemer, sha2, bare fields, MATCH           *)

let test_r2_signed_by_refused _ =
  expect_refusal ~label:"R2 signed_by" ~code:"ABAS-E2401" ~line:5
    ~needle:"TRANSACTION_SIGNED_BY"
    (r2_source
       [ Printf.sprintf "  REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
           key_hex;
         "  ACCEPT" ])

let test_r2_validity_after_refused _ =
  expect_refusal ~label:"R2 validity_after" ~code:"ABAS-E2401" ~line:5
    ~needle:"TRANSACTION_VALIDITY_STARTS_AFTER"
    (r2_source [ "  REQUIRE TRANSACTION_VALIDITY_STARTS_AFTER(1000)"; "  ACCEPT" ])

let test_r2_validity_at_or_after_refused _ =
  expect_refusal ~label:"R2 validity_at_or_after" ~code:"ABAS-E2401" ~line:5
    ~needle:"TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER"
    (r2_source
       [ "  REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)"; "  ACCEPT" ])

let test_r2_redeemer_refused _ =
  expect_refusal ~label:"R2 redeemer" ~code:"ABAS-E2401" ~line:5
    ~needle:"TRANSACTION_REDEEMER_MESSAGE"
    (r2_source [ "  REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"hi\")"; "  ACCEPT" ])

let test_r2_sha2_refused _ =
  expect_refusal ~label:"R2 sha2" ~code:"ABAS-E2401" ~line:5 ~needle:"SHA2_256_EQ"
    (r2_source
       [ Printf.sprintf "  REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "  ACCEPT" ])

let test_r2_ctx_field_refused _ =
  expect_refusal ~label:"R2 ctx field" ~code:"ABAS-E2401" ~line:5
    ~needle:"Ctx.Script"
    (r2_source [ "  REQUIRE Ctx.Script = Ctx.Script"; "  ACCEPT" ])

let test_r2_match_refused _ =
  expect_refusal ~label:"R2 match" ~code:"ABAS-E2401" ~line:6 ~needle:"MATCH"
    (source
       [ "TYPE Claim AS CONSTR 0 ()"; "VALIDATOR V"; "  ANY CONTEXT Ctx" ]
       [
         "  MATCH Ctx.REDEEMER";
         "  WHEN AS Claim";
         "  ACCEPT";
         "  WHEN OTHER";
         "  REJECT \"no\"";
         "  END MATCH";
       ])

let test_r2_callee_refused _ =
  expect_refusal ~label:"R2 callee" ~code:"ABAS-E2401" ~line:4
    ~needle:"through FUNCTION Signed"
    (source
       [
         "FUNCTION Signed(Who AS PaymentKeyHash) AS Boolean";
         "  RETURN TRANSACTION_SIGNED_BY(Who)";
         "END FUNCTION";
         "VALIDATOR V";
         "  ANY CONTEXT Ctx";
       ]
       [
         Printf.sprintf "  REQUIRE Signed(PaymentKeyHash(\"%s\"))" key_hex;
         "  ACCEPT";
       ])

let test_r2_still_checks_and_compiles _ =
  let srcs =
    [
      ("validity compare", [ "  REQUIRE Ctx.ValidityStart >= 10"; "  ACCEPT" ]);
      ( "signer IN list",
        [
          Printf.sprintf "  REQUIRE PaymentKeyHash(\"%s\") IN Ctx.Signers"
            key_hex;
          "  ACCEPT";
        ] );
      ( "control flow",
        [
          "  IF 1 < 2 THEN";
          "  ACCEPT";
          "  ELSE";
          "  REJECT \"no\"";
          "  END IF";
        ] );
      ("lone accept", [ "  ACCEPT" ]);
    ]
  in
  List.iter
    (fun (label, body) ->
      let src = r2_source body in
      ignore (check_ok ~filename:"ld-a2.abas" src);
      ignore (compile_ok ~filename:"ld-a2.abas" src);
      ignore label)
    srcs

(* ------------------------------------------------------------------ *)
(* SPENDING with CONTEXT: plain bodies the context-free route cannot
   lower (DIM/assign, arithmetic REQUIREs, IF control flow) check and
   compile through the general route. Parity holds in both directions:
   what the general route owns, check admits. *)

let spending_ctx_source = source [ "VALIDATOR V"; "  SPENDING CONTEXT Ctx" ]

let test_spc_plain_bodies_check_and_compile _ =
  let srcs =
    [
      ( "dim assign require",
        [ "  DIM X AS INTEGER"; "  X = 1"; "  REQUIRE X = 1"; "  ACCEPT" ] );
      ( "control flow",
        [
          "  IF 1 < 2 THEN";
          "  ACCEPT";
          "  ELSE";
          "  REJECT \"no\"";
          "  END IF";
        ] );
    ]
  in
  List.iter
    (fun (label, body) ->
      let src = spending_ctx_source body in
      ignore (check_ok ~filename:"ld-a2-spc.abas" src);
      ignore (compile_ok ~filename:"ld-a2-spc.abas" src);
      ignore label)
    srcs

(* ------------------------------------------------------------------ *)
(* SPENDING without CONTEXT: the structural allowlist                 *)

let test_spn_enrolled_still_compiles _ =
  let srcs =
    [
      ("lone accept", [ "ACCEPT" ]);
      ( "signer leg",
        [
          Printf.sprintf "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
            key_hex;
          "ACCEPT";
        ] );
    ]
  in
  List.iter
    (fun (label, body) ->
      let src = spn_source body in
      ignore (check_ok ~filename:"ld-a2.abas" src);
      ignore (compile_ok ~filename:"ld-a2.abas" src);
      ignore label)
    srcs

let test_spn_unowned_refused _ =
  let bodies =
    [
      ( "strict validity",
        [
          "REQUIRE TRANSACTION_VALIDITY_STARTS_AFTER(1000)";
          "ACCEPT";
        ] );
      ( "if",
        [
          "IF 1 < 2 THEN";
          "REQUIRE TRUE";
          "ELSE";
          "REQUIRE TRUE";
          "END IF";
          "ACCEPT";
        ] );
      ("lone reject", [ "REJECT \"no\"" ]);
      ("binding", [ "LET A = 3"; "REQUIRE A = 3"; "ACCEPT" ]);
      ( "call",
        [
          "FUNCTION Positive(X AS Integer) AS Boolean";
          "  RETURN X > 0";
          "END FUNCTION";
          "REQUIRE Positive(3)";
          "ACCEPT";
        ] );
    ]
  in
  List.iter
    (fun (label, body) ->
      (* FUNCTION prefaces sit above the VALIDATOR line; the body starts
         at line 4 for the rest. *)
      let src =
        match label with
        | "call" ->
            String.concat "\n"
              ([
                 "CONTRACT T";
                 "TARGET PlutusV3";
                 "FUNCTION Positive(X AS Integer) AS Boolean";
                 "  RETURN X > 0";
                 "END FUNCTION";
                 "VALIDATOR V SPENDING";
                 "REQUIRE Positive(3)";
                 "ACCEPT";
                 "END VALIDATOR";
                 "END CONTRACT";
                 "";
               ])
        | _ -> spn_source body
      in
      let error = check_error ~filename:"ld-a2.abas" src in
      assert_equal ~msg:(label ^ ": code") "ABAS-E2401" error.Syntax.code;
      (match label with
      | "call" ->
          assert_equal ~msg:"call refusal line" 7 error.Syntax.span.start.line
      | _ ->
          assert_equal ~msg:(label ^ ": refusal line") 4
            error.Syntax.span.start.line);
      assert_bool
        (label ^ ": message names the route shape")
        (contains ~needle:"without CONTEXT" error.Syntax.message))
    bodies

let test_spn_parameterized_exempt _ =
  (* A factory-shape validator still checks: the contract command hint and
     the MA-arithmetic plan own parameterized bodies, not this post-pass. *)
  let src =
    String.concat "\n"
      [
        "CONTRACT T";
        "TARGET PlutusV3";
        "VALIDATOR V SPENDING";
        "PARAMETER K AS PaymentKeyHash";
        "REQUIRE TRANSACTION_SIGNED_BY(K)";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "";
      ]
  in
  ignore (check_ok ~filename:"ld-a2.abas" src)

(* ------------------------------------------------------------------ *)
(* B3: non-SPENDING named purposes without CONTEXT (ABAS-E2402)        *)

let mint_source = source [ "VALIDATOR V MINTING" ]

let huge_literal = "1267650600228229401496703205376"

let test_nonspn_mint_accept_refused _ =
  expect_refusal ~label:"B3 mint accept" ~code:"ABAS-E2402" ~line:3
    ~needle:"purpose" (mint_source [ "ACCEPT" ])

let test_nonspn_mint_sha2_refused _ =
  expect_refusal ~label:"B3 mint sha2" ~code:"ABAS-E2402" ~line:3
    ~needle:"purpose"
    (mint_source
       [ Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "ACCEPT" ])

let test_nonspn_param_mint_sha2_refused _ =
  expect_refusal ~label:"B3 param mint sha2" ~code:"ABAS-E2402" ~line:3
    ~needle:"purpose"
    (source
       [ "VALIDATOR V MINTING"; "PARAMETER K AS PaymentKeyHash" ]
       [ Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "ACCEPT" ])

let test_nonspn_param_mint_arith_refused _ =
  expect_refusal ~label:"B3 param mint arith" ~code:"ABAS-E2402" ~line:3
    ~needle:"purpose"
    (source
       [ "VALIDATOR V MINTING"; "PARAMETER A AS INT"; "PARAMETER B AS INT" ]
       [ "COMPUTE Q AS INT = A + B"; "REQUIRE Q = A"; "ACCEPT" ])

let test_nonspn_still_compiles _ =
  let srcs =
    [
      ("rewarding accept", source [ "VALIDATOR V REWARDING" ] [ "ACCEPT" ]);
      ( "mint mints-exactly-one",
        mint_source [ "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT" ] );
      ( "param mint mints-exactly-one",
        source
          [ "VALIDATOR V MINTING"; "PARAMETER K AS PaymentKeyHash" ]
          [ "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "ACCEPT" ] );
    ]
  in
  List.iter
    (fun (label, src) ->
      ignore (check_ok ~filename:"ld-a2.abas" src);
      ignore (compile_ok ~filename:"ld-a2.abas" src);
      ignore label)
    srcs

(* ------------------------------------------------------------------ *)
(* B3: out-of-range validity literal (ABAS-E2403, literal span)         *)

let test_spn_validity_oor_refused _ =
  expect_refusal_at ~label:"B3 validity oor" ~code:"ABAS-E2403" ~line:4
    ~column:49 ~needle:"finite backend range"
    (spn_source
       [
         Printf.sprintf "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(%s)"
           huge_literal;
         "ACCEPT";
       ])

let test_spn_param_validity_oor_refused _ =
  expect_refusal_at ~label:"B3 param validity oor" ~code:"ABAS-E2403" ~line:5
    ~column:49 ~needle:"finite backend range"
    (source
       [ "VALIDATOR V SPENDING"; "PARAMETER K AS PaymentKeyHash" ]
       [
         Printf.sprintf "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(%s)"
           huge_literal;
         "ACCEPT";
       ])

let test_spn_validity_in_range_compiles _ =
  let srcs =
    [
      ( "plain",
        spn_source
          [
            "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
            "ACCEPT";
          ] );
      ( "param",
        source
          [ "VALIDATOR V SPENDING"; "PARAMETER K AS PaymentKeyHash" ]
          [
            "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
            "ACCEPT";
          ] );
    ]
  in
  List.iter
    (fun (label, src) ->
      ignore (check_ok ~filename:"ld-a2.abas" src);
      ignore (compile_ok ~filename:"ld-a2.abas" src);
      ignore label)
    srcs

(* ------------------------------------------------------------------ *)
(* B3: parameterized SHA2 (ABAS-E2401)                                  *)

let test_r1_param_sha2_refused _ =
  expect_refusal ~label:"B3 param R1 sha2" ~code:"ABAS-E2401" ~line:5
    ~needle:"SHA2_256_EQ"
    (source
       [ "VALIDATOR V"; "PARAMETER K AS PaymentKeyHash" ]
       [ Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "ACCEPT" ])

let test_spn_param_sha2_name_refused _ =
  expect_refusal ~label:"B3 param SPN sha2 name" ~code:"ABAS-E2401" ~line:5
    ~needle:"no supported AdaBasic lowering"
    (source
       [ "VALIDATOR V SPENDING"; "PARAMETER H AS ByteString" ]
       [ Printf.sprintf "REQUIRE SHA2_256_EQ(H, \"%s\")" digest_hex; "ACCEPT" ])

let test_spn_param_sha2_enrolled_compiles _ =
  (* Literal-operand SHA2 enrolls as GEN-6 with or without parameters. *)
  let src =
    source
      [ "VALIDATOR V SPENDING"; "PARAMETER K AS PaymentKeyHash" ]
      [ Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
          digest_hex;
        "ACCEPT" ]
  in
  ignore (check_ok ~filename:"ld-a2.abas" src);
  ignore (compile_ok ~filename:"ld-a2.abas" src)

(* ------------------------------------------------------------------ *)
(* B3: parameterized ANY (ABAS-E2401)                                   *)

let any_param_ctx_source =
  source
    [ "VALIDATOR V"; "  ANY CONTEXT Ctx"; "  PARAMETER K AS PaymentKeyHash" ]

let test_any_param_ctx_sign_refused _ =
  expect_refusal ~label:"B3 param ANY sign" ~code:"ABAS-E2401" ~line:6
    ~needle:"TRANSACTION_SIGNED_BY"
    (any_param_ctx_source
       [ "  REQUIRE TRANSACTION_SIGNED_BY(K)"; "  ACCEPT" ])

let test_any_param_ctx_sha2_refused _ =
  expect_refusal ~label:"B3 param ANY sha2" ~code:"ABAS-E2401" ~line:6
    ~needle:"SHA2_256_EQ"
    (any_param_ctx_source
       [ Printf.sprintf "  REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex
           digest_hex;
         "  ACCEPT" ])

let test_any_param_ctx_match_refused _ =
  expect_refusal ~label:"B3 param ANY match" ~code:"ABAS-E2401" ~line:7
    ~needle:"MATCH"
    (source
       [
         "TYPE Claim AS CONSTR 0 ()";
         "VALIDATOR V";
         "  ANY CONTEXT Ctx";
         "  PARAMETER K AS PaymentKeyHash";
       ]
       [
         "  MATCH Ctx.REDEEMER";
         "  WHEN AS Claim";
         "  ACCEPT";
         "  WHEN OTHER";
         "  REJECT \"no\"";
         "  END MATCH";
       ])

let test_any_param_nctx_accept_refused _ =
  expect_refusal ~label:"B3 param ANY accept" ~code:"ABAS-E2401" ~line:3
    ~needle:"no supported AdaBasic lowering"
    (source
       [ "VALIDATOR V ANY"; "PARAMETER K AS PaymentKeyHash" ]
       [ "ACCEPT" ])

let test_any_param_nctx_pure_refused _ =
  expect_refusal ~label:"B3 param ANY pure" ~code:"ABAS-E2401" ~line:3
    ~needle:"no supported AdaBasic lowering"
    (source
       [ "VALIDATOR V ANY"; "PARAMETER K AS PaymentKeyHash" ]
       [ "REQUIRE 1 = 2"; "ACCEPT" ])

let test_any_param_ctx_pure_refused _ =
  expect_refusal ~label:"B3 param ANY ctx pure" ~code:"ABAS-E2401" ~line:3
    ~needle:"no supported AdaBasic lowering"
    (any_param_ctx_source [ "  REQUIRE 1 = 2"; "  ACCEPT" ])

(* ------------------------------------------------------------------ *)
(* R2-B3 (lane 89 r3): the validator name never enters refuse_unlowered. *)
(* Every B3 refusal shape refuses identically under each factory catalog *)
(* name (Claim/Cancel/Authorize/Vesting, either case) as under V: same  *)
(* code, same line, same message, and compile surfaces the same code.   *)
(* The only name-sensitive exemption is the lane-50 factory-hint        *)
(* predicate (parameterized, no CONTEXT, catalog name, overlay envelope *)
(* admits) — none of these shapes satisfies it.                         *)

let catalog_names = [ "Claim"; "Cancel"; "Authorize"; "Vesting"; "claim" ]

let expect_name_independent ~label ~code ~line ~header ~extra_heads ~body =
  let make name = source ((Printf.sprintf header name) :: extra_heads) body in
  let expected = check_error ~filename:"ld-a2.abas" (make "V") in
  assert_equal ~msg:(label ^ ": V code") code expected.Syntax.code;
  assert_equal ~msg:(label ^ ": V line") line expected.Syntax.span.start.line;
  List.iter
    (fun name ->
      let error = check_error ~filename:"ld-a2.abas" (make name) in
      assert_equal ~msg:(label ^ " " ^ name ^ ": code") code error.Syntax.code;
      assert_equal ~msg:(label ^ " " ^ name ^ ": line") line
        error.Syntax.span.start.line;
      assert_equal ~msg:(label ^ " " ^ name ^ ": message")
        expected.Syntax.message error.Syntax.message;
      let text = compile_none ~filename:"ld-a2.abas" (make name) in
      assert_bool
        (label ^ " " ^ name ^ ": compile surfaces " ^ code)
        (contains ~needle:code text))
    catalog_names

let sha2_require =
  Printf.sprintf "REQUIRE SHA2_256_EQ(\"%s\", \"%s\")" digest_hex digest_hex

let oor_require =
  Printf.sprintf "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(%s)"
    huge_literal

let test_name_mint_accept_refused _ =
  expect_name_independent ~label:"B3 name mint accept" ~code:"ABAS-E2402"
    ~line:3 ~header:"VALIDATOR %s MINTING" ~extra_heads:[] ~body:[ "ACCEPT" ]

let test_name_mint_reject_refused _ =
  expect_name_independent ~label:"B3 name mint reject" ~code:"ABAS-E2402"
    ~line:3 ~header:"VALIDATOR %s MINTING" ~extra_heads:[]
    ~body:[ "REJECT \"no\"" ]

let test_name_mint_param_sha2_refused _ =
  expect_name_independent ~label:"B3 name mint param sha2" ~code:"ABAS-E2402"
    ~line:3 ~header:"VALIDATOR %s MINTING"
    ~extra_heads:[ "PARAMETER K AS PaymentKeyHash" ]
    ~body:[ sha2_require; "ACCEPT" ]

let test_name_any_accept_refused _ =
  expect_name_independent ~label:"B3 name any accept" ~code:"ABAS-E2401"
    ~line:3 ~header:"VALIDATOR %s ANY" ~extra_heads:[] ~body:[ "ACCEPT" ]

let test_name_r1_param_sha2_refused _ =
  expect_name_independent ~label:"B3 name R1 param sha2" ~code:"ABAS-E2401"
    ~line:5 ~header:"VALIDATOR %s"
    ~extra_heads:[ "PARAMETER K AS PaymentKeyHash" ]
    ~body:[ sha2_require; "ACCEPT" ]

let test_name_spn_oor_refused _ =
  expect_name_independent ~label:"B3 name SPN oor" ~code:"ABAS-E2403" ~line:4
    ~header:"VALIDATOR %s SPENDING" ~extra_heads:[] ~body:[ oor_require; "ACCEPT" ]

let test_name_spn_param_oor_refused _ =
  (* Lane 89 r4 (R3-B1): the out-of-range validity literal refuses
     ABAS-E2403 at the literal span under every name. The factory-hint
     predicate never exempts this arm: the compile-side hint only
     replaces the E2401 body refusal, never E2403. Covers the Integer
     parameter shape (the exact R3-B1 program), the PaymentKeyHash
     parameter shape, the FC03 triple-parameter shape, and the
     FC01-admitted Claim + TYPE Signers shape. *)
  let all_names =
    [ "V"; "Claim"; "Cancel"; "Authorize"; "Vesting"; "claim"; "authorize" ]
  in
  let check_shape ~label ~extra_heads ~line param =
    List.iter
      (fun name ->
        expect_refusal_at
          ~label:(label ^ " " ^ name)
          ~code:"ABAS-E2403" ~line ~column:49
          ~needle:"outside the finite backend range"
          (source
             (extra_heads
             @ [ "VALIDATOR " ^ name ^ " SPENDING"; param ])
             [ oor_require; "ACCEPT" ]))
      all_names
  in
  check_shape ~label:"B3 name SPN param oor int" ~extra_heads:[] ~line:5
    "PARAMETER X AS Integer";
  check_shape ~label:"B3 name SPN param oor key" ~extra_heads:[] ~line:5
    "PARAMETER K AS PaymentKeyHash";
  List.iter
    (fun name ->
      expect_refusal_at
        ~label:("B3 name SPN param oor fc03 " ^ name)
        ~code:"ABAS-E2403" ~line:7 ~column:49
        ~needle:"outside the finite backend range"
        (source
           [
             "VALIDATOR " ^ name ^ " SPENDING";
             "PARAMETER SignerA AS PaymentKeyHash";
             "PARAMETER SignerB AS PaymentKeyHash";
             "PARAMETER SignerC AS PaymentKeyHash";
           ]
           [ oor_require; "ACCEPT" ]))
    all_names;
  (* The FC01 envelope admits Claim once the contract carries the Signers
     TYPE: the REQUIRE line shifts to 6 but the refusal is the same. *)
  List.iter
    (fun name ->
      expect_refusal_at
        ~label:("B3 name SPN param oor signers " ^ name)
        ~code:"ABAS-E2403" ~line:6 ~column:49
        ~needle:"outside the finite backend range"
        (source
           [
             "TYPE Signers AS LIST OF PaymentKeyHash MAX 3";
             "VALIDATOR " ^ name ^ " SPENDING";
             "PARAMETER X AS Integer";
           ]
           [ oor_require; "ACCEPT" ]))
    all_names

let test_name_any_ctx_param_sign_refused _ =
  expect_name_independent ~label:"B3 name ANY ctx param sign" ~code:"ABAS-E2401"
    ~line:6 ~header:"VALIDATOR %s"
    ~extra_heads:[ "  ANY CONTEXT Ctx"; "  PARAMETER K AS PaymentKeyHash" ]
    ~body:[ "  REQUIRE TRANSACTION_SIGNED_BY(K)"; "  ACCEPT" ]

let test_name_any_ctx_param_accept_refused _ =
  expect_name_independent ~label:"B3 name ANY ctx param accept"
    ~code:"ABAS-E2401" ~line:3 ~header:"VALIDATOR %s"
    ~extra_heads:[ "  ANY CONTEXT Ctx"; "  PARAMETER K AS PaymentKeyHash" ]
    ~body:[ "  ACCEPT" ]

(* ------------------------------------------------------------------ *)
(* CONTEXT route: real positions at compile (ABAS-CTX-CORE)            *)

let compile_text ~filename src =
  let out = Canonical.compile_source ~filename src in
  assert_bool (filename ^ ": expected no artifacts")
    (Option.is_none out.Compile.artifacts);
  String.concat "; " (List.map Diagnostic.to_string out.Compile.diagnostics)

let expect_ctx_core ~label ~line src =
  let text = compile_text ~filename:"ld-a2.abas" src in
  assert_bool (label ^ ": CTX-CORE code")
    (contains ~needle:"ABAS-CTX-CORE" text);
  assert_bool
    (label ^ ": position at line " ^ string_of_int line ^ ", not 1:1")
    (contains ~needle:("ld-a2.abas:" ^ string_of_int line ^ ":") text);
  assert_bool (label ^ ": no 1:1 position")
    (not (contains ~needle:"ld-a2.abas:1:1:" text))

let test_ctx_core_bare_read_position _ =
  expect_ctx_core ~label:"bare read" ~line:5
    (spc_source
       [
         Printf.sprintf "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
           key_hex;
         "ACCEPT";
       ])

(* Lane 96 r2 (decision 1): flat paid REQUIRE legs check and compile.
   Flat signer bodies keep the CTX-CORE refusal above; a negative or
   out-of-range literal minimum is refused at check (R3-N3). *)
let flat_paid_src minimum =
  spc_source
    [
      Printf.sprintf "REQUIRE VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(\"%s\"), %s)"
        key_hex minimum;
      "ACCEPT";
    ]

let test_ctx_flat_paid_checks_and_compiles _ =
  let src = flat_paid_src "40" in
  ignore (check_ok ~filename:"ld-a2.abas" src);
  ignore (compile_ok ~filename:"ld-a2.abas" src)

let test_ctx_flat_paid_negative_minimum_refused _ =
  expect_refusal ~label:"flat paid negative minimum"
    ~code:"ABAS-A4G-E-MINIMUM-RANGE" ~line:5 ~needle:"non-negative"
    (flat_paid_src "-5")

let test_ctx_flat_paid_huge_minimum_refused _ =
  expect_refusal ~label:"flat paid huge minimum"
    ~code:"ABAS-A4G-E-MINIMUM-RANGE" ~line:5 ~needle:"non-negative"
    (flat_paid_src "170141183460469231731687303715884105728")

let test_ctx_core_bare_match_position _ =
  expect_ctx_core ~label:"bare match" ~line:6
    (source
       [
         "TYPE Claim AS CONSTR 0 ()";
         "VALIDATOR V SPENDING";
         "CONTEXT Ctx AS SCRIPTCONTEXT";
       ]
       [
         "MATCH Ctx.REDEEMER";
         "WHEN AS Claim";
         "ACCEPT";
         "WHEN OTHER";
         "REJECT \"no\"";
         "END MATCH";
       ])

(* ------------------------------------------------------------------ *)

let suite =
  "LD-A2 check-compile parity"
  >::: [
         "R1 sha2 refused" >:: test_r1_sha2_refused;
         "R1 parity ok" >:: test_r1_parity_ok;
         "R2 signed_by refused" >:: test_r2_signed_by_refused;
         "R2 validity_after refused" >:: test_r2_validity_after_refused;
         "R2 validity_at_or_after refused"
         >:: test_r2_validity_at_or_after_refused;
         "R2 redeemer refused" >:: test_r2_redeemer_refused;
         "R2 sha2 refused" >:: test_r2_sha2_refused;
         "R2 ctx field refused" >:: test_r2_ctx_field_refused;
         "R2 match refused" >:: test_r2_match_refused;
         "R2 callee refused" >:: test_r2_callee_refused;
         "R2 still checks and compiles" >:: test_r2_still_checks_and_compiles;
         "SPC plain bodies check and compile"
         >:: test_spc_plain_bodies_check_and_compile;
         "SPN enrolled still compiles" >:: test_spn_enrolled_still_compiles;
         "SPN unowned refused" >:: test_spn_unowned_refused;
         "SPN parameterized exempt" >:: test_spn_parameterized_exempt;
         "B3 nonSPN mint accept refused" >:: test_nonspn_mint_accept_refused;
         "B3 nonSPN mint sha2 refused" >:: test_nonspn_mint_sha2_refused;
         "B3 nonSPN param mint sha2 refused"
         >:: test_nonspn_param_mint_sha2_refused;
         "B3 nonSPN param mint arith refused"
         >:: test_nonspn_param_mint_arith_refused;
         "B3 nonSPN still compiles" >:: test_nonspn_still_compiles;
         "B3 validity oor refused" >:: test_spn_validity_oor_refused;
         "B3 param validity oor refused"
         >:: test_spn_param_validity_oor_refused;
         "B3 validity in range compiles" >:: test_spn_validity_in_range_compiles;
         "B3 param R1 sha2 refused" >:: test_r1_param_sha2_refused;
         "B3 param SPN sha2 name refused" >:: test_spn_param_sha2_name_refused;
         "B3 param SPN sha2 enrolled compiles"
         >:: test_spn_param_sha2_enrolled_compiles;
         "B3 param ANY ctx sign refused" >:: test_any_param_ctx_sign_refused;
         "B3 param ANY ctx sha2 refused" >:: test_any_param_ctx_sha2_refused;
         "B3 param ANY ctx match refused" >:: test_any_param_ctx_match_refused;
         "B3 param ANY nctx accept refused"
         >:: test_any_param_nctx_accept_refused;
         "B3 param ANY nctx pure refused" >:: test_any_param_nctx_pure_refused;
         "B3 param ANY ctx pure refused" >:: test_any_param_ctx_pure_refused;
         "B3 name mint accept refused" >:: test_name_mint_accept_refused;
         "B3 name mint reject refused" >:: test_name_mint_reject_refused;
         "B3 name mint param sha2 refused"
         >:: test_name_mint_param_sha2_refused;
         "B3 name any accept refused" >:: test_name_any_accept_refused;
         "B3 name R1 param sha2 refused" >:: test_name_r1_param_sha2_refused;
         "B3 name SPN oor refused" >:: test_name_spn_oor_refused;
         "B3 name SPN param oor refused" >:: test_name_spn_param_oor_refused;
         "B3 name ANY ctx param sign refused"
         >:: test_name_any_ctx_param_sign_refused;
         "B3 name ANY ctx param accept refused"
         >:: test_name_any_ctx_param_accept_refused;
         "CTX-CORE bare read position" >:: test_ctx_core_bare_read_position;
         "CTX-CORE bare match position" >:: test_ctx_core_bare_match_position;
         "CTX flat paid checks and compiles"
         >:: test_ctx_flat_paid_checks_and_compiles;
         "CTX flat paid negative minimum refused"
         >:: test_ctx_flat_paid_negative_minimum_refused;
         "CTX flat paid huge minimum refused"
         >:: test_ctx_flat_paid_huge_minimum_refused;
       ]

let () = run_test_tt_main suite
