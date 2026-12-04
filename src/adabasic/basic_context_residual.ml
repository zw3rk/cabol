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

let ledger_projected (check_policy : Cabol_common.Check_policy.t) =
  not (Cabol_common.Check_policy.class_on check_policy
         Cabol_common.Check_policy.Ledger_context)

let ledger_checks_of (check_policy : Cabol_common.Check_policy.t) :
    Fragment.ledger_checks =
  if ledger_projected check_policy then `Purpose_tag_only else `All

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
          (* LD-A2 (lane 89): the datum reference carries the position. *)
          error_at ref.span malformed_core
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
          (* LD-A2 (lane 89): the datum reference carries the position. *)
          error_at ref.span malformed_core
            (Printf.sprintf "unknown datum record %S" ref.name)
      | Some record -> Ok (Direct_datum { record; body = inner }))
  | _ ->
      (* LD-A2 (lane 89): the shape refusal lands on the first body
         statement — never 1:1. *)
      let span =
        match body with
        | statement :: _ -> statement.Core.span
        | [] -> contract.span
      in
      error_at span malformed_core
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

let lower_require operands scope binders ~leg_prefix ?(d2_checks = false) span
    success (expression : Core.expr) =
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
                (Enrolled.signer_present_bound_d2 ~bounds:Enrolled.bounds
                   ~overflow_site:
                     (fragment_site (leg_prefix ^ "-signer-overflow") span)
                   ~overflow_reject:
                     "AdaBasic CONTEXT signatory list exceeds approved MAX 8"
                   ~scope ~context_var:"ctx" ~pkh_var:(use "signer" pkh_var signer)
                   ~site:(fragment_site (leg_prefix ^ "-signer") span)
                   ~reject:"AdaBasic CONTEXT signer REQUIRE failed" ~d2_checks
                   ~success)))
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
                (Fragment.validity_starts_at_or_after_bound_d2 ~scope
                   ~context_var:"ctx" ~deadline_var:(use "deadline" deadline_var deadline)
                   ~site:(fragment_site (leg_prefix ^ "-validity") span)
                   ~reject:"AdaBasic CONTEXT validity REQUIRE failed" ~d2_checks
                   ~success)))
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
                (Fragment.validity_starts_after_bound_d2 ~scope ~context_var:"ctx"
                   ~deadline_var:(use "deadline" deadline_var deadline)
                   ~site:(fragment_site (leg_prefix ^ "-validity-after") span)
                   ~reject:"AdaBasic CONTEXT strict validity REQUIRE failed"
                   ~d2_checks ~success)))
  | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
      match name_binding beneficiary, name_binding minimum with
      | Some beneficiary_binding, Some minimum_binding -> (
          match
            resolve_var binders beneficiary_binding,
            resolve_var binders minimum_binding
          with
          | Some beneficiary_var, Some minimum_var ->
              fragment_result span
                (Enrolled.bounded_value_paid_to_at_least_bound_d2 ~bounds:Enrolled.bounds ~scope
                   ~context_var:"ctx" ~d2_checks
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
      | _ -> (
          (* Flat-legs forward twin (FAM-2): a constant PaymentKeyHash key
             and integer-literal minimum lower to the constant-credential
             fragment. Check refuses negative and out-of-range literal
             minimums first (R3-N3), so only representable minimums arrive;
             the credential length is likewise check-pinned. *)
          match
            Basic_core_residual.keyhash_literal beneficiary,
            Basic_core_residual.paid_minimum minimum
          with
          | Some credential, Some need
            when Bytes.length credential = 28 ->
              fragment_result span
                (Enrolled.bounded_value_paid_to_at_least_d2
                   ~bounds:Enrolled.bounds ~scope ~context_var:"ctx" ~d2_checks
                   ~beneficiary_credential:credential ~minimum:need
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
                "VALUE_PAID_TO_AT_LEAST must name visible beneficiary and minimum bindings"))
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
                   ~reject:"AdaBasic CONTEXT hashlock REQUIRE failed"
                   ?fail_term:None ~success)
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
let lower_requires operands scope binders ~leg_prefix ?(d2_checks = false)
    success statements =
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
        lower_require operands scope binders ~leg_prefix:prefix ~d2_checks
          expr.Core.span inner expr
    | offender :: _ ->
        (* LD-A2 (lane 89): the offending statement carries the position. *)
        error_at offender.Core.span malformed_core
          "CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT"
  in
  walk [] statements

(* One decoded context per path (fc01/fc05/fc06; gift keeps the legacy
   walks): the legs below read the signer, validity and paid goals from an
   already decoded context instead of walking ScriptContext/TxInfo per
   read. The hashlock leg never decoded context (sha2 over bound values)
   and is shared unchanged. Reject strings, site names and operand roles
   match [lower_require] exactly; only the repeated decodes are gone. *)
let leg_context_info (expression : Core.expr) : (string * bool) option =
  match expression.Core.node with
  | Core.Transaction_signed_by _ ->
      Some ("AdaBasic CONTEXT signer REQUIRE failed", true)
  | Core.Transaction_validity_starts_at_or_after _ ->
      Some ("AdaBasic CONTEXT validity REQUIRE failed", true)
  | Core.Transaction_validity_starts_after _ ->
      Some ("AdaBasic CONTEXT strict validity REQUIRE failed", true)
  | Core.Value_paid_to_at_least _ ->
      Some ("AdaBasic CONTEXT paid REQUIRE failed", true)
  | Core.Sha2_256_equals _ ->
      Some ("AdaBasic CONTEXT hashlock REQUIRE failed", false)
  | _ -> None

(* A standalone hashlock composes only outside owned fragments (its builder
   takes an ownerless continuation), so sharing legs across a decoded
   context would run every context leg before every hashlock. The baseline
   runs legs in written order, hence an arm whose hashlock precedes a
   context-reading leg (FC06 Claim: hashlock, then signer) must stay on the
   legacy lowering, where each leg keeps its own walk and source order.
   Trailing hashlocks keep the shared legs: the partition below already
   emits them last, matching source order. *)
let hashlock_before_context_leg (statements : Core.statement list) : bool =
  let rec aux seen_hashlock = function
    | [] -> false
    | { Core.node = Core.Require expression; _ } :: rest -> (
        match leg_context_info expression with
        | Some (_, true) -> seen_hashlock || aux false rest
        | Some (_, false) -> aux true rest
        | None -> aux seen_hashlock rest)
    | _ :: _ -> false
  in
  aux false statements

(* Resolve one leg eagerly (name resolution errors keep their located
   Syntax diagnostics and evaluation order), returning the Fragment build
   parameterized by the decoded context and the inner success fragment.
   Operand uses are recorded now, in the same deepest-first order as
   [lower_require], so the operand inventory is unchanged. *)
let lower_require_step operands scope binders ~leg_prefix ?(d2_checks = false)
    span (expression : Core.expr) =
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
              let pkh_use = use "signer" pkh_var signer in
              Ok (fun context success ->
                Enrolled.signer_present_bound_in_context_d2
                  ~bounds:Enrolled.bounds ~context ~pkh_var:pkh_use ~d2_checks
                  ~overflow_site:
                    (fragment_site (leg_prefix ^ "-signer-overflow") span)
                  ~overflow_reject:
                    "AdaBasic CONTEXT signatory list exceeds approved MAX 8"
                  ~site:(fragment_site (leg_prefix ^ "-signer") span)
                  ~reject:"AdaBasic CONTEXT signer REQUIRE failed" ~success ())))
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
              let deadline_use = use "deadline" deadline_var deadline in
              Ok (fun context success ->
                Fragment.validity_starts_at_or_after_bound_in_context_d2
                  ~context ~deadline_var:deadline_use
                  ~site:(fragment_site (leg_prefix ^ "-validity") span)
                  ~reject:"AdaBasic CONTEXT validity REQUIRE failed"
                  ~d2_checks ~success)))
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
              let deadline_use = use "deadline" deadline_var deadline in
              Ok (fun context success ->
                Fragment.validity_starts_after_bound_in_context_d2 ~context
                  ~deadline_var:deadline_use
                  ~site:(fragment_site (leg_prefix ^ "-validity-after") span)
                  ~reject:"AdaBasic CONTEXT strict validity REQUIRE failed"
                  ~d2_checks ~success)))
  | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
      match name_binding beneficiary, name_binding minimum with
      | Some beneficiary_binding, Some minimum_binding -> (
          match
            resolve_var binders beneficiary_binding,
            resolve_var binders minimum_binding
          with
          | Some beneficiary_var, Some minimum_var ->
              let beneficiary_use =
                use "beneficiary" beneficiary_var beneficiary
              in
              let minimum_use = use "minimum" minimum_var minimum in
              Ok (fun context success ->
                Enrolled.bounded_value_paid_to_at_least_bound_in_context_d2
                  ~bounds:Enrolled.bounds ~context
                  ~beneficiary_var:beneficiary_use ~minimum_var:minimum_use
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
                  ~overflow_reject:"AdaBasic CONTEXT output overflow"
                  ~d2_checks ~success)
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
              let preimage_use = use "preimage" preimage_var preimage in
              let digest_use = use "digest" digest_var digest in
              Ok (fun _context success ->
                Fragment.sha2_256_bound_equals ~scope ~context_var:"ctx"
                  ~preimage_var:preimage_use ~digest_var:digest_use
                  ~site:(fragment_site (leg_prefix ^ "-hashlock") span)
                  ~reject:"AdaBasic CONTEXT hashlock REQUIRE failed"
                  ?fail_term:None ~success)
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

(* Nest the legs parameterized by the decoded context. Resolution runs in
   the same order as [lower_requires] (deepest leg first), so Syntax
   diagnostics keep their precedence. Context-reading legs wrap the
   standalone hashlock leg: a standalone builder only consumes ownerless
   fragments, while an in-context builder consumes owned or ownerless ones.
   Callers must therefore keep arms whose hashlock precedes a context leg
   (see [hashlock_before_context_leg]) on the legacy lowering; only arms
   whose hashlocks trail every context leg reach this composition, where
   the partition preserves written order. Relative order within each class
   is source order. *)
let lower_requires_in_context operands scope binders ~leg_prefix
    ?(d2_checks = false) success
    statements =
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
    | [] -> Ok []
    | { Core.node = Core.Require expr; _ } :: rest ->
        let role = role expr in
        let previous = List.length (List.filter (( = ) role) seen) in
        let prefix = if previous = 0 then leg_prefix
          else Printf.sprintf "%s-repeat-%s-%d" leg_prefix role previous in
        let* tail = walk (role :: seen) rest in
        let* here =
          lower_require_step operands scope binders ~leg_prefix:prefix ~d2_checks
            expr.Core.span expr
        in
        (* Only the hashlock leg builds standalone; every other leg reads
           the decoded context. *)
        let owned =
          match expr.Core.node with
          | Core.Sha2_256_equals _ -> false
          | _ -> true
        in
        Ok ((owned, here) :: tail)
    | offender :: _ ->
        (* LD-A2 (lane 89): the offending statement carries the position. *)
        error_at offender.Core.span malformed_core
          "CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT"
  in
  let* steps = walk [] statements in
  let owned, standalone = List.partition (fun (owned, _) -> owned) steps in
  Ok (fun context ->
    let rec apply inner = function
      | [] -> Ok inner
      | (_, step) :: rest ->
          let* rest_fragment = apply inner rest in
          step context rest_fragment
    in
    let* standalone_fragment = apply success standalone in
    apply standalone_fragment owned)

(* The shared context decode runs before the legs, ahead of no check the
   baseline ran first: the first written leg must already read context, so
   the shared decode performs exactly the decode the baseline's first leg
   performed, failing with that leg's reject. A hashlock-first (or unknown)
   body keeps the legacy walks, as does any body whose hashlock precedes a
   context leg (the shared composition would run that leg first). Returns
   that first leg's reject. *)
let direct_context_plan (statements : Core.statement list) : string option =
  if hashlock_before_context_leg statements then None
  else
  match statements with
  | { Core.node = Core.Require first; _ } :: rest -> (
      match leg_context_info first with
      | Some (reject, true) ->
          let rec known = function
            | [] -> true
            | { Core.node = Core.Require expression; _ } :: tail ->
                Option.is_some (leg_context_info expression) && known tail
            | _ :: _ -> false
          in
          if known rest then Some reject else None
      | _ -> None)
  | _ -> None

let lower_arm operands ~scope ?(d2_checks = false) ~datum_binders
    (arm : Core.match_arm) =
  let* prefix = arm_prefix arm.body arm.span in
  let leg_prefix = arm.constr.constr_name in
  let* success =
    fragment_result arm.span
      (Fragment.unit_success ~scope
         ~site:(fragment_site (leg_prefix ^ "-accept") arm.span))
  in
  let finish binders =
    lower_requires operands scope binders ~leg_prefix ~d2_checks success
      prefix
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
               kind = Core.Parameter; span = field.span; origin = Core.Origin_dynamic },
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
                   ~d2_checks
                   ~body:(fun _ -> Ok inner)))
    in
    bind_fields datum_binders ordered

