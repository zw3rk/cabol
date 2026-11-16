(* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary
   (WO-R3-MA). Value-level tests through the real compiler — no structural
   smoke:

   - parse-positive: the canonical parse route accepts the purpose line
     [MINTING CONTEXT Ctx] (mirroring SPENDING CONTEXT; the pre-lane
     ABAS-E2280 "never by analogy" DON'T is superseded by this sanction)
     and the payload decode [WITH PAYLOAD AS <record>]; the parse tree
     carries purpose Minting with the named context.
   - semantic: compile_source → reference CEK over concrete V3
     ScriptContext fixtures. The own policy id is ScriptInfo's Minting
     payload (Constr 0 [CurrencySymbol]) — identity from context only
     (FAM-2); the policy payload rides the redeemer (the purpose-shared
     payload position — MintingScript carries no datum); the mint view is
     TxInfo field 4. The tests drive the accept and reject sides of the
     three mint legs (quantity at-least, presence, count exactly), the
     value laws (absent asset counts 0; presence means strictly positive —
     a burn is a well-formed "no"; a second own-policy entry is a malformed
     Value), the runtime non-negative bound guard, and the wrong-purpose
     rejections (a Spending or malformed ScriptInfo rejects — fail closed
     before any policy leg runs).
   - located diagnostics: exact error code + parser position (1-based
     line/column) for wrong arity, wrong operand types, negative literal
     bounds, the still-refused CERTIFYING/VOTING purpose lines
     (ABAS-E2280 stands), the malformed purpose-line shapes, the route's
     fail-closed refusals (a WITH PAYLOAD minting body that does not state
     MINTS_OWN_* legs), and the minting-context datum gate (a DIM under
     MINTING CONTEXT keeps the located ABAS-E2279 refusal — datum is a
     spending concept).
   - additive-only guards: the GEN-10 CONTEXT-minting route
     (TRANSACTION_MINTS_EXACTLY_ONE) keeps its exact route; empty
     structural MINTING ACCEPT stays ABAS-E2402 (empty CONTEXT minting
     ACCEPT compiles since review A-1); WITH PAYLOAD under a non-minting
     purpose keeps the pre-lane WITH refusal; the GEN-5 structural
     mint-only shape is untouched. *)

open OUnit2

module A = Cabol_adabasic
module Canonical = A.Adabasic_canonical_cli
module Parser = A.Syntax_parser
module Ast = A.Syntax_ast
module Check = A.Basic_check
module Format = A.Syntax_format
module Syntax = A.Syntax
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let own_policy = String.make 28 'P'
let other_policy = String.make 28 'Q'
let token_name = "TokenOne"
let second_token = "TokenTwo"

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

(* Line map of the single-leg skeleton:
   1 CONTRACT  2 TARGET  3-6 payload record  7 VALIDATOR
   8 MINTING CONTEXT Ctx  9 WITH PAYLOAD AS MintPayload
   10 the REQUIRE leg  11 ACCEPT  12 END WITH  13 END VALIDATOR
   14 END CONTRACT.  A REQUIRE leg starts at column 9 (8 spaces). *)
let source_lines legs =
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
    @ List.map (fun leg -> "        REQUIRE " ^ leg) legs
    @ [ "        ACCEPT";
        "    END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

(* The single-leg skeleton: the REQUIRE lands on physical line 10,
   column 9. *)
let source leg = source_lines [ leg ]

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

(* The policy payload record: Constr 0 in declaration order
   (TokenName, Amount), riding the redeemer position. *)
let payload ~token ~amount = d_constr 0 [ d_b token; d_i amount ]

let minting_script_info policy =
  d_constr P.ScriptInfo.minting_tag [ d_b policy ]

(* A mint Value: Map CurrencySymbol (Map TokenName Integer). *)
let mint_value entries = U.Map entries
let token_entry name qty = (d_b name, d_i qty)
let policy_entry policy tokens = (d_b policy, U.Map tokens)

let base_context =
  Sc.to_script_context_data ~signatories:[] ~validity_lower:0
    (Sc.Spending
       { tx_id = "ma-tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* Patch one ScriptContext field (Conway layout: [TxInfo; Redeemer;
   ScriptInfo]). *)
let with_field index value ctx =
  match ctx with
  | U.Constr (tag, fields) when List.length fields = 3 ->
      let fields' =
        List.mapi (fun i f -> if i = index then value else f) fields
      in
      U.Constr (tag, fields')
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

let with_redeemer payload ctx = with_field 1 payload ctx

let with_script_info info ctx = with_field 2 info ctx

let with_mint entries ctx =
  with_txinfo_field P.TxInfo.mint (mint_value entries) ctx

(* The standard minting context: the own policy in ScriptInfo, the policy
   payload in the redeemer, the mint view patched to the given entries. The
   default mint view carries a large quantity of the payload token under
   the own policy, so an at-least bound on the payload field accepts. *)
let minting_ctx ?(mint = [ policy_entry own_policy [ token_entry token_name 100 ] ])
    ~policy ~payload () =
  base_context |> with_redeemer payload
  |> with_script_info (minting_script_info policy)
  |> with_mint mint

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b "ma-tx"; d_i 0 ]; d_constr 0 [ d ] ]

