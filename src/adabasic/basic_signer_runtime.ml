(** Private CPS runtime helpers for the bounded A4c/A4d signer fixture.

    This module is intentionally not part of the AdaBasic facade.  It owns the
    deterministic name supply and the reusable, bounded list walk while the
    public residual module owns validation and orchestration. *)

module Core = Basic_core
module Cps = Cabol_cps.Cps_ast
module Builder = Cabol_backend.Cps_builder

(* BEGIN OX-B05 CPS SPANS *)
module Cps_spans = struct
  (** Carry Syntax/Core spans into located CPS and merge locations derived from
      those wrappers with the fragment's explicit source-map tables.

      This helper is nested in an existing private compilation unit. It must
      not become a wrapped [Cabol_adabasic.Basic_cps_spans] alias. Explicit
      tables win per name. Derived entries fill only missing names and qualify
      only when their filename exactly matches a nonempty input source path. *)

  module Cps = Cabol_cps.Cps_ast
  module Input = Cabol_backend.Backend_input

  type loc = Cabol_common.Ast.loc

  let loc_of_span (span : Syntax.span) : loc =
    {
      filename = span.Syntax.start.filename;
      line_start = span.Syntax.start.line;
      line_end = span.Syntax.stop.line;
      col_start = span.Syntax.start.column;
      col_end = span.Syntax.stop.column;
    }

  type operand = { use_name : string; binding_name : string; origin : loc }

  (* A use identifier belongs to one checked source operand, not to the
     occurrence position of its binding name in a later traversal. Shared
     fragments accept operand names; resolve these identifiers to located
     variables before the backend sees the program. Repeated generated uses
     of one source operand therefore retain the same origin through rewrites. *)
  let operand ~role ~binding ~span =
    (* '$' and ':' are outside AdaBasic identifiers and the shared fragment
       generated-name alphabet. This namespace cannot capture a source or
       generated binding; all such names disappear before CPS validation. *)
    { use_name = Printf.sprintf "$adabasic-operand:%d:%s:%s"
                   (String.length binding) binding role;
      binding_name = binding; origin = loc_of_span span }

  let replace_operands operands =
    let rec go term =
      match term with
      | Cps.TVar name -> (
          match List.find_opt (fun operand -> operand.use_name = name) operands with
          | Some operand -> Cps.located operand.origin (Cps.TVar operand.binding_name)
          | None -> term)
      | Cps.TLocated (loc, inner) -> Cps.TLocated (loc, go inner)
      | Cps.TLet (name, bound, body) -> Cps.TLet (name, go bound, go body)
      | Cps.TLetCont (name, params, body, rest) ->
          Cps.TLetCont (name, params, go body, go rest)
      | Cps.TApp (fn, args) -> Cps.TApp (go fn, List.map go args)
      | Cps.TContApp (name, args) -> Cps.TContApp (name, List.map go args)
      | Cps.TPrimApp (op, args, cont) -> Cps.TPrimApp (op, List.map go args, cont)
      | Cps.TIf (test, yes, no) -> Cps.TIf (go test, go yes, go no)
      | Cps.TSelect (inner, field) -> Cps.TSelect (go inner, field)
      | Cps.THalt inner -> Cps.THalt (go inner)
      | Cps.TValue _ | Cps.TError _ -> term
    in
    go

  let empty_locs ~output_file : Input.source_map_locs =
    { loc_map = []; use_locs = []; use_site_names = []; output_file }

  let rec is_located = function
    | Cps.TLocated _ -> true
    | Cps.TLet (_, bound, body) | Cps.TLetCont (_, _, bound, body) ->
        is_located bound || is_located body
    | Cps.TApp (fn, args) -> is_located fn || List.exists is_located args
    | Cps.TContApp (_, args) -> List.exists is_located args
    | Cps.TPrimApp (_, args, _) -> List.exists is_located args
    | Cps.TIf (test, then_term, else_term) ->
        is_located test || is_located then_term || is_located else_term
    | Cps.TSelect (term, _) | Cps.THalt term -> is_located term
    | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> false

  let nonempty path = String.trim path <> ""

  let qualifies loc source_files =
    nonempty loc.Cabol_common.Ast.filename
    && List.exists
         (fun (file : Input.source_file) ->
           nonempty file.path && String.equal file.path loc.filename)
         source_files

  (** Attach locations to matching CPS name occurrences in structural source
      order. Each name owns a FIFO, so repeated occurrences consume distinct
      locations. Every recursive result is bound before the containing CPS
      constructor is built: OCaml's unspecified constructor-argument
      evaluation order therefore cannot reverse the queues. *)
  let locate_term_after_binders binders table term =
    let queues = Hashtbl.create 16 in
    let last_locations = Hashtbl.create 16 in
    List.iter
      (fun (name, loc) ->
        let queue =
          match Hashtbl.find_opt queues name with
          | Some queue -> queue
          | None ->
              let queue = Queue.create () in
              Hashtbl.add queues name queue;
              queue
        in
        Queue.add loc queue)
      table;
    let take name =
      match Hashtbl.find_opt queues name with
      | Some queue when not (Queue.is_empty queue) ->
          let loc = Queue.take queue in
          Hashtbl.replace last_locations name loc;
          Some loc
      | Some _ -> Hashtbl.find_opt last_locations name
      | None -> None
    in
    let wrap loc term =
      match loc, term with
      | Some _, Cps.TLocated _ -> term
      | Some loc, _ -> Cps.located loc term
      | None, _ -> term
    in
    (* Program parameters occur before the body in source order. They have no
       term node in CPS, so consume their declaration entries explicitly. *)
    List.iter (fun name -> ignore (take name)) binders;
    let rec is_lambda = function
      | Cps.TLocated (_, inner) -> is_lambda inner
      | Cps.TValue (Cps.VBuiltin "lambda") -> true
      | _ -> false
    in
    let rec map_terms = function
      | [] -> []
      | term :: rest ->
          let term = go term in
          let rest = map_terms rest in
          term :: rest
    and go term =
      match term with
      | Cps.TLocated (loc, inner) ->
          let inner = go inner in
          Cps.TLocated (loc, inner)
      | Cps.TLet (name, bound, body) ->
          let loc = take name in
          let bound = go bound in
          let body = go body in
          wrap loc (Cps.TLet (name, bound, body))
      | Cps.TLetCont (name, params, body, rest) ->
          let loc = take name in
          let body = go body in
          let rest = go rest in
          wrap loc (Cps.TLetCont (name, params, body, rest))
      | Cps.TVar name -> wrap (take name) term
      | Cps.TContApp (name, args) ->
          let loc = take name in
          let args = map_terms args in
          wrap loc (Cps.TContApp (name, args))
      | Cps.TPrimApp (op, args, cont) ->
          let loc = take cont in
          let args = map_terms args in
          wrap loc (Cps.TPrimApp (op, args, cont))
      | Cps.TApp (fn, [ Cps.TVar param; body ]) when is_lambda fn ->
          (* Lambda parameters are binders, not variable uses. Consume their
             declaration occurrence but keep the parameter as a raw [TVar],
             as required by the CPS validator and optimizer lambda views. *)
          let _ = take param in
          let fn = go fn in
          let body = go body in
          Cps.TApp (fn, [ Cps.TVar param; body ])
      | Cps.TApp (fn, args) ->
          let fn = go fn in
          let args = map_terms args in
          Cps.TApp (fn, args)
      | Cps.TIf (test, then_term, else_term) ->
          let test = go test in
          let then_term = go then_term in
          let else_term = go else_term in
          Cps.TIf (test, then_term, else_term)
      | Cps.TSelect (inner, field) ->
          let inner = go inner in
          Cps.TSelect (inner, field)
      | Cps.THalt inner ->
          let inner = go inner in
          Cps.THalt inner
      | (Cps.TValue _ | Cps.TError _) as term -> term
    in
    go term

  let locate_term table term = locate_term_after_binders [] table term

  type derived = {
    loc_map : (string * loc) list;
    use_locs : (string * loc) list;
  }

  let rec peel = function Cps.TLocated (_, inner) -> peel inner | term -> term

  let last_wins pairs =
    let rec unique seen acc = function
      | [] -> acc
      | (name, _) :: rest when List.mem name seen -> unique seen acc rest
      | ((name, _) as pair) :: rest -> unique (name :: seen) (pair :: acc) rest
    in
    unique [] [] (List.rev pairs)

  let unique_names names =
    let rec go seen acc = function
      | [] -> List.rev acc
      | name :: rest ->
          if List.mem name seen then go seen acc rest
          else go (name :: seen) (name :: acc) rest
    in
    go [] [] names

  let derive term =
    let rec walk loc_map use_locs term =
      match term with
      | Cps.TLocated (loc, inner) ->
          let loc_map, use_locs =
            match peel inner with
            | Cps.TLet (name, _, _) | Cps.TLetCont (name, _, _, _) ->
                ((name, loc) :: loc_map, use_locs)
            | Cps.TVar name ->
                (loc_map, (name, loc) :: use_locs)
            | Cps.TContApp (name, _) ->
                ((name, loc) :: loc_map, (name, loc) :: use_locs)
            | Cps.TPrimApp (_, _, cont) ->
                ((cont, loc) :: loc_map, (cont, loc) :: use_locs)
            | _ -> (loc_map, use_locs)
          in
          walk loc_map use_locs inner
      | Cps.TLet (_, bound, body) | Cps.TLetCont (_, _, bound, body) ->
          let loc_map, use_locs = walk loc_map use_locs bound in
          walk loc_map use_locs body
      | Cps.TApp (fn, args) ->
          let loc_map, use_locs = walk loc_map use_locs fn in
          List.fold_left
            (fun (loc_map, use_locs) arg -> walk loc_map use_locs arg)
            (loc_map, use_locs) args
      | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
          List.fold_left
            (fun (loc_map, use_locs) arg -> walk loc_map use_locs arg)
            (loc_map, use_locs) args
      | Cps.TIf (test, then_term, else_term) ->
          let loc_map, use_locs = walk loc_map use_locs test in
          let loc_map, use_locs = walk loc_map use_locs then_term in
          walk loc_map use_locs else_term
      | Cps.TSelect (inner, _) | Cps.THalt inner ->
          walk loc_map use_locs inner
      | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> (loc_map, use_locs)
    in
    let loc_map, use_locs = walk [] [] term in
    { loc_map = List.rev loc_map; use_locs = List.rev use_locs }

  let name_set names =
    let table = Hashtbl.create (List.length names + 8) in
    List.iter (fun name -> Hashtbl.replace table name ()) names;
    table

  let merge ~explicit ~derived ~source_files =
    let loc_seen = name_set (List.map fst explicit.Input.loc_map) in
    let use_seen =
      name_set
        (explicit.use_site_names
        @ List.map fst explicit.loc_map
        @ List.map fst explicit.use_locs)
    in
    let fill seen pairs =
      List.filter
        (fun (name, loc) ->
          if Hashtbl.mem seen name then false
          else if not (qualifies loc source_files) then false
          else (
            Hashtbl.replace seen name ();
            true))
        pairs
    in
    let loc_map = explicit.loc_map @ fill loc_seen (last_wins derived.loc_map) in
    let derived_uses =
      List.filter
        (fun (name, loc) ->
          (not (Hashtbl.mem use_seen name)) && qualifies loc source_files)
        derived.use_locs
    in
    let use_locs = explicit.use_locs @ derived_uses in
    {
      explicit with
      loc_map;
      use_locs;
      use_site_names =
        explicit.use_site_names @ unique_names (List.map fst derived_uses);
    }

  let attach ?program_loc ~explicit ~source_files program =
    let table = explicit.Input.loc_map @ explicit.use_locs in
    let declared name = List.mem_assoc name explicit.loc_map in
    let binders = List.filter declared program.Cps.params in
    let body =
      locate_term_after_binders binders table program.Cps.body
    in
    let body =
      match program_loc with
      | Some loc when qualifies loc source_files -> (
          match Cps.nearest_loc body with
          | Some _ -> body
          | None -> Cps.located loc body)
      | _ -> body
    in
    let program = { program with body } in
    let derived = derive program.body in
    let locs = merge ~explicit ~derived ~source_files in
    (program, locs)

  (* Production builders already attach the exact source occurrence to CPS
     nodes. Preserve those nodes through optimization and UPLC codegen. The
     explicit tables describe declarations and deliberate legacy overrides;
     deriving a use queue here would lose occurrence identity after rewrites.
     [attach]/[locate_term] above retain the old explicit-table adapter used
     by the compatibility tests; production lowering does not call it. *)
  let attach_program ?program_loc:_ ?(operands = [])
      ~(explicit : Input.source_map_locs) ~filename:_ ~source:_
      (program : Cps.program) =
    let is_operand_binding name =
      List.exists (fun operand -> operand.binding_name = name) operands
    in
    let explicit =
      { explicit with
        use_locs = List.filter (fun (name, _) -> not (is_operand_binding name)) explicit.use_locs;
        use_site_names = List.filter (fun name -> not (is_operand_binding name)) explicit.use_site_names }
    in
    ({ program with body = replace_operands operands program.body }, explicit)

