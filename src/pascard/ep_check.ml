(* EP-PASCARD — locked-surface checker (M2).

   Consumes [Ep_syntax.program], resolves [uses] against [Ep_units] plus
   the in-file LD-P2 section, and elaborates one of three forms:

   - R1: no params; the body is a single accept; the context is ignored.
   - R2: params with no casts; legs over TxInfo paths, consts and
     literals; a purpose-specific read below ctx.ScriptInfo (such as
     .Datum) is refused — it needs the cast, as is any purpose-gated
     leg (ADDENDUM 6(3) + 8(1): MintsAsset*, SpendsAsset*,
     OutputPays*, AssetPaidToAtLeast, EndsBefore/EndsAtOrBefore,
     SignedBy, StartsAtOrAfter/StartsAfter). The script has no purpose
     check; ValuePaidToAtLeast, Sha256 and Sha256Of keep their own
     S-02 Spending guard.
   - locked/named: entry casts bind every declared var and dominate the
     policy; the ScriptInfo cast states the purpose once.

   Policy statements are requires over boolean expressions, if/else,
   accept and reject. One error is returned (the first, in source
   order); codes are the PASC-EP-E0xx range (see the lane report). *)

open Ep_syntax

type error = Ep_types.error = { code : string; message : string; at : span }

let err = Ep_types.err

