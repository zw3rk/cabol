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
(* Lane 99 item 3 (DEBT-ABAS-LD-A2-RESIDUAL rows 1-4): check == compile
   on every CONTEXT shape no route owns. Check refuses with the same
   located diagnostic compile gave while check passed — the chain
   envelope (code ABAS-LOWER, "[<route-code>] <route-message>" text, the
   route's span) — and compile echoes it verbatim (the lowering chain
   never runs), so both sides below pin the envelope. Row 4 (the novel
   clash code, with no lowering counterpart) keeps the bare triple.
   Rows that lower keep passing both sides (controls). *)

let ctx_with_message =
  "[ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH \
   DATUM, MATCH REDEEMER"

let ctx_purpose_message =
  "[ABAS-CTX-CORE] Basic_context_residual currently supports SPENDING \
   CONTEXT validators"

let e2402_message =
  "[ABAS-E2402] checked validator purpose has no supported AdaBasic lowering"

let clash_message =
  "Ctx.Redeemer is read both as a PaymentKeyHash (bytes) and as an \
   Integer or PosixTime in require positions of one validator (for \
   example Ctx.Redeemer IN Ctx.Signers together with Ctx.ValidityStart \
   >= Ctx.Redeemer); the two Data unwraps cannot both succeed, so the \
   validator always faults at runtime"

let lines body_lines = String.concat "\n" (body_lines @ [ "" ])

(* The full triple must match on both sides: code, line, column and the
   bare message text. *)
let expect_exact_parity ~label ~code ~line ~column ~message src =
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": check code") ~printer:(fun s -> s) code
    error.Syntax.code;
  assert_equal ~msg:(label ^ ": check line") line
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:(label ^ ": check column") column
    error.Syntax.span.Syntax.start.Syntax.column;
  assert_equal ~msg:(label ^ ": check message") ~printer:(fun s -> s) message
    error.Syntax.message;
  let text = compile_none ~filename:"ld-a2.abas" src in
  let expected =
    Printf.sprintf "ld-a2.abas:%d:%d: error: [%s] %s" line column code
      message
  in
  assert_equal ~msg:(label ^ ": compile triple") ~printer:(fun s -> s)
    expected text

(* Row 1: parameterized bare ACCEPT under CONTEXT. *)
let row1_spending_params_accept =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "PARAMETER K AS PaymentKeyHash";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row1_spending_params_accept _ =
  expect_exact_parity ~label:"row1 spending params accept"
    ~code:"ABAS-LOWER" ~line:6 ~column:1 ~message:ctx_with_message
    row1_spending_params_accept

