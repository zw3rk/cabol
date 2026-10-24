(** Contract validation framework for CABOL *)

open Cabol_common.Ast

type validation_error = {
  location : loc;
  severity : severity;
  code : string;
  message : string;
}

and severity = Error | Warning | Info

type validation_result = 
  | Valid
  | Invalid of validation_error list

module ErrorCollector = struct
  let create () = ref []
  
  let add_error collector loc code message =
    collector := { location = loc; severity = Error; code; message } :: !collector
    
  let add_warning collector loc code message =
    collector := { location = loc; severity = Warning; code; message } :: !collector
    
  let add_info collector loc code message =
    collector := { location = loc; severity = Info; code; message } :: !collector
    
  let get_errors collector = List.rev !collector
end

let is_midnight_boolean_picture pic =
  String.equal (String.uppercase_ascii (String.trim pic)) "BOOLEAN"

(** Check if an identifier follows naming conventions *)
let check_identifier_naming id loc collector =
  (* COBOL-style identifiers should use hyphens, not underscores *)
  if String.contains id '_' then
    ErrorCollector.add_warning collector loc "NAMING001" 
      (Printf.sprintf "Identifier '%s' uses underscores; COBOL style prefers hyphens" id);
  
  (* Check for reserved words used as identifiers *)
  let reserved = ["MOVE"; "ADD"; "COMPUTE"; "IF"; "ELSE"; "PERFORM"; "CONTRACT"] in
  let upper_id = String.uppercase_ascii id in
  if List.mem upper_id reserved then
    ErrorCollector.add_error collector loc "NAMING002"
      (Printf.sprintf "Cannot use reserved word '%s' as identifier" id)
  else
    (* Check if identifier contains reserved words *)
    List.iter (fun reserved_word ->
      if String.length upper_id >= String.length reserved_word &&
         (try let _ = Str.search_forward (Str.regexp reserved_word) upper_id 0 in true 
          with Not_found -> false) then
        ErrorCollector.add_warning collector loc "NAMING003"
          (Printf.sprintf "Identifier '%s' contains reserved word '%s'" id reserved_word)
    ) reserved

(** Validate data division entries *)
let validate_data_entry collector entry =
  match entry.node with
  | DataDescription desc ->
      check_identifier_naming desc.name entry.loc collector;
      
      (* Check level numbers *)
      (match desc.level with
       | Level77 when desc.occurs <> None ->
           ErrorCollector.add_error collector entry.loc "DATA001"
             "Level 77 items cannot have OCCURS clause"
       | Level88 ->
           ErrorCollector.add_error collector entry.loc "DATA002"
             "Level 88 cannot be used for data descriptions"
       | _ -> ());
      
      (* Check PIC clause *)
      (match desc.picture with
       | Some pic ->
           if String.length pic = 0 then
             ErrorCollector.add_error collector entry.loc "DATA003"
               "Empty PICTURE clause"
           else if is_midnight_boolean_picture pic then
             ()
           else if
             (* DEF-C-12: this sanity class must match the lexer's
                [pic_string] (lexer.mll) — the old [9XSV()0-9] class
                rejected edit/format characters the lexer accepts
                (A Z P + - , . $ B C D R * / and lowercase), and the
                unanchored prefix match hid trailing junk. Anchored ($) so
                every character must be a picture character. *)
             not
               (Str.string_match
                  (Str.regexp "[Ss9XxAaVvZzPp+,.$Bb0CcDdRr*()/0-9-]+$")
                  pic 0)
           then
             ErrorCollector.add_warning collector entry.loc "DATA004"
               (Printf.sprintf "Unusual PICTURE clause: %s" pic)
       | None when desc.usage = Some Data -> ()
       | None
         when desc.level <> Level01
              && desc.redefines = None
              && desc.subordinates = [] ->
           (* M2: checked recursively since the recursion, so the guard
              must exclude nested GROUP items (no PIC is legitimate when
              subordinates exist); a nested PIC-less elementary is what
              DATA005 means. *)
           ErrorCollector.add_warning collector entry.loc "DATA005"
             "Elementary item missing PICTURE clause"
       | _ -> ());
      
      (* Check REDEFINES *)
      (match desc.redefines with
       | Some base when base = desc.name ->
           ErrorCollector.add_error collector entry.loc "DATA006"
             "Field cannot REDEFINE itself"
       | _ -> ());

      (* Check FIELD-INDEX range *)
      (match desc.field_index with
       | Some idx when idx < 0 || idx > 15 ->
           ErrorCollector.add_error collector entry.loc "DATA008"
             (Printf.sprintf "FIELD-INDEX %d out of range (valid: 0-15)" idx)
       | _ -> ())
      
  | ConditionName cond ->
      check_identifier_naming cond.cn_name entry.loc collector;
      
      (* Check condition value *)
      if String.length cond.cn_value = 0 then
        ErrorCollector.add_error collector entry.loc "DATA007"
          "Condition name must have a non-empty value"

let rec iter_data_entry f entry =
  f entry;
  match entry.node with
  | DataDescription desc -> List.iter (iter_data_entry f) desc.subordinates
  | ConditionName _ -> ()

let iter_data_division_entries data f =
  List.iter (iter_data_entry f) data.working_storage;
  List.iter (iter_data_entry f) data.ledger_storage;
  List.iter (iter_data_entry f) data.witness_storage;
  List.iter
    (fun (_name, _loc, entries) -> List.iter (iter_data_entry f) entries)
    data.linkage_records

