(* Karda checked value views — the route that lowers tx[`…] reads.

   The locked surface's context access is the checked view
   tx[`validity;`from]: backtick-keyed, checked at access, rejecting
   malformed bounds. This route gives the same shape to TxInfo value reads
   (the gap-closure WO-VK minimum set):

     tx[`outputs;`lovelace_at("pkh56")]        Scalar Lovelace
     tx[`outputs;`asset_at("pkh56";cs;tn)]     Scalar Integer
     tx[`outputs;`asset(cs;tn)]                Scalar Integer (any output)
     tx[`inputs;`lovelace_at("pkh56")]         Scalar Lovelace
     tx[`inputs;`asset_at("pkh56";cs;tn)]      Scalar Integer
     tx[`mint;`asset(cs;tn)]                   Scalar Integer
     tx[`outputs;`count_at("pkh56")]           Scalar Integer
     tx[`inputs;`count_at("pkh56")]            Scalar Integer

   WO-I-K adds the running script's own identity as a context-derived
   argument — the symbolic `script spelling, sanctioned in party slots
   (outputs/inputs at MY script) and policy-id slots (my own policy's
   token), never as a token name:

     tx[`outputs;`lovelace_at(`script)]        Scalar Lovelace
     tx[`outputs;`asset_at(`script;cs;tn)]     Scalar Integer
     tx[`outputs;`asset(`script;tn)]           Scalar Integer (own policy)
     tx[`mint;`asset(`script;tn)]              Scalar Integer
     tx[`outputs;`count_at(`script)]           Scalar Integer
     … and the same three party views over `inputs.

   Own identity derivation (fail-closed): the ScriptContext's script info
   (field 2) carries the running validator's identity. Spending
   ScriptInfo = Constr 1 [TxOutRef; Maybe Datum]: the own TxOutRef is
   resolved against TxInfo.inputs (a complete, no-cap walk comparing
   TxOutRefs as Data), the resolved output's Address payment credential
   must be the Script credential (Constr 1 [B hash]) — its payload IS the
   running script's hash. Minting ScriptInfo = Constr 0 [CurrencySymbol]:
   the currency symbol is the minting script's own hash. Any other
   ScriptInfo shape, a pubkey credential at the own address, or an own
   reference absent from the inputs is a CEK failure — malformed own
   identity never degrades to a guess. Credential equality at a party is
   TYPED (script-credential tag) and bytewise on the payload (Data
   equality); literal hex parties keep their PubKey-credential reading.

   WO D-K adds the datum-at-script views — the continuation reads of the
   output-datum gap class (GAP-ANALYSIS §1 class 4):

     tx[`outputs;`datum_tag_at("pkh56")]       Scalar Integer (Constr tag)
     tx[`outputs;`datum_field_at("pkh56";      Scalar Integer (declared-
        tag; index; `int)]                                     typed field)

   A datum read consumes the UNIQUE datum-carrying output at the party
   credential — the escrow-ladder continuation.  Script credentials (tag 1)
   and pubkey credentials (tag 0) both carry the hash in the credential's
   first field, so the validator's own continuation output (spelled by its
   script credential — own script's outputs first) and a datum-carrying
   pubkey output (where conventions allow) read identically.  Inline data
   (OutputDatum tag 2) reads directly; a DatumHash (tag 1) resolves through
   TxInfo.datums; NoDatum (tag 0) is not a carrier.  Zero carriers is a
   missing datum, two or more an ambiguous continuation: both reject
   fail-closed at the read — never a silent default.  A resolved datum
   whose Constr tag differs from the declared tag, whose arity is below the
   declared field index, or whose declared-typed field is not an integer,
   likewise fails the read.

   A view is a READ, not a fold exposed to user code: the only attested
   consumption is a require comparison between (arithmetic over) views and
   (arithmetic over) integer bounds — a literal, a name bound to one, or
   WO-M-K `*` / `/` / `mod` arithmetic over literals and integer views
   (>=, the attested strict `>` of KRD-16, or — for the datum views — `=`
   for the exact next state), composed with `&` / `|`. Anything else is a
   located KARD-E2704 refusal.

   Gap-closure T-K adds the validity endpoints to the same idiom:

     tx[`validity;`from]    Scalar Posix_time (finite effective lower bound)
     tx[`validity;`to]      Scalar Posix_time (finite effective upper bound)

   `from` is the documented KRD-06/KRD-09 checked view: closed t→t, open
   t→t+1 ms, infinite/malformed bounds rejected on access. `to` is its
   mirror image: closed t→t ("valid through t"), open t→t−1 ("valid
   before t"). The closure of a finite bound is Constr 0 [] (open) or
   Constr 1 [] (closed). Another tag, a field, or a non-constructor is
   the script error, never an open reading and never a builtin fault.
   The endpoints type as Posix_time and fence against an
   integer bound (a literal, a name bound to one, or constant arithmetic
   over those) in either operand order — `view >= bound` / `view > bound`
   and the upper-fence spellings `bound >= view` / `bound > view` (vodka
   `valid_before(t)` is the strict `bound > view`; the inclusive fence is
   `bound >= view`; KRD-16 keeps the helper's pinned strictness). A fence
   bound may be arithmetic — `deadline * 2 >= tx[`validity;`to]` — but the
   endpoint itself always compares bare: arithmetic over a validity
   endpoint is not a lowerable spelling.

   The infinite-upper-bound corner is fail-closed: a fence demanding a
   finite upper bound (strict or non-strict before-t) is FALSE when the
   interval's upper bound is infinite — never a wall-clock read, never a
   sentinel integer. The same holds for the degenerate NegInf upper
   bound (an empty interval contains no readable endpoint). `from`
   rejects infinite bounds on access instead (TError), exactly the
   documented behavior of the existing validity view. Malformed interval
   structure (wrong tags or arity) fails at the CEK, like every other
   walked view.

   Lowering: the predicate tree fuses into one residual program of ledger
   walks over the ScriptContext (Plutus V3 Data shapes, the same teaching
   ABI the backend fragments walk). The walks are complete fix-point
   traversals — the same no-numeric-cap law as signer membership (KRD-10);
   nothing is truncated. Comparisons short-circuit like the substrate
   fragments (`&` / `|` through letconts): a view walks only where the
   boolean evaluation reaches it, and a REACHED view is then accessed
   whole — malformed ledger structure fails at the CEK
   (unMap/unConstr/unList on the wrong shape): fail-closed, mirroring the
   validity view's rejection of malformed bounds on access. Absent assets
   are quantity 0. The own hash is derived once per require and shared by
   every own-view in the predicate; a predicate with no own-view never
   derives it (view-free failure behavior is unchanged). *)

module S = Syntax
module T = Typed
module I = Array_ir
module C = Cabol_cps.Cps_ast
module H = Cabol_cps.Transform_v3_helpers
module Ctx = Cabol_cps.Transform_context

(* The substrate lookups find the transaction through the CABOL transform
   context. Karda binds the transaction itself, under the default name, so
   the context only has to say that a script context exists. The default
   context means "no purpose, no context" since the explicit-purpose change,
   and every ledger read through it is refused. *)
let ledger_context =
  { Ctx.empty_context with script_purpose = Cabol_common.Ast.Any_purpose }
module P = Cabol_common.Plutus_v3
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Backend_input = Cabol_backend.Backend_input
module Backend_config = Cabol_backend.Backend_config
module Cps_builder = Cabol_backend.Cps_builder

let code_not_comparison = "KARD-E2704"
let code_backend = "KARD-E2706"

(** The linker name the V3 walkers read the TxInfo Data from
    ({!H.find_txinfo_var} on the empty context), bound by {!bind_context}. *)
let txinfo_var = "v3txInfo"

(** The comparison a fused atom lowers to.  [Cmp_ge]/[Cmp_gt] are the
    attested require comparisons (KRD-16's strict-after included);
    [Cmp_eq] is the WO D-K continuation check — the exact next state a
    datum-tag or datum-field view must declare. *)
type cmp = Cmp_ge | Cmp_gt | Cmp_eq

type atom = {
  left : arith;  (* the read side: carries the tx[...] view *)
  cmp : cmp;
  strict : bool;  (* false = >=, true = > *)
  (* true when the source wrote the comparison bound-first — the T-K
     upper-fence spelling `bound OP view` (e.g. `deadline >=
     tx[`validity;`to]`) and the D-K exact-next-state `literal = view`;
     false for the attested `view OP bound`. The comparison is emitted
     exactly as written — never rewritten across the operator. *)
  bound_first : bool;
  right : arith;  (* the computed bound *)
  span : S.span;  (* the comparison's own span *)
}

(** WO-M-K integer-width arithmetic over view-route operands: compile-time
    integer constants ([ALit], from literals and names bound to them —
    folded; every [ALit] is within the host `int` domain — [arith_of]
    refuses out-of-domain literals and [view_atom] refuses folded
    out-of-domain constants), integer-typed tx[...] views ([AView]), and
    `` * `` / `` / `` / `` mod `` over those. `` / `` truncates toward zero
    and `` mod `` keeps the dividend's sign (UPLC ``quotientInteger`` /
    ``remainderInteger``); a runtime zero divisor fails the transaction
    through the guard below — constant zero divisors never reach here
    (typing refuses them). *)
and arith =
  | ALit of Z.t
  | AView of T.resolved_view * S.span
  | AParam of string * S.span
      (** KRD-29: a declared script parameter (its [params:`name] entry) — a
          RUNTIME value, the applied sidecar Data read through unIData at
          emission. Never folded, never a source literal: the deployment
          sidecar substitutes the binder at compile time (SUB-PARAM-1), so
          the same source compiles to different instances per sidecar. A
          sidecar value that is not integer Data fails the read fail-closed
          at the CEK. *)
  | AMul of arith * arith * S.span
  | ADiv of arith * arith * S.span
  | AMod of arith * arith * S.span

type predicate =
  | Atom of atom
  | And of predicate * predicate
  | Or of predicate * predicate

let make_error code span message = Error { T.code; span; message }

let located_of_span ~(path : string) (span : S.span) : Cabol_common.Ast.loc =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

(* ------------------------------------------------------------------ *)
(* Route ownership                                                     *)
(* ------------------------------------------------------------------ *)

let rec expr_mentions_view (expression : S.expr S.located) =
  match expression.S.node with
  | S.Value_view _ -> true
  | S.Array_literal values | S.Generic_each (_, values) ->
      List.exists expr_mentions_view values
  | S.Int_each value
  | S.Credential_each value
  | S.Lovelace_of value
  | S.Sha256_of value
  | S.Reduction (_, value)
  | S.Scan value -> expr_mentions_view value
  | S.Alignment { left; right; on; missing } ->
      expr_mentions_view left || expr_mentions_view right
      || expr_mentions_view on || expr_mentions_view missing
  | S.Membership (l, r)
  | S.Equality_each (l, r)
  | S.Mask_where (l, r)
  | S.Greater_equal (l, r)
  | S.Greater_than (l, r)
  | S.Mul (l, r)
  | S.Div (l, r)
  | S.Mod (l, r)
  | S.Boolean_and (l, r)
  | S.Boolean_or (l, r) -> expr_mentions_view l || expr_mentions_view r
  | S.Lookup (source, key, default) ->
      expr_mentions_view source || expr_mentions_view key
      || Option.fold ~none:false ~some:expr_mentions_view default
  | S.String_literal _ | S.Integer_literal _ | S.Name _ | S.Projection _ ->
      false

(** The route owns programs that use the tx[...] view idiom — by mention,
    not shape, so a malformed view reaches the view diagnostics instead of
    a generic route-miss. *)
let mentions (program : S.program) =
  List.exists
    (fun (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding binding -> expr_mentions_view binding.value
      | S.Require require -> expr_mentions_view require.predicate
      | S.Purpose _ | S.Params _ | S.Require_always_accept _ -> false)
    program

(* ------------------------------------------------------------------ *)
(* Predicate fusion (over the Array IR, bindings resolved)             *)
(* ------------------------------------------------------------------ *)

let let_env (plan : I.plan) =
  List.filter_map
    (fun op ->
      match I.node op with
      | I.Let (name, body) -> Some (name, body)
      | _ -> None)
    (I.operations plan)

let rec resolve env (op : I.operation) =
  match I.node op with
  | I.Reference name -> (
      match List.assoc_opt name env with
      | Some bound -> resolve env bound
      | None -> op)
  | _ -> op

let rec arith_of env (op : I.operation) : (arith, T.error) result =
  match I.node (resolve env op) with
  | I.Constant checked -> (
      match checked.T.form with
      (* Host-domain narrowing law (typed.ml, "outside the host integer
         domain"): constant bounds narrow to host ints at lowering, so a
         literal beyond the host `int` range refuses located — exactly the
         pre-arithmetic route behavior — instead of being emitted at full
         [VInteger] precision. [view_atom] folds further constants through
         [fold_arith] and re-checks the folded leaves, so a constant that
         only overflows through folding (`price * qty`) refuses too. *)
      | T.Checked_integer_literal n when Z.fits_int n -> Ok (ALit n)
      | _ ->
          make_error code_not_comparison (I.span op)
            "a tx[...] view compares against an integer literal (or a name bound to one); this bound is neither")
  | I.Value_view view -> Ok (AView (view, I.span op))
  | I.Param name -> Ok (AParam (name, I.span op))
  | I.Arith (T.Mul, left, right) ->
      (match arith_of env left, arith_of env right with
       | Ok left, Ok right -> Ok (AMul (left, right, I.span op))
       | Error e, _ | _, Error e -> Error e)
  | I.Arith (T.Div, left, right) ->
      (match arith_of env left, arith_of env right with
       | Ok left, Ok right -> Ok (ADiv (left, right, I.span op))
       | Error e, _ | _, Error e -> Error e)
  | I.Arith (T.Mod, left, right) ->
      (match arith_of env left, arith_of env right with
       | Ok left, Ok right -> Ok (AMod (left, right, I.span op))
       | Error e, _ | _, Error e -> Error e)
  | _ ->
      make_error code_not_comparison (I.span op)
        "a tx[...] view bound is an integer literal, a name bound to one, an integer tx[...] view, or `*` / `/` / `mod` arithmetic over those; this operand is none of those"

(** Fold constant arithmetic at fusion time: a bound spelled from literals
    and names bound to literals keeps the residual identical to the
    pre-arithmetic spelling (the constant is a compile-time value, so the
    fold is semantically transparent). Constant zero divisors cannot reach
    here — typing refuses them with KARD-E2031 — so the fold's zero-divisor
    guard is a structural safety net, not a semantic path. *)
let rec fold_arith (a : arith) : arith =
  match a with
  | AMul (x, y, span) -> (
      match fold_arith x, fold_arith y with
      | ALit a, ALit b -> ALit (Z.mul a b)
      | x, y -> AMul (x, y, span))
  | ADiv (x, y, span) -> (
      match fold_arith x, fold_arith y with
      | ALit a, ALit b when Z.sign b <> 0 -> ALit (Z.div a b)
      | x, y -> ADiv (x, y, span))
  | AMod (x, y, span) -> (
      match fold_arith x, fold_arith y with
      | ALit a, ALit b when Z.sign b <> 0 -> ALit (Z.rem a b)
      | x, y -> AMod (x, y, span))
  | leaf -> leaf

let rec arith_mentions_view = function
  | ALit _ -> false
  | AView _ -> true
  | AParam _ -> false
  | AMul (x, y, _) | ADiv (x, y, _) | AMod (x, y, _) ->
      arith_mentions_view x || arith_mentions_view y

(** Every view an arithmetic tree carries, in evaluation order. *)
let rec arith_views (a : arith) : T.resolved_view list =
  match a with
  | ALit _ -> []
  | AView (view, _) -> [ view ]
  | AParam _ -> []
  | AMul (x, y, _) | ADiv (x, y, _) | AMod (x, y, _) ->
      arith_views x @ arith_views y

(** The views whose lowering carries its own failure arms — the T-K
    validity fences (an infinite endpoint is FALSE/[TError], never a value)
    and the D-K datum reads (exactly-one-carrier, tag/arity/type-checked).
    These lower BARE: they sit directly at a comparison operand, never
    inside arithmetic (arithmetic belongs on the bound side). *)
let view_lowers_bare (view : T.resolved_view) =
  match view with
  | T.View_validity_from | T.View_validity_to
  | T.View_datum_tag _ | T.View_datum_field _ ->
      true
  | _ -> false

(** Host-domain check on a FOLDED arithmetic tree. [arith_of] refuses
    out-of-domain literals, but folding can leave the host `int` domain on
    its own — `5000000000000 * 5000000000000` multiplies two in-domain
    literals into a constant that does not fit — and an unfolded constant
    left of a view (`… * tx[…]`) keeps such a folded [ALit] inside a
    tree that still lowers. The same narrowing law as [arith_of] applies:
    refuse located (same KARD-E2704 route refusal), never emit a
    full-precision [VInteger]. *)
let rec domain_refusal (span : S.span) (a : arith) : T.error option =
  match a with
  | ALit n when not (Z.fits_int n) ->
      Some
        { T.code = code_not_comparison;
          span;
          message =
            Printf.sprintf
              "this bound folds to the integer constant %s, which is \
               outside the host integer domain; a view comparison's \
               constant bounds narrow to host ints, so it is refused here"
              (Z.to_string n) }
  | ALit _ | AView _ | AParam _ -> None
  | AMul (x, y, _) | ADiv (x, y, _) | AMod (x, y, _) -> (
      match domain_refusal span x with
      | Some _ as refusal -> refusal
      | None -> domain_refusal span y)

let rec fuse env (op : I.operation) : (predicate, T.error) result =
  match I.node (resolve env op) with
  | I.Boolean_and (left, right) ->
      (match fuse env left, fuse env right with
       | Ok a, Ok b -> Ok (And (a, b))
       | Error e, _ | _, Error e -> Error e)
  | I.Boolean_or (left, right) ->
      (match fuse env left, fuse env right with
       | Ok a, Ok b -> Ok (Or (a, b))
       | Error e, _ | _, Error e -> Error e)
  | I.Greater_equal (l, r) -> view_atom env op l r Cmp_ge
  | I.Greater_than (l, r) -> view_atom env op l r Cmp_gt
  | I.Equality (l, r) -> view_atom env op l r Cmp_eq
  | _ ->
      make_error code_not_comparison (I.span op)
        "a tx[...] view is a read: consume it in require as `tx[...] >= literal` (or the attested strict `>`, or — for the datum views — `= literal` for the exact next state, composed with `&` / `|`); this predicate is not a view comparison"

and view_atom env op l r cmp =
  let l = resolve env l and r = resolve env r in
  let direct_view o = match I.node o with I.Value_view v -> Some v | _ -> None in
  let view_on_left_message =
    make_error code_not_comparison (I.span op)
      "a tx[...] view comparison is `tx[...] >= literal` (view on the left, integer literal on the right)"
  in
  let both_sides_view_message =
    make_error code_not_comparison (I.span op)
      "a tx[...] view comparison takes the view on one side and an integer literal on the other"
  in
  (* Fold both sides, then host-domain-check both: literals refuse
     out-of-domain in [arith_of] at their own span, and folding can leave
     the host `int` domain on its own (`5000000000000 * 5000000000000`) —
     either side's folded constants refuse located here, at the
     comparison's span, never a full-precision emission. *)
  let finish ~bound_first left right =
    let left = fold_arith left and right = fold_arith right in
    match domain_refusal (I.span op) left with
    | Some error -> Error error
    | None -> (
        match domain_refusal (I.span op) right with
        | Some error -> Error error
        | None ->
            Ok (Atom { left; cmp; strict = (cmp = Cmp_gt); bound_first;
                       right; span = I.span op }))
  in
  match direct_view r with
  | Some view -> (
      (* Bound-first spellings (the merge-order law, HEAD wins): the T-K
         upper-fence `bound OP view` for the validity endpoints (any cmp),
         and the D-K exact-next-state `literal = view` for the datum views
         (Cmp_eq only). Every other view on the right keeps the WO-VK
         view-on-the-left law, and the bound side itself must stay
         view-free arithmetic. *)
      let admissible = match view with
        | T.View_validity_from | T.View_validity_to -> true
        | T.View_datum_tag _ | T.View_datum_field _ -> cmp = Cmp_eq
        | _ -> false
      in
      if not admissible then view_on_left_message
      else
        match arith_of env l with
        | Error e -> Error e
        | Ok left ->
            if arith_mentions_view left then both_sides_view_message
            else finish ~bound_first:true left (AView (view, I.span r)))
  | None -> (
      match arith_of env l, arith_of env r with
      | Error e, _ | _, Error e -> Error e
      | Ok left, Ok right -> (
          (* The view-on-the-left law: the LEFT side carries the view; a
             view on the right (directly or inside arithmetic) keeps
             refusing — [arith_mentions_view] sees through nesting. *)
          if arith_mentions_view left then
            if arith_mentions_view right then both_sides_view_message
            else
              (* Ordinary views nest in arithmetic (WO-M-K: the read side
                 may be `paid / 2`, `paid / mine`); the fence and datum
                 views lower bare, so arithmetic over them refuses
                 located — the spelling never reaches a residual. *)
              (match left with
               | AView _ -> finish ~bound_first:false left right
               | _ ->
                   if List.exists view_lowers_bare (arith_views left) then
                     make_error code_not_comparison (I.span op)
                       "a validity endpoint or datum view compares directly against its bound; arithmetic over the view itself is not a lowerable spelling (spell the arithmetic on the bound side)"
                   else finish ~bound_first:false left right)
          else if arith_mentions_view right then view_on_left_message
          else
            make_error code_not_comparison (I.span op)
              "this comparison has no tx[...] view; the value-view route only lowers view comparisons"))

let fuse_plan (plan : I.plan) : (predicate * string * S.span, T.error) result
    =
  let env = let_env plan in
  match I.node (I.root plan) with
  | I.Require (message, predicate) -> (
      match fuse env predicate with
      | Error _ as e -> e
      | Ok pred -> Ok (pred, message, I.span (I.root plan)))
  | _ ->
      make_error "KARD-E2621" (I.span (I.root plan))
        "value-view fusion requires a Require root"

(* ------------------------------------------------------------------ *)
(* CPS: ledger walks                                                   *)
(* ------------------------------------------------------------------ *)

(** Bind [bytes] as a Data bytestring ([B bytes]) and run [body] on the
    Data variable. *)
let with_data (bytes : Bytes.t) (body : C.var -> C.term) : C.term =
  let data_var = H.fresh_var "vv_data_b" in
  H.bind_primop C.PBData [ C.TValue (C.VByteString bytes) ] data_var
    (body data_var)

(** Continue the walker on the list tail with the new accumulator. *)
let walk_tail ~(self : C.var) ~(lst : C.var) ~(new_acc : C.var) : C.term =
  let tail = H.fresh_var "vv_tail" in
  H.bind_primop C.PTailList [ C.TVar lst ] tail
    (C.TApp (C.TVar self, [ C.TVar tail; C.TVar new_acc ]))

(** Fields of the TxOut a list element carries: outputs are TxOut Constr
    rows directly; inputs are TxInInfo Constr [ref; resolved], resolved at
    field 1 (the real ledger shape, S1). *)
let txout_flds_of_head ~prefix ~is_input ~(head : C.var)
    ~(continue : C.var -> C.term) : C.term =
  if is_input then
    let in_flds = H.fresh_var (prefix ^ "_inflds") in
    let txout_d = H.fresh_var (prefix ^ "_txout_d") in
    let out_flds = H.fresh_var (prefix ^ "_oflds") in
    H.unpack_constr_fields head in_flds
      (H.access_field_at in_flds 1 txout_d
         (H.unpack_constr_fields txout_d out_flds (continue out_flds)))
  else
    let out_flds = H.fresh_var (prefix ^ "_oflds") in
    H.unpack_constr_fields head out_flds (continue out_flds)

(** A party to match output addresses against: the payment-credential
    constructor tag to require (0 = PubKey for literal hex parties, 1 =
    Script for the running script's own credential) and the payload Data
    term to compare bytewise. *)
type party_match = { cred_tag : int; payload_ref : C.term }

(** [true] when a TxOut's payment credential is the [cred_tag] credential
    carrying [payload_ref] (Data): Address = Constr [cred; stake],
    PubKey cred = tag 0, Script cred = tag 1, hash in the credential's
    first field.  Credential equality is typed (constructor tag) and
    bytewise on the payload (Data equality). *)
let when_at_party ~(out_flds : C.var) ~(party : party_match)
    ~(if_match : C.term) ~(if_no : C.term) : C.term =
  let addr_d = H.fresh_var "vv_addr_d" in
  let addr_flds = H.fresh_var "vv_addr_flds" in
  let cred_d = H.fresh_var "vv_cred_d" in
  let cred_pair = H.fresh_var "vv_cred_pair" in
  let cred_tag = H.fresh_var "vv_cred_tag" in
  let is_match_tag = H.fresh_var "vv_is_pk" in
  let k_tag = H.fresh_cont "vv_k_tag" in
  let cred_flds = H.fresh_var "vv_cred_flds" in
  let actual_payload = H.fresh_var "vv_actual_pkh" in
  let matched = H.fresh_var "vv_pkh_eq" in
  let k_eq = H.fresh_cont "vv_k_eq" in
  (* hash equality of the credential's first field *)
  let hash_equal =
    C.TLetCont (k_eq, [ matched ],
      C.TIf (C.TVar matched, if_match, if_no),
      C.TPrimApp (C.PEqualsData, [ C.TVar actual_payload; party.payload_ref ], k_eq))
  in
  let hash_of_cred =
    H.bind_primop C.PHeadList [ C.TVar cred_flds ] actual_payload hash_equal
  in
  let match_branch =
    H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds hash_of_cred
  in
  let tag_test =
    C.TPrimApp
      ( C.PEq,
        [ C.TVar cred_tag; C.TValue (C.VInt party.cred_tag) ],
        k_tag )
  in
  let cred_dispatch =
    C.TLetCont (k_tag, [ is_match_tag ],
      C.TIf (C.TVar is_match_tag, match_branch, if_no),
      tag_test)
  in
  let cred_fields =
    H.bind_primop C.PFstPair [ C.TVar cred_pair ] cred_tag cred_dispatch
  in
  let unpack_cred =
    H.bind_primop C.PUnConstrData [ C.TVar cred_d ] cred_pair cred_fields
  in
  let cred_of_addr = H.access_field_at addr_flds 0 cred_d unpack_cred in
  let addr_fields = H.unpack_constr_fields addr_d addr_flds cred_of_addr in
  H.access_field_at out_flds P.TxOut.address addr_d addr_fields

(** Sum one asset (or ADA, with the ("", "") refs) over the outputs/
    resolved inputs carried by a [party] address.  Mirrors the substrate
    walk shape: the per-element delta is computed as a value (0 or the
    read amount) and the recursion happens once, outside the branch. *)
let sum_at_party_step ~is_input ~(party : party_match) ~(policy_ref : C.term)
    ~(name_ref : C.term) ~(head : C.var) ~(acc : C.var) ~(self : C.var)
    ~(lst : C.var) : C.term =
  let value_d = H.fresh_var "vv_sum_value" in
  let outer_pairs = H.fresh_var "vv_sum_outer" in
  let amt = H.fresh_var "vv_sum_amt" in
  let delta = H.fresh_var "vv_sum_delta" in
  let new_acc = H.fresh_var "vv_sum_acc1" in
  let k_add = H.fresh_cont "vv_sum_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  let read_amount out_flds =
    H.access_field_at out_flds P.TxOut.value value_d
      (H.bind_primop C.PUnMapData [ C.TVar value_d ] outer_pairs
         (C.TLet
            ( amt,
              H.value_of_asset_lookup ~policy_data_term:policy_ref
                ~name_data_term:name_ref (C.TVar outer_pairs),
              C.TVar amt )))
  in
  let delta_term =
    txout_flds_of_head ~prefix:"vv_sum" ~is_input ~head
      ~continue:(fun out_flds ->
        when_at_party ~out_flds ~party ~if_match:(read_amount out_flds)
          ~if_no:(C.TValue (C.VInt 0)))
  in
  C.TLet (delta, delta_term,
    C.TLetCont (k_add, [ new_acc ], recurse,
      C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar delta ], k_add)))

(** Count the outputs/inputs carried by a [party] address. *)
let count_at_party_step ~is_input ~(party : party_match) ~(head : C.var)
    ~(acc : C.var) ~(self : C.var) ~(lst : C.var) : C.term =
  let delta = H.fresh_var "vv_cnt_delta" in
  let new_acc = H.fresh_var "vv_cnt_acc1" in
  let k_add = H.fresh_cont "vv_cnt_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  let delta_term =
    txout_flds_of_head ~prefix:"vv_cnt" ~is_input ~head
      ~continue:(fun out_flds ->
        when_at_party ~out_flds ~party ~if_match:(C.TValue (C.VInt 1))
          ~if_no:(C.TValue (C.VInt 0)))
  in
  C.TLet (delta, delta_term,
    C.TLetCont (k_add, [ new_acc ], recurse,
      C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar delta ], k_add)))

(** Sum one asset across every output, no address filter. [~is_input]
    (R4RI) unwraps TxInInfo rows first — the reference-inputs side
    carries TxInInfo rows whose field 1 is the resolved TxOut, while
    the outputs side carries TxOut rows directly. *)
let anywhere_asset_step ~(is_input : bool) ~(policy_ref : C.term)
    ~(name_ref : C.term) ~(head : C.var) ~(acc : C.var) ~(self : C.var)
    ~(lst : C.var) : C.term =
  let value_d = H.fresh_var "vv_any_value" in
  let outer_pairs = H.fresh_var "vv_any_outer" in
  let amt = H.fresh_var "vv_any_amt" in
  let new_acc = H.fresh_var "vv_any_acc1" in
  let k_add = H.fresh_cont "vv_any_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  let read_value out_flds =
    H.access_field_at out_flds P.TxOut.value value_d
      (H.bind_primop C.PUnMapData [ C.TVar value_d ] outer_pairs
         (C.TLet
            ( amt,
              H.value_of_asset_lookup ~policy_data_term:policy_ref
                ~name_data_term:name_ref (C.TVar outer_pairs),
              C.TLetCont (k_add, [ new_acc ], recurse,
                C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar amt ], k_add)) )))
  in
  txout_flds_of_head ~prefix:"vv_any" ~is_input ~head
    ~continue:read_value

(** Fold TxInfo list field [field_idx] with a fix walker from accumulator
    zero — a complete traversal, no numeric cap (KRD-10's law).  The
    walker is [fix (\self.\lst.\acc. …)] applied to [lst; 0], the same
    shape the substrate's value walks use. *)
let fold_list ~prefix ~field_idx
    ~(step : head:C.var -> acc:C.var -> self:C.var -> lst:C.var -> C.term) :
    C.term =
  let field_d = H.fresh_var (prefix ^ "_fld_d") in
  let lst = H.fresh_var (prefix ^ "_lst") in
  let acc = H.fresh_var (prefix ^ "_acc") in
  let self = H.fresh_var (prefix ^ "_self") in
  let walker = H.fresh_var (prefix ^ "_walker") in
  let head = H.fresh_var (prefix ^ "_head") in
  let is_empty = H.fresh_var (prefix ^ "_empty") in
  let k_empty = H.fresh_cont (prefix ^ "_k_empty") in
  let body =
    let head_inspection = step ~head ~acc ~self ~lst in
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf (C.TVar is_empty, C.TVar acc,
        H.bind_primop C.PHeadList [ C.TVar lst ] head head_inspection),
      C.TPrimApp (C.PNullList, [ C.TVar lst ], k_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar lst;
                C.TApp (C.TValue (C.VBuiltin "lambda"),
                  [ C.TVar acc; body ]) ]) ]) ])
  in
  H.extract_txinfo_field txinfo_var field_idx field_d
    (H.bind_primop C.PUnListData [ C.TVar field_d ] lst
       (C.TLet (walker, fix,
          C.TApp (C.TVar walker, [ C.TVar lst; C.TValue (C.VInt 0) ]))))

