(** EP-ADABASIC M2: one general lowering; the fallback where the cascade ends.

    A checked CONTEXT validator whose shape no enrolled route owns lowers
    here: the purpose check runs once from the purpose (R2 decodes with
    none), the context decoders of [Basic_ctx_decode] bind datum fields,
    the signatories list and the validity bounds, context reads rewrite to
    those bound names, and the [Basic_pure_cps] driver lowers the body
    unchanged.

    Shapes that stay with their existing route (or refusal) decline with
    [Not_applicable]: R1 (pure), structural (no context), MATCH
    narrowing, WITH … SCRIPT narrowing, WITH PAYLOAD, parameterized
    validators, and a second datum block over a different record. A
    body the driver cannot lower also declines: the base route's
    refusal (ABAS-CTX-CORE, E2401, E2402, XR/XA-CORE) stands, so only
    fully-lowered shapes flip — from refusal to artifact. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Cps = Cabol_cps.Cps_ast
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Runtime = Basic_signer_runtime
module Pure = Basic_pure_cps
module Decode = Basic_ctx_decode

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

(* A shape this route does not own: the caller keeps the previous route
   (or its refusal) so every existing artifact — and diagnostic — stays
   put. Raised during the rewrite scan only. *)
exception Decline

(* The checker guarantees every validator body terminates; a body that
   falls through is a lowering defect, never a shape to decline. *)
exception Falls_through of Syntax.span

let key = String.lowercase_ascii

type needs = {
  mutable datum : Core.record_declaration option;
  mutable signers : bool;
  mutable validity_start : bool;
  mutable validity_end : bool;
  mutable redeemer : bool;
  (* Lane 89 r2: the redeemer value views and the script field
     projections (raw decodes of the decoded context). *)
  mutable redeemer_int : bool;
  mutable redeemer_bytes : bool;
  mutable ref_id : bool;
  mutable policy : bool;
}

let fresh_needs () =
  { datum = None; signers = false; validity_start = false;
    validity_end = false; redeemer = false; redeemer_int = false;
    redeemer_bytes = false; ref_id = false; policy = false }

let find_record (contract : Core.contract) name =
  List.find_map
    (function
      | Core.Record_declaration record
        when String.equal (key record.Core.record_name) (key name) ->
          Some record
      | _ -> None)
    contract.Core.type_declarations

let is_datum_path (path : Core.expr) =
  match path.Core.node with
  | Core.Name binding -> String.equal (key binding.Core.declared_name) "datum"
  | _ -> false

module String_set = Set.Make (String)

(* Every name the author's own bindings declare, so the generated
   context-reader names cannot shadow (or be shadowed by) them. *)
let rec user_names_block names = function
  | [] -> names
  | statement :: rest ->
      user_names_block (user_names_stmt names statement) rest

and user_names_stmt names (statement : Core.statement) =
  let bind names (binding : Core.binding) =
    String_set.add (key binding.Core.declared_name) names
  in
  match statement.Core.node with
  | Core.Declare binding | Core.Assign (binding, _) | Core.Bind (binding, _) ->
      bind names binding
  | Core.If (_, then_body, else_body) ->
      user_names_block (user_names_block names then_body) else_body
  | Core.Select (_, cases, default_body) ->
      let names =
        List.fold_left
          (fun names (case : Core.case) ->
            user_names_block names case.Core.body)
          names cases
      in
      (match default_body with
      | None -> names
      | Some body -> user_names_block names body)
  | Core.For_each (binding, _, body) ->
      user_names_block (bind names binding) body
  | Core.Reduce_transaction_outputs { output; accumulator; _ } ->
      bind (bind names output) accumulator
  | Core.Require _ | Core.Accept | Core.Reject _ -> names
  | Core.With_as (_, _, inner) -> user_names_block names inner
  | Core.Match_as (_, arms, default_body) ->
      let names =
        List.fold_left
          (fun names (arm : Core.match_arm) ->
            let names =
              match arm.Core.binds with
              | None -> names
              | Some binds ->
                  List.fold_left
                    (fun names (binding, _) -> bind names binding)
                    names binds
            in
            user_names_block names arm.Core.body)
          names arms
      in
      user_names_block names default_body

let pick_name taken base =
  let rec probe candidate =
    if String_set.mem (key candidate) taken then
      probe (candidate ^ "_2")
    else candidate
  in
  probe base

let make_reader taken base (sample : Core.expr) =
  let declared_name = pick_name taken base in
  ( String_set.add (key declared_name) taken,
    { Core.declared_name; typ = sample.Core.typ; kind = Core.Parameter;
      span = sample.Core.span; origin = Core.Origin_dynamic } )

(* Rewrite one body: splice DATUM blocks, point context reads at the
   generated reader names, and record which decoders must run. Raises
   [Decline] on any shape owned elsewhere. *)
let rewrite_body (contract : Core.contract) taken body =
  let needs = fresh_needs () in
  let taken = ref taken in
  let signers_binding = ref None in
  let start_binding = ref None in
  let tag_binding = ref None in
  let rint_binding = ref None in
  let rbytes_binding = ref None in
  let ref_id_binding = ref None in
  let policy_binding = ref None in
  let reader kind base sample target =
    match !target with
    | Some binding -> binding
    | None ->
        let taken', binding = make_reader !taken base sample in
        taken := taken';
        target := Some binding;
        (match kind with
        | `Signers -> needs.signers <- true
        | `Start -> needs.validity_start <- true
        | `Tag -> needs.redeemer <- true
        | `Redeemer_int -> needs.redeemer_int <- true
        | `Redeemer_bytes -> needs.redeemer_bytes <- true
        | `Ref_id -> needs.ref_id <- true
        | `Policy -> needs.policy <- true);
        binding
  in
  let rec rewrite_expr (expression : Core.expr) : Core.expr =
    match expression.Core.node with
    | Core.Context_signers ->
        let binding =
          reader `Signers "m2_signers" expression signers_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Context_validity_start ->
        let binding =
          reader `Start "m2_start" expression start_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Redeemer_constr_tag ->
        let binding = reader `Tag "m2_rtag" expression tag_binding in
        { expression with Core.node = Core.Name binding }
    (* Lane 89 r2: the redeemer value views and the script field
       projections rewrite to generated reader bindings, exactly like
       the M2 signers/start/tag readers above. *)
    | Core.Redeemer_int | Core.Redeemer_time ->
        let binding =
          reader `Redeemer_int "m2_rint" expression rint_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Redeemer_key ->
        let binding =
          reader `Redeemer_bytes "m2_rbytes" expression rbytes_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Script_ref_id ->
        let binding =
          reader `Ref_id "m2_ref_id" expression ref_id_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Script_policy ->
        let binding =
          reader `Policy "m2_policy" expression policy_binding
        in
        { expression with Core.node = Core.Name binding }
    | Core.Validity_ends_at_or_before { bound } ->
        needs.validity_end <- true;
        { expression with
          Core.node =
            Core.Validity_ends_at_or_before { bound = rewrite_expr bound } }
    | Core.Validity_ends_before { bound } ->
        needs.validity_end <- true;
        { expression with
          Core.node = Core.Validity_ends_before { bound = rewrite_expr bound } }
    | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
        { expression with
          Core.node =
            Core.Validity_starts_at_or_after
              { validity_lower = rewrite_expr validity_lower;
                deadline = rewrite_expr deadline } }
    | Core.Signer_present { signers; signer } ->
        { expression with
          Core.node =
            Core.Signer_present
              { signers = rewrite_expr signers; signer = rewrite_expr signer } }
    | Core.Parenthesized inner ->
        { expression with Core.node = Core.Parenthesized (rewrite_expr inner) }
    | Core.Unary (operator, inner) ->
        { expression with Core.node = Core.Unary (operator, rewrite_expr inner) }
    | Core.Binary (operator, left, right) ->
        { expression with
          Core.node =
            Core.Binary (operator, rewrite_expr left, rewrite_expr right) }
    | Core.Call (signature, arguments) ->
        { expression with
          Core.node = Core.Call (signature, List.map rewrite_expr arguments) }
    | _ -> expression
  and rewrite_block in_datum (statements : Core.statement list) :
      Core.statement list =
    List.concat_map (rewrite_statement in_datum) statements
  and rewrite_statement in_datum (statement : Core.statement) :
      Core.statement list =
    let node = statement.Core.node in
    let single rewritten =
      [ { statement with Core.node = rewritten } ]
    in
    match node with
    | Core.With_as (path, typ, inner) -> (
        match typ with
        | Core.Record ref when is_datum_path path ->
            if in_datum then raise Decline;
            (match find_record contract ref.Core.name with
            | None -> raise Decline
            | Some record -> (
                (match needs.datum with
                | None -> needs.datum <- Some record
                | Some existing
                  when String.equal (key existing.Core.record_name)
                         (key record.Core.record_name) ->
                    ()
                | Some _ -> raise Decline);
                rewrite_block true inner))
        | _ -> raise Decline)
    | Core.Match_as _ -> raise Decline
    | Core.Declare _ | Core.Accept | Core.Reject _ -> [ statement ]
    | Core.Assign (binding, value) ->
        single (Core.Assign (binding, rewrite_expr value))
    | Core.Bind (binding, value) ->
        single (Core.Bind (binding, rewrite_expr value))
    | Core.Require condition ->
        single (Core.Require (rewrite_expr condition))
    | Core.If (test, then_body, else_body) ->
        single
          (Core.If
             ( rewrite_expr test, rewrite_block in_datum then_body,
               rewrite_block in_datum else_body ))
    | Core.Select (scrutinee, cases, default_body) ->
        let cases =
          List.map
            (fun (case : Core.case) ->
              { case with
                Core.pattern = rewrite_expr case.Core.pattern;
                body = rewrite_block in_datum case.Core.body })
            cases
        in
        let default_body =
          Option.map (rewrite_block in_datum) default_body
        in
        single (Core.Select (rewrite_expr scrutinee, cases, default_body))
    | Core.For_each (binding, iterable, body) ->
        single
          (Core.For_each
             (binding, rewrite_expr iterable, rewrite_block in_datum body))
    | Core.Reduce_transaction_outputs reduction ->
        single
          (Core.Reduce_transaction_outputs
             { reduction with
               predicate = rewrite_expr reduction.predicate;
               contribution = rewrite_expr reduction.contribution })
  in
  let rewritten = rewrite_block false body in
  ( needs,
    !signers_binding,
    !start_binding,
    !tag_binding,
    !rint_binding,
    !rbytes_binding,
    !ref_id_binding,
    !policy_binding,
    rewritten )

let kernel_purpose = function
  | Core.Spending -> Some Cabol_kernel.Script_context.Spending
  | Core.Minting -> Some Cabol_kernel.Script_context.Minting
  | Core.Certifying -> Some Cabol_kernel.Script_context.Certifying
  | Core.Rewarding -> Some Cabol_kernel.Script_context.Rewarding
  | Core.Voting -> Some Cabol_kernel.Script_context.Voting
  | Core.Proposing -> Some Cabol_kernel.Script_context.Proposing
  | Core.Any -> None

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-general";
    compiler_version = "adabasic-checked-general";
    deterministic_seed = "adabasic-checked-general";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

(** Lane 99 r4 B1: the lowering core shared by [try_compile_with] and the
    check-time fallback admission below. [Decline], [Pure.Unlowered] and
    [Falls_through] propagate exactly as the compile chain observes them;
    any other exception propagates as it would from [try_compile_with].
    Side-effect free (no [Compile.compile_from_cps], no file output). *)
let lower_to_input
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) : Input.t =
  match
    rewrite_body contract
      (user_names_block String_set.empty validator.Core.body)
      validator.Core.body
  with
  | ( needs,
            signers_binding,
            start_binding,
            tag_binding,
            rint_binding,
            rbytes_binding,
            ref_id_binding,
            policy_binding,
            body ) ->
              let supply = Pure.make_supply () in
              let info =
                { Pure.supply = supply;
                  Pure.enum_index = Pure.enum_index_of contract }
              in
              let span = validator.Core.span in
              (* Lane 99 r32 B1 (controller correction of r31 C1):
                 the locked AdaBasic contract says "Nothing, a
                 malformed datum ... rejects at the DIM statement", so
                 the typed datum DIM decodes eagerly with its
                 full-shape check (presence, tag, arity) before policy
                 execution, and the redeemer tag/int/bytes views decode
                 eagerly too. ONLY the optional validity lower bound
                 (which may be infinite) decodes per use via
                 [lower_reader] below, so a NegInf lower bound rejects
                 only on paths that evaluate the read (CU-117 class). *)
              let with_datum decoded body_of =
                match needs.datum with
                | None -> body_of []
                | Some record ->
                    Decode.with_datum_fields ~policy:check_policy supply span
                      ~si_fields:
                        (match decoded.Decode.si_fields with
                         | Some fields -> fields
                         | None ->
                             invalid_arg
                               "datum read needs a purpose-checked ScriptInfo")
                      ~maybe_tail:decoded.Decode.si_maybe_tail
                      ~record
                      ~body:body_of
              in
              let lazy_reader flag
                  (binding : Core.binding option)
                  (run : (Cps.var -> Cps.term) -> Cps.term) =
                match flag, binding with
                | true, Some binding ->
                    [ (key binding.Core.declared_name, run) ]
                | _ -> []
              in
              let with_signers decoded body_of =
                if needs.signers then
                  Decode.with_signers ~policy:check_policy supply span
                    ~txinfo_fields:decoded.Decode.txinfo_fields
                    ~sigs_tail:decoded.Decode.txinfo_sigs_tail
                    ~body:body_of
                else body_of ""
              in
              let lower_reader decoded =
                lazy_reader needs.validity_start start_binding (fun k ->
                    Decode.with_validity_lower ~policy:check_policy supply
                      span
                      ~txinfo_fields:decoded.Decode.txinfo_fields
                      ~range_tail:decoded.Decode.txinfo_range_tail
                      ~body:k)
              in
              let with_upper decoded body_of =
                if needs.validity_end then
                  Decode.with_validity_upper ~policy:check_policy supply span
                    ~txinfo_fields:decoded.Decode.txinfo_fields
                    ~range_tail:decoded.Decode.txinfo_range_tail
                    ~body:body_of
                else body_of "" ""
              in
              (* Lane 89 r2: the redeemer value views and the script field
                 projections bind from the already-decoded context with
                 the same raw projections the residual routes use. The
                 script fields need a named purpose's ScriptInfo; the
                 checker gates them to SPENDING (ref) and MINTING
                 (policy), so a missing field list here is a lowering
                 defect, refused located rather than crashing. *)
              let with_redeemer decoded body_of =
                if needs.redeemer then
                  Decode.with_redeemer_tag ~policy:check_policy supply span
                    ~redeemer:decoded.Decode.redeemer ~body:body_of
                else body_of ""
              in
              let with_redeemer_int decoded body_of =
                if needs.redeemer_int then
                  Decode.with_redeemer_int supply span
                    ~redeemer:decoded.Decode.redeemer ~body:body_of
                else body_of ""
              in
              let with_redeemer_bytes decoded body_of =
                if needs.redeemer_bytes then
                  Decode.with_redeemer_bytes supply span
                    ~redeemer:decoded.Decode.redeemer ~body:body_of
                else body_of ""
              in
              let with_ref_id decoded body_of =
                if needs.ref_id then
                  match decoded.Decode.si_fields with
                  | Some si_fields ->
                      Decode.with_script_ref_id supply span ~si_fields
                        ~body:body_of
                  | None -> raise (Falls_through span)
                else body_of ""
              in
              let with_policy decoded body_of =
                if needs.policy then
                  match decoded.Decode.si_fields with
                  | Some si_fields ->
                      Decode.with_script_policy supply span ~si_fields
                        ~body:body_of
                  | None -> raise (Falls_through span)
                else body_of ""
              in
              let term =
                (* B3 (ledger-shape review r1; user decision 2026-11-09):
                   the payload shape is proven for every purpose whether
                   or not the program reads datum fields through it -- an
                   unread wrong-kind payload must reject by default.
                   [require_payload_shape] still honours the check policy,
                   so [--unchecked=ledger-context] keeps the old path. *)
                Decode.with_context ~policy:check_policy supply span
                  ~purpose:validator.Core.purpose ~ctx_var:"ctx"
                  ~check_payload:true
                  ~body:(fun decoded ->
                    (* Lane 99 r32 B1: datum and redeemer views decode
                       eagerly above; only the validity lower bound
                       stays a per-use reader (CU-117: infinite bound
                       faults only where evaluated). *)
                    let readers =
                      List.fold_left
                        (fun map (name, run) ->
                          Pure.String_map.add name run map)
                        Pure.String_map.empty
                        (lower_reader decoded)
                    in
                    with_datum decoded (fun field_vars ->
                        with_signers decoded (fun signers_var ->
                            with_upper decoded (fun end_value end_infinite ->
                                with_redeemer decoded (fun tag_var ->
                                with_redeemer_int decoded (fun rint_var ->
                                with_redeemer_bytes decoded (fun rbytes_var ->
                                with_ref_id decoded (fun ref_id_var ->
                                with_policy decoded (fun policy_var ->
                                let vars =
                                  List.fold_left
                                    (fun vars (field_name, var) ->
                                      Pure.String_map.add (key field_name)
                                        (Pure.Assigned var) vars)
                                    Pure.empty_env.Pure.vars field_vars
                                in
                                let vars, signers =
                                  match signers_binding with
                                  | None -> (vars, None)
                                  | Some binding ->
                                      ( Pure.String_map.add
                                          (key binding.Core.declared_name)
                                          (Pure.Assigned signers_var) vars,
                                        Some signers_var )
                                in
                                let vars =
                                  match tag_binding with
                                  | None -> vars
                                  | Some binding ->
                                      Pure.String_map.add
                                        (key binding.Core.declared_name)
                                        (Pure.Assigned tag_var) vars
                                in
                                let add_reader vars
                                    (binding : Core.binding option) var =
                                  match binding with
                                  | None -> vars
                                  | Some binding ->
                                      Pure.String_map.add
                                        (key binding.Core.declared_name)
                                        (Pure.Assigned var) vars
                                in
                                let vars =
                                  add_reader vars rint_binding rint_var
                                  |> (fun vars ->
                                       add_reader vars rbytes_binding
                                         rbytes_var)
                                  |> (fun vars ->
                                       add_reader vars ref_id_binding
                                         ref_id_var)
                                  |> (fun vars ->
                                       add_reader vars policy_binding
                                         policy_var)
                                in
                                let env =
                                  { Pure.vars = vars;
                                    Pure.signers = signers;
                                    Pure.validity_end =
                                      (if needs.validity_end then
                                         Some (end_value, end_infinite)
                                       else None);
                                    Pure.readers = readers }
                                in
                                let _, falls, mk_body =
                                  Pure.lower_block info env body
                                in
                                if falls then
                                  raise (Falls_through span)
                                else
                                  mk_body
                                    (Builder.unit
                                       (Runtime.builder_span span)))))))))))
              in
              let program =
                Builder.program ~name:contract.Core.name ~params:[ "ctx" ]
                  ~body:term ()
              in
              let locations = List.rev supply.Pure.locations in
              let explicit =
                { Input.loc_map = locations; use_locs = locations;
                  use_site_names = List.map fst locations; output_file }
              in
              let program, locs =
                Runtime.Cps_spans.attach_program
                  ~program_loc:(Runtime.Cps_spans.loc_of_span span)
                  ~explicit ~filename ~source program
              in
              let input =
                { Input.program;
                  source_files = [ { path = filename; content = Some source } ];
                  field_strategy = Input.No_fields; language_id = "adabasic";
                  language_version = "checked-general";
                  purpose =
                    (match validator.Core.purpose with
                    | None -> None
                    | Some purpose -> kernel_purpose purpose);
                  source_map_locs = Some locs }
              in
              input

let try_compile_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) : attempt =
  match validator.Core.purpose, validator.Core.context with
  | None, _ ->
      (* R1 owns purpose-free validators. *)
      Not_applicable
  | Some _, None ->
      (* Structural validators keep the structural route (or E2402). *)
      Not_applicable
  | Some _, Some _ -> (
      if validator.Core.parameters <> [] then Not_applicable
      else
        match
          lower_to_input ~check_policy ~output_file ~filename ~source contract
            validator
        with
        | input -> (
            let outcome =
              Compile.compile_from_cps ?requested_optimization
                (backend_config ()) input
            in
            (* Lane 99 r25 (controller ruling under ADDENDUM 15): the R2
               always-accept warning — the same code and text as the R1
               [ABAS-W2406]. It fires exactly when the validator is
               purpose-agnostic ([Core.Any]) and the body is
               unconditionally accepting (the [Pure.statement_accept_only]
               analysis: no REQUIRE and no REJECT on any path, every
               bound/tested/scrutinized expression total): the checker
               refuses every context read under ANY, so such a body
               inspects ctx only through the envelope decode, and the
               lowered script accepts every well-formed ledger
               transaction. Purposeful validators never carry [Core.Any];
               guarded R2 bodies carry a REQUIRE or REJECT and stay
               silent. Artifacts and exit status are untouched (a Warning
               never trips [Cabol_backend.Diagnostic.has_error]), at every
               -O level. *)
            let functions =
              List.fold_left
                (fun map (definition : Core.function_definition) ->
                  Pure.String_map.add
                    (Pure.key definition.Core.signature.Core.name)
                    definition.Core.body map)
                Pure.String_map.empty contract.Core.functions
            in
            if
              validator.Core.purpose = Some Core.Any
              && List.for_all
                   (Pure.statement_accept_only functions [])
                   validator.Core.body
            then
              let warning =
                Cabol_backend.Diagnostic.warning ~code:Pure.r1_warning_code
                  ~message:Pure.r1_warning_text
                  ~primary:(Runtime.builder_span validator.Core.span)
                  ~origin:Cabol_backend.Diagnostic.Lowering
                  ~language_id:"adabasic" ()
              in
              Compiled
                {
                  outcome with
                  Compile.diagnostics =
                    outcome.Compile.diagnostics @ [ warning ];
                }
            else Compiled outcome)
        | exception Decline -> Not_applicable
        | exception Pure.Unlowered _ -> Not_applicable
        | exception Falls_through span ->
            Lowering_error
              { Syntax.code = "ABAS-E2401"; span;
                message =
                  "checked CONTEXT validator body falls through (the \
                   checker guarantees termination; this is a lowering \
                   defect)" })

(** Lane 99 r4 B1: check-time mirror of the CLI [general_fallback] rescue
    (Adabasic_canonical_cli.general_fallback): true exactly when
    [try_compile_with] under the all-on policy would answer [Compiled].
    The rewarding/governance boundary admissions consult this after their
    own route refusal, so check refuses exactly what the full chain
    (route plus fallback) refuses. Any lowering exception — including an
    unexpected one, where compile itself would fail — reads as declined:
    check then keeps the route's located refusal instead of crashing. *)
let admits_for_check
    (contract : Core.contract) (validator : Core.validator) : bool =
  match validator.Core.purpose, validator.Core.context with
  | None, _ | Some _, None -> false
  | Some _, Some _ -> (
      if validator.Core.parameters <> [] then false
      else
        match
          lower_to_input ~output_file:"<check>" ~filename:"<check>"
            ~source:"" contract validator
        with
        | _ -> true
        | exception _ -> false)

let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

