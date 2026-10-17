(** Structural CONTEXT Spending validator → residual_sc_fragment compiler. *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile

module Runtime = Basic_signer_runtime

type error = Syntax.error

let backend_failure = "ABAS-CTX-BACKEND"
let malformed_core = "ABAS-CTX-CORE"
let error_to_string = Syntax.error_to_string
let ( let* ) = Result.bind

let error_at span code message = Error { Syntax.code; message; span }

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun error ->
      { Syntax.code = backend_failure; span;
        message =
          Fragment.error_code error ^ ": " ^ Fragment.error_message error })
    result

let guard_purpose = function
  | Some Core.Spending -> Fragment.Guard_spending
  | Some Core.Minting -> Fragment.Guard_minting
  | Some Core.Certifying -> Fragment.Guard_certifying
  | Some Core.Rewarding -> Fragment.Guard_rewarding
  | Some Core.Voting -> Fragment.Guard_voting
  | Some Core.Proposing -> Fragment.Guard_proposing
  (* EP-ADABASIC M1: R1/R2 validators never reach this lowering. *)
  | None | Some Core.Any ->
      invalid_arg "basic_context_residual: R1/R2 has no guard purpose"

let datum_element typ =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Ok Fragment.Datum_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Ok Fragment.Datum_int
  | _ -> Error `Unsupported

type nest =
  | Direct_datum of {
      record : Core.record_declaration;
      body : Core.statement list;
    }
  | Matched_redeemer of {
      record : Core.record_declaration;
      match_path : Core.expr;
      arms : Core.match_arm list;
      default_body : Core.statement list;
    }

let find_record_in_contract (contract : Core.contract) (ref : Core.type_ref) =
  List.find_map
    (function
      | Core.Record_declaration record
        when String.equal
               (String.lowercase_ascii record.record_name)
               (String.lowercase_ascii ref.name) ->
          Some record
      | _ -> None)
    contract.type_declarations

let name_binding (expression : Core.expr) =
  match expression.Core.node with
  | Core.Name binding -> Some binding
  | _ -> None

let same_binding (left : Core.binding) (right : Core.binding) =
  left.kind = right.kind && left.typ = right.typ
  && String.equal left.declared_name right.declared_name
  && left.span = right.span

(* R4-P1 lane A (ABA-35): [~allow_direct_datum] widens the nest admission to
   the DIRECT datum-WITH body (`WITH DATUM AS <record>`, the lane-AD/
   lane-T-A datum-WITH shape the parameterized spelling composes with, e.g.
   after the datum-module DIM rewrite) — for PARAMETERIZED validators only,
   a shape no pre-lane route owned (every pre-lane CONTEXT validator
   reaching this route carried the nested script-narrow + datum-nest and is
   unaffected). *)
let parse_nest ~(allow_direct_datum : bool) (contract : Core.contract)
    (body : Core.statement list) : (nest, error) result =
  match body with
  | [ { Core.node =
         Core.With_as
           (_, _, [ { Core.node = Core.With_as (_, Core.Record ref, inner); _ } ]);
       _ } ] -> (
      match find_record_in_contract contract ref with
      | None ->
          error_at contract.span malformed_core
            (Printf.sprintf "unknown datum record %S" ref.name)
      | Some record -> (
          match inner with
          | [ { Core.node = Core.Match_as (path, arms, default_body); _ } ] ->
              Ok
                (Matched_redeemer
                   { record; match_path = path; arms; default_body })
          | body -> Ok (Direct_datum { record; body })))
  | [ { Core.node = Core.With_as (_, Core.Record ref, inner); _ } ]
    when allow_direct_datum -> (
      match find_record_in_contract contract ref with
      | None ->
          error_at contract.span malformed_core
            (Printf.sprintf "unknown datum record %S" ref.name)
      | Some record -> Ok (Direct_datum { record; body = inner }))
  | _ ->
      error_at contract.span malformed_core
        "CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER"

let arm_prefix (statements : Core.statement list) span =
  match List.rev statements with
  | { Core.node = Core.Accept; _ } :: prefix -> Ok (List.rev prefix)
  | { Core.node = Core.Reject _; _ } :: _ ->
      error_at span malformed_core
        "CONTEXT MATCH arm must end with ACCEPT (rejections belong in WHEN OTHER)"
  | _ ->
      error_at span malformed_core
        "CONTEXT MATCH arm must end with ACCEPT"

let resolve_var binders binding =
  List.find_map
    (fun (candidate, variable) ->
      if same_binding candidate binding then Some variable else None)
    binders

let lower_require operands scope binders ~leg_prefix span success (expression : Core.expr) =
  let use role binding (value : Core.expr) =
    let role = Printf.sprintf "%s_%d_%d_%d_%d_%s" leg_prefix
        value.span.start.line value.span.start.column
        value.span.stop.line value.span.stop.column role in
    let operand = Runtime.Cps_spans.operand ~role ~binding ~span:value.span in
    operands := operand :: !operands;
    operand.use_name
  in
  match expression.Core.node with
  | Core.Transaction_signed_by { signer } -> (
      match name_binding signer with
      | None ->
          error_at span malformed_core
            "TRANSACTION_SIGNED_BY must name a visible binding"
      | Some binding -> (
          match resolve_var binders binding with
          | None ->
              error_at signer.span malformed_core
                "TRANSACTION_SIGNED_BY does not name an exact live field binding"
          | Some pkh_var ->
              fragment_result span
                (Enrolled.signer_present_bound ~bounds:Enrolled.bounds
                   ~overflow_site:
                     (fragment_site (leg_prefix ^ "-signer-overflow") span)
                   ~overflow_reject:
                     "AdaBasic CONTEXT signatory list exceeds approved MAX 8"
                   ~scope ~context_var:"ctx" ~pkh_var:(use "signer" pkh_var signer)
                   ~site:(fragment_site (leg_prefix ^ "-signer") span)
                   ~reject:"AdaBasic CONTEXT signer REQUIRE failed" ~success)))
  | Core.Transaction_validity_starts_at_or_after { deadline } -> (
      match name_binding deadline with
      | None ->
          error_at span malformed_core
            "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER must name a visible binding"
      | Some binding -> (
          match resolve_var binders binding with
          | None ->
              error_at deadline.span malformed_core
                "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER does not name an exact live field binding"
          | Some deadline_var ->
              fragment_result span
                (Fragment.validity_starts_at_or_after_bound ~scope
                   ~context_var:"ctx" ~deadline_var:(use "deadline" deadline_var deadline)
                   ~site:(fragment_site (leg_prefix ^ "-validity") span)
                   ~reject:"AdaBasic CONTEXT validity REQUIRE failed" ~success)))
  | Core.Transaction_validity_starts_after { deadline } -> (
      match name_binding deadline with
      | None ->
          error_at span malformed_core
            "TRANSACTION_VALIDITY_STARTS_AFTER must name a visible binding"
      | Some binding -> (
          match resolve_var binders binding with
          | None ->
              error_at deadline.span malformed_core
                "TRANSACTION_VALIDITY_STARTS_AFTER does not name an exact live field binding"
          | Some deadline_var ->
              fragment_result span
                (Fragment.validity_starts_after_bound ~scope ~context_var:"ctx"
                   ~deadline_var:(use "deadline" deadline_var deadline)
                   ~site:(fragment_site (leg_prefix ^ "-validity-after") span)
                   ~reject:"AdaBasic CONTEXT strict validity REQUIRE failed"
                   ~success)))
  | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
      match name_binding beneficiary, name_binding minimum with
      | Some beneficiary_binding, Some minimum_binding -> (
          match
            resolve_var binders beneficiary_binding,
            resolve_var binders minimum_binding
          with
          | Some beneficiary_var, Some minimum_var ->
              fragment_result span
                (Enrolled.bounded_value_paid_to_at_least_bound ~bounds:Enrolled.bounds ~scope
                   ~context_var:"ctx"
                   ~beneficiary_var:(use "beneficiary" beneficiary_var beneficiary)
                   ~minimum_var:(use "minimum" minimum_var minimum)
                   ~loop_site:(fragment_site (leg_prefix ^ "-paid-loop") span)
                   ~projection_site:
                     (fragment_site (leg_prefix ^ "-paid-project") span)
                   ~filter_site:(fragment_site (leg_prefix ^ "-paid-filter") span)
                   ~sum_site:(fragment_site (leg_prefix ^ "-paid-sum") span)
                   ~threshold_site:
                     (fragment_site (leg_prefix ^ "-paid-threshold") span)
                   ~overflow_site:
                     (fragment_site (leg_prefix ^ "-paid-overflow") span)
                   ~reject:"AdaBasic CONTEXT paid REQUIRE failed"
                   ~overflow_reject:"AdaBasic CONTEXT output overflow" ~success)
          | _ ->
              error_at span malformed_core
                "VALUE_PAID_TO_AT_LEAST does not name exact live field bindings")
      | _ ->
          error_at span malformed_core
            "VALUE_PAID_TO_AT_LEAST must name visible beneficiary and minimum bindings")
  | Core.Sha2_256_equals { preimage; digest } -> (
      match name_binding preimage, name_binding digest with
      | Some preimage_binding, Some digest_binding -> (
          match
            resolve_var binders preimage_binding,
            resolve_var binders digest_binding
          with
          | Some preimage_var, Some digest_var ->
              fragment_result span
                (Fragment.sha2_256_bound_equals ~scope ~context_var:"ctx"
                   ~preimage_var:(use "preimage" preimage_var preimage)
                   ~digest_var:(use "digest" digest_var digest)
                   ~site:(fragment_site (leg_prefix ^ "-hashlock") span)
                   ~reject:"AdaBasic CONTEXT hashlock REQUIRE failed" ~success)
          | _ ->
              error_at span malformed_core
                "SHA2_256_EQ does not name exact live field bindings")
      | _ ->
          error_at span malformed_core
            "SHA2_256_EQ must name visible preimage and digest bindings")
  | _ ->
      error_at span malformed_core
        "unsupported REQUIRE in CONTEXT validator (expected signer, validity, \
         paid, or hashlock leg)"

(* Nest later REQUIREs inside earlier ones so evaluation/diagnostics hit the
   first written REQUIRE first (source order), not the reverse wrap order. *)
let lower_requires operands scope binders ~leg_prefix success statements =
  (* A repeated source REQUIRE needs a fresh fragment site. Keep the first
     site's historical name, and allocate later sites in source order before
     lowering. This is only generated-name ownership; operand origins remain
     attached to their checked expression identities. *)
  let role (expression : Core.expr) =
    match expression.node with
    | Core.Transaction_signed_by _ -> "signer"
    | Core.Transaction_validity_starts_at_or_after _ -> "validity"
    | Core.Transaction_validity_starts_after _ -> "validity-after"
    | Core.Value_paid_to_at_least _ -> "paid"
    | Core.Sha2_256_equals _ -> "hashlock"
    | _ -> "unsupported"
  in
  let rec walk seen = function
    | [] -> Ok success
    | { Core.node = Core.Require expr; _ } :: rest ->
        let role = role expr in
        let previous = List.length (List.filter (( = ) role) seen) in
        let prefix = if previous = 0 then leg_prefix
          else Printf.sprintf "%s-repeat-%s-%d" leg_prefix role previous in
        let* inner = walk (role :: seen) rest in
        lower_require operands scope binders ~leg_prefix:prefix expr.Core.span inner expr
    | _ :: _ ->
        error_at
          { Syntax.start = { filename = "<context>"; line = 1; column = 0 };
            stop = { filename = "<context>"; line = 1; column = 0 } }
          malformed_core
          "CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT"
  in
  walk [] statements

let lower_arm operands ~scope ~datum_binders (arm : Core.match_arm) =
  let* prefix = arm_prefix arm.body arm.span in
  let leg_prefix = arm.constr.constr_name in
  let* success =
    fragment_result arm.span
      (Fragment.unit_success ~scope
         ~site:(fragment_site (leg_prefix ^ "-accept") arm.span))
  in
  let finish binders =
    lower_requires operands scope binders ~leg_prefix success prefix
  in
  (* R-A: [Some binds] (SELECT CASE payload binds) decodes exactly the bound
     fields, positionally; [None] (MATCH … WHEN AS) opens every declared
     field. A partial bind leaves the suffix unread — a malformed suffix the
     arm never reads must not reject it. *)
  let ordered_fields = function
    | None ->
        List.mapi
          (fun index (field : Core.constr_field) ->
            ({ Core.declared_name = field.field_name; typ = field.typ;
               kind = Core.Parameter; span = field.span },
             index))
          arm.constr.fields
    | Some binds -> binds
  in
  let ordered = ordered_fields arm.binds in
  if ordered = [] then finish datum_binders
  else
    (* Site names are unique within the dispatch. The MATCH route keeps its
       historical "redeemer-field" name byte-for-byte; the SELECT bind route
       names each site '<constr>-field-<i>' — constr names are arm-unique
       (tags are distinct) and indexes are field-unique within the arm, the
       same convention [lower_requires] uses for repeated REQUIRE legs. *)
    let field_site_name = function
      | None -> fun _index -> "redeemer-field"
      | Some _ ->
          fun index -> Printf.sprintf "%s-field-%d" leg_prefix index
    in
    let site_name = field_site_name arm.binds in
    let rec bind_fields binders (ordered : (Core.binding * int) list) =
      match ordered with
      | [] -> finish binders
      | (binding, index) :: rest -> (
          match datum_element binding.typ with
          | Error `Unsupported ->
              error_at binding.span malformed_core
                "unsupported redeemer CONSTR field type for residual binding"
          | Ok element ->
              let site =
                fragment_site (site_name index) binding.span
              in
              let binder = Fragment.redeemer_field_binder ~scope ~site ~index in
              let binders = (binding, binder) :: binders in
              let* inner = bind_fields binders rest in
              fragment_result binding.span
                (Fragment.with_redeemer_field ~purpose:Fragment.Guard_spending
                   ~scope ~context_var:"ctx" ~index ~element ~site
                   ~reject:"AdaBasic CONTEXT redeemer field unreadable"
                   ~body:(fun _ -> Ok inner)))
    in
    bind_fields datum_binders ordered

