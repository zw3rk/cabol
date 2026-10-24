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

    ONE RESOLUTION: the check decides "this write targets a LINKAGE
    item" with exactly the resolution the CPS transform uses when it
    lowers the write — never with a parallel bare-name table. The
    resolver is shared, not copied: the REDEFINES map is built by
    [Cabol_common.Redefines_utils.build_full_redefines_map] over the
    same entries in the same order the transform uses (WS entries,
    then each LINKAGE record's entries), and LINKAGE denotation is
    decided by [Cabol_common.Field_resolver.find_field_hierarchical]
    / [resolve_qualified_field], the same functions the lowering
    calls.

    Reference order per written/bound occurrence (each justified by
    the transform site):
    - value destinations and CONSTR/pattern binds
      ([transform_identifier]: local flow overrides are NOT consulted
      by this check — per the loop_test standing they never excuse —
      then the redefines chain, then the hierarchical LINKAGE search;
      a TL-et/shadowed write whose reads resolve to LINKAGE is
      refused) refuse iff the name denotes LINKAGE storage;
    - PERFORM VARYING control, SEARCH index and PERFORM VARYING MAP
      key/value (binder occurrences the transform shadows: the
      VARYING counter via [lookup_var] over the WS table,
      transform_perform.ml; the SEARCH index and MAP accumulators via
      identity [local_overrides]) are allowed iff a WORKING-STORAGE
      item of that name exists, else fall back to LINKAGE denotation;
    - MOVE CORRESPONDING resolves the destination group WS-first,
      exactly like [transform_move_corresponding] (working-storage
      entries, then LINKAGE records): a WS destination group is never
      refused, a LINKAGE one is refused at the dest-record operand
      (plus each written leaf, at the same operand);
    - SET of an 88 condition resolves the parent through the
      WS-first [condition_values] merge (mirroring
      [parent_of_condition], transform_perform.ml) and refuses iff
      the parent denotes LINKAGE.

    Covered write forms (every statement the grammar gives a write
    target to; the language has no MULTIPLY/DIVIDE statements, no
    INITIALIZE, no INSPECT CONVERTING, and no RENAMES): MOVE (TO),
    MOVE CORRESPONDING (TO record), ADD (TO), SUBTRACT (FROM),
    COMPUTE (every target), SET (index and condition), STRING (INTO
    target and POINTER), UNSTRING (every INTO target, POINTER and
    TALLYING), INSPECT REPLACING (target) and INSPECT TALLYING
    (counter), PERFORM VARYING (control variable) and PERFORM
    VARYING MAP (key/value accumulators), SEARCH VARYING, CALL
    RETURNING, and EVALUATE MATCHING CONSTR/pattern binds
    ([arm_binds]). CALL USING arguments are reads on every builtin
    (pure primops and probes take inputs, RETURNING carries the
    output). PERFORM THRU/PARAGRAPH writes are caught at their own
    location: every paragraph and entry point is walked, not just
    reachable ones. Each hit is located at its written operand (the
    parser carries a location on every write destination), never at
    the statement start. *)

(** One static write to a LINKAGE-denoting name. [lw_linkage] carries
    the LINKAGE spelling the write reaches through another spelling:
    a REDEFINES alias of LINKAGE item [l], or an 88 condition name
    whose parent is [l]. [None] is a direct write. *)
type linkage_write = {
  lw_loc : loc;
  lw_kind : string;
  lw_name : string;
  lw_linkage : string option;
}

module StringMap = Map.Make (String)

(** Resolution context shared with the CPS transform. Built from the
    same entries in the same order; see the module doc above. *)
type linkage_resolution = {
  linkage_records : (string * loc * data_entry node list) list;
  linkage_param_names : string list;
  ws_entries : data_entry node list;
  redefines_map :
    (string * (string * Cabol_common.Redefines_types.redefines_info)) list;
  ws_names : string list;
  condition_values : (string * (string * literal) list) list;
}

(** Mirror of [Transform_perf.build_var_init_list]'s name collection:
    every WS entry name at any depth plus the qualified [<outer>_q_<f>]
    spellings, upper-cased. This is exactly the table [lookup_var]
    consults (case-insensitively) for VARYING/SEARCH/MAP binders. *)
let ws_var_names entries =
  let rec collect ?qualifier acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc = String.uppercase_ascii desc.name :: acc in
            let acc =
              match qualifier with
              | Some q ->
                  (String.uppercase_ascii q ^ "_Q_"
                  ^ String.uppercase_ascii desc.name)
                  :: acc
              | None -> acc
            in
            let sub_qualifier =
              match qualifier with Some q -> q | None -> desc.name
            in
            collect ~qualifier:sub_qualifier acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  collect [] entries

