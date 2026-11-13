(* Gap-closure 2026-10-03 lane V-A: typed multi-asset value predicates
   (WO-VA). Value-level tests through the real compiler — no structural
   smoke:

   - parse-positive: the canonical parse route accepts each predicate on the
     CONTRACT/TARGET/VALIDATOR skeleton (the parse route always accepted any
     callee syntactically; the check route is where these forms became
     sanctioned, so check-positive is asserted per predicate too).
   - semantic: compile_source → reference CEK over concrete ScriptContext
     Data (chain-shaped TxOut/TxInInfo/Map Values), accept and reject sides.
   - located diagnostics: exact error code + parser position (1-based
     line/column, as the parser reports them) for wrong arity, wrong operand
     type, string-literal policy/name, and negative literal bounds.
   - mixing a lane-V-A leg with an older CONTEXT leg fails closed with the
     CONTEXT route's located diagnostic. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Parser = Cabol_adabasic.Syntax_parser
module Syntax = Cabol_adabasic.Syntax
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let beneficiary = String.make 28 'B'
let other_party = String.make 28 'O'
let policy_id = String.make 28 'P'
let token_name = "gold"

(* The 56-hex literal spelling of [beneficiary] (0x42 repeated). *)
let beneficiary_hex = String.concat "" (List.init 28 (fun _ -> "42"))

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

let source_lines require_line =
  String.concat "\n"
    [ "CONTRACT VAPay";                    (*  1 *)
      "TARGET Cardano.PlutusV3";           (*  2 *)
      "TYPE VADatum AS RECORD";            (*  3 *)
      "  Beneficiary AS PaymentKeyHash";   (*  4 *)
      "  Policy AS ByteString";            (*  5 *)
      "  TokenName AS ByteString";         (*  6 *)
      "  Min AS Integer";                  (*  7 *)
      "END TYPE";                          (*  8 *)
      "VALIDATOR Claim SPENDING";          (*  9 *)
      "CONTEXT Ctx AS SCRIPTCONTEXT";      (* 10 *)
      "WITH Ctx.SCRIPT AS SPENDING";       (* 11 *)
      "  WITH DATUM AS VADatum";           (* 12 *)
      require_line;                        (* 13 *)
      "    ACCEPT";                        (* 14 *)
      "  END WITH";                        (* 15 *)
      "END WITH";                          (* 16 *)
      "END VALIDATOR";                     (* 17 *)
      "END CONTRACT";                      (* 18 *)
      "" ]

let source require_line = source_lines require_line
let require_line predicate = "    REQUIRE " ^ predicate

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)
let d_nothing = d_constr P.Maybe.nothing_tag []
let d_no_output_datum = d_constr P.OutputDatum.no_datum_tag []

(* Chain-shaped Map Value: (policy, name, qty) entries plus the ADA entry. *)
let d_value ~lovelace assets =
  let ada_entry = (d_b "", U.Map [ (d_b "", d_i lovelace) ]) in
  let asset_entries =
    List.map (fun (p, n, q) -> (d_b p, U.Map [ (d_b n, d_i q) ])) assets
  in
  U.Map (ada_entry :: asset_entries)

(* TxOut = Constr 0 [Address, Value, OutputDatum, Maybe Script]. *)
let d_txout ~pkh ~lovelace assets =
  d_constr P.TxOut.constr_tag
    [ Sc.data_ledger_address ~pkh;
      d_value ~lovelace assets;
      d_no_output_datum;
      d_nothing ]

(* TxInInfo = Constr 0 [TxOutRef, TxOut]. *)
let d_txin ~lovelace assets =
  d_constr 0
    [ d_constr 0 [ d_b "va-tx-id"; d_i 0 ]; d_txout ~pkh:"in" ~lovelace assets ]

let datum ~ben ~min =
  d_constr 0 [ d_b ben; d_b policy_id; d_b token_name; d_i min ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = "va-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* Patch ScriptInfo's Just-datum (context last, for |> pipelines). *)
let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* Patch one TxInfo field (Conway layout, 16 fields). *)
let with_txinfo_field index value ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when Z.equal t (Z.of_int P.TxInfo.constr_tag)
                                 && List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = index then value else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs ctx =
  with_txinfo_field P.TxInfo.outputs (U.DataList outputs) ctx

