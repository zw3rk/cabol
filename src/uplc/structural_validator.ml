(** Structural validation for UPLC - Additional checks for common patterns
    
    This module performs deeper structural validation including:
    1. Scott-encoded data structure validation
    2. Common pattern detection and validation
    3. Recursive function structure validation
    4. Performance warnings
*)

open Uplc_ast

(** Structural warnings and errors *)
type structural_issue =
  | UnusedBinding of name
  | FreeVariable of name  (* Unbound variable — always a compiler bug *)
  | DuplicateBinderUnique of unique * name * name
  | RedundantForceDelay
  | InefficientPattern of string
  | MissingErrorHandler of string
  | DeepNesting of int * int  (* actual, recommended max *)
  | LargeConstant of string * int  (* description, size *)
  | UnguardedRecursion of string
  | InvalidScottEncoding of string
  | MissingDelayInRecursion
  | ExcessiveBuiltinApplications of int
  | UnreachableCode of string

type issue_severity = Warning | SevError

type structural_result = {
  errors: structural_issue list;
  warnings: structural_issue list;
}

module UniqueMap = Map.Make (Int)

let find_duplicate_binder_uniques term =
  let rec walk seen = function
    | TLocated (_, term) -> walk seen term
    | Lambda ((Name (_, unique) as name), body) ->
        let seen, issues =
          match UniqueMap.find_opt unique seen with
          | Some first ->
              (seen, [ DuplicateBinderUnique (unique, first, name) ])
          | None -> (UniqueMap.add unique name seen, [])
        in
        let seen, body_issues = walk seen body in
        (seen, issues @ body_issues)
    | Lambda (DeBruijn _, body) | Delay body | Force body -> walk seen body
    | Apply (f, x) ->
        let seen, f_issues = walk seen f in
        let seen, x_issues = walk seen x in
        (seen, f_issues @ x_issues)
    | Case (scrutinee, branches) ->
        let seen, scrutinee_issues = walk seen scrutinee in
        let seen, branch_issues =
          List.fold_left
            (fun (seen, acc) branch ->
              let seen, issues = walk seen branch in
              (seen, acc @ issues))
            (seen, []) branches
        in
        (seen, scrutinee_issues @ branch_issues)
    | Var _ | Constant _ | Error | Builtin _ -> (seen, [])
  in
  snd (walk UniqueMap.empty term)

(** Check for unused bindings *)
let find_unused_bindings term =
  let rec collect_bindings term acc =
    match term with
    | TLocated (_, term) -> collect_bindings term acc
    | Lambda (name, body) -> 
        let used = is_used_in name body in
        let acc' = if not used then UnusedBinding name :: acc else acc in
        collect_bindings body acc'
    | Apply (f, x) -> 
        collect_bindings f (collect_bindings x acc)
    | Delay t -> collect_bindings t acc
    | Force t -> collect_bindings t acc
    | Case (scrutinee, branches) ->
        List.fold_left (fun acc branch -> collect_bindings branch acc)
          (collect_bindings scrutinee acc) branches
    | _ -> acc
  
  and is_used_in name term =
    match term with
    | TLocated (_, term) -> is_used_in name term
    | Var n -> n = name
    | Lambda (n, body) -> 
        if n = name then false  (* Shadowed *)
        else is_used_in name body
    | Apply (f, x) -> is_used_in name f || is_used_in name x
    | Delay t -> is_used_in name t
    | Force t -> is_used_in name t
    | Case (scrutinee, branches) ->
        is_used_in name scrutinee
        || List.exists (is_used_in name) branches
    | _ -> false
  in
  collect_bindings term []

(** Detect free (unbound) variables — a free variable in generated UPLC
    is always a compiler bug, so this is classified as SevError. *)
let find_free_variables term =
  let rec check env term =
    match term with
    | TLocated (_, term) -> check env term
    | Var name ->
        if List.mem name env then []
        else [FreeVariable name]
    | Lambda (name, body) -> check (name :: env) body
    | Apply (f, x) -> check env f @ check env x
    | Delay t -> check env t
    | Force t -> check env t
    | Case (scrutinee, branches) ->
        check env scrutinee
        @ List.concat_map (check env) branches
    | _ -> []  (* Constant, Error, Builtin — no variables *)
  in
  check [] term

(** Check for redundant force-delay patterns *)
let find_redundant_force_delay term =
  let rec check term =
    match term with
    | TLocated (_, term) -> check term
    | Force (Delay t) -> 
        RedundantForceDelay :: check t
    | Lambda (_, body) -> check body
    | Apply (f, x) -> check f @ check x
    | Delay t -> check t
    | Force t -> check t
    | Case (scrutinee, branches) ->
        check scrutinee @ List.concat_map check branches
    | _ -> []
  in
  check term

