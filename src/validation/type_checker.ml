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

  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error } ->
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

(* ── Builtin FUNCTION arity/kind checks (DEBT-RC-CABOL-BUILTIN-ARGS) ── *)

(** Argument kinds the UPLC layer consumes for a builtin FUNCTION
    position. KIntLit is an integer literal specifically: the
    VALUE-OF-OUTPUT/INPUT-ASSET index is matched syntactically by the
    lowering, so a numeric data item does not qualify. *)
type builtin_kind = KBool | KInt | KBytes | KData | KIntLit

type builtin_arity =
  | Fixed of int
  | Variadic_data
  | Flag_signer_pairs

type builtin_spec = { arity : builtin_arity; kinds : builtin_kind list }

let b1 k : builtin_spec = { arity = Fixed 1; kinds = [ k ] }

let b2 k1 k2 : builtin_spec = { arity = Fixed 2; kinds = [ k1; k2 ] }

let b3 k1 k2 k3 : builtin_spec =
  { arity = Fixed 3; kinds = [ k1; k2; k3 ] }

(** Canonical (hyphen) spellings of every builtin FUNCTION the Cardano
    lowering maps (Cabol_cps.Transform_expr). Underscore spellings and
    letter case are normalized before lookup. Midnight intrinsics are
    not listed here: midnight_ir owns them. *)
