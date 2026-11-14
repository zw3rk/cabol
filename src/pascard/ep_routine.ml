(* EP-PASCARD M3 — routine validation and inline expansion.

   Procedures and functions inline at AST level before checking, so the
   checker and lowering never see them. [expand] validates the routine
   section (domain errors carry PASC-EP-E014) and splices every call:
   procedure calls become their body's statements with arguments
   substituted for parameters; function calls become their result
   expression. Bodies contain no calls (the no-recursion rule) and no
   casts; calls sit as whole statements of the main block (M3 subset —
   branch positions cannot splice a statement list). Argument kinds
   surface where the substituted argument is checked (E008 at the
   caller's span). Uncalled routines are structure-validated only. *)

open Ep_syntax

type error = { code : string; message : string; at : span }

let err code at message = Error { code; message; at }

let canon s = String.lowercase_ascii s

let expr_at : expr -> span = function
  | Path p -> p.at
  | Int i -> i.at
  | Str s -> s.at
  | Call c -> c.at

type kind = K_bool | K_value

type routine =
  | Proc of { params : (ident * dotted) list; body : stmt list }
  | Func of {
      params : (ident * dotted) list;
      return_kind : kind;
      result : expr;
    }

type table = (string * routine) list

(* Parameter and return types are bare locked value names ([PosixTime],
   [PaymentKeyHash]) or [Boolean] for function returns. Records and
   subranges are not passable in M3. *)
let kind_of_typename (d : dotted) : kind option =
  match d.segments with
  | [ name ] -> (
      match canon name with
      | "boolean" -> Some K_bool
      | "paymentkeyhash" | "posixtime" -> Some K_value
      | _ -> None)
  | _ -> None

let kind_name = function K_bool -> "Boolean" | K_value -> "a value type"

let find_routine (table : table) name =
  match List.find_opt (fun (n, _) -> String.equal n (canon name)) table with
  | None -> None
  | Some (_, routine) -> Some routine

let no_calls_here name =
  Printf.sprintf "routine bodies contain no calls ('%s' here)" name

let rec expr_has_routine_call table : expr -> (ident * span) option =
  function
  | Path _ | Int _ | Str _ -> None
  | Call { name; args; at } -> (
      match find_routine table name.text with
      | Some _ -> Some (name, at)
      | None -> exprs_have_routine_call table args)

and exprs_have_routine_call table = function
  | [] -> None
  | e :: rest -> (
      match expr_has_routine_call table e with
      | Some _ as found -> found
      | None -> exprs_have_routine_call table rest)

let rec stmt_has_routine_call table : stmt -> (ident * span) option =
  function
  | CallStmt { name; at; _ } -> Some (name, at)
  | Require r -> exprs_have_routine_call table r.args
  | If i -> (
      match expr_has_routine_call table i.cond with
      | Some _ as found -> found
      | None -> (
          match stmt_has_routine_call table i.then_branch with
          | Some _ as found -> found
          | None -> (
              match i.else_branch with
              | None -> None
              | Some s -> stmt_has_routine_call table s)))
  | Assign _ | Assign_output _ | Accept _ | Reject _ -> None
  | ResultAssign r -> expr_has_routine_call table r.value
  | Case c -> (
      match expr_has_routine_call table c.scrutinee with
      | Some _ as found -> found
      | None ->
          let rec arms = function
            | [] -> None
            | (arm : case_arm) :: rest -> (
                match stmts_have_routine_call table arm.arm_body with
                | Some _ as found -> found
                | None -> arms rest)
          and stmts_have_routine_call table = function
            | [] -> None
            | s :: rest -> (
                match stmt_has_routine_call table s with
                | Some _ as found -> found
                | None -> stmts_have_routine_call table rest)
          in
          arms c.arms)

(* A parameter is a value: [limit.field] is meaningless. *)
let param_path_with_selectors params =
  let is_param root =
    List.exists
      (fun ((p : ident), _) -> String.equal (canon p.text) (canon root))
      params
  in
  let rec in_expr : expr -> (ident * span) option = function
    | Path { root; selectors = _ :: _; at } when is_param root.text ->
        Some (root, at)
    | Path _ | Int _ | Str _ -> None
    | Call { args; _ } -> in_args args
  and in_args = function
    | [] -> None
    | e :: rest -> (
        match in_expr e with
        | Some _ as found -> found
        | None -> in_args rest)
  and in_stmt : stmt -> (ident * span) option = function
    | Require r -> in_args r.args
    | If i -> (
        match in_expr i.cond with
        | Some _ as found -> found
        | None -> (
            match in_stmt i.then_branch with
            | Some _ as found -> found
            | None -> (
                match i.else_branch with
                | None -> None
                | Some s -> in_stmt s)))
    | ResultAssign r -> in_expr r.value
    | Assign _ | Assign_output _ | Accept _ | Reject _ | CallStmt _ -> None
    | Case c -> (
        match in_expr c.scrutinee with
        | Some _ as found -> found
        | None ->
            let rec arm_list = function
              | [] -> None
              | (arm : case_arm) :: rest -> (
                  match stmt_list arm.arm_body with
                  | Some _ as found -> found
                  | None -> arm_list rest)
            and stmt_list = function
              | [] -> None
              | s :: rest -> (
                  match in_stmt s with
                  | Some _ as found -> found
                  | None -> stmt_list rest)
            in
            arm_list c.arms)
  in
  in_stmt

let is_predicate predicates name =
  List.exists
    (fun p -> String.equal (canon p) (canon name))
    predicates

let expr_kind predicates table : expr -> kind option = function
  | Path _ | Int _ | Str _ -> Some K_value
  | Call { name; args = _; _ } -> (
      match find_routine table name.text with
      | Some (Func f) -> Some f.return_kind
      | Some (Proc _) -> None
      | None -> (
          match canon name.text with
          | "and" | "or" | "not" -> Some K_bool
          | "=" | "<>" | "<" | "<=" | ">" | ">=" -> Some K_bool
          | _ -> if is_predicate predicates name.text then Some K_bool else None))

(* --- Validation. --- *)

let check_params (params : (ident * dotted) list) : (unit, error) result =
  let seen_p = ref [] in
  let rec go = function
    | [] -> Ok ()
    | ((p : ident), t) :: rest ->
        if List.mem (canon p.text) !seen_p then
          err "PASC-EP-E014" p.at
            (Printf.sprintf "duplicate parameter '%s'" p.text)
        else (
          seen_p := canon p.text :: !seen_p;
          (match kind_of_typename t with
          | Some _ -> go rest
          | None ->
              err "PASC-EP-E014" t.at
                (Printf.sprintf
                   "parameter '%s' needs a bare value type (PosixTime, \
                    PaymentKeyHash)"
                   p.text)))
  in
  go params

let check_proc_body table params body : (unit, error) result =
  let rec check = function
    | [] -> Ok ()
    | stmt :: rest -> (
        match check_one stmt with
        | Error _ as e -> e
        | Ok () -> check rest)
  and check_one = function
    | Assign a ->
        err "PASC-EP-E014" a.at
          "a checked cast never sits in a routine body; casts precede \
           the policy"
    | Assign_output a ->
        err "PASC-EP-E014" a.at
          "a checked cast never sits in a routine body; casts precede \
           the policy"
    | CallStmt { name; _ } ->
        err "PASC-EP-E014" name.at (no_calls_here name.text)
    | ResultAssign r ->
        err "PASC-EP-E014" r.at
          "a result assignment sits in a function body, not a procedure"
    | Require _ as stmt -> (
        match stmt_has_routine_call table stmt with
        | Some (n, a) -> err "PASC-EP-E014" a (no_calls_here n.text)
        | None -> (
            match param_path_with_selectors params stmt with
            | Some (root, a) ->
                err "PASC-EP-E014" a
                  (Printf.sprintf "parameter '%s' is a value, not a record"
                     root.text)
            | None -> Ok ()))
    | If i -> (
        match expr_has_routine_call table i.cond with
        | Some (n, a) -> err "PASC-EP-E014" a (no_calls_here n.text)
        | None -> (
            match check_one i.then_branch with
            | Error _ as e -> e
            | Ok () -> (
                match i.else_branch with
                | None -> Ok ()
                | Some s -> check_one s)))
    | Accept _ | Reject _ -> Ok ()
    | Case c -> (
        match expr_has_routine_call table c.scrutinee with
        | Some (n, a) -> err "PASC-EP-E014" a (no_calls_here n.text)
        | None -> check_arm_list c.arms)
  and check_arm_list = function
    | [] -> Ok ()
    | (arm : case_arm) :: rest -> (
        match check arm.arm_body with
        | Error _ as e -> e
        | Ok () -> check_arm_list rest)
  in
  check body

let check_func_body table (name : ident) params body :
    (expr, error) result =
  match body with
  | [ ResultAssign r ]
    when String.equal (canon r.target.text) (canon name.text) -> (
      match expr_has_routine_call table r.value with
      | Some (n, a) -> err "PASC-EP-E014" a (no_calls_here n.text)
      | None -> (
          match param_path_with_selectors params (ResultAssign r) with
          | Some (root, a) ->
              err "PASC-EP-E014" a
                (Printf.sprintf "parameter '%s' is a value, not a record"
                   root.text)
          | None -> Ok r.value))
  | _ ->
      err "PASC-EP-E014" name.at
        (Printf.sprintf "a function body is one '%s := <expr>;' assignment"
           name.text)

let validate_routines predicates (decls : routine_decl list) :
    (table, error) result =
  (* Skeleton first: body validation resolves calls against every
     declared name. Placeholder kinds are never consulted — validated
     bodies contain no routine calls. *)
  let skeleton : table =
    List.map
      (fun d ->
        match d with
        | Procedure r ->
            (canon r.name.text, Proc { params = r.params; body = r.body })
        | Function r ->
            ( canon r.name.text,
              Func
                {
                  params = r.params;
                  return_kind = K_value;
                  result = Int { value = Z.zero; at = r.at };
                } ))
      decls
  in
  let seen = ref [] in
  let table = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !table)
    | decl :: rest ->
        let name, params =
          match decl with
          | Procedure r -> (r.name, r.params)
          | Function r -> (r.name, r.params)
        in
        if List.mem (canon name.text) !seen then
          err "PASC-EP-E014" name.at
            (Printf.sprintf "duplicate routine '%s'" name.text)
        else if is_predicate predicates name.text then
          err "PASC-EP-E014" name.at
            (Printf.sprintf "routine '%s' shadows a predicate" name.text)
        else
          match check_params params with
          | Error _ as e -> e
          | Ok () -> (
              seen := canon name.text :: !seen;
              match decl with
              | Procedure r -> (
                  match check_proc_body skeleton params r.body with
                  | Error _ as e -> e
                  | Ok () ->
                      table :=
                        (canon name.text, Proc { params; body = r.body })
                        :: !table;
                      go rest)
              | Function r -> (
                  match check_func_body skeleton name params r.body with
                  | Error _ as e -> e
                  | Ok result -> (
                      match kind_of_typename r.return_type with
                      | None ->
                          err "PASC-EP-E014" r.return_type.at
                            (Printf.sprintf
                               "function '%s' needs a bare return type \
                                (Boolean, PosixTime, PaymentKeyHash)"
                               name.text)
                      | Some declared -> (
                          match expr_kind predicates skeleton result with
                          | Some actual when actual <> declared ->
                              err "PASC-EP-E014" (expr_at result)
                                (Printf.sprintf
                                   "function '%s' declares %s but returns %s"
                                   name.text
                                   (kind_name declared)
                                   (kind_name actual))
                          | _ ->
                              table :=
                                ( canon name.text,
                                  Func { params; return_kind = declared; result }
                                )
                                :: !table;
                              go rest))))
  in
  go decls

(* --- Expansion. --- *)

(* Substitute arguments for bare parameter roots. Parameter paths with
   selectors are refused at validation, so every [Path] root here is
   either a substituted parameter or a caller-scope name. *)
let rec subst_expr (args : (string * expr) list) : expr -> expr = function
  | Path { root; selectors = []; _ } as e -> (
      match
        List.find_opt (fun (p, _) -> String.equal p (canon root.text)) args
      with
      | Some (_, arg) -> arg
      | None -> e)
  | Path _ as e -> e
  | Int _ as e -> e
  | Str _ as e -> e
  | Call c -> Call { c with args = List.map (subst_expr args) c.args }

let rec subst_stmt (args : (string * expr) list) : stmt -> stmt = function
  | Require r ->
      Require { r with args = List.map (subst_expr args) r.args }
  | If i ->
      If
        {
          i with
          cond = subst_expr args i.cond;
          then_branch = subst_stmt args i.then_branch;
          else_branch = Option.map (subst_stmt args) i.else_branch;
        }
  | (Assign _ | Assign_output _ | Accept _ | Reject _ | CallStmt _
    | ResultAssign _) as s ->
      s
  | Case c ->
      Case
        {
          c with
          scrutinee = subst_expr args c.scrutinee;
          arms =
            List.map
              (fun (arm : case_arm) ->
                { arm with arm_body = List.map (subst_stmt args) arm.arm_body })
              c.arms;
        }

let bind_args name params (args : expr list) at :
    ((string * expr) list, error) result =
  if List.length args <> List.length params then
    err "PASC-EP-E014" at
      (Printf.sprintf "'%s' takes %d argument(s), got %d" name
         (List.length params) (List.length args))
  else
    Ok
      (List.map2
         (fun ((p : ident), _) arg -> (canon p.text, arg))
         params args)

let rec expand_expr table : expr -> (expr, error) result = function
  | (Path _ | Int _ | Str _) as e -> Ok e
  | Call { name; args; at } -> (
      match expand_args table args with
      | Error _ as e -> e
      | Ok args -> (
          match find_routine table name.text with
          | None -> Ok (Call { name; args; at })
          | Some (Proc _) ->
              err "PASC-EP-E014" name.at
                (Printf.sprintf
                   "'%s' is a procedure: it returns nothing, call it as a \
                    statement"
                   name.text)
          | Some (Func f) -> (
              match bind_args name.text f.params args at with
              | Error _ as e -> e
              | Ok bound -> Ok (subst_expr bound f.result))))

and expand_args table = function
  | [] -> Ok []
  | e :: rest -> (
      match expand_expr table e with
      | Error _ as e -> e
      | Ok e -> (
          match expand_args table rest with
          | Error _ as e -> e
          | Ok rest -> Ok (e :: rest)))

(* Branch positions hold one statement: a call there cannot splice. *)
and expand_branch table : stmt -> (stmt, error) result = function
  | CallStmt { name; _ } ->
      err "PASC-EP-E014" name.at
        (Printf.sprintf
           "'%s' sits as a whole statement of the main block, not in \
            branch position"
           name.text)
  | Require r -> (
      match expand_args table r.args with
      | Error _ as e -> e
      | Ok args -> Ok (Require { r with args }))
  | If i -> (
      match expand_expr table i.cond with
      | Error _ as e -> e
      | Ok cond -> (
          match expand_branch table i.then_branch with
          | Error _ as e -> e
          | Ok then_branch -> (
              match i.else_branch with
              | None -> Ok (If { i with cond; then_branch })
              | Some s -> (
                  match expand_branch table s with
                  | Error _ as e -> e
                  | Ok else_branch ->
                      Ok
                        (If
                           {
                             i with
                             cond;
                             then_branch;
                             else_branch = Some else_branch;
                           })))))
  | (Assign _ | Assign_output _ | Accept _ | Reject _ | ResultAssign _) as s ->
      Ok s
  | Case c -> (
      match expand_expr table c.scrutinee with
      | Error _ as e -> e
      | Ok scrutinee -> (
          match expand_arms table c.arms with
          | Error _ as e -> e
          | Ok arms -> Ok (Case { c with scrutinee; arms })))

and expand_arms table = function
  | [] -> Ok []
  | (arm : case_arm) :: rest -> (
      match expand_arm_body table arm.arm_body with
      | Error _ as e -> e
      | Ok arm_body -> (
          match expand_arms table rest with
          | Error _ as e -> e
          | Ok rest -> Ok ({ arm with arm_body } :: rest)))

and expand_arm_body table = function
  | [] -> Ok []
  | s :: rest -> (
      match expand_branch table s with
      | Error _ as e -> e
      | Ok s -> (
          match expand_arm_body table rest with
          | Error _ as e -> e
          | Ok rest -> Ok (s :: rest)))

and expand_top table : stmt -> (stmt list, error) result = function
  | CallStmt { name; args; at } -> (
      match find_routine table name.text with
      | None ->
          err "PASC-EP-E014" name.at
            (Printf.sprintf "unknown routine '%s'" name.text)
      | Some (Func _) ->
          err "PASC-EP-E014" name.at
            (Printf.sprintf "'%s' is a function: call it in an expression"
               name.text)
      | Some (Proc p) -> (
          match expand_args table args with
          | Error _ as e -> e
          | Ok args -> (
              match bind_args name.text p.params args at with
              | Error _ as e -> e
              | Ok bound -> Ok (List.map (subst_stmt bound) p.body))))
  | Require r -> (
      match expand_args table r.args with
      | Error _ as e -> e
      | Ok args -> Ok [ Require { r with args } ])
  | If i -> (
      match expand_branch table (If i) with
      | Error _ as e -> e
      | Ok s -> Ok [ s ])
  | Case c -> (
      match expand_branch table (Case c) with
      | Error _ as e -> e
      | Ok s -> Ok [ s ])
  | (Assign _ | Assign_output _ | Accept _ | Reject _ | ResultAssign _) as s ->
      Ok [ s ]

let expand ~predicates (prog : program) : (program, error) result =
  match validate_routines predicates prog.routines with
  | Error _ as e -> e
  | Ok table -> (
      let rec expand_body = function
        | [] -> Ok []
        | stmt :: rest -> (
            match expand_top table stmt with
            | Error _ as e -> e
            | Ok stmts -> (
                match expand_body rest with
                | Error _ as e -> e
                | Ok rest -> Ok (stmts @ rest)))
      in
      match expand_body prog.body with
      | Error _ as e -> e
      | Ok body -> Ok { prog with routines = []; body })
