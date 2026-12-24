(** Complete span-based source mapping with proper token tracking *)

open Uplc_ast
open Cabol_common
open Span_tree_enhanced
open Span_flatten_stack
open Cabol_cps.Add_locations_enhanced

let hex_of_bytes bytes =
  let buf = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

(** Convert builtin type to string for UPLC output *)
let rec string_of_builtin_type = function
  | TyInteger -> "integer"
  | TyByteString -> "bytestring"
  | TyString -> "string"
  | TyUnit -> "unit"
  | TyBool -> "bool"
  | TyData -> "data"
  | TyList ty -> Printf.sprintf "(list %s)" (string_of_builtin_type ty)
  | TyPair (ty1, ty2) ->
      Printf.sprintf "(pair %s %s)"
        (string_of_builtin_type ty1)
        (string_of_builtin_type ty2)

(** Serialize Plutus Data to UPLC text format.

    Lane 91 r9b (R2-B2): the constructor names are uppercase. The pinned
    evaluator's text parser accepts only [Constr]/[Map]/[List]/[I]/[B]
    and rejects the lowercase spellings with a parse error, so any
    artifact carrying a Data constant (every applied [--params]
    instance) was unloadable as text. Same length as before, so source
    map positions are unchanged. *)
let rec string_of_data (d : Uplc_ast.data) =
  match d with
  | Constr (tag, fields) ->
      Printf.sprintf "(Constr %s [%s])" (Z.to_string tag)
        (String.concat ", " (List.map string_of_data fields))
  | Map pairs ->
      Printf.sprintf "(Map [%s])"
        (String.concat ", "
           (List.map (fun (k, v) ->
              Printf.sprintf "(%s, %s)" (string_of_data k) (string_of_data v))
              pairs))
  | DataList ds ->
      Printf.sprintf "(List [%s])"
        (String.concat ", " (List.map string_of_data ds))
  | I n -> Printf.sprintf "(I %s)" (Z.to_string n)
  | B bytes -> Printf.sprintf "(B #%s)" (hex_of_bytes bytes)

(** Bare payload form for elements inside list/pair literals,
    mirroring [Uplc_pp.pp_constant_payload_m]: elements print as
    payloads, not nested [(con ...)] forms, so the textual emission
    parses. The former code recursed [string_of_constant] (full
    [(con ...)] per element) and left [Pair] unclosed. *)
let rec string_of_constant_payload = function
  | Integer n -> Z.to_string n
  | String s -> Printf.sprintf "\"%s\"" (Uplc_pp.string_literal s)
  | Unit -> "()"
  | Bool b -> if b then "True" else "False"
  | ByteString bytes -> "#" ^ hex_of_bytes bytes
  | Data d -> string_of_data d
  | List (_, cs) ->
      Printf.sprintf "[%s]"
        (String.concat ", " (List.map string_of_constant_payload cs))
  | Pair (_, _, c1, c2) ->
      Printf.sprintf "(%s, %s)"
        (string_of_constant_payload c1)
        (string_of_constant_payload c2)

(** Serialize a UPLC constant to text format *)
let string_of_constant = function
  | Integer n -> Printf.sprintf "(con integer %s)" (Z.to_string n)
  | String s -> Printf.sprintf "(con string \"%s\")" (Uplc_pp.string_literal s)
  | Unit -> "(con unit ())"
  | Bool b -> Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | ByteString bytes ->
      Printf.sprintf "(con bytestring #%s)" (hex_of_bytes bytes)
  | Data d -> Printf.sprintf "(con data %s)" (string_of_data d)
  | List (ty, cs) ->
      Printf.sprintf "(con (list %s) [%s])"
        (string_of_builtin_type ty)
        (String.concat ", " (List.map string_of_constant_payload cs))
  | Pair (ty1, ty2, c1, c2) ->
      Printf.sprintf "(con (pair %s %s) (%s, %s))"
        (string_of_builtin_type ty1)
        (string_of_builtin_type ty2)
        (string_of_constant_payload c1)
        (string_of_constant_payload c2)