(* ------------------------------------------------------------------ *)
(* Compile + evaluate                                                  *)

let diagnostic_text outcome =
  String.concat "; "
    (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_artifacts ~label src =
  let outcome = Canonical.compile_source ~filename:"ma_mint.abas" src in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": expected compile artifacts; diags=[" ^ diagnostic_text outcome ^ "]")

let compile_error ~label src =
  let outcome = Canonical.compile_source ~filename:"ma_mint.abas" src in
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

let assert_accept ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_unit_success outcome) then
    let buffer = Buffer.create 128 in
    let formatter = Stdlib.Format.formatter_of_buffer buffer in
    Eval.pp_outcome formatter outcome;
    Stdlib.Format.pp_print_flush formatter ();
    assert_failure (label ^ ": got " ^ Buffer.contents buffer)

let assert_reject ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_failure outcome) then
    assert_failure (label ^ ": expected reject, got success")
  else
    match outcome with
    | Eval.Failure m -> assert_bool (label ^ ": reject message") (m <> "")
    | _ -> ()

(* A reject via the program's own Error term: the reference CEK surfaces
   the error term as the bare "error term" failure, while a builtin
   machine fault carries its own text (lane 48r2 S4: malformed Minting
   payloads must take the explicit-check path, never a fault). *)
let assert_reject_error_term ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  match outcome with
  | Eval.Failure m ->
      assert_equal ~msg:(label ^ ": Error term (not a machine fault)")
        "error term" m
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ ": expected reject")

(* Lane 99 item 4 (DEBT-DEFECTS-3): lowering diagnostics render with
   the bare message under code ABAS-LOWER, so route rows pin the code
   field plus the route's bare shape text ([~needle]); check-side rows
   keep pinning their exact code. *)
let assert_code_and_position ~label ~code ~line ~column ?(needle = "")
    (d, text) =
  let needle = if needle = "" then code else needle in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code
    d.Diagnostic.code;
  assert_bool
    (Printf.sprintf "%s: expected %s, got [%s]" label needle text)
    (contains ~needle text);
  match d.Diagnostic.primary with
  | None -> assert_failure (label ^ ": expected a located diagnostic")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
        loc.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
        loc.Diagnostic.col_start

let parse_error ~filename src =
  match Parser.parse ~filename src with
  | Error error -> error
  | Ok _ -> assert_failure "expected a parse error"

let check_error ~filename src =
  match Parser.parse ~filename src with
  | Error error -> error
  | Ok program -> (
      match Check.check program with
      | Error error -> error
      | Ok _ -> assert_failure "expected a check error")

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (WO-R3-MA DoD (a))                             *)

let test_parse_positive _ =
  let src = source "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)" in
  match Parser.parse ~filename:"ma_mint.abas" src with
  | Error error ->
      assert_failure
        ("parse rejected the minting boundary: "
       ^ Syntax.error_to_string error)
  | Ok program -> (
      match program.validators with
      | [ validator ] -> (
          (* The purpose line fixed the purpose and the context name. *)
          match validator.Ast.purpose with
          | Some Ast.Minting -> (
              match validator.Ast.context with
              | Some ctx -> assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
              | None -> assert_failure "expected the MINTING CONTEXT name")
          | _ -> assert_failure "expected the Minting purpose")
      | _ -> assert_failure "expected exactly one validator")

