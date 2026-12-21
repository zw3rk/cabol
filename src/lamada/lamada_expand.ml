open Lamada_ast

let max_nodes = 100_000
let max_expansions = 4096
let max_depth = 64

let refuse ?help ?related code sp msg = Lamada_ast.refuse ?help ?related code sp msg

type budget = { mutable nodes : int; mutable expansions : int }

let tick b sp =
  b.nodes <- b.nodes - 1;
  if b.nodes < 0 then refuse "LAMA-E-MACRO-FUEL" sp "macro expansion node budget exhausted"

let fresh_counter = ref 0
let fresh_gensym () =
  incr fresh_counter;
  "lama$" ^ string_of_int !fresh_counter

let fresh_scope () =
  incr fresh_counter;
  !fresh_counter

let keywords =
  [
    "lambda"; "let"; "let*"; "letrec"; "if"; "begin"; "and"; "or"; "not";
    "match"; "match-list"; "ann"; "decode"; "quote"; "quasiquote"; "define";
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
type macro_def = { m_name : string; m_clauses : macro_clause list }

let refuse_form sp msg = refuse "LAMA-E-MACRO-FORM" sp msg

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
              Some { m_name = name; m_clauses = clauses }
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
      Some { m_name = name; m_clauses = clauses }
  | Some ({ sx_node = SIdent "define-syntax-rule"; _ } :: _) ->
      refuse_form decl.sx_span "define-syntax-rule expects exactly (pattern template)"
  | _ -> None

let check_template_form tmpl =
  let rec go = function
    | { sx_node = SIdent ("," | ",@"); sx_span = sp; _ } ->
        refuse_form sp
          "quasiquote unquote is not part of syntax-rules templates"
    | { sx_node = SList xs; _ } -> List.iter go xs
    | _ -> ()
  in
  go tmpl

let bound_names_of_params params_sx =
  match list_of params_sx with Some ps -> param_binders ps | None -> []

let expand_decls decls =
  let budget = { nodes = max_nodes; expansions = 0 } in
  let macros = Hashtbl.create 16 in
  let is_macro_decl d =
    match list_of d with
    | Some ({ sx_node = SIdent ("define-syntax" | "define-syntax-rule"); _ } :: _) ->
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
          let matched =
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
              expand ~bound ~depth:(depth + 1) ~top expanded
        end else begin
          match hname with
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
