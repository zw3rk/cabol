(** Structural validation for UPLC - Additional checks for common patterns

    This module performs deeper structural validation including:
    1. Common pattern detection and validation
    2. Recursive function structure validation
    3. Performance warnings

    (DEAD-3: the [InefficientPattern]/[InvalidScottEncoding]/
    [UnguardedRecursion] constructors were classified and printed but
    never built by any checker, so they — and their arms — are gone.
    No Scott-encoding validation remains; the recursion checker reports
    only [MissingDelayInRecursion].) *)

open Uplc_ast

(** Structural warnings and errors *)
type structural_issue =
  | UnusedBinding of name
  | FreeVariable of name  (* Unbound variable — always a compiler bug *)
  | DuplicateBinderUnique of unique * name * name
  | RedundantForceDelay
  | MissingErrorHandler of string
  | DeepNesting of int * int  (* actual, recommended max *)
  | LargeConstant of string * int  (* description, size *)
  | MissingDelayInRecursion
  | ExcessiveBuiltinApplications of int
  | UnreachableCode of string
  | InvalidConstrTag of int
  | UplcraneFfiNotAllowed of string
      (** uplcrane builtin name present while the target gate forbids
          it (FFI-E4001). *)

type issue_severity = Warning | SevError

type structural_result = {
  errors: structural_issue list;
  warnings: structural_issue list;
}

module UniqueMap = Map.Make (Int)

module NameSet = Set.Make (struct
  type t = name

  let compare = Stdlib.compare
end)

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
    | Constr (_, fields) ->
        let seen, field_issues =
          List.fold_left
            (fun (seen, acc) field ->
              let seen, issues = walk seen field in
              (seen, acc @ issues))
            (seen, []) fields
        in
        (seen, field_issues)
    | Var _ | Constant _ | Error | Builtin _ -> (seen, [])
  in
  snd (walk UniqueMap.empty term)

(** Check for unused bindings.
    Lane 86 r32 (review r30 B4): one linear pass. The old code walked
    each binder's whole body ([is_used_in]) — quadratic on join chains.
    Every binder takes a pre-order serial; a name->stack map attributes
    each occurrence to its innermost same-name binder, exactly the old
    shadowing rule (an occurrence under a same-name rebinder never
    counts for the outer binder), so a serial count of 0 is exactly
    "unused". Reported order matches the old reversed pre-order. *)
let find_unused_bindings term =
  let counts = Hashtbl.create 1024 in
  let stack_of = Hashtbl.create 1024 in
  let order = ref [] in
  let serial = ref 0 in
  let push name =
    incr serial;
    let s = !serial in
    Hashtbl.add counts s 0;
    let st = try Hashtbl.find stack_of name with Not_found -> [] in
    Hashtbl.replace stack_of name (s :: st);
    order := (s, name) :: !order
  in
  let pop name =
    match Hashtbl.find stack_of name with
    | _ :: rest -> Hashtbl.replace stack_of name rest
    | [] -> ()
  in
  let use name =
    match (try Hashtbl.find stack_of name with Not_found -> []) with
    | s :: _ -> Hashtbl.replace counts s (Hashtbl.find counts s + 1)
    | [] -> ()
  in
  let rec walk term =
    match term with
    | TLocated (_, term) -> walk term
    | Var name -> use name
    | Lambda (name, body) ->
        push name;
        walk body;
        pop name
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Constr (_, fields) -> List.iter walk fields
    | _ -> ()
  in
  walk term;
  List.filter_map
    (fun (s, name) ->
      if Hashtbl.find counts s = 0 then Some (UnusedBinding name) else None)
    !order

(** Detect free (unbound) variables — a free variable in generated UPLC
    is always a compiler bug, so this is classified as SevError.
    Lane 86 r32 (review r30 B4): one linear pass. The bound list
    ([List.mem], O(depth) per variable) and the appends are replaced by
    a bound set and a reversed accumulator. Issue order is unchanged
    (left-to-right, scrutinee before branches). *)