let test_compile_positive_route _ =
  List.iter
    (fun leg ->
      let arts = compile_artifacts ~label:leg (source leg) in
      assert_bool (leg ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)";
      "MINTS_OWN_ASSET_PRESENT(TokenName)";
      "MINTS_OWN_ASSETS_EXACTLY(1)" ];
  (* Composed policy: quantity and count in one body (one route). *)
  let arts =
    compile_artifacts ~label:"composed"
      (source_lines
         [ "MINTS_OWN_ASSETS_EXACTLY(1)";
           "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)" ])
  in
  assert_bool "composed: expected a non-empty UPLC artifact"
    (String.length arts.Arts.uplc_text > 0)

(* ------------------------------------------------------------------ *)
(* Semantics: MINTS_OWN_ASSET_AT_LEAST                                 *)

let test_mints_own_asset_at_least_semantics _ =
  let arts =
    compile_artifacts ~label:"at-least"
      (source "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)")
  in
  (* The own policy mints the named token at the payload quantity. *)
  assert_accept ~label:"at-least met" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:5) ());
  (* The bound is >=: strictly below rejects. *)
  assert_reject ~label:"at-least below" arts
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:4)
       ~mint:[ policy_entry own_policy [ token_entry token_name 3 ] ]
       ());
  (* Identity is the ScriptInfo policy (FAM-2): the same token minted under
     a FOREIGN policy does not count — the payload token name never selects
     a policy, and no policy literal exists. *)
  assert_reject ~label:"at-least foreign policy" arts
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:5)
       ~mint:[ policy_entry other_policy [ token_entry token_name 5 ] ]
       ());
  (* An absent own-policy asset counts as quantity 0 (the value predicates'
     law): bound 0 accepts, bound 1 rejects. *)
  assert_accept ~label:"at-least absent at bound zero" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:0)
       ~mint:[] ());
  assert_reject ~label:"at-least absent" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[] ());
  (* A payload-field bound carries the runtime non-negative guard: a
     negative bound makes >= trivially true and rejects. *)
  assert_reject ~label:"at-least negative field bound" arts
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:(-3))
       ());
  (* Literal bounds: non-negative literals check and lower. *)
  let zero =
    compile_artifacts ~label:"at-least-0"
      (source "MINTS_OWN_ASSET_AT_LEAST(TokenName, 0)")
  in
  assert_accept ~label:"at-least literal 0 absent" zero
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[] ());
  let five =
    compile_artifacts ~label:"at-least-5"
      (source "MINTS_OWN_ASSET_AT_LEAST(TokenName, 5)")
  in
  assert_accept ~label:"at-least literal 5 met" five
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 5 ] ] ());
  assert_reject ~label:"at-least literal 5 below" five
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 4 ] ] ());
  (* Quantities sum across entries of the same token name (the map carries
     one key once — a split value across two policies of the same name is
     not summed; the own policy's own entry is the one read). *)
  assert_reject ~label:"at-least other token" arts
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:second_token ~amount:5)
       ~mint:[ policy_entry own_policy [ token_entry token_name 5 ] ] ())

(* ------------------------------------------------------------------ *)
(* Semantics: MINTS_OWN_ASSET_PRESENT                                  *)

let test_mints_own_asset_present_semantics _ =
  let arts =
    compile_artifacts ~label:"present"
      (source "MINTS_OWN_ASSET_PRESENT(TokenName)")
  in
  (* A strictly positive entry is present. *)
  assert_accept ~label:"present positive" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 3 ] ] ());
  (* A zero entry is a well-formed "no". *)
  assert_reject ~label:"present zero" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 0 ] ] ());
  (* A negative (burn) entry is a well-formed "no" — presence means
     strictly positive. *)
  assert_reject ~label:"present burn" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name (-2) ] ] ());
  (* Absent counts as 0 — rejects. *)
  assert_reject ~label:"present absent" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[] ());
  (* A foreign-policy mint of the same token is not a presence of the own
     policy's asset. *)
  assert_reject ~label:"present foreign policy" arts
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry other_policy [ token_entry token_name 9 ] ] ())

