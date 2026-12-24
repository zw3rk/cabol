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

(** Lane 86 r29 (ADDENDUM 17(1)): true iff [pic] carries a decimal
    scale — an explicit V, or an editing point over a numeric
    picture. The Midnight route drops scales (Uint<64> storage), so a
    scaled picture would silently miscompile aligned Cardano
    arithmetic; the Midnight target refuses it located instead (see
    TARGET020). Alphanumeric pictures with dots (no digit positions)
    are unaffected. *)
let midnight_has_decimal_scale pic =
  let upper = String.uppercase_ascii pic in
  String.contains upper 'V'
  || (String.contains upper '.'
      && String.exists
           (function '9' | 'Z' | '*' | 'S' | 'P' -> true | _ -> false)
           upper)

(** Lane 86 r29: decimal literals in operands/expressions/conditions
    (the ADDENDUM 17(1) syntax the Midnight route cannot align —
    same TARGET020 refusal as scaled pictures). *)
let rec operand_has_decimal = function
  | OpDecimal _ -> true
  | OpArrayAccess (_, idx) | OpQualifiedArray (_, _, idx) ->
      List.exists operand_has_decimal idx
  | OpFunctionCall (_, args) -> List.exists operand_has_decimal args
  | _ -> false

let rec arith_has_decimal expr =
  match expr.node with
  | AEOperand op -> operand_has_decimal op
  | AEBinary (l, _, r) -> arith_has_decimal l || arith_has_decimal r
  | AELengthOf _ -> false

let rec cond_has_decimal cond =
  match cond.node with
  | CondCompare (l, _, r) -> arith_has_decimal l || arith_has_decimal r
  | CondNot c -> cond_has_decimal c
  | CondAnd (a, b) | CondOr (a, b) ->
      cond_has_decimal a || cond_has_decimal b
  | CondContainsOp (_, op) | CondIn (op, _) -> operand_has_decimal op
  | _ -> false

