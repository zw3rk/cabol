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

   A view is a READ, not a fold exposed to user code: the only attested
   consumption is a require comparison whose left side is (arithmetic over)
   an integer view and whose right side is an integer bound — a literal, a
   name bound to one, or WO-M-K `*` / `/` / `mod` arithmetic over literals
   and integer views (>=, or the attested strict `>` of KRD-16), composed
   with `&` / `|`. Anything else is a located KARD-E2704 refusal.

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
   are quantity 0. The `script` party never reaches this
   route: typing refuses it (KARD-E2705) until own-script identity lands;
   it is never approximated. *)

module S = Syntax
module T = Typed
module I = Array_ir
module C = Cabol_cps.Cps_ast
module H = Cabol_cps.Transform_v3_helpers
module Ctx = Cabol_cps.Transform_context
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

type atom = {
  left : arith;   (* the read side: carries the tx[...] view *)
  strict : bool;  (* false = >=, true = > *)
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
      | S.Purpose _ | S.Require_always_accept _ -> false)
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
  | AMul (x, y, _) | ADiv (x, y, _) | AMod (x, y, _) ->
      arith_mentions_view x || arith_mentions_view y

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
  | ALit _ | AView _ -> None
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
  | I.Greater_equal (l, r) -> view_atom env op l r false
  | I.Greater_than (l, r) -> view_atom env op l r true
  | _ ->
      make_error code_not_comparison (I.span op)
        "a tx[...] view is a read: consume it in require as `tx[...] >= literal` (or the attested strict `>`, composed with `&` / `|`); this predicate is not a view comparison"

and view_atom env op l r strict =
  let l = resolve env l and r = resolve env r in
  let right_is_view =
    match I.node r with I.Value_view _ -> true | _ -> false
  in
  if right_is_view then
    make_error code_not_comparison (I.span op)
      "a tx[...] view comparison is `tx[...] >= literal` (view on the left, integer literal on the right)"
  else
    match arith_of env l, arith_of env r with
    | Error e, _ | _, Error e -> Error e
    | Ok left, Ok right ->
        if not (arith_mentions_view left) then
          make_error code_not_comparison (I.span op)
            "this comparison has no tx[...] view; the value-view route only lowers view comparisons"
        else
          let left = fold_arith left and right = fold_arith right in
          match domain_refusal (I.span op) left with
          | Some error -> Error error
          | None -> (
              match domain_refusal (I.span op) right with
              | Some error -> Error error
              | None -> Ok (Atom { left; strict; right; span = I.span op }))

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

(** [true] when a TxOut's payment credential is the PubKey credential
    [pkh_ref] (Data): Address = Constr [cred; stake], PubKey cred = tag 0
    with the hash in its first field. *)