(* ------------------------------------------------------------------ *)
(* Semantics: MINTS_OWN_ASSETS_EXACTLY                                 *)

let test_mints_own_assets_exactly_semantics _ =
  let arts_one =
    compile_artifacts ~label:"exactly-1"
      (source "MINTS_OWN_ASSETS_EXACTLY(1)")
  in
  (* Exactly one nonzero token under the own policy: the one-shot law. *)
  assert_accept ~label:"exactly 1 one token" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 1 ] ] ());
  (* The count is per distinct token NAME, not per quantity: a quantity of
     100 is still one token. *)
  assert_accept ~label:"exactly 1 quantity 100" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:100)
       ~mint:[ policy_entry own_policy [ token_entry token_name 100 ] ] ());
  (* A zero-quantity entry does not count. *)
  assert_reject ~label:"exactly 1 zero entry" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 0 ] ] ());
  (* Two nonzero tokens under the own policy: count 2. *)
  let both =
    [ policy_entry own_policy
        [ token_entry token_name 1; token_entry second_token 2 ] ]
  in
  assert_reject ~label:"exactly 1 two tokens" arts_one
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:1)
       ~mint:both ());
  let arts_two =
    compile_artifacts ~label:"exactly-2"
      (source "MINTS_OWN_ASSETS_EXACTLY(2)")
  in
  assert_accept ~label:"exactly 2 two tokens" arts_two
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:1)
       ~mint:both ());
  (* Tokens minted under a foreign policy do not count. *)
  assert_accept ~label:"exactly 1 foreign mint ignored" arts_one
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:1)
       ~mint:
         [ policy_entry own_policy [ token_entry token_name 1 ];
           policy_entry other_policy [ token_entry second_token 5 ] ]
       ());
  (* A payload-field count target: equality semantics (a negative target is
     trivially false and fails closed). *)
  let arts_field =
    compile_artifacts ~label:"exactly-field"
      (source "MINTS_OWN_ASSETS_EXACTLY(Amount)")
  in
  assert_accept ~label:"exactly field 1" arts_field
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ token_entry token_name 1 ] ] ());
  assert_reject ~label:"exactly field 2 vs 1" arts_field
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:2)
       ~mint:[ policy_entry own_policy [ token_entry token_name 1 ] ] ());
  assert_reject ~label:"exactly field negative target" arts_field
    (minting_ctx ~policy:own_policy
       ~payload:(payload ~token:token_name ~amount:(-1))
       ~mint:[ policy_entry own_policy [ token_entry token_name 1 ] ] ());
  (* Absent own policy: count 0 — target 0 accepts, target 1 rejects. *)
  let arts_zero =
    compile_artifacts ~label:"exactly-0"
      (source "MINTS_OWN_ASSETS_EXACTLY(0)")
  in
  assert_accept ~label:"exactly 0 absent" arts_zero
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:0)
       ~mint:[] ());
  assert_reject ~label:"exactly 1 absent" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[] ());
  (* Fail closed: a second entry for the own policy is a malformed Value
     (the GEN-5 precedent) — even at an agreeing count. *)
  assert_reject ~label:"exactly duplicate own policy" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:
         [ policy_entry own_policy [ token_entry token_name 1 ];
           policy_entry own_policy [ token_entry second_token 1 ] ]
       ());
  (* Fail closed: a non-integer quantity faults the machine. *)
  let bad_qty =
    (d_b token_name, d_b "nan") in
  assert_reject ~label:"exactly malformed quantity" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ policy_entry own_policy [ bad_qty ] ] ());
  (* Fail closed: a non-bytestring policy key. *)
  assert_reject ~label:"exactly malformed policy key" arts_one
    (minting_ctx ~policy:own_policy ~payload:(payload ~token:token_name ~amount:1)
       ~mint:[ (d_i 7, U.Map [ token_entry token_name 1 ]) ] ())

(* ------------------------------------------------------------------ *)
(* Fail-closed boundaries (WO-R3-MA constraint 2)                      *)

