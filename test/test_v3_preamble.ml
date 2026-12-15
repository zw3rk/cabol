(** S-02A: the ordinary CABOL V3 preamble must fail closed on its declared
    ScriptContext, TxInfo, and selected ScriptInfo schemas. *)

open OUnit2

module A = Cabol_common.Ast
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Backend = Cabol_backend

type purpose_case = {
  label : string;
  purpose : A.script_purpose;
  script_tag : int;
  script_arity : int;
}

let cases =
  [ { label = "minting"; purpose = A.Minting;
      script_tag = P.ScriptInfo.minting_tag; script_arity = 1 };
    { label = "spending"; purpose = A.Spending;
      script_tag = P.ScriptInfo.spending_tag; script_arity = 2 };
    { label = "rewarding"; purpose = A.Rewarding;
      script_tag = P.ScriptInfo.rewarding_tag; script_arity = 1 };
    { label = "certifying"; purpose = A.Certifying;
      script_tag = P.ScriptInfo.certifying_tag; script_arity = 2 };
    { label = "voting"; purpose = A.Voting;
      script_tag = P.ScriptInfo.voting_tag; script_arity = 1 };
    { label = "proposing"; purpose = A.Proposing;
      script_tag = P.ScriptInfo.proposing_tag; script_arity = 2 } ]

let z n = Z.of_int n
let i n = U.I (z n)
let b text = U.B (Bytes.of_string text)
let constr tag fields = (U.Constr (z tag, fields) : U.data)

let txinfo () =
  constr 0 (List.init 16 (fun index -> i index))

let default_redeemer = constr 9 [ b "redeemer" ]
let datum = constr 0 []
let tx_out_ref = constr 0 [ b "txid"; i 0 ]
let extra = constr 0 []

let script_info c =
  match c.purpose with
  | A.Minting -> constr c.script_tag [ b "policy" ]
  | A.Spending -> constr c.script_tag [ tx_out_ref; constr 0 [ datum ] ]
  | A.Rewarding -> constr c.script_tag [ constr 0 [ b "stake" ] ]
  | A.Certifying -> constr c.script_tag [ i 0; constr 0 [] ]
  | A.Voting -> constr c.script_tag [ constr 0 [] ]
  | A.Proposing ->
      constr c.script_tag
        [ i 0; constr 0 [ i 0; constr 0 [ b "stake" ]; constr 6 [] ] ]

let context ?(context_tag = 0) ?(context_fields = None) ?(tx = None)
    ?(redeemer_data_opt = None) ?(info = None) () =
  let tx = Option.value tx ~default:(txinfo ()) in
  let redeemer_data =
    Option.value redeemer_data_opt ~default:default_redeemer
  in
  let info = Option.value info ~default:redeemer_data in
  let fields =
    Option.value context_fields ~default:[ tx; redeemer_data; info ]
  in
  constr context_tag fields

let valid_context c =
  context ~tx:(Some (txinfo ())) ~info:(Some (script_info c)) ()

let with_script_info _c tag fields =
  context ~tx:(Some (txinfo ())) ~info:(Some (constr tag fields)) ()

let source_for c =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-%s.
SCRIPT-PURPOSE. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT S02A-%s.
|}
    c.label
    (match c.purpose with
     | A.Minting -> "MINTING"
     | A.Spending -> "SPENDING"
     | A.Rewarding -> "REWARDING"
     | A.Certifying -> "CERTIFYING"
     | A.Voting -> "VOTING"
     | A.Proposing -> "PROPOSING")
    c.label

(** Lane 95 reader twin: the same untagged spending shape, but the body
    reads the datum field, so Nothing must still reject fail-closed with
    the named check. *)
let spending_reader_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-READER.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF D-AMOUNT IS NOT LESS THAN 0
       ACCEPT
    ELSE
       REJECT BECAUSE "NEG"
    END-IF.

END CONTRACT S02A-SPENDING-READER.
|}

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let starts_with ~prefix value =
  let prefix_length = String.length prefix in
  String.length value >= prefix_length
  && String.sub value 0 prefix_length = prefix

let rec is_raw_txinfo raw = function
  | Cabol_cps.Cps_ast.TLocated (_, t) -> is_raw_txinfo raw t
  | Cabol_cps.Cps_ast.TVar v -> v = raw
  | _ -> false

let rec count_raw_txinfo_decodes raw = function
  | Cabol_cps.Cps_ast.TLocated (_, term) ->
      count_raw_txinfo_decodes raw term
  | Cabol_cps.Cps_ast.TPrimApp
      (Cabol_cps.Cps_ast.PUnConstrData,
       [ arg ], _) ->
      if is_raw_txinfo raw arg then 1 else 0
  | Cabol_cps.Cps_ast.TPrimApp (_, args, _) ->
      count_raw_txinfo_decodes_in_args raw args
  | Cabol_cps.Cps_ast.TLet (_, value, body) ->
      count_raw_txinfo_decodes raw value + count_raw_txinfo_decodes raw body
  | Cabol_cps.Cps_ast.TLetCont (_, _, cont_body, body) ->
      count_raw_txinfo_decodes raw cont_body
      + count_raw_txinfo_decodes raw body
  | Cabol_cps.Cps_ast.TIf (condition, then_branch, else_branch) ->
      count_raw_txinfo_decodes raw condition
      + count_raw_txinfo_decodes raw then_branch
      + count_raw_txinfo_decodes raw else_branch
  | Cabol_cps.Cps_ast.TApp (function_term, args) ->
      count_raw_txinfo_decodes raw function_term
      + count_raw_txinfo_decodes_in_args raw args
  | Cabol_cps.Cps_ast.TContApp (_, args) ->
      count_raw_txinfo_decodes_in_args raw args
  | Cabol_cps.Cps_ast.TSelect (term, _) -> count_raw_txinfo_decodes raw term
  | Cabol_cps.Cps_ast.THalt term -> count_raw_txinfo_decodes raw term
  | Cabol_cps.Cps_ast.TConstr (_, fields) ->
      count_raw_txinfo_decodes_in_args raw fields
  | Cabol_cps.Cps_ast.TCase (s, branches) ->
      count_raw_txinfo_decodes raw s
      + count_raw_txinfo_decodes_in_args raw branches
  | Cabol_cps.Cps_ast.TValue _
  | Cabol_cps.Cps_ast.TVar _
  | Cabol_cps.Cps_ast.TError _ -> 0

