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
  | OpDecimal _ -> Some Numeric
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
  ws_static_values : (string, string) Hashtbl.t;
      (** Uppercase WORKING-STORAGE item name -> VALUE string literal,
          for names whose every WS declaration agrees on one
          [OpLiteral] value (LD-C4 B2: statically-known dynamic CALL
          targets; LD-C4 B1: linkage/ledger/witness items are bound at
          run time, so only WS items qualify). *)
  ws_written : (string, unit) Hashtbl.t;
      (** Uppercase names ever written anywhere in PROCEDURE DIVISION
          (LD-C4 B2: a statically-known VALUE is only static when the
          item is never written). *)
}

let add_warning (ctx : check_context) loc code message =
  ctx.warnings :=
    { w_loc = loc; w_code = code; w_message = message } :: !(ctx.warnings)

(* ── LD-C4 B2: statically-known dynamic CALL targets ────────────────── *)

(** Collect uppercase item name -> VALUE string literal for
    WORKING-STORAGE items whose every declaration carries the same
    [OpLiteral] VALUE. Names with no VALUE, a non-literal VALUE, or
    conflicting literal VALUEs across declarations are excluded
    (treated as genuinely dynamic). LD-C4 B1: only WORKING-STORAGE is
    walked — LINKAGE items are bound from the script context and
    LEDGER/WITNESS-STORAGE items from the ledger, so their VALUE text
    is never the dispatch value. *)
let collect_static_values (program : program) : (string, string) Hashtbl.t =
  let tbl : (string, string) Hashtbl.t = Hashtbl.create 16 in
  let excluded : (string, unit) Hashtbl.t = Hashtbl.create 4 in
  let consider (desc : data_description) =
    let key = String.uppercase_ascii desc.name in
    if not (Hashtbl.mem excluded key) then
      match desc.value with
      | Some (OpLiteral s) -> (
          match Hashtbl.find_opt tbl key with
          | None -> Hashtbl.add tbl key s
          | Some s' ->
              if s <> s' then begin
                Hashtbl.remove tbl key;
                Hashtbl.replace excluded key ()
              end)
      | _ ->
          Hashtbl.remove tbl key;
          Hashtbl.replace excluded key ()
  in
  let rec entries (es : data_entry node list) =
    List.iter
      (fun e ->
        match e.node with
        | DataDescription desc ->
            consider desc;
            entries desc.subordinates
        | ConditionName _ -> ())
      es
  in
  entries program.data.node.working_storage;
  tbl

(** LD-C4 B1: storage-sharing relations over uppercase data names.
    Returns the 88-level condition-name -> parent item map together
    with the undirected sharing adjacency (REDEFINES partners and
    group parent/child edges). A write to any member of a connected
    component writes every member: [SET condition-name TO TRUE/FALSE]
    writes the parent item, a group MOVE writes every subordinate, and
    a write through a REDEFINES alias writes the base item (and back).
    Relations are gathered over every storage section: a SET of an 88
    writes its parent wherever the parent lives. *)
let collect_name_relations (program : program) :
    (string, string) Hashtbl.t * (string, string list) Hashtbl.t =
  let parents : (string, string) Hashtbl.t = Hashtbl.create 16 in
  let edges : (string, string list) Hashtbl.t = Hashtbl.create 32 in
  let link a b =
    let add x y =
      match Hashtbl.find_opt edges x with
      | None -> Hashtbl.add edges x [ y ]
      | Some ys ->
          if List.mem y ys then () else Hashtbl.replace edges x (y :: ys)
    in
    add a b;
    add b a
  in
  let rec walk owner (es : data_entry node list) =
    List.iter
      (fun e ->
        match e.node with
        | DataDescription desc ->
            let key = String.uppercase_ascii desc.name in
            (match desc.redefines with
            | Some r -> link key (String.uppercase_ascii r)
            | None -> ());
            (match owner with
            | Some o -> link key o
            | None -> ());
            walk (Some key) desc.subordinates
        | ConditionName cn ->
            let ck = String.uppercase_ascii cn.cn_name in
            (match owner with
            | Some o ->
                Hashtbl.replace parents ck o;
                link ck o
            | None -> ()))
      es
  in
  let data = program.data.node in
  walk None data.working_storage;
  walk None data.ledger_storage;
  walk None data.witness_storage;
  List.iter (fun (_name, _loc, es) -> walk None es) data.linkage_records;
  (parents, edges)

(** Base names a write-position operand binds: plain and qualified
    fields and array heads (both ends of a qualification are treated as
    written: over-approximating writes is the sound direction — a name
    written anywhere is never claimed statically-known). *)
let written_operand_names (op : operand) : string list =
  match op with
  | OpIdentifier id -> [ id ]
  | OpQualified (field, record) -> [ field; record ]
  | OpQualifiedMulti (field, path) -> field :: path
  | OpArrayAccess (id, _) -> [ id ]
  | OpQualifiedArray (field, record, _) -> [ field; record ]
  | _ -> []

(** Every statement constructor of [Cabol_common.Ast.statement] is
    matched explicitly — no wildcard arm — so a new write-carrying
    constructor is a compile-time reminder, never a silent
    statically-known misclaim. Reads (sources, USING params, indices,
    conditions, call arguments) contribute nothing: only write
    positions disqualify a VALUE literal. *)
let rec collect_written_stmt (acc : (string, unit) Hashtbl.t)
    (stmt : statement node) : unit =
  let add id = Hashtbl.replace acc (String.uppercase_ascii id) () in
  let add_op op = List.iter add (written_operand_names op) in
  let add_opt = function None -> () | Some id -> add id in
  let stmts ss = List.iter (collect_written_stmt acc) ss in
  let stmts_opt = function None -> () | Some ss -> stmts ss in
  let rec perf = function
    | PerformParagraph _ | PerformThru _ -> ()
    | PerformVarying { varying; body; _ } ->
        add varying;
        stmts body
    | PerformUntil { body; _ } -> stmts body
    | PerformTestAfter inner -> perf inner
    | PerformVaryingMap { key_var; value_var; body; _ } ->
        add key_var;
        add value_var;
        stmts body
    | PerformTimes { body; _ } -> stmts body
  in
  (match stmt.node with
   | MoveStmt (_, dest) | MoveDisclosureStmt (_, dest) -> add_op dest
   | MoveCorresponding (_, dest_record, _) -> add dest_record
   | AddStmt { dest; on_size_error; not_on_size_error; _ }
   | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
       add_op dest;
       stmts_opt on_size_error;
       stmts_opt not_on_size_error
   | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ }
     ->
       add dest;
       List.iter add extra_dests;
       stmts_opt on_size_error;
       stmts_opt not_on_size_error
   | InspectStmt { tallying; _ } -> add tallying
   | InspectReplacingStmt { target; _ } -> add target
   | SetStmt (SetIndex (id, _)) -> add id
   (* LD-C4 B1: SET of an 88-level writes its parent item; the parent
      is marked by the [collect_name_relations] post-pass in
      [collect_written_program], for TO TRUE and TO FALSE alike. *)
   | SetStmt (SetCondition (id, _)) -> add id
   | StringStmt { target; string_pointer; _ } ->
       add target;
       add_opt string_pointer
   | UnstringStmt { targets; unstring_pointer; tallying; _ } ->
       List.iter add targets;
       add_opt unstring_pointer;
       add_opt tallying
   | CallStmt { returning; _ } -> add_opt returning
   | PerformStmt p -> perf p
   | SearchStmt
       (SearchBasic { varying; at_end; when_clauses; _ }) ->
       add_opt varying;
       stmts at_end;
       List.iter (fun (_, ss) -> stmts ss) when_clauses
   | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
       stmts at_end;
       stmts ss
   | IfStmt { then_stmts; else_stmts; _ } ->
       stmts then_stmts;
       stmts_opt else_stmts
   | EvaluateStmt { when_clauses; when_other; _ } ->
       List.iter (fun (_, ss) -> stmts ss) when_clauses;
       stmts_opt when_other
   | EvaluateMatchingStmt { arms; when_other; _ } ->
       List.iter
         (fun arm ->
           List.iter add arm.arm_binds;
           stmts arm.arm_stmts)
         arms;
       stmts_opt when_other
   | ValidateStmt _ -> ()
   | AssertStmt _ -> ()
   | RejectStmt _ -> ()
   | RejectTransactionStmt _ -> ()
   | GobackStmt _ -> ()
   | AcceptStmt -> ()
   | DisplayStmt _ -> ()
   | ExitCircuitStmt -> ()
   | ExitPerformStmt -> ()
   | ExitPerformCycleStmt -> ()
   | ContinueStmt -> ())
  [@warning "@8@9"]