let side_field_idx = function
  | T.View_outputs -> P.TxInfo.outputs
  | T.View_inputs -> P.TxInfo.inputs
  | T.View_reference_inputs -> P.TxInfo.reference_inputs

(** Reference inputs are TxInInfo rows exactly like [View_inputs] (Constr
    [TxOutRef; resolved TxOut]); only [View_outputs] carries bare TxOut
    rows. *)
let side_is_txininfo = function
  | T.View_outputs -> false
  | T.View_inputs | T.View_reference_inputs -> true

(* ------------------------------------------------------------------ *)
(* CPS: continuation datum reads (WO D-K)                              *)
(* ------------------------------------------------------------------ *)

(** Hex spelling of a party credential, for eval-failure messages. *)
let party_hex (party : T.view_party) : string =
  match party.T.party with
  | T.Fixed bytes -> String.uppercase_ascii (Bytes.to_string bytes)
  | T.Own_script -> "*SCRIPT*"
  (* Own-script datum reads are refused at typing; this arm exists only for
     totality. [party_hex] feeds eval-failure messages only (dk semantics). *)

(** [if_match] when the TxOut whose fields are [out_flds] carries a payment
    credential whose hash equals [party_ref] (Data).  Address = Constr
    [cred; stake]; the credential is Constr tag 0 (pubkey) or 1 (script)
    with the hash in its FIRST field — both ledger shapes, so a continuation
    read at the validator's own script credential and a datum-carrying pubkey
    output at the same spelling both match.  Any other credential tag is not
    a match at this party (a future ledger shape simply never matches, and
    the read then fails closed on the missing datum, never accepts). *)
