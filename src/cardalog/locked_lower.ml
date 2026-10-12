(* EP-F1 M2 — general lowering of locked modules to CPS.

   Every clause lowers to a boolean CPS term: a head pattern becomes
   decode-and-check (constructor indices from the declarations, a
   mismatch is false), a semidet goal a test, a goal over a bounded
   collection a membership test when its arguments are bound and a
   bounded search when they are not, and a helper call inlines (there is
   no recursion). Entry clauses disjoin; no entry clause is false
   (the CLG-17(b) reject-all posture).

   Goals the lowerer does not cover refuse with a located CLOG-E3103
   naming the first one; M3 covers the remaining relation families and
   M4 aggregates.

   EP-F1 M3: the shared layer moved to [Locked_lower_common]; the
   aggregate folds live in [Locked_fold]. *)

open Locked_lower_common

(* Re-exported for the tooling and tests, which read failure fields. *)
type error = Locked_lower_common.error = {
  code : string;
  span : Syntax.span;
  message : string;
}

(* A bounded walk over a Data-encoded list. The list Data converts
   to a real list first ([unListData]); [row] sees each element decoded
   to [elem_rep] and the recurse term; the walk is false past the end. *)
let walk_list scope (span : Builder.span) elem_rep list_data row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let lst = fresh scope "rows" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span lst ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span lst ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span lst ] (fun tail ->
                  decode_to scope span elem_rep head (fun element ->
                      row element (Builder.app span (C.TVar self) [ tail ]))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  with_prim scope span C.PUnListData [ list_data ] (fun converted ->
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda lst body)))
           (Builder.app span (Builder.var span loop) [ converted ])))

(* Bind-or-test one member position inside a walk row: unbound
   variables bind, bound variables and literals test (a miss tries the
   next row), `_` skips. *)
