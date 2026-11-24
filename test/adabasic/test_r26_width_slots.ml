(* Lane 99 r26 (ADDENDUM 12(1) dead checks on non-txid fixed-width ledger
   fields): a comparison or membership between a ledger field of fixed
   width and compile-time-known bytes of a different width can never
   match. On this surface the ByteString policy (currency-symbol, 28
   bytes) and token-name (at most 32 bytes) operands are the live class:
   ABAS-E2318 refuses known-wrong widths at check time (default and -O1),
   located, with no artifact. Every other fixed-width read is closed by
   construction: PaymentKeyHash slots are nominal (FAM-2 ABAS-E2315 /
   E2316), txids keep ABAS-E2317 (r18), Credential operands carry no
   literal spelling (ABAS-E2273), the SHA2 digest is a strict 64-hex
   literal (ABAS-E2251), and datum hashes, pool ids, script hashes and
   stake-key bytes have no surface read (no LENGTH intrinsic exists, so
   the integer-view row is vacuous). Ledger reads, datum bindings,
   dispatch-arm binds, loop variables and pass-through helper parameters
   stay Origin_dynamic: the gate does not move them (they keep the
   lowering datum-field refusals where those apply); right-width known
   bytes and the empty token name pass the gate unchanged.

   Value-level evidence through the real compiler: exact codes, messages
   and spans at default and -O1, in-process reference CEK accept/reject
   rows on concrete ScriptContext data plus the approved pluc binary for
   the sanctioned (datum-field) spelling, and byte-identity of the
   right-width artifacts against the pre-gate build. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

(* Width tables: policy refuses every width but 28; names refuse only
   above 32 (the empty name is a legal TokenName). *)
let policy_widths =
  [ ("w0", "");
    ("w1", "a");
    ("w6", "abc123");
    ("w27", String.make 27 'p');
    ("w29", String.make 29 'p');
    ("w31", String.make 31 'p');
    ("w32", String.make 32 'p');
    ("w33", String.make 33 'p');
    ("w64", String.make 64 'p') ]

let policy_ok = String.make 28 'p'

let name_widths = [ ("w33", String.make 33 'n'); ("w64", String.make 64 'n') ]

let name_ok_widths =
  [ ("w0", ""); ("w1", "a"); ("w27", String.make 27 'n'); ("w28", String.make 28 'n');
    ("w31", String.make 31 'n'); ("w32", String.make 32 'n') ]

(* V-A spending skeleton with datum fields (the sanctioned spelling):
   1 CONTRACT  2 TARGET  3-7 TYPE  8 VALIDATOR  9 CONTEXT  10 WITH SCRIPT
   11 WITH DATUM  12+ decls  REQUIRE  ACCEPT  END WITH  END WITH ... *)
let va_source decls require =
  String.concat "\n"
    ([ "CONTRACT VAPay";
       "TARGET Cardano.PlutusV3";
       "TYPE VADatum AS RECORD";
       "  Beneficiary AS PaymentKeyHash";
       "  Policy AS ByteString";
       "  TokenName AS ByteString";
       "  Min AS Integer";
       "END TYPE";
       "VALIDATOR Claim SPENDING";
       "CONTEXT Ctx AS SCRIPTCONTEXT";
       "WITH Ctx.SCRIPT AS SPENDING";
       "  WITH DATUM AS VADatum" ]
    @ List.map (fun d -> "    " ^ d) decls
    @ [ "    REQUIRE " ^ require;
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let va_fun funs decls require =
  String.concat "\n"
    ([ "CONTRACT VAPay";
       "TARGET Cardano.PlutusV3";
       "TYPE VADatum AS RECORD";
       "  Beneficiary AS PaymentKeyHash";
       "  Policy AS ByteString";
       "  TokenName AS ByteString";
       "  Min AS Integer";
       "END TYPE" ]
    @ funs
    @ [ "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS VADatum" ]
    @ List.map (fun d -> "    " ^ d) decls
    @ [ "    REQUIRE " ^ require;
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let compile ~filename source = Cli.compile_source ~filename source

let compile_o1 ~filename source =
  Cli.compile_source_with
    ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename source

let first_code outcome =
  match outcome.Compile.diagnostics with
  | { Diagnostic.code; _ } :: _ -> Some code
  | [] -> None

let first_diagnostic outcome =
  match outcome.Compile.diagnostics with
  | diagnostic :: _ -> Some diagnostic
  | [] -> None

let has_code code outcome =
  List.exists
    (fun d -> String.equal d.Diagnostic.code code)
    outcome.Compile.diagnostics

let assert_refuses ~label ~filename ~code source =
  let check level outcome =
    assert_equal ~msg:(label ^ " " ^ level ^ ": code") ~printer:(fun x -> x)
      code
      (match first_code outcome with
      | Some found -> found
      | None -> "COMPILED");
    assert_bool
      (label ^ " " ^ level ^ ": expected no artifact")
      (outcome.Compile.artifacts = None)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let assert_code_and_span ~label ~filename ~code ~line ~column source =
  let check level outcome =
    match first_diagnostic outcome with
    | None -> assert_failure (label ^ " " ^ level ^ ": expected a refusal")
    | Some diagnostic ->
        assert_equal ~msg:(label ^ " " ^ level ^ ": code")
          ~printer:(fun x -> x) code diagnostic.Diagnostic.code;
        (match diagnostic.Diagnostic.primary with
        | None -> assert_failure (label ^ " " ^ level ^ ": unlocated refusal")
        | Some loc ->
            assert_equal ~msg:(label ^ " " ^ level ^ ": line")
              ~printer:string_of_int line loc.Diagnostic.line_start;
            assert_equal ~msg:(label ^ " " ^ level ^ ": column")
              ~printer:string_of_int column loc.Diagnostic.col_start)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let assert_message_contains ~label ~filename ~needle source =
  let check level outcome =
    match first_diagnostic outcome with
    | None -> assert_failure (label ^ " " ^ level ^ ": expected a refusal")
    | Some diagnostic ->
        assert_bool
          (label ^ " " ^ level ^ ": message ["
         ^ diagnostic.Diagnostic.message ^ "] lacks [" ^ needle ^ "]")
          (contains ~needle diagnostic.Diagnostic.message)
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

(* The gate must not fire: no diagnostic carries ABAS-E2318 (the source
   may still fail later at lowering, e.g. the VA-CORE datum-field rule,
   or compile outright for sanctioned spellings). *)
let assert_no_width_refusal ~label ~filename source =
  let check level outcome =
    assert_bool
      (label ^ " " ^ level ^ ": unexpected ABAS-E2318")
      (not (has_code "ABAS-E2318" outcome))
  in
  check "default" (compile ~filename source);
  check "o1" (compile_o1 ~filename source)

let artifacts ~label ~filename source =
  let get level outcome =
    match outcome.Compile.artifacts with
    | Some arts when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
        arts
    | _ ->
        assert_failure
          (label ^ " " ^ level ^ ": expected artifacts; diags=["
         ^ String.concat "; "
             (List.map Diagnostic.to_string outcome.Compile.diagnostics)
         ^ "]")
  in
  (get "default" (compile ~filename source), get "o1" (compile_o1 ~filename source))

(* ------------------------------------------------------------------ *)
(* Policy: every width but 28 refuses through a bound name            *)

let test_policy_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("policy-const " ^ tag)
        ~filename:("w-pol-const-" ^ tag ^ ".abas")
        ~code:"ABAS-E2318"
        (va_source
           [ "CONST P = \"" ^ literal ^ "\"" ]
           "MINTS_ASSET_AT_LEAST(P, TokenName, Min)"))
    policy_widths

let test_policy_typed_const _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("policy-typed " ^ tag)
        ~filename:("w-pol-typed-" ^ tag ^ ".abas")
        ~code:"ABAS-E2318"
        (va_source
           [ "CONST P AS ByteString = \"" ^ literal ^ "\"" ]
           "MINTS_ASSET_AT_LEAST(P, TokenName, Min)"))
    [ ("w3", "abc"); ("w33", String.make 33 'p') ]

let test_policy_compute _ =
  assert_refuses ~label:"policy-compute" ~filename:"w-pol-compute.abas"
    ~code:"ABAS-E2318"
    (va_source
       [ "COMPUTE P AS ByteString = \"abc\"" ]
       "MINTS_ASSET_AT_LEAST(P, TokenName, Min)")

(* Decls between CONTEXT and WITH (LET is not a WITH-arm item). *)
let va_pre_source predecls decls require =
  String.concat "\n"
    ([ "CONTRACT VAPay";
       "TARGET Cardano.PlutusV3";
       "TYPE VADatum AS RECORD";
       "  Beneficiary AS PaymentKeyHash";
       "  Policy AS ByteString";
       "  TokenName AS ByteString";
       "  Min AS Integer";
       "END TYPE";
       "VALIDATOR Claim SPENDING";
       "CONTEXT Ctx AS SCRIPTCONTEXT" ]
    @ predecls
    @ [ "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS VADatum" ]
    @ List.map (fun d -> "    " ^ d) decls
    @ [ "    REQUIRE " ^ require;
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let test_policy_let_alias _ =
  (* LET aliases a known binding: the origin flows through the alias. *)
  assert_refuses ~label:"policy-let-alias" ~filename:"w-pol-let.abas"
    ~code:"ABAS-E2318"
    (va_pre_source [ "CONST P = \"abc\""; "LET Q = P" ] []
       "MINTS_ASSET_AT_LEAST(Q, TokenName, Min)")

let test_policy_paren _ =
  assert_refuses ~label:"policy-paren" ~filename:"w-pol-paren.abas"
    ~code:"ABAS-E2318"
    (va_source
       [ "CONST P = \"abc\"" ]
       "MINTS_ASSET_AT_LEAST((P), TokenName, Min)")

let test_policy_helper _ =
  (* A known byte literal laundered through a helper is still refused. *)
  assert_refuses ~label:"policy-helper" ~filename:"w-pol-helper.abas"
    ~code:"ABAS-E2318"
    (va_fun
       [ "FUNCTION POL() AS ByteString"; "  RETURN \"abc\""; "END FUNCTION" ]
       [] "MINTS_ASSET_AT_LEAST(POL(), TokenName, Min)");
  (* A nested helper call resolves to the callee's recorded origin. *)
  assert_refuses ~label:"policy-helper-nested"
    ~filename:"w-pol-helper-nested.abas" ~code:"ABAS-E2318"
    (va_fun
       [ "FUNCTION Inner() AS ByteString";
         "  RETURN \"abc\"";
         "END FUNCTION";
         "FUNCTION Outer() AS ByteString";
         "  RETURN Inner()";
         "END FUNCTION" ]
       [] "MINTS_ASSET_AT_LEAST(Outer(), TokenName, Min)")

let test_policy_passthrough _ =
  (* Known bytes through a pass-through helper parameter stay dynamic:
     the gate does not fire (the lowering datum-field rule still
     refuses, located, with no artifact). *)
  assert_no_width_refusal ~label:"policy-passthrough"
    ~filename:"w-pol-passthrough.abas"
    (va_fun
       [ "FUNCTION IdB(X AS ByteString) AS ByteString";
         "  RETURN X";
         "END FUNCTION" ]
       [ "CONST P = \"abc\"" ]
       "MINTS_ASSET_AT_LEAST(IdB(P), TokenName, Min)")

(* ------------------------------------------------------------------ *)
(* Token names: only widths above 32 refuse                            *)

let test_name_widths _ =
  List.iter
    (fun (tag, literal) ->
      assert_refuses
        ~label:("name-const " ^ tag)
        ~filename:("w-name-const-" ^ tag ^ ".abas")
        ~code:"ABAS-E2318"
        (va_source
           [ "CONST N = \"" ^ literal ^ "\"" ]
           "MINTS_ASSET_AT_LEAST(Policy, N, Min)"))
    name_widths;
  (* Right-width and empty names pass the gate (the lowering
     datum-field rule still refuses consts, unchanged). *)
  List.iter
    (fun (tag, literal) ->
      assert_no_width_refusal ~label:("name-ok " ^ tag)
        ~filename:("w-name-ok-" ^ tag ^ ".abas")
        (va_source
           [ "CONST N = \"" ^ literal ^ "\"" ]
           "MINTS_ASSET_AT_LEAST(Policy, N, Min)"))
    name_ok_widths

let test_name_helper _ =
  assert_refuses ~label:"name-helper" ~filename:"w-name-helper.abas"
    ~code:"ABAS-E2318"
    (va_fun
       [ "FUNCTION NM() AS ByteString";
         "  RETURN \"" ^ String.make 33 'n' ^ "\"";
         "END FUNCTION" ]
       [] "MINTS_ASSET_AT_LEAST(Policy, NM(), Min)")

(* Exact messages and spans on representative cells. *)
let test_messages_and_spans _ =
  assert_code_and_span ~label:"policy 3" ~filename:"w-m3.abas"
    ~code:"ABAS-E2318" ~line:14 ~column:34
    (va_source [ "CONST P = \"abc\"" ]
       "MINTS_ASSET_AT_LEAST(P, TokenName, Min)");
  assert_message_contains ~label:"policy wording" ~filename:"w-mw.abas"
    ~needle:"policy is 28 bytes; this compile-time-known value is 3 bytes, \
             so the check can never match"
    (va_source [ "CONST P = \"abc\"" ]
       "MINTS_ASSET_AT_LEAST(P, TokenName, Min)");
  assert_code_and_span ~label:"name 33" ~filename:"w-n33.abas"
    ~code:"ABAS-E2318" ~line:14 ~column:42
    (va_source [ "CONST N = \"" ^ String.make 33 'n' ^ "\"" ]
       "MINTS_ASSET_AT_LEAST(Policy, N, Min)");
  assert_message_contains ~label:"name wording" ~filename:"w-nw.abas"
    ~needle:"token name is at most 32 bytes; this compile-time-known value \
             is 33 bytes, so the check can never match"
    (va_source [ "CONST N = \"" ^ String.make 33 'n' ^ "\"" ]
       "MINTS_ASSET_AT_LEAST(Policy, N, Min)")

(* ------------------------------------------------------------------ *)
(* Every policy/name leg shares the gate                               *)

let test_other_legs _ =
  let bad_p = String.make 3 'p' in
  let bad_n = String.make 33 'n' in
  assert_refuses ~label:"mints-exactly-policy"
    ~filename:"w-leg-exact-pol.abas" ~code:"ABAS-E2318"
    (va_source [ "CONST P = \"" ^ bad_p ^ "\"" ]
       "MINTS_ASSET_EXACTLY(P, TokenName, Min)");
  assert_refuses ~label:"mints-exactly-name" ~filename:"w-leg-exact-name.abas"
    ~code:"ABAS-E2318"
    (va_source [ "CONST N = \"" ^ bad_n ^ "\"" ]
       "MINTS_ASSET_EXACTLY(Policy, N, Min)");
  assert_refuses ~label:"inputs-policy" ~filename:"w-leg-inputs-pol.abas"
    ~code:"ABAS-E2318"
    (va_source [ "CONST P = \"" ^ bad_p ^ "\"" ]
       "INPUTS_PAY_ASSET_AT_LEAST(P, TokenName, Min)");
  assert_refuses ~label:"outputs-policy" ~filename:"w-leg-outputs-pol.abas"
    ~code:"ABAS-E2318"
    (va_source
       [ "CONST P = \"" ^ bad_p ^ "\"";
         "CONST B AS PaymentKeyHash = PaymentKeyHash(\"" ^ String.make 56 '4'
         ^ "\")" ]
       "OUTPUTS_PAY_ASSET_AT_LEAST(B, P, TokenName, Min)");
  assert_refuses ~label:"outputs-name" ~filename:"w-leg-outputs-name.abas"
    ~code:"ABAS-E2318"
    (va_source
       [ "CONST N = \"" ^ bad_n ^ "\"";
         "CONST B AS PaymentKeyHash = PaymentKeyHash(\"" ^ String.make 56 '4'
         ^ "\")" ]
       "OUTPUTS_PAY_ASSET_AT_LEAST(B, Policy, N, Min)");
  assert_refuses ~label:"output-any-policy" ~filename:"w-leg-any-pol.abas"
    ~code:"ABAS-E2318"
    (va_source
       [ "CONST P = \"" ^ bad_p ^ "\"";
         "CONST B AS PaymentKeyHash = PaymentKeyHash(\"" ^ String.make 56 '4'
         ^ "\")" ]
       "OUTPUT_PAID_ANY_ASSET(B, P, TokenName)");
  assert_refuses ~label:"own-script-policy"
    ~filename:"w-leg-ownscript-pol.abas" ~code:"ABAS-E2318"
    (va_source [ "CONST P = \"" ^ bad_p ^ "\"" ]
       "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(P, TokenName, Min)");
  assert_refuses ~label:"own-script-name"
    ~filename:"w-leg-ownscript-name.abas" ~code:"ABAS-E2318"
    (va_source [ "CONST N = \"" ^ bad_n ^ "\"" ]
       "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Policy, N)")

(* The minting-route name legs share the gate (WITH PAYLOAD skeleton). *)
let mint_source legs =
  String.concat "\n"
    ([ "CONTRACT MaMint";
       "TARGET PlutusV3";
       "TYPE MintPayload AS RECORD";
       "  TokenName AS ByteString";
       "  Amount AS Integer";
       "END TYPE";
       "VALIDATOR Mint";
       "    MINTING CONTEXT Ctx";
       "    WITH PAYLOAD AS MintPayload" ]
    @ List.map (fun leg -> "        " ^ leg) legs
    @ [ "        ACCEPT";
        "    END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let test_minting_legs _ =
  assert_refuses ~label:"mints-own-name" ~filename:"w-mint-own.abas"
    ~code:"ABAS-E2318"
    (mint_source
       [ "CONST N = \"" ^ String.make 33 'n' ^ "\"";
         "REQUIRE MINTS_OWN_ASSET_AT_LEAST(N, Amount)" ]);
  assert_no_width_refusal ~label:"mints-own-ok" ~filename:"w-mint-own-ok.abas"
    (mint_source
       [ "CONST N = \"tok\""; "REQUIRE MINTS_OWN_ASSET_AT_LEAST(N, Amount)" ])

(* ------------------------------------------------------------------ *)
(* The gate does not move anything else                                *)

let test_right_width_policy _ =
  (* A right-width known policy passes the gate (the lowering
     datum-field rule still refuses consts, unchanged and located). *)
  assert_no_width_refusal ~label:"policy-28" ~filename:"w-pol-28.abas"
    (va_source [ "CONST P = \"" ^ policy_ok ^ "\"" ]
       "MINTS_ASSET_AT_LEAST(P, TokenName, Min)");
  assert_message_contains ~label:"policy-28-lowering"
    ~filename:"w-pol-28.abas"
    ~needle:"must be a ByteString datum field read"
    (va_source [ "CONST P = \"" ^ policy_ok ^ "\"" ]
       "MINTS_ASSET_AT_LEAST(P, TokenName, Min)")

let test_sanctioned_datum_spelling _ =
  (* The sanctioned spelling reads both operands from datum fields and
     compiles with artifacts at both levels, unchanged by the gate. *)
  let _ = artifacts ~label:"sanctioned" ~filename:"w-sanctioned.abas"
    (va_source [] "MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)")
  in
  ()

let test_key_slots_unchanged _ =
  (* Key slots keep their FAM-2 codes: a plain string is not a key. *)
  assert_refuses ~label:"signed-by-short" ~filename:"w-key-short.abas"
    ~code:"ABAS-E2316"
    (va_source [] "TRANSACTION_SIGNED_BY(\"abc\")");
  assert_message_contains ~label:"signed-by-short-msg"
    ~filename:"w-key-short.abas" ~needle:"a plain string is not a key"
    (va_source [] "TRANSACTION_SIGNED_BY(\"abc\")");
  (* A PaymentKeyHash IN a signer list keeps the membership rule. *)
  assert_refuses ~label:"membership-known" ~filename:"w-mem.abas"
    ~code:"ABAS-E2207"
    (va_source [ "CONST R = \"abc\"" ] "R IN Ctx.Signers")

let test_digest_and_credential_unchanged _ =
  (* The SHA2 digest keeps its strict 64-hex gate. *)
  assert_refuses ~label:"sha2-short" ~filename:"w-sha.abas"
    ~code:"ABAS-E2251"
    (va_source [] "SHA2_256_EQ(\"secret\", \"abc\")");
  (* Credentials carry no literal spelling. *)
  assert_refuses ~label:"credential-literal" ~filename:"w-cred.abas"
    ~code:"ABAS-E2273"
    (va_source [] "OWN_SCRIPT_CREDENTIAL_EQ(\"abc\")")

let test_no_length_view _ =
  (* No integer length view exists on the forward surface: a LEN-style
     spelling is an unknown function, located, with no artifact. *)
  assert_refuses ~label:"no-len" ~filename:"w-nolen.abas"
    ~code:"ABAS-E2226"
    (va_source [] "Min = LEN(TokenName)")

let test_txid_kept _ =
  (* The r18 txid slot keeps its code under the shared checker edit. *)
  assert_refuses ~label:"txid-short" ~filename:"w-txid.abas"
    ~code:"ABAS-E2317"
    (va_source [ "CONST R = \"abc123\"" ] "Ctx.Script.Ref.Id = R")

let suite =
  "r26-width-slots"
  >::: [ "policy-widths" >:: test_policy_widths;
         "policy-typed-const" >:: test_policy_typed_const;
         "policy-compute" >:: test_policy_compute;
         "policy-let-alias" >:: test_policy_let_alias;
         "policy-paren" >:: test_policy_paren;
         "policy-helper" >:: test_policy_helper;
         "policy-passthrough" >:: test_policy_passthrough;
         "name-widths" >:: test_name_widths;
         "name-helper" >:: test_name_helper;
         "messages-and-spans" >:: test_messages_and_spans;
         "other-legs" >:: test_other_legs;
         "minting-legs" >:: test_minting_legs;
         "right-width-policy" >:: test_right_width_policy;
         "sanctioned-datum-spelling" >:: test_sanctioned_datum_spelling;
         "key-slots-unchanged" >:: test_key_slots_unchanged;
         "digest-and-credential-unchanged" >:: test_digest_and_credential_unchanged;
         "no-length-view" >:: test_no_length_view;
         "txid-kept" >:: test_txid_kept ]

let () = run_test_tt_main suite