(** Mirror of [Utils.ConditionNames.collect_from_entries]: 88
    condition names attributed to their enclosing variable. Note the
    fallthrough — a ConditionName following a group at the same level
    is attributed to that preceding group, exactly as there. *)
let rec collect_condition_names current_var acc entries =
  match entries with
  | [] -> acc
  | entry :: rest -> (
      match entry.node with
      | ConditionName cn ->
          let updated =
            match List.assoc_opt current_var acc with
            | Some conditions ->
                (current_var, (cn.cn_name, cn.cn_value) :: conditions)
                :: List.remove_assoc current_var acc
            | None -> (current_var, [ (cn.cn_name, cn.cn_value) ]) :: acc
          in
          collect_condition_names current_var updated rest
      | DataDescription desc ->
          let acc_sub =
            collect_condition_names desc.name acc desc.subordinates
          in
          collect_condition_names desc.name acc_sub rest)

(** Mirror of [Transform_perf.merge_condition_lists]: group pairs by
    variable (later pairs first within a variable), sorted by
    variable — the WS-first order comes from the caller passing WS
    pairs before LINKAGE pairs. *)
let merge_condition_lists lists =
  let map =
    List.fold_left
      (fun acc_map (var, conds) ->
        StringMap.update var
          (function
            | None -> Some conds | Some existing -> Some (conds @ existing))
          acc_map)
      StringMap.empty lists
  in
  StringMap.bindings map

(** Mirror of [parent_of_condition] (transform_perform.ml): the
    variable an 88 condition name writes (its parent flag). Unknown
    names return themselves. *)
let parent_of_condition condition_values id =
  let rec find = function
    | [] -> id
    | (var_name, conditions) :: rest ->
        if List.mem_assoc id conditions then var_name else find rest
  in
  find condition_values

(** Mirror of [find_group_entries] in [transform_move_corresponding]:
    a group item's subordinates by name, searched recursively and
    case-insensitively. *)
let rec find_group_entries name entries =
  List.find_map
    (fun entry ->
      match entry.node with
      | DataDescription desc
        when String.uppercase_ascii desc.name = String.uppercase_ascii name ->
          Some desc.subordinates
      | DataDescription desc -> find_group_entries name desc.subordinates
      | ConditionName _ -> None)
    entries

(** Mirror of [collect_leaf_names] there: leaf names of a group's
    subordinates (nested groups flattened). *)
let rec corresponding_leaf_names entries =
  List.concat_map
    (fun entry ->
      match entry.node with
      | DataDescription desc ->
          if desc.subordinates = [] then [ desc.name ]
          else corresponding_leaf_names desc.subordinates
      | ConditionName _ -> [])
    entries

