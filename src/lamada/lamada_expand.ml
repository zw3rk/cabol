open Lamada_ast

let max_nodes = 100_000
let max_expansions = 4096
let max_depth = 64
let max_eval_steps = 50_000

let refuse ?help ?related code sp msg = Lamada_ast.refuse ?help ?related code sp msg

type budget = { mutable nodes : int; mutable expansions : int }

let tick ?(code = "LAMA-E-MACRO-FUEL") b sp =
  b.nodes <- b.nodes - 1;
  if b.nodes < 0 then refuse code sp "macro expansion node budget exhausted"

let fresh_counter = ref 0
let fresh_gensym () =
  incr fresh_counter;
  "lama$" ^ string_of_int !fresh_counter

let fresh_gensym_prefixed prefix =
  incr fresh_counter;
  let clean =
    String.map
      (fun c ->
        if
          (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9') || c = '_' || c = '-'
        then c
        else '-')
      prefix
  in
  let clean = if clean = "" then "gensym" else clean in
  "lama$" ^ clean ^ "$" ^ string_of_int !fresh_counter

let fresh_scope () =
  incr fresh_counter;
  !fresh_counter

let keywords =
  [
    "lambda"; "let"; "let*"; "letrec"; "if"; "begin"; "and"; "or"; "not";
    "match"; "match-list"; "ann"; "decode"; "quote"; "quasiquote"; "unquote";
    "unquote-splicing"; "defmacro"; "gensym"; "cond";
    "define";
    "define-validator"; "define-record"; "define-variant"; "define-enum";
    "define-param"; "define-syntax"; "define-syntax-rule"; "define-invariant";
    "module"; "require"; "syntax-rules"; "set!"; "error"; "...";
  ]

let is_keyword n = List.mem n keywords

(* ---------- pattern matching ---------- *)

type pat_val = VOne of sx | VList of pat_val list

let patvars_of_pattern ~literals pat =
  let rec go acc = function
    | { sx_node = SIdent n; _ } when n <> "_" && n <> "..." && not (List.mem n literals) -> n :: acc
    | { sx_node = SDefRef n; _ } when n <> "_" && n <> "..." && not (List.mem n literals) -> n :: acc
    | { sx_node = SList xs; _ } -> List.fold_left go acc xs
    | _ -> acc
  in
  (* Exclude the pattern keyword head (macro name) at top level. *)
  let pat =
    match pat.sx_node with
    | SList (_h :: rest) -> { pat with sx_node = SList rest }
    | _ -> pat
  in
  go [] pat

let rec lookup_val name = function
  | [] -> None
  | (n, v) :: _ when n = name -> Some v
  | _ :: rest -> lookup_val name rest

let rec match_pat ~budget ~literals ~bound pat input bindings =
  tick budget pat.sx_span;
  tick budget input.sx_span;
  match pat.sx_node with
  | SIdent "_" -> Some bindings
  | SIdent n when List.mem n literals ->
      (match name_of input with
      | Some m when m = n
          && (match input.sx_node with
              | SDefRef _ -> true
              | _ -> not (List.mem n bound)) -> Some bindings
      | _ -> None)
  | SIdent n ->
      (match lookup_val n bindings with
      | Some (VOne prev) ->
          if prev.sx_id = input.sx_id then Some bindings else None
      | Some _ -> None
      | None -> Some ((n, VOne input) :: bindings))
  | SList pats ->
      (match input.sx_node with
      | SList inputs -> match_seq ~budget ~literals ~bound pats inputs bindings
      | _ -> None)
  | SInt a -> (match input.sx_node with SInt b when Z.equal a b -> Some bindings | _ -> None)
  | SBool a -> (match input.sx_node with SBool b when a = b -> Some bindings | _ -> None)
  | SStr a -> (match input.sx_node with SStr b when a = b -> Some bindings | _ -> None)
  | SBytes a ->
      (match input.sx_node with SBytes b when Bytes.equal a b -> Some bindings | _ -> None)
  | SDefRef n -> match_pat ~budget ~literals ~bound (ident pat.sx_span n) input bindings

and match_seq ~budget ~literals ~bound pats inputs bindings =
  (match pats with p :: _ -> tick budget p.sx_span | [] -> ());
  match pats with
  | [] -> if inputs = [] then Some bindings else None
  | [ p ] -> (
      match p.sx_node with
      | SIdent "..." -> None
      | _ -> (match inputs with [ i ] -> match_pat ~budget ~literals ~bound p i bindings | _ -> None))
  | p :: { sx_node = SIdent "..."; _ } :: rest when not (is_ident p "...") ->
      let suffix_len = List.length rest in
      if List.length inputs < suffix_len then None
      else begin
        let n_rep = List.length inputs - suffix_len in
        let rep_inputs, suffix_inputs = split_at n_rep inputs in
        if n_rep = 0 then begin
          (* Bind every pattern var in p to empty VList, preserving
             nesting by recursing into sublists. *)
          let rec empty_vars acc = function
            | { sx_node = SIdent n; _ } when n <> "_" && n <> "..." && not (List.mem n literals) -> (n, VList []) :: acc
            | { sx_node = SDefRef n; _ } when n <> "_" && n <> "..." && not (List.mem n literals) -> (n, VList []) :: acc
            | { sx_node = SList xs; _ } -> List.fold_left empty_vars acc xs
            | _ -> acc
          in
          let empty_bindings = empty_vars [] p in
          let merged =
            List.fold_left (fun acc (n,v) -> (n,v) :: List.remove_assoc n acc) bindings empty_bindings
          in
          match_seq ~budget ~literals ~bound rest suffix_inputs merged
        end else begin
          let rec collect inputs acc =
            tick budget p.sx_span;
            match inputs with
            | [] ->
                Some (List.map (fun (n,v) -> match v with VList vs -> (n, VList (List.rev vs)) | VOne _ -> (n,v)) acc)
            | i :: tl -> (
                match match_pat ~budget ~literals ~bound p i [] with
                | None -> None
                | Some b -> collect tl (merge_vals acc b))
          in
          match collect rep_inputs [] with
          | None -> None
          | Some rep_bindings ->
              let merged = merge_into bindings rep_bindings n_rep in
              (match merged with
              | None -> None
              | Some b1 -> match_seq ~budget ~literals ~bound rest suffix_inputs b1)
        end
      end
  | p :: rest -> (
      match inputs with
      | [] -> None
      | i :: tl -> (
          match match_pat ~budget ~literals ~bound p i bindings with
          | None -> None
          | Some b -> match_seq ~budget ~literals ~bound rest tl b))

and split_at n xs =
  let rec take n acc = function
    | [] -> (List.rev acc, [])
    | x :: tl when n > 0 -> take (n - 1) (x :: acc) tl
    | xs -> (List.rev acc, xs)
  in
  take n [] xs

and merge_vals acc b =
  List.fold_left
    (fun acc (n, v) ->
      match lookup_val n acc with
      | None -> (n, VList [ v ]) :: acc
      | Some (VList vs) ->
          (n, VList (v :: vs)) :: List.remove_assoc n acc
      | Some (VOne _) -> (n, VList [ v ]) :: List.remove_assoc n acc)
    acc b

and merge_into bindings rep_bindings _n =
  Some
    (List.fold_left
       (fun acc (n, v) ->
         match lookup_val n acc with
         | None -> (n, v) :: acc
         | Some _ -> (n, v) :: List.remove_assoc n acc)
       bindings rep_bindings)

(* ---------- template instantiation ---------- *)

let rec clone_tick b sx =
  tick b sx.sx_span;
  match sx.sx_node with
  | SList xs -> { sx with sx_id = node_counter (); sx_node = SList (List.map (clone_tick b) xs) }
  | _ -> { sx with sx_id = node_counter () }

let patvars_in_template tmpl patvar_names =
  let rec go acc = function
    | { sx_node = SIdent n; _ } when List.mem n patvar_names -> n :: acc
    | { sx_node = SList xs; _ } -> List.fold_left go acc xs
    | _ -> acc
  in
  go [] tmpl

(* Wave P1: template-originated nodes are stamped with the macro
    invocation ([~call_span]) span; [sx_def_span] keeps the original
    template span so errors can cite the definition site. *)
let inst_template b ~call_span ~bindings ~patvar_names tmpl =
  let scope = fresh_scope () in
  let stamp t =
    { (mk ~scopes:[ scope ] call_span t.sx_node) with sx_def_span = Some t.sx_span } in
  let rec inst env t =
    tick b t.sx_span;
    match t.sx_node with
    | SIdent n when List.mem n patvar_names -> (
        match lookup_val n env with
        | Some (VOne sx) -> { (clone_tick b sx) with sx_span = sx.sx_span }
        | Some (VList _) ->
            refuse "LAMA-E-MACRO-ELLIPSIS" call_span
              ("pattern variable " ^ n ^ " used without matching ellipsis, at macro call")
        | None ->
            refuse "LAMA-E-MACRO-ELLIPSIS" call_span
              ("unbound pattern variable " ^ n ^ ", at macro call"))
    | SIdent "..." ->
        refuse "LAMA-E-MACRO-ELLIPSIS" call_span "dangling ellipsis in template, at macro call"
    | SIdent n -> stamp t |> fun x -> { x with sx_node = SIdent n }
    | SDefRef n -> stamp t |> fun x -> { x with sx_node = SDefRef n }
    | SList xs -> inst_list env t.sx_span xs
    | _ ->
        { t with
          sx_id = node_counter ();
          sx_scopes = scope :: t.sx_scopes;
          sx_span = call_span;
          sx_def_span = Some t.sx_span }
  and inst_list env sp xs =
    let rec go env = function
      | [] -> []
      | x :: { sx_node = SIdent "..."; _ } :: rest ->
          let vars = patvars_in_template x patvar_names in
          let with_depth =
            List.filter_map
              (fun n -> match lookup_val n env with Some v -> Some (n, v) | None -> None)
              vars
          in
          let lens =
            List.filter_map
              (fun (n, v) ->
                match v with VList vs -> Some (n, List.length vs) | VOne _ -> None)
              with_depth
          in
          if lens = [] then
            refuse "LAMA-E-MACRO-ELLIPSIS" x.sx_span
              "ellipsis over a template fragment with no repeated pattern variable";
          let count = snd (List.hd lens) in
          if List.exists (fun (_, l) -> l <> count) lens then
            refuse "LAMA-E-MACRO-ELLIPSIS" sp
              "mismatched ellipsis lengths in template";
          if
            List.exists
              (fun (n, v) ->
                (match v with VOne _ -> true | VList _ -> false)
                && List.mem n vars)
              with_depth
            && List.exists (fun (_, v) -> v = VOne x) []
          then ()
          else ignore ();
          let arrays =
            List.map
              (fun (n, v) ->
                match v with VList vs -> (n, Some (Array.of_list vs)) | VOne _ -> (n, None))
              with_depth
          in
          List.concat
            (List.init count (fun i ->
                 tick b x.sx_span;
                 let env' =
                   List.fold_left
                     (fun e (n, arr) ->
                       match arr with
                       | Some a ->
                           let elem = if i < Array.length a then a.(i) else VList [] in
                           (n, elem) :: List.remove_assoc n e
                       | None -> e)
                     env arrays
                 in
                 [ inst env' x ]))
          @ go env rest
      | x :: rest -> inst env x :: go env rest
    in
    let node = SList (go env xs) in
    tick b sp;
    { (mk ~scopes:[ scope ] call_span node) with sx_def_span = Some sp }
  in
  inst bindings tmpl

(* Alpha-rename template-bound identifiers; free template references
   become [SDefRef] (definition-site resolution). Pattern variables are
   left as placeholders for substitution. *)
let binder_name = function
  | { sx_node = SIdent n; _ } | { sx_node = SDefRef n; _ } -> Some n
  | { sx_node = SList (({ sx_node = SIdent n; _ } | { sx_node = SDefRef n; _ }) :: _); _ } -> Some n
  | _ -> None

let param_binders params =
  List.filter_map binder_name params

let alpha_rename ?budget tmpl patvar_names =
  let rec go renames t =
    (match budget with Some b -> tick b t.sx_span | None -> ());
    match t.sx_node with
    | SIdent n ->
        if List.mem n patvar_names then t
        else if List.mem_assoc n renames then
          mk t.sx_span (SIdent (List.assoc n renames))
        else if is_keyword n then t
        else mk t.sx_span (SDefRef n)
    | SDefRef _ -> t
    | SList (h :: rest) -> (
        match name_of h with
        | Some "lambda" -> (
            match rest with
            | params_sx :: body ->
                let params = match list_of params_sx with Some ps -> ps | None -> [] in
                let binders = param_binders params in
                let renames' = add_renames binders renames in
                let params' =
                  List.map (rename_binder renames' patvar_names) params
                in
                mk t.sx_span
                  (SList
                     (h :: mk t.sx_span (SList params') :: List.map (go renames') body))
            | _ -> go_list renames t)
        | Some ("let" | "let*" | "letrec") -> (
            match rest with
            | binds_sx :: body -> (
                let binds = match list_of binds_sx with Some bs -> bs | None -> [] in
                let binder_names =
                  List.filter_map
                    (fun b ->
                      match list_of b with
                      | Some (nm :: _) -> binder_name nm
                      | _ -> None)
                    binds
                in
                let (binds', body_renames) =
                  if name_of h = Some "let*" then begin
                    let rec go_binds acc_renames = function
                      | [] -> ([], acc_renames)
                      | b :: tl -> (
                          match list_of b with
                          | Some (nm :: rhs) ->
                              let rhs' = List.map (go acc_renames) rhs in
                              let acc' =
                                (match binder_name nm with
                                 | Some bn -> add_renames [bn] acc_renames
                                 | None -> acc_renames)
                              in
                              let (tl', final_renames) = go_binds acc' tl in
                              (mk b.sx_span
                                 (SList (rename_binder acc' patvar_names nm :: rhs'))
                               :: tl', final_renames)
                          | _ ->
                              let (tl', final_renames) = go_binds acc_renames tl in
                              (go acc_renames b :: tl', final_renames))
                    in
                    go_binds renames binds
                  end else begin
                    let renames_body = add_renames binder_names renames in
                    let rhs_renames =
                      if name_of h = Some "letrec" then renames_body else renames
                    in
                    let binds' =
                      List.map
                        (fun b ->
                          match list_of b with
                          | Some (nm :: rhs) ->
                              let rhs' = List.map (go rhs_renames) rhs in
                              mk b.sx_span
                                (SList (rename_binder renames_body patvar_names nm :: rhs'))
                          | _ -> go renames b)
                        binds
                    in
                    (binds', renames_body)
                  end
                in
                mk t.sx_span
                  (SList
                     (h :: mk t.sx_span (SList binds') :: List.map (go body_renames) body)))
            | _ -> go_list renames t)
        | Some "match" -> (
            match rest with
            | scrut :: arms ->
                let arms' =
                  List.map
                    (fun arm ->
                      match list_of arm with
                      | Some (pat :: body) -> (
                          match list_of pat with
                          | Some (head :: binders) ->
                              let bnames = param_binders binders in
                              let renames' = add_renames bnames renames in
                              let pat' =
                                mk pat.sx_span
                                  (SList
                                     (head
                                      :: List.map
                                           (rename_binder renames' patvar_names)
                                           binders))
                              in
                              mk arm.sx_span
                                (SList (pat' :: List.map (go renames') body))
                          | _ -> go renames arm)
                      | _ -> go renames arm)
                    arms
                in
                mk t.sx_span (SList (h :: go renames scrut :: arms'))
            | _ -> go_list renames t)
        | Some "match-list" -> (
            match rest with
            | scrut :: arms ->
                let arms' =
                  List.map
                    (fun arm ->
                      match list_of arm with
                      | Some (pat :: body) -> (
                          match list_of pat with
                          | Some (head :: binders) ->
                              let bnames = param_binders binders in
                              let renames' = add_renames bnames renames in
                              let pat' =
                                mk pat.sx_span
                                  (SList
                                     (head
                                      :: List.map
                                           (rename_binder renames' patvar_names)
                                           binders))
                              in
                              mk arm.sx_span
                                (SList (pat' :: List.map (go renames') body))
                          | _ -> go renames arm)
                      | _ -> go renames arm)
                    arms
                in
                mk t.sx_span (SList (h :: go renames scrut :: arms'))
            | _ -> go_list renames t)
        | _ -> go_list renames t)
    | SList _ -> go_list renames t
    | _ -> t
  and go_list renames t =
    match t.sx_node with
    | SList xs -> mk t.sx_span (SList (List.map (go renames) xs))
    | _ -> go renames t
  and add_renames binders renames =
    List.fold_left
      (fun r n ->
        if n = "_" || List.mem n patvar_names then r
        else (n, fresh_gensym ()) :: r)
      renames binders
  and rename_binder renames patvars b =
    match binder_name b with
    | Some n when not (List.mem n patvars) && List.mem_assoc n renames ->
        let fresh = List.assoc n renames in
        (match b.sx_node with
        | SIdent _ -> mk b.sx_span (SIdent fresh)
        | SList (hd :: tl) ->
            mk b.sx_span (SList (mk hd.sx_span (SIdent fresh) :: tl))
        | _ -> b)
    | _ -> b
  in
  go [] tmpl

(* ---------- macro definitions & driver ---------- *)

type macro_clause = { pat : sx; tmpl : sx; literals : string list }

type param_spec = { ps_fixed : string list; ps_rest : string option }

type defmacro_info = {
  dm_params : param_spec;
  dm_body : sx list;
  dm_span : span;
}

type macro_def = {
  m_name : string;
  m_span : span;
  m_clauses : macro_clause list;
  m_defmacro : defmacro_info option;
}

let refuse_form sp msg = refuse "LAMA-E-MACRO-FORM" sp msg

(** Parameter list for [defmacro] / compile-time [lambda]: [(a b)],
    [(a . rest)], [(a b . rest)], or a bare rest identifier [args]. *)
let parse_param_spec ~sp params_sx =
  let binder_or_refuse sx =
    match binder_name sx with
    | Some n when n <> "." -> n
    | _ -> refuse_form sx.sx_span "parameter must be an identifier"
  in
  match params_sx.sx_node with
  | SIdent n | SDefRef n when n <> "." -> { ps_fixed = []; ps_rest = Some n }
  | SList xs ->
      let rec find_dot i = function
        | [] -> None
        | x :: _ when name_of x = Some "." -> Some i
        | _ :: tl -> find_dot (i + 1) tl
      in
      (match find_dot 0 xs with
      | None ->
          { ps_fixed = List.map binder_or_refuse xs; ps_rest = None }
      | Some i ->
          let fixed, _dot_and_rest = split_at i xs in
          (match List.drop (i + 1) xs with
          | [ rest_sx ] ->
              {
                ps_fixed = List.map binder_or_refuse fixed;
                ps_rest = Some (binder_or_refuse rest_sx);
              }
          | _ ->
              refuse_form sp
                "dotted parameter list must end in '. rest' with one rest name"))
  | _ ->
      refuse_form sp
        "parameters must be (name ...), (name ... . rest), or a rest identifier"

let parse_macro_def decl =
  match list_of decl with
  | Some ({ sx_node = SIdent "define-syntax"; _ } :: name_sx :: rest) -> (
      let name =
        match name_of name_sx with
        | Some n -> n
        | None -> refuse_form decl.sx_span "macro name must be an identifier"
      in
      match rest with
      | [ spec ] -> (
          match list_of spec with
          | Some ({ sx_node = SIdent "syntax-rules"; _ } :: lits_sx :: clauses) ->
              let literals =
                match list_of lits_sx with
                | Some xs ->
                    if not (List.for_all (fun x -> name_of x <> None) xs) then
                      refuse_form lits_sx.sx_span "syntax-rules literals must be identifiers";
                    List.filter_map name_of xs
                | None -> refuse_form lits_sx.sx_span "syntax-rules literals must be a list"
              in
              let clauses =
                List.map
                  (fun c ->
                    match list_of c with
                    | Some [ pat; tmpl ] -> { pat; tmpl; literals }
                    | _ ->
                        refuse_form c.sx_span
                          "syntax-rules clause must be (pattern template)")
                  clauses
              in
              Some
                { m_name = name; m_span = decl.sx_span; m_clauses = clauses;
                  m_defmacro = None }
          | _ ->
              refuse_form decl.sx_span
                "define-syntax expects (syntax-rules (lit ...) (pat tmpl) ...)")
      | _ ->
          refuse_form decl.sx_span
            "define-syntax expects (define-syntax name (syntax-rules ...))")
  | Some ({ sx_node = SIdent "define-syntax-rule"; _ } :: pat :: tmpl :: []) ->
      let clauses = [ { pat; tmpl; literals = [] } ] in
      let name =
        match list_of pat with
        | Some (h :: _) -> (
            match name_of h with
            | Some n -> n
            | None -> refuse_form decl.sx_span "macro name must be an identifier")
        | _ -> refuse_form decl.sx_span "malformed define-syntax-rule"
      in
      Some
        { m_name = name; m_span = decl.sx_span; m_clauses = clauses;
          m_defmacro = None }
  | Some ({ sx_node = SIdent "define-syntax-rule"; _ } :: _) ->
      refuse_form decl.sx_span "define-syntax-rule expects exactly (pattern template)"
  | Some ({ sx_node = SIdent "defmacro"; _ } :: name_sx :: params_sx :: body)
    when body <> [] ->
      let name =
        match name_of name_sx with
        | Some n -> n
        | None -> refuse_form decl.sx_span "defmacro name must be an identifier"
      in
      let dm_params = parse_param_spec ~sp:params_sx.sx_span params_sx in
      Some
        { m_name = name; m_span = decl.sx_span; m_clauses = [];
          m_defmacro =
            Some { dm_params; dm_body = body; dm_span = decl.sx_span } }
  | Some ({ sx_node = SIdent "defmacro"; _ } :: _) ->
      refuse_form decl.sx_span
        "defmacro expects (defmacro name (param ...) body ...)"
  | _ -> None

let check_template_form tmpl =
  let rec go = function
    | { sx_node = SIdent ("," | ",@"); sx_span = sp; _ } ->
        refuse_form sp
          "quasiquote unquote is not part of syntax-rules templates; use defmacro"
    | { sx_node = SList (h :: _); _ }
      when (match name_of h with
            | Some ("unquote" | "unquote-splicing") -> true
            | _ -> false) ->
        refuse_form h.sx_span
          "quasiquote unquote is not part of syntax-rules templates; use defmacro"
    | { sx_node = SList xs; _ } -> List.iter go xs
    | _ -> ()
  in
  go tmpl

let bound_names_of_params params_sx =
  match list_of params_sx with Some ps -> param_binders ps | None -> []

(* ---------- defmacro: fuel-bounded pure compile-time evaluator ----------
   Zero IO, zero host state mutation (browser-WASM safe). Each
   invocation gets [max_eval_steps] steps and shares the expansion
   [budget] node counter with the syntax-rules driver. *)

type cval =
  | CSx of sx
  | CClosure of clos
  | CPrim of string

and clos = {
  cl_params : param_spec;
  cl_body : sx list;
  cl_env : env;
}

and env = (string * cval ref) list

type eval_state = {
  budget : budget;
  call_span : span;
  def_span : span;
  mutable steps : int;
  caller_ids : (int, unit) Hashtbl.t;
}

let eval_refuse st ?help code _sp msg =
  refuse ?help
    ~related:
      [
        {
          Cabol_backend.Diagnostic.loc = st.def_span;
          message = "defmacro defined here";
        };
      ]
    code st.call_span msg

let tick_nodes st sp =
  st.budget.nodes <- st.budget.nodes - 1;
  if st.budget.nodes < 0 then
    eval_refuse st "LAMA-E-MACRO-BUDGET" sp
      "macro expansion node budget exhausted (defmacro)"

let tick_step st sp =
  tick_nodes st sp;
  st.steps <- st.steps - 1;
  if st.steps < 0 then
    eval_refuse st "LAMA-E-MACRO-FUEL" sp
      (Printf.sprintf
         "compile-time defmacro evaluation fuel exhausted (%d steps); \
          likely infinite recursion" max_eval_steps)

let lookup_env name env =
  match List.assoc_opt name env with Some r -> Some !r | None -> None

let extend_env names vals env =
  List.fold_left2 (fun e n v -> (n, ref v) :: e) env names vals

let sx_of_cval st sp = function
  | CSx sx -> sx
  | CClosure _ | CPrim _ ->
      eval_refuse st "LAMA-E-MACRO" sp
        "macro returned a procedure where syntax was expected"

let bool_cval sp b = CSx (mk sp (SBool b))
let int_cval sp n = CSx (mk sp (SInt n))
let str_cval sp s = CSx (mk sp (SStr s))
let sym_cval sp s = CSx (mk sp (SIdent s))

let truthy = function
  | CSx { sx_node = SBool false; _ } -> false
  | _ -> true

let int_of st sp = function
  | CSx { sx_node = SInt n; _ } -> n
  | _ -> eval_refuse st "LAMA-E-MACRO" sp "expected an integer in defmacro body"

let string_of st sp = function
  | CSx { sx_node = SStr s; _ } -> s
  | CSx { sx_node = SBytes b; _ } -> Bytes.to_string b
  | _ ->
      eval_refuse st "LAMA-E-MACRO" sp "expected a string in defmacro body"

let list_sxs_of st sp = function
  | CSx { sx_node = SList xs; _ } -> xs
  | _ ->
      eval_refuse st "LAMA-E-MACRO" sp
        "expected a proper list in defmacro body"

let rec sx_equal a b =
  match (a.sx_node, b.sx_node) with
  | SInt x, SInt y -> Z.equal x y
  | SBytes x, SBytes y -> Bytes.equal x y
  | SStr x, SStr y -> x = y
  | SBool x, SBool y -> x = y
  | (SIdent x | SDefRef x), (SIdent y | SDefRef y) -> x = y
  | SList xs, SList ys ->
      List.length xs = List.length ys && List.for_all2 sx_equal xs ys
  | _ -> false

let cval_equal a b =
  match (a, b) with
  | CSx x, CSx y -> sx_equal x y
  | CPrim x, CPrim y -> x = y
  | _ -> false

let cval_eq a b =
  match (a, b) with
  | CSx x, CSx y -> (
      match (x.sx_node, y.sx_node) with
      | SList _, SList _ -> x.sx_id = y.sx_id
      | _ -> sx_equal x y)
  | CPrim x, CPrim y -> x = y
  | CClosure _, CClosure _ -> false
  | _ -> false

let prim_names =
  [
    "cons"; "car"; "cdr"; "list"; "append"; "null?"; "pair?"; "length";
    "map"; "reverse"; "symbol?"; "number?"; "string?"; "boolean?";
    "equal?"; "eq?"; "symbol->string"; "string->symbol"; "string-append";
    "gensym"; "+"; "-"; "*"; "="; "<"; "<="; ">"; ">="; "not"; "error";
  ]

let is_prim_name n = List.mem n prim_names

let bind_params st spec args base_env sp =
  let n_fixed = List.length spec.ps_fixed in
  if List.length args < n_fixed then
    eval_refuse st "LAMA-E-MACRO" sp
      (Printf.sprintf "defmacro/lambda expected at least %d argument(s), got %d"
         n_fixed (List.length args));
  (match spec.ps_rest with
  | None when List.length args <> n_fixed ->
      eval_refuse st "LAMA-E-MACRO" sp
        (Printf.sprintf "defmacro/lambda expected %d argument(s), got %d"
           n_fixed (List.length args))
  | _ -> ());
  let rec take_drop n = function
    | [] -> ([], [])
    | x :: tl when n > 0 ->
        let head, tail = take_drop (n - 1) tl in
        (x :: head, tail)
    | xs -> ([], xs)
  in
  let fixed_vals, rest_vals = take_drop n_fixed args in
  let env = extend_env spec.ps_fixed fixed_vals base_env in
  match spec.ps_rest with
  | None -> env
  | Some rest_name ->
      let rest_sx = mk sp (SList (List.map (sx_of_cval st sp) rest_vals)) in
      (rest_name, ref (CSx rest_sx)) :: env

let rec apply_val st f args sp =
  match f with
  | CClosure cl ->
      let env = bind_params st cl.cl_params args cl.cl_env sp in
      eval_body st env cl.cl_body
  | CPrim name -> apply_prim st name args sp
  | CSx _ ->
      eval_refuse st "LAMA-E-MACRO" sp
        "attempt to call a non-procedure in defmacro body"

and apply_prim st name args sp =
  let arity want =
    if List.length args <> want then
      eval_refuse st "LAMA-E-MACRO" sp
        (Printf.sprintf "%s: expected %d argument(s), got %d" name want
           (List.length args))
  in
  let result_list sxs = CSx (mk sp (SList sxs)) in
  match name with
  | "cons" ->
      arity 2;
      (match args with
      | a :: b :: _ ->
          result_list (sx_of_cval st sp a :: list_sxs_of st sp b)
      | _ -> assert false)
  | "car" ->
      arity 1;
      (match list_sxs_of st sp (List.hd args) with
      | x :: _ -> CSx x
      | [] -> eval_refuse st "LAMA-E-MACRO" sp "car of empty list")
  | "cdr" ->
      arity 1;
      (match list_sxs_of st sp (List.hd args) with
      | _ :: tl -> result_list tl
      | [] -> eval_refuse st "LAMA-E-MACRO" sp "cdr of empty list")
  | "list" -> result_list (List.map (sx_of_cval st sp) args)
  | "append" ->
      let lists = List.map (list_sxs_of st sp) args in
      List.iter (fun xs -> List.iter (fun _ -> tick_nodes st sp) xs) lists;
      result_list (List.concat lists)
  | "reverse" ->
      arity 1;
      result_list (List.rev (list_sxs_of st sp (List.hd args)))
  | "length" ->
      arity 1;
      int_cval sp (Z.of_int (List.length (list_sxs_of st sp (List.hd args))))
  | "map" -> (
      match args with
      | f :: lists_cvals when lists_cvals <> [] ->
          let lists = List.map (list_sxs_of st sp) lists_cvals in
          let rec transpose = function
            | [] -> []
            | lists ->
                if List.exists (fun l -> l = []) lists then []
                else
                  let col = List.map List.hd lists in
                  let tails = List.map List.tl lists in
                  col :: transpose tails
          in
          let cols = transpose lists in
          let mapped =
            List.map
              (fun col ->
                tick_nodes st sp;
                sx_of_cval st sp
                  (apply_val st f (List.map (fun s -> CSx s) col) sp))
              cols
          in
          result_list mapped
      | _ -> eval_refuse st "LAMA-E-MACRO" sp "map: expected (map f list ...)")
  | "null?" ->
      arity 1;
      bool_cval sp (match args with [ v ] -> list_sxs_of st sp v = [] | _ -> assert false)
  | "pair?" ->
      arity 1;
      bool_cval sp
        (match args with
        | [ CSx { sx_node = SList (_ :: _); _ } ] -> true
        | _ -> false)
  | "symbol?" ->
      arity 1;
      bool_cval sp
        (match args with
        | [ CSx ({ sx_node = SIdent _ | SDefRef _; _ } as _sx) ] -> true
        | _ -> false)
  | "number?" ->
      arity 1;
      bool_cval sp
        (match args with [ CSx { sx_node = SInt _; _ } ] -> true | _ -> false)
  | "string?" ->
      arity 1;
      bool_cval sp
        (match args with [ CSx { sx_node = SStr _; _ } ] -> true | _ -> false)
  | "boolean?" ->
      arity 1;
      bool_cval sp
        (match args with [ CSx { sx_node = SBool _; _ } ] -> true | _ -> false)
  | "equal?" ->
      arity 2;
      bool_cval sp (cval_equal (List.nth args 0) (List.nth args 1))
  | "eq?" ->
      arity 2;
      bool_cval sp (cval_eq (List.nth args 0) (List.nth args 1))
  | "symbol->string" ->
      arity 1;
      (match args with
      | [ CSx { sx_node = SIdent n; _ } ] -> str_cval sp n
      | [ CSx { sx_node = SDefRef n; _ } ] -> str_cval sp n
      | _ ->
          eval_refuse st "LAMA-E-MACRO" sp "symbol->string: expected a symbol")
  | "string->symbol" ->
      arity 1;
      sym_cval sp (string_of st sp (List.hd args))
  | "string-append" ->
      str_cval sp (String.concat "" (List.map (string_of st sp) args))
  | "gensym" -> (
      match args with
      | [] -> sym_cval sp (fresh_gensym ())
      | [ v ] ->
          let prefix =
            match v with
            | CSx { sx_node = SStr s; _ } -> s
            | CSx { sx_node = SIdent s; _ } -> s
            | _ ->
                eval_refuse st "LAMA-E-MACRO" sp
                  "gensym: optional argument must be a string prefix"
          in
          sym_cval sp (fresh_gensym_prefixed prefix)
      | _ ->
          eval_refuse st "LAMA-E-MACRO" sp "gensym: expected 0 or 1 arguments")
  | "not" ->
      arity 1;
      bool_cval sp (not (truthy (List.hd args)))
  | "+" ->
      int_cval sp (List.fold_left Z.add Z.zero (List.map (int_of st sp) args))
  | "*" ->
      int_cval sp (List.fold_left Z.mul Z.one (List.map (int_of st sp) args))
  | "-" -> (
      match List.map (int_of st sp) args with
      | [] -> eval_refuse st "LAMA-E-MACRO" sp "-: expected at least 1 argument"
      | [ x ] -> int_cval sp (Z.neg x)
      | x :: rest -> int_cval sp (List.fold_left Z.sub x rest))
  | ("=" | "<" | "<=" | ">" | ">=") ->
      let ints = List.map (int_of st sp) args in
      if List.length ints < 2 then
        eval_refuse st "LAMA-E-MACRO" sp
          (name ^ ": expected at least 2 arguments");
      let ok_pair a b =
        let c = Z.compare a b in
        if name = "=" then c = 0
        else if name = "<" then c < 0
        else if name = "<=" then c <= 0
        else if name = ">" then c > 0
        else c >= 0
      in
      let rec chain = function
        | a :: (b :: _ as tl) -> ok_pair a b && chain tl
        | _ -> true
      in
      bool_cval sp (chain ints)
  | "error" ->
      let msg =
        match args with
        | [] -> "macro error"
        | [ v ] -> (
            match v with
            | CSx { sx_node = SStr s; _ } -> s
            | CSx sx -> Lamada_pp.to_string sx
            | _ -> "macro error")
        | _ ->
            String.concat " "
              (List.map
                 (fun v -> match v with CSx sx -> Lamada_pp.to_string sx | _ -> "")
                 args)
      in
      eval_refuse st "LAMA-E-MACRO" sp msg
  | _ ->
      eval_refuse st "LAMA-E-MACRO" sp ("unknown compile-time primitive " ^ name)

and qq_expand st env sx depth =
  tick_step st sx.sx_span;
  let rebuild head_name inner_depth =
    CSx
      (mk sx.sx_span
         (SList
            [
              ident sx.sx_span head_name;
              sx_of_cval st sx.sx_span (qq_expand st env inner_depth (depth - 1));
            ]))
  in
  match sx.sx_node with
  | SList [ h; inner ] when name_of h = Some "quasiquote" ->
      CSx
        (mk sx.sx_span
           (SList
              [
                ident sx.sx_span "quasiquote";
                sx_of_cval st sx.sx_span (qq_expand st env inner (depth + 1));
              ]))
  | SList [ h; inner ] when name_of h = Some "unquote" ->
      if depth = 1 then eval_expr st env inner else rebuild "unquote" inner
  | SList [ h; inner ] when name_of h = Some "unquote-splicing" ->
      if depth = 1 then
        eval_refuse st "LAMA-E-MACRO" sx.sx_span
          "unquote-splicing used outside a list template in quasiquote"
      else rebuild "unquote-splicing" inner
  | SList xs ->
      let elems =
        List.concat_map
          (fun el ->
            tick_step st el.sx_span;
            match el.sx_node with
            | SList [ h; inner ] when name_of h = Some "unquote-splicing" ->
                if depth = 1 then
                  list_sxs_of st el.sx_span (eval_expr st env inner)
                else
                  [
                    sx_of_cval st el.sx_span (qq_expand st env el depth);
                  ]
            | _ -> [ sx_of_cval st el.sx_span (qq_expand st env el depth) ])
          xs
      in
      CSx (mk sx.sx_span (SList elems))
  | _ -> CSx sx

and eval_body st env = function
  | [] -> bool_cval st.call_span false
  | [ e ] -> eval_expr st env e
  | e :: rest ->
      ignore (eval_expr st env e);
      eval_body st env rest

and eval_expr st env sx =
  tick_step st sx.sx_span;
  match sx.sx_node with
  | SInt _ | SBool _ | SStr _ | SBytes _ -> CSx sx
  | SIdent n -> (
      match lookup_env n env with
      | Some v -> v
      | None ->
          eval_refuse st "LAMA-E-MACRO" sx.sx_span
            ("unbound identifier in defmacro body: " ^ n))
  | SDefRef n -> (
      match lookup_env n env with
      | Some v -> v
      | None ->
          eval_refuse st "LAMA-E-MACRO" sx.sx_span
            ("unbound identifier in defmacro body: " ^ n))
  | SList [] -> CSx sx
  | SList (h :: args) -> eval_form st env sx h args

and eval_form st env sx h args =
  let sp = sx.sx_span in
  let arity1 name =
    match args with
    | [ a ] -> a
    | _ ->
        eval_refuse st "LAMA-E-MACRO" sp
          (name ^ ": expected exactly 1 argument in defmacro body")
  in
  match name_of h with
  | Some "quote" -> CSx (arity1 "quote")
  | Some "quasiquote" -> qq_expand st env (arity1 "quasiquote") 1
  | Some ("unquote" | "unquote-splicing") ->
      eval_refuse st ?help:(Some "wrap the expression in a quasiquote template: `(f ,x)") "LAMA-E-MACRO" sp
        (Option.get (name_of h) ^ " used outside quasiquote in defmacro body")
  | Some "lambda" -> (
      match args with
      | params_sx :: body when body <> [] ->
          let cl_params = parse_param_spec ~sp:params_sx.sx_span params_sx in
          CClosure { cl_params; cl_body = body; cl_env = env }
      | _ ->
          eval_refuse st "LAMA-E-MACRO" sp
            "lambda expects (lambda (params) body ...)")
  | Some "let" -> eval_let st env sp args `Parallel
  | Some "let*" -> eval_let st env sp args `Sequential
  | Some "letrec" -> eval_let st env sp args `Recursive
  | Some "if" -> (
      match args with
      | [ c; t ] -> if truthy (eval_expr st env c) then eval_expr st env t else bool_cval sp false
      | [ c; t; e ] ->
          if truthy (eval_expr st env c) then eval_expr st env t
          else eval_expr st env e
      | _ -> eval_refuse st "LAMA-E-MACRO" sp "if expects (if test then else)")
  | Some "cond" -> eval_cond st env sp args
  | Some "and" ->
      let rec go = function
        | [] -> bool_cval sp true
        | [ e ] -> eval_expr st env e
        | e :: tl ->
            if truthy (eval_expr st env e) then go tl else bool_cval sp false
      in
      go args
  | Some "or" ->
      let rec go = function
        | [] -> bool_cval sp false
        | e :: tl ->
            let v = eval_expr st env e in
            if truthy v then v else go tl
      in
      go args
  | Some "not" -> bool_cval sp (not (truthy (eval_expr st env (arity1 "not"))))
  | Some "begin" -> eval_body st env args
  | Some "defmacro" ->
      eval_refuse st ?help:(Some "defmacro is only allowed at top level") "LAMA-E-MACRO" sp
        "defmacro may only appear at top level"
  | Some "error" when lookup_env "error" env = None ->
      let vals = List.map (eval_expr st env) args in
      apply_prim st "error" vals sp
  | _ ->
      let f =
        match name_of h with
        | Some n -> (
            match lookup_env n env with
            | Some v -> v
            | None ->
                if is_prim_name n then CPrim n else eval_expr st env h)
        | None -> eval_expr st env h
      in
      let vals = List.map (eval_expr st env) args in
      apply_val st f vals sp

and eval_let st env sp args mode =
  let parse_bind binds_sx =
    match list_of binds_sx with
    | Some binds ->
        List.map
          (fun b ->
            match list_of b with
            | Some [ nm; v ] -> (
                match binder_name nm with
                | Some n -> (n, v)
                | None ->
                    eval_refuse st "LAMA-E-MACRO" b.sx_span
                      "let binding name must be an identifier")
            | _ ->
                eval_refuse st "LAMA-E-MACRO" b.sx_span
                  "let binding must be (name value)")
          binds
    | None ->
        eval_refuse st "LAMA-E-MACRO" sp "let bindings must be a list"
  in
  match (mode, args) with
  | `Parallel, nm_sx :: binds_sx :: body when name_of nm_sx <> None ->
      (* named let *)
      let binds = parse_bind binds_sx in
      let names = List.map fst binds in
      let init_vals = List.map (fun (_, v) -> eval_expr st env v) binds in
      let loop_name = Option.get (name_of nm_sx) in
      let placeholder = ref (bool_cval sp false) in
      let env' = (loop_name, placeholder) :: env in
      let clos =
        CClosure
          {
            cl_params = { ps_fixed = names; ps_rest = None };
            cl_body = body;
            cl_env = env';
          }
      in
      placeholder := clos;
      apply_val st clos init_vals sp
  | `Parallel, binds_sx :: body ->
      let binds = parse_bind binds_sx in
      let vals = List.map (fun (_, v) -> eval_expr st env v) binds in
      eval_body st (extend_env (List.map fst binds) vals env) body
  | `Sequential, binds_sx :: body ->
      let binds = parse_bind binds_sx in
      let rec go env' = function
        | [] -> eval_body st env' body
        | (n, v) :: tl -> go ((n, ref (eval_expr st env' v)) :: env') tl
      in
      go env binds
  | `Recursive, binds_sx :: body ->
      let binds = parse_bind binds_sx in
      let refs = List.map (fun (n, _) -> (n, ref (bool_cval sp false))) binds in
      let env' = refs @ env in
      List.iter2
        (fun r (_, v) -> snd r := eval_expr st env' v)
        refs binds;
      eval_body st env' body
  | _ ->
      eval_refuse st "LAMA-E-MACRO" sp
        "let expects (let ((name value) ...) body ...)"

and eval_cond st env sp clauses =
  match clauses with
  | [] -> bool_cval sp false
  | clause :: rest -> (
      match list_of clause with
      | Some [] ->
          eval_refuse st "LAMA-E-MACRO" clause.sx_span "empty cond clause"
      | Some (test :: body) -> (
          if name_of test = Some "else" then
            if body = [] then bool_cval sp true else eval_body st env body
          else
            let v = eval_expr st env test in
            if truthy v then
              if body = [] then v else eval_body st env body
            else eval_cond st env sp rest)
      | None ->
          eval_refuse st "LAMA-E-MACRO" clause.sx_span
            "cond clause must be a list")

let collect_caller_ids st sx =
  let rec go sx =
    tick_nodes st sx.sx_span;
    Hashtbl.replace st.caller_ids sx.sx_id ();
    match sx.sx_node with SList xs -> List.iter go xs | _ -> ()
  in
  go sx

(** Run a [defmacro] body against unevaluated argument syntax, then
    stamp template-constructed nodes with the call-site span (keeping
    the [defmacro] definition span in [sx_def_span] / [~related]).
    Caller-supplied argument subtrees keep their own spans. *)
let invoke_defmacro budget ~call_span dm args_sx =
  let st =
    {
      budget;
      call_span;
      def_span = dm.dm_span;
      steps = max_eval_steps;
      caller_ids = Hashtbl.create 64;
    }
  in
  let args =
    List.map
      (fun a ->
        collect_caller_ids st a;
        CSx a)
      args_sx
  in
  let env = bind_params st dm.dm_params args [] call_span in
  let result = eval_body st env dm.dm_body in
  let result_sx = sx_of_cval st call_span result in
  let rec stamp sx =
    tick_nodes st sx.sx_span;
    let is_caller = Hashtbl.mem st.caller_ids sx.sx_id in
    let sp = if is_caller then sx.sx_span else call_span in
    let def_sp = if is_caller then sx.sx_def_span else Some dm.dm_span in
    match sx.sx_node with
    | SList xs ->
        {
          sx with
          sx_id = node_counter ();
          sx_node = SList (List.map stamp xs);
          sx_span = sp;
          sx_def_span = def_sp;
        }
    | _ ->
        { sx with sx_id = node_counter (); sx_span = sp; sx_def_span = def_sp }
  in
  stamp result_sx

let expand_decls decls =
  let budget = { nodes = max_nodes; expansions = 0 } in
  let macros = Hashtbl.create 16 in
  let is_macro_decl d =
    match list_of d with
    | Some
        ({
           sx_node =
             SIdent ("define-syntax" | "define-syntax-rule" | "defmacro");
           _;
         }
        :: _) ->
        true
    | _ -> false
  in
  List.iter
    (fun d ->
      match parse_macro_def d with
      | Some m ->
          if is_keyword m.m_name then
            refuse "LAMA-E-MACRO-FORM" d.sx_span
              ("macro name shadows core form " ^ m.m_name);
          if Hashtbl.mem macros m.m_name then
            refuse "LAMA-E-MACRO-FORM" d.sx_span
              ("duplicate macro definition " ^ m.m_name);
          List.iter (fun c -> check_template_form c.tmpl) m.m_clauses;
          Hashtbl.replace macros m.m_name m
      | None -> ())
    decls;
  let rec expand ~bound ~depth ~top sx =
    tick budget sx.sx_span;
    match sx.sx_node with
    | SList (h :: args) -> (
        let hname = name_of h in
        let is_macro_use =
          match hname with
          | Some n ->
              Hashtbl.mem macros n
              && (match h.sx_node with
                  | SDefRef _ -> true
                  | _ -> not (List.mem n bound))
          | None -> false
        in
        if is_macro_use then begin
          let n = Option.get hname in
          let m = Hashtbl.find macros n in
          budget.expansions <- budget.expansions + 1;
          if budget.expansions > max_expansions then
            refuse "LAMA-E-MACRO-FUEL" sx.sx_span
              "macro expansion count budget exhausted";
          if depth + 1 > max_depth then
            refuse "LAMA-E-MACRO-DEPTH" sx.sx_span
              "macro expansion depth budget exhausted";
          let whole = { sx with sx_node = SList (h :: args) } in
          let defmacro_expanded =
            match m.m_defmacro with
            | None -> None
            | Some dm ->
                let expanded =
                  invoke_defmacro budget ~call_span:sx.sx_span dm args
                in
                Some { expanded with sx_span = sx.sx_span }
          in
          let matched =
            if defmacro_expanded <> None then None else
            List.find_map
              (fun clause ->
                let pat' =
                  match clause.pat.sx_node with
                  | SList (_head :: pat_args) ->
                      { clause.pat with
                        sx_node =
                          SList (ident clause.pat.sx_span "_" :: pat_args) }
                  | _ -> clause.pat
                in
                match match_pat ~budget ~literals:clause.literals ~bound pat' whole [] with
                | Some bindings -> Some (clause, bindings)
                | None -> None)
              m.m_clauses
          in
          (match defmacro_expanded with
          | Some expanded ->
              if top then
                (match list_of expanded with
                | Some (hh :: _) -> (
                    match name_of hh with
                    | Some "define-validator" ->
                        refuse "LAMA-E-ENTRY" sx.sx_span
                          "define-validator may not be produced by a macro"
                    | Some "define-param" ->
                        refuse "LAMA-E-SUBPARAM" sx.sx_span
                          "define-param may not be produced by a macro"
                    | _ -> ())
                | _ -> ());
              expand ~bound ~depth:(depth + 1) ~top expanded
          | None -> (
          match matched with
          | None ->
              let tried =
                String.concat "; "
                  (List.map (fun c -> Lamada_pp.to_string c.pat) m.m_clauses) in
              refuse ~help:("tried patterns: " ^ tried) "LAMA-E-MACRO-MATCH"
                sx.sx_span
                (Printf.sprintf "no syntax-rules clause matches macro %s (tried: %s)"
                   n tried)
          | Some (clause, bindings) ->
              let patvar_names = patvars_of_pattern ~literals:clause.literals clause.pat in
              List.iter
                (fun pv ->
                  if pv <> n && not (List.mem pv patvar_names) && pv = ""
                  then ())
                patvar_names;
              let tmpl' = alpha_rename ~budget clause.tmpl patvar_names in
              let expanded =
                inst_template budget ~call_span:sx.sx_span ~bindings
                  ~patvar_names tmpl'
              in
              let expanded = { expanded with sx_span = sx.sx_span } in
              if top then
                (match list_of expanded with
                | Some (hh :: _) -> (
                    match name_of hh with
                    | Some "define-validator" ->
                        refuse "LAMA-E-ENTRY" sx.sx_span
                          "define-validator may not be produced by a macro"
                    | Some "define-param" ->
                        refuse "LAMA-E-SUBPARAM" sx.sx_span
                          "define-param may not be produced by a macro"
                    | _ -> ())
                | _ -> ());
              expand ~bound ~depth:(depth + 1) ~top expanded))
        end else begin
          match hname with
          | Some ("quote" | "quasiquote" | "unquote" | "unquote-splicing" | "defmacro") ->
              sx
          | Some "lambda" -> (
              match args with
              | params_sx :: body ->
                  let bnames = bound_names_of_params params_sx in
                  let body' =
                    List.map (expand ~bound:(bnames @ bound) ~depth ~top:false) body
                  in
                  { sx with
                    sx_node = SList (h :: params_sx :: body');
                    sx_id = node_counter () }
              | _ -> expand_list ~bound ~depth sx)
          | Some ("let" | "letrec") -> (
              match args with
              | binds_sx :: body ->
                  let binds = match list_of binds_sx with Some bs -> bs | None -> [] in
                  let bnames =
                    List.filter_map
                      (fun b ->
                        match list_of b with Some (nm :: _) -> binder_name nm | _ -> None)
                      binds
                  in
                  let rhs_bound =
                    if hname = Some "letrec" then bnames @ bound else bound
                  in
                  let binds' =
                    List.map
                      (fun b ->
                        match list_of b with
                        | Some (nm :: rhs) ->
                            mk b.sx_span
                              (SList
                                 (nm
                                  :: List.map (expand ~bound:rhs_bound ~depth ~top:false) rhs))
                        | _ -> expand ~bound ~depth ~top:false b)
                      binds
                  in
                  { sx with
                    sx_node =
                      SList
                        (h :: mk binds_sx.sx_span (SList binds')
                         :: List.map (expand ~bound:(bnames @ bound) ~depth ~top:false) body);
                    sx_id = node_counter () }
              | _ -> expand_list ~bound ~depth sx)
          | Some "let*" -> (
              match args with
              | binds_sx :: body ->
                  let binds = match list_of binds_sx with Some bs -> bs | None -> [] in
                  let rec go_binds acc_bound = function
                    | [] -> []
                    | b :: tl -> (
                        match list_of b with
                        | Some (nm :: rhs) ->
                            let rhs' =
                              List.map (expand ~bound:acc_bound ~depth ~top:false) rhs
                            in
                            let nb =
                              match binder_name nm with
                              | Some n -> n :: acc_bound
                              | None -> acc_bound
                            in
                            mk b.sx_span (SList (nm :: rhs')) :: go_binds nb tl
                        | _ -> b :: go_binds acc_bound tl)
                  in
                  let binds' = go_binds bound binds in
                  let all_names =
                    List.filter_map
                      (fun b ->
                        match list_of b with Some (nm :: _) -> binder_name nm | _ -> None)
                      binds
                  in
                  { sx with
                    sx_node =
                      SList
                        (h :: mk binds_sx.sx_span (SList binds')
                         :: List.map (expand ~bound:(all_names @ bound) ~depth ~top:false) body);
                    sx_id = node_counter () }
              | _ -> expand_list ~bound ~depth sx)
          | Some ("match" | "match-list") -> (
              match args with
              | scrut :: arms ->
                  let scrut' = expand ~bound ~depth ~top:false scrut in
                  let arms' =
                    List.map
                      (fun arm ->
                        match list_of arm with
                        | Some (pat :: body) -> (
                            let bnames =
                              match list_of pat with
                              | Some (_ :: binders) -> param_binders binders
                              | _ -> []
                            in
                            mk arm.sx_span
                              (SList
                                 (pat
                                  :: List.map
                                       (expand ~bound:(bnames @ bound) ~depth ~top:false)
                                       body)))
                        | _ -> expand ~bound ~depth ~top:false arm)
                      arms
                  in
                  { sx with
                    sx_node = SList (h :: scrut' :: arms');
                    sx_id = node_counter () }
              | _ -> expand_list ~bound ~depth sx)
          | Some "define" -> (
              match args with
              | nm :: body -> (
                  let bnames =
                    match list_of nm with Some (_ :: params) -> param_binders params | _ -> []
                  in
                  { sx with
                    sx_node =
                      SList
                        (h :: nm
                         :: List.map (expand ~bound:(bnames @ bound) ~depth ~top:false) body);
                    sx_id = node_counter () })
              | _ -> expand_list ~bound ~depth sx)
          | _ -> expand_list ~bound ~depth sx
        end)
    | SList _ -> expand_list ~bound ~depth sx
    | _ -> sx
  and expand_list ~bound ~depth sx =
    match sx.sx_node with
    | SList xs ->
        { sx with
          sx_node = SList (List.map (expand ~bound ~depth ~top:false) xs);
          sx_id = node_counter () }
    | _ -> sx
  in
  List.filter_map
    (fun d ->
      if is_macro_decl d then None
      else Some (expand ~bound:[] ~depth:0 ~top:true d))
    decls

let expand_source_decls decls = expand_decls decls
