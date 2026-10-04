(* Gap-closure 2026-10-03 lane I-A: own-script identity + credential
   equality (WO-I-A). Value-level tests through the real compiler — no
   structural smoke:

   - parse-positive: the canonical parse route accepts each identity
     predicate on the CONTRACT/TARGET/VALIDATOR skeleton; check-positive is
     asserted per predicate too, and the body routes to the lane V-A/I-A
     residual (a real, non-empty UPLC artifact).
   - semantic: compile_source → reference CEK over concrete ScriptContext
     Data. The own script credential is resolved from ScriptInfo's Spending
     TxOutRef against TxInfo.inputs (a script-credential own input); the
     tests drive accept and reject sides, the fail-closed paths (missing own
     input, pubkey-locked own input, malformed credential tag), and the
     bytewise-payload equality law (a PubKey-tag operand with an equal
     payload compares equal; WO-I-A constraint 3).
   - located diagnostics: exact error code + parser position (1-based
     line/column, as the parser reports them) for wrong arity, wrong operand
     type, credential literals, string-literal policy/name, and negative
     literal bounds.
   - composition: lane I-A legs compose with each other and with lane V-A
     legs (one route); mixing an identity leg with an older CONTEXT leg
     fails closed with the CONTEXT route's located diagnostic.
   - additive-only guard: a lane-V-A-only body with a Credential datum field
     keeps the pre-lane refusal. *)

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

let own_hash = String.make 28 'S'
let other_hash = String.make 28 'X'
let policy_id = String.make 28 'P'
let token_name = "role"

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

let source_lines require_lines =
  String.concat "\n"
    ([ "CONTRACT IaOwn";
       "TARGET Cardano.PlutusV3";              (*  2 *)
       "TYPE IaDatum AS RECORD";               (*  3 *)
       "  Role AS ByteString";                 (*  4 *)
       "  TokenName AS ByteString";            (*  5 *)
       "  Min AS Integer";                     (*  6 *)
       "  Self AS Credential";                 (*  7 *)
       "END TYPE";                             (*  8 *)
       "VALIDATOR Claim SPENDING";             (*  9 *)
       "CONTEXT Ctx AS SCRIPTCONTEXT";         (* 10 *)
       "WITH Ctx.SCRIPT AS SPENDING";          (* 11 *)
       "  WITH DATUM AS IaDatum" ]             (* 12 *)
    @ List.map (fun line -> "    REQUIRE " ^ line) require_lines
    @ [ "    ACCEPT";                          (* after the requires *)
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

(* The single-require skeleton: the REQUIRE lands on physical line 13. *)
let source require_line = source_lines [ require_line ]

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

let own_tx_id = "ia-tx-id"
let own_index = 0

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

(* A script-credential output (the role-token carrier shape). *)
let d_script_txout ~script_hash ~lovelace assets =
  d_constr P.TxOut.constr_tag
    [ Sc.data_ledger_script_address ~script_hash;
      d_value ~lovelace assets;
      d_no_output_datum;
      d_nothing ]

(* TxInInfo = Constr 0 [TxOutRef, TxOut]; TxOutRef = Constr 0 [TxId, Integer]. *)
let d_txin ~tx_id ~index ~txout =
  d_constr 0 [ d_constr 0 [ d_b tx_id; d_i index ]; txout ]

(* The own spent input: matching reference, script-locked address. *)
let own_input ~assets =
  d_txin ~tx_id:own_tx_id ~index:own_index
    ~txout:(d_script_txout ~script_hash:own_hash ~lovelace:2_000_000 assets)

(* A filler input that never matches the own reference. *)
let filler_input =
  d_txin ~tx_id:"other-tx" ~index:7
    ~txout:(d_txout ~pkh:"filler" ~lovelace:1_000_000 [])

(* Datum Constr 0 in declaration order: Role, TokenName, Min, Self. *)
let datum ~role ~token ~min ~self =
  d_constr 0 [ d_b role; d_b token; d_i min; self ]

let script_credential hash = d_constr 1 [ d_b hash ]
let pubkey_credential hash = d_constr 0 [ d_b hash ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b own_tx_id; d_i own_index ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = own_tx_id;
         out_index = own_index;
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

(* Standard own-input context: the own spent input plus one filler. *)
let own_context ~assets ctx = with_inputs [ own_input ~assets; filler_input ] ctx

let compile_artifacts ~label source =
  let outcome = Canonical.compile_source ~filename:"ia_own.abas" source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_unit_success outcome) then
    assert_failure
      (label ^ ": got " ^
       match outcome with
       | Eval.Failure m -> "Failure(" ^ m ^ ")"
       | Eval.Unsupported m -> "Unsupported(" ^ m ^ ")"
       | Eval.Success (Eval.VConst c) ->
           "Success(VConst "
           ^ (match c with
              | U.Unit -> "Unit"
              | U.Bool b -> "Bool " ^ string_of_bool b
              | U.Integer z -> "Integer " ^ Z.to_string z
              | U.ByteString b ->
                  "ByteString len=" ^ string_of_int (Bytes.length b)
              | U.String s -> "String " ^ s
              | U.Data (U.Constr (t, _)) -> "Data constr " ^ Z.to_string t
              | U.Data _ -> "Data other"
              | _ -> "list/pair")
           ^ ")"
       | Eval.Success _ -> "Success(non-const)")

let assert_reject ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_failure outcome) then
    assert_failure (label ^ ": expected reject, got success")
  else
    (match outcome with
     | Eval.Failure m -> print_endline (label ^ ": rejected with: " ^ m)
     | _ -> ())

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (WO-I-A definition of done (a))                *)