let when_credential_is_party ~(out_flds : C.var) ~(party_ref : C.term)
    ~(if_match : C.term) ~(if_no : C.term) : C.term =
  let addr_d = H.fresh_var "dk_addr_d" in
  let addr_flds = H.fresh_var "dk_addr_flds" in
  let cred_d = H.fresh_var "dk_cred_d" in
  let cred_pair = H.fresh_var "dk_cred_pair" in
  let cred_tag = H.fresh_var "dk_cred_tag" in
  let known_tag = H.fresh_var "dk_cred_known" in
  let k_known = H.fresh_cont "dk_k_known" in
  let cred_flds = H.fresh_var "dk_cred_flds" in
  let cred_hash = H.fresh_var "dk_cred_hash" in
  let matched = H.fresh_var "dk_cred_eq" in
  let k_eq = H.fresh_cont "dk_k_eq" in
  let hash_equal =
    C.TLetCont (k_eq, [ matched ],
      C.TIf (C.TVar matched, if_match, if_no),
      C.TPrimApp (C.PEqualsData, [ C.TVar cred_hash; party_ref ], k_eq))
  in
  let take_cred_hash =
    H.bind_primop C.PHeadList [ C.TVar cred_flds ] cred_hash hash_equal
  in
  let unpack_cred_fields =
    H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds take_cred_hash
  in
  let tag_dispatch =
    C.TLetCont (k_known, [ known_tag ],
      C.TIf (C.TVar known_tag, unpack_cred_fields, if_no),
      C.TPrimApp (C.PLt, [ C.TVar cred_tag; C.TValue (C.VInt 2) ], k_known))
  in
  let cred_tag_bind =
    H.bind_primop C.PFstPair [ C.TVar cred_pair ] cred_tag tag_dispatch
  in
  let unpack_cred =
    H.bind_primop C.PUnConstrData [ C.TVar cred_d ] cred_pair cred_tag_bind
  in
  let cred_of_addr = H.access_field_at addr_flds 0 cred_d unpack_cred in
  let addr_fields = H.unpack_constr_fields addr_d addr_flds cred_of_addr in
  H.access_field_at out_flds P.TxOut.address addr_d addr_fields