end
(* END OX-B05 CPS SPANS *)

type lower_state = {
  next_name : int;
  locations : (string * Syntax.span) list;
}

let initial_state = { next_name = 0; locations = [] }

let locations state = state.locations

let fresh state prefix span =
  let name = Printf.sprintf "a4c_%s_%d" prefix state.next_name in
  (name,
   { next_name = state.next_name + 1;
     locations = (name, span) :: state.locations })

let backend_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = span.Syntax.start.filename;
    line_start = span.Syntax.start.line;
    line_end = span.Syntax.stop.line;
    col_start = span.Syntax.start.column;
    col_end = span.Syntax.stop.column }

let builder_span (span : Syntax.span) : Builder.span =
  { Cabol_backend.Diagnostic.filename = span.Syntax.start.filename;
    line_start = span.Syntax.start.line;
    line_end = span.Syntax.stop.line;
    col_start = span.Syntax.start.column;
    col_end = span.Syntax.stop.column }

let rec build_signer_list state tag (values : string list) span after =
  match values with
  | [] ->
      let k_nil, state = fresh state (tag ^ "_nil_k") span in
      let nil, state = fresh state (tag ^ "_nil") span in
      (match after state nil with
       | Error error -> Error error
       | Ok (body, state) ->
           Ok
             (Builder.letcont (builder_span span) k_nil [ nil ] body
                (Builder.prim (builder_span span) Cps.PMkNilData
                   [ Builder.unit (builder_span span) ] k_nil),
              state))
  | value :: rest ->
      let k_data, state = fresh state (tag ^ "_bdata_k") span in
      let data, state = fresh state (tag ^ "_data") span in
      let k_cons, state = fresh state (tag ^ "_cons_k") span in
      let cons, state = fresh state (tag ^ "_cons") span in
      (match
         build_signer_list state tag rest span (fun state tail ->
             match after state cons with
             | Error error -> Error error
             | Ok (body, state) ->
                 Ok
                   (Builder.letcont (builder_span span) k_data [ data ]
                      (Builder.letcont (builder_span span) k_cons [ cons ] body
                         (Builder.prim (builder_span span) Cps.PMkCons
                            [ Builder.var (builder_span span) data;
                              Builder.var (builder_span span) tail ] k_cons))
                      (Builder.prim (builder_span span) Cps.PBData
                         [ Builder.value (builder_span span)
                             (Cps.VByteString (Bytes.of_string value)) ] k_data),
                    state))
       with
       | Error error -> Error error
       | Ok (term, state) -> Ok (term, state))