(** Uppercase names ever written anywhere in PROCEDURE DIVISION. One
    global set for the whole program (not per-paragraph flow): a write
    on any path disqualifies the static claim. LD-C4 B1: after the
    direct pass, an 88-level condition name in the set marks its parent
    item written ([SET ... TO TRUE] and [SET ... TO FALSE] alike), and
    the set is closed under storage sharing (REDEFINES partners and
    group parent/child edges both ways), so a write through any alias
    or container disqualifies every name sharing its storage. *)
let collect_written_program (program : program) : (string, unit) Hashtbl.t =
  let acc : (string, unit) Hashtbl.t = Hashtbl.create 32 in
  let sentences ss = List.iter (collect_written_stmt acc) ss in
  List.iter
    (fun para -> List.iter sentences para.node.sentences)
    program.procedure.node.paragraphs;
  List.iter
    (fun entry -> List.iter sentences entry.node.entry_sentences)
    program.procedure.node.entry_points;
  let (cond_parents, sharing) = collect_name_relations program in
  let members () = Hashtbl.fold (fun k () ks -> k :: ks) acc [] in
  List.iter
    (fun k ->
      match Hashtbl.find_opt cond_parents k with
      | Some p -> Hashtbl.replace acc p ()
      | None -> ())
    (members ());
  let changed = ref true in
  while !changed do
    changed := false;
    List.iter
      (fun k ->
        match Hashtbl.find_opt sharing k with
        | None -> ()
        | Some ys ->
            List.iter
              (fun y ->
                if not (Hashtbl.mem acc y) then begin
                  Hashtbl.replace acc y ();
                  changed := true
                end)
              ys)
      (members ())
  done;
  acc

(** The statically-known value of a dynamic CALL target, if any: the
    WORKING-STORAGE item's agreed VALUE literal, provided the item is
    never written (directly, through an 88-level SET, or through
    storage sharing). *)
let static_call_target_value (ctx : check_context) (id : string) :
    string option =
  let key = String.uppercase_ascii id in
  if Hashtbl.mem ctx.ws_written key then None
  else Hashtbl.find_opt ctx.ws_static_values key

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
      let dest_ty = operand_type tbl dest in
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
      expect_numeric ctx tbl stmt.loc "ADD" dest;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      expect_numeric ctx tbl stmt.loc "SUBTRACT" source.node;
      expect_numeric ctx tbl stmt.loc "SUBTRACT" dest;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      (* Type-check every COMPUTE target (multi-target #152). *)
      List.iter (fun id ->
        match lookup tbl id with
        | Some Alphanumeric ->
            add_warning ctx stmt.loc "TYPE005"
              (Printf.sprintf
                 "COMPUTE: destination %s is alphanumeric, expected numeric"
                 id)
        | _ -> ()
      ) (dest :: extra_dests);
      check_expr_numeric ctx tbl stmt.loc "COMPUTE" expr.node;
      check_optional_stmts ctx tbl on_size_error;
      check_optional_stmts ctx tbl not_on_size_error

  | SetStmt (SetIndex (id, _value)) ->
      (match lookup tbl id with
       | Some Alphanumeric ->
           add_warning ctx stmt.loc "TYPE006"
             (Printf.sprintf "SET: index target '%s' is alphanumeric, expected numeric" id)
       | _ -> ())

  | IfStmt { then_stmts; else_stmts; _ } ->
      List.iter (check_statement ctx tbl) then_stmts;
      Option.iter (List.iter (check_statement ctx tbl)) else_stmts

  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter (fun (_, stmts) -> List.iter (check_statement ctx tbl) stmts) when_clauses;
      Option.iter (List.iter (check_statement ctx tbl)) when_other

  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ })
  | PerformStmt (PerformTimes { body; _ }) ->
      (* DEF-C-05: the PERFORM VARYING (map) body was skipped, so type
         mismatches inside FOR EACH loops never surfaced on the
         require_type_safe routes. PERFORM TIMES bodies were likewise
         skipped (wave-5A 2e): check them like every other loop body. *)
      List.iter (check_statement ctx tbl) body

  | PerformStmt (PerformTestAfter inner) ->
      (* WITH TEST AFTER wraps an inline loop; recurse into the inner
         perform so its body is type-checked (wave-5A 2e). *)
      let inner_stmt : statement node =
        { stmt with node = PerformStmt inner }
      in
      check_statement ctx tbl inner_stmt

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

(* ── Builtin FUNCTION arity/kind checks (DEBT-RC-CABOL-BUILTIN-ARGS) ── *)

(** Argument kinds the UPLC layer consumes for a builtin FUNCTION
    position. KIntLit is an integer literal specifically: the
    VALUE-OF-OUTPUT/INPUT-ASSET index is matched syntactically by the
    lowering, so a numeric data item does not qualify. *)
type builtin_kind =
  | KBool
  | KInt
  | KBytes
  | KData
  | KIntLit
  | KG1
  | KG2
  | KMlResult

(** Definite UPLC result kind of a builtin FUNCTION call. Scalar
    results (RBool/RInt/RBytes/RG1/RG2/RMlResult) feed the enclosing
    kind check exactly like the corresponding literal: the lowering
    applies the UPLC primop to the raw value
    (Cabol_cps.Transform_expr.transform_operand maps OpLiteral to
    VByteString, OpInteger to VInt, OpBool to VBool), so a scalar
    result at a position expecting another scalar kind certainly
    faults. RData/RUnknown results are UNKNOWN to this check and
    always pass (Data-shape flow at builtin positions is the
    DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS lowering lane, not this check). *)
type result_kind =
  | RBool
  | RInt
  | RBytes
  | RG1
  | RG2
  | RMlResult
  | RData
  | RUnknown

type builtin_arity =
  | Fixed of int
  | Variadic_data
  | Flag_signer_pairs

type builtin_spec = {
  arity : builtin_arity;
  kinds : builtin_kind list;
  result : result_kind;
  params : string option;
}
(** Preserve the builtin parameter description in early TYPE007 arity
    diagnostics. [None] omits the parenthetical. *)

let b1 k r : builtin_spec =
  { arity = Fixed 1; kinds = [ k ]; result = r; params = None }

let b2 k1 k2 r : builtin_spec =
  { arity = Fixed 2; kinds = [ k1; k2 ]; result = r; params = None }

let b3 k1 k2 k3 r : builtin_spec =
  { arity = Fixed 3; kinds = [ k1; k2; k3 ]; result = r; params = None }

