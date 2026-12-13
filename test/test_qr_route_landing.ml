(* QR gap-closure route landing (WO-QR-cabol, 2026-10-03).

   Value-level tests for the base `parse` route accepting the locked
   FC01 surface. Every accepted form is exercised through the real
   route (Parse.parse_string / Parse.parse_and_validate_file) and
   asserted on the resulting AST values or through the CPS lowering —
   never just "it parses". Malformed variants assert the located
   diagnostic (code + line:col). The locked fixture itself is invoked
   read-only at its pinned path; its bytes are checked by the lane's
   fixture-pin gate, not here. *)

open OUnit2
module Ast = Cabol_common.Ast

let parse_ok ?(validate = false) source =
  let result =
    if validate then
      (* parse_string has no validate wrapper; the route's validation is
         Parse.validate_program over the parsed program. *)
      match Cabol_parser.Parse.parse_string source with
      | Ok prog -> Cabol_parser.Parse.validate_program prog
      | Error _ as e -> e
    else Cabol_parser.Parse.parse_string source
  in
  match result with
  | Ok prog -> prog
  | Error err ->
      assert_failure
        (Printf.sprintf "expected parse success, got %d:%d %s"
           err.Cabol_parser.Parse.line err.Cabol_parser.Parse.column
           err.Cabol_parser.Parse.message)

(* Expect a route rejection carrying [code] at [line]:[col]. The
   diagnostic position convention is the one Parse.position_info emits
   (pos_lnum, pos_cnum - pos_bol). *)
let parse_rejected code line col source =
  match Cabol_parser.Parse.parse_string ~filename:"probe.cabol" source with
  | Ok _ ->
      assert_failure
        (Printf.sprintf
           "expected %s rejection at %d:%d, but the program parsed" code line
           col)
  | Error err ->
      assert_equal ~msg:"diagnostic code" (Some code)
        err.Cabol_parser.Parse.diagnostic_code;
      assert_equal ~msg:"diagnostic line" line err.Cabol_parser.Parse.line;
      assert_equal ~msg:"diagnostic column" col err.Cabol_parser.Parse.column;
      ignore err

let data_entries_of_record prog record_name =
  let open Ast in
  match
    List.find_opt
      (fun (name, _, _) -> String.uppercase_ascii name = record_name)
      prog.data.node.linkage_records
  with
  | Some (_, _, entries) -> entries
  | None -> assert_failure ("no linkage record " ^ record_name)

let find_desc entries name =
  let open Ast in
  let rec go = function
    | [] -> None
    | e :: rest -> (
        match e.node with
        | DataDescription d when String.uppercase_ascii d.name = name -> Some d
        | DataDescription d -> (
            match go d.subordinates with
            | Some x -> Some x
            | None -> go rest)
        | ConditionName _ -> go rest)
  in
  go entries

let procedure_stmts (prog : Ast.program) =
  (* paragraphs are nodes; a sentence is a [statement node list] *)
  let sentences (p : Ast.paragraph Ast.node) = List.concat p.node.sentences in
  List.concat_map sentences prog.procedure.node.paragraphs

(* First procedure statement satisfying [pick], for programs whose
   trailing ACCEPT sentence is irrelevant to the assertion. *)
let find_stmt what pick stmts =
  match List.find_map pick stmts with
  | Some x -> x
  | None ->
      assert_failure
        (Printf.sprintf "no %s statement found (%d statements)" what
           (List.length stmts))

(* The locked fixture itself (bytes pinned elsewhere): the parse route
   must accept it, with the recorded identity. dune runs test
   executables with the stanza directory as cwd, so locate the pinned
   repo path from whichever cwd the runner picked. *)
let locked_fixture_path () =
  let rel = "test/family/locked_fc01/family_vesting_claim.cabol" in
  if Sys.file_exists rel then rel
  else
    (* dune runs the test from the stanza's build directory
       (_build/<ctx>/test); walk up to the workspace root *)
    let rec up dir n =
      let cand = Filename.concat dir rel in
      if Sys.file_exists cand then cand
      else if n <= 0 then
        assert_failure
          ("locked fixture not found upward from " ^ Sys.getcwd ())
      else up (Filename.dirname dir) (n - 1)
    in
    up (Sys.getcwd ()) 8