(* Re-export types from Span_flatten_stack *)
type enhanced_mapping = mapping_entry

type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable span_stack: span list;
  loc_map: (string, Ast.loc) Hashtbl.t;
  use_locs: (string, Ast.loc list) Hashtbl.t;
  use_loc_indices: (string, int) Hashtbl.t;
  synthetic_names: (string, unit) Hashtbl.t;
  pretty: bool;
  mutable indent: int;
  mutable root_span: span option;
  mutable provenance_locs: Ast.loc list;
}

(** Create a new context. [pretty] enables structural newline +
    indentation insertion at lambda boundaries and around
    Lambda-headed applications, which makes the generated UPLC
    human-readable (used by the LSP's cabol.compileToUplc side
    view). When false the printer emits a single line — that's
    what the source-map golden tests expect. *)
let build_use_locs_table use_locs =
  let tbl = Hashtbl.create 128 in
  List.iter (fun (name, loc) ->
    let prev = match Hashtbl.find_opt tbl name with
      | Some locs -> locs
      | None -> []
    in
    Hashtbl.replace tbl name (prev @ [loc])
  ) use_locs;
  tbl

let create_context ?(pretty=false) loc_map use_locs synthetic_names = {
  buffer = Buffer.create 1024;
  position = { line = 1; column = 0 };
  span_stack = [];
  (* Duplicate keys keep the first explicit location, as with List.assoc. *)
  loc_map = (let index = Hashtbl.create (List.length loc_map) in
             List.iter (fun (name, loc) ->
               if not (Hashtbl.mem index name) then Hashtbl.add index name loc) loc_map;
             index);
  use_locs = build_use_locs_table use_locs;
  use_loc_indices = Hashtbl.create 128;
  synthetic_names;
  pretty;
  indent = 0;
  root_span = None;
  provenance_locs = [];
}

(** Classify a name's [find_loc] result. Names registered in
    [synthetic_names] come from [Transform_utils.fresh_var] and
    carry the USE site of the generating statement; anything else
    (source-level CABOL identifier, COBOL keyword, builtin) is
    treated as a declaration / structural loc. *)
let loc_kind_for ctx name =
  if Hashtbl.mem ctx.synthetic_names name then LocUseSite
  else LocDecl

let unsanitise_name name =
  String.map (function '_' -> '-' | c -> c) name

(** Find location helper.

    The UPLC pretty-printer emits sanitised identifiers (hyphens →
    underscores), but the location map keys come from the CABOL AST
    where identifiers carry their original hyphens. Look up the name
    as-is first; if that fails, try the un-sanitised form
    (underscore → hyphen). Without this, every LINKAGE / WS
    identifier looks unlocated in the span tree and the propagated
    mappings degenerate to the program-level loc. *)
let find_loc ctx name =
  match Hashtbl.find_opt ctx.loc_map name with
  | Some _ as l -> l
  | None when String.contains name '_' ->
      let unsanitised = unsanitise_name name in
      Hashtbl.find_opt ctx.loc_map unsanitised
  | None -> None

let find_use_locs ctx name =
  match Hashtbl.find_opt ctx.use_locs name with
  | Some locs -> Some (name, locs)
  | None when String.contains name '_' ->
      let unsanitised = unsanitise_name name in
      (match Hashtbl.find_opt ctx.use_locs unsanitised with
       | Some locs -> Some (unsanitised, locs)
       | None -> None)
  | None -> None

let next_use_loc ctx name =
  match find_use_locs ctx name with
  | None -> None
  | Some (key, locs) ->
      let len = List.length locs in
      if len = 0 then None
      else
        let idx = match Hashtbl.find_opt ctx.use_loc_indices key with
          | Some i -> i
          | None -> 0
        in
        let bounded = min idx (len - 1) in
        if idx < len - 1 then Hashtbl.replace ctx.use_loc_indices key (idx + 1);
        Some (List.nth locs bounded)