and count_raw_txinfo_decodes_in_args raw args =
  List.fold_left
    (fun count arg -> count + count_raw_txinfo_decodes raw arg) 0 args

let rec count_binding_prefix prefix = function
  | Cabol_cps.Cps_ast.TLocated (_, term) ->
      count_binding_prefix prefix term
  | Cabol_cps.Cps_ast.TLetCont (_, params, cont_body, body) ->
      (List.fold_left
         (fun count param ->
           if starts_with ~prefix param then count + 1 else count)
         0 params)
      + count_binding_prefix prefix cont_body
      + count_binding_prefix prefix body
  | Cabol_cps.Cps_ast.TLet (name, value, body) ->
      (if starts_with ~prefix name then 1 else 0)
      + count_binding_prefix prefix value
      + count_binding_prefix prefix body
  | Cabol_cps.Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left
        (fun count arg -> count + count_binding_prefix prefix arg)
        0 args
  | Cabol_cps.Cps_ast.TIf (condition, then_branch, else_branch) ->
      count_binding_prefix prefix condition
      + count_binding_prefix prefix then_branch
      + count_binding_prefix prefix else_branch
  | Cabol_cps.Cps_ast.TApp
      (TValue (VBuiltin "lambda"), [TVar name; body]) ->
      (* List Case introduces head and tail as lambda binders. *)
      (if starts_with ~prefix name then 1 else 0) + count_binding_prefix prefix body
  | Cabol_cps.Cps_ast.TApp (function_term, args) ->
      count_binding_prefix prefix function_term
      + List.fold_left
          (fun count arg -> count + count_binding_prefix prefix arg)
          0 args
  | Cabol_cps.Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun count arg -> count + count_binding_prefix prefix arg)
        0 args
  | Cabol_cps.Cps_ast.TSelect (term, _) ->
      count_binding_prefix prefix term
  | Cabol_cps.Cps_ast.THalt term -> count_binding_prefix prefix term
  | Cabol_cps.Cps_ast.TConstr (_, fields) ->
      List.fold_left
        (fun count f -> count + count_binding_prefix prefix f)
        0 fields
  | Cabol_cps.Cps_ast.TCase (s, branches) ->
      count_binding_prefix prefix s
      + List.fold_left
          (fun count b -> count + count_binding_prefix prefix b)
          0 branches
  | Cabol_cps.Cps_ast.TValue _
  | Cabol_cps.Cps_ast.TVar _
  | Cabol_cps.Cps_ast.TError _ -> 0

let rec count_primop primop = function
  | Cabol_cps.Cps_ast.TLocated (_, term) -> count_primop primop term
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      (if op = primop then 1 else 0)
      + List.fold_left
          (fun count arg -> count + count_primop primop arg) 0 args
  | Cabol_cps.Cps_ast.TLet (_, value, body) ->
      count_primop primop value + count_primop primop body
  | Cabol_cps.Cps_ast.TLetCont (_, _, cont_body, body) ->
      count_primop primop cont_body + count_primop primop body
  | Cabol_cps.Cps_ast.TIf (condition, then_branch, else_branch) ->
      count_primop primop condition
      + count_primop primop then_branch
      + count_primop primop else_branch
  | Cabol_cps.Cps_ast.TApp (function_term, args) ->
      count_primop primop function_term
      + List.fold_left
          (fun count arg -> count + count_primop primop arg) 0 args
  | Cabol_cps.Cps_ast.TContApp (_, args) ->
      List.fold_left
        (fun count arg -> count + count_primop primop arg) 0 args
  | Cabol_cps.Cps_ast.TSelect (term, _)
  | Cabol_cps.Cps_ast.THalt term -> count_primop primop term
  | Cabol_cps.Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun count f -> count + count_primop primop f) 0 fields
  | Cabol_cps.Cps_ast.TCase (s, branches) ->
      count_primop primop s
      + List.fold_left (fun count b -> count + count_primop primop b) 0 branches
  | Cabol_cps.Cps_ast.TValue _
  | Cabol_cps.Cps_ast.TVar _
  | Cabol_cps.Cps_ast.TError _ -> 0

let test_plutus_v3_script_info_tags _ =
  assert_equal 0 P.ScriptInfo.minting_tag;
  assert_equal 1 P.ScriptInfo.spending_tag;
  assert_equal 2 P.ScriptInfo.rewarding_tag;
  assert_equal 3 P.ScriptInfo.certifying_tag;
  assert_equal 4 P.ScriptInfo.voting_tag;
  assert_equal 5 P.ScriptInfo.proposing_tag

let ledger_context_off_cli =
  match
    Cabol_common.Check_policy.add_unchecked
      Cabol_common.Check_policy.empty_cli "ledger-context"
  with
  | Ok cli -> cli
  | Error message ->
      failwith ("ledger-context is a known check class: " ^ message)

let compile ?(optimization = None) ?(check_cli = Cabol_common.Check_policy.empty_cli) ?source c =
  let source = Option.value source ~default:(source_for c) in
  let filename = "s02a_" ^ c.label ^ ".cabol" in
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error error ->
      assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program ->
      let entry_loc =
        match program.procedure.node.paragraphs with
        | paragraph :: _ -> paragraph.loc
        | [] -> program.procedure.loc
      in
      let cps, synthetic_loc_map =
        Cir_fixture.lower_with_locations ~optimization
          ~check_cli program
      in
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
      let decl_locs, use_locs =
        Cabol_cps.Add_locations_enhanced.build_split_loc_map program
      in
      let synthetic_names = List.map fst synthetic_loc_map in
      let source_map_locs =
        { Backend.Backend_input.loc_map = use_locs @ synthetic_loc_map @ decl_locs;
          use_locs;
          use_site_names = List.map fst use_locs @ synthetic_names;
          output_file = filename ^ ".uplc" }
      in
      let input =
        { Backend.Backend_input.program = cps;
          source_files = [ { path = filename; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = Some source_map_locs }
      in
      let config =
        { (Backend.Backend_config.default ()) with
          emit_source_map = true;
          pretty = true }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | None ->
          assert_failure
            (Printf.sprintf "%s compile failed: %s" c.label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string outcome.diagnostics)))
      | Some artifact -> (artifact, input, entry_loc)

