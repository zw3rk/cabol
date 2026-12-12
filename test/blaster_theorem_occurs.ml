(* blaster_theorem_occurs — WO-D1 (blaster completion campaign 2026-09-30).

   OCCURS tails ± ASSUME VALID LEDGER CONTEXT (BLASTER_NEXT.md B3.1/B3.4):
   establish which denotation the generated theorem's bounded collection
   views carry, and that they mean the same thing as the compiled frozen
   CABOL source's runtime walkers, for relevant and irrelevant tails, with
   and without the validity assumption, including the nested
   policy/token-map tail shape.

   The four pinned interpretations (each stated in the owning test):

   1. WITH `ASSUME VALID LEDGER CONTEXT` and `OCCURS n` on inputs/outputs,
      the emitted length-at-most guards bound the FULL ledger lists to n
      elements, so a relevant second element beyond the bound is
      contradictory and the bounded prefix view denotes the full ledger
      collection.
   2. WITHOUT the assumption the same predicate denotes only the bounded
      prefix view: the tail binder is `_` and no full-ledger guard is
      emitted. The test pins this so the interpretation is stated, never
      silently chosen.
   3. Nested policy/token-map tails: entries beyond the OCCURS policy/token
      bounds contribute 0 in the generated Lean walk, and the compiled
      CABOL runtime walker (transform_v3_helpers bounded_value_of_asset
      lookup) agrees — differentially checked through the compile_to_uplc
      pipeline + Eval_reference.
   4. Irrelevant tails (elements beyond the bound the predicate does not
      mention) change neither interpretation; the bounded runtime count
      walker ignores them.

   CABOL surface frozen: existing syntax only. No Lean execution here —
   the model side is pinned structurally against the emitted Lean text,
   the runtime side behaviorally through the frozen compiler + reference
   evaluator. *)

open OUnit2

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

(* ------------------------------------------------------------------ *)
(* Harness (parse → Blaster_gen / compile → eval)                     *)
(* ------------------------------------------------------------------ *)

let parse code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_theorem_occurs.cabol" code with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "unexpected parse error: %s"
           (Cabol_parser.Parse.format_error err))

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop idx =
    if idx + needle_len > haystack_len then false
    else if String.sub haystack idx needle_len = needle then true
    else loop (idx + 1)
  in
  needle_len = 0 || loop 0

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text to contain: %s" needle)
    (string_contains haystack needle)

let assert_not_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text not to contain: %s" needle)
    (not (string_contains haystack needle))

(* Mirrors test_blaster_theorem.ml `compile_to_uplc` (frozen compiler
   pipeline: CPS transform → O1 optimize → field analysis → UPLC). *)
let compile_to_uplc program =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ();
  let cps = Cabol_cps.Transform.transform_program program in
  let cps =
    Cabol_cps.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O1 cps
  in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
    field_info cps.params cps.body

(* compile_to_uplc + Eval_reference: apply a ScriptContext Data argument
   to the compiled validator and classify the outcome. *)
let evaluate_with_ctx program ctx =
  let uplc = compile_to_uplc program in
  match Eval.run_applied uplc [ U.Data ctx ] with
  | outcome when Eval.is_unit_success outcome -> `Accepted
  | Eval.Success _ ->
      `Rejected "validator succeeded with a non-unit value"
  | Eval.Failure msg -> `Rejected msg
  | Eval.Unsupported msg -> `Unsupported msg

let expect_accept name = function
  | `Accepted -> ()
  | `Rejected msg ->
      assert_failure
        (Printf.sprintf "%s: expected accept, got reject: %s" name msg)
  | `Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: expected accept, got unsupported: %s" name msg)

let expect_reject name = function
  | `Accepted ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" name)
  | `Rejected _ -> ()
  | `Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: expected reject, got unsupported: %s" name msg)

(* ------------------------------------------------------------------ *)
(* ScriptContext fixtures (real Plutus V3 Data shapes)                *)
(* ------------------------------------------------------------------ *)

let nothing = (U.Constr (Z.of_int P.Maybe.nothing_tag, []) : U.data)

let no_output_datum =
  (U.Constr (Z.of_int P.OutputDatum.no_datum_tag, []) : U.data)