let builtin_function_table : (string * builtin_spec) list =
  let h1 = b1 KBytes in
  let h3 : builtin_spec = { arity = Fixed 3; kinds = [ KBytes; KBytes; KBytes ] } in
  let i2 : builtin_spec = { arity = Fixed 2; kinds = [ KInt; KInt ] } in
  let d1 = b1 KData in
  let b_elt k : builtin_spec = { arity = Fixed 1; kinds = [ k ] } in
  [ ("SHA-256", h1);
    ("SHA2-256", h1);
    ("SHA256", h1);
    ("SHA3-256", h1);
    ("BLAKE2B-256", h1);
    ("BLAKE2B-224", h1);
    ("KECCAK-256", h1);
    ("VERIFY-ED25519", h3);
    ("VERIFY-ED25519-SIGNATURE", h3);
    ("VERIFY-ECDSA-SECP256K1-SIGNATURE", h3);
    ("VERIFY-SCHNORR-SECP256K1-SIGNATURE", h3);
    ("APPEND-BYTESTRING", b2 KBytes KBytes);
    ("APPEND-BYTES", b2 KBytes KBytes);
    ("SLICE-BYTESTRING", b3 KInt KInt KBytes);
    ("SLICE-BYTES", b3 KInt KInt KBytes);
    ("LENGTH-BYTESTRING", h1);
    ("LENGTH-BYTES", h1);
    ("EQ-BYTESTRING", b2 KBytes KBytes);
    ("EQ-BYTES", b2 KBytes KBytes);
    ("EQUALS-BYTESTRING", b2 KBytes KBytes);
    ("EQUALS-BYTES", b2 KBytes KBytes);
    ("LT-BYTESTRING", b2 KBytes KBytes);
    ("LT-BYTES", b2 KBytes KBytes);
    ("LESS-THAN-BYTESTRING", b2 KBytes KBytes);
    ("LESS-THAN-BYTES", b2 KBytes KBytes);
    ("LE-BYTESTRING", b2 KBytes KBytes);
    ("LE-BYTES", b2 KBytes KBytes);
    ("LESS-THAN-EQUALS-BYTESTRING", b2 KBytes KBytes);
    ("LESS-THAN-EQUALS-BYTES", b2 KBytes KBytes);
    ("LESS-THAN-OR-EQUAL-BYTESTRING", b2 KBytes KBytes);
    ("LESS-THAN-OR-EQUAL-BYTES", b2 KBytes KBytes);
    ("LESS-THAN-EQUAL-BYTESTRING", b2 KBytes KBytes);
    ("LESS-THAN-EQUAL-BYTES", b2 KBytes KBytes);
    ("CONS-BYTESTRING", b2 KInt KBytes);
    ("CONS-BYTES", b2 KInt KBytes);
    ("INDEX-BYTESTRING", b2 KBytes KInt);
    ("INDEX-BYTES", b2 KBytes KInt);
    ("AND-BYTESTRING", b3 KBool KBytes KBytes);
    ("AND-BYTES", b3 KBool KBytes KBytes);
    ("OR-BYTESTRING", b3 KBool KBytes KBytes);
    ("OR-BYTES", b3 KBool KBytes KBytes);
    ("XOR-BYTESTRING", b3 KBool KBytes KBytes);
    ("XOR-BYTES", b3 KBool KBytes KBytes);
    ("COMPLEMENT-BYTESTRING", h1);
    ("COMPLEMENT-BYTES", h1);
    ("SHIFT-BYTESTRING", b2 KBytes KInt);
    ("SHIFT-BYTES", b2 KBytes KInt);
    ("ROTATE-BYTESTRING", b2 KBytes KInt);
    ("ROTATE-BYTES", b2 KBytes KInt);
    ("TEST-BIT-BYTESTRING", b2 KBytes KInt);
    ("TEST-BIT-BYTES", b2 KBytes KInt);
    ("WRITE-BIT-BYTESTRING", b3 KBytes KInt KBool);
    ("WRITE-BIT-BYTES", b3 KBytes KInt KBool);
    ("REPLICATE-BYTE", i2);
    ("BYTESTRING-AND", b3 KBool KBytes KBytes);
    ("BYTESTRING-OR", b3 KBool KBytes KBytes);
    ("BYTESTRING-XOR", b3 KBool KBytes KBytes);
    ("INTEGER-TO-BYTESTRING", b3 KBool KInt KInt);
    ("INTEGER-TO-BYTES", b3 KBool KInt KInt);
    ("BYTESTRING-TO-INTEGER", b2 KBool KBytes);
    ("BYTES-TO-INTEGER", b2 KBool KBytes);
    ("ADD-INTEGER", i2);
    ("SUBTRACT-INTEGER", i2);
    ("MULTIPLY-INTEGER", i2);
    ("DIVIDE-INTEGER", i2);
    ("QUOTIENT-INTEGER", i2);
    ("REMAINDER-INTEGER", i2);
    ("MOD-INTEGER", i2);
    ("EQ-INTEGER", i2);
    ("EQUALS-INTEGER", i2);
    ("LT-INTEGER", i2);
    ("LESS-THAN-INTEGER", i2);
    ("LE-INTEGER", i2);
    ("LESS-THAN-EQUALS-INTEGER", i2);
    ("LESS-THAN-OR-EQUAL-INTEGER", i2);
    ("LESS-THAN-EQUAL-INTEGER", i2);
    ("EQ-DATA", b2 KData KData);
    ("EQUALS-DATA", b2 KData KData);
    ("DATA-EQUALS", b2 KData KData);
    ("I-DATA", b_elt KInt);
    ("B-DATA", b_elt KBytes);
    ("LIST-DATA", { arity = Variadic_data; kinds = [ KData ] });
    ("CONSTR-DATA", b2 KInt KData);
    ("HEAD-LIST", d1);
    ("TAIL-LIST", d1);
    ("NULL-LIST", d1);
    ("UN-I-DATA", d1);
    ("UN-B-DATA", d1);
    ("SERIALISE-DATA", d1);
    ("SERIALIZE-DATA", d1);
    ("BLS12-381-G1-ADD", b2 KBytes KBytes);
    ("BLS12-381-G1-NEG", b_elt KBytes);
    ("BLS12-381-G1-SCALARMUL", b2 KInt KBytes);
    ("BLS12-381-G1-EQUAL", b2 KBytes KBytes);
    ("BLS12-381-G1-HASHTOGROUP", b2 KBytes KBytes);
    ("BLS12-381-G1-COMPRESS", b_elt KBytes);
    ("BLS12-381-G1-UNCOMPRESS", b_elt KBytes);
    ("BLS12-381-G2-ADD", b2 KBytes KBytes);
    ("BLS12-381-G2-NEG", b_elt KBytes);
    ("BLS12-381-G2-SCALARMUL", b2 KInt KBytes);
    ("BLS12-381-G2-EQUAL", b2 KBytes KBytes);
    ("BLS12-381-G2-HASHTOGROUP", b2 KBytes KBytes);
    ("BLS12-381-G2-COMPRESS", b_elt KBytes);
    ("BLS12-381-G2-UNCOMPRESS", b_elt KBytes);
    ("BLS12-381-MILLERLOOP", b2 KBytes KBytes);
    ("BLS12-381-MULMLRESULT", b2 KBytes KBytes);
    ("BLS12-381-FINALVERIFY", b2 KBytes KBytes);
    ("VALUE-PAID-TO-PUBKEY", b3 KData KData KData);
    ( "COUNT-SIGNATURES-IN",
      { arity = Flag_signer_pairs; kinds = [ KInt; KData ] } );
    ("VALUE-SPENT-OF-ASSET", b2 KData KData);
    ("COUNT-TX-INPUTS-AT-SCRIPT", d1);
    ("COUNT-TX-OUTPUTS-AT-SCRIPT", d1);
    ("SUM-INPUT-VALUE-AT-SCRIPT", b3 KData KData KData);
    ("SUM-OUTPUT-VALUE-AT-SCRIPT", b3 KData KData KData);
    ("SUM-OUTPUT-VALUE-AT-ADDRESS", b3 KData KData KData);
    ("SUM-INPUT-VALUE-AT-ADDRESS", b3 KData KData KData);
    ( "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST",
      b2 KData KInt );
    ( "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST",
      b2 KData KInt );
    ("TX-VALID-FROM", { arity = Fixed 0; kinds = [] });
    ("TX-VALID-TO", { arity = Fixed 0; kinds = [] });
    ("VALUE-OF-OUTPUT-ASSET", b3 KIntLit KData KData);
    ("VALUE-OF-INPUT-ASSET", b3 KIntLit KData KData);
    ("VALUE-OF-MINT-ASSET", b2 KData KData) ]