let test_locked_fixture_parses _ =
  match
    Cabol_parser.Parse.parse_and_validate_file (locked_fixture_path ())
  with
  | Ok prog ->
      assert_equal "FAMILY-VESTING-CLAIM"
        prog.identification.node.contract_id;
      assert_equal "FAMILY-VESTING-CLAIM" prog.end_contract_name
  | Error err ->
      assert_failure
        (Printf.sprintf "locked fixture must parse: %d:%d %s"
           err.Cabol_parser.Parse.line err.Cabol_parser.Parse.column
           err.Cabol_parser.Parse.message)

(* CBL-09: tagged positional declaration with typed USAGEs, FILLER
   placeholders with *> tails, OPTIONAL, OCCURS DYNAMIC. *)
let tagged_probe =
  {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
      * ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
                04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 DEADLINE    USAGE POSIX-TIME.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           ACCEPT.
       END CONTRACT QR-PROBE.
|}

let test_tagged_linkage_record_and_entries _ =
  let prog = parse_ok tagged_probe in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  (* the record's immediate children keep the declared order *)
  let names =
    List.filter_map
      (fun (e : Ast.data_entry Ast.node) ->
        match e.node with
        | DataDescription d -> Some d.name
        | ConditionName _ -> None)
      entries
  in
  assert_equal [ "TX-INFO"; "REDEEMER"; "SPENDING-INFO" ] names

let test_tagged_entry_usage_is_data _ =
  let prog = parse_ok tagged_probe in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  match find_desc entries "TX-INFO" with
  | Some d ->
      assert_equal ~msg:"USAGE DATA carrier" (Some Ast.Data) d.usage
  | None -> assert_failure "TX-INFO not found"

let test_typed_usage_carriers _ =
  let prog = parse_ok tagged_probe in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  let usage_of name =
    match find_desc entries name with
    | Some d -> d.usage
    | None -> assert_failure (name ^ " not found")
  in
  (* nearest honest existing carriers (disclosed in the lane report) *)
  assert_equal ~msg:"PAYMENT-KEY-HASH"
    (Some (Ast.Blockchain Ast.PKH)) (usage_of "BENEFICIARY");
  assert_equal ~msg:"POSIX-TIME"
    (Some (Ast.Blockchain Ast.Timestamp)) (usage_of "DEADLINE");
  assert_equal ~msg:"POSIX-TIME-RANGE" (Some Ast.Data) (usage_of "TIME-RANGE");
  assert_equal ~msg:"BYTE-STRING" (Some Ast.Data) (usage_of "TX-ID");
  assert_equal ~msg:"INTEGER" (Some Ast.Comp5) (usage_of "TX-INDEX")

let test_occurs_dynamic_carries_no_fixed_bound _ =
  let prog = parse_ok tagged_probe in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  match find_desc entries "SIGNATORY" with
  | Some d -> assert_equal ~msg:"OCCURS DYNAMIC -> no fixed bound" None d.occurs
  | None -> assert_failure "SIGNATORY not found"

let test_integer_levels_nest_faithfully _ =
  let prog = parse_ok tagged_probe in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  match find_desc entries "VESTING-DATUM" with
  | Some d ->
      let child_names =
        List.filter_map
          (fun (e : Ast.data_entry Ast.node) ->
            match e.node with
            | DataDescription c -> Some c.name
            | ConditionName _ -> None)
          d.subordinates
      in
      (* 03 VESTING-DATUM with 04 children: the 02/03/04 integer spellings
         must nest exactly like the token spellings do *)
      assert_equal [ "BENEFICIARY"; "DEADLINE" ] child_names
  | None -> assert_failure "VESTING-DATUM not found"

let test_omitted_condition_parses _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-OMIT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF VESTING-DATUM IS NOT OMITTED
               ACCEPT
           ELSE
               REJECT BECAUSE "DATUM REQUIRED"
           END-IF.
       END CONTRACT QR-OMIT.
|}
  in
  find_stmt "IfStmt"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.IfStmt { condition; _ } -> (
          match condition.node with
          | Ast.CondNot inner -> (
              match inner.node with
              | Ast.CondIdentifier (cond_name, var) ->
                  assert_equal "OMITTED" cond_name;
                  assert_equal "VESTING-DATUM" var;
                  Some ()
              | _ -> None)
          | _ -> None)
      | _ -> None)
    (procedure_stmts prog)