let test_parse_positive _ =
  List.iter
    (fun predicate ->
      let src = source predicate in
      match Parser.parse ~filename:"ia_own.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "parse rejected %s: %s" predicate
               (Syntax.error_to_string error))
      | Ok program ->
          assert_equal ~printer:string_of_int 1
            (List.length program.validators))
    [ "OWN_SCRIPT_CREDENTIAL_EQ(Self)";
      "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)";
      "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)" ]

let test_check_positive_and_route _ =
  List.iter
    (fun predicate ->
      let arts =
        compile_artifacts ~label:predicate (source predicate)
      in
      assert_bool (predicate ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ "OWN_SCRIPT_CREDENTIAL_EQ(Self)";
      "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)";
      "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)" ]

(* ------------------------------------------------------------------ *)
(* Semantics: OWN_SCRIPT_CREDENTIAL_EQ                                 *)

let eq_context ~self =
  base_context ~signatories:[]
  |> with_datum (datum ~role:policy_id ~token:token_name ~min:0 ~self)
  |> own_context ~assets:[]

let test_own_script_credential_eq_semantics _ =
  let arts =
    compile_artifacts ~label:"eq"
      (source "OWN_SCRIPT_CREDENTIAL_EQ(Self)")
  in
  (* The datum-declared script credential equals the own credential. *)
  assert_accept ~label:"eq own script credential" arts
    (eq_context ~self:(script_credential own_hash));
  (* A different payload rejects. *)
  assert_reject ~label:"eq foreign credential" arts
    (eq_context ~self:(script_credential other_hash));
  (* Equality is bytewise on the credential payload (WO-I-A constraint 3):
     a PubKey-tag operand with the equal payload compares equal. *)
  assert_accept ~label:"eq pubkey tag equal payload" arts
    (eq_context ~self:(pubkey_credential own_hash));
  (* Fail closed: a malformed credential tag (neither 0 nor 1). *)
  assert_reject ~label:"eq malformed credential tag" arts
    (eq_context ~self:(d_constr 5 [ d_b own_hash ]))

let test_own_credential_fail_closed_paths _ =
  let arts =
    compile_artifacts ~label:"eq-paths"
      (source "OWN_SCRIPT_CREDENTIAL_EQ(Self)")
  in
  let ctx_with_inputs inputs self =
    base_context ~signatories:[]
    |> with_datum (datum ~role:policy_id ~token:token_name ~min:0 ~self)
    |> with_inputs inputs
  in
  (* Fail closed: the own input is absent from TxInfo.inputs. *)
  assert_reject ~label:"own input missing" arts
    (ctx_with_inputs [ filler_input ] (script_credential own_hash));
  (* Fail closed: the own input is pubkey-locked, not script-locked. *)
  assert_reject ~label:"own input not script-locked" arts
    (ctx_with_inputs
       [ d_txin ~tx_id:own_tx_id ~index:own_index
           ~txout:(d_txout ~pkh:"someone" ~lovelace:2_000_000 []);
         filler_input ]
       (script_credential own_hash))

(* ------------------------------------------------------------------ *)
(* Own-input spoofing: same output index, different txid (review F1/F2) *)

(* A foreign SCRIPT-locked input whose TxOutRef shares the own output
   index but carries a different txid. Input ordering in a Cardano
   transaction is chosen by its author, so this candidate must never be
   adopted as the own input: the walk matches only when BOTH TxOutRef
   components hold (bytewise txid AND index). *)
let spoofer_input =
  d_txin ~tx_id:"spoof-tx" ~index:own_index
    ~txout:(d_script_txout ~script_hash:other_hash ~lovelace:2_000_000 [])

let test_own_input_spoof_same_index_rejected _ =
  let predicates =
    [ "OWN_SCRIPT_CREDENTIAL_EQ(Self)";
      "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)";
      "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)" ]
  in
  (* Attacker-flavored context: the datum credential and the paid output
     are aimed at the spoofer's script — exactly the shape the index-only
     walk wrongly accepted. *)
  let spoof_ctx ~inputs =
    base_context ~signatories:[]
    |> with_datum
         (datum ~role:policy_id ~token:token_name ~min:1
            ~self:(script_credential other_hash))
    |> with_inputs inputs
    |> with_outputs
         [ d_script_txout ~script_hash:other_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 5) ] ]
  in
  let honest_ctx inputs =
    base_context ~signatories:[]
    |> with_datum
         (datum ~role:policy_id ~token:token_name ~min:1
            ~self:(script_credential own_hash))
    |> with_inputs inputs
    |> with_outputs
         [ d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 1) ] ]
  in
  List.iter
    (fun predicate ->
      let arts =
        compile_artifacts ~label:(predicate ^ " spoof") (source predicate)
      in
      (* The spoofer precedes the true own input: must reject. *)
      assert_reject
        ~label:(predicate ^ ": same-index/different-txid spoofer ahead")
        arts (spoof_ctx ~inputs:[ spoofer_input; own_input ~assets:[] ]);
      (* The spoofer replaces the true own input: must reject. *)
      assert_reject
        ~label:(predicate ^ ": same-index/different-txid spoofer replaces")
        arts (spoof_ctx ~inputs:[ spoofer_input ]);
      (* The honest input is still matched when the spoofer precedes it. *)
      assert_accept
        ~label:(predicate ^ ": spoofer does not derail the true own input")
        arts (honest_ctx [ spoofer_input; own_input ~assets:[] ]))
    predicates