let value_or_cond_has_decimal = function
  | ValueCond op -> operand_has_decimal op
  | Condition c -> cond_has_decimal c
  | RangeCond (lo, hi) -> operand_has_decimal lo || operand_has_decimal hi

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
      (match dest with
       | OpLiteral _ ->
           ErrorCollector.add_error collector stmt.loc "STMT001"
             "Cannot MOVE to a literal value"
       | _ -> ())

  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      (* Check for division by zero literals *)
      Option.iter (List.iter (validate_statement collector)) on_size_error;
      Option.iter (List.iter (validate_statement collector)) not_on_size_error;
      (* Lane 86: with ON SIZE ERROR and/or NOT ON SIZE ERROR present, a
         literal zero divisor is a runtime size error (the handler runs;
         the destination is unchanged), not a compile error — the
         STMT002 refusal below is skipped. Bare COMPUTE keeps it. *)
      let rec check_div_zero = function
        | AEBinary (left, Divide, right) ->
            (match right.node with
             | AEOperand (OpInteger 0) ->
                 ErrorCollector.add_error collector stmt.loc "STMT002"
                   "Division by zero"
             (* Lane 86 r29: a decimal zero divisor ([0.0]) is the
                same literal zero. *)
             | AEOperand (OpDecimal (0, _)) ->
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
      (match on_size_error, not_on_size_error with
      | None, None -> check_div_zero expr.node
      | _ -> ())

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
  | PerformStmt (PerformTimes { body; _ }) ->
      (* Lane 44 r7 (G1): validate the body like any other loop. *)
      List.iter (validate_statement collector) body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          List.iter (validate_statement collector) body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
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
  | PerformStmt (PerformVaryingMap { body; _ })
  | PerformStmt (PerformTimes { body; _ }) ->
      List.iter (iter_statement f) body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          List.iter (iter_statement f) body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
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
  | PerformStmt (PerformVaryingMap { body; _ })
  | PerformStmt (PerformTimes { body; _ }) ->
      List.exists statement_has_midnight_only body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          List.exists statement_has_midnight_only body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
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
        | DataDescription { picture = Some pic; _ }
          when midnight_has_decimal_scale pic ->
            (* Lane 86 r29 (ADDENDUM 17(1)): the Midnight route drops
               fraction scales (Uint<64> storage), so a V/.-edited
               picture would silently miscompile decimal-aligned
               arithmetic. Refused located; target CARDANO-UPLC-V3. *)
            ErrorCollector.add_error collector entry.loc "TARGET020"
              (Printf.sprintf
                 "PIC %s carries a decimal scale (V or editing point), which MIDNIGHT-ZKIR-V1 does not align: the Midnight route stores integers without a decimal point. Use an integer picture or target CARDANO-UPLC-V3."
                 pic)
        | _ -> ());
      iter_procedure_statements proc (fun stmt ->
        (match stmt.node with
        | AddStmt { rounded = true; _ }
        | SubtractStmt { rounded = true; _ } ->
            ErrorCollector.add_error collector stmt.loc "TARGET019"
              "ROUNDED is not supported under MIDNIGHT-ZKIR-V1; the Midnight route truncates at the receiver scale. Remove ROUNDED or target CARDANO-UPLC-V3."
        | ComputeStmt { dest_rounded = true; _ } ->
            ErrorCollector.add_error collector stmt.loc "TARGET019"
              "ROUNDED is not supported under MIDNIGHT-ZKIR-V1; the Midnight route truncates at the receiver scale. Remove ROUNDED or target CARDANO-UPLC-V3."
        | ComputeStmt { extra_rounded; _ }
          when List.exists Fun.id extra_rounded ->
            ErrorCollector.add_error collector stmt.loc "TARGET019"
              "ROUNDED is not supported under MIDNIGHT-ZKIR-V1; the Midnight route truncates at the receiver scale. Remove ROUNDED or target CARDANO-UPLC-V3."
        | _ -> ());
        (* Lane 86 r29 (ADDENDUM 17(1)): decimal literals need
           decimal-point alignment, which the Midnight route does not
           implement. Refused located (same code as scaled pictures);
           the arithmetic itself stays a Midnight lowering concern. *)
        (match stmt.node with
        | AddStmt { source; dest; _ }
          when operand_has_decimal source.node
               || operand_has_decimal dest ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | SubtractStmt { source; dest; _ }
          when operand_has_decimal source.node
               || operand_has_decimal dest ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | ComputeStmt { expr; _ } when arith_has_decimal expr ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | MoveStmt (source, dest)
        | MoveDisclosureStmt (source, dest)
          when operand_has_decimal source.node
               || operand_has_decimal dest ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | IfStmt { condition; _ } when cond_has_decimal condition ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | EvaluateStmt { when_clauses; _ }
          when List.exists
                 (fun (wc, _) -> value_or_cond_has_decimal wc.node)
                 when_clauses ->
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | SetStmt (SetIndex (_, value)) when operand_has_decimal value ->
            (* Wave-5A 3b: SET index TO <decimal> escaped the TARGET020
               whitelist (no arm matched SetStmt, wildcard silenced it)
               and reached Midnight lowering unchecked. *)
            ErrorCollector.add_error collector stmt.loc "TARGET020"
              "Decimal literals (ADDENDUM 17(1)) need decimal-point alignment, which MIDNIGHT-ZKIR-V1 does not implement. Use integer operands or target CARDANO-UPLC-V3."
        | _ -> ());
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
      (* PURP004: USING must name the LINKAGE 01 record. The name
         compares exactly (lane 69 r3, user decision 2026-11-11: user
         names are case-sensitive); a case-only mismatch is a located
         CBL-84 naming the LINKAGE declaration. Cardano target only
         (this whole check is Cardano-gated; Midnight's ENTRY-POINT
         USING has its own check and is unchanged). *)
      (match proc.procedure_using with
       | None -> ()
       | Some name ->
           let exact =
             List.find_opt
               (fun (n, _, _) -> String.equal n name)
               data.linkage_records
           in
           (match exact with
            | Some _ -> ()
            | None -> (
                match
                  List.find_opt
                    (fun (n, _, _) ->
                      String.uppercase_ascii n
                      = String.uppercase_ascii name)
                    data.linkage_records
                with
                | Some (decl, dloc, _) ->
                    let at =
                      match
                        List.find_opt
                          (fun (op, _) ->
                            match op with
                            | Cabol_common.Ast.OpIdentifier s -> s == name
                            | _ -> false)
                          program.read_operand_spans
                      with
                      | Some (_, loc) -> loc
                      | None -> program.procedure.loc
                    in
                    let declared_at =
                      if String.equal dloc.filename at.filename then
                        Printf.sprintf "%d:%d" dloc.line_start
                          (dloc.col_start + 1)
                      else
                        Printf.sprintf "%s:%d:%d" dloc.filename
                          dloc.line_start (dloc.col_start + 1)
                    in
                    ErrorCollector.add_error collector at "CBL-84"
                      (Printf.sprintf
                         "%s is not declared; did you mean %s (declared \
                          at %s)? Names are case-sensitive."
                         name decl declared_at)
                | None ->
                    ErrorCollector.add_error collector
                      program.procedure.loc "PURP004"
                      (Printf.sprintf
                         "PROCEDURE DIVISION USING %s names no LINKAGE \
                          SECTION 01 record%s."
                         name
                         (match data.linkage_records with
                          | [] -> " (there is no LINKAGE SECTION)"
                          | records ->
                              Printf.sprintf " (LINKAGE declares: %s)"
                                (String.concat ", "
                                   (List.map
                                      (fun (n, _, _) -> n)
                                      records)))))));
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
  (* D4 (user decision 2026-10-27): printed column is 1-based. *)
  Printf.sprintf "%s:%d:%d: %s[%s]: %s"
    loc.filename loc.line_start
    (loc.col_start + 1)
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