let when_at_pubkey ~(out_flds : C.var) ~(pkh_ref : C.term)
    ~(if_match : C.term) ~(if_no : C.term) : C.term =
  let addr_d = H.fresh_var "vv_addr_d" in
  let addr_flds = H.fresh_var "vv_addr_flds" in
  let cred_d = H.fresh_var "vv_cred_d" in
  let cred_pair = H.fresh_var "vv_cred_pair" in
  let cred_tag = H.fresh_var "vv_cred_tag" in
  let is_pubkey = H.fresh_var "vv_is_pk" in
  let k_tag = H.fresh_cont "vv_k_tag" in
  let cred_flds = H.fresh_var "vv_cred_flds" in
  let actual_pkh = H.fresh_var "vv_actual_pkh" in
  let matched = H.fresh_var "vv_pkh_eq" in
  let k_eq = H.fresh_cont "vv_k_eq" in
  (* hash equality of the pubkey credential's first field *)
  let hash_equal =
    C.TLetCont (k_eq, [ matched ],
      C.TIf (C.TVar matched, if_match, if_no),
      C.TPrimApp (C.PEqualsData, [ C.TVar actual_pkh; pkh_ref ], k_eq))
  in
  let hash_of_cred =
    H.bind_primop C.PHeadList [ C.TVar cred_flds ] actual_pkh hash_equal
  in
  let pubkey_branch =
    H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds hash_of_cred
  in
  let tag_test =
    C.TPrimApp (C.PEq, [ C.TVar cred_tag; C.TValue (C.VInt 0) ], k_tag)
  in
  let cred_dispatch =
    C.TLetCont (k_tag, [ is_pubkey ],
      C.TIf (C.TVar is_pubkey, pubkey_branch, if_no),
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
    resolved inputs carried by a pubkey address.  Mirrors the substrate
    walk shape: the per-element delta is computed as a value (0 or the
    read amount) and the recursion happens once, outside the branch. *)
let sum_at_pubkey_step ~is_input ~(pkh_ref : C.term) ~(policy_ref : C.term)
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
        when_at_pubkey ~out_flds ~pkh_ref ~if_match:(read_amount out_flds)
          ~if_no:(C.TValue (C.VInt 0)))
  in
  C.TLet (delta, delta_term,
    C.TLetCont (k_add, [ new_acc ], recurse,
      C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar delta ], k_add)))

(** Count the outputs/inputs carried by a pubkey address. *)
let count_at_pubkey_step ~is_input ~(pkh_ref : C.term) ~(head : C.var)
    ~(acc : C.var) ~(self : C.var) ~(lst : C.var) : C.term =
  let delta = H.fresh_var "vv_cnt_delta" in
  let new_acc = H.fresh_var "vv_cnt_acc1" in
  let k_add = H.fresh_cont "vv_cnt_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  let delta_term =
    txout_flds_of_head ~prefix:"vv_cnt" ~is_input ~head
      ~continue:(fun out_flds ->
        when_at_pubkey ~out_flds ~pkh_ref ~if_match:(C.TValue (C.VInt 1))
          ~if_no:(C.TValue (C.VInt 0)))
  in
  C.TLet (delta, delta_term,
    C.TLetCont (k_add, [ new_acc ], recurse,
      C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar delta ], k_add)))

(** Sum one asset across every output, no address filter. *)
let anywhere_asset_step ~(policy_ref : C.term) ~(name_ref : C.term)
    ~(head : C.var) ~(acc : C.var) ~(self : C.var) ~(lst : C.var) : C.term =
  let out_flds = H.fresh_var "vv_any_oflds" in
  let value_d = H.fresh_var "vv_any_value" in
  let outer_pairs = H.fresh_var "vv_any_outer" in
  let amt = H.fresh_var "vv_any_amt" in
  let new_acc = H.fresh_var "vv_any_acc1" in
  let k_add = H.fresh_cont "vv_any_k_add" in
  let recurse = walk_tail ~self ~lst ~new_acc in
  H.unpack_constr_fields head out_flds
    (H.access_field_at out_flds P.TxOut.value value_d
       (H.bind_primop C.PUnMapData [ C.TVar value_d ] outer_pairs
          (C.TLet
             ( amt,
               H.value_of_asset_lookup ~policy_data_term:policy_ref
                 ~name_data_term:name_ref (C.TVar outer_pairs),
               C.TLetCont (k_add, [ new_acc ], recurse,
                 C.TPrimApp (C.PAdd, [ C.TVar acc; C.TVar amt ], k_add)) ))))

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

