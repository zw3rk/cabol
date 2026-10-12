(** Lower PasCard host IR → CPS ([Cps_builder] only; no [TSelect]).

    [Seq] desugars left-hand [Require] / [RequireLovelaceLeq] /
    [RequireValueLeq] into [If]/[Accept]/[Reject] before emit.
    Value checks and constant [Eq]/[Lt]/[Le] fold entirely at lower
    time via [Cabol_kernel.Value] / host int/bool algebra.
    Residual [Eq] between [Var]/[Int] (at least one [Var]) lowers to
    [PEq] via the identity-cont idiom ([TLetCont k [r] (TVar r)
    (TPrimApp (PEq, …, k))]). [Var]/[Let] thread [params] + let-bound
    names (opaque; no select). *)

open Cabol_backend
open Cabol_kernel
open Cabol_cps

type cardano_plan =
  | Scalar of {
      signers : string list;
      deadline : int option;
      paid : (string * int) option;
    }
  | Threshold of { threshold : int; authorized : string list }
  | Always_accept
  | Redeemer of {
      message : string option;
      sha256 : string option;
      signers : string list;
    }
      (** FC02 / FC06: exactly one redeemer leg, optionally conjoined with
          signer membership. Kept apart from [Scalar] because the redeemer
          route composes with signers only -- validity and paid-to are not
          wired to it -- so folding it into [Scalar] would let a source state
          a combination the backend cannot build. *)
  | Minting of { authority : (string * int) option; mints_one : bool }
      (** FC04: a MINTING validator, unlike every other plan here. Kept
          separate because its ScriptInfo purpose differs, so it cannot share
          the Spending gate the others carry. *)
  | Datum_bound of {
      beneficiary : (string * int) option;
          (** (field name, 0-based datum index), decoded as bytes. *)
      deadline : (string * int) option;
          (** (field name, 0-based datum index), decoded as an integer. *)
    }
      (** The vesting operands are read from the V3 spending datum
          ([Constr 0 [B beneficiary; I deadline]]) at run time instead of
          being baked into the artifact, so one compiled script serves every
          agreement. Kept apart from [Scalar] because its legs bind datum
          fields rather than carry literals, and composing a literal leg
          with a bound one is a source error, not a silent re-route. *)
  | Param_bound of {
      signer : string option;
          (** [Some fee] — a PaymentKeyHash script parameter: the required
              signer is the parameter's sidecar value ([unBData] on the
              leading binder). *)
      validity : string option;
          (** [Some deadline] — an Integer script parameter: the validity
              lower bound is the parameter's sidecar value ([unIData]). *)
    }
      (** PAS-26 (residual-closure 2026-10-05): the vesting operands are
          compile-time script parameters (SUB-PARAM-1) — the deployment
          sidecar supplies their values, the compiler substitutes the
          LEADING binders (declaration order, [ctx] last) and emits the
          applied instance, whose hash is the deployment hash. The same
          signer/validity walks as {!Datum_bound} consume the decoded
          values; parameter legs compose with each other only. *)
  | Script_record of {
      purpose : Cabol_kernel.Script_context.purpose;
          (** The declared purpose; on the narrowing surface this is the
              variant [with <ctx>.script as … do] proved — the narrowing
              {e is} the purpose declaration there. *)
      target : Ast.target_version;
          (** The declared [plutus …] target, carried to the backend seam. *)
      redeemer : Ast.script_redeemer;
          (** [Redeemer_ignored] or the binding the source declared; on the
              narrowing surface, the binding a [ctx.redeemer] narrowing
              proved. *)
      signer : bound_operand;
      validity : bound_operand;
      gated : bool;
          (** True iff this is the narrowing surface: the compile route
              then wraps the composition in [declare_purpose] of the
              narrowed variant, so the narrowing itself — not a leg's
              incidental purpose — is the S-02 gate. *)
    }
      (** The script-argument record surface and its m8 narrowing twin:
          the operands of the signer and validity legs are read from the
          script argument (datum projection or the bound redeemer) rather
          than written as literals. Kept apart from [Datum_bound] because
          the binding is the named ScriptContext parameter, the redeemer
          is bound or left unread, and the purpose/target are declared
          facts rather than implied Spending/hardcoded V3. *)

(** Where a leg's operand comes from. At most one signer and one validity
    leg compose in a [Script_record] plan, mirroring the one-predicate-per-
    kind discipline of the legacy plans. *)
and bound_operand =
  | Op_none
  | Op_datum of string * int
      (** (field name, 0-based index) in the record named by
          [params <Name>: ScriptContext of <Record>]. *)
  | Op_datum_subrange of string * int * datum_subrange
      (** Additive: same projection as [Op_datum], plus inclusive Integer
          subrange metadata for the public Data decoder guard. *)
  | Op_datum_record of {
      field : string;
      index : int;
      record_shape : datum_record_shape;
      subrange : datum_subrange option;
    }
      (** A projection resolved from a declared record. The complete record
          shape is retained even when the selected field has no subrange. *)
  | Op_redeemer
      (** The value bound by [redeemer <name>: bytes|int]. *)

and datum_record_shape = {
  record_name : string;
  constr_tag : int;
  field_count : int;
}

(** Inclusive Integer subrange carried on a datum-bound validity operand so
    [Script_record] can emit the public Data decoder guard before policy use. *)
and datum_subrange = {
  lower : Z.t;
  upper : Z.t;
  type_name : string;
  filename : string;
  line : int;
  lower_col_start : int;
  lower_col_end : int;
  upper_col_start : int;
  upper_col_end : int;
  (** Typed field-use site from [Cardano_validity_datum_record] (params /
      narrowing selected [record]), for Source Map v3 pins. *)
  use_filename : string;
  use_line : int;
  use_col_start : int;
  use_col_end : int;
  (** Field count of the params-selected declared record (Constr 0 arity). *)
  record_field_count : int;
}

type lowered_program =
  | Cps of Cabol_cps.Cps_ast.program
  | Cardano of cardano_plan

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("pascard:" ^ name) ()

let mem_name (env : string list) (x : string) : bool =
  List.exists (fun y -> String.equal y x) env

(** Fresh local names for residual prims (reset per [to_cps]). *)
let name_counter = ref 0

let reset_names () = name_counter := 0

let fresh (prefix : string) : string =
  incr name_counter;
  Printf.sprintf "%s_%d" prefix !name_counter

(** Substitute [Var] names in [e] using [subst] (for function inlining). *)
let rec subst_expr (subst : (string * Ast.expr) list) (e : Ast.expr) : Ast.expr =
  match e with
  | Ast.Unit | Ast.Bool _ | Ast.Int _ | Ast.Context_redeemer _ | Ast.Cardano _
    ->
      e
  | Ast.Var x -> (
      match List.assoc_opt x subst with Some e' -> e' | None -> Ast.Var x)
  | Ast.Not inner -> Ast.Not (subst_expr subst inner)
  | Ast.Eq (a, b) -> Ast.Eq (subst_expr subst a, subst_expr subst b)
  | Ast.Ne (a, b) -> Ast.Ne (subst_expr subst a, subst_expr subst b)
  | Ast.Lt (a, b) -> Ast.Lt (subst_expr subst a, subst_expr subst b)
  | Ast.Le (a, b) -> Ast.Le (subst_expr subst a, subst_expr subst b)
  | Ast.Add (a, b) -> Ast.Add (subst_expr subst a, subst_expr subst b)
  | Ast.Call (f, args) ->
      Ast.Call (f, List.map (subst_expr subst) args)
  | Ast.When_arm _ as w -> w
      (** Patterns carry no sub-expressions to substitute. *)

(** Recursively host-fold comparisons / add when both sides constant.
    Residual [Eq]/[Lt]/[Le]/[Add] of [Var]/[Int] kept for CPS prims.
    [Call] is inlined from [funs] then folded.

    Bool residual equality uses integer 0/1 encoding (Plutus [PEq] is
    integer-only); [as_int_residual] coerces [Bool] → [Int 0|1]. *)
let as_int_residual (e : Ast.expr) : Ast.expr option =
  match e with
  | Ast.Int _ | Ast.Var _ -> Some e
  | Ast.Bool b -> Some (Ast.Int (if b then 1 else 0))
  | _ -> None