let find_free_variables term =
  let rec check env acc term =
    match term with
    | TLocated (_, term) -> check env acc term
    | Var name ->
        if NameSet.mem name env then acc else FreeVariable name :: acc
    | Lambda (name, body) -> check (NameSet.add name env) acc body
    | Apply (f, x) -> check env (check env acc f) x
    | Delay t -> check env acc t
    | Force t -> check env acc t
    | Case (scrutinee, branches) ->
        List.fold_left (check env) (check env acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left (check env) acc fields
    | _ -> acc (* Constant, Error, Builtin — no variables *)
  in
  List.rev (check NameSet.empty [] term)

(** Check for redundant force-delay patterns.
    Lane 86 r32 (review r30 B4): linear via a reversed accumulator;
    issue order unchanged. *)
let find_redundant_force_delay term =
  let rec check acc term =
    match term with
    | TLocated (_, term) -> check acc term
    | Force (Delay t) -> check (RedundantForceDelay :: acc) t
    | Lambda (_, body) -> check acc body
    | Apply (f, x) -> check (check acc f) x
    | Delay t -> check acc t
    | Force t -> check acc t
    | Case (scrutinee, branches) ->
        List.fold_left check (check acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left check acc fields
    | _ -> acc
  in
  List.rev (check [] term)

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
    | Constr (_, fields) ->
        List.fold_left
          (fun acc field -> max acc (measure_depth field current_depth))
          current_depth fields
    | _ -> current_depth
  in
  let depth = measure_depth term 0 in
  if depth > 20 then [DeepNesting (depth, 20)] else []

(** Check for large constants.
    Lane 86 r32 (review r30 B4): linear via a reversed accumulator;
    issue order unchanged (each constant yields at most one issue). *)
let check_large_constants term =
  let rec check acc term =
    match term with
    | TLocated (_, term) -> check acc term
    | Constant c -> check_constant_size acc c
    | Lambda (_, body) -> check acc body
    | Apply (f, x) -> check (check acc f) x
    | Delay t -> check acc t
    | Force t -> check acc t
    | Case (scrutinee, branches) ->
        List.fold_left check (check acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left check acc fields
    | _ -> acc

  and check_constant_size acc = function
    | ByteString bs when Bytes.length bs > 1024 ->
        LargeConstant ("ByteString", Bytes.length bs) :: acc
    | String s when String.length s > 1024 ->
        LargeConstant ("String", String.length s) :: acc
    | List (_, items) when List.length items > 100 ->
        LargeConstant ("List", List.length items) :: acc
    | Data d -> check_data_size acc d
    | _ -> acc

  and check_data_size acc = function
    | DataList items when List.length items > 100 ->
        LargeConstant ("DataList", List.length items) :: acc
    | Map pairs when List.length pairs > 100 ->
        LargeConstant ("Map", List.length pairs) :: acc
    | _ -> acc
  in
  List.rev (check [] term)

(** Check for common Y combinator patterns.
    Lane 86 r32 (review r30 B4): linear via a reversed accumulator;
    issue order unchanged. *)
let validate_recursion_patterns term =
  let rec check acc term =
    match term with
    | TLocated (_, term) -> check acc term
    (* Y combinator pattern: λf.(λx.f (delay (x x))) (λx.f (delay (x x))) *)
    | Lambda (f, Apply (Lambda (x1, Apply (Var f', Delay (Apply (Var x1', Var x1'')))),
                       Lambda (x2, Apply (Var f'', Delay (Apply (Var x2', Var x2''))))))
      when f = f' && f = f'' && x1 = x1' && x1 = x1'' && x2 = x2' && x2 = x2'' ->
        acc (* Valid Y combinator *)

    (* Check for missing delay in recursion *)
    | Lambda (_, Apply (Var _, Apply (Var x, Var x'))) when x = x' ->
        MissingDelayInRecursion :: acc

    | Apply (f, x) -> check (check acc f) x
    | Lambda (_, body) -> check acc body
    | Delay t -> check acc t
    | Force t -> check acc t
    | Case (scrutinee, branches) ->
        List.fold_left check (check acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left check acc fields
    | _ -> acc
  in
  List.rev (check [] term)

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
    | Constr (_, fields) ->
        List.fold_left (fun acc field -> acc + count field) 0 fields
    | _ -> 0
  in
  let total = count term in
  if total > 50 then [ExcessiveBuiltinApplications total] else []

(** Detect unreachable code patterns.
    Lane 86 r32 (review r30 B4): one linear pass. The old code ran
    [has_error] on every application function — quadratic on deep
    terms. [herr] below replicates [has_error] exactly (true only for a
    literal [Error], a lambda with a literal [Error] body, or a case
    containing one; applications, delays, forces and other lambdas never
    count, so no descent into them), computed bottom-up in the same
    pass. Issues are built as difference lists, so the order matches
    the old code exactly (notably the "Right side" issue precedes the
    function's own issues). *)
let find_unreachable_code term =
  let rec check term =
    match term with
    | TLocated (_, term) -> check term
    | Apply (Lambda (_, Error), _) ->
        ((fun rest -> UnreachableCode "Lambda always returns error" :: rest), true)
    | Apply (Error, _) ->
        ((fun rest -> UnreachableCode "Applying error" :: rest), true)
    | Force Error ->
        ((fun rest -> UnreachableCode "Forcing error" :: rest), true)
    | Lambda (_, body) -> (
        let d, _ = check body in
        let herr = match body with Error -> true | _ -> false in
        (d, herr))
    | Apply (f, x) -> (
        let df, hf = check f in
        if hf then
          ((fun rest ->
             UnreachableCode "Right side of application unreachable"
             :: df rest),
           true)
        else
          let dx, hx = check x in
          ((fun rest -> df (dx rest)), hx))
    | Delay t -> (
        let d, _ = check t in
        (d, false))
    | Force t -> (
        let d, _ = check t in
        (d, false))
    | Case (scrutinee, branches) ->
        let ds, hs = check scrutinee in
        let d, h =
          List.fold_left
            (fun (d, h) b ->
              let db, hb = check b in
              ((fun rest -> d (db rest)), h || hb))
            (ds, hs) branches
        in
        (d, h)
    | Constr (_, fields) ->
        let d, h =
          List.fold_left
            (fun (d, h) f ->
              let df, hf = check f in
              ((fun rest -> d (df rest)), h || hf))
            ((fun rest -> rest), false) fields
        in
        (d, h)
    | Error -> ((fun rest -> rest), true)
    | _ -> ((fun rest -> rest), false)
  in
  let d, _ = check term in
  d []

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
    | Constr (_, fields) -> List.exists has_error_path fields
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

(** Negative CIP-85 tags are malformed (flat tag encoding is a nat). *)
let find_invalid_constr_tags term =
  let rec check acc term =
    match term with
    | TLocated (_, term) -> check acc term
    | Constr (tag, fields) ->
        let acc = if tag < 0 then InvalidConstrTag tag :: acc else acc in
        List.fold_left check acc fields
    | Apply (f, x) -> check (check acc f) x
    | Lambda (_, body) -> check acc body
    | Delay t -> check acc t
    | Force t -> check acc t
    | Case (scrutinee, branches) ->
        List.fold_left check (check acc scrutinee) branches
    | _ -> acc
  in
  List.rev (check [] term)

(** Collect uplcrane builtins the given gates forbid (FFI-E4001). *)
let find_uplcrane_violations ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext term =
  let rec walk acc = function
    | TLocated (_, t) -> walk acc t
    | Builtin b ->
        let disallowed =
          (is_uplcrane_ffi b && not allow_uplcrane_ffi)
          || (is_uplcrane_ext_builtin b && not allow_uplcrane_ext)
          || (is_uplcrane_v2_builtin b && not allow_uplcrane_v2)
        in
        if disallowed then UplcraneFfiNotAllowed (string_of_builtin b) :: acc
        else acc
    | Apply (f, x) -> walk (walk acc f) x
    | Lambda (_, body) | Delay body | Force body -> walk acc body
    | Constr (_, fields) -> List.fold_left walk acc fields
    | Case (s, branches) -> List.fold_left walk (walk acc s) branches
    | Var _ | Constant _ | Error -> acc
  in
  List.rev (walk [] term)

(** Main structural validation *)
let validate_structure_gated ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext term =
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
  let issues = issues @ find_invalid_constr_tags term in
  let issues =
    issues
    @ find_uplcrane_violations ~allow_uplcrane_v2 ~allow_uplcrane_ffi
        ~allow_uplcrane_ext term
  in
  
  (* Classify by severity *)
  let classify issue =
    match issue with
    | UnusedBinding _ -> Warning
    | FreeVariable _ -> SevError
    | InvalidConstrTag _ -> SevError
    | UplcraneFfiNotAllowed _ -> SevError
    | DuplicateBinderUnique _ -> SevError
    | RedundantForceDelay -> Warning
    | DeepNesting _ -> Warning
    | LargeConstant _ -> Warning
    | ExcessiveBuiltinApplications _ -> Warning
    | MissingErrorHandler _ -> Warning
    (* DEF-A-08 / decision D-3: demoted from SevError. The pattern
       [\_. f (x x)] matches legal UPLC that merely looks like a Y
       combinator application, so an error here rejects valid programs;
       it is advisory only. *)
    | MissingDelayInRecursion -> Warning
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
  | MissingErrorHandler desc ->
      Printf.sprintf "Missing error handler: %s" desc
  | DeepNesting (actual, max) ->
      Printf.sprintf "Deep nesting detected: %d levels (recommended max: %d)" actual max
  | LargeConstant (desc, size) ->
      Printf.sprintf "Large constant %s: %d elements/bytes" desc size
  | MissingDelayInRecursion ->
      "Missing delay in recursive call (will cause infinite loop)"
  | ExcessiveBuiltinApplications count ->
      Printf.sprintf "Excessive builtin applications: %d (consider optimizing)" count
  | UnreachableCode desc ->
      Printf.sprintf "Unreachable code: %s" desc
  | InvalidConstrTag tag ->
      Printf.sprintf "Invalid CIP-85 constructor tag (must be >= 0): %d" tag
  | UplcraneFfiNotAllowed name ->
      Printf.sprintf
        "FFI-E4001: uplcrane builtin %s requires target uplcrane-v1 / uplcrane-v1-ext / \
         uplcrane-v2; refusing on Cardano target"
        name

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

let validate_structure term =
  validate_structure_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false
    term

(** Validate program structure *)
let validate_program_structure prog =
  validate_structure prog.term

let validate_program_structure_gated ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext prog =
  validate_structure_gated ~allow_uplcrane_v2 ~allow_uplcrane_ffi
    ~allow_uplcrane_ext prog.term