(** The CPS term binding the view's integer quantity and continuing. *)
let view_amount (view : T.resolved_view) ~(bind : C.var -> C.term) :
    C.term =
  let amount binding =
    let amt = H.fresh_var "vv_amount" in
    C.TLet (amt, binding, bind amt)
  in
  let pubkey_sum ~side ~(party_bytes : Bytes.t) ~(policy_bytes : Bytes.t)
      ~(name_bytes : Bytes.t) =
    with_data party_bytes (fun pkh ->
      with_data policy_bytes (fun policy ->
        with_data name_bytes (fun name ->
          let binding =
            match side with
            | T.View_outputs ->
                H.value_paid_to_pubkey_lookup Ctx.empty_context
                  ~pkh_data_term:(C.TVar pkh)
                  ~policy_data_term:(C.TVar policy)
                  ~name_data_term:(C.TVar name)
            | T.View_inputs ->
                fold_list ~prefix:"vv_isum" ~field_idx:P.TxInfo.inputs
                  ~step:(sum_at_pubkey_step ~is_input:true
                            ~pkh_ref:(C.TVar pkh)
                            ~policy_ref:(C.TVar policy)
                            ~name_ref:(C.TVar name))
          in
          amount binding)))
  in
  match view with
  | T.View_lovelace_at (side, party) ->
      (* Lovelace is the ("", "") asset of every Value map (DEF-002). *)
      pubkey_sum ~side ~party_bytes:party.T.party_bytes
        ~policy_bytes:Bytes.empty ~name_bytes:Bytes.empty
  | T.View_asset_at (side, party, cs, tn) ->
      pubkey_sum ~side ~party_bytes:party.T.party_bytes ~policy_bytes:cs
        ~name_bytes:tn
  | T.View_asset_anywhere (cs, tn) ->
      with_data cs (fun policy ->
        with_data tn (fun name ->
          amount
            (fold_list ~prefix:"vv_any" ~field_idx:P.TxInfo.outputs
               ~step:(anywhere_asset_step ~policy_ref:(C.TVar policy)
                        ~name_ref:(C.TVar name)))))
  | T.View_mint_asset (cs, tn) ->
      with_data cs (fun policy ->
        with_data tn (fun name ->
          amount
            (H.mint_asset_value_lookup Ctx.empty_context
               ~policy_data_term:(C.TVar policy)
               ~name_data_term:(C.TVar name))))
  | T.View_count_at (side, party) ->
      with_data party.T.party_bytes (fun pkh ->
        amount
          (fold_list ~prefix:"vv_cnt"
             ~field_idx:(side_field_idx side)
             ~step:(count_at_pubkey_step
                       ~is_input:(side = T.View_inputs)
                       ~pkh_ref:(C.TVar pkh))))

(* ------------------------------------------------------------------ *)
(* CPS: predicate tree + program assembly                              *)
(* ------------------------------------------------------------------ *)

(** Validate the ScriptContext constr and bind its TxInfo field 0 as
    {!txinfo_var}. Malformed context = located-shaped CEK failure. *)
let bind_context ~(body : C.term) : C.term =
  let pair = H.fresh_var "vv_sc_pair" in
  let tag = H.fresh_var "vv_sc_tag" in
  let tag_ok = H.fresh_var "vv_sc_tag_ok" in
  let fields = H.fresh_var "vv_sc_fields" in
  H.bind_primop C.PUnConstrData [ C.TVar "ctx" ] pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] tag
       (H.bind_primop
          C.PEq
          [ C.TVar tag; C.TValue (C.VInt P.ScriptContext.constr_tag) ]
          tag_ok
          (C.TIf (C.TVar tag_ok,
             H.bind_primop C.PSndPair [ C.TVar pair ] fields
               (H.access_field_at fields 0 txinfo_var body),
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
  (* WO-M-K: emit an integer-width arithmetic tree. Operands evaluate
     left-to-right; `` / `` lowers to [PQuotient] (UPLC ``quotientInteger``,
     truncation toward zero) and `` mod `` to [PRemainder]
     (``remainderInteger``, the dividend's sign), each behind an explicit
     zero-divisor guard whose failure is a located [TError] — the
     transaction rejects, it never returns a default (midnight DIVIDE
     house law). Constant subtrees are already folded at fusion. *)
  let rec emit_arith (a : arith) ~(k : C.var -> C.term) : C.term =
    match a with
    | ALit n ->
        (* In the host `int` domain by construction: [arith_of] refuses
           out-of-domain literals and [view_atom] refuses folded
           out-of-domain constants, so this emits a narrowed constant. *)
        let v = H.fresh_var "vv_arith_lit" in
        C.TLet (v, C.TValue (C.VInteger n), k v)
    | AView (view, view_span) -> locate view_span (view_amount view ~bind:k)
    | AMul (x, y, span) ->
        emit_arith x ~k:(fun xv ->
            emit_arith y ~k:(fun yv ->
                let product = H.fresh_var "vv_arith_prod" in
                locate span
                  (H.bind_primop C.PMul [ C.TVar xv; C.TVar yv ] product
                     (k product))))
    | ADiv (x, y, span) ->
        emit_divmod x ~y ~span ~prim:C.PQuotient ~what:"division" ~k
    | AMod (x, y, span) ->
        emit_divmod x ~y ~span ~prim:C.PRemainder ~what:"modulo" ~k

  and emit_divmod (x : arith) ~(y : arith) ~(span : S.span)
      ~(prim : C.primop) ~(what : string) ~(k : C.var -> C.term) : C.term =
    emit_arith x ~k:(fun xv ->
        emit_arith y ~k:(fun yv ->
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
  let rec emit (pred : predicate) ~(k_target : C.cont) : C.term =
    match pred with
    | Atom a ->
        locate a.span
          (emit_arith a.left ~k:(fun lv ->
               emit_arith a.right ~k:(fun rv ->
                   C.TPrimApp
                     ( (if a.strict then C.PLt else C.PLte),
                       [ C.TVar rv; C.TVar lv ],
                       k_target ))))
    | And (left, right) ->
        let left_b = H.fresh_var "vv_and_l" in
        let k_left = H.fresh_cont "vv_k_and_l" in
        C.TLetCont (k_left, [ left_b ],
          C.TIf (C.TVar left_b, emit right ~k_target,
            C.TContApp (k_target, [ C.TValue (C.VBool false) ])),
          emit left ~k_target:k_left)
    | Or (left, right) ->
        let left_b = H.fresh_var "vv_or_l" in
        let k_left = H.fresh_cont "vv_k_or_l" in
        C.TLetCont (k_left, [ left_b ],
          C.TIf (C.TVar left_b,
            C.TContApp (k_target, [ C.TValue (C.VBool true) ]),
            emit right ~k_target),
          emit left ~k_target:k_left)
  in
  locate require_span
    (bind_context
       ~body:(C.TLetCont (k_out, [ result_b ],
                 C.TIf (C.TVar result_b, accept, fail),
                 emit pred ~k_target:k_out)))

(* ------------------------------------------------------------------ *)
(* Compile                                                             *)
(* ------------------------------------------------------------------ *)

let compile ~(path : string) ~(source : string) (program : S.program) :
    (Compile.compile_outcome, T.error) result =
  match T.check_program program with
  | Error _ as e -> e
  | Ok checked -> (
      match I.lower_program checked with
      | Error _ as e -> e
      | Ok plan -> (
          match fuse_plan plan with
          | Error _ as e -> e
          | Ok (pred, message, require_span) ->
              let body =
                build_program ~path ~require_message:message
                  ~require_span pred
              in
              let cps_program =
                Cps_builder.program ~name:"karda-value-view"
                  ~params:[ "ctx" ] ~body ()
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
                  emit_source_map = true }
              in
              let outcome = Compile.compile_from_cps config input in
              match outcome.artifacts with
              | None ->
                  let backend_message =
                    String.concat "; "
                      (List.map Cabol_backend.Diagnostic.to_string
                         outcome.diagnostics)
                  in
                  make_error code_backend require_span
                    (if backend_message = "" then
                       "value-view backend produced no artifact"
                     else backend_message)
              | Some _ -> Ok outcome))