(** Canonical (hyphen) spellings of every builtin FUNCTION the Cardano
    lowering maps (Cabol_cps.Transform_expr). LD-C4 (user decision
    2026-11-13): exactly one spelling per builtin is accepted — the
    keys below. Underscore spellings, letter-case variants, and the
    abbreviations in [function_alias_table] are refused with a located
    diagnostic naming the canonical spelling ([resolve_function_name]);
    nothing here normalizes them into hidden aliases. Midnight
    intrinsics are not listed here: midnight_ir owns them. The full
    canonical registry (FUNCTION and CALL forms, with the documented
    basis for each choice) is recorded in the lane report
    (T/muse/l92-cabol/report.md) and USAGE.md. Result kinds mirror the
    UPLC primop the lowering applies (uplc_ast.ml signatures):
    hashes/append/slice/cons/complement/shift/rotate/bitwise-bytes/
    integer-to-bytes/un-b-data/serialise/G1-compress to ByteString;
    length/index/byte-to-int/un-i-data/counts/sums/validity to Integer;
    comparisons/verifications/null-list/equals-data/G1-equal/
    final-verify to Bool; BLS group operations to G1/G2/MlResult;
    Data constructors and list operations to Data. *)
let builtin_function_table : (string * builtin_spec) list =
  let h_bytes = b1 KBytes RBytes in
  let h_len = b1 KBytes RInt in
  let h3 : builtin_spec =
    {
      arity = Fixed 3;
      kinds = [ KBytes; KBytes; KBytes ];
      result = RBool;
      params = None;
    }
  in
  let i_int : builtin_spec =
    { arity = Fixed 2; kinds = [ KInt; KInt ]; result = RInt; params = None }
  in
  let i_bool : builtin_spec =
    { arity = Fixed 2; kinds = [ KInt; KInt ]; result = RBool; params = None }
  in
  let d_data = b1 KData RData in
  let d_bool = b1 KData RBool in
  let d_int = b1 KData RInt in
  let d_bytes = b1 KData RBytes in
  let b_elt k r : builtin_spec =
    { arity = Fixed 1; kinds = [ k ]; result = r; params = None }
  in
  (* Parameter descriptions carried over from the lowering's arity
     messages (Cabol_cps.Transform_expr keeps its own copies):
     - gb_fail_closed_bitwise: BYTESTRING-AND/OR/XOR take
       "(extend-to-left flag, left bytestring, right bytestring)";
     - VALUE-OF-OUTPUT-ASSET / VALUE-OF-INPUT-ASSET take
       "(integer-literal, policy, name)";
     - VALUE-OF-MINT-ASSET takes "(policy, name)".
     COUNT-SIGNATURES-IN needs no entry: the Flag_signer_pairs
     diagnostic below already names the present-flag/signer pairs.
     Every other lowering arity message is the plain
     "expects %d argument(s)" with no parameters to carry over. *)
  let gb_bitwise3 = { (b3 KBool KBytes KBytes RBytes) with params =
      Some "extend-to-left flag, left bytestring, right bytestring" }
  in
  let asset_at_index = { (b3 KIntLit KData KData RInt) with params =
      Some "integer-literal, policy, name" }
  in
  let mint_asset = { (b2 KData KData RInt) with params =
      Some "policy, name" }
  in
  [ ("SHA-256", h_bytes);
    ("SHA3-256", h_bytes);
    ("BLAKE2B-256", h_bytes);
    ("BLAKE2B-224", h_bytes);
    ("KECCAK-256", h_bytes);
    ("RIPEMD-160", h_bytes);
    ("VERIFY-ED25519-SIGNATURE", h3);
    ("VERIFY-ECDSA-SECP256K1-SIGNATURE", h3);
    ("VERIFY-SCHNORR-SECP256K1-SIGNATURE", h3);
    ("APPEND-BYTESTRING", b2 KBytes KBytes RBytes);
    ("SLICE-BYTES", b3 KInt KInt KBytes RBytes);
    ("LENGTH-BYTESTRING", h_len);
    ("EQUALS-BYTES", b2 KBytes KBytes RBool);
    ("LT-BYTES", b2 KBytes KBytes RBool);
    ("LESS-THAN-EQUALS-BYTESTRING", b2 KBytes KBytes RBool);
    ("CONS-BYTES", b2 KInt KBytes RBytes);
    ("INDEX-BYTES", b2 KBytes KInt RInt);
    ("AND-BYTESTRING", b3 KBool KBytes KBytes RBytes);
    ("OR-BYTESTRING", b3 KBool KBytes KBytes RBytes);
    ("XOR-BYTESTRING", b3 KBool KBytes KBytes RBytes);
    ("COMPLEMENT-BYTESTRING", h_bytes);
    ("SHIFT-BYTESTRING", b2 KBytes KInt RBytes);
    ("ROTATE-BYTESTRING", b2 KBytes KInt RBytes);
    ("TEST-BIT-BYTESTRING", b2 KBytes KInt RBool);
    ("WRITE-BIT-BYTESTRING", b3 KBytes KInt KBool RBytes);
    ("REPLICATE-BYTE", b2 KInt KInt RBytes);
    ("COUNT-SET-BITS", h_len);
    ("FIND-FIRST-SET-BIT", h_len);
    ("EXP-MOD-INTEGER", b3 KInt KInt KInt RInt);
    ("BYTESTRING-AND", gb_bitwise3);
    ("BYTESTRING-OR", gb_bitwise3);
    ("BYTESTRING-XOR", gb_bitwise3);
    ("INTEGER-TO-BYTESTRING", b3 KBool KInt KInt RBytes);
    ("BYTESTRING-TO-INTEGER", b2 KBool KBytes RInt);
    ("ADD-INTEGER", i_int);
    ("SUBTRACT-INTEGER", i_int);
    ("MULTIPLY-INTEGER", i_int);
    ("DIVIDE-INTEGER", i_int);
    ("QUOTIENT-INTEGER", i_int);
    ("REMAINDER-INTEGER", i_int);
    ("MOD-INTEGER", i_int);
    ("EQ-INTEGER", i_bool);
    ("LESS-THAN-INTEGER", i_bool);
    ("LE-INTEGER", i_bool);
    ("EQ-DATA", b2 KData KData RBool);
    ("I-DATA", b_elt KInt RData);
    ("B-DATA", b_elt KBytes RData);
    ( "LIST-DATA",
      {
        arity = Variadic_data;
        kinds = [ KData ];
        result = RData;
        params = None;
      } );
    ("CONSTR-DATA", b2 KInt KData RData);
    ("HEAD-LIST", d_data);
    ("TAIL-LIST", d_data);
    ("NULL-LIST", d_bool);
    ("UN-I-DATA", d_int);
    ("UN-B-DATA", d_bytes);
    ("SERIALISE-DATA", d_bytes);
    ("BLS12-381-G1-ADD", b2 KG1 KG1 RG1);
    ("BLS12-381-G1-NEG", b_elt KG1 RG1);
    ("BLS12-381-G1-SCALARMUL", b2 KInt KG1 RG1);
    ("BLS12-381-G1-EQUAL", b2 KG1 KG1 RBool);
    ("BLS12-381-G1-HASHTOGROUP", b2 KBytes KBytes RG1);
    ("BLS12-381-G1-COMPRESS", b_elt KG1 RBytes);
    ("BLS12-381-G1-UNCOMPRESS", b_elt KBytes RG1);
    ("BLS12-381-G2-ADD", b2 KG2 KG2 RG2);
    ("BLS12-381-G2-NEG", b_elt KG2 RG2);
    ("BLS12-381-G2-SCALARMUL", b2 KInt KG2 RG2);
    ("BLS12-381-G2-EQUAL", b2 KG2 KG2 RBool);
    ("BLS12-381-G2-HASHTOGROUP", b2 KBytes KBytes RG2);
    ("BLS12-381-G2-COMPRESS", b_elt KG2 RBytes);
    ("BLS12-381-G2-UNCOMPRESS", b_elt KBytes RG2);
    ("BLS12-381-MILLERLOOP", b2 KG1 KG2 RMlResult);
    ("BLS12-381-MULMLRESULT", b2 KMlResult KMlResult RMlResult);
    ("BLS12-381-FINALVERIFY", b2 KMlResult KMlResult RBool);
    ("VALUE-PAID-TO-PUBKEY", b3 KData KData KData RInt);
    ( "COUNT-SIGNATURES-IN",
      {
        arity = Flag_signer_pairs;
        kinds = [ KInt; KData ];
        result = RInt;
        params = None;
      } );
    ("VALUE-SPENT-OF-ASSET", b2 KData KData RInt);
    ("COUNT-TX-INPUTS-AT-SCRIPT", d_int);
    ("COUNT-TX-OUTPUTS-AT-SCRIPT", d_int);
    ("SUM-INPUT-VALUE-AT-SCRIPT", b3 KData KData KData RInt);
    ("SUM-OUTPUT-VALUE-AT-SCRIPT", b3 KData KData KData RInt);
    ("SUM-OUTPUT-VALUE-AT-ADDRESS", b3 KData KData KData RInt);
    ("SUM-INPUT-VALUE-AT-ADDRESS", b3 KData KData KData RInt);
    ( "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST",
      b2 KData KInt RInt );
    ( "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST",
      b2 KData KInt RInt );
    ( "TX-VALID-FROM",
      { arity = Fixed 0; kinds = []; result = RInt; params = None } );
    ( "TX-VALID-TO",
      { arity = Fixed 0; kinds = []; result = RInt; params = None } );
    ("VALUE-OF-OUTPUT-ASSET", asset_at_index);
    ("VALUE-OF-INPUT-ASSET", asset_at_index);
    ("VALUE-OF-MINT-ASSET", mint_asset) ]