(** Check nesting depth *)
let check_nesting_depth term =
  let rec measure_depth term current_depth =
    match term with
    | TLocated (_, term) -> measure_depth term current_depth
    | Lambda (_, body) -> measure_depth body (current_depth + 1)
    | Apply (f, x) -> 
        max (measure_depth f current_depth) (measure_depth x current_depth)
    | Delay t -> measure_depth t current_depth
    | Force t -> measure_depth t current_depth
    | Case (scrutinee, branches) ->
        List.fold_left
          (fun acc branch -> max acc (measure_depth branch current_depth))
          (measure_depth scrutinee current_depth) branches
    | _ -> current_depth
  in
  let depth = measure_depth term 0 in
  if depth > 20 then [DeepNesting (depth, 20)] else []

(** Check for large constants *)
let check_large_constants term =
  let rec check term =
    match term with
    | TLocated (_, term) -> check term
    | Constant c -> check_constant_size c
    | Lambda (_, body) -> check body
    | Apply (f, x) -> check f @ check x
    | Delay t -> check t
    | Force t -> check t
    | Case (scrutinee, branches) ->
        check scrutinee @ List.concat_map check branches
    | _ -> []
  
  and check_constant_size = function
    | ByteString bs when Bytes.length bs > 1024 ->
        [LargeConstant ("ByteString", Bytes.length bs)]
    | String s when String.length s > 1024 ->
        [LargeConstant ("String", String.length s)]
    | List (_, items) when List.length items > 100 ->
        [LargeConstant ("List", List.length items)]
    | Data d -> check_data_size d
    | _ -> []
  
  and check_data_size = function
    | DataList items when List.length items > 100 ->
        [LargeConstant ("DataList", List.length items)]
    | Map pairs when List.length pairs > 100 ->
        [LargeConstant ("Map", List.length pairs)]
    | _ -> []
  in
  check term