let row1_other_params_accept purpose =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      purpose ^ " CONTEXT Ctx";
      "PARAMETER K AS PaymentKeyHash";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row1_other_params_accept _ =
  List.iter
    (fun purpose ->
      expect_exact_parity ~label:("row1 " ^ purpose ^ " params accept")
        ~code:"ABAS-LOWER" ~line:3 ~column:1
        ~message:ctx_purpose_message
        (row1_other_params_accept purpose))
    [ "MINTING"; "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let row1_params_paid =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "PARAMETER K AS PaymentKeyHash";
      "REQUIRE VALUE_PAID_TO_AT_LEAST(K, 40)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row1_params_paid _ =
  expect_exact_parity ~label:"row1 params paid" ~code:"ABAS-LOWER"
    ~line:6 ~column:1 ~message:ctx_with_message row1_params_paid

let row1_params_match =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "PARAMETER K AS PaymentKeyHash";
      "MATCH Ctx.REDEEMER";
      "WHEN AS Claim";
      "ACCEPT";
      "WHEN OTHER";
      "REJECT \"no\"";
      "END MATCH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row1_params_match _ =
  expect_exact_parity ~label:"row1 params match" ~code:"ABAS-LOWER"
    ~line:7 ~column:1 ~message:ctx_with_message row1_params_match

(* Row 2: unowned MINTING CONTEXT legs fall to the purpose-match E2402. *)
let row2_minting_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_signer _ =
  expect_exact_parity ~label:"row2 minting signer" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_sig

let row2_minting_signer_mints =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_signer_mints _ =
  expect_exact_parity ~label:"row2 minting signer+mints" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_signer_mints

let row2_minting_sha2 =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE SHA2_256_EQ(\"secret\", \"" ^ digest_hex ^ "\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_sha2 _ =
  expect_exact_parity ~label:"row2 minting sha2" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_sha2

let row2_minting_redeemer =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"hi\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_redeemer _ =
  expect_exact_parity ~label:"row2 minting redeemer" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_redeemer

let row2_minting_after =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_after _ =
  expect_exact_parity ~label:"row2 minting validity" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_after

let row2_minting_if_signer =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "IF TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex ^ "\")) THEN";
      "ACCEPT";
      "ELSE";
      "REJECT \"no\"";
      "END IF";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_if_signer _ =
  expect_exact_parity ~label:"row2 minting if signer" ~code:"ABAS-LOWER"
    ~line:3 ~column:1 ~message:e2402_message row2_minting_if_signer

let row2_minting_bare_match =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "MATCH Ctx.REDEEMER";
      "WHEN AS Claim";
      "ACCEPT";
      "WHEN OTHER";
      "REJECT \"no\"";
      "END MATCH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_bare_match _ =
  expect_exact_parity ~label:"row2 minting bare match" ~code:"ABAS-LOWER"
    ~line:4 ~column:1 ~message:e2402_message row2_minting_bare_match

let row2_minting_mints_ok =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_mints_compiles _ =
  ignore (check_ok ~filename:"ld-a2.abas" row2_minting_mints_ok);
  ignore (compile_ok ~filename:"ld-a2.abas" row2_minting_mints_ok)

let row2_minting_accept_ok =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row2_minting_accept_compiles _ =
  ignore (check_ok ~filename:"ld-a2.abas" row2_minting_accept_ok);
  ignore (compile_ok ~filename:"ld-a2.abas" row2_minting_accept_ok)

(* Row 3: unowned SPENDING CONTEXT legs fall to the context route. *)
let row3_spending_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_signer _ =
  expect_exact_parity ~label:"row3 spending signer" ~code:"ABAS-LOWER"
    ~line:5 ~column:1 ~message:ctx_with_message row3_spending_sig

let row3_spending_after =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AFTER(1000)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_after _ =
  expect_exact_parity ~label:"row3 spending validity-after"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_after

let row3_spending_atorafter =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_atorafter _ =
  expect_exact_parity ~label:"row3 spending validity-at-or-after"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_atorafter

let row3_spending_combo =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\")) AND TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_combo _ =
  expect_exact_parity ~label:"row3 spending bool combo"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_combo

let row3_spending_mixed =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(\"" ^ key_hex
      ^ "\"), 40)";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_mixed _ =
  expect_exact_parity ~label:"row3 spending paid+signer"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_mixed

let row3_spending_dim_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "DIM X AS INTEGER";
      "X = 1";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_dim_sig _ =
  expect_exact_parity ~label:"row3 spending dim+signer"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_dim_sig

let row3_spending_branch_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "IF 1 < 2 THEN";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "ELSE";
      "REJECT \"no\"";
      "END IF";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_branch_sig _ =
  expect_exact_parity ~label:"row3 spending branch signer"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_branch_sig

let row3_spending_mints =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_mints _ =
  expect_exact_parity ~label:"row3 spending mints" ~code:"ABAS-LOWER"
    ~line:5 ~column:1 ~message:ctx_with_message row3_spending_mints

let row3_spending_auth =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "CONST AuthTx AS TxId = \
       \"1111111111111111111111111111111111111111111111111111111111111111\"";
      "CONST AuthIx AS Integer = 0";
      "REQUIRE TRANSACTION_AUTHORITY_SPENT(AuthTx, AuthIx)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_auth _ =
  expect_exact_parity ~label:"row3 spending authority"
    ~code:"ABAS-LOWER" ~line:7 ~column:1 ~message:ctx_with_message
    row3_spending_auth

let row3_spending_bind_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "DIM X AS Boolean";
      "X = TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex ^ "\"))";
      "REQUIRE X";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_spending_bind_sig _ =
  expect_exact_parity ~label:"row3 spending bind signer"
    ~code:"ABAS-LOWER" ~line:5 ~column:1 ~message:ctx_with_message
    row3_spending_bind_sig

let row3_bare_match =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "MATCH Ctx.REDEEMER";
      "WHEN AS Claim";
      "ACCEPT";
      "WHEN OTHER";
      "REJECT \"no\"";
      "END MATCH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_bare_match _ =
  expect_exact_parity ~label:"row3 spending bare match"
    ~code:"ABAS-LOWER" ~line:6 ~column:1 ~message:ctx_with_message
    row3_bare_match

let row3_match_gap =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "MATCH Ctx.REDEEMER";
      "WHEN AS Claim";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ key_hex
      ^ "\"))";
      "ACCEPT";
      "WHEN OTHER";
      "REJECT \"no\"";
      "END MATCH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_match_gap _ =
  expect_exact_parity ~label:"row3 match arm signer"
    ~code:"ABAS-LOWER" ~line:6 ~column:1 ~message:ctx_with_message
    row3_match_gap

let row3_with_datum_sig =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE D AS RECORD";
      "Ben AS PaymentKeyHash";
      "END TYPE";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "WITH DATUM AS D";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row3_with_datum_sig _ =
  expect_exact_parity ~label:"row3 with datum signer"
    ~code:"ABAS-LOWER" ~line:8 ~column:1 ~message:ctx_with_message
    row3_with_datum_sig

(* Row 4: the redeemer clash — named check-time refusal. *)
let row4_clash =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE Ctx.Redeemer IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart >= Ctx.Redeemer";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row4_clash _ =
  expect_exact_parity ~label:"row4 redeemer clash" ~code:"ABAS-E2405"
    ~line:6 ~column:30 ~message:clash_message row4_clash

let row4_clash_any =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "ANY CONTEXT Ctx";
      "REQUIRE Ctx.Redeemer IN Ctx.Signers";
      "REQUIRE Ctx.ValidityStart >= Ctx.Redeemer";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row4_clash_any _ =
  expect_exact_parity ~label:"row4 redeemer clash any" ~code:"ABAS-E2405"
    ~line:6 ~column:30 ~message:clash_message row4_clash_any

let row4_single_views_ok =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "VALIDATOR V";
      "SPENDING CONTEXT Ctx";
      "REQUIRE Ctx.Redeemer IN Ctx.Signers";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_row4_single_views_compile _ =
  ignore (check_ok ~filename:"ld-a2.abas" row4_single_views_ok);
  ignore (compile_ok ~filename:"ld-a2.abas" row4_single_views_ok)

(* ------------------------------------------------------------------ *)
(* Lane 99 r4 B1: payload-free REQUIRE+ACCEPT bodies under the four
   fallback-owned purposes (REWARDING / CERTIFYING / VOTING / PROPOSING)
   check and compile through the CLI general_fallback rescue — the
   boundary admission refuses exactly what the full chain (route plus
   fallback) refuses. The 12 shapes below (time lock, signer-IN, both
   legs under each purpose) pass both sides; the 8 shapes the general
   route declines (TRANSACTION_SIGNED_BY, WITH PAYLOAD over a non-family
   leg) keep the route triple on both sides. *)

let boundary_purposes = [ "REWARDING"; "CERTIFYING"; "VOTING"; "PROPOSING" ]

let boundary_source purpose body_lines =
  lines
    ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V"; "  " ^ purpose ^ " CONTEXT Ctx" ]
    @ body_lines @ [ "END VALIDATOR"; "END CONTRACT" ])

let boundary_accept_bodies =
  [
    ("time lock", [ "  REQUIRE Ctx.ValidityStart >= 1790000000"; "  ACCEPT" ]);
    ( "signer-IN",
      [
        Printf.sprintf "  REQUIRE PaymentKeyHash(\"%s\") IN Ctx.Signers" key_hex;
        "  ACCEPT";
      ] );
    ( "both legs",
      [
        "  REQUIRE Ctx.ValidityStart >= 1790000000";
        Printf.sprintf "  REQUIRE PaymentKeyHash(\"%s\") IN Ctx.Signers" key_hex;
        "  ACCEPT";
      ] );
  ]

let test_boundary_payload_free_accepts _ =
  List.iter
    (fun purpose ->
      List.iter
        (fun (label, body) ->
          let src = boundary_source purpose body in
          ignore (check_ok ~filename:"ld-a2.abas" src);
          ignore (compile_ok ~filename:"ld-a2.abas" src);
          ignore label)
        boundary_accept_bodies)
    boundary_purposes

let boundary_refuse_message purpose =
  let legs =
    match purpose with
    | "REWARDING" -> "REWARD_*"
    | "CERTIFYING" -> "CERT_*"
    | "VOTING" -> "VOTER_*"
    | _ -> "PROPOSAL_*"
  in
  let code = if String.equal purpose "REWARDING" then "ABAS-XR-CORE" else "ABAS-XA-CORE" in
  Printf.sprintf "[%s] a %s CONTEXT validator decodes its policy payload with \
                  WITH PAYLOAD AS <record> and states %s REQUIRE legs before \
                  ACCEPT"
    code purpose legs

let boundary_payload_message purpose =
  let legs =
    match purpose with
    | "REWARDING" -> "REWARD_*"
    | "CERTIFYING" -> "CERT_*"
    | "VOTING" -> "VOTER_*"
    | _ -> "PROPOSAL_*"
  in
  let code = if String.equal purpose "REWARDING" then "ABAS-XR-CORE" else "ABAS-XA-CORE" in
  Printf.sprintf "[%s] a %s CONTEXT payload body states only %s REQUIRE legs \
                  before ACCEPT"
    code purpose legs

let boundary_payload_source purpose =
  lines
    [
      "CONTRACT T";
      "TARGET PlutusV3";
      "TYPE R AS RECORD";
      "PayTo AS Credential";
      "END TYPE";
      "VALIDATOR V";
      "  " ^ purpose ^ " CONTEXT Ctx";
      "  WITH PAYLOAD AS R";
      "  REQUIRE Ctx.ValidityStart >= 1790000000";
      "  ACCEPT";
      "  END WITH";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let test_boundary_nonfamily_refusals _ =
  List.iter
    (fun purpose ->
      let signed =
        boundary_source purpose
          [
            Printf.sprintf
              "  REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))" key_hex;
            "  ACCEPT";
          ]
      in
      expect_exact_parity ~label:(purpose ^ " signed_by") ~code:"ABAS-LOWER"
        ~line:3 ~column:1 ~message:(boundary_refuse_message purpose) signed;
      expect_exact_parity ~label:(purpose ^ " payload validity")
        ~code:"ABAS-LOWER" ~line:6 ~column:1
        ~message:(boundary_payload_message purpose)
        (boundary_payload_source purpose))
    boundary_purposes

(* ------------------------------------------------------------------ *)
(* Lane 99 r5 N1: payload-free bodies of only the purpose's own family
   legs (REQUIRE form and IF form) are refused by check with the exact
   route triple compile reports, at default and -O1. *)

module Opt = Cabol_common.Optimization_level

let compile_none_o1 ~filename src =
  let out =
    Canonical.compile_source_with ~requested_optimization:Opt.O1 ~filename
      src
  in
  assert_bool
    (filename ^ ": expected no -O1 artifacts")
    (Option.is_none out.Compile.artifacts);
  String.concat "; " (List.map Diagnostic.to_string out.Compile.diagnostics)

let expect_exact_parity_o1 ~label ~code ~line ~column ~message src =
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": check code") ~printer:(fun s -> s) code
    error.Syntax.code;
  assert_equal ~msg:(label ^ ": check line") line
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:(label ^ ": check column") column
    error.Syntax.span.Syntax.start.Syntax.column;
  assert_equal ~msg:(label ^ ": check message") ~printer:(fun s -> s) message
    error.Syntax.message;
  let expected =
    Printf.sprintf "%s:%d:%d: error: [%s] %s" "ld-a2.abas" line column code
      message
  in
  let text = compile_none ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": compile triple") ~printer:(fun s -> s)
    expected text;
  let text_o1 = compile_none_o1 ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": -O1 compile triple") ~printer:(fun s -> s)
    expected text_o1

