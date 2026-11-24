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

(* ------------------------------------------------------------------ *)
(* Value proofs: the sanctioned (datum-field) spelling is untouched   *)
(* by the gate — same artifacts, same verdicts, default and -O1,      *)
(* in-process and through the approved pluc binary.                    *)

module P = Cabol_common.Plutus_v3
module Sc = Cabol_kernel.Sc_fixture

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

let v_policy = String.make 28 'V'
let v_token = "gold"
let v_beneficiary = String.make 28 'B'

let v_datum ~min = d_constr 0 [ d_b v_beneficiary; d_b v_policy; d_b v_token; d_i min ]

let v_spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let v_base_context =
  Fx.to_script_context_data ~signatories:[ v_beneficiary ] ~validity_lower:0
    (Fx.Spending
       { tx_id = "v-width-slot";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let v_with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; v_spending_script_info d ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let v_with_mint value ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields)
        when Z.equal t (Z.of_int P.TxInfo.constr_tag) && List.length fields = 16 ->
          let fields' =
            List.mapi
              (fun i f -> if i = P.TxInfo.mint then value else f)
              fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let v_mints_arts =
  artifacts ~label:"v-mints" ~filename:"w-v-mints.abas"
    (va_source [] "MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)")

let assert_eval_accept ~label (arts, arts_o1) data =
  let check level artifact =
    assert_bool (label ^ " " ^ level ^ ": expected accept")
      (Eval.is_unit_success (Eval.evaluate_validator_with_data artifact data))
  in
  check "default" arts;
  check "o1" arts_o1

let assert_eval_reject ~label (arts, arts_o1) data =
  let check level artifact =
    assert_bool (label ^ " " ^ level ^ ": expected reject")
      (Eval.is_failure (Eval.evaluate_validator_with_data artifact data))
  in
  check "default" arts;
  check "o1" arts_o1

let test_sanctioned_values _ =
  let minted = Sc.data_mint_value [ (v_policy, [ (v_token, 9) ]) ] in
  let ctx ~min ~mint =
    v_base_context |> v_with_datum (v_datum ~min) |> v_with_mint mint
  in
  assert_eval_accept ~label:"mints 9>=5" v_mints_arts
    (ctx ~min:5 ~mint:minted);
  assert_eval_reject ~label:"mints 9>=10" v_mints_arts
    (ctx ~min:10 ~mint:minted);
  assert_eval_reject ~label:"mints absent fails positive bound" v_mints_arts
    (ctx ~min:1 ~mint:(U.Map []))

let pluc_bin = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let write_temp_file ~suffix text =
  let path = Filename.temp_file "r26-width-slots" suffix in
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text);
  path

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) ->
      Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr");
      ("(list", "(List");
      ("(map", "(Map");
      ("(i", "(I");
      ("(b", "(B") ]

let run_pluc uplc_text data =
  let uplc_path = write_temp_file ~suffix:".uplc" uplc_text in
  let out_path = Filename.temp_file "r26-pluc" ".stdout" in
  let err_path = Filename.temp_file "r26-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let pid =
        Unix.create_process pluc_bin
          [| pluc_bin; "--costs-stdout"; "--timeout"; "25"; uplc_path;
             "--arg"; data_text data |]
          Unix.stdin out_fd err_fd
      in
      (try Unix.close out_fd with Unix.Unix_error _ -> ());
      (try Unix.close err_fd with Unix.Unix_error _ -> ());
      let _, status = Unix.waitpid [] pid in
      let read path =
        let ic = open_in_bin path in
        Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
            really_input_string ic (in_channel_length ic))
      in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read out_path, read err_path))

let assert_pluc_accept ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  assert_bool
    (label ^ ": pluc expected accept, got exit " ^ string_of_int code
   ^ " out=[" ^ stdout ^ "] err=[" ^ stderr ^ "]")
    (code = 0 && contains ~needle:"(con unit ())" stdout)

let assert_pluc_reject ~label uplc_text data =
  let code, stdout, stderr = run_pluc uplc_text data in
  let blob = stdout ^ "\n" ^ stderr in
  assert_bool
    (label ^ ": pluc expected reject, got exit " ^ string_of_int code
   ^ " out=[" ^ stdout ^ "] err=[" ^ stderr ^ "]")
    (code <> 0
    && (contains ~needle:"Encountered error term" blob
       || contains ~needle:"Type mismatch:" blob
       || contains ~needle:"Evaluation error:" blob))