let test_wrong_purpose_rejects_located _ =
  let arts =
    compile_artifacts ~label:"wrong-purpose"
      (source_lines [ "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)";
                      "MINTS_OWN_ASSETS_EXACTLY(1)" ])
  in
  let payload = payload ~token:token_name ~amount:1 in
  (* The S-02 purpose gate dominates the body: a SPENDING program under the
     MINTING context line rejects before any policy leg runs. *)
  let spending_ctx =
    base_context |> with_redeemer payload
    |> with_script_info
         (spending_script_info (d_constr 0 [ d_b "ma-ben"; d_i 0 ]))
  in
  assert_reject ~label:"spending script info under minting validator" arts
    spending_ctx;
  (* A malformed ScriptInfo tag rejects. *)
  let malformed_ctx =
    minting_ctx ~policy:own_policy ~payload ()
    |> with_script_info (d_constr 7 [ d_b own_policy ])
  in
  assert_reject ~label:"malformed script info tag" arts malformed_ctx;
  (* A wrong-arity MintingScript (two fields) rejects. *)
  let wrong_arity_ctx =
    minting_ctx ~policy:own_policy ~payload ()
    |> with_script_info
         (d_constr P.ScriptInfo.minting_tag [ d_b own_policy; d_i 0 ])
  in
  assert_reject ~label:"minting script info wrong arity" arts wrong_arity_ctx;
  (* A non-bytestring CurrencySymbol errors on the explicit kind test
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  let bad_policy_ctx =
    minting_ctx ~policy:own_policy ~payload ()
    |> with_script_info (d_constr P.ScriptInfo.minting_tag [ d_i 9 ])
  in
  assert_reject_error_term ~label:"malformed currency symbol" arts
    bad_policy_ctx;
  (* A zero-field MintingScript errors on the exact-arity shape check. *)
  let zero_field_ctx =
    minting_ctx ~policy:own_policy ~payload ()
    |> with_script_info (d_constr P.ScriptInfo.minting_tag [])
  in
  assert_reject_error_term ~label:"minting script info zero fields" arts
    zero_field_ctx

let test_payload_fail_closed _ =
  let arts =
    compile_artifacts ~label:"payload"
      (source "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)")
  in
  (* A non-constr payload errors on the explicit kind test
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  assert_reject_error_term ~label:"payload not a constr" arts
    (minting_ctx ~policy:own_policy ~payload:(d_i 5) ());
  (* A wrong field count errors on the null-proven shape check. *)
  assert_reject_error_term ~label:"payload wrong field count" arts
    (minting_ctx ~policy:own_policy
       ~payload:(d_constr 0 [ d_b token_name ])
       ())

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-R3-MA DoD (b))                              *)

(* Parse-position pins: the purpose line is physical line 8 in these
   eight-line-header sources; the purpose token starts at column 5
   (four-space indent). *)
let test_parse_diagnostics _ =
  (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: CERTIFYING
     CONTEXT and VOTING CONTEXT are no longer refusals — the governance
     wave sanctioned them (their E2280 pins moved to the lane XA suite as
     parse-positives); the same purpose-line shape pinned here parses with
     the right purpose and context. *)
  let sanctioned_src purpose =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "TYPE MintPayload AS RECORD";
        "  TokenName AS ByteString"; "END TYPE"; "VALIDATOR Mint";
        "    " ^ purpose ^ " CONTEXT Ctx"; "    ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  List.iter
    (fun (purpose, expected) ->
      match Parser.parse ~filename:"ma.abas" (sanctioned_src purpose) with
      | Error error ->
          assert_failure
            (Printf.sprintf "%s CONTEXT must parse: %s" purpose
               (Syntax.error_to_string error))
      | Ok program -> (
          match program.validators with
          | [ validator ] ->
              assert_equal ~msg:(purpose ^ " CONTEXT: purpose") (Some expected)
                validator.Ast.purpose;
              assert_equal ~msg:(purpose ^ " CONTEXT: context") "Ctx"
                (match validator.Ast.context with
                 | Some ctx -> ctx.Ast.spelling
                 | None -> "<none>")
          | _ -> assert_failure (purpose ^ " CONTEXT: validator lost")))
    [ ("CERTIFYING", Ast.Certifying); ("VOTING", Ast.Voting) ];
  (* A dangling purpose word (no CONTEXT <name>) keeps the located
     malformed-shape rejection, naming all six sanctioned spellings. *)
  let dangling_src =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "TYPE MintPayload AS RECORD";
        "  TokenName AS ByteString"; "END TYPE"; "VALIDATOR Mint";
        "    MINTING CONTEXT"; "    ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  let dangling = parse_error ~filename:"ma.abas" dangling_src in
  assert_equal ~msg:"dangling purpose line: code" "ABAS-E2101" dangling.code;
  assert_bool
    ("dangling purpose line names the minting spelling: " ^ dangling.message)
    (contains ~needle:"MINTING CONTEXT" dangling.message)