let supported_function_names : string list =
  List.sort String.compare (List.map fst builtin_function_table)

let kind_name = function
  | KBool -> "a Boolean"
  | KInt -> "an integer"
  | KBytes -> "a bytestring"
  | KData -> "Data"
  | KIntLit -> "an integer literal"
  | KG1 -> "a G1 element"
  | KG2 -> "a G2 element"
  | KMlResult -> "a Miller-loop result"

let normalise_function_name name =
  String.map
    (fun c -> if c = '_' then '-' else c)
    (String.uppercase_ascii name)

(** LD-C4 retired spellings: every non-canonical spelling that still
    names a known builtin, mapping to its canonical key. Abbreviations
    (SHA256, SHA2-256) and the losing family members (APPEND-BYTES,
    LENGTH-BYTES, ...). Case and underscore variants of a canonical key
    need no entry: the normalise rule maps them onto the canonical key
    (e.g. "append_bytestring" normalises to APPEND-BYTESTRING). *)
let function_alias_table : (string * string) list =
  [
    ("SHA256", "SHA-256");
    ("SHA2-256", "SHA-256");
    ("VERIFY-ED25519", "VERIFY-ED25519-SIGNATURE");
    ("APPEND-BYTES", "APPEND-BYTESTRING");
    ("SLICE-BYTESTRING", "SLICE-BYTES");
    ("LENGTH-BYTES", "LENGTH-BYTESTRING");
    ("EQ-BYTESTRING", "EQUALS-BYTES");
    ("EQ-BYTES", "EQUALS-BYTES");
    ("EQUALS-BYTESTRING", "EQUALS-BYTES");
    ("LT-BYTESTRING", "LT-BYTES");
    ("LESS-THAN-BYTESTRING", "LT-BYTES");
    ("LESS-THAN-BYTES", "LT-BYTES");
    ("LE-BYTESTRING", "LESS-THAN-EQUALS-BYTESTRING");
    ("LE-BYTES", "LESS-THAN-EQUALS-BYTESTRING");
    ("LESS-THAN-EQUALS-BYTES", "LESS-THAN-EQUALS-BYTESTRING");
    ("LESS-THAN-OR-EQUAL-BYTESTRING", "LESS-THAN-EQUALS-BYTESTRING");
    ("LESS-THAN-OR-EQUAL-BYTES", "LESS-THAN-EQUALS-BYTESTRING");
    ("LESS-THAN-EQUAL-BYTESTRING", "LESS-THAN-EQUALS-BYTESTRING");
    ("LESS-THAN-EQUAL-BYTES", "LESS-THAN-EQUALS-BYTESTRING");
    ("CONS-BYTESTRING", "CONS-BYTES");
    ("INDEX-BYTESTRING", "INDEX-BYTES");
    ("AND-BYTES", "AND-BYTESTRING");
    ("OR-BYTES", "OR-BYTESTRING");
    ("XOR-BYTES", "XOR-BYTESTRING");
    ("COMPLEMENT-BYTES", "COMPLEMENT-BYTESTRING");
    ("SHIFT-BYTES", "SHIFT-BYTESTRING");
    ("ROTATE-BYTES", "ROTATE-BYTESTRING");
    ("TEST-BIT-BYTES", "TEST-BIT-BYTESTRING");
    ("WRITE-BIT-BYTES", "WRITE-BIT-BYTESTRING");
    ("INTEGER-TO-BYTES", "INTEGER-TO-BYTESTRING");
    ("BYTES-TO-INTEGER", "BYTESTRING-TO-INTEGER");
    ("EQUALS-INTEGER", "EQ-INTEGER");
    ("LT-INTEGER", "LESS-THAN-INTEGER");
    ("LESS-THAN-EQUALS-INTEGER", "LE-INTEGER");
    ("LESS-THAN-OR-EQUAL-INTEGER", "LE-INTEGER");
    ("LESS-THAN-EQUAL-INTEGER", "LE-INTEGER");
    ("EQUALS-DATA", "EQ-DATA");
    ("DATA-EQUALS", "EQ-DATA");
    ("SERIALIZE-DATA", "SERIALISE-DATA");
  ]

(** LD-C4 resolution of a source FUNCTION spelling: [Canonical] for an
    exact canonical key (the match is case-sensitive — the contract
    grants case-insensitivity to data names only, never to builtin
    names), [Alias canonical] for any other spelling that still names a
    known builtin (case/underscore variants via normalisation,
    abbreviations via [function_alias_table]), [Unknown] otherwise.
    [Alias] spellings are refused by the checker ([check_function_call])
    and the lowering; [Unknown] keeps today's behaviour (a TYPE008
    advisory at check time, a runtime VBuiltin dispatch below). *)
type function_name_resolution =
  | Canonical
  | Alias of string
  | Unknown

let resolve_function_name fname : function_name_resolution =
  if List.mem_assoc fname builtin_function_table then Canonical
  else
    let norm = normalise_function_name fname in
    if List.mem_assoc norm builtin_function_table then Alias norm
    else
      (match List.assoc_opt norm function_alias_table with
      | Some canonical -> Alias canonical
      | None -> Unknown)

(** Canonical key for kind/position queries: aliases resolve to their
    canonical spelling so a refused program still classifies operands
    the decided way instead of cascading new diagnostics. *)
let canonical_function_key name =
  match resolve_function_name name with
  | Alias canonical -> canonical
  | Canonical -> (
      (* [name] is an exact table key here. *)
      name)
  | Unknown -> normalise_function_name name

(** LD-C4 canonical CALL builtins: the exact literal spellings the
    Cardano lowering accepts, excluding aliases such as [blake2b].
    The consistency test
    (test/reg_LDC4_canonical_spellings.ml) compiles one probe per name
    on each side. CALL strings are exact values: any other spelling
    that still names a known builtin (letter-case variants, [blake2b])
    is refused via [call_alias_target]. Unknown names keep today's
    behaviour (Midnight intrinsics such as CALL "GET-LOCAL-WITNESS",
    the datum-schema family, and truly unknown names are diagnosed —
    or not — downstream of the checker). *)