(* Resolve one MATCH arm eagerly and return the Fragment build parameterized
   by the decoded context. Redeemer field binders are deterministic in
   scope/site/index, so the legs resolve before the context exists; the
   field projections wrap the legs outermost-first in declaration order, as
   [lower_arm] does. The dispatch establishing tag and exact arity dominates
   these projections, so projecting from the shared redeemer changes cost,
   not checks. *)
let lower_arm_in_context operands ~scope ?(d2_checks = false) ~datum_binders
    (arm : Core.match_arm) =
  let* prefix = arm_prefix arm.body arm.span in
  if hashlock_before_context_leg prefix then
    (* The written order (hashlock before a context leg) cannot nest a
       standalone check outside an owned one, so this arm keeps the legacy
       per-leg walks and source order. The ownerless arm stays a valid
       branch of the shared dispatch; datum projections stay shared. *)
    let* legacy =
      lower_arm operands ~scope ~d2_checks ~datum_binders arm
    in
    Ok (fun _context -> Ok legacy)
  else
  let leg_prefix = arm.constr.constr_name in
  let* success =
    fragment_result arm.span
      (Fragment.unit_success ~scope
         ~site:(fragment_site (leg_prefix ^ "-accept") arm.span))
  in
  let ordered : (Core.binding * int) list =
    match arm.binds with
    | None ->
        List.mapi
          (fun index (field : Core.constr_field) ->
            ({ Core.declared_name = field.field_name; typ = field.typ;
               kind = Core.Parameter; span = field.span; origin = Core.Origin_dynamic },
             index))
          arm.constr.fields
    | Some binds -> binds
  in
  if ordered = [] then
    lower_requires_in_context operands scope datum_binders ~leg_prefix
      ~d2_checks success prefix
  else
    let site_name =
      match arm.binds with
      | None -> fun _index -> "redeemer-field"
      | Some _ -> fun index -> Printf.sprintf "%s-field-%d" leg_prefix index
    in
    let rec collect binders specs = function
      | [] -> Ok (binders, List.rev specs)
      | ((binding : Core.binding), index) :: rest -> (
          match datum_element binding.typ with
          | Error `Unsupported ->
              error_at binding.span malformed_core
                "unsupported redeemer CONSTR field type for residual binding"
          | Ok element ->
              let site = fragment_site (site_name index) binding.span in
              let binder = Fragment.redeemer_field_binder ~scope ~site ~index in
              collect ((binding, binder) :: binders)
                ((index, element, site) :: specs) rest)
    in
    let* all_binders, field_specs = collect datum_binders [] ordered in
    let* legs =
      lower_requires_in_context operands scope all_binders ~leg_prefix
        ~d2_checks success prefix
    in
    Ok (fun context ->
      let* legs_fragment = legs context in
      let rec wrap inner = function
        | [] -> Ok inner
        | (index, element, site) :: rest ->
            let* rest_fragment = wrap inner rest in
            Fragment.with_redeemer_field_in_context ~context ~index ~element
              ~site ~reject:"AdaBasic CONTEXT redeemer field unreadable"
              ~d2_checks ~body:(fun _ -> Ok rest_fragment)
      in
      wrap legs_fragment field_specs)

let tag_int tag =
  if Z.sign tag < 0 || not (Z.fits_int tag) then None else Some (Z.to_int tag)

let[@warning "-16"] lower_match operands ~scope ~purpose ?(d2_checks = false)
    ~datum_binders
    ~(match_path : Core.expr)
    ~(arms : Core.match_arm list) ~(default_body : Core.statement list) =
  let* branches =
    List.fold_left
      (fun acc (arm : Core.match_arm) ->
        let* reversed = acc in
        let* branch_fragment =
          lower_arm operands ~scope ~d2_checks ~datum_binders arm
        in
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
    (Fragment.dispatch_redeemer_constr_d2 ~purpose ~scope ~context_var:"ctx" ~d2_checks
       ~projection_site:(fragment_site "redeemer-project" match_path.span)
       ~branches:(List.rev branches)
       ~dispatch_site:(fragment_site "redeemer-dispatch" match_path.span)
       ~reject:reject_message)

let match_reject_message (default_body : Core.statement list) =
  match default_body with
  | [ { Core.node = Core.Reject message; _ } ] -> message
  | _ -> "AdaBasic CONTEXT unknown or malformed redeemer action"

(* Resolve a redeemer MATCH eagerly and return the dispatch parameterized by
   the decoded context. Branch tags, arity checks and the WHEN OTHER
   validation match [lower_match]; the dispatch projects the constructor
   from the shared redeemer instead of decoding ScriptContext again. *)
let[@warning "-16"] lower_match_in_context operands ~scope
    ?(d2_checks = false) ~datum_binders
    ~(match_path : Core.expr) ~(arms : Core.match_arm list)
    ~(default_body : Core.statement list) =
  let* branch_closures =
    List.fold_left
      (fun acc (arm : Core.match_arm) ->
        let* reversed = acc in
        let* branch_closure =
          lower_arm_in_context operands ~scope ~d2_checks ~datum_binders arm
        in
        match tag_int arm.constr.tag with
        | None ->
            error_at arm.constr.span malformed_core
              "CONSTR tag must be a bounded non-negative integer"
        | Some constr_tag ->
            Ok
              (( constr_tag,
                 List.length arm.constr.fields,
                 fragment_site arm.constr.constr_name arm.span,
                 branch_closure )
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
  let reject_message = match_reject_message default_body in
  Ok (fun context ->
    let* branches =
      List.fold_left
        (fun acc (constr_tag, constr_arity, constr_site, closure) ->
          let* reversed = acc in
          let* constr_branch = closure context in
          Ok
            ({ Fragment.constr_tag; constr_arity; constr_site; constr_branch }
            :: reversed))
        (Ok []) (List.rev branch_closures)
    in
    Fragment.dispatch_redeemer_constr_in_context_d2 ~context
      ~branches:(List.rev branches)
      ~dispatch_site:(fragment_site "redeemer-dispatch" match_path.span)
      ~reject:reject_message ~d2_checks)

(* The datum walk runs once for every declared field: the shared Spending
   envelope (constructor tag and arity) is decoded and checked a single time
   by [with_spending_datum_checked], and each field is projected from the
   shared decoded pair with tails and element unwrap only. The per-field
   projections nest outermost-first in declaration order, so the observable
   failure order matches the old per-field walks. *)
let nest_datum_fields ~scope ?(d2_checks = false)
    (record : Core.record_declaration) body =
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
                kind = Core.Parameter; span = field.span; origin = Core.Origin_dynamic }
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
        Fragment.with_datum_field_in_decoded_d2 ~datum ~index ~element ~site
          ~reject:(field_reject field) ~d2_checks
          ~body:(fun _ -> Ok rest_frag)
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
        (Fragment.guard_spending_datum_constr_d2 ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:constr_site ~d2_checks
           ~reject:constr_reject ~success:inner)
  | _ :: _ ->
      fragment_result record.span
        (Fragment.with_spending_datum_checked_d2 ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:constr_site ~d2_checks
           ~reject:constr_reject
           ~body:(fun datum -> bind_fields datum inner specs))

(* One envelope and one context decode per path: the checked Spending datum
   envelope (purpose gate, Maybe Just/Nothing, tag, exact arity — the same
   [with_spending_datum_checked] the legacy walk uses, at the same envelope
   site) runs once, then every declared datum field projects in declaration
   order (including fields the selected arm never reads, as the baseline
   unwraps them), then ScriptContext/TxInfo decode once, then [build]'s
   dispatch and legs read the decoded context. Emitted order stays purpose
   gate -> envelope -> datum field unwraps -> context decode ->
   dispatch/legs, exactly the baseline order: a wrong-kind datum field
   faults before any TxInfo tag/arity check runs. [context_reject] is the
   reject the baseline's first context decode used on that path (the WHEN
   OTHER message for a MATCH, the first leg's reject for a direct body).
   The context decode returns an ownerless fragment, so the envelope-owned
   projections may wrap it; the legs keep their context-owned dispatch. *)
let nest_datum_fields_in_context ~scope ?(d2_checks = false)
    (record : Core.record_declaration)
    ~envelope_site ~envelope_reject ~decoder_use_site ~stable_projection_site
    ~context_reject ~(ledger_checks : Fragment.ledger_checks) build =
  (* Lane 96 r4 (ruling 18 opt-out): with [`Purpose_tag_only] the shared
     context decode projects raw (the datum envelope checks stay — the
     datum is user data); the legs and their rejects are unchanged. *)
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
                kind = Core.Parameter; span = field.span; origin = Core.Origin_dynamic }
            in
            collect (index + 1) ((binding, binder) :: binders)
              ((field, index, element, site) :: specs) rest)
  in
  let rec bind_fields datum inner = function
    | [] -> Ok inner
    | (field, index, element, site) :: rest ->
        let* rest_fragment = bind_fields datum inner rest in
        Fragment.with_datum_field_in_decoded_d2 ~datum ~index ~element ~site
          ~reject:(field_reject field) ~d2_checks
          ~body:(fun _ -> Ok rest_fragment)
  in
  let* specs, binders = collect 0 [] [] record.fields in
  let* legs_of_context = build binders in
  let arity = List.length record.fields in
  match specs with
  | [] ->
      (* No projected field: the legacy envelope-only guard stays, and the
         context decode runs once inside it for the legs. *)
      fragment_result record.span
        (let* decoded =
           (match ledger_checks with
            | `All ->
                Fragment.with_decoded_context_d2 ~purpose:Fragment.Guard_spending
                  ~scope ~context_var:"ctx" ~decoder_use_site
                  ~stable_projection_site ~reject:context_reject ~d2_checks
                  ~body:(fun context -> legs_of_context context)
            | `Purpose_tag_only ->
                Fragment.with_projected_context
                  ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
                  ~decoder_use_site ~stable_projection_site
                  ~reject:context_reject
                  ~body:(fun context -> legs_of_context context))
         in
         Fragment.guard_spending_datum_constr_d2 ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:envelope_site ~d2_checks
           ~reject:envelope_reject ~success:decoded)
  | _ :: _ ->
      (* Baseline order: the datum field projections wrap the context
         decode, so every unwrap runs before any ScriptContext/TxInfo
         check. The decode returns an ownerless fragment, which the
         envelope-owned projections accept as their continuation. *)
      fragment_result record.span
        (Fragment.with_spending_datum_checked_d2 ~scope ~context_var:"ctx"
           ~constr_tag:0 ~constr_arity:arity ~site:envelope_site ~d2_checks
           ~reject:envelope_reject
           ~body:(fun envelope ->
             let* decoded =
               (match ledger_checks with
                | `All ->
                    Fragment.with_decoded_context_d2
                      ~purpose:Fragment.Guard_spending ~scope
                      ~context_var:"ctx" ~decoder_use_site
                      ~stable_projection_site ~reject:context_reject
                      ~d2_checks
                      ~body:(fun context -> legs_of_context context)
                | `Purpose_tag_only ->
                    Fragment.with_projected_context
                      ~purpose:Fragment.Guard_spending ~scope
                      ~context_var:"ctx" ~decoder_use_site
                      ~stable_projection_site ~reject:context_reject
                      ~body:(fun context -> legs_of_context context))
             in
             bind_fields envelope decoded specs))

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