(* Lane 88 (B2): a key-hash slot takes only a PaymentKeyHash constant
   (56-hex) or a declared key constant; anything else is the decided
   located error (the older route's PASC-P5-E005 code and posture). *)
let refuse_bare_string_key pred at =
  err "PASC-P5-E005" at
    (Printf.sprintf
       "%s takes a key hash here: a PaymentKeyHash('<56 hex digits>') \
        const or a declared key constant (a quoted string is not a key)"
       pred)

let canon s = String.lowercase_ascii s

(* --- Checked program. --- *)

type fspec =
  | F_bytes
  | F_rawbytes
  | F_int
  | F_sub of (Z.t * Z.t)

(* PAS-26 script parameter types: a 28-byte payment key hash, an
   integer, or opaque Data (declared and bound, read by nothing). *)
type pty = P_pkh | P_int | P_data

type operand =
  | O_datum of { index : int; spec : fspec }
  | O_output_datum of {
      output : int;
      index : int;
      spec : fspec;
      arity : int;
      tag : int;
    }
  | O_output_datum_tag of { output : int; arity : int }
  | O_param of { name : string; pty : pty }
  | O_const_bytes of string
  | O_const_int of Z.t
  | O_lit of Z.t
  | O_redeemer
  | O_redeemer_field of { index : int; spec : fspec }
  | O_redeemer_tag
  | O_arith of { op : arith_op; lhs : operand; rhs : operand }
  | O_bytes_lit of string

and arith_op = AMul | ADiv | AMod

(* Lane 88 r10 (twin 15): a value-leg quantity bound is a finite
   non-negative integer literal or a dynamic integer-arithmetic tree
   (the older value route lowers [P.Int_arith] in exactly these
   slots). Literal-only trees fold at check time (below), so they
   take the byte-identical literal path everywhere. *)

type cmp = Cmp_eq | Cmp_ne | Cmp_lt | Cmp_le | Cmp_gt | Cmp_ge

(* Lane 88 r10 (twin 14): an upper-bound fence reads a finite
   integer-literal bound or an integer datum field (the older fence
   route admits literals and datum fields; consts, params, arithmetic
   and output-datum reads stay a twin gap). *)
type fence_bound =
  | Fence_lit of Z.t
  | Fence_datum of operand

(* Lane 88 r10 (twin 15): a value-leg quantity bound is a finite
   non-negative integer literal (folded or written) or a dynamic
   arithmetic tree over integer operands. *)
type quantity_bound =
  | Quantity_lit of Z.t
  | Quantity_arith of operand

type bool_expr =
  | E_signed_by of {
      signer : operand;
      sigs_field : int;
      sigs_name : string;
      at : span;
    }
  | E_threshold_count of {
      bound : Z.t;
      threshold : int;
      keys : string list;
      sigs_field : int;
      sigs_name : string;
      at : span;
    }
  | E_starts_after of {
      deadline : operand;
      range_field : int;
      range_name : string;
      interval : Ep_schema.interval;
      strict : bool;
      at : span;
    }
  | E_paid of {
      beneficiary : operand;
      minimum : operand;
      outputs_field : int;
      outputs_field_name : string;
      at : span;
    }
  | E_mints_one of {
      mint_field : int;
      mint_field_name : string;
      at : span;
    }
  | E_mints_asset_at_least of {
      symbol : operand;
      token : operand;
      bound : quantity_bound;
      mint_field : int;
      mint_field_name : string;
      at : span;
    }
  | E_mints_asset_exactly of {
      symbol : operand;
      token : operand;
      quantity : quantity_bound;
      mint_field : int;
      mint_field_name : string;
      at : span;
    }
  | E_spends_asset_at_least of {
      symbol : operand;
      token : operand;
      bound : quantity_bound;
      inputs_field : int;
      inputs_field_name : string;
      at : span;
    }
  | E_output_pays_asset of {
      party : operand;
      symbol : operand;
      token : operand;
      bound : quantity_bound;
      outputs_field : int;
      outputs_field_name : string;
      at : span;
    }
  | E_asset_paid of {
      party : operand;
      symbol : operand;
      token : operand;
      bound : quantity_bound;
      outputs_field : int;
      outputs_field_name : string;
      at : span;
    }
  | E_own_hash of {
      expected : operand;
      inputs_field : int;
      inputs_field_name : string;
      at : span;
    }
  | E_withdraws_from of {
      cred : operand;
      wdrl_field : int;
      wdrl_field_name : string;
      at : span;
    }
  | E_withdraws_at_least of {
      cred : operand;
      bound : Z.t;
      wdrl_field : int;
      wdrl_field_name : string;
      at : span;
    }
  | E_ends_before of {
      bound : fence_bound;
      validity_field : int;
      validity_field_name : string;
      at : span;
    }
  | E_ends_at_or_before of {
      bound : fence_bound;
      validity_field : int;
      validity_field_name : string;
      at : span;
    }
  | E_output_pays_lovelace of {
      party : operand;
      bound : quantity_bound;
      outputs_field : int;
      outputs_field_name : string;
      at : span;
    }
  | E_cert_kind_is of { kind : int; at : span }
  | E_cert_cred_is of { cred : operand; at : span }
  | E_voter_kind_is of { kind : int; at : span }
  | E_voter_cred_is of { cred : operand; at : span }
  | E_proposal_action_is of { kind : int; at : span }
  | E_proposal_deposit_at_least of { bound : Z.t; at : span }
  | E_authority of {
      txid : string;
      index : int;
      inputs_field : int;
      inputs_field_name : string;
      at : span;
    }
  | E_sha of { digest : operand; at : span }
  | E_reward_cred_is of { cred : operand; at : span }
  | E_sha256_of of { preimage : operand; digest : operand; at : span }
  | E_and of { left : bool_expr; right : bool_expr; at : span }
  | E_or of { left : bool_expr; right : bool_expr; at : span }
  | E_not of { inner : bool_expr; at : span }
  | E_cmp of { op : cmp; left : operand; right : operand; at : span }

type policy_stmt =
  | P_require of { cond : bool_expr; at : span }
  | P_if of {
      cond : bool_expr;
      then_p : policy_stmt;
      else_p : policy_stmt option;
      at : span;
    }
  | P_case of {
      redeemer_field : int;
      redeemer_name : string;
      arms : case_arm list;
      int_case : bool;
      at : span;
    }
  | P_accept of span
  | P_reject of span

and case_arm = {
  arm_tag : int;
  arm_arity : int;
  arm_body : policy_stmt list;
  at : span;
}

type datum_need = {
  layout : (string * fspec) list;
  tag : int;
  at : span;
  opt_index : int;
  opt_nothing_tag : int;
  opt_nothing_name : string;
  opt_just_tag : int;
  opt_just_name : string;
  checks : (int * Ep_schema.datum_check) list;
}

(* A declared script parameter, in declaration order. [cp_used] says
   whether the policy reads it (only a read parameter is decoded). *)
type checked_param = {
  cp_name : string;
  cp_pty : pty;
  cp_at : span;
  cp_used : bool;
}

type checked = {
  name : string;
  ctx_var : string;
  script_params : checked_param list;
  ctx_at : span;
  r1 : bool;
  header_at : span;
  schema : Ep_schema.t option;
  purpose_gate : (Ep_units.purpose * span * Ep_schema.gate) option;
  datum : datum_need option;
  needs_tx : bool;
  policy : policy_stmt list;
}

(* --- Unit resolution (M4: every unit is an environment; the schema
   unit is the context parameter's unit). --- *)

let resolve_uses ?unit_dir (uses : ident list) :
    ((string * Ep_units.unit_env) list, error) result =
  match Ep_units.resolve_uses ?unit_dir uses with
  | Ok envs -> Ok envs
  | Error (Ep_units.Duplicate { name; at }) ->
      err "PASC-EP-E004" at
        (Printf.sprintf "duplicate uses unit '%s'" name)
  | Error (Ep_units.Broken { name; message; at }) ->
      err "PASC-EP-E012" at
        (Printf.sprintf "unit %s is broken: %s" name message)
  | Error (Ep_units.Unknown { name; at }) ->
      err "PASC-EP-E003" at
        (Printf.sprintf
           "unknown unit '%s': no %s.pasunit beside the source and no \
            embedded unit '%s'"
           name name name)

(* --- Operands and boolean expressions. --- *)

type scope = {
  units : (string * Ep_units.unit_env) list;
  schema : Ep_schema.t;
  infile : Ep_units.unit_env;
  consts : (string * Ep_types.const_entry) list;
  ctx_var : string option;
  declared : (string * dotted) list;
  params : (string * pty * span) list;
  mutable used_params : string list;
  mutable bound : (string * var_kind) list;
  mutable purpose : (Ep_units.purpose * span) option;
  mutable datum_record : datum_record_ref option;
}

(* ADDENDUM 8(1) (user decision 2026-11-18): what a purpose-gated
   leg demands of the program's purpose cast. [Specific p] (ADDENDUM
   6(3) legs) needs exactly purpose [p]; [Any_cast] (value/Ends legs
   and the audited SignedBy/Starts legs, whose walks read
   purpose-free TxInfo fields) is satisfied by a cast to any purpose —
   only a program with no cast at all refuses. *)
and cast_need = Specific of Ep_units.purpose | Any_cast

and var_kind =
  | V_context
  | V_cast of { purpose : Ep_units.purpose; case_shape : Ep_schema.case_shape }
  | V_datum of datum_record_ref
  | V_output_datum of { output : int; record : Ep_units.record_shape }
  | V_redeemer_field of { index : int; spec : fspec }

and datum_record_ref = {
  dr_unit : string option;
  dr_record : Ep_units.record_shape;
  dr_case : Ep_schema.case_shape;
  dr_opt_field : string;
}

let lookup_bound scope name =
  List.find_opt
    (fun (n, _) -> String.equal (canon n) (canon name))
    scope.bound

let lookup_const scope name =
  List.find_opt
    (fun (n, _) -> String.equal (canon n) (canon name))
    scope.consts

let is_declared scope name =
  List.exists
    (fun (n, _) -> String.equal (canon n) (canon name))
    scope.declared

let declared_type scope name =
  List.find_opt
    (fun (n, _) -> String.equal (canon n) (canon name))
    scope.declared

let find_param scope name =
  List.find_opt
    (fun (n, _, _) -> String.equal (canon n) (canon name))
    scope.params

let params_out scope : checked_param list =
  List.map
    (fun (n, pty, at) ->
      {
        cp_name = n;
        cp_pty = pty;
        cp_at = at;
        cp_used = List.mem (canon n) scope.used_params;
      })
    scope.params

let dotted_equal (a : dotted) (b : dotted) =
  List.length a.segments = List.length b.segments
  && List.for_all2
       (fun x y -> String.equal (canon x) (canon y))
       a.segments b.segments

(* Capability 7: Integer datum fields read as integers (the wire
   shape is a plain integer, decoded exactly like PosixTime — both
   are [F_int]). This enables integer datum comparisons
   ([R.totalSum >= R.goal]) and Integer operands everywhere [F_int]
   is accepted (deadlines, minimums, indices). *)
(* Capability 11a: Bytes datum fields read as raw bytes (no 28-byte
   gate — the older route's Datum_bytes element). Usable everywhere
   bytes operands are accepted; nominal 28-byte positions fail
   closed on non-28-byte values by mismatch. *)
let fspec_of_field_type : Ep_units.field_type -> (fspec, bool) result =
  function
  | Ep_units.F_scalar Ep_units.Bytes28 -> Ok F_bytes
  | Ep_units.F_scalar Ep_units.Bytes -> Ok F_rawbytes
  | Ep_units.F_scalar Ep_units.Int -> Ok F_int
  | Ep_units.F_scalar Ep_units.Integer -> Ok F_int
  | Ep_units.F_subrange { lower; upper } -> Ok (F_sub (lower, upper))
  | _ -> Error false

(* Resolve a datum field against one record. *)
let field_in_record (record : Ep_units.record_shape) field :
    (int * fspec) option =
  match Ep_units.find_field record field with
  | None -> None
  | Some (index, ftype) -> (
      match fspec_of_field_type ftype with
      | Ok spec -> Some (index, spec)
      | Error _ -> None)

(* A ctx-rooted or var-rooted value path. *)
let rec resolve_path scope (root : ident) (selectors : ident list)
    (at : span) : (operand, error) result =
  let is_ctx =
    match scope.ctx_var with
    | Some ctx -> String.equal (canon root.text) (canon ctx)
    | None -> false
  in
  if is_ctx then resolve_ctx_path scope root selectors at
  else
    match lookup_bound scope root.text with
    | Some (_, V_datum record_ref) -> (
        match selectors with
        | [ field ] -> (
            match field_in_record record_ref.dr_record field.text with
            | None ->
                err "PASC-EP-E008" field.at
                  (Printf.sprintf "record %s has no field '%s'"
                     record_ref.dr_record.record_name field.text)
            | Some (index, spec) ->
                Ok (O_datum { index; spec }))
        | _ ->
            err "PASC-EP-E008" at "expected a '<datum>.<field>' path here")
    | Some (_, V_output_datum { output; record }) -> (
        match selectors with
        | [ field ] -> (
            match field_in_record record field.text with
            | None when String.equal (canon field.text) "tag" ->
                (* Capability 8 Tag twin (lane 88 r10): [C.Tag] reads
                   the bound output's inline datum Constr tag as an
                   integer (the older route's Tag read). The tag is
                   never pinned; the gate pins the bound record's
                   field count (a Tag-only read binds the empty
                   record, so the gate is the older arity-zero one).
                   A declared record field named 'tag' reads as a
                   field above, never here. *)
                Ok
                  (O_output_datum_tag
                     { output; arity = List.length record.fields })
            | None ->
                err "PASC-EP-E008" field.at
                  (Printf.sprintf "record %s has no field '%s'"
                     record.record_name field.text)
            | Some (index, spec) ->
                Ok
                  (O_output_datum
                     {
                       output;
                       index;
                       spec;
                       arity = List.length record.fields;
                       tag = record.constr_tag;
                     }))
        | _ ->
            err "PASC-EP-E008" at
              "expected a '<output-datum>.<field>' path here")
    | Some (_, V_redeemer_field { index; spec }) -> (
        match selectors with
        | [] -> Ok (O_redeemer_field { index; spec })
        | _ ->
            err "PASC-EP-E008" at
              (Printf.sprintf
                 "redeemer field '%s' is a value: it takes no selectors"
                 root.text))
    | Some _ ->
        err "PASC-EP-E008" root.at
          (Printf.sprintf "'%s' is not a bound datum var" root.text)
    | None when find_param scope root.text <> None -> (
        match (find_param scope root.text, selectors) with
        | Some (name, pty, _), [] ->
            scope.used_params <- canon name :: scope.used_params;
            Ok (O_param { name; pty })
        | _ ->
            err "PASC-EP-E008" at
              (Printf.sprintf
                 "script parameter '%s' is a value: it takes no selectors"
                 root.text))
    | None -> (
        match (lookup_const scope root.text, selectors) with
        | Some (_, entry), [] -> (
            match (entry.c_bytes, entry.c_int) with
            | Some bytes, _ -> Ok (O_const_bytes bytes)
            | None, Some n -> Ok (O_const_int n)
            | None, None -> failwith "const without a value")
        | Some _, _ :: _ ->
            err "PASC-EP-E008" at
              (Printf.sprintf "const '%s' takes no selectors" root.text)
        | None, _ -> (
            match scope.ctx_var with
            | None ->
                err "PASC-EP-E007" root.at
                  (Printf.sprintf "'%s' is not bound" root.text)
            | Some _ ->
                err "PASC-EP-E008" root.at
                  (Printf.sprintf "'%s' is not bound here%s" root.text
                     (match scope.params with
                     | [] -> ""
                     | ps ->
                         Printf.sprintf " (declared script parameters: %s)"
                           (String.concat ", "
                              (List.map (fun (n, _, _) -> n) ps))))))

and resolve_ctx_path scope (root : ident) (selectors : ident list)
    (at : span) : (operand, error) result =
  let sels = List.map (fun (s : ident) -> s.text) selectors in
  let si_name = scope.schema.Ep_schema.si_field_name in
  let re_name = scope.schema.Ep_schema.re_field_name in
  match (List.map canon sels, scope.datum_record) with
  | [ s1 ], _ when String.equal s1 (canon re_name) ->
      (* Capability 2: the context redeemer reads as bytes (the
         undecoded redeemer Data; the leg unBData's it with no length
         gate, like the older route's Message walk). *)
      Ok O_redeemer
  | [ s1; s2 ], _ when String.equal s1 (canon re_name)
      && String.equal (canon s2) "tag" ->
      (* Twin 15 (lane 88 r10): [ctx.Redeemer.Tag] reads the redeemer
         Constr tag as an integer (the older route's Tag read feeds the
         tag straight into the leg). Any tag is accepted — the tag IS
         the value; a non-Constr redeemer faults the builtin
         fail-closed, like the output-datum Tag twin. *)
      Ok O_redeemer_tag
  | [ s1; s2; field ], Some record_ref
    when String.equal s1 (canon si_name)
         && String.equal s2 (canon record_ref.dr_opt_field) -> (
      (* Locked mode: ctx datum paths read the bound record. *)
      match field_in_record record_ref.dr_record field with
      | None ->
          err "PASC-EP-E008" at
            (Printf.sprintf "record %s has no field '%s'"
               record_ref.dr_record.record_name field)
      | Some (index, spec) -> Ok (O_datum { index; spec }))
  | [ s1; _; _ ], None when String.equal s1 (canon si_name) ->
      (* R2 has no casts, so no datum record: a purpose-specific
         datum read is refused (WO M2, lane-rules R2). R2 legs read
         transaction paths, consts and literals. *)
      err "PASC-EP-E008" at
        (Printf.sprintf
           "a datum read needs the spending cast: narrow the context \
            with 'as %s.%s' and cast the datum first"
           scope.schema.Ep_schema.unit_name
           (Ep_units.purpose_type_name Ep_units.Spending))
  | _ ->
      let path = String.concat "." (root.text :: sels) in
      err "PASC-EP-E008" at
        (Printf.sprintf "'%s' is not a value path here" path)

let operand_is_bytes = function
  | O_datum { spec = F_bytes; _ }
  | O_datum { spec = F_rawbytes; _ }
  | O_output_datum { spec = F_bytes; _ }
  | O_output_datum { spec = F_rawbytes; _ }
  | O_redeemer_field { spec = F_bytes; _ }
  | O_redeemer_field { spec = F_rawbytes; _ }
  | O_const_bytes _
  | O_bytes_lit _
  | O_redeemer
  | O_param { pty = P_pkh; _ } ->
      true
  | O_datum _ | O_output_datum _ | O_output_datum_tag _ | O_redeemer_field _
  | O_redeemer_tag
  | O_arith _
  | O_const_int _ | O_lit _ | O_param _ ->
      false

let operand_is_int = function
  | O_datum { spec = F_int; _ }
  | O_datum { spec = F_sub _; _ }
  | O_output_datum { spec = F_int; _ }
  | O_output_datum { spec = F_sub _; _ }
  | O_output_datum_tag _
  | O_redeemer_tag
  | O_arith _
  | O_redeemer_field { spec = F_int; _ }
  | O_const_int _
  | O_lit _
  | O_param { pty = P_int; _ } ->
      true
  | O_datum _ | O_output_datum _ | O_redeemer_field _ | O_const_bytes _
  | O_bytes_lit _ | O_redeemer | O_param _ ->
      false

let expr_at : expr -> span = function
  | Path p -> p.at
  | Int i -> i.at
  | Str s -> s.at
  | Call c -> c.at

let check_value_operand scope (e : expr) : (operand, error) result =
  match e with
  | Path { root; selectors; at } -> resolve_path scope root selectors at
  | Int { value; at = _ } -> Ok (O_lit value)
  | Str { value; at = _ } -> Ok (O_bytes_lit value)
  | Call _ ->
      err "PASC-EP-E008" (expr_at e) "expected a value operand here"


let is_txinfo_root scope (root : ident) selectors ~want at :
    (unit, error) result =
  match scope.ctx_var with
  | Some ctx when String.equal (canon root.text) (canon ctx) ->
      let sels = List.map (fun (s : ident) -> canon s.text) selectors in
      if sels = want then Ok ()
      else
        err "PASC-EP-E008" at
          (Printf.sprintf "expected %s.%s here" ctx (String.concat "." want))
  | _ ->
      err "PASC-EP-E008" root.at
        (match scope.ctx_var with
        | Some ctx ->
            Printf.sprintf "'%s' is not the context parameter '%s'" root.text
              ctx
        | None -> Printf.sprintf "'%s' is not bound" root.text)

let join_names names =
  match List.rev names with
  | [] -> "nothing"
  | [ last ] -> last
  | last :: rest -> String.concat ", " (List.rev rest) ^ " and " ^ last

(* Why an operand does not fit: a Data parameter is opaque. *)
let operand_why = function
  | O_param { name; pty = P_data } ->
      Printf.sprintf " (script parameter '%s' is raw Data: opaque)" name
  | O_param { name; pty = P_int } ->
      Printf.sprintf " (script parameter '%s' is an Integer)" name
  | O_param { name; pty = P_pkh } ->
      Printf.sprintf " (script parameter '%s' is a PaymentKeyHash)" name
  | O_redeemer -> " (the redeemer reads as bytes here)"
  | O_redeemer_tag -> " (the redeemer Constr tag reads as an integer here)"
  | O_arith _ -> " (an integer Mul/Div/Mod tree)"
  | O_redeemer_field { index; _ } ->
      Printf.sprintf " (redeemer field %d reads here)" index
  | O_bytes_lit _ -> " (a byte-string literal reads as bytes here)"
  | O_output_datum { output; _ } ->
      Printf.sprintf " (output %d's inline datum reads through its cast here)"
        output
  | O_output_datum_tag { output; _ } ->
      Printf.sprintf " (output %d's inline datum tag reads as an integer here)"
        output
  | _ -> ""

(* Lane 88 r10 (twin 15): call-form integer arithmetic (Mul/Div/Mod —
   the locked idiom for the older route's infix operators; the twin
   spelling decision is recorded in the r10 report). Only the
   value-builder legs' bound checkers route through here (mirroring
   the older admission set, which refuses arithmetic on every other
   leg with E022/E027); every other integer slot keeps refusing
   Calls. Literal-only trees fold with exact Z arithmetic (the older
   static-fold law); a literal zero divisor refuses at check time
   (the older E026 law). Dynamic trees carry [O_arith] to the
   lowering, where Div/Mod guard a computed zero with a located
   runtime reject (the older runtime div-by-zero law). *)
let int_literal_value = function
  | O_lit n | O_const_int n -> Some n
  | _ -> None

let rec eval_int_expr scope name (e : expr) : (operand, error) result =
  match e with
  | Call { name = opname; args; at } -> (
      match canon opname.text with
      | ("mul" | "div" | "mod") as op -> (
          match args with
          | [ l; r ] -> (
              match eval_int_expr scope name l with
              | Error _ as e -> e
              | Ok lhs -> (
                  match eval_int_expr scope name r with
                  | Error _ as e -> e
                  | Ok rhs ->
                      let op =
                        match op with
                        | "mul" -> AMul
                        | "div" -> ADiv
                        | _ -> AMod
                      in
                      (match int_literal_value lhs, int_literal_value rhs with
                      | Some a, Some b -> (
                          match op with
                          | AMul -> Ok (O_lit (Z.mul a b))
                          | ADiv ->
                              if Z.equal b Z.zero then
                                err "PASC-EP-E008" at
                                  (Printf.sprintf
                                     "'%s' needs a non-zero divisor \
                                      (division by zero)%s"
                                     name (operand_why rhs))
                              else Ok (O_lit (Z.div a b))
                          | AMod ->
                              if Z.equal b Z.zero then
                                err "PASC-EP-E008" at
                                  (Printf.sprintf
                                     "'%s' needs a non-zero divisor \
                                      (modulo by zero)%s"
                                     name (operand_why rhs))
                              else Ok (O_lit (Z.rem a b)))
                      | _ ->
                          if not (operand_is_int lhs) then
                            err "PASC-EP-E008" (expr_at l)
                              (Printf.sprintf
                                 "'%s' needs integer operands (Mul/Div/Mod \
                                  over key or datum bytes has no value)%s"
                                 name (operand_why lhs))
                          else if not (operand_is_int rhs) then
                            err "PASC-EP-E008" (expr_at r)
                              (Printf.sprintf
                                 "'%s' needs integer operands (Mul/Div/Mod \
                                  over key or datum bytes has no value)%s"
                                 name (operand_why rhs))
                          else
                            (* Twin 15b (lane 88 r10): a literal zero
                               divisor refuses even under a dynamic
                               dividend (the older E026 law: a program
                               that can only fail is refused here,
                               located, instead of compiling). *)
                            (match op with
                            | ADiv | AMod -> (
                                match int_literal_value rhs with
                                | Some b when Z.equal b Z.zero ->
                                    err "PASC-EP-E008" at
                                      (Printf.sprintf
                                         "'%s' needs a non-zero divisor \
                                          (%s)%s"
                                         name
                                         (match op with
                                         | ADiv -> "division by zero"
                                         | _ -> "modulo by zero")
                                         (operand_why rhs))
                                | _ -> Ok (O_arith { op; lhs; rhs }))
                            | AMul -> Ok (O_arith { op; lhs; rhs })))))

          | _ ->
              err "PASC-EP-E008" at
                (Printf.sprintf "'%s' takes 2 operands" opname.text))
      | _ -> check_value_operand scope e)
  | _ -> check_value_operand scope e

(* Capability 5: the older route's sha256 digest rule (the general
   teaching lowerer): 64 hexadecimal characters decode to the 32-byte
   digest; 28 raw bytes (a PaymentKeyHash const or datum field) pass
   through — a 32-byte hash never equals 28 bytes, so the leg is
   unsatisfiable but fail-closed, like the older route's const case;
   anything else is refused (the older route's E022). On the older
   route a datum digest is refused too (only the FC06 named fragment
   reads datum digests, with a field-0 preimage the locked surface
   does not read yet); here it compiles fail-closed — the mint
   spending-gate precedent (one-directional loosening, pinned). *)
let decode_sha256_digest (value : string) : (string, string) result =
  match Cabol_backend.Residual_line_dsl.decode_hex value with
  | Some bytes when Bytes.length bytes = 32 -> Ok (Bytes.to_string bytes)
  | _ when String.length value = 28 -> Ok value
  | _ ->
      Error
        (Printf.sprintf
           "digest %S is neither 64 hexadecimal characters (a sha256 \
            digest) nor 28 raw bytes"
           value)

(* Lane 88 r10 (twin 4): a currency-symbol/token-name operand
   decodes like the older route's [decode_asset_bytes]: a quoted
   literal is even-length hex of at most 64 characters (the 32-byte
   ledger cap), anything else is a located refusal. Declared
   PaymentKeyHash consts and 28-byte datum fields arrive already
   decoded (the older route admits only pkh consts and pkh fields
   in these slots). *)
let decode_asset_bytes ~label (value : string) : (string, string) result =
  let len = String.length value in
  if len land 1 = 1 then
    Error
      (Printf.sprintf "quoted %s must be even-length hex" label)
  else if len > 64 then
    Error
      (Printf.sprintf "%s exceeds the 32-byte ledger cap (64 hex characters)"
         label)
  else
    match Cabol_backend.Residual_line_dsl.decode_hex value with
    | Some bytes -> Ok (Bytes.to_string bytes)
    | None ->
        Error
          (Printf.sprintf "quoted %s must be hexadecimal" label)

(* ADDENDUM 12 (8), lane 88 r21: the authority-txid slot is an
   allow-list by origin. A quoted 64-hex TxId decodes to 32 bytes;
   any other quoted width — and a 64-character non-hex string — is a
   located PASC-EP-E015 refusal (wording modelled on Karda's
   KARD-E2823), never raw bytes, so a dead check can no longer
   compile. The older route's [normalize_source_txid] raw passthrough
   moved to the test-only `pascard_legacy_regression` library in the r26
   dedicated deletion lane: no installed surface spelling reaches it
   (non-locked sources refuse PASC-SURFACE-RETIRED, and the installed
   library cannot parse or lower an older-surface program). *)
let decode_authority_txid (value : string) : (string, string) result =
  (* Lane 88 r23 (N4): [value] is the literal after '' unescaping, so the
     count below is post-unescape — the message says so. *)
  let len = String.length value in
  if len <> 64 then
    Error
      (Printf.sprintf
         "quoted authority TxId must be exactly 64 hexadecimal characters \
          (32 bytes), got %d characters after unescaping"
         len)
  else
    match Cabol_backend.Residual_line_dsl.decode_hex value with
    | Some bytes when Bytes.length bytes = 32 -> Ok (Bytes.to_string bytes)
    | _ ->
        Error
          "quoted authority TxId must be exactly 64 hexadecimal characters \
           (32 bytes), got a 64-character string (after unescaping) that does \
           not decode"

(* Lane 88 r10 (twin 3): the threshold-count keys are declared
   PaymentKeyHash consts baked into the shared bounded walk at
   compile time (the older route's authorized set), so only const
   bytes qualify — quoted strings are refused like every other key
   slot, and anything that is not 28-byte key bytes is refused
   located. *)
let rec check_threshold_keys scope ~(pred : string) = function
  | [] -> Ok []
  | a :: rest -> (
      match check_value_operand scope a with
      | Error _ as e -> e
      | Ok operand -> (
          match operand with
          | O_bytes_lit _ -> refuse_bare_string_key pred (expr_at a)
          | O_const_bytes s ->
              if String.length s <> 28 then
                err "PASC-EP-E008" (expr_at a)
                  (Printf.sprintf
                     "'%s' needs 28-byte payment-key-hash key consts (a \
                      PaymentKeyHash const holds 28 bytes)"
                     pred)
              else
                (match check_threshold_keys scope ~pred rest with
                | Error _ as e -> e
                | Ok keys -> Ok (s :: keys))
          | _ ->
              err "PASC-EP-E008" (expr_at a)
                (Printf.sprintf "'%s' needs a payment-key-hash operand%s" pred
                   (operand_why operand))))

(* Lane 88 r10 (twin 3): the bound caps the signatory scan per
   authorized key (the older route's [bounded N]): a positive integer
   literal or const, like the authority index. *)
let check_threshold_bound scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n | O_const_int n ->
          if (not (Z.fits_int n)) || Z.compare n Z.one < 0 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a positive signatory-scan bound (the older \
                  CountUnique bound rule)"
                 name)
          else Ok n
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs an integer-literal signatory-scan bound%s" name
               (operand_why operand)))

(* Lane 88 r10 (twin 3): the threshold is the minimum
   distinct-authorized count, 0 to the authorized cardinality (3) —
   whatever the shared walk would reject is refused here with the
   call-site span. *)
let check_threshold_threshold scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n | O_const_int n ->
          if
            (not (Z.fits_int n)) || Z.compare n Z.zero < 0
            || Z.compare n (Z.of_int 3) > 0
          then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a threshold between 0 and the authorized \
                  cardinality (3)"
                 name)
          else Ok (Z.to_int n)
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf "'%s' needs an integer-literal threshold%s" name
               (operand_why operand)))

(* Lane 88 r10 (twin 3): the whole threshold-count call in one
   helper so the predicate arm keeps the proven nesting shape: bound,
   threshold, then the three key consts. *)
let check_threshold_call scope name a1 a2 key_args =
  match check_threshold_bound scope name a1 with
  | Error _ as e -> e
  | Ok bound -> (
      match check_threshold_threshold scope name a2 with
      | Error _ as e -> e
      | Ok threshold -> (
          match check_threshold_keys scope ~pred:name key_args with
          | Error _ as e -> e
          | Ok keys -> Ok (bound, threshold, keys)))

(* Lane 88 r10 (twin 4), narrowed r13 (ADDENDUM 8(2)): the
   token-name operand admits a quoted hex literal (even length, at
   most 64 hex characters), a declared 28-byte PaymentKeyHash const,
   or a 28-byte datum field — the older route's asset-bytes rule
   (quoted strings and other shapes refuse E008, mirroring E005).
   The currency-symbol operand left for the key slot
   ([check_policy_id_operand]); this helper now serves token names
   only. *)
let check_asset_operand scope name ~label a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_bytes_lit s -> (
          match decode_asset_bytes ~label s with
          | Ok _ -> Ok operand
          | Error detail ->
              err "PASC-EP-E008" (expr_at a)
                (Printf.sprintf "'%s' %s" name detail))
      | O_const_bytes s ->
          if String.length s <> 28 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a 28-byte token-name const (a \
                  PaymentKeyHash const holds 28 bytes)"
                 name)
          else Ok operand
      | O_datum { spec = F_bytes; _ } -> Ok operand
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a quoted hex token name, a declared PaymentKeyHash \
                const, or a 28-byte datum field%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 4): the mint bound is a finite non-negative
   integer literal or const (the older route's finite non-negative
   bound law); bare datum paths refuse, while call-form arithmetic
   bounds lower via Quantity_arith (twin 15b). *)