let boundary_fam_leg purpose =
  match purpose with
  | "REWARDING" -> "REWARD_WITHDRAWN_PRESENT()"
  | "CERTIFYING" -> "CERT_AT_INDEX(0)"
  | "VOTING" -> "VOTER_IS_DREP()"
  | _ -> "PROPOSAL_DEPOSIT_AT_LEAST(1)"

let test_boundary_famonly_refusals _ =
  List.iter
    (fun purpose ->
      let fam_only =
        boundary_source purpose
          [ "  REQUIRE " ^ boundary_fam_leg purpose; "  ACCEPT" ]
      in
      expect_exact_parity_o1 ~label:(purpose ^ " fam-only")
        ~code:"ABAS-LOWER" ~line:3 ~column:1
        ~message:(boundary_refuse_message purpose)
        fam_only;
      let if_fam =
        boundary_source purpose
          [
            "  IF " ^ boundary_fam_leg purpose ^ " THEN";
            "  ACCEPT";
            "  ELSE";
            "  REJECT \"no\"";
            "  END IF";
          ]
      in
      expect_exact_parity_o1 ~label:(purpose ^ " if-fam") ~code:"ABAS-LOWER"
        ~line:3 ~column:1
        ~message:(boundary_refuse_message purpose)
        if_fam)
    boundary_purposes