let rec walk_signers state tag required span remaining list_var result_cont =
  if remaining = 0 then
    Ok
      (Builder.cont_app (builder_span span) result_cont
         [ Builder.bool (builder_span span) false ],
       state)
  else
    let k_head, state = fresh state (tag ^ "_head_k") span in
    let head, state = fresh state (tag ^ "_head") span in
    let k_bytes, state = fresh state (tag ^ "_unbdata_k") span in
    let bytes, state = fresh state (tag ^ "_bytes") span in
    let k_equal, state = fresh state (tag ^ "_equals_k") span in
    let equal, state = fresh state (tag ^ "_equals") span in
    let k_tail, state = fresh state (tag ^ "_tail_k") span in
    let tail, state = fresh state (tag ^ "_tail") span in
    (match walk_signers state tag required span (remaining - 1) tail result_cont
     with
     | Error error -> Error error
     | Ok (after_tail, state) ->
         let after_match =
           Builder.if_ (builder_span span) (Builder.var (builder_span span) equal)
             (Builder.cont_app (builder_span span) result_cont
                [ Builder.bool (builder_span span) true ])
             (Builder.letcont (builder_span span) k_tail [ tail ] after_tail
                (Builder.prim (builder_span span) Cps.PTailList
                   [ Builder.var (builder_span span) list_var ] k_tail))
         in
         let compare =
           Builder.letcont (builder_span span) k_equal [ equal ] after_match
             (Builder.prim (builder_span span) Cps.PEqualsByteString
                [ required;
                  Builder.var (builder_span span) bytes ] k_equal)
         in
         let unbytes =
           Builder.letcont (builder_span span) k_bytes [ bytes ] compare
             (Builder.prim (builder_span span) Cps.PUnBData
                [ Builder.var (builder_span span) head ] k_bytes)
         in
         let head_term =
           Builder.letcont (builder_span span) k_head [ head ] unbytes
             (Builder.prim (builder_span span) Cps.PHeadList
                [ Builder.var (builder_span span) list_var ] k_head)
         in
         Ok (head_term, state))