(* The omission condition parses (this lane) and — since R2 lane CO
   closed the CBL-33 boundary (a) compile gate — LOWERS to the Maybe
   Constr-tag presence probe. This test's QR-era posture asserted the
   fail-closed transform exactly "until the locked-surface lowering
   lane gives it real semantics"; lane CO is that lane, and controller
   ruling dwfq-1805e798-1 (2026-10-08) amended the lane ACL to flip
   this test's posture accordingly. The flipped assertions keep this
   file's value-level bar: the probe genuinely lowers for BOTH
   spellings, the concrete-datum truth table (both spellings x
   present/absent) is evaluated through the reference CEK, and the
   malformed shapes the parser still admits refuse with located
   diagnostics — never a silently-true or silently-false test. *)
let qr_omission_source ~guard =
  Printf.sprintf {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-OMIT-CPS.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
             03 FILLER USAGE DATA.
          02 REDEEMER USAGE DATA.
          02 SPENDING-INFO USAGE DATA TAG SPENDING.
             03 FILLER USAGE DATA.
             03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
                04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
%s       END CONTRACT QR-OMIT-CPS.
|} guard

let qr_omission_transforms ~guard =
  let prog = parse_ok (qr_omission_source ~guard) in
  try Ok (Cir_fixture.lower prog)
  with Cabol_cps.Transform_error.Error e ->
    Error (Cabol_cps.Transform_error.to_string e)

let qr_contains ~msg haystack needle =
  assert_bool msg
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let rec qr_count_primop target = function
  | Cabol_cps.Cps_ast.TLocated (_, term) -> qr_count_primop target term
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      (if op = target then 1 else 0)
      + List.fold_left (fun acc t -> acc + qr_count_primop target t) 0 args
  | Cabol_cps.Cps_ast.TLet (_, bound, body) ->
      qr_count_primop target bound + qr_count_primop target body
  | Cabol_cps.Cps_ast.TLetCont (_, _, handler, body) ->
      qr_count_primop target handler + qr_count_primop target body
  | Cabol_cps.Cps_ast.TApp (fn, args) ->
      qr_count_primop target fn
      + List.fold_left (fun acc t -> acc + qr_count_primop target t) 0 args
  | Cabol_cps.Cps_ast.TContApp (_, args) ->
      List.fold_left (fun acc t -> acc + qr_count_primop target t) 0 args
  | Cabol_cps.Cps_ast.TIf (c, t, e) ->
      qr_count_primop target c + qr_count_primop target t
      + qr_count_primop target e
  | Cabol_cps.Cps_ast.TSelect (term, _) -> qr_count_primop target term
  | Cabol_cps.Cps_ast.THalt term -> qr_count_primop target term
  | Cabol_cps.Cps_ast.TConstr (_, fields) ->
      List.fold_left (fun acc t -> acc + qr_count_primop target t) 0 fields
  | Cabol_cps.Cps_ast.TCase (s, branches) ->
      qr_count_primop target s
      + List.fold_left (fun acc t -> acc + qr_count_primop target t) 0 branches
  | Cabol_cps.Cps_ast.TValue _ | Cabol_cps.Cps_ast.TVar _
  | Cabol_cps.Cps_ast.TError _ -> 0

(* Both spellings lower on an optional field: on the Cardano IR
   route the omission test is a variant match over the decoded
   datum (Nothing = Constr 1 [] answers omitted), lowering to five
   UnConstrData/FstPair splits over the preamble-only baseline. The
   counted field is the NESTED optional (CLAIM-WINDOW) — the
   fully-evaluated class. The payload ROOT is probed on the Maybe
   wrapper itself (fewer splits), pinned here by the root IF adding
   a smaller positive delta than the nested IF. *)
let test_omitted_condition_lowers_presence_probe _ =
  let counts guard =
    match qr_omission_transforms ~guard with
    | Error msg -> assert_failure msg
    | Ok cps ->
        ( qr_count_primop PUnConstrData cps.body,
          qr_count_primop PFstPair cps.body )
  in
  let with_probe =
    counts {|

           IF CLAIM-WINDOW IS OMITTED
               ACCEPT
           END-IF.
|}
  in
  let without_probe = counts {|

           ACCEPT.
|} in
  (* the NOT spelling lowers too (negation composes at the CondNot arm) *)
  (match
     qr_omission_transforms
       ~guard:
         {|

           IF CLAIM-WINDOW IS NOT OMITTED
               ACCEPT
           END-IF.
|}
   with
   | Error msg -> assert_failure ("IS NOT OMITTED must lower: " ^ msg)
   | Ok _cps -> ());
  (* On the Cardano IR route the probe is a variant match over the
     decoded datum (outer Maybe unwrap, record split, inner Maybe
     match), which lowers to five UnConstrData/FstPair splits over
     the preamble-only baseline — not the legacy single tag probe. *)
  assert_equal
    ~msg:"the IS OMITTED IF adds the variant-match probe splits"
    (fst without_probe + 5) (fst with_probe);
  assert_equal
    ~msg:"the probe reads the Maybe wrapper tags via FstPair"
    (snd without_probe + 5) (snd with_probe);
  let with_root_if =
    counts {|

           IF VESTING-DATUM IS NOT OMITTED
               ACCEPT
           END-IF.
|}
  in
  assert_equal ~msg:"root omission checks the Maybe wrapper"
    ~printer:(fun (a,b) -> Printf.sprintf "(%d,%d)" a b)
    (fst without_probe + 2, snd without_probe + 2) with_root_if