(* Flat paid REQUIRE legs (decision l96-r2 (1)): a SPENDING CONTEXT
   validator whose body is exactly paid REQUIRE legs and a terminal
   ACCEPT — no WITH nest, no MATCH dispatch — lowers leg-by-leg through
   [lower_requires] with no datum binders. Constant keys and minimums
   lower through the constant-literal paid arm above. Anything else
   (signer/validity/hashlock legs, non-REQUIRE statements, a missing
   ACCEPT) is not flat and keeps the nest refusal below, preserving the
   round-2 F1 additive-only pins on flat signer bodies. *)
let flat_leg_supported (expression : Core.expr) =
  match expression.Core.node with
  | Core.Value_paid_to_at_least _ -> true
  | _ -> false

let flat_legs_body (body : Core.statement list) =
  match List.rev body with
  | { Core.node = Core.Accept; span = accept_span; _ } :: reversed -> (
      let legs = List.rev reversed in
      if
        legs <> []
        && List.for_all
             (function
               | { Core.node = Core.Require expression; _ } ->
                   flat_leg_supported expression
               | _ -> false)
             legs
      then Some (legs, accept_span)
      else None)
  | _ -> None

(* Flat paid legs over a projected context (lane 96 r4, ruling 18
   opt-out): the constant-credential paid fold reads the raw projected
   outputs; the purpose gate discharges tag-only at [term]. Reject
   strings, site names and nesting order match [lower_requires]
   exactly; only the repeated envelope decodes are gone. *)