let canonical_call_names : string list =
  [
      "sha256";
      "sha3_256";
      "blake2b_256";
      "blake2b_224";
      "keccak_256";
      "verify-ed25519-signature";
      "verify-ecdsa-secp256k1-signature";
      "verify-schnorr-secp256k1-signature";
      "bls12_381_g1_add";
      "bls12_381_g1_neg";
      "bls12_381_g1_scalarmul";
      "bls12_381_g1_equal";
      "bls12_381_g1_hashtogroup";
      "bls12_381_g1_compress";
      "bls12_381_g1_uncompress";
      "bls12_381_g2_add";
      "bls12_381_g2_neg";
      "bls12_381_g2_scalarmul";
      "bls12_381_g2_equal";
      "bls12_381_g2_hashtogroup";
      "bls12_381_g2_compress";
      "bls12_381_g2_uncompress";
      "bls12_381_millerloop";
      "bls12_381_mulmlresult";
      "bls12_381_finalverify";
      "and-bytestring";
      "or-bytestring";
      "xor-bytestring";
      "complement-bytestring";
      "shift-bytestring";
      "rotate-bytestring";
      "test-bit-bytestring";
      "write-bit-bytestring";
      "replicate-byte";
      "ripemd-160";
      "count-set-bits";
      "find-first-set-bit";
      "exp-mod-integer";
      "cons-bytestring";
      "integer-to-bytestring";
      "bytestring-to-integer";
      "value-of-output-asset";
      "value-of-input-asset";
      "value-of-reference-input-asset";
      "value-of-mint-asset";
      "value-spent-of-asset";
      "value-paid-to-pubkey";
      "value-geq";
      "value-entry-count";
      "sum-output-value-of-asset";
      "sum-reference-input-value-of-asset";
      "sum-input-lovelace";
      "sum-output-lovelace";
      "count-tx-outputs-at-script-with-asset";
      "count-tx-inputs-at-script-with-asset";
      "count-output-assets";
      "count-input-assets";
      "count-mint-assets";
      "count-mint-assets-under-policy";
      "value-of-nth-input-asset";
      "value-of-nth-output-asset";
      "value-of-nth-reference-input-asset";
      "tx-valid-from";
      "tx-valid-to";
      "validate-time-at-or-before";
      "validate-time-at-or-after";
      "count-tx-inputs-at-script";
      "sum-input-value-at-script";
      "count-tx-outputs-at-script";
      "count-tx-inputs";
      "count-tx-outputs";
      "count-tx-reference-inputs";
      "count-tx-reference-inputs-at-script";
      "own-script-credential";
      "own-script-hash";
      "script-credential-equals";
      "count-tx-outputs-at-own-script";
      "count-tx-inputs-at-own-address";
      "value-paid-to-own-script";
      "reward-credential";
      "count-tx-votes";
      "count-tx-withdrawals";
      "count-tx-withdrawals-at-credential";
      "sum-withdrawal-lovelace";
      "withdrawal-lovelace-at-credential";
      "count-tx-outputs-at-address-with-lovelace-at-least";
      "count-tx-inputs-at-address-with-lovelace-at-least";
      "sum-output-value-at-address";
      "sum-input-value-at-address";
      "sum-output-value-at-script";
      "read-output-datum-field-int";
      "read-output-datum-field-bytes";
      "read-output-datum-field-data";
      "read-output-datum";
      "read-attested-datum-field-int";
      "read-reference-input-datum-field-int";
      "read-reference-input-datum-field-bytes";
      "read-reference-input-datum-field-data";
      "read-input-datum-field-int";
      "read-input-datum-field-bytes";
      "read-input-datum-field-data";
      "count-signatures-in";
      "data-constr-tag";
      "data-constr-field-int";
      "data-constr-field-bytes";
      "data-constr-field-data";
      "data-equals";
      "map-value-of-key";
      "map-contains-key";
      "map-entry-count";
      "data-as-integer";
      "data-as-bytestring";
      "get-current-time";
      "append-string";
      "equals-string";
      "encode-utf8";
      "decode-utf8";
      "choose-data";
      "choose-unit";
      "mk-nil-pair-data";
  ]

(** LD-C4 CALL alias resolution: [Some canonical] for a non-canonical
    spelling that still names a known builtin, [None] for canonical
    and unknown spellings. Dynamic CALL targets are resolved through
    this table only when their value is statically known (see
    [static_call_target_value]): a WORKING-STORAGE item with an agreed
    VALUE literal that is never written is checked like a literal CALL.
    Genuinely runtime-valued targets keep the dynamic dispatch, whose
    retired-alias rows map to the canonical builtin. *)
let call_alias_table : (string * string) list = [ ("blake2b", "blake2b_256") ]

let call_alias_target name : string option =
  if List.mem name canonical_call_names then None
  else
    let lower = String.lowercase_ascii name in
    if List.mem lower canonical_call_names then Some lower
    else List.assoc_opt lower call_alias_table

let function_result_kind norm : result_kind =
  match List.assoc_opt norm builtin_function_table with
  | Some spec -> spec.result
  | None -> (
      match List.assoc_opt norm function_alias_table with
      | Some canonical -> (
          match List.assoc_opt canonical builtin_function_table with
          | Some spec -> spec.result
          | None -> RUnknown)
      | None -> RUnknown)

