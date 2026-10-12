(* EP-PASCARD — locked-surface checker (M2).

   Consumes [Ep_syntax.program], resolves [uses] against [Ep_units] plus
   the in-file LD-P2 section, and elaborates one of three forms:

   - R1: no params; the body is a single accept; the context is ignored.
   - R2: params with no casts; legs over TxInfo paths, consts and
     literals; a purpose-specific read below ctx.ScriptInfo (such as
     .Datum) is refused — it needs the cast. The script has no purpose
     check.
   - locked/named: entry casts bind every declared var and dominate the
     policy; the ScriptInfo cast states the purpose once.

   Policy statements are requires over boolean expressions, if/else,
   accept and reject. One error is returned (the first, in source
   order); codes are the PASC-EP-E0xx range (see the lane report). *)

open Ep_syntax

type error = { code : string; message : string; at : span }

let err code at message = Error { code; message; at }

let canon s = String.lowercase_ascii s

(* --- Checked program. --- *)

type fspec = F_bytes | F_int | F_sub of (Z.t * Z.t)

type operand =
  | O_datum of { index : int; spec : fspec }
  | O_const_bytes of string
  | O_const_int of Z.t
  | O_lit of Z.t

type cmp = Cmp_eq | Cmp_ne | Cmp_lt | Cmp_le | Cmp_gt | Cmp_ge

type bool_expr =
  | E_signed_by of { signer : operand; at : span }
  | E_starts_after of { deadline : operand; at : span }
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
  | P_accept of span
  | P_reject of span

type datum_need = {
  layout : (string * fspec) list;
  tag : int;
  at : span;
}

type checked = {
  name : string;
  ctx_var : string;
  ctx_at : span;
  r1 : bool;
  purpose_gate : (Ep_units.purpose * span) option;
  datum : datum_need option;
  needs_tx : bool;
  policy : policy_stmt list;
}

(* --- Unit resolution (M1, unchanged). --- *)

type resolved_unit =
  | Plutus_v3
  | Datum_unit of Ep_units.unit_env

let resolve_uses (uses : ident list) :
    ((string * resolved_unit) list, error) result =
  let seen = ref [] in
  let envs = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !envs)
    | (u : ident) :: rest ->
        let key = canon u.text in
        if List.mem key !seen then
          err "PASC-EP-E004" u.at
            (Printf.sprintf "duplicate uses unit '%s'" u.text)
        else (
          seen := key :: !seen;
          if Ep_units.is_plutus_v3 u.text then (
            envs := (u.text, Plutus_v3) :: !envs;
            go rest)
          else if String.equal key "vestingdatumv1" then
            match Ep_units.load_embedded_vesting_datum () with
            | Error e ->
                err "PASC-EP-E012" u.at
                  (Printf.sprintf "unit VestingDatumV1 is broken: %s"
                     e.message)
            | Ok env ->
                envs := (u.text, Datum_unit env) :: !envs;
                go rest
          else
            err "PASC-EP-E003" u.at
              (Printf.sprintf
                 "unknown unit '%s': the locked surface knows PlutusV3 \
                  and VestingDatumV1"
                 u.text))
  in
  go uses

let find_unit units head =
  List.find_opt
    (fun (name, _) -> String.equal (canon name) (canon head))
    units

(* --- Type names: dotted (unit member) or bare (in-file). --- *)

type typename =
  | T_purpose of Ep_units.purpose
  | T_record of { unit : string option; record : Ep_units.record_shape }
  | T_subrange of { unit : string option; bounds : Z.t * Z.t }
  | T_scalar of Ep_units.scalar

let scalar_of_bare name at =
  match canon name with
  | "paymentkeyhash" -> Ok (T_scalar Ep_units.Bytes28)
  | "posixtime" -> Ok (T_scalar Ep_units.Int)
  | _ -> (
      (* A bare subrange or record from the in-file section is resolved
         by the caller, which holds that environment. *)
      err "PASC-EP-E005" at
        (Printf.sprintf
           "unknown type '%s': the locked surface knows PaymentKeyHash \
            and PosixTime"
           name))

