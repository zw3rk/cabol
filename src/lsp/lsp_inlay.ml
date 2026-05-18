(** Inlay-hint provider (P3 in the LSP roadmap).

    First pass: shows the PIC clause of each top-level identifier
    operand in the procedure division as an inlay annotation, e.g.

      MOVE 7 TO NUMS  →  MOVE 7 TO NUMS [9(5) OCCURS 5]

    Qualified / array operands are deferred — they need
    per-sub-identifier locs which the AST doesn't carry. Encoding
    annotations and FIELD-INDEX hints are also deferred. *)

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

(** [(name, loc)] for every top-level [OpIdentifier] reference we
    can attach a hint to. Stays simple: skips qualified /
    array-access / function-call operands — those need
    per-sub-identifier locs the AST doesn't preserve, and emitting
    a single hint for the whole composite expression is more noise
    than signal. *)
let collect_operand_uses (prog : Ast.program) =
  let acc = ref [] in
  let on_node (op_node : Ast.operand Ast.node) =
    match op_node.node with
    | Ast.OpIdentifier id -> acc := (id, op_node.loc) :: !acc
    | _ -> ()
  in
  let on_operand loc op =
    match op with
    | Ast.OpIdentifier id -> acc := (id, loc) :: !acc
    | _ -> ()
  in
  let rec on_stmt (stmt : Ast.statement Ast.node) =
    match stmt.node with
    | Ast.MoveStmt (src, dst) ->
      on_node src;
      on_operand stmt.loc dst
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
    | Ast.ComputeStmt _ ->
      (* dest is identifier, expr is an arithmetic tree — coarse
         operands not worth wiring at this stage. *)
      ()
    | Ast.IfStmt s ->
      List.iter on_stmt s.then_stmts;
      Option.iter (List.iter on_stmt) s.else_stmts
    | Ast.EvaluateStmt s ->
      List.iter (fun (_, stmts) -> List.iter on_stmt stmts) s.when_clauses;
      Option.iter (List.iter on_stmt) s.when_other
    | Ast.PerformStmt p ->
      (match p with
       | Ast.PerformVarying v -> List.iter on_stmt v.body
       | Ast.PerformUntil u -> List.iter on_stmt u.body
       | _ -> ())
    | _ -> ()
  in
  List.iter (fun (para : Ast.paragraph Ast.node) ->
    List.iter (List.iter on_stmt) para.node.sentences
  ) prog.procedure.node.paragraphs;
  List.rev !acc

(* ── Public API ─────────────────────────────────────────────────── *)

let in_range (range : Range.t) (loc : Ast.loc) =
  let after_start =
    loc.line_start - 1 > range.start.line
    || (loc.line_start - 1 = range.start.line
        && loc.col_start >= range.start.character)
  in
  let before_end =
    loc.line_end - 1 < range.end_.line
    || (loc.line_end - 1 = range.end_.line
        && loc.col_end <= range.end_.character)
  in
  after_start && before_end

(** Build inlay hints for the requested [range] of [prog]. *)
let hints_for_range prog range =
  let pic_lookup = build_pic_lookup prog in
  let uses = collect_operand_uses prog in
  List.filter_map (fun (id, loc) ->
    if not (in_range range loc) then None
    else
      match Hashtbl.find_opt pic_lookup id with
      | None -> None
      | Some pic ->
        let pos =
          Position.create
            ~line:(loc.Ast.line_end - 1)
            ~character:loc.Ast.col_end
        in
        Some (InlayHint.create
                ~position:pos
                ~label:(`String (": " ^ pic))
                ~paddingLeft:true
                ~kind:InlayHintKind.Type ())
  ) uses