(** Dispatch the TxOut datum wrapper (TxOut field 2, OutputDatum: tag 0
    NoDatum, tag 1 DatumHash [B hash], tag 2 Datum [d]) for PRESENCE: the
    branches only learn that the output carries a datum, so the count walk
    binds no unused values.  Any other wrapper tag is treated as not
    carrying a datum — a future ledger shape never matches, so the read
    then fails closed through the exactly-one carrier law (the ignored
    shape can only drive the count toward zero); it can never make the
    read accept a datum this shape does not carry. *)
let when_output_datum_present ~(out_flds : C.var)
    ~(if_carrying : C.term) ~(if_no : C.term) : C.term =
  let od_d = H.fresh_var "dk_od_d" in
  let od_pair = H.fresh_var "dk_od_pair" in
  let od_tag = H.fresh_var "dk_od_tag" in
  let is_inline = H.fresh_var "dk_od_inline" in
  let is_hash = H.fresh_var "dk_od_hash" in
  let k_inline = H.fresh_cont "dk_k_inline" in
  let k_hash = H.fresh_cont "dk_k_hash" in
  let dispatch =
    C.TLetCont (k_inline, [ is_inline ],
      C.TIf (C.TVar is_inline, if_carrying,
        C.TLetCont (k_hash, [ is_hash ],
          C.TIf (C.TVar is_hash, if_carrying, if_no),
          C.TPrimApp (C.PEq, [ C.TVar od_tag; C.TValue (C.VInt P.OutputDatum.datum_hash_tag) ], k_hash))),
      C.TPrimApp (C.PEq, [ C.TVar od_tag; C.TValue (C.VInt P.OutputDatum.inline_datum_tag) ], k_inline))
  in
  let tag_bind =
    H.bind_primop C.PFstPair [ C.TVar od_pair ] od_tag dispatch
  in
  let unpack_od =
    H.bind_primop C.PUnConstrData [ C.TVar od_d ] od_pair tag_bind
  in
  H.access_field_at out_flds P.TxOut.datum od_d unpack_od

(** The VALUE dispatch: [if_carrying] runs on the business datum — an inline
    datum takes the wrapper field list's head directly; a datum hash defers
    to [resolve_hash]. *)
let when_output_datum ~(out_flds : C.var)
    ~(resolve_hash : C.var -> C.term)
    ~(if_carrying : C.var -> C.term)
    ~(if_no : C.term) : C.term =
  let od_d = H.fresh_var "dk_od_d" in
  let od_pair = H.fresh_var "dk_od_pair" in
  let od_tag = H.fresh_var "dk_od_tag" in
  let is_inline = H.fresh_var "dk_od_inline" in
  let is_hash = H.fresh_var "dk_od_hash" in
  let k_inline = H.fresh_cont "dk_k_inline" in
  let k_hash = H.fresh_cont "dk_k_hash" in
  let od_flds = H.fresh_var "dk_od_flds" in
  let inline_datum = H.fresh_var "dk_od_datum" in
  let datum_hash = H.fresh_var "dk_od_dh" in
  let take_inline =
    H.bind_primop C.PHeadList [ C.TVar od_flds ] inline_datum
      (if_carrying inline_datum)
  in
  let inline_branch =
    H.bind_primop C.PSndPair [ C.TVar od_pair ] od_flds take_inline
  in
  let take_hash =
    H.bind_primop C.PHeadList [ C.TVar od_flds ] datum_hash
      (resolve_hash datum_hash)
  in
  let hash_branch =
    H.bind_primop C.PSndPair [ C.TVar od_pair ] od_flds take_hash
  in
  let dispatch =
    C.TLetCont (k_inline, [ is_inline ],
      C.TIf (C.TVar is_inline, inline_branch,
        C.TLetCont (k_hash, [ is_hash ],
          C.TIf (C.TVar is_hash, hash_branch, if_no),
          C.TPrimApp (C.PEq, [ C.TVar od_tag; C.TValue (C.VInt P.OutputDatum.datum_hash_tag) ], k_hash))),
      C.TPrimApp (C.PEq, [ C.TVar od_tag; C.TValue (C.VInt P.OutputDatum.inline_datum_tag) ], k_inline))
  in
  let tag_bind =
    H.bind_primop C.PFstPair [ C.TVar od_pair ] od_tag dispatch
  in
  let unpack_od =
    H.bind_primop C.PUnConstrData [ C.TVar od_d ] od_pair tag_bind
  in
  H.access_field_at out_flds P.TxOut.datum od_d unpack_od

(** The per-output delta for the datum-carrying count: 1 when the output is
    at the party AND carries a datum (inline, or a hash pointer — the hash's
    resolvability is checked by the read itself, after the count proves
    uniqueness), else 0. *)
let datum_count_step ~(party_ref : C.term)
    ~(head : C.var) ~(acc : C.var) ~(self : C.var) ~(lst : C.var) : C.term =
  let delta = H.fresh_var "dk_cnt_delta" in
  let new_acc = H.fresh_var "dk_cnt_acc1" in
  let k_add = H.fresh_cont "dk_cnt_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  let delta_term =
    let out_flds = H.fresh_var "dk_cnt_oflds" in
    let carrying_one =
      when_output_datum_present ~out_flds
        ~if_carrying:(C.TValue (C.VInt 1))
        ~if_no:(C.TValue (C.VInt 0))
    in
    H.unpack_constr_fields head out_flds
      (when_credential_is_party ~out_flds ~party_ref
         ~if_match:carrying_one ~if_no:(C.TValue (C.VInt 0)))
  in
  C.TLet (delta, delta_term,
    C.TLetCont (k_add, [ new_acc ], recurse,
      C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar delta ], k_add)))

(** Resolve a datum hash against TxInfo.datums (field 10, the
    Map DatumHash→Datum): found hands the datum Data to [k_found]; absent is
    a missing datum at the read — fail-closed (TError), never a default. *)
let resolve_datum_hash ~(hash : C.var) ~(k_found : C.cont) : C.term =
  let datums_d = H.fresh_var "dk_res_datums" in
  let pairs = H.fresh_var "dk_res_pairs" in
  let found_datum = H.fresh_var "dk_res_found" in
  H.extract_txinfo_field txinfo_var P.TxInfo.datums datums_d
    (H.bind_primop C.PUnMapData [ C.TVar datums_d ] pairs
       (H.bind_pair_lookup pairs (C.TVar hash) found_datum
          (C.TContApp (k_found, [ C.TVar found_datum ]))
          (C.TError
             "karda datum view: the continuation output carries a datum hash \
              that is not resolvable in this transaction's datums — the read \
              fails closed")))

(** Walk the outputs list to the FIRST datum-carrying output at the party
    and hand its business datum to [k_found].  Reached only after the count
    proved exactly one carrier, so exhaustion here is a defensive fail-closed
    error, never an accept. *)
let first_datum_walk ~(party_ref : C.term) ~(k_found : C.cont) : C.term =
  let self = H.fresh_var "dk_fd_self" in
  let lst = H.fresh_var "dk_fd_lst" in
  let walker = H.fresh_var "dk_fd_walker" in
  let head = H.fresh_var "dk_fd_head" in
  let is_empty = H.fresh_var "dk_fd_empty" in
  let k_empty = H.fresh_cont "dk_fd_k_empty" in
  let k_tail = H.fresh_cont "dk_fd_k_tail" in
  let tail = H.fresh_var "dk_fd_tail" in
  let out_flds = H.fresh_var "dk_fd_oflds" in
  let field_d = H.fresh_var "dk_fd_fld" in
  let skip_to_tail =
    C.TLetCont (k_tail, [ tail ],
      C.TApp (C.TVar self, [ C.TVar tail ]),
      C.TPrimApp (C.PTailList, [ C.TVar lst ], k_tail))
  in
  let inspect_head =
    H.unpack_constr_fields head out_flds
      (when_credential_is_party ~out_flds ~party_ref
         ~if_match:
           (when_output_datum ~out_flds
              ~resolve_hash:(fun hash -> resolve_datum_hash ~hash ~k_found)
              ~if_carrying:(fun datum -> C.TContApp (k_found, [ C.TVar datum ]))
              ~if_no:skip_to_tail)
         ~if_no:skip_to_tail)
  in
  let body =
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf (C.TVar is_empty,
        C.TError
          "karda datum view: the unique datum-carrying output vanished \
           between the count and the read — the read fails closed",
        H.bind_primop C.PHeadList [ C.TVar lst ] head inspect_head),
      C.TPrimApp (C.PNullList, [ C.TVar lst ], k_empty))
  in
  let fix_term =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar lst; body ]) ]) ])
  in
  C.TLet (walker, fix_term,
    H.extract_txinfo_field txinfo_var P.TxInfo.outputs field_d
      (H.bind_primop C.PUnListData [ C.TVar field_d ] lst
         (C.TApp (C.TVar walker, [ C.TVar lst ]))))

let datum_tag_use ~(bind : C.var -> C.term) ~(datum : C.var) : C.term =
  let pair = H.fresh_var "dk_tag_pair" in
  let tag = H.fresh_var "dk_tag" in
  H.bind_primop C.PUnConstrData [ C.TVar datum ] pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] tag (bind tag))

(** Static unrolled field read: field [index] of the Constr field list as an
    integer.  Exhausting the list is an arity failure — fail-closed; a field
    that is not an integer fails the read at unIData.  [index] is a
    compile-time bounded constant (typing refuses indices the static chain
    could not spell). *)
let rec datum_field_read ~(index : int) ~(flds : C.var)
    ~(bind : C.var -> C.term) : C.term =
  let arity_message =
    "karda datum view: the field index exceeds the datum's Constr arity — \
     the read fails closed"
  in
  let is_null = H.fresh_var "dk_f_null" in
  if index = 0 then
    H.bind_primop C.PNullList [ C.TVar flds ] is_null
      (C.TIf (C.TVar is_null, C.TError arity_message,
         let field_d = H.fresh_var "dk_f_d" in
         let as_int = H.fresh_var "dk_f_int" in
         H.bind_primop C.PHeadList [ C.TVar flds ] field_d
           (H.bind_primop C.PUnIData [ C.TVar field_d ] as_int (bind as_int))))
  else
    H.bind_primop C.PNullList [ C.TVar flds ] is_null
      (C.TIf (C.TVar is_null, C.TError arity_message,
         let tail = H.fresh_var "dk_f_tail" in
         H.bind_primop C.PTailList [ C.TVar flds ] tail
           (datum_field_read ~index:(index - 1) ~flds:tail ~bind)))