(* The concrete-datum truth table through the reference CEK: spending
   shape, VESTING-DATUM the S-02A purpose payload, Maybe = Just
   (Constr 0 [payload]) | Nothing (Constr 1 []). Four cells — both
   spellings x present/absent — plus the payload-Nothing fail-closed
   preamble cell. *)
let qr_omission_cek_source ~guard =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. QR-OMIT-CEK.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 SPENDING-REF USAGE DATA TAG 0.
         04 TX-ID PIC X(32) USAGE BYTE-STRING.
         04 TX-INDEX USAGE INTEGER.
      03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
         04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    CLAIM.
%s
END CONTRACT QR-OMIT-CEK.
|} guard

type qr_omission_outcome =
  | Qr_accept
  | Qr_reject of string
  | Qr_compile_failed of string
  | Qr_unsupported of string

let qr_omission_eval source sc =
  match Cabol_parser.Parse.parse_string ~filename:"qr_omit_cek.cabol" source with
  | Error err -> Qr_compile_failed ("parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy =
              Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        match
          (Cabol_backend.Compile.compile_from_cps
             (Cabol_backend.Backend_config.default ())
             input).artifacts
        with
        | None -> Qr_compile_failed "compile produced no artifacts"
        | Some arts -> (
            match
              Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc
            with
            | Cabol_backend.Eval_reference.Success _ -> Qr_accept
            | Cabol_backend.Eval_reference.Failure msg -> Qr_reject msg
            (* An evaluator gap must never count as a rejection (the
               xr convention in test_call_cps.ml): it fails the cell. *)
            | Cabol_backend.Eval_reference.Unsupported msg ->
                Qr_unsupported msg)
      with Cabol_cps.Transform_error.Error e ->
        Qr_compile_failed (Cabol_cps.Transform_error.to_string e))

let qr_expect_accept ~label source sc =
  match qr_omission_eval source sc with
  | Qr_accept -> ()
  | Qr_reject msg | Qr_compile_failed msg | Qr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)

let qr_expect_reject ~label source sc =
  match qr_omission_eval source sc with
  | Qr_reject _ -> ()
  | Qr_accept ->
      assert_failure (Printf.sprintf "%s: expected reject, got accept" label)
  | Qr_unsupported msg ->
      assert_failure (Printf.sprintf "%s: unsupported eval: %s" label msg)
  | Qr_compile_failed msg ->
      assert_failure (Printf.sprintf "%s: compile failed: %s" label msg)

let qr_lovelace n = Cabol_uplc.Uplc_ast.I (Z.of_int n)

let qr_just d =
  (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ d ]) : Cabol_uplc.Uplc_ast.data)

let qr_nothing = (Cabol_uplc.Uplc_ast.Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data)

(* Both declared fields of VESTING-DATUM (BENEFICIARY, CLAIM-WINDOW)
   are present: a declared TAG group is an exact record, so a datum
   without the CLAIM-WINDOW field is malformed for this program. *)
let qr_vesting_datum =
  qr_just
    ((Cabol_uplc.Uplc_ast.Constr
       (Z.zero,
        [ Cabol_uplc.Uplc_ast.B (Bytes.make 28 '\000'); qr_nothing ]) : Cabol_uplc.Uplc_ast.data))

(* Spending ScriptInfo = Constr 1 [TxOutRef, Maybe Datum]; TxInfo must
   carry the S-02A arity (16 fields). *)
