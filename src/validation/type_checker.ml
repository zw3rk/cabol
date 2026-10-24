(** Basic type checker for CABOL programs.

    Classifies data items by their PIC string into Numeric or Alphanumeric
    categories, builds a symbol table, and checks that arithmetic operations
    have numeric operands and MOVEs are type-compatible.

    Type violations are collected as warnings. They are advisory ONLY
    when type-safety is not required: on the type-safe routes
    ([require_type_safe] — the compile/run/blueprint/CPS paths that
    demand it) any warning fails the compile with exit 1. *)

open Cabol_common.Ast

(** Classification of a data item's type based on its PIC clause. *)
type field_type =
  | Numeric        (** PIC 9(...), S9(...), V9(...) — integer/decimal *)
  | Alphanumeric   (** PIC X(...) — string/bytestring *)
  | RawData        (** Plutus Data value *)
  | Group          (** No PIC clause — composite record with subordinates *)
  | Condition      (** Level 88 — condition name *)

(** Symbol table entry for a declared data item. *)
type sym_entry = {
  ftype : field_type;
  loc : loc;   (** Declaration location for error messages *)
}

(** The symbol table maps uppercase identifiers to their type info. *)
type sym_table = (string, sym_entry) Hashtbl.t

(* ── PIC classification ─────────────────────────────────────────────── *)

(** Classify a PIC string into Numeric or Alphanumeric.

    A PIC string is alphanumeric iff it contains any [X] or [A]
    (case-insensitive) character — those two are the canonical
    alphanumeric class markers in COBOL.

    Everything else is numeric. This admits the editing characters
    that the lexer's [pic_string] regex already accepts:
    Z (zero suppression), * (asterisk fill), $ (currency floats),
    + / - (sign edits), . (decimal point), comma (thousands group),
    / (insertion), B (blank insertion), 0 (literal zero insertion),
    P (assumed-decimal scaling), and parenthesised repeat counts.
    Edit characters are display-only in COBOL; on-chain the
    underlying value is a plain integer and the edit pattern is
    documentation / type-checking. *)
let classify_pic (pic : string) : field_type =
  if String.length pic = 0 then Alphanumeric
  else
    let has_alpha =
      String.contains pic 'X' || String.contains pic 'x'
      || String.contains pic 'A' || String.contains pic 'a'
    in
    if has_alpha then Alphanumeric else Numeric

(** Classify a data description into a field_type by examining its PIC
    clause, usage, and subordinate structure. Blockchain usages are
    resolved via type_expansion before classification. *)
let classify_data_desc (desc : data_description) : field_type =
  (* Level 88 is always a condition name *)
  if desc.level = Level88 then Condition
  else
    match desc.usage with
    | Some (Blockchain bt) ->
        (* Resolve blockchain type → PIC string, then classify *)
        let (pic, _usage) = Cabol_common.Type_expansion.blockchain_to_picture_and_usage bt in
        classify_pic pic
    | Some Data -> RawData
    | Some Comp5 | Some Binary ->
        (* COMP-5 / BINARY without PIC — assume numeric *)
        (match desc.picture with
         | Some pic -> classify_pic pic
         | None -> Numeric)
    | _ -> (
        (* FIX1 (GAPS 2026-10-03 pincer): MAP-OF destinations classify by
           declared VALUE type, not the PIC-less fallthrough. Explicit
           usage arms above still win (preserves the corpus
           `USAGE DATA MAP-OF ...` combos' current behavior). *)
        match desc.map_of with
        | Some map_decl -> (
            match map_decl.value_type with
            | MapInteger -> Numeric
            | MapData -> RawData
            | MapBytestring -> Alphanumeric)
        | None -> (
            match desc.picture with
            | Some pic -> classify_pic pic
            | None ->
                (* No PIC and no special usage → group item if it has
                   subordinates, otherwise an elementary item defaults to
                   alphanumeric (M1: both arms used to be [Group], so a
                   PIC-less elementary item was misclassified as a record). *)
                if desc.subordinates <> [] then Group
                else Alphanumeric))

(* ── Symbol table construction ──────────────────────────────────────── *)

(** Recursively collect all data entries into the symbol table.
    Names are stored in uppercase for case-insensitive lookup. *)
let rec collect_entries (tbl : sym_table) (entries : data_entry node list) : unit =
  List.iter (fun entry ->
    match entry.node with
    | DataDescription desc ->
        let key = String.uppercase_ascii desc.name in
        let ftype = classify_data_desc desc in
        Hashtbl.replace tbl key { ftype; loc = entry.loc };
        (* Recurse into subordinates *)
        collect_entries tbl desc.subordinates
    | ConditionName cn ->
        let key = String.uppercase_ascii cn.cn_name in
        Hashtbl.replace tbl key { ftype = Condition; loc = entry.loc }
  ) entries

(** Build a symbol table from the program's DATA DIVISION. *)
let build_sym_table (program : program) : sym_table =
  let tbl : sym_table = Hashtbl.create 64 in
  (* Working storage *)
  collect_entries tbl program.data.node.working_storage;
  collect_entries tbl program.data.node.ledger_storage;
  collect_entries tbl program.data.node.witness_storage;
  (* Linkage records *)
  List.iter (fun (_name, _loc, entries) ->
    collect_entries tbl entries
  ) program.data.node.linkage_records;
  tbl

(** Look up the type of an identifier in the symbol table. *)
let lookup (tbl : sym_table) (name : string) : field_type option =
  match Hashtbl.find_opt tbl (String.uppercase_ascii name) with
  | Some e -> Some e.ftype
  | None -> None

(* ── Operand type inference ─────────────────────────────────────────── *)

(** Infer the type of an operand from the symbol table. Returns None
    for operands whose type cannot be determined (unknown identifiers). *)
let operand_type (tbl : sym_table) (op : operand) : field_type option =
  match op with
  | OpInteger _ -> Some Numeric
  | OpLiteral _ -> Some Alphanumeric
  | OpBool _ -> Some Numeric  (* Bool flows through the numeric type slot;
                                 only CALL Bool-arg slots actually consume it. *)
  | OpIdentifier id -> lookup tbl id
  | OpQualified (field, _record) -> lookup tbl field
  | OpQualifiedMulti (field, _path) -> lookup tbl field
  | OpArrayAccess (id, _) -> lookup tbl id
  | OpQualifiedArray (field, _record, _) -> lookup tbl field
  | OpFunctionCall _ -> None  (* Cannot infer function return types *)

(** Infer the type of an arithmetic expression. All sub-expressions
    are expected to be numeric; returns Numeric if any operand is. *)
let rec expr_type (tbl : sym_table) (expr : arithmetic_expr) : field_type option =
  match expr with
  | AEOperand op -> operand_type tbl op
  | AEBinary (left, _op, _right) -> expr_type tbl left.node
  | AELengthOf _ -> Some Numeric

(* ── Type checking ──────────────────────────────────────────────────── *)

(** One advisory diagnostic produced during type checking. *)
type warning = {
  w_loc : loc;
  w_code : string;
  w_message : string;
}

(** M7: per-check context. Warnings used to accumulate in a
    module-global ref that lived outside the parse lock, so two
    concurrent [check_program] calls could interleave their diagnostics.
    The accumulator is now owned by a single [check_program] call and
    threaded explicitly through the walk. *)
type check_context = {
  warnings : warning list ref;
}

let add_warning (ctx : check_context) loc code message =
  ctx.warnings :=
    { w_loc = loc; w_code = code; w_message = message } :: !(ctx.warnings)

(** Check that an operand is numeric. Emits a warning if not. *)
let expect_numeric ctx tbl loc (context : string) (op : operand) =
  match operand_type tbl op with
  | Some Alphanumeric ->
      add_warning ctx loc "TYPE001"
        (Printf.sprintf "%s: operand is alphanumeric, expected numeric" context)
  | Some RawData ->
      add_warning ctx loc "TYPE003"
        (Printf.sprintf "%s: operand is raw Plutus Data, expected numeric" context)
  | Some Group ->
      add_warning ctx loc "TYPE002"
        (Printf.sprintf "%s: operand is a group item, expected numeric" context)
  | _ -> ()

(** Check that all operands in an arithmetic expression are numeric. *)
let rec check_expr_numeric ctx tbl loc (context : string) (expr : arithmetic_expr) =
  match expr with
  | AEOperand op -> expect_numeric ctx tbl loc context op
  | AEBinary (left, _op, right) ->
      check_expr_numeric ctx tbl loc context left.node;
      check_expr_numeric ctx tbl loc context right.node
  | AELengthOf _ ->
      (* LENGTH OF always yields a non-negative integer at runtime,
         so it's trivially numeric for type-check purposes. *)
      ()

(** Type-check a single statement. *)
let rec check_statement (ctx : check_context) (tbl : sym_table)
    (stmt : statement node) : unit =
  match stmt.node with
  | MoveStmt (src, dest)
  | MoveDisclosureStmt (src, dest) ->
      let src_ty = operand_type tbl src.node in
      let dest_ty = operand_type tbl dest.node in
      (match (src_ty, dest_ty) with
       | (Some Alphanumeric, Some Numeric) ->
           add_warning ctx stmt.loc "TYPE003"
             "MOVE: alphanumeric source to numeric destination"
       | (Some Numeric, Some Alphanumeric) ->
           add_warning ctx stmt.loc "TYPE004"
             "MOVE: numeric source to alphanumeric destination"
       | _ -> ())

  | AddStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      expect_numeric ctx tbl stmt.loc "ADD" source.node;
      expect_numeric ctx tbl stmt.loc "ADD" dest.node;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      expect_numeric ctx tbl stmt.loc "SUBTRACT" source.node;
      expect_numeric ctx tbl stmt.loc "SUBTRACT" dest.node;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error } ->
      (* Type-check every COMPUTE target (multi-target #152). *)
      List.iter (fun id ->
        match lookup tbl id.node with
        | Some Alphanumeric ->
            add_warning ctx stmt.loc "TYPE005"
              (Printf.sprintf
                 "COMPUTE: destination %s is alphanumeric, expected numeric"
                 id.node)
        | _ -> ()
      ) (dest :: extra_dests);
      check_expr_numeric ctx tbl stmt.loc "COMPUTE" expr.node;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | SetStmt (SetIndex (id, _value)) ->
      (match lookup tbl id.node with
       | Some Alphanumeric ->
           add_warning ctx stmt.loc "TYPE006"
             (Printf.sprintf "SET: index target '%s' is alphanumeric, expected numeric" id.node)
       | _ -> ())

  | IfStmt { then_stmts; else_stmts; _ } ->
      List.iter (check_statement ctx tbl) then_stmts;
      Option.iter (List.iter (check_statement ctx tbl)) else_stmts

  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter (fun (_, stmts) -> List.iter (check_statement ctx tbl) stmts) when_clauses;
      Option.iter (List.iter (check_statement ctx tbl)) when_other

  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ }) ->
      (* DEF-C-05: the PERFORM VARYING (map) body was skipped, so type
         mismatches inside FOR EACH loops never surfaced on the
         require_type_safe routes. *)
      List.iter (check_statement ctx tbl) body

  | EvaluateMatchingStmt { arms; when_other; _ } ->
      (* DEF-C-05: EVALUATE MATCHING arms were skipped. *)
      List.iter
        (fun arm -> List.iter (check_statement ctx tbl) arm.arm_stmts)
        arms;
      Option.iter (List.iter (check_statement ctx tbl)) when_other

  | SearchStmt search -> (
      (* DEF-C-05: SEARCH WHEN/AT END bodies were skipped. *)
      match search with
      | SearchBasic { when_clauses = wcs; at_end; _ } ->
          List.iter
            (fun (_cond, stmts) -> List.iter (check_statement ctx tbl) stmts)
            wcs;
          List.iter (check_statement ctx tbl) at_end
      | SearchAll { at_end; when_clause = _cond, stmts; _ } ->
          List.iter (check_statement ctx tbl) stmts;
          List.iter (check_statement ctx tbl) at_end)

  | _ -> ()

(** Check statements inside an optional list. *)
and check_optional_stmts ctx tbl = function
  | Some stmts -> List.iter (check_statement ctx tbl) stmts
  | None -> ()

(** Type-check an entire program. Returns a list of warnings. *)
let check_program (program : program) : warning list =
  let ctx = { warnings = ref [] } in
  let tbl = build_sym_table program in
  (* Walk all paragraphs and their sentences *)
  List.iter (fun para ->
    List.iter (fun sentence ->
      List.iter (check_statement ctx tbl) sentence
    ) para.node.sentences
  ) program.procedure.node.paragraphs;
  List.iter (fun entry ->
    List.iter (fun sentence ->
      List.iter (check_statement ctx tbl) sentence
    ) entry.node.entry_sentences
  ) program.procedure.node.entry_points;
  List.rev !(ctx.warnings)