(** [use] for a datum-field read: declare the expected Constr tag, reject on
    mismatch (a wrong tag is a policy failure at the read, fail-closed),
    then read the declared-typed integer field. *)
let datum_field_use ~(declared_tag : Z.t) ~(index : Z.t)
    ~(bind : C.var -> C.term) ~(datum : C.var) : C.term =
  let pair = H.fresh_var "dk_fld_pair" in
  let actual_tag = H.fresh_var "dk_fld_tag" in
  let flds = H.fresh_var "dk_fld_flds" in
  let ok_tag = H.fresh_var "dk_fld_ok" in
  let k_tag = H.fresh_cont "dk_fld_k_tag" in
  let tag_message =
    Printf.sprintf
      "karda datum view: the datum at the continuation output does not have \
       the declared Constr tag %s — the field read fails closed"
      (Z.to_string declared_tag)
  in
  H.bind_primop C.PUnConstrData [ C.TVar datum ] pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] actual_tag
       (H.bind_primop C.PSndPair [ C.TVar pair ] flds
          (C.TLetCont (k_tag, [ ok_tag ],
             C.TIf (C.TVar ok_tag,
               datum_field_read ~index:(Z.to_int index) ~flds ~bind,
               C.TError tag_message),
             C.TPrimApp
               (C.PEq,
                [ C.TVar actual_tag;
                  C.TValue (C.VInt (Z.to_int declared_tag)) ],
                k_tag)))))

(* ------------------------------------------------------------------ *)
(* CPS: the running script's own identity (WO-I-K)                     *)
(* ------------------------------------------------------------------ *)

(** Derive the running script's own credential payload from the script
    info and continue [found] with it (a Data bytestring).  Spending
    ScriptInfo = Constr 1 [TxOutRef; Maybe Datum]: the own TxOutRef is
    resolved against TxInfo.inputs — a complete, no-cap walk comparing
    TxOutRefs as Data (bytewise tx id, integer index) — and the resolved
    output's payment credential must be the Script credential (Constr 1
    [B hash]); its payload is the running script's hash.  Minting
    ScriptInfo = Constr 0 [CurrencySymbol]: the currency symbol is the
    minting script's own hash.  Any other ScriptInfo shape, a PubKey
    credential at the own address, or an own reference absent from the
    inputs is a located-shaped CEK failure: malformed own identity is
    fail-closed, never a guess. *)
let rec derive_own_credential ~(txinfo : C.var) ~(scriptinfo : C.var)
    ~(found : C.var -> C.term) : C.term =
  let si_pair = H.fresh_var "ik_si_pair" in
  let si_tag = H.fresh_var "ik_si_tag" in
  let si_fields = H.fresh_var "ik_si_flds" in
  let is_spending = H.fresh_var "ik_is_spend" in
  let is_minting = H.fresh_var "ik_is_mint" in
  let k_found = H.fresh_cont "ik_k_found" in
  (* Minting: the currency symbol at field 0 IS the script's own hash. *)
  let own_policy = H.fresh_var "ik_own_policy" in
  let minting_branch =
    H.access_field_at si_fields P.ScriptInfo.Minting.currency_symbol_idx
      own_policy
      (C.TContApp (k_found, [ C.TVar own_policy ]))
  in
  let spending_branch =
    let own_ref = H.fresh_var "ik_own_ref" in
    H.access_field_at si_fields P.ScriptInfo.Spending.tx_out_ref_idx own_ref
      (find_own_input ~txinfo ~own_ref
         ~with_payload:(fun payload ->
            C.TContApp (k_found, [ C.TVar payload ])))
  in
  (* k_found scopes the WHOLE dispatch: both branches converge on it. *)
  let dispatch =
    H.bind_primop
      C.PEq
      [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.spending_tag) ]
      is_spending
      (C.TIf (C.TVar is_spending, spending_branch,
         H.bind_primop
           C.PEq
           [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.minting_tag) ]
           is_minting
           (C.TIf (C.TVar is_minting, minting_branch,
              C.TError
                "karda own-script identity: the ScriptInfo shape does not \
                 carry a derivable own credential (spending and minting \
                 do; this purpose does not)"))))
  in
  let bound = C.TLetCont (k_found, [ own_policy ], found own_policy, dispatch) in
  let fields_dispatch = H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields bound in
  let tag_of_pair = H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag fields_dispatch in
  H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair tag_of_pair

(* The spending branch's own-reference resolution: walk TxInfo.inputs
    (complete, no cap — KRD-10's law) for the TxInInfo whose TxOutRef is
    the script info's own reference (Data equality), then read the
    resolved output's Address payment credential; it must be the Script
    credential and its payload continues.  (A plain comment: a doc comment
    here would terminate the let/and chain.) *)
and find_own_input ~(txinfo : C.var) ~(own_ref : C.var)
    ~(with_payload : C.var -> C.term) : C.term =
  let field_d = H.fresh_var "ik_in_fld_d" in
  let lst = H.fresh_var "ik_in_lst" in
  let self = H.fresh_var "ik_in_self" in
  let walker = H.fresh_var "ik_in_walker" in
  let head = H.fresh_var "ik_in_head" in
  let is_empty = H.fresh_var "ik_in_empty" in
  let k_empty = H.fresh_cont "ik_in_k_empty" in
  let body =
    let in_flds = H.fresh_var "ik_in_flds" in
    let in_ref = H.fresh_var "ik_in_ref" in
    let matched = H.fresh_var "ik_in_match" in
    let k_match = H.fresh_cont "ik_in_k_match" in
    let txout_d = H.fresh_var "ik_txout_d" in
    let out_flds = H.fresh_var "ik_oflds" in
    let addr_d = H.fresh_var "ik_addr_d" in
    let addr_flds = H.fresh_var "ik_aflds" in
    let cred_d = H.fresh_var "ik_cred_d" in
    let cred_pair = H.fresh_var "ik_cpair" in
    let cred_tag = H.fresh_var "ik_ctag" in
    let is_script = H.fresh_var "ik_is_script" in
    let k_tag = H.fresh_cont "ik_k_tag" in
    let cred_flds = H.fresh_var "ik_cflds" in
    let payload = H.fresh_var "ik_payload" in
    let tail = H.fresh_var "ik_in_tail" in
    let script_payload =
      H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds
        (H.bind_primop C.PHeadList [ C.TVar cred_flds ] payload
           (with_payload payload))
    in
    let tag_test =
      C.TLetCont (k_tag, [ is_script ],
        C.TIf
          ( C.TVar is_script,
            script_payload,
            C.TError
              "karda own-script identity: the spent output's payment \
               credential is not a script credential" ),
        C.TPrimApp
          ( C.PEq,
            [ C.TVar cred_tag; C.TValue (C.VInt 1) ],
            k_tag ))
    in
    let cred_fields =
      H.bind_primop C.PFstPair [ C.TVar cred_pair ] cred_tag tag_test
    in
    let unpack_cred =
      H.bind_primop C.PUnConstrData [ C.TVar cred_d ] cred_pair cred_fields
    in
    let cred_of_addr = H.access_field_at addr_flds 0 cred_d unpack_cred in
    let addr_fields = H.unpack_constr_fields addr_d addr_flds cred_of_addr in
    let address_of_out = H.access_field_at out_flds P.TxOut.address addr_d addr_fields in
    let on_match =
      C.TIf (C.TVar matched,
        (* the resolved TxOut: TxInInfo field 1 *)
        H.access_field_at in_flds 1 txout_d
          (H.unpack_constr_fields txout_d out_flds address_of_out),
        H.bind_primop C.PTailList [ C.TVar lst ] tail
          (C.TApp (C.TVar self, [ C.TVar tail ])))
    in
    let ref_match =
      C.TLetCont (k_match, [ matched ], on_match,
        C.TPrimApp
          ( C.PEqualsData,
            [ C.TVar in_ref; C.TVar own_ref ],
            k_match ))
    in
    let ref_of_head =
      H.unpack_constr_fields head in_flds
        (H.access_field_at in_flds 0 in_ref ref_match)
    in
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf
        ( C.TVar is_empty,
          C.TError
            "karda own-script identity: the spending ScriptInfo's own \
             reference is not among the transaction inputs",
          H.bind_primop C.PHeadList [ C.TVar lst ] head ref_of_head ),
      C.TPrimApp (C.PNullList, [ C.TVar lst ], k_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar lst; body ]) ]) ])
  in
  H.extract_txinfo_field txinfo P.TxInfo.inputs field_d
    (H.bind_primop C.PUnListData [ C.TVar field_d ] lst
       (C.TLet (walker, fix, C.TApp (C.TVar walker, [ C.TVar lst ]))))

(** [true] when a resolved view's identity arguments mention the running
    script's own identity — the predicate then derives the own hash once
    and shares it. *)
let view_mentions_own (view : T.resolved_view) =
  let party_is_own (party : T.view_party) = party.T.party = T.Own_script in
  match view with
  | T.View_lovelace_at (_, party) | T.View_count_at (_, party) ->
      party_is_own party
  | T.View_asset_at (_, party, cs, _) ->
      party_is_own party || cs = T.Own_script
  | T.View_asset_anywhere (cs, _)
  | T.View_reference_asset (cs, _)
  | T.View_mint_asset (cs, _) ->
      cs = T.Own_script
  | T.View_mint_count_at policy -> policy = T.Own_script
  | T.View_mint_count -> false
  | T.View_datum_tag party | T.View_datum_field (party, _, _, _) ->
      party_is_own party
  | T.View_validity_from | T.View_validity_to -> false

(** Bind an identity argument as a Data term and continue: quoted hex
    lifts its decoded bytes; [Own_script] reuses the derived own-hash
    variable (bound once per require — see [build_program]). *)
let with_identity (own : C.var option) (source : T.identity_source)
    (k : C.var -> C.term) : C.term =
  match source with
  | T.Fixed bytes -> with_data bytes k
  | T.Own_script -> (
      match own with
      | Some own_var -> k own_var
      | None ->
          (* Unreachable: build_program derives the own hash whenever any
             atom mentions it. *)
          failwith "value_view: Own_script identity without the derived own hash")

(** Bind the party's payload as a Data term and continue with the party
    matcher: literal hex parties lift their decoded bytes (PBData) and
    match the PubKey credential tag; the own script reuses the derived
    own-hash variable and matches the Script credential tag — bytewise on
    the payload either way. *)
let with_party_data ~(own : C.var option) (party : T.view_party)
    (k : party_match -> C.term) : C.term =
  match party.T.party with
  | T.Fixed bytes -> with_data bytes (fun payload -> k { cred_tag = 0; payload_ref = C.TVar payload })
  | T.Own_script -> (
      match own with
      | Some own_var -> k { cred_tag = 1; payload_ref = C.TVar own_var }
      | None ->
          failwith "value_view: Own_script party without the derived own hash")


(** The continuation datum read: count the datum-carrying outputs at the
    party credential, require EXACTLY ONE (the escrow-ladder continuation —
    zero is a missing datum, two or more an ambiguous continuation; both
    fail closed at the read), then walk to it and run [use] on the business
    datum. *)