(** Validate statement *)
let rec validate_statement collector stmt =
  match stmt.node with
  | MoveCorresponding _ ->
      (* MOVE CORRESPONDING is validated during CPS transform *)
      ()
  | MoveStmt (_src, dest)
  | MoveDisclosureStmt (_src, dest) ->
      (* Check that we're not moving to a literal *)
      (match dest.node with
       | OpLiteral _ ->
           ErrorCollector.add_error collector stmt.loc "STMT001"
             "Cannot MOVE to a literal value"
       | _ -> ())

  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      (* Check for division by zero literals *)
      Option.iter (List.iter (validate_statement collector)) on_size_error;
      Option.iter (List.iter (validate_statement collector)) not_on_size_error;
      let rec check_div_zero = function
        | AEBinary (left, Divide, right) ->
            (match right.node with
             | AEOperand (OpInteger 0) ->
                 ErrorCollector.add_error collector stmt.loc "STMT002"
                   "Division by zero"
             | _ -> ());
            (* DEF-C-03: a Divide whose divisor is not a literal zero
               previously stopped here, so a nested literal division in
               either operand — e.g. COMPUTE X = (1 / 0) / Y — passed the
               lint. Recurse into both operands. *)
            check_div_zero left.node;
            check_div_zero right.node
        | AEBinary (left, _, right) ->
            check_div_zero left.node;
            check_div_zero right.node
        | _ -> ()
      in
      check_div_zero expr.node
      
  | IfStmt { then_stmts; else_stmts; _ } ->
      List.iter (validate_statement collector) then_stmts;
      Option.iter (List.iter (validate_statement collector)) else_stmts
      
  | PerformStmt (PerformThru _) ->
      (* PERFORM THRU has no body to recurse into *)
      ()
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ }) ->
      List.iter (validate_statement collector) body
      
  | ValidateStmt _ ->
      (* Blockchain-specific validations are always ok *)
      ()
      
  | GobackStmt goback ->
      (match goback with
       | Some _ ->
           ErrorCollector.add_info collector stmt.loc "STMT003"
             "GOBACK RETURNING is used - ensure return value is needed"
       | None -> ())

  (* M5: statement checks must reach statements nested inside
     EVALUATE / EVALUATE MATCHING / PERFORM VARYING MAP / SEARCH and
     the ADD/SUBTRACT size-error handlers; the old catch-all skipped
     them all. *)
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter
        (fun (_value_cond, stmts) ->
          List.iter (validate_statement collector) stmts)
        when_clauses;
      Option.iter (List.iter (validate_statement collector)) when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm -> List.iter (validate_statement collector) arm.arm_stmts)
        arms;
      Option.iter (List.iter (validate_statement collector)) when_other
  | PerformStmt (PerformVaryingMap { body; _ }) ->
      List.iter (validate_statement collector) body
  | SearchStmt search -> (
      match search with
      | SearchBasic { when_clauses = wcs; at_end; _ } ->
          List.iter
            (fun (_cond, stmts) ->
              List.iter (validate_statement collector) stmts)
            wcs;
          List.iter (validate_statement collector) at_end
      | SearchAll { at_end; when_clause = _cond, stmts; _ } ->
          List.iter (validate_statement collector) stmts;
          List.iter (validate_statement collector) at_end)
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      Option.iter (List.iter (validate_statement collector)) on_size_error;
      Option.iter (List.iter (validate_statement collector)) not_on_size_error

  | _ -> ()