let build_linkage_resolution (data : data_division) =
  let linkage_records = data.linkage_records in
  let linkage_param_names =
    List.map (fun (name, _, _) -> name) linkage_records
  in
  (* Same construction as [transform_data_division]: WS entries, then
     each LINKAGE record's entries, concatenated in that order. *)
  let ws_redefines =
    Cabol_common.Redefines_utils.build_full_redefines_map
      data.working_storage
  in
  let linkage_redefines =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        Cabol_common.Redefines_utils.build_full_redefines_map entries
        @ acc)
      []
      linkage_records
  in
  (* Same pair order as [transform_data_division]: WS conditions,
     then LINKAGE conditions in reverse record order (the fold
     prepends each record's list). *)
  let ws_conditions = collect_condition_names "" [] data.working_storage in
  let linkage_conditions =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        collect_condition_names "" [] entries @ acc)
      []
      linkage_records
  in
  {
    linkage_records;
    linkage_param_names;
    ws_entries = data.working_storage;
    redefines_map = ws_redefines @ linkage_redefines;
    ws_names = ws_var_names data.working_storage;
    condition_values =
      merge_condition_lists (ws_conditions @ linkage_conditions);
  }

(** True when [id] is bound by the WS preamble: mirrors [lookup_var]'s
    case-insensitive search over the WS table (which also holds the
    qualified spellings collected above). *)
let ws_item_exists res id =
  List.mem (String.uppercase_ascii id) res.ws_names

(** Follow the REDEFINES chain exactly as [transform_identifier] does
    (case-sensitive [assoc] over the WS-then-LINKAGE map,
    cycle-guarded), then the hierarchical LINKAGE search. Returns the
    LINKAGE spelling reached, for diagnostics. *)
let denotes_linkage res id =
  let rec follow seen name =
    let upper = String.uppercase_ascii name in
    if List.mem upper seen then None
    else
      match List.assoc_opt name res.redefines_map with
      | Some (_, info) ->
          follow (upper :: seen)
            info.Cabol_common.Redefines_types.base_field
      | None -> (
          match
            Cabol_common.Field_resolver.find_field_hierarchical
              res.linkage_records res.linkage_param_names name
          with
          | Some _ -> Some name
          | None -> None)
  in
  follow [] id

(** [None] when the written and LINKAGE spellings agree
    case-insensitively (a direct write); otherwise the LINKAGE
    spelling the write reaches. *)
let alias_of name base =
  if String.uppercase_ascii base = String.uppercase_ascii name then None
  else Some base

(** Resolve a write-destination operand the way the transform lowers
    the write: [Some (spelling, linkage)] when it denotes LINKAGE
    storage, [None] for WS-side bindings or for writes the transform
    itself rejects (qualified destinations in MOVE/ADD, unknown
    qualifiers). *)
let resolve_dest_operand res op =
  let bare name =
    match denotes_linkage res name with
    | Some base -> Some (name, alias_of name base)
    | None -> None
  in
  match op with
  | OpIdentifier id -> bare id
  | OpArrayAccess (arr, _) -> bare arr
  | OpQualifiedArray (arr, _, _) -> bare arr
  | OpQualified (field, record) -> (
      match
        Cabol_common.Field_resolver.resolve_qualified_field
          res.linkage_records res.linkage_param_names field [ record ]
      with
      | Some _ -> Some (field ^ " OF " ^ record, None)
      | None ->
          let ws_group_has_field =
            List.exists
              (fun entry ->
                match entry.node with
                | DataDescription desc
                  when String.uppercase_ascii desc.name
                       = String.uppercase_ascii record ->
                    List.exists
                      (fun sub ->
                        match sub.node with
                        | DataDescription s ->
                            String.uppercase_ascii s.name
                            = String.uppercase_ascii field
                        | ConditionName _ -> false)
                      desc.subordinates
                | _ -> false)
              res.ws_entries
          in
          if ws_group_has_field then None
          else if
            Cabol_common.Field_resolver.base_record_exists
              res.linkage_records res.linkage_param_names record
            || Cabol_common.Field_resolver.linkage_name_exists
                 res.linkage_records res.linkage_param_names record
          then
            (* DEF-B-12 / C-1: the transform raises its own located
               error for the write; CBL-57 adds nothing. *)
            None
          else bare field)
  | OpQualifiedMulti (field, records) -> (
      match
        Cabol_common.Field_resolver.resolve_qualified_field
          res.linkage_records res.linkage_param_names field records
      with
      | Some _ -> Some (field ^ " OF " ^ String.concat " OF " records, None)
      | None ->
          if
            List.exists
              (Cabol_common.Field_resolver.linkage_name_exists
                 res.linkage_records res.linkage_param_names)
              records
            && Cabol_common.Field_resolver.linkage_name_exists
                 res.linkage_records res.linkage_param_names field
          then
            (* C-1 multi-record shape: the transform rejects it. *)
            None
          else bare field)
  | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ -> None

(** Collect every static write to a LINKAGE-denoting name in the
    procedure division, in source order. Pure survey: no diagnostics. *)
let collect_linkage_writes (data : data_division) proc_div =
  let res = build_linkage_resolution data in
  let hits = ref [] in
  let hit loc kind name alias =
    hits := { lw_loc = loc; lw_kind = kind; lw_name = name; lw_linkage = alias }
    :: !hits
  in
  (* Strict rule: value destinations refuse iff they denote LINKAGE. *)
  let check_name loc kind name =
    match denotes_linkage res name with
    | Some base -> hit loc kind name (alias_of name base)
    | None -> ()
  in
  let check_dest loc kind op =
    match resolve_dest_operand res op with
    | Some (name, alias) -> hit loc kind name alias
    | None -> ()
  in
  (* Binder rule: PERFORM VARYING / SEARCH / MAP occurrences are
     allowed iff a WS item of that name exists, else fall back to
     LINKAGE denotation. *)
  let check_binder kind name =
    if ws_item_exists res name.node then ()
    else
      match denotes_linkage res name.node with
      | Some base -> hit name.loc kind name.node (alias_of name.node base)
      | None -> ()
  in
  let check_optional_binder kind = function
    | None -> ()
    | Some name -> check_binder kind name
  in
  let check_optional_name kind = function
    | None -> ()
    | Some name -> check_name name.loc kind name.node
  in
  (* MOVE CORRESPONDING resolves the destination group WS-first,
     exactly like [transform_move_corresponding]: a WS group writes
     qualified WS bindings (never refused); an unknown group is the
     transform's own UnsupportedPattern; a LINKAGE group is refused
     at the dest-record operand, plus each written leaf there. *)
  let check_corresponding src_record dest_record =
    let find_group name =
      match find_group_entries name res.ws_entries with
      | Some subs -> Some (`WS subs)
      | None -> (
          match
            List.find_map
              (fun (_, _, entries) -> find_group_entries name entries)
              res.linkage_records
          with
          | Some subs -> Some (`Linkage subs)
          | None -> None)
    in
    match find_group dest_record.node with
    | Some (`WS _) | None -> ()
    | Some (`Linkage dest_subs) ->
        check_name dest_record.loc "MOVE CORRESPONDING" dest_record.node;
        let src_subs =
          match find_group src_record.node with
          | Some (`WS subs) | Some (`Linkage subs) -> subs
          | None -> []
        in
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
            | Some dest_name ->
                check_name dest_record.loc "MOVE CORRESPONDING" dest_name
            | None -> ())
          (corresponding_leaf_names src_subs)
  in
  let rec walk stmt =
    match stmt.node with
    | MoveStmt (_, dest) | MoveDisclosureStmt (_, dest) ->
        check_dest dest.loc "MOVE" dest.node
    | MoveCorresponding (src_record, dest_record, _) ->
        check_corresponding src_record dest_record
    | AddStmt { dest; on_size_error; not_on_size_error; _ } ->
        check_dest dest.loc "ADD" dest.node;
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
        check_dest dest.loc "SUBTRACT" dest.node;
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ }
      ->
        check_name dest.loc "COMPUTE" dest.node;
        List.iter
          (fun d -> check_name d.loc "COMPUTE" d.node)
          extra_dests;
        walk_optional on_size_error;
        walk_optional not_on_size_error
    | InspectStmt { tallying; _ } ->
        check_name tallying.loc "INSPECT TALLYING" tallying.node
    | InspectReplacingStmt { target; _ } ->
        check_name target.loc "INSPECT REPLACING" target.node
    | StringStmt { target; string_pointer; _ } ->
        check_name target.loc "STRING" target.node;
        check_optional_name "STRING POINTER" string_pointer
    | UnstringStmt { targets; unstring_pointer; tallying; _ } ->
        List.iter (fun t -> check_name t.loc "UNSTRING" t.node) targets;
        check_optional_name "UNSTRING POINTER" unstring_pointer;
        check_optional_name "UNSTRING TALLYING" tallying
    | SetStmt (SetIndex (id, _)) -> check_name id.loc "SET" id.node
    | SetStmt (SetCondition (id, _)) ->
        (* An 88 writes its parent flag: resolve the parent through
           the WS-first condition_values merge. *)
        let parent = parent_of_condition res.condition_values id.node in
        (match denotes_linkage res parent with
        | Some base -> hit id.loc "SET" id.node (Some base)
        | None -> ())
    | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
        check_optional_binder "SEARCH" varying;
        List.iter walk at_end;
        List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
        List.iter walk at_end;
        List.iter walk stmts
    | PerformStmt (PerformVarying { varying; body; _ }) ->
        check_binder "PERFORM VARYING" varying;
        List.iter walk body
    | PerformStmt (PerformUntil { body; _ }) -> List.iter walk body
    | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
        check_binder "PERFORM VARYING MAP" key_var;
        check_binder "PERFORM VARYING MAP" value_var;
        List.iter walk body
    | PerformStmt (PerformParagraph _ | PerformThru _) -> ()
    | CallStmt { returning; _ } -> check_optional_name "CALL RETURNING" returning
    | IfStmt { then_stmts; else_stmts; _ } ->
        List.iter walk then_stmts;
        walk_optional else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses;
        walk_optional when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        (* A CONSTR/pattern bind writes its name: refuse LINKAGE
           denotations at the bound operand. *)
        List.iter
          (fun arm ->
            List.iter
              (fun b -> check_name b.loc "EVALUATE MATCHING" b.node)
              arm.arm_binds;
            List.iter walk arm.arm_stmts)
          arms;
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
          let message =
            match w.lw_linkage with
            | None ->
                Printf.sprintf
                  "%s is a LINKAGE item (read-only transaction input); MOVE \
                   it into a WORKING-STORAGE item and write that."
                  w.lw_name
            | Some base when w.lw_kind = "SET" ->
                Printf.sprintf
                  "%s sets LINKAGE item %s (read-only transaction input); \
                   MOVE it into a WORKING-STORAGE item and write that."
                  w.lw_name base
            | Some base ->
                Printf.sprintf
                  "%s redefines LINKAGE item %s (read-only transaction \
                   input); MOVE it into a WORKING-STORAGE item and write \
                   that."
                  w.lw_name base
          in
          ErrorCollector.add_error collector w.lw_loc "CBL-57" message)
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
