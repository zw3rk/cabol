include Typed_schema

(** {1 Checked TxInfo value views} *)

(** Which TxInfo list a view walks. [View_reference_inputs] is the R4RI
    census domain (2026-10-13): TxInfo field 1, read never spent. *)
type view_side = View_outputs | View_inputs | View_reference_inputs

(** Where a view identity argument comes from (WO-I-K): a width-decoded hex
    literal, or the running script's own identity — read from the
    ScriptContext's script info at lowering, never invented. *)
type identity_source =
  | Fixed of Bytes.t
  | Own_script

(** A party resolved from a view argument with its argument span.  The
    symbolic [`` `script ``] party resolves to {!identity_source.Own_script};
    the lowering derives the script credential from the context and matches
    it typed (script-credential tag) and bytewise (payload equality). *)
type view_party = {
  party : identity_source;
  party_span : Syntax.span;
}

(** A fully resolved view: domain/key spellings checked, identity arguments
    resolved.  This value is what the lowering consumes. *)
type resolved_view =
  | View_lovelace_at of view_side * view_party
  | View_asset_at of view_side * view_party * identity_source * Bytes.t
      (** Outputs/inputs (cs, tn) sum at a party credential. *)
  | View_asset_anywhere of identity_source * Bytes.t
      (** Outputs (cs, tn) sum across every output, no address filter. *)
  | View_reference_asset of identity_source * Bytes.t
      (** R4RI (2026-10-13): the party-less (cs, tn) sum over the reference
          inputs — the fold half of the reference-input census class. *)
  | View_mint_asset of identity_source * Bytes.t
      (** (cs, tn) minted quantity (negative when burned). *)
  | View_count_at of view_side * view_party
  | View_mint_count_at of identity_source
      (** R4MV: distinct token names minted under the policy argument in
          the mint map (the per-policy mint census; [`script] = own
          policy). *)
  | View_mint_count
      (** R4MV: distinct (policy, token) assets in the whole mint map. *)
  | View_datum_tag of view_party
      (** WO D-K: the Constr tag of the unique datum-carrying output's datum
          at a party credential (script credentials first by spelling; pubkey
          outputs carrying inline datums read the same way). *)
  | View_datum_field of
      view_party * datum_field_type * Z.t * Z.t
      (** WO D-K: the declared-tag Constr's field [index], read with the
          inline declared field type (the raw Constr field read until the
          shared datum-module library resolves module shapes). *)

  | View_validity_from
      (** `` tx[`validity;`from] `` — effective finite lower bound: closed
          t→t, open t→t+1 ms; infinite/malformed rejected on access. *)
  | View_validity_to
      (** `` tx[`validity;`to] `` — effective finite upper bound: closed
          t→t, open t→t−1 ms; an infinite upper bound has no readable
          value, so every fence over it fails closed. *)


(** The inline declared field type of a [View_datum_field] read.  Exactly one
    value today — integer fields, the only policy-bound comparable — because
    the shared datum-module library (lane D-S) has not landed; the variant is
    the hook the module shapes plug into. *)
and datum_field_type = Datum_field_int

(** WO-M-K arithmetic kinds. [Mul] spells `` * ``; [Div] spells `` / `` and
    truncates toward zero (UPLC ``quotientInteger``); [Mod] spells
    `` left mod right `` and carries the left operand's sign (UPLC
    ``remainderInteger``) — the pair satisfies
    ``(a / b) * b + a mod b = a`` for every sign combination. The percent
    sign is the canonical line comment, so `%` is not a spelling. *)
type arith = Mul | Div | Mod

type checked_expr = {
  source : Syntax.expr Syntax.located;
  typ : typ;
  form : checked_form;
}