let rec iter_statement f stmt =
  f stmt;
  match stmt.node with
  | IfStmt { then_stmts; else_stmts; _ } ->
      List.iter (iter_statement f) then_stmts;
      Option.iter (List.iter (iter_statement f)) else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter
        (fun (_cond, stmts) -> List.iter (iter_statement f) stmts)
        when_clauses;
      Option.iter (List.iter (iter_statement f)) when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm -> List.iter (iter_statement f) arm.arm_stmts)
        arms;
      Option.iter (List.iter (iter_statement f)) when_other
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ }) ->
      List.iter (iter_statement f) body
  | SearchStmt search -> (
      (* DEF-C-04: SEARCH bodies were skipped, so TARGET013
         (Cardano-only statements under MIDNIGHT-ZKIR-V1) escaped when
         the offending statement sat inside a SEARCH WHEN/AT END arm.
         Mirror validate_statement's SearchStmt coverage. *)
      match search with
      | SearchBasic { when_clauses = wcs; at_end; _ } ->
          List.iter
            (fun (_cond, stmts) -> List.iter (iter_statement f) stmts)
            wcs;
          List.iter (iter_statement f) at_end
      | SearchAll { at_end; when_clause = _cond, stmts; _ } ->
          List.iter (iter_statement f) stmts;
          List.iter (iter_statement f) at_end)
  | ComputeStmt { on_size_error; not_on_size_error; _ }
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      Option.iter (List.iter (iter_statement f)) on_size_error;
      Option.iter (List.iter (iter_statement f)) not_on_size_error
  | _ -> ()

let iter_procedure_statements proc f =
  List.iter
    (fun para ->
      List.iter (fun sentence -> List.iter (iter_statement f) sentence)
        para.node.sentences)
    proc.paragraphs;
  List.iter
    (fun entry ->
      List.iter (fun sentence -> List.iter (iter_statement f) sentence)
        entry.node.entry_sentences)
    proc.entry_points

(** Validate procedure division *)
let validate_procedure collector proc_div =
  let proc = proc_div.node in
  
  (* Must have at least one paragraph *)
  if List.length proc.paragraphs = 0 && List.length proc.entry_points = 0 then
    ErrorCollector.add_error collector proc_div.loc "PROC001"
      "PROCEDURE DIVISION must contain at least one paragraph or entry point";
  
  (* Check each paragraph *)
  List.iter (fun para ->
    let p = para.node in
    check_identifier_naming p.name para.loc collector;
    
    (* Check for empty paragraphs *)
    if List.length p.sentences = 0 then
      ErrorCollector.add_warning collector para.loc "PROC002"
        (Printf.sprintf "Paragraph '%s' is empty" p.name);
    
    (* Validate statements *)
    List.iter (List.iter (validate_statement collector)) p.sentences
  ) proc.paragraphs;

  List.iter (fun entry ->
    let e = entry.node in
    check_identifier_naming e.entry_name entry.loc collector;
    if List.length e.entry_sentences = 0 then
      ErrorCollector.add_warning collector entry.loc "PROC003"
        (Printf.sprintf "Entry point '%s' is empty" e.entry_name);
    List.iter (List.iter (validate_statement collector)) e.entry_sentences
  ) proc.entry_points

let rec statement_has_midnight_only stmt =
  match stmt.node with
  | MoveDisclosureStmt _ | RejectTransactionStmt _ | ExitCircuitStmt -> true
  | MoveCorresponding (_src, _dest, true) -> true
  | AddStmt { disclosure = true; _ }
  | SubtractStmt { disclosure = true; _ } ->
      true
  | IfStmt { then_stmts; else_stmts; _ } ->
      List.exists statement_has_midnight_only then_stmts
      || Option.value
           (Option.map (List.exists statement_has_midnight_only) else_stmts)
           ~default:false
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_, stmts) -> List.exists statement_has_midnight_only stmts)
        when_clauses
      || Option.value
           (Option.map (List.exists statement_has_midnight_only) when_other)
           ~default:false
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> List.exists statement_has_midnight_only arm.arm_stmts)
        arms
      || Option.value
           (Option.map (List.exists statement_has_midnight_only) when_other)
           ~default:false
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ }) ->
      List.exists statement_has_midnight_only body
  | SearchStmt search -> (
      (* DEF-C-04: SEARCH WHEN/AT END bodies were skipped, so a
         Midnight-only statement inside a SEARCH escaped TARGET004 under
         COMPILER-TARGET. CARDANO-UPLC-V3. *)
      match search with
      | SearchBasic { when_clauses = wcs; at_end; _ } ->
          List.exists
            (fun (_cond, stmts) ->
              List.exists statement_has_midnight_only stmts)
            wcs
          || List.exists statement_has_midnight_only at_end
      | SearchAll { at_end; when_clause = _cond, stmts; _ } ->
          List.exists statement_has_midnight_only stmts
          || List.exists statement_has_midnight_only at_end)
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      (* DEF-C-04: size-error handler lists were skipped by this walker
         too, so a Midnight-only statement in a handler escaped
         TARGET004. (The disclosure=true cases above are matched first.) *)
      Option.value
        (Option.map (List.exists statement_has_midnight_only) on_size_error)
        ~default:false
      || Option.value
           (Option.map
              (List.exists statement_has_midnight_only)
              not_on_size_error)
           ~default:false
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      Option.value
        (Option.map (List.exists statement_has_midnight_only) on_size_error)
        ~default:false
      || Option.value
           (Option.map
              (List.exists statement_has_midnight_only)
              not_on_size_error)
           ~default:false
  | _ -> false

let cardano_only_statement_message stmt =
  match stmt.node with
  | ValidateStmt _ ->
      Some "VALIDATE is only supported for COMPILER-TARGET. CARDANO-UPLC-V3."
  | AssertStmt _ ->
      Some "ASSERT is only supported for COMPILER-TARGET. CARDANO-UPLC-V3."
  | RejectStmt _ ->
      Some
        "REJECT is only supported for COMPILER-TARGET. CARDANO-UPLC-V3; use REJECT-TRANSACTION CODE under MIDNIGHT-ZKIR-V1."
  | InspectStmt { for_what = InspectAnyAsset id; _ } ->
      Some
        (Printf.sprintf
           "INSPECT ... FOR ANY ASSET OF %s is only supported for COMPILER-TARGET. CARDANO-UPLC-V3; pass explicit Midnight entry-point data or use ledger MAP-OF lookups under MIDNIGHT-ZKIR-V1."
           id)
  | _ -> None

let call_target_name = function
  | CallLiteral s | CallIdentifier s -> s

let is_persistent_hash_call c =
  String.equal
    (String.uppercase_ascii (call_target_name c.call_target))
    "PERSISTENT-HASH"

let linkage_identifiers data =
  let names = Hashtbl.create 32 in
  let add name = Hashtbl.replace names (String.uppercase_ascii name) () in
  List.iter
    (fun (record_name, _loc, entries) ->
      add record_name;
      List.iter
        (iter_data_entry (fun entry ->
             match entry.node with
             | DataDescription desc -> add desc.name
             | ConditionName _ -> ()))
        entries)
    data.linkage_records;
  names