let resolve_typename units (d : dotted) : (typename, error) result =
  match d.segments with
  | [ name ] -> scalar_of_bare name d.at
  | [ head; member ] -> (
      match find_unit units head with
      | None ->
          err "PASC-EP-E003" d.at
            (Printf.sprintf "unit '%s' is not in the uses clause" head)
      | Some (_, Plutus_v3) -> (
          match Ep_units.purpose_of_type_name member with
          | Some p -> Ok (T_purpose p)
          | None -> (
              match scalar_of_bare member d.at with
              | Ok s -> Ok s
              | Error _ ->
                  err "PASC-EP-E005" d.at
                    (Printf.sprintf "PlutusV3 has no type '%s'" member)))
      | Some (_, Datum_unit env) -> (
          match Ep_units.find_record env member with
          | Some record -> Ok (T_record { unit = Some head; record })
          | None -> (
              match
                List.find_opt
                  (fun (n, _) ->
                    String.equal (canon n) (canon member))
                  env.subranges
              with
              | Some (_, bounds) ->
                  Ok (T_subrange { unit = Some head; bounds })
              | None ->
                  err "PASC-EP-E005" d.at
                    (Printf.sprintf "unit '%s' has no type '%s'" head
                       member))))
  | _ ->
      err "PASC-EP-E005" d.at
        (Printf.sprintf "expected a '<Unit>.<Type>' name, found '%s'"
           (String.concat "." d.segments))

(* --- In-file LD-P2 section + consts. --- *)

let check_infile_types (types : type_decl list) :
    (Ep_units.unit_env, error) result =
  let synth : unit_source =
    {
      unit_name = { text = "__infile__"; at = dummy_span };
      type_decls = types;
      at = dummy_span;
    }
  in
  match Ep_units.env_of_unit_source synth with
  | Error e -> err "PASC-EP-E013" e.at e.message
  | Ok env -> (
      (* In-file type names must not shadow the locked vocabulary. *)
      let bad =
        List.find_opt
          (fun (r : Ep_units.record_shape) ->
            match canon r.record_name with
            | "paymentkeyhash" | "posixtime" -> true
            | _ -> false)
          env.records
      in
      match bad with
      | Some r ->
          err "PASC-EP-E013" dummy_span
            (Printf.sprintf "type '%s' shadows locked vocabulary"
               r.record_name)
      | None -> Ok env)

type const_entry = {
  c_name : string;
  c_bytes : string option;
  c_int : Z.t option;
}

let check_consts units (infile : Ep_units.unit_env)
    (consts : const_decl list) : ((string * const_entry) list, error) result =
  let seen = ref [] in
  let entries = ref [] in
  let find_subrange name =
    match
      List.find_opt
        (fun (n, _) -> String.equal (canon n) (canon name))
        infile.subranges
    with
    | Some (_, bounds) -> Some bounds
    | None ->
        List.find_map
          (fun (_, u) ->
            match u with
            | Plutus_v3 -> None
            | Datum_unit env ->
                List.find_map
                  (fun (n, bounds) ->
                    if String.equal (canon n) (canon name) then Some bounds
                    else None)
                  env.subranges)
          units
  in
  let rec go = function
    | [] -> Ok (List.rev !entries)
    | (c : const_decl) :: rest ->
        let key = canon c.const_name.text in
        if List.mem key !seen then
          err "PASC-EP-E013" c.const_name.at
            (Printf.sprintf "duplicate const '%s'" c.const_name.text)
        else (
          seen := key :: !seen;
          let type_of_const =
            match c.const_type.segments with
            | [ name ] -> (
                match scalar_of_bare name c.const_type.at with
                | Ok s -> Ok s
                | Error _ -> (
                    match find_subrange name with
                    | Some bounds -> Ok (T_subrange { unit = None; bounds })
                    | None ->
                        err "PASC-EP-E005" c.const_type.at
                          (Printf.sprintf
                             "unknown const type '%s': PaymentKeyHash, \
                              PosixTime or a subrange"
                             name)))
            | _ -> resolve_typename units c.const_type
          in
          match type_of_const with
          | Error _ as e -> e
          | Ok (T_scalar Ep_units.Bytes28) -> (
              match c.const_value with
              | C_pkh { bytes; at = _ } ->
                  entries :=
                    !entries
                    @ [
                        ( c.const_name.text,
                          { c_name = c.const_name.text; c_bytes = Some bytes; c_int = None }
                        );
                      ];
                  go rest
              | C_int _ ->
                  err "PASC-EP-E013" c.at
                    (Printf.sprintf
                       "const '%s' is a PaymentKeyHash: give \
                        PaymentKeyHash('<56 hex digits>')"
                       c.const_name.text))
          | Ok (T_scalar Ep_units.Int) -> (
              match c.const_value with
              | C_int { value; at = _ } ->
                  entries :=
                    !entries
                    @ [
                        ( c.const_name.text,
                          { c_name = c.const_name.text; c_bytes = None; c_int = Some value }
                        );
                      ];
                  go rest
              | C_pkh _ ->
                  err "PASC-EP-E013" c.at
                    (Printf.sprintf "const '%s' is a PosixTime: give an integer"
                       c.const_name.text))
          | Ok (T_subrange { bounds = lower, upper; _ }) -> (
              match c.const_value with
              | C_int { value; at = _ } ->
                  if Z.lt value lower || Z.gt value upper then
                    err "PASC-EP-E013" c.at
                      (Printf.sprintf
                         "const '%s' is out of range %s..%s" c.const_name.text
                         (Z.to_string lower) (Z.to_string upper))
                  else (
                    entries :=
                      !entries
                      @ [
                          ( c.const_name.text,
                            {
                              c_name = c.const_name.text;
                              c_bytes = None;
                              c_int = Some value;
                            } );
                        ];
                    go rest)
              | C_pkh _ ->
                  err "PASC-EP-E013" c.at
                    (Printf.sprintf
                       "const '%s' is a subrange: give an integer"
                       c.const_name.text))
          | Ok _ ->
              err "PASC-EP-E013" c.const_type.at
                (Printf.sprintf
                   "const '%s' has a non-value type" c.const_name.text))
  in
  go consts