let eval artifact data =
  Backend.Eval_reference.evaluate_validator_with_data artifact data

let assert_accept c artifact data =
  match eval artifact data with
  | Backend.Eval_reference.Success _ as outcome when
      Backend.Eval_reference.is_unit_success outcome -> ()
  | outcome ->
      assert_failure
        (Printf.sprintf "%s: valid context must accept, got %s" c.label
           (Backend.Eval_reference.string_of_outcome outcome))

let assert_reject c artifact label data =
  match eval artifact data with
  | Backend.Eval_reference.Failure message ->
      Printf.printf "S-02A %s reject %-32s: %s\n%!" c.label label message
  | outcome ->
      assert_failure
        (Printf.sprintf "%s: %s must reject, got %s" c.label label
           (Backend.Eval_reference.string_of_outcome outcome))

(** Lane 48r2 S2: under the default profile every malformed ScriptInfo
    ends in the script error term — never an evaluator fault, never an
    accept. *)
let assert_reject_check c artifact label data =
  match eval artifact data with
  | Backend.Eval_reference.Failure "error term" -> ()
  | Backend.Eval_reference.Failure message ->
      assert_failure
        (Printf.sprintf "%s: %s must end in the error term, got fault: %s"
           c.label label message)
  | outcome ->
      assert_failure
        (Printf.sprintf "%s: %s must reject, got %s" c.label label
           (Backend.Eval_reference.string_of_outcome outcome))