let hex_to_bytes hex =
  let digit = function
    | '0' .. '9' as c -> Char.code c - Char.code '0'
    | 'a' .. 'f' as c -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' as c -> Char.code c - Char.code 'A' + 10
    | c -> invalid_arg (Printf.sprintf "invalid hex character: %c" c)
  in
  let len = String.length hex in
  if len mod 2 <> 0 then invalid_arg "odd-length hex";
  Bytes.init (len / 2) (fun i ->
      Char.chr ((digit hex.[2 * i] lsl 4) lor (digit hex.[(2 * i) + 1])))

let pool_script_hash_hex =
  "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12"

let pool_script_hash = hex_to_bytes pool_script_hash_hex

(* Nested Value: Map CurrencySymbol (Map TokenName Integer). *)
let value_of entries =
  U.Map
    (List.map
       (fun (policy, tokens) ->
         ( U.B (Bytes.of_string policy),
           U.Map
             (List.map
                (fun (name, quantity) ->
                  (U.B (Bytes.of_string name), U.I (Z.of_int quantity)))
                tokens) ))
       entries)

let txout_script value =
  (U.Constr
    ( Z.of_int P.TxOut.constr_tag,
      [ Fixture.data_ledger_script_address
          ~script_hash:(Bytes.to_string pool_script_hash);
        value;
        no_output_datum;
        nothing ] ) : U.data)

let txout_pubkey value =
  (U.Constr
    ( Z.of_int P.TxOut.constr_tag,
      [ Fixture.data_ledger_address ~pkh:"a-pkh";
        value;
        no_output_datum;
        nothing ] ) : U.data)

(* Swap TxInfo.outputs (field P.TxInfo.outputs) of a spending fixture. *)
let with_outputs outputs (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let txinfo' =
        match txinfo with
        | U.Constr (txinfo_tag, fields) ->
            (U.Constr
               ( txinfo_tag,
                 List.mapi
                   (fun index field ->
                     if index = P.TxInfo.outputs then U.DataList outputs
                     else field)
                   fields ) :
             U.data)
        | _ -> failwith "fixture TxInfo shape changed"
      in
      (U.Constr (tag, [ txinfo'; redeemer; script_info ]) : U.data)
  | _ -> failwith "fixture ScriptContext shape changed"

let spending_ctx outputs =
  with_outputs outputs
    (Fixture.to_script_context_data (Fixture.c01_accept_fixture ()))

let ada_value lovelace = value_of [ ("", [ ("", lovelace) ]) ]

(* ------------------------------------------------------------------ *)
(* Contracts                                                          *)
(* ------------------------------------------------------------------ *)

let pool_script_select =
  Printf.sprintf
    {|ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT POOL-SCRIPT ASSIGN TO
        SCRIPT-HASH "%s".|}
    pool_script_hash_hex

(* Case 1 (+ case 2 twin): OCCURS 1 on inputs and outputs; the count
   predicate is one where a SECOND script output would be relevant — it
   would change a full-collection count but not a prefix count. *)
let occurs1_contract ?(assume = true) ?(contract_id = "BLASTER-OCCURS1-TEST")
    ?(theorem_name = "OCCURS1-BOUNDED-OUTPUT-COUNT-IMPLIES-ACCEPTS") () =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
%s

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POOL-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 POOL-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 POOL-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM %s.
   FOR SPENDING.
%s   IF OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1
      THEN SCRIPT ACCEPTS.
END-THEOREM.

END CONTRACT %s.
|}
    contract_id pool_script_select theorem_name
    (if assume then "   ASSUME VALID LEDGER CONTEXT.\n" else "")
    contract_id

(* Case 3 (model side): nested policy/token-map OCCURS bounds + an
   indexed asset-total predicate walking txInfoInputs[0].value. *)
let occurs1_valuemap_contract =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-OCCURS1-VALUEMAP-TEST.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
%s

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POOL-TRANSACTION.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 POOL-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(32) USAGE ASSET-NAME.
   10 EXPECTED-QUANTITY PIC S9(18) USAGE TOKEN-AMOUNT.
05 SCRIPT-INFO.
10 POOL-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM OCCURS1-BOUNDED-INDEXED-ASSET-TOTAL.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF INPUT 0 AT SCRIPT-HASH POOL-SCRIPT
           CONTAINING ASSET EXPECTED-POLICY-ID OF POOL-REDEEMER
                            EXPECTED-ASSET-NAME OF POOL-REDEEMER
           TOTAL-QUANTITY EXPECTED-QUANTITY OF POOL-REDEEMER
      THEN SCRIPT ACCEPTS.
END-THEOREM.

END CONTRACT BLASTER-OCCURS1-VALUEMAP-TEST.
|}
    pool_script_select

(* 28-byte currency symbols (verbatim ASCII), as CBL-88 requires of
   the policy operand; the token operand stays the 1-byte name. *)
let policy_p = String.make 28 'P'
let policy_q = String.make 28 'Q'

(* Case 3 (runtime twin): the same OCCURS value-map bounds, exercised
   through the compiled FUNCTION VALUE-OF-OUTPUT-ASSET walker over
   txInfo.outputs[0].value. Expected quantity is a literal so each
   variant is an independent source. The policy operand is a 28-byte
   alphanumeric literal, which compiles to a verbatim ASCII
   bytestring of the width CBL-88 admits in a currency-symbol
   position. *)
let occurs1_valuemap_runtime_contract expected =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-OCCURS1-VALUEMAP-RUNTIME-TEST.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-CHECK.
   05 WS-QUANTITY PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POOL-TRANSACTION.
   10 SCR-INPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-TOKENS OCCURS 1 TIMES.
05 POOL-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 POOL-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    COMPUTE WS-QUANTITY =
       FUNCTION VALUE-OF-OUTPUT-ASSET(0, "%s", "T").
    IF WS-QUANTITY = %d
       ACCEPT
    ELSE
       REJECT
    END-IF.

END CONTRACT BLASTER-OCCURS1-VALUEMAP-RUNTIME-TEST.
|}
    policy_p expected

(* Case 4 (runtime): irrelevant tail — OCCURS 1 on outputs and a count
   predicate whose relevant element is the first script output. *)
let occurs1_count_runtime_contract =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-OCCURS1-COUNT-RUNTIME-TEST.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
%s

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-CHECK.
   05 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POOL-TRANSACTION.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 1 TIMES.
05 POOL-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 POOL-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    COMPUTE WS-COUNT =
       FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT(POOL-SCRIPT).
    IF WS-COUNT = 1
       ACCEPT
    ELSE
       REJECT
    END-IF.

END CONTRACT BLASTER-OCCURS1-COUNT-RUNTIME-TEST.
|}
    pool_script_select