(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* Lane 99 r8 (class (iii)): parameterized no-CONTEXT SPENDING bodies  *)
(* no route owns refuse in public check with compile's E2401 triple.  *)

let e2401_body_message_text =
  "checked validator body has no supported AdaBasic lowering"

(* Library check refusal (bare ABAS-E2401 at the first statement) plus
   the compile triple at default and -O1. The CLI wraps the bare check
   code exactly as compile wraps the chain refusal
   ([check_subcommand_outcome] item-3 arm), so both triples agree. *)
let expect_e2401_body_parity_o1 ~label ~line ~column src =
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": check code") "ABAS-E2401" error.Syntax.code;
  assert_equal ~msg:(label ^ ": check line") line
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_equal ~msg:(label ^ ": check column") column
    error.Syntax.span.Syntax.start.Syntax.column;
  assert_equal ~msg:(label ^ ": check message") e2401_body_message_text
    error.Syntax.message;
  let expected =
    Printf.sprintf "%s:%d:%d: error: [ABAS-LOWER] [ABAS-E2401] %s"
      "ld-a2.abas" line column e2401_body_message_text
  in
  let text = compile_none ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": compile triple") ~printer:(fun s -> s)
    expected text;
  let text_o1 = compile_none_o1 ~filename:"ld-a2.abas" src in
  assert_equal ~msg:(label ^ ": -O1 compile triple") ~printer:(fun s -> s)
    expected text_o1

