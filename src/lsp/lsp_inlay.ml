(** Inlay-hint provider (P3 + broadening).

    Shows the PIC clause of each identifier operand in the
    procedure division as a type annotation, e.g.

      MOVE 7 TO NUMS  →  MOVE 7 TO NUMS : 9(5) OCCURS 5
      IF PAYMENT < TOTAL-PRICE → IF PAYMENT : 9(10) < TOTAL-PRICE : 9(10)

    Coverage walks:
    - MOVE, ADD, SUBTRACT, COMPUTE statements (assignment targets
      and arithmetic sources).
    - IF and EVALUATE conditions (CondCompare arithmetic operands,
      CondIdentifier names).
    - PERFORM bodies / SEARCH bodies (recursive).
    - INSPECT TALLYING / REPLACING targets.
    - CALL arguments.
    - Qualified / array / function-call operands are extracted by
      their base identifier (the field name, the array name, etc.) —
      one hint at the end of the whole operand loc.

    Reserved for follow-ups: encoding annotation
    (PlutusData / ChurchEncoded) at level-01 binders, FIELD-INDEX
    positional hints. *)

open Cabol_common
open Lsp.Types

(* ── PIC lookup ─────────────────────────────────────────────────── *)

(** Walk the data division and produce a name → "PIC string" lookup.
    OCCURS information is folded in so the user sees the full
    storage layout, not just the scalar type. *)
let build_pic_lookup (prog : Ast.program) =
  let tbl = Hashtbl.create 64 in
  let render_pic (d : Ast.data_description) =
    let base =
      match d.picture with
      | Some s -> s
      | None ->
        (* Group items with no PIC: synthesize a hint from
           subordinate count. Useful for record-shaped LINKAGE
           bindings. *)
        Printf.sprintf "group of %d" (List.length d.subordinates)
    in
    let occurs =
      match d.occurs with
      | Some (n, _) -> Printf.sprintf " OCCURS %d" n
      | None -> ""
    in
    base ^ occurs
  in
  let rec walk entries =
    List.iter (fun (entry : Ast.data_entry Ast.node) ->
      match entry.node with
      | Ast.DataDescription d ->
        Hashtbl.replace tbl d.name (render_pic d);
        walk d.subordinates
      | Ast.ConditionName _ -> ()
    ) entries
  in
  walk prog.data.node.working_storage;
  List.iter (fun (_, _, entries) -> walk entries) prog.data.node.linkage_records;
  tbl

(* ── Operand-position collection ────────────────────────────────── *)