let with_inputs inputs ctx =
  with_txinfo_field P.TxInfo.inputs (U.DataList inputs) ctx

let with_mint value ctx = with_txinfo_field P.TxInfo.mint value ctx

let compile_artifacts ~label source =
  let outcome = Canonical.compile_source ~filename:"va_value.abas" source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  assert_bool (label ^ ": expected accept")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_reject ~label arts ctx =
  assert_bool (label ^ ": expected reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx))

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (WO-VA definition of done (a))                 *)

let test_parse_positive _ =
  List.iter
    (fun predicate ->
      let src = source (require_line predicate) in
      match Parser.parse ~filename:"va_value.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "parse rejected %s: %s" predicate
               (Syntax.error_to_string error))
      | Ok program ->
          assert_equal ~printer:string_of_int 1
            (List.length program.validators))
    [ "OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)";
      "INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName, Min)";
      "MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)";
      "OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy, TokenName)" ]

let test_check_positive_and_route _ =
  (* check accepts each predicate and the canonical dispatch routes the body
     to the lane V-A residual (a real, non-empty UPLC artifact). *)
  List.iter
    (fun predicate ->
      let arts =
        compile_artifacts ~label:predicate (source (require_line predicate))
      in
      assert_bool (predicate ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ "OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)";
      "INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName, Min)";
      "MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)";
      "OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy, TokenName)" ]

(* ------------------------------------------------------------------ *)
(* Semantics: OUTPUTS_PAY_ASSET_AT_LEAST                               *)

let outputs_context ~min ~outputs =
  base_context ~signatories:[ beneficiary ]
  |> with_datum (datum ~ben:beneficiary ~min)
  |> with_outputs outputs

let test_outputs_pay_asset_semantics _ =
  let arts =
    compile_artifacts ~label:"outputs"
      (source
         (require_line
            "OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)"))
  in
  (* Two outputs to the beneficiary: 3 + 2 = 5 of (policy, token). *)
  let both =
    [ d_txout ~pkh:beneficiary ~lovelace:2_000_000
        [ (policy_id, token_name, 3) ];
      d_txout ~pkh:beneficiary ~lovelace:1_000_000
        [ (policy_id, token_name, 2) ] ]
  in
  assert_accept ~label:"outputs 5>=5" arts (outputs_context ~min:5 ~outputs:both);
  assert_reject ~label:"outputs 5>=6" arts (outputs_context ~min:6 ~outputs:both);
  (* An output to another party carrying the asset does not count. *)
  assert_reject ~label:"outputs other-party assets do not count" arts
    (outputs_context ~min:1
       ~outputs:
         [ d_txout ~pkh:other_party ~lovelace:1_000_000
             [ (policy_id, token_name, 100) ] ]);
  (* A script-credential output cannot match a pubkey beneficiary. *)
  let script_cred =
    d_constr P.TxOut.constr_tag
      [ Sc.data_ledger_script_address ~script_hash:"scripthash";
        d_value ~lovelace:1_000_000 [ (policy_id, token_name, 9) ];
        d_no_output_datum;
        d_nothing ]
  in
  assert_reject ~label:"outputs script-credential outputs do not count" arts
    (outputs_context ~min:1 ~outputs:[ script_cred ]);
  (* Absent asset is quantity 0: bound 0 accepts, positive bound rejects. *)
  let no_assets = [ d_txout ~pkh:beneficiary ~lovelace:2_000_000 [] ] in
  assert_accept ~label:"outputs absent asset satisfies bound 0" arts
    (outputs_context ~min:0 ~outputs:no_assets);
  assert_reject ~label:"outputs absent asset fails positive bound" arts
    (outputs_context ~min:1 ~outputs:no_assets);
  (* A different token under the same policy does not count. *)
  assert_reject ~label:"outputs wrong token name does not count" arts
    (outputs_context ~min:1
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:1_000_000
             [ (policy_id, "silver", 50) ] ])