(* ------------------------------------------------------------------ *)
(* Semantics: OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT                      *)

let test_presence_own_script_semantics _ =
  let arts =
    compile_artifacts ~label:"presence-own"
      (source "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)")
  in
  let ctx ~outputs =
    base_context ~signatories:[]
    |> with_datum
         (datum ~role:policy_id ~token:token_name ~min:0
            ~self:(script_credential own_hash))
    |> own_context ~assets:[]
    |> with_outputs outputs
  in
  (* Any nonzero quantity at the own script's output succeeds. *)
  assert_accept ~label:"presence own qty>=1" arts
    (ctx
       ~outputs:
         [ d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 1) ] ]);
  (* Zero quantity is not "any". *)
  assert_reject ~label:"presence own zero qty" arts
    (ctx
       ~outputs:
         [ d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 0) ] ]);
  (* A pubkey output carrying the asset does not count. *)
  assert_reject ~label:"presence pubkey output does not count" arts
    (ctx
       ~outputs:
         [ d_txout ~pkh:"buyer" ~lovelace:1_000_000
             [ (policy_id, token_name, 9) ] ]);
  (* A DIFFERENT script's output does not count (payload inequality). *)
  assert_reject ~label:"presence other script does not count" arts
    (ctx
       ~outputs:
         [ d_script_txout ~script_hash:other_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 9) ] ])