(* --- Operands and boolean expressions. --- *)

type scope = {
  units : (string * resolved_unit) list;
  infile : Ep_units.unit_env;
  consts : (string * const_entry) list;
  ctx_var : string option;
  declared : (string * dotted) list;
  mutable bound : (string * var_kind) list;
  mutable purpose : (Ep_units.purpose * span) option;
  mutable datum_record : datum_record_ref option;
}

and var_kind =
  | V_context
  | V_spending of Ep_units.purpose
  | V_datum of datum_record_ref

and datum_record_ref = {
  dr_unit : string option;
  dr_record : Ep_units.record_shape;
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

let dotted_equal (a : dotted) (b : dotted) =
  List.length a.segments = List.length b.segments
  && List.for_all2
       (fun x y -> String.equal (canon x) (canon y))
       a.segments b.segments

let fspec_of_field_type : Ep_units.field_type -> (fspec, bool) result =
  function
  | Ep_units.F_scalar Ep_units.Bytes28 -> Ok F_bytes
  | Ep_units.F_scalar Ep_units.Int -> Ok F_int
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
    | Some _ ->
        err "PASC-EP-E008" root.at
          (Printf.sprintf "'%s' is not a bound datum var" root.text)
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
                  (Printf.sprintf "'%s' is not bound here" root.text)))

and resolve_ctx_path scope (root : ident) (selectors : ident list)
    (at : span) : (operand, error) result =
  let sels = List.map (fun (s : ident) -> s.text) selectors in
  match List.map canon sels with
  | [ "scriptinfo"; "datum"; field ] -> (
      match scope.datum_record with
      | Some record_ref -> (
          (* Locked mode: ctx datum paths read the bound record. *)
          match field_in_record record_ref.dr_record field with
          | None ->
              err "PASC-EP-E008" at
                (Printf.sprintf "record %s has no field '%s'"
                   record_ref.dr_record.record_name field)
          | Some (index, spec) -> Ok (O_datum { index; spec }))
      | None ->
          (* R2 has no casts, so no datum record: a purpose-specific
             Datum read is refused (WO M2, lane-rules R2). R2 legs read
             TxInfo paths, consts and literals. *)
          err "PASC-EP-E008" at
            (Printf.sprintf
               "a Datum read ('%s') needs the spending cast: narrow \
                the context with 'as PlutusV3.SpendingScript' and cast \
                the datum first"
               field))
  | _ ->
      let path = String.concat "." (root.text :: sels) in
      err "PASC-EP-E008" at
        (Printf.sprintf "'%s' is not a value path here" path)