let test_sanctioned_pluc _ =
  let uplc_default = (fst v_mints_arts).Arts.uplc_text in
  let uplc_o1 = (snd v_mints_arts).Arts.uplc_text in
  let minted = Sc.data_mint_value [ (v_policy, [ (v_token, 9) ]) ] in
  let ctx ~min ~mint =
    v_base_context |> v_with_datum (v_datum ~min) |> v_with_mint mint
  in
  List.iter
    (fun (level, uplc) ->
      assert_pluc_accept ~label:("pluc mints 9>=5 " ^ level) uplc
        (ctx ~min:5 ~mint:minted);
      assert_pluc_reject ~label:("pluc mints 9>=10 " ^ level) uplc
        (ctx ~min:10 ~mint:minted);
      assert_pluc_reject ~label:("pluc mints absent " ^ level) uplc
        (ctx ~min:1 ~mint:(U.Map [])))
    [ ("default", uplc_default); ("o1", uplc_o1) ]

(* ------------------------------------------------------------------ *)
(* Lane 99 r29 B2: a --params-supplied SHA2_256_EQ digest takes the    *)
(* exactly-32 gate at sidecar bind time (located BE-PARAM-TYPE,       *)
(* default and -O1, with no artifact). Direct references, LET aliases *)
(* and helper-indirected uses are gated; the preimage slot is not. A  *)
(* right-width digest compiles and its applied instance keeps the     *)
(* hashlock verdicts, in-process and through the approved pluc.       *)

(* CONTRACT-surface hashlock with declared parameters (the r27 B2
   reproducer spelling). *)