let rec first_signer_present_expression (expression : Core.expr) =
  match expression.Core.node with
  | Core.Signer_present { signers; signer } ->
      Some (expression.Core.span, signers.Core.span, signer.Core.span)
  | Core.Parenthesized inner -> first_signer_present_expression inner
  | Core.Binary (_, left, right) ->
      (match first_signer_present_expression left with
       | Some spans -> Some spans
       | None -> first_signer_present_expression right)
  | Core.Validity_starts_at_or_after _ -> None
  (* Gap-closure 2026-10-03 lane T-A: the validity-end fence bound is
     PosixTime — it cannot hold a signer leg. *)
  | Core.Context_validity_end
  | Core.Context_signers
  | Core.Context_validity_start
  | Core.Redeemer_constr_tag
  (* Lane 89 r2: redeemer/script-field value views are leaves — they can
     sit in a signer slot but never contain a signer leg. *)
  | Core.Redeemer_int
  | Core.Redeemer_time
  | Core.Redeemer_key
  | Core.Script_ref
  | Core.Script_ref_id
  | Core.Script_policy
  | Core.Validity_ends_at_or_before _
  | Core.Validity_ends_before _ -> None
  | Core.Output_paid_to _ | Core.Transaction_signed_by _
  | Core.Transaction_redeemer_message _ | Core.Transaction_authority_spent _
  | Core.Transaction_mints_exactly_one
  | Core.Transaction_validity_starts_at_or_after _
  | Core.Transaction_validity_starts_after _
  | Core.Value_paid_to_at_least _ | Core.Sha2_256_equals _
  | Core.Outputs_pay_asset_at_least _ | Core.Inputs_pay_asset_at_least _
  | Core.Mints_asset_at_least _ | Core.Mints_asset_exactly _
  | Core.Output_paid_any_asset _
  | Core.Continuation_datum_int_at_least _
  | Core.Continuation_datum_bytes_equal _
  | Core.Own_script_credential_eq _
  | Core.Outputs_pay_asset_at_least_own_script _
  | Core.Output_paid_any_asset_own_script _
  | Core.Reward_credential_eq _ | Core.Reward_pays_to_key _
  | Core.Reward_withdrawn_present | Core.Reward_withdrawn_at_least _
  | Core.Mints_own_asset_at_least _ | Core.Mints_own_asset_present _
  | Core.Mints_own_assets_exactly _
  | Core.Cert_at_index _ | Core.Cert_credential_is _
  | Core.Voter_is_committee | Core.Voter_is_drep | Core.Voter_is_stake_pool
  | Core.Voter_credential_is _
  | Core.Proposal_deposit_at_least _ | Core.Proposal_action_is _
  | Core.Transaction_outputs _ -> None
  | Core.Bool _ | Core.Int _ | Core.Bytes_literal _ | Core.Name _
  | Core.Enum_constructor _
  | Core.Time _ | Core.Keyhash _
  | Core.Call _ | Core.Field_projection _ | Core.Unary _ -> None