let operand_is_bytes = function
  | O_datum { spec = F_bytes; _ } | O_const_bytes _ -> true
  | O_datum _ | O_const_int _ | O_lit _ -> false

let operand_is_int = function
  | O_datum { spec = F_int; _ }
  | O_datum { spec = F_sub _; _ }
  | O_const_int _
  | O_lit _ ->
      true
  | O_datum _ | O_const_bytes _ -> false

let expr_at : expr -> span = function
  | Path p -> p.at
  | Int i -> i.at
  | Call c -> c.at

let check_value_operand scope (e : expr) : (operand, error) result =
  match e with
  | Path { root; selectors; at } -> resolve_path scope root selectors at
  | Int { value; at = _ } -> Ok (O_lit value)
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

let check_predicate scope ~(name : ident) ~(args : expr list) ~at :
    (bool_expr, error) result =
  let key = canon name.text in
  let arity_ok =
    match Ep_units.predicate_arity name.text with
    | Some n -> n = List.length args
    | None -> false
  in
  if Ep_units.predicate_arity name.text = None then
    err "PASC-EP-E008" name.at
      (Printf.sprintf
         "unknown predicate '%s': the locked surface knows SignedBy and \
          StartsAtOrAfter"
         name.text)
  else if not arity_ok then
    err "PASC-EP-E008" at (Printf.sprintf "'%s' takes 2 operands" name.text)
  else
    match args with
    | [ a0; a1 ] -> (
        match a0 with
        | Path { root; selectors; at = at0 } -> (
            let want =
              if String.equal key "signedby" then [ "txinfo" ]
              else [ "txinfo"; "validity" ]
            in
            match is_txinfo_root scope root selectors ~want at0 with
            | Error _ as e -> e
            | Ok () -> (
                match check_value_operand scope a1 with
                | Error _ as e -> e
                | Ok operand ->
                    if String.equal key "signedby" then
                      if operand_is_bytes operand then
                        Ok (E_signed_by { signer = operand; at })
                      else
                        err "PASC-EP-E008" (expr_at a1)
                          "SignedBy needs a payment-key-hash operand"
                    else if operand_is_int operand then
                      Ok (E_starts_after { deadline = operand; at })
                    else
                      err "PASC-EP-E008" (expr_at a1)
                        "StartsAtOrAfter needs an integer-time operand"))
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
                  else
                    err "PASC-EP-E008" at
                      "comparisons compare integer operands"
              | (Error _ as e), _ | _, (Error _ as e) -> e)
          | _ -> err "PASC-EP-E008" at "a comparison takes 2 operands")
      | "neg" | "+" | "-" | "*" ->
          err "PASC-EP-E008" name.at
            "arithmetic is not on the locked surface"
      | _ -> check_predicate scope ~name ~args ~at)
  | _ -> err "PASC-EP-E008" (expr_at e) "expected a boolean expression here"

(* --- Casts (M1 rules, plus bare in-file record types). --- *)