let datum_read ~(own : C.var option) ~(party : T.view_party)
    ~(use : C.var -> C.term) : C.term =
  with_party_data ~own party (fun matched ->
    let party_ref = matched.payload_ref in
    let count = H.fresh_var "dk_count" in
    let is_one = H.fresh_var "dk_is_one" in
    let is_zero = H.fresh_var "dk_is_zero" in
    let k_one = H.fresh_cont "dk_k_one" in
    let k_zero = H.fresh_cont "dk_k_zero" in
    let k_found = H.fresh_cont "dk_k_found" in
    let datum = H.fresh_var "dk_datum" in
    let no_carrier =
      Printf.sprintf
        "karda datum view: no datum-carrying output at credential %s — the \
         continuation read fails closed" (party_hex party)
    in
    let ambiguous =
      Printf.sprintf
        "karda datum view: multiple datum-carrying outputs at credential %s \
         — the continuation is ambiguous and the read fails closed"
        (party_hex party)
    in
    let unique_read =
      C.TLetCont (k_found, [ datum ], use datum,
        first_datum_walk ~party_ref ~k_found)
    in
    C.TLet (count, fold_list ~prefix:"dk_cnt" ~field_idx:P.TxInfo.outputs
                       ~step:(datum_count_step ~party_ref),
      C.TLetCont (k_one, [ is_one ],
        C.TIf (C.TVar is_one, unique_read,
          C.TLetCont (k_zero, [ is_zero ],
            C.TIf (C.TVar is_zero, C.TError no_carrier, C.TError ambiguous),
            C.TPrimApp (C.PEq, [ C.TVar count; C.TValue (C.VInt 0) ], k_zero))),
        C.TPrimApp (C.PEq, [ C.TVar count; C.TValue (C.VInt 1) ], k_one))))

let validity_endpoint ~(upper : bool)
    ~(finite : C.var -> C.term) ~(infinite : C.term) : C.term =
  let endpoint_msg =
    if upper then "karda validity view: the validity upper bound is infinite"
    else "karda validity view: the validity lower bound is infinite"
  in
  let malformed_msg =
    "karda validity view: the tx validity interval is not a readable \
     Plutus V3 Interval"
  in
  let bound_idx =
    if upper then P.Interval.upper_bound_idx else P.Interval.lower_bound_idx
  in
  let range_d = H.fresh_var "vv_range_d" in
  let iv_pair = H.fresh_var "vv_iv_pair" in
  let iv_tag = H.fresh_var "vv_iv_tag" in
  let iv_tag_ok = H.fresh_var "vv_iv_tag_ok" in
  let iv_fields = H.fresh_var "vv_iv_fields" in
  let arity_tail1 = H.fresh_var "vv_iv_ar1" in
  let arity_tail2 = H.fresh_var "vv_iv_ar2" in
  let arity_exact = H.fresh_var "vv_iv_exact" in
  let bound_d = H.fresh_var "vv_bound_d" in
  let bound_pair = H.fresh_var "vv_bound_pair" in
  let bound_tag = H.fresh_var "vv_bound_tag" in
  let bound_tag_ok = H.fresh_var "vv_bound_tag_ok" in
  let bound_fields = H.fresh_var "vv_bound_fields" in
  let ext_d = H.fresh_var "vv_ext_d" in
  let ext_pair = H.fresh_var "vv_ext_pair" in
  let ext_tag = H.fresh_var "vv_ext_tag" in
  let ext_fields = H.fresh_var "vv_ext_fields" in
  let raw_d = H.fresh_var "vv_raw_d" in
  let raw = H.fresh_var "vv_raw" in
  let closure_d = H.fresh_var "vv_cl_d" in
  let closure_pair = H.fresh_var "vv_cl_pair" in
  let closure_tag = H.fresh_var "vv_cl_tag" in
  let closed = H.fresh_var "vv_closed" in
  let adjusted = H.fresh_var "vv_adjusted" in
  let endpoint = H.fresh_var "vv_endpoint" in
  let closure_fields = H.fresh_var "vv_cl_fields" in
  let closure_empty = H.fresh_var "vv_cl_empty" in
  let is_open = H.fresh_var "vv_open" in
  let k_eff = H.fresh_cont "vv_k_eff" in
  (* Closure of a finite bound. Constr 1 [] keeps [raw]; Constr 0 []
     adds one on a lower bound and subtracts one on an upper bound.
     The kind is tested before unConstrData, and the field list must
     be empty. Anything else is the script error. *)
  let open_adjust =
    H.bind_primop
      (if upper then C.PSub else C.PAdd)
      [ C.TVar raw; C.TValue (C.VInt 1) ]
      adjusted
      (C.TContApp (k_eff, [ C.TVar adjusted ]))
  in
  let closure_kind_ok = H.fresh_var "vv_cl_kind_ok" in
  let closure_kind_branch i = C.TValue (C.VBool (i = 0)) in
  (* Bool-producing [chooseData]: constr is true, the other five kinds
     are false. The boolean is the condition. *)
  let closure_then_effective =
    H.access_field_at bound_fields P.Interval.Bound.closure_idx closure_d
      (H.bind_primop C.PChooseData
         (C.TVar closure_d :: List.init 6 closure_kind_branch)
         closure_kind_ok
         (C.TIf
            ( C.TVar closure_kind_ok,
              H.bind_primop C.PUnConstrData [ C.TVar closure_d ] closure_pair
            (H.bind_primop C.PSndPair [ C.TVar closure_pair ] closure_fields
               (H.bind_primop C.PNullList [ C.TVar closure_fields ]
                  closure_empty
                  (C.TIf
                     ( C.TVar closure_empty,
                       H.bind_primop C.PFstPair [ C.TVar closure_pair ]
                         closure_tag
                         (H.bind_primop
                            C.PEq
                            [ C.TVar closure_tag; C.TValue (C.VInt 1) ]
                            closed
                            (C.TIf
                               ( C.TVar closed,
                                 C.TContApp (k_eff, [ C.TVar raw ]),
                                 H.bind_primop
                                   C.PEq
                                   [ C.TVar closure_tag; C.TValue (C.VInt 0) ]
                                   is_open
                                   (C.TIf
                                      (C.TVar is_open, open_adjust, C.TError malformed_msg))))),
                       C.TError malformed_msg )))),
              C.TError malformed_msg )))
  in
  (* Extended dispatch: Finite continues through the closure decode;
     PosInf always hits the [infinite] arm, and for the upper view NegInf
     does too (every `to`-fence over an infinite upper bound is FALSE);
     the lower view keeps reject-on-access for NegInf. Any other tag
     TErrors. *)
  let ext_dispatch =
    H.bind_primop C.PSndPair [ C.TVar ext_pair ] ext_fields
      (H.bind_primop C.PHeadList [ C.TVar ext_fields ] raw_d
         (* Closure decode is shared by the finite arm only, and reads
            bound_fields, so it sits here after the raw POSIXTime cell is
            selected but before it is decoded to an integer. *)
         (H.bind_primop C.PUnIData [ C.TVar raw_d ] raw closure_then_effective))
  in
  let k_ext = H.fresh_cont "vv_k_ext" in
  let is_finite = H.fresh_var "vv_is_finite" in
  let is_posinf = H.fresh_var "vv_is_posinf" in
  let ext_tag_test =
    H.bind_primop
      C.PEq
      [ C.TVar ext_tag;
        C.TValue (C.VInt P.Interval.Extended.finite_tag) ]
      is_finite
      (C.TIf (C.TVar is_finite, ext_dispatch,
         H.bind_primop
           C.PEq
           [ C.TVar ext_tag;
             C.TValue (C.VInt P.Interval.Extended.pos_inf_tag) ]
           is_posinf
           (C.TIf (C.TVar is_posinf, infinite,
              if upper then
                (* NegInf is also an infinite upper bound (the degenerate
                   empty interval): route it to the same [infinite] arm so
                   EVERY fence over tx[`validity;`to] is FALSE — the
                   documented fail-closed law (KRD-41), review finding 2.
                   Malformed tags still TError. *)
                let is_neginf = H.fresh_var "vv_is_neginf" in
                H.bind_primop
                  C.PEq
                  [ C.TVar ext_tag;
                    C.TValue (C.VInt P.Interval.Extended.neg_inf_tag) ]
                  is_neginf
                  (C.TIf (C.TVar is_neginf, infinite, C.TError endpoint_msg))
              else
                (* `from` keeps the documented reject-on-access for every
                   infinite or nonsensical extended tag (KRD-06). *)
                C.TError endpoint_msg))))
  in
  let ext_tag_read =
    H.bind_primop C.PFstPair [ C.TVar ext_pair ] ext_tag
      (C.TContApp (k_ext, [ C.TVar ext_tag ]))
  in
  let ext_unpack =
    C.TLetCont (k_ext, [ ext_tag ], ext_tag_test, ext_tag_read)
  in
  let ext_unpack =
    H.bind_primop C.PUnConstrData [ C.TVar ext_d ] ext_pair ext_unpack
  in
  (* Bound decode: tag must be Constr 0; field 0 is the Extended. *)
  let bound_dispatch =
    H.bind_primop
      C.PEq
      [ C.TVar bound_tag; C.TValue (C.VInt P.Interval.Bound.constr_tag) ]
      bound_tag_ok
      (C.TIf (C.TVar bound_tag_ok,
         H.bind_primop C.PSndPair [ C.TVar bound_pair ] bound_fields
           (H.bind_primop C.PHeadList [ C.TVar bound_fields ] ext_d ext_unpack),
         C.TError malformed_msg))
  in
  let k_bound = H.fresh_cont "vv_k_bound" in
  let bound_tag_read =
    H.bind_primop C.PFstPair [ C.TVar bound_pair ] bound_tag
      (C.TContApp (k_bound, [ C.TVar bound_tag ]))
  in
  let bound_unpack =
    H.bind_primop C.PUnConstrData [ C.TVar bound_d ] bound_pair
      (C.TLetCont (k_bound, [ bound_tag ], bound_dispatch, bound_tag_read))
  in
  (* Interval decode: tag Constr 0 and exactly two fields. iv_pair holds
     the raw UnConstrData pair (tag, fields) — FstPair reads the tag,
     SndPair the field list. *)
  let interval_fields =
    H.bind_primop C.PSndPair [ C.TVar iv_pair ] iv_fields
      (H.bind_primop C.PTailList [ C.TVar iv_fields ] arity_tail1
         (H.bind_primop C.PTailList [ C.TVar arity_tail1 ] arity_tail2
            (H.bind_primop C.PNullList [ C.TVar arity_tail2 ] arity_exact
               (C.TIf (C.TVar arity_exact,
                  H.access_field_at iv_fields bound_idx bound_d bound_unpack,
                  C.TError malformed_msg)))))
  in
  let interval_tag_check =
    H.bind_primop
      C.PEq
      [ C.TVar iv_tag; C.TValue (C.VInt P.Interval.constr_tag) ]
      iv_tag_ok
      (C.TIf (C.TVar iv_tag_ok, interval_fields, C.TError malformed_msg))
  in
  let interval_walk =
    H.extract_txinfo_field txinfo_var P.TxInfo.valid_range range_d
      (H.bind_primop C.PUnConstrData [ C.TVar range_d ] iv_pair
         (H.bind_primop C.PFstPair [ C.TVar iv_pair ] iv_tag
            interval_tag_check))
  in
  (* The endpoint continuation is in scope for the whole walk. *)
  C.TLetCont (k_eff, [ endpoint ], finite endpoint, interval_walk)

(** The CPS term binding the view's integer quantity and continuing.
    [own] is the derived own-hash variable when the predicate mentions an
    own view ([None] otherwise — [Own_script] identities cannot occur). *)