(* ------------------------------------------------------------------ *)
(* Semantics: OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT                 *)

let test_outputs_own_script_semantics _ =
  let arts =
    compile_artifacts ~label:"outputs-own"
      (source "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)")
  in
  let ctx ~min ~outputs =
    base_context ~signatories:[]
    |> with_datum
         (datum ~role:policy_id ~token:token_name ~min
            ~self:(script_credential own_hash))
    |> own_context ~assets:[]
    |> with_outputs outputs
  in
  let two_own =
    [ d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
        [ (policy_id, token_name, 3) ];
      d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
        [ (policy_id, token_name, 2) ] ]
  in
  assert_accept ~label:"outputs own 5>=5" arts (ctx ~min:5 ~outputs:two_own);
  assert_reject ~label:"outputs own 5>=6" arts (ctx ~min:6 ~outputs:two_own);
  (* A different script's change output does not count toward the total. *)
  assert_reject ~label:"outputs own other script assets do not count" arts
    (ctx ~min:1
       ~outputs:
         [ d_script_txout ~script_hash:other_hash ~lovelace:1_000_000
             [ (policy_id, token_name, 100) ] ]);
  (* Absent asset is quantity 0: bound 0 accepts, positive bound rejects. *)
  let no_assets =
    [ d_script_txout ~script_hash:own_hash ~lovelace:1_000_000 [] ]
  in
  assert_accept ~label:"outputs own absent satisfies bound 0" arts
    (ctx ~min:0 ~outputs:no_assets);
  assert_reject ~label:"outputs own absent fails positive bound" arts
    (ctx ~min:1 ~outputs:no_assets)

(* ------------------------------------------------------------------ *)
(* Composition: lane I-A legs, and lane I-A with lane V-A legs         *)

let test_identity_legs_compose _ =
  let arts =
    compile_artifacts ~label:"three identity legs"
      (source_lines
         [ "OWN_SCRIPT_CREDENTIAL_EQ(Self)";
           "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)";
           "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)" ])
  in
  let build ~min ~presence_output =
    base_context ~signatories:[]
    |> with_datum
         (datum ~role:policy_id ~token:token_name ~min
            ~self:(script_credential own_hash))
    |> own_context ~assets:[]
    |> with_outputs [ presence_output ]
  in
  assert_accept ~label:"three legs all satisfied" arts
    (build ~min:1
       ~presence_output:
         (d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
            [ (policy_id, token_name, 2) ]));
  assert_reject ~label:"three legs eq unsatisfied" arts
    (build ~min:1
       ~presence_output:
         (d_script_txout ~script_hash:other_hash ~lovelace:1_000_000
            [ (policy_id, token_name, 2) ]))

let test_mixed_va_ia_legs_compose _ =
  (* Lane I-A and lane V-A legs share one route: a pubkey-keyed probe and an
     own-script probe compose in policy order (ABA-10). *)
  let src =
    String.concat "\n"
      [ "CONTRACT IaOwn";
        "TARGET Cardano.PlutusV3";
        "TYPE IaDatum AS RECORD";
        "  Role AS ByteString";
        "  TokenName AS ByteString";
        "  Min AS Integer";
        "  Self AS Credential";
        "  Payer AS PaymentKeyHash";
        "END TYPE";
        "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS IaDatum";
        "    REQUIRE OUTPUT_PAID_ANY_ASSET(Payer, Role, TokenName)";
        "    REQUIRE OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let arts = compile_artifacts ~label:"va+ia legs (byte payer)" src in
  let payer = String.make 28 'B' in
  let build ~payer_output ~own_output =
    base_context ~signatories:[ payer ]
    |> with_datum
         (d_constr 0
            [ d_b policy_id; d_b token_name; d_i 0;
              script_credential own_hash; d_b payer ])
    |> own_context ~assets:[]
    |> with_outputs [ payer_output; own_output ]
  in
  assert_accept ~label:"va+ia both satisfied" arts
    (build
       ~payer_output:
         (d_txout ~pkh:payer ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ])
       ~own_output:
         (d_script_txout ~script_hash:own_hash ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ]));
  assert_reject ~label:"va+ia own leg unsatisfied" arts
    (build
       ~payer_output:
         (d_txout ~pkh:payer ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ])
       ~own_output:
         (d_script_txout ~script_hash:other_hash ~lovelace:1_000_000
            [ (policy_id, token_name, 1) ]))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-I-A definition of done (c))                 *)

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_error ~label source =
  let outcome = Canonical.compile_source ~filename:"ia_own.abas" source in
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
  assert_code_and_position ~label:"eq arity" ~code:"ABAS-E2272" ~line:13
    ~column:13
    (compile_error ~label:"eq arity"
       (source "OWN_SCRIPT_CREDENTIAL_EQ(Self, Self)"));
  assert_code_and_position ~label:"outputs-own arity" ~code:"ABAS-E2274"
    ~line:13 ~column:13
    (compile_error ~label:"outputs-own arity"
       (source
          "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName)"));
  assert_code_and_position ~label:"presence-own arity" ~code:"ABAS-E2275"
    ~line:13 ~column:13
    (compile_error ~label:"presence-own arity"
       (source "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName, Min)"));
  (* Wrong operand types reject at the operand's own position.
     OWN_SCRIPT_CREDENTIAL_EQ( : cols 13-36 callee, 37 "(", 38 first arg. *)
  assert_code_and_position ~label:"eq operand type" ~code:"ABAS-E2273"
    ~line:13 ~column:38
    (compile_error ~label:"eq operand type"
       (source "OWN_SCRIPT_CREDENTIAL_EQ(Min)"));
  (* A string literal is not a credential spelling (FAM-2/ABA-16). *)
  assert_code_and_position ~label:"eq literal credential" ~code:"ABAS-E2273"
    ~line:13 ~column:38
    (compile_error ~label:"eq literal credential"
       (source (Printf.sprintf "OWN_SCRIPT_CREDENTIAL_EQ(\"%s\")"
                   (String.concat "" (List.init 28 (fun _ -> "53"))))));
  (* OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT( : cols 13-52 callee,
     53 "(", 54/60/71 args. *)
  assert_code_and_position ~label:"policy literal" ~code:"ABAS-E2255"
    ~line:13 ~column:54
    (compile_error ~label:"policy literal"
       (source
          "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(\"policy\", TokenName, Min)"));
  assert_code_and_position ~label:"name type" ~code:"ABAS-E2256" ~line:13
    ~column:60
    (compile_error ~label:"name type"
       (source "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, Min, Min)"));
  assert_code_and_position ~label:"bound type" ~code:"ABAS-E2257" ~line:13
    ~column:71
    (compile_error ~label:"bound type"
       (source "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Role)"));
  (* A negative literal bound is trivially true and rejected (ABAS-E2261). *)
  assert_code_and_position ~label:"negative bound" ~code:"ABAS-E2261"
    ~line:13 ~column:71
    (compile_error ~label:"negative bound"
       (source "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, -1)"))

let test_function_name_collision _ =
  (* The identity spellings are reserved builtins, not user functions. *)
  let src =
    String.concat "\n"
      [ "CONTRACT IaOwn";
        "TARGET Cardano.PlutusV3";
        "TYPE IaDatum AS RECORD";
        "  Role AS ByteString";
        "  TokenName AS ByteString";
        "  Min AS Integer";
        "  Self AS Credential";
        "END TYPE";
        "FUNCTION OWN_SCRIPT_CREDENTIAL_EQ(x AS Credential) AS Boolean";
        "  RETURN TRUE";
        "END FUNCTION";
        "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS IaDatum";
        "    REQUIRE OWN_SCRIPT_CREDENTIAL_EQ(Self)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let outcome = Canonical.compile_source ~filename:"ia_fn.abas" src in
  let text = diagnostic_text outcome in
  assert_bool ("reserved FUNCTION name must be refused: " ^ text)
    (outcome.Compile.artifacts = None
    || Diagnostic.has_error outcome.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "refusal must name the reservation: %s" text)
    (contains ~needle:"reserved for OWN_SCRIPT_CREDENTIAL_EQ" text)

(* ------------------------------------------------------------------ *)
(* Mixed body + additive-only guard                                    *)

let test_mixed_body_fails_closed _ =
  (* An identity leg next to an older CONTEXT leg does not silently compile:
     the CONTEXT residual route owns the body and refuses the unknown leg,
     located at that leg. *)
  let src =
    String.concat "\n"
      [ "CONTRACT IaOwn";
        "TARGET Cardano.PlutusV3";
        "TYPE IaDatum AS RECORD";
        "  Role AS ByteString";
        "  TokenName AS ByteString";
        "  Min AS Integer";
        "  Self AS Credential";
        "  Payer AS PaymentKeyHash";
        "END TYPE";
        "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS IaDatum";
        "    REQUIRE TRANSACTION_SIGNED_BY(Payer)";
        "    REQUIRE OWN_SCRIPT_CREDENTIAL_EQ(Self)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let outcome = Canonical.compile_source ~filename:"ia_mixed.abas" src in
  let text = diagnostic_text outcome in
  assert_bool ("mixed body must not compile: " ^ text)
    (outcome.Compile.artifacts = None
    || Diagnostic.has_error outcome.Compile.diagnostics);
  (* The value route declines the mixed body (the first leg is a CONTEXT
     leg), so the CONTEXT residual owns it and its datum plan refuses the
     Credential-typed field fail-closed, located at the field. *)
  assert_bool
    (Printf.sprintf "mixed body must name the refused datum field: %s" text)
    (contains ~needle:"unsupported datum field type for \"Self\"" text)

let test_va_only_body_keeps_credential_field_refusal _ =
  (* Additive-only guard: a body using only lane V-A predicates keeps the
     pre-lane refusal for a Credential-typed datum field — the Credential
     field type opens only for lane I-A bodies. *)
  let src =
    String.concat "\n"
      [ "CONTRACT IaOwn";
        "TARGET Cardano.PlutusV3";
        "TYPE IaDatum AS RECORD";
        "  Role AS ByteString";
        "  TokenName AS ByteString";
        "  Min AS Integer";
        "  Self AS Credential";
        "END TYPE";
        "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS IaDatum";
        "    REQUIRE MINTS_ASSET_AT_LEAST(Role, TokenName, Min)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let outcome = Canonical.compile_source ~filename:"ia_va_only.abas" src in
  let text = diagnostic_text outcome in
  assert_bool ("V-A-only body with a Credential field must be refused: " ^ text)
    (outcome.Compile.artifacts = None
    || Diagnostic.has_error outcome.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "refusal must be the lane V-A datum plan diagnostic: %s"
       text)
    (contains ~needle:"unsupported datum field type for \"Self\"" text)

(* ------------------------------------------------------------------ *)

let suite =
  "ia-own-script-identity"
  >::: [ "parse positive on the CONTRACT/TARGET/VALIDATOR skeleton"
         >:: test_parse_positive;
         "check positive + residual route per predicate"
         >:: test_check_positive_and_route;
         "OWN_SCRIPT_CREDENTIAL_EQ concrete semantics"
         >:: test_own_script_credential_eq_semantics;
         "own-credential fail-closed paths (missing/pubkey own input)"
         >:: test_own_credential_fail_closed_paths;
         "same-index/different-txid spoofer never becomes the own input"
         >:: test_own_input_spoof_same_index_rejected;
         "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT concrete semantics"
         >:: test_presence_own_script_semantics;
         "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT concrete semantics"
         >:: test_outputs_own_script_semantics;
         "multiple lane I-A legs compose in source order"
         >:: test_identity_legs_compose;
         "lane I-A and lane V-A legs compose in one body"
         >:: test_mixed_va_ia_legs_compose;
         "located diagnostics (arity, types, literals, negative bounds)"
         >:: test_diagnostics;
         "reserved FUNCTION name is refused"
         >:: test_function_name_collision;
         "mixed body with a CONTEXT leg fails closed"
         >:: test_mixed_body_fails_closed;
         "V-A-only body keeps the Credential datum field refusal"
         >:: test_va_only_body_keeps_credential_field_refusal ]

let () = run_test_tt_main suite
