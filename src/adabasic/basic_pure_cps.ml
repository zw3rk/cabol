(** EP-ADABASIC M1: context-free Core to CPS lowering, and the R1 route.

    This module lowers the context-free Core subset to CPS: literals,
    CONST/LET/COMPUTE bindings, arithmetic, comparisons, AND/OR/NOT, IF,
    SELECT CASE over discrete values, REQUIRE, ACCEPT, REJECT, inlined
    FUNCTION bodies (inlining runs before lowering), enum indices, the
    pure VALIDITY_STARTS_AT_OR_AFTER comparison, and signer membership
    over the decoded signatories list.

    Anything that reads the ledger raises [Unlowered]: context
    intrinsics, datum/payload/with/match statements, loops, calls left
    over after inlining, and projections. M2 installs the two context
    slots ([signers], [validity_end]) and rewrites context reads to
    bound names, then reuses this driver unchanged; the slots are inert
    in M1 because the checker refuses every context read in R1.

    Division is floor division (Plutus [divideInteger]): CPS [PDiv]
    lowers to the truncating [quotientInteger], so [a / b] lowers to
    [(a - (a MOD b)) / b] with an explicit fail-closed zero check,
    mirroring [Adabasic_canonical_cli.lower_arith]. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Cps = Cabol_cps.Cps_ast
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Runtime = Basic_signer_runtime


type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

exception Unlowered of Syntax.error

let unlowered span message =
  raise (Unlowered { Syntax.code = "ABAS-E2401"; span; message })

module String_map = Map.Make (String)
let key = String.lowercase_ascii

(** Lane 99 r21 (ADDENDUM 13(6)): the R1 always-accept warning. R1 is the
    no-purpose validator whose body reads no ledger context: it compiles
    here (the pure route) to an argument-ignoring artifact. The warning
    fires exactly when the source is unconditionally accepting — no
    [Require] and no [Reject] on any path (through [If] arms and
    [Select] cases), and every bound/tested/scrutinized expression total
    ([expr_total]): then every evaluation reaches [Accept], so the
    script accepts every transaction. A [Require] makes acceptance
    conditional at source level (even a tautology the optimizer may fold
    away at some -O level but not at others), a [Reject] path never
    accepts, and a partial pure expression ([Divide]/[Mod] over a
    non-literal divisor, e.g. a zero parameter) can reject at runtime:
    all three stay silent, as do purposeful validators, which never
    reach this route. *)
let r1_warning_code = "ABAS-W2406"

let r1_warning_text =
  "this script accepts every transaction (no purpose declared)"

(** Totality of a pure expression: literals, names (parameters and checked
    locals are values), total operators, and calls to checked (hence
    non-recursive, ABAS-E2230) FUNCTIONs. [Divide]/[Mod] are total only
    over a non-zero literal divisor (a literal zero is refused at check,
    ABAS-E2278; any other divisor can reject at runtime, e.g. a zero
    parameter). Anything context-reading — and anything unlisted — is
    conservatively non-total: such a body cannot reach a [Compiled]
    outcome here anyway (the driver raises [Unlowered] first). *)
let rec expr_total (functions : Core.expr String_map.t)
    (in_progress : string list) (e : Core.expr) : bool =
  match e.Core.node with
  | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Time _
  | Core.Keyhash _ | Core.Enum_constructor _ ->
      true
  | Core.Name _ -> true
  | Core.Parenthesized inner -> expr_total functions in_progress inner
  | Core.Unary (_, inner) -> expr_total functions in_progress inner
  | Core.Binary (operator, left, right) -> (
      match operator with
      | Core.Divide | Core.Mod ->
          expr_total functions in_progress left
          && expr_total functions in_progress right
          &&
          (match right.Core.node with
          | Core.Int n -> not (Z.equal n Z.zero)
          | _ -> false)
      | _ ->
          expr_total functions in_progress left
          && expr_total functions in_progress right)
  | Core.Call (signature, arguments) ->
      List.for_all (expr_total functions in_progress) arguments
      && (if List.mem signature.Core.name in_progress then false
          else
            match
              String_map.find_opt (key signature.Core.name) functions
            with
            | None -> false
            | Some body ->
                expr_total functions (signature.Core.name :: in_progress)
                  body)
  | Core.Field_projection (inner, _) ->
      expr_total functions in_progress inner
  | _ -> false

let rec statement_accept_only (functions : Core.expr String_map.t)
    (in_progress : string list) (statement : Core.statement) : bool =
  match statement.Core.node with
  | Core.Accept -> true
  | Core.Declare _ -> true
  | Core.Bind (_, value) | Core.Assign (_, value) ->
      expr_total functions in_progress value
  | Core.If (test, then_body, else_body) ->
      expr_total functions in_progress test
      && List.for_all
           (statement_accept_only functions in_progress)
           then_body
      && List.for_all
           (statement_accept_only functions in_progress)
           else_body
  | Core.Select (scrutinee, cases, default_body) ->
      expr_total functions in_progress scrutinee
      && List.for_all
           (fun (case : Core.case) ->
             expr_total functions in_progress case.Core.pattern
             && List.for_all
                  (statement_accept_only functions in_progress)
                  case.Core.body)
           cases
      &&
      (match default_body with
      | None -> true
      | Some body ->
          List.for_all
            (statement_accept_only functions in_progress)
            body)
  | Core.Require _ | Core.Reject _ -> false
  | Core.For_each _ | Core.Reduce_transaction_outputs _ | Core.With_as _
  | Core.Match_as _ ->
      false


type slot =
  | Unassigned
  | Assigned of Cps.var

(* Lane 99 r31 C1: a lazily-read ledger field. The runner inlines that
   read's decode with the use site's continuation, so the decode's fault
   (absent/infinite bound, malformed datum, wrong-shaped redeemer) fires
   only on paths that evaluate the read. The runner closes over the
   already-bound context projections; each run draws fresh names from
   the lowering supply, so repeated uses stay deterministic. *)
type reader = (Cps.var -> Cps.term) -> Cps.term

type env = {
  vars : slot String_map.t;
  (* M2: the decoded TxInfo.signatories LIST value (unlisted from
     Data, every element validated, at most 8); [Signer_present] over
     exactly this var lowers to a membership walk. *)
  signers : Cps.var option;
  (* M2: the decoded validity upper bound as (value, infinite-flag);
     the fence nodes lower against this pair. *)
  validity_end : (Cps.var * Cps.var) option;
  (* Lane 99 r31 C1: per-use decoders for hoisted reads whose fault
     must not fire on paths that skip them (datum fields, validity
     lower bound, redeemer tag/int/bytes views). [Name] consults this
     map only when [vars] has no entry, so a user LET that shadows a
     datum field name keeps ordinary shadowing semantics, and branch
     joins never see these entries. *)
  readers : reader String_map.t;
}

let empty_env =
  { vars = String_map.empty; signers = None; validity_end = None;
    readers = String_map.empty }

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let make_supply () = { next = 0; locations = [] }

let fresh supply label span =
  let name = Printf.sprintf "ep_pure_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  supply.locations <- (name, Runtime.backend_loc span) :: supply.locations;
  name

type info = {
  supply : supply;
  enum_index : string -> string -> int option;
}

let lambda parameter body =
  Cps.TApp
    (Cps.TValue (Cps.VBuiltin "lambda"), [ Cps.TVar parameter; body ])

let fix body =
  Cps.TApp (Cps.TValue (Cps.VBuiltin "fix"), [ body ])

let rec strip (expression : Core.expr) =
  match expression.node with
  | Core.Parenthesized inner -> strip inner
  | _ -> expression

let with_prim info span primop args k =
  let sp = Runtime.builder_span span in
  let k_name = fresh info.supply "op" span in
  let result = fresh info.supply "v" span in
  Builder.letcont sp k_name [ result ]
    (k (Builder.var sp result))
    (Builder.prim sp primop args k_name)

let with_bool_not _info span test k =
  let sp = Runtime.builder_span span in
  Builder.if_ sp test (k (Builder.bool sp false)) (k (Builder.bool sp true))

(* Type-directed equality. Integers (and times and lovelace) compare
   with PEq; byte-likes with PEqualsByteString; booleans by case;
   enums by their indices. Records, lists, outputs and contexts have
   no lowering. *)
let rec lower_equal info env span typ left right k =
  let sp = Runtime.builder_span span in
  match typ with
  | Core.Integer | Core.PosixTime | Core.Lovelace | Core.Enum _ ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              with_prim info span Cps.PEq [ left_value; right_value ] k))
  | Core.Boolean ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              Builder.if_ sp left_value
                (Builder.if_ sp right_value
                   (k (Builder.bool sp true))
                   (k (Builder.bool sp false)))
                (Builder.if_ sp right_value
                   (k (Builder.bool sp false))
                   (k (Builder.bool sp true)))))
  | Core.ByteString | Core.PaymentKeyHash | Core.TxId | Core.Credential ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              with_prim info span Cps.PEqualsByteString
                [ left_value; right_value ] k))
  | _ ->
      unlowered span
        ("equality over " ^ Core.typ_name typ
       ^ " has no supported AdaBasic lowering")

