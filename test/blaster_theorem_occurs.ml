(* Check the same ledger collection domain in the generated Lean model
   and real UPLC evaluator. Nested Value projection helpers are independent
   of the entry checks on physical TxInfo fields. *)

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
  let cps = Cir_fixture.lower program in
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

let with_field idx items (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let txinfo' =
        match txinfo with
        | U.Constr (txinfo_tag, fields) ->
            (U.Constr
               ( txinfo_tag,
                 List.mapi
                   (fun index field ->
                     if index = idx then items
                     else field)
                   fields ) :
             U.data)
        | _ -> failwith "fixture TxInfo shape changed"
      in
      (U.Constr (tag, [ txinfo'; redeemer; script_info ]) : U.data)
  | _ -> failwith "fixture ScriptContext shape changed"

let spending_ctx outputs =
  with_field P.TxInfo.outputs (U.DataList outputs)
    (Fixture.to_script_context_data (Fixture.c01_accept_fixture ()))

let ada_value lovelace = value_of [ ("", [ ("", lovelace) ]) ]

module Pluc = Cabol_backend.Pluc_process

let read_contract_file path =
  let candidates =
    [
      Filename.concat "test" path;
      Filename.concat "../../.." (Filename.concat "test" path);
      path;
    ]
  in
  let path =
    match List.find_opt Sys.file_exists candidates with
    | Some p -> p
    | None -> path
  in
  let ic = open_in path in
  Fun.protect ~finally:(fun () -> close_in ic) (fun () ->
      really_input_string ic (in_channel_length ic))

(* --- ctf-05 [ada, NFT] fixture (owner ruling, Wave R3) ------------------ *)

let ctf05_sold_policy = String.make 28 'S'

let ctf05_sold_name = "T"

let with_script_ctx_field idx item (ctx : U.data) =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let fields =
        List.mapi
          (fun i field -> if i = idx then item else field)
          [ txinfo; redeemer; script_info ]
      in
      (U.Constr (tag, fields) : U.data)
  | _ -> failwith "fixture ScriptContext shape changed"

let ctf05_ctx output_value =
  let owner =
    Fixture.data_ledger_address ~pkh:"1111111111111111111111111111"
  in
  let datum = (U.Constr (Z.zero, [ owner ]) : U.data) in
  let output =
    (U.Constr
       ( Z.of_int P.TxOut.constr_tag,
         [ owner; output_value; no_output_datum; nothing ] ) :
      U.data)
  in
  let redeemer =
    (U.Constr
       ( Z.zero,
         [
           U.Constr
             ( Z.zero,
               [
                 U.B (Bytes.of_string ctf05_sold_policy);
                 U.B (Bytes.of_string ctf05_sold_name);
               ] );
         ] ) :
      U.data)
  in
  let script_info =
    (U.Constr
       ( Z.of_int P.ScriptInfo.spending_tag,
         [
           U.Constr
             ( Z.zero,
               [
                 U.B (Bytes.of_string "01234567890123456789012345678901");
                 U.I Z.zero;
               ] );
           U.Constr (Z.of_int P.Maybe.just_tag, [ datum ]);
         ] ) :
      U.data)
  in
  with_script_ctx_field 1 redeemer
    (with_script_ctx_field 2 script_info (spending_ctx [ output ]))

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let pluc_ctf05_verdict ~name uplc_text ctx =
  assert_bool
    (name ^ ": pluc is required for the ctf-05 [ada, NFT] replay")
    (pluc_on_path ());
  match
    Pluc.with_temp_files ~prefix:"ctf05_occurs2_" (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error message -> Error message
        | Ok () ->
            let argv =
              [| "pluc"; "--arg"; Pluc.data_constant ctx; input |]
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:60.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
             | Error failure ->
                 Error (Pluc.contained_failure_message failure)
             | Ok result -> Ok result))
  with
  | Error message -> assert_failure (name ^ " pluc: " ^ message)
  | Ok result ->
      let blob =
        Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr
      in
      if string_contains blob "(con unit ())" then `Accepted else `Rejected blob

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

(* R1-1 lovelace-first twin: 2-policy / 1-token OCCURS bounds over the
   same [VALUE-OF-OUTPUT-ASSET] walker, so a lovelace-first output
   [ada, (P,T), (P2,T2)] finds [(P,T)] at forward slot 2. *)
let occurs2_valuemap_runtime_contract expected =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. R092-OCCURS2-VALUEMAP-RUNTIME-TEST.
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
   10 SCR-INPUT-VALUE-POLICIES OCCURS 2 TIMES.
   10 SCR-INPUT-VALUE-TOKENS OCCURS 1 TIMES.
   10 SCR-OUTPUT-VALUE-POLICIES OCCURS 2 TIMES.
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

END CONTRACT R092-OCCURS2-VALUEMAP-RUNTIME-TEST.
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

(* Exact cardinality one constrains the ledger
   list: two-level match, second element => False. *)
let input_length_guard =
  "(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False \
   | _ :: inputBoundRest1 => (match inputBoundRest1 with | [] => True \
   | _ :: _ => False))"

let output_length_guard =
  "(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False \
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

let test_without_assumption _ =
  let program = parse (occurs1_contract ~assume:false ()) in
  let lean = Cabol_blaster.Blaster_gen.lean_source ~program
    ~artifact_hex:"artifacts/blaster_occurs1_noassume.single-cbor.hex" in
  assert_contains lean input_length_guard;
  assert_contains lean output_length_guard;
  assert_contains lean (output_count_prefix_view ^ " ->")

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

let check_runtime_value_map_tails2 ~expect ?(expected = 42) ~(value : U.data)
    name () =
  let program = parse (occurs2_valuemap_runtime_contract expected) in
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
    "token beyond bound contributes 0 (expect 0 accepts)" ();
  (* R1-1 lovelace-first (owner ruling 1A): with a 2-policy bound the
     walker scans forward — ada consumes bound slot 1, (P,T)=42 is
     found at slot 2, and (P2,T2)=99 is an irrelevant within-walk tail
     for a first-match lookup. A reversed walk would visit P2 first
     and (with [ada, Q, P] below) would wrongly find P within bound. *)
  check_runtime_value_map_tails2 ~expect:`Accept
    ~value:
      (value_of
         [
           ("", [ ("", 2_000_000) ]);
           (policy_p, [ ("T", 42) ]);
           (policy_q, [ ("T2", 99) ]);
         ])
    "lovelace-first within 2-policy bound finds (P,T)=42" ();
  check_runtime_value_map_tails2 ~expect:`Reject
    ~value:
      (value_of
         [
           ("", [ ("", 2_000_000) ]);
           (policy_q, [ ("T2", 99) ]);
           (policy_p, [ ("T", 42) ]);
         ])
    "lovelace-first policy beyond 2-policy bound contributes 0 \
     (expect 42 rejects)" ();
  check_runtime_value_map_tails2 ~expect:`Accept ~expected:0
    ~value:
      (value_of
         [
           ("", [ ("", 2_000_000) ]);
           (policy_q, [ ("T2", 99) ]);
           (policy_p, [ ("T", 42) ]);
         ])
    "lovelace-first policy beyond 2-policy bound contributes 0 \
     (expect 0 accepts)" ()

(* ------------------------------------------------------------------ *)
(* Case 4 — irrelevant tails                                          *)
(* ------------------------------------------------------------------ *)

let test_fixed _ =
  let program = parse occurs1_count_runtime_contract in
  let ctx outputs = evaluate_with_ctx program (spending_ctx outputs) in
  let first = txout_script (ada_value 3) in
  expect_accept "exactly one" (ctx [first]);
  expect_reject "empty table" (ctx []);
  expect_reject "unrelated extra entry" (ctx [first; txout_pubkey (ada_value 4)]);
  expect_reject "relevant extra entry" (ctx [first; first]);
  expect_reject "second position" (ctx [txout_pubkey (ada_value 4); first])

let table_contract ?(count="77 WS-N PIC 9(3).") field clause body =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TABLE-RANGE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
%s
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX-INFO.
   10 TX-ITEMS FIELD-INDEX %d OCCURS %s.
05 RED.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
   10 DATUM-ITEM.
      15 FILLER PIC X(1).
PROCEDURE DIVISION.
MAIN.
   %s.
END CONTRACT TABLE-RANGE.
|} count field clause body

let test_collections _ =
  List.iter (fun (index, map) ->
    let ctx n =
      let items = if map then
        U.Map (List.init n (fun i -> U.I (Z.of_int i), U.I Z.one))
      else U.DataList (List.init n (fun i -> U.B (Bytes.make 28 (Char.chr (65+i))))) in
      with_field index items (spending_ctx [])
    in
    let check clause body accepted =
      let program = parse (table_contract index clause body) in
      List.iter (fun n ->
        let expect = if List.mem n accepted then expect_accept else expect_reject in
        expect (Printf.sprintf "field %d, %s, length %d" index clause n)
          (evaluate_with_ctx program (ctx n))) [0; 1; 2; 3]
    in
    check "2 TIMES" "ACCEPT" [2];
    check "1 TO 2 TIMES DEPENDING ON WS-N" "ACCEPT" [1;2];
    check "0 TO 2 TIMES DEPENDING ON WS-N"
      "IF WS-N = 1 AND LENGTH OF TX-ITEMS = 1 ACCEPT ELSE REJECT END-IF" [1])
    [0,false; 1,false; 2,false; 4,true; 5,false; 6,true; 8,false;
     9,true; 10,true; 12,true; 13,false]

let test_signer_bound _ =
  let program = parse (table_contract 8 "0 TO 10 TIMES DEPENDING ON WS-N"
    "IF WS-N = LENGTH OF TX-ITEMS ACCEPT ELSE REJECT END-IF") in
  List.iter (fun n ->
    let keys = U.DataList (List.init n (fun i -> U.B (Bytes.make 28 (Char.chr (65+i))))) in
    let expect = if n > 10 then expect_reject else expect_accept in
    expect (string_of_int n) (evaluate_with_ctx program (with_field 8 keys (spending_ctx []))))
    [0;1;10;11]

let test_refusals _ =
  let range = "0 TO 10 TIMES DEPENDING ON WS-N" in
  List.iter (fun bounds ->
    let code = table_contract 8 bounds "ACCEPT" in
    match Cabol_parser.Parse.parse_string ~filename:"bounds.cabol" code with
    | Ok _ -> assert_failure ("accepted " ^ bounds)
    | Error err -> assert_equal (Some "PARSE-047") err.diagnostic_code)
    ["-1 TO 10 TIMES DEPENDING ON WS-N"; "10 TO 2 TIMES DEPENDING ON WS-N";
     "2 TO 2 TIMES DEPENDING ON WS-N"];
  let refuse code reason =
    match Cabol_cir.lower_program (parse code) with
    | Ok _ -> assert_failure ("expected refusal: " ^ reason)
    | Error (d :: _) ->
        assert_bool "located diagnostic" (Option.is_some d.primary);
        assert_contains d.message reason
    | Error [] -> assert_failure "missing diagnostic"
  in
  refuse (table_contract 3 range "ACCEPT") "requires a TxInfo collection";
  refuse (table_contract ~count:"77 X-N PIC 9(2)." 8 range "ACCEPT") "WORKING-STORAGE";
  refuse (table_contract ~count:"77 WS-N PIC 9." 8 range "ACCEPT") "wide enough";
  refuse (table_contract ~count:"77 WS-N PIC X(2)." 8 range "ACCEPT") "integer";
  refuse (table_contract 8 range "MOVE 2 TO WS-N. ACCEPT") "read-only"

(* Wave R3 (owner ruling, Option A): the real ctf-05 contract source
   with OCCURS 2 TIMES on output-value policies must accept a real
   Cardano [ada, NFT] sale output (ada first under forward ledger-map
   order, sold NFT policy second, one token per policy) on both
   Eval_reference and pluc, and must reject the sold NFT at policy
   slot 3 (beyond OCCURS 2) or absent entirely. The compiled context
   mirrors the safety-invariant counterexample shape in
   test/blaster_safety/CabolBlasterSafety/ctf/Ctf05PurchaseOffer.lean. *)
let test_ctf05_ada_nft_occurs2 _ =
  let program =
    parse
      (read_contract_file
         "contracts/ctf_05_purchase_offer_shared_sale_defect.cabol")
  in
  let check ~expect name value =
    let ctx = ctf05_ctx value in
    let uplc = compile_to_uplc program in
    let eval_outcome =
      match Eval.run_applied uplc [ U.Data ctx ] with
      | outcome when Eval.is_unit_success outcome -> `Accepted
      | Eval.Success _ -> `Rejected "non-unit success"
      | Eval.Failure msg -> `Rejected msg
      | Eval.Unsupported msg -> `Unsupported msg
    in
    let uplc_text = Cabol_uplc.Uplc_pp.string_of_program uplc in
    (* Eval_reference above is unconditional. The pluc parity check is
       skip-if-absent (mirroring test_r092_emapfold): inside nix pluc is
       on PATH and parity is asserted on all vectors; outside nix the
       suite still passes on Eval_reference alone. *)
    let pluc_outcome =
      if pluc_on_path () then Some (pluc_ctf05_verdict ~name uplc_text ctx)
      else None
    in
    (match expect with
    | `Accept ->
        expect_accept (name ^ " [Eval_reference]") eval_outcome;
        (match pluc_outcome with
        | Some `Accepted | None -> ()
        | Some (`Rejected blob) ->
            assert_failure
              (Printf.sprintf "%s [pluc]: expected accept, got: %s" name blob))
    | `Reject ->
        expect_reject (name ^ " [Eval_reference]") eval_outcome;
        (match pluc_outcome with
        | Some (`Rejected _) | None -> ()
        | Some `Accepted ->
            assert_failure (name ^ " [pluc]: expected reject, got accept")))
  in
  check ~expect:`Accept "ctf-05 [ada, NFT] at policy slot 2"
    (value_of
       [
         ("", [ ("", 2_000_000) ]);
         (ctf05_sold_policy, [ (ctf05_sold_name, 1) ]);
       ]);
  check ~expect:`Reject "ctf-05 [ada, wrong-policy, NFT] slot 3 beyond OCCURS 2"
    (value_of
       [
         ("", [ ("", 2_000_000) ]);
         (String.make 28 'Q', [ ("T2", 1) ]);
         (ctf05_sold_policy, [ (ctf05_sold_name, 1) ]);
       ]);
  check ~expect:`Reject "ctf-05 [ada] missing NFT"
    (value_of [ ("", [ ("", 2_000_000) ]) ])

let () =
  run_test_tt_main
    ("blaster-theorem-occurs"
    >::: [
           "case 1: OCCURS 1 with ASSUME — full-ledger length guards make \
            the prefix view denote the whole collection"
             >::
             test_occurs1_with_assumption_full_collection_denotation;
           "physical shape without ASSUME" >:: test_without_assumption;
           "case 3: nested policy/token tails — model contributes 0 \
            beyond OCCURS bounds"
             >:: test_occurs1_value_map_model_tails_contribute_zero;
           "case 3: nested policy/token tails — compiled runtime walker \
            agrees (differential)"
             >:: test_occurs1_value_map_runtime_differential;
           "invalid ranges and count items" >:: test_refusals;
           "fixed count rejects extra outputs" >:: test_fixed;
           "all TxInfo list and map fields" >:: test_collections;
           "signer count at 0, 1, 10 and 11" >:: test_signer_bound;
           "ctf-05 OCCURS 2: [ada, NFT] accepted (Eval_reference + pluc), \
            slot-3/missing NFT rejected"
             >:: test_ctf05_ada_nft_occurs2;
         ])
