(** Enhanced span tree with proper hierarchical tracking and debug visualization *)

open Cabol_common

type position = {
  line: int;
  column: int;
}

type span_type =
  | Program
  | Expression of string  (* Expression type, e.g., "COMPUTE", "application" *)
  | Variable of string    (* Variable name *)
  | Constant of string    (* Constant value *)
  | Operator of string    (* Operator/builtin name *)
  | Bracket of string     (* "[" or "]" *)

(** Classification of [source_loc]:

    - [LocDecl]: the loc came from looking up a source-level name's
      DECLARATION line (e.g. [Var "FORTUNA-REDEEMER"] mapped to the
      level-01 declaration). It's a sensible fallback when nothing
      better is around, but a sibling use-site loc should override it.
    - [LocUseSite]: the loc came from a CPS-minted synthetic name
      whose [fresh_var_locs] entry records the USE site of the
      generating statement. Always prefer these.
    - [LocStructural]: the loc was filled in by [propagate_locations]
      from a descendant or ancestor. Propagation can still override. *)
type loc_kind = LocDecl | LocUseSite | LocStructural

type span = {
  id: int;                           (* Unique identifier for debugging *)
  mutable start_pos: position;
  mutable end_pos: position;
  mutable source_loc: Ast.loc option;
  mutable loc_kind: loc_kind;
  (* Mutable so [propagate_locations] can fill structural / synthetic
     spans (Expression "lambda", "application", ...) by inheriting
     from located descendants. The printer in [span_final_complete]
     attaches locations to named [Variable] / [Operator] spans only;
     the inheritance pass closes the gap. *)
  span_type: span_type;
  mutable children: span list;
  mutable parent: span option;
}

(* Global counter for span IDs *)
let span_counter = ref 0

let reset_span_counter () = span_counter := 0

let create_span ?(source_loc=None) ?(loc_kind=LocStructural) span_type start_pos =
  incr span_counter;
  {
    id = !span_counter;
    start_pos;
    end_pos = start_pos;  (* Will be updated when span ends *)
    source_loc;
    loc_kind;
    span_type;
    children = [];
    parent = None;
  }

let add_child ~parent ~child =
  parent.children <- parent.children @ [child];
  child.parent <- Some parent

let position_to_string pos =
  Printf.sprintf "%d:%d" pos.line pos.column

let span_type_to_string = function
  | Program -> "Program"
  | Expression desc -> Printf.sprintf "Expression(%s)" desc
  | Variable name -> Printf.sprintf "Variable(%s)" name
  | Constant value -> Printf.sprintf "Constant(%s)" value
  | Operator name -> Printf.sprintf "Operator(%s)" name
  | Bracket b -> Printf.sprintf "Bracket(%s)" b

(* Pretty print the span tree with indentation *)
let rec pp_span_tree ?(indent=0) span =
  let indent_str = String.make (indent * 2) ' ' in
  let loc_str = match span.source_loc with
    | None -> "no-loc"
    | Some loc -> 
        Printf.sprintf "%s:%d:%d-%d:%d" 
          loc.filename loc.line_start loc.col_start 
          loc.line_end loc.col_end
  in
  Printf.eprintf "%sSpan #%d [%s -> %s] %s @ %s\n"
    indent_str
    span.id
    (position_to_string span.start_pos)
    (position_to_string span.end_pos)
    (span_type_to_string span.span_type)
    loc_str;
  List.iter (pp_span_tree ~indent:(indent + 1)) span.children

(* Find the deepest span at a given position *)
let find_span_at_position root pos =
  let rec find_in_span span =
    let in_range = 
      (pos.line > span.start_pos.line || 
       (pos.line = span.start_pos.line && pos.column >= span.start_pos.column)) &&
      (pos.line < span.end_pos.line || 
       (pos.line = span.end_pos.line && pos.column <= span.end_pos.column))
    in
    if in_range then
      (* Check children first for more specific match *)
      match List.find_opt (fun child -> find_in_span child <> None) span.children with
      | Some child -> find_in_span child
      | None -> Some span
    else
      None
  in
  find_in_span root

(* Collect all spans in depth-first order *)
let collect_all_spans root =
  let rec collect acc span =
    let acc' = span :: acc in
    List.fold_left collect acc' span.children
  in
  List.rev (collect [] root)

(** Fill in missing [source_loc]s by inheritance.

    Walks the span tree in two passes:

    1. Bottom-up: for each unlocated span, adopt the first located
       descendant's loc — i.e. the leftmost statement that lives
       inside it. This makes a structural [Expression "application"]
       span point to the source position of its head function or
       first argument, which is the most useful default for an
       editor that wants to jump from a UPLC token to "the line of
       CABOL that produced this code".

    2. Top-down: for any span still unlocated after step 1, inherit
       from the nearest located ancestor. Covers spans whose
       descendants are entirely synthetic (e.g. a Lambda wrapping
       only [Var ctx] and structural applications).

    Spans that remain unlocated after both passes are genuinely
    free-floating — the encoder will skip them rather than emit a
    dummy [0:0] segment that pollutes the mappings. *)
let propagate_locations root =
  (* Pass 1: bottom-up.

     Returns the BEST loc available for the subtree, where
     "best" prefers [LocUseSite] over anything else. For each
     unlocated span, adopt the first located descendant. For each
     [LocDecl]-tagged span (a source-level identifier like
     FORTUNA-REDEEMER pinned to its declaration line), OVERRIDE
     with a use-site descendant if one is available — that turns
     "every use of FORTUNA-REDEEMER points at its 01-decl" into
     "the use points at the surrounding statement". *)
  let rec up span =
    let child_results = List.map up span.children in
    let child_use_locs =
      List.filter_map (fun (loc, kind) ->
        if kind = Some LocUseSite then loc else None
      ) child_results
    in
    let child_any_locs =
      List.filter_map (fun (loc, _) -> loc) child_results
    in
    (match span.source_loc, span.loc_kind with
     | None, _ ->
         (* Unlocated: take the first child loc, preserving its
            kind so the override pass doesn't promote/demote it. *)
         (match child_use_locs with
          | first :: _ ->
              span.source_loc <- Some first;
              span.loc_kind <- LocUseSite
          | [] ->
              match child_any_locs with
              | first :: _ -> span.source_loc <- Some first
              | [] -> ())
     | Some _, LocDecl ->
         (* Source-level decl loc: prefer any use-site descendant. *)
         (match child_use_locs with
          | first :: _ ->
              span.source_loc <- Some first;
              span.loc_kind <- LocUseSite
          | [] -> ())
     | Some _, _ -> ());
    (span.source_loc, Some span.loc_kind)
  in
  let _ = up root in
  (* Pass 2: top-down. Carry an inherited loc down the tree; any
     span still unlocated picks it up. *)
  let rec down inherited span =
    let here =
      match span.source_loc with
      | Some _ as l -> l
      | None ->
          (match inherited with
           | Some _ as l -> span.source_loc <- l; l
           | None -> None)
    in
    List.iter (down here) span.children
  in
  down root.source_loc root

(* Debug output if CABOL_DEBUG_SOURCEMAP is set. L21: the env lookup ran
   per call; it is now resolved once at module init (the knob is read at
   startup, matching how the rest of the debug knobs behave). *)
let debug_enabled = Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None

let debug_print msg =
  if debug_enabled then
    Printf.eprintf "[SPAN_TREE] %s\n" msg

let debug_span_tree root =
  if debug_enabled then begin
    Printf.eprintf "\n=== Span Tree Structure ===\n";
    pp_span_tree root;
    Printf.eprintf "===========================\n\n"
  end