(* Check-position pins (through the compile route, which reports check
   errors as located Typing diagnostics). The REQUIRE leg is physical line
   10; the "        REQUIRE " prefix is 16 characters, so a callee starts
   at column 17 (1-based parser columns). MINTS_OWN_ASSET_AT_LEAST spans
   columns 17-40 (`(` 41, first operand 42); MINTS_OWN_ASSET_PRESENT spans
   17-39 (`(` 40, operand 41); MINTS_OWN_ASSETS_EXACTLY spans 17-40
   (`(` 41, operand 42). Arity errors locate at the call. *)
let test_check_diagnostics _ =
  let at ~code ?(line = 10) ?(column = 17) leg = (code, leg, line, column) in
  List.iter
    (fun (code, leg, line, column) ->
      assert_code_and_position
        ~label:(Printf.sprintf "%s at %s" code leg)
        ~code ~line ~column
        (compile_error ~label:leg (source leg)))
    [ at ~code:"ABAS-E2290" "MINTS_OWN_ASSET_AT_LEAST(TokenName)";
      at ~code:"ABAS-E2290" "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount, 1)";
      at ~code:"ABAS-E2291" "MINTS_OWN_ASSET_PRESENT()";
      at ~code:"ABAS-E2291" "MINTS_OWN_ASSET_PRESENT(TokenName, Amount)";
      at ~code:"ABAS-E2292" "MINTS_OWN_ASSETS_EXACTLY()";
      at ~code:"ABAS-E2292" "MINTS_OWN_ASSETS_EXACTLY(Amount, Amount)";
      at ~code:"ABAS-E2256" ~column:42 "MINTS_OWN_ASSET_AT_LEAST(\"tok\", Amount)";
      at ~code:"ABAS-E2256" ~column:41 "MINTS_OWN_ASSET_PRESENT(Amount)";
      at ~code:"ABAS-E2257" ~column:53 "MINTS_OWN_ASSET_AT_LEAST(TokenName, TokenName)";
      at ~code:"ABAS-E2261" ~column:53 "MINTS_OWN_ASSET_AT_LEAST(TokenName, -1)";
      at ~code:"ABAS-E2261" ~column:42 "MINTS_OWN_ASSETS_EXACTLY(-2)" ];
  (* Unknown record type at the payload WITH. *)
  let unknown_src =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "VALIDATOR Mint";
        "    MINTING CONTEXT Ctx"; "    WITH PAYLOAD AS NoSuch";
        "        REQUIRE MINTS_OWN_ASSETS_EXACTLY(1)"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let unknown = check_error ~filename:"ma.abas" unknown_src in
  assert_bool
    ("unknown payload record names the type: " ^ unknown.message)
    (contains ~needle:"NoSuch" unknown.message)