let test_outputs_pay_asset_literal_operands _ =
  (* A 56-hex keyhash literal at the beneficiary position (SIGNER_PRESENT
     precedent) and an integer literal bound. *)
  let arts =
    compile_artifacts ~label:"outputs-literal"
      (source
         (require_line
            (Printf.sprintf
               "OUTPUTS_PAY_ASSET_AT_LEAST(PaymentKeyHash(\"%s\"), Policy, TokenName, 2)"
               beneficiary_hex)))
  in
  let ctx =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:other_party ~min:0)
    |> with_outputs
         [ d_txout ~pkh:beneficiary ~lovelace:1_000_000
             [ (policy_id, token_name, 2) ] ]
  in
  assert_accept ~label:"outputs literal beneficiary + literal bound" arts ctx

(* ------------------------------------------------------------------ *)
(* Semantics: INPUTS_PAY_ASSET_AT_LEAST                                *)

let test_inputs_pay_asset_semantics _ =
  let arts =
    compile_artifacts ~label:"inputs"
      (source
         (require_line "INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName, Min)"))
  in
  let ctx ~min ~inputs =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min)
    |> with_inputs inputs
  in
  let seven =
    [ d_txin ~lovelace:1_000_000 [ (policy_id, token_name, 4) ];
      d_txin ~lovelace:1_000_000 [ (policy_id, token_name, 3) ] ]
  in
  assert_accept ~label:"inputs 7>=5" arts (ctx ~min:5 ~inputs:seven);
  assert_reject ~label:"inputs 7>=8" arts (ctx ~min:8 ~inputs:seven);
  assert_reject ~label:"inputs absent asset fails positive bound" arts
    (ctx ~min:1 ~inputs:[ d_txin ~lovelace:1_000_000 [] ])

(* ------------------------------------------------------------------ *)
(* Semantics: MINTS_ASSET_AT_LEAST                                     *)

let test_mints_asset_semantics _ =
  let arts =
    compile_artifacts ~label:"mints"
      (source (require_line "MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)"))
  in
  let ctx ~min ~mint =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min)
    |> with_mint mint
  in
  let minted = Sc.data_mint_value [ (policy_id, [ (token_name, 9) ]) ] in
  assert_accept ~label:"mints 9>=5" arts (ctx ~min:5 ~mint:minted);
  assert_reject ~label:"mints 9>=10" arts (ctx ~min:10 ~mint:minted);
  (* Spending-context view: the empty mint Value is zero of everything. *)
  assert_accept ~label:"mints absent satisfies bound 0" arts
    (ctx ~min:0 ~mint:(U.Map []));
  assert_reject ~label:"mints absent fails positive bound" arts
    (ctx ~min:1 ~mint:(U.Map []));
  (* A burning entry (negative quantity) fails a positive bound. *)
  let burned = Sc.data_mint_value [ (policy_id, [ (token_name, -3) ]) ] in
  assert_reject ~label:"mints burned quantity fails positive bound" arts
    (ctx ~min:1 ~mint:burned)

(* ------------------------------------------------------------------ *)
(* Semantics: OUTPUT_PAID_ANY_ASSET                                    *)

let test_output_paid_any_asset_semantics _ =
  let arts =
    compile_artifacts ~label:"presence"
      (source
         (require_line "OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy, TokenName)"))
  in
  let ctx ~outputs =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min:0)
    |> with_outputs outputs
  in
  (* Any nonzero quantity at the beneficiary's output succeeds. *)
  assert_accept ~label:"presence any qty>=1" arts
    (ctx
       ~outputs:
         [ d_txout ~pkh:other_party ~lovelace:1_000_000 [];
           d_txout ~pkh:beneficiary ~lovelace:1_000_000
             [ (policy_id, token_name, 1) ] ]);
  (* Zero quantity is not "any". *)
  assert_reject ~label:"presence zero qty fails" arts
    (ctx
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:1_000_000
             [ (policy_id, token_name, 0) ] ]);
  (* No output to the beneficiary at all. *)
  assert_reject ~label:"presence no beneficiary output fails" arts
    (ctx
       ~outputs:
         [ d_txout ~pkh:other_party ~lovelace:1_000_000
             [ (policy_id, token_name, 50) ] ])

(* ------------------------------------------------------------------ *)
(* Multiple lane-V-A legs compose in source order                      *)