let view_amount ~(own : C.var option) (view : T.resolved_view)
    ~(bind : C.var -> C.term) : C.term =
  let amount binding =
    let amt = H.fresh_var "vv_amount" in
    C.TLet (amt, binding, bind amt)
  in
  let party_matcher = with_party_data ~own in
  let policy_ref_of source k =
    with_identity own source (fun policy -> k (C.TVar policy))
  in
  let party_sum ~side ~(party : T.view_party) ~(policy : T.identity_source)
      ~(name_bytes : Bytes.t) =
    with_data name_bytes (fun name ->
      policy_ref_of policy (fun policy_ref ->
        party_matcher party (fun match_party ->
          match side, party.T.party with
          | T.View_outputs, T.Fixed _ ->
              (* Hex-party outputs keep the substrate lookup lowering (the
                  exact residual shape WO-VK shipped; PubKey-tag match). *)
              amount
                (H.value_paid_to_pubkey_lookup ledger_context
                   ~pkh_data_term:match_party.payload_ref
                   ~policy_data_term:policy_ref
                   ~name_data_term:(C.TVar name))
          | _ ->
              (* Own parties (either side), inputs, and reference inputs
                 walk through the lane-owned walker so the own script's
                 Script-credential tag is honored; the substrate outputs
                 lookup matches PubKey credentials only. *)
              amount
                (fold_list
                   ~prefix:(match side with
                            | T.View_outputs -> "vv_osum"
                            | T.View_inputs -> "vv_isum"
                            | T.View_reference_inputs -> "vv_risum")
                   ~field_idx:(side_field_idx side)
                   ~step:(sum_at_party_step
                             ~is_input:(side_is_txininfo side)
                             ~party:match_party ~policy_ref
                             ~name_ref:(C.TVar name))))))
  in
  match view with
  | T.View_lovelace_at (side, party) ->
      (* Lovelace is the ("", "") asset of every Value map (DEF-002). *)
      party_sum ~side ~party ~policy:T.(Fixed Bytes.empty)
        ~name_bytes:Bytes.empty
  | T.View_asset_at (side, party, cs, tn) ->
      party_sum ~side ~party ~policy:cs ~name_bytes:tn
  | T.View_asset_anywhere (cs, tn) ->
      with_data tn (fun name ->
        policy_ref_of cs (fun policy_ref ->
          amount
            (fold_list ~prefix:"vv_any" ~field_idx:P.TxInfo.outputs
               ~step:(anywhere_asset_step ~is_input:false ~policy_ref
                        ~name_ref:(C.TVar name)))))
  | T.View_reference_asset (cs, tn) ->
      (* R4RI: the same party-less fold over the reference inputs —
         read, never spent; TxInInfo rows, so the step unwraps the
         resolved TxOut at field 1. *)
      with_data tn (fun name ->
        policy_ref_of cs (fun policy_ref ->
          amount
            (fold_list ~prefix:"vv_riany" ~field_idx:P.TxInfo.reference_inputs
               ~step:(anywhere_asset_step ~is_input:true ~policy_ref
                        ~name_ref:(C.TVar name)))))
  | T.View_mint_asset (cs, tn) ->
      with_data tn (fun name ->
        policy_ref_of cs (fun policy_ref ->
          amount
            (H.mint_asset_value_lookup ledger_context
               ~policy_data_term:policy_ref ~name_data_term:(C.TVar name))))
  | T.View_mint_count_at policy ->
      (* R4MV: the per-policy mint census — the distinct token names the
         mint map carries under the policy argument ([`script] = own
         policy); absent policy reads 0. Reuses the cabol census walker
         (the same two-level map walk as the whole-mint count). *)
      policy_ref_of policy (fun policy_ref ->
        amount
          (H.count_mint_assets_under_policy_lookup ledger_context
             ~policy_data_term:policy_ref))
  | T.View_mint_count ->
      (* R4MV: the whole-mint census — the number of distinct (policy,
         token) assets the whole mint map carries. *)
      amount (H.count_mint_assets_lookup ledger_context)
  | T.View_count_at (side, party) ->
      party_matcher party (fun match_party ->
          amount
            (fold_list
               ~prefix:(match side with
                        | T.View_reference_inputs -> "vv_ricnt"
                        | _ -> "vv_cnt")
               ~field_idx:(side_field_idx side)
               ~step:(count_at_party_step ~is_input:(side_is_txininfo side)
                        ~party:match_party)))
  | T.View_datum_tag party ->
      (* WO D-K: the continuation datum's Constr tag. *)
      datum_read ~own ~party ~use:(fun datum -> datum_tag_use ~bind ~datum)
  | T.View_datum_field (party, _field_type, tag, index) ->
      (* WO D-K: the declared-tag Constr's declared-typed field — the raw
         Constr field read (the datum-module hook is the D-S lane). *)
      datum_read ~own ~party
        ~use:(fun datum ->
            datum_field_use ~declared_tag:tag ~index ~bind ~datum)
  (* The validity endpoints are lowered by [validity_endpoint] from the
     emit site (they carry an infinite-bound arm a value binding cannot
     express); they never route through here. *)
  | T.View_validity_from | T.View_validity_to ->
      invalid_arg "karda value view: validity endpoints lower as fences"

(* ------------------------------------------------------------------ *)
(* CPS: predicate tree + program assembly                              *)
(* ------------------------------------------------------------------ *)

(** Validate the ScriptContext constr and bind its TxInfo field 0 as
    {!txinfo_var} and its script-info field 2 (WO-I-K's own-identity
    source) for [body]. Malformed context = located-shaped CEK failure. *)
let bind_context ~(body : C.var -> C.var -> C.term) : C.term =
  let pair = H.fresh_var "vv_sc_pair" in
  let tag = H.fresh_var "vv_sc_tag" in
  let tag_ok = H.fresh_var "vv_sc_tag_ok" in
  let fields = H.fresh_var "vv_sc_fields" in
  let scriptinfo = H.fresh_var "vv_sc_info" in
  H.bind_primop C.PUnConstrData [ C.TVar "ctx" ] pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] tag
       (H.bind_primop
          C.PEq
          [ C.TVar tag; C.TValue (C.VInt P.ScriptContext.constr_tag) ]
          tag_ok
          (C.TIf (C.TVar tag_ok,
             H.bind_primop C.PSndPair [ C.TVar pair ] fields
               (H.access_field_at fields P.ScriptContext.script_info_idx
                  scriptinfo
                  (H.access_field_at fields P.ScriptContext.txinfo_idx
                     txinfo_var (body txinfo_var scriptinfo))),
             C.TError
               "karda value view: the context is not a Plutus V3 \
                ScriptContext"))))


let build_program ~(path : string) ~(require_message : string)
    ~(require_span : S.span) (pred : predicate) : C.term =
  let locate span term =
    C.TLocated (located_of_span ~path span, term)
  in
  let accept = C.THalt (C.TValue C.VUnit) in
  let fail = C.TError require_message in
  let k_out = H.fresh_cont "vv_k_out" in
  let result_b = H.fresh_var "vv_result" in
  (* The fence comparison exactly as written: `view OP bound` normalizes to
     bound-first PLt/PLte (the attested WO-VK emission); `bound OP view`
     emits view-first. No rewriting across the operator. The bound is the
     MATERIALIZED arithmetic bound (a var, fused from the bound side's
     arithmetic — a fence bound may itself be arithmetic:
     `deadline * 2 >= tx[`validity;`to]`). *)
  let fence_compare ~strict ~bound_first (bound : C.term) (value : C.var)
      ~(k : C.cont) : C.term =
    let op, operands =
      match strict, bound_first with
      | false, false -> (C.PLte, [ bound; C.TVar value ]) (* view >= bound *)
      | true, false -> (C.PLt, [ bound; C.TVar value ]) (* view > bound *)
      | false, true -> (C.PLte, [ C.TVar value; bound ]) (* bound >= view *)
      | true, true -> (C.PLt, [ C.TVar value; bound ]) (* bound > view *)
    in
    C.TPrimApp (op, operands, k)
  in
  (* WO-M-K: emit an integer-width arithmetic tree. Operands evaluate
     left-to-right; `` / `` lowers to [PQuotient] (UPLC ``quotientInteger``,
     truncation toward zero) and `` mod `` to [PRemainder]
     (``remainderInteger``, the dividend's sign), each behind an explicit
     zero-divisor guard whose failure is a located [TError] — the
     transaction rejects, it never returns a default (midnight DIVIDE
     house law). Constant subtrees are already folded at fusion. *)
  let rec emit_arith ~(own : C.var option) (a : arith)
      ~(k : C.var -> C.term) : C.term =
    match a with
    | ALit n ->
        (* In the host `int` domain by construction: [arith_of] refuses
           out-of-domain literals and [view_atom] refuses folded
           out-of-domain constants, so this emits a narrowed constant. *)
        let v = H.fresh_var "vv_arith_lit" in
        C.TLet (v, C.TValue (C.VInteger n), k v)
    | AParam (name, param_span) ->
        (* KRD-29: the parameter IS the leading entry binder of the CPS
           program (the applied sidecar Data substitutes it pre-optimize,
           SUB-PARAM-1); the comparison reads it through unIData. A sidecar
           value that is not integer Data fails the read at the CEK — the
           transaction rejects, it never guesses (fail-closed). *)
        let v = H.fresh_var "vv_param_int" in
        locate param_span
          (H.bind_primop C.PUnIData [ C.TVar name ] v (k v))
    | AView (view, view_span) ->
        locate view_span (view_amount ~own view ~bind:k)
    | AMul (x, y, span) ->
        emit_arith x ~own ~k:(fun xv ->
            emit_arith y ~own ~k:(fun yv ->
                let product = H.fresh_var "vv_arith_prod" in
                locate span
                  (H.bind_primop C.PMul [ C.TVar xv; C.TVar yv ] product
                     (k product))))
    | ADiv (x, y, span) ->
        emit_divmod ~own x ~y ~span ~prim:C.PQuotient ~what:"division" ~k
    | AMod (x, y, span) ->
        emit_divmod ~own x ~y ~span ~prim:C.PRemainder ~what:"modulo" ~k

  and emit_divmod ~(own : C.var option) (x : arith) ~(y : arith)
      ~(span : S.span) ~(prim : C.primop) ~(what : string)
      ~(k : C.var -> C.term) : C.term =
    emit_arith x ~own ~k:(fun xv ->
        emit_arith y ~own ~k:(fun yv ->
            let is_zero = H.fresh_var "vv_arith_zero" in
            let k_zero = H.fresh_cont "vv_k_zero" in
            let quotient = H.fresh_var "vv_arith_quot" in
            locate span
              (C.TLetCont
                 ( k_zero,
                   [ is_zero ],
                   C.TIf
                     ( C.TVar is_zero,
                       C.TError
                         (Printf.sprintf
                            "karda %s by zero at runtime: the transaction \
                             rejects (fail-closed)"
                            what),
                       H.bind_primop prim
                         [ C.TVar xv; C.TVar yv ]
                         quotient (k quotient) ),
                     C.TPrimApp
                       ( C.PEq,
                         [ C.TVar yv; C.TValue (C.VInt 0) ],
                         k_zero )))))
  in
  (* The bound-side arithmetic of a fence or datum atom — the side that does
     NOT carry the view ([view_atom] admits exactly one view-carrying side,
     and for these atoms it is a bare view). *)
  let bound_arith_of (a : atom) =
    if arith_mentions_view a.left then a.right else a.left
  in
  let rec emit ~(own : C.var option) (pred : predicate)
      ~(k_target : C.cont) : C.term =
    match pred with
    | Atom a -> (
        locate a.span
          (let views = arith_views a.left @ arith_views a.right in
           let first_view kind = List.find_opt kind views in
           match
             first_view (function
                 | T.View_validity_from | T.View_validity_to -> true
                 | _ -> false)
           with
           | Some view ->
               (* The T-K fence emission: the endpoint from
                  [validity_endpoint]; the BOUND from the other arith side,
                  materialized through the arithmetic emission (constants
                  fold at fusion; the typing layer keeps fence bounds
                  view-free). *)
               let upper = (view = T.View_validity_to) in
               emit_arith ~own (bound_arith_of a) ~k:(fun bound ->
                   validity_endpoint ~upper
                     ~finite:(fun endpoint ->
                       fence_compare ~strict:a.strict
                         ~bound_first:a.bound_first (C.TVar bound) endpoint
                         ~k:k_target)
                     ~infinite:
                       (if upper then
                          (* The fail-closed infinite-upper corner
                             (gap-closure T-K): a fence demanding a finite
                             upper bound is FALSE when the interval's upper
                             bound is infinite — never a wall-clock read,
                             never a sentinel integer. *)
                          C.TContApp (k_target, [ C.TValue (C.VBool false) ])
                        else
                          (* KRD-06/KRD-09: the documented view rejects an
                             infinite bound on access — no readable lower
                             endpoint exists. *)
                          C.TError
                            "karda validity view: the validity lower bound \
                             is infinite"))
           | None -> (
               match
                 first_view (function
                     | T.View_datum_tag _ | T.View_datum_field _ -> true
                     | _ -> false)
               with
               | Some view -> (
                   (* The D-K datum emission: [datum_read] with the party
                      from the view; the bound side arith-materialized;
                      Cmp_eq emits PEq over the datum value and the
                      materialized bound (the exact next state, now with
                      arithmetic bounds), [>=]/[>] keep HEAD's comparison
                      order. *)
                   let compare_value (value : C.var) : C.term =
                     emit_arith ~own (bound_arith_of a) ~k:(fun bound ->
                         let op =
                           match a.cmp with
                           | Cmp_ge -> C.PLte
                           | Cmp_gt -> C.PLt
                           | Cmp_eq -> C.PEq
                         in
                         let operands =
                           match a.cmp with
                           | Cmp_eq -> [ C.TVar value; C.TVar bound ]
                           | Cmp_ge | Cmp_gt ->
                               if a.bound_first
                               then [ C.TVar value; C.TVar bound ]
                               else [ C.TVar bound; C.TVar value ]
                         in
                         C.TPrimApp (op, operands, k_target))
                   in
                   match view with
                   | T.View_datum_tag party ->
                       datum_read ~own ~party
                         ~use:(fun datum ->
                             datum_tag_use ~bind:compare_value ~datum)
                   | T.View_datum_field (party, _field_type, tag, index) ->
                       datum_read ~own ~party
                         ~use:(fun datum ->
                             datum_field_use ~declared_tag:tag ~index
                               ~bind:compare_value ~datum)
                   | _ ->
                       (* Unreachable: the datum dispatch selected a datum
                          view. *)
                       invalid_arg
                         "karda value view: datum dispatch on a non-datum view")
               | None ->
                   (* The ordinary value views (WO-VK/I-K/M-P/M-K): the
                      arithmetic CPS emission of left and right (mul/div/mod
                      with the located zero-divisor TError), then HEAD's
                      comparison emission by cmp — [>=]/[>] map to
                      PLte/PLt over [bound; view] ([rv; lv]: the right side
                      is the bound, the view on the left), [=] to PEq in
                      natural order ([view; bound]). The ordinary views
                      never take the bound-first spelling ([view_atom]
                      refuses it), so operand order is fixed here. *)
                   emit_arith ~own a.left ~k:(fun lv ->
                       emit_arith ~own a.right ~k:(fun rv ->
                           let op =
                             match a.cmp with
                             | Cmp_ge -> C.PLte
                             | Cmp_gt -> C.PLt
                             | Cmp_eq -> C.PEq
                           in
                           let operands =
                             match a.cmp with
                             | Cmp_eq -> [ C.TVar lv; C.TVar rv ]
                             | Cmp_ge | Cmp_gt -> [ C.TVar rv; C.TVar lv ]
                           in
                           C.TPrimApp (op, operands, k_target))))))
    | And (left, right) ->
        let left_b = H.fresh_var "vv_and_l" in
        let k_left = H.fresh_cont "vv_k_and_l" in
        C.TLetCont (k_left, [ left_b ],
          C.TIf (C.TVar left_b, emit ~own right ~k_target,
            C.TContApp (k_target, [ C.TValue (C.VBool false) ])),
          emit ~own left ~k_target:k_left)
    | Or (left, right) ->
        let left_b = H.fresh_var "vv_or_l" in
        let k_left = H.fresh_cont "vv_k_or_l" in
        C.TLetCont (k_left, [ left_b ],
          C.TIf (C.TVar left_b,
            C.TContApp (k_target, [ C.TValue (C.VBool true) ]),
            emit ~own right ~k_target),
          emit ~own left ~k_target:k_left)
  in
  (* WO-I-K: the own-derivation demand scans the ARITHMETIC trees — an
     own-script view may sit anywhere on the read side (`paid / mine` at
     the own script), so every AView maps through [view_mentions_own] and
     every arithmetic node recurses. A predicate with no own-view never
     derives the hash (view-free failure behavior is unchanged). *)
  let rec arith_mentions_own (a : arith) =
    match a with
    | ALit _ -> false
    | AView (view, _) -> view_mentions_own view
    | AParam _ -> false
    | AMul (x, y, _) | ADiv (x, y, _) | AMod (x, y, _) ->
        arith_mentions_own x || arith_mentions_own y
  in
  let rec mentions_own = function
    | Atom a -> arith_mentions_own a.left || arith_mentions_own a.right
    | And (left, right) | Or (left, right) ->
        mentions_own left || mentions_own right
  in
  let predicate own =
    C.TLetCont (k_out, [ result_b ],
      C.TIf (C.TVar result_b, accept, fail),
      emit ~own pred ~k_target:k_out)
  in
  locate require_span
    (bind_context ~body:(fun txinfo scriptinfo ->
         if mentions_own pred then
           derive_own_credential ~txinfo ~scriptinfo
             ~found:(fun own -> predicate (Some own))
         else predicate None))

(* ------------------------------------------------------------------ *)
(* Compile                                                             *)
(* ------------------------------------------------------------------ *)

(** Compile a fused value-view program.

    Without a parameter block this is the pre-KRD-29 route byte-for-byte
    ([params ["ctx"]], no [script_params] in the config). With a block, the
    declared names become the program's LEADING entry binders (the instance
    keeps exactly [ctx] after application — SUB-PARAM-1's binder-order law)
    and the deployment sidecar supplies their values:

    - [params_sidecar] given — [Apply_params.parse_and_bind] matches the
      sidecar against the declaration (unknown/missing/duplicate/
      out-of-order names and count mismatches are the P0 BE-PARAM located
      errors, carried as the outcome's diagnostics with their sidecar
      positions); a bound sidecar emits the APPLIED instance, the only
      deployable artifact, hash-after-apply.
    - no sidecar — the declared-unvalued AUDIT posture: the full curried
      form plus the backend's [BE-PARAM-AUDIT] warning that it is not
      deployable. Never a silent plain compile. *)
let compile_with ?requested_optimization ?(params_sidecar : (string * string) option)
    ~(path : string) ~(source : string) (program : S.program) :
    (Compile.compile_outcome, T.error) result =
  let declared_params =
    match S.declared_params program with
    | None -> []
    | Some names -> List.map (fun (n : string S.located) -> n.node) names
  in
  let finish ~(script_params : Backend_config.script_param list) pred message
      require_span =
    let body =
      build_program ~path ~require_message:message ~require_span pred
    in
    let cps_program =
      Cps_builder.program ~name:"karda-value-view"
        ~params:(declared_params @ [ "ctx" ]) ~body ()
    in
    let purpose =
      match S.declared_purpose program with
      | Some (purpose, _) -> Some purpose
      | None -> Some Cabol_kernel.Script_context.Spending
    in
    let input : Backend_input.t =
      { Backend_input.program = cps_program;
        source_files = [ { Backend_input.path; content = Some source } ];
        field_strategy = Backend_input.No_fields;
        language_id = "karda";
        language_version = "0.0.0";
        purpose;
        source_map_locs = None }
    in
    let config =
      let c = Backend_config.default () in
      { c with
        Backend_config.language_id = "karda";
        language_version = "0.0.0";
        compiler_version = "karda-value-view";
        deterministic_seed = "karda-value-view";
        residual_mode = Some Arts.Residual;
        emit_source_map = true;
        script_params }
    in
    let outcome = Compile.compile_from_cps ?requested_optimization config input in
    match outcome.artifacts with
    | None ->
        let backend_message =
          String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
        in
        make_error code_backend require_span
          (if backend_message = "" then
             "value-view backend produced no artifact"
           else backend_message)
    | Some _ -> Ok outcome
  in
  match T.check_program program with
  | Error _ as e -> e
  | Ok checked -> (
      match I.lower_program checked with
      | Error _ as e -> e
      | Ok plan -> (
          match fuse_plan plan with
          | Error _ as e -> e
          | Ok (pred, message, require_span) ->
              if declared_params = [] then
                (* No declaration: the pre-KRD-29 route, byte-identical
                   (script_params = [] is the substrate's plain-compile
                   identity). *)
                finish
                  ~script_params:(Backend_config.default ()).script_params
                  pred message require_span
              else
                match params_sidecar with
                | Some (sidecar_path, sidecar_text) -> (
                    match
                      Cabol_backend.Apply_params.parse_and_bind
                        ~declared:declared_params
                        ~path:sidecar_path ~text:sidecar_text
                    with
                    | Error diags ->
                        (* Sidecar refusal: the P0 BE-PARAM codes with their
                           own sidecar locations, as the outcome's
                           diagnostics. No artifact — a mismatched deployment
                           file never compiles to anything. *)
                        Ok { Compile.artifacts = None; diagnostics = diags }
                    | Ok script_params -> (
                        (* Ruling of 2026-10-13: every parameter is read as
                           an integer, so a sidecar value that is not
                           integer Data is BE-PARAM-TYPE, no artifact. *)
                        let expect =
                          List.map
                            (fun name ->
                              { Cabol_backend.Apply_params.pe_name = name;
                                pe_shape = Cabol_backend.Apply_params.Integer_data;
                                pe_label =
                                  "must be an integer (Karda reads every \
                                   parameter as an integer)" })
                            declared_params
                        in
                        match
                          Cabol_backend.Apply_params.check_types
                            ~sidecar:(sidecar_path, sidecar_text) ~expect
                            script_params
                        with
                        | [] -> finish ~script_params pred message require_span
                        | diags ->
                            Ok { Compile.artifacts = None; diagnostics = diags }))
                | None ->
                    (* Declared but unvalued: the curried AUDIT form plus the
                       backend's BE-PARAM-AUDIT warning (not deployable) —
                       SUB-PARAM-1's declared-unvalued posture. *)
                    let script_params =
                      List.map
                        (fun name ->
                          { Backend_config.sp_name = name; sp_data = None })
                        declared_params
                    in
                    finish ~script_params pred message require_span))

let compile ?params_sidecar ~path ~source __p1 =
  compile_with ?params_sidecar ~path ~source __p1