let qr_omission_ctx ~maybe_datum =
  let txinfo =
    (Cabol_uplc.Uplc_ast.Constr (Z.zero, List.init 16 (fun _ -> qr_lovelace 0)) : Cabol_uplc.Uplc_ast.data)
  in
  (Cabol_uplc.Uplc_ast.Constr
    (Z.zero,
     [ txinfo;
       qr_lovelace 0;
       Cabol_uplc.Uplc_ast.Constr
         (Z.one,
          [ Cabol_uplc.Uplc_ast.Constr
              (Z.zero,
               [ Cabol_uplc.Uplc_ast.B Bytes.empty; qr_lovelace 0 ]);
            maybe_datum ]) ]) : Cabol_uplc.Uplc_ast.data)

let test_omitted_condition_concrete_datum_semantics _ =
  (* The fully-evaluated truth-table cells live on the NESTED optional
     (CLAIM-WINDOW inside the payload): both spellings x present/absent
     reach the probe. At the payload level the S-02A preamble requires
     Just, so a Nothing payload fails the script before any body runs —
     the fail-closed cells come after the truth table. *)
  let nested_cek_source ~guard =
    qr_omission_cek_source
      ~guard:
        (guard ^ "\n")
  in
  let nested_vesting ~window =
    qr_just
      ((Cabol_uplc.Uplc_ast.Constr
         (Z.zero,
          [ Cabol_uplc.Uplc_ast.B (Bytes.make 28 '\000'); window ]) : Cabol_uplc.Uplc_ast.data))
  in
  let window_present =
    qr_just ((Cabol_uplc.Uplc_ast.Constr (Z.zero, [ qr_lovelace 1000 ]) : Cabol_uplc.Uplc_ast.data))
  in
  let not_omitted_window =
    nested_cek_source
      ~guard:
        {|

        IF CLAIM-WINDOW IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "CLAIM WINDOW OMITTED"
        END-IF.
|}
  in
  qr_expect_accept
    ~label:"nested window present, IS NOT OMITTED accepts" not_omitted_window
    (qr_omission_ctx ~maybe_datum:(nested_vesting ~window:window_present));
  qr_expect_reject
    ~label:"nested window absent, IS NOT OMITTED rejects" not_omitted_window
    (qr_omission_ctx ~maybe_datum:(nested_vesting ~window:qr_nothing));
  let omitted_window =
    nested_cek_source
      ~guard:
        {|

        IF CLAIM-WINDOW IS OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "CLAIM WINDOW PRESENT"
        END-IF.
|}
  in
  qr_expect_accept
    ~label:"nested window absent, IS OMITTED accepts" omitted_window
    (qr_omission_ctx ~maybe_datum:(nested_vesting ~window:qr_nothing));
  qr_expect_reject
    ~label:"nested window present, IS OMITTED rejects" omitted_window
    (qr_omission_ctx ~maybe_datum:(nested_vesting ~window:window_present));
  (* Payload level (the LOCK spelling): Just -> body runs and accepts;
     Nothing -> the S-02A preamble fails the script before the body. *)
  let lock_payload =
    nested_cek_source
      ~guard:
        {|

        IF VESTING-DATUM IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
        END-IF.
|}
  in
  qr_expect_accept ~label:"payload Just, IS NOT OMITTED accepts" lock_payload
    (qr_omission_ctx ~maybe_datum:qr_vesting_datum);
  qr_expect_reject ~label:"payload Nothing fails closed" lock_payload
    (qr_omission_ctx ~maybe_datum:qr_nothing)

(* The malformed shapes the omission spelling must NOT lower on refuse
   with located diagnostics at the IF. *)