(** Lane 48r2 S2: ill-typed first-level payloads per purpose (the
    review's worked holes), plus nested tag-bound violations. *)
let payload_ill_fields c =
  match c.purpose with
  | A.Minting -> [ [ i 0 ] ]
  | A.Spending ->
      [ [ i 5; constr 0 [ datum ] ];
        [ constr 0 [ b "txid"; b "not-an-int" ]; constr 0 [ datum ] ];
        [ constr 0 [ i 5 ]; constr 0 [ datum ] ] ]
  | A.Rewarding -> [ [ i 5 ] ]
  | A.Certifying ->
      [ [ b "not-an-index"; constr 0 [] ];
        [ i 0; i 0 ];
        [ i 0; constr 11 [] ] ]
  | A.Voting -> [ [ i 5 ]; [ constr 3 [] ] ]
  | A.Proposing ->
      [ [ b "not-an-index"; constr 0 [] ];
        [ i 0; i 0 ];
        [ i 0; constr 0 [ i 0; constr 0 [ b "return" ]; constr 7 [] ] ] ]

let test_v3_payload_law _ =
  List.iter
    (fun c ->
      let artifact, _, _ = compile c in
      assert_accept c artifact (valid_context c);
      List.iteri
        (fun index fields ->
          assert_reject_check c artifact
            (Printf.sprintf "ill-typed payload %d" index)
            (with_script_info c c.script_tag fields))
        (payload_ill_fields c);
      assert_reject_check c artifact "zero ScriptInfo fields"
        (with_script_info c c.script_tag []))
    cases

(** Lane 48r2 S2 follow-up: with ledger-context off the payload gate
    must still accept ledger-buildable ScriptInfo (the raw projection
    unwraps the constructor first; projecting the [Data] value itself
    faulted on spending/rewarding/proposing). Only the purpose tag
    stays: a wrong tag still rejects, and zero fields still fail
    closed in the short projection. Nested ill-typed content is
    unchecked under ledger-off (it may accept), so it has no cell
    here. *)
let other_script_info c =
  let other =
    List.find (fun d -> d.purpose <> c.purpose) cases
  in
  match script_info other with
  | U.Constr (_, fields) -> (other.script_tag, fields)
  | _ -> assert_failure "script_info must be a Constr"

let test_v3_payload_law_ledger_off _ =
  List.iter
    (fun c ->
      let artifact, _, _ = compile ~check_cli:ledger_context_off_cli c in
      assert_accept c artifact (valid_context c);
      let other_tag, other_fields = other_script_info c in
      assert_reject c artifact "other purpose tag still rejects"
        (with_script_info c other_tag other_fields);
      assert_reject c artifact "zero fields never accept"
        (with_script_info c c.script_tag []))
    cases

(** B1 (2026-11-05): the minting currency kind probe carries
    [~unwraps:true] and the S-02A body never reads the payload, so at the
    default (O3/D2) level the probe drops. The drop must not trust the
    caller flag: [require_kind] emits the forced [unBData] itself, so a
    wrong-kind currency symbol faults instead of accepting. At -O1 the
    named check stays and the same inputs end in the error term. *)
let minting_case =
  List.find (fun c -> c.purpose = A.Minting) cases

let wrong_kind_currencies =
  [ ("integer", i 0);
    ("map", U.Map []);
    ("empty list", U.DataList []);
    ("constructor", constr 0 []) ]

let test_v3_minting_currency_kind_forced _ =
  let c = minting_case in
  let default_artifact, _, _ =
    compile ~optimization:(Some Cabol_common.Optimization_level.O3) c
  in
  assert_accept c default_artifact (valid_context c);
  List.iter
    (fun (label, currency) ->
      match eval default_artifact (with_script_info c c.script_tag [ currency ]) with
      | Backend.Eval_reference.Failure "unBData: expected B Data" -> ()
      | outcome ->
          assert_failure
            (Printf.sprintf "%s: default wrong-kind currency %s must fault in \
                             unBData, got %s" c.label label
               (Backend.Eval_reference.string_of_outcome outcome)))
    wrong_kind_currencies;
  let o1_artifact, _, _ =
    compile ~optimization:(Some Cabol_common.Optimization_level.O1) c
  in
  assert_accept c o1_artifact (valid_context c);
  List.iter
    (fun (label, currency) ->
      assert_reject_check c o1_artifact
        (Printf.sprintf "O1 wrong-kind currency %s" label)
        (with_script_info c c.script_tag [ currency ]))
    wrong_kind_currencies

(** Migrated exact-list seam: the spending ScriptInfo carries exactly
    two fields. Through the real CIR route a well-formed two-field
    ScriptInfo accepts while short and long field lists reject — the
    compiled form of the former exact-list helper shape assertion,
    without pinning its primop walk. *)
let test_exact_list_helper_shape _ =
  let c = List.find (fun c -> c.purpose = A.Spending) cases in
  let source = source_for c in
  let filename = "s02a_" ^ c.label ^ ".cabol" in
  let program =
    match Cabol_parser.Parse.parse_string ~filename source with
    | Ok program -> program
    | Error error ->
        assert_failure (Cabol_parser.Parse.format_error error)
  in
  let level = Cabol_common.Optimization_level.O1 in
  let policy =
    Cabol_common.Check_policy.with_d2_for_level level
      (Cabol_common.Check_policy.merge
         ~cli:Cabol_common.Check_policy.empty_cli
         ~source:program.environment.node.check_directives)
  in
  let cps =
    match Cabol_cir.lower_cps ~source_path:filename ~policy program with
    | Ok cps -> cps
    | Error ds ->
        assert_failure
          (String.concat "; "
             (List.map Backend.Diagnostic.to_string ds))
  in
  let input : Backend.Backend_input.t =
    { Backend.Backend_input.program = cps;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Backend.Backend_input.No_fields;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None }
  in
  let config =
    { (Backend.Backend_config.default ()) with optimization = level }
  in
  let outcome = Backend.Compile.compile_from_cps config input in
  let artifact =
    match outcome.artifacts with
    | Some artifact -> artifact
    | None ->
        assert_failure
          (String.concat "; "
             (List.map Backend.Diagnostic.to_string outcome.diagnostics))
  in
  assert_accept c artifact (valid_context c);
  assert_reject c artifact "exact-list short ScriptInfo"
    (with_script_info c c.script_tag [ tx_out_ref ]);
  assert_reject c artifact "exact-list long ScriptInfo"
    (with_script_info c c.script_tag
       [ tx_out_ref; constr 0 [ datum ]; constr 0 [] ])

let test_txinfo_decode_once_with_consuming_wrappers _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-decode-once-consuming-wrappers.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH ORACLE-SCRIPT.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-INPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OUTPUTS PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-PRICE PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 2 TIMES.
   10 SCR-REFERENCE-INPUTS FIELD-INDEX REFERENCE-INPUTS OCCURS 2 TIMES.
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 PRICE PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    CALL "count-tx-inputs-at-script"
         USING ORACLE-SCRIPT
         RETURNING WS-INPUTS.
    CALL "count-tx-outputs-at-script"
         USING ORACLE-SCRIPT
         RETURNING WS-OUTPUTS.
    MOVE PRICE OF PRICE-FEED TO WS-PRICE.
    ACCEPT.

END CONTRACT S02A-decode-once-consuming-wrappers.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"s02a_decode_once_consuming_wrappers.cabol" source with
  | Error error ->
      assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program ->
      let cps = Cir_fixture.lower program in
      assert_equal
        ~printer:string_of_int
        ~msg:"validated raw TxInfo linkage role must be decoded exactly once"
        1
        (count_raw_txinfo_decodes "cir_txinfo" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"INPUTS cache must remain a live CPS binding"
        1
        (count_binding_prefix "cir_tx_0" cps.body);
      assert_equal
        ~printer:string_of_int
        ~msg:"OUTPUTS cache must remain a live CPS binding"
        1
        (count_binding_prefix "cir_tx_2" cps.body);
      assert_equal ~printer:string_of_int
        ~msg:"one decoded list binding per consuming wrapper"
        3 (count_binding_prefix "cir_lst_" cps.body);
      assert_equal ~printer:string_of_int
        ~msg:"reference inputs retain their raw TxInfo binding"
        1 (count_binding_prefix "cir_tx_1" cps.body);
      assert_bool
        "reference-input binding must retain its recursive walker"
        (count_binding_prefix "cir_loop_" cps.body >= 3);
      assert_bool
        "reference-input and bounded cache paths must retain list decodes"
        (count_primop Cabol_cps.Cps_ast.PUnListData cps.body >= 3)

let test_cached_linkage_field_position_uses_field_index _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-INDEX-CACHE-POSITION.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 20 TIMES.
      15 SCR-INPUT-HASH PIC X(32).
   10 SCR-MINTED FIELD-INDEX MINT OCCURS 5 TIMES.
      15 SCR-MINTED-POLICY PIC X(28).
      15 SCR-MINTED-NAME PIC X(32).
      15 SCR-MINTED-QTY PIC S9(18) USAGE COMP-5.
05 MINT-REDEEMER.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT FIELD-INDEX-CACHE-POSITION.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"field_index_cache_position.cabol" source with
  | Error error ->
      assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program ->
      let records = program.data.node.linkage_records in
      let pieces = Cabol_common.Linkage_role.of_records ~skip:[] records in
      let records =
        Cabol_common.Linkage_role.explode_field_roots records pieces
      in
      let params = List.map (fun (name, _, _) -> name) records in
      let result =
        Cabol_cps.Field_resolver.find_field_hierarchical
          records params "SCR-MINTED"
      in
      (match result with
       | None -> assert_failure "SCR-MINTED did not resolve"
       | Some result ->
           assert_equal
             ~printer:(function
               | None -> "None"
               | Some positions ->
                   "Some ["
                   ^ String.concat "; " (List.map string_of_int positions)
                   ^ "]")
             ~msg:"cached field projection must honor FIELD-INDEX MINT"
             (Some [ Cabol_common.Plutus_v3.TxInfo.mint ])
             (Cabol_cps.Field_resolver.position_chain_for_result
                records params result))

let wrong_tag c =
  if c.script_arity = 1 then
    if c.script_tag = 0 then 2 else 0
  else if c.script_tag = 1 then 3 else 1

let short_fields c =
  if c.script_arity = 1 then []
  else [ List.hd (match c.purpose with
                  | A.Spending -> [ tx_out_ref; constr 0 [ datum ] ]
                  | A.Certifying -> [ i 0; constr 0 [] ]
                  | A.Proposing -> [ i 0; constr 0 [] ]
                  | _ -> assert false) ]

let long_fields c =
  (match c.purpose with
   | A.Minting -> [ b "policy" ]
   | A.Spending -> [ tx_out_ref; constr 0 [ datum ] ]
   | A.Rewarding -> [ constr 0 [ b "stake" ] ]
   | A.Certifying -> [ i 0; constr 0 [] ]
   | A.Voting -> [ constr 0 [] ]
   | A.Proposing -> [ i 0; constr 0 [] ]) @ [ constr 0 [] ]

let wrong_primitive_fields c =
  match c.purpose with
  | A.Minting -> [ i 0 ]
  | A.Certifying -> [ b "not-an-index"; constr 0 [] ]
  | A.Proposing -> [ b "not-an-index"; constr 0 [] ]
  | A.Spending | A.Rewarding | A.Voting -> []

let test_v3_preamble_runtime _ =
  List.iter
    (fun c ->
      let artifact, input, entry_loc = compile c in
      let filename = "s02a_" ^ c.label ^ ".cabol" in
      let valid = valid_context c in
      assert_accept c artifact valid;
      assert_reject c artifact "wrong ScriptInfo tag"
        (with_script_info c (wrong_tag c) (match c.purpose with
          | A.Minting | A.Rewarding | A.Voting -> [ constr 0 [] ]
          | A.Spending -> [ tx_out_ref; constr 0 [ datum ] ]
          | A.Certifying | A.Proposing -> [ i 0; constr 0 [] ]));
      assert_reject c artifact "short ScriptInfo fields"
        (with_script_info c c.script_tag (short_fields c));
      assert_reject c artifact "long ScriptInfo fields"
        (with_script_info c c.script_tag (long_fields c));
      assert_reject c artifact "wrong ScriptInfo primitive"
        (context ~tx:(Some (txinfo ())) ~info:(Some (i 0)) ());
      let wrong = wrong_primitive_fields c in
      if wrong <> [] then
        assert_reject c artifact "wrong ScriptInfo field primitive"
          (with_script_info c c.script_tag wrong);
      (match c.purpose with
       | A.Spending ->
           (* Lane 95 (user decision 2026-11-13): the S-02A spending
              source never reads its datum (FILLER-only datum group),
              so Nothing accepts; malformed Maybe shapes still
              reject. *)
           assert_reject c artifact "non-Constr Maybe datum"
             (with_script_info c c.script_tag
                [ tx_out_ref; i 0 ]);
           assert_accept c artifact
             (with_script_info c c.script_tag
                [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
           assert_reject c artifact "wrong Maybe tag"
             (with_script_info c c.script_tag
                [ tx_out_ref; constr 2 [] ]);
           assert_reject c artifact "Nothing with fields"
             (with_script_info c c.script_tag
                [ tx_out_ref; constr P.Maybe.nothing_tag [ datum ] ]);
           assert_reject c artifact "short Just fields"
             (with_script_info c c.script_tag
                [ tx_out_ref; constr P.Maybe.just_tag [] ]);
           assert_reject c artifact "surplus Just fields"
             (with_script_info c c.script_tag
                [ tx_out_ref; constr P.Maybe.just_tag [ datum; extra ] ])
       | _ -> ());
      let tx_short = List.init 15 (fun index -> i index) in
      let tx_long = List.init 17 (fun index -> i index) in
      let mk_tx fields = constr 0 fields in
      assert_reject c artifact "wrong ScriptContext tag"
        (context ~context_tag:7 ~tx:(Some (txinfo ()))
           ~info:(Some (script_info c)) ());
      assert_reject c artifact "wrong ScriptContext primitive" (i 0);
      assert_reject c artifact "short ScriptContext fields"
        (context ~context_fields:(Some [ txinfo (); default_redeemer ]) ());
      assert_reject c artifact "long ScriptContext fields"
        (context ~context_fields:(Some [ txinfo (); default_redeemer; script_info c;
                                         constr 0 [] ]) ());
      assert_reject c artifact "wrong TxInfo tag"
        (context ~tx:(Some (constr 7 (List.init 16 (fun index -> i index))))
           ~info:(Some (script_info c)) ());
      assert_reject c artifact "wrong TxInfo primitive"
        (context ~tx:(Some (i 0)) ~info:(Some (script_info c)) ());
      assert_reject c artifact "short TxInfo fields"
        (context ~tx:(Some (mk_tx tx_short)) ~info:(Some (script_info c)) ());
      assert_reject c artifact "long TxInfo fields"
        (context ~tx:(Some (mk_tx tx_long)) ~info:(Some (script_info c)) ());
      (match artifact.source_map_v3, input.source_map_locs with
       | Some map, Some locs ->
           let synthetic_names =
             List.filter
               (fun name ->
                  starts_with ~prefix:"cir_ledger_pair_" name ||
                  starts_with ~prefix:"cir_hd_" name)
               (List.map fst locs.loc_map)
           in
           assert_bool (c.label ^ ": synthetic shape names are nonempty")
             (synthetic_names <> []);
           List.iter (fun name ->
             let loc = List.assoc name locs.loc_map in
             assert_equal ~msg:(c.label ^ ": synthetic shape filename")
               filename loc.filename;
             assert_equal ~msg:(c.label ^ ": synthetic shape entry line")
               entry_loc.line_start loc.line_start;
             assert_bool (c.label ^ ": synthetic shape is a use site")
               (List.mem name locs.use_site_names)) synthetic_names;
           assert_bool (c.label ^ ": source map names source file")
             (contains map filename);
           let decoded =
             match Backend.Source_map_v3_reader.decode
                     ~empty_policy:Backend.Source_map_v3_reader.Require_nonempty map with
             | Ok decoded -> decoded
             | Error error ->
                 assert_failure
                   (Printf.sprintf "%s: source map decode failed: %s" c.label
                      (Backend.Source_map_v3_reader.error_to_string error))
           in
           assert_bool (c.label ^ ": decoded map names a synthetic guard")
             (List.exists
                (fun name -> List.mem name decoded.mapped_names)
                synthetic_names);
           assert_bool (c.label ^ ": decoded guard has real entry mapping")
             (List.exists
                (fun (mapping : Backend.Source_map_v3_reader.named_mapping) ->
                   List.mem mapping.name synthetic_names
                   && mapping.source = filename
                   && mapping.original_line = entry_loc.line_start - 1)
                decoded.named_mappings)
       | _ -> assert_failure (c.label ^ ": missing source map"));
      let map_bytes =
        match artifact.source_map_v3 with Some map -> String.length map | None -> 0
      in
      let compact_bytes =
        match artifact.uplc_compact_text with
        | Some compact -> String.length compact
        | None -> 0
      in
      Printf.printf "S-02A %s sizes pretty=%d compact=%d map=%d\n%!"
        c.label (String.length artifact.uplc_text) compact_bytes map_bytes;
      let artifact_again, _, _ = compile c in
      assert_equal ~msg:(c.label ^ ": pretty output deterministic")
        artifact.uplc_text artifact_again.uplc_text;
      assert_equal ~msg:(c.label ^ ": compact output deterministic")
        artifact.uplc_compact_text artifact_again.uplc_compact_text;
      assert_equal ~msg:(c.label ^ ": source map deterministic")
        artifact.source_map_v3 artifact_again.source_map_v3)
    cases

(** Lane 95 (user decision 2026-11-13: "ignorers accept, readers
    reject"). The S-02A spending source never reads its datum
    (FILLER-only datum group): Nothing accepts at default and -O1,
    while malformed Maybe shapes still reject. Its reader twin
    ([spending_reader_source], whose body reads the datum field)
    still rejects Nothing with the named check and accepts a
    well-formed Just — never weakened. *)
let test_v3_preamble_spending_datum_none _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let reader_just = constr P.Maybe.just_tag [ constr 0 [ i 9 ] ] in
  let levels =
    [ None; Some Cabol_common.Optimization_level.O1 ]
  in
  List.iter
    (fun optimization ->
      let artifact, _, _ = compile ~optimization spending in
      assert_accept spending artifact (valid_context spending);
      assert_accept spending artifact
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
      List.iter
        (fun (label, maybe_datum) ->
          assert_reject spending artifact label
            (with_script_info spending spending.script_tag
               [ tx_out_ref; maybe_datum ]))
        [ ("non-Constr Maybe datum", i 0);
          ("wrong Maybe tag", constr 2 []);
          ("Nothing with fields",
           constr P.Maybe.nothing_tag [ datum ]);
          ("short Just fields", constr P.Maybe.just_tag []);
          ("surplus Just fields",
           constr P.Maybe.just_tag [ datum; extra ]) ];
      let reader_artifact, _, _ =
        compile ~optimization ~source:spending_reader_source spending
      in
      assert_accept spending reader_artifact
        (with_script_info spending spending.script_tag
           [ tx_out_ref; reader_just ]);
      assert_reject_check spending reader_artifact "reader Nothing datum"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
      List.iter
        (fun (label, maybe_datum) ->
          assert_reject spending reader_artifact label
            (with_script_info spending spending.script_tag
               [ tx_out_ref; maybe_datum ]))
        [ ("reader non-Constr Maybe datum", i 0);
          ("reader wrong Maybe tag", constr 2 []);
          ("reader short Just fields", constr P.Maybe.just_tag []) ])
    levels

(** Lane 95 r2 B1: a datum item used as a reference-input filter
    operand is a datum read. The operand is lifted into the preamble
    wrapper ([wrap_reference_input_lookups]), so the reader test must
    run on the exact term the spending arm wraps; testing the raw
    body classed this program an ignorer and left the datum unbound
    ([BE-CPS-WF] free FIELD-DATUM). The body itself never names the
    datum — only the WITH DATUM-FIELD filter operand does — so this
    source compiles only with the wrapped-term test, and takes the
    reader path: Nothing rejects with the named check. End-to-end
    Just accept/mismatch cells need a ledger-shaped reference-input
    context and run under pluc (report evidence); here the preamble
    rejects Nothing before the walker runs, so the existing fixtures
    suffice. *)
let spending_refinput_filter_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-REFINPUT-FILTER.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH
        "abababababababababababababababababababababababababababab"
        WITH DATUM-FIELD 0 EQUAL TO D-AMOUNT.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.
01 PRICE-FEED.
   05 ROUND-ID PIC S9(18) USAGE COMP-5.
   05 PRICE PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF PRICE IS NOT GREATER THAN 0
       REJECT BECAUSE "PRICE"
    END-IF.
    ACCEPT.

END CONTRACT S02A-SPENDING-REFINPUT-FILTER.
|}

let test_v3_preamble_spending_refinput_filter _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let levels = [ None; Some Cabol_common.Optimization_level.O1 ] in
  List.iter
    (fun optimization ->
      let artifact, _, _ =
        compile ~optimization
          ~source:spending_refinput_filter_source spending
      in
      assert_reject_check spending artifact "filter-reader Nothing datum"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
      List.iter
        (fun (label, maybe_datum) ->
          assert_reject spending artifact label
            (with_script_info spending spending.script_tag
               [ tx_out_ref; maybe_datum ]))
        [ ("filter-reader non-Constr Maybe datum", i 0);
          ("filter-reader wrong Maybe tag", constr 2 []);
          ("filter-reader Nothing with fields",
           constr P.Maybe.nothing_tag [ datum ]);
          ("filter-reader short Just fields",
           constr P.Maybe.just_tag []) ])
    levels

(** Lane 95 r2 N1: a datum read through the script-info root is
    still a read. [D-AMOUNT OF FIELD-DATUM OF SCRIPT-INFO] resolves
    through the script-info variable ([si_var]), not the datum
    variable, so the datum-var test alone classed it an ignorer and
    Nothing rejected by a [headList] fault instead of the named S-02A
    check. A body with [si_var] free — any explicit SCRIPT-INFO
    reference or OF SCRIPT-INFO qualification — is a reader and keeps
    the historical reader bytes. Covers the OF SCRIPT-INFO, OF
    FIELD-DATUM, and full-path spellings (all resolve to the datum
    subtree) plus a MOVE of the script-info root matched against
    Constr 1. The IF forms discriminate the path (ignorer would fault
    on Nothing with headList instead of the named check); the siroot
    form only pins fail-closed Nothing rejection since its own
    WHEN OTHER also ends in the error term — its reader path is
    pinned by byte-identity with BASE in the lane report. *)
let spending_qualified_source subject =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-QUALIFIED.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPENDING-REF.
   15 FILLER PIC X(1).
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF %s IS LESS THAN 0
       REJECT BECAUSE "NEG"
    END-IF.
    ACCEPT.

END CONTRACT S02A-SPENDING-QUALIFIED.
|}
    subject

let spending_siroot_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-SIROOT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-D USAGE DATA.
77 WS-REF USAGE DATA.
77 WS-MD USAGE DATA.
77 WS-X USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPENDING-REF.
   15 FILLER PIC X(1).
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    MOVE SCRIPT-INFO TO WS-D.
    EVALUATE MATCHING WS-D
       WHEN CONSTR 1 (WS-REF, WS-MD)
          EVALUATE MATCHING WS-MD
             WHEN CONSTR 0 (WS-X)
                ACCEPT
             WHEN OTHER
                REJECT BECAUSE "NODATUM"
          END-EVALUATE
       WHEN OTHER
          REJECT BECAUSE "SI"
    END-EVALUATE.

END CONTRACT S02A-SPENDING-SIROOT.
|}

let test_v3_preamble_spending_qualified_reads _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let levels = [ None; Some Cabol_common.Optimization_level.O1 ] in
  let nothing =
    with_script_info spending spending.script_tag
      [ tx_out_ref; constr P.Maybe.nothing_tag [] ]
  in
  List.iter
    (fun subject ->
      List.iter
        (fun optimization ->
          let artifact, _, _ =
            compile ~optimization
              ~source:(spending_qualified_source subject) spending
          in
          assert_reject_check spending artifact
            (Printf.sprintf "qualified reader Nothing datum (%s)" subject)
            nothing)
        levels)
    [ "D-AMOUNT OF SCRIPT-INFO";
      "D-AMOUNT OF FIELD-DATUM";
      "D-AMOUNT OF FIELD-DATUM OF SCRIPT-INFO" ];
  List.iter
    (fun optimization ->
      let artifact, _, _ =
        compile ~optimization ~source:spending_siroot_source spending
      in
      assert_reject_check spending artifact "siroot reader Nothing datum"
        nothing)
    levels

(** Lane 95 r2 N3: a REDEFINES overlay occupies no position, so
    it is skipped when resolving the datum role. A datum group
    followed by a REDEFINES alias of itself resolves the datum to
    the base group: the body reads the real datum (Nothing rejects
    named, a well-formed Just accepts). Before the fix the alias
    took the role and the body read the TxOutRef bytes as the datum
    field (always-fault on Just). *)
let spending_redefines_datum_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-REDEFINES-DATUM.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.
10 FIELD-ALT REDEFINES FIELD-DATUM.
   15 A-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF D-AMOUNT IS LESS THAN 0
       REJECT BECAUSE "NEG"
    END-IF.
    ACCEPT.

END CONTRACT S02A-SPENDING-REDEFINES-DATUM.
|}

let test_v3_preamble_spending_redefines_datum _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let levels = [ None; Some Cabol_common.Optimization_level.O1 ] in
  List.iter
    (fun optimization ->
      let artifact, _, _ =
        compile ~optimization
          ~source:spending_redefines_datum_source spending
      in
      assert_reject_check spending artifact "redefines datum Nothing"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
      assert_accept spending artifact
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.just_tag [ constr 0 [ i 9 ] ] ]);
      assert_reject spending artifact "redefines datum wrong Maybe tag"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr 2 [] ]))
    levels