and lower_ordering info env span primop left right swapped k =
  let first, second = if swapped then (right, left) else (left, right) in
  lower_expr info env first (fun first_value ->
      lower_expr info env second (fun second_value ->
          with_prim info span primop [ first_value; second_value ] k))

(* [a / 0] and [a MOD 0] reject with a located error before any
   division-family builtin runs (the check-time ABAS-E2278 catches
   literal-zero divisors; this is the runtime mirror). *)
and lower_zero_checked info env span operator left right k mk =
  let sp = Runtime.builder_span span in
  lower_expr info env left (fun left_value ->
      lower_expr info env right (fun right_value ->
          let k_zero = fresh info.supply "zero" span in
          let is_zero = fresh info.supply "is_zero" span in
          let message =
            Printf.sprintf "AdaBasic %s by zero" operator
          in
          Builder.letcont sp k_zero [ is_zero ]
            (Builder.if_ sp (Builder.var sp is_zero)
               (Builder.error sp message)
               (let k_result = fresh info.supply "res" span in
                let result = fresh info.supply "v" span in
                Builder.letcont sp k_result [ result ]
                  (k (Builder.var sp result))
                  (mk left_value right_value k_result)))
            (Builder.prim sp Cps.PEq
               [ right_value; Builder.integer sp Z.zero ] k_zero)))