(* Lane 99 r12 (review r11 N4): the projected flat paid arm carries the
   decided kind checks like the decoded arm: with ledger-context off the
   outputs kind probe still names a non-list outputs at -O0/-O1/-O2. *)
let lower_flat_requires_in_context _operands _scope ~leg_prefix
    ?(d2_checks = false) success statements =
  let role (expression : Core.expr) =
    match expression.node with
    | Core.Value_paid_to_at_least _ -> "paid"
    | _ -> "unsupported"
  in
  let rec walk seen = function
    | [] -> Ok []
    | { Core.node = Core.Require expr; _ } :: rest -> (
        let role = role expr in
        let previous = List.length (List.filter (( = ) role) seen) in
        let prefix =
          if previous = 0 then leg_prefix
          else Printf.sprintf "%s-repeat-%s-%d" leg_prefix role previous
        in
        let* tail = walk (role :: seen) rest in
        match expr.Core.node with
        | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
            match
              Basic_core_residual.keyhash_literal beneficiary,
              Basic_core_residual.paid_minimum minimum
            with
            | Some credential, Some need
              when Bytes.length credential = 28 ->
                Ok
                  ((fun context inner ->
                     Enrolled.bounded_value_paid_to_at_least_in_context_d2
                       ~bounds:Enrolled.bounds ~context
                       ~beneficiary_credential:credential ~minimum:need
                       ~d2_checks
                       ~loop_site:
                         (fragment_site (prefix ^ "-paid-loop") expr.Core.span)
                       ~projection_site:
                         (fragment_site (prefix ^ "-paid-project")
                            expr.Core.span)
                       ~filter_site:
                         (fragment_site (prefix ^ "-paid-filter")
                            expr.Core.span)
                       ~sum_site:
                         (fragment_site (prefix ^ "-paid-sum") expr.Core.span)
                       ~threshold_site:
                         (fragment_site (prefix ^ "-paid-threshold")
                            expr.Core.span)
                       ~overflow_site:
                         (fragment_site (prefix ^ "-paid-overflow")
                            expr.Core.span)
                       ~reject:"AdaBasic CONTEXT paid REQUIRE failed"
                       ~overflow_reject:"AdaBasic CONTEXT output overflow"
                       ~success:inner)
                   :: tail)
            | _ ->
                error_at expr.Core.span malformed_core
                  "VALUE_PAID_TO_AT_LEAST must name visible beneficiary and \
                   minimum bindings")
        (* Lane 98 (Fable r3 N7): dead arm removed. [flat_legs_body]
           admits only VALUE_PAID_TO_AT_LEAST legs, so a non-paid leg can
           never reach this match; the old text naming signer, validity
           and hashlock legs described shapes this walker never sees. A
           non-paid leg here is an internal invariant violation, failed
           closed. *)
        | _ ->
            invalid_arg
              "A4G-E-NONPAID-FLAT-LEG: flat_legs_body admits paid legs only")
    | offender :: _ ->
        (* LD-A2 (lane 89): the offending statement carries the position. *)
        error_at offender.Core.span malformed_core
          "CONTEXT arm bodies must contain only REQUIRE legs before ACCEPT"
  in
  let* steps = walk [] statements in
  Ok (fun context ->
    let rec apply inner = function
      | [] -> Ok inner
      | step :: rest ->
          let* rest_fragment = apply inner rest in
          step context rest_fragment
    in
    apply success steps)