let check_asset_bound scope name a symbol token =
  match eval_int_expr scope name a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n | O_const_int n ->
          if (not (Z.fits_int n)) || Z.compare n Z.zero < 0 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a finite non-negative integer mint bound%s" name
                 (operand_why operand))
          else Ok (symbol, token, Quantity_lit n)
      | O_arith _ as arith -> Ok (symbol, token, Quantity_arith arith)
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite non-negative integer mint bound%s" name
               (operand_why operand)))

(* Lane 88 r13 (ADDENDUM 8(2)): the policy-id / currency-symbol slot
   is a key slot (FAM-2): only a validated 56-hex PaymentKeyHash
   constructor or a declared 28-byte constant; a quoted string is the
   located PASC-P5-E005 exactly as in the other key slots
   (review-r11/probes/quoted_sym.pascard). A PaymentKeyHash script
   parameter is admitted like the other key slots; a datum field is
   refused (E008, like the stake/governing key slots). The token-name
   slot keeps the asset-bytes rule ([check_asset_operand]). There is
   no empty-policy spelling on this surface: Ada is read through the
   lovelace legs (OutputPaysLovelaceAtLeast/ValuePaidToAtLeast, which
   take no symbol slot); the token slot likewise has no empty-string
   spelling (decode_hex rejects ""). *)
let check_policy_id_operand scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_bytes_lit _ -> refuse_bare_string_key name (expr_at a)
      | O_const_bytes s ->
          if String.length s <> 28 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a 28-byte currency-symbol const (a \
                  PaymentKeyHash const holds 28 bytes)"
                 name)
          else Ok operand
      | O_param { pty = P_pkh; _ } -> Ok operand
      | O_datum _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a PaymentKeyHash const or parameter (a datum \
                field is not a declared policy id)%s"
               name (operand_why operand))
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a PaymentKeyHash const or parameter%s" name
               (operand_why operand)))

(* Lane 88 r10 (twin 4): the whole asset-mint call in one helper so
   the predicate arm keeps the proven nesting shape: symbol, token,
   then the bound. *)
let check_asset_call scope name a1 a2 a3 =
  match check_policy_id_operand scope name a1 with
  | Error _ as e -> e
  | Ok symbol -> (
      match check_asset_operand scope name ~label:"token name" a2 with
      | Error _ as e -> e
      | Ok token -> check_asset_bound scope name a3 symbol token)

(* Lane 88 r10 (twin 10): the stake credential is key bytes — a
   PaymentKeyHash const, a declared key constant, or a PaymentKeyHash
   parameter; a quoted string is refused like any other quoted key
   (B2). A datum field is refused: the rewarding route carries no
   datum, and the older route refuses datum credentials at check time,
   so the twin mirrors the refusal instead of admitting a read the
   old route never evaluates. *)
let check_withdraw_cred scope name ~at a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_bytes_lit _ -> refuse_bare_string_key name at
      | O_datum _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a PaymentKeyHash const, parameter, or whole \
                stake credential (a datum field is not available on the \
                rewarding route)%s"
               name (operand_why operand))
      | _ ->
          if not (operand_is_bytes operand) then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf "'%s' needs a payment-key-hash operand%s" name
                 (operand_why operand))
          else Ok operand)

(* Lane 88 r10 (twin 10): the withdrawal minimum is an integer literal
   (the older rewarding route admits literals only — no datum, no
   arithmetic, no const — so the twin mirrors it exactly). *)
let check_withdraw_bound scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n ->
          if (not (Z.fits_int n)) || Z.compare n Z.zero < 0 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a finite non-negative integer withdrawal \
                  minimum%s"
                 name (operand_why operand))
          else Ok n
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite non-negative integer withdrawal \
                minimum%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 12): the lovelace minimum is a finite
   non-negative integer literal or const (the mint-twin bound law). *)
let check_lovelace_bound scope name a =
  match eval_int_expr scope name a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n | O_const_int n ->
          if (not (Z.fits_int n)) || Z.compare n Z.zero < 0 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a finite non-negative integer lovelace \
                  minimum%s"
                 name (operand_why operand))
          else Ok (Quantity_lit n)
      | O_arith _ as arith -> Ok (Quantity_arith arith)
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite non-negative integer lovelace minimum%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 13): the expected governing key is a key slot
   like the stake credential — a quoted literal is refused (B2); a
   datum field is not available under governance ScriptInfo shapes
   (the older route's E025 operand posture), so it refuses like the
   rewarding route's datum refusal. *)
let check_gov_cred scope name ~at a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_bytes_lit _ -> refuse_bare_string_key name at
      | O_datum _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a PaymentKeyHash const, parameter, or whole \
                governing key (a datum field is not available under \
                governance ScriptInfo shapes)%s"
               name (operand_why operand))
      | _ ->
          if not (operand_is_bytes operand) then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf "'%s' needs a payment-key-hash operand%s" name
                 (operand_why operand))
          else Ok operand)

(* Lane 88 r10 (twin 13): the governance kind tag is an integer
   literal naming a ledger constructor tag (the older route's kind
   names resolve to these tags at check time — the twin pins the tag
   directly). Unknown tags refuse with the sanctioned spellings, like
   the older E005 unknown-kind refusal. *)
let check_gov_kind scope name ~table a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n when Z.fits_int n ->
          let tag = Z.to_int n in
          if List.exists (fun (_, t) -> t = tag) table then Ok tag
          else
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf "'%s' needs a known constructor tag (%s)%s" name
                 (String.concat ", "
                    (List.map
                       (fun (spelling, t) -> Printf.sprintf "%s=%d" spelling t)
                       table))
                 (operand_why operand))
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf "'%s' needs an integer-literal constructor tag%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 13): the proposal-deposit minimum is a finite
   non-negative integer literal (the older proposing route admits
   literals only — no datum, no arithmetic, no const — so the twin
   mirrors it exactly, like the withdrawal minimum). *)
let check_gov_deposit scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n ->
          if (not (Z.fits_int n)) || Z.compare n Z.zero < 0 then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a finite non-negative integer proposal-deposit \
                  minimum%s"
                 name (operand_why operand))
          else Ok n
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite non-negative integer proposal-deposit \
                minimum%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 11): the fence bound is a finite integer literal.
   Lane 88 r10 (twin 14): integer datum fields join (the older fence
   route admits literals and datum fields); consts, params, arithmetic
   and output-datum reads stay a twin gap, like the mint-twin bound
   gaps. *)
let check_fence_bound scope name a =
  match check_value_operand scope a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n ->
          if not (Z.fits_int n) then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf "'%s' needs a finite integer fence bound%s" name
                 (operand_why operand))
          else Ok (Fence_lit n)
      | O_datum ({ spec = F_int; _ } | { spec = F_sub _; _ }) as datum ->
          Ok (Fence_datum datum)
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite integer-literal or integer datum-field \
                fence bound%s"
               name (operand_why operand)))

(* Lane 88 r10 (twin 5): the mint quantity is a finite integer
   literal or const of ANY sign (a negative quantity is a burn, like
   the older R4MV exact read — no non-negative law). *)
(* Twin 15b (lane 88 r10): the exact-mint quantity admits the same
   call-form arithmetic as every other value-leg bound (a negative
   quantity is a burn, like the older R4MV read). *)
let check_mints_asset_quantity scope name a symbol token =
  match eval_int_expr scope name a with
  | Error _ as e -> e
  | Ok operand -> (
      match operand with
      | O_lit n | O_const_int n ->
          if not (Z.fits_int n) then
            err "PASC-EP-E008" (expr_at a)
              (Printf.sprintf
                 "'%s' needs a finite integer mint quantity%s" name
                 (operand_why operand))
          else Ok (symbol, token, Quantity_lit n)
      | O_arith _ as arith -> Ok (symbol, token, Quantity_arith arith)
      | _ ->
          err "PASC-EP-E008" (expr_at a)
            (Printf.sprintf
               "'%s' needs a finite integer mint quantity%s" name
               (operand_why operand)))

(* Lane 88 r10 (twin 5): the whole exact asset-mint call in one helper
   so the predicate arm keeps the proven nesting shape. *)
let check_mints_exact_call scope name a1 a2 a3 =
  match check_policy_id_operand scope name a1 with
  | Error _ as e -> e
  | Ok symbol -> (
      match check_asset_operand scope name ~label:"token name" a2 with
      | Error _ as e -> e
      | Ok token -> check_mints_asset_quantity scope name a3 symbol token)