and lower_divide info env span left right k =
  (* Floor division from the truncating pieces: (a - a MOD b) / b. *)
  lower_zero_checked info env span "division" left right k
    (fun left_value right_value k_result ->
      let sp = Runtime.builder_span span in
      let k_mod = fresh info.supply "fmod" span in
      let m = fresh info.supply "m" span in
      let k_num = fresh info.supply "num" span in
      let n = fresh info.supply "n" span in
      Builder.letcont sp k_mod [ m ]
        (Builder.letcont sp k_num [ n ]
           (Builder.prim sp Cps.PDiv
              [ Builder.var sp n; right_value ] k_result)
           (Builder.prim sp Cps.PSub
              [ left_value; Builder.var sp m ] k_num))
        (Builder.prim sp Cps.PMod [ left_value; right_value ] k_mod))

(* First-match membership over the decoded signatories list value.
   The list was fully validated when M2 decoded it, so the walk only
   compares. Each element unBData-decodes (trapping fail-closed on a
   malformed element) and compares equal against the needle. *)
and lower_signer_present info _env span signers_var needle k =
  let sp = Runtime.builder_span span in
  let supply = info.supply in
  let self = fresh supply "mem_self" span in
  let xs = fresh supply "mem_xs" span in
  let callback = fresh supply "mem_callback" span in
  let null_k = fresh supply "mem_null_k" span in
  let is_null = fresh supply "mem_is_null" span in
  let head_k = fresh supply "mem_head_k" span in
  let head = fresh supply "mem_head" span in
  let bytes_k = fresh supply "mem_bytes_k" span in
  let head_bytes = fresh supply "mem_head_bytes" span in
  let equal_k = fresh supply "mem_equal_k" span in
  let equal = fresh supply "mem_equal" span in
  let tail_k = fresh supply "mem_tail_k" span in
  let tail = fresh supply "mem_tail" span in
  let walk =
    Builder.letcont sp null_k [ is_null ]
      (Builder.if_ sp (Builder.var sp is_null)
         (Builder.app sp (Builder.var sp callback) [ Builder.bool sp false ])
         (Builder.letcont sp head_k [ head ]
            (Builder.letcont sp bytes_k [ head_bytes ]
               (Builder.letcont sp equal_k [ equal ]
                  (Builder.if_ sp (Builder.var sp equal)
                     (Builder.app sp (Builder.var sp callback)
                        [ Builder.bool sp true ])
                     (Builder.letcont sp tail_k [ tail ]
                        (Builder.app sp (Builder.var sp self)
                           [ Builder.var sp tail; Builder.var sp callback ])
                        (Builder.prim sp Cps.PTailList
                           [ Builder.var sp xs ] tail_k)))
                  (Builder.prim sp Cps.PEqualsByteString
                     [ needle; Builder.var sp head_bytes ] equal_k))
               (Builder.prim sp Cps.PUnBData [ Builder.var sp head ] bytes_k))
            (Builder.prim sp Cps.PHeadList [ Builder.var sp xs ] head_k)))
      (Builder.prim sp Cps.PNullList [ Builder.var sp xs ] null_k)
  in
  let loop = fresh supply "mem_loop" span in
  let result = fresh supply "mem_result" span in
  Builder.let_ sp loop (fix (lambda self (lambda xs (lambda callback walk))))
    (Builder.app sp (Builder.var sp loop)
       [ Builder.var sp signers_var; lambda result (k (Builder.var sp result)) ])