let lower_flat_validator ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(d2_checks = false) operands (_contract : Core.contract)
    (validator : Core.validator) legs accept_span =
  let* scope =
    fragment_result validator.span
      (Fragment.make_scope
         (Printf.sprintf "adabasic-context-%s"
            (String.lowercase_ascii validator.name)))
  in
  let* success =
    fragment_result accept_span
      (Fragment.unit_success ~scope
         ~site:(fragment_site "flat-accept" accept_span))
  in
  if ledger_projected check_policy then
    let* steps =
      lower_flat_requires_in_context operands scope ~leg_prefix:"flat"
        ~d2_checks success legs
    in
    let* fragment =
      fragment_result validator.span
        (Fragment.with_projected_context
           ~purpose:(guard_purpose validator.purpose) ~scope
           ~context_var:"ctx"
           ~decoder_use_site:(fragment_site "flat-project" validator.span)
           ~stable_projection_site:None
           ~reject:"AdaBasic CONTEXT purpose mismatch" ~body:steps)
    in
    Ok (fragment, [], true)
  else
    (* Lane 96 r4 item 2: the spent-reference intent is recorded around
       the legs and discharged FUSED into the purpose gate walk (the
       gate proves ScriptInfo tag and arity first, then proves the head
       reference well-formed in the same walk): malformed envelopes
       reach the gate's named checks first (restoring named rejects on
       ctx:arity2 and si:kind_int, where the outer guard faulted), and
       the duplicate ScriptContext/ScriptInfo decode is gone. *)
    let* inner =
      lower_requires operands scope [] ~leg_prefix:"flat" ~d2_checks success
        legs
    in
    let* spent =
      fragment_result validator.span
        (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
           ~site:(fragment_site "spent-ref" validator.span)
           ~reject:Basic_spent_ref.reject_message ~success:inner)
    in
    let* fragment =
      fragment_result validator.span
        (Fragment.declare_purpose ~purpose:(guard_purpose validator.purpose)
           ~scope ~context_var:"ctx"
           ~site:(fragment_site "purpose" validator.span)
           ~reject:"AdaBasic CONTEXT purpose mismatch" ~success:spent)
    in
    Ok (fragment, [], true)