(* ------------------------------------------------------------------ *)
(* Expected Lean fragments                                            *)
(* ------------------------------------------------------------------ *)

(* theorem_list_length_at_most_guard for limit 1 bounds the FULL ledger
   list: two-level match, second element => False. *)
let input_length_guard =
  "(match ctx.scriptContextTxInfo.txInfoInputs with | [] => True \
   | _ :: inputBoundRest1 => (match inputBoundRest1 with | [] => True \
   | _ :: _ => False))"

let output_length_guard =
  "(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => True \
   | _ :: outputBoundRest1 => (match outputBoundRest1 with | [] => True \
   | _ :: _ => False))"

(* lean_bounded_data_exact_count_prop limit=1 expected=1: the bounded
   prefix view with an ignored (`_`) tail binder. *)
let output_count_prefix_view =
  "(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False \
   | outputData1 :: _ => (true = cabolHasScriptAddress \
   cabolScriptHash_pool_script outputData1))"

(* ------------------------------------------------------------------ *)
(* Case 1 — WITH ASSUME VALID LEDGER CONTEXT                          *)
(* ------------------------------------------------------------------ *)

(* The length-at-most guards are emitted against the full ledger lists
   (ctx.scriptContextTxInfo.txInfoInputs / txInfoOutputs), not a prefix
   slice. Combined with the prefix-view predicate they mean: the
   predicate denotes the FULL ledger collection, because the guard makes
   any second element contradictory — a "relevant second element" cannot
   exist in a satisfying context, so counting the prefix counts
   everything there is. *)