let tag_int tag =
  if Z.sign tag < 0 || not (Z.fits_int tag) then None else Some (Z.to_int tag)

let lower_match operands ~scope ~purpose ~datum_binders ~(match_path : Core.expr)
    ~(arms : Core.match_arm list) ~(default_body : Core.statement list) =
  let* branches =
    List.fold_left
      (fun acc (arm : Core.match_arm) ->
        let* reversed = acc in
        let* branch_fragment = lower_arm operands ~scope ~datum_binders arm in
        match tag_int arm.constr.tag with
        | None ->
            error_at arm.constr.span malformed_core
              "CONSTR tag must be a bounded non-negative integer"
        | Some constr_tag ->
            Ok
              ({ Fragment.constr_tag;
                 constr_arity = List.length arm.constr.fields;
                 constr_site = fragment_site arm.constr.constr_name arm.span;
                 constr_branch = branch_fragment }
              :: reversed))
      (Ok []) arms
  in
  let* () =
    match default_body with
    | [ { Core.node = Core.Reject _; _ } ] -> Ok ()
    | [ { Core.node = Core.Accept; span; _ } ] ->
        error_at span malformed_core
          "WHEN OTHER must REJECT; ACCEPT is not valid for CONTEXT MATCH defaults"
    | [] ->
        error_at match_path.span malformed_core
          "WHEN OTHER must be exactly one REJECT statement"
    | { span; _ } :: _ ->
        error_at span malformed_core
          "WHEN OTHER must be exactly one REJECT statement"
  in
  let reject_message =
    match default_body with
    | [ { Core.node = Core.Reject message; _ } ] -> message
    | _ -> "AdaBasic CONTEXT unknown or malformed redeemer action"
  in
  fragment_result match_path.span
    (Fragment.dispatch_redeemer_constr ~purpose ~scope ~context_var:"ctx"
       ~projection_site:(fragment_site "redeemer-project" match_path.span)
       ~branches:(List.rev branches)
       ~dispatch_site:(fragment_site "redeemer-dispatch" match_path.span)
       ~reject:reject_message)