(** Lane 99 r2 item 3 (q2 d1): the nest paid-leg admission for
    check==compile. In an admitted datum nest the paid legs must name
    visible beneficiary and minimum bindings — exactly the [lower_require]
    rule: both operands elaborate to [Core.Name] whose binding resolves
    against the parameters and the datum record fields ([same_binding], as
    the lowering compares). [Ok ()] when every paid leg resolves (or there
    is none); [Error error] with the exact leg triple otherwise. Non-paid
    legs keep today's check behavior. *)
let nest_paid_legs_admitted (validator : Core.validator) (nest : nest) :
    (unit, error) result =
  let record =
    match nest with
    | Direct_datum { record; _ } | Matched_redeemer { record; _ } -> record
  in
  (* The leg binders, exactly as [lower_nested_validator] resolves them:
     the declared parameters, then one binding per datum record field. *)
  let visible =
    validator.Core.parameters
    @ List.map
        (fun (field : Core.record_field) ->
          {
            Core.declared_name = field.Core.field_name;
            typ = field.Core.typ;
            kind = Core.Parameter;
            span = field.Core.span;
            origin = Core.Origin_dynamic;
          })
        record.Core.fields
  in
  let resolves binding =
    List.exists (fun candidate -> same_binding candidate binding) visible
  in
  let check_expression (expression : Core.expr) =
    match expression.Core.node with
    | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
        match name_binding beneficiary, name_binding minimum with
        | Some beneficiary_binding, Some minimum_binding ->
            if resolves beneficiary_binding && resolves minimum_binding then
              Ok ()
            else
              error_at expression.Core.span malformed_core
                "VALUE_PAID_TO_AT_LEAST does not name exact live field bindings"
        | _ ->
            error_at expression.Core.span malformed_core
              "VALUE_PAID_TO_AT_LEAST must name visible beneficiary and \
               minimum bindings")
    | _ -> Ok ()
  in
  let check_statements statements =
    List.fold_left
      (fun acc (statement : Core.statement) ->
        match acc with
        | Error _ -> acc
        | Ok () -> (
            match statement.Core.node with
            | Core.Require expression -> check_expression expression
            | _ -> Ok ()))
      (Ok ()) statements
  in
  let* () =
    match nest with
    | Direct_datum { body; _ } -> check_statements body
    | Matched_redeemer { arms; default_body; _ } ->
        let* () = check_statements default_body in
        List.fold_left
          (fun acc (arm : Core.match_arm) ->
            match acc with
            | Error _ -> acc
            | Ok () -> check_statements arm.Core.body)
          (Ok ()) arms
  in
  Ok ()