let validate_midnight_entry_points collector data proc =
  let linkage_names = linkage_identifiers data in
  let entry_names = Hashtbl.create 16 in
  List.iter
    (fun entry ->
      let entry_name = String.uppercase_ascii entry.node.entry_name in
      if Hashtbl.mem entry_names entry_name then
        ErrorCollector.add_error collector entry.loc "TARGET015"
          (Printf.sprintf
             "Duplicate ENTRY-POINT %s under MIDNIGHT-ZKIR-V1."
             entry.node.entry_name)
      else Hashtbl.add entry_names entry_name ();
      let using_names = Hashtbl.create 8 in
      List.iter
        (fun arg ->
          let key = String.uppercase_ascii arg in
          if Hashtbl.mem using_names key then
            ErrorCollector.add_error collector entry.loc "TARGET017"
              (Printf.sprintf
                 "ENTRY-POINT %s lists USING argument %s more than once."
                 entry.node.entry_name arg)
          else Hashtbl.add using_names key ();
          if not (Hashtbl.mem linkage_names key) then
            ErrorCollector.add_error collector entry.loc "TARGET014"
              (Printf.sprintf
                 "ENTRY-POINT %s USING argument %s must be declared in LINKAGE SECTION."
                 entry.node.entry_name arg))
        entry.node.entry_using)
    proc.entry_points

let validate_target_compatibility collector program =
  let target = program.environment.node.compiler_target in
  let data = program.data.node in
  let proc = program.procedure.node in
  match target with
  | CardanoUplcV3 ->
      iter_data_division_entries data (fun entry ->
        match entry.node with
        | DataDescription { usage = Some OctetVector; _ } ->
            ErrorCollector.add_error collector entry.loc "TARGET007"
              "OCTET-VECTOR usage requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
        | DataDescription { usage = Some ComputationalX; _ } ->
            ErrorCollector.add_error collector entry.loc "TARGET008"
              "COMPUTATIONAL-X / ZK-FIELD-ELEMENT usage requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
        | DataDescription { picture = Some pic; _ }
          when is_midnight_boolean_picture pic ->
            ErrorCollector.add_error collector entry.loc "TARGET018"
              "PIC BOOLEAN requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
        | _ -> ());
      if data.ledger_storage <> [] then
        ErrorCollector.add_error collector program.data.loc "TARGET001"
          "LEDGER-STORAGE SECTION requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
      if data.witness_storage <> [] then
        ErrorCollector.add_error collector program.data.loc "TARGET002"
          "WITNESS-STORAGE SECTION requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
      if proc.entry_points <> [] then
        ErrorCollector.add_error collector program.procedure.loc "TARGET003"
          "ENTRY-POINT requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
      List.iter (fun para ->
        List.iter (fun sentence ->
          if List.exists statement_has_midnight_only sentence then
            ErrorCollector.add_error collector para.loc "TARGET004"
              "Midnight-only statements require COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
        ) para.node.sentences
      ) proc.paragraphs
  | MidnightZkirV1 ->
      if proc.entry_points = [] then
        ErrorCollector.add_error collector program.procedure.loc "TARGET005"
          "MIDNIGHT-ZKIR-V1 requires at least one ENTRY-POINT.";
      if program.verification.node.blaster_theorems <> [] then
        ErrorCollector.add_error collector program.verification.loc "TARGET006"
          "BLASTER SECTION is only supported for CARDANO-UPLC-V3."
      ;
      if program.identification.node.script_purpose_declared then
        ErrorCollector.add_error collector program.identification.loc "TARGET009"
          "SCRIPT-PURPOSE is only supported for COMPILER-TARGET. CARDANO-UPLC-V3.";
      if program.environment.node.reference_scripts <> []
         || program.environment.node.reference_inputs <> [] then
        ErrorCollector.add_error collector program.environment.loc "TARGET010"
          "ON-CHAIN-IO SELECT declarations are only supported for COMPILER-TARGET. CARDANO-UPLC-V3.";
      if proc.paragraphs <> [] then
        ErrorCollector.add_error collector program.procedure.loc "TARGET011"
          "Cardano validator paragraphs are not supported under MIDNIGHT-ZKIR-V1; use ENTRY-POINT definitions.";
      validate_midnight_entry_points collector data proc;
      iter_data_division_entries data (fun entry ->
        match entry.node with
        | DataDescription { usage = Some (Blockchain usage); _ } ->
            ErrorCollector.add_error collector entry.loc "TARGET012"
              (Printf.sprintf
                 "%s usage is only supported for COMPILER-TARGET. CARDANO-UPLC-V3; use PIC/OCTET-VECTOR/ZK-FIELD-ELEMENT types under MIDNIGHT-ZKIR-V1."
                 (string_of_usage (Blockchain usage)))
        | _ -> ());
      iter_procedure_statements proc (fun stmt ->
        match cardano_only_statement_message stmt with
        | Some message ->
            ErrorCollector.add_error collector stmt.loc "TARGET013" message
        | None -> (
            match stmt.node with
            | CallStmt c when is_persistent_hash_call c ->
                ErrorCollector.add_error collector stmt.loc "TARGET016"
                  "PERSISTENT-HASH is a deterministic intrinsic under MIDNIGHT-ZKIR-V1; use FUNCTION PERSISTENT-HASH(...) instead of CALL."
            | _ -> ()))