let test_multiple_value_legs_compose _ =
  let lines =
    String.split_on_char '\n'
      (source_lines "    REQUIRE MINTS_ASSET_AT_LEAST(Policy, TokenName, Min)")
  in
  let rec insert acc = function
    | "    ACCEPT" :: tail ->
        List.rev_append
          acc
          ([ "    REQUIRE OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy, TokenName)";
             "    ACCEPT" ]
          @ tail)
    | line :: rest -> insert (line :: acc) rest
    | [] -> assert_failure "unexpected source shape"
  in
  let src = String.concat "\n" (insert [] lines) in
  let arts = compile_artifacts ~label:"two legs" src in
  let build ~min ~mint_qty ~presence_output =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min)
    |> with_mint (Sc.data_mint_value [ (policy_id, [ (token_name, mint_qty) ]) ])
    |> with_outputs [ presence_output ]
  in
  assert_accept ~label:"two legs both satisfied" arts
    (build ~min:5 ~mint_qty:9
       ~presence_output:
         (d_txout ~pkh:beneficiary ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ]));
  assert_reject ~label:"two legs second unsatisfied" arts
    (build ~min:5 ~mint_qty:9
       ~presence_output:(d_txout ~pkh:other_party ~lovelace:1_000_000 []));
  assert_reject ~label:"two legs first unsatisfied" arts
    (build ~min:5 ~mint_qty:4
       ~presence_output:
         (d_txout ~pkh:beneficiary ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ]))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-VA definition of done (c))                  *)

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_error ~label source =
  let outcome = Canonical.compile_source ~filename:"va_value.abas" source in
  if
    (match outcome.Compile.artifacts with
     | Some _ when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
         false
     | _ -> true)
  then
    match
      List.find_opt
        (fun (d : Diagnostic.t) -> Diagnostic.has_error [ d ])
        outcome.Compile.diagnostics
    with
    | Some d -> (d, diagnostic_text outcome)
    | None -> assert_failure (label ^ ": expected an Error diagnostic")
  else assert_failure (label ^ ": expected a compile error")

let assert_code_and_position ~label ~code ~line ~column (d, text) =
  assert_bool
    (Printf.sprintf "%s: expected code %s, got [%s]" label code text)
    (contains ~needle:code text);
  match d.Diagnostic.primary with
  | None -> assert_failure (label ^ ": expected a located diagnostic")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
        loc.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
        loc.Diagnostic.col_start

(* The skeleton's REQUIRE line is physical line 13; "    REQUIRE " is 12
   characters, so a callee starts at column 13 (1-based parser columns). *)