let rec fold_expr ~(funs : Ast.fun_decl list) (e : Ast.expr) :
    (Ast.expr, string) result =
  match e with
  | Ast.Unit | Ast.Bool _ | Ast.Int _ | Ast.Var _ | Ast.Context_redeemer _ ->
      Ok e
  | Ast.Cardano _ ->
      Error
        "PasCard lower: Cardano membership (SignedBy/…) does not host-fold; \
         it must rewrite to a residual require (if not … then reject / \
         require … / let-bound use)"
  | Ast.Not inner -> (
      match fold_expr ~funs inner with
      | Error msg -> Error msg
      | Ok (Ast.Bool b) -> Ok (Ast.Bool (not b))
      | Ok (Ast.Int n) -> Ok (Ast.Bool (n = 0))
      | Ok (Ast.Not e') -> fold_expr ~funs e'
      | Ok (Ast.Cardano _ as c) -> Ok (Ast.Not c)
      | Ok _ ->
          Error
            "PasCard lower: not requires a Bool/Int (host) or Cardano \
             membership")
  | Ast.When_arm _ ->
      Error
        "PasCard lower: When_arm is a case-arm pattern, not a value (only \
         valid as a [Case] arm pattern)"
  | Ast.Eq (a, b) -> (
      match (fold_expr ~funs a, fold_expr ~funs b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x = y))
      | Ok (Ast.Bool x), Ok (Ast.Bool y) -> Ok (Ast.Bool (x = y))
      | Ok a', Ok b' -> (
          (* Residual PEq is integer: coerce Bool → 0/1 so [let f = true;
             require-eq f true] works under No_fields. *)
          match (as_int_residual a', as_int_residual b') with
          | Some a'', Some b'' -> Ok (Ast.Eq (a'', b''))
          | _ ->
              Error
                "PasCard lower: Eq requires Int/Bool constants (host-fold) or \
                 Var/Int residual (CPS PEq); Unit/opaque not foldable"))
  | Ast.Ne (a, b) -> (
      match (fold_expr ~funs a, fold_expr ~funs b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x <> y))
      | Ok (Ast.Bool x), Ok (Ast.Bool y) -> Ok (Ast.Bool (x <> y))
      | Ok a', Ok b' -> (
          match (as_int_residual a', as_int_residual b') with
          | Some a'', Some b'' -> Ok (Ast.Ne (a'', b''))
          | _ ->
              Error
                "PasCard lower: Ne requires Int/Bool constants (host-fold) or \
                 Var/Int residual"))
  | Ast.Lt (a, b) -> (
      match (fold_expr ~funs a, fold_expr ~funs b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x < y))
      | Ok ((Ast.Int _ | Ast.Var _) as a'),
        Ok ((Ast.Int _ | Ast.Var _) as b') ->
          Ok (Ast.Lt (a', b'))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Lt requires Int constants (host-fold) or \
             Var/Int residual (CPS PLt)")
  | Ast.Le (a, b) -> (
      match (fold_expr ~funs a, fold_expr ~funs b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x <= y))
      | Ok ((Ast.Int _ | Ast.Var _) as a'),
        Ok ((Ast.Int _ | Ast.Var _) as b') ->
          Ok (Ast.Le (a', b'))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Le requires Int constants (host-fold) or \
             Var/Int residual (CPS PLte)")
  | Ast.Add (a, b) -> (
      match (fold_expr ~funs a, fold_expr ~funs b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Int (x + y))
      | Ok ((Ast.Int _ | Ast.Var _) as a'),
        Ok ((Ast.Int _ | Ast.Var _) as b') ->
          Ok (Ast.Add (a', b'))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Add requires Int constants (host-fold) or \
             Var/Int residual (CPS PAdd)")
  | Ast.Call (name, args) -> (
      match
        List.find_opt
          (fun (f : Ast.fun_decl) -> String.equal f.fun_name name)
          funs
      with
      | None ->
          Error
            (Printf.sprintf "PasCard lower: unknown function %S" name)
      | Some f -> (
          if List.length args <> List.length f.fun_params then
            Error
              (Printf.sprintf
                 "PasCard lower: function %S expects %d args, got %d" name
                 (List.length f.fun_params) (List.length args))
          else
            match f.fun_body with
            | Ast.Block _ ->
                Error
                  (Printf.sprintf
                     "PasCard lower: block function %S cannot be used as \
                      expression (use statement call)"
                     name)
            | Ast.Pure body ->
                let subst = List.combine f.fun_params args in
                fold_expr ~funs (subst_expr subst body)))

(** Lower atomic [Int]/[Var] for residual prim operands (already folded). *)
let lower_atomic (env : string list) (sp : Cps_builder.span) (e : Ast.expr) :
    (Cps_ast.term, string) result =
  match e with
  | Ast.Int n -> Ok (Cps_builder.int sp n)
  | Ast.Var x ->
      if mem_name env x then Ok (Cps_builder.var sp x)
      else
        Error
          (Printf.sprintf "PasCard lower: unbound variable %S" x)
  | _ ->
      Error
        "PasCard lower: residual comparison operand must be Int or Var \
         (internal)"

(** Identity-cont residual prim: [TLetCont k [r] (TVar r) (TPrimApp
    (op, [a;b], k))]. *)
let lower_residual_bin (env : string list) (sp : Cps_builder.span)
    ~(op : Cps_ast.primop) ~(tag : string) (a : Ast.expr) (b : Ast.expr) :
    (Cps_ast.term, string) result =
  match (lower_atomic env sp a, lower_atomic env sp b) with
  | Error msg, _ | _, Error msg -> Error msg
  | Ok la, Ok lb ->
      let k = fresh ("pc_" ^ tag ^ "k") in
      let r = fresh ("pc_" ^ tag) in
      Ok
        (Cps_builder.letcont sp k [ r ] (Cps_builder.var sp r)
           (Cps_builder.prim sp op [ la; lb ] k))

let lower_residual_eq env sp a b =
  lower_residual_bin env sp ~op:Cps_ast.PEq ~tag:"eq" a b

let lower_residual_lt env sp a b =
  lower_residual_bin env sp ~op:Cps_ast.PLt ~tag:"lt" a b

let lower_residual_le env sp a b =
  lower_residual_bin env sp ~op:Cps_ast.PLte ~tag:"le" a b

let lower_residual_add env sp a b =
  lower_residual_bin env sp ~op:Cps_ast.PAdd ~tag:"add" a b

let lower_expr ~(funs : Ast.fun_decl list) (env : string list)
    (sp : Cps_builder.span) (e : Ast.expr) : (Cps_ast.term, string) result =
  match fold_expr ~funs e with
  | Error msg -> Error msg
  | Ok Ast.Unit -> Ok (Cps_builder.unit sp)
  | Ok (Ast.Bool b) -> Ok (Cps_builder.bool sp b)
  | Ok (Ast.Int n) -> Ok (Cps_builder.int sp n)
  | Ok (Ast.Var x) ->
      if mem_name env x then Ok (Cps_builder.var sp x)
      else
        Error
          (Printf.sprintf "PasCard lower: unbound variable %S" x)
  | Ok (Ast.Context_redeemer _) ->
      Error "PasCard lower: Context.Redeemer requires the FC05 residual bridge"
  | Ok (Ast.Eq (a, b)) -> lower_residual_eq env sp a b
  | Ok (Ast.Ne _) ->
      (* Residual Ne not a prim: invert at control sites only. *)
      Error
        "PasCard lower: residual Ne only valid under Require/If (internal)"
  | Ok (Ast.Lt (a, b)) -> lower_residual_lt env sp a b
  | Ok (Ast.Le (a, b)) -> lower_residual_le env sp a b
  | Ok (Ast.Add (a, b)) -> lower_residual_add env sp a b
  | Ok (Ast.Call _) ->
      Error "PasCard lower: Call should have been inlined (internal)"
  | Ok (Ast.When_arm _) ->
      Error
        "PasCard lower: When_arm is a case-arm pattern, not a value (internal)"
  | Ok (Ast.Not _) | Ok (Ast.Cardano _) ->
      Error
        "PasCard lower: Cardano membership and residual `not` belong to the \
         require/if rewrite (compile as residual SignedBy), not the scalar \
         host path"

(** Rewrite [Require] so success continues as [success], failure rejects.
    Folds constant [Eq]/[Ne]/[Lt]/[Le] to Bool; residual comparisons become
    [If (…, success, Reject msg)] for CPS [PEq]/[PLt]/[PLte].
    Residual [Ne] becomes [If (Eq, Reject, success)]. *)
let desugar_require ~(funs : Ast.fun_decl list) (e : Ast.expr) (msg : string)
    (success : Ast.stmt) : (Ast.stmt, string) result =
  match fold_expr ~funs e with
  | Error m -> Error m
  | Ok Ast.Unit -> Ok (Ast.Reject "require unit")
  | Ok (Ast.Bool b) -> Ok (Ast.If (Ast.Bool b, success, Ast.Reject msg))
  | Ok (Ast.Int n) ->
      Ok (Ast.If (Ast.Bool (n <> 0), success, Ast.Reject msg))
  | Ok (Ast.Var _) ->
      Error
        "PasCard lower: Require condition must fold to Bool/Int/Unit or \
         residual comparison (Var alone not truthy yet)"
  | Ok (Ast.Eq _ as eq) -> Ok (Ast.If (eq, success, Ast.Reject msg))
  | Ok (Ast.Ne (a, b)) ->
      Ok (Ast.If (Ast.Eq (a, b), Ast.Reject msg, success))
  | Ok (Ast.Lt _ as lt) -> Ok (Ast.If (lt, success, Ast.Reject msg))
  | Ok (Ast.Le _ as le) -> Ok (Ast.If (le, success, Ast.Reject msg))
  | Ok
      ( Ast.Add _ | Ast.Call _ | Ast.When_arm _ | Ast.Context_redeemer _
      | Ast.Not _ | Ast.Cardano _ ) ->
      Error
        "PasCard lower: Require condition did not fold to Bool/Int (Add/Call)"

(** Host-evaluate lovelace leq; success continues as [success]. *)
let desugar_lovelace_leq ~(need : int) ~(have : int) ~(message : string)
    (success : Ast.stmt) : Ast.stmt =
  let need_v =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int need))
  in
  let have_v =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int have))
  in
  if Value.leq need_v have_v then success else Ast.Reject message

(** Build host [Value.t] from lovelace + [(policy, name, amount)] assets. *)
let value_of_fixture ~(lovelace : int)
    ~(assets : (string * string * int) list) : Value.t =
  let base =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace))
  in
  List.fold_left
    (fun v (policy, name, amt) ->
      let ac : Value.asset_class =
        {
          policy = Types.Policy_id.of_string policy;
          name = Types.Token_name.of_string name;
        }
      in
      let qty = Types.Token_amount.of_z (Z.of_int amt) in
      Value.add v (Value.singleton ac qty))
    base assets

(** Host-evaluate multi-asset [Value.leq need have]. *)
let desugar_value_leq ~(need_lovelace : int) ~(have_lovelace : int)
    ~(need_assets : (string * string * int) list)
    ~(have_assets : (string * string * int) list) ~(message : string)
    (success : Ast.stmt) : Ast.stmt =
  let need_v =
    value_of_fixture ~lovelace:need_lovelace ~assets:need_assets
  in
  let have_v =
    value_of_fixture ~lovelace:have_lovelace ~assets:have_assets
  in
  if Value.leq need_v have_v then success else Ast.Reject message

(** Replace terminal [Accept] paths with [cont]; keep [Reject] as-is. *)
let rec continue_after (body : Ast.stmt) (cont : Ast.stmt) : Ast.stmt =
  match body with
  | Ast.Accept -> cont
  | Ast.Reject _ as r -> r
  | Ast.Let (x, e, b) -> Ast.Let (x, e, continue_after b cont)
  | Ast.Seq (a, b) -> Ast.Seq (a, continue_after b cont)
  | Ast.If (c, t, e) ->
      Ast.If (c, continue_after t cont, continue_after e cont)
  | Ast.Require (e, m) -> Ast.Seq (Ast.Require (e, m), cont)
  | Ast.Require_cardano p -> Ast.Seq (Ast.Require_cardano p, cont)
  | Ast.RequireLovelaceLeq r -> Ast.Seq (Ast.RequireLovelaceLeq r, cont)
  | Ast.RequireValueLeq r -> Ast.Seq (Ast.RequireValueLeq r, cont)
  | Ast.Call_stmt (n, a) -> Ast.Seq (Ast.Call_stmt (n, a), cont)
  | Ast.Narrow { nw_subject; nw_claim; nw_body } ->
      Ast.Narrow
        { nw_subject; nw_claim; nw_body = continue_after nw_body cont }
  | Ast.Case { scrut; arms; default } ->
      Ast.Case
        {
          scrut;
          arms =
            List.map
              (fun (p, b) -> (p, continue_after b cont))
              arms;
          default = continue_after default cont;
        }

(** Inline statement [call f args] → param [Let]s + block body. *)
let inline_call_stmt ~(funs : Ast.fun_decl list) (name : string)
    (args : Ast.expr list) : (Ast.stmt, string) result =
  match
    List.find_opt
      (fun (f : Ast.fun_decl) -> String.equal f.fun_name name)
      funs
  with
  | None ->
      Error (Printf.sprintf "PasCard lower: unknown function %S" name)
  | Some f -> (
      if List.length args <> List.length f.fun_params then
        Error
          (Printf.sprintf
             "PasCard lower: function %S expects %d args, got %d" name
             (List.length f.fun_params) (List.length args))
      else
        match f.fun_body with
        | Ast.Pure _ ->
            Error
              (Printf.sprintf
                 "PasCard lower: pure function %S cannot be statement-called \
                  (use let x = call …)"
                 name)
        | Ast.Block body ->
            let rec bind ps es =
              match (ps, es) with
              | [], [] -> body
              | p :: ps', e :: es' -> Ast.Let (p, e, bind ps' es')
              | _ -> body
            in
            Ok (bind f.fun_params args))

(** [fields, i] → CPS that projects field index [i] (0-based) from a Plutus
    [List Data] named [fields_name] into an integer named [dst], continuing as
    [inner]. Walks [i] [PTailList]s then [PHeadList] → [PUnIData]. Each step
    binds a distinct fresh name (residual BE-009 primops). *)
let project_field_int_cps (sp : Cps_builder.span) ~fields_name ~index ~dst
    (inner : Cps_ast.term) : Cps_ast.term =
  let rec walk depth cur_name =
    if depth = index then
      (* cur_name is the list at position [index]; head is the field Data. *)
      let hd_data = fresh ("pf_hd" ^ string_of_int index) in
      Cps_builder.letcont sp ("k_hd" ^ string_of_int index) [ hd_data ]
        (* Data → Integer: head Data → PUnIData → [dst], then [inner]. *)
        (Cps_builder.letcont sp ("k_int" ^ string_of_int index) [ dst ] inner
           (Cps_builder.prim sp Cps_ast.PUnIData
              [ Cps_builder.var sp hd_data ] ("k_int" ^ string_of_int index)))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp cur_name ] ("k_hd" ^ string_of_int index))
    else
      (* Tail the list; recurse at depth+1. *)
      let next_name = fresh ("pf_tl" ^ string_of_int depth) in
      Cps_builder.letcont sp ("k_tl" ^ string_of_int depth) [ next_name ]
        (walk (depth + 1) next_name)
        (Cps_builder.prim sp Cps_ast.PTailList
           [ Cps_builder.var sp cur_name ] ("k_tl" ^ string_of_int depth))
  in
  walk 0 fields_name