and lower_expr info env (expression : Core.expr) (k : Cps.term -> Cps.term) :
    Cps.term =
  let stripped = strip expression in
  let sp = Runtime.builder_span stripped.span in
  match stripped.node with
  | Core.Int value | Core.Time value -> k (Builder.integer sp value)
  | Core.Bool value -> k (Builder.bool sp value)
  | Core.Bytes_literal bytes | Core.Keyhash bytes ->
      k (Builder.value sp (Cps.VByteString bytes))
  | Core.Enum_constructor constructor -> (
      match
        info.enum_index constructor.Core.enum_name constructor.Core.name
      with
      | Some index -> k (Builder.int sp index)
      | None ->
          unlowered stripped.span
            (Printf.sprintf "enum constructor %s.%s has no declared index"
               constructor.Core.enum_name constructor.Core.name))
  | Core.Name binding -> (
      match String_map.find_opt (key binding.Core.declared_name) env.vars with
      | Some (Assigned var) -> k (Builder.var sp var)
      | Some Unassigned ->
          unlowered stripped.span
            (Printf.sprintf "name %S is not bound to a lowered value"
               binding.Core.declared_name)
      | None -> (
          (* Lane 99 r31 C1: a hoisted ledger read fires only where it
             is used — inline its decode with this use's continuation. *)
          match
            String_map.find_opt
              (key binding.Core.declared_name)
              env.readers
          with
          | Some run -> run (fun value -> k (Builder.var sp value))
          | None ->
              unlowered stripped.span
                (Printf.sprintf "name %S is not bound to a lowered value"
                   binding.Core.declared_name)))
  | Core.Unary (Core.Positive, inner) -> lower_expr info env inner k
  | Core.Unary (Core.Negate, inner) ->
      lower_expr info env inner (fun value ->
          with_prim info stripped.span Cps.PSub
            [ Builder.integer sp Z.zero; value ] k)
  | Core.Unary (Core.Not, inner) ->
      lower_expr info env inner (fun value ->
          with_bool_not info stripped.span value k)
  | Core.Binary (Core.Add, left, right) ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              with_prim info stripped.span Cps.PAdd
                [ left_value; right_value ] k))
  | Core.Binary (Core.Subtract, left, right) ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              with_prim info stripped.span Cps.PSub
                [ left_value; right_value ] k))
  | Core.Binary (Core.Multiply, left, right) ->
      lower_expr info env left (fun left_value ->
          lower_expr info env right (fun right_value ->
              with_prim info stripped.span Cps.PMul
                [ left_value; right_value ] k))
  | Core.Binary (Core.Divide, left, right) ->
      lower_divide info env stripped.span left right k
  | Core.Binary (Core.Mod, left, right) ->
      lower_zero_checked info env stripped.span "modulo" left right k
        (fun left_value right_value k_result ->
          let sp = Runtime.builder_span stripped.span in
          Builder.prim sp Cps.PMod [ left_value; right_value ] k_result)
  | Core.Binary (Core.And, left, right) ->
      lower_expr info env left (fun left_value ->
          Builder.if_ sp left_value
            (lower_expr info env right k)
            (k (Builder.bool sp false)))
  | Core.Binary (Core.Or, left, right) ->
      lower_expr info env left (fun left_value ->
          Builder.if_ sp left_value
            (k (Builder.bool sp true))
            (lower_expr info env right k))
  | Core.Binary (Core.Equal, left, right) ->
      lower_equal info env stripped.span left.Core.typ left right k
  | Core.Binary (Core.Not_equal, left, right) ->
      lower_equal info env stripped.span left.Core.typ left right
        (fun value -> with_bool_not info stripped.span value k)
  | Core.Binary (Core.Less, left, right) ->
      lower_ordering info env stripped.span Cps.PLt left right false k
  | Core.Binary (Core.Less_equal, left, right) ->
      lower_ordering info env stripped.span Cps.PLte left right false k
  | Core.Binary (Core.Greater, left, right) ->
      lower_ordering info env stripped.span Cps.PLt left right true k
  | Core.Binary (Core.Greater_equal, left, right) ->
      lower_ordering info env stripped.span Cps.PLte left right true k
  | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
      (* The pure two-operand form: lower >= deadline. *)
      lower_expr info env deadline (fun deadline_value ->
          lower_expr info env validity_lower (fun lower_value ->
              with_prim info stripped.span Cps.PLte
                [ deadline_value; lower_value ] k))
  | Core.Signer_present { signers; signer } -> (
      let signers_var =
        match (strip signers).node with
        | Core.Name binding -> (
            match
              String_map.find_opt (key binding.Core.declared_name) env.vars
            with
            | Some (Assigned var)
              when env.signers = Some var ->
                Some var
            | _ -> None)
        | _ -> None
      in
      match signers_var with
      | None ->
          unlowered stripped.span
            "IN membership lowers over the decoded signatories list only"
      | Some var ->
          lower_expr info env signer (fun needle ->
              lower_signer_present info env stripped.span var needle k))
  | Core.Validity_ends_at_or_before { bound }
  | Core.Validity_ends_before { bound } -> (
      let strict =
        match stripped.node with
        | Core.Validity_ends_before _ -> true
        | _ -> false
      in
      match env.validity_end with
      | None ->
          unlowered stripped.span
            "a validity-end fence lowers against a decoded context only"
      | Some (value_var, infinite_var) ->
          lower_expr info env bound (fun bound_value ->
              let primop = if strict then Cps.PLt else Cps.PLte in
              Builder.if_ sp (Builder.var sp infinite_var)
                (k (Builder.bool sp false))
                (with_prim info stripped.span primop
                   [ Builder.var sp value_var; bound_value ]
                   (fun held -> Builder.if_ sp held
                       (k (Builder.bool sp true))
                       (k (Builder.bool sp false))))))
  | Core.Parenthesized _ -> assert false
  | Core.Output_paid_to _ | Core.Transaction_signed_by _
  | Core.Transaction_redeemer_message _ | Core.Transaction_authority_spent _
  | Core.Transaction_mints_exactly_one
  | Core.Transaction_validity_starts_at_or_after _
  | Core.Transaction_validity_starts_after _ | Core.Context_validity_end
  | Core.Context_signers | Core.Context_validity_start
  | Core.Redeemer_constr_tag
  (* Lane 89 r2: redeemer/script-field value views read the ledger context;
     the general lowering rewrites them to decoded reader bindings. *)
  | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
  | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
  | Core.Value_paid_to_at_least _ | Core.Sha2_256_equals _
  | Core.Outputs_pay_asset_at_least _ | Core.Inputs_pay_asset_at_least _
  | Core.Mints_asset_at_least _ | Core.Mints_asset_exactly _
  | Core.Output_paid_any_asset _
  | Core.Continuation_datum_int_at_least _
  | Core.Continuation_datum_bytes_equal _ | Core.Own_script_credential_eq _
  | Core.Outputs_pay_asset_at_least_own_script _
  | Core.Output_paid_any_asset_own_script _ | Core.Reward_credential_eq _
  | Core.Reward_pays_to_key _ | Core.Reward_withdrawn_present
  | Core.Reward_withdrawn_at_least _ | Core.Mints_own_asset_at_least _
  | Core.Mints_own_asset_present _ | Core.Mints_own_assets_exactly _
  | Core.Cert_at_index _ | Core.Cert_credential_is _
  | Core.Voter_is_committee | Core.Voter_is_drep | Core.Voter_is_stake_pool
  | Core.Voter_credential_is _ | Core.Proposal_deposit_at_least _
  | Core.Proposal_action_is _ | Core.Transaction_outputs _ | Core.Call _
  | Core.Field_projection _ ->
      unlowered stripped.span
        "this expression reads the ledger context and has no pure lowering"