let rec first_signer_present_statement (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> first_signer_present_expression expression
  | Core.If (test, then_body, else_body) ->
      (match first_signer_present_expression test with
       | Some spans -> Some spans
       | None ->
           (match first_signer_present_statement_list then_body with
            | Some spans -> Some spans
            | None -> first_signer_present_statement_list else_body))
  | Core.Accept | Core.Reject _ | Core.Declare _ | Core.Assign _
  | Core.Bind _ | Core.Select _ | Core.For_each _
  | Core.Reduce_transaction_outputs _ | Core.With_as _ | Core.Match_as _ -> None

and first_signer_present_statement_list = function
  | [] -> None
  | statement :: rest ->
      (match first_signer_present_statement statement with
       | Some spans -> Some spans
       | None -> first_signer_present_statement_list rest)

let shared_signer_spans (validator : Core.validator) =
  match first_signer_present_statement_list validator.Core.body with
  | Some spans -> spans
  | None ->
      (validator.Core.span, validator.Core.span, validator.Core.span)

let build_membership_lambda state signer_bytes list_var query_var span =
  let result_cont, state = fresh state "signer_result_k" span in
  let tag, state = fresh state "signer_member" span in
  let result, state = fresh state "signer_member_result" span in
  let query = Builder.var (builder_span span) query_var in
  (match
     walk_signers state tag query span (List.length signer_bytes) list_var
       result_cont
   with
   | Error error -> Error error
   | Ok (walk, state) ->
       let body =
         Builder.letcont (builder_span span) result_cont [ result ]
           (Builder.var (builder_span span) result) walk
       in
       Ok
         (Builder.app (builder_span span)
            (Builder.value (builder_span span) (Cps.VBuiltin "lambda"))
            [ Builder.var (builder_span span) query_var; body ],
          state))

let build_shared_signer_scope signer_bytes state ~list_var ~membership_var
    ~list_span membership_lambda body =
  let span = list_span in
  let list_result_cont, state = fresh state "signer_list_result_k" span in
  let list_result, state = fresh state "signer_list_result" span in
  let list_tag, state = fresh state "signer_list" span in
  let list_rhs_after state built_list =
    Ok
      (Builder.cont_app (builder_span span) list_result_cont
         [ Builder.var (builder_span span) built_list ],
       state)
  in
  match build_signer_list state list_tag signer_bytes span list_rhs_after with
  | Error error -> Error error
  | Ok (list_rhs_body, state) ->
      let list_rhs =
        Builder.letcont (builder_span span) list_result_cont [ list_result ]
          (Builder.var (builder_span span) list_result) list_rhs_body
      in
      Ok
        (Builder.let_ (builder_span span) list_var list_rhs
           (Builder.let_ (builder_span span) membership_var membership_lambda body),
         state)