let test_diagnostics _ =
  (* Wrong arity rejects with the per-predicate arity code at the call. *)
  assert_code_and_position ~label:"outputs arity" ~code:"ABAS-E2253" ~line:13
    ~column:13
    (compile_error ~label:"outputs arity"
       (source
          "    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName)"));
  assert_code_and_position ~label:"inputs arity" ~code:"ABAS-E2258" ~line:13
    ~column:13
    (compile_error ~label:"inputs arity"
       (source "    REQUIRE INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName)"));
  assert_code_and_position ~label:"mints arity" ~code:"ABAS-E2259" ~line:13
    ~column:13
    (compile_error ~label:"mints arity"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(Policy, TokenName, Min, Min)"));
  assert_code_and_position ~label:"presence arity" ~code:"ABAS-E2260" ~line:13
    ~column:13
    (compile_error ~label:"presence arity"
       (source "    REQUIRE OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy)"));
  (* Wrong operand types reject at the operand's own position.
     OUTPUTS_PAY_ASSET_AT_LEAST( : cols 13-38 callee, 39 "(", 40 first arg. *)
  assert_code_and_position ~label:"beneficiary type" ~code:"ABAS-E2254"
    ~line:13 ~column:40
    (compile_error ~label:"beneficiary type"
       (source
          "    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Min, Policy, TokenName, Min)"));
  (* MINTS_ASSET_AT_LEAST( : cols 13-32 callee, 33 "(", 34/42/53 args. *)
  assert_code_and_position ~label:"policy type" ~code:"ABAS-E2255" ~line:13
    ~column:34
    (compile_error ~label:"policy type"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(Min, TokenName, Min)"));
  assert_code_and_position ~label:"name type" ~code:"ABAS-E2256" ~line:13
    ~column:42
    (compile_error ~label:"name type"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(Policy, Min, Min)"));
  assert_code_and_position ~label:"bound type" ~code:"ABAS-E2257" ~line:13
    ~column:53
    (compile_error ~label:"bound type"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(Policy, TokenName, Policy)"));
  (* String literals carry no policy/name spelling (ABA-16, FAM-2). *)
  assert_code_and_position ~label:"policy literal" ~code:"ABAS-E2255" ~line:13
    ~column:34
    (compile_error ~label:"policy literal"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(\"policy\", TokenName, Min)"));
  (* A negative literal bound is trivially true and rejected (ABAS-E2261). *)
  assert_code_and_position ~label:"negative bound" ~code:"ABAS-E2261" ~line:13
    ~column:53
    (compile_error ~label:"negative bound"
       (source "    REQUIRE MINTS_ASSET_AT_LEAST(Policy, TokenName, -1)"))

let test_mixed_body_fails_closed _ =
  (* A lane-V-A leg next to an older CONTEXT leg does not silently compile:
     the CONTEXT residual route owns the body and refuses the unknown leg,
     located at that leg. *)
  let src =
    String.concat "\n"
      [ "CONTRACT VAPay";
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
        "  WITH DATUM AS VADatum";
        "    REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)";
        "    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let outcome = Canonical.compile_source ~filename:"va_mixed.abas" src in
  let text = diagnostic_text outcome in
  assert_bool ("mixed body must not compile: " ^ text)
    (outcome.Compile.artifacts = None
    || Diagnostic.has_error outcome.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "mixed body must name the refused leg: %s" text)
    (contains ~needle:"unsupported REQUIRE in CONTEXT validator" text)

(* ------------------------------------------------------------------ *)
(* R4MV: MINTS_ASSET_EXACTLY — the exact-quantity spending-side mint    *)
(* read (the equality twin of the at-least family).  A negative literal *)
(* quantity is LEGAL here: an exact -1 is the burn census the at-least  *)
(* family cannot state (its negative-bound rejection guards only the    *)
(* trivially-true `>=`).                                                *)

let test_r4mv_mints_exactly_parse_and_check _ =
  List.iter
    (fun predicate ->
      let src = source (require_line predicate) in
      match Parser.parse ~filename:"va_value.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "parse rejected %s: %s" predicate
               (Syntax.error_to_string error))
      | Ok program ->
          assert_equal ~printer:string_of_int 1
            (List.length program.validators);
          let arts =
            compile_artifacts ~label:predicate
              (source (require_line predicate))
          in
          assert_bool (predicate ^ ": expected a non-empty UPLC artifact")
            (String.length arts.Arts.uplc_text > 0))
    [ "MINTS_ASSET_EXACTLY(Policy, TokenName, Min)";
      "MINTS_ASSET_EXACTLY(Policy, TokenName, -1)";
      "MINTS_ASSET_EXACTLY(Policy, TokenName, 2)" ]

let test_r4mv_mints_exactly_semantics _ =
  let arts =
    compile_artifacts ~label:"r4mv-mints-exactly"
      (source (require_line "MINTS_ASSET_EXACTLY(Policy, TokenName, Min)"))
  in
  let ctx ~min ~mint =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min)
    |> with_mint mint
  in
  let minted = Sc.data_mint_value [ (policy_id, [ (token_name, 9) ]) ] in
  assert_accept ~label:"mints-exactly 9=9" arts (ctx ~min:9 ~mint:minted);
  assert_reject ~label:"mints-exactly 9=8" arts (ctx ~min:8 ~mint:minted);
  assert_reject ~label:"mints-exactly 9=10" arts (ctx ~min:10 ~mint:minted);
  (* An absent asset reads 0: EXACTLY 0 over an empty mint accepts. *)
  assert_accept ~label:"mints-exactly absent is 0" arts
    (ctx ~min:0 ~mint:(U.Map []));
  assert_reject ~label:"mints-exactly absent fails 1" arts
    (ctx ~min:1 ~mint:(U.Map []));
  (* A different token under the same policy does not count. *)
  assert_reject ~label:"mints-exactly wrong token" arts
    (ctx ~min:9
       ~mint:(Sc.data_mint_value [ (policy_id, [ ("silver", 9) ]) ]))

let test_r4mv_mints_exactly_burn_census _ =
  (* The CU-016/CU-062 burn posture: exact -1 (a negative literal, no
     datum field), rejected by the at-least family's bound law. *)
  let arts =
    compile_artifacts ~label:"r4mv-burn-census"
      (source (require_line "MINTS_ASSET_EXACTLY(Policy, TokenName, -1)"))
  in
  let ctx ~mint =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (datum ~ben:beneficiary ~min:0)
    |> with_mint mint
  in
  let burned = Sc.data_mint_value [ (policy_id, [ (token_name, -1) ]) ] in
  assert_accept ~label:"burn census accepts the exact -1 burn" arts
    (ctx ~mint:burned);
  (* A mint of the same token is NOT a burn: reject. *)
  let minted = Sc.data_mint_value [ (policy_id, [ (token_name, 1) ]) ] in
  assert_reject ~label:"burn census rejects a +1 mint" arts (ctx ~mint:minted);
  (* An empty mint reads 0, not -1: reject. *)
  assert_reject ~label:"burn census rejects an empty mint" arts
    (ctx ~mint:(U.Map []))

let test_r4mv_mints_exactly_diagnostics _ =
  (* Wrong arity: the R4MV arity code at the call. *)
  assert_code_and_position ~label:"mints-exactly arity"
    ~code:"ABAS-E2404" ~line:13 ~column:13
    (compile_error ~label:"mints-exactly arity"
       (source "    REQUIRE MINTS_ASSET_EXACTLY(Policy, TokenName)"));
  (* Wrong operand types at the operand's own position
     (MINTS_ASSET_EXACTLY( : cols 13-31 callee, 32 "(", 33/41/52 args). *)
  assert_code_and_position ~label:"mints-exactly policy type"
    ~code:"ABAS-E2255" ~line:13 ~column:33
    (compile_error ~label:"mints-exactly policy type"
       (source "    REQUIRE MINTS_ASSET_EXACTLY(Min, TokenName, Min)"));
  assert_code_and_position ~label:"mints-exactly quantity type"
    ~code:"ABAS-E2257" ~line:13 ~column:52
    (compile_error ~label:"mints-exactly quantity type"
       (source "    REQUIRE MINTS_ASSET_EXACTLY(Policy, TokenName, Policy)"));
  (* String literals carry no policy spelling (ABA-16, FAM-2). *)
  assert_code_and_position ~label:"mints-exactly policy literal"
    ~code:"ABAS-E2255" ~line:13 ~column:33
    (compile_error ~label:"mints-exactly policy literal"
       (source
          "    REQUIRE MINTS_ASSET_EXACTLY(\"policy\", TokenName, Min)"))

(* ------------------------------------------------------------------ *)

let suite =
  "va-value-predicates"
  >::: [ "parse positive on the CONTRACT/TARGET/VALIDATOR skeleton"
         >:: test_parse_positive;
         "check positive + residual route per predicate"
         >:: test_check_positive_and_route;
         "OUTPUTS_PAY_ASSET_AT_LEAST concrete semantics"
         >:: test_outputs_pay_asset_semantics;
         "OUTPUTS_PAY_ASSET_AT_LEAST literal operands"
         >:: test_outputs_pay_asset_literal_operands;
         "INPUTS_PAY_ASSET_AT_LEAST concrete semantics"
         >:: test_inputs_pay_asset_semantics;
         "MINTS_ASSET_AT_LEAST concrete semantics"
         >:: test_mints_asset_semantics;
         "OUTPUT_PAID_ANY_ASSET concrete semantics"
         >:: test_output_paid_any_asset_semantics;
         "multiple lane-V-A legs compose in source order"
         >:: test_multiple_value_legs_compose;
         "located diagnostics (arity, types, literals, negative bounds)"
         >:: test_diagnostics;
         "R4MV MINTS_ASSET_EXACTLY parse/check-positive"
         >:: test_r4mv_mints_exactly_parse_and_check;
         "R4MV MINTS_ASSET_EXACTLY concrete semantics"
         >:: test_r4mv_mints_exactly_semantics;
         "R4MV MINTS_ASSET_EXACTLY burn census (negative literal)"
         >:: test_r4mv_mints_exactly_burn_census;
         "R4MV MINTS_ASSET_EXACTLY located diagnostics"
         >:: test_r4mv_mints_exactly_diagnostics;
         "mixed body fails closed with a located diagnostic"
         >:: test_mixed_body_fails_closed ]

let () = run_test_tt_main suite