let check_assign scope ~(target : ident) ~(subject : ident)
    ~(selector : ident) ~(as_type : dotted) ~(at : span) =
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
                        Ok (T_record { unit = None; record })
                    | None -> scalar_of_bare name as_type.at)
                | _ -> resolve_typename scope.units as_type
              in
              match resolved_as_type with
              | Error _ as e -> e
              | Ok (T_purpose purpose) -> (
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
                      else if
                        not (String.equal (canon selector.text) "scriptinfo")
                      then
                        err "PASC-EP-E009" selector.at
                          (Printf.sprintf
                             "the purpose cast narrows %s.ScriptInfo, not \
                              %s.%s"
                             ctx subject.text selector.text)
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
                              @ [ (target.text, V_spending purpose) ];
                            Ok ())
              | Ok (T_record { unit; record }) -> (
                  match scope.ctx_var with
                  | Some ctx
                    when String.equal (canon subject.text) (canon ctx) ->
                      err "PASC-EP-E009" subject.at
                        "the datum cast narrows a bound spending var, not \
                         the context"
                  | _ -> (
                      match lookup_bound scope subject.text with
                      | None ->
                          err "PASC-EP-E007" subject.at
                            (Printf.sprintf
                               "'%s' is not bound yet; the entry casts run \
                                in order"
                               subject.text)
                      | Some (_, V_spending Ep_units.Spending) ->
                          if
                            not
                              (String.equal (canon selector.text) "datum")
                          then
                            err "PASC-EP-E009" selector.at
                              (Printf.sprintf
                                 "the datum cast narrows %s.Datum, not %s.%s"
                                 subject.text subject.text selector.text)
                          else (
                            scope.bound <-
                              scope.bound
                              @ [
                                  ( target.text,
                                    V_datum
                                      { dr_unit = unit; dr_record = record }
                                  );
                                ];
                            scope.datum_record <-
                              Some { dr_unit = unit; dr_record = record };
                            Ok ())
                      | Some _ ->
                          err "PASC-EP-E009" subject.at
                            (Printf.sprintf
                               "the datum cast narrows a bound spending \
                                var, not '%s'"
                               subject.text)))
              | Ok _ ->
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
  | Assign _ when in_branch ->
      err "PASC-EP-E007" (stmt_at stmt)
        "a checked cast never sits in a branch; casts precede the policy"
  | Assign { target; subject; selector; as_type; at } -> (
      match check_assign scope ~target ~subject ~selector ~as_type ~at with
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

and checkbranch scope (stmt : stmt) : (policy_stmt, error) result =
  match check_policy_stmt scope ~in_branch:true stmt with
  | Error _ as e -> e
  | Ok None ->
      failwith "assign in branch refused above"
  | Ok (Some p) -> Ok p

and stmt_at : stmt -> span = function
  | Assign a -> a.at
  | Require r -> r.at
  | If i -> i.at
  | Accept s -> s
  | Reject s -> s

let rec terminates : policy_stmt -> bool = function
  | P_accept _ | P_reject _ -> true
  | P_require _ -> false
  | P_if { then_p; else_p = Some else_p; _ } ->
      terminates then_p && terminates else_p
  | P_if { else_p = None; _ } -> false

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
                | Some record -> Ok (T_record { unit = None; record })
                | None -> scalar_of_bare name v.var_type.at)
            | _ -> resolve_typename scope.units v.var_type
          in
          (match resolved with
          | Error _ as e -> e
          | Ok (T_purpose _) | Ok (T_record _) ->
              seen := key :: !seen;
              go rest
          | Ok _ ->
              err "PASC-EP-E005" v.var_type.at
                (Printf.sprintf "var '%s' needs a script or record type"
                   v.var_name.text))
  in
  go vars

let rec check_program (prog : program) : (checked, error) result =
  if prog.plutus_major <> 3 then
    err "PASC-EP-E010" prog.plutus_span
      (Printf.sprintf "the locked surface requires 'plutus v3', found v%d"
         prog.plutus_major)
  else
    match resolve_uses prog.uses with
    | Error _ as e -> e
    | Ok units -> (
        match check_infile_types prog.types with
        | Error _ as e -> e
        | Ok infile -> (
            match check_consts units infile prog.consts with
            | Error _ as e -> e
            | Ok consts -> (
                (* Const/var/param names share one namespace. *)
                let dup_const_param =
                  match prog.params with
                  | None -> None
                  | Some (pname, _) ->
                      if
                        List.exists
                          (fun (n, _) ->
                            String.equal (canon n) (canon pname.text))
                          consts
                      then Some pname
                      else None
                in
                match dup_const_param with
                | Some pname ->
                    err "PASC-EP-E013" pname.at
                      (Printf.sprintf "'%s' is already a const" pname.text)
                | None -> (
                    match prog.params with
                    | None -> check_r1 prog units infile consts
                    | Some (pname, ptype) ->
                        check_with_params prog units infile consts pname
                          ptype))))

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
            ctx_at = prog.plutus_span;
            r1 = true;
            purpose_gate = None;
            datum = None;
            needs_tx = false;
            policy = [ P_accept at ];
          }
    | stmt :: _ ->
        err "PASC-EP-E007" (stmt_at stmt)
          "without params the body is a single accept"
    | [] -> err "PASC-EP-E007" prog.at "the body is empty"