let test_omitted_condition_malformed_shapes_stay_located _ =
  (* the argument record itself: always present *)
  (match
     qr_omission_transforms
       ~guard:
         {|

           IF SCRIPT-CONTEXT IS OMITTED REJECT BECAUSE "X" END-IF.
|}
   with
   | Ok _cps ->
       assert_failure "expected the record-itself probe to refuse"
   | Error msg ->
       qr_contains
         ~msg:"record-itself refusal names the always-present record"
         msg "is always present");
  (* the TX-INFO and REDEEMER roots: always-present script arguments,
     no preamble pins their shape to the Maybe convention — the R2 fix
     refuses them outright instead of probing arbitrary Data's tag *)
  (match
     qr_omission_transforms
       ~guard:
         {|

           IF TX-INFO IS NOT OMITTED REJECT BECAUSE "X" END-IF.
|}
   with
   | Ok _cps -> assert_failure "expected the tx-info root probe to refuse"
   | Error msg ->
       qr_contains
         ~msg:"tx-info root refusal names the always-present argument"
         msg "tx-info argument, which is always present");
  (match
     qr_omission_transforms
       ~guard:
         {|

           IF REDEEMER IS OMITTED REJECT BECAUSE "X" END-IF.
|}
   with
   | Ok _cps -> assert_failure "expected the redeemer root probe to refuse"
   | Error msg ->
       qr_contains
         ~msg:"redeemer root refusal names the always-present argument"
         msg "redeemer argument, which is always present");
  (* a name that resolves to nothing: pre-lane refusal class *)
  (match
     qr_omission_transforms
       ~guard:
         {|

           IF NO-SUCH-DATUM IS OMITTED REJECT BECAUSE "X" END-IF.
|}
   with
   | Ok _cps -> assert_failure "expected the unknown-name probe to refuse"
   | Error msg ->
       qr_contains
         ~msg:"unknown-name refusal is the UndefinedCondition class"
         msg
         "Undefined condition name 'OMITTED' for variable 'NO-SUCH-DATUM'")

(* CBL-17 locked qualified form; lowers as the canonical bare form. *)
let test_qualified_validate_signature _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-SIG.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
             03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.
          02 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
             03 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM
               USING TX-INFO OF SCRIPT-CONTEXT
           ACCEPT.
       END CONTRACT QR-SIG.
|}
  in
  find_stmt "ValidateSignature"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.ValidateStmt (Ast.ValidateSignature id) ->
          assert_equal "BENEFICIARY" id;
          Some ()
      | _ -> None)
    (procedure_stmts prog)

(* CBL-18 locked qualified fence, strict reading keeps its lowering. *)
let test_qualified_validate_time_after _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-TIME.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
          02 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
             03 DEADLINE USAGE POSIX-TIME.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
               IS AFTER DEADLINE OF VESTING-DATUM
           ACCEPT.
       END CONTRACT QR-TIME.
|}
  in
  find_stmt "ValidateTimeAfter"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.ValidateStmt (Ast.ValidateTimeAfter id) ->
          assert_equal "DEADLINE" id;
          Some ()
      | _ -> None)
    (procedure_stmts prog)

(* CBL-52 strict upper fence with a qualified bound (corpus spelling,
   CU-005) and the locked qualified subject; keeps its lowering. *)
let test_qualified_validate_time_before _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-TIMEB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
          02 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
             03 EXPIRATION USAGE POSIX-TIME.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
               IS BEFORE EXPIRATION OF VESTING-DATUM
           ACCEPT.
       END CONTRACT QR-TIMEB.
|}
  in
  find_stmt "ValidateTimeBefore"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.ValidateStmt (Ast.ValidateTimeBefore id) ->
          assert_equal "EXPIRATION" id;
          Some ()
      | _ -> None)
    (procedure_stmts prog)

(* CBL-27/18: the inclusive lower fence desugars to the
   validate-time-at-or-after CALL registry primitive and COMPILES —
   the fence's real lowering runs the pipeline end to end. *)
let test_inclusive_fence_compiles _ =
  let source =
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-FENCE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
          02 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
             03 DEADLINE USAGE POSIX-TIME.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
               IS AT OR AFTER DEADLINE OF VESTING-DATUM
           ACCEPT.
       END CONTRACT QR-FENCE.
|}
  in
  let prog = parse_ok source in
  (* the desugar target is the registry primitive *)
  find_stmt "at-or-after CALL desugar"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.CallStmt { call_target = Ast.CallLiteral name;
                       using_params = [ bound ];
                       returning = None } ->
          assert_equal "validate-time-at-or-after" name;
          (match bound with
           | Ast.OpQualified (field, record) ->
               assert_equal "DEADLINE" field;
               assert_equal "VESTING-DATUM" record
           | _ -> assert_failure "expected qualified bound operand");
          (* and the full pipeline runs: parse -> CPS -> UPLC *)
          let cps = Cir_fixture.lower prog in
          let field_info = Cabol_cps.Field_analysis.collect_field_info prog in
          ignore
            (Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
               field_info cps.params cps.body);
          Some ()
      | _ -> None)
    (procedure_stmts prog)

(* CBL-15: EVALUATE MATCHING is locked-register surface already shipped
   by the W1 lanes; the route keeps accepting it. *)