let supported_function_names : string list =
  List.sort String.compare (List.map fst builtin_function_table)

let kind_name = function
  | KBool -> "a Boolean"
  | KInt -> "an integer"
  | KBytes -> "a bytestring"
  | KData -> "Data"
  | KIntLit -> "an integer literal"

let normalise_function_name name =
  String.map
    (fun c -> if c = '_' then '-' else c)
    (String.uppercase_ascii name)

(** How an argument operand reads. [None] means the checker cannot
    classify it (an unknown identifier or a nested FUNCTION call): the
    kind check skips it and other diagnostics own it. *)
let classify_operand tbl op : string option =
  match op with
  | OpBool _ -> Some "a Boolean literal"
  | OpInteger _ -> Some "an integer literal"
  | OpLiteral _ -> Some "a string literal"
  | OpArrayAccess (id, _) ->
      Some (Printf.sprintf "a Data array element of %s" id)
  | OpQualifiedArray (field, _, _) ->
      Some (Printf.sprintf "a Data array element of %s" field)
  | OpIdentifier id -> (
      match lookup tbl id with
      | Some Numeric -> Some (Printf.sprintf "numeric data item %s" id)
      | Some Alphanumeric ->
          Some (Printf.sprintf "alphanumeric data item %s" id)
      | Some RawData -> Some (Printf.sprintf "raw Data item %s" id)
      | Some Group -> Some (Printf.sprintf "group item %s" id)
      | Some Condition | None -> None)
  | OpQualified (field, _) -> (
      match lookup tbl field with
      | Some Numeric -> Some (Printf.sprintf "numeric field %s" field)
      | Some Alphanumeric ->
          Some (Printf.sprintf "alphanumeric field %s" field)
      | Some RawData -> Some (Printf.sprintf "raw Data field %s" field)
      | Some Group -> Some (Printf.sprintf "group field %s" field)
      | Some Condition | None -> None)
  | OpQualifiedMulti (field, _) -> (
      match lookup tbl field with
      | Some Numeric -> Some (Printf.sprintf "numeric field %s" field)
      | Some Alphanumeric ->
          Some (Printf.sprintf "alphanumeric field %s" field)
      | Some RawData -> Some (Printf.sprintf "raw Data field %s" field)
      | Some Group -> Some (Printf.sprintf "group field %s" field)
      | Some Condition | None -> None)
  | OpFunctionCall _ -> None

(** Byte-compatible identifiers. The lowering passes alphanumeric items
    and quoted strings through as raw bytestrings, and unwraps linkage
    bytes-shaped fields (PIC X, including USAGE BYTE-STRING / DATA
    pictures) with UnBData, so every Data-compatible class is admissible
    here; numerics, integers, Booleans and groups fault in a bytestring
    slot and refuse. Mirrors [prepare_native_args]/[find_pic]. *)
let byte_compatible tbl name =
  match lookup tbl name with
  | Some Alphanumeric | Some RawData -> true
  | Some Numeric | Some Group -> false
  | Some Condition | None -> false