(* The datum walk runs once for every declared field: the shared Spending
   envelope (constructor tag and arity) is decoded and checked a single time
   by [with_spending_datum_checked], and each field is projected from the
   shared decoded pair with tails and element unwrap only. The per-field
   projections nest outermost-first in declaration order, so the observable
   failure order matches the old per-field walks. *)
let nest_datum_fields ~scope (record : Core.record_declaration) body =
  let field_site (field : Core.record_field) =
    fragment_site ("datum-" ^ field.field_name) field.span
  in
  let field_reject (field : Core.record_field) =
    Printf.sprintf "AdaBasic CONTEXT datum field %s unreadable"
      field.field_name
  in
  let rec collect index binders specs = function
    | [] -> Ok (List.rev specs, binders)
    | (field : Core.record_field) :: rest -> (
        match datum_element field.typ with
        | Error `Unsupported ->
            error_at field.span malformed_core
              (Printf.sprintf "unsupported datum field type for %S"
                 field.field_name)
        | Ok element ->
            let site = field_site field in
            let binder = Fragment.datum_field_binder ~scope ~site ~index in
            let binding : Core.binding =
              { declared_name = field.field_name; typ = field.typ;
                kind = Core.Parameter; span = field.span }
            in
            collect (index + 1) ((binding, binder) :: binders)
              ((field, index, element, site) :: specs) rest)
  in
  (* Bind one projected field around the inner fragment. The inner fragment
     is built first so Syntax errors (e.g. WHEN OTHER ACCEPT) keep their
     original code/span instead of being re-wrapped as ABAS-CTX-BACKEND at
     a datum-field site. Backend errors here are defensive-impossible (sites
     are pre-validated, indexes are in range by construction); they surface
     at the record span through the outer [fragment_result], as with every
     other decoded-context callback. *)
  let rec bind_fields datum inner = function
    | [] -> Ok inner
    | (field, index, element, site) :: rest ->
        let* rest_frag = bind_fields datum inner rest in
        Fragment.with_datum_field_in_decoded ~datum ~index ~element ~site
          ~reject:(field_reject field) ~body:(fun _ -> Ok rest_frag)
  in
  let* specs, binders = collect 0 [] [] record.fields in
  (* Evaluate the body after the element checks, as the old walk did, so a
     body Syntax error is reported before any backend datum error. *)
  let* inner = body binders in
  let arity = List.length record.fields in
  let constr_site = fragment_site "datum-constr" record.span in
  let constr_reject = "AdaBasic CONTEXT datum constructor shape mismatch" in
  match specs with
  | [] ->
      (* No projected field: keep the legacy envelope-only guard, exactly
         as the old walk left it — the retained [Nothing] predicate in the
         shared wrapper below belongs to projecting paths only. *)
      fragment_result record.span
        (Fragment.guard_spending_datum_constr ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:constr_site
           ~reject:constr_reject ~success:inner)
  | _ :: _ ->
      fragment_result record.span
        (Fragment.with_spending_datum_checked ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:constr_site
           ~reject:constr_reject
           ~body:(fun datum -> bind_fields datum inner specs))

(* R4-P1 lane A (ABA-35): one decode step per declared script parameter.
   The program's leading binder holds the sidecar's raw Plutus Data
   constant; [param_decoded] is the CPS binder holding the DECODED value
   the leg builders consume, bound by [param_cont] from [param_binder]
   through [param_op] — the same fail-closed decode a datum-field binder
   gets, and the same element-type law (the evidenced scalar parameter
   types; anything else is a located refusal). *)
type parameter_decode = {
  param_binding : Core.binding;
  param_binder : string;  (* the program's leading binder (declared name) *)
  param_decoded : string; (* the decoded value the legs consume *)
  param_cont : string;    (* the decode continuation *)
  param_op : Cabol_cps.Cps_ast.primop;
  param_span : Syntax.span;
}

let parameter_decode_plan (validator : Core.validator) :
    (parameter_decode list, error) result =
  let rec loop index reversed = function
    | [] -> Ok (List.rev reversed)
    | (binding : Core.binding) :: rest -> (
        match datum_element binding.typ with
        | Error `Unsupported ->
            error_at binding.span malformed_core
              (Printf.sprintf
                 "unsupported PARAMETER type for %S; the parameter channel \
                  carries Integer, ByteString, PaymentKeyHash, PosixTime, \
                  Lovelace, and TxId values (raw Plutus Data from the \
                  deployment sidecar)"
                 binding.declared_name)
        | Ok element ->
            let op =
              match element with
              | Fragment.Datum_bytes -> Cabol_cps.Cps_ast.PUnBData
              | Fragment.Datum_int -> Cabol_cps.Cps_ast.PUnIData
            in
            loop (index + 1)
              ({
                param_binding = binding;
                param_binder = binding.declared_name;
                param_decoded =
                  Printf.sprintf "a4g_param_value_%d_%s" index
                    binding.declared_name;
                param_cont = Printf.sprintf "a4g_param_decode_k_%d" index;
                param_op = op;
                param_span = binding.span;
              }
              :: reversed)
              rest)
  in
  loop 0 [] validator.parameters