(** Validate linkage section *)
let validate_linkage collector program =
  let linkage_records = program.data.node.linkage_records in
  match program.environment.node.compiler_target with
  | MidnightZkirV1 -> (
      match linkage_records with
      | [] ->
          ErrorCollector.add_info collector dummy_loc "LINK001"
            "No LINKAGE SECTION - contract has no parameters"
      | [_] | [_; _] | [_; _; _] -> ()
      | _ ->
          ErrorCollector.add_warning collector dummy_loc "LINK002"
            (Printf.sprintf "Unusual number of linkage parameters: %d"
               (List.length linkage_records)))
  | CardanoUplcV3 ->
      let skip =
        List.filter_map
          (function
            | SelectReferenceInput (n, _, _) -> Some n
            | _ -> None)
          program.environment.node.reference_inputs
      in
      let skip_u = List.map String.uppercase_ascii skip in
      let args =
        List.filter
          (fun (name, _, _) ->
            not
              (List.exists
                 (fun s -> String.uppercase_ascii name = s)
                 skip_u))
          linkage_records
      in
      match args with
      | [] ->
          ErrorCollector.add_info collector dummy_loc "LINK001"
            "No LINKAGE SECTION - contract has no ScriptContext argument"
      | [ _ ] -> ()
      | (_, loc, _) :: _ ->
          ErrorCollector.add_error collector loc "LINK004"
            "CARDANO-UPLC-V3 LINKAGE must declare one 01 for the ScriptContext \
             argument; nest TxInfo, Redeemer, and ScriptInfo as its 05s. Extra \
             01s are only SELECT REFERENCE-INPUT records."

(** EP-CABOL M1: explicit script purpose (Cardano only; Midnight owns
    the paragraph via TARGET009). The script-info group is the third
    child of the single LINKAGE context record, FILLERs counted — the
    same positional reading as [Linkage_role.of_records]. *)
let validate_purpose collector program =
  match program.environment.node.compiler_target with
  | MidnightZkirV1 -> ()
  | CardanoUplcV3 ->
      let id = program.identification.node in
      let data = program.data.node in
      let proc = program.procedure.node in
      let module Purpose = Cabol_common.Purpose in
      let skip =
        List.filter_map
          (function
            | SelectReferenceInput (n, _, _) -> Some (String.uppercase_ascii n)
            | _ -> None)
          program.environment.node.reference_inputs
      in
      let is_context_record (name, _, _) =
        not (List.mem (String.uppercase_ascii name) skip)
      in
      let context_records = List.filter is_context_record data.linkage_records in
      let has_context =
        context_records <> [] || proc.procedure_using <> None
      in
      (* PURP001: a context without a paragraph. *)
      (match id.script_purpose with
       | No_context when has_context ->
           let loc =
             match context_records with
             | (_, loc, _) :: _ -> loc
             | [] -> program.procedure.loc
           in
           ErrorCollector.add_error collector loc "PURP001"
             "This program declares a LINKAGE context (or PROCEDURE DIVISION \
              USING) but no SCRIPT-PURPOSE paragraph. Write the paragraph: \
              SCRIPT-PURPOSE. SPENDING. (or MINTING, REWARDING, CERTIFYING, \
              VOTING, PROPOSING) for a named purpose, or SCRIPT-PURPOSE. ANY. \
              to bind the script info raw."
       | _ -> ());
      (* PURP004: USING must name the LINKAGE 01 record. *)
      (match proc.procedure_using with
       | None -> ()
       | Some name ->
           let names =
             List.map
               (fun (n, _, _) -> String.uppercase_ascii n)
               data.linkage_records
           in
           if not (List.mem (String.uppercase_ascii name) names) then
             ErrorCollector.add_error collector program.procedure.loc "PURP004"
               (Printf.sprintf
                  "PROCEDURE DIVISION USING %s names no LINKAGE SECTION 01 \
                   record%s."
                  name
                  (match data.linkage_records with
                   | [] -> " (there is no LINKAGE SECTION)"
                   | records ->
                       Printf.sprintf " (LINKAGE declares: %s)"
                         (String.concat ", "
                            (List.map (fun (n, _, _) -> n) records)))));
      (* PURP002/PURP003: the tag on the script-info group. *)
      let script_info_desc =
        match context_records with
        | [ (_, _, entries) ] ->
            let groups =
              List.filter_map
                (fun (entry : data_entry node) ->
                  match entry.node with
                  | DataDescription desc -> Some desc
                  | ConditionName _ -> None)
                entries
            in
            List.nth_opt groups 2
        | _ -> None
      in
      (match script_info_desc with
       | None -> ()
       | Some si_desc -> (
           match si_desc.tag with
           | None -> ()
           | Some (TagNumber n, tag_loc) ->
               let want =
                 match Purpose.purpose_of_tag n with
                 | Some purpose ->
                     Printf.sprintf "TAG %s" (Purpose.word purpose)
                 | None ->
                     "a purpose word (TAG SPENDING, TAG MINTING, TAG \
                      REWARDING, TAG CERTIFYING, TAG VOTING or TAG PROPOSING)"
               in
               ErrorCollector.add_error collector tag_loc "PURP002"
                 (Printf.sprintf
                    "The tag on the script-info group %s must be a purpose \
                     word, not TAG %d: write %s."
                    si_desc.name n want)
           | Some (TagPurpose purpose, tag_loc) ->
               (* PURP006: the children state the exact arity. A
                  tagged group that declares children must declare one
                  per field of its purpose (FILLER holds the place of
                  a field the program does not read). *)
               let needed =
                 match purpose with
                 | Spending | Certifying | Proposing -> 2
                 | Minting | Rewarding | Voting -> 1
               in
               let declared_children =
                 List.length
                   (List.filter
                      (fun (entry : data_entry node) ->
                        match entry.node with
                        | DataDescription _ -> true
                        | ConditionName _ -> false)
                      si_desc.subordinates)
               in
               if declared_children > 0 && declared_children <> needed then
                 ErrorCollector.add_error collector tag_loc "PURP006"
                   (Printf.sprintf
                      "The script-info group %s (TAG %s) declares %d \
                       child item(s), but a %s script info has %d fields. \
                       The children state the exact arity, one item per \
                       field in order: write FILLER USAGE DATA. for a \
                       field the program does not read."
                      si_desc.name (Purpose.word purpose) declared_children
                      (String.lowercase_ascii (Purpose.word purpose))
                      needed);
               (match id.script_purpose with
               | Named declared when declared = purpose -> ()
               | Named declared ->
                   ErrorCollector.add_error collector tag_loc "PURP003"
                     (Printf.sprintf
                        "SCRIPT-PURPOSE. %s. disagrees with %s on the \
                         script-info group %s: the tag word must match the \
                         paragraph."
                        (Purpose.word declared) ("TAG " ^ Purpose.word purpose)
                        si_desc.name)
               | Any_purpose ->
                   ErrorCollector.add_error collector tag_loc "PURP003"
                     (Printf.sprintf
                        "SCRIPT-PURPOSE. ANY. disagrees with %s on the \
                         script-info group %s: an ANY program binds the \
                         script-info item raw, so remove the purpose word."
                        ("TAG " ^ Purpose.word purpose) si_desc.name)
               | No_context -> ())));
      (* PURP005: a purpose word anywhere but the script-info group. *)
      let is_script_info desc =
        match script_info_desc with
        | Some si -> si == desc
        | None -> false
      in
      let rec check_entries entries =
        List.iter
          (fun (entry : data_entry node) ->
            match entry.node with
            | ConditionName _ -> ()
            | DataDescription desc ->
                (match desc.tag with
                 | Some (TagPurpose purpose, tag_loc)
                   when not (is_script_info desc) ->
                     ErrorCollector.add_error collector tag_loc "PURP005"
                       (Printf.sprintf
                          "%s is only allowed on the script-info group \
                           (the third child of the LINKAGE context record); \
                           every other tag stays a number."
                          ("TAG " ^ Purpose.word purpose))
                 | _ -> ());
                check_entries desc.subordinates)
          entries
      in
      List.iter
        (fun (_, _, entries) -> check_entries entries)
        data.linkage_records