let kind_matches tbl kind op =
  match kind, op with
  | KBool, OpBool _ -> true
  | KBool, _ -> false
  | KInt, OpInteger _ -> true
  | KInt, OpIdentifier id -> lookup tbl id = Some Numeric
  | KInt, (OpQualified (field, _) | OpQualifiedMulti (field, _)) ->
      lookup tbl field = Some Numeric
  | KInt, (OpArrayAccess _ | OpQualifiedArray _) -> true
      (* Array elements read as Data; the lowering passes them through,
         so they are admissible here even though no unwrap applies. *)
  | KInt, _ -> false
  | KBytes, OpLiteral _ -> true
  | KBytes, OpIdentifier id -> byte_compatible tbl id
  | KBytes, (OpQualified (field, _) | OpQualifiedMulti (field, _)) ->
      byte_compatible tbl field
  | KBytes, (OpArrayAccess _ | OpQualifiedArray _) -> true
  | KBytes, _ -> false
  | KData, OpBool _ -> false
  | KData, _ -> true
  | KIntLit, OpInteger _ -> true
  | KIntLit, _ -> false

let check_function_call ctx tbl loc fname args =
  let norm = normalise_function_name fname in
  match List.assoc_opt norm builtin_function_table with
  | None ->
      add_warning ctx loc "TYPE008"
        (Printf.sprintf
           "FUNCTION %s is not mapped by this compiler (no UPLC builtin \
            implements it); supported FUNCTION names: %s"
           fname
           (String.concat ", " supported_function_names))
  | Some spec -> (
      let arity_ok, arity_message =
        match spec.arity with
        | Fixed n when List.length args <> n ->
            ( false,
              Printf.sprintf "FUNCTION %s expects %d argument(s), but found %d"
                fname n (List.length args) )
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
        List.iteri
          (fun i arg ->
            if classify_operand tbl arg <> None
               && not (kind_matches tbl (expected_kind i) arg)
            then
              add_warning ctx loc "TYPE007"
                (Printf.sprintf
                   "FUNCTION %s: argument %d must be %s, but found %s" fname
                   (i + 1)
                   (kind_name (expected_kind i))
                   (Option.get (classify_operand tbl arg))))
          args)

let rec check_operand_functions ctx tbl loc = function
  | OpFunctionCall (fname, args) ->
      check_function_call ctx tbl loc fname args;
      List.iter (check_operand_functions ctx tbl loc) args
  | OpArrayAccess (_, idxs) ->
      List.iter (check_operand_functions ctx tbl loc) idxs
  | OpQualifiedArray (_, _, idxs) ->
      List.iter (check_operand_functions ctx tbl loc) idxs
  | _ -> ()

let rec check_arith_functions ctx tbl (node : arithmetic_expr node) =
  (match node.node with
  | AEOperand op -> check_operand_functions ctx tbl node.loc op
  | AEBinary (left, _, right) ->
      check_arith_functions ctx tbl left;
      check_arith_functions ctx tbl right
  | AELengthOf _ -> ());
  ()

let rec check_cond_functions ctx tbl (node : condition node) =
  (match node.node with
  | CondCompare (left, _, right) ->
      check_arith_functions ctx tbl left;
      check_arith_functions ctx tbl right
  | CondContainsOp (_, op) | CondIn (op, _) ->
      check_operand_functions ctx tbl node.loc op
  | CondNot inner | CondAnd (inner, _) | CondOr (inner, _) ->
      check_cond_functions ctx tbl inner
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
    ->
      ());
  ()