let lower_nested_validator ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(d2_checks = false) operands (_contract : Core.contract)
    (validator : Core.validator) nest =
  let ledger_checks = ledger_checks_of check_policy in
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
              lower_match operands ~scope ~purpose ~d2_checks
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
                    ~d2_checks success (List.rev reversed)
              | _ ->
                  error_at validator.span malformed_core
                    "direct datum body must end with ACCEPT" )
    in
    (* [nest_datum_fields] already wraps the legs in the single shared
       Spending datum decode and envelope check, so no second guard walk is
       needed here. *)
    (* Cost experiment (fc01/fc05/fc06): share one checked datum envelope
       and one decoded context per path. The fc07 gift validator keeps the
       legacy walks byte-for-byte (its fee rose when shared), as does any
       shape a shared decode must not run ahead of: an empty datum record,
       or a direct body whose first leg reads no context (rule: no eager
       decode on a path the baseline never decoded). *)
    let context_once_reject =
      if
        String.equal (String.lowercase_ascii validator.name) "gift"
        || record.fields = []
      then None
      else
        match nest with
        | Matched_redeemer { default_body; _ } ->
            Some (match_reject_message default_body)
        | Direct_datum { body; _ } -> (
            match List.rev body with
            | { Core.node = Core.Accept; _ } :: reversed ->
                direct_context_plan (List.rev reversed)
            | _ -> None)
    in
    let* fragment =
      match context_once_reject with
      | None -> nest_datum_fields ~scope ~d2_checks record lower_body
      | Some context_reject ->
          let envelope_site = fragment_site "datum-constr" record.span in
          let envelope_reject =
            "AdaBasic CONTEXT datum constructor shape mismatch"
          in
          (match nest with
          | Matched_redeemer { match_path; arms; default_body; _ } ->
              let decoder_site =
                fragment_site "redeemer-project" match_path.span
              in
              nest_datum_fields_in_context ~scope ~d2_checks record
                ~envelope_site ~envelope_reject ~decoder_use_site:decoder_site
                ~stable_projection_site:(Some decoder_site) ~context_reject
                ~ledger_checks
                (fun datum_binders ->
                  lower_match_in_context operands ~scope ~d2_checks
                    ~datum_binders:(parameter_binders @ datum_binders)
                    ~match_path ~arms ~default_body)
          | Direct_datum { body; _ } -> (
              match List.rev body with
              | { Core.node = Core.Accept; span = accept_span; _ } :: reversed
                ->
                  let prefix = List.rev reversed in
                  let* success =
                    fragment_result accept_span
                      (Fragment.unit_success ~scope
                         ~site:(fragment_site "datum-accept" accept_span))
                  in
                  nest_datum_fields_in_context ~scope ~d2_checks record
                    ~envelope_site ~envelope_reject
                    ~decoder_use_site:
                      (fragment_site "context-decode" record.span)
                    ~stable_projection_site:None ~context_reject
                    ~ledger_checks
                    (fun datum_binders ->
                      lower_requires_in_context operands scope
                        (parameter_binders @ datum_binders) ~leg_prefix:"datum"
                        ~d2_checks success prefix)
              | _ ->
                  error_at validator.span malformed_core
                    "direct datum body must end with ACCEPT"))
    in
    Ok (fragment, parameter_decodes, false)