(** Lane 95 r3 B2: a read through a REDEFINES alias whose layout is
    identical to the datum group's (same children, same pictures —
    names differ by design) resolves to the datum group itself, so it
    lowers, classifies, and evaluates exactly like a read through the
    base group: Nothing rejects named (reader path), a well-formed
    Just accepts (the BASE verdict — HEAD used to fault with
    [unIData] on the Maybe). A layout-differing alias is refused at
    compile time with a located error instead. *)
let spending_redefines_alias_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-REDEFINES-ALIAS.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.
10 FIELD-ALT REDEFINES FIELD-DATUM.
   15 A-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF A-AMOUNT IS LESS THAN 0
       REJECT BECAUSE "NEG"
    END-IF.
    ACCEPT.

END CONTRACT S02A-SPENDING-REDEFINES-ALIAS.
|}

let spending_redefines_alias_differs_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-REDEFINES-ALIAS-DIFFERS.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.
10 FIELD-ALT REDEFINES FIELD-DATUM.
   15 A-AMOUNT PIC X(3).

PROCEDURE DIVISION.
MAIN.
    IF A-AMOUNT IS LESS THAN 0
       REJECT BECAUSE "NEG"
    END-IF.
    ACCEPT.

END CONTRACT S02A-SPENDING-REDEFINES-ALIAS-DIFFERS.
|}