(* Builder spans are backend locs; convert a source span once per use. *)
let builder_span_of (span : Syntax.span) : Builder.span =
  {
    Cabol_backend.Diagnostic.filename = span.start.Syntax.filename;
    line_start = span.start.line;
    line_end = span.stop.line;
    col_start = span.start.column;
    col_end = span.stop.column;
  }

(* Wrap the fragment term with the parameters' decode lets, outermost-first
   in declaration order. With no parameters this is the identity, so a
   parameter-free validator compiles byte-identically. *)
let wrap_parameter_decodes decodes inner =
  List.fold_right
    (fun (d : parameter_decode) body ->
      let sp = builder_span_of d.param_span in
      Builder.letcont sp d.param_cont [ d.param_decoded ] body
        (Builder.prim sp d.param_op [ Builder.var sp d.param_binder ] d.param_cont))
    decodes inner

let lower_validator operands (contract : Core.contract) (validator : Core.validator) =
  if validator.context = None then
    error_at validator.span malformed_core
      "Basic_context_residual requires a CONTEXT validator"
  else if validator.purpose <> Some Core.Spending then
    error_at validator.span malformed_core
      "Basic_context_residual currently supports SPENDING CONTEXT validators"
  else
    let* nest =
      parse_nest
        ~allow_direct_datum:(validator.parameters <> [])
        contract validator.body
    in
    let purpose = guard_purpose validator.purpose in
    let* scope =
      fragment_result validator.span
        (Fragment.make_scope
           (Printf.sprintf "adabasic-context-%s"
              (String.lowercase_ascii validator.name)))
    in
    (* R4-P1 lane A (ABA-35, citing SUB-PARAM-1): the declared parameters
       are the program's LEADING CPS binders (their binder name is the
       declared name — compile_contract builds `params @ [ctx]`), and the
       APPLIED value is the sidecar's raw Plutus Data constant. The leg
       builders consume DECODED values (the same contract a datum-field
       binder has), so each parameter gets one decode binding —
       unBData/unIData per the declared type, fail-closed — whose CPS name
       the legs resolve; compile_contract wraps the fragment term with the
       decode lets and stamps them into the source map at the PARAMETER
       line's span. The checked bindings are identity-compared
       (same_binding), so only this validator's own parameter spellings
       resolve. *)
    let* parameter_decodes = parameter_decode_plan validator in
    let parameter_binders =
      List.map
        (fun (d : parameter_decode) ->
          (d.param_binding, d.param_decoded))
        parameter_decodes
    in
    let record, lower_body =
      match nest with
      | Matched_redeemer
          { record; match_path; arms; default_body } ->
          ( record,
            fun datum_binders ->
              lower_match operands ~scope ~purpose
                ~datum_binders:(parameter_binders @ datum_binders)
                ~match_path ~arms ~default_body )
      | Direct_datum { record; body } ->
          ( record,
            fun datum_binders ->
              match List.rev body with
              | { Core.node = Core.Accept; span = accept_span; _ } :: reversed ->
                  let* success =
                    fragment_result accept_span
                      (Fragment.unit_success ~scope
                         ~site:(fragment_site "datum-accept" accept_span))
                  in
                  lower_requires operands scope
                    (parameter_binders @ datum_binders) ~leg_prefix:"datum"
                    success (List.rev reversed)
              | _ ->
                  error_at validator.span malformed_core
                    "direct datum body must end with ACCEPT" )
    in
    (* [nest_datum_fields] already wraps the legs in the single shared
       Spending datum decode and envelope check, so no second guard walk is
       needed here. *)
    let* fragment = nest_datum_fields ~scope record lower_body in
    Ok (fragment, parameter_decodes)