(** LINKAGE write survey and refusal (CBL-57).

    LINKAGE items are read-only transaction inputs (datum, redeemer,
    script context): a program that needs a changed value copies it
    into a WORKING-STORAGE item first. A procedure write to a LINKAGE
    item compiles today but is silently lost — later reads resolve
    through the script-context field chain again (never through the
    rebound name), in both the pasted and the function PERFORM forms.

    A "write to a LINKAGE item" is any static write target whose leaf
    name is declared in the program's LINKAGE SECTION: the 01 record
    names, every nested field name (subordinates of groups, OCCURS
    children), level-88 condition names (SET writes the parent through
    the condition name), and REDEFINES aliases declared in LINKAGE.
    A written name whose REDEFINES chain (across any section) ends at
    a LINKAGE-declared name is the same item under another spelling,
    so it counts too. This mirrors the transform's own read
    resolution ([Transform_expr.transform_identifier] prefers LINKAGE
    field chains over same-named working variables), which is what
    makes every such write unobservable to later reads.

    Covered write forms (every statement the grammar gives a write
    target to; the language has no MULTIPLY/DIVIDE statements, no
    INITIALIZE, no INSPECT CONVERTING, and no RENAMES): MOVE (TO),
    MOVE CORRESPONDING (TO record), ADD (TO), SUBTRACT (FROM),
    COMPUTE (every target), SET (index and condition), STRING (INTO
    target and POINTER), UNSTRING (every INTO target, POINTER and
    TALLYING), INSPECT REPLACING (target) and INSPECT TALLYING
    (counter), PERFORM VARYING (control variable) and PERFORM
    VARYING MAP (key/value accumulators), SEARCH VARYING, CALL
    RETURNING. CALL USING arguments are reads on every builtin (pure
    primops and probes take inputs, RETURNING carries the output).
    PERFORM THRU/PARAGRAPH writes are caught at their own location:
    every paragraph and entry point is walked, not just reachable
    ones. Destinations carry no source location in the AST, so each
    hit is located at its statement. *)

(** One static write to a LINKAGE-declared name. *)
type linkage_write = {
  lw_loc : loc;
  lw_kind : string;
  lw_name : string;
}

(** Upper-cased names declared in the LINKAGE SECTION: record names,
    every nested field name, and level-88 condition names. *)
let linkage_item_names (data : data_division) =
  let names = Hashtbl.create 64 in
  let add name = Hashtbl.replace names (String.uppercase_ascii name) () in
  let rec walk_entries entries =
    List.iter
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            add desc.name;
            walk_entries desc.subordinates
        | ConditionName cn -> add cn.cn_name)
      entries
  in
  List.iter
    (fun (record_name, _loc, entries) ->
      add record_name;
      walk_entries entries)
    data.linkage_records;
  names

(** Upper-cased REDEFINES base for every item that redefines another,
    across all four sections (REDEFINES may alias across sections). *)