and checked_form =
  | Checked_string_literal of string
  | Checked_integer_literal of Z.t
  | Checked_array_literal of checked_expr list
  | Checked_name of string
  | Checked_projection
  | Checked_int_each of checked_expr
  | Checked_credential_each of checked_expr
  | Checked_lovelace_of of checked_expr
  | Checked_sha256_of of checked_expr
  | Checked_equality_each of checked_expr * checked_expr
  | Checked_equality of checked_expr * checked_expr
  | Checked_mask_where of checked_expr * checked_expr
  | Checked_reduction of Syntax.reduction * checked_expr
  | Checked_membership of checked_expr * checked_expr
  | Checked_greater_equal of checked_expr * checked_expr
  | Checked_greater_than of checked_expr * checked_expr
      (** Strict-after, typed only when a value view is an operand: the
          value-view route lowers it (PLt); every other route keeps refusing
          [>] with KARD-E2511, so this form is unreachable there. *)
  | Checked_arith of arith * checked_expr * checked_expr
      (** [Mul]/[Div]/[Mod] over scalar integer widths ([Integer], and
          [Lovelace] where the unit table keeps the result a width). The
          value-view route lowers these in require comparisons; every other
          route refuses them at its own idiom gate. *)
  | Checked_boolean_and of checked_expr * checked_expr
  | Checked_boolean_or of checked_expr * checked_expr
  | Checked_value_view of resolved_view
  | Checked_lookup of checked_expr * checked_expr * checked_expr option
  | Checked_param of string
      (** KRD-29: a declared script parameter referenced by name (its
          [params:`name] block entry). Typed [Integer]: the untyped
          declaration's sidecar Data is consumed through unIData at the
          comparison (any non-integer Data fails the read fail-closed at the
          CEK). Lowered only by the value-view route as the leading entry
          binder; the applied value substitutes it at compile time
          (SUB-PARAM-1) — never a source literal. *)

type checked_binding = {
  source_binding : Syntax.binding Syntax.located;
  value : checked_expr;
}

type checked_require = {
  source_require : Syntax.require Syntax.located;
  predicate : checked_expr;
}

type checked_statement =
  | Checked_binding of checked_binding
  | Checked_require of checked_require
  | Checked_require_always_accept of string Syntax.located
  | Checked_params of string Syntax.located list
      (** The KRD-29 parameter block, validated (name laws below) and carried
          so every route sees the declaration; produces no operation. *)

type checked_program = checked_statement list

type resolver_state = {
  states : (string * [ `Visiting | `Done ]) list;
  values : (string * checked_expr) list;
}

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

exception Refuse of error

let error ~code (expression : Syntax.expr Syntax.located) message :
    (checked_expr, error) result =
  Error { code; span = expression.Syntax.span; message }

let find_projection schema path =
  List.find_opt (fun (projection : projection) -> projection.path = path)
    schema.projections

let find_keyed_projection schema path =
  List.find_opt (fun (projection : keyed_projection) -> projection.path = path)
    schema.keyed_projections

let find_scalar_projection schema path =
  List.find_opt (fun (projection : scalar_projection) -> projection.path = path)
    schema.scalar_projections

let shape_of_type = function
  | Shaped_array (_, shape) | Option_array (_, shape) -> Some shape
  | Array (_, axis) -> Some { axis; bound = Unbounded }
  | Scalar _ | Keyed_array _ | Option _ -> None

(** [const_value ~names checked] folds a compile-time-constant integer
    expression: an integer literal, a name bound (transitively) to one, or
    WO-M-K arithmetic over those (division and modulo fold with the
    surface's documented truncating semantics; a constant zero divisor
    folds to [None] — the zero check refuses it before folding matters).
    GEN-3 admitted literals; WO-M-K extends the same "carries no unit"
    property to constant arithmetic trees, which only exist through the new
    `` * `` / `` / `` / `` mod `` forms, so no previously rejected program
    becomes accepted except through the new forms. *)
let rec const_value ~names (checked : checked_expr) : Z.t option =
  match checked.form with
  | Checked_integer_literal value -> Some value
  | Checked_name name -> (
      match List.assoc_opt name names with
      | Some bound -> const_value ~names bound
      | None -> None)
  | Checked_arith (op, left, right) -> (
      match const_value ~names left, const_value ~names right with
      | Some left_value, Some right_value -> (
          match op with
          | Mul -> Some (Z.mul left_value right_value)
          | Div ->
              if Z.sign right_value = 0 then None
              else Some (Z.div left_value right_value)
          | Mod ->
              if Z.sign right_value = 0 then None
              else Some (Z.rem left_value right_value))
      | _ -> None)
  | _ -> None

(** GEN-3: an integer literal — or a name bound (transitively) to one — may
    take the unit of the other comparison operand. Shared by the
    greater-equal and view greater-than rules. WO-M-K: a constant
    arithmetic tree over those (`` price * qty ``) has the same property —
    its value is fixed at compile time from literals — so it carries no
    unit either. A constant zero divisor is refused by the arithmetic rule
    before any comparison sees the tree. KRD-29: a declared script
    parameter has the same unit-free property — it is the deployment
    sidecar's Data read as an arbitrary-precision integer at the
    comparison (unIData), never a source constant — so `` paid >= minimum
    `` types exactly like `` paid >= 100 ``. *)
let rec is_unit_literal ~names expression =
  match expression.Syntax.node with
  | Syntax.Integer_literal _ -> true
  | Syntax.Name name -> (
      match List.assoc_opt name names with
      | Some bound -> (
          match bound.form with
          | Checked_integer_literal _ -> true
          | Checked_param _ -> true
          | Checked_name _ -> is_unit_literal ~names bound.source
          | Checked_arith (_, left, right) ->
              is_unit_literal ~names left.source
              && is_unit_literal ~names right.source
          | _ -> false)
      | None -> false)
  | Syntax.Mul (left, right) | Syntax.Div (left, right)
  | Syntax.Mod (left, right) ->
      is_unit_literal ~names left && is_unit_literal ~names right
  | _ -> false

(** [true] when the expression is a checked TxInfo value view — directly,
    through a name bound to one, or inside WO-M-K arithmetic — the only
    operand kind whose strict [>] the typing layer admits (the value-view
    route lowers it; KRD-16 attests strict-after over checked views). *)
let rec is_view_operand ~names expression =
  match expression.Syntax.node with
  | Syntax.Value_view _ -> true
  | Syntax.Name name -> (
      match List.assoc_opt name names with
      | Some bound -> (
          match bound.form with
          | Checked_value_view _ -> true
          | Checked_arith (_, left, right) ->
              is_view_operand ~names left.source
              || is_view_operand ~names right.source
          | _ -> false)
      | None -> false)
  | Syntax.Mul (left, right) | Syntax.Div (left, right)
  | Syntax.Mod (left, right) ->
      is_view_operand ~names left || is_view_operand ~names right
  | _ -> false

(** KRD-E2700..E2704 — checked-at-access resolution of one TxInfo value view.
    Unknown domain/key spellings, wrong argument arities, and malformed
    identity literals are located refusals at the view's own spans, mirroring
    how the validity view rejects malformed bounds on access (KRD-06).
    Absent-ledger-asset semantics (quantity 0) belong to the lowering; a
    malformed identity never reaches it.  The symbolic [`` `script ``]
    argument is sanctioned in party and policy-id slots as the running
    script's own identity (WO-I-K); it is refused in the token-name slot.
    (KARD-E2705 — the provisional own-script refusal — retired when WO-I-K
    landed the own-script derivation.) *)
let check_value_view ~names (expression : Syntax.expr Syntax.located)
    (view : Syntax.value_view) : (checked_expr, error) result =
  let refuse code span message = Error { code; span; message } in
  if List.mem_assoc "tx" names then
    refuse "KARD-E2703" view.view_domain.Syntax.span
      "`tx` is a bound name in this scope; the checked view tx[...] reads the transaction context and requires `tx` unbound — rename the binding"
  else
    let domain = view.view_domain.Syntax.node in
    let key = view.view_key.Syntax.node in
    let args = view.view_args in
    let hex_alphabet_ok value =
      String.for_all
        (function
          | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
          | _ -> false)
        value
    in
    let decode_bytes ~what ~width ~arg_span value =
      let len = String.length value in
      if len = width * 2 && hex_alphabet_ok value then
        match Cabol_backend.Residual_line_dsl.decode_hex value with
        | Some bytes -> Ok bytes
        | None ->
            refuse "KARD-E2702" arg_span
              (Printf.sprintf "checked-view %s must be %d-hex, got %S" what
                 (width * 2) value)
      else
        refuse "KARD-E2702" arg_span
          (Printf.sprintf
             "checked-view %s must be exactly %d hexadecimal characters (%d bytes), got %d characters"
             what (width * 2) width len)
    in
    let expect_party (arg : Syntax.view_arg Syntax.located) =
      match arg.node with
      | Syntax.View_script_symbol ->
          Ok { party = Own_script; party_span = arg.Syntax.span }
      | Syntax.View_hex_arg (value, _) ->
          Result.map
            (fun bytes -> { party = Fixed bytes; party_span = arg.Syntax.span })
            (decode_bytes ~what:"party credential" ~width:28
               ~arg_span:arg.Syntax.span value)
      | Syntax.View_int_arg _ ->
          refuse "KARD-E2701" arg.Syntax.span
            "this view argument is a party credential (quoted 56-hex), not an integer"
      | Syntax.View_type_arg (value, _) ->
          refuse "KARD-E2701" arg.Syntax.span
            (Printf.sprintf
               "this view argument is a party credential (quoted 56-hex), not the symbol `%s" value)
    in
    let expect_cs (arg : Syntax.view_arg Syntax.located) =
      match arg.node with
      | Syntax.View_script_symbol ->
          (* WO-I-K: `script as a policy id is the running script's own hash —
             the role-token / own-policy-token reading. Derived from the
             context at lowering, never a literal. *)
          Ok Own_script
      | Syntax.View_hex_arg (value, _) ->
          Result.map (fun bytes -> Fixed bytes)
            (decode_bytes ~what:"currency symbol" ~width:28
               ~arg_span:arg.Syntax.span value)
      | Syntax.View_int_arg _ ->
          refuse "KARD-E2701" arg.Syntax.span
            "this view argument is a currency symbol (quoted 56-hex), not an integer"
      | Syntax.View_type_arg (value, _) ->
          refuse "KARD-E2701" arg.Syntax.span
            (Printf.sprintf
               "this view argument is a currency symbol (quoted 56-hex), not the symbol `%s" value)
    in
    let expect_tn (arg : Syntax.view_arg Syntax.located) =
      match arg.node with
      | Syntax.View_script_symbol ->
          refuse "KARD-E2701" arg.Syntax.span
            "a token name is data, never the running script's identity: `script names a party or a policy id, and this argument is a token name (quoted even-length hex, 1..32 bytes)"
      | Syntax.View_hex_arg (value, _) ->
          let len = String.length value in
          if len >= 2 && len <= 64 && len mod 2 = 0 && hex_alphabet_ok value then
            (match Cabol_backend.Residual_line_dsl.decode_hex value with
             | Some bytes -> Ok bytes
             | None ->
                 refuse "KARD-E2702" arg.Syntax.span
                   (Printf.sprintf "checked-view token name must be even-length hex, got %S"
                      value))
          else
            refuse "KARD-E2702" arg.Syntax.span
              (Printf.sprintf
                 "checked-view token name must be even-length hex of 1..32 bytes (2..64 characters), got %d characters"
                 len)
      | Syntax.View_int_arg _ ->
          refuse "KARD-E2701" arg.Syntax.span
            "this view argument is a token name (quoted even-length hex, 1..32 bytes), not an integer"
      | Syntax.View_type_arg (value, _) ->
          refuse "KARD-E2701" arg.Syntax.span
            (Printf.sprintf
               "this view argument is a token name (quoted even-length hex, 1..32 bytes), not the symbol `%s" value)
    in
    let side_of = function
      | "outputs" -> Some View_outputs
      | "inputs" -> Some View_inputs
      (* R4RI (2026-10-13): the reference-input census domain — TxInfo
         field 1, read never spent. Keys: lovelace_at / asset_at /
         count_at, the inputs-domain key set. *)
      | "reference_inputs" -> Some View_reference_inputs
      | _ -> None
    in
    (* WO D-K datum-view argument checks: the declared Constr tag and field
       index are integer-literal arguments, non-negative, and the declared
       field type is exactly `` `int `` — the only field type readable as a
       policy bound until the shared datum-module library (lane D-S) resolves
       module shapes.  Located at each argument's own span. *)
    let datum_int_arg (a : Syntax.view_arg Syntax.located) ~what :
        (Z.t, error) result =
      match a.node with
      | Syntax.View_int_arg (value, _) ->
          if Z.sign value < 0 then
            refuse "KARD-E2707" a.Syntax.span
              (Printf.sprintf
                 "checked-view datum %s must be a non-negative integer literal, got %s"
                 what (Z.to_string value))
          else Ok value
      | Syntax.View_script_symbol | Syntax.View_hex_arg _ ->
          refuse "KARD-E2707" a.Syntax.span
            (Printf.sprintf
               "checked-view datum %s must be an integer literal, not a party or hex string" what)
      | Syntax.View_type_arg (value, _) ->
          refuse "KARD-E2707" a.Syntax.span
            (Printf.sprintf
               "checked-view datum %s must be an integer literal, got the symbol `%s" what value)
    in
    let datum_field_type_arg (a : Syntax.view_arg Syntax.located) :
        (datum_field_type, error) result =
      match a.node with
      | Syntax.View_type_arg ("int", _) -> Ok Datum_field_int
      | Syntax.View_type_arg (value, _) ->
          refuse "KARD-E2708" a.Syntax.span
            (Printf.sprintf
               "checked-view datum field type must be `int (the only field type the checked datum views read as a policy bound; datum-module shapes are the D-S lane), got `%s" value)
      | Syntax.View_script_symbol ->
          refuse "KARD-E2708" a.Syntax.span
            "checked-view datum field type must be `int, got `script"
      | Syntax.View_int_arg _ | Syntax.View_hex_arg _ ->
          refuse "KARD-E2708" a.Syntax.span
            "checked-view datum field type must be the backtick symbol `int, not a literal"
    in
    let arity_error expected =
      refuse "KARD-E2701" view.view_key.Syntax.span
        (Printf.sprintf
           "checked view `%s;%s takes %d argument%s, got %d"
           domain key expected
           (if expected = 1 then "" else "s")
           (List.length args))
    in
    let arg n = List.nth args n in
    let scalar typ resolved =
      Ok { source = expression; typ = Scalar typ;
           form = Checked_value_view resolved }
    in
    match side_of domain, key with
    | Some View_outputs, "datum_tag_at" ->
        if List.length args = 1 then
          (match expect_party (arg 0) with
           | Error _ as e -> e
           | Ok party -> scalar Integer (View_datum_tag party))
        else arity_error 1
    | Some View_outputs, "datum_field_at" ->
        if List.length args = 4 then
          (match expect_party (arg 0), datum_int_arg (arg 1) ~what:"tag",
                 datum_int_arg (arg 2) ~what:"field index",
                 datum_field_type_arg (arg 3) with
           | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
           | _, _, _, Error e -> Error e
           | Ok party, Ok tag, Ok index, Ok field_type ->
               (* The lowering spells the field read as a static Head/Tail
                  chain indexed by [index] and the tag as a host-int VInt, so
                  both are compile-time bounded: a tag outside the host
                  integer domain, or an index beyond the readable Constr
                  domain, is a located refusal, never a generated blow-up. *)
               if not (Z.fits_int tag) then
                 refuse "KARD-E2707" (arg 1).Syntax.span
                   "checked-view datum tag is outside the host integer domain"
               else if Z.sign index < 0 || Z.compare index (Z.of_int 1024) > 0 then
                 refuse "KARD-E2707" (arg 2).Syntax.span
                   "checked-view datum field index must be between 0 and 1024 (the static read chain's bound)"
               else
                 scalar Integer (View_datum_field (party, field_type, tag, index)))
        else arity_error 4
    | Some side, "lovelace_at" ->
        if List.length args = 1 then
          (match expect_party (arg 0) with
           | Error _ as e -> e
           | Ok party -> scalar Lovelace (View_lovelace_at (side, party)))
        else arity_error 1
    | Some side, "asset_at" ->
        if List.length args = 3 then
          (match expect_party (arg 0), expect_cs (arg 1), expect_tn (arg 2) with
           | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e
           | Ok party, Ok cs, Ok tn ->
               scalar Integer (View_asset_at (side, party, cs, tn)))
        else arity_error 3
    | Some side, "count_at" ->
        if List.length args = 1 then
          (match expect_party (arg 0) with
           | Error _ as e -> e
           | Ok party -> scalar Integer (View_count_at (side, party)))
        else arity_error 1
    | Some View_outputs, "asset" ->
        if List.length args = 2 then
          (match expect_cs (arg 0), expect_tn (arg 1) with
           | Error e, _ | _, Error e -> Error e
           | Ok cs, Ok tn -> scalar Integer (View_asset_anywhere (cs, tn)))
        else arity_error 2
    (* R4RI (2026-10-13): the reference-side fold — the party-less asset
       sum over the reference inputs (the mirror of the outputs `asset`
       key; reference inputs are read, never spent). *)
    | Some View_reference_inputs, "asset" ->
        if List.length args = 2 then
          (match expect_cs (arg 0), expect_tn (arg 1) with
           | Error e, _ | _, Error e -> Error e
           | Ok cs, Ok tn -> scalar Integer (View_reference_asset (cs, tn)))
        else arity_error 2
    | None, "asset" when domain = "mint" ->
        if List.length args = 2 then
          (match expect_cs (arg 0), expect_tn (arg 1) with
           | Error e, _ | _, Error e -> Error e
           | Ok cs, Ok tn -> scalar Integer (View_mint_asset (cs, tn)))
        else arity_error 2
    (* R4MV: the per-policy mint census — `count_at` over the mint domain
       counts the distinct token names minted under the policy argument
       ([`script] = own policy), uniform with the party grammar of the
       outputs/inputs `count_at` and the KRD-27 own-policy mint view. *)
    | None, "count_at" when domain = "mint" ->
        if List.length args = 1 then
          (match expect_cs (arg 0) with
           | Error _ as e -> e
           | Ok policy -> scalar Integer (View_mint_count_at policy))
        else arity_error 1
    (* R4MV: the whole-mint census — the number of distinct (policy,
       token) assets the whole mint map carries. *)
    | None, "count" when domain = "mint" ->
        if args = [] then scalar Integer View_mint_count else arity_error 0
    | None, _ when domain = "mint" ->
        refuse "KARD-E2700" view.view_key.Syntax.span
          (Printf.sprintf
             "unknown checked-view key `%s` for `mint`; the sanctioned keys are `asset`, `count_at`, `count` — unknown keys fail checking, there is no fallback (KRD-06)"
             key)
    (* Gap-closure T-K: the validity endpoints as checked views. `` from ``
       is the documented KRD-06/KRD-09 view (closed t→t, open t→t+1,
       infinite/malformed rejected on access); `` to `` is its mirror
       (closed t→t, open t→t−1; an infinite upper bound has no readable
       value, so every fence over it fails closed). No arguments: the
       endpoints take none. *)
    | None, "from" when domain = "validity" ->
        if List.length args = 0 then scalar Posix_time View_validity_from
        else arity_error 0
    | None, "to" when domain = "validity" ->
        if args = [] then scalar Posix_time View_validity_to else arity_error 0
    | None, _ when domain = "validity" ->
        refuse "KARD-E2700" view.view_key.Syntax.span
          (Printf.sprintf
             "unknown checked-view key `%s` for `validity`; the sanctioned keys are `from`, `to` — unknown keys fail checking, there is no fallback (KRD-06)"
             key)
    | Some _, _ ->
        refuse "KARD-E2700" view.view_key.Syntax.span
          (Printf.sprintf
             "unknown checked-view key `%s` for `%s`; sanctioned keys are `lovelace_at`, `asset_at`, `count_at`%s%s — unknown keys fail checking, there is no fallback (KRD-06)"
             key domain
             (if domain = "outputs" || domain = "reference_inputs" then
                ", `asset`"
              else "")
             (if domain = "outputs" then
                ", `datum_tag_at`, `datum_field_at`"
              else ""))
    | None, _ ->
        refuse "KARD-E2700" view.view_domain.Syntax.span
          (Printf.sprintf
             "unknown checked-view domain `%s`; sanctioned domains are `outputs`, `inputs`, `reference_inputs`, `mint`, `validity` — unknown keys fail checking, there is no fallback (KRD-06)"
             domain)

let rec infer ?(names = []) ?resolve_name schema expression =
  let source = expression in
  match expression.Syntax.node with
  | Syntax.String_literal value ->
      Ok { source; typ = Scalar String; form = Checked_string_literal value }
  | Syntax.Integer_literal value ->
      Ok { source; typ = Scalar Integer; form = Checked_integer_literal value }
  | Syntax.Array_literal values ->
      let rec check_values checked_values = function
        | [] ->
            (match List.rev checked_values with
             | [] ->
                 error ~code:"KARD-E2010" expression
                   "array literals must be nonempty"
             | first :: rest ->
                 let element_of = function
                   | { typ = Scalar String; _ } -> Some String
                   | { typ = Scalar Integer; _ } -> Some Integer
                   | _ -> None
                 in
                 (match element_of first with
                  | Some element
                    when List.for_all
                           (fun value -> element_of value = Some element) rest ->
                      Ok
                        { source;
                          typ =
                            Shaped_array
                              (element,
                               { axis = Declared_row "<literal>";
                                 bound =
                                   Static (Z.of_int (List.length checked_values)) });
                          form = Checked_array_literal (List.rev checked_values) }
                  | _ ->
                      error ~code:"KARD-E2011" expression
                        "array literal elements must have one homogeneous scalar type"))
        | value :: rest ->
            (match infer ~names ?resolve_name schema value with
             | Error _ as error -> error
             | Ok checked -> check_values (checked :: checked_values) rest)
      in
      check_values [] values
  | Syntax.Name name ->
      (match List.assoc_opt name names with
       | Some checked ->
           (* KRD-29: a declared parameter keeps its [Checked_param] form so
              the value-view route lowers it as the entry binder; ordinary
              bindings keep [Checked_name] (the IR resolves them through the
              Let environment). *)
           let form =
             match checked.form with
             | Checked_param _ -> checked.form
             | _ -> Checked_name name
           in
           Ok { source; typ = checked.typ; form }
       | None ->
           (match resolve_name with
            | Some (resolve :
                        string ->
                        Syntax.expr Syntax.located ->
                        (checked_expr, error) result) ->
                resolve name expression
            | None ->
                error ~code:"KARD-E2001" expression
                  (Printf.sprintf "unknown name `%s`" name)))
  | Syntax.Projection path ->
      (match find_scalar_projection schema path with
       | Some projection ->
           Ok { source; typ = Scalar projection.element; form = Checked_projection }
       | None ->
       match find_keyed_projection schema path with
       | Some projection ->
           Ok
             {
               source;
               typ =
                 Keyed_array
                   (projection.key, projection.value, projection.shape);
               form = Checked_projection;
             }
       | None ->
           (match find_projection schema path with
            | Some projection ->
                Ok
                  {
                    source;
                    typ =
                      Shaped_array
                        (projection.element,
                         { axis = projection.axis; bound = projection.bound });
                    form = Checked_projection;
                  }
            | None ->
                error ~code:"KARD-E2001" expression
                  (Printf.sprintf "unknown projection `%s`"
                     (path_string path))))
  | Syntax.Int_each operand ->
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Array (Boolean, axis) ->
                Ok { source; typ = Array (Integer, axis);
                     form = Checked_int_each checked }
            | Shaped_array (Boolean, shape) ->
                Ok { source; typ = Shaped_array (Integer, shape);
                     form = Checked_int_each checked }
            | typ ->
                error ~code:"KARD-E2012" expression
                  (Printf.sprintf "int' requires a Boolean array, got %s"
                     (string_of_type typ))))
  | Syntax.Credential_each operand ->
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked ->
           match checked.typ with
           | Shaped_array (Address, shape) when shape.axis = Output ->
               Ok { source; typ = Option_array (Payment_key_hash, shape);
                    form = Checked_credential_each checked }
           | Array (Address, Output) ->
               Ok
                 { source;
                   typ =
                     Option_array
                       (Payment_key_hash, { axis = Output; bound = Unbounded });
                   form = Checked_credential_each checked }
           | Array (Address, _) ->
               error ~code:"KARD-E2301" expression
                 "credential' requires an Address[output] array"
           | Shaped_array (Address, _) ->
               error ~code:"KARD-E2302" expression
                 "credential' requires an Address[output] array"
           | _ ->
               error ~code:"KARD-E2303" expression
                 (Printf.sprintf "credential' requires Address[output], got %s"
                    (string_of_type checked.typ)))
  | Syntax.Lovelace_of operand ->
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Scalar Value ->
                Ok { source; typ = Scalar Lovelace;
                     form = Checked_lovelace_of checked }
            | typ ->
                error ~code:"KARD-E2015" expression
                  (Printf.sprintf "lovelace' requires scalar Value, got %s"
                     (string_of_type typ))))
  | Syntax.Sha256_of operand ->
      (* String in, String out: the digest is hex-encoded so it can be
         compared against a hex literal, String being the only text element. *)
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Scalar String ->
                Ok { source; typ = Scalar String;
                     form = Checked_sha256_of checked }
            | typ ->
                error ~code:"KARD-E2015" expression
                  (Printf.sprintf "sha256' requires scalar String, got %s"
                     (string_of_type typ))))
  | Syntax.Equality_each (left_source, right_source)
    when is_view_operand ~names left_source || is_view_operand ~names right_source -> (
      (* WO D-K: the continuation check verifies the EXACT next state, so a
         checked-view datum read also compares with [=] — but only against an
         integer literal (or a name bound to one, GEN-3), the same bound
         vocabulary the value-view route lowers for [>=]/[>].  Before this
         lane, every view equality was refused (the generic equality rule
         below), so admitting this shape is purely additive.  A view on both
         sides, or a non-literal bound, is a located refusal — never a
         silently-weaker predicate. *)
      let view_equality_ok =
        (is_view_operand ~names left_source && is_unit_literal ~names right_source)
        || (is_unit_literal ~names left_source
            && is_view_operand ~names right_source)
      in
      if view_equality_ok then
        (match infer ~names ?resolve_name schema left_source,
               infer ~names ?resolve_name schema right_source with
         | Error error, _ | _, Error error -> Error error
         | Ok left, Ok right ->
             Ok { source; typ = Scalar Boolean;
                  form = Checked_equality (left, right) })
      else
        error ~code:"KARD-E2704" expression
          "an `=` over a tx[...] datum view verifies the exact next state: the bound must be an integer literal (or a name bound to one), never a second view or a computed value")
  | Syntax.Equality_each (left, right) ->
      (match infer ~names ?resolve_name schema left,
             infer ~names ?resolve_name schema right with
       | Error error, _ | _, Error error -> Error error
       | Ok left, Ok right ->
           let vector_scalar vector scalar =
             match shape_of_type vector.typ, scalar.typ with
             | Some shape, Scalar element
               (* Output and Input compare against scalars for filter masks.
                  Asset joins them so a source can say
                  [tx.mint.policy = script_info.current_policy] (WO Phase 2).
                  Signer stays on membership. *)
               when (shape.axis = Output || shape.axis = Input
                     || shape.axis = Asset)
                    && (match vector.typ with
                        | Shaped_array (e, _) | Option_array (e, _)
                        | Array (e, _) -> e = element
                        | _ -> false) ->
                 Some (Shaped_array (Boolean, shape))
             | _ -> None
           in
           (match left.typ, right.typ with
            | Scalar left_element, Scalar right_element
              when schema.allow_scalar_equality
                   && left_element = right_element ->
                Ok { source; typ = Scalar Boolean;
                     form = Checked_equality (left, right) }
            | Option_array (Payment_key_hash, shape), Scalar String
            | Shaped_array (Payment_key_hash, shape), Scalar String ->
                Ok
                  { source;
                    typ = Shaped_array (Boolean, shape);
                    form = Checked_equality_each (left, right) }
            | _ ->
                (match vector_scalar left right with
                 | Some typ ->
                     Ok { source; typ; form = Checked_equality_each (left, right) }
                 | None ->
                     (match vector_scalar right left with
                      | Some typ ->
                          Ok
                            { source; typ;
                              form = Checked_equality_each (right, left) }
                      | None ->
                          (* G2 (class 5): the first clause below holds only
                             on schemas with scalar equality enabled
                             (minting-array); on the canonical route that
                             clause never fires, so promising it misleads
                             (`6 = 6` refuses). Name the route law instead. *)
                          if schema.allow_scalar_equality then
                            error ~code:"KARD-E2304" expression
                              "equality requires same-typed scalar operands or a \
                               bounded Output/Input/Asset vector and matching scalar"
                          else
                            error ~code:"KARD-E2304" expression
                              "scalar equality is not available on this route; \
                               equality needs a bounded Output/Input/Asset \
                               vector and a matching scalar"))))
  | Syntax.Mask_where (source_expr, mask_expr) ->
      (match infer ~names ?resolve_name schema source_expr,
             infer ~names ?resolve_name schema mask_expr with
       | Error error, _ | _, Error error -> Error error
       | Ok source, Ok mask ->
           let same_axis_shape axis (left : shape) (right : shape) =
             left.axis = axis
             && right.axis = axis
             && match left.bound, right.bound with
                | Static left, Static right -> left = right
                | Dynamic left, Dynamic right ->
                    left.guard_id = right.guard_id
                    && left.source = right.source
                    && left.maximum = right.maximum
                | Unbounded, Unbounded -> true
                | Unbounded, _ | _, Unbounded -> false
                | _ -> false
           in
           (match source.typ, mask.typ with
            | Shaped_array (Value, source_shape),
              Shaped_array (Boolean, mask_shape)
              when same_axis_shape Output source_shape mask_shape ->
                Ok { source = expression; typ = Shaped_array (Value, source_shape);
                     form = Checked_mask_where (source, mask) }
            | Array (Value, Output), Array (Boolean, Output) ->
                Ok { source = expression; typ = Array (Value, Output);
                     form = Checked_mask_where (source, mask) }
            | Shaped_array (Integer, source_shape),
              Shaped_array (Boolean, mask_shape)
              when same_axis_shape Asset source_shape mask_shape ->
                Ok
                  { source = expression;
                    typ = Shaped_array (Integer, source_shape);
                    form = Checked_mask_where (source, mask) }
            | Array (Integer, Asset), Array (Boolean, Asset) ->
                Ok
                  { source = expression; typ = Array (Integer, Asset);
                    form = Checked_mask_where (source, mask) }
            | _ ->
                error ~code:"KARD-E2305" expression
                  "where requires matching Value[output]/Boolean[output] or \
                   Integer[asset]/Boolean[asset] arrays"))
  | Syntax.Reduction (Syntax.Sum, operand) ->
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Array (Integer, _) | Shaped_array (Integer, _) ->
                Ok
                  {
                    source;
                    typ = Scalar Integer;
                    form = Checked_reduction (Syntax.Sum, checked);
                  }
            | Array (Value, _) | Shaped_array (Value, _) ->
                Ok
                  {
                    source;
                    typ = Scalar Value;
                    form = Checked_reduction (Syntax.Sum, checked);
                  }
            | typ ->
                error ~code:"KARD-E2002" expression
                  (Printf.sprintf "sum reduction requires Integer or Value array, got %s"
                     (string_of_type typ))))
  | Syntax.Reduction (((Syntax.All | Syntax.Any) as reduction), operand) ->
      (* &/ and |/ over a Boolean vector. The reduction type has advertised All
         and Any since the beginning; only the type layer was missing, so a
         source could write `|/ matches` and be told the language does not
         support its own operator. FC04 needs it to say "some input matches",
         and it is an ordinary array-language operation, not an FC04 hack. *)
      (match infer ~names ?resolve_name schema operand with
       | Error _ as error -> error
       | Ok checked -> (
           match checked.typ with
           | Array (Boolean, _) | Shaped_array (Boolean, _) ->
               Ok { source; typ = Scalar Boolean;
                    form = Checked_reduction (reduction, checked) }
           | typ ->
               error ~code:"KARD-E2002" expression
                 (Printf.sprintf
                    "boolean reduction requires a Boolean array, got %s"
                    (string_of_type typ))))
  | Syntax.Mul (left_source, right_source)
  | Syntax.Div (left_source, right_source)
  | Syntax.Mod (left_source, right_source) ->
      (* WO-M-K integer-width arithmetic. Units (KRD-09's law): a Lovelace
         width scales and divides by an Integer and stays Lovelace; two
         Lovelace operands have no sanctioned result (lovelace-squared is
         not a width, a lovelace ratio would widen the comparison surface).
         PosixTime never multiplies or divides. Division and modulo by a
         CONSTANT zero divisor are refused at check time (KARD-E2031) — the
         runtime keeps a fail-closed guard for divisors only known at
         execution. *)
      let op : arith =
        match expression.Syntax.node with
        | Syntax.Mul _ -> Mul
        | Syntax.Div _ -> Div
        | _ -> Mod
      in
      (match infer ~names ?resolve_name schema left_source,
             infer ~names ?resolve_name schema right_source with
       | Error error, _ | _, Error error -> Error error
       | Ok left, Ok right ->
           let refuse_zero_divisor () =
             match const_value ~names right with
             | Some divisor when Z.sign divisor = 0 ->
                 Some
                   { code = "KARD-E2031";
                     span = right_source.Syntax.span;
                     message =
                       Printf.sprintf
                         "the divisor of `%s` is the constant 0; division by \
                          zero rejects the transaction at runtime \
                          (fail-closed), so a constant zero divisor is \
                          refused here"
                         (match op with Mul -> "*" | Div -> "/" | Mod -> "mod")
                   }
             | _ -> None
           in
           let scalar_width (checked : checked_expr) =
             match checked.typ with
             | Scalar Integer -> Some `Integer
             | Scalar Lovelace -> Some `Lovelace
             | _ -> None
           in
           let refuse_units () =
             error ~code:"KARD-E2030" expression
               (match op, scalar_width left, scalar_width right with
                | Mul, Some `Lovelace, Some `Lovelace ->
                    "multiplying two Lovelace amounts has no unit; `*` scales \
                     an integer width by an integer, it does not square one"
                | Div, Some `Lovelace, Some `Lovelace ->
                    "dividing a Lovelace by a Lovelace is not sanctioned; `/` \
                     truncating-divides an integer width by an integer (a \
                     unit ratio would widen the attested comparison set)"
                | _ ->
                    Printf.sprintf
                      "%s requires scalar Integer operands, or a Lovelace \
                       width combined with an Integer; got %s and %s"
                      (match op with Mul -> "*" | Div -> "/" | Mod -> "mod")
                      (string_of_type left.typ) (string_of_type right.typ))
           in
           let result : (typ, unit) result =
             match (op, scalar_width left, scalar_width right) with
             | (Mul | Div | Mod), Some `Integer, Some `Integer -> Ok (Scalar Integer)
             | (Mul | Div | Mod), Some `Lovelace, Some `Integer ->
                 Ok (Scalar Lovelace)
             | Mul, Some `Integer, Some `Lovelace -> Ok (Scalar Lovelace)
             | _ -> Error ()
           in
           match result with
           | Error () -> refuse_units ()
           | Ok typ -> (
               (match op with
                | Mul -> None
                | Div | Mod -> refuse_zero_divisor ())
               |> function
               | Some error -> Error error
               | None ->
                   Ok { source; typ; form = Checked_arith (op, left, right) }))
  | Syntax.Generic_each (name, _) ->
      (* M36: the form parses, but no route can lower it. Say so precisely
         and name the enrolled replacements instead of a vague "not
         supported" that reads like a temporary gap. *)
      error ~code:"KARD-E2213" expression
        (Printf.sprintf "generic each function `%s` is parsed but not lowerable on the canonical route; use the enrolled each forms int', credential', lovelace' or an explicit array literal"
           name.node)
  | Syntax.Scan _ ->
      error ~code:"KARD-E2213" expression
        "scan `+\\` is parsed but not lowerable on the canonical route; use the sum reduction `+/` for a total, or name the per-row values explicitly"
  | Syntax.Alignment _ ->
      error ~code:"KARD-E2213" expression
        "align[...] is parsed but not lowerable on the canonical route; use a `where` mask or membership `in` to align arrays"
  | Syntax.Value_view view ->
      check_value_view ~names expression view
  | Syntax.Membership (literal, projection) ->
      (* GEN-2: any [datum.<ident>] used as a signatories needle is a
         PaymentKeyHash, unless the schema already assigned that path (so
         [datum.deadline] stays a time and still fail-closes here). *)
      let infer_needle () =
        match (literal.Syntax.node, projection.Syntax.node) with
        | ( Syntax.Projection ([ "datum"; field ] as path),
            Syntax.Projection [ "tx"; "signatories" ] )
          when schema.open_datum_fields && field <> ""
               && find_scalar_projection schema path = None ->
            Ok
              { source = literal;
                typ = Scalar Payment_key_hash;
                form = Checked_projection }
        | _ -> infer ~names ?resolve_name schema literal
      in
      (match infer_needle (),
             infer ~names ?resolve_name schema projection with
       | Error error, _ -> Error error
       | _, Error error -> Error error
       | Ok literal_type, Ok projection_type ->
           (match literal_type.typ, projection_type.typ with
            | Scalar String, Array (Payment_key_hash, Signer)
            | Scalar String, Shaped_array (Payment_key_hash, { axis = Signer; _ }) ->
                Ok
                  {
                    source;
                    typ = Scalar Boolean;
                  form = Checked_membership (literal_type, projection_type);
                }
            | Scalar Payment_key_hash, Array (Payment_key_hash, Signer)
            | Scalar Payment_key_hash,
              Shaped_array (Payment_key_hash, { axis = Signer; _ }) ->
                Ok
                  { source;
                    typ = Scalar Boolean;
                    form = Checked_membership (literal_type, projection_type) }
            | (Shaped_array (String, needle_shape),
               Array (Payment_key_hash, Signer))
            | (Shaped_array (String, needle_shape),
               Shaped_array (Payment_key_hash, { axis = Signer; _ })) ->
                Ok
                  {
                    source;
                    typ = Shaped_array (Boolean, needle_shape);
                    form = Checked_membership (literal_type, projection_type);
                  }
            | left, right ->
                error ~code:"KARD-E2003" expression
                  (Printf.sprintf
                     "membership requires String in PaymentKeyHash[signer], got %s in %s"
                     (string_of_type left) (string_of_type right))))
  | Syntax.Greater_than (left_source, right_source)
    when is_view_operand ~names left_source || is_view_operand ~names right_source -> (
      (* KRD-16 attests strict-after comparisons over checked views (the
         vodka valid_after mapping spells `>` over the effective validity
         view). The value-view route lowers Checked_greater_than with PLt;
         every route that does not lower views keeps refusing `>` below, so
         admission here changes no existing rejection. *)
      match infer ~names ?resolve_name schema left_source,
             infer ~names ?resolve_name schema right_source with
      | Error error, _ | _, Error error -> Error error
      | Ok left, Ok right ->
          let compatible =
            match left.typ, right.typ with
            | Scalar Integer, Scalar Integer
            | Scalar Lovelace, Scalar Lovelace
            | Scalar Posix_time, Scalar Posix_time ->
                true
            | Scalar Integer, Scalar (Lovelace | Posix_time) ->
                is_unit_literal ~names left_source
            | Scalar (Lovelace | Posix_time), Scalar Integer ->
                is_unit_literal ~names right_source
            | _ -> false
          in
          if compatible then
            Ok { source; typ = Scalar Boolean;
                 form = Checked_greater_than (left, right) }
          else
            error ~code:"KARD-E2013" expression
              "greater-than requires matching scalar Integer, Lovelace, or PosixTime operands (an integer literal may take the unit of the other operand)")
  | Syntax.Greater_than _ ->
      (* Never rewrite `>` as `>=`. Routes that cannot lower strict-after
         (including Typed.check_program consumers) refuse here. Constr-case
         typechecks via Narrowing.typecheck_program and lowers Validity_gt. *)
      error ~code:"KARD-E2511" expression
        "strict `>` is not supported on this typed route; use `>=` for \
         at-or-after, or a Constr-case route that lowers strict-after"
  | Syntax.Greater_equal (left_source, right_source) ->
      (* GEN-2: any [datum.<ident>] compared with [tx.validity.from] is a
         PosixTime, unless the schema already assigned that path (so
         [datum.beneficiary] stays a key hash and still fail-closes here). *)
      let is_validity_from expression =
        match expression.Syntax.node with
        | Syntax.Projection [ "tx"; "validity"; "from" ] -> true
        | _ -> false
      in
      let infer_ge_side ~peer_is_from expression =
        match expression.Syntax.node with
        | Syntax.Projection ([ "datum"; field ] as path)
          when peer_is_from && schema.open_datum_fields && field <> ""
               && find_scalar_projection schema path = None ->
            Ok
              { source = expression;
                typ = Scalar Posix_time;
                form = Checked_projection }
        | _ -> infer ~names ?resolve_name schema expression
      in
      (match infer_ge_side ~peer_is_from:(is_validity_from right_source)
               left_source,
             infer_ge_side ~peer_is_from:(is_validity_from left_source)
               right_source with
       | Error error, _ | _, Error error -> Error error
       | Ok left, Ok right ->
           (* Lovelace and PosixTime are UNITS, not widths. Every integer here
              is arbitrary precision -- Karda literals, CPS values and the
              emitted UPLC are all Z.t -- so the distinction exists to stop
              `lovelace >= posixtime`, which is nonsense, not to bound a range.

              A literal carries no unit, so it may take the unit of the other
              operand. GEN-3: a well-typed binding that stands for an integer
              literal may do the same. That is what lets a family port say
              `tx.validity.from >= 1000` or `tx.validity.from >= floor` after
              `floor: 1000`: the policy IS a constant deadline, and
              writing it as `>= datum.deadline` to satisfy the checker would
              change what the contract means. Two PROJECTIONS of different
              units still do not compare.

              Narrowing to a host int happens later at lowering, guarded by
              fits_int with a located "outside the host integer domain" error,
              so an out-of-range literal is refused with a diagnostic rather
              than wrapping. *)
           let compatible =
             match (left.typ, right.typ) with
             | Scalar Integer, Scalar Integer
             | Scalar Lovelace, Scalar Lovelace
             | Scalar Posix_time, Scalar Posix_time ->
                 true
             | Scalar Integer, Scalar (Lovelace | Posix_time) ->
                 is_unit_literal ~names left_source
             | Scalar (Lovelace | Posix_time), Scalar Integer ->
                 is_unit_literal ~names right_source
             | _ -> false
           in
           if compatible then
             Ok { source; typ = Scalar Boolean;
                  form = Checked_greater_equal (left, right) }
           else
             error ~code:"KARD-E2013" expression
               "greater-equal requires matching scalar Integer, Lovelace, or PosixTime operands (an integer literal may take the unit of the other operand)")
  | Syntax.Boolean_and (left, right) ->
      (match infer ~names ?resolve_name schema left,
             infer ~names ?resolve_name schema right with
       | Error error, _ | _, Error error -> Error error
       | Ok left, Ok right ->
           (match left.typ, right.typ with
            | Scalar Boolean, Scalar Boolean ->
                Ok { source; typ = Scalar Boolean;
                     form = Checked_boolean_and (left, right) }
            (* Element-wise conjunction of two Boolean vectors on the SAME
               axis and shape. FC04 needs it to say that one input matches both
               the txid and the index -- without it a source can only say some
               input has the txid and some input has the index, which is
               weaker than what the compiled program enforces. A source saying
               less than its artifact is worse than no canonical route. *)
            | Shaped_array (Boolean, left_shape), Shaped_array (Boolean, right_shape)
              when left_shape = right_shape ->
                Ok { source; typ = Shaped_array (Boolean, left_shape);
                     form = Checked_boolean_and (left, right) }
            | _ ->
                error ~code:"KARD-E2016" expression
                  "Boolean conjunction requires scalar Boolean operands, or two Boolean arrays of the same shape"))
  | Syntax.Boolean_or (left, right) ->
      (match infer ~names ?resolve_name schema left,
             infer ~names ?resolve_name schema right with
       | Error error, _ | _, Error error -> Error error
       | Ok left, Ok right ->
           (match left.typ, right.typ with
            | Scalar Boolean, Scalar Boolean ->
                Ok { source; typ = Scalar Boolean;
                     form = Checked_boolean_or (left, right) }
            | _ ->
                error ~code:"KARD-E2017" expression
                  "Boolean disjunction requires scalar Boolean operands"))
  | Syntax.Lookup (source_expr, key_expr, default_expr) ->
      (match source_expr.Syntax.node with
       | Syntax.Projection source_path ->
           (match find_keyed_projection schema source_path with
            | None ->
                error ~code:"KARD-E2001" source_expr
                  (Printf.sprintf "unknown keyed projection `%s`"
                     (path_string source_path))
            | Some keyed ->
                (match infer ~names ?resolve_name schema key_expr with
                 | Error _ as error -> error
                 | Ok checked_key ->
                     let expected_key =
                      match checked_key.typ with
                      | Array (element, axis) ->
                          Some (element, { axis; bound = Unbounded })
                      | Shaped_array (element, shape) -> Some (element, shape)
                      | _ -> None
                     in
                     (match expected_key with
                     | None ->
                         error ~code:"KARD-E2005" key_expr
                           "lookup keys must be an array"
                     | Some (key_element, _key_shape)
                       when key_element <> keyed.key ->
                         error ~code:"KARD-E2005" key_expr
                           (Printf.sprintf
                              "lookup key type %s does not match keyed key type %s"
                              (string_of_element_type key_element)
                              (string_of_element_type keyed.key))
                     | Some (_key_element, key_shape) ->
                         let check_default =
                           match default_expr with
                           | None -> Ok None
                           | Some default ->
                               (match infer ~names ?resolve_name schema default with
                                | Error error -> Error error
                                | Ok checked_default ->
                                    if keyed.value <> Integer
                                       || checked_default.typ <> Scalar Integer
                                    then
                                      Error
                                        { code = "KARD-E2006";
                                          span = default.Syntax.span;
                                          message =
                                            "lookup default type does not match value type" }
                                    else Ok (Some checked_default))
                         in
                         (match check_default with
                          | Error _ as error -> error
                          | Ok checked_default ->
                              let result_shape = key_shape in
                              Ok {
                                source;
                                typ =
                                  (match checked_default with
                                   | None -> Option_array (keyed.value, result_shape)
                                   | Some _ -> Shaped_array (keyed.value, result_shape));
                                form =
                                  Checked_lookup
                                    ( { source = source_expr;
                                        typ =
                                          Keyed_array
                                            (keyed.key, keyed.value,
                                             keyed.shape);
                                        form = Checked_projection },
                                      checked_key, checked_default );
                              }))))
       | _ ->
           error ~code:"KARD-E2005" source_expr
             "lookup source must be a keyed projection")

let check_expr ?(schema = default_schema) expression =
  infer schema expression

let with_scalar_equality schema =
  { schema with allow_scalar_equality = true }

let check_binding ?(schema = default_schema)
    (binding : Syntax.binding Syntax.located) =
  match check_expr ~schema binding.node.value with
  | Error _ as error -> error
  | Ok value ->
      let value =
        match value.typ with
        | Shaped_array (element, { bound = Static n; _ })
          when value.source.Syntax.node |> function Syntax.Array_literal _ -> true | _ -> false ->
            { value with typ = Shaped_array (element, {
                axis = Declared_row binding.node.name.node; bound = Static n }) }
        | _ -> value
      in
      Ok { source_binding = binding; value }

let check_program ?(schema = default_schema) (program : Syntax.program) =
  Compile_stage_probe.emit Check;
  let binding_statements =
    List.filter_map
      (fun (statement : Syntax.statement Syntax.located) ->
        match statement.node with
        | Syntax.Binding binding ->
            Some (binding.name.node, statement)
        | Syntax.Purpose _ | Syntax.Params _ | Syntax.Require _
        | Syntax.Require_always_accept _ ->
            None)
      program
  in
  let duplicate =
    let rec find seen = function
      | [] -> None
      | (statement : Syntax.statement Syntax.located) :: rest ->
          (match statement.node with
           | Syntax.Binding binding ->
               if List.mem binding.name.node seen then Some statement
               else find (binding.name.node :: seen) rest
           | Syntax.Purpose _ | Syntax.Params _ | Syntax.Require _
           | Syntax.Require_always_accept _ -> find seen rest)
    in
    find [] program
  in
  match duplicate with
  | Some statement ->
      (match statement.node with
       | Syntax.Binding binding ->
           Error { code = "KARD-E2007"; span = binding.name.span;
                   message = Printf.sprintf "duplicate binding name `%s`"
                     binding.name.node }
       | Syntax.Require require ->
          Error { code = "KARD-E2007"; span = require.predicate.span;
                  message = "duplicate binding check encountered a require statement" }
       | Syntax.Purpose purpose ->
          Error { code = "KARD-E2007"; span = purpose.span;
                  message = "duplicate binding check encountered a purpose header" }
       | Syntax.Params _ ->
          Error { code = "KARD-E2007";
                  span = statement.span;
                  message = "duplicate binding check encountered a params block" }
       | Syntax.Require_always_accept message ->
          Error { code = "KARD-E2007"; span = message.span;
                  message = "duplicate binding check encountered a require statement" })
  | None ->
      (* KRD-29 parameter-block name law (SUB-PARAM-1: the block DECLARES the
         leading binders; values come only from the deployment sidecar).
         At most one block; names unique; [ctx] reserved (the entry context
         binder the applied instance keeps); no collision with a binding
         name. Everything is located at the offending name's own span. *)
      let parameter_blocks =
        List.filter_map
          (fun (statement : Syntax.statement Syntax.located) ->
            match statement.node with
            | Syntax.Params names -> Some names
            | _ -> None)
          program
      in
      let parameter_names =
        match parameter_blocks with names :: _ -> names | [] -> []
      in
      let params_error =
        match parameter_blocks with
        | [] -> None
        | _ :: second :: _ ->
            Some
              { code = "KARD-E2007";
                span = (List.hd second).span;
                message = "duplicate `params:` block; a program declares at most one parameter block" }
        | [ names ] -> (
            let rec duplicate =
              function
              | [] -> None
              | (({ node = name; span = _ } : string Syntax.located) as located_name)
                :: tail ->
                  if
                    List.exists
                      (fun (n : string Syntax.located) -> n.node = name)
                      tail
                  then
                    Some
                      (located_name,
                       Printf.sprintf "duplicate parameter name `%s`" name)
                  else duplicate tail
            in
            match duplicate names with
            | Some (located_name, message) ->
                Some { code = "KARD-E2007"; span = located_name.span; message }
            | None -> (
                let reserved =
                  List.find_opt
                    (fun ({ node = name; _ } : string Syntax.located) ->
                      name = "ctx")
                    names
                in
                match reserved with
                | Some ({ node = name; span = _ } as located_name) ->
                    Some
                      { code = "KARD-E2007";
                        span = located_name.span;
                        message =
                          Printf.sprintf
                            "`%s` is the entry context binder: the applied \
                             instance always ends with [ctx], so a parameter \
                             must not take its name" name }
                | None -> (
                    let binding_names =
                      List.filter_map
                        (fun (statement : Syntax.statement Syntax.located) ->
                          match statement.node with
                          | Syntax.Binding binding -> Some binding.name
                          | _ -> None)
                        program
                    in
                    let collision =
                      List.find_opt
                        (fun ({ node = pname; span = _ } : string Syntax.located) ->
                          List.exists
                            (fun ({ node = bname; _ } : string Syntax.located) ->
                              bname = pname)
                            binding_names)
                        names
                    in
                    match collision with
                    | Some ({ node = name; span = _ } as located_name) ->
                        Some
                          { code = "KARD-E2007";
                            span = located_name.span;
                            message =
                              Printf.sprintf
                                "parameter `%s` collides with a binding name; \
                                 a parameter block and a binding cannot declare \
                                 the same name" name }
                    | None -> None)))
      in
      (match params_error with
       | Some error -> Error error
       | None ->
      (* WO-VK: a binding named `tx` shadows the context the checked views
         read. The view itself names no `tx` dependency, so the per-view
         name check in {!check_value_view} cannot see the shadowing — this
         program-level pass can. *)
      let shadowing_error =
        let rec expr_mentions_view (e : Syntax.expr Syntax.located) =
          match e.Syntax.node with
          | Syntax.Value_view _ -> true
          | Syntax.Array_literal values | Syntax.Generic_each (_, values) ->
              List.exists expr_mentions_view values
          | Syntax.Int_each value
          | Syntax.Credential_each value
          | Syntax.Lovelace_of value
          | Syntax.Sha256_of value
          | Syntax.Reduction (_, value)
          | Syntax.Scan value -> expr_mentions_view value
          | Syntax.Alignment { left; right; on; missing } ->
              expr_mentions_view left || expr_mentions_view right
              || expr_mentions_view on || expr_mentions_view missing
          | Syntax.Membership (l, r)
          | Syntax.Equality_each (l, r)
          | Syntax.Mask_where (l, r)
          | Syntax.Greater_equal (l, r)
          | Syntax.Greater_than (l, r)
          | Syntax.Mul (l, r)
          | Syntax.Div (l, r)
          | Syntax.Mod (l, r)
          | Syntax.Boolean_and (l, r)
          | Syntax.Boolean_or (l, r) ->
              expr_mentions_view l || expr_mentions_view r
          | Syntax.Lookup (source, key, default) ->
              expr_mentions_view source || expr_mentions_view key
              || Option.fold ~none:false ~some:expr_mentions_view default
          | Syntax.String_literal _ | Syntax.Integer_literal _
          | Syntax.Name _ | Syntax.Projection _ -> false
        in
        if List.exists (fun (name, _) -> String.equal name "tx") binding_statements
        then
          let rec first_view = function
            | [] -> None
            | (statement : Syntax.statement Syntax.located) :: rest -> (
                match statement.node with
                | Syntax.Binding binding when expr_mentions_view binding.value ->
                    Some binding.value.Syntax.span
                | Syntax.Require require when expr_mentions_view require.predicate ->
                    Some require.predicate.Syntax.span
                | _ -> first_view rest)
          in
          Option.map
            (fun span ->
               { code = "KARD-E2703";
                 span;
                 message =
                   "`tx` is a bound name in this scope; the checked view tx[...] reads the transaction context and requires `tx` unbound — rename the binding" })
            (first_view program)
        else None
      in
      (match shadowing_error with
       | Some error -> Error error
       | None ->
      let initial = { states = []; values = [] } in
      let statement_for name =
        List.assoc_opt name binding_statements
      in
      let rec references expression =
        match expression.Syntax.node with
        | Syntax.Name name -> [ (name, expression) ]
        | Syntax.String_literal _
        | Syntax.Integer_literal _
        | Syntax.Projection _
        | Syntax.Value_view _ -> []
        | Syntax.Array_literal values ->
            List.concat_map references values
        | Syntax.Int_each value
        | Syntax.Credential_each value
        | Syntax.Lovelace_of value
        | Syntax.Sha256_of value
        | Syntax.Reduction (_, value) -> references value
        | Syntax.Generic_each (_, values) -> List.concat_map references values
        | Syntax.Scan value -> references value
        | Syntax.Alignment { left; right; on; missing } ->
            references left @ references right @ references on @ references missing
        | Syntax.Membership (left, right)
        | Syntax.Equality_each (left, right)
        | Syntax.Mask_where (left, right)
        | Syntax.Greater_equal (left, right)
        | Syntax.Greater_than (left, right)
        | Syntax.Mul (left, right)
        | Syntax.Div (left, right)
        | Syntax.Mod (left, right) ->
            references left @ references right
        | Syntax.Boolean_and (left, right) ->
            references left @ references right
        | Syntax.Boolean_or (left, right) ->
            references left @ references right
        | Syntax.Lookup (source, key, default) ->
            references source @ references key
            @ Option.fold ~none:[] ~some:references default
      in
      let rec resolve_raw (state : resolver_state) (name : string)
          (expression : Syntax.expr Syntax.located) :
          (checked_expr * resolver_state, error * resolver_state) result =
        match List.assoc_opt name state.states with
        | Some `Visiting ->
            Error ({ code = "KARD-E2008"; span = expression.Syntax.span;
                     message = Printf.sprintf "binding cycle involving `%s`" name },
                   state)
        | Some `Done ->
            (match List.assoc_opt name state.values with
             | Some value -> Ok (value, state)
             | None ->
                 Error ({ code = "KARD-E2001"; span = expression.Syntax.span;
                          message = Printf.sprintf "unknown name `%s`" name },
                        state))
        | None ->
            (* KRD-29: a declared parameter resolves as an Integer leaf (its
               value is sidecar Data consumed through unIData at the
               comparison — never a source literal). Recorded in [values] so
               [infer]'s name environment sees it; the [Checked_param] form
               propagates through the [Name] case below. *)
            (match
               List.find_opt
                 (fun ({ node = pname; _ } : string Syntax.located) ->
                   pname = name)
                 parameter_names
             with
             | Some located_param ->
                 let value =
                   { source = expression;
                     typ = Scalar Integer;
                     form = Checked_param located_param.node }
                 in
                 Ok (value, { state with values = (name, value) :: state.values })
             | None ->
            (match statement_for name with
             | None ->
                 Error ({ code = "KARD-E2001"; span = expression.Syntax.span;
                          message = Printf.sprintf "unknown name `%s`" name },
                        state)
             | Some statement ->
                 (match statement.node with
                  | Syntax.Require require ->
                      Error ({ code = "KARD-E2001"; span = require.predicate.span;
                               message = Printf.sprintf "unknown name `%s`" name },
                             state)
                  | Syntax.Purpose purpose ->
                      Error ({ code = "KARD-E2001"; span = purpose.span;
                               message = Printf.sprintf "unknown name `%s`" name },
                             state)
                  | Syntax.Params parameter_names ->
                      Error
                        ({ code = "KARD-E2001";
                           span = (List.hd parameter_names).span;
                           message = Printf.sprintf "unknown name `%s`" name },
                         state)
                  | Syntax.Require_always_accept message ->
                      Error ({ code = "KARD-E2001"; span = message.span;
                               message = Printf.sprintf "unknown name `%s`" name },
                             state)
                  | Syntax.Binding binding ->
                      let state =
                        { state with states = (name, `Visiting) :: state.states }
                      in
                      let rec resolve_references (state : resolver_state)
                          (refs : (string * Syntax.expr Syntax.located) list) :
                          (resolver_state, error * resolver_state) result =
                        match refs with
                        | [] -> Ok state
                        | (dependency, dependency_expr) :: rest ->
                            (match resolve_raw state dependency dependency_expr with
                             | Error error -> Error error
                             | Ok (_, state) -> resolve_references state rest)
                      in
                      (match resolve_references state (references binding.value) with
                       | Error error -> Error error
                       | Ok state ->
                           let names =
                             List.filter_map
                               (fun (dependency, _) ->
                                 List.assoc_opt dependency state.values
                                 |> Option.map (fun value -> (dependency, value)))
                               (references binding.value)
                           in
                           (match infer ~names schema binding.value with
                            | Error error -> Error (error, state)
                            | Ok value ->
                                let value =
                                  match value.typ with
                                  | Shaped_array (element, { bound = Static n; _ })
                                    when (match value.source.node with
                                          | Syntax.Array_literal _ -> true | _ -> false) ->
                                      { value with typ = Shaped_array (element, {
                                          axis = Declared_row name; bound = Static n }) }
                                  | _ -> value
                                in
                                let states =
                                  (name, `Done) ::
                                  List.remove_assoc name state.states
                                in
                                Ok (value,
                                    { states; values = (name, value) :: state.values }))))))
      in
      let resolve_binding state name =
        match statement_for name with
        | Some { node = Syntax.Binding binding; _ } ->
            resolve_raw state name binding.value
        | Some { node = Syntax.Require require; _ } ->
            Error ({ code = "KARD-E2001"; span = require.predicate.span;
                     message = Printf.sprintf "unknown name `%s`" name }, state)
        | Some { node = Syntax.Purpose purpose; _ } ->
            Error ({ code = "KARD-E2001"; span = purpose.span;
                     message = Printf.sprintf "unknown name `%s`" name }, state)
        | Some { node = Syntax.Params parameter_names; _ } ->
            Error ({ code = "KARD-E2001";
                     span = (List.hd parameter_names).span;
                     message = Printf.sprintf "unknown name `%s`" name }, state)
        | Some { node = Syntax.Require_always_accept message; _ } ->
            Error ({ code = "KARD-E2001"; span = message.span;
                     message = Printf.sprintf "unknown name `%s`" name }, state)
        | None ->
            Error ({ code = "KARD-E2001";
                     span = { Syntax.start_pos = { line = 1; column = 1 };
                              end_pos = { line = 1; column = 1 } };
                     message = Printf.sprintf "unknown name `%s`" name }, state)
      in
      let rec check_statements state checked = function
        | [] -> Ok (List.rev checked)
        | (statement : Syntax.statement Syntax.located) :: rest ->
            (match statement.node with
             | Syntax.Binding binding ->
                 (match resolve_binding state binding.name.node with
                  | Error (error, _) -> Error error
                  | Ok (value, state) ->
                      let source_binding = { statement with node = binding } in
                      check_statements state
                        (Checked_binding { source_binding; value } :: checked) rest)
             | Syntax.Require require ->
                 let names =
                   List.map (fun (name, expression) -> (name, expression))
                     (references require.predicate)
                 in
                 let rec resolve_require state = function
                   | [] -> Ok state
                   | (name, expression) :: rest ->
                       (match resolve_raw state name expression with
                        | Error error -> Error error
                        | Ok (_, state) -> resolve_require state rest)
                 in
                 (match resolve_require state names with
                  | Error (error, _) -> Error error
                  | Ok state ->
                      let resolved_names =
                        List.filter_map
                          (fun (name, _) ->
                            List.assoc_opt name state.values
                            |> Option.map (fun value -> (name, value)))
                          names
                      in
                      (match infer ~names:resolved_names schema require.predicate with
                       | Error error -> Error error
                       | Ok predicate ->
                           let source_require = { statement with node = require } in
                           check_statements state
                             (Checked_require { source_require; predicate } :: checked)
                             rest))
             | Syntax.Purpose _ ->
                 (* GEN-10 header: no expression to infer. Surface owns the
                    purpose gate; the checker skips it so checked programs
                    stay the enrolled binding/require shape. *)
                 check_statements state checked rest
             | Syntax.Params parameter_names ->
                 (* KRD-29: the block declares; it states nothing about the
                    context. Name law was checked above; the declaration
                    rides the checked program so every route sees it. *)
                 check_statements state
                   (Checked_params parameter_names :: checked) rest
             | Syntax.Require_always_accept message ->
                 (* No predicate to infer: the enrolled policy states nothing
                    about the context, so there is nothing to resolve and no
                    schema projection to demand. What the statement IS allowed
                    to sit next to is the canonical route's decision, not the
                    checker's. *)
                 check_statements state
                   (Checked_require_always_accept message :: checked) rest)
      in
      (match check_statements initial [] program with
       | Error error -> Error error
       | Ok checked -> Ok checked)))

let fc03_schema ~guard_id ~source ?maximum () =
  match maximum with
  | Some maximum when Z.sign maximum < 0 ->
      Error { code = "KARD-E2202"; path = "tx.signatories";
              message = "FC03 signer guard maximum must be non-negative" }
  | _ ->
      let bound =
        match maximum with
        | None -> Unbounded
        | Some maximum -> Dynamic { guard_id; source; maximum }
      in
      update_projection_bound default_schema ~path:[ "tx"; "signatories" ]
        ~element:Payment_key_hash ~axis:Signer ~bound

let output_mask_schema ~guard_id ~source ?maximum () =
  match maximum with
  | Some maximum when Z.sign maximum < 0 ->
      Error { code = "KARD-E2300"; path = "tx.outputs";
              message = "output mask maximum must be non-negative" }
  | _ ->
    let bound =
      match maximum with
      | None -> Unbounded
      | Some maximum -> Dynamic { guard_id; source; maximum }
    in
    match update_projection_bound default_schema
            ~path:[ "tx"; "outputs"; "address" ] ~element:Address
            ~axis:Output ~bound with
    | Error error -> Error error
    | Ok schema ->
        (match update_projection_bound schema ~path:[ "tx"; "outputs"; "value" ]
                 ~element:Value ~axis:Output ~bound with
         | Error error -> Error error
         | Ok schema ->
             add_scalar_projection schema ~path:[ "datum"; "beneficiary" ]
               ~element:Payment_key_hash)

let fc01_scalar_schema ~guard_id ~source ?maximum () =
  List.fold_left
    (fun result (path, element) ->
      match result with
      | Error _ as error -> error
      | Ok schema -> add_scalar_projection schema ~path ~element)
    (output_mask_schema ~guard_id ~source ?maximum ())
    [ ([ "datum"; "amount" ], Lovelace);
      ([ "datum"; "deadline" ], Posix_time);
      ([ "tx"; "validity"; "from" ], Posix_time);
      ([ "tx"; "validity"; "to" ], Posix_time) ]

(** Schema for the shared family policy shape: signer membership plus an
    optional validity lower bound.

    [fc03_schema] binds only [tx.signatories], so a family port that also
    tests [tx.validity.from] failed the checker with "unknown projection"
    and could never reach a canonical route. This adds the two scalar
    projections that shape needs, on top of the FC03 signer bound. *)
let family_policy_schema ~guard_id ~source ?maximum () =
  (* Scalar equality is off by default and must be enabled for the redeemer
     legs: `redeemer.message = "..."` is a scalar String comparison, which the
     checker otherwise refuses with KARD-E2304. FC05's schema turns it on for
     the same reason -- its CLAIM/CANCEL dispatch is scalar equality too. *)
  (* FC04 reads the input components, which must be BOUNDED before a vector
     comparison is allowed -- same requirement tx.signatories has. The maximum
     matches the shared minting builder's input walk. *)
  let with_inputs schema =
    match
      update_projection_bound schema ~path:[ "tx"; "inputs"; "txid" ]
        ~element:String ~axis:Input
        ~bound:
          (match maximum with
           | None -> Unbounded
           | Some maximum ->
               Dynamic { guard_id; source = "tx.inputs length"; maximum })
    with
    | Error _ -> schema
    | Ok schema -> (
        match
          update_projection_bound schema ~path:[ "tx"; "inputs"; "index" ]
            ~element:Integer ~axis:Input
            ~bound:
          (match maximum with
           | None -> Unbounded
           | Some maximum ->
               Dynamic { guard_id; source = "tx.inputs length"; maximum })
        with
        | Error _ -> schema
        | Ok schema -> schema)
  in
  let with_outputs schema =
    let bound =
      match maximum with
      | None -> Unbounded
      | Some maximum ->
          Dynamic { guard_id; source = "tx.outputs length"; maximum }
    in
    match
      update_projection_bound schema ~path:[ "tx"; "outputs"; "address" ]
        ~element:Address ~axis:Output ~bound
    with
    | Error _ -> schema
    | Ok schema -> (
        match
          update_projection_bound schema ~path:[ "tx"; "outputs"; "value" ]
            ~element:Value ~axis:Output ~bound
        with
        | Error _ -> schema
        | Ok schema -> schema)
  in
  Result.map (fun schema ->
      { (with_scalar_equality (with_outputs (with_inputs schema))) with
        open_datum_fields = true })
  @@ List.fold_left
    (fun result (path, element) ->
      match result with
      | Error _ as error -> error
      | Ok schema -> add_scalar_projection schema ~path ~element)
    (fc03_schema ~guard_id ~source ?maximum ())
    [ ([ "datum"; "deadline" ], Posix_time);
      ([ "tx"; "validity"; "from" ], Posix_time);
      (* The datum-bound vesting leg reads its signer out of the datum, so the
         same schema has to carry the beneficiary for `datum.beneficiary in
         tx.signatories` to check. Payment_key_hash, not String: the field is
         bytes and the membership already accepts a scalar key against the
         signer projection. *)
      ([ "datum"; "beneficiary" ], Payment_key_hash);
      (* The redeemer as an opaque payload, distinct from FC05's
         [redeemer.action] dispatch selector. Sharing that name would make
         `redeemer.action = "Hello, World!"` read as a nonsense action. *)
      ([ "redeemer"; "message" ], String);
      (* The FC05 dispatch selector, same spelling the datum-bound flagship
         schema carries: `redeemer.action = "CLAIM"` selects the claim branch,
         `"CANCEL"` the cancel branch. The teaching ABI encodes the redeemer
         as an integer (CLAIM=1, CANCEL=2), so this projection names the
         selection, never a payload field. *)
      ([ "redeemer"; "action" ], String) ]

(** Schema for general typed minting-array programs (WO Phase 2).

    Bounds Input and Asset walks, enables scalar equality for count/quantity
    comparisons against literals, and exposes [script_info.current_policy]
    plus aligned [tx.mint.{policy,token_name,quantity}] Asset projections.
    Available to any minting-purpose policy — not an FC04-only schema. *)
let minting_array_schema ~guard_id ?maximum () =
  let bound_of source =
    match maximum with
    | None -> Unbounded
    | Some maximum -> Dynamic { guard_id; source; maximum }
  in
  let with_bound schema ~path ~element ~axis ~source =
    update_projection_bound schema ~path ~element ~axis
      ~bound:(bound_of source)
  in
  match
    with_bound default_schema ~path:[ "tx"; "inputs"; "txid" ] ~element:String
      ~axis:Input ~source:"tx.inputs length"
  with
  | Error _ as e -> e
  | Ok schema -> (
      match
        with_bound schema ~path:[ "tx"; "inputs"; "index" ] ~element:Integer
          ~axis:Input ~source:"tx.inputs length"
      with
      | Error _ as e -> e
      | Ok schema -> (
          match
            with_bound schema ~path:[ "tx"; "mint"; "policy" ] ~element:String
              ~axis:Asset ~source:"tx.mint asset rows"
          with
          | Error _ as e -> e
          | Ok schema -> (
              match
                with_bound schema ~path:[ "tx"; "mint"; "token_name" ]
                  ~element:String ~axis:Asset ~source:"tx.mint asset rows"
              with
              | Error _ as e -> e
              | Ok schema -> (
                  match
                    with_bound schema ~path:[ "tx"; "mint"; "quantity" ]
                      ~element:Integer ~axis:Asset
                      ~source:"tx.mint asset rows"
                  with
                  | Error _ as e -> e
                  | Ok schema -> (
                      match
                        add_scalar_projection schema
                          ~path:[ "script_info"; "current_policy" ]
                          ~element:String
                      with
                      | Error _ as e -> e
                      | Ok schema ->
                          Ok { schema with allow_scalar_equality = true })))))

let fc05_schema ~output_guard_id ~signer_guard_id ~output_source
    ~signer_source ?output_maximum ?signer_maximum () =
  if
    (match output_maximum with Some o -> Z.sign o < 0 | None -> false)
    || (match signer_maximum with Some s -> Z.sign s < 0 | None -> false)
  then
    Error { code = "KARD-E2401"; path = "tx.outputs/tx.signatories";
            message = "FC05 output and signer guard maxima must be non-negative" }
  else
    let output_bound =
      match output_maximum with
      | None -> Unbounded
      | Some maximum ->
          Dynamic { guard_id = output_guard_id; source = output_source; maximum }
    in
    let signer_bound =
      match signer_maximum with
      | None -> Unbounded
      | Some maximum ->
          Dynamic { guard_id = signer_guard_id; source = signer_source; maximum }
    in
    match update_projection_bound default_schema
            ~path:[ "tx"; "outputs"; "address" ] ~element:Address
            ~axis:Output ~bound:output_bound with
    | Error error -> Error error
    | Ok schema ->
        (match update_projection_bound schema
                 ~path:[ "tx"; "outputs"; "value" ] ~element:Value
                 ~axis:Output ~bound:output_bound with
         | Error error -> Error error
         | Ok schema ->
             (match update_projection_bound schema
                      ~path:[ "tx"; "signatories" ]
                      ~element:Payment_key_hash ~axis:Signer ~bound:signer_bound with
              | Error error -> Error error
              | Ok schema ->
                  let scalars =
                    [ ([ "datum"; "beneficiary" ], Payment_key_hash);
                      ([ "datum"; "custodian" ], Payment_key_hash);
                      ([ "datum"; "amount" ], Lovelace);
                      ([ "datum"; "deadline" ], Posix_time);
                      ([ "tx"; "validity"; "from" ], Posix_time);
                      ([ "redeemer"; "action" ], String) ]
                  in
                  (match List.fold_left
                    (fun result (path, element) ->
                      match result with
                      | Error _ as error -> error
                      | Ok schema -> add_scalar_projection schema ~path ~element)
                    (Ok schema) scalars with
                   | Error _ as error -> error
                   | Ok schema -> Ok (with_scalar_equality schema))))

(** Generic checked-program layout for Array-IR {!Array_ir.lower_program}.

    Inspects no binding names. Accepts arbitrary binding sets. Refuses
    [Checked_require_always_accept] on this route. Does not replace
    {!validate_checked_plan}, which remains the FC03 canonical contract. *)
let validate_checked_program_layout (checked : checked_program) =
  let first_span =
    match checked with
    | [] ->
        { Syntax.start_pos = { line = 1; column = 1 };
          end_pos = { line = 1; column = 1 } }
    | Checked_binding binding :: _ -> binding.source_binding.span
    | Checked_require require :: _ -> require.source_require.span
    | Checked_require_always_accept message :: _ -> message.span
    | Checked_params names :: _ -> (List.hd names).span
  in
  let always =
    List.find_map
      (function
        | Checked_require_always_accept message -> Some message
        | Checked_binding _ | Checked_require _ | Checked_params _ -> None)
      checked
  in
  match always with
  | Some message ->
      Error
        { code = "KARD-E2624";
          span = message.span;
          message =
            "require_always_accept is not supported on the generic array route" }
  | None -> (
      let requires =
        List.filter_map
          (function
            | Checked_require require -> Some require
            | Checked_binding _ | Checked_require_always_accept _
            | Checked_params _ -> None)
          checked
      in
      match requires with
      | [] ->
          Error
            { code = "KARD-E2203";
              span = first_span;
              message = "array program requires exactly one terminal require" }
      | first :: _ :: _ ->
          Error
            { code = "KARD-E2204";
              span = first.source_require.span;
              message = "array program requires exactly one require statement" }
      | [ require ]
        when (match List.rev checked with
              | Checked_require _ :: _ -> false
              | _ -> true) ->
          Error
            { code = "KARD-E2205";
              span = require.source_require.span;
              message = "require must be the terminal statement" }
      | [ require ] -> (
          match require.predicate.typ with
          | Scalar Boolean -> Ok ()
          | _ ->
              Error
                { code = "KARD-E2206";
                  span = require.source_require.span;
                  message = "require predicate must be scalar Boolean" }))

let validate_checked_plan (checked : checked_program) =
  let value name =
    List.find_map
      (function
       | Checked_binding b
         when b.source_binding.node.name.node = name -> Some b.value
       | _ -> None)
      checked
  in
  let named name expression =
    match expression.form with
    | Checked_name actual -> String.equal name actual
    | _ -> false
  in
  let projection path expression =
    match expression.form, expression.source.node with
    | Checked_projection, Syntax.Projection actual -> actual = path
    | _ -> false
  in
  let requires =
    List.filter_map
      (function
        | Checked_require require -> Some require
        | Checked_binding _ | Checked_require_always_accept _
        | Checked_params _ -> None)
      checked
  in
  let first_span =
    match checked with
    | [] -> { Syntax.start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = 1 } }
    | Checked_binding binding :: _ -> binding.source_binding.span
    | Checked_require require :: _ -> require.source_require.span
    | Checked_require_always_accept message :: _ -> message.span
    | Checked_params names :: _ -> (List.hd names).span
  in
  match requires with
  | [] ->
      Error { code = "KARD-E2203";
              span = first_span;
              message = "FC03 plan requires exactly one terminal require" }
  | first :: _ :: _ ->
      Error { code = "KARD-E2204"; span = first.source_require.span;
              message = "FC03 plan requires exactly one require statement" }
  | [ require ]
    when (match List.rev checked with Checked_require _ :: _ -> false | _ -> true) ->
      Error { code = "KARD-E2205"; span = require.source_require.span;
              message = "require must be the terminal statement" }
  | [ require ] ->
      (match require.predicate.typ with
       | Scalar Boolean -> Ok ()
       | _ ->
           Error { code = "KARD-E2206"; span = require.source_require.span;
                   message = "require predicate must be scalar Boolean" })
      |> (function
       | Error _ as error -> error
       | Ok () ->
           match value "authorized", value "signed", value "votes",
                 value "count", value "enough" with
           | Some authorized, Some signed, Some votes, Some count, Some enough ->
               let authorized_form =
                 match authorized.form with
                 | Checked_array_literal (_ :: _ as values) ->
                     List.for_all
                       (fun value ->
                         match value.form with
                         | Checked_string_literal _ -> true
                         | _ -> false)
                       values
                 | _ -> false
               in
               let signed_form =
                 match signed.form with
                 | Checked_membership (needle, haystack) ->
                     named "authorized" needle
                     && projection [ "tx"; "signatories" ] haystack
               | _ -> false
               in
               let votes_form =
                 match votes.form with
                 | Checked_int_each operand -> named "signed" operand
                 | _ -> false
               in
               let count_form =
                 match count.form with
                 | Checked_reduction (Syntax.Sum, operand) -> named "votes" operand
                 | _ -> false
               in
               let enough_form =
                 match enough.form with
                 | Checked_greater_equal (left, right) ->
                     named "count" left
                     && (match right.form with
                         | Checked_integer_literal _ -> true
                         | _ -> false)
                 | _ -> false
               in
               let require_form = named "enough" require.predicate in
               if not (authorized_form && signed_form && votes_form
                       && count_form && enough_form && require_form) then
                 Error { code = "KARD-E2213"; span = signed.source.span;
                         message = "checked program is not the canonical FC03 plan" }
               else
                 let duplicate_authorized =
                   match authorized.form with
                   | Checked_array_literal values ->
                       let strings =
                         List.filter_map
                           (fun value ->
                             match value.form with
                             | Checked_string_literal text -> Some text
                             | _ -> None)
                           values
                       in
                       List.find_opt
                         (fun text -> List.length (List.filter ((=) text) strings) > 1)
                         strings
                       |> Option.map (fun text -> (authorized.source.span, text))
                   | _ -> None
                 in
                 let threshold_error =
                   match authorized.typ, enough.form with
                   | Shaped_array (_, { bound = Static maximum; _ }),
                     Checked_greater_equal (_, right) ->
                       (match right.form with
                        | Checked_integer_literal threshold
                          when Z.sign threshold < 0 || Z.gt threshold maximum ->
                            Some enough.source.span
                        | _ -> None)
                   | _ -> None
                 in
                 (match threshold_error with
                  | Some span ->
                      Error { code = "KARD-E2212"; span;
                              message = "FC03 threshold must be between zero and authorized cardinality" }
                  | None ->
                      (match duplicate_authorized with
                       | Some (span, text) ->
                           Error { code = "KARD-E2209"; span;
                                   message = Printf.sprintf
                                     "authorized contains duplicate value `%s`" text }
                       | None -> Ok ()))
           | _ ->
               Error { code = "KARD-E2213";
                       span = require.predicate.source.span;
                       message = "checked program is not the canonical FC03 plan" })

let validate_plan_program ?(schema = default_schema) program =
  let requires =
    List.filter
      (fun (statement : Syntax.statement Syntax.located) ->
        match statement.node with
        | Syntax.Require _ -> true
        | Syntax.Purpose _ | Syntax.Params _ | Syntax.Binding _
        | Syntax.Require_always_accept _ -> false)
      program
  in
  let layout_error =
    match requires with
    | [] ->
        Some
          { code = "KARD-E2203";
            span =
              (match program with
               | first :: _ -> first.span
               | [] -> { Syntax.start_pos = { line = 1; column = 1 };
                         end_pos = { line = 1; column = 1 } });
            message = "FC03 plan requires exactly one terminal require" }
    | first :: _ :: _ ->
        Some
          { code = "KARD-E2204"; span = first.span;
            message = "FC03 plan requires exactly one require statement" }
    | [ require ]
      when (match List.rev program with
            | { node = Syntax.Require _; _ } :: _ -> false
            | _ -> true) ->
        Some
          { code = "KARD-E2205"; span = require.span;
            message = "require must be the terminal statement" }
    | [ _ ] -> None
  in
  match layout_error with
  | Some error -> Error error
  | None ->
      (match check_program ~schema program with
       | Error _ as error -> error
       | Ok checked ->
           (match validate_checked_plan checked with
            | Error _ as error -> error
            | Ok () -> Ok checked))

let string_of_schema_error (error : schema_error) =
  Printf.sprintf "%s at `%s`: %s" error.code error.path error.message

(* G2 (class 5, DEBT-DEFECTS-4): located check errors name the file they came
   from. The default keeps the historical rendering byte-identical. *)
let string_of_error ?(path = "") error =
  let legacy =
    Printf.sprintf "%s %s: %s" error.code
      (Syntax.string_of_span error.span) error.message
  in
  if String.equal path "" then legacy else Printf.sprintf "%s:%s" path legacy