let backend_input ~filename ~source ~(parameterized : bool) program locs =
  { Input.program;
    source_files = [ { path = filename; content = Some source } ];
    field_strategy = Input.No_fields; language_id = "adabasic";
    language_version = "context-narrowing";
    (* R4-P1 lane A (ABA-35): a parameterized program's first entry binder
       is a script parameter, not the context, so [purpose] stays [None] —
       the same convention the pre-existing parameterized routes record in
       Adabasic_canonical_cli.compile_parameterized_fragment. The Spending
       guard is carried by the fragment itself (guard_spending_datum_constr
       walks the V3 spending ScriptInfo shape against the NAMED [ctx]
       variable), so the gate is not lost; it is positional only in
       [Backend_input.purpose] consumers, of which compile_from_cps has
       none. *)
    purpose =
      (if parameterized then None else Some Cabol_kernel.Script_context.Spending);
    source_map_locs = Some locs }

(* R4-P1 lane A (ABA-35, citing SUB-PARAM-1): the deployment sidecar's bound
   parameters ride Backend_config.script_params into Compile.compile_from_cps.
   All-valued → the backend substitutes the LEADING binders pre-optimize and
   emits the APPLIED instance (hash-after-apply); any unvalued entry keeps
   the curried audit form with the backend's BE-PARAM-AUDIT warning. An
   empty list compiles byte-identically to the pre-lane route. *)