let test_occurs1_with_assumption_full_collection_denotation _ =
  let program = parse (occurs1_contract ()) in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_occurs1_assume.single-cbor.hex"
  in
  (* The full-ledger bound guards are emitted as hypotheses. *)
  assert_contains lean input_length_guard;
  assert_contains lean output_length_guard;
  (* ...stated as hypothesis arrows, i.e. assumed, not proved. *)
  assert_contains lean (input_length_guard ^ " ->");
  assert_contains lean (output_length_guard ^ " ->");
  (* The predicate itself is the bounded prefix view with the tail
     binder `_`: under the guards above, that view covers the whole
     collection (documented denotation). *)
  assert_contains lean (output_count_prefix_view ^ " ->")

(* ------------------------------------------------------------------ *)
(* Case 2 — WITHOUT the assumption                                    *)
(* ------------------------------------------------------------------ *)

(* Honesty requirement: the same source without ASSUME VALID LEDGER
   CONTEXT keeps the identical bounded prefix view but emits NO
   full-ledger length guard, so the theorem's predicate denotes only the
   first OCCURS-bound elements. A ledger state with a second script
   output would satisfy a full-collection reading differently; this test
   pins that the generated theorem takes the prefix reading in that
      case — stated here, never silently chosen. *)
let test_occurs1_without_assumption_prefix_view_denotation _ =
  let program = parse (occurs1_contract ~assume:false ()) in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_occurs1_noassume.single-cbor.hex"
  in
  (* No full-ledger bound guard exists in either list. *)
  assert_not_contains lean "inputBoundRest1";
  assert_not_contains lean "outputBoundRest1";
  (* The predicate is the same bounded prefix view as case 1 — the
     bounded CABOL view, tail binder ignored. *)
  assert_contains lean (output_count_prefix_view ^ " ->")

(* ------------------------------------------------------------------ *)
(* Case 3 — nested policy/token-map tails                             *)
(* ------------------------------------------------------------------ *)

(* Model side: with the value-map OCCURS bounds at 1/1 the generated
   walk visits policy position 1 and, under it, token position 1; every
   exhausted position beyond a bound contributes 0 and positions beyond
   the bound are never visited (tail binder `_`). *)
let test_occurs1_value_map_model_tails_contribute_zero _ =
  let program = parse occurs1_valuemap_contract in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:
        "artifacts/blaster_occurs1_valuemap.single-cbor.hex"
  in
  (* Policy position 1 matches, then the token walk under its map. *)
  assert_contains lean
    "(match inputData.txInInfoResolved.txOutValue with \
     | [] => (0 : PlutusCore.Integer.Integer) \
     | (Data.B policyKey1, Data.Map tokenMap1) :: _ => \
     if (cabolBytes_expected_policy_id_of_pool_redeemer ctx) == policyKey1 \
     then (match tokenMap1 with";
  (* Token position 1 matches; a second token entry is never visited and
     both exhausted branches denote 0. *)
  assert_contains lean
    "| (Data.B tokenKey1, Data.I tokenAmount1) :: _ => \
     if (cabolTokenName_expected_asset_name_of_pool_redeemer ctx) == \
     tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) \
     | _ :: _ => (0 : PlutusCore.Integer.Integer))";
  (* Policy walk exhausted branches denote 0 too (outer type ascription
     closes the policy-level match). *)
  assert_contains lean
    "| _ :: _ => (0 : PlutusCore.Integer.Integer)) \
     : PlutusCore.Integer.Integer)";
  (* The unbounded helper must not be emitted when the OCCURS bounds
     exist — the bounded walk is the emitted denotation. *)
  assert_not_contains lean
    "cabolAssetQuantityInValue \
     (cabolBytes_expected_policy_id_of_pool_redeemer ctx)"

(* Runtime differential: the same source shape compiled through the
   frozen compiler and evaluated with Eval_reference. The bounded
   runtime walker must agree with the model: a matching (policy, token)
   within the 1/1 bounds is found; the same pair beyond either bound
   contributes 0. *)
let check_runtime_value_map_tails ~expect ?(expected = 42) ~(value : U.data)
    name () =
  let program = parse (occurs1_valuemap_runtime_contract expected) in
  let outcome = evaluate_with_ctx program (spending_ctx [ txout_pubkey value ]) in
  match expect with
  | `Accept -> expect_accept name outcome
  | `Reject -> expect_reject name outcome