(** Extract the "base" identifier from an operand. For composite
    operands (qualified, array, function-call) we return the field
    name — that's what the hint applies to. Returns [None] for
    literals / numeric constants / function calls (functions
    aren't PIC-typed). *)
let base_identifier = function
  | Ast.OpIdentifier id -> Some id
  | Ast.OpQualified (field, _) -> Some field
  | Ast.OpQualifiedMulti (field, _) -> Some field
  | Ast.OpArrayAccess (arr, _) -> Some arr
  | Ast.OpQualifiedArray (field, _, _) -> Some field
  | Ast.OpFunctionCall _ -> None
  | Ast.OpLiteral _ | Ast.OpInteger _ | Ast.OpBool _ | Ast.OpDecimal _ -> None

(** Walk the procedure division collecting [(name, loc)] entries
    for every operand-shaped reference we can attach a hint to.
    Walks recursively into nested control flow (IF / EVALUATE /
    PERFORM / SEARCH bodies). *)
let collect_operand_uses (prog : Ast.program) =
  let acc = ref [] in
  let push name loc = acc := (name, loc) :: !acc in
  let push_opt name_opt loc =
    match name_opt with
    | Some name -> push name loc
    | None -> ()
  in
  let on_node (op_node : Ast.operand Ast.node) =
    push_opt (base_identifier op_node.node) op_node.loc
  in
  let on_operand fallback_loc op = push_opt (base_identifier op) fallback_loc in
  let rec on_arith (e : Ast.arithmetic_expr Ast.node) =
    match e.node with
    | Ast.AEOperand op -> on_operand e.loc op
    | Ast.AEBinary (l, _, r) -> on_arith l; on_arith r
    | Ast.AELengthOf id -> push id e.loc
  in
  let rec on_cond (cond : Ast.condition Ast.node) =
    match cond.node with
    | Ast.CondCompare (l, _, r) -> on_arith l; on_arith r
    | Ast.CondIdentifier (id, _) -> push id cond.loc
    | Ast.CondQualified (_, field, _) -> push field cond.loc
    | Ast.CondContains (list, item) ->
      push list cond.loc; push item cond.loc
    | Ast.CondContainsOp (list, op) ->
      push list cond.loc; on_operand cond.loc op
    | Ast.CondIn (op, arr) ->
      on_operand cond.loc op; push arr cond.loc
    | Ast.CondNot c -> on_cond c
    | Ast.CondAnd (a, b) | Ast.CondOr (a, b) -> on_cond a; on_cond b
    | Ast.CondTrue | Ast.CondFalse -> ()
  in
  let rec on_stmt (stmt : Ast.statement Ast.node) =
    match stmt.node with
    | Ast.MoveStmt (src, dst) ->
      on_node src;
      on_operand stmt.loc dst
    | Ast.MoveCorresponding (src, dst, _disclosure) ->
      push src stmt.loc; push dst stmt.loc
    | Ast.AddStmt s ->
      on_node s.source;
      on_operand stmt.loc s.dest;
      Option.iter (List.iter on_stmt) s.on_size_error;
      Option.iter (List.iter on_stmt) s.not_on_size_error
    | Ast.SubtractStmt s ->
      on_node s.source;
      on_operand stmt.loc s.dest;
      Option.iter (List.iter on_stmt) s.on_size_error;
      Option.iter (List.iter on_stmt) s.not_on_size_error
    | Ast.ComputeStmt s ->
      push s.dest stmt.loc;
      on_arith s.expr;
      Option.iter (List.iter on_stmt) s.on_size_error;
      Option.iter (List.iter on_stmt) s.not_on_size_error
    | Ast.IfStmt s ->
      on_cond s.condition;
      List.iter on_stmt s.then_stmts;
      Option.iter (List.iter on_stmt) s.else_stmts
    | Ast.EvaluateStmt s ->
      (* The EVALUATE subject is an identifier name (no loc of its
         own); we use the stmt loc as a coarse anchor. *)
      push s.expr stmt.loc;
      List.iter (fun (vc, stmts) ->
        (match vc.Ast.node with
         | Ast.ValueCond op -> on_operand vc.Ast.loc op
         | Ast.Condition c -> on_cond c
         | Ast.RangeCond (lo, hi) ->
           on_operand vc.Ast.loc lo;
           on_operand vc.Ast.loc hi);
        List.iter on_stmt stmts
      ) s.when_clauses;
      Option.iter (List.iter on_stmt) s.when_other
    | Ast.PerformStmt p ->
      (match p with
       | Ast.PerformVarying v ->
         push v.varying stmt.loc;
         on_operand stmt.loc v.from.node;
         on_operand stmt.loc v.by.node;
         on_cond v.until;
         List.iter on_stmt v.body
       | Ast.PerformUntil u ->
         on_cond u.until;
         List.iter on_stmt u.body
       | Ast.PerformTimes t ->
         (* Lane 44 r7 (G1): the count is a read like FROM/BY. *)
         on_operand stmt.loc t.count.node;
         List.iter on_stmt t.body
       | Ast.PerformTestAfter inner -> (
         (* Lane 44 r7 (G1): the wrapper is transparent. *)
         match inner with
         | Ast.PerformVarying v ->
           push v.varying stmt.loc;
           on_operand stmt.loc v.from.node;
           on_operand stmt.loc v.by.node;
           on_cond v.until;
           List.iter on_stmt v.body
         | Ast.PerformUntil u ->
           on_cond u.until;
           List.iter on_stmt u.body
         | Ast.PerformVaryingMap _ -> ()
         | Ast.PerformTimes t ->
           on_operand stmt.loc t.count.node;
           List.iter on_stmt t.body
         | Ast.PerformTestAfter _ | Ast.PerformParagraph _
         | Ast.PerformThru _ ->
           ())
       | _ -> ())
    | Ast.InspectStmt s ->
      push s.target stmt.loc;
      push s.tallying stmt.loc;
      (match s.for_what with
       | Ast.InspectIdentifier id -> push id stmt.loc
       | Ast.InspectAnyAsset id -> push id stmt.loc
       | Ast.InspectAll id -> push id stmt.loc)
    | Ast.InspectReplacingStmt s ->
      push s.target stmt.loc;
      on_operand stmt.loc s.search;
      on_operand stmt.loc s.replacement
    | Ast.SearchStmt _ ->
      (* Search has a complex body; the AST's nested operand locs
         aren't preserved well enough for useful hints here. *)
      ()
    | Ast.CallStmt c ->
      List.iter (on_operand stmt.loc) c.using_params;
      Option.iter (fun id -> push id stmt.loc) c.returning
    | Ast.GobackStmt (Some op) -> on_operand stmt.loc op
    | _ -> ()
  in
  List.iter (fun (para : Ast.paragraph Ast.node) ->
    List.iter (List.iter on_stmt) para.node.sentences
  ) prog.procedure.node.paragraphs;
  List.rev !acc

(* ── Public API ─────────────────────────────────────────────────── *)

(** Byte column -> UTF-16 column when [content_opt] is given;
    legacy byte passthrough otherwise. *)
let u16_col content_opt line0 byte_col =
  match content_opt with
  | None -> byte_col
  | Some c ->
      Lsp_protocol.utf16_col_of_utf8_byte_col
        (Lsp_protocol.line_at c line0) byte_col

let in_range_c content_opt (range : Range.t) (loc : Ast.loc) =
  let after_start =
    loc.line_start - 1 > range.start.line
    || (loc.line_start - 1 = range.start.line
        && u16_col content_opt (loc.line_start - 1) loc.col_start
           >= range.start.character)
  in
  let before_end =
    loc.line_end - 1 < range.end_.line
    || (loc.line_end - 1 = range.end_.line
        && u16_col content_opt (loc.line_end - 1) loc.col_end
           <= range.end_.character)
  in
  after_start && before_end

let in_range range loc = in_range_c None range loc

(* ── FIELD-INDEX hints at LINKAGE sub-fields ─────────────────────── *)

(** Each direct subordinate of a LINKAGE group maps to a positional
    index in that group's Constr (the V3 codegen emits UnConstrData
    → SndPair → TailList^N → HeadList for it). Nested ScriptContext
    records get the same treatment at every group: ScriptContext
    05s are fields 0 TxInfo / 1 Redeemer / 2 ScriptInfo; children
    of those groups are fields of those Constrs.

    When the source carries an explicit [FIELD-INDEX N] clause, that
    overrides the positional default. We surface BOTH cases:

      05 BLOCK-NUMBER         PIC 9(10).        [idx 0]
      05 CURRENT-DIFFICULTY   PIC 9(2).         [idx 1]
      05 MINT FIELD-INDEX 4   ...                [FIELD-INDEX 4]

    Helps the reader correlate source layout with the codegen
    chain visible in the UPLC view. *)
let field_index_hints_c content_opt (prog : Ast.program) range =
  let acc = ref [] in
  let rec walk entries =
    let pos = ref 0 in
    List.iter (fun (entry : Ast.data_entry Ast.node) ->
      match entry.node with
      | Ast.DataDescription d ->
        if in_range_c content_opt range entry.loc then begin
          let label =
            match d.field_index with
            | Some n -> Printf.sprintf " [FIELD-INDEX %d]" n
            | None -> Printf.sprintf " [idx %d]" !pos
          in
          let p =
            Position.create
              ~line:(entry.loc.line_start - 1)
              ~character:
                (u16_col content_opt (entry.loc.line_start - 1)
                   (entry.loc.col_start + String.length d.name))
          in
          acc := InlayHint.create
                   ~position:p
                   ~label:(`String label)
                   ~paddingLeft:true
                   ~kind:InlayHintKind.Parameter ()
                 :: !acc
        end;
        incr pos;
        walk d.subordinates
      | Ast.ConditionName _ -> ()
    ) entries
  in
  List.iter (fun (_name, _loc, entries) -> walk entries)
    prog.data.node.linkage_records;
  List.rev !acc

(* ── Encoding hints at level-01 binders ─────────────────────────── *)

(** The lowering classifies every top-level identifier as
    either [PlutusData] (the ScriptContext 01 and its Constr-field
    groups — the V3 preamble destructures them out of [ctx]) or
    [ChurchEncoded] (WS level-01 names — initialised inline as
    nested pairs). The rule is fully determined by the data
    division, so we don't need to run the lowering to surface
    it. *)

(** Hint emitted at the IDENTIFIER's loc. The level-01 IDENTIFIER
    loc points at the name itself thanks to the parser fix in
    GAP-L10 (parser.mly uses `$startpos(name)`), so the hint lands
    just past the closing of the record name. *)
let encoding_hints_c content_opt (prog : Ast.program) range =
  let ws_hints =
    List.filter_map (fun (entry : Ast.data_entry Ast.node) ->
      if not (in_range_c content_opt range entry.loc) then None
      else
        match entry.node with
        | Ast.DataDescription d
          when d.level = Ast.Level01 ->
          let pos =
            Position.create
              ~line:(entry.loc.Ast.line_start - 1)
              ~character:
                (u16_col content_opt (entry.loc.Ast.line_start - 1)
                   (entry.loc.Ast.col_start + String.length d.name))
          in
          Some (InlayHint.create
                  ~position:pos
                  ~label:(`String " [ChurchEncoded]")
                  ~paddingLeft:true
                  ~kind:InlayHintKind.Type ())
        | _ -> None
    ) prog.data.node.working_storage
  in
  let skip =
    List.filter_map
      (function
        | Ast.SelectReferenceInput (n, _, _) -> Some n
        | _ -> None)
      prog.environment.node.reference_inputs
  in
  let pieces =
    Cabol_common.Linkage_role.of_records ~skip prog.data.node.linkage_records
  in
  let linkage_records =
    Cabol_common.Linkage_role.explode_field_roots prog.data.node.linkage_records
      pieces
  in
  let seen = Hashtbl.create 8 in
  let linkage_hints =
    List.filter_map (fun (name, (loc : Ast.loc), _entries) ->
      let key = String.uppercase_ascii name in
      if Hashtbl.mem seen key then None
      else if not (in_range_c content_opt range loc) then None
      else begin
        Hashtbl.add seen key ();
        let pos =
          Position.create
            ~line:(loc.line_start - 1)
            ~character:
              (u16_col content_opt (loc.line_start - 1)
                 (loc.col_start + String.length name))
        in
        Some (InlayHint.create
                ~position:pos
                ~label:(`String " [PlutusData]")
                ~paddingLeft:true
                ~kind:InlayHintKind.Type ())
      end)
      linkage_records
  in
  ws_hints @ linkage_hints

(** Build inlay hints for the requested [range] of [prog].
    [settings] turns each hint class on or off independently. *)
let hints_for_range_c ?(content_opt : string option) ?(settings=Lsp_settings.defaults) prog range =
  let pic_lookup = build_pic_lookup prog in
  let uses = collect_operand_uses prog in
  let use_hints =
    if not settings.Lsp_settings.inlay_pic then []
    else
      List.filter_map (fun (id, loc) ->
        if not (in_range_c content_opt range loc) then None
        else
          match Hashtbl.find_opt pic_lookup id with
          | None -> None
          | Some pic ->
            let pos =
              Position.create
                ~line:(loc.Ast.line_end - 1)
                ~character:
                  (u16_col content_opt (loc.Ast.line_end - 1) loc.Ast.col_end)
            in
            Some (InlayHint.create
                    ~position:pos
                    ~label:(`String (": " ^ pic))
                    ~paddingLeft:true
                    ~kind:InlayHintKind.Type ())
      ) uses
  in
  let enc_hints =
    if settings.inlay_encoding then encoding_hints_c content_opt prog range else []
  in
  let idx_hints =
    if settings.inlay_field_index then field_index_hints_c content_opt prog range else []
  in
  use_hints @ enc_hints @ idx_hints

let hints_for_range ?settings prog range =
  hints_for_range_c ?settings prog range

(** Content-aware form: hint positions and the requested-range test
    use UTF-16 code-unit columns against [content]. *)
let hints_for_range_in_content ?settings content prog range =
  hints_for_range_c ?content_opt:(Some content) ?settings prog range

let field_index_hints prog range = field_index_hints_c None prog range
let encoding_hints prog range = encoding_hints_c None prog range