let var_loc_and_kind ctx name =
  match find_use_locs ctx name with
  | Some _ ->
      (match next_use_loc ctx name with
       | Some loc -> (Some loc, LocUseSite)
       | None -> (find_loc ctx name, loc_kind_for ctx name))
  | None ->
      (match ctx.provenance_locs with
       | loc :: _ -> (Some loc, LocUseSite)
       | [] -> (find_loc ctx name, loc_kind_for ctx name))

let with_provenance ctx loc f =
  let eligible = loc.Ast.filename <> "" in
  if eligible then ctx.provenance_locs <- loc :: ctx.provenance_locs;
  Fun.protect ~finally:(fun () ->
    if eligible then
      match ctx.provenance_locs with
      | _ :: rest -> ctx.provenance_locs <- rest
      | [] -> ()) f

(** Emit a newline followed by [ctx.indent] two-space units. No-op
    when [ctx.pretty] is false (single-line mode). [advance_position]
    already understands [\n], so the position tracker — and therefore
    the source-map mappings — stay correct without further changes. *)
let newline_indent ctx =
  if ctx.pretty then begin
    Buffer.add_char ctx.buffer '\n';
    let pad = String.make (ctx.indent * 2) ' ' in
    Buffer.add_string ctx.buffer pad;
    ctx.position <- { line = ctx.position.line + 1; column = ctx.indent * 2 }
  end

let with_indent ctx f =
  if ctx.pretty then begin
    ctx.indent <- ctx.indent + 1;
    let r = f () in
    ctx.indent <- ctx.indent - 1;
    r
  end else f ()

(** Advance position *)
let advance_position ctx str =
  String.iter (function
    | '\n' -> 
        ctx.position <- { line = ctx.position.line + 1; column = 0 }
    | _ -> 
        ctx.position <- { ctx.position with column = ctx.position.column + 1 }
  ) str

(** Add string to buffer *)
let emit ctx str =
  Buffer.add_string ctx.buffer str;
  advance_position ctx str

(** Get current span from stack *)
let current_span ctx =
  match ctx.span_stack with
  | [] -> None
  | span :: _ -> Some span

(** Start a new span *)
let start_span ctx ?source_loc ?loc_kind span_type =
  let span = create_span ?source_loc ?loc_kind span_type ctx.position in

  (* Add to parent if exists *)
  (match current_span ctx with
   | Some parent -> add_child ~parent ~child:span
   | None -> ());

  (* Push to stack *)
  ctx.span_stack <- span :: ctx.span_stack;
  span

(** End current span *)
let end_span ctx span =
  span.end_pos <- ctx.position;
  
  (* Pop from stack *)
  match ctx.span_stack with
  | [] -> debug_print "Warning: end_span called with empty stack"
  | s :: rest when s.id = span.id ->
      ctx.span_stack <- rest
  | _ -> debug_print (Printf.sprintf "Warning: span mismatch (expected #%d)" span.id)

(* Removed - was unused *)