let test_v3_preamble_spending_redefines_alias _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let levels = [ None; Some Cabol_common.Optimization_level.O1 ] in
  List.iter
    (fun optimization ->
      let artifact, _, _ =
        compile ~optimization
          ~source:spending_redefines_alias_source spending
      in
      assert_reject_check spending artifact "redefines alias Nothing"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.nothing_tag [] ]);
      assert_accept spending artifact
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr P.Maybe.just_tag [ constr 0 [ i 9 ] ] ]);
      assert_reject spending artifact "redefines alias wrong Maybe tag"
        (with_script_info spending spending.script_tag
           [ tx_out_ref; constr 2 [] ]))
    levels

let test_v3_preamble_spending_redefines_alias_differs _ =
  (match
     Cabol_parser.Parse.parse_string ~filename:"s02a_spending.cabol"
       spending_redefines_alias_differs_source
   with
  | Error error ->
      assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program -> (
      try
        ignore
          (Cir_fixture.lower_with_locations
             ~optimization:None program);
        assert_failure
          "redefines alias with a different layout must be refused"
      with
      | Cabol_cps.Transform_error.Error
          (Cabol_cps.Transform_error.Located (Some loc, msg)) -> (
          let prefix = "error: REDEFINES alias FIELD-ALT" in
          if
            String.length msg < String.length prefix
            || String.sub msg 0 (String.length prefix) <> prefix
          then
            assert_failure
              (Printf.sprintf
                 "redefines alias refusal must name the alias, got: %s" msg);
          if loc.Cabol_common.Ast.line_start <= 0 then
            assert_failure "redefines alias refusal must be located")
      | Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf
               "redefines alias refusal must be located, got: %s"
               (Cabol_cps.Transform_error.to_string err))))