let redefines_bases (data : data_division) =
  let bases = Hashtbl.create 64 in
  let rec walk_entries entries =
    List.iter
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            (match desc.redefines with
             | Some base ->
                 Hashtbl.replace bases
                   (String.uppercase_ascii desc.name)
                   (String.uppercase_ascii base)
             | None -> ());
            walk_entries desc.subordinates
        | ConditionName _ -> ())
      entries
  in
  walk_entries data.working_storage;
  walk_entries data.ledger_storage;
  walk_entries data.witness_storage;
  List.iter (fun (_, _, entries) -> walk_entries entries) data.linkage_records;
  bases

(** True when [name] names a LINKAGE item under any spelling: direct
    declaration, or a REDEFINES chain leading to one. *)
let resolves_to_linkage linkage_names bases name =
  let rec follow seen upper =
    if Hashtbl.mem linkage_names upper then true
    else if List.mem upper seen then false
    else
      match Hashtbl.find_opt bases upper with
      | None -> false
      | Some base -> follow (upper :: seen) base
  in
  follow [] (String.uppercase_ascii name)

(** Written leaf names of a destination operand. Literals, integers,
    bools and FUNCTION calls are not names (the transform rejects
    them as destinations already). *)
let written_leaf_names : operand -> string list = function
  | OpIdentifier id -> [ id ]
  | OpQualified (field, _) -> [ field ]
  | OpQualifiedMulti (field, _) -> [ field ]
  | OpArrayAccess (id, _) -> [ id ]
  | OpQualifiedArray (field, _, _) -> [ field ]
  | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ -> []

(** Leaf names of a group's subordinates (nested groups flattened),
    mirroring [transform_move_corresponding]. *)
let rec corresponding_leaf_names entries =
  List.concat_map
    (fun entry ->
      match entry.node with
      | DataDescription desc ->
          if desc.subordinates = [] then [ desc.name ]
          else corresponding_leaf_names desc.subordinates
      | ConditionName _ -> [])
    entries

let find_group_subordinates name entries =
  let rec search entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription desc
          when String.uppercase_ascii desc.name = String.uppercase_ascii name ->
            Some desc.subordinates
        | DataDescription desc -> search desc.subordinates
        | ConditionName _ -> None)
      entries
  in
  search entries

(** Collect every static write to a LINKAGE-declared name in the
    procedure division, in source order. Pure survey: no diagnostics. *)
let collect_linkage_writes (data : data_division) proc_div =
  let linkage_names = linkage_item_names data in
  let bases = redefines_bases data in
  let is_linkage name = resolves_to_linkage linkage_names bases name in
  let hits = ref [] in
  let hit loc kind name =
    hits := { lw_loc = loc; lw_kind = kind; lw_name = name } :: !hits
  in
  let check_operand loc kind op =
    List.iter
      (fun name -> if is_linkage name then hit loc kind name)
      (written_leaf_names op)
  in
  let check_name loc kind name =
    if is_linkage name then hit loc kind name
  in
  let check_names loc kind names =
    List.iter (check_name loc kind) names
  in
  let check_optional_names loc kind = function
    | None -> ()
    | Some name -> check_name loc kind name.node
  in
  (* Subordinates of a group item, searching working storage first
     then linkage records (same order as [transform_move_corresponding]). *)
  let group_subordinates name =
    match find_group_subordinates name data.working_storage with
    | Some subs -> Some subs
    | None -> (
        match find_group_subordinates name data.ledger_storage with
        | Some subs -> Some subs
        | None -> (
            match find_group_subordinates name data.witness_storage with
            | Some subs -> Some subs
            | None ->
                List.find_map
                  (fun (_, _, entries) -> find_group_subordinates name entries)
                  data.linkage_records))
  in
  let check_corresponding loc src_record dest_record =
    check_name loc "MOVE CORRESPONDING" dest_record;
    match group_subordinates src_record, group_subordinates dest_record with
    | Some src_subs, Some dest_subs ->
        let dest_leaves = corresponding_leaf_names dest_subs in
        let dest_upper =
          List.map
            (fun n -> (String.uppercase_ascii n, n))
            dest_leaves
        in
        List.iter
          (fun src_name ->
            match
              List.assoc_opt (String.uppercase_ascii src_name) dest_upper
            with
            | Some dest_name -> check_name loc "MOVE CORRESPONDING" dest_name
            | None -> ())
          (corresponding_leaf_names src_subs)
    | _ -> ()
  in
  let rec walk stmt =
    let loc = stmt.loc in
    match stmt.node with
    | MoveStmt (_, dest) | MoveDisclosureStmt (_, dest) ->
        check_operand loc "MOVE" dest.node
    | MoveCorresponding (src_record, dest_record, _) ->
        check_corresponding loc src_record.node dest_record.node
    | AddStmt { dest; on_size_error; not_on_size_error; _ } ->
        check_operand loc "ADD" dest.node;
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
        check_operand loc "SUBTRACT" dest.node;
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ } ->
        check_names loc "COMPUTE" (dest.node :: List.map (fun d -> d.node) extra_dests);
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | InspectStmt { tallying; _ } -> check_name loc "INSPECT TALLYING" tallying.node
    | InspectReplacingStmt { target; _ } ->
        check_name loc "INSPECT REPLACING" target.node
    | StringStmt { target; string_pointer; _ } ->
        check_name loc "STRING" target.node;
        check_optional_names loc "STRING POINTER" string_pointer
    | UnstringStmt { targets; unstring_pointer; tallying; _ } ->
        check_names loc "UNSTRING" (List.map (fun t -> t.node) targets);
        check_optional_names loc "UNSTRING POINTER" unstring_pointer;
        check_optional_names loc "UNSTRING TALLYING" tallying
    | SetStmt (SetIndex (id, _)) -> check_name loc "SET" id.node
    | SetStmt (SetCondition (id, _)) -> check_name loc "SET" id.node
    | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
        check_optional_names loc "SEARCH VARYING" varying;
        List.iter walk at_end;
        List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
        List.iter walk at_end;
        List.iter walk stmts
    | PerformStmt (PerformVarying { varying; body; _ }) ->
        check_name loc "PERFORM VARYING" varying.node;
        List.iter walk body
    | PerformStmt (PerformUntil { body; _ }) -> List.iter walk body
    | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
        check_name loc "PERFORM VARYING MAP KEY" key_var.node;
        check_name loc "PERFORM VARYING MAP VALUE" value_var.node;
        List.iter walk body
    | PerformStmt (PerformParagraph _ | PerformThru _) -> ()
    | CallStmt { returning; _ } ->
        check_optional_names loc "CALL RETURNING" returning
    | IfStmt { then_stmts; else_stmts; _ } ->
        List.iter walk then_stmts;
        walk_optional else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses;
        walk_optional when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter (fun arm -> List.iter walk arm.arm_stmts) arms;
        walk_optional when_other
    | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
    | GobackStmt _ | DisplayStmt _ | AcceptStmt | ExitCircuitStmt
    | ExitPerformStmt | ContinueStmt ->
        ()
  and walk_optional = function
    | None -> ()
    | Some stmts -> List.iter walk stmts
  in
  let proc = proc_div.node in
  List.iter
    (fun para -> List.iter (List.iter walk) para.node.sentences)
    proc.paragraphs;
  List.iter
    (fun entry -> List.iter (List.iter walk) entry.node.entry_sentences)
    proc.entry_points;
  List.rev !hits