let test_occurs1_value_map_runtime_differential _ =
  (* Within both bounds: found (the second policy is an irrelevant
     tail for a lookup — it must not change the result). *)
  check_runtime_value_map_tails ~expect:`Accept
    ~value:(value_of [ (policy_p, [ ("T", 42) ]); (policy_q, [ ("T", 99) ]) ])
    "within bounds finds (P,T)=42" ();
  (* Matching policy beyond the 1-policy bound: the walker contributes 0
     — the = 42 twin rejects and an = 0 source accepts. *)
  check_runtime_value_map_tails ~expect:`Reject
    ~value:(value_of [ (policy_q, [ ("T", 7) ]); (policy_p, [ ("T", 42) ]) ])
    "policy beyond bound contributes 0 (expect 42 rejects)" ();
  check_runtime_value_map_tails ~expect:`Accept
    ~expected:0
    ~value:(value_of [ (policy_q, [ ("T", 7) ]); (policy_p, [ ("T", 42) ]) ])
    "policy beyond bound contributes 0 (expect 0 accepts)" ();
  (* Matching token beyond the 1-token bound under the matched policy:
     contributes 0 both ways. *)
  check_runtime_value_map_tails ~expect:`Reject
    ~value:(value_of [ (policy_p, [ ("Z", 5); ("T", 42) ]) ])
    "token beyond bound contributes 0 (expect 42 rejects)" ();
  check_runtime_value_map_tails ~expect:`Accept
    ~expected:0
    ~value:(value_of [ (policy_p, [ ("Z", 5); ("T", 42) ]) ])
    "token beyond bound contributes 0 (expect 0 accepts)" ()

(* ------------------------------------------------------------------ *)
(* Case 4 — irrelevant tails                                          *)
(* ------------------------------------------------------------------ *)

(* An output beyond the OCCURS bound that the predicate does not mention
   must not change either interpretation: the bounded prefix view ignores
   it (`_` tail; case 1 additionally makes its existence contradictory),
   and a full-collection reading counts it as non-matching. The compiled
   runtime walker must agree — differentially checked. *)
let test_occurs1_irrelevant_tail_runtime_differential _ =
  let program = parse occurs1_count_runtime_contract in
  let ctx outputs = evaluate_with_ctx program (spending_ctx outputs) in
  (* Irrelevant pubkey tail beyond the bound: count stays 1. *)
  expect_accept "irrelevant tail"
    (ctx [ txout_script (ada_value 3); txout_pubkey (ada_value 4) ]);
  (* Relevant tail (a second script output beyond the bound): the
     compiled walker still counts 1 — the bounded CABOL view. Under
     ASSUME VALID LEDGER CONTEXT this state is contradictory (case 1's
     full-ledger guard), so both interpretations coincide there; without
     the assumption this run pins the walker to the prefix reading, the
     same reading pinned for the model in case 2. *)
  expect_accept "relevant tail beyond bound still ignored"
    (ctx
       [ txout_script (ada_value 3);
         txout_script (ada_value 5) ]);
  (* The same script output at position 2 with a NON-script first
     element: beyond the bound it is invisible to the count (0), the
     exact twin of the model's `_`-tail walk. *)
  expect_reject "script output beyond bound invisible"
    (ctx
       [ txout_pubkey (ada_value 4);
         txout_script (ada_value 3) ])

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    ("blaster-theorem-occurs"
    >::: [
           "case 1: OCCURS 1 with ASSUME — full-ledger length guards make \
            the prefix view denote the whole collection"
             >::
             test_occurs1_with_assumption_full_collection_denotation;
           "case 2: OCCURS 1 without ASSUME — predicate pinned to the \
            bounded prefix view"
             >::
             test_occurs1_without_assumption_prefix_view_denotation;
           "case 3: nested policy/token tails — model contributes 0 \
            beyond OCCURS bounds"
             >:: test_occurs1_value_map_model_tails_contribute_zero;
           "case 3: nested policy/token tails — compiled runtime walker \
            agrees (differential)"
             >:: test_occurs1_value_map_runtime_differential;
           "case 4: irrelevant tails change neither interpretation \
            (differential)"
             >:: test_occurs1_irrelevant_tail_runtime_differential;
         ])