(** Lane 95 r3 (review r2 N1): reads through the whole-context root
    ([EVALUATE MATCHING SCRIPT-CONTEXT]) resolve through the context
    record root, not the datum variable, so they take the ignorer
    path. That is fail-closed, not fail-open: on Nothing the dispatch
    accepts and the body itself observes the Maybe — only an explicit
    user arm on the Nothing shape accepts; a program without one
    rejects with its own REJECT (a no-match EVALUATE rejects; there
    is no fall-through to ACCEPT). *)
let spending_context_root_source accept_nothing =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. S02A-SPENDING-CONTEXT-ROOT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-T USAGE DATA.
77 WS-R USAGE DATA.
77 WS-S USAGE DATA.
77 WS-REF USAGE DATA.
77 WS-MD USAGE DATA.
77 WS-X USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TEST-TRANSACTION.
   10 FILLER PIC X(1).
05 TEST-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPENDING-REF.
   15 FILLER PIC X(1).
10 FIELD-DATUM.
   15 D-AMOUNT PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    EVALUATE MATCHING SCRIPT-CONTEXT
       WHEN CONSTR 0 (WS-T, WS-R, WS-S)
          EVALUATE MATCHING WS-S
             WHEN CONSTR 1 (WS-REF, WS-MD)
                EVALUATE MATCHING WS-MD
                   WHEN CONSTR %s
                      ACCEPT
                   WHEN OTHER
                      REJECT BECAUSE "MD"
                END-EVALUATE
             WHEN OTHER
                REJECT BECAUSE "SI"
          END-EVALUATE
       WHEN OTHER
          REJECT BECAUSE "CTX"
    END-EVALUATE.