let twice_heads =
  [ "FUNCTION Twice(N AS Integer) AS Integer"; "RETURN N * 2";
    "END FUNCTION"; "VALIDATOR V SPENDING" ]

let test_r8_bool_param_bare _ =
  expect_e2401_body_parity_o1 ~label:"r8 bool-param-bare" ~line:5 ~column:1
    (spn_source [ "PARAMETER Ready AS Boolean"; "REQUIRE Ready"; "ACCEPT" ])

let test_r8_bool_param_eq_true _ =
  expect_e2401_body_parity_o1 ~label:"r8 bool-param-eq-true" ~line:5 ~column:1
    (spn_source
       [ "PARAMETER Ready AS Boolean"; "REQUIRE Ready = TRUE"; "ACCEPT" ])

let test_r8_func_call_leg _ =
  expect_e2401_body_parity_o1 ~label:"r8 func-call-leg" ~line:8 ~column:1
    (source twice_heads
       [ "PARAMETER X AS Integer"; "REQUIRE Twice(X) > 1"; "ACCEPT" ])

let test_r8_int_eq_bool_mixed _ =
  expect_e2401_body_parity_o1 ~label:"r8 int-eq-bool-mixed" ~line:5 ~column:1
    (spn_source
       [ "PARAMETER X AS Integer"; "REQUIRE X > 1"; "REQUIRE TRUE"; "ACCEPT" ])