(** 0-based positions of a FUNCTION's whole-table parameters: an
    unsubscripted table field there reads the whole table as one Data
    list — a whole-table position CBL-62 never refuses. Two rules, one
    per builtin parameter (user decision 2026-10-26, "whole table
    legal"):
    - the lowering consumes a builtin LIST there (NULL-LIST/
      HEAD-LIST/TAIL-LIST position 0: lifted to Data, unlisted
      ([PUnListData]), consumed by nullList/headList/tailList;
      CONSTR-DATA position 1 (fields): lifted, unlisted, consumed by
      constrData as the fields list);
    - the parameter accepts ANY Data value there (SERIALISE-DATA
      position 0: serialiseData takes any Data; EQ-DATA positions 0
      and 1: equalsData takes any two Data; LIST-DATA every item position:
      each item is consed as one Data value, and a whole table is one
      such value).
    Every other [KData] position expects ONE Data value of one
    specific shape and stays an element position: UN-I-DATA (unIData),
    UN-B-DATA (unBData), COUNT-SIGNATURES-IN signers (each compared
    per-key against txInfo.signatories — a whole table never matches,
    faulting with present = 1 and silently counting 0 with
    present = 0), and every value/sum/count lookup
    hash/policy/name/address (one Data each; a whole table faults at
    run time at base). [None] when [name] is not a known FUNCTION
    (unknown functions keep the element check on every argument);
    [Some []] for a known FUNCTION with no whole-table position.
    Shared by the FUNCTION surface and the CALL USING surface so both
    classify the same builtin parameter the same way.

    Derived from the lowering's primop consumption
    (Cabol_cps.Transform_expr); [function_any_data_positions] below
    is the any-Data subset, used to name the [Data_any] whole reason. *)
let function_list_positions name nargs : int list option =
  (* LD-C4: aliases resolve to canonical before matching, so only
     canonical keys appear below. *)
  match canonical_function_key name with
  | "NULL-LIST" | "HEAD-LIST" | "TAIL-LIST" -> Some [ 0 ]
  | "CONSTR-DATA" -> Some [ 1 ]
  | "SERIALISE-DATA" -> Some [ 0 ]
  | "EQ-DATA" -> Some [ 0; 1 ]
  | "LIST-DATA" -> Some (List.init nargs Fun.id)
  | key -> (
      match List.assoc_opt key builtin_function_table with
      | None -> None
      | Some _ -> Some [])

(** The any-Data subset of [function_list_positions]: positions whose
    parameter accepts ANY Data value, so a whole table is one legal
    value there (SERIALISE-DATA, EQ-DATA, LIST-DATA items; alias
    spellings resolve to canonical in [canonical_function_key]). The FUNCTION surface
    names these [Data_any] (distinct from the list-consuming
    [List_param]). Always a subset of [function_list_positions] for
    the same [(name, nargs)]: every entry here appears above. *)
let function_any_data_positions name nargs : int list =
  (* LD-C4: aliases resolve to canonical before matching, so only
     canonical keys appear below. *)
  match canonical_function_key name with
  | "SERIALISE-DATA" -> [ 0 ]
  | "EQ-DATA" -> [ 0; 1 ]
  | "LIST-DATA" -> List.init nargs Fun.id
  | _ -> []

(** A DATA ITEM's run-time kind is not fixed by its PICTURE in CABOL:
    base programs MOVE TRUE or a G1 element into a numeric item and use
    it at Boolean and G1 positions (bool-variable, bls-native-variable
    probes), and the lowering passes non-linkage items through raw
    (prepare_native_args in Cabol_cps.Transform_expr). Such an operand
    is UNKNOWN and always passes — except at KIntLit positions, where
    the lowering matches an integer literal syntactically and anything
    else fails code generation. This covers identifiers, qualified
    names, array accesses, condition (88) names and unknown identifiers
    alike. *)
let is_data_item_operand = function
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ ->
      true
  | OpBool _ | OpInteger _ | OpDecimal _ | OpLiteral _ | OpFunctionCall _ -> false

(** The definite UPLC scalar kind of an argument, when the lowering
    fixes it: literals (transform_operand in Cabol_cps.Transform_expr
    maps OpLiteral to VByteString, OpInteger to VInt, OpBool to VBool)
    and nested FUNCTION calls with scalar UPLC returns. [None] is
    UNKNOWN and always passes. *)
type definite_scalar = SBool | SInt | SBytes | SG1 | SG2 | SMlResult

let definite_arg_kind op : definite_scalar option =
  match op with
  | OpBool _ -> Some SBool
  | OpInteger _ -> Some SInt
  | OpDecimal _ -> Some SInt
  | OpLiteral _ -> Some SBytes
  | OpFunctionCall (fname, _) -> (
      match function_result_kind (normalise_function_name fname) with
      | RBool -> Some SBool
      | RInt -> Some SInt
      | RBytes -> Some SBytes
      | RG1 -> Some SG1
      | RG2 -> Some SG2
      | RMlResult -> Some SMlResult
      | RData | RUnknown -> None)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ ->
      None

(** A definite scalar matches the expected kind exactly — except at
    KData positions, where the lowering lifts integer literals with
    IData and string literals with BData (lift_data_arg in
    Cabol_cps.Transform_expr), so those two reach Data positions
    intact while every other scalar wrapped with IData certainly
    faults. This keeps the pre-existing Boolean-literal-at-Data
    refusal and extends it to nested Boolean results. *)
let scalar_matches expected definite =
  match expected, definite with
  | KBool, SBool
  | KInt, SInt
  | KBytes, SBytes
  | KG1, SG1
  | KG2, SG2
  | KMlResult, SMlResult ->
      true
  | KData, (SInt | SBytes) -> true
  | KData, (SBool | SG1 | SG2 | SMlResult) -> false
  | (KBool | KInt | KBytes | KG1 | KG2 | KMlResult), _ -> false
  | KIntLit, _ -> false

(** How an argument operand reads, for the diagnostic's "found" side.
    Total: every operand shape has a description. *)
let describe_operand tbl op : string =
  match op with
  | OpBool _ -> "a Boolean literal"
  | OpInteger _ -> "an integer literal"
  | OpDecimal _ -> "a decimal literal"
  | OpLiteral _ -> "a string literal"
  | OpArrayAccess (id, _) -> Printf.sprintf "a Data array element of %s" id
  | OpQualifiedArray (field, _, _) ->
      Printf.sprintf "a Data array element of %s" field
  | OpFunctionCall (fname, _) -> (
      match function_result_kind (normalise_function_name fname) with
      | RBool -> Printf.sprintf "the Boolean result of FUNCTION %s" fname
      | RInt -> Printf.sprintf "the integer result of FUNCTION %s" fname
      | RBytes -> Printf.sprintf "the bytestring result of FUNCTION %s" fname
      | RG1 -> Printf.sprintf "the G1-element result of FUNCTION %s" fname
      | RG2 -> Printf.sprintf "the G2-element result of FUNCTION %s" fname
      | RMlResult ->
          Printf.sprintf "the Miller-loop result of FUNCTION %s" fname
      | RData -> Printf.sprintf "the Data result of FUNCTION %s" fname
      | RUnknown -> Printf.sprintf "the result of FUNCTION %s" fname)
  | OpIdentifier id -> (
      match lookup tbl id with
      | Some Numeric -> Printf.sprintf "numeric data item %s" id
      | Some Alphanumeric -> Printf.sprintf "alphanumeric data item %s" id
      | Some RawData -> Printf.sprintf "raw Data item %s" id
      | Some Group -> Printf.sprintf "group item %s" id
      | Some Condition -> Printf.sprintf "condition name %s" id
      | None -> Printf.sprintf "unknown identifier %s" id)
  | OpQualified (field, _) -> (
      match lookup tbl field with
      | Some Numeric -> Printf.sprintf "numeric field %s" field
      | Some Alphanumeric -> Printf.sprintf "alphanumeric field %s" field
      | Some RawData -> Printf.sprintf "raw Data field %s" field
      | Some Group -> Printf.sprintf "group field %s" field
      | Some Condition -> Printf.sprintf "condition name %s" field
      | None -> Printf.sprintf "unknown identifier %s" field)
  | OpQualifiedMulti (field, _) -> (
      match lookup tbl field with
      | Some Numeric -> Printf.sprintf "numeric field %s" field
      | Some Alphanumeric -> Printf.sprintf "alphanumeric field %s" field
      | Some RawData -> Printf.sprintf "raw Data field %s" field
      | Some Group -> Printf.sprintf "group field %s" field
      | Some Condition -> Printf.sprintf "condition name %s" field
      | None -> Printf.sprintf "unknown identifier %s" field)

let check_function_call ctx tbl loc fname args =
  (* LD-C4: an alias spelling is refused outright (named canonical),
     with no arity/kind cascade; unknown names keep TYPE008. *)
  (match resolve_function_name fname with
  | Alias canonical ->
      add_warning ctx loc "TYPE009"
        (Printf.sprintf
           "FUNCTION %s is not the canonical spelling; use FUNCTION %s"
           fname canonical)
  | Canonical | Unknown -> ());
  let norm = canonical_function_key fname in
  match List.assoc_opt norm builtin_function_table with
  | None ->
      (match resolve_function_name fname with
      | Alias _ -> ()
      | _ ->
          add_warning ctx loc "TYPE008"
            (Printf.sprintf
               "FUNCTION %s is not mapped by this compiler (no UPLC builtin \
                implements it); supported FUNCTION names: %s"
               fname
               (String.concat ", " supported_function_names)))
  | Some spec -> (
      (* LD-C4: the alias refusal above is the whole diagnostic for an
         alias spelling — no arity/kind cascade. *)
      match resolve_function_name fname with
      | Alias _ -> ()
      | Canonical | Unknown ->
      let arity_ok, arity_message =
        match spec.arity with
        | Fixed n when List.length args <> n ->
            let count = if n = 1 then "argument" else "arguments" in
            let detail =
              match spec.params with
              | None -> ""
              | Some desc -> Printf.sprintf " (%s)" desc
            in
            ( false,
              Printf.sprintf "FUNCTION %s expects %d %s%s, but found %d" fname
                n count detail (List.length args) )
        | Flag_signer_pairs
          when List.length args < 2 || List.length args mod 2 <> 0 ->
            ( false,
              Printf.sprintf
                "FUNCTION %s expects an even number of arguments (at least \
                 one present-flag/signer pair), but found %d"
                fname (List.length args) )
        | _ -> (true, "")
      in
      if not arity_ok then add_warning ctx loc "TYPE007" arity_message
      else
        let expected_kind i =
          match spec.arity with
          | Fixed _ -> List.nth spec.kinds i
          | Variadic_data -> KData
          | Flag_signer_pairs -> List.nth spec.kinds (i mod 2)
        in
        (* Refuse only a DEFINITE mismatch: a literal of the wrong
           kind, a nested call whose scalar result kind is definite, or
           anything but an integer literal at a KIntLit position.
           Data items and Data/unknown call results are UNKNOWN and
           pass (see is_data_item_operand). *)
        let check_arg i arg =
          let expected = expected_kind i in
          let refuse () =
            add_warning ctx loc "TYPE007"
              (Printf.sprintf
                 "FUNCTION %s: argument %d must be %s, but found %s" fname
                 (i + 1) (kind_name expected) (describe_operand tbl arg))
          in
          match expected with
          | KIntLit -> (
              match arg with OpInteger _ -> () | _ -> refuse ())
          | _ when is_data_item_operand arg -> ()
          | _ -> (
              match definite_arg_kind arg with
              | None -> ()
              | Some definite ->
                  if not (scalar_matches expected definite) then refuse ())
        in
        List.iteri check_arg args)

(** Resolve the span a FUNCTION-call diagnostic points at. Bare nested
    operands (call arguments, array indices) have no node of their own;
    [program.function_call_spans] (recorded by the parser's [operand]
    rule) carries their spans. The lookup is by physical identity
    ([==]), not structural equality: the parser records the very
    operand value it built, and the AST holds that same physical
    value, so structurally identical calls at different positions
    never share a span. Prefer the recorded span when it lies inside
    the enclosing span; otherwise fall back to the recorded span of
    the identical value (aliasing safety net), and finally to the
    enclosing span when the call was never recorded. Unrecorded calls
    are parser desugars that build fresh operands — the word-form
    [MOD] desugar ([mc_desugar_mod]), the bare-FUNCTION-as-condition
    desugar, the blaster theorem/int-expr desugars — plus anything
    rebuilt after parsing; such a call never borrows another call's
    span, it takes the enclosing span (for COMPUTE/condition
    desugars that enclosing span is the desugared node's own span, so
    the diagnostic is still precise). No pass between parsing and
    this check rebuilds procedure/data operands: COPY expansion is
    text-level (pre-parser), [Type_expansion.expand_program] touches
    data descriptions only, and [Parse.validate_program_all] rebuilds
    nothing. Blaster-spec desugars reuse the [operand] rule for their
    arguments (recording spans), but the checker never walks blaster
    specs, so those entries can never match a procedure/data operand
    under [==]. *)
let resolve_call_loc spans outer op =
  let within_outer l =
    l.filename = outer.filename
    && (outer.line_start, outer.col_start) <= (l.line_start, l.col_start)
    && (l.line_end, l.col_end) <= (outer.line_end, outer.col_end)
  in
  match List.find_opt (fun (o, l) -> o == op && within_outer l) spans with
  | Some (_, l) -> l
  | None -> (
      match List.find_opt (fun (o, _) -> o == op) spans with
      | Some (_, l) -> l
      | None -> outer)

let rec check_operand_functions ctx tbl spans loc = function
  | OpFunctionCall (fname, args) as op ->
      let call_loc = resolve_call_loc spans loc op in
      check_function_call ctx tbl call_loc fname args;
      List.iter (check_operand_functions ctx tbl spans call_loc) args
  | OpArrayAccess (_, idxs) ->
      List.iter (check_operand_functions ctx tbl spans loc) idxs
  | OpQualifiedArray (_, _, idxs) ->
      List.iter (check_operand_functions ctx tbl spans loc) idxs
  | _ -> ()

let rec check_arith_functions ctx tbl spans (node : arithmetic_expr node) =
  (match node.node with
  | AEOperand op -> check_operand_functions ctx tbl spans node.loc op
  | AEBinary (left, _, right) ->
      check_arith_functions ctx tbl spans left;
      check_arith_functions ctx tbl spans right
  | AELengthOf _ -> ());
  ()

(** Every condition form is walked so no sub-expression carrying a
    FUNCTION call is skipped: CondCompare checks both arithmetic
    sides; CondContainsOp/CondIn check their operand; CondNot/CondAnd/
    CondOr check every nested condition (both sides of AND/OR);
    CondIdentifier/CondQualified/CondContains/CondTrue/CondFalse carry
    no operands (identifier names and Boolean literals only). *)
let rec check_cond_functions ctx tbl spans (node : condition node) =
  (match node.node with
  | CondCompare (left, _, right) ->
      check_arith_functions ctx tbl spans left;
      check_arith_functions ctx tbl spans right
  | CondContainsOp (_, op) | CondIn (op, _) ->
      check_operand_functions ctx tbl spans node.loc op
  | CondNot inner -> check_cond_functions ctx tbl spans inner
  | CondAnd (left, right) | CondOr (left, right) ->
      check_cond_functions ctx tbl spans left;
      check_cond_functions ctx tbl spans right
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
    ->
      ());
  ()

(** Every statement constructor of [Cabol_common.Ast.statement] is
    matched explicitly — no wildcard arm — and the match carries
    [[@warning "@8@9"]] so a new constructor (warning 8) or a new
    record field (warning 9; every record pattern names all its
    fields) is a compile-time error. Operand/condition carriers are
    walked: Move/MoveDisclosure (source node and destination),
    Add/Subtract (source node, destination, ON/NOT ON SIZE ERROR),
    Compute (expression, ON/NOT ON SIZE ERROR), If (condition,
    branches), Evaluate (WHEN values/conditions/ranges, WHEN OTHER),
    EvaluateMatching (CONSTR arms, WHEN OTHER), Perform (bounds,
    conditions, inline bodies of every variant), Set (index value),
    Search (WHEN conditions/bodies, single WHEN, AT END — the only
    AT END form in the AST), Call (USING params), Goback/Display
    (value), String (sources, delimiters)/Unstring (source,
    delimiters), InspectReplacing (search, replacement),
    ValidateSignatureThreshold (threshold operand), Assert
    (datum/continuing operands, nested AssertWithReason). The rest
    carry identifiers, literals and tags only and are enumerated as
    no-ops: MoveCorresponding, InspectStmt, RejectStmt,
    RejectTransactionStmt, AcceptStmt, ExitCircuitStmt,
    ExitPerformStmt, ContinueStmt, SetCondition, ValidateSignature,
    ValidateTimeAfter, ValidateTimeBefore, ValidateRangeEndAfter,
    and the identifier-only Assert arms. The AST has no
    ON/NOT ON OVERFLOW, ON EXCEPTION, INVALID KEY or NOT AT END
    statement forms, so there is nothing to walk for those. *)
let rec check_stmt_functions ctx tbl spans (stmt : statement node) : unit =
  let loc = stmt.loc in
  let op_at l o = check_operand_functions ctx tbl spans l o in
  let op o = op_at loc o in
  let arith a = check_arith_functions ctx tbl spans a in
  let cond c = check_cond_functions ctx tbl spans c in
  let stmts ss = List.iter (check_stmt_functions ctx tbl spans) ss in
  let value_or_condition = function
    | ValueCond o -> op o
    | Condition c -> check_cond_functions ctx tbl spans c
    | RangeCond (low, high) ->
        op low;
        op high
  in
  (match stmt.node with
  | MoveStmt (src, dest) ->
      op_at src.loc src.node;
      op dest
  | MoveDisclosureStmt (src, dest) ->
      op_at src.loc src.node;
      op dest
  | AddStmt { source; dest; disclosure = _; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; disclosure = _; on_size_error; not_on_size_error; _ }
    ->
      op_at source.loc source.node;
      op dest;
      (match on_size_error with Some ss -> stmts ss | None -> ());
      (match not_on_size_error with Some ss -> stmts ss | None -> ())
  | ComputeStmt { dest = _; extra_dests = _; expr; on_size_error; not_on_size_error; _ }
    ->
      arith expr;
      (match on_size_error with Some ss -> stmts ss | None -> ());
      (match not_on_size_error with Some ss -> stmts ss | None -> ())
  | IfStmt { condition; then_stmts; else_stmts; _ } ->
      cond condition;
      stmts then_stmts;
      (match else_stmts with Some ss -> stmts ss | None -> ())
  | EvaluateStmt { expr = _; when_clauses; when_other } ->
      List.iter
        (fun (vc, ss) ->
          value_or_condition vc.node;
          stmts ss)
        when_clauses;
      (match when_other with Some ss -> stmts ss | None -> ())
  | EvaluateMatchingStmt { scrutinee = _; arms; when_other } ->
      List.iter (fun arm -> stmts arm.arm_stmts) arms;
      (match when_other with Some ss -> stmts ss | None -> ())
  | PerformStmt perf -> (
      (match perf with
      | PerformParagraph _ -> ()
      | PerformThru { from_para = _; to_para = _ } -> ()
      | PerformVarying { varying = _; from; by; until; body } ->
          op_at from.loc from.node;
          op_at by.loc by.node;
          cond until;
          stmts body
      | PerformUntil { until; body } ->
          cond until;
          stmts body
      | PerformVaryingMap { key_var = _; value_var = _; map_name = _; body } ->
          stmts body
      | PerformTimes { count; body } ->
          op_at count.loc count.node;
          stmts body
      | PerformTestAfter inner -> (
          match inner with
          | PerformVarying { from; by; until; body; _ } ->
              op_at from.loc from.node;
              op_at by.loc by.node;
              cond until;
              stmts body
          | PerformUntil { until; body } ->
              cond until;
              stmts body
          | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
              stmts body
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ()))
      [@warning "@8@9"])
  | SetStmt set -> (
      (match set with
      | SetIndex (_, value) -> op value
      | SetCondition _ -> ())
      [@warning "@8@9"])
  | SearchStmt search -> (
      (match search with
      | SearchBasic { table_name = _; varying = _; at_end; when_clauses } ->
          List.iter
            (fun (c, ss) ->
              cond c;
              stmts ss)
            when_clauses;
          stmts at_end
      | SearchAll { table_name = _; at_end; when_clause = c, ss } ->
          cond c;
          stmts ss;
          stmts at_end)
      [@warning "@8@9"])
  | CallStmt { call_target; using_params; returning = _ } -> (
      (* LD-C4: a static CALL alias spelling is refused outright
         (named canonical). Unknown names keep today's behaviour
         (Midnight intrinsics, datum-schema family, and truly unknown
         names are diagnosed — or not — downstream). A dynamic target
         whose value is statically known (a WORKING-STORAGE item with
         an agreed VALUE literal that is never written, directly or
         through an 88-level SET or shared storage) is checked like a
         literal CALL; a genuinely runtime-valued target keeps the
         dynamic dispatch (whose retired-alias rows map to the canonical
         builtin, so no artifact faults). *)
      (match call_target with
      | CallLiteral name -> (
          match call_alias_target name with
          | Some canonical ->
              add_warning ctx loc "TYPE009"
                (Printf.sprintf
                   "CALL \"%s\" is not the canonical spelling; use CALL \
                    \"%s\""
                   name canonical)
          | None -> ())
      | CallIdentifier cid -> (
          match static_call_target_value ctx cid with
          | Some value -> (
              match call_alias_target value with
              | Some canonical ->
                  add_warning ctx loc "TYPE009"
                    (Printf.sprintf
                       "CALL %s holds \"%s\", which is not the canonical \
                        spelling; use CALL \"%s\""
                       cid value canonical)
              | None -> ())
          | None -> ()));
      List.iter op using_params)
  | GobackStmt (Some value) -> op value
  | GobackStmt None -> ()
  | DisplayStmt value -> op value
  | StringStmt { sources; target = _; string_pointer = _ } ->
      List.iter
        (fun (src, delim) ->
          op src;
          match delim with
          | Some (DelimitedBy d) -> op d
          | _ -> ())
        sources
  | UnstringStmt { source; delimiters; targets = _; unstring_pointer = _; tallying = _ }
    ->
      op source;
      List.iter op delimiters
  | InspectStmt { target = _; tallying = _; for_what = _ } -> ()
  | InspectReplacingStmt { target = _; replacing = _; search; replacement } ->
      op search;
      op replacement
  | ValidateStmt validate -> (
      (match validate with
      | ValidateSignature _ -> ()
      | ValidateSignatureThreshold
          { threshold_signers = _; threshold_present_flags = _; threshold_at_least }
        ->
          op threshold_at_least
      | ValidateTimeAfter _ -> ()
      | ValidateTimeBefore _ -> ()
      | ValidateRangeEndAfter _ -> ())
      [@warning "@8@9"])
  | AssertStmt assert_ -> (
      (match assert_ with
      | AssertWithReason (inner, _) ->
          check_stmt_functions ctx tbl spans { stmt with node = AssertStmt inner }
      | AssertOutputHasValue _ -> ()
      | AssertOutputAtScriptHash _ -> ()
      | AssertOutputDatumConstr (_, _, operands) -> List.iter op operands
      | AssertOutputHasDatum _ -> ()
      | AssertOutputDatumFrom (_, _, replacements) ->
          List.iter (fun r -> op r.replace_value) replacements
      | AssertOutputMatches _ -> ()
      | AssertMintedValue _ -> ()
      | AssertTxInputAtScriptHash _ -> ()
      | AssertContinuingOutput (_, _, clauses) ->
          List.iter
            ((function
              | ContinuingCount count -> op count
              | ContinuingDatumConstr (_, operands) -> List.iter op operands
              | ContinuingDatumFrom (_, replacements) ->
                  List.iter (fun r -> op r.replace_value) replacements
              | ContinuingValue (left, middle, right) ->
                  op left;
                  op middle;
                  op right)
            [@warning "@8@9"])
            clauses)
      [@warning "@8@9"])
  | MoveCorresponding _ -> ()
  | RejectStmt _ -> ()
  | RejectTransactionStmt { reject_reason = _; reject_code = _ } -> ()
  | AcceptStmt -> ()
  | ExitCircuitStmt -> ()
  | ExitPerformStmt -> ()
  | ExitPerformCycleStmt -> ()
  | ContinueStmt -> ()
  ) [@warning "@8@9"]

(** Check builtin FUNCTION arity/kinds. Midnight programs skip this:
    midnight_ir owns the Midnight intrinsics (MIDNIGHT-INTRINSIC-002). *)
let check_function_builtins ctx tbl program =
  if program.environment.node.compiler_target = MidnightZkirV1 then ()
  else begin
    let spans = program.function_call_spans in
    let rec walk_entry (entry : data_entry node) =
      (match entry.node with
      | DataDescription desc -> (
          match desc.value with
          | Some value -> check_operand_functions ctx tbl spans entry.loc value
          | None -> ())
      | ConditionName _ -> ());
      match entry.node with
      | DataDescription desc -> List.iter walk_entry desc.subordinates
      | ConditionName _ -> ()
    in
    let data = program.data.node in
    List.iter walk_entry data.working_storage;
    List.iter walk_entry data.ledger_storage;
    List.iter walk_entry data.witness_storage;
    List.iter
      (fun (_name, _loc, entries) -> List.iter walk_entry entries)
      data.linkage_records;
    List.iter
      (fun para ->
        List.iter
          (fun sentence ->
            List.iter (check_stmt_functions ctx tbl spans) sentence)
          para.node.sentences)
      program.procedure.node.paragraphs;
    List.iter
      (fun entry ->
        List.iter
          (fun sentence ->
            List.iter (check_stmt_functions ctx tbl spans) sentence)
          entry.node.entry_sentences)
      program.procedure.node.entry_points
  end

(** Type-check an entire program. Returns a list of warnings. *)
let check_program (program : program) : warning list =
  let ctx =
    {
      warnings = ref [];
      ws_static_values = collect_static_values program;
      ws_written = collect_written_program program;
    }
  in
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
  check_function_builtins ctx tbl program;
  List.rev !(ctx.warnings)