(* A lowered block: the exit environment, whether control falls
   through, and a transformer awaiting the success continuation.
   Terminal blocks ignore the success term. *)
type lowered = env * bool * (Cps.term -> Cps.term)

let rec lower_block info env (statements : Core.statement list) : lowered =
  match statements with
  | [] -> (env, true, fun success -> success)
  | statement :: rest -> lower_stmt info env statement rest

and lower_stmt info env (statement : Core.statement)
    (rest : Core.statement list) : lowered =
  let span = statement.Core.span in
  let sp = Runtime.builder_span span in
  match statement.Core.node with
  | Core.Declare binding ->
      let env =
        { env with
          vars =
            String_map.add (key binding.Core.declared_name) Unassigned
              env.vars }
      in
      lower_block info env rest
  | Core.Bind (binding, value) | Core.Assign (binding, value) ->
      let var = fresh info.supply "bind" span in
      (* The initializer lowers in the outer environment (a self
         reference is a check-time error, never a lowering). *)
      let bound_env =
        { env with
          vars =
            String_map.add (key binding.Core.declared_name) (Assigned var)
              env.vars }
      in
      let env_after, falls, mk_rest = lower_block info bound_env rest in
      ( env_after,
        falls,
        fun success ->
          lower_expr info env value (fun value_term ->
              Builder.let_ sp var value_term (mk_rest success)) )
  | Core.Require condition ->
      let env_after, falls, mk_rest = lower_block info env rest in
      ( env_after,
        falls,
        fun success ->
          lower_expr info env condition (fun test ->
              Builder.if_ sp test (mk_rest success)
                (Builder.error sp "AdaBasic REQUIRE failed")) )
  | Core.Accept ->
      (env, false, fun _ -> Builder.halt sp (Builder.unit sp))
  | Core.Reject message -> (env, false, fun _ -> Builder.error sp message)
  | Core.If (test, then_body, else_body) ->
      let then_env, then_falls, mk_then = lower_block info env then_body in
      let else_env, else_falls, mk_else = lower_block info env else_body in
      let continuing =
        List.filter_map
          (fun (branch_env, falls) ->
            if falls then Some branch_env else None)
          [ (then_env, then_falls); (else_env, else_falls) ]
      in
      let join_env, join_names = join_envs info span env continuing in
      let env_after, tail_falls, mk_rest = lower_block info join_env rest in
      ( env_after,
        (then_falls || else_falls) && tail_falls,
        fun success ->
          lower_expr info env test (fun test_value ->
              let k_join = fresh info.supply "join" span in
              let join_vars =
                List.map
                  (fun name ->
                    match String_map.find_opt name join_env.vars with
                    | Some (Assigned var) -> var
                    | _ ->
                        unlowered span
                          ("join lost its binder for " ^ name))
                  join_names
              in
              let arm branch_env branch_falls mk_branch =
                if branch_falls then
                  let values =
                    List.map
                      (fun name ->
                        match String_map.find_opt name branch_env.vars with
                        | Some (Assigned var) -> Builder.var sp var
                        | _ ->
                            unlowered span
                              ("branch lost its binder for " ^ name))
                      join_names
                  in
                  mk_branch (Builder.cont_app sp k_join values)
                else mk_branch (Builder.unit sp)
              in
              Builder.letcont sp k_join join_vars (mk_rest success)
                (Builder.if_ sp test_value
                   (arm then_env then_falls mk_then)
                   (arm else_env else_falls mk_else))) )
  | Core.Select (scrutinee, cases, default_body) ->
      let arms =
        List.map
          (fun (case : Core.case) ->
            let branch_env, branch_falls, mk_branch =
              lower_block info env case.Core.body
            in
            (case.Core.pattern, branch_env, branch_falls, mk_branch))
          cases
      in
      let default_env, default_falls, mk_default =
        match default_body with
        | Some body -> lower_block info env body
        | None -> (env, true, fun success -> success)
      in
      let continuing =
        List.filter_map
          (fun (_, branch_env, falls, _) ->
            if falls then Some branch_env else None)
          arms
        @
        if default_falls then [ default_env ] else []
      in
      let join_env, join_names = join_envs info span env continuing in
      let env_after, falls, mk_rest = lower_block info join_env rest in
      let falls =
        falls && (default_body = None || List.exists (fun (_, _, f, _) -> f) arms
                 || default_falls)
      in
      ( env_after,
        falls,
        fun success ->
          let k_join = fresh info.supply "join" span in
          let join_vars =
            List.map
              (fun name ->
                match String_map.find_opt name join_env.vars with
                | Some (Assigned var) -> var
                | _ -> unlowered span ("join lost its binder for " ^ name))
              join_names
          in
          let arm_values branch_env =
            List.map
              (fun name ->
                match String_map.find_opt name branch_env.vars with
                | Some (Assigned var) -> Builder.var sp var
                | _ ->
                    unlowered span ("branch lost its binder for " ^ name))
              join_names
          in
          let arm_success branch_env branch_falls mk_branch =
            if branch_falls then
              mk_branch (Builder.cont_app sp k_join (arm_values branch_env))
            else mk_branch (Builder.unit sp)
          in
          (* Innermost first: the default (or fall-through) is the
             final else. *)
          let otherwise =
            match default_body with
            | Some _ -> arm_success default_env default_falls mk_default
            | None -> Builder.cont_app sp k_join (arm_values env)
          in
          let dispatch =
            List.fold_right
              (fun (pattern, branch_env, branch_falls, mk_branch) otherwise ->
                (* Compare by the scrutinee's type; patterns are
                   literals of that type. *)
                lower_equal info env span scrutinee.Core.typ scrutinee
                  pattern (fun held ->
                    Builder.if_ sp held
                      (arm_success branch_env branch_falls mk_branch)
                      otherwise))
              arms otherwise
          in
          Builder.letcont sp k_join join_vars (mk_rest success) dispatch )
  | Core.For_each _ | Core.Reduce_transaction_outputs _ ->
      unlowered span "loops have no general lowering in this route"
  | Core.With_as _ | Core.Match_as _ ->
      unlowered span
        "context narrowing has no pure lowering (M2 decodes it before this \
         driver runs)"

