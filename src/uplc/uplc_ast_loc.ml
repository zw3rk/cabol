(** UPLC AST with source location annotations *)

open Cabol_common

(** UPLC term with location *)
type term = term_desc Source_map.with_loc
and term_desc = Uplc_ast.term

(** Create a located UPLC term *)
let mk_loc ?source node = { Source_map.node; source }

(** Strip locations from a term *)
let rec strip_locs term =
  let open Uplc_ast in
  match term.Source_map.node with
  | Var name -> Var name
  | Lambda (name, body) -> Lambda (name, strip_locs body)
  | Apply (f, arg) -> Apply (strip_locs f, strip_locs arg)
  | Constant c -> Constant c
  | Builtin b -> Builtin b
  | Error -> Error
  | Force t -> Force (strip_locs t)
  | Delay t -> Delay (strip_locs t)
  | Constr (tag, args) -> Constr (tag, List.map strip_locs args)
  | Case (scrut, cases) -> Case (strip_locs scrut, List.map strip_locs cases)

(** Helper to calculate text position from line/column *)
let position_of_line_col lines line col =
  let rec sum_lines n acc = function
    | [] -> acc
    | l :: ls ->
        if n <= 1 then acc + col - 1
        else sum_lines (n - 1) (acc + String.length l + 1) ls
  in
  sum_lines line 0 lines

(** Collect all source mappings from a located term *)
let collect_mappings term =
  let lines = ref [] in
  let current_line = ref 1 in
  let current_col = ref 1 in
  let mappings = ref [] in
  
  let rec collect term =
    let open Uplc_ast in
    
    (* Add mapping if source info exists *)
    (match term.Source_map.source with
    | Some source ->
        mappings := {
          Source_map.generated_line = !current_line;
          generated_col = !current_col;
          source;
        } :: !mappings
    | None -> ());
    
    (* Traverse the term *)
    match term.Source_map.node with
    | Var name ->
        current_col := !current_col + String.length name
    | Lambda (name, body) ->
        current_col := !current_col + 1; (* ( *)
        current_col := !current_col + 3; (* lam *)
        current_col := !current_col + 1; (* space *)
        current_col := !current_col + String.length name;
        current_col := !current_col + 1; (* space *)
        collect body;
        current_col := !current_col + 1  (* ) *)
    | Apply (f, arg) ->
        current_col := !current_col + 1; (* [ *)
        collect f;
        current_col := !current_col + 1; (* space *)
        collect arg;
        current_col := !current_col + 1  (* ] *)
    | Constant c ->
        let const_str = Uplc_ast.string_of_constant c in
        current_col := !current_col + String.length const_str
    | Builtin b ->
        current_col := !current_col + String.length b
    | Error ->
        current_col := !current_col + 7 (* "(error)" *)
    | Force t ->
        current_col := !current_col + 1; (* ( *)
        current_col := !current_col + 5; (* force *)
        current_col := !current_col + 1; (* space *)
        collect t;
        current_col := !current_col + 1  (* ) *)
    | Delay t ->
        current_col := !current_col + 1; (* ( *)
        current_col := !current_col + 5; (* delay *)
        current_col := !current_col + 1; (* space *)
        collect t;
        current_col := !current_col + 1  (* ) *)
    | Constr (tag, args) ->
        current_col := !current_col + 1; (* ( *)
        current_col := !current_col + 6; (* constr *)
        current_col := !current_col + 1; (* space *)
        current_col := !current_col + String.length (string_of_int tag);
        List.iter (fun arg ->
          current_col := !current_col + 1; (* space *)
          collect arg
        ) args;
        current_col := !current_col + 1  (* ) *)
    | Case (scrut, cases) ->
        current_col := !current_col + 1; (* ( *)
        current_col := !current_col + 4; (* case *)
        current_col := !current_col + 1; (* space *)
        collect scrut;
        List.iter (fun case ->
          current_col := !current_col + 1; (* space *)
          collect case
        ) cases;
        current_col := !current_col + 1  (* ) *)
  in
  
  collect term;
  List.rev !mappings