(** Check for common Y combinator patterns *)
let validate_recursion_patterns term =
  let rec check term =
    match term with
    | TLocated (_, term) -> check term
    (* Y combinator pattern: λf.(λx.f (delay (x x))) (λx.f (delay (x x))) *)
    | Lambda (f, Apply (Lambda (x1, Apply (Var f', Delay (Apply (Var x1', Var x1'')))), 
                       Lambda (x2, Apply (Var f'', Delay (Apply (Var x2', Var x2'')))))) 
      when f = f' && f = f'' && x1 = x1' && x1 = x1'' && x2 = x2' && x2 = x2'' ->
        []  (* Valid Y combinator *)
    
    (* Check for missing delay in recursion *)
    | Lambda (_, Apply (Var _, Apply (Var x, Var x'))) when x = x' ->
        [MissingDelayInRecursion]
    
    | Apply (f, x) -> check f @ check x
    | Lambda (_, body) -> check body
    | Delay t -> check t
    | Force t -> check t
    | Case (scrutinee, branches) ->
        check scrutinee @ List.concat_map check branches
    | _ -> []
  in
  check term

(** Count builtin applications to detect potentially inefficient code *)
let count_builtin_applications term =
  let rec count term =
    match term with
    | TLocated (_, term) -> count term
    | Builtin _ -> 1
    | Apply (Builtin _, _) -> 1
    | Apply (f, x) -> count f + count x
    | Lambda (_, body) -> count body
    | Delay t -> count t
    | Force t -> count t
    | Case (scrutinee, branches) ->
        count scrutinee
        + List.fold_left (fun acc branch -> acc + count branch) 0 branches
    | _ -> 0
  in
  let total = count term in
  if total > 50 then [ExcessiveBuiltinApplications total] else []

(** Detect unreachable code patterns *)
let find_unreachable_code term =
  let rec check term =
    match term with
    | TLocated (_, term) -> check term
    | Apply (Lambda (_, Error), _) ->
        [UnreachableCode "Lambda always returns error"]
    | Apply (Error, _) ->
        [UnreachableCode "Applying error"]
    | Force Error ->
        [UnreachableCode "Forcing error"]
    | Lambda (_, body) -> check body
    | Apply (f, x) -> 
        if has_error f then 
          UnreachableCode "Right side of application unreachable" :: check f
        else check f @ check x
    | Delay t -> check t
    | Force t -> check t
    | Case (scrutinee, branches) ->
        check scrutinee @ List.concat_map check branches
    | _ -> []
  
  and has_error = function
    | TLocated (_, term) -> has_error term
    | Error -> true
    | Lambda (_, Error) -> true
    | Case (scrutinee, branches) ->
        has_error scrutinee || List.exists has_error branches
    | _ -> false
  in
  check term

(** Check for missing error handlers in validators *)
let check_error_handling term =
  let rec has_error_path term = match term with
    | TLocated (_, term) -> has_error_path term
    | Error -> true
    (* M16: polymorphic builtins are used FORCED in generated terms —
       the old unforced [Apply (Builtin IfThenElse, _)] pattern could
       never match. *)
    | Apply (Force (Builtin IfThenElse), _) -> true
    | Apply (Builtin IfThenElse, _) -> true
    (* PV11: a case is the O3 successor of an ifThenElse — keep the same
       conditional-presence treatment so the rewrite does not invent a
       MissingErrorHandler warning. *)
    | Case _ -> true
    | Apply (f, x) -> has_error_path f || has_error_path x
    | Lambda (_, body) -> has_error_path body
    | Delay t -> has_error_path t
    | Force t -> has_error_path t
    | _ -> false
  in
  
  (* Simple heuristic: validators should have at least one error path *)
  if not (has_error_path term) then
    [MissingErrorHandler "Validator should have at least one error case"]
  else []

(** Main structural validation *)
let validate_structure term =
  let issues = [] in
  
  (* Collect all issues — free variable check first (most critical) *)
  let issues = issues @ find_free_variables term in
  let issues = issues @ find_duplicate_binder_uniques term in
  let issues = issues @ find_unused_bindings term in
  let issues = issues @ find_redundant_force_delay term in
  let issues = issues @ check_nesting_depth term in
  let issues = issues @ check_large_constants term in
  let issues = issues @ validate_recursion_patterns term in
  let issues = issues @ count_builtin_applications term in
  let issues = issues @ find_unreachable_code term in
  let issues = issues @ check_error_handling term in
  
  (* Classify by severity *)
  let classify issue =
    match issue with
    | UnusedBinding _ -> Warning
    | FreeVariable _ -> SevError
    | DuplicateBinderUnique _ -> SevError
    | RedundantForceDelay -> Warning
    | InefficientPattern _ -> Warning
    | DeepNesting _ -> Warning
    | LargeConstant _ -> Warning
    | ExcessiveBuiltinApplications _ -> Warning
    | MissingErrorHandler _ -> Warning
    | InvalidScottEncoding _ -> SevError
    (* DEF-A-08 / decision D-3: demoted from SevError. The pattern
       [\_. f (x x)] matches legal UPLC that merely looks like a Y
       combinator application, so an error here rejects valid programs;
       it is advisory only. *)
    | MissingDelayInRecursion -> Warning
    | UnguardedRecursion _ -> SevError
    | UnreachableCode _ -> Warning
  in
  
  let errors, warnings = List.partition (fun i -> classify i = SevError) issues in
  { errors; warnings }

(** Pretty printing *)
let string_of_structural_issue = function
  | UnusedBinding name ->
      Printf.sprintf "Unused binding: %s" (string_of_name name)
  | FreeVariable name ->
      Printf.sprintf "Free variable (compiler bug): %s" (string_of_name name)
  | DuplicateBinderUnique (unique, first, duplicate) ->
      Printf.sprintf "Binder unique %d is reused by %s and %s" unique
        (string_of_name first) (string_of_name duplicate)
  | RedundantForceDelay ->
      "Redundant force-delay pattern (can be simplified)"
  | InefficientPattern desc ->
      Printf.sprintf "Inefficient pattern: %s" desc
  | MissingErrorHandler desc ->
      Printf.sprintf "Missing error handler: %s" desc
  | DeepNesting (actual, max) ->
      Printf.sprintf "Deep nesting detected: %d levels (recommended max: %d)" actual max
  | LargeConstant (desc, size) ->
      Printf.sprintf "Large constant %s: %d elements/bytes" desc size
  | UnguardedRecursion desc ->
      Printf.sprintf "Unguarded recursion: %s" desc
  | InvalidScottEncoding desc ->
      Printf.sprintf "Invalid Scott encoding: %s" desc
  | MissingDelayInRecursion ->
      "Missing delay in recursive call (will cause infinite loop)"
  | ExcessiveBuiltinApplications count ->
      Printf.sprintf "Excessive builtin applications: %d (consider optimizing)" count
  | UnreachableCode desc ->
      Printf.sprintf "Unreachable code: %s" desc

let string_of_structural_result result =
  let error_section = 
    if result.errors = [] then ""
    else 
      "Errors:\n" ^ 
      String.concat "\n" (List.map (fun e -> "  - " ^ string_of_structural_issue e) result.errors)
  in
  let warning_section =
    if result.warnings = [] then ""
    else
      "Warnings:\n" ^
      String.concat "\n" (List.map (fun w -> "  - " ^ string_of_structural_issue w) result.warnings)
  in
  
  if error_section = "" && warning_section = "" then
    "No structural issues found"
  else
    String.concat "\n\n" (List.filter ((<>) "") [error_section; warning_section])

(** Validate program structure *)
let validate_program_structure prog =
  validate_structure prog.term