let test_r8_reject_terminal _ =
  expect_e2401_body_parity_o1 ~label:"r8 reject-terminal" ~line:5 ~column:1
    (spn_source
       [ "PARAMETER X AS Integer"; "REQUIRE X > 1"; "REJECT \"no\"" ])

let test_r8_int_param_let _ =
  expect_e2401_body_parity_o1 ~label:"r8 int-param-let" ~line:5 ~column:1
    (spn_source
       [ "PARAMETER X AS Integer"; "LET Y = X"; "REQUIRE Y > 1"; "ACCEPT" ])

let test_r8_paren_call_leg _ =
  expect_e2401_body_parity_o1 ~label:"r8 paren-call-leg" ~line:8 ~column:1
    (source twice_heads
       [ "PARAMETER X AS Integer"; "REQUIRE (Twice(X)) > 1"; "ACCEPT" ])

let test_r8_true_literal _ =
  expect_e2401_body_parity_o1 ~label:"r8 true-literal" ~line:5 ~column:1
    (spn_source [ "PARAMETER X AS Integer"; "REQUIRE TRUE"; "ACCEPT" ])

let test_r8_param_deadline_only _ =
  expect_e2401_body_parity_o1 ~label:"r8 param-deadline-only" ~line:5 ~column:1
    (spn_source
       [ "PARAMETER D AS PosixTime";
         "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(D)"; "ACCEPT" ])

let test_r8_if_over_enum_param _ =
  expect_e2401_body_parity_o1 ~label:"r8 if-over-enum-param" ~line:6 ~column:1
    (source
       [ "TYPE Stage AS ENUM (Locked, Released)"; "VALIDATOR V SPENDING" ]
       [ "PARAMETER S AS Stage"; "IF S = Locked THEN"; "ACCEPT"; "ELSE";
         "REJECT \"already released\""; "END IF" ])

let test_r8_for_each_body _ =
  expect_e2401_body_parity_o1 ~label:"r8 for-each-body" ~line:7 ~column:1
    (source
       [ "TYPE Values AS LIST OF Integer MAX 4"; "VALIDATOR V SPENDING" ]
       [ "PARAMETER Choice AS Integer"; "PARAMETER Items AS Values";
         "FOR EACH Item IN Items"; "IF Choice > 0 THEN"; "ACCEPT"; "ELSE";
         "REJECT \"negative item\""; "END IF"; "NEXT Item"; "ACCEPT" ])

let test_r8_in_membership_param_key _ =
  expect_e2401_body_parity_o1 ~label:"r8 in-membership-param-key" ~line:7
    ~column:1
    (source
       [ "TYPE Signers AS LIST OF PaymentKeyHash MAX 9";
         "VALIDATOR V SPENDING" ]
       [ "PARAMETER TxSigners AS Signers";
         "PARAMETER RequiredSigner AS PaymentKeyHash";
         "REQUIRE RequiredSigner IN TxSigners"; "ACCEPT" ])

(* The catalog-name twin of the deadline-only shape: the envelope admits
   Authorize, so check refuses with the factory-hint text at the
   validator span — exactly the triple compile reports (hint plus the
   contract command notes). *)