(** Lower a [Case] on a variant Constr [Data] scrutinee to residual CPS.

    The scrutinee must be a plain [Var] referring to a program param (the
    applied Constr [Data] blob). The residual lowers as:
{v
scrut → PUnConstrData → pair(tag, fields)
       PFstPair → tag      PSndPair → fields
       (per arm: PEq [tag; pat_tag] → is_arm
                 TIf is_arm (field binds → arm body) next-arm)
       … default
v}
    Tag dispatch + field projection are residual BE-009 primops under
    identity-conts — no host branch selection, no host Data decode. *)
let rec lower_stmt ~(funs : Ast.fun_decl list) (env : string list)
    (sp : Cps_builder.span) (s : Ast.stmt) : (Cps_ast.term, string) result =
  match s with
  | Ast.Accept -> Ok (Cps_builder.halt sp (Cps_builder.unit sp))
  | Ast.Reject msg -> Ok (Cps_builder.error sp msg)
  | Ast.If (cond, then_s, else_s) -> (
      match fold_expr ~funs cond with
      | Error msg -> Error msg
      | Ok (Ast.Ne (a, b)) ->
          (* Invert: [if a <> b then T else E] ≡ [if a = b then E else T]. *)
          lower_stmt ~funs env sp (Ast.If (Ast.Eq (a, b), else_s, then_s))
      | Ok cond' -> (
          match
            ( lower_expr ~funs env sp cond',
              lower_stmt ~funs env sp then_s,
              lower_stmt ~funs env sp else_s )
          with
          | Ok c, Ok t, Ok e -> Ok (Cps_builder.if_ sp c t e)
          | Error msg, _, _ | _, Error msg, _ | _, _, Error msg -> Error msg))
  | Ast.Let (x, e, body) -> (
      (* Bind bool constants as 0/1 so residual [require-eq flag true] → PEq. *)
      match fold_expr ~funs e with
      | Error msg -> Error msg
      | Ok (Ast.Bool b) -> (
          let e_term = Cps_builder.int sp (if b then 1 else 0) in
          match lower_stmt ~funs (x :: env) sp body with
          | Error msg -> Error msg
          | Ok body_term -> Ok (Cps_builder.let_ sp x e_term body_term))
      | Ok e' -> (
          match lower_expr ~funs env sp e' with
          | Error msg -> Error msg
          | Ok e_term -> (
              match lower_stmt ~funs (x :: env) sp body with
              | Error msg -> Error msg
              | Ok body_term -> Ok (Cps_builder.let_ sp x e_term body_term))))
  | Ast.Require (e, msg) -> (
      match desugar_require ~funs e msg Ast.Accept with
      | Error m -> Error m
      | Ok s' -> lower_stmt ~funs env sp s')
  | Ast.Require_cardano _ ->
      Error
        "PasCard lower: canonical Cardano requirements must be lowered as a \
         complete sequence ending in accept"
  | Ast.Narrow _ ->
      Error
        "PasCard lower: narrowing statements belong to the script-argument \
         narrowing surface, which lowers as a residual plan — a scalar \
         program cannot contain one"
  | Ast.Call_stmt (name, args) -> (
      match inline_call_stmt ~funs name args with
      | Error m -> Error m
      | Ok s' -> lower_stmt ~funs env sp s')
  | Ast.Case { scrut; arms; default } ->
      lower_case ~funs env sp ~scrut ~arms ~default
  | Ast.RequireLovelaceLeq { need; have; message } ->
      lower_stmt ~funs env sp
        (desugar_lovelace_leq ~need ~have ~message Ast.Accept)
  | Ast.RequireValueLeq
      { need_lovelace; have_lovelace; need_assets; have_assets; message } ->
      lower_stmt ~funs env sp
        (desugar_value_leq ~need_lovelace ~have_lovelace ~need_assets
           ~have_assets ~message Ast.Accept)
  | Ast.Seq (a, b) -> (
      match a with
      | Ast.Seq (a1, a2) ->
          (* Flatten [and]-chained requires: Seq(Seq(r1,r2), rest). *)
          lower_stmt ~funs env sp (Ast.Seq (a1, Ast.Seq (a2, b)))
      | Ast.Require (e, msg) -> (
          match desugar_require ~funs e msg b with
          | Error m -> Error m
          | Ok s' -> lower_stmt ~funs env sp s')
      | Ast.Require_cardano _ ->
          Error
            "PasCard lower: canonical Cardano requirements cannot be mixed \
             with scalar statements"
      | Ast.RequireLovelaceLeq { need; have; message } ->
          lower_stmt ~funs env sp
            (desugar_lovelace_leq ~need ~have ~message b)
      | Ast.RequireValueLeq
          {
            need_lovelace;
            have_lovelace;
            need_assets;
            have_assets;
            message;
          } ->
          lower_stmt ~funs env sp
            (desugar_value_leq ~need_lovelace ~have_lovelace ~need_assets
               ~have_assets ~message b)
      | Ast.Accept -> lower_stmt ~funs env sp Ast.Accept
      | Ast.Reject m -> lower_stmt ~funs env sp (Ast.Reject m)
      | Ast.Call_stmt (name, args) -> (
          match inline_call_stmt ~funs name args with
          | Error m -> Error m
          | Ok s' -> lower_stmt ~funs env sp (continue_after s' b))
      | Ast.Case { scrut; arms; default } ->
          lower_case ~funs env sp ~scrut
            ~arms:
              (List.map
                 (fun (p, body) -> (p, continue_after body b))
                 arms)
            ~default:(continue_after default b)
      | Ast.If _ | Ast.Let _ | Ast.Narrow _ ->
          Error
            "PasCard lower: Seq left must be Require*|Accept|Reject for now")