and check_with_params prog units infile consts
    (pname : ident) (ptype : dotted) : (checked, error) result =
  let params_ok =
    match ptype.segments with
    | [ head; member ] when Ep_units.is_script_context member -> (
        match find_unit units head with
        | None ->
            err "PASC-EP-E003" ptype.at
              (Printf.sprintf "unit '%s' is not in the uses clause" head)
        | Some _ -> Ok ())
    | [ _; member ] ->
        err "PASC-EP-E010" ptype.at
          (Printf.sprintf
             "the context parameter must be a ScriptContext, not '%s'"
             member)
    | _ ->
        err "PASC-EP-E005" ptype.at
          (Printf.sprintf "expected a '<Unit>.<Type>' name, found '%s'"
             (String.concat "." ptype.segments))
  in
  match params_ok with
  | Error _ as e -> e
  | Ok () -> (
      let scope =
        {
          units;
          infile;
          consts;
          ctx_var = Some pname.text;
          declared =
            List.map
              (fun (v : var_decl) -> (v.var_name.text, v.var_type))
              prog.vars;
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
                    match stmt with Assign _ -> true | _ -> false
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
                | [] -> assemble prog scope pname !policy)))

and assemble prog scope (pname : ident) (policy : policy_stmt list) :
    (checked, error) result =
  let has_assigns =
    List.exists (function Assign _ -> true | _ -> false) prog.body
  in
  let spending_vars =
    List.filter_map
      (fun (name, kind) ->
        match kind with V_spending p -> Some (name, p) | _ -> None)
      scope.bound
  in
  let datum_vars =
    List.filter_map
      (fun (name, kind) ->
        match kind with V_datum r -> Some (name, r) | _ -> None)
      scope.bound
  in
  if (not has_assigns) && spending_vars = [] && datum_vars = [] then
    (* R2: no casts. *)
    assemble_r2 prog scope pname policy
  else
    match (spending_vars, datum_vars) with
    | _ :: _, _ :: _ -> (
        (* Locked: spending + datum casts. *)
        match scope.purpose with
        | Some (Ep_units.Spending, pspan) -> (
            match scope.datum_record with
            | Some { dr_record; _ } ->
                let layout =
                  List.filter_map
                    (fun (fname, ftype) ->
                      match fspec_of_field_type ftype with
                      | Ok spec -> Some (fname, spec)
                      | Error _ -> None)
                    dr_record.fields
                in
                if
                  List.length layout <> List.length dr_record.fields
                then
                  err "PASC-EP-E008" prog.at
                    "the datum record holds values the legs cannot read"
                else
                  Ok
                    {
                      name = prog.name.text;
                      ctx_var = pname.text;
                      ctx_at = pname.at;
                      r1 = false;
                      purpose_gate = Some (Ep_units.Spending, pspan);
                      datum =
                        Some
                          {
                            layout;
                            tag = 0;
                            at = datum_cast_at prog scope;
                          };
                      needs_tx = true;
                      policy;
                    }
            | None -> failwith "datum bound without a record")
        | Some _ | None ->
            err "PASC-EP-E007" prog.at
              "the locked surface binds a spending script and a datum")
    | [ (_, purpose) ], [] -> (
        (* Named purpose: one ScriptInfo cast, no datum. Legs must not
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
                    ctx_at = pname.at;
                    r1 = false;
                    purpose_gate = Some (purpose, pspan);
                    datum = None;
                    needs_tx = true;
                    policy;
                  }
            | _ -> failwith "purpose cast without a purpose"))
    | _ ->
        err "PASC-EP-E007" prog.at
          "the locked surface binds a spending script and a datum"

and assemble_r2 prog scope (pname : ident) (policy : policy_stmt list) :
    (checked, error) result =
  match scope.datum_record with
  | None ->
      Ok
        {
          name = prog.name.text;
          ctx_var = pname.text;
          ctx_at = pname.at;
          r1 = false;
          purpose_gate = None;
          datum = None;
          needs_tx = true;
          policy;
        }
  | Some { dr_record; _ } ->
      let layout =
        List.filter_map
          (fun (fname, ftype) ->
            match fspec_of_field_type ftype with
            | Ok spec -> Some (fname, spec)
            | Error _ -> None)
          dr_record.fields
      in
      if List.length layout <> List.length dr_record.fields then
        err "PASC-EP-E008" prog.at
          "the datum record holds values the legs cannot read"
      else
        Ok
          {
            name = prog.name.text;
            ctx_var = pname.text;
            ctx_at = pname.at;
            r1 = false;
            purpose_gate = None;
            datum = Some { layout; tag = 0; at = prog.at };
            needs_tx = true;
            policy;
          }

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