let backend_config ~(script_params : Config.script_param list) () =
  let config = Config.default () in
  { config with
    language_id = "adabasic"; language_version = "context-narrowing";
    compiler_version = "adabasic-context-narrowing";
    deterministic_seed = "adabasic-context-narrowing";
    emit_source_map = true; residual_mode = Some Artifacts.Residual;
    script_params }

(* Spending boundary: a SPENDING validator checks the spent output
   reference explicitly (Basic_spent_ref); the context binder is [ctx]. *)
let spent_ref_guard (validator : Core.validator) body =
  if validator.purpose = Some Core.Spending then
    Basic_spent_ref.guard ~context_var:"ctx" body
  else body

let compile_contract ?requested_optimization ~output_file ~filename ~source
    ~(script_params : Config.script_param list) (contract : Core.contract) =
  match contract.validators with
  | [ validator ] when Option.is_some validator.context ->
      let parameters = validator.parameters in
      (* The declared names ARE the leading CPS binder names (binder-order
         law): the sidecar's entry names, the PARAMETER section names, and
         the CPS binders are one and the same, in declaration order; `ctx`
         remains the final entry binder. *)
      let parameter_names =
        List.map (fun (binding : Core.binding) -> binding.declared_name)
          parameters
      in
      let operands = ref [] in
      let* fragment, parameter_decodes =
        lower_validator operands contract validator
      in
      let program =
        Builder.program ~name:(contract.name ^ "-context")
          ~params:(parameter_names @ [ "ctx" ])
          ~body:
            (wrap_parameter_decodes parameter_decodes
               (spent_ref_guard validator (Fragment.term fragment)))
          ()
      in
      let* explicit =
        fragment_result validator.span
          (Fragment.to_source_map_locs ~output_file fragment)
      in
      let explicit =
        if parameter_decodes = [] then explicit
        else
          { explicit with Input.loc_map =
              List.map
                (fun (binding : Core.binding) ->
                  (binding.declared_name, Runtime.backend_loc binding.span))
                parameters
              @ List.map
                  (fun (d : parameter_decode) ->
                    (d.param_decoded, Runtime.backend_loc d.param_span))
                  parameter_decodes
              @ explicit.loc_map }
      in
      let program, locs =
        Runtime.Cps_spans.attach_program
          ~program_loc:(Runtime.Cps_spans.loc_of_span validator.span)
          ~operands:!operands ~explicit ~filename ~source program
      in
      let outcome =
        Compile.compile_from_cps ?requested_optimization (backend_config ~script_params ())
          (backend_input ~filename ~source
             ~parameterized:(parameters <> []) program locs)
      in
      (match outcome.artifacts with
       | Some _ -> Ok outcome
       | None ->
           let detail =
             String.concat "\n"
               (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
           in
           error_at validator.span backend_failure
             (if detail = "" then "CONTEXT backend produced no artifact"
              else "CONTEXT backend produced no artifact: " ^ detail))
  | _ ->
      error_at contract.span malformed_core
        "CONTEXT compile expects exactly one CONTEXT validator"

let compile_source_for_output_with ?requested_optimization ?(script_params : Config.script_param list = [])
    ~output_file ~filename ~source contract =
  try
    compile_contract ?requested_optimization ~output_file ~filename ~source ~script_params contract
  with
  | exn ->
      error_at
        { Syntax.start = { filename; line = 1; column = 0 };
          stop = { filename; line = 1; column = 0 } }
        backend_failure
        (Printf.sprintf "CONTEXT backend exception: %s" (Printexc.to_string exn))

let compile_source_for_output ?script_params ~output_file ~filename ~source __p1 =
  compile_source_for_output_with ?script_params ~output_file ~filename ~source __p1

let compile_source_with ?requested_optimization ?(script_params : Config.script_param list = []) ~filename
    ~source contract =
  compile_source_for_output_with ?requested_optimization ?script_params:(Some script_params)
    ~output_file:(filename ^ ".uplc") ~filename ~source contract
let compile_source ?script_params ~filename ~source __p1 =
  compile_source_with ?script_params ~filename ~source __p1