(** Lower a [Case] on a variant Constr [Data] scrutinee to residual CPS.

    The scrutinee must be a plain [Var] referring to a program param (the
    applied Constr [Data] blob). The residual lowers as:
{v
scrut → PUnConstrData → pair(tag, fields)
       PFstPair → tag      PSndPair → fields
       (per arm: PEq [tag; pat_tag] → is_arm
                 TIf is_arm (field binds → arm body) next-arm)
       … default
v}
    Tag dispatch + field projection are residual BE-009 primops under
    identity-conts — no host branch selection, no host Data decode. *)
and lower_case ~(funs : Ast.fun_decl list) (env : string list)
    (sp : Cps_builder.span) ~(scrut : Ast.expr)
    ~(arms : (Ast.expr * Ast.stmt) list) ~(default : Ast.stmt) :
    (Cps_ast.term, string) result =
  (* Wirth preserves scalar [Case] nodes for formatter identity, while the
     legacy scalar surface and its established UPLC remain an equality chain.
     Desugar only at lowering; residual [When_arm] cases continue below. *)
  if
    arms <> []
    && List.for_all
         (fun ((pat : Ast.expr), _) ->
           match pat with Ast.Int _ | Ast.Bool _ -> true | _ -> false)
         arms
  then
    let rec nest = function
      | [] -> default
      | (pat, body) :: rest -> Ast.If (Ast.Eq (scrut, pat), body, nest rest)
    in
    lower_stmt ~funs env sp (nest arms)
  else
    (* Scrutinee must lower to a CPS term (the Constr Data Var). *)
    match lower_atomic env sp scrut with
  | Error m -> Error m
  | Ok scrut_term ->
      (* Bind pair = UnConstrData(scrut); tag = FstPair(pair);
         fields = SndPair(pair). Then dispatch arms as nested
         PEq(tag, pat_tag) → TIf (arm body) next. *)
      let pair_name = fresh "pc_pair" in
      let tag_name = fresh "pc_tag" in
      let fields_name = fresh "pc_fields" in
      (* Lower one arm, returning the CPS that runs [PEq(tag, pat)] then
         [TIf] between the arm body and [rest_term]. [rest_term] is the
         else-branch (next arm or default). *)
      let lower_arm ~rest_term (pat, body) =
        let build_eq_arm ~arm_term pat_term =
          let is_arm_name = fresh "pc_is" in
          Cps_builder.letcont sp "k_eq_arm" [ is_arm_name ]
            (Cps_builder.if_ sp
               (Cps_builder.var sp is_arm_name)
               arm_term rest_term)
            (Cps_builder.prim sp Cps_ast.PEq
               [ Cps_builder.var sp tag_name; pat_term ]
               "k_eq_arm")
        in
        match pat with
        | Ast.When_arm { pat_tag; pat_binds; _ } ->
            (* Project field binds from [fields_name], then lower body with
               binds in scope. Field-projection chains thread so each bind's
               [dst] name is in scope for the body. *)
            let env_with_binds =
              List.fold_left (fun e (n, _) -> n :: e) env pat_binds
            in
            (match lower_stmt ~funs env_with_binds sp body with
             | Error m -> Error m
             | Ok body_term ->
                 (* Wrap body in field-projection chains; field 0 projected
                    outermost (runs first). *)
                 let arm_term =
                   List.fold_left
                     (fun acc (name, idx) ->
                       project_field_int_cps sp ~fields_name ~index:idx
                         ~dst:name acc)
                     body_term
                     (List.rev pat_binds)
                 in
                 let k_eq =
                   build_eq_arm ~arm_term
                     (Cps_builder.int sp pat_tag)
                 in
                 Ok k_eq)
        | other -> (
            (* Operand pattern (numeric / Var): legacy host-equality arm. *)
            match fold_expr ~funs other with
            | Error m -> Error m
            | Ok pat_e -> (
                match lower_atomic env sp pat_e with
                | Error m -> Error m
                | Ok pat_term -> (
                    match lower_stmt ~funs env sp body with
                    | Error m -> Error m
                    | Ok body_term ->
                        let k_eq = build_eq_arm ~arm_term:body_term pat_term in
                        Ok k_eq)))
      in
      (* Build the dispatch chain bottom-up: last arm's else → default. *)
      let rec dispatch rev_arms =
        match rev_arms with
        | [] -> lower_stmt ~funs env sp default
        | arm :: rest -> (
            match dispatch rest with
            | Error m -> Error m
            | Ok rest_term -> lower_arm ~rest_term arm)
      in
      (match dispatch (List.rev arms) with
       | Error m -> Error m
       | Ok dispatch_term ->
           (* pair = UnConstrData(scrut); tag = FstPair(pair);
              fields = SndPair(pair); then dispatch. *)
           let k_fields =
             Cps_builder.letcont sp "k_fields" [ fields_name ] dispatch_term
               (Cps_builder.prim sp Cps_ast.PSndPair
                  [ Cps_builder.var sp pair_name ] "k_fields")
           in
           let k_tag =
             Cps_builder.letcont sp "k_tag" [ tag_name ] k_fields
               (Cps_builder.prim sp Cps_ast.PFstPair
                  [ Cps_builder.var sp pair_name ] "k_tag")
           in
           let k_uc =
             Cps_builder.letcont sp "k_uc" [ pair_name ] k_tag
               (Cps_builder.prim sp Cps_ast.PUnConstrData [ scrut_term ] "k_uc")
           in
           Ok k_uc)

(** C01 post-surface host bridge: materialize [redeemer] / [spending_view]
    fields as outer [Let] bindings so body [Require (Eq (Var …, Int …))]
    can residual-lower to [PEq] under [No_fields] (no [TSelect], no Data
    decode).

    Bindings (when metadata present):
    - [redeemer_tag] — [Int] / [Bool] as-is; [Unit] → [Int 0]; [Opaque] skipped
    - [own_ref_index] — [Int] from [spending_view.own_ref.index]
    - [spending_is_stub] — [Int 1] if stub, else [Int 0] (int residual path) *)
let inject_host_metadata (p : Ast.program) (body : Ast.stmt) : Ast.stmt =
  let body =
    match p.redeemer with
    | Some (Ast.Int n) -> Ast.Let ("redeemer_tag", Ast.Int n, body)
    | Some (Ast.Bool b) ->
        (* 0/1 int so residual PEq matches [require-eq redeemer_tag true]. *)
        Ast.Let ("redeemer_tag", Ast.Int (if b then 1 else 0), body)
    | Some Ast.Unit -> Ast.Let ("redeemer_tag", Ast.Int 0, body)
    | Some Ast.Opaque | None -> body
  in
  match p.spending_view with
  | None -> body
  | Some view ->
      let stub_i = if view.is_stub then 1 else 0 in
      let body =
        Ast.Let ("spending_is_stub", Ast.Int stub_i, body)
      in
      Ast.Let ("own_ref_index", Ast.Int view.own_ref.index, body)

let lower_scalar_program (p : Ast.program) :
    (Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "PasCard lower: empty program name"
  else
    let () = reset_names () in
    let sp = span_for p.name in
    (* Bare [Accept] alone with param [ctx]: lower as
       [Let ("_", Var "ctx", Accept)] so the program param is mentioned
       at CPS level (always_accept_ast / surface [accept] fixtures).
       Only when [params] contains ["ctx"]; nested Accept (If/Require
       tails) stays a plain halt. UPLC DCE may still drop a pure unused
       let — structural unused-ctx warnings remain non-fatal. *)
    let body_stmt =
      if mem_name p.params "ctx" then
        match p.body with
        | Ast.Accept -> Ast.Let ("_", Ast.Var "ctx", Ast.Accept)
        | other -> other
      else p.body
    in
    let body_stmt = inject_host_metadata p body_stmt in
    (* PASC-2 definite assignment: every Var use must be assigned on all
       paths (params + Let + inject metadata + function formals). *)
    match Assign.check_program p body_stmt with
    | Error msg -> Error msg
    | Ok () -> (
        match lower_stmt ~funs:p.functions p.params sp body_stmt with
        | Error msg -> Error msg
        | Ok body ->
            (* PAS-26 (SUB-PARAM-1): declared script parameters are the
               LEADING CPS binders, in declaration order, ahead of the
               program's own entry binders ([ctx] stays final). Their names
               are deliberately NOT added to the lower env — the locked
               surface consumes parameters through its parameter legs, and
               a bare reference stays an unbound-name refusal, never a
               literal. With no declaration this list is [] and the program
               binds exactly what it bound before. *)
            let declared_params =
              List.map (fun (prm : Ast.script_param_decl) -> prm.Ast.prm_name)
                p.script_params
            in
            Ok
              (Cps_builder.program ~name:p.name
                 ~params:(declared_params @ p.params)
                 ~body ()))

let rec contains_cardano_expr (e : Ast.expr) : bool =
  match e with
  | Ast.Cardano _ -> true
  | Ast.Not inner -> contains_cardano_expr inner
  | Ast.Eq (a, b)
  | Ast.Ne (a, b)
  | Ast.Lt (a, b)
  | Ast.Le (a, b)
  | Ast.Add (a, b) ->
      contains_cardano_expr a || contains_cardano_expr b
  | Ast.Call (_, args) -> List.exists contains_cardano_expr args
  | Ast.Unit | Ast.Bool _ | Ast.Int _ | Ast.Var _ | Ast.Context_redeemer _
  | Ast.When_arm _ ->
      false

let rec contains_cardano_stmt (s : Ast.stmt) : bool =
  match s with
  | Ast.Require_cardano _ -> true
  | Ast.Require (e, _) -> contains_cardano_expr e
  | Ast.If (c, t, e) ->
      contains_cardano_expr c || contains_cardano_stmt t
      || contains_cardano_stmt e
  | Ast.Seq (a, b) -> contains_cardano_stmt a || contains_cardano_stmt b
  | Ast.Let (_, e, body) ->
      contains_cardano_expr e || contains_cardano_stmt body
  | Ast.Narrow { nw_body; _ } -> contains_cardano_stmt nw_body
  | Ast.Case { scrut; arms; default; _ } ->
      contains_cardano_expr scrut
      || List.exists (fun (_, body) -> contains_cardano_stmt body) arms
      || contains_cardano_stmt default
  | Ast.Call_stmt (_, args) -> List.exists contains_cardano_expr args
  | Ast.Accept | Ast.Reject _ | Ast.RequireLovelaceLeq _ | Ast.RequireValueLeq _
    ->
      false

let first_duplicate xs =
  let rec go seen = function
    | [] -> None
    | x :: rest ->
        if List.mem x seen then Some x else go (x :: seen) rest
  in
  go [] xs

let validate_nonempty_distinct ~(what : string) (names : string list) :
    (unit, string) result =
  if names = [] then
    Error (Printf.sprintf "PasCard lower: %s must be non-empty" what)
  else
    match List.find_opt (fun name -> String.trim name = "") names with
    | Some _ ->
        Error (Printf.sprintf "PasCard lower: %s contains an empty name" what)
    | None -> (
        match first_duplicate names with
        | Some duplicate ->
            Error
              (Printf.sprintf "PasCard lower: %s contains duplicate name %S" what
                duplicate)
        | None -> Ok ())

let add_once_option ~(label : string) (slot : 'a option ref) (value : 'a) :
    (unit, string) result =
  match !slot with
  | Some _ ->
      Error
        (Printf.sprintf
           "PasCard lower: canonical plan allows exactly one %s predicate"
           label)
  | None ->
      slot := Some value;
      Ok ()

let cardano_plan_of_predicates (predicates : Ast.cardano_predicate list) :
    (cardano_plan, string) result =
  let signers = ref [] in
  let deadline : int option ref = ref None in
  let paid : (string * int) option ref = ref None in
  let threshold : int option ref = ref None in
  let authorized : string list option ref = ref None in
  let always_accept = ref false in
  let redeemer_message : string option ref = ref None in
  let redeemer_sha256 : string option ref = ref None in
  let authority : (string * int) option ref = ref None in
  let mints_one = ref false in
  let datum_signer : (string * int) option ref = ref None in
  let datum_deadline : (string * int) option ref = ref None in
  let param_signer : string option ref = ref None in
  let param_validity : string option ref = ref None in
  let rec collect = function
    | [] -> Ok ()
    | Ast.Cardano_signed_by_param { name; _ } :: rest -> (
        (* PAS-26: the required signer is a declared script parameter's
           sidecar value. Names were resolved against the declared list at
           parse; the declared-membership check happens in [lower_program],
           where the program's [script_params] list is in scope. *)
        match add_once_option ~label:"script-parameter signer" param_signer name with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_validity_param { name; _ } :: rest -> (
        match
          add_once_option ~label:"script-parameter validity bound"
            param_validity name
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_always_accept :: rest ->
        always_accept := true;
        collect rest
    | Ast.Cardano_redeemer_message m :: rest -> (
        match add_once_option ~label:"redeemer message" redeemer_message m with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_authority (tx, index) :: rest -> (
        match add_once_option ~label:"authority reference" authority (tx, index) with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_authority_txid { tx_id; index; _ } :: rest -> (
        (* R3 mint wave: the dotted [Context.Tx.AuthoritySpent] leg arrives
           with its TxId already decoded to the 32-byte payload (parse-time
           PASC-P5-E010 law), so the plan slot needs no second decode — the
           backend fragment compares raw bytes either way. *)
        match
          add_once_option ~label:"authority reference" authority (tx_id, index)
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_mints_one :: rest ->
        mints_one := true;
        collect rest
    | Ast.Cardano_redeemer_sha256 h :: rest -> (
        match add_once_option ~label:"redeemer sha256" redeemer_sha256 h with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_signed_by signer :: rest -> (
        match
          validate_nonempty_distinct ~what:"authorized signers"
            (signer :: !signers)
        with
        | Error _ as error -> error
        | Ok () ->
            signers := !signers @ [ signer ];
            collect rest)
    | Ast.Cardano_validity_starts_at_or_after n :: rest -> (
        match add_once_option ~label:"validity lower bound" deadline n with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_value_paid_to_at_least (addr, n) :: rest -> (
        match add_once_option ~label:"paid-to-at-least" paid (addr, n) with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_signer_count_at_least (n, names) :: rest -> (
        match add_once_option ~label:"signer threshold" threshold n with
        | Error _ as error -> error
        | Ok () -> (
            match
              add_once_option ~label:"signer threshold" authorized names
            with
            | Error _ as error -> error
            | Ok () -> collect rest))
    | Ast.Cardano_signed_by_datum (field, index) :: rest -> (
        match
          add_once_option ~label:"datum-bound signer" datum_signer
            (field, index)
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_signed_by_datum_record { field; index; _ } :: rest -> (
        match
          add_once_option ~label:"datum-bound signer" datum_signer
            (field, index)
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | ( Ast.Cardano_signed_by_datum_ref { record; field; _ }
      | Ast.Cardano_validity_datum_ref { record; field; _ } ) :: _ ->
        (* QR route-landing: the locked surface's field read against a
           record imported through [uses]. The positional index is ledger
           ABI the source does not carry, so the read stays fail-closed —
           a declared in-file record lowers instead. *)
        Error
          (Printf.sprintf
             "PasCard lower: locked-surface datum read %s.%s is fail-closed: \
              record %s is imported through the uses clause, not declared in \
              this program, so the field has no positional index here \
              (declare 'type %s record …' in-file to compile)"
             record field record record)
    | Ast.Cardano_validity_datum (field, index) :: rest -> (
        match
          add_once_option ~label:"datum-bound validity lower bound"
            datum_deadline (field, index)
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_validity_datum_record { field; index; _ } :: rest -> (
        match
          add_once_option ~label:"datum-bound validity lower bound"
            datum_deadline (field, index)
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | (Ast.Cardano_signed_by_redeemer | Ast.Cardano_validity_redeemer) :: _ ->
        Error
          "PasCard lower: redeemer-bound requirements route through the \
           script-argument record surface ('params <Name>: ScriptContext …' \
           + 'redeemer <name>: bytes|int'); here they have no binding"
    | ( Ast.Cardano_signed_by_name (name, _)
      | Ast.Cardano_signed_by_name_located { name; _ }
      | Ast.Cardano_validity_name (name, _)
      | Ast.Cardano_validity_name_located { name; _ } )
      :: _ ->
        Error
          (Printf.sprintf
             "PasCard lower: name operand %S escaped the narrowing pass — \
              the parser resolves these against the narrowings' scope \
              before a program leaves the parser"
             name)
  in
  match collect predicates with
  | Error _ as error -> error
  | Ok () when !param_signer <> None || !param_validity <> None ->
      (* PAS-26: parameter legs are their own residual route — the values
         are compile-time sidecar substitutions (SUB-PARAM-1), not runtime
         datum reads, so they compose with each other only. *)
      if
        !signers <> [] || !deadline <> None || !paid <> None
        || !threshold <> None || !authorized <> None || !always_accept
        || !authority <> None || !mints_one || !redeemer_message <> None
        || !redeemer_sha256 <> None || !datum_signer <> None
        || !datum_deadline <> None
      then
        Error
          "PasCard lower: script-parameter requirements compose with each \
           other only (datum-bound, literal signer/validity/paid-to, \
           threshold, redeemer, minting, and always-accept legs are separate \
           residual routes)"
      else
        Ok (Param_bound { signer = !param_signer; validity = !param_validity })
  | Ok () when !datum_signer <> None || !datum_deadline <> None ->
      if !signers <> [] || !deadline <> None || !paid <> None
         || !threshold <> None || !authorized <> None || !always_accept
         || !authority <> None || !mints_one || !redeemer_message <> None
         || !redeemer_sha256 <> None
      then
        Error
          "PasCard lower: datum-bound requirements compose with each other \
           only (literal signer/validity/paid-to, threshold, redeemer, and \
           minting legs are separate residual routes)"
      else
        Ok
          (Datum_bound
             { beneficiary = !datum_signer; deadline = !datum_deadline })
  | Ok () when !authority <> None || !mints_one ->
      if !signers <> [] || !deadline <> None || !paid <> None
         || !threshold <> None || !redeemer_message <> None
         || !redeemer_sha256 <> None || !always_accept
      then
        Error
          "PasCard lower: minting predicates compose with each other only \
           (a minting validator has no Spending datum or signer legs here)"
      else Ok (Minting { authority = !authority; mints_one = !mints_one })
  | Ok () when !redeemer_message <> None || !redeemer_sha256 <> None ->
      if !redeemer_message <> None && !redeemer_sha256 <> None then
        Error
          "PasCard lower: require-tx-redeemer-message and \
           require-tx-redeemer-sha256 cannot be combined"
      else if !deadline <> None || !paid <> None || !threshold <> None
              || !authorized <> None || !always_accept
      then
        Error
          "PasCard lower: redeemer predicates compose with \
           require-tx-signed-by only"
      else
        Ok
          (Redeemer
             { message = !redeemer_message; sha256 = !redeemer_sha256;
               signers = !signers })
  | Ok () when !always_accept ->
      (* "Accept unconditionally" and "accept if these conditions hold" are
         different policies, so combining them is a source error rather than a
         silently ignored predicate. *)
      if !signers <> [] || !deadline <> None || !paid <> None
         || !threshold <> None || !authorized <> None
      then
        Error
          "PasCard lower: require-always-accept cannot be combined with other \
           Cardano predicates"
      else Ok Always_accept
  | Ok () -> (
      match (!threshold, !authorized) with
      | Some n, Some names ->
          if !signers <> [] || !deadline <> None || !paid <> None then
            Error
              "PasCard lower: signer threshold cannot be mixed with scalar \
               signer, validity, or paid-to predicates"
          else if n < 1 || n > List.length names then
            Error
              (Printf.sprintf
                "PasCard lower: signer threshold must satisfy 1 <= N <= M \
                 (got N=%d, M=%d)"
                n (List.length names))
          else (
            match
              validate_nonempty_distinct ~what:"authorized signers" names
            with
            | Error _ as error -> error
            | Ok () -> Ok (Threshold { threshold = n; authorized = names }))
      | None, None ->
          if !signers = [] && !deadline = None && !paid = None then
            Error "PasCard lower: canonical plan has no predicates"
          else
            Ok
              (Scalar
                 { signers = !signers; deadline = !deadline; paid = !paid })
      | _ ->
          Error
            "PasCard lower: signer threshold requires both a threshold and \
            authorized signers")

let canonical_predicates (s : Ast.stmt) :
    (Ast.cardano_predicate list, string) result =
  let rec collect acc = function
    | Ast.Require_cardano _ ->
        Error
        "PasCard lower: canonical Cardano requirements must end with accept"
    | Ast.Seq (Ast.Require_cardano predicate, rest) ->
        collect (predicate :: acc) rest
    | Ast.Narrow { nw_body; _ } ->
        (* A narrowing is its body: the proof it discharges is emitted by
           the compile route (the purpose gate and the datum/redeemer
           walks), not by a predicate here. *)
        collect acc nw_body
    | Ast.Accept ->
        if acc = [] then
          Error
            "PasCard lower: canonical Cardano program needs at least one \
            requirement"
        else Ok (List.rev acc)
    | Ast.Seq _ ->
        Error
          "PasCard lower: canonical Cardano program must be a sequence of \
           requirements ending in accept"
    | _ ->
        Error
          "PasCard lower: canonical Cardano program permits only require \
           predicates followed by accept"
  in
  collect [] s

(** Look up an inclusive subrange for [field] of the params-selected [record]
    through the complete [program.types] table. Never infers the record from
    field+index alone. *)
let subrange_for_record_field (p : Ast.program) ~(record : string)
    ~(field : string) : datum_subrange option =
  let record_info =
    let rec find_record = function
      | [] -> None
      | Ast.Record { name; fields } :: _
        when String.equal name record ->
          Some fields
      | _ :: rest -> find_record rest
    in
    find_record p.types
  in
  match record_info with
  | None -> None
  | Some fields -> (
      let record_field_count = List.length fields in
      match List.assoc_opt field fields with
      | None -> None
      | Some type_name ->
          let rec find_sr = function
            | [] -> None
            | Ast.Subrange
                {
                  name;
                  lower;
                  upper;
                  filename;
                  line;
                  lower_col_start;
                  lower_col_end;
                  upper_col_start;
                  upper_col_end;
                  _;
                }
              :: _
              when String.equal name type_name ->
                Some
                  {
                    lower;
                    upper;
                    type_name = name;
                    filename;
                    line;
                    lower_col_start;
                    lower_col_end;
                    upper_col_start;
                    upper_col_end;
                    use_filename = filename;
                    use_line = line;
                    use_col_start = lower_col_start;
                    use_col_end = upper_col_end;
                    record_field_count;
                  }
            | _ :: rest -> find_sr rest
          in
          find_sr p.types)

(** Resolve the complete declared record shape together with the selected
    field. This is a lowering invariant check, not a second type inference:
    parse/type checking already chose [record], [field], and [index]. *)
let datum_record_shape_for_field (p : Ast.program) ~(record : string)
    ~(field : string) ~(index : int) : (datum_record_shape, string) result =
  let rec find_record = function
    | [] -> None
    | Ast.Record { name; fields } :: _ when String.equal name record ->
        Some fields
    | _ :: rest -> find_record rest
  in
  match find_record p.types with
  | None ->
      Error
        (Printf.sprintf
           "PasCard lower: selected datum record %S is not declared \
            (internal: typing and lower disagree)"
           record)
  | Some fields -> (
      match List.nth_opt fields index with
      | Some (selected, _) when String.equal selected field ->
          Ok
            {
              record_name = record;
              constr_tag = 0;
              field_count = List.length fields;
            }
      | Some (selected, _) ->
          Error
            (Printf.sprintf
               "PasCard lower: datum record %S field %S resolved to index %d, \
                but that index declares %S (internal: typing and lower \
                disagree)"
               record field index selected)
      | None ->
          Error
            (Printf.sprintf
               "PasCard lower: datum record %S field %S has out-of-range \
                index %d for declared arity %d (internal: typing and lower \
                disagree)"
               record field index (List.length fields)))

(** Build the [Script_record] plan from the predicates of a script-argument
    record-surface program. Parse has already located the surface's rules
    (declared target/purpose, ignore marker, no literals); this defends the
    invariants the compile route relies on: only datum- and
    redeemer-bound legs compose, at most one per kind, and a redeemer
    operand agrees with the declared binding's element. *)
let script_record_plan (p : Ast.program)
    (predicates : Ast.cardano_predicate list) : (cardano_plan, string) result
    =
  let signer = ref Op_none in
  let validity = ref Op_none in
  let set_operand ~(label : string) (slot : bound_operand ref)
      (op : bound_operand) : (unit, string) result =
    match !slot with
    | Op_none ->
        slot := op;
        Ok ()
    | Op_datum _ | Op_datum_subrange _ | Op_datum_record _ | Op_redeemer ->
        Error
          (Printf.sprintf
             "PasCard lower: the script-argument record surface allows at \
              most one %s operand"
             label)
  in
  let bound_element () =
    match (p.script_argument : Ast.script_argument option) with
    | Some { redeemer = Ast.Redeemer_bound { element; _ }; _ } -> Some element
    | _ -> None
  in
  let check_redeemer_operand (op : bound_operand) ~(want : Ast.redeemer_element)
      ~(context : string) : (unit, string) result =
    match (op, bound_element ()) with
    | Op_redeemer, Some element when element = want -> Ok ()
    | Op_redeemer, _ ->
        Error
          (Printf.sprintf
             "PasCard lower: %s reads a %s redeemer, but the declared \
              binding does not match (internal: parse and lower disagree)"
             context
             (match want with
              | Ast.Redelem_bytes -> "bytes"
              | Ast.Redelem_int -> "int"))
    | (Op_none | Op_datum _ | Op_datum_subrange _ | Op_datum_record _), _ ->
        Ok ()
  in
  let rec collect = function
    | [] -> Ok ()
    | Ast.Cardano_signed_by_datum (field, index) :: rest -> (
        match set_operand ~label:"signer" signer (Op_datum (field, index)) with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_signed_by_datum_record { field; index; record; _ } :: rest -> (
        match datum_record_shape_for_field p ~record ~field ~index with
        | Error _ as error -> error
        | Ok record_shape -> (
            match
              set_operand ~label:"signer" signer
                (Op_datum_record
                   { field; index; record_shape; subrange = None })
            with
            | Error _ as error -> error
            | Ok () -> collect rest))
    | Ast.Cardano_validity_datum (field, index) :: rest -> (
        match set_operand ~label:"validity" validity (Op_datum (field, index))
        with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_validity_datum_record
        { field; index; record; filename; line; col_start; col_end } :: rest -> (
        match datum_record_shape_for_field p ~record ~field ~index with
        | Error _ as error -> error
        | Ok record_shape ->
            let subrange =
              Option.map
                (fun sr ->
                  {
                    sr with
                    use_filename = filename;
                    use_line = line;
                    use_col_start = col_start;
                    use_col_end = col_end;
                  })
                (subrange_for_record_field p ~record ~field)
            in
            let op =
              Op_datum_record { field; index; record_shape; subrange }
            in
            (match set_operand ~label:"validity" validity op with
             | Error _ as error -> error
             | Ok () -> collect rest))
    | ( Ast.Cardano_signed_by_datum_ref { record; field; _ }
      | Ast.Cardano_validity_datum_ref { record; field; _ } ) :: _ ->
        (* QR route-landing: fail-closed module-imported datum read — see
           the twin arm in [cardano_plan_of_predicates]. *)
        Error
          (Printf.sprintf
             "PasCard lower: locked-surface datum read %s.%s is fail-closed: \
              record %s is imported through the uses clause, not declared in \
              this program, so the field has no positional index here \
              (declare 'type %s record …' in-file to compile)"
             record field record record)
    | Ast.Cardano_signed_by_redeemer :: rest -> (
        match set_operand ~label:"signer" signer Op_redeemer with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | Ast.Cardano_validity_redeemer :: rest -> (
        match set_operand ~label:"validity" validity Op_redeemer with
        | Error _ as error -> error
        | Ok () -> collect rest)
    | other :: _ ->
        Error
          (Printf.sprintf
             "PasCard lower: %s is not a script-argument record requirement \
              (the surface composes Context.Tx.SignedBy and \
              Context.Validity.StartsAtOrAfter operands read from the datum \
              or the bound redeemer only)"
             (Pretty.pp_cardano_predicate other))
  in
  let record_shape = function
    | Op_datum_record { record_shape; _ } -> Some record_shape
    | Op_none | Op_datum _ | Op_datum_subrange _ | Op_redeemer -> None
  in
  let check_record_shapes () =
    match (record_shape !signer, record_shape !validity) with
    | Some left, Some right when left <> right ->
        Error
          (Printf.sprintf
             "PasCard lower: one script-record plan selected incompatible \
              datum records %S and %S (internal: typing and lower disagree)"
             left.record_name right.record_name)
    | _ -> Ok ()
  in
  match collect predicates with
  | Error _ as error -> error
  | Ok () -> (
      match check_record_shapes () with
      | Error _ as error -> error
      | Ok () ->
      match
        check_redeemer_operand !signer ~want:Ast.Redelem_bytes
          ~context:"Context.Tx.SignedBy"
      with
      | Error _ as error -> error
      | Ok () -> (
          match
            check_redeemer_operand !validity ~want:Ast.Redelem_int
              ~context:"Context.Validity.StartsAtOrAfter"
          with
          | Error _ as error -> error
          | Ok () -> (
              match (p.script_argument, p.target, p.purpose) with
              | None, _, _ ->
                  Error
                    "PasCard lower: script-argument record plan without the \
                     binding (internal)"
              | Some binding, target, purpose ->
                  let target =
                    match target with
                    | Some t -> t
                    | None ->
                        (* Parse refuses the record surface without a
                           [plutus …] declaration. *)
                        Ast.Cardano_uplc_v3
                  in
                  let purpose =
                    match purpose with
                    | Some purpose -> purpose
                    | None ->
                        (* Reading the datum implies Spending; parse
                           guarantees nothing else composes without a
                           declared purpose. *)
                        Cabol_kernel.Script_context.Spending
                  in
                  Ok
                    (Script_record
                       {
                         purpose;
                         target;
                         redeemer = binding.redeemer;
                         signer = !signer;
                         validity = !validity;
                         gated = binding.narrowed;
                       }))))

let rec stmt_terminates = function
  | Ast.Accept
  | Ast.Reject _
  | Ast.Require _
  | Ast.RequireLovelaceLeq _
  | Ast.RequireValueLeq _ -> true
  | Ast.If (_, then_s, else_s) ->
      stmt_terminates then_s && stmt_terminates else_s
  | Ast.Let (_, _, body) -> stmt_terminates body
  | Ast.Seq (_, rest) -> stmt_terminates rest
  | Ast.Narrow { nw_body; _ } -> stmt_terminates nw_body
  | Ast.Case { arms; default; _ } ->
      stmt_terminates default
      && List.for_all (fun (_, body) -> stmt_terminates body) arms
  | Ast.Require_cardano _
  | Ast.Call_stmt _ -> false

(** Requirements receive a continuation in [Seq], even though they are
    terminal when lowered on their own. [Case] also receives a continuation
    in every arm/default, so it is terminal only when every path remains a
    [Reject]. [If] and [Let] retain their existing classification because
    scalar lowering still rejects them on the left of [Seq]. *)
let rec case_left_terminates = function
  | Ast.Reject _ -> true
  | Ast.Accept
  | Ast.Require _
  | Ast.Require_cardano _
  | Ast.RequireLovelaceLeq _
  | Ast.RequireValueLeq _
  | Ast.Call_stmt _ -> false
  | Ast.If (_, then_s, else_s) ->
      case_left_terminates then_s && case_left_terminates else_s
  | Ast.Let (_, _, body) -> case_left_terminates body
  | Ast.Seq (_, rest) -> case_left_terminates rest
  | Ast.Narrow { nw_body; _ } -> case_left_terminates nw_body
  | Ast.Case { arms; default; _ } ->
      case_left_terminates default
      && List.for_all (fun (_, body) -> case_left_terminates body) arms

let rec left_terminates = function
  | Ast.Require _
  | Ast.Require_cardano _
  | Ast.RequireLovelaceLeq _
  | Ast.RequireValueLeq _
  | Ast.Call_stmt _ -> false
  | Ast.Seq (_, rest) -> left_terminates rest
  | Ast.Case { arms; default; _ } ->
      case_left_terminates default
      && List.for_all (fun (_, body) -> case_left_terminates body) arms
  | statement -> stmt_terminates statement

let validate_no_unreachable_after_terminal (s : Ast.stmt) :
    (unit, string) result =
  let rec validate = function
    | Ast.Accept
    | Ast.Reject _
    | Ast.Require _
    | Ast.Require_cardano _
    | Ast.RequireLovelaceLeq _
    | Ast.RequireValueLeq _
    | Ast.Call_stmt _ -> Ok ()
    | Ast.If (_, then_s, else_s) -> (
        match validate then_s with
        | Error _ as error -> error
        | Ok () -> validate else_s)
    | Ast.Let (_, _, body) -> validate body
    | Ast.Narrow { nw_body; _ } -> validate nw_body
    | Ast.Case { arms; default; _ } -> (
        match
          List.fold_left
            (fun result (_, body) ->
              match result with Error _ as error -> error | Ok () -> validate body)
            (Ok ()) arms
        with
        | Error _ as error -> error
        | Ok () -> validate default)
    | Ast.Seq (first, rest) -> (
        match validate first with
        | Error _ as error -> error
        | Ok () -> (
            match validate rest with
            | Error _ as error -> error
            | Ok () ->
                if left_terminates first then
                  Error
                    "PasCard lower: unreachable statement follows a terminal \
                     (Seq left)"
                else Ok ()))
  in
  validate s

let lower_program (p : Ast.program) : (lowered_program, string) result =
  let p = { p with Ast.body = Parse_checked.desugar_cardano_bools p.body } in
  match validate_no_unreachable_after_terminal p.body with
  | Error _ as error -> error
  | Ok () ->
      if p.script_argument <> None then
        if p.functions <> [] then
          Error
            "PasCard lower: the script-argument record surface does not \
             support function declarations"
        else
          match canonical_predicates p.body with
          | Error _ as error -> error
          | Ok predicates -> (
              (* Canonical shape already checked: requires ending in accept,
                 so a record-surface body has at least one leg. *)
              match script_record_plan p predicates with
              | Error _ as error -> error
              | Ok plan -> Ok (Cardano plan))
      else if contains_cardano_stmt p.body then
        if p.functions <> [] then
          Error
            "PasCard lower: canonical Cardano programs do not support function \
             declarations"
        else
          match canonical_predicates p.body with
          | Error _ as error -> error
          | Ok predicates -> (
              match cardano_plan_of_predicates predicates with
              | Error _ as error -> error
              | Ok (Param_bound { signer; validity }) ->
                  (* PAS-26: every parameter a leg consumes must be declared
                     on the params line — the declared list is what the
                     sidecar must match exactly (SUB-PARAM-1), so an
                     undeclared name would compile an unsidecar-able
                     artifact. (The parser refuses unknown names already;
                     this is the same law at the lowering edge, where
                     hand-built programs also pass.) *)
                  let declared =
                    List.map (fun (p : Ast.script_param_decl) -> p.Ast.prm_name)
                      p.Ast.script_params
                  in
                  let check = function
                    | None -> Ok ()
                    | Some name ->
                        if List.exists (String.equal name) declared then Ok ()
                        else
                          Error
                            (Printf.sprintf
                               "PasCard lower: parameter leg names %S, which \
                                is not declared on the params line (declared \
                                script parameters: %s)"
                               name
                               (match declared with
                                | [] -> "none"
                                | ds -> String.concat ", " ds))
                  in
                  (match check signer with
                   | Error _ as error -> error
                   | Ok () -> (
                       match check validity with
                       | Error _ as error -> error
                       | Ok () ->
                           if p.Ast.script_params = [] then
                             Error
                               "PasCard lower: parameter legs without a \
                                declared params line (declare 'params ctx: \
                                <Module>.ScriptContext; <name>: <Type>;')"
                           else Ok (Cardano (Param_bound { signer; validity }))))
              | Ok plan -> Ok (Cardano plan))
      else
        match lower_scalar_program p with
        | Error _ as error -> error
        | Ok cps -> Ok (Cps cps)

let to_cps (p : Ast.program) : (Cps_ast.program, string) result =
  match lower_program p with
  | Error _ as error -> error
  | Ok (Cps cps) -> Ok cps
  | Ok (Cardano _) ->
      Error
        "PasCard lower: canonical Cardano program is a residual plan, not CPS"