(* Merge branch-exit environments back into one. A name survives only
   when every continuing branch binds it; branches that bind different
   vars for one name share a fresh join var. Mirrors the checker's
   assigned-set intersection. *)
and join_envs info span pre_env continuing : env * string list =
  match continuing with
  | [] -> (pre_env, [])
  | _ ->
      let names =
        List.fold_left
          (fun names branch_env ->
            String_map.fold
              (fun name _ names -> String_map.add name () names)
              branch_env.vars names)
          String_map.empty continuing
        |> String_map.bindings |> List.map fst
      in
      let join_names = ref [] in
      let vars =
        List.fold_left
          (fun vars name ->
            let bound =
              List.map
                (fun branch_env ->
                  String_map.find_opt name branch_env.vars)
                continuing
            in
            if List.for_all (fun found -> found <> None) bound then
              let assigned =
                List.filter_map
                  (function Some (Assigned var) -> Some var | _ -> None)
                  bound
              in
              let distinct =
                List.sort_uniq String.compare assigned
              in
              match distinct with
              | [] -> vars
              | [ var ] -> String_map.add name (Assigned var) vars
              | _ ->
                  let join_var = fresh info.supply "joinv" span in
                  join_names := name :: !join_names;
                  String_map.add name (Assigned join_var) vars
            else vars)
          pre_env.vars names
      in
      ({ pre_env with vars }, List.rev !join_names)