let rec check_stmt_functions ctx tbl (stmt : statement node) : unit =
  let loc = stmt.loc in
  let op_at l o = check_operand_functions ctx tbl l o in
  let op o = op_at loc o in
  let arith a = check_arith_functions ctx tbl a in
  let cond c = check_cond_functions ctx tbl c in
  let stmts ss = List.iter (check_stmt_functions ctx tbl) ss in
  let value_or_condition = function
    | ValueCond o -> op o
    | Condition c -> check_cond_functions ctx tbl c
    | RangeCond (low, high) ->
        op low;
        op high
  in
  match stmt.node with
  | MoveStmt (src, dest) ->
      op_at src.loc src.node;
      op dest
  | MoveDisclosureStmt (src, dest) ->
      op_at src.loc src.node;
      op dest
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      op_at source.loc source.node;
      op dest;
      (match on_size_error with Some ss -> stmts ss | None -> ());
      (match not_on_size_error with Some ss -> stmts ss | None -> ())
  | ComputeStmt { dest = _; expr; on_size_error; _ } ->
      arith expr;
      (match on_size_error with Some ss -> stmts ss | None -> ())
  | IfStmt { condition; then_stmts; else_stmts; _ } ->
      cond condition;
      stmts then_stmts;
      (match else_stmts with Some ss -> stmts ss | None -> ())
  | EvaluateStmt { expr = _; when_clauses; when_other; _ } ->
      List.iter
        (fun (vc, ss) ->
          value_or_condition vc.node;
          stmts ss)
        when_clauses;
      (match when_other with Some ss -> stmts ss | None -> ())
  | EvaluateMatchingStmt { scrutinee = _; arms; when_other; _ } ->
      List.iter (fun arm -> stmts arm.arm_stmts) arms;
      (match when_other with Some ss -> stmts ss | None -> ())
  | PerformStmt perf -> (
      match perf with
      | PerformParagraph _ | PerformThru _ -> ()
      | PerformVarying { from; by; until; body; _ } ->
          op_at from.loc from.node;
          op_at by.loc by.node;
          cond until;
          stmts body
      | PerformUntil { until; body; _ } ->
          cond until;
          stmts body
      | PerformVaryingMap { body; _ } -> stmts body)
  | SetStmt (SetIndex (_, value)) -> op value
  | SetStmt (SetCondition _) -> ()
  | SearchStmt (SearchBasic { when_clauses; at_end; _ }) ->
      List.iter
        (fun (c, ss) ->
          cond c;
          stmts ss)
        when_clauses;
      stmts at_end
  | SearchStmt (SearchAll { when_clause = c, ss; at_end; _ }) ->
      cond c;
      stmts ss;
      stmts at_end
  | CallStmt call ->
      List.iter op call.using_params;
      ()
  | GobackStmt (Some value) -> op value
  | GobackStmt None -> ()
  | DisplayStmt value -> op value
  | StringStmt s ->
      List.iter
        (fun (src, delim) ->
          op src;
          match delim with
          | Some (DelimitedBy d) -> op d
          | _ -> ())
        s.sources
  | UnstringStmt u ->
      op u.source;
      List.iter op u.delimiters
  | InspectReplacingStmt { search; replacement; _ } ->
      op search;
      op replacement
  | ValidateStmt (ValidateSignatureThreshold { threshold_at_least; _ }) ->
      op threshold_at_least
  | ValidateStmt _ -> ()
  | AssertStmt (AssertOutputDatumConstr (_, _, operands)) ->
      List.iter op operands
  | AssertStmt (AssertWithReason (inner, _)) ->
      check_stmt_functions ctx tbl { stmt with node = AssertStmt inner }
  | AssertStmt (AssertOutputDatumFrom (_, _, replacements)) ->
      List.iter (fun r -> op r.replace_value) replacements
  | AssertStmt (AssertContinuingOutput (_, _, clauses)) ->
      List.iter
        (function
          | ContinuingCount count -> op count
          | ContinuingDatumConstr (_, operands) -> List.iter op operands
          | ContinuingDatumFrom (_, replacements) ->
              List.iter (fun r -> op r.replace_value) replacements
          | ContinuingValue (left, middle, right) ->
              op left;
              op middle;
              op right)
        clauses
  | AssertStmt _ -> ()
  | _ -> ()

(** Check builtin FUNCTION arity/kinds. Midnight programs skip this:
    midnight_ir owns the Midnight intrinsics (MIDNIGHT-INTRINSIC-002). *)
let check_function_builtins ctx tbl program =
  if program.environment.node.compiler_target = MidnightZkirV1 then ()
  else begin
    let rec walk_entry (entry : data_entry node) =
      (match entry.node with
      | DataDescription desc -> (
          match desc.value with
          | Some value -> check_operand_functions ctx tbl entry.loc value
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
          (fun sentence -> List.iter (check_stmt_functions ctx tbl) sentence)
          para.node.sentences)
      program.procedure.node.paragraphs;
    List.iter
      (fun entry ->
        List.iter
          (fun sentence -> List.iter (check_stmt_functions ctx tbl) sentence)
          entry.node.entry_sentences)
      program.procedure.node.entry_points
  end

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
  check_function_builtins ctx tbl program;
  List.rev !(ctx.warnings)