let check_predicate scope ~(name : ident) ~(args : expr list) ~at :
    (bool_expr, error) result =
  match Ep_schema.find_predicate scope.schema name.text with
  | None when String.equal (canon name.text) "outputdatum" ->
      err "PASC-EP-E008" name.at
        "output datums read through a cast: 'X := OutputDatum(ctx.TxInfo, \
         <output>) as <Module>.<Record>'"
  | None ->
      err "PASC-EP-E008" name.at
        (Printf.sprintf "unknown predicate '%s': the locked surface knows %s"
           name.text
           (join_names (Ep_schema.predicate_names scope.schema)))
  | Some predicate ->
      if List.length args <> predicate.Ep_schema.arity then
        err "PASC-EP-E008" at
          (Printf.sprintf "'%s' takes %d operands" name.text
             predicate.Ep_schema.arity)
      else
        match predicate.Ep_schema.leg with
        | Ep_schema.Signed_by _ | Ep_schema.Starts_after _ -> (
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    let want =
                      match predicate.Ep_schema.leg with
                      | Ep_schema.Signed_by _ -> [ canon tx ]
                      | Ep_schema.Starts_after leg ->
                          [ canon tx; canon leg.range_field_name ]
                      | Ep_schema.Value_paid _ ->
                          failwith "value leg takes 3 operands"
                      | Ep_schema.Mints_one _ ->
                          failwith "mint leg takes 1 operand"
                      | Ep_schema.Mints_asset_at_least _ ->
                          failwith "mint asset leg takes 4 operands"
                      | Ep_schema.Mints_asset_exactly _ ->
                          failwith "mint exact leg takes 4 operands"
                      | Ep_schema.Spends_asset_at_least _ ->
                          failwith "spends asset leg takes 4 operands"
                      | Ep_schema.Output_pays_asset_at_least _ ->
                          failwith "pays asset leg takes 5 operands"
                      | Ep_schema.Asset_paid_to_at_least _ ->
                          failwith "paid asset leg takes 5 operands"
                      | Ep_schema.Own_hash_is _ ->
                          failwith "own hash leg takes 2 operands"
                      | Ep_schema.Withdraws_from _ ->
                          failwith "withdraws leg takes 2 operands"
                      | Ep_schema.Withdraws_at_least _ ->
                          failwith "withdraws leg takes 3 operands"
                      | Ep_schema.Ends_before _ ->
                          failwith "ends-before leg takes 2 operands"
                      | Ep_schema.Ends_at_or_before _ ->
                          failwith "ends-at-or-before leg takes 2 operands"
                      | Ep_schema.Output_pays_lovelace_at_least _ ->
                          failwith "pays lovelace leg takes 3 operands"
                      | Ep_schema.Cert_kind_is ->
                          failwith "certificate-kind leg takes 2 operands"
                      | Ep_schema.Cert_cred_is ->
                          failwith "certificate-credential leg takes 2 operands"
                      | Ep_schema.Voter_kind_is ->
                          failwith "voter-kind leg takes 2 operands"
                      | Ep_schema.Voter_cred_is ->
                          failwith "voter-credential leg takes 2 operands"
                      | Ep_schema.Proposal_action_is ->
                          failwith "proposal-action leg takes 2 operands"
                      | Ep_schema.Proposal_deposit_at_least ->
                          failwith "proposal-deposit leg takes 2 operands"
                      | Ep_schema.Authority_spent _ ->
                          failwith "authority leg takes 3 operands"
                      | Ep_schema.Sha256_preimage ->
                          failwith "sha256 leg takes 2 operands"
                      | Ep_schema.Reward_cred_is ->
                          failwith "reward-credential leg takes 2 operands"
                      | Ep_schema.Sha256_of ->
                          failwith "sha256_of leg takes 3 operands"
                      | Ep_schema.Threshold_count _ ->
                          failwith "threshold leg takes 6 operands"
                    in
                    match is_txinfo_root scope root selectors ~want at0 with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok operand -> (
                            match predicate.Ep_schema.leg with
                            | Ep_schema.Signed_by leg -> (
                                match operand with
                                | O_bytes_lit _ ->
                                    (* Lane 88 (B2): quoted strings are not
                                       keys. *)
                                    refuse_bare_string_key "SignedBy" at
                                | _ when operand_is_bytes operand ->
                                    Ok
                                      (E_signed_by
                                         {
                                           signer = operand;
                                           sigs_field = leg.sigs_field;
                                           sigs_name = leg.sigs_field_name;
                                           at;
                                         })
                                | _ ->
                                    err "PASC-EP-E008" (expr_at a1)
                                      (Printf.sprintf
                                         "'%s' needs a payment-key-hash \
                                          operand%s"
                                         name.text (operand_why operand)))
                            | Ep_schema.Starts_after leg ->
                                if operand_is_int operand then
                                  Ok
                                    (E_starts_after
                                       {
                                         deadline = operand;
                                         range_field = leg.range_field;
                                         range_name = leg.range_field_name;
                                         interval = leg.interval;
                                         strict = leg.strict;
                                         at;
                                       })
                                else
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs an integer-time operand%s"
                                       name.text (operand_why operand))
                            | Ep_schema.Value_paid _ ->
                                failwith "value leg takes 3 operands"
                            | Ep_schema.Mints_one _ ->
                                failwith "mint leg takes 1 operand"
                            | Ep_schema.Mints_asset_at_least _ ->
                                failwith "mint asset leg takes 4 operands"
                            | Ep_schema.Mints_asset_exactly _ ->
                                failwith "mint exact leg takes 4 operands"
                            | Ep_schema.Spends_asset_at_least _ ->
                                failwith "spends asset leg takes 4 operands"
                            | Ep_schema.Output_pays_asset_at_least _ ->
                                failwith "pays asset leg takes 5 operands"
                            | Ep_schema.Asset_paid_to_at_least _ ->
                                failwith "paid asset leg takes 5 operands"
                            | Ep_schema.Own_hash_is _ ->
                                failwith "own hash leg takes 2 operands"
                            | Ep_schema.Withdraws_from _ ->
                                failwith "withdraws leg takes 2 operands"
                            | Ep_schema.Withdraws_at_least _ ->
                                failwith "withdraws leg takes 3 operands"
                            | Ep_schema.Ends_before _ ->
                                failwith "ends-before leg takes 2 operands"
                            | Ep_schema.Ends_at_or_before _ ->
                                failwith "ends-at-or-before leg takes 2 operands"
                            | Ep_schema.Output_pays_lovelace_at_least _ ->
                                failwith "pays lovelace leg takes 3 operands"
                            | Ep_schema.Cert_kind_is ->
                                failwith "certificate-kind leg takes 2 operands"
                            | Ep_schema.Cert_cred_is ->
                                failwith
                                  "certificate-credential leg takes 2 operands"
                            | Ep_schema.Voter_kind_is ->
                                failwith "voter-kind leg takes 2 operands"
                            | Ep_schema.Voter_cred_is ->
                                failwith
                                  "voter-credential leg takes 2 operands"
                            | Ep_schema.Proposal_action_is ->
                                failwith "proposal-action leg takes 2 operands"
                            | Ep_schema.Proposal_deposit_at_least ->
                                failwith
                                  "proposal-deposit leg takes 2 operands"
                            | Ep_schema.Authority_spent _ ->
                                failwith "authority leg takes 3 operands"
                            | Ep_schema.Sha256_preimage ->
                                failwith "sha256 leg takes 2 operands"
                            | Ep_schema.Reward_cred_is ->
                                failwith
                                  "reward-credential leg takes 2 operands"
                            | Ep_schema.Sha256_of ->
                                failwith "sha256_of leg takes 3 operands"
                            | Ep_schema.Threshold_count _ ->
                                failwith "threshold leg takes 6 operands")))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Value_paid { outputs_field; outputs_field_name } -> (
            (* Capability 3: the value leg reads the beneficiary as bytes
               and the minimum as an integer; a negative literal minimum
               is refused at compile time like the older route's finite
               backend integer range check. *)
            match args with
            | [ a0; a1; a2 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok beneficiary -> (
                            match beneficiary with
                            | O_bytes_lit _ ->
                                (* Lane 88 (B2): quoted strings are not
                                   keys. *)
                                refuse_bare_string_key "ValuePaidToAtLeast"
                                  at
                            | _ ->
                                if not (operand_is_bytes beneficiary) then
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs a payment-key-hash \
                                        operand%s"
                                       name.text (operand_why beneficiary))
                                else
                                  (match check_value_operand scope a2 with
                              | Error _ as e -> e
                              | Ok minimum ->
                                  if not (operand_is_int minimum) then
                                    err "PASC-EP-E008" (expr_at a2)
                                      (Printf.sprintf
                                         "'%s' needs an integer minimum%s"
                                         name.text (operand_why minimum))
                                  else
                                    (match minimum with
                                    | O_lit n | O_const_int n
                                      when Z.lt n Z.zero ->
                                        err "PASC-EP-E008" (expr_at a2)
                                          (Printf.sprintf
                                             "'%s' needs a non-negative \
                                              minimum"
                                             name.text)
                                    | _ ->
                                        Ok
                                          (E_paid
                                             {
                                               beneficiary;
                                               minimum;
                                               outputs_field;
                                               outputs_field_name;
                                               at;
                                             }))))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Mints_one { mint_field; mint_field_name } -> (
            (* Capability 4: the exactly-one leg reads only the
               transaction; the shared mint walk finds the running
               script's own policy (from ScriptInfo) in the mint Value
               and accepts exactly one token of quantity one. *)
            match args with
            | [ a0 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () ->
                        Ok
                          (E_mints_one
                             { mint_field; mint_field_name; at }))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Mints_asset_at_least { mint_field; mint_field_name } -> (
            (* Lane 88 r10 (twin 4): the asset-mint leg reads the
               transaction, the currency symbol as a key-slot policy
               id (r13 ADDENDUM 8(2): constructor or declared const;
               quoted symbols refuse PASC-P5-E005) and the token name
               as bytes, and the bound as a finite non-negative integer
               literal or const (the older route's finite non-negative
               bound law; datum/arithmetic bounds stay a twin gap). A
               quoted token is even-length hex of at most 64
               characters (the older asset-bytes rule); declared
               PaymentKeyHash consts and 28-byte datum fields arrive
               decoded. *)
            match args with
            | [ a0; a1; a2; a3 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_asset_call scope name.text a1 a2 a3 with
                        | Error _ as e -> e
                        | Ok (symbol, token, bound) ->
                            Ok
                              (E_mints_asset_at_least
                                 {
                                   symbol;
                                   token;
                                   bound;
                                   mint_field;
                                   mint_field_name;
                                   at;
                                 })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Mints_asset_exactly { mint_field; mint_field_name } -> (
            (* Lane 88 r10 (twin 5): the exact asset-mint read takes the
               same operands as the at-least leg; the quantity is a
               finite integer literal or const of any sign (a negative
               quantity is a burn, like the older R4MV read). *)
            match args with
            | [ a0; a1; a2; a3 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_mints_exact_call scope name.text a1 a2 a3 with
                        | Error _ as e -> e
                        | Ok (symbol, token, quantity) ->
                            Ok
                              (E_mints_asset_exactly
                                 {
                                   symbol;
                                   token;
                                   quantity;
                                   mint_field;
                                   mint_field_name;
                                   at;
                                 })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Spends_asset_at_least { inputs_field; inputs_field_name } -> (
            (* Lane 88 r10 (twin 6): the input-side asset leg takes the
               same operands as the mint legs (key-slot symbol and
               asset-bytes token, finite non-negative bound). *)
            match args with
            | [ a0; a1; a2; a3 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_asset_call scope name.text a1 a2 a3 with
                        | Error _ as e -> e
                        | Ok (symbol, token, bound) ->
                            Ok
                              (E_spends_asset_at_least
                                 {
                                   symbol;
                                   token;
                                   bound;
                                   inputs_field;
                                   inputs_field_name;
                                   at;
                                 })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Output_pays_asset_at_least { outputs_field; outputs_field_name } -> (
            (* Lane 88 r10 (twin 7): the per-output existence leg reads
               the paid party as key bytes plus the mint-leg asset
               operands (key-slot symbol and asset-bytes token, finite
               non-negative bound). A quoted party is refused like any
               other quoted key (B2); a quoted symbol refuses
               PASC-P5-E005 while a quoted token follows the
               asset-bytes rule. *)
            match args with
            | [ a0; a1; a2; a3; a4 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok party -> (
                            match party with
                            | O_bytes_lit _ ->
                                refuse_bare_string_key "OutputPaysAssetAtLeast"
                                  at
                            | _ ->
                                if not (operand_is_bytes party) then
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs a payment-key-hash \
                                        operand%s"
                                       name.text (operand_why party))
                                else
                                  (match
                                     check_asset_call scope name.text a2 a3
                                       a4
                                   with
                                  | Error _ as e -> e
                                  | Ok (symbol, token, bound) ->
                                      Ok
                                        (E_output_pays_asset
                                           {
                                             party;
                                             symbol;
                                             token;
                                             bound;
                                             outputs_field;
                                             outputs_field_name;
                                             at;
                                           })))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Asset_paid_to_at_least { outputs_field; outputs_field_name } -> (
            (* Lane 88 r10 (twin 8): the every-output sum leg reads the
               same operands as the per-output existence leg (paid party
               as key bytes, key-slot symbol and asset-bytes token,
               finite non-negative bound). *)
            match args with
            | [ a0; a1; a2; a3; a4 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok party -> (
                            match party with
                            | O_bytes_lit _ ->
                                refuse_bare_string_key "AssetPaidToAtLeast"
                                  at
                            | _ ->
                                if not (operand_is_bytes party) then
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs a payment-key-hash \
                                        operand%s"
                                       name.text (operand_why party))
                                else
                                  (match
                                     check_asset_call scope name.text a2 a3
                                       a4
                                   with
                                  | Error _ as e -> e
                                  | Ok (symbol, token, bound) ->
                                      Ok
                                        (E_asset_paid
                                           {
                                             party;
                                             symbol;
                                             token;
                                             bound;
                                             outputs_field;
                                             outputs_field_name;
                                             at;
                                           })))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Own_hash_is { inputs_field; inputs_field_name } -> (
            (* Lane 88 r10 (twin 9): the own-hash leg reads the
               transaction and the expected credential as key bytes. A
               quoted credential is refused like any other quoted key
               (B2); a PaymentKeyHash const, declared key, parameter or
               typed bytes read arrives decoded. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok expected -> (
                            match expected with
                            | O_bytes_lit _ ->
                                refuse_bare_string_key "OwnHashIs" at
                            | _ ->
                                if not (operand_is_bytes expected) then
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs a payment-key-hash \
                                        operand%s"
                                       name.text (operand_why expected))
                                else
                                  Ok
                                    (E_own_hash
                                       {
                                         expected;
                                         inputs_field;
                                         inputs_field_name;
                                         at;
                                       }))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Withdraws_from { wdrl_field; wdrl_field_name } -> (
            (* Lane 88 r10 (twin 10): the withdrawals presence leg reads
               the transaction and the stake credential as key bytes. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_withdraw_cred scope name.text ~at a1 with
                        | Error _ as e -> e
                        | Ok cred ->
                            Ok
                              (E_withdraws_from
                                 { cred; wdrl_field; wdrl_field_name; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Withdraws_at_least { wdrl_field; wdrl_field_name } -> (
            (* Lane 88 r10 (twin 10): the withdrawals quantity leg reads
               the transaction, the stake credential as key bytes, and
               an integer-literal minimum (the older rewarding route
               admits literals only). *)
            match args with
            | [ a0; a1; a2 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_withdraw_cred scope name.text ~at a1 with
                        | Error _ as e -> e
                        | Ok cred -> (
                            match check_withdraw_bound scope name.text a2 with
                            | Error _ as e -> e
                            | Ok bound ->
                                Ok
                                  (E_withdraws_at_least
                                     {
                                       cred;
                                       bound;
                                       wdrl_field;
                                       wdrl_field_name;
                                       at;
                                     }))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Ends_before { validity_field; validity_field_name } -> (
            (* Lane 88 r10 (twin 11): the strict upper-bound fence reads
               the transaction and a finite integer-literal bound (the
               older fence route admits literals and datum fields; datum
               and arithmetic bounds stay a twin gap). *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_fence_bound scope name.text a1 with
                        | Error _ as e -> e
                        | Ok bound ->
                            Ok
                              (E_ends_before
                                 { bound; validity_field; validity_field_name; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Ends_at_or_before { validity_field; validity_field_name } -> (
            (* Lane 88 r10 (twin 11): the non-strict upper-bound fence
               reads the same operands as the strict one. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_fence_bound scope name.text a1 with
                        | Error _ as e -> e
                        | Ok bound ->
                            Ok
                              (E_ends_at_or_before
                                 { bound; validity_field; validity_field_name; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Output_pays_lovelace_at_least { outputs_field; outputs_field_name } -> (
            (* Lane 88 r10 (twin 12): the lovelace existence leg reads
               the transaction, the paid party as key bytes, and a
               finite non-negative literal/const minimum. A quoted party
               is refused like any other quoted key (B2). *)
            match args with
            | [ a0; a1; a2 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok party -> (
                            match party with
                            | O_bytes_lit _ ->
                                refuse_bare_string_key
                                  "OutputPaysLovelaceAtLeast" at
                            | _ ->
                                if not (operand_is_bytes party) then
                                  err "PASC-EP-E008" (expr_at a1)
                                    (Printf.sprintf
                                       "'%s' needs a payment-key-hash \
                                        operand%s"
                                       name.text (operand_why party))
                                else
                                  (match
                                     check_lovelace_bound scope name.text
                                       a2
                                   with
                                  | Error _ as e -> e
                                  | Ok bound ->
                                      Ok
                                        (E_output_pays_lovelace
                                           {
                                             party;
                                             bound;
                                             outputs_field;
                                             outputs_field_name;
                                             at;
                                           })))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Cert_kind_is -> (
            (* Lane 88 r10 (twin 13): the certificate-kind leg reads
               the transaction and an integer-literal constructor tag
               (the older route's kind names resolve to these tags at
               check time). *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match
                          check_gov_kind scope name.text
                            ~table:Gov_boundary.cert_kinds a1
                        with
                        | Error _ as e -> e
                        | Ok kind -> Ok (E_cert_kind_is { kind; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Cert_cred_is -> (
            (* Lane 88 r10 (twin 13): the certificate-credential leg
               reads the transaction and the expected governing key as
               key bytes (B2 + datum laws like the stake credential). *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_gov_cred scope name.text ~at a1 with
                        | Error _ as e -> e
                        | Ok cred -> Ok (E_cert_cred_is { cred; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Voter_kind_is -> (
            (* Lane 88 r10 (twin 13): the voter-kind leg reads the
               transaction and an integer-literal constructor tag. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match
                          check_gov_kind scope name.text
                            ~table:Gov_boundary.voter_kinds a1
                        with
                        | Error _ as e -> e
                        | Ok kind -> Ok (E_voter_kind_is { kind; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Voter_cred_is -> (
            (* Lane 88 r10 (twin 13): the voter-credential leg reads
               the transaction and the expected governing key as key
               bytes. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_gov_cred scope name.text ~at a1 with
                        | Error _ as e -> e
                        | Ok cred -> Ok (E_voter_cred_is { cred; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Proposal_action_is -> (
            (* Lane 88 r10 (twin 13): the governance-action leg reads
               the transaction and an integer-literal constructor tag. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match
                          check_gov_kind scope name.text
                            ~table:Gov_boundary.action_kinds a1
                        with
                        | Error _ as e -> e
                        | Ok kind -> Ok (E_proposal_action_is { kind; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Proposal_deposit_at_least -> (
            (* Lane 88 r10 (twin 13): the proposal-deposit leg reads
               the transaction and a finite non-negative integer-literal
               minimum (the older proposing route admits literals
               only). *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_gov_deposit scope name.text a1 with
                        | Error _ as e -> e
                        | Ok bound ->
                            Ok (E_proposal_deposit_at_least { bound; at })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Authority_spent { inputs_field; inputs_field_name } -> (
            (* Capability 4, lane 88 r21 (ADDENDUM 12 (8)): the
               authority leg reads the TxId through an allow-list by
               origin. Only a quoted 64-hex literal decodes to the
               32-byte TxId the check compares against the ledger
               inputs. A 32-byte declared constant or parameter
               (ADDENDUM 12 (8) origin (ii)) has no PasCard spelling:
               the only byte constant is the 28-byte PaymentKeyHash
               (ep_parse.ml [hex_bytes] needs exactly 56 hex digits),
               so every [O_const_bytes] that reaches the arm below is
               a key const and refuses. Any other
               compile-time-known byte value (a quoted literal of
               another width or content, a 28-byte key const) is a
               located PASC-EP-E015 refusal; ledger reads, params,
               integers, unbound names and calls keep the existing
               PASC-EP-E008 refusal (the lowering bakes static bytes
               only). Routine arguments substitute before checking,
               so a literal through a helper lands here as a literal;
               [if] branches and [case] arms check through this same
               arm. The index must fit the backend integer (the older
               route's finite-index rule). *)
            match args with
            | [ a0; a1; a2 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        let check_authority_index txid =
                          match check_value_operand scope a2 with
                          | Error _ as e -> e
                          | Ok index_operand -> (
                              match index_operand with
                              | O_lit n | O_const_int n ->
                                  if not (Z.fits_int n) then
                                    err "PASC-EP-E008" (expr_at a2)
                                      (Printf.sprintf
                                         "'%s' needs an authority index that \
                                          fits the backend integer"
                                         name.text)
                                  else
                                    Ok
                                      (E_authority
                                         {
                                           txid;
                                           index = Z.to_int n;
                                           inputs_field;
                                           inputs_field_name;
                                           at;
                                         })
                              | _ ->
                                  err "PASC-EP-E008" (expr_at a2)
                                    (Printf.sprintf
                                       "'%s' needs an integer-literal \
                                        authority index%s"
                                       name.text
                                       (operand_why index_operand)))
                        in
                        match check_value_operand scope a1 with
                        | Error _ ->
                            (* An unresolvable txid path — an unbound
                               name, a const or param with selectors, a
                               bad datum field, a call — names the
                               quoted-literal law, as before: the slot
                               admits no name that fails to resolve to
                               a known byte value. *)
                            err "PASC-EP-E008" (expr_at a1)
                              (Printf.sprintf
                                 "'%s' needs a quoted authority TxId \
                                  literal (64 hex characters)"
                                 name.text)
                        | Ok operand -> (
                            match operand with
                            | O_bytes_lit value -> (
                                match decode_authority_txid value with
                                | Error detail ->
                                    err "PASC-EP-E015" (expr_at a1) detail
                                | Ok txid -> check_authority_index txid)
                            (* Lane 88 r23 (B1): the r21 32-byte-const
                               accepting arm was unreachable — consts are
                               only 28-byte PaymentKeyHash or integers —
                               so it is deleted; every [O_const_bytes]
                               refuses below (no behaviour change). *)
                            | O_const_bytes value ->
                                let who =
                                  match a1 with
                                  | Path { root = croot; _ } ->
                                      Printf.sprintf "declared constant '%s'"
                                        croot.text
                                  | _ -> "declared constant"
                                in
                                err "PASC-EP-E015" (expr_at a1)
                                  (Printf.sprintf
                                     "authority TxId must be exactly 64 \
                                      hexadecimal characters (32 bytes): %s \
                                      holds %d bytes%s, not a 32-byte TxId"
                                     who (String.length value)
                                     (if String.length value = 28 then
                                        " (a PaymentKeyHash key)"
                                      else ""))
                            | _ ->
                                err "PASC-EP-E008" (expr_at a1)
                                  (Printf.sprintf
                                     "'%s' needs a quoted authority TxId \
                                      literal (64 hex characters)"
                                     name.text))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Sha256_preimage -> (
            (* Capability 5: the sha256 leg reads the transaction and
               the expected digest. The digest is a byte-string operand
               — a quoted literal, a declared const, a Bytes28 datum
               field or a PaymentKeyHash script parameter — decoded by
               the older route's digest rule (64 hex characters to the
               32-byte digest, 28 raw bytes passthrough). The redeemer
               itself is the preimage (the walk unBData's it with no
               length gate, like the older route's general walk), so a
               redeemer read cannot be a digest. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok operand -> (
                            match operand with
                            | O_bytes_lit s | O_const_bytes s -> (
                                match decode_sha256_digest s with
                                | Error detail ->
                                    err "PASC-EP-E008" (expr_at a1)
                                      (Printf.sprintf "'%s' %s" name.text
                                         detail)
                                | Ok _ -> Ok (E_sha { digest = operand; at })
                                )
                            | O_datum { spec = F_bytes; _ }
                            | O_datum { spec = F_rawbytes; _ }
                            | O_param { pty = P_pkh; _ } ->
                                Ok (E_sha { digest = operand; at })
                            | O_redeemer ->
                                err "PASC-EP-E008" (expr_at a1)
                                  (Printf.sprintf
                                     "'%s' needs a byte-string digest \
                                      naming the expected hash bytes — \
                                      the preimage hashed is the redeemer \
                                      itself, so a redeemer read cannot \
                                      be a digest"
                                     name.text)
                            | _ ->
                                err "PASC-EP-E008" (expr_at a1)
                                  (Printf.sprintf
                                     "'%s' needs a byte-string digest%s"
                                     name.text (operand_why operand)))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Reward_cred_is -> (
            (* Capability 9: the reward-credential leg reads the
               script info and the expected stake credential. The
               credential is a key slot — a declared PaymentKeyHash
               const only (datum, param, redeemer and output reads
               refuse, like the older route's E025 posture — a rewarding
               residual has no spending datum to read; quoted literals
               refuse per lane 88 B2). The walk compares payload bytes
               (the older route's own semantics); the ScriptInfo must be
               the Rewarding shape or the leg rejects at evaluation. *)
            match args with
            | [ a0; a1 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let si = scope.schema.Ep_schema.si_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon si ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok operand -> (
                            match operand with
                            | O_bytes_lit _ ->
                                (* Lane 88 (B2): quoted strings are not
                                   keys. *)
                                refuse_bare_string_key "RewardCredIs" at
                            | O_const_bytes _ ->
                                Ok (E_reward_cred_is { cred = operand; at })
                            | _ ->
                                err "PASC-EP-E008" (expr_at a1)
                                  (Printf.sprintf
                                     "'%s' needs a payment-key-hash credential%s"
                                     name.text (operand_why operand)))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Sha256_of -> (
            (* Capability 11b: the explicit-preimage sha256 leg reads
               the transaction, the preimage, and the expected digest.
               The preimage is any bytes operand — a quoted literal, a
               declared const, a Bytes datum or redeemer field (the
               FC06 secret), a whole-redeemer read (parity with the
               Sha256 leg) or a PaymentKeyHash script parameter. The
               digest decodes by the older route's digest rule (the
               same admission as the Sha256 leg's second operand). *)
            match args with
            | [ a0; a1; a2 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match check_value_operand scope a1 with
                        | Error _ as e -> e
                        | Ok preimage ->
                            if not (operand_is_bytes preimage) then
                              err "PASC-EP-E008" (expr_at a1)
                                (Printf.sprintf
                                   "'%s' needs a byte-string preimage%s"
                                   name.text (operand_why preimage))
                            else
                              (match check_value_operand scope a2 with
                              | Error _ as e -> e
                              | Ok digest -> (
                                  match digest with
                                  | O_bytes_lit s | O_const_bytes s -> (
                                      match decode_sha256_digest s with
                                      | Error detail ->
                                          err "PASC-EP-E008" (expr_at a2)
                                            (Printf.sprintf "'%s' %s"
                                               name.text detail)
                                      | Ok _ ->
                                          Ok
                                            (E_sha256_of
                                               { preimage; digest; at }))
                                  | O_datum { spec = F_bytes; _ }
                                  | O_datum { spec = F_rawbytes; _ }
                                  | O_param { pty = P_pkh; _ } ->
                                      Ok
                                        (E_sha256_of { preimage; digest; at })
                                  | O_redeemer ->
                                      err "PASC-EP-E008" (expr_at a2)
                                        (Printf.sprintf
                                           "'%s' needs a byte-string digest \
                                            naming the expected hash bytes \
                                            — a redeemer read is a \
                                            preimage, not a digest"
                                           name.text)
                                  | _ ->
                                      err "PASC-EP-E008" (expr_at a2)
                                        (Printf.sprintf
                                           "'%s' needs a byte-string \
                                            digest%s"
                                           name.text (operand_why digest))))))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above")
        | Ep_schema.Threshold_count { sigs_field; sigs_field_name } ->
            match args with
            | [ a0; a1; a2; a3; a4; a5 ] -> (
                match a0 with
                | Path { root; selectors; at = at0 } -> (
                    let tx = scope.schema.Ep_schema.tx_field_name in
                    match
                      is_txinfo_root scope root selectors ~want:[ canon tx ]
                        at0
                    with
                    | Error _ as e -> e
                    | Ok () -> (
                        match
                          check_threshold_call scope name.text a1 a2
                            [ a3; a4; a5 ]
                        with
                        | Error _ as e -> e
                        | Ok (bound, threshold, keys) ->
                            Ok
                              (E_threshold_count
                                 {
                                   bound;
                                   threshold;
                                   keys;
                                   sigs_field;
                                   sigs_name = sigs_field_name;
                                   at;
                                 })))
                | _ ->
                    err "PASC-EP-E008" (expr_at a0)
                      "the first operand reads the context")
            | _ -> failwith "arity checked above"

let rec check_bool scope (e : expr) : (bool_expr, error) result =
  match e with
  | Call { name; args; at } -> (
      match canon name.text with
      | "and" -> (
          match args with
          | [ l; r ] -> (
              match (check_bool scope l, check_bool scope r) with
              | Ok left, Ok right -> Ok (E_and { left; right; at })
              | (Error _ as e), _ | _, (Error _ as e) -> e)
          | _ -> err "PASC-EP-E008" at "'and' takes 2 operands")
      | "or" -> (
          match args with
          | [ l; r ] -> (
              match (check_bool scope l, check_bool scope r) with
              | Ok left, Ok right -> Ok (E_or { left; right; at })
              | (Error _ as e), _ | _, (Error _ as e) -> e)
          | _ -> err "PASC-EP-E008" at "'or' takes 2 operands")
      | "not" -> (
          match args with
          | [ x ] -> (
              match check_bool scope x with
              | Ok inner -> Ok (E_not { inner; at })
              | Error _ as e -> e)
          | _ -> err "PASC-EP-E008" at "'not' takes 1 operand")
      | "=" | "<>" | "<" | "<=" | ">" | ">=" as op -> (
          match args with
          | [ l; r ] -> (
              match (check_value_operand scope l, check_value_operand scope r)
              with
              | Ok left, Ok right ->
                  if operand_is_int left && operand_is_int right then
                    let op =
                      match op with
                      | "=" -> Cmp_eq
                      | "<>" -> Cmp_ne
                      | "<" -> Cmp_lt
                      | "<=" -> Cmp_le
                      | ">" -> Cmp_gt
                      | ">=" -> Cmp_ge
                      | _ -> failwith "matched above"
                    in
                    Ok (E_cmp { op; left; right; at })
                  else if operand_is_bytes left && operand_is_bytes right then
                    (* Capability 2: byte strings compare for equality
                       only (the Message check and its twin); ordering
                       stays integer-only. *)
                    let op =
                      match op with
                      | "=" -> Some Cmp_eq
                      | "<>" -> Some Cmp_ne
                      | _ -> None
                    in
                    (match op with
                    | Some op -> Ok (E_cmp { op; left; right; at })
                    | None ->
                        err "PASC-EP-E008" at
                          "only '=' and '<>' compare byte strings")
                  else
                    err "PASC-EP-E008" at
                      (Printf.sprintf
                         "comparisons need two integer or two byte-string \
                          operands%s"
                         (operand_why
                            (if
                               operand_is_int left
                               || operand_is_bytes left
                             then right
                             else left)))
              | (Error _ as e), _ | _, (Error _ as e) -> e)
          | _ -> err "PASC-EP-E008" at "a comparison takes 2 operands")
      | "neg" | "+" | "-" | "*" ->
          err "PASC-EP-E008" name.at
            "arithmetic is not on the locked surface"
      | _ -> check_predicate scope ~name ~args ~at)
  | _ -> err "PASC-EP-E008" (expr_at e) "expected a boolean expression here"

(* --- Casts (M1 rules, plus bare in-file record types). --- *)

(* Shared target checks for checked casts (M1 rules): the target must
   be a declared, unbound var whose declared type matches [as_type],
   and [as_type] must resolve. Returns the resolved type. *)
let check_cast_target scope ~(target : ident) ~(as_type : dotted)
    ~(at : span) : (Ep_types.typename, error) result =
  if not (is_declared scope target.text) then
    err "PASC-EP-E007" target.at
      (Printf.sprintf "'%s' is not a declared var binding" target.text)
  else
    match lookup_bound scope target.text with
    | Some _ ->
        err "PASC-EP-E007" target.at
          (Printf.sprintf "'%s' is already bound; one checked cast per var"
             target.text)
    | None -> (
        match declared_type scope target.text with
        | None -> failwith "declared var without a type"
        | Some (_, declared) ->
            if not (dotted_equal declared as_type) then
              err "PASC-EP-E006" target.at
                (Printf.sprintf
                   "%s := … as %s does not match the declared var type %s"
                   target.text
                   (String.concat "." as_type.segments)
                   (String.concat "." declared.segments))
            else
              let resolved_as_type =
                match as_type.segments with
                | [ name ] -> (
                    match
                      Ep_units.find_record scope.infile name
                    with
                    | Some record ->
                        Ok (Ep_types.T_record { unit = None; record })
                    | None -> Ep_types.scalar_of_bare name as_type.at)
                | _ ->
                    Ep_types.resolve_typename ~units:scope.units
                      ~schema:(Some scope.schema) as_type
              in
              match resolved_as_type with
              | Error _ as e -> e
              | Ok resolved ->
                  let _ = at in
                  Ok resolved)

(* Capability 8: an output-datum cast binds an output's inline datum
   to a declared record ([Cont := OutputDatum(ctx.TxInfo, N) as R]).
   The record declares the datum ABI (constr tag and exact field
   count, like the spending datum cast); each field read walks the
   output's inline datum from the context and fails closed on a
   missing, hash-only or misshapen datum. *)
let check_assign_output scope ~(target : ident) ~(output : Z.t)
    ~(output_at : span) ~(as_type : dotted) ~(at : span) =
  match check_cast_target scope ~target ~as_type ~at with
  | Error _ as e -> e
  | Ok (Ep_types.T_record { record; _ }) -> (
      match Z.to_int output with
      | exception Z.Overflow ->
          err "PASC-EP-E008" output_at
            "the output index is too large to address"
      | n when n < 0 ->
          err "PASC-EP-E008" output_at
            "the output index must be a non-negative integer literal"
      | n ->
          scope.bound <-
            scope.bound
            @ [ (target.text, V_output_datum { output = n; record }) ];
          Ok ())
  | Ok _ ->
      err "PASC-EP-E009" at
        "an output cast narrows to a declared record type"

let check_assign scope ~(target : ident) ~(subject : ident)
    ~(selector : ident) ~(as_type : dotted) ~(at : span) =
  match check_cast_target scope ~target ~as_type ~at with
  | Error _ as e -> e
  | Ok resolved -> (
      match resolved with
      | Ep_types.T_purpose (purpose, case) -> (
          match scope.ctx_var with
          | None ->
              err "PASC-EP-E009" subject.at
                "a purpose cast needs the context parameter"
          | Some ctx ->
              if not (String.equal (canon subject.text) (canon ctx))
              then
                err "PASC-EP-E009" subject.at
                  (Printf.sprintf
                     "the %s cast narrows the context: '%s' is not \
                      the context parameter '%s'"
                     (String.concat "." as_type.segments)
                     subject.text ctx)
              else
                let si_name = scope.schema.Ep_schema.si_field_name in
                if not (String.equal (canon selector.text) (canon si_name))
                then
                  err "PASC-EP-E009" selector.at
                    (Printf.sprintf "the purpose cast narrows %s.%s, not \
                                     %s.%s"
                       ctx si_name subject.text selector.text)
                else
                  match scope.purpose with
                  | Some (p, _) when p <> purpose ->
                      err "PASC-EP-E011" at
                        (Printf.sprintf
                           "conflicting purpose casts: %s here, %s \
                            above"
                           (String.concat "." as_type.segments)
                           (Ep_units.purpose_type_name p))
                  | _ ->
                      (match scope.purpose with
                      | None -> scope.purpose <- Some (purpose, at)
                      | _ -> ());
                      scope.bound <-
                        scope.bound
                        @ [
                            ( target.text,
                              V_cast { purpose; case_shape = case } );
                          ];
                      Ok ())
      | Ep_types.T_record { unit; record } -> (
          match scope.ctx_var with
          | Some ctx
            when String.equal (canon subject.text) (canon ctx) ->
              err "PASC-EP-E009" subject.at
                "the datum cast narrows a bound script var, not the \
                 context"
          | _ -> (
              match lookup_bound scope subject.text with
              | None ->
                  err "PASC-EP-E007" subject.at
                    (Printf.sprintf
                       "'%s' is not bound yet; the entry casts run \
                        in order"
                       subject.text)
              | Some (_, V_cast cast) -> (
                  let opt_field =
                    List.find_opt
                      (fun (fname, ftype) ->
                        String.equal (canon fname)
                          (canon selector.text)
                        && match ftype with
                           | Ep_units.F_variant _ -> true
                           | _ -> false)
                      cast.case_shape.Ep_schema.case_fields
                  in
                  match opt_field with
                  | None ->
                      err "PASC-EP-E009" selector.at
                        (Printf.sprintf
                           "'%s' is not a datum field of '%s'"
                           selector.text
                           cast.case_shape.Ep_schema.case_name)
                  | Some (fname, _) ->
                      let datum_ref =
                        {
                          dr_unit = unit;
                          dr_record = record;
                          dr_case = cast.case_shape;
                          dr_opt_field = fname;
                        }
                      in
                      scope.bound <-
                        scope.bound
                        @ [ (target.text, V_datum datum_ref) ];
                      scope.datum_record <- Some datum_ref;
                      Ok ())
              | Some _ ->
                  err "PASC-EP-E009" subject.at
                    (Printf.sprintf
                       "the datum cast narrows a bound script var, \
                        not '%s'"
                       subject.text)))
      | _ ->
          err "PASC-EP-E005" as_type.at
            (Printf.sprintf "cannot cast to '%s'"
               (String.concat "." as_type.segments)))

let unbound_vars scope =
  List.filter_map
    (fun (name, _) ->
      match lookup_bound scope name with
      | Some _ -> None
      | None -> Some name)
    scope.declared

let dominates scope at what =
  match unbound_vars scope with
  | [] -> Ok ()
  | v :: _ ->
      err "PASC-EP-E007" at
        (Printf.sprintf "the entry cast for '%s' must dominate this %s" v
           what)

(* --- Policy statements. --- *)

let rec check_policy_stmt scope ~in_branch (stmt : stmt) :
    (policy_stmt option, error) result =
  match stmt with
  | Assign _ | Assign_output _ when in_branch ->
      err "PASC-EP-E007" (stmt_at stmt)
        "a checked cast never sits in a branch; casts precede the policy"
  | Assign { target; subject; selector; as_type; at } -> (
      match check_assign scope ~target ~subject ~selector ~as_type ~at with
      | Error _ as e -> e
      | Ok () -> Ok None)
  | Assign_output { target; output; output_at; as_type; at } -> (
      match
        check_assign_output scope ~target ~output ~output_at ~as_type ~at
      with
      | Error _ as e -> e
      | Ok () -> Ok None)
  | Require { name; args; at } -> (
      match dominates scope at "require" with
      | Error _ as e -> e
      | Ok () ->
          let cond_expr = Call { name; args; at } in
          (match check_bool scope cond_expr with
          | Error _ as e -> e
          | Ok cond -> Ok (Some (P_require { cond; at }))))
  | If { cond; then_branch; else_branch; at } -> (
      match dominates scope at "if" with
      | Error _ as e -> e
      | Ok () -> (
          match check_bool scope cond with
          | Error _ as e -> e
          | Ok cond -> (
              match checkbranch scope then_branch with
              | Error _ as e -> e
              | Ok then_p -> (
                  match else_branch with
                  | None ->
                      Ok (Some (P_if { cond; then_p; else_p = None; at }))
                  | Some else_stmt -> (
                      match checkbranch scope else_stmt with
                      | Error _ as e -> e
                      | Ok else_p ->
                          Ok
                            (Some
                               (P_if
                                  {
                                    cond;
                                    then_p;
                                    else_p = Some else_p;
                                    at;
                                  })))))))
  | Accept at -> (
      match dominates scope at "accept" with
      | Error _ as e -> e
      | Ok () -> Ok (Some (P_accept at)))
  | Reject at -> (
      match dominates scope at "reject" with
      | Error _ as e -> e
      | Ok () -> Ok (Some (P_reject at)))
  | Case { scrutinee; arms; at } -> (
      match dominates scope at "case" with
      | Error _ as e -> e
      | Ok () -> (
          match scrutinee with
          | Path { root; selectors = [ sel ]; at = sat } -> (
              match scope.ctx_var with
              | Some ctx
                when String.equal (canon root.text) (canon ctx)
                     && String.equal (canon sel.text)
                          (canon
                             scope.schema.Ep_schema.re_field_name) -> (
                  let kinds =
                    List.map
                      (fun (arm : Ep_syntax.case_arm) -> arm.Ep_syntax.arm_kind)
                      arms
                  in
                  let has_int =
                    List.mem Ep_syntax.IntArm kinds
                  in
                  let has_constr =
                    List.mem Ep_syntax.ConstrArm kinds
                  in
                  if has_int && has_constr then
                    err "PASC-EP-E008" at
                      "a case mixes 'constr' and integer-tag arms: use one \
                       form"
                  else if has_int then (
                    (* Capability 12: integer-tag dispatch. Exactly two
                       bare-int arms lower through the backend integer
                       dispatch walk, so the count, tag and shape rules
                       are fixed here: two arms, non-negative distinct
                       tags, no fields (the parser already refuses a
                       field list on an integer arm), each arm holding
                       at least one statement. *)
                    if List.length arms <> 2 then
                      err "PASC-EP-E008" at
                        "an integer-tag case needs exactly two arms"
                    else
                      let seen = ref [] in
                      let rec go checked = function
                        | [] ->
                            Ok
                              (Some
                                 (P_case
                                    {
                                      redeemer_field =
                                        scope.schema.Ep_schema.re_field;
                                      redeemer_name =
                                        scope.schema.Ep_schema.re_field_name;
                                      arms = List.rev checked;
                                      int_case = true;
                                      at;
                                    }))
                        | (arm : Ep_syntax.case_arm) :: rest ->
                            if arm.arm_tag < 0 then
                              err "PASC-EP-E008" arm.at
                                "redeemer tags are non-negative"
                            else if List.mem arm.arm_tag !seen then
                              err "PASC-EP-E008" arm.at
                                (Printf.sprintf "duplicate redeemer tag %d"
                                   arm.arm_tag)
                            else if arm.arm_body = [] then
                              err "PASC-EP-E007" arm.at
                                "a case arm holds at least one statement"
                            else
                              (match check_arm_body scope arm.arm_body with
                              | Error _ as e -> e
                              | Ok body ->
                                  seen := arm.arm_tag :: !seen;
                                  go
                                    ({
                                       arm_tag = arm.arm_tag;
                                       arm_arity = 0;
                                       arm_body = body;
                                       at = arm.at;
                                     }
                                      :: checked)
                                    rest)
                      in
                      go [] arms)
                  else (
                    let seen = ref [] in
                    let rec go checked = function
                    | [] ->
                        Ok
                          (Some
                             (P_case
                                {
                                  redeemer_field =
                                    scope.schema.Ep_schema.re_field;
                                  redeemer_name =
                                    scope.schema.Ep_schema.re_field_name;
                                  arms = List.rev checked;
                                  int_case = false;
                                  at;
                                }))
                    | (arm : Ep_syntax.case_arm) :: rest ->
                        if arm.arm_tag < 0 then
                          err "PASC-EP-E008" arm.at
                            "redeemer tags are non-negative"
                        else if List.mem arm.arm_tag !seen then
                          err "PASC-EP-E008" arm.at
                            (Printf.sprintf "duplicate redeemer tag %d"
                               arm.arm_tag)
                        else if arm.arm_body = [] then
                          err "PASC-EP-E007" arm.at
                            "a case arm holds at least one statement"
                        else
                          (* Capability 10: an arm binds its constructor
                             fields positionally; the count is the arm's
                             exact arity. Each field is Bytes (raw bytes)
                             or Integer; anything else is refused, as are
                             duplicate fields and fields shadowing an
                             outer binding (a shadowed binding would be
                             unreachable: outer bindings come first). *)
                          let rec bind_fields index bound_names acc
                              (fields : (Ep_syntax.ident * Ep_syntax.ident) list)
                              =

                            match fields with
                            | [] -> Ok (List.rev acc)
                            | (name, ty) :: rest -> (
                                match
                                  ( (match canon ty.text with
                                    (* Capability 11a: arm Bytes fields
                                       read raw (no 28-byte gate — the
                                       preimage is arbitrary bytes). *)
                                    | "bytes" -> Some F_rawbytes
                                    | "integer" -> Some F_int
                                    | _ -> None),
                                    lookup_bound scope name.text,
                                    find_param scope name.text,
                                    lookup_const scope name.text )
                                with
                                | _, Some _, _, _
                                | _, _, Some _, _
                                | _, _, _, Some _ ->
                                    err "PASC-EP-E007" name.at
                                      (Printf.sprintf
                                         "'%s' is already bound; one binding \
                                          per var"
                                         name.text)
                                | _, _, _, _ when List.mem (canon name.text) bound_names ->
                                    err "PASC-EP-E008" name.at
                                      (Printf.sprintf
                                         "duplicate redeemer field '%s'"
                                         name.text)
                                | None, _, _, _ ->
                                    err "PASC-EP-E008" ty.at
                                      (Printf.sprintf
                                         "redeemer field '%s' takes type \
                                          Bytes or Integer, not '%s'"
                                         name.text ty.text)
                                | Some spec, None, None, None ->
                                    bind_fields (index + 1)
                                      (canon name.text :: bound_names)
                                      (( name.text,
                                         V_redeemer_field { index; spec } )
                                        :: acc)
                                      rest)
                          in
                          match bind_fields 0 [] [] arm.arm_fields with
                          | Error _ as e -> e
                          | Ok bindings ->
                              let saved = scope.bound in
                              scope.bound <- scope.bound @ bindings;
                              let result =
                                check_arm_body scope arm.arm_body
                              in
                              scope.bound <- saved;
                              (match result with
                              | Error _ as e -> e
                              | Ok body ->
                                  seen := arm.arm_tag :: !seen;
                                  go
                                    ({
                                       arm_tag = arm.arm_tag;
                                       arm_arity = List.length bindings;
                                       arm_body = body;
                                       at = arm.at;
                                     }
                                      :: checked)
                                    rest)
                  in
                  go [] arms))
              | _ ->
                  err "PASC-EP-E008" sat
                    (Printf.sprintf
                       "a case discriminates the context redeemer: want \
                        '%s.%s' here"
                       (match scope.ctx_var with
                       | Some ctx -> ctx
                       | None -> "ctx")
                       scope.schema.Ep_schema.re_field_name))
          | _ ->
              err "PASC-EP-E008" (expr_at scrutinee)
                "a case discriminates the context redeemer: want a path \
                 here"))
  | CallStmt _ | ResultAssign _ ->
      failwith "ep_check: unexpanded routine statement (Ep_routine first)"

and checkbranch scope (stmt : stmt) : (policy_stmt, error) result =
  match check_policy_stmt scope ~in_branch:true stmt with
  | Error _ as e -> e
  | Ok None ->
      failwith "assign in branch refused above"
  | Ok (Some p) -> Ok p

and stmt_at : stmt -> span = function
  | Assign a -> a.at
  | Assign_output a -> a.at
  | Require r -> r.at
  | If i -> i.at
  | Accept s -> s
  | Reject s -> s
  | Case c -> c.at
  | CallStmt c -> c.at
  | ResultAssign r -> r.at

and check_arm_body scope (body : stmt list) : (policy_stmt list, error) result =
  let checked = ref [] in
  let terminated = ref false in
  let rec go = function
    | [] -> Ok !checked
    | stmt :: rest ->
        if !terminated then
          err "PASC-EP-E007" (stmt_at stmt)
            "unreachable: the arm already ended"
        else
          match check_policy_stmt scope ~in_branch:true stmt with
          | Error _ as e -> e
          | Ok None -> go rest
          | Ok (Some p) ->
              checked := !checked @ [ p ];
              if terminates p then terminated := true;
              go rest
  in
  go body

and terminates : policy_stmt -> bool = function
  | P_accept _ | P_reject _ -> true
  | P_require _ -> false
  | P_if { then_p; else_p = Some else_p; _ } ->
      terminates then_p && terminates else_p
  | P_if { else_p = None; _ } -> false
  | P_case { arms; _ } ->
      arms <> []
      && List.for_all
           (fun arm ->
             List.exists terminates arm.arm_body)
           arms

(* --- Program. --- *)

let check_var_decls scope (vars : var_decl list) :
    (unit, error) result =
  let seen = ref [] in
  let rec go = function
    | [] -> Ok ()
    | (v : var_decl) :: rest ->
        let key = canon v.var_name.text in
        let ctx_clash =
          match scope.ctx_var with
          | Some ctx -> String.equal key (canon ctx)
          | None -> false
        in
        if ctx_clash then
          err "PASC-EP-E007" v.var_name.at
            (Printf.sprintf "'%s' is the context parameter, not a var"
               v.var_name.text)
        else if find_param scope v.var_name.text <> None then
          err "PASC-EP-E007" v.var_name.at
            (Printf.sprintf "'%s' is a script parameter, not a var"
               v.var_name.text)
        else if List.mem key !seen then
          err "PASC-EP-E007" v.var_name.at
            (Printf.sprintf "duplicate var '%s'" v.var_name.text)
        else if lookup_const scope v.var_name.text <> None then
          err "PASC-EP-E007" v.var_name.at
            (Printf.sprintf "'%s' is already a const" v.var_name.text)
        else
          let resolved =
            match v.var_type.segments with
            | [ name ] -> (
                match Ep_units.find_record scope.infile name with
                | Some record -> Ok (Ep_types.T_record { unit = None; record })
                | None -> Ep_types.scalar_of_bare name v.var_type.at)
            | _ ->
                Ep_types.resolve_typename ~units:scope.units
                  ~schema:(Some scope.schema) v.var_type
          in
          (match resolved with
          | Error _ as e -> e
          | Ok (Ep_types.T_purpose _) | Ok (Ep_types.T_record _) ->
              seen := key :: !seen;
              go rest
          | Ok _ ->
              err "PASC-EP-E005" v.var_type.at
                (Printf.sprintf "var '%s' needs a script or record type"
                   v.var_name.text))
  in
  go vars

let pty_of_dotted (d : dotted) : (pty, error) result =
  match d.segments with
  | [ name ] -> (
      match canon name with
      | "paymentkeyhash" -> Ok P_pkh
      | "integer" -> Ok P_int
      | "data" -> Ok P_data
      | _ ->
          err "PASC-EP-E005" d.at
            (Printf.sprintf
               "unknown script parameter type '%s': a script parameter is \
                PaymentKeyHash, Integer or Data"
               name))
  | _ ->
      err "PASC-EP-E005" d.at
        (Printf.sprintf
           "unknown script parameter type '%s': a script parameter is \
            PaymentKeyHash, Integer or Data"
           (String.concat "." d.segments))

let resolve_schema units (pname : ident) (ptype : dotted) :
    (Ep_schema.t, error) result =
  let _ = pname in
  match ptype.segments with
  | [ head; member ] -> (
      match Ep_types.find_unit units head with
      | None ->
          err "PASC-EP-E003" ptype.at
            (Printf.sprintf "unit '%s' is not in the uses clause" head)
      | Some (_, env) -> (
          match Ep_units.find_record env member with
          | None ->
              err "PASC-EP-E010" ptype.at
                (Printf.sprintf
                   "the context parameter must be a context record, not '%s'"
                   member)
          | Some _ -> (
              match
                Ep_schema.resolve ~params_at:ptype.at ~context:member ~unit:env
              with
              | Ok schema -> Ok schema
              | Error e -> (
                  match e.Ep_schema.kind with
                  | `Program ->
                      err "PASC-EP-E010" e.Ep_schema.at e.Ep_schema.message
                  | `Unit ->
                      err "PASC-EP-E012" e.Ep_schema.at e.Ep_schema.message))))
  | [ single ] when Result.is_ok (pty_of_dotted ptype) ->
      err "PASC-EP-E005" ptype.at
        (Printf.sprintf
           "the first params item is the context parameter \
            ('<name>: <Unit>.<Context>;'), found the script parameter type \
            '%s'; script parameters follow the context parameter"
           single)
  | _ ->
      err "PASC-EP-E005" ptype.at
        (Printf.sprintf "expected a '<Unit>.<Type>' name, found '%s'"
           (String.concat "." ptype.segments))

(* --- PAS-26 script parameters. --- *)

(* Names of the shape [word_123] are the compiler's own variables
   (Ep_decode.fresh): a script parameter is a CPS binder and must not
   be captured by one. *)
let generated_name_shape (name : string) : bool =
  match String.rindex_opt name '_' with
  | None -> false
  | Some i ->
      i > 0
      && i < String.length name - 1
      && (let digits = ref true in
          String.iteri
            (fun j ch -> if j > i && not (ch >= '0' && ch <= '9') then digits := false)
            name;
          !digits)

(* Parameters in declaration order: a known type; a name distinct from
   the context parameter, the earlier parameters and the consts. *)
let check_script_params (sps : script_param list) (pname : ident) consts :
    ((string * pty * span) list, error) result =
  let rec go seen acc = function
    | [] -> Ok (List.rev acc)
    | (sp : script_param) :: rest -> (
        let key = canon sp.sp_name.text in
        match pty_of_dotted sp.sp_type with
        | Error _ as e -> e
        | Ok pty ->
            if String.equal key (canon pname.text) then
              err "PASC-EP-E013" sp.sp_name.at
                (Printf.sprintf "'%s' is the context parameter"
                   sp.sp_name.text)
            else if List.mem key seen then
              err "PASC-EP-E013" sp.sp_name.at
                (Printf.sprintf "duplicate script parameter '%s'"
                   sp.sp_name.text)
            else if
              List.exists (fun (n, _) -> String.equal (canon n) key) consts
            then
              err "PASC-EP-E013" sp.sp_name.at
                (Printf.sprintf "'%s' is already a const" sp.sp_name.text)
            else if generated_name_shape key then
              err "PASC-EP-E013" sp.sp_name.at
                (Printf.sprintf
                   "'%s' has the shape of a compiler-generated name \
                    (word_digits): choose another script parameter name"
                   sp.sp_name.text)
            else go (key :: seen) ((sp.sp_name.text, pty, sp.sp_at) :: acc) rest)
  in
  go [] [] sps

let rec check_program ?unit_dir (prog : program) : (checked, error) result =
  if prog.plutus_major <> 3 then
    err "PASC-EP-E010" prog.plutus_span
      (Printf.sprintf "the locked surface requires 'plutus v3', found v%d"
         prog.plutus_major)
  else
    match resolve_uses ?unit_dir prog.uses with
    | Error _ as e -> e
    | Ok units -> (
        match Ep_types.check_infile_types prog.types with
        | Error _ as e -> e
        | Ok infile -> (
            match prog.params with
            | None -> (
                match Ep_types.check_consts ~schema:None units infile prog.consts with
                | Error _ as e -> e
                | Ok consts -> check_r1 prog units infile consts)
            | Some (pname, ptype) -> (
                match resolve_schema units pname ptype with
                | Error _ as e -> e
                | Ok schema -> (
                    match
                      Ep_types.check_consts ~schema:(Some schema) units infile
                        prog.consts
                    with
                    | Error _ as e -> e
                    | Ok consts -> (
                        (* Const/var/param names share one namespace. *)
                        if
                          List.exists
                            (fun (n, _) ->
                              String.equal (canon n) (canon pname.text))
                            consts
                        then
                          err "PASC-EP-E013" pname.at
                            (Printf.sprintf "'%s' is already a const"
                               pname.text)
                        else
                          match
                            check_script_params prog.script_params pname
                              consts
                          with
                          | Error _ as e -> e
                          | Ok params ->
                              check_with_params prog units schema infile
                                consts pname ptype params)))))

and check_r1 prog units infile consts : (checked, error) result =
  let _ = units and _ = infile and _ = consts in
  if prog.vars <> [] then
    err "PASC-EP-E007" prog.at
      "declared vars need entry casts, and casts need params"
  else
    match prog.body with
    | [ Accept at ] ->
        Ok
          {
            name = prog.name.text;
            ctx_var = "_ctx";
            script_params = [];
            ctx_at = prog.plutus_span;
            r1 = true;
            header_at = prog.name.at;
            schema = None;
            purpose_gate = None;
            datum = None;
            needs_tx = false;
            policy = [ P_accept at ];
          }
    | stmt :: _ ->
        err "PASC-EP-E007" (stmt_at stmt)
          "without params the body is a single accept"
    | [] -> err "PASC-EP-E007" prog.at "the body is empty"

and check_with_params prog units schema infile consts
    (pname : ident) (ptype : dotted) params : (checked, error) result =
  let _ = ptype in
  let scope =
    {
      units;
      schema;
      infile;
      consts;
      ctx_var = Some pname.text;
      declared =
        List.map
          (fun (v : var_decl) -> (v.var_name.text, v.var_type))
          prog.vars;
      params;
      used_params = [];
      bound = [ (pname.text, V_context) ];
      purpose = None;
      datum_record = None;
    }
  in
      match check_var_decls scope prog.vars with
      | Error _ as e -> e
      | Ok () ->
          let policy_started = ref false in
          let terminated = ref false in
          let policy = ref [] in
          let rec go = function
            | [] -> Ok ()
            | (stmt : stmt) :: rest ->
                if !terminated then
                  err "PASC-EP-E007" (stmt_at stmt)
                    "unreachable: the policy already ended"
                else
                  let is_assign =
                    match stmt with
                    | Assign _ | Assign_output _ -> true
                    | _ -> false
                  in
                  if (not is_assign) && not !policy_started then
                    policy_started := true;
                  if is_assign && !policy_started then
                    err "PASC-EP-E007" (stmt_at stmt)
                      "the entry casts precede the policy"
                  else
                    match check_policy_stmt scope ~in_branch:false stmt with
                    | Error _ as e -> e
                    | Ok None -> go rest
                    | Ok (Some p) ->
                        policy := !policy @ [ p ];
                        if terminates p then terminated := true;
                        go rest
          in
          (match go prog.body with
          | Error _ as e -> e
          | Ok () -> (
              if not !terminated then
                err "PASC-EP-E007" prog.at
                  "the policy must end with 'accept' or 'reject'"
              else
                match unbound_vars scope with
                | v :: _ ->
                    err "PASC-EP-E007" prog.at
                      (Printf.sprintf
                         "var '%s' is never bound by a checked cast" v)
                | [] -> (
                    match check_purpose_casts scope !policy with
                    | Error _ as e -> e
                    | Ok () -> assemble prog scope pname !policy)))

(* ADDENDUM 6(3) (user decision 2026-11-17) + ADDENDUM 8(1) (user
   decision 2026-11-18): purpose-gated legs require a purpose cast. A
   program that uses one without casting its purpose is a located
   compile error naming the cast to add — never a silent runtime
   leg-false. 6(3) binds the purpose-specific legs to their matching
   cast (mint/authority read the Minting views, withdrawals/reward
   legs the Rewarding prologue, governance legs their family's
   ScriptInfo shape, own-hash and threshold the Spending-gated
   views). 8(1) covers the purpose-free-walk legs (the value legs
   MintsAssetAtLeast, MintsAssetExactly, SpendsAssetAtLeast,
   OutputPaysAssetAtLeast, OutputPaysLovelaceAtLeast and every other
   OutputPays* leg, AssetPaidToAtLeast, EndsBefore, EndsAtOrBefore
   and, by the 8(1) audit, SignedBy, StartsAtOrAfter and
   StartsAfter): their walks read purpose-free TxInfo fields, so with
   ANY purpose cast the program pins its purpose exactly like the
   older route (r11 pairs: seven Minting-cast + SignedBy corpus
   rewrites verdict-agree, incl. Minting flat_accept). The gap exists
   only with no cast at all: the older route defaults every
   purpose-less program to Spending and rejects foreign purposes at
   runtime, while the gateless locked walk accepts any Constr
   ScriptInfo — hence the no-cast refusal names the Spending cast.
   ValuePaidToAtLeast, Sha256 and Sha256Of stay purpose-free: their
   locked walks keep the S-02 Spending guard and already reject
   foreign purposes exactly like the older route (r13 audit). *)
and leg_purpose_at : bool_expr -> (cast_need * string * span) option
    = function
  | E_mints_one { at; _ } ->
      Some (Specific Ep_units.Minting, "MintsExactlyOne", at)
  | E_mints_asset_at_least { at; _ } ->
      Some (Any_cast, "MintsAssetAtLeast", at)
  | E_mints_asset_exactly { at; _ } ->
      Some (Any_cast, "MintsAssetExactly", at)
  | E_spends_asset_at_least { at; _ } ->
      Some (Any_cast, "SpendsAssetAtLeast", at)
  | E_output_pays_asset { at; _ } ->
      Some (Any_cast, "OutputPaysAssetAtLeast", at)
  | E_asset_paid { at; _ } -> Some (Any_cast, "AssetPaidToAtLeast", at)
  | E_output_pays_lovelace { at; _ } ->
      Some (Any_cast, "OutputPaysLovelaceAtLeast", at)
  | E_ends_before { at; _ } -> Some (Any_cast, "EndsBefore", at)
  | E_ends_at_or_before { at; _ } -> Some (Any_cast, "EndsAtOrBefore", at)
  | E_signed_by { at; _ } -> Some (Any_cast, "SignedBy", at)
  | E_starts_after { strict; at; _ } ->
      Some
        ( Any_cast,
          (if strict then "StartsAfter" else "StartsAtOrAfter"),
          at )
  | E_authority { at; _ } ->
      Some (Specific Ep_units.Minting, "AuthoritySpent", at)
  | E_withdraws_from { at; _ } ->
      Some (Specific Ep_units.Rewarding, "WithdrawsFrom", at)
  | E_withdraws_at_least { at; _ } ->
      Some (Specific Ep_units.Rewarding, "WithdrawsAtLeast", at)
  | E_reward_cred_is { at; _ } ->
      Some (Specific Ep_units.Rewarding, "RewardCredIs", at)
  | E_cert_kind_is { at; _ } ->
      Some (Specific Ep_units.Certifying, "CertKindIs", at)
  | E_cert_cred_is { at; _ } ->
      Some (Specific Ep_units.Certifying, "CertCredIs", at)
  | E_voter_kind_is { at; _ } ->
      Some (Specific Ep_units.Voting, "VoterKindIs", at)
  | E_voter_cred_is { at; _ } ->
      Some (Specific Ep_units.Voting, "VoterCredIs", at)
  | E_proposal_action_is { at; _ } ->
      Some (Specific Ep_units.Proposing, "ProposalActionIs", at)
  | E_proposal_deposit_at_least { at; _ } ->
      Some (Specific Ep_units.Proposing, "ProposalDepositAtLeast", at)
  | E_own_hash { at; _ } ->
      Some (Specific Ep_units.Spending, "OwnHashIs", at)
  | E_threshold_count { at; _ } ->
      Some (Specific Ep_units.Spending, "CountUniqueAtLeast", at)
  | E_paid _ | E_sha _ | E_sha256_of _ | E_and _ | E_or _ | E_not _
  | E_cmp _ ->
      None

and purpose_noun = function
  | Ep_units.Spending -> "Spending"
  | Ep_units.Minting -> "Minting"
  | Ep_units.Rewarding -> "Rewarding"
  | Ep_units.Certifying -> "Certifying"
  | Ep_units.Voting -> "Voting"
  | Ep_units.Proposing -> "Proposing"

(* ADDENDUM 6(2) lowering: the TxInfo staging ([needs_tx]) exists only
   to serve legs that read the staged fields. SignedBy/StartsAfter
   project them directly, and the whole-mint, authority and paid
   fragments reuse the staged variable (envelope sharing); every other
   leg projects what it needs from the raw context itself and validates
   its own reads (fragment [wrap_context] descents, per-walk shape
   checks). Staging a possibly-failing unwrap nobody reads costs on the
   order of a full context unwrap at every level (twin-3 measured +288k
   CPU over the old artifact with identical scaling), and deadbind
   cannot remove it because the unwrap can fail. So a policy with at
   least one leg, none of which reads the staged fields, skips the
   stage; the ScriptContext unwrap still runs, and legless policies
   keep the stage so their validation behavior is unchanged. A new leg
   that reads the staged fields must join the [true] arm below: the
   match is exhaustive, so the compiler reminds us.
   Lane 88 r12 (BL-1): the sha256 legs keep the stage even though they
   read no staged field: their walks never touch TxInfo, so skipping
   the stage drops the default ledger-context TxInfo envelope check the
   older route enforces (older route rejects tag/arity/kind mutants
   with a located check; the unstaged twin accepted them). Every other
   non-staged leg was audited old-route-vs-twin on tag/arity/kind
   mutants (r12 audit): the value/mint/outputs/validity/own/withdrawal/
   threshold/output-datum walks reject a mistagged TxInfo exactly like
   the older route (their own per-walk checks), and the governance and
   reward-credential legs never touch TxInfo on either route (both
   accept) — so only the sha legs need the stage. *)
and expr_reads_staged_tx : bool_expr -> bool = function
  | E_signed_by _ | E_starts_after _ | E_mints_one _ | E_authority _
  | E_paid _ ->
      true
  | E_sha _ | E_sha256_of _ ->
      (* Lane 88 r12 (BL-1): the sha256 walks never touch TxInfo, so
         they need the staged envelope check the older route enforces
         (tag/arity/kind mutants reject there). *)
      true
  | E_and { left; right; _ } | E_or { left; right; _ } ->
      expr_reads_staged_tx left || expr_reads_staged_tx right
  | E_not { inner; _ } -> expr_reads_staged_tx inner
  | E_cmp _ | E_mints_asset_at_least _ | E_mints_asset_exactly _
  | E_spends_asset_at_least _ | E_output_pays_asset _ | E_asset_paid _
  | E_own_hash _ | E_withdraws_from _ | E_withdraws_at_least _
  | E_ends_before _ | E_ends_at_or_before _ | E_output_pays_lovelace _
  | E_cert_kind_is _ | E_voter_kind_is _ | E_proposal_action_is _
  | E_cert_cred_is _ | E_voter_cred_is _ | E_proposal_deposit_at_least _
  | E_threshold_count _ | E_reward_cred_is _ -> false

and stmt_reads_staged_tx : policy_stmt -> bool = function
  | P_require { cond; _ } -> expr_reads_staged_tx cond
  | P_if { cond; then_p; else_p; _ } ->
      expr_reads_staged_tx cond || stmt_reads_staged_tx then_p
      || (match else_p with None -> false | Some s -> stmt_reads_staged_tx s)
  | P_case { arms; _ } ->
      List.exists
        (fun arm ->
          List.exists stmt_reads_staged_tx arm.arm_body)
        arms
  | P_accept _ | P_reject _ -> false

and expr_has_leg : bool_expr -> bool = function
  | E_and { left; right; _ } | E_or { left; right; _ } ->
      expr_has_leg left || expr_has_leg right
  | E_not { inner; _ } -> expr_has_leg inner
  | E_cmp _ -> false
  | _ -> true

and stmt_has_leg : policy_stmt -> bool = function
  | P_require { cond; _ } -> expr_has_leg cond
  | P_if { cond; then_p; else_p; _ } ->
      expr_has_leg cond || stmt_has_leg then_p
      || (match else_p with None -> false | Some s -> stmt_has_leg s)
  | P_case { arms; _ } ->
      List.exists
        (fun arm -> List.exists stmt_has_leg arm.arm_body)
        arms
  | P_accept _ | P_reject _ -> false

and policy_needs_staged_tx (policy : policy_stmt list) : bool =
  (not (List.exists stmt_has_leg policy))
  || List.exists stmt_reads_staged_tx policy

and check_purpose_casts scope (policy : policy_stmt list) :
    (unit, error) result =
  let rec expr = function
    | E_and { left; right; _ } -> (
        match expr left with Error _ as e -> e | Ok () -> expr right)
    | E_or { left; right; _ } -> (
        match expr left with Error _ as e -> e | Ok () -> expr right)
    | E_not { inner; _ } -> expr inner
    | E_cmp _ -> Ok ()
    | leg -> (
        match leg_purpose_at leg with
        | None -> Ok ()
        | Some (need, name, at) -> (
            match (need, scope.purpose) with
            | (Specific purpose, Some (p, _)) when p = purpose -> Ok ()
            | (Any_cast, Some _) -> Ok ()
            | (Specific purpose, _) ->
                err "PASC-EP-E008" at
                  (Printf.sprintf
                     "'%s' needs the %s purpose: cast the context first \
                      (as PlutusV3.%s)"
                     name (purpose_noun purpose)
                     (Ep_units.purpose_type_name purpose))
            | (Any_cast, None) ->
                err "PASC-EP-E008" at
                  (Printf.sprintf
                     "'%s' needs a purpose cast: cast the context first \
                      (as PlutusV3.SpendingScript)"
                     name)))
  in
  let rec stmt = function
    | P_require { cond; _ } -> expr cond
    | P_if { cond; then_p; else_p; _ } -> (
        match expr cond with
        | Error _ as e -> e
        | Ok () -> (
            match stmt then_p with
            | Error _ as e -> e
            | Ok () -> (
                match else_p with None -> Ok () | Some s -> stmt s)))
    | P_case { arms; _ } ->
        List.fold_left
          (fun acc arm ->
            match acc with
            | Error _ -> acc
            | Ok () ->
                List.fold_left
                  (fun acc s ->
                    match acc with Error _ -> acc | Ok () -> stmt s)
                  (Ok ()) arm.arm_body)
          (Ok ()) arms
    | P_accept _ | P_reject _ -> Ok ()
  in
  List.fold_left
    (fun acc s -> match acc with Error _ -> acc | Ok () -> stmt s)
    (Ok ()) policy

and assemble prog scope (pname : ident) (policy : policy_stmt list) :
    (checked, error) result =
  let has_assigns =
    List.exists
      (function Assign _ | Assign_output _ -> true | _ -> false)
      prog.body
  in
  let cast_vars =
    List.filter_map
      (fun (name, kind) ->
        match kind with
        | V_cast cast -> Some (name, cast.purpose, cast.case_shape)
        | _ -> None)
      scope.bound
  in
  let datum_vars =
    List.filter_map
      (fun (name, kind) ->
        match kind with V_datum r -> Some (name, r) | _ -> None)
      scope.bound
  in
  if (not has_assigns) && cast_vars = [] && datum_vars = [] then
    (* R2: no casts. *)
    assemble_r2 prog scope pname policy
  else
    match (cast_vars, datum_vars) with
    | _ :: _, _ :: _ -> (
        (* Locked: script + datum casts. *)
        match (scope.purpose, scope.datum_record) with
        | Some (purpose, pspan), Some datum_ref ->
            let layout =
              List.filter_map
                (fun (fname, ftype) ->
                  match fspec_of_field_type ftype with
                  | Ok spec -> Some (fname, spec)
                  | Error _ -> None)
                datum_ref.dr_record.fields
            in
            if List.length layout <> List.length datum_ref.dr_record.fields
            then
              err "PASC-EP-E008" prog.at
                "the datum record holds values the legs cannot read"
            else
              let opening =
                Ep_schema.datum_open datum_ref.dr_case
                  ~opt_field:datum_ref.dr_opt_field
              in
              Ok
                {
                  name = prog.name.text;
                  ctx_var = pname.text;
                  script_params = params_out scope;
                  ctx_at = pname.at;
                  r1 = false;
                  header_at = prog.name.at;
                  schema = Some scope.schema;
                  purpose_gate =
                    Some
                      ( purpose,
                        pspan,
                        Ep_schema.gate_of_case datum_ref.dr_case );
                  datum =
                    Some
                      {
                        layout;
                        tag = datum_ref.dr_record.constr_tag;
                        at = datum_cast_at prog scope;
                        opt_index = opening.Ep_schema.opt_index;
                        opt_nothing_tag = opening.Ep_schema.opt_nothing_tag;
                        opt_nothing_name = opening.Ep_schema.opt_nothing_name;
                        opt_just_tag = opening.Ep_schema.opt_just_tag;
                        opt_just_name = opening.Ep_schema.opt_just_name;
                        checks = opening.Ep_schema.checks;
                      };
                  needs_tx = policy_needs_staged_tx policy;
                  policy;
                }
        | _ ->
            err "PASC-EP-E007" prog.at
              "the locked surface binds a script and a datum")
    | [ (_, purpose, case) ], [] -> (
        (* Named purpose: one script-info cast, no datum. Legs must not
           use datum paths. *)
        match scope.datum_record with
        | Some _ ->
            err "PASC-EP-E009" prog.at
              (Printf.sprintf
                 "the %s cast opens no datum"
                 (Ep_units.purpose_type_name purpose))
        | None -> (
            match scope.purpose with
            | Some (p, pspan) when p = purpose ->
                Ok
                  {
                    name = prog.name.text;
                    ctx_var = pname.text;
                    script_params = params_out scope;
                    ctx_at = pname.at;
                    r1 = false;
                    header_at = prog.name.at;
                    schema = Some scope.schema;
                    purpose_gate =
                      Some (purpose, pspan, Ep_schema.gate_of_case case);
                    datum = None;
                    needs_tx = policy_needs_staged_tx policy;
                    policy;
                  }
            | _ -> failwith "purpose cast without a purpose"))
    | _ ->
        err "PASC-EP-E007" prog.at
          "the locked surface binds a script and a datum"

and assemble_r2 prog scope (pname : ident) (policy : policy_stmt list) :
    (checked, error) result =
  match scope.datum_record with
  | None ->
      Ok
        {
          name = prog.name.text;
          ctx_var = pname.text;
          script_params = params_out scope;
          ctx_at = pname.at;
          r1 = false;
          header_at = prog.name.at;
          schema = Some scope.schema;
          purpose_gate = None;
          datum = None;
          needs_tx = policy_needs_staged_tx policy;
          policy;
        }
  | Some _ ->
      (* R2 binds no casts, so no datum record: datum paths are refused
         at resolve. *)
      failwith "datum bound without a cast"

and datum_cast_at prog scope : span =
  let datum_var =
    List.find_opt
      (fun (_, kind) -> match kind with V_datum _ -> true | _ -> false)
      scope.bound
  in
  match datum_var with
  | None -> prog.at
  | Some (name, _) -> (
      match
        List.find_opt
          (function
            | Assign { target; _ } ->
                String.equal (canon target.text) (canon name)
            | _ -> false)
          prog.body
      with
      | Some (Assign { at; _ }) -> at
      | _ -> prog.at)