(* The route's fail-closed refusals: a WITH PAYLOAD minting body that does
   not state MINTS_OWN_* legs gets a located ABAS-LOWER diagnostic
   carrying the route's bare shape text (never a silent accept). *)
let test_route_refusals_located _ =
  (* A mixed leg (a non-minting predicate) refuses the body. *)
  let mixed_src =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "TYPE MintPayload AS RECORD";
        "  TokenName AS ByteString"; "  Amount AS Integer"; "END TYPE";
        "VALIDATOR Mint";
        "    MINTING CONTEXT Ctx"; "    WITH PAYLOAD AS MintPayload";
        "        REQUIRE MINTS_OWN_ASSETS_EXACTLY(1)";
        "        REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"mixed leg" ~code:"ABAS-LOWER" ~line:7
    ~needle:"a MINTING CONTEXT payload body states only MINTS_OWN_* REQUIRE legs before ACCEPT"
    ~column:1
    (compile_error ~label:"mixed leg" mixed_src);
  (* A payload body with no legs at all (ACCEPT-only) refuses the same way. *)
  let empty_src =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "TYPE MintPayload AS RECORD";
        "  TokenName AS ByteString"; "END TYPE"; "VALIDATOR Mint";
        "    MINTING CONTEXT Ctx"; "    WITH PAYLOAD AS MintPayload";
        "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"payload without legs" ~code:"ABAS-LOWER"
    ~line:6 ~column:1
    ~needle:"a MINTING CONTEXT payload body states only MINTS_OWN_* REQUIRE legs before ACCEPT"
    (compile_error ~label:"payload without legs" empty_src)

(* The minting-context datum gate (WO-R3-MA mission item 3): a datum-module
   DIM under a MINTING CONTEXT line is refused — the sanctioned datum form
   is SPENDING-only (datum is a spending concept). EP-ADABASIC M1: the
   refusal moved from the ABAS-E2279 shape gate to the ABAS-E2312 purpose
   table (a purpose-specific read under the wrong named purpose is a
   located check error). This pin flipped on purpose. *)
let test_datum_dim_refused_under_minting _ =
  let dim_src =
    String.concat "\n"
      [ "CONTRACT MaDim"; "TARGET PlutusV3"; "USES VestingDatumV1";
        "VALIDATOR Mint";
        "    MINTING CONTEXT Ctx";
        "    DIM ClaimDatum AS VestingDatum = Ctx.Datum";
        "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let (diagnostic, text) =
    compile_error ~label:"DIM under minting" dim_src in
  assert_bool
    ("DIM under minting names ABAS-E2312: " ^ text)
    (contains ~needle:"ABAS-E2312" text);
  assert_bool
    ("DIM under minting names the SPENDING-only sanctioned form: " ^ text)
    (contains ~needle:"SPENDING purpose" text);
  match diagnostic.Diagnostic.primary with
  | None -> assert_failure "DIM under minting: expected a located diagnostic"
  | Some loc ->
      assert_equal ~msg:"DIM under minting: line" ~printer:string_of_int 6
        loc.Diagnostic.line_start

(* ------------------------------------------------------------------ *)
(* Additive-only guards                                                *)

(* WITH PAYLOAD under a non-minting validator keeps the pre-lane WITH
   refusal (byte-identical law). *)
let test_payload_refused_outside_minting _ =
  let spending_src =
    String.concat "\n"
      [ "CONTRACT MaMint"; "TARGET PlutusV3"; "TYPE MintPayload AS RECORD";
        "  TokenName AS ByteString"; "END TYPE"; "VALIDATOR Claim SPENDING";
        "    CONTEXT Ctx AS SCRIPTCONTEXT"; "    WITH PAYLOAD AS MintPayload";
        "        REQUIRE MINTS_OWN_ASSETS_EXACTLY(1)"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let error = check_error ~filename:"ma.abas" spending_src in
  assert_equal ~msg:"WITH PAYLOAD under SPENDING: code" "ABAS-E-NARROW"
    error.code;
  assert_bool
    ("WITH PAYLOAD under SPENDING keeps the pre-lane message: "
     ^ error.message)
    (contains ~needle:"must narrow DATUM or" error.message)

(* The GEN-10 CONTEXT-minting route keeps its exact previous route: the
   pre-lock VALIDATOR … MINTING + CONTEXT prefix + WITH … SCRIPT body over
   TRANSACTION_MINTS_EXACTLY_ONE still compiles and evaluates. *)
let test_gen10_context_mint_unchanged _ =
  let src =
    String.concat "\n"
      [ "CONTRACT AnyMint"; "TARGET Cardano.PlutusV3";
        "VALIDATOR Main MINTING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS MINTING";
        "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
        "  ACCEPT";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let arts = compile_artifacts ~label:"gen10" src in
  assert_accept ~label:"gen10 one own token" arts
    (minting_ctx ~policy:own_policy
       ~payload:(d_i 0)
       ~mint:[ policy_entry own_policy [ token_entry token_name 1 ] ] ());
  assert_reject ~label:"gen10 two own tokens" arts
    (minting_ctx ~policy:own_policy
       ~payload:(d_i 0)
       ~mint:
         [ policy_entry own_policy
             [ token_entry token_name 1; token_entry second_token 1 ] ]
       ());
  assert_reject ~label:"gen10 spending context" arts
    (base_context
     |> with_script_info
          (spending_script_info (d_constr 0 [ d_b "ma-ben"; d_i 0 ])))

(* Review A-1: empty CONTEXT minting ACCEPT now compiles through the
   general lowering and gates on the minting purpose. Empty structural
   MINTING ACCEPT keeps its exact previous route (ABAS-E2402). That pin
   flipped on purpose; the structural law stands. *)
let test_empty_minting_accept_context_compiles _ =
  let empty_context_src =
    String.concat "\n"
      [ "CONTRACT ContextMint"; "TARGET PlutusV3";
        "VALIDATOR Main";
        "    MINTING CONTEXT Ctx"; "    ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  let arts =
    compile_artifacts ~label:"empty CONTEXT minting" empty_context_src
  in
  assert_bool "empty CONTEXT minting accepts a minting context"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~policy:own_policy
             ~payload:(payload ~token:token_name ~amount:1) ())));
  assert_bool "empty CONTEXT minting rejects a spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts base_context));
  let empty_structural_src =
    String.concat "\n"
      [ "CONTRACT AnyMintEmpty"; "TARGET Cardano.PlutusV3";
        "VALIDATOR Main MINTING"; "ACCEPT"; "END VALIDATOR"; "END CONTRACT";
        "" ]
  in
  let (_, structural_text) =
    compile_error ~label:"empty structural minting" empty_structural_src in
  assert_bool ("empty structural minting stays E2402: " ^ structural_text)
    (contains ~needle:"ABAS-E2402" structural_text)

(* Format round-trip: the minting program renders and re-parses with the
   same purpose and context. *)
let test_format_round_trip _ =
  let src = source "MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)" in
  match Parser.parse ~filename:"ma_mint.abas" src with
  | Error error ->
      assert_failure ("round trip parse failed: " ^ Syntax.error_to_string error)
  | Ok program ->
      let formatted = Format.format program in
      assert_bool
        ("format renders the payload WITH: " ^ formatted)
        (contains ~needle:"WITH PAYLOAD AS MintPayload" formatted);
      match Parser.parse ~filename:"ma_mint.abas" formatted with
      | Error error ->
          assert_failure
            ("reparse failed: " ^ Syntax.error_to_string error)
      | Ok reparsed -> (
          match reparsed.validators with
          | [ validator ] -> (
              match validator.Ast.purpose with
              | Some Ast.Minting -> (
                  match validator.Ast.context with
                  | Some ctx ->
                      assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
                  | None -> assert_failure "reparse lost the context name")
              | _ -> assert_failure "reparse lost the Minting purpose")
          | _ -> assert_failure "reparse lost the validator")

(* ------------------------------------------------------------------ *)

let suite =
  "lane MA adabasic: the minting boundary"
  >::: [
         "parse positive" >:: test_parse_positive;
         "compile positive route" >:: test_compile_positive_route;
         "MINTS_OWN_ASSET_AT_LEAST semantics" >::
         test_mints_own_asset_at_least_semantics;
         "MINTS_OWN_ASSET_PRESENT semantics" >::
         test_mints_own_asset_present_semantics;
         "MINTS_OWN_ASSETS_EXACTLY semantics" >::
         test_mints_own_assets_exactly_semantics;
         "wrong purpose rejects located" >:: test_wrong_purpose_rejects_located;
         "payload fail closed" >:: test_payload_fail_closed;
         "parse diagnostics" >:: test_parse_diagnostics;
         "check diagnostics" >:: test_check_diagnostics;
         "route refusals located" >:: test_route_refusals_located;
         "datum DIM refused under minting" >::
         test_datum_dim_refused_under_minting;
         "WITH PAYLOAD refused outside minting" >::
         test_payload_refused_outside_minting;
         "GEN-10 context mint unchanged" >:: test_gen10_context_mint_unchanged;
         "empty CONTEXT minting ACCEPT compiles; structural stays E2402" >::
         test_empty_minting_accept_context_compiles;
         "format round trip" >:: test_format_round_trip;
       ]

let () = run_test_tt_main suite