(** Pretty-print term *)
let rec pp_term ctx term =
  match term with
  | TLocated (loc, inner) -> with_provenance ctx loc (fun () -> pp_term ctx inner)
  | Var ((Name (s, _) as name)) ->
      let loc, kind = var_loc_and_kind ctx s in
      let span = start_span ctx ~source_loc:loc ~loc_kind:kind (Variable s) in
      emit ctx (textual_name name);
      end_span ctx span;
      span

  | Lambda ((Name (s, _) as name), body) ->
      let span = start_span ctx (Expression "lambda") in
      emit ctx "(lam ";

      (* Parameter — tag with the same loc-kind classification as Var. *)
      let param_loc = find_loc ctx s in
      let param_kind = loc_kind_for ctx s in
      let param_span =
        start_span ctx ~source_loc:param_loc ~loc_kind:param_kind (Variable s)
      in
      emit ctx (textual_name name);
      end_span ctx param_span;

      (* Pretty mode: drop the body onto a new indented line. Flat
         mode keeps the original single-space separator. *)
      if ctx.pretty then
        with_indent ctx (fun () ->
          newline_indent ctx;
          (* Body - check for GOBACK pattern *)
          (match body with
           | Var ((Name (s2, _) as occurrence)) when name = occurrence ->
               if is_goback_return ctx s2 then
                 let goback_loc = find_loc ctx "GOBACK RETURNING" in
                 let goback_span =
                   start_span ctx ~source_loc:goback_loc
                     (Expression "GOBACK RETURNING")
                 in
                 emit ctx (textual_name occurrence);
                 end_span ctx goback_span
               else
                 let _ = pp_term ctx body in ()
           | _ -> let _ = pp_term ctx body in ()))
      else begin
        emit ctx " ";
        (match body with
         | Var ((Name (s2, _) as occurrence)) when name = occurrence ->
             if is_goback_return ctx s2 then
               let goback_loc = find_loc ctx "GOBACK RETURNING" in
               let goback_span =
                 start_span ctx ~source_loc:goback_loc
                   (Expression "GOBACK RETURNING")
               in
               emit ctx (textual_name occurrence);
               end_span ctx goback_span
             else
               let _ = pp_term ctx body in ()
         | _ -> let _ = pp_term ctx body in ())
      end;

      emit ctx ")";
      end_span ctx span;
      span

  | Var (DeBruijn _ as name) ->
      let span = start_span ctx (Expression "debruijn variable") in
      emit ctx (textual_name name);
      end_span ctx span;
      span

  | Lambda ((DeBruijn _ as name), body) ->
      let span = start_span ctx (Expression "debruijn lambda") in
      emit ctx "(lam ";
      emit ctx (textual_name name);
      emit ctx " ";
      let _ = pp_term ctx body in
      emit ctx ")";
      end_span ctx span;
      span
      
  | Apply (f, arg) ->
      (* Collect all arguments in a multi-application *)
      let rec collect_args acc = function
        | Apply (f', arg') -> collect_args (arg' :: acc) f'
        | term -> (term, acc)
      in
      let (head, args) = collect_args [arg] f in

      (* DEF-A-07: this used to attribute EVERY multi-arg builtin
         application to the FIRST `_compute_expr_` entry found in the
         loc_map, so with two COMPUTE statements the second statement's
         application was mapped to the first statement's location. The
         term carries no per-statement anchor (operands are fresh binders
         or folded constants; the dest name lives on a separate
         continuation binder), so there is nothing sound to key the
         lookup by — the heuristic is dropped. Applications get a plain
         span; the builtins and operands inside keep their own locs. *)
      let span = start_span ctx (Expression "application") in
      
      (* Opening bracket - no separate span *)
      emit ctx "[";

      (* In pretty mode, an Apply with a Lambda head is the CABOL
         "TLet" pattern — we break the args onto new lines so the
         bound name + body chain reads top-down. Other applications
         stay flat. *)
      let break_args =
        ctx.pretty
        && (match head with Lambda _ -> true | _ -> false)
      in
      let _ = pp_term ctx head in
      with_indent ctx (fun () ->
        List.iter (fun arg ->
          if break_args then newline_indent ctx
          else emit ctx " ";
          let _ = pp_term ctx arg in ()
        ) args);

      (* Closing bracket - no separate span *)
      emit ctx "]";

      end_span ctx span;
      span
      
  | Constant c ->
      (* A value does not identify its source variable. Equal constants can
         come from independent declarations, statements and generated checks.
         Use this occurrence's producer; unlocated legacy constants inherit
         structural context without borrowing a name from a value table. *)
      let loc = match ctx.provenance_locs with
        | origin :: _ -> Some origin
        | [] -> None
      in
      let name = match c with
        | Integer n -> Z.to_string n
        | String s -> s
        | _ -> "?"
      in

      let span = start_span ctx ~source_loc:loc ~loc_kind:LocUseSite (Variable name) in
      (match c with
       | Integer n -> 
           emit ctx "(con integer ";
           emit ctx (Z.to_string n);
           emit ctx ")"
       | String s -> 
           emit ctx "(con string ";
           emit ctx (Printf.sprintf "\"%s\"" (Uplc_pp.string_literal s));
           emit ctx ")"
       | Unit -> 
           emit ctx "(con unit ())"
       | Bool b ->
           emit ctx "(con bool ";
           emit ctx (if b then "True" else "False");
           emit ctx ")"
       | ByteString bs ->
           emit ctx "(con bytestring #";
           emit ctx (hex_of_bytes bs);
           emit ctx ")"
       | Data d ->
           emit ctx "(con data ";
           emit ctx (string_of_data d);
           emit ctx ")"
       | List (ty, lst) ->
           emit ctx "(con (list ";
           emit ctx (string_of_builtin_type ty);
           emit ctx ") [";
           emit ctx
             (String.concat ", "
                (List.map string_of_constant_payload lst));
           emit ctx "])"
       | Pair (ty1, ty2, v1, v2) ->
           emit ctx "(con (pair ";
           emit ctx (string_of_builtin_type ty1);
           emit ctx " ";
           emit ctx (string_of_builtin_type ty2);
           emit ctx ") (";
           emit ctx (string_of_constant_payload v1);
           emit ctx ", ";
           emit ctx (string_of_constant_payload v2);
           emit ctx "))"
      );
      
      end_span ctx span;
      span
      
  | Builtin b ->
      let builtin_name = Uplc_ast.string_of_builtin b in
      (* An explicit table entry wins; otherwise attribute the operator
         to its nearest located producer, like constants above, rather
         than inheriting whatever binder span encloses it. *)
      let loc =
        match find_loc ctx builtin_name with
        | Some _ as l -> l
        | None ->
            (match ctx.provenance_locs with
             | origin :: _ -> Some origin
             | [] -> None)
      in
      let span = start_span ctx ~source_loc:loc (Operator builtin_name) in
      emit ctx "(builtin ";
      emit ctx builtin_name;
      emit ctx ")";
      end_span ctx span;
      span
      
  | Constr (tag, []) ->
      let span = start_span ctx (Expression "constr") in
      emit ctx (Printf.sprintf "(constr %d)" tag);
      end_span ctx span;
      span
  | Constr (tag, fields) ->
      let span = start_span ctx (Expression "constr") in
      emit ctx (Printf.sprintf "(constr %d" tag);
      List.iter
        (fun field ->
          emit ctx " ";
          let _ = pp_term ctx field in
          ())
        fields;
      emit ctx ")";
      end_span ctx span;
      span
  | Case (scrutinee, branches) ->
      (* PV11: the source-mapped text IS the artifact — a case must print
         exactly what [Uplc_pp] prints, never fall into [other]. *)
      let span = start_span ctx (Expression "case") in
      (* Dispatch on an inlined constructor tag may be all that
         survives of a clause head. Anchor just the native case
         operator to that projection, never its branches or operand. *)
      (match scrutinee with
       | TLocated (loc, Apply (Force (Force (Builtin FstPair)), _)) ->
           emit ctx "(";
           let op = start_span ctx ~source_loc:(Some loc)
               ~loc_kind:LocUseSite (Operator "case") in
           emit ctx "case";
           end_span ctx op;
           emit ctx " "
       | _ -> emit ctx "(case ");
      let _ = pp_term ctx scrutinee in
      List.iter
        (fun branch ->
          emit ctx " ";
          let _ = pp_term ctx branch in
          ())
        branches;
      emit ctx ")";
      end_span ctx span;
      span

  | _ ->
      let span = start_span ctx (Expression "other") in
      (match term with
       | Error -> emit ctx "(error)"
       | Force t ->
           emit ctx "(force ";
           let _ = pp_term ctx t in
           emit ctx ")"
       | Delay t ->
           emit ctx "(delay ";
           let _ = pp_term ctx t in
           emit ctx ")"
       | _ -> ());
      end_span ctx span;
      span

(** Check if GOBACK return *)
and is_goback_return ctx name =
  find_loc ctx (goback_return_marker name) <> None

(** Generate UPLC with complete mappings *)
let generate_complete ?(pretty=false) ?(use_locs=[]) ~loc_map ~synthetic_names
    term =
  (* Debug: Print location map *)
  if Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Location Map ===\n";
    List.iter (fun (k, v) ->
      Printf.eprintf "  %s -> %s:%d:%d\n" k v.Ast.filename v.Ast.line_start v.Ast.col_start
    ) loc_map;
    Printf.eprintf "\n";
  end;

  let ctx = create_context ~pretty loc_map use_locs synthetic_names in
  
  (* Root span with program location *)
  let program_loc = find_loc ctx "_program" in
  let root_span = start_span ctx ~source_loc:program_loc Program in
  ctx.root_span <- Some root_span;
  (* M15: derive the version from the single source of truth instead of
     hardcoding "1.1.0" here. *)
  let (maj, minr, pat) = Codegen_textual.plutus_v3_uplc_version in
  emit ctx (Printf.sprintf "(program %d.%d.%d " maj minr pat);
  let _ = pp_term ctx term in
  emit ctx ")";
  end_span ctx root_span;
  
  let code = Buffer.contents ctx.buffer in

  (* Fill in missing source locations on structural spans by
     inheriting from descendants (then ancestors). Without this the
     [Lambda] / [Apply] spans the printer creates have no [source_loc]
     and the flattener falls back to [Ast.dummy_loc], collapsing the
     mappings to a useless column-only segment. *)
  propagate_locations root_span;

  (* Debug print the span tree *)
  debug_span_tree root_span;

  (* Flatten the span tree using stack-based algorithm *)
  (* Get source filename from location map or use a default *)
  let source_file = 
    match List.find_opt (fun (_, loc) -> loc.Ast.filename <> "") loc_map with
    | Some (_, loc) -> loc.Ast.filename
    | None -> "unknown.cabol"
  in
  let mapping_entries = flatten_with_stack ~source_file root_span in
  
  (* Debug print mappings *)
  debug_print_mappings mapping_entries;
  
  (code, mapping_entries)

(** Convert to source map format with reset encoding *)
let enhanced_to_source_map mappings =
  (* Convert mappings, encoding resets as column-only mappings *)
  List.filter_map (function
    | SourceMapping { pos; loc; name; span_type } ->
        (* Filter out internal names that shouldn't appear in source map *)
        let filtered_name = match name, span_type with
          | Some "z", _ -> None  (* Internal lambda parameter *)
          | Some "addInteger", _ -> Some "+"  (* Map builtin to operator symbol *)
          | Some "GOBACK RETURNING", Expression _ -> Some "GOBACK RETURNING"
          | Some n, _ -> Some n
          | None, Expression "COMPUTE" -> Some "COMPUTE"
          | None, Program -> Some "PROGRAM"
          | None, _ -> None
        in
        Some { Position_tracker.generated_pos = {
            Position_tracker.line = pos.line;
            column = pos.column;
          };
          source_loc = loc;
          name = filtered_name
        }
    | ResetMapping { pos; _ } ->
        (* Reset mappings become column-only mappings (dummy location) *)
        Some { Position_tracker.generated_pos = {
            Position_tracker.line = pos.line;
            column = pos.column;
          };
          source_loc = Ast.dummy_loc;  (* This signals a column-only mapping *)
          name = None
        }
  ) mappings