let hp_source funs params decls require =
  String.concat "\n"
    ([ "CONTRACT HP";
       "TARGET PlutusV3";
       "TYPE VADatum AS RECORD";
       "  Beneficiary AS PaymentKeyHash";
       "  Secret AS ByteString";
       "END TYPE" ]
    @ funs
    @ [ "VALIDATOR Claim"; "  SPENDING CONTEXT Ctx" ]
    @ List.map (fun p -> "  " ^ p) params
    @ [ "  WITH DATUM AS VADatum" ]
    @ List.map (fun d -> "    " ^ d) decls
    @ [ "    REQUIRE " ^ require;
        "    ACCEPT";
        "  END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let hp_params = [ "PARAMETER Digest AS ByteString" ]
let hp_require_direct = "SHA2_256_EQ(Secret, Digest)"

(* Sidecar Data CBOR hex: short digest, long digest, sha256("hello"). *)
let hex_digest_3 = "43010203"
let hex_digest_33 = "5821" ^ String.make 66 '7'
let hex_digest_hello =
  "58202cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"

let sidecar_json entries =
  "{ \"params\": ["
  ^ String.concat ", "
      (List.map
         (fun (name, hex) ->
           Printf.sprintf "{ \"name\": \"%s\", \"data\": \"%s\" }" name hex)
         entries)
  ^ "] }"

let compile_params ~filename ~o1 source entries =
  let path = write_temp_file ~suffix:".json" (sidecar_json entries) in
  let level = if o1 then Some Cabol_common.Optimization_level.O1 else None in
  Cli.compile_source_with ?requested_optimization:level
    ~script_params_path:path ~filename source

let assert_params_refuses ~label ~filename ~code source entries =
  List.iter
    (fun o1 ->
      let level = if o1 then "o1" else "default" in
      let outcome = compile_params ~filename ~o1 source entries in
      assert_equal ~msg:(label ^ " " ^ level ^ ": code")
        ~printer:(fun x -> x) code
        (match first_code outcome with
        | Some found -> found
        | None -> "COMPILED");
      assert_bool
        (label ^ " " ^ level ^ ": expected no artifact")
        (outcome.Compile.artifacts = None))
    [ false; true ]

let test_params_digest_width_refused _ =
  let source = hp_source [] hp_params [] hp_require_direct in
  assert_params_refuses ~label:"digest-3" ~filename:"w-digest-3.abas"
    ~code:"BE-PARAM-TYPE" source [ ("Digest", hex_digest_3) ];
  assert_params_refuses ~label:"digest-33" ~filename:"w-digest-33.abas"
    ~code:"BE-PARAM-TYPE" source [ ("Digest", hex_digest_33) ];
  (* The refusal names the digest slot. *)
  (match
     (compile_params ~filename:"w-digest-3.abas" ~o1:false source
        [ ("Digest", hex_digest_3) ])
       .Compile.diagnostics
   with
  | diagnostic :: _ ->
      assert_bool
        "digest-message: refusal names the SHA2_256_EQ digest slot"
        (contains ~needle:"SHA2_256_EQ digest"
           diagnostic.Diagnostic.message)
  | [] -> assert_failure "digest-message: expected a refusal")

let test_params_digest_alias_refused _ =
  (* A LET-aliased digest parameter is still a digest-slot use. *)
  assert_params_refuses ~label:"digest-alias"
    ~filename:"w-digest-alias.abas" ~code:"BE-PARAM-TYPE"
    (hp_source [] hp_params [ "LET D = Digest" ] "SHA2_256_EQ(Secret, D)")
    [ ("Digest", hex_digest_3) ]

let test_params_digest_helper_refused _ =
  (* A digest parameter passed through a helper is still a digest-slot
     use (the CLI scans the helper-inlined body). *)
  assert_params_refuses ~label:"digest-helper"
    ~filename:"w-digest-helper.abas" ~code:"BE-PARAM-TYPE"
    (hp_source
       [ "FUNCTION CheckH(S AS ByteString, X AS ByteString) AS Boolean";
         "  RETURN SHA2_256_EQ(S, X)";
         "END FUNCTION" ]
       hp_params [] "CheckH(Secret, Digest)")
    [ ("Digest", hex_digest_3) ]

let test_params_preimage_ungated _ =
  (* A short preimage is meaningful (it just hashes): only the digest
     slot is gated, so a 3-byte preimage with a 32-byte digest
     compiles. *)
  let source =
    hp_source []
      [ "PARAMETER Note AS ByteString"; "PARAMETER Digest AS ByteString" ]
      []
      "SHA2_256_EQ(Note, Digest)"
  in
  List.iter
    (fun o1 ->
      let level = if o1 then "o1" else "default" in
      let outcome =
        compile_params ~filename:"w-note-ungated.abas" ~o1 source
          [ ("Note", hex_digest_3); ("Digest", hex_digest_hello) ]
      in
      assert_bool
        (level ^ ": short preimage with 32-byte digest compiles")
        (not (Diagnostic.has_error outcome.Compile.diagnostics)))
    [ false; true ]

let h_beneficiary = String.make 28 'H'
let h_datum secret = d_constr 0 [ d_b h_beneficiary; d_b secret ]
let h_ctx secret = v_base_context |> v_with_datum (h_datum secret)

let test_params_digest_right_width _ =
  (* A 32-byte digest sidecar compiles and the applied instance keeps
     the hashlock verdicts: "hello" accepts, anything else rejects. *)
  let source = hp_source [] hp_params [] hp_require_direct in
  let entries = [ ("Digest", hex_digest_hello) ] in
  List.iter
    (fun (level, o1) ->
      let outcome =
        compile_params ~filename:"w-digest-32.abas" ~o1 source entries
      in
      let arts =
        match outcome.Compile.artifacts with
        | Some arts
          when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
            arts
        | _ ->
            assert_failure
              (level ^ ": 32-byte digest sidecar must compile; diags=["
             ^ String.concat "; "
                 (List.map Diagnostic.to_string
                    outcome.Compile.diagnostics)
             ^ "]")
      in
      assert_bool
        (level ^ ": hello accepts")
        (Eval.is_unit_success
           (Eval.evaluate_validator_with_data arts (h_ctx "hello")));
      assert_bool
        (level ^ ": bye rejects")
        (not
           (Eval.is_unit_success
              (Eval.evaluate_validator_with_data arts (h_ctx "bye"))));
      assert_pluc_accept
        ~label:("pluc hello " ^ level)
        arts.Arts.uplc_text (h_ctx "hello");
      assert_pluc_reject
        ~label:("pluc bye " ^ level)
        arts.Arts.uplc_text (h_ctx "bye"))
    [ ("default", false); ("o1", true) ]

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
         "txid-kept" >:: test_txid_kept;
         "params-digest-width-refused" >:: test_params_digest_width_refused;
         "params-digest-alias-refused" >:: test_params_digest_alias_refused;
         "params-digest-helper-refused" >:: test_params_digest_helper_refused;
         "params-preimage-ungated" >:: test_params_preimage_ungated;
         "params-digest-right-width" >:: test_params_digest_right_width;
         "sanctioned-values" >:: test_sanctioned_values;
         "sanctioned-pluc" >:: test_sanctioned_pluc ]

let () = run_test_tt_main suite