let test_evaluate_matching_still_accepted _ =
  let _prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-MATCH.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-ITEM PIC S9(18) COMP-5.
       05 WS-OWNER-PK PIC X(28).
       05 WS-UNLOCK PIC S9(18) COMP-5.
       PROCEDURE DIVISION.
       MAIN-PARA.
           EVALUATE MATCHING WS-ITEM
           WHEN CONSTR 0 (WS-OWNER-PK, WS-UNLOCK)
               ACCEPT
           WHEN OTHER
               REJECT BECAUSE "datum shape not recognised"
           END-EVALUATE.
       END CONTRACT QR-MATCH.
|}
  in
  ()

(* CBL-23: the *> inline tail (LOCK:12-13) comments to end of line and
   never leaks into the token stream. *)
let test_inline_comment_tails _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-COMMENT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0. *> the one context
          02 TX-INFO USAGE DATA TAG 0. *> Constr 0
             03 FILLER USAGE DATA. *> inputs
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           ACCEPT. *> done
       END CONTRACT QR-COMMENT.
|}
  in
  let entries = data_entries_of_record prog "SCRIPT-CONTEXT" in
  let names =
    List.filter_map
      (fun (e : Ast.data_entry Ast.node) ->
        match e.node with
        | DataDescription d -> Some d.name
        | ConditionName _ -> None)
      entries
  in
  assert_equal [ "TX-INFO" ] names

(* the bare * after tokens stays MULTIPLY (DEF-C-10, M-C's CBL-53) *)
let test_bare_star_still_multiplies _ =
  let prog =
    parse_ok
      {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-MUL.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-CALC.
          05 WS-TOTAL PIC S9(18) COMP-5.
          05 WS-PRICE PIC S9(18) COMP-5.
          05 WS-QTY PIC S9(18) COMP-5.
       PROCEDURE DIVISION.
       MAIN-PARA.
           COMPUTE WS-TOTAL = WS-PRICE * WS-QTY.
           GOBACK.
       END CONTRACT QR-MUL.
|}
  in
  find_stmt "ComputeStmt"
    (fun (st : Ast.statement Ast.node) ->
      match st.node with
      | Ast.ComputeStmt { expr; _ } ->
          let rec has_multiply (e : Ast.arithmetic_expr Ast.node) =
            match e.node with
            | Ast.AEBinary (_, Ast.Multiply, _) -> true
            | Ast.AEBinary (l, _, r) -> has_multiply l || has_multiply r
            | _ -> false
          in
          assert_bool "COMPUTE must carry a multiply" (has_multiply expr);
          Some ()
      | _ -> None)
    (procedure_stmts prog)

(* PARSE-041: the level-desugar guard refuses a nesting the mapped ADT
   levels cannot express (04 group with a 05 child), located at the
   offending entry. *)
let test_level_guard_refuses_unrepresentable_nesting _ =
  parse_rejected "PARSE-041" 12 19
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-GUARD.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 TX-INFO USAGE DATA TAG 0.
             03 GROUP-ITEM USAGE DATA.
                05 LEAF PIC X.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-GUARD.
|}

(* PARSE-042: integer levels outside the supported set stay rejected,
   now with a located code. *)
let test_unsupported_integer_level_rejected _ =
  parse_rejected "PARSE-042" 10 10
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-LEVEL7.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          07 WEIRD-LEVEL PIC X.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-LEVEL7.
|}

(* Diagnostic spot-checks: malformed variants of the new forms reject
   with located, coded diagnostics. *)

let test_malformed_tag_rejected _ =
  (* TAG followed by a non-integer: the grammar wants INTEGER_LITERAL *)
  parse_rejected "CABOL-SYNTAX-ERROR" 9 41
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADTAG.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG X.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-BADTAG.
|}

let test_malformed_optional_word_rejected _ =
  parse_rejected "PARSE-001" 10 32
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADOPT.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 D USAGE DATA TAG 0 OPTIONALLY.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-BADOPT.
|}

let test_malformed_dynamic_word_rejected _ =
  parse_rejected "PARSE-001" 10 32
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADDYN.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 S PIC X(28) OCCURS FAST.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-BADDYN.
|}

let test_malformed_omitted_word_rejected _ =
  parse_rejected "PARSE-001" 12 36
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADOM.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
       PROCEDURE DIVISION.
       MAIN-PARA.
           IF SCRIPT-CONTEXT IS NOT GONE
               ACCEPT
           END-IF.
       END CONTRACT QR-BADOM.
|}