END CONTRACT S02A-SPENDING-CONTEXT-ROOT.
|}
    accept_nothing

let test_v3_preamble_spending_context_root _ =
  let spending =
    List.find (fun c -> c.purpose = A.Spending) cases
  in
  let levels = [ None; Some Cabol_common.Optimization_level.O1 ] in
  let nothing =
    with_script_info spending spending.script_tag
      [ tx_out_ref; constr P.Maybe.nothing_tag [] ]
  in
  let just =
    with_script_info spending spending.script_tag
      [ tx_out_ref; constr P.Maybe.just_tag [ constr 0 [ i 9 ] ] ]
  in
  List.iter
    (fun optimization ->
      let explicit, _, _ =
        compile ~optimization
          ~source:(spending_context_root_source "1 ()")
          spending
      in
      assert_accept spending explicit nothing;
      assert_reject spending explicit "context-root explicit Just" just;
      let fallclosed, _, _ =
        compile ~optimization
          ~source:(spending_context_root_source "0 (WS-X)")
          spending
      in
      assert_reject spending fallclosed "context-root no-Nothing-arm" nothing;
      assert_accept spending fallclosed just)
    levels

(** Regression (corpus CU-055, 735-sweep): its tagged LINKAGE layout
    declares a typed TxInfo field (signatories) that the body never
    reads, so the layout keeps the incremental field walk in the
    preamble. The walk's spine variable [cir_txinfo_fields] must stay
    bound when [ledger-context] is off ([strict] false drops the
    arity-driven TxInfo split otherwise); pre-fix this compile failed
    with [BE-CPS-WF] free variable [cir_txinfo_fields]. *)
let test_ledger_off_layout_txinfo_fields_bound _ =
  let spending = List.find (fun c -> c.purpose = A.Spending) cases in
  let path =
    "examples/corpus-idiomatic/cardano-2026-08-29/"
    ^ "CU-055-cardano-options/CU-055-cardano-options.cabol"
  in
  let source =
    let ic = open_in path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    text
  in
  let _checked, _, _ = compile ~source spending in
  let _artifact, _, _ =
    compile ~check_cli:ledger_context_off_cli ~source spending
  in
  ()

let suite =
  "S-02A V3 preamble" >::: [
    "Plutus V3 ScriptInfo tags" >:: test_plutus_v3_script_info_tags;
    "exact-list helper uses fixed shape walk" >:: test_exact_list_helper_shape;
    "TxInfo decode once with consuming wrappers" >::
      test_txinfo_decode_once_with_consuming_wrappers;
    "cached LINKAGE projection honors FIELD-INDEX" >::
      test_cached_linkage_field_position_uses_field_index;
    "runtime exact purpose and outer shapes" >:: test_v3_preamble_runtime;
    "payload law ends malformed ScriptInfo in the error term" >::
      test_v3_payload_law;
    "B1 minting currency kind faults at default, named at O1" >::
      test_v3_minting_currency_kind_forced;
    "ledger-off still accepts well-formed ScriptInfo" >::
      test_v3_payload_law_ledger_off;
    "spending datum Nothing: ignorers accept, readers reject" >::
      test_v3_preamble_spending_datum_none;
    "spending datum in reference-input filter reads" >::
      test_v3_preamble_spending_refinput_filter;
    "spending datum through qualified and root paths reads" >::
      test_v3_preamble_spending_qualified_reads;
    "spending datum role skips REDEFINES aliases" >::
      test_v3_preamble_spending_redefines_datum;
    "spending datum REDEFINES alias with identical layout reads" >::
      test_v3_preamble_spending_redefines_alias;
    "spending datum REDEFINES alias with different layout refused" >::
      test_v3_preamble_spending_redefines_alias_differs;
    "spending whole-context match handles Nothing itself" >::
      test_v3_preamble_spending_context_root;
    "ledger-off layout TxInfo walk keeps fields bound" >::
      test_ledger_off_layout_txinfo_fields_bound ]

let () = run_test_tt_main suite