(* Lane 99 item 3 (LD-A2 rows 1-2): the purpose-gate triple, shared with
   the check post-pass ([Basic_purpose_read]) so check refuses exactly
   what compile refuses. *)
let purpose_gate_message =
  "Basic_context_residual currently supports SPENDING CONTEXT validators"

let lower_validator ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(d2_checks = false) operands (contract : Core.contract)
    (validator : Core.validator) =
  if validator.context = None then
    error_at validator.span malformed_core
      "Basic_context_residual requires a CONTEXT validator"
  else if validator.purpose <> Some Core.Spending then
    error_at validator.span malformed_core purpose_gate_message
  else if validator.parameters <> [] then
    let* nest =
      parse_nest ~allow_direct_datum:true contract validator.body
    in
    lower_nested_validator ~check_policy ~d2_checks operands contract validator
      nest
  else
    match flat_legs_body validator.body with
    | Some (legs, accept_span) ->
        lower_flat_validator ~check_policy ~d2_checks operands contract validator
          legs accept_span
    | None ->
        let* nest = parse_nest ~allow_direct_datum:false contract validator.body in
        lower_nested_validator ~check_policy ~d2_checks operands contract validator
      nest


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
let spent_ref_guard ?(d2_checks = false) (validator : Core.validator) body =
  if validator.purpose = Some Core.Spending then
    Basic_spent_ref.guard ~d2_checks ~context_var:"ctx" body
  else body

let compile_contract ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source ~(script_params : Config.script_param list)
    (contract : Core.contract) =
  match contract.validators with
  | [ validator ] when Option.is_some validator.context ->
      let parameters = validator.parameters in
      (* Lane 96 r4 (ruling 18 opt-out): with ledger-context off the
         spent-reference check is dropped and the purpose gate
         discharges tag-only; the datum, redeemer, parameters and the
         program's own REQUIRE checks always stay. *)
      let projected = ledger_projected check_policy in
      let ledger_checks = ledger_checks_of check_policy in
      (* The declared names ARE the leading CPS binder names (binder-order
         law): the sidecar's entry names, the PARAMETER section names, and
         the CPS binders are one and the same, in declaration order; `ctx`
         remains the final entry binder. *)
      let parameter_names =
        List.map (fun (binding : Core.binding) -> binding.declared_name)
          parameters
      in
      let operands = ref [] in
      (* D2 (user decision 2026-11-05): the decided kind checks ride the
         level, like the policy's D2 bit. *)
      let d2_checks =
        Cabol_common.Check_policy.d2_checks_wanted requested_optimization
      in
      let* fragment, parameter_decodes, spent_nested =
        lower_validator ~check_policy ~d2_checks operands contract validator
      in
      let term =
        if projected then Fragment.term ~ledger_checks fragment
        else Fragment.term fragment
      in
      (* Lane 96 r4 item 2: the flat route fuses the spent check into
         the discharged gate walk, so no outer guard; the nested route
         keeps the outer guard; the projected route drops it (item 1). *)
      let guarded =
        if projected || spent_nested then term
        else spent_ref_guard ~d2_checks validator term
      in
      let program =
        Builder.program ~name:(contract.name ^ "-context")
          ~params:(parameter_names @ [ "ctx" ])
          ~body:(wrap_parameter_decodes parameter_decodes guarded)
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
  | validators ->
      (* LD-A2 (lane 89): blame the extra validator, not 1:1. *)
      let span =
        match validators with
        | _ :: second :: _ -> second.Core.span
        | first :: _ -> first.Core.span
        | [] -> contract.span
      in
      error_at span malformed_core
        "CONTEXT compile expects exactly one CONTEXT validator"

let compile_source_for_output_with ?requested_optimization ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(script_params : Config.script_param list = [])
    ~output_file ~filename ~source contract =
  try
    compile_contract ?requested_optimization ~check_policy ~output_file ~filename ~source ~script_params contract
  with
  | exn ->
      error_at
        { Syntax.start = { filename; line = 1; column = 0 };
          stop = { filename; line = 1; column = 0 } }
        backend_failure
        (Printf.sprintf "CONTEXT backend exception: %s" (Printexc.to_string exn))

let compile_source_for_output ?check_policy ?script_params ~output_file ~filename ~source __p1 =
  compile_source_for_output_with ?check_policy ?script_params ~output_file ~filename ~source __p1

let compile_source_with ?requested_optimization ?check_policy ?(script_params : Config.script_param list = []) ~filename
    ~source contract =
  compile_source_for_output_with ?requested_optimization ?check_policy ?script_params:(Some script_params)
    ~output_file:(filename ^ ".uplc") ~filename ~source contract
let compile_source ?check_policy ?script_params ~filename ~source __p1 =
  compile_source_with ?check_policy ?script_params ~filename ~source __p1

