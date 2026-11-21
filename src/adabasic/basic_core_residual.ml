(** General residual lowering for checked transaction predicates.

    This module owns semantic Core shapes only. It does not inspect source
    paths, source bytes, contract names, or validator names. *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Runtime = Basic_signer_runtime

let ( let* ) = Result.bind

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

let malformed_core = "ABAS-CORE-RESIDUAL"
let backend_failure = "ABAS-CORE-BACKEND"

let error_at span code message = Error { Syntax.code; span; message }

let site stable_name span : Fragment.site =
  { stable_name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun error ->
      { Syntax.code = backend_failure; span;
        message =
          Fragment.error_code error ^ ": " ^ Fragment.error_message error })
    result

let kernel_purpose = function
  | Some Core.Spending -> Cabol_kernel.Script_context.Spending
  | Some Core.Minting -> Cabol_kernel.Script_context.Minting
  | Some Core.Certifying -> Cabol_kernel.Script_context.Certifying
  | Some Core.Rewarding -> Cabol_kernel.Script_context.Rewarding
  | Some Core.Voting -> Cabol_kernel.Script_context.Voting
  | Some Core.Proposing -> Cabol_kernel.Script_context.Proposing
  (* EP-ADABASIC M1: R1/R2 validators never reach the enrolled legs. *)
  | None | Some Core.Any ->
      invalid_arg "basic_core_residual: R1/R2 has no kernel purpose"

let guard_purpose = function
  | Some Core.Spending -> Fragment.Guard_spending
  | Some Core.Minting -> Fragment.Guard_minting
  | Some Core.Certifying -> Fragment.Guard_certifying
  | Some Core.Rewarding -> Fragment.Guard_rewarding
  | Some Core.Voting -> Fragment.Guard_voting
  | Some Core.Proposing -> Fragment.Guard_proposing
  (* EP-ADABASIC M1: R1/R2 validators never reach the enrolled legs. *)
  | None | Some Core.Any ->
      invalid_arg "basic_core_residual: R1/R2 has no guard purpose"

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-residual";
    compiler_version = "adabasic-checked-core-residual";
    deterministic_seed = "adabasic-checked-core-residual";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

let compile_fragment_with ?requested_optimization ?(payload_gate = false)
    ?(spent_fused = false)
    ?(ledger_checks : Fragment.ledger_checks = `All) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) fragment =
  let* explicit =
    fragment_result validator.span
      (Fragment.to_source_map_locs ~output_file fragment)
  in
  (* Lane 63: with [payload_gate] the discharged guard proves the TxInfo
     envelope and the ScriptInfo payload shapes in its own walk (GEN-7
     empty ACCEPT has no legs proving them), instead of a separate
     pre-walk ahead of the discharged tag gate. *)
  (* Lane 99 r2 item 2 (ruling 18 opt-out): with [`Purpose_tag_only] the
     discharged guard proves only the purpose tag (raw context/ScriptInfo
     projection plus the tag equality); every other envelope, arity,
     payload and spent-reference check is dropped. The datum, redeemer,
     parameters and the program's own REQUIRE checks always stay. *)
  let body = Fragment.term ~payload:payload_gate ~ledger_checks fragment in
  (* Spending boundary: a SPENDING CONTEXT validator checks the spent
     output reference explicitly (Basic_spent_ref). The fault guards
     match the payload gate: explicit where the fused checks used to run
     outside this prefix, legacy faults elsewhere. Lane 98 (Fable r3
     N2): when the intent is fused into the gate walk ([~spent_fused])
     the outer guard is redundant and skipped.
     Lane 99 (D2): the D2 decided checks ride the level, like the
     policy's D2 bit. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  let body =
    if validator.purpose = Some Core.Spending && validator.context <> None
       && not spent_fused
    then
      Basic_spent_ref.guard ~fault_guards:payload_gate ~d2_checks
        ~context_var:"ctx" body
    else body
  in
  let program =
    Builder.program ~name:contract.name ~params:[ "ctx" ] ~body ()
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span validator.span)
      ~explicit ~filename ~source program
  in
  let input =
    { Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = "checked-core-residual";
      purpose = Some (kernel_purpose validator.purpose);
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

let compile_fragment ~output_file ~filename ~source __p1 __p2 __p3 =
  compile_fragment_with ~output_file ~filename ~source __p1 __p2 __p3

let rec strip (expression : Core.expr) =
  match expression.node with
  | Core.Parenthesized inner -> strip inner
  | _ -> expression

let bytes_literal expected (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Bytes_literal bytes when expression.typ = expected -> Some bytes
  | _ -> None

(** GEN-11: SHA2 digest after FUNCTION inlining. Direct [SHA2_256_EQ]
    hex-decodes a quoted 64-hex string at check. A [FUNCTION] ByteString
    argument stays ASCII bytes, so a 64-hex digest CONST/literal must be
    decoded here or the enrolled residual never sees 32 digest bytes. *)
let sha2_digest_bytes (expression : Core.expr) =
  match bytes_literal Core.ByteString expression with
  | Some bytes when Bytes.length bytes = 32 -> Some bytes
  | Some bytes when Bytes.length bytes = 64 -> (
      match
        Cabol_backend.Residual_line_dsl.decode_hex (Bytes.to_string bytes)
      with
      | Some decoded when Bytes.length decoded = 32 -> Some decoded
      | _ -> None)
  | _ -> None

let canonicalize_sha2_digest (expression : Core.expr) =
  match sha2_digest_bytes expression with
  | Some bytes ->
      { expression with
        node = Core.Bytes_literal bytes;
        typ = Core.ByteString }
  | None -> expression

let keyhash_literal expression =
  let expression = strip expression in
  match expression.node with
  | Core.Keyhash bytes when expression.typ = Core.PaymentKeyHash -> Some bytes
  | _ -> None

let nonnegative_host_int (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Int value
    when expression.typ = Core.Integer && Z.sign value >= 0
         && Z.fits_int value ->
      Some (Z.to_int value)
  | _ -> None

let posix_deadline (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Time value
    when expression.typ = Core.PosixTime && Z.sign value >= 0
         && Z.fits_int value ->
      Some (Z.to_int value)
  | Core.Int value
    when (expression.typ = Core.PosixTime || expression.typ = Core.Integer)
         && Z.sign value >= 0 && Z.fits_int value ->
      Some (Z.to_int value)
  | _ -> None

let paid_minimum (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Int value
    when (expression.typ = Core.Integer || expression.typ = Core.Lovelace)
         && Z.sign value >= 0 && Z.fits_int value ->
      Some (Z.to_int value)
  | _ -> None

type requirement =
  | Signer of bytes
  | Redeemer_message of bytes
  | Authority of bytes * int
  | Mints_exactly_one
  | Sha2_256 of bytes

let requirement (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Transaction_signed_by { signer } ->
      Option.map (fun pkh -> Signer pkh) (keyhash_literal signer)
  | Core.Transaction_redeemer_message { message } ->
      Option.map
        (fun bytes -> Redeemer_message bytes)
        (bytes_literal Core.ByteString message)
  | Core.Transaction_authority_spent { tx_id; index } -> (
      match bytes_literal Core.TxId tx_id, nonnegative_host_int index with
      | Some tx_id, Some index when Bytes.length tx_id = 32 ->
          Some (Authority (tx_id, index))
      | _ -> None)
  | Core.Transaction_mints_exactly_one -> Some Mints_exactly_one
  | Core.Sha2_256_equals { preimage; digest } -> (
      match
        bytes_literal Core.ByteString preimage, sha2_digest_bytes digest
      with
      | Some _, Some digest when Bytes.length digest = 32 ->
          Some (Sha2_256 digest)
      | _ -> None)
  | _ -> None

let script_purpose_narrowing_type = function
  | Core.Enum _ -> true
  | _ -> false

let prefix_declaration (statement : Core.statement) =
  match statement.node with
  | Core.Declare _ | Core.Bind _ | Core.Assign _ -> true
  | _ -> false

(** Peel [WITH … SCRIPT AS <purpose>] so enrolled REQUIRE+ACCEPT legs are
    visible to [try_compile]. GEN-10: CONTEXT may be [validator.context],
    a leftover Bind/Declare beside the WITH, or absent with the WITH still
    in [validator.body]. Prefix DIM/CONST/LET/Assign next to the WITH must
    not hide an enrolled mint/hashlock body. A structural REQUIRE+ACCEPT
    body (no script WITH) is returned unchanged, including unused DIM, so
    those shapes stay Not_applicable rather than silently dropping
    statements. Nested [WITH DATUM] (Record) is not a script-purpose WITH
    and is left in place for the CONTEXT residual. *)
let rec peel_script_narrowing (statements : Core.statement list) =
  match statements with
  | [ { Core.node = Core.With_as (_, typ, body); _ } ]
    when script_purpose_narrowing_type typ ->
      peel_script_narrowing body
  | stmts ->
      let rec find_script = function
        | [ { Core.node = Core.With_as (_, typ, body); _ } ]
          when script_purpose_narrowing_type typ ->
            Some (peel_script_narrowing body)
        | stmt :: rest when prefix_declaration stmt -> find_script rest
        | _ -> None
      in
      match find_script stmts with
      | Some body -> body
      | None -> stmts

let body_without_script_narrowing (validator : Core.validator) =
  Some (peel_script_narrowing validator.body)

let requirement_body (validator : Core.validator) =
  match body_without_script_narrowing validator with
  | None -> None
  | Some body -> (
      match List.rev body with
      | { Core.node = Core.Accept; span = accept_span; _ } :: reversed ->
          let rec collect result novel signer = function
            | [] -> Some (List.rev result, novel, signer, accept_span)
            | ({ Core.node = Core.Require expression; _ } as statement) :: rest
              -> (
                match requirement expression with
                | None -> None
                | Some requirement ->
                    let novel =
                      novel
                      ||
                      match requirement with
                      | Redeemer_message _ | Authority _ | Mints_exactly_one
                      | Sha2_256 _ ->
                          true
                      | Signer _ -> false
                    in
                    let signer =
                      match requirement with Signer pkh -> Some pkh | _ -> signer
                    in
                    collect ((statement, requirement) :: result) novel signer
                      rest)
            | _ -> None
          in
          collect [] false None (List.rev reversed)
      | _ -> None)

let requirement_allowed purpose = function
  | Signer _ | Redeemer_message _ | Sha2_256 _ ->
      purpose = Some Core.Spending
  | Authority _ | Mints_exactly_one -> purpose = Some Core.Minting

let has_mints_exactly_one requirements =
  List.exists
    (function _, Mints_exactly_one -> true | _ -> false)
    requirements

let has_sha2_256 requirements =
  List.exists (function _, Sha2_256 _ -> true | _ -> false) requirements

(** GEN-7: empty ACCEPT is a purpose-gated always-accept for the four
    remaining Plutus V3 purposes. Spending ACCEPT stays the structural
    FC00 route. Minting empty ACCEPT (with or without CONTEXT, and with
    no mint REQUIRE) stays Not_applicable so canonical compile can emit
    ABAS-E2402. *)
let purpose_gated_always_accept = function
  | Some (Core.Certifying | Core.Rewarding | Core.Voting | Core.Proposing) ->
      true
  | Some (Core.Spending | Core.Minting | Core.Any) | None -> false

(** Enrolled REQUIRE+ACCEPT bodies that [try_compile] must own. GEN-5
    mint-only MINTING ([TRANSACTION_MINTS_EXACTLY_ONE], no CONTEXT, no
    authority) is included even if the [novel] flag is later restricted
    to redeemer/authority, so it cannot fall through to ABAS-E2402.
    GEN-6 structural SHA2_256_EQ (literal preimage and 32-byte digest, no
    CONTEXT, no FC06 names) is included the same way. GEN-11 unfolds a
    non-recursive FUNCTION that returns SHA2_256_EQ (or FUNCTION Signed
    plus a SHA2 REQUIRE) into those same enrolled legs. GEN-7 purpose-gated
    empty ACCEPT on CERTIFYING / REWARDING / VOTING / PROPOSING is owned
    here so it cannot fall through to ABAS-E2402. GEN-10 CONTEXT +
    [WITH … SCRIPT AS MINTING] + enrolled mint/authority REQUIREs, and
    CONTEXT hashlock + signer on SPENDING, use the same residual after
    [peel_script_narrowing]. Empty CONTEXT minting ACCEPT (no mint
    REQUIRE) stays Not_applicable. *)
let enrolled_requirement_body (validator : Core.validator) =
  match requirement_body validator with
  | Some (requirements, novel, signer, accept_span)
    when requirements <> []
         && (novel
            || has_mints_exactly_one requirements
            || has_sha2_256 requirements)
         && List.for_all
              (fun (_, requirement) ->
                requirement_allowed validator.purpose requirement)
              requirements ->
      Some (requirements, signer, accept_span)
  | Some ([], _novel, _signer, accept_span)
    when purpose_gated_always_accept validator.purpose ->
      Some ([], None, accept_span)
  | _ -> None

let lower_requirement ~scope ?(d2_checks = false) (statement : Core.statement)
    requirement success =
  let require_site = site (Printf.sprintf "require-%d" statement.id) statement.span in
  match requirement with
  | Signer pkh ->
      fragment_result statement.span
        (Enrolled.signer_present_d2 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx" ~pkh
           ~overflow_site:require_site ~overflow_reject:"AdaBasic signatory overflow"
           ~site:require_site ~reject:"AdaBasic signer REQUIRE failed" ~d2_checks
           ~success)
  | Redeemer_message message ->
      fragment_result statement.span
        (Fragment.redeemer_message_is_d2 ~scope ~context_var:"ctx" ~message
           ~site:require_site
           ~reject:"AdaBasic redeemer message REQUIRE failed" ~d2_checks
           ~success)
  | Authority (tx_id, index) ->
      fragment_result statement.span
        (Enrolled.minting_authority_input_spent_d2 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
           ~tx_id ~index ~site:require_site
           ~reject:"AdaBasic authority REQUIRE failed" ~d2_checks ~success)
  | Mints_exactly_one ->
      fragment_result statement.span
        (Enrolled.minting_exactly_one_token_d2 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
           ~site:require_site
           ~reject:"AdaBasic exact-one-mint REQUIRE failed" ~d2_checks ~success)
  | Sha2_256 digest ->
      fragment_result statement.span
        (Fragment.redeemer_hash_is_d2 ~scope ~context_var:"ctx" ~digest
           ~site:require_site
           ~reject:"AdaBasic sha256 REQUIRE failed" ~d2_checks ~success)

(** The {!lower_requirement} legs that read the signatories or the redeemer
    from a context the shared decoder already projected. Every check, message
    and order matches the standalone legs; only the repeated ScriptContext /
    TxInfo decodes are removed. The results stay raw fragment errors for the
    shared decoder callback; the caller converts them once. Legs outside this
    set keep their standalone constructor, which cannot consume an owned
    continuation, so the shared path below only admits bodies made of these
    two legs — anything else is a compile-time trap, as unreachable as the
    [invalid_arg] purposes above. *)
let lower_requirement_in_context ~context ?(d2_checks = false)
    (statement : Core.statement) requirement success =
  let require_site =
    site (Printf.sprintf "require-%d" statement.id) statement.span
  in
  match requirement with
  | Signer pkh ->
      Enrolled.signer_present_in_context_d2 ~bounds:Enrolled.bounds ~context ~pkh
        ~site:require_site ~reject:"AdaBasic signer REQUIRE failed" ~d2_checks
        ~success ()
  | Redeemer_message message ->
      Fragment.redeemer_message_is_in_context_d2 ~context ~message
        ~site:require_site
        ~reject:"AdaBasic redeemer message REQUIRE failed" ~d2_checks
        ~success
  | Authority _ | Mints_exactly_one | Sha2_256 _ ->
      invalid_arg
        "basic_core_residual: shared-context legs are Signer or \
         Redeemer_message"

let ledger_projected (check_policy : Cabol_common.Check_policy.t) =
  not
    (Cabol_common.Check_policy.class_on check_policy
       Cabol_common.Check_policy.Ledger_context)

let lower_requirement_body_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator)
    requirements signer accept_span =
  (* D2 (user decision 2026-11-05): the decided kind checks run exactly
     when the level-keyed policy would keep them. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  (* Lane 99 r2 item 2 (ruling 18 opt-out, ADDENDUM 4 UPDATE), lane 99
     r3 B1 (REVIEW r2 SECURITY): with ledger-context off only that
     class drops — the TxInfo/ScriptInfo envelope, the payload shape
     gates and the Spending spent-reference shape check. Every user
     REQUIRE leg stays and lowers exactly as with the class on,
     including the Authority legs (the authority-spent membership test
     is the program's own check, not the "spent reference" shape entry,
     which is the Spending ScriptInfo TxOutRef SHAPE check only): the
     caller routes only the [projected_enrolled_requirements] shapes
     here, so the kept list is never empty (an empty kept list is a
     caller-contract violation, failed here rather than compiled to a
     bare gate). *)
  let projected = ledger_projected check_policy in
  (if projected && requirements = [] then
     invalid_arg
       "basic_core_residual: projected enrolled lowering needs a kept leg");
  let* scope =
    fragment_result validator.span
      (Fragment.make_scope "adabasic-checked-core")
  in
  let* success =
    fragment_result accept_span
      (Fragment.unit_success ~scope ~site:(site "accept" accept_span))
  in
  (* One decoded context per path for the signatory reads: a Spending body
     guarded by the signatory bound whose every leg already reads from the
     shared decode shares that single decode (one walk to the signatories)
     instead of decoding ScriptContext and TxInfo again per leg. The checks
     run in the baseline order — purpose gate, shared decode, bound walk,
     then each REQUIRE in source order — with the baseline messages. Any
     other body keeps the standalone composition byte-for-byte. *)
  let shared_context =
    match signer, validator.purpose with
    | Some _, Some Core.Spending ->
        List.for_all
          (fun (_, requirement) ->
            match requirement with
            | Signer _ | Redeemer_message _ -> true
            | Authority _ | Mints_exactly_one | Sha2_256 _ -> false)
          requirements
    | _ -> false
  in
  let* folded =
    if shared_context then Ok success
    else
      List.fold_right
        (fun (statement, requirement) result ->
          let* success = result in
          lower_requirement ~scope ~d2_checks statement requirement success)
        requirements (Ok success)
  in
  (* The shared-decode legs and the bound guard read from one decode, at
     the same sites with the same rejects in both modes; only the decode
     constructor differs (checked decode vs raw projection). *)
  let shared_legs_of_context pkh context =
    let* legs =
      List.fold_right
        (fun (statement, requirement) result ->
          let* success = result in
          lower_requirement_in_context ~context ~d2_checks statement
            requirement success)
        requirements (Ok success)
    in
    Enrolled.bounded_authorized_signer_count_at_least_in_context_d2
      ~bounds:Enrolled.bounds ~context ~authorized:[ pkh ] ~threshold:0
      ~loop_site:(site "signatory-bound-loop" validator.span)
      ~membership_site:(site "signatory-bound-membership" validator.span)
      ~sum_site:(site "signatory-bound-sum" validator.span)
      ~threshold_site:(site "signatory-bound-check" validator.span)
      ~overflow_site:(site "signatory-bound-overflow" validator.span)
      ~reject:"AdaBasic signatory-bound guard failed"
      ~overflow_reject:"AdaBasic signatory list exceeds approved MAX 8"
      ~d2_checks ~success:legs
  in
  let* bounded =
    match signer, validator.purpose with
    | Some pkh, Some Core.Spending when shared_context ->
        fragment_result validator.span
          (let legs_of_context context =
             shared_legs_of_context pkh context
           in
           if projected then
             (* Lane 99 r2 item 2: the projected shared decode hands the
                same raw binders to the same in-context legs; only the
                repeated ScriptContext/TxInfo decodes are removed. *)
             Fragment.with_projected_context
               ~purpose:(guard_purpose validator.purpose)
               ~scope ~context_var:"ctx"
               ~decoder_use_site:(site "shared-context-decoder"
                                    validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic signatory-bound guard failed"
               ~body:legs_of_context
           else
             Fragment.with_decoded_context_d2
               ~purpose:(guard_purpose validator.purpose)
               ~scope ~context_var:"ctx"
               ~decoder_use_site:(site "shared-context-decoder"
                                    validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic signatory-bound guard failed" ~d2_checks
               ~body:legs_of_context)
    | Some pkh, Some Core.Spending ->
        fragment_result validator.span
          (Enrolled.bounded_authorized_signer_count_at_least_d2 ~bounds:Enrolled.bounds ~scope
             ~context_var:"ctx" ~authorized:[ pkh ] ~threshold:0
             ~loop_site:(site "signatory-bound-loop" validator.span)
             ~membership_site:(site "signatory-bound-membership" validator.span)
             ~sum_site:(site "signatory-bound-sum" validator.span)
             ~threshold_site:(site "signatory-bound-check" validator.span)
             ~overflow_site:(site "signatory-bound-overflow" validator.span)
             ~reject:"AdaBasic signatory-bound guard failed"
             ~overflow_reject:
               "AdaBasic signatory list exceeds approved MAX 8"
             ~d2_checks ~success:folded)
    | _ -> Ok folded
  in
  (* Lane 98 r2 (fused spent-ref on the enrolled arm, ruling 18): a Spending
     body with no CONTEXT never reached the outer spent-reference guard
     ([compile_fragment_with] only guards CONTEXT bodies), so the novel
     no-CONTEXT enrolled shapes (GEN-6/GEN-11, FC02 port) accepted every
     malformed TxOutRef. Record the lane-96 item-2b intent around the legs
     and discharge it fused into the gate walk ([~spent_fused] below),
     exactly like the core IF arm. Non-Spending bodies keep their route
     contract, and CONTEXT bodies keep the outer guard. With
     ledger-context off the Spending projected shape skips the spent
     proof — that SHAPE walk is the dropped class — and discharges
     tag-only below; the Minting projected shape keeps its
     authority-spent membership leg (lane 99 r3 B1: a user REQUIRE, not
     the shape check). *)
  let* gated =
    if validator.purpose = Some Core.Spending
       && validator.context = None && not projected
    then
      fragment_result validator.span
        (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
           ~site:(site "spent-ref" validator.span)
           ~reject:Basic_spent_ref.reject_message ~success:bounded)
    else Ok bounded
  in
  let* fragment =
    fragment_result validator.span
      (Fragment.declare_purpose ~purpose:(guard_purpose validator.purpose)
         ~scope ~context_var:"ctx" ~site:(site "purpose" validator.span)
         ~reject:"AdaBasic validator purpose mismatch" ~success:gated)
  in
  (* Lane 48r3 B2/B3: GEN-7 empty ACCEPT (no legs) proves the TxInfo
     envelope and the payload shapes through the shared payload gate.
     Bodies with legs keep their established decode.
     Lane 67 (ruling 18, D2): the enrolled mint legs (GEN-5/GEN-10) read
     the TxInfo mint/inputs fields and the currency through raw walks, so
     the discharged guard proves the TxInfo envelope and the Minting
     payload in its own walk here as well; without it a malformed
     envelope or currency faulted builtins instead of the named check,
     and long/tagged envelopes accepted. The fused gate is unconditional
     with ledger-context on; with ledger-context off the two projected
     shapes discharge tag-only ([`Purpose_tag_only] rejects a fused
     payload), so the payload gate and the fused spent intent drop with
     the class. Every other shape keeps the exact route contract above. *)
  let payload_gate =
    (not projected)
    && ((requirements = []
         && purpose_gated_always_accept validator.purpose)
        || has_mints_exactly_one requirements)
  in
  compile_fragment_with ?requested_optimization ~payload_gate
    ~ledger_checks:(if projected then `Purpose_tag_only else `All)
    ~spent_fused:
      (validator.purpose = Some Core.Spending
       && validator.context = None && not projected)
    ~output_file ~filename ~source contract validator fragment

let lower_requirement_body ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_requirement_body_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

type name_supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_core_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  supply.locations <- (name, Runtime.backend_loc span) :: supply.locations;
  name

let lambda parameter body =
  Cabol_cps.Cps_ast.TApp
    ( Cabol_cps.Cps_ast.TValue (Cabol_cps.Cps_ast.VBuiltin "lambda"),
      [ Cabol_cps.Cps_ast.TVar parameter; body ] )

let fix body =
  Cabol_cps.Cps_ast.TApp
    ( Cabol_cps.Cps_ast.TValue (Cabol_cps.Cps_ast.VBuiltin "fix"),
      [ body ] )

let boolean_signer_condition expression =
  let rec check compound (expression : Core.expr) =
    let expression = strip expression in
    match expression.node with
    | Core.Transaction_signed_by { signer } ->
        Option.map (fun pkh -> (compound, [ pkh ])) (keyhash_literal signer)
    | Core.Binary ((Core.And | Core.Or), left, right) -> (
        match check true left, check true right with
        | Some (_, left), Some (_, right) -> Some (true, left @ right)
        | _ -> None)
    | _ -> None
  in
  match check false expression with
  | Some (true, keys) when keys <> [] -> Some keys
  | _ -> None

let boolean_body (validator : Core.validator) =
  match body_without_script_narrowing validator with
  | Some
      [ { Core.node = Core.Require condition; span = require_span; _ };
        { Core.node = Core.Accept; span = accept_span; _ } ]
    when validator.purpose = Some Core.Spending -> (
      match boolean_signer_condition condition with
      | Some keys -> Some (condition, keys, require_span, accept_span)
      | None -> None)
  | _ -> None

let fresh_private supply label =
  let name = Printf.sprintf "adabasic_core_d2_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  name

(* D2 (user decision 2026-11-05): a kind probe immediately before an
   unwrap is a fault guard — at default/O3 the probe is dropped (the
   builtin faults on the wrong kind) and at -O0/-O1/-O2 the named check
   runs. Names come from the shared counter but are never recorded in
   the source map, so evidence and generated-name accounting are
   untouched; with [d2_checks = false] nothing is allocated. *)
let d2_kind_probe sp supply ~label ~value ~want ~reject body =
  let kind_k = fresh_private supply (label ^ "_kind_k") in
  let kind = fresh_private supply (label ^ "_kind") in
  let branch i = Builder.bool sp (i = want) in
  Builder.letcont sp kind_k [ kind ]
    (Builder.if_ sp (Builder.var sp kind) body (Builder.error sp reject))
    (Builder.prim sp Cabol_cps.Cps_ast.PChooseData
       [ Builder.var sp value;
         branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
       kind_k)

(* D2 (lane 99 r12): the per-signatory element kind probe rides [~d2_checks]
   like the signatories-list probe in {!decode_signatories}: at default/O3
   the raw unBData stands, at -O0/-O1/-O2 a non-bytes element rejects with
   the route's named reject. With [d2_checks = false] nothing is allocated. *)
let contains_function ?(d2_checks = false) supply span =
  let sp = Runtime.builder_span span in
  let self = fresh supply "contains_self" span in
  let needle = fresh supply "contains_needle" span in
  let xs = fresh supply "contains_xs" span in
  let callback = fresh supply "contains_callback" span in
  let null_k = fresh supply "contains_null_k" span in
  let is_null = fresh supply "contains_is_null" span in
  let head_k = fresh supply "contains_head_k" span in
  let head = fresh supply "contains_head" span in
  let bytes_k = fresh supply "contains_bytes_k" span in
  let head_bytes = fresh supply "contains_head_bytes" span in
  let equal_k = fresh supply "contains_equal_k" span in
  let equal = fresh supply "contains_equal" span in
  let tail_k = fresh supply "contains_tail_k" span in
  let tail = fresh supply "contains_tail" span in
  let head_decode =
    Builder.letcont sp bytes_k [ head_bytes ]
      (Builder.letcont sp equal_k [ equal ]
         (Builder.if_ sp (Builder.var sp equal)
            (Builder.app sp (Builder.var sp callback)
               [ Builder.bool sp true ])
            (Builder.letcont sp tail_k [ tail ]
               (Builder.app sp (Builder.var sp self)
                  [ Builder.var sp needle; Builder.var sp tail;
                    Builder.var sp callback ])
               (Builder.prim sp Cabol_cps.Cps_ast.PTailList
                  [ Builder.var sp xs ] tail_k)))
         (Builder.prim sp Cabol_cps.Cps_ast.PEqualsByteString
            [ Builder.var sp needle; Builder.var sp head_bytes ]
            equal_k))
      (Builder.prim sp Cabol_cps.Cps_ast.PUnBData
         [ Builder.var sp head ] bytes_k)
  in
  (* D2: kind-probe the signatory element before its unBData. *)
  let head_checked =
    if d2_checks then
      d2_kind_probe sp supply ~label:"signatory_element" ~value:head ~want:4
        ~reject:"AdaBasic Boolean REQUIRE failed" head_decode
    else head_decode
  in
  let walk =
    Builder.letcont sp null_k [ is_null ]
      (Builder.if_ sp (Builder.var sp is_null)
         (Builder.app sp (Builder.var sp callback) [ Builder.bool sp false ])
         (Builder.letcont sp head_k [ head ] head_checked
            (Builder.prim sp Cabol_cps.Cps_ast.PHeadList
               [ Builder.var sp xs ] head_k)))
      (Builder.prim sp Cabol_cps.Cps_ast.PNullList [ Builder.var sp xs ] null_k)
  in
  fix
    (lambda self
       (lambda needle (lambda xs (lambda callback walk))))

(** CONST sharing for Boolean signer bodies (script-size lane). A keyhash
    the condition uses more than once is applied to the shared [contains]
    walk and the decoded signatories once, and every leaf applies that
    partial application to its own continuation, so the literal is emitted
    once instead of once per leaf. The shared unit is deliberately the
    two-argument partial application rather than the bare constant: CPS
    [optimize_term] substitutes [TValue] bindings at every use and UPLC
    [beta_reduce] inlines every total weight-1 argument, so a bare
    [let c = <bytes>] would not survive optimization; the partial
    application (node weight 5) is never node-profitable to inline back
    at 2+ uses, so O3 keeps the sharing. The partial applications are
    pure lambda applications — total, no decode, no test — and they run
    after the purpose guard, the spent-ref guard and every context
    decode, before the unchanged Boolean tree, so every check keeps its
    order and outcome. A keyhash used once keeps its inline literal. *)
let const_share_min_bytes = 4

let boolean_const_key pkh = Bytes.to_string pkh

let rec boolean_const_uses acc (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Transaction_signed_by { signer } -> (
      match keyhash_literal signer with
      | Some pkh when Bytes.length pkh >= const_share_min_bytes ->
          let key = boolean_const_key pkh in
          let rec bump = function
            | [] -> [ (key, pkh, 1) ]
            | (known, bytes, count) :: rest ->
                if String.equal known key then
                  (known, bytes, count + 1) :: rest
                else (known, bytes, count) :: bump rest
          in
          bump acc
      | _ -> acc)
  | Core.Binary ((Core.And | Core.Or), left, right) ->
      boolean_const_uses (boolean_const_uses acc left) right
  | _ -> acc

let rec lower_boolean supply ~contains_var ~signers_var ~shared
    (expression : Core.expr) continue =
  let expression = strip expression in
  let sp = Runtime.builder_span expression.span in
  match expression.node with
  | Core.Transaction_signed_by { signer } -> (
      match keyhash_literal signer with
      | None -> invalid_arg "checked Boolean signer lost its keyhash literal"
      | Some pkh ->
          let result = fresh supply "boolean_leaf_result" expression.span in
          let needle head =
            Builder.app sp head
              [ lambda result (continue (Builder.var sp result)) ]
          in
          (match
             List.find_opt
               (fun (key, _, _) ->
                 String.equal key (boolean_const_key pkh))
               shared
           with
          | Some (_, shared_var, _) ->
              needle (Builder.var sp shared_var)
          | None ->
              Builder.app sp (Builder.var sp contains_var)
                [ Builder.value sp
                    (Cabol_cps.Cps_ast.VByteString (Bytes.copy pkh));
                  Builder.var sp signers_var;
                  lambda result (continue (Builder.var sp result)) ]))
  | Core.Binary (Core.And, left, right) ->
      lower_boolean supply ~contains_var ~signers_var ~shared left
        (fun left_result ->
          Builder.if_ sp left_result
            (lower_boolean supply ~contains_var ~signers_var ~shared right
               continue)
            (continue (Builder.bool sp false)))
  | Core.Binary (Core.Or, left, right) ->
      lower_boolean supply ~contains_var ~signers_var ~shared left
        (fun left_result ->
          Builder.if_ sp left_result (continue (Builder.bool sp true))
            (lower_boolean supply ~contains_var ~signers_var ~shared right
               continue))
  | _ -> invalid_arg "unsupported checked Boolean residual node"

(** Validate a fixed-length Data field list and project one of its fields in a
    single walk: the tail chain that checks the arity also carries the field
    out, instead of walking the same list a second time to the field index.
    The checks run in the same order — tails, then the null test, then the
    head — with the same reject messages, so only the repeated walk is
    removed. *)
(* D2 companion: the list must be non-empty before a tail step, else the
   named reject. Names are supply-private (never in the source map), and
   with [d2_checks = false] nothing is allocated. *)
let d2_nonempty sp supply ~label ~xs ~reject body =
  let null_k = fresh_private supply (label ^ "_null_k") in
  let is_null = fresh_private supply (label ^ "_is_null") in
  Builder.letcont sp null_k [ is_null ]
    (Builder.if_ sp (Builder.var sp is_null) (Builder.error sp reject) body)
    (Builder.prim sp Cabol_cps.Cps_ast.PNullList [ Builder.var sp xs ] null_k)

let checked_field supply span ~shape_label ~field_label ~from_var ~expected
    ~index ~field_var ~d2_checks body =
  let sp = Runtime.builder_span span in
  let tails_names =
    List.init expected (fun _ ->
        ( fresh supply (shape_label ^ "_shape_tail_k") span,
          fresh supply (shape_label ^ "_shape_tail") span ))
  in
  let null_k = fresh supply (shape_label ^ "_shape_null_k") span in
  let is_null = fresh supply (shape_label ^ "_shape_is_null") span in
  let head_k = fresh supply (field_label ^ "_head_k") span in
  let field_source =
    if index = 0 then from_var else List.nth tails_names (index - 1) |> snd
  in
  let headed =
    Builder.letcont sp head_k [ field_var ] body
      (Builder.prim sp Cabol_cps.Cps_ast.PHeadList
         [ Builder.var sp field_source ] head_k)
  in
  let null_checked current =
    Builder.letcont sp null_k [ is_null ]
      (Builder.if_ sp (Builder.var sp is_null) headed
         (Builder.error sp (shape_label ^ " has the wrong field count")))
      (Builder.prim sp Cabol_cps.Cps_ast.PNullList
         [ Builder.var sp current ] null_k)
  in
  (* D2: null-prove every tail step, so a short list rejects by name at
     -O0/-O1/-O2 instead of faulting the tail builtin.  At default/O3
     the raw steps stand. *)
  let rec walk remaining current =
    match remaining with
    | [] -> null_checked current
    | (tail_k, tail) :: rest ->
        let step =
          Builder.letcont sp tail_k [ tail ] (walk rest tail)
            (Builder.prim sp Cabol_cps.Cps_ast.PTailList
               [ Builder.var sp current ] tail_k)
        in
        if d2_checks then
          d2_nonempty sp supply ~label:(shape_label ^ "_shape")
            ~xs:current
            ~reject:(shape_label ^ " has the wrong field count")
            step
        else step
  in
  walk tails_names from_var

(** Raw ScriptContext/TxInfo projection for the ledger-context opt-out
    (lane 96 r4, ruling 18): binds [signers_var] to the live signatories
    without proving any envelope shape. Malformed shapes fault a
    builtin instead of ending in an error term — exactly the general
    route's unchecked projection. *)
let decode_signatories_projected supply span ~context_var ~signers_var body =
  let sp = Runtime.builder_span span in
  let sc_pair_k = fresh supply "projected_context_unconstr_k" span in
  let sc_pair = fresh supply "projected_context_pair" span in
  let sc_fields_k = fresh supply "projected_context_fields_k" span in
  let sc_fields = fresh supply "projected_context_fields" span in
  let txinfo_k = fresh supply "projected_txinfo_k" span in
  let txinfo = fresh supply "projected_txinfo" span in
  let tx_pair_k = fresh supply "projected_txinfo_unconstr_k" span in
  let tx_pair = fresh supply "projected_txinfo_pair" span in
  let tx_fields_k = fresh supply "projected_txinfo_fields_k" span in
  let tx_fields = fresh supply "projected_txinfo_fields" span in
  let signers_data_k = fresh supply "projected_signatories_head_k" span in
  let signers_data = fresh supply "projected_signatories_data" span in
  let signers_k = fresh supply "projected_signatories_list_k" span in
  let rec tails remaining current continue =
    match remaining with
    | [] -> continue current
    | _ :: rest ->
        let step_k = fresh supply "projected_signatories_step_k" span in
        let step = fresh supply "projected_signatories_step" span in
        Builder.letcont sp step_k [ step ]
          (tails rest step continue)
          (Builder.prim sp Cabol_cps.Cps_ast.PTailList
             [ Builder.var sp current ] step_k)
  in
  let after_signers =
    Builder.letcont sp signers_k [ signers_var ] body
      (Builder.prim sp Cabol_cps.Cps_ast.PUnListData
         [ Builder.var sp signers_data ] signers_k)
  in
  let head_signers tail_var =
    Builder.letcont sp signers_data_k [ signers_data ] after_signers
      (Builder.prim sp Cabol_cps.Cps_ast.PHeadList
         [ Builder.var sp tail_var ] signers_data_k)
  in
  (* Raw eighth-field projection: eight tails then the head (the
     signatories index), faulting on a short list like the general
     route's unchecked projection. *)
  let to_signers =
    tails
      (List.init Cabol_kernel.Script_context.Layout.TxInfo.signatories
         (fun _ -> ()))
      tx_fields head_signers
  in
  let tx_fields_body =
    Builder.letcont sp tx_fields_k [ tx_fields ] to_signers
      (Builder.prim sp Cabol_cps.Cps_ast.PSndPair
         [ Builder.var sp tx_pair ] tx_fields_k)
  in
  let tx_body =
    Builder.letcont sp tx_pair_k [ tx_pair ] tx_fields_body
      (Builder.prim sp Cabol_cps.Cps_ast.PUnConstrData
         [ Builder.var sp txinfo ] tx_pair_k)
  in
  let txinfo_body =
    Builder.letcont sp txinfo_k [ txinfo ] tx_body
      (Builder.prim sp Cabol_cps.Cps_ast.PHeadList
         [ Builder.var sp sc_fields ] txinfo_k)
  in
  let sc_fields_body =
    Builder.letcont sp sc_fields_k [ sc_fields ] txinfo_body
      (Builder.prim sp Cabol_cps.Cps_ast.PSndPair
         [ Builder.var sp sc_pair ] sc_fields_k)
  in
  Builder.letcont sp sc_pair_k [ sc_pair ] sc_fields_body
    (Builder.prim sp Cabol_cps.Cps_ast.PUnConstrData
       [ Builder.var sp context_var ] sc_pair_k)

let decode_signatories supply span ~context_var ~signers_var
    ?(d2_checks = false) body =
  let sp = Runtime.builder_span span in
  let sc_pair_k = fresh supply "context_unconstr_k" span in
  let sc_pair = fresh supply "context_pair" span in
  let sc_tag_k = fresh supply "context_tag_k" span in
  let sc_tag = fresh supply "context_tag" span in
  let sc_equal_k = fresh supply "context_tag_equal_k" span in
  let sc_equal = fresh supply "context_tag_equal" span in
  let sc_fields_k = fresh supply "context_fields_k" span in
  let sc_fields = fresh supply "context_fields" span in
  let txinfo = fresh supply "txinfo" span in
  let tx_pair_k = fresh supply "txinfo_unconstr_k" span in
  let tx_pair = fresh supply "txinfo_pair" span in
  let tx_tag_k = fresh supply "txinfo_tag_k" span in
  let tx_tag = fresh supply "txinfo_tag" span in
  let tx_equal_k = fresh supply "txinfo_tag_equal_k" span in
  let tx_equal = fresh supply "txinfo_tag_equal" span in
  let tx_fields_k = fresh supply "txinfo_fields_k" span in
  let tx_fields = fresh supply "txinfo_fields" span in
  let signers_data = fresh supply "signatories_data" span in
  let signers_k = fresh supply "signatories_list_k" span in
  (* D2: kind-probe the signatories before the unListData. The gate
     kind-tests the context but never the signatories, so this probe
     is live; at default/O3 the raw unwrap faults. *)
  let after_signers_unwrap =
    Builder.letcont sp signers_k [ signers_var ] body
      (Builder.prim sp Cabol_cps.Cps_ast.PUnListData
         [ Builder.var sp signers_data ] signers_k)
  in
  let after_signers =
    if d2_checks then
      d2_kind_probe sp supply ~label:"signatories" ~value:signers_data
        ~want:2 ~reject:"AdaBasic Boolean REQUIRE failed"
        after_signers_unwrap
    else after_signers_unwrap
  in
  let tx_fields_body =
    checked_field supply span ~shape_label:"TxInfo" ~field_label:"signatories"
      ~from_var:tx_fields
      ~expected:(Cabol_kernel.Script_context.Layout.TxInfo.treasury_donation + 1)
      ~index:Cabol_kernel.Script_context.Layout.TxInfo.signatories
      ~field_var:signers_data ~d2_checks after_signers
  in
  (* D2: kind-probe the TxInfo before its unwrap; the gate proves it
     under payload alone, so this probe is live on the boolean route. *)
  let tx_unwrap =
    Builder.prim sp Cabol_cps.Cps_ast.PUnConstrData
      [ Builder.var sp txinfo ] tx_pair_k
  in
  let tx_unwrap_checked =
    if d2_checks then
      d2_kind_probe sp supply ~label:"txinfo" ~value:txinfo ~want:0
        ~reject:"AdaBasic Boolean REQUIRE failed" tx_unwrap
    else tx_unwrap
  in
  let tx_decode =
    Builder.letcont sp tx_pair_k [ tx_pair ]
      (Builder.letcont sp tx_tag_k [ tx_tag ]
         (Builder.letcont sp tx_equal_k [ tx_equal ]
            (Builder.if_ sp (Builder.var sp tx_equal)
               (Builder.letcont sp tx_fields_k [ tx_fields ] tx_fields_body
                  (Builder.prim sp Cabol_cps.Cps_ast.PSndPair
                     [ Builder.var sp tx_pair ] tx_fields_k))
               (Builder.error sp "TxInfo constructor tag mismatch"))
            (Builder.prim sp Cabol_cps.Cps_ast.PEq
               [ Builder.var sp tx_tag;
                 Builder.int sp Cabol_kernel.Script_context.Layout.TxInfo.constr_tag ]
               tx_equal_k))
         (Builder.prim sp Cabol_cps.Cps_ast.PFstPair
            [ Builder.var sp tx_pair ] tx_tag_k))
      tx_unwrap_checked
  in
  (* D2: no null proofs here — the discharged purpose gate proves the
     ScriptContext arity first (ctx:arity2 is named at every level), so
     a short script-context list never reaches this walk. *)
  let sc_fields_body =
    checked_field supply span ~shape_label:"ScriptContext"
      ~field_label:"txinfo" ~from_var:sc_fields
      ~expected:
        (Cabol_kernel.Script_context.Layout.ScriptContext.script_info_idx + 1)
      ~index:Cabol_kernel.Script_context.Layout.ScriptContext.txinfo_idx
      ~field_var:txinfo ~d2_checks:false tx_decode
  in
  Builder.letcont sp sc_pair_k [ sc_pair ]
    (Builder.letcont sp sc_tag_k [ sc_tag ]
       (Builder.letcont sp sc_equal_k [ sc_equal ]
          (Builder.if_ sp (Builder.var sp sc_equal)
             (Builder.letcont sp sc_fields_k [ sc_fields ] sc_fields_body
                (Builder.prim sp Cabol_cps.Cps_ast.PSndPair
                   [ Builder.var sp sc_pair ] sc_fields_k))
             (Builder.error sp "ScriptContext constructor tag mismatch"))
          (Builder.prim sp Cabol_cps.Cps_ast.PEq
             [ Builder.var sp sc_tag;
               Builder.int sp
                 Cabol_kernel.Script_context.Layout.ScriptContext.constr_tag ]
             sc_equal_k))
       (Builder.prim sp Cabol_cps.Cps_ast.PFstPair
          [ Builder.var sp sc_pair ] sc_tag_k))
    (Builder.prim sp Cabol_cps.Cps_ast.PUnConstrData
       [ Builder.var sp context_var ] sc_pair_k)


let compile_boolean_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) condition
    require_span accept_span =
  let supply = { next = 0; locations = [] } in
  let context_var = "ctx" in
  let signers_var = fresh supply "signatories" require_span in
  let contains_var = fresh supply "contains" require_span in
  let accept_sp = Runtime.builder_span accept_span in
  (* One shared partial application per keyhash used more than once:
     [shared_const = contains <pkh> signatories]. Allocated after the
     walk binders (first-use order) so every name is fresh and recorded
     for the source map exactly once. *)
  let require_sp = Runtime.builder_span require_span in
  let shared =
    List.filter_map
      (fun (key, pkh, count) ->
        if count >= 2 then
          Some (key, fresh supply "shared_const" require_span, pkh)
        else None)
      (boolean_const_uses [] condition)
  in
  (* D2 (user decision 2026-11-05): the decided kind checks ride the
     level, like the policy's D2 bit. Bound before the Boolean tree so the
     shared [contains] walk can probe element kinds. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  let condition_body =
    lower_boolean supply ~contains_var ~signers_var ~shared condition
      (fun result ->
        Builder.if_ (Runtime.builder_span condition.span) result
          (Builder.halt accept_sp (Builder.unit accept_sp))
          (Builder.error (Runtime.builder_span condition.span)
             "AdaBasic Boolean REQUIRE failed"))
  in
  let with_shared =
    List.fold_right
      (fun (_, shared_var, pkh) body ->
        Builder.let_ require_sp shared_var
          (Builder.app require_sp
             (Builder.var require_sp contains_var)
             [ Builder.value require_sp
                 (Cabol_cps.Cps_ast.VByteString (Bytes.copy pkh));
               Builder.var require_sp signers_var ])
          body)
      shared condition_body
  in
  let checked =
    Builder.let_ (Runtime.builder_span require_span) contains_var
      (contains_function supply require_span ~d2_checks)
      with_shared
  in
  (* Lane 96 r4 (ruling 18 opt-out): with ledger-context off the
     signatories project raw (no envelope checks), the gate proves only
     the purpose tag, and the spent-reference check is dropped. The
     program's own signer-membership checks always stay. *)
  let projected = ledger_projected check_policy in
  let decoded =
    if projected then
      decode_signatories_projected supply require_span ~context_var
        ~signers_var checked
    else decode_signatories supply require_span ~context_var ~signers_var
      ~d2_checks checked
  in
  (* The gate below kind-tests the context and ScriptInfo first, so the
     guard needs no D2 probes here; its reference checks stay as they
     are. *)
  let gated =
    if projected then decoded
    else Basic_spent_ref.guard ~gated:true ~context_var decoded
  in
  let body =
    if projected then
      Cabol_backend.Purpose_gate.gate_term_tag_only
        ~sp:(Runtime.builder_span validator.span) ~context_var
        ~reject:"AdaBasic validator purpose mismatch"
        ~reject_tag:"AdaBasic validator purpose mismatch"
        ~purpose:Cabol_backend.Purpose_gate.Spending ~body:gated
    else
      Cabol_backend.Purpose_gate.gate_term
        ~sp:(Runtime.builder_span validator.span) ~context_var
        ~reject:"AdaBasic validator purpose mismatch"
        ~purpose:Cabol_backend.Purpose_gate.Spending ~body:gated
  in
  let program =
    Builder.program ~name:contract.name ~params:[ context_var ] ~body ()
  in
  let locations = List.rev supply.locations in
  let explicit =
    { Input.loc_map = locations;
      use_locs = locations;
      use_site_names = List.map fst locations;
      output_file }
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span require_span)
      ~explicit ~filename ~source program
  in
  let input =
    { Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = "checked-core-boolean";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs }
  in
  Compile.compile_from_cps ?requested_optimization (backend_config ()) input

let compile_boolean ?check_policy ~output_file ~filename ~source __p1 __p2
    __p3 __p4 __p5 =
  compile_boolean_with ?check_policy ~output_file ~filename ~source __p1 __p2
    __p3 __p4 __p5

type enrolled_leg =
  | Signer of bytes
  | Validity of int
  | Paid of bytes * int

let enrolled_leg (expression : Core.expr) =
  let expression = strip expression in
  match expression.node with
  | Core.Transaction_signed_by { signer } ->
      Option.map (fun pkh -> Signer pkh) (keyhash_literal signer)
  | Core.Signer_present { signer; _ } ->
      Option.map (fun pkh -> Signer pkh) (keyhash_literal signer)
  | Core.Transaction_validity_starts_at_or_after { deadline }
  | Core.Validity_starts_at_or_after { deadline; _ } ->
      Option.map (fun deadline -> Validity deadline) (posix_deadline deadline)
  | Core.Value_paid_to_at_least { beneficiary; minimum } -> (
      match keyhash_literal beneficiary, paid_minimum minimum with
      | Some beneficiary, Some minimum -> Some (Paid (beneficiary, minimum))
      | _ -> None)
  | Core.Sha2_256_equals _ -> None
  | _ -> None

let enrolled_requires (statements : Core.statement list) =
  let rec collect acc = function
    | [] -> Some (List.rev acc)
    | ({ Core.node = Core.Require expression; _ } as statement) :: rest -> (
        match enrolled_leg expression with
        | None -> None
        | Some leg -> collect ((statement, leg) :: acc) rest)
    | _ -> None
  in
  collect [] statements

let accept_arm (statements : Core.statement list) =
  match List.rev statements with
  | { Core.node = Core.Accept; span; _ } :: reversed ->
      Option.map
        (fun requires -> (requires, span))
        (enrolled_requires (List.rev reversed))
  | _ -> None

let reject_only (statements : Core.statement list) =
  match statements with
  | [ { Core.node = Core.Reject message; _ } ] when message <> "" ->
      Some message
  | _ -> None

let if_body (validator : Core.validator) =
  match body_without_script_narrowing validator with
  | Some
      [ ({ Core.node = Core.If (condition, then_body, else_body); _ } as
         statement) ]
    when validator.purpose = Some Core.Spending ->
      Some (statement, condition, then_body, else_body)
  | _ -> None

let enrolled_require_reject = function
  | Signer _ -> "AdaBasic signer REQUIRE failed"
  | Validity _ -> "AdaBasic validity REQUIRE failed"
  | Paid _ -> "AdaBasic paid REQUIRE failed"

let lower_enrolled_leg ~scope ~prefix ~reject ?(d2_checks = false)
    (statement : Core.statement) leg success =
  let role =
    match leg with
    | Signer _ -> "signer"
    | Validity _ -> "validity"
    | Paid _ -> "paid"
  in
  let require_site = site (Printf.sprintf "%s-%s" prefix role) statement.span in
  match leg with
  | Signer pkh ->
      fragment_result statement.span
        (Enrolled.signer_present_d2 ~bounds:Enrolled.bounds ~scope
           ~context_var:"ctx" ~pkh
           ~overflow_site:
             (site (Printf.sprintf "%s-signer-overflow" prefix) statement.span)
           ~overflow_reject:"AdaBasic signatory overflow" ~site:require_site
           ~reject ~d2_checks ~success)
  | Validity deadline ->
      fragment_result statement.span
        (Fragment.validity_starts_at_or_after_d2 ~scope ~context_var:"ctx" ~deadline
           ~site:require_site ~reject ~d2_checks ~success)
  | Paid (beneficiary_credential, minimum) ->
      fragment_result statement.span
        (Enrolled.bounded_value_paid_to_at_least_d2 ~bounds:Enrolled.bounds ~scope
           ~context_var:"ctx" ~beneficiary_credential ~minimum
           ~loop_site:
             (site (Printf.sprintf "%s-paid-loop" prefix) statement.span)
           ~projection_site:
             (site (Printf.sprintf "%s-paid-project" prefix) statement.span)
           ~filter_site:
             (site (Printf.sprintf "%s-paid-filter" prefix) statement.span)
           ~sum_site:(site (Printf.sprintf "%s-paid-sum" prefix) statement.span)
           ~threshold_site:
             (site (Printf.sprintf "%s-paid-threshold" prefix) statement.span)
           ~overflow_site:
             (site (Printf.sprintf "%s-paid-overflow" prefix) statement.span)
           ~reject ~overflow_reject:"AdaBasic output overflow" ~d2_checks
           ~success)

(** GEN-4/GEN-5/GEN-11: compile-time unfold of a finite DAG of
    non-recursive FUNCTION helpers. Substitute parameters for arguments;
    do not evaluate arithmetic. Nested Call ([FUNCTION F] RETURNS [G(…)])
    is unfolded by the recursive walk. A SHA2_256_EQ body whose digest
    argument is 64-hex ASCII (FUNCTION ByteString / CONST) is canonicalized
    to 32 digest bytes so the enrolled hashlock residual can own it.
    Recursion is refused at check; a visiting stack still fail-closes a
    slipped cycle. *)
let function_key name = String.lowercase_ascii name

let find_function functions name =
  let key = function_key name in
  List.find_opt
    (fun (definition : Core.function_definition) ->
      String.equal (function_key definition.signature.name) key)
    functions

let parameter_matches (parameter : Core.function_parameter)
    (binding : Core.binding) =
  binding.kind = Core.Parameter && binding.typ = parameter.typ
  && String.equal binding.declared_name parameter.declared_name
  && binding.span = parameter.span

let map_expr f (expression : Core.expr) =
  let node =
    match expression.node with
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
    | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
    | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
    | Core.Transaction_mints_exactly_one | Core.Transaction_outputs _ ->
        expression.node
    | Core.Signer_present { signers; signer } ->
        Core.Signer_present { signers = f signers; signer = f signer }
    | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
        Core.Validity_starts_at_or_after
          { validity_lower = f validity_lower; deadline = f deadline }
    | Core.Output_paid_to { output; beneficiary } ->
        Core.Output_paid_to { output = f output; beneficiary = f beneficiary }
    | Core.Transaction_signed_by { signer } ->
        Core.Transaction_signed_by { signer = f signer }
    | Core.Transaction_redeemer_message { message } ->
        Core.Transaction_redeemer_message { message = f message }
    | Core.Transaction_authority_spent { tx_id; index } ->
        Core.Transaction_authority_spent { tx_id = f tx_id; index = f index }
    | Core.Transaction_validity_starts_at_or_after { deadline } ->
        Core.Transaction_validity_starts_at_or_after { deadline = f deadline }
    | Core.Transaction_validity_starts_after { deadline } ->
        Core.Transaction_validity_starts_after { deadline = f deadline }
    (* Gap-closure 2026-10-03 lane T-A: the fence bound maps (it may name a
       FUNCTION before the unfold); the projection is a leaf. *)
    | Core.Validity_ends_at_or_before { bound } ->
        Core.Validity_ends_at_or_before { bound = f bound }
    | Core.Validity_ends_before { bound } ->
        Core.Validity_ends_before { bound = f bound }
    | Core.Context_validity_end -> Core.Context_validity_end
    | Core.Context_signers -> Core.Context_signers
    | Core.Context_validity_start -> Core.Context_validity_start
    | Core.Redeemer_constr_tag -> Core.Redeemer_constr_tag
    | Core.Value_paid_to_at_least { beneficiary; minimum } ->
        Core.Value_paid_to_at_least
          { beneficiary = f beneficiary; minimum = f minimum }
    | Core.Sha2_256_equals { preimage; digest } ->
        Core.Sha2_256_equals { preimage = f preimage; digest = f digest }
    | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
        Core.Outputs_pay_asset_at_least
          { beneficiary = f beneficiary; policy = f policy; name = f name;
            bound = f bound }
    | Core.Inputs_pay_asset_at_least { policy; name; bound } ->
        Core.Inputs_pay_asset_at_least
          { policy = f policy; name = f name; bound = f bound }
    | Core.Mints_asset_at_least { policy; name; bound } ->
        Core.Mints_asset_at_least
          { policy = f policy; name = f name; bound = f bound }
    | Core.Mints_asset_exactly { policy; name; quantity } ->
        Core.Mints_asset_exactly
          { policy = f policy; name = f name; quantity = f quantity }
    | Core.Output_paid_any_asset { beneficiary; policy; name } ->
        Core.Output_paid_any_asset
          { beneficiary = f beneficiary; policy = f policy; name = f name }
    | Core.Continuation_datum_int_at_least { party; tag; arity; field; bound }
      ->
        Core.Continuation_datum_int_at_least
          { party = f party; tag; arity; field; bound = f bound }
    | Core.Continuation_datum_bytes_equal { party; tag; arity; field; own } ->
        Core.Continuation_datum_bytes_equal
          { party = f party; tag; arity; field; own = f own }
    | Core.Own_script_credential_eq { credential } ->
        Core.Own_script_credential_eq { credential = f credential }
    | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
        Core.Outputs_pay_asset_at_least_own_script
          { policy = f policy; name = f name; bound = f bound }
    | Core.Output_paid_any_asset_own_script { policy; name } ->
        Core.Output_paid_any_asset_own_script
          { policy = f policy; name = f name }
    | Core.Reward_credential_eq { credential } ->
        Core.Reward_credential_eq { credential = f credential }
    | Core.Reward_pays_to_key { key } -> Core.Reward_pays_to_key { key = f key }
    | Core.Reward_withdrawn_present -> Core.Reward_withdrawn_present
    | Core.Reward_withdrawn_at_least { bound } ->
        Core.Reward_withdrawn_at_least { bound = f bound }
    | Core.Mints_own_asset_at_least { name; bound } ->
        Core.Mints_own_asset_at_least
          { name = f name; bound = f bound }
    | Core.Mints_own_asset_present { name } ->
        Core.Mints_own_asset_present { name = f name }
    | Core.Mints_own_assets_exactly { count } ->
        Core.Mints_own_assets_exactly { count = f count }
    | Core.Cert_at_index { index } -> Core.Cert_at_index { index = f index }
    | Core.Cert_credential_is { credential } ->
        Core.Cert_credential_is { credential = f credential }
    | Core.Voter_is_committee -> Core.Voter_is_committee
    | Core.Voter_is_drep -> Core.Voter_is_drep
    | Core.Voter_is_stake_pool -> Core.Voter_is_stake_pool
    | Core.Voter_credential_is { credential } ->
        Core.Voter_credential_is { credential = f credential }
    | Core.Proposal_deposit_at_least { bound } ->
        Core.Proposal_deposit_at_least { bound = f bound }
    | Core.Proposal_action_is { kind } -> Core.Proposal_action_is { kind }
    | Core.Call (signature, arguments) ->
        Core.Call (signature, List.map f arguments)
    | Core.Field_projection (receiver, field) ->
        Core.Field_projection (f receiver, field)
    | Core.Parenthesized inner -> Core.Parenthesized (f inner)
    | Core.Unary (operator, inner) -> Core.Unary (operator, f inner)
    | Core.Binary (operator, left, right) ->
        Core.Binary (operator, f left, f right)
  in
  { expression with node }

let rec substitute_expr bindings (expression : Core.expr) =
  match expression.node with
  | Core.Name binding -> (
      match
        List.find_map
          (fun (parameter, argument) ->
            if parameter_matches parameter binding then Some argument else None)
          bindings
      with
      | Some argument -> argument
      | None -> map_expr (substitute_expr bindings) expression)
  | _ -> map_expr (substitute_expr bindings) expression

let rec inline_expr ~stack functions (expression : Core.expr) =
  let expression = map_expr (inline_expr ~stack functions) expression in
  match (strip expression).node with
  | Core.Call (signature, arguments) -> (
      let key = function_key signature.name in
      if List.exists (String.equal key) stack then expression
      else
        match find_function functions signature.name with
        | Some definition
          when List.length definition.signature.parameters
               = List.length arguments ->
            let bindings =
              List.combine definition.signature.parameters arguments
            in
            inline_expr ~stack:(key :: stack) functions
              (substitute_expr bindings definition.body)
        | Some _ | None -> expression)
  | Core.Sha2_256_equals { preimage; digest } ->
      { expression with
        node =
          Core.Sha2_256_equals
            { preimage; digest = canonicalize_sha2_digest digest } }
  | _ -> expression

let rec map_statements f statements =
  List.map (map_statement f) statements

and map_statement f (statement : Core.statement) =
  let node =
    match statement.node with
    | Core.Declare _ | Core.Accept | Core.Reject _ -> statement.node
    | Core.Assign (binding, value) -> Core.Assign (binding, f value)
    | Core.Bind (binding, value) -> Core.Bind (binding, f value)
    | Core.If (test, then_body, else_body) ->
        Core.If (f test, map_statements f then_body, map_statements f else_body)
    | Core.Select (scrutinee, cases, default_body) ->
        let cases =
          List.map
            (fun (case : Core.case) ->
              { case with
                pattern = f case.pattern;
                body = map_statements f case.body })
            cases
        in
        let default_body = Option.map (map_statements f) default_body in
        Core.Select (f scrutinee, cases, default_body)
    | Core.For_each (binding, iterable, body) ->
        Core.For_each (binding, f iterable, map_statements f body)
    | Core.Reduce_transaction_outputs reduction ->
        Core.Reduce_transaction_outputs
          { reduction with
            predicate = f reduction.predicate;
            contribution = f reduction.contribution }
    | Core.Require condition -> Core.Require (f condition)
    | Core.With_as (path, typ, body) ->
        Core.With_as (f path, typ, map_statements f body)
    | Core.Match_as (path, arms, default_body) ->
        let arms =
          List.map
            (fun (arm : Core.match_arm) ->
              { arm with body = map_statements f arm.body })
            arms
        in
        Core.Match_as (f path, arms, map_statements f default_body)
  in
  { statement with node }

let inline_validator functions (validator : Core.validator) =
  { validator with
    body = map_statements (inline_expr ~stack:[] functions) validator.body }

let inline_helpers (contract : Core.contract) =
  let functions = contract.functions in
  { contract with
    validators = List.map (inline_validator functions) contract.validators }

let lower_if_body_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) (if_statement : Core.statement) condition
    then_requires accept_span else_message =
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  let* scope =
    fragment_result if_statement.span
      (Fragment.make_scope "adabasic-checked-if")
  in
  let* success =
    fragment_result accept_span
      (Fragment.unit_success ~scope ~site:(site "if-accept" accept_span))
  in
  let* then_fragment =
    List.fold_right
      (fun (index, (statement, leg)) result ->
        let* success = result in
        let prefix =
          if index = 0 then "if-then" else Printf.sprintf "if-then-%d" index
        in
        lower_enrolled_leg ~scope ~prefix ~d2_checks
          ~reject:(enrolled_require_reject leg) statement leg success)
      (List.mapi (fun index item -> (index, item)) then_requires)
      (Ok success)
  in
  let* fragment =
    lower_enrolled_leg ~scope ~prefix:"if-cond" ~reject:else_message
      ~d2_checks if_statement condition then_fragment
  in
  (* Lane 98 (Fable r3 N2, ruling 18): the core IF arm checks the spent
     output reference too. The intent is recorded around the enrolled
     legs and discharged fused into the gate walk (the lane-96 item-2b
     machinery), replacing the outer CONTEXT guard ([~spent_fused]). *)
  let* fragment =
    fragment_result if_statement.span
      (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
         ~site:(site "spent-ref" if_statement.span)
         ~reject:Basic_spent_ref.reject_message ~success:fragment)
  in
  compile_fragment_with ?requested_optimization ~spent_fused:true ~output_file
    ~filename ~source contract validator fragment

let lower_if_body ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 __p6 __p7 =
  lower_if_body_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 __p6 __p7

let same_binding (left : Core.binding) (right : Core.binding) =
  left.kind = right.kind && left.typ = right.typ
  && String.equal left.declared_name right.declared_name
  && left.span = right.span

let normalize_validator_body (validator : Core.validator) =
  let rec literal (expression : Core.expr) =
    match expression.node with
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _ -> true
    | Core.Parenthesized inner -> literal inner
    | Core.Name _ | Core.Signer_present _
    | Core.Validity_starts_at_or_after _ | Core.Output_paid_to _
    | Core.Transaction_signed_by _
    | Core.Transaction_redeemer_message _
    | Core.Transaction_authority_spent _
    | Core.Transaction_mints_exactly_one
    | Core.Transaction_validity_starts_at_or_after _
    | Core.Transaction_validity_starts_after _
    | Core.Context_validity_end | Core.Context_signers
    | Core.Context_validity_start | Core.Redeemer_constr_tag
    | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
    | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
    | Core.Validity_ends_at_or_before _
    | Core.Validity_ends_before _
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
    | Core.Voter_is_committee | Core.Voter_is_drep
    | Core.Voter_is_stake_pool | Core.Voter_credential_is _
    | Core.Proposal_deposit_at_least _ | Core.Proposal_action_is _
    | Core.Transaction_outputs _ | Core.Call _ | Core.Field_projection _
    | Core.Unary _ | Core.Binary _ -> false
  in
  let find_constant
      (constants : (Core.binding * Core.expr) list)
      (binding : Core.binding) =
    List.find_map
      (fun (candidate, value) ->
        if same_binding candidate binding then Some value else None)
      constants
  in
  let rec expression constants (source : Core.expr) =
    let node =
      match source.node with
      | Core.Name binding -> (
          match find_constant constants binding with
          | Some value -> value.Core.node
          | None -> source.node)
      | Core.Signer_present { signers; signer } ->
          Core.Signer_present
            { signers = expression constants signers;
              signer = expression constants signer }
      | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
          Core.Validity_starts_at_or_after
            { validity_lower = expression constants validity_lower;
              deadline = expression constants deadline }
      | Core.Output_paid_to { output; beneficiary } ->
          Core.Output_paid_to
            { output = expression constants output;
              beneficiary = expression constants beneficiary }
      | Core.Transaction_signed_by { signer } ->
          Core.Transaction_signed_by { signer = expression constants signer }
      | Core.Transaction_redeemer_message { message } ->
          Core.Transaction_redeemer_message
            { message = expression constants message }
      | Core.Transaction_authority_spent { tx_id; index } ->
          Core.Transaction_authority_spent
            { tx_id = expression constants tx_id;
              index = expression constants index }
      | Core.Transaction_mints_exactly_one ->
          Core.Transaction_mints_exactly_one
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Core.Transaction_validity_starts_at_or_after
            { deadline = expression constants deadline }
      | Core.Transaction_validity_starts_after { deadline } ->
          Core.Transaction_validity_starts_after
            { deadline = expression constants deadline }
      (* Gap-closure 2026-10-03 lane T-A: a fence bound may name a checked
         CONST; the projection is a leaf. *)
      | Core.Validity_ends_at_or_before { bound } ->
          Core.Validity_ends_at_or_before
            { bound = expression constants bound }
      | Core.Validity_ends_before { bound } ->
          Core.Validity_ends_before { bound = expression constants bound }
      | Core.Context_validity_end -> Core.Context_validity_end
      | Core.Context_signers -> Core.Context_signers
      | Core.Context_validity_start -> Core.Context_validity_start
      | Core.Redeemer_constr_tag -> Core.Redeemer_constr_tag
      | Core.Value_paid_to_at_least { beneficiary; minimum } ->
          Core.Value_paid_to_at_least
            { beneficiary = expression constants beneficiary;
              minimum = expression constants minimum }
      | Core.Sha2_256_equals { preimage; digest } ->
          Core.Sha2_256_equals
            { preimage = expression constants preimage;
              digest = expression constants digest }
      | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
          Core.Outputs_pay_asset_at_least
            { beneficiary = expression constants beneficiary;
              policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Inputs_pay_asset_at_least { policy; name; bound } ->
          Core.Inputs_pay_asset_at_least
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_asset_at_least { policy; name; bound } ->
          Core.Mints_asset_at_least
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_asset_exactly { policy; name; quantity } ->
          Core.Mints_asset_exactly
            { policy = expression constants policy;
              name = expression constants name;
              quantity = expression constants quantity }
      | Core.Output_paid_any_asset { beneficiary; policy; name } ->
          Core.Output_paid_any_asset
            { beneficiary = expression constants beneficiary;
              policy = expression constants policy;
              name = expression constants name }
      | Core.Continuation_datum_int_at_least { party; tag; arity; field; bound }
        ->
          Core.Continuation_datum_int_at_least
            { party = expression constants party; tag; arity; field;
              bound = expression constants bound }
      | Core.Continuation_datum_bytes_equal { party; tag; arity; field; own }
        ->
          Core.Continuation_datum_bytes_equal
            { party = expression constants party; tag; arity; field;
              own = expression constants own }
      | Core.Own_script_credential_eq { credential } ->
          Core.Own_script_credential_eq
            { credential = expression constants credential }
      | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
          Core.Outputs_pay_asset_at_least_own_script
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Output_paid_any_asset_own_script { policy; name } ->
          Core.Output_paid_any_asset_own_script
            { policy = expression constants policy;
              name = expression constants name }
      | Core.Reward_credential_eq { credential } ->
          Core.Reward_credential_eq
            { credential = expression constants credential }
      | Core.Reward_pays_to_key { key } ->
          Core.Reward_pays_to_key { key = expression constants key }
      | Core.Reward_withdrawn_present -> Core.Reward_withdrawn_present
      | Core.Reward_withdrawn_at_least { bound } ->
          Core.Reward_withdrawn_at_least
            { bound = expression constants bound }
      | Core.Mints_own_asset_at_least { name; bound } ->
          Core.Mints_own_asset_at_least
            { name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_own_asset_present { name } ->
          Core.Mints_own_asset_present
            { name = expression constants name }
      | Core.Mints_own_assets_exactly { count } ->
          Core.Mints_own_assets_exactly
            { count = expression constants count }
      | Core.Cert_at_index { index } ->
          Core.Cert_at_index { index = expression constants index }
      | Core.Cert_credential_is { credential } ->
          Core.Cert_credential_is
            { credential = expression constants credential }
      | Core.Voter_is_committee -> Core.Voter_is_committee
      | Core.Voter_is_drep -> Core.Voter_is_drep
      | Core.Voter_is_stake_pool -> Core.Voter_is_stake_pool
      | Core.Voter_credential_is { credential } ->
          Core.Voter_credential_is
            { credential = expression constants credential }
      | Core.Proposal_deposit_at_least { bound } ->
          Core.Proposal_deposit_at_least
            { bound = expression constants bound }
      | Core.Proposal_action_is { kind } ->
          Core.Proposal_action_is { kind }
      | Core.Call (signature, arguments) ->
          Core.Call (signature, List.map (expression constants) arguments)
      | Core.Field_projection (receiver, field) ->
          Core.Field_projection (expression constants receiver, field)
      | Core.Parenthesized inner ->
          Core.Parenthesized (expression constants inner)
      | Core.Unary (operator, inner) ->
          Core.Unary (operator, expression constants inner)
      | Core.Binary (operator, left, right) ->
          Core.Binary
            ( operator,
              expression constants left,
              expression constants right )
      | Core.Int _ | Core.Bool _ | Core.Bytes_literal _
      | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
      | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
      | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
      | Core.Transaction_outputs _ -> source.node
    in
    match source.node, node with
    | Core.Name binding, _ -> (
        match find_constant constants binding with
        | Some value -> value
        | None -> { source with node })
    | _ -> { source with node }
  in
  let rec statement_list constants statements =
    match statements with
    | [] -> ([], constants)
    | (source : Core.statement) :: rest ->
        let keep node constants =
          let tail, constants = statement_list constants rest in
          ({ source with node } :: tail, constants)
        in
        (match source.node with
         | Core.Bind (binding, value) ->
             let value = expression constants value in
             if binding.kind = Core.Const && literal value then
               statement_list ((binding, value) :: constants) rest
             else keep (Core.Bind (binding, value)) constants
         | Core.Assign (binding, value) ->
             keep (Core.Assign (binding, expression constants value)) constants
         | Core.If (test, then_body, else_body) ->
             let then_body, _ = statement_list constants then_body in
             let else_body, _ = statement_list constants else_body in
             keep
               (Core.If
                  (expression constants test, then_body, else_body))
               constants
         | Core.Select (scrutinee, cases, default_body) ->
             let cases =
               List.map
                 (fun (case : Core.case) ->
                   let body, _ = statement_list constants case.body in
                   { case with
                     pattern = expression constants case.pattern;
                     body })
                 cases
             in
             let default_body =
               Option.map
                 (fun body -> fst (statement_list constants body))
                 default_body
             in
             keep
               (Core.Select
                  (expression constants scrutinee, cases, default_body))
               constants
         | Core.For_each (binding, iterable, body) ->
             let body, _ = statement_list constants body in
             keep
               (Core.For_each
                  (binding, expression constants iterable, body))
               constants
         | Core.Reduce_transaction_outputs reduction ->
             keep
               (Core.Reduce_transaction_outputs
                  { reduction with
                    predicate = expression constants reduction.predicate;
                    contribution =
                      expression constants reduction.contribution })
               constants
         | Core.Require condition ->
             keep (Core.Require (expression constants condition)) constants
         | Core.With_as (path, typ, body) ->
             let body, _ = statement_list constants body in
             keep
               (Core.With_as (expression constants path, typ, body))
               constants
         | Core.Match_as (path, arms, default_body) ->
             let arms =
               List.map
                 (fun (arm : Core.match_arm) ->
                   let body, _ = statement_list constants arm.body in
                   { arm with body })
                 arms
             in
             let default_body, _ = statement_list constants default_body in
             keep
               (Core.Match_as
                  (expression constants path, arms, default_body))
               constants
         | Core.Declare _ | Core.Accept | Core.Reject _ ->
             keep source.node constants)
  in
  let body, _ = statement_list [] validator.body in
  { validator with body }

(** Drop literal CONST binds (substituting their values at every use) so
    enrolled REQUIRE+ACCEPT legs are visible. See [normalize_contract]. *)
let normalize_validator (validator : Core.validator) =
  normalize_validator_body validator

(** Lowering entry: CONST is a checking-time binding only; the residual
    routes see the substituted legs. *)
let normalize_contract (contract : Core.contract) =
  { contract with validators = List.map normalize_validator contract.validators }

(** Lane 99 r2 item 2 (ADDENDUM 4 UPDATE: forward routes honour the
    ledger-context class), lane 99 r3 B1 (REVIEW r2 SECURITY): the
    enrolled shapes with a projected lowering. Spending bodies of only
    signer/redeemer-message legs (the FC02 hello-owner shape) project raw
    with a tag-only purpose gate; Minting bodies of authority and
    exact-one-mint legs (the FC04 one-shot shape) keep EVERY leg — the
    authority-spent membership test is the program's own REQUIRE check
    and always stays — and drop only the envelope/payload shape gates.
    Returns the admitted legs; [None] keeps the located refusal below. *)
let projected_enrolled_requirements
    (validator : Core.validator)
    (requirements : (Core.statement * requirement) list) =
  (* Note: [Signer] also exists on the later [enrolled_leg] type, so the
     scrutinee is annotated to pin the [requirement] legs this gate
     classifies. *)
  let is_signer_or_redeemer ((_, req) : Core.statement * requirement) =
    match req with
    | Signer _ | Redeemer_message _ -> true
    | Authority _ | Mints_exactly_one | Sha2_256 _ -> false
  in
  (* Lane 99 r3 B1: a Minting body is admitted when every leg is a
     program check this route lowers (authority-spent membership and the
     exact-one-mint walk) and at least one mint leg is present. A body of
     only Authority legs still refuses: it states no mint and the minting
     route never owned it. *)
  let is_authority_or_mint ((_, req) : Core.statement * requirement) =
    match req with
    | Authority _ | Mints_exactly_one -> true
    | _ -> false
  in
  match validator.purpose with
  | Some Core.Spending
    when validator.context = None && requirements <> []
         && List.for_all is_signer_or_redeemer requirements ->
      Some requirements
  | Some Core.Minting
    when requirements <> []
         && List.for_all is_authority_or_mint requirements
         && has_mints_exactly_one requirements ->
      Some requirements
  | _ -> None

let try_compile_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) =
  let validator = inline_validator contract.functions validator in
  (* Lane 96 r4 (ruling 18 opt-out): with ledger-context off only the
     Boolean signer path lowers here (raw projection, tag-only gate, no
     spent reference). Every other shape falls through to the later
     routes — the general route honours the policy — instead of
     compiling a checked artifact the policy says to drop. *)
  let projected = ledger_projected check_policy in
  (* Lane 98 (Fable r3 N1): with ledger-context off the IF shapes and the
     enrolled REQUIRE shapes outside [projected_enrolled_requirements]
     have no projected lowering, so refuse here naming the class
     ([ABAS-CHECK-ROUTE] at the validator span) instead of falling through
     to the misleading E2401/CTX-CORE refusals of routes that never owned
     these bodies. Datum, redeemer, parameters and the program's own
     REQUIRE checks are unaffected: the refusal names only the unhonoured
     classes. Lane 98 r2 (Fable r1 B1): the CONTEXT purpose-gated ACCEPT
     shape is excepted in the enrolled arm below — the context route owns
     it and honours the opt-out. Lane 99 r2 item 2: the two projected
     enrolled shapes lower below with only the ledger-context class
     dropped. *)
  let check_route_refusal () =
    match Cabol_common.Check_policy.refusal ~route:"core" check_policy with
    | Some message ->
        Lowering_error
          { Syntax.code = "ABAS-CHECK-ROUTE"; span = validator.span; message }
    | None -> Not_applicable
  in
  match if_body validator with
  | Some (if_statement, condition, then_body, else_body) when not projected -> (
      match
        enrolled_leg condition, accept_arm then_body, reject_only else_body
      with
      | Some condition, Some (then_requires, accept_span), Some else_message -> (
          match
            lower_if_body_with ?requested_optimization ~output_file ~filename ~source contract validator
              if_statement condition then_requires accept_span else_message
          with
          | Ok outcome -> Compiled outcome
          | Error error -> Lowering_error error)
      | _ -> Not_applicable)
  | Some (_, condition, then_body, else_body) -> (
      (* Only the IF shapes this route owns ON refuse here; any other
         IF falls through exactly as before (a later route may still
         take it, e.g. the general route under CONTEXT). *)
      match
        enrolled_leg condition, accept_arm then_body,
        reject_only else_body
      with
      | Some _, Some _, Some _ -> check_route_refusal ()
      | _ -> Not_applicable)
  | None -> (
  match boolean_body validator with
  | Some (condition, _keys, require_span, accept_span) ->
      Compiled
        (compile_boolean_with ?requested_optimization ~check_policy ~output_file ~filename ~source contract validator
           condition require_span accept_span)
  | None when projected -> (
      match enrolled_requirement_body validator with
      (* Lane 98 r2 (Fable r1 B1): the CONTEXT purpose-gated ACCEPT shape
         (GEN-7 empty ACCEPT with CONTEXT) is owned by the context route,
         which honours the opt-out — fall through so it reaches that
         route. Every other enrolled shape (no-CONTEXT GEN-5/GEN-6/GEN-7/GEN-11
         and GEN-10 WITH) still refuses here, as BASE did (then with the
         misleading E2401/E2402/CTX-CORE). *)
      | Some ([], _, _) when validator.context <> None -> Not_applicable
      (* Lane 99 r2 item 2 (ADDENDUM 4 UPDATE), lane 99 r3 B1: the two
         projected enrolled shapes (FC02 hello-owner: Spending
         signer/redeemer-message legs; FC04 mint-one-shot: Minting
         authority + exact-one-mint legs) compile with only the
         ledger-context class dropped — raw projection, tag-only purpose
         gate; every user REQUIRE leg stays, including the authority
         spent-input membership test. Every other enrolled shape keeps
         the located refusal here, as BASE did (then E2401/E2402). *)
      | Some (requirements, signer, accept_span) -> (
          match projected_enrolled_requirements validator requirements with
          | Some kept -> (
              match
                lower_requirement_body_with ?requested_optimization
                  ~check_policy ~output_file ~filename ~source contract
                  validator kept signer accept_span
              with
              | Ok outcome -> Compiled outcome
              | Error error -> Lowering_error error)
          | None -> check_route_refusal ())
      | None -> Not_applicable)
  | None -> (
  match enrolled_requirement_body validator with
  | Some (requirements, signer, accept_span) -> (
      match
        lower_requirement_body_with ?requested_optimization ~output_file ~filename ~source contract validator
          requirements signer accept_span
      with
      | Ok outcome -> Compiled outcome
      | Error error -> Lowering_error error)
  | None -> Not_applicable))
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