let test_malformed_using_subject_rejected _ =
  parse_rejected "PARSE-001" 13 21
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADUSE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
       PROCEDURE DIVISION.
       MAIN-PARA.
           VALIDATE SIGNATURE OF SOME-KEY
               USING WRONG-INFO OF SCRIPT-CONTEXT
           ACCEPT.
       END CONTRACT QR-BADUSE.
|}

let test_unknown_usage_still_rejected _ =
  (* pre-lock diagnostic preserved: PARSE-005 with its message *)
  parse_rejected "PARSE-005" 10 21
    {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. QR-BADUSE2.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT USAGE DATA TAG 0.
          02 D USAGE FLOAT-POINT.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT QR-BADUSE2.
|}

(* Minimal canonical stand-ins (kept inline so the test is
   self-contained; the eight real files are covered by the CLI gate). *)
let canonical_fc00 =
  {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. FC00-ALWAYS-ACCEPT.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 FILLER PIC X(1).
       PROCEDURE DIVISION.
       ALWAYS-ACCEPT.
           ACCEPT.
       END CONTRACT FC00-ALWAYS-ACCEPT.
|}

and canonical_fc07 =
  {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. FC07-GIFT-SIMPLE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 SCRIPT-TRANSACTION.
             10 FILLER PIC X(1).
          05 GIFT-REDEEMER.
             10 FILLER PIC X(1).
          05 SCRIPT-INFO.
             10 GIFT-DATUM.
                15 BENEFICIARY PIC X(28).
       PROCEDURE DIVISION.
       VALIDATE-GIFT.
           VALIDATE SIGNATURE OF BENEFICIARY.
           ACCEPT.
       END CONTRACT FC07-GIFT-SIMPLE.
|}

(* Pre-lock regression: the canonical set still parses through the same
   route (the CLI gate re-runs the eight files; this pins it in-test). *)
let test_fc_canonical_set_still_parses _ =
  List.iter
    (fun (id, body) ->
      let prog = parse_ok body in
      assert_equal id prog.identification.node.contract_id)
    [ ("FC00-ALWAYS-ACCEPT", canonical_fc00);
      ("FC07-GIFT-SIMPLE", canonical_fc07) ]

let () =
  run_test_tt_main
    ("qr-route-landing" >::: [
        "locked fixture parses" >:: test_locked_fixture_parses;
        "tagged linkage record and entries" >::
        test_tagged_linkage_record_and_entries;
        "tagged entry usage is Data" >:: test_tagged_entry_usage_is_data;
        "typed usage carriers" >:: test_typed_usage_carriers;
        "OCCURS DYNAMIC carries no fixed bound" >::
        test_occurs_dynamic_carries_no_fixed_bound;
        "integer levels nest faithfully" >::
        test_integer_levels_nest_faithfully;
        "OMITTED condition parses" >:: test_omitted_condition_parses;
        "OMITTED condition lowers the presence probe" >::
        test_omitted_condition_lowers_presence_probe;
        "OMITTED condition concrete-datum semantics" >::
        test_omitted_condition_concrete_datum_semantics;
        "OMITTED malformed shapes stay located" >::
        test_omitted_condition_malformed_shapes_stay_located;
        "qualified VALIDATE SIGNATURE" >:: test_qualified_validate_signature;
        "qualified VALIDATE TIME-RANGE strict" >::
        test_qualified_validate_time_after;
        "qualified VALIDATE TIME-RANGE strict upper" >::
        test_qualified_validate_time_before;
        "inclusive fence desugars and compiles" >::
        test_inclusive_fence_compiles;
        "EVALUATE MATCHING still accepted" >::
        test_evaluate_matching_still_accepted;
        "*> inline tails" >:: test_inline_comment_tails;
        "bare star still multiplies" >:: test_bare_star_still_multiplies;
        "PARSE-041 level guard" >::
        test_level_guard_refuses_unrepresentable_nesting;
        "PARSE-042 unsupported level" >::
        test_unsupported_integer_level_rejected;
        "malformed TAG" >:: test_malformed_tag_rejected;
        "malformed OPTIONAL word" >:: test_malformed_optional_word_rejected;
        "malformed DYNAMIC word" >:: test_malformed_dynamic_word_rejected;
        "malformed OMITTED word" >:: test_malformed_omitted_word_rejected;
        "malformed USING subject" >:: test_malformed_using_subject_rejected;
        "unknown usage still rejected" >::
        test_unknown_usage_still_rejected;
        "canonical FC stand-ins parse" >::
        test_fc_canonical_set_still_parses;
      ])