let test_r8_hint_deadline_authorize _ =
  let src =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR Authorize SPENDING";
        "PARAMETER D AS PosixTime";
        "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(D)"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let error = check_error ~filename:"ld-a2.abas" src in
  assert_equal ~msg:"r8 hint: check code" "ABAS-E2401" error.Syntax.code;
  assert_equal ~msg:"r8 hint: check line" 3
    error.Syntax.span.Syntax.start.Syntax.line;
  assert_bool "r8 hint: names the contract route"
    (contains ~needle:"binds no validator policy" error.Syntax.message
     && contains ~needle:"Authorize" error.Syntax.message);
  let text = compile_none ~filename:"ld-a2.abas" src in
  assert_bool "r8 hint: compile names the route"
    (contains ~needle:"[ABAS-E2401]" text);
  assert_bool "r8 hint: compile carries the command"
    (contains ~needle:"contract compile --validator" text);
  let text_o1 = compile_none_o1 ~filename:"ld-a2.abas" src in
  assert_bool "r8 hint: -O1 compile carries the command"
    (contains ~needle:"contract compile --validator" text_o1)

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
         "row1 spending params accept" >:: test_row1_spending_params_accept;
         "row1 other params accept" >:: test_row1_other_params_accept;
         "row1 params paid" >:: test_row1_params_paid;
         "row1 params match" >:: test_row1_params_match;
         "row2 minting signer" >:: test_row2_minting_signer;
         "row2 minting signer+mints" >:: test_row2_minting_signer_mints;
         "row2 minting sha2" >:: test_row2_minting_sha2;
         "row2 minting redeemer" >:: test_row2_minting_redeemer;
         "row2 minting validity" >:: test_row2_minting_after;
         "row2 minting if signer" >:: test_row2_minting_if_signer;
         "row2 minting bare match" >:: test_row2_minting_bare_match;
         "row2 minting mints compiles" >:: test_row2_minting_mints_compiles;
         "row2 minting accept compiles" >:: test_row2_minting_accept_compiles;
         "row3 spending signer" >:: test_row3_spending_signer;
         "row3 spending validity-after" >:: test_row3_spending_after;
         "row3 spending validity-at-or-after" >:: test_row3_spending_atorafter;
         "row3 spending bool combo" >:: test_row3_spending_combo;
         "row3 spending paid+signer" >:: test_row3_spending_mixed;
         "row3 spending dim+signer" >:: test_row3_spending_dim_sig;
         "row3 spending branch signer" >:: test_row3_spending_branch_sig;
         "row3 spending mints" >:: test_row3_spending_mints;
         "row3 spending authority" >:: test_row3_spending_auth;
         "row3 spending bind signer" >:: test_row3_spending_bind_sig;
         "row3 spending bare match" >:: test_row3_bare_match;
         "row3 match arm signer" >:: test_row3_match_gap;
         "row3 with datum signer" >:: test_row3_with_datum_sig;
         "row4 redeemer clash" >:: test_row4_clash;
         "row4 redeemer clash any" >:: test_row4_clash_any;
         "row4 single views compile" >:: test_row4_single_views_compile;
         "CTX flat paid checks and compiles"
         >:: test_ctx_flat_paid_checks_and_compiles;
         "CTX flat paid negative minimum refused"
         >:: test_ctx_flat_paid_negative_minimum_refused;
         "CTX flat paid huge minimum refused"
         >:: test_ctx_flat_paid_huge_minimum_refused;
         "B1 boundary payload-free accepts"
         >:: test_boundary_payload_free_accepts;
         "B1 boundary nonfamily refusals" >:: test_boundary_nonfamily_refusals;
         "B1 boundary fam-only refusals" >:: test_boundary_famonly_refusals;
         "r8 bool-param-bare" >:: test_r8_bool_param_bare;
         "r8 bool-param-eq-true" >:: test_r8_bool_param_eq_true;
         "r8 func-call-leg" >:: test_r8_func_call_leg;
         "r8 int-eq-bool-mixed" >:: test_r8_int_eq_bool_mixed;
         "r8 reject-terminal" >:: test_r8_reject_terminal;
         "r8 int-param-let" >:: test_r8_int_param_let;
         "r8 paren-call-leg" >:: test_r8_paren_call_leg;
         "r8 true-literal" >:: test_r8_true_literal;
         "r8 param-deadline-only" >:: test_r8_param_deadline_only;
         "r8 if-over-enum-param" >:: test_r8_if_over_enum_param;
         "r8 for-each-body" >:: test_r8_for_each_body;
         "r8 in-membership-param-key" >:: test_r8_in_membership_param_key;
         "r8 hint-deadline-authorize" >:: test_r8_hint_deadline_authorize;
       ]

let () = run_test_tt_main suite