(* Enum constructor indices, in declaration order. *)
let enum_index_of (contract : Core.contract) enum_name constructor_name =
  let rec find = function
    | [] -> None
    | Core.Enum_declaration declaration :: _rest
      when String.equal (key declaration.Core.enum_name) (key enum_name) ->
        let rec nth index = function
          | [] -> None
          | (constructor : Core.enum_constructor) :: rest ->
              if String.equal (key constructor.Core.name) (key constructor_name)
              then Some index
              else nth (index + 1) rest
        in
        nth 0 declaration.Core.constructors
    | _ :: rest -> find rest
  in
  find contract.Core.type_declarations

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-r1-pure";
    compiler_version = "adabasic-checked-r1-pure";
    deterministic_seed = "adabasic-checked-r1-pure";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

(* The R1 route: no purpose check, no context decode. The program takes
   its declared parameters as leading lambdas (in order) and the
   ignored context last. *)
let try_compile_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) : attempt =
  match validator.Core.purpose with
  | Some _ -> Not_applicable
  | None -> (
      try
        let span = validator.Core.span in
        let supply = make_supply () in
        let info = { supply; enum_index = enum_index_of contract } in
        let param_vars, env =
          List.fold_left
            (fun (vars, env) (binding : Core.binding) ->
              let var = fresh supply "param" binding.Core.span in
              ( vars @ [ var ],
                { env with
                  vars =
                    String_map.add
                      (key binding.Core.declared_name)
                      (Assigned var) env.vars } ))
            ([], empty_env) validator.Core.parameters
        in
        (match validator.Core.context with
        | None -> ()
        | Some _ -> ());
        let _, falls, mk_body = lower_block info env validator.Core.body in
        if falls then
          Lowering_error
            {
              Syntax.code = "ABAS-E2401";
              span = validator.Core.span;
              message =
                "checked R1 validator body falls through (the checker \
                 guarantees termination; this is a lowering defect)";
            }
        else
          let body =
            mk_body (Builder.unit (Runtime.builder_span span))
          in
          let program =
            Builder.program ~name:contract.Core.name
              ~params:(param_vars @ [ "ctx" ])
              ~body ()
          in
          let locations = List.rev supply.locations in
          let explicit =
            {
              Input.loc_map = locations;
              use_locs = locations;
              use_site_names = List.map fst locations;
              output_file;
            }
          in
          let program, locs =
            Runtime.Cps_spans.attach_program
              ~program_loc:(Runtime.Cps_spans.loc_of_span span)
              ~explicit ~filename ~source program
          in
          let input =
            {
              Input.program;
              source_files = [ { path = filename; content = Some source } ];
              field_strategy = Input.No_fields;
              language_id = "adabasic";
              language_version = "checked-r1-pure";
              purpose = None;
              source_map_locs = Some locs;
            }
          in
          let outcome =
            Compile.compile_from_cps ?requested_optimization
              (backend_config ()) input
          in
          (* Lane 99 r21 (ADDENDUM 13(6)): append the located R1 warning —
             artifacts and exit status are untouched (a Warning never
             trips [Diagnostic.has_error]), at every -O level. Appended
             after the backend's own diagnostics so existing
             first-diagnostic pins keep their target. *)
          let functions =
            List.fold_left
              (fun map (definition : Core.function_definition) ->
                String_map.add
                  (key definition.Core.signature.Core.name)
                  definition.Core.body map)
              String_map.empty contract.Core.functions
          in
          if
            List.for_all
              (statement_accept_only functions [])
              validator.Core.body
          then
            let warning =
              Diagnostic.warning ~code:r1_warning_code
                ~message:r1_warning_text
                ~primary:(Runtime.builder_span validator.Core.span)
                ~origin:Diagnostic.Lowering ~language_id:"adabasic" ()
            in
            Compiled
              {
                outcome with
                Compile.diagnostics =
                  outcome.Compile.diagnostics @ [ warning ];
              }
          else Compiled outcome
      with Unlowered error -> Lowering_error error)
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