let lower_list_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  match (args, signature.Locked_core.sargs) with
  | ( [ list_arg; elem_arg ],
      [ (_, Locked_core.LIn); (elem_typ, Locked_core.LOut) ] ) ->
      let* rep, list_term = arg_term scope span loc bound list_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` walks a Data list" name)
      else
        let elem_rep = rep_of_typ scope.env elem_typ in
        walk_list scope span elem_rep list_term (fun element recurse ->
            bind_or_test_member scope span loc bound elem_arg elem_rep element
              ~fail:recurse (fun bound' ->
              let* rest = k bound' in
              Ok (Builder.if_ span rest (true_term span) recurse)))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs a (collection in, element out) signature"
           name)

(* A bounded walk over a Data-encoded map. The map Data converts to a
   real list of pairs first ([unMapData]); [row] sees each decoded
   key/value and the recurse term; the walk is false past the end. *)
let walk_map scope (span : Builder.span) key_rep val_rep map_data row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  with_prim scope span C.PFstPair [ head ] (fun key_data ->
                      with_prim scope span C.PSndPair [ head ] (fun val_data ->
                          decode_to scope span key_rep key_data (fun key ->
                              decode_to scope span val_rep val_data (fun value ->
                                  row key value
                                    (Builder.app span (C.TVar self) [ tail ])))))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  with_prim scope span C.PUnMapData [ map_data ] (fun converted ->
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda pairs body)))
           (Builder.app span (Builder.var span loop) [ converted ])))

(* EP-F1 M3: the `map_member` builtin enumerates key/value pairs,
   testing the positions the caller bound. *)
let lower_map_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  match (args, signature.Locked_core.sargs) with
  | ( [ map_arg; key_arg; val_arg ],
      [ (_, Locked_core.LIn); (key_typ, Locked_core.LOut); (val_typ, Locked_core.LOut) ] )
    ->
      let* rep, map_term = arg_term scope span loc bound map_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data map" name)
      else
        let key_rep = rep_of_typ scope.env key_typ in
        let val_rep = rep_of_typ scope.env val_typ in
        walk_map scope span key_rep val_rep map_term (fun key_term val_term recurse ->
            bind_or_test_member scope span loc bound key_arg key_rep key_term
              ~fail:recurse (fun bound1 ->
              bind_or_test_member scope span loc bound1 val_arg val_rep val_term
                ~fail:recurse (fun bound2 ->
                let* rest = k bound2 in
                Ok (Builder.if_ span rest (true_term span) recurse))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs a (map in, key out, value out) signature"
           name)
let lower_primitive scope (span : Builder.span) (loc : Syntax.span) bound
    (builtin : Locked_primitive.builtin) name arity args
    (signature : Locked_core.signature) k =
  match builtin with
  | Locked_primitive.List_member when arity = 2 ->
      lower_list_member scope span loc bound name args signature k
  | Locked_primitive.Int_add when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PAdd k
  | Locked_primitive.Int_sub when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PSub k
  | Locked_primitive.Current_context when arity = 1 ->
      lower_current_context scope span loc bound name args k
  | Locked_primitive.Data_constr_tag when arity = 2 ->
      lower_data_constr_tag scope span loc bound name args signature k
  | Locked_primitive.Map_member when arity = 3 ->
      lower_map_member scope span loc bound name args signature k
  | Locked_primitive.Bytes_is_empty when arity = 1 ->
      lower_bytes_is_empty scope span loc bound name args k
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))
let rec lower_goals scope (goals : T.goal list) bound k =
  match goals with
  | [] -> k bound
  | goal :: rest ->
      lower_goal scope goal bound (fun bound' -> lower_goals scope rest bound' k)

and lower_goal scope (goal : T.goal) bound k =
  match goal with
  | T.G_compare { left; op; right; span } ->
      lower_compare scope (loc_of_span span) span bound left op right k
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf
           "cannot lower: `%s` aggregates lower as folds in milestone M4" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let loc = loc_of_span span in
      match kind with
      | T.K_imported signature ->
          lower_imported scope loc span bound name arity args signature k
      | T.K_declared _ | T.K_defined -> inline_call scope loc span bound name arity args k)

and lower_imported scope (span : Builder.span) (loc : Syntax.span) bound name arity
    args signature k =
  (* EP-F1 M3: an imported goal inlines the library's clauses when the
     relation has them, lowers a declared primitive, and otherwise falls
     back to the per-family arms below while the families move over. *)
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses -> inline_clauses scope span loc bound clauses args k
  | None -> (
      match Locked_schema.find_primitive scope.env name with
      | Some builtin -> lower_primitive scope span loc bound builtin name arity args signature k
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
               name arity))

(* Inline a helper call: freshen the clause, unify the head with the
   actuals, lower the body, and disjoin over the helper's clauses.
   A helper with no clauses has no solutions (false). *)
and inline_call scope (span : Builder.span) (loc : Syntax.span) bound name arity
    actuals k =
  match List.assoc_opt (name, arity) scope.helpers with
  | None -> Ok (false_term span)
  | Some [] -> Ok (false_term span)
  | Some clauses -> inline_clauses scope span loc bound clauses actuals k

and inline_clauses scope (span : Builder.span) (loc : Syntax.span) bound
    (clauses : T.clause list) actuals k =
  let* disjuncts =
    List.fold_left
      (fun result clause ->
        let* collected = result in
        let* disjunct = inline_clause scope span loc bound clause actuals k in
        Ok (disjunct :: collected))
      (Ok []) clauses
  in
  Ok
    (List.fold_left
       (fun otherwise disjunct ->
         Builder.if_ span disjunct (true_term span) otherwise)
       (false_term span) (List.rev disjuncts))

and inline_clause scope (span : Builder.span) (loc : Syntax.span) bound
    (clause : T.clause) actuals k =
  (* Freshen every body and pattern variable that is not a formal. *)
  let formals =
    List.filter_map
      (function T.P_var { name; _ } -> Some name | _ -> None)
      clause.T.head
  in
  let freshen_names =
    vars_in_goals clause.T.body
    @ List.concat_map vars_in_pattern clause.T.head
  in
  let fresh_body =
    List.fold_left
      (fun rename name ->
        if List.mem name formals || String.equal name "_" then rename
        else StringMap.add name (T.A_var (fresh_src scope "h")) rename)
      StringMap.empty freshen_names
  in
  (* Unify the head with the actuals: formals substitute, literals
     test-or-bind, patterns destructure a bound scrutinee. *)
  let* subst, bound, prefix, suffix, patterns =
    List.fold_left
      (fun result (formal, actual) ->
        let* subst, bound, prefix, suffix, patterns = result in
        let* actual_entity = entity_of_actual loc actual in
        match formal with
        | T.P_ignore -> Ok (subst, bound, prefix, suffix, patterns)
        | T.P_var { name = formal; _ } -> (
            match StringMap.find_opt formal subst with
            | None ->
                Ok (StringMap.add formal actual_entity subst, bound, prefix, suffix, patterns)
            | Some earlier ->
                let* bound, tests =
                  unify_entities scope span loc bound earlier actual_entity (fun bound tests ->
                      Ok (bound, tests))
                in
                Ok (subst, bound, tests @ prefix, suffix, patterns))
        | T.P_int { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_int value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_string { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_string value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_pkh { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_pkh value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_atom { value; span = formal_span } ->
            lower_error formal_span
              (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
        | T.P_constr { ctor; span = formal_span; _ } as formal -> (
            let* scrutinee =
              match actual_entity with
              | EVar name -> (
                  match resolve_binding bound name with
                  | None ->
                      lower_error formal_span
                        (Printf.sprintf
                           "cannot lower: the `%s` pattern matches `%s`, which the caller has not bound"
                           ctor name)
                  | Some (_rep, term) -> Ok term)
              | ELit literal ->
                  let* _rep, term = term_of_literal scope span loc literal in
                  Ok term
            in
            Ok (subst, bound, prefix, suffix, (formal, scrutinee) :: patterns))
        | T.P_unresolved { ctor; span = formal_span; _ } ->
            lower_error formal_span
              (Printf.sprintf
                 "cannot lower: `%s` is not declared in the resolved schema modules" ctor))
      (Ok (StringMap.empty, bound, [], [], []))
      (List.combine clause.T.head actuals)
  in
  (* Apply the substitution: formals become actuals, other body
     variables their freshened names. A literal substitute for an
     aggregate result becomes a suffix test instead. *)
  let rename =
    StringMap.fold
      (fun formal entity rename ->
        match entity with
        | EVar name -> StringMap.add formal (T.A_var name) rename
        | ELit literal -> StringMap.add formal literal rename)
      subst fresh_body
  in
  let renamed = List.map (rewrite_goal rename) clause.T.body in
  (* Suffix tests: aggregate results that substituted to a literal. *)
  let* renamed, suffix =
    List.fold_left
      (fun result goal ->
        let* goals, suffix = result in
        match goal with
        | T.G_aggregate aggregate -> (
            match StringMap.find_opt aggregate.result rename with
            | Some (T.A_var _) | None ->
                Ok (goal :: goals, suffix)
            | Some literal ->
                let wild = fresh_src scope "agg" in
                Ok
                  ( T.G_aggregate { aggregate with result = wild } :: goals,
                    (wild, literal) :: suffix ))
        | _ -> Ok (goal :: goals, suffix))
      (Ok ([], suffix)) renamed
  in
  let renamed = List.rev renamed in
  let k' bound' =
    List.fold_left
      (fun result (name, literal) ->
        let* rest = result in
        let* rep, lit_term = term_of_literal scope span loc literal in
        match resolve_binding bound' name with
        | None ->
            lower_error loc
              (Printf.sprintf "cannot lower: `%s` is not bound by the aggregate" name)
        | Some (binding_rep, binding_term) ->
            if binding_rep <> rep then
              lower_error loc "cannot lower: aggregate result has the wrong shape"
            else
              if_eq scope span rep binding_term lit_term ~then_:rest
                ~else_:(false_term span))
      (k bound') suffix
  in
  (* Destructure the pattern formals outside-in; the body runs with
     every pattern variable bound. *)
  let rec wrap bound = function
    | [] -> lower_goals scope renamed bound k'
    | (formal, scrutinee) :: rest ->
        lower_pattern scope (rewrite_pattern rename formal) ~scrutinee bound
          (fun bound' -> wrap bound' rest)
  in
  let* body = wrap bound (List.rev patterns) in
  List.fold_left
    (fun result (rep, left, right) ->
      let* rest = result in
      if_eq scope span rep left right ~then_:rest ~else_:(false_term span))
    (Ok body) prefix

(* {1 Assembly} *)

(* Lower one entry clause to a boolean term over the context. *)
let lower_entry_clause scope (clause : T.clause) =
  let span = loc_of_span clause.T.span in
  match clause.T.head with
  | [ pattern ] ->
      lower_pattern scope pattern ~scrutinee:(Builder.var span context_var)
        StringMap.empty (fun bound -> lower_goals scope clause.T.body bound (fun _ ->
            Ok (true_term span)))
  | _ -> lower_error clause.T.span "cannot lower: the entry takes one argument"

let backend_purpose (program : T.program) =
  let purposes =
    List.filter_map (fun (clause : T.clause) -> clause.T.purpose) program.T.entry_clauses
  in
  match purposes with
  | [] -> None
  | first :: rest
    when List.for_all
           (fun purpose -> Locked_schema.purpose_equal purpose first)
           rest -> (
      match first with
      | Locked_schema.Purpose_named "minting_script" ->
          Some Cabol_kernel.Script_context.Minting
      | Locked_schema.Purpose_named "spending_script" ->
          Some Cabol_kernel.Script_context.Spending
      | Locked_schema.Purpose_named "rewarding_script" ->
          Some Cabol_kernel.Script_context.Rewarding
      | Locked_schema.Purpose_named "certifying_script" ->
          Some Cabol_kernel.Script_context.Certifying
      | Locked_schema.Purpose_named "voting_script" ->
          Some Cabol_kernel.Script_context.Voting
      | Locked_schema.Purpose_named "proposing_script" ->
          Some Cabol_kernel.Script_context.Proposing
      | Locked_schema.Purpose_named _ | Locked_schema.Purpose_none | Locked_schema.Purpose_any ->
          None)
  | _ -> None

let compile_program ~filename (program : T.program) =
  match program.T.missing_imports with
  | (name, span) :: _ ->
      Error
        { code = "CLOG-E3102";
          span;
          message =
            Printf.sprintf
              "cannot compile: import `%s` resolves to no file (`check` accepts it by inference, but `compile` needs its declarations)"
              name;
        }
  | [] -> (
      let* schema_env =
        match
          Locked_schema.load_env ~importing_file:filename program.T.imports
        with
        | Ok env -> Ok env
        | Error error ->
            Error
              { code = error.Locked_schema.code;
                span = error.Locked_schema.span;
                message = error.Locked_schema.message;
              }
      in
      let scope =
        { counter = 0;
          env = schema_env;
          helpers = program.T.helpers;
          libraries = program.T.libraries;
          filename;
        }
      in
      let* clauses =
        List.fold_left
          (fun result clause ->
            let* collected = result in
            let* lowered = lower_entry_clause scope clause in
            Ok (lowered :: collected))
          (Ok []) program.T.entry_clauses
      in
      let span = Builder.synthetic_span ~filename () in
      let body =
        List.fold_left
          (fun otherwise clause_term ->
            Builder.if_ span clause_term
              (Builder.halt span (Builder.value span C.VUnit))
              otherwise)
          (Builder.error span "rejected")
          (List.rev clauses)
      in
      Ok (Builder.program ~name:program.T.module_name ~params:[ context_var ] ~body ()))

type compiled = {
  program : C.program;
  outcome : Backend.Compile.compile_outcome;
}

let compile ~filename (source : string) =
  let* typed =
    match Locked_surface.check_program_typed ~filename source with
    | Ok typed -> Ok typed
    | Error error ->
        Error
          { code = error.Locked_core.code;
            span = error.Locked_core.span;
            message = error.Locked_core.message;
          }
  in
  let* program = compile_program ~filename typed in
  let open Backend in
  let config =
    { (Backend_config.default ()) with
      language_id = "cardalog";
      language_version = "0.0.0";
      compiler_version = "cardalog-locked-epf1";
      deterministic_seed = "cardalog-locked-epf1-v1";
      emit_source_map = true;
      residual_mode = Some Backend_artifacts.Residual;
    }
  in
  let input : Backend_input.t =
    { program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Backend_input.No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = backend_purpose typed;
      source_map_locs = None;
    }
  in
  let outcome = Compile.compile_from_cps config input in
  match outcome with
  | { Compile.artifacts = Some _; _ } -> Ok { program; outcome }
  | { Compile.artifacts = None; diagnostics } ->
      let message =
        match diagnostics with
        | diagnostic :: _ ->
            Printf.sprintf "backend: %s" (Diagnostic.to_string diagnostic)
        | [] -> "backend rejected the lowered program"
      in
      let span =
        { Syntax.start_pos = { filename; line = 1; column = 1 };
          end_pos = { filename; line = 1; column = 1 };
        }
      in
      Error { code = "CLOG-E3104"; span; message }