(** Main validation function *)
let validate_program program =
  let collector = ErrorCollector.create () in
  
  (* Validate identification *)
  let id_div = program.identification.node in
  check_identifier_naming id_div.contract_id program.identification.loc collector;
  
  (* Check END CONTRACT name matches *)
  if id_div.contract_id <> program.end_contract_name then
    ErrorCollector.add_error collector program.identification.loc "ID001"
      (Printf.sprintf "Contract ID '%s' does not match END CONTRACT '%s'"
         id_div.contract_id program.end_contract_name);
  
  (* Validate data division. M2: DATA001-008 must recurse into nested
     05/10 subordinates, not just the level-01 entries. *)
  let data_div = program.data.node in
  iter_data_division_entries data_div (validate_data_entry collector);
  validate_linkage collector program;
  validate_purpose collector program;
  
  (* Validate procedure division *)
  validate_procedure collector program.procedure;

  (* CBL-57 (user decision 2026-10-24; controller note 2026-10-24):
     a write to a LINKAGE item is a located compile error — on the
     Cardano target only, where LINKAGE items are read-only
     transaction inputs. Under MIDNIGHT-ZKIR-V1 LINKAGE holds
     ENTRY-POINT USING arguments and GOBACK RETURNING outputs, and
     writing them is legitimate (Midnight-team surface): the check is
     skipped there, exactly as if [collect_linkage_writes] found
     nothing. *)
  (match program.environment.node.compiler_target with
  | CardanoUplcV3 ->
      List.iter
        (fun w ->
          ErrorCollector.add_error collector w.lw_loc "CBL-57"
            (Printf.sprintf
               "%s is a LINKAGE item (read-only transaction input); MOVE it \
                into a WORKING-STORAGE item and write that."
               w.lw_name))
        (collect_linkage_writes data_div program.procedure)
  | MidnightZkirV1 -> ());

  validate_target_compatibility collector program;
  
  (* Return result *)
  (* Only consider actual errors, not warnings or info *)
  let all_issues = ErrorCollector.get_errors collector in
  let actual_errors = List.filter (fun e -> e.severity = Error) all_issues in
  match actual_errors with
  | [] when all_issues = [] -> Valid
  | [] -> Valid  (* Only warnings/info - still valid *)
  | _ -> Invalid all_issues  (* Has errors - return all issues *)

(** Format validation error for display *)
let format_validation_error err =
  let severity_str = match err.severity with
    | Error -> "ERROR"
    | Warning -> "WARN"
    | Info -> "INFO"
  in
  let loc = err.location in
  Printf.sprintf "%s:%d:%d: %s[%s]: %s"
    loc.filename loc.line_start loc.col_start
    severity_str err.code err.message

(** Print validation results *)
let print_validation_result = function
  | Valid -> 
      Printf.printf "Validation passed.\n"
  | Invalid errors ->
      Printf.printf "Validation found %d issue(s):\n" (List.length errors);
      List.iter (fun err -> Printf.printf "%s\n" (format_validation_error err)) errors;
      
      let error_count = List.filter (fun e -> e.severity = Error) errors |> List.length in
      let warning_count = List.filter (fun e -> e.severity = Warning) errors |> List.length in
      let info_count = List.filter (fun e -> e.severity = Info) errors |> List.length in
      
      Printf.printf "\nSummary: %d error(s), %d warning(s), %d info message(s)\n"
        error_count warning_count info_count
