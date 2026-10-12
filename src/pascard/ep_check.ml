(* EP-PASCARD — locked-surface checker (M1).

   Consumes [Ep_syntax.program], resolves [uses] against [Ep_units], and
   enforces the entry-cast discipline: every declared var is bound by
   exactly one checked cast, the casts dominate every policy statement
   and the [accept] exit, and require operands resolve against the
   declared record layouts. One error is returned (the first, in source
   order); codes are the PASC-EP-E0xx range (see the lane report). *)

open Ep_syntax

type error = { code : string; message : string; at : span }

let err code span message = Error { code; message; at = span }

let canon s = String.lowercase_ascii s

(* --- Checked program. --- *)

type binder_ref =
  | Datum_field of {
      var : string;
      field : string;
      index : int;
      scalar : Ep_units.scalar;
    }

type leg =
  | Signer_present of { beneficiary : binder_ref; span : span }
  | Validity_after of { deadline : binder_ref; span : span }

type checked = {
  name : string;
  ctx_var : string;
  ctx_span : span;
  purpose : Ep_units.purpose;
  purpose_span : span;
  spending_var : string;
  datum_var : string;
  datum_record : Ep_units.record_shape;
  datum_span : span;
  legs : leg list;
}

type var_kind =
  | V_context
  | V_spending of Ep_units.purpose
  | V_datum of Ep_units.record_shape

(* --- Unit resolution. --- *)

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

(* A dotted type in head.member form; the head must be a used unit. *)
let split_typename (d : dotted) :
    (string * string, error) result =
  match d.segments with
  | [ head; member ] -> Ok (head, member)
  | _ ->
      err "PASC-EP-E005" d.at
        (Printf.sprintf
           "expected a '<Unit>.<Type>' name, found '%s'"
           (String.concat "." d.segments))

(* --- Statement checking. --- *)

type scope = {
  units : (string * resolved_unit) list;
  ctx_var : string;
  declared : (string * dotted) list;
  mutable bound : (string * var_kind) list;
  mutable purpose : (Ep_units.purpose * span) option;
}

let lookup_bound scope name =
  List.find_opt
    (fun (n, _) -> String.equal (canon n) (canon name))
    scope.bound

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

let check_assign scope ~target ~subject ~selector ~as_type ~span =
  (* Target: declared, not yet bound. *)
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
        (* The [as] type matches the declared var type. *)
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
              (* The [as] type resolves through a used unit. *)
              match split_typename as_type with
              | Error _ as e -> e
              | Ok (head, member) -> (
                  match find_unit scope.units head with
                  | None ->
                      err "PASC-EP-E003" as_type.at
                        (Printf.sprintf
                           "unit '%s' is not in the uses clause" head)
                  | Some (_, Plutus_v3) -> (
                      (* A purpose cast over the context's ScriptInfo. *)
                      match Ep_units.purpose_of_type_name member with
                      | None ->
                          err "PASC-EP-E005" as_type.at
                            (Printf.sprintf
                               "PlutusV3 has no type '%s'" member)
                      | Some purpose ->
                          if
                            not
                              (String.equal (canon subject.text)
                                 (canon scope.ctx_var))
                          then
                            err "PASC-EP-E009" subject.at
                              (Printf.sprintf
                                 "the %s cast narrows the context: '%s' is \
                                  not the context parameter '%s'"
                                 member subject.text scope.ctx_var)
                          else if
                            not
                              (String.equal (canon selector.text)
                                 "scriptinfo")
                          then
                            err "PASC-EP-E009" selector.at
                              (Printf.sprintf
                                 "the purpose cast narrows \
                                  %s.ScriptInfo, not %s.%s"
                                 scope.ctx_var subject.text selector.text)
                          else (
                            match scope.purpose with
                            | Some (p, _) when p <> purpose ->
                                err "PASC-EP-E011" span
                                  (Printf.sprintf
                                     "conflicting purpose casts: %s here, \
                                      %s above"
                                     member
                                     (Ep_units.purpose_type_name p))
                            | _ ->
                                (match scope.purpose with
                                | None ->
                                    scope.purpose <- Some (purpose, span)
                                | _ -> ());
                                scope.bound <-
                                  scope.bound
                                  @ [ (target.text, V_spending purpose) ];
                                Ok ()))
                  | Some (_, Datum_unit env) -> (
                      (* A datum cast over a bound spending var. *)
                      match Ep_units.find_record env member with
                      | None ->
                          err "PASC-EP-E005" as_type.at
                            (Printf.sprintf
                               "unit '%s' has no record '%s'" head member)
                      | Some record ->
                          if String.equal (canon subject.text)
                               (canon scope.ctx_var) then
                            err "PASC-EP-E009" subject.at
                              (Printf.sprintf
                                 "the datum cast narrows a bound %s var, \
                                  not the context"
                                 "spending")
                          else
                            match lookup_bound scope subject.text with
                            | None ->
                                err "PASC-EP-E007" subject.at
                                  (Printf.sprintf
                                     "'%s' is not bound yet; the entry \
                                      casts run in order"
                                     subject.text)
                            | Some (_, V_spending Ep_units.Spending) ->
                                if
                                  not
                                    (String.equal (canon selector.text)
                                       "datum")
                                then
                                  err "PASC-EP-E009" selector.at
                                    (Printf.sprintf
                                       "the datum cast narrows %s.Datum, \
                                        not %s.%s"
                                       subject.text subject.text
                                       selector.text)
                                else (
                                  scope.bound <-
                                    scope.bound
                                    @ [ (target.text, V_datum record) ];
                                  Ok ())
                            | Some (_, _) ->
                                err "PASC-EP-E009" subject.at
                                  (Printf.sprintf
                                     "the datum cast narrows a bound \
                                      spending var, not '%s'"
                                     subject.text))))

let unbound_vars scope =
  List.filter_map
    (fun (name, _) ->
      match lookup_bound scope name with
      | Some _ -> None
      | None -> Some name)
    scope.declared

(* A require operand path: root.selectors... *)
let path_of_expr : expr -> (ident * ident list * span) option = function
  | Path { root; selectors; at } -> Some (root, selectors, at)
  | _ -> None

let check_ctx_projection scope (root : ident) selectors ~want ~span =
  if not (String.equal (canon root.text) (canon scope.ctx_var)) then
    err "PASC-EP-E008" root.at
      (Printf.sprintf "'%s' is not the context parameter '%s'" root.text
         scope.ctx_var)
  else
    let sels = List.map (fun (s : ident) -> canon s.text) selectors in
    if sels = want then Ok ()
    else
      err "PASC-EP-E008" span
        (Printf.sprintf "expected %s.%s here" scope.ctx_var
           (String.concat "." want))

let check_datum_field scope (root : ident) selectors ~scalar ~span =
  match selectors with
  | [ field ] -> (
      if String.equal (canon root.text) (canon scope.ctx_var) then
        err "PASC-EP-E008" root.at
          (Printf.sprintf
             "expected a bound datum var here, not the context parameter")
      else
        match lookup_bound scope root.text with
        | None ->
            err "PASC-EP-E007" root.at
              (Printf.sprintf "'%s' is not bound yet" root.text)
        | Some (_, V_datum record) -> (
            match Ep_units.find_field record field.text with
            | None ->
                err "PASC-EP-E008" field.at
                  (Printf.sprintf "record %s has no field '%s'"
                     record.record_name field.text)
            | Some (index, ftype) -> (
                let scalar_ok =
                  match (ftype, scalar) with
                  | Ep_units.F_scalar s, scalar -> s = scalar
                  | _ -> false
                in
                if not scalar_ok then
                  err "PASC-EP-E008" field.at
                    (Printf.sprintf "field '%s' has the wrong type here"
                       field.text)
                else
                  Ok
                    (Datum_field
                       {
                         var = root.text;
                         field = field.text;
                         index;
                         scalar;
                       })))
        | Some _ ->
            err "PASC-EP-E008" root.at
              (Printf.sprintf "'%s' is not a bound datum var" root.text))
  | _ ->
      err "PASC-EP-E008" span
        (Printf.sprintf "expected a '<datum>.<field>' path here")

let check_require scope ~name ~args ~span : (leg, error) result =
  (* Entry casts dominate: every declared var is bound first. *)
  (match unbound_vars scope with
  | v :: _ ->
      err "PASC-EP-E007" span
        (Printf.sprintf
           "the entry cast for '%s' must dominate this require" v)
  | [] -> (
      let key = canon name.text in
      let arity_ok =
        match Ep_units.predicate_arity name.text with
        | Some n -> n = List.length args
        | None -> false
      in
      if Ep_units.predicate_arity name.text = None then
        err "PASC-EP-E008" name.at
          (Printf.sprintf
             "unknown predicate '%s': the locked surface knows SignedBy \
              and StartsAtOrAfter"
             name.text)
      else if not arity_ok then
        err "PASC-EP-E008" span
          (Printf.sprintf "'%s' takes 2 operands" name.text)
      else
        match args with
        | [ a0; a1 ] -> (
            match (path_of_expr a0, path_of_expr a1) with
            | Some (r0, s0, span0), Some (r1, s1, span1) -> (
                if String.equal key "signedby" then
                  match
                    check_ctx_projection scope r0 s0 ~want:[ "txinfo" ]
                      ~span:span0
                  with
                  | Error _ as e -> e
                  | Ok () -> (
                      match
                        check_datum_field scope r1 s1
                          ~scalar:Ep_units.Bytes28 ~span:span1
                      with
                      | Error _ as e -> e
                      | Ok beneficiary ->
                          Ok (Signer_present { beneficiary; span }))
                else
                  match
                    check_ctx_projection scope r0 s0
                      ~want:[ "txinfo"; "validity" ] ~span:span0
                  with
                  | Error _ as e -> e
                  | Ok () -> (
                      match
                        check_datum_field scope r1 s1
                          ~scalar:Ep_units.Int ~span:span1
                      with
                      | Error _ as e -> e
                      | Ok deadline ->
                          Ok (Validity_after { deadline; span }))
                )
            | _ ->
                err "PASC-EP-E008" span
                  "operands must be dotted paths on the locked surface")
        | _ -> failwith "arity checked above"))

let rec check_program (prog : program) : (checked, error) result =
  if prog.plutus_major <> 3 then
    err "PASC-EP-E010" prog.plutus_span
      (Printf.sprintf "the locked surface requires 'plutus v3', found v%d"
         prog.plutus_major)
  else
    match resolve_uses prog.uses with
    | Error _ as e -> e
    | Ok units -> (
        match prog.params with
        | None ->
            err "PASC-EP-E010" prog.at
              "the locked surface requires 'params ctx: \
               PlutusV3.ScriptContext;'"
        | Some (pname, ptype) -> (
            match split_typename ptype with
            | Error _ as e -> e
            | Ok (head, member) -> (
                match find_unit units head with
                | None ->
                    err "PASC-EP-E003" ptype.at
                      (Printf.sprintf "unit '%s' is not in the uses clause"
                         head)
                | Some _ when not (Ep_units.is_script_context member) ->
                    err "PASC-EP-E010" ptype.at
                      (Printf.sprintf
                         "the context parameter must be a ScriptContext, \
                          not '%s'"
                         member)
                | Some _ -> (
                    (* Declared vars: distinct names, resolved types. *)
                    let seen = ref [] in
                    let declared = ref [] in
                    let rec check_vars = function
                      | [] -> Ok ()
                      | (v : var_decl) :: rest ->
                          let key = canon v.var_name.text in
                          if
                            String.equal key
                              (canon pname.text)
                          then
                            err "PASC-EP-E007" v.var_name.at
                              (Printf.sprintf
                                 "'%s' is the context parameter, not a var"
                                 v.var_name.text)
                          else if List.mem key !seen then
                            err "PASC-EP-E007" v.var_name.at
                              (Printf.sprintf "duplicate var '%s'"
                                 v.var_name.text)
                          else
                            match split_typename v.var_type with
                            | Error _ as e -> e
                            | Ok (uhead, umember) -> (
                                match find_unit units uhead with
                                | None ->
                                    err "PASC-EP-E003" v.var_type.at
                                      (Printf.sprintf
                                         "unit '%s' is not in the uses \
                                          clause"
                                         uhead)
                                | Some (_, Plutus_v3) -> (
                                    match
                                      Ep_units.purpose_of_type_name umember
                                    with
                                    | None ->
                                        err "PASC-EP-E005" v.var_type.at
                                          (Printf.sprintf
                                             "PlutusV3 has no type '%s'"
                                             umember)
                                    | Some _ ->
                                        seen := key :: !seen;
                                        declared :=
                                          !declared
                                          @ [ (v.var_name.text, v.var_type) ];
                                        check_vars rest)
                                | Some (_, Datum_unit env) -> (
                                    match
                                      Ep_units.find_record env umember
                                    with
                                    | None ->
                                        err "PASC-EP-E005" v.var_type.at
                                          (Printf.sprintf
                                             "unit '%s' has no record '%s'"
                                             uhead umember)
                                    | Some _ ->
                                        seen := key :: !seen;
                                        declared :=
                                          !declared
                                          @ [ (v.var_name.text, v.var_type) ];
                                        check_vars rest))
                    in
                    match check_vars prog.vars with
                    | Error _ as e -> e
                    | Ok () ->
                        let scope =
                          {
                            units;
                            ctx_var = pname.text;
                            declared = !declared;
                            bound = [ (pname.text, V_context) ];
                            purpose = None;
                          }
                        in
                        (* Statements, in order. *)
                        let legs = ref [] in
                        let accepted = ref false in
                        let rec check_stmts = function
                          | [] -> Ok ()
                          | stmt :: rest ->
                              if !accepted then
                                err "PASC-EP-E007"
                                  (stmt_span stmt)
                                  "unreachable: 'accept' ends the policy"
                              else
                                (match stmt with
                                | Assign
                                    {
                                      target;
                                      subject;
                                      selector;
                                      as_type;
                                      at = span;
                                    } -> (
                                    match
                                      check_assign scope ~target ~subject
                                        ~selector ~as_type ~span
                                    with
                                    | Error _ as e -> e
                                    | Ok () -> check_stmts rest)
                                | Require { name; args; at = span } -> (
                                    match
                                      check_require scope ~name ~args ~span
                                    with
                                    | Error _ as e -> e
                                    | Ok leg ->
                                        legs := !legs @ [ leg ];
                                        check_stmts rest)
                                | Accept _ ->
                                    (match unbound_vars scope with
                                    | [] ->
                                        accepted := true;
                                        check_stmts rest
                                    | v :: _ ->
                                        err "PASC-EP-E007"
                                          (stmt_span stmt)
                                          (Printf.sprintf
                                             "the entry cast for '%s' must \
                                              dominate the accept"
                                             v)))
                        in
                        (match check_stmts prog.body with
                        | Error _ as e -> e
                        | Ok () -> (
                            if not !accepted then
                              err "PASC-EP-E007" prog.at
                                "the policy must end with 'accept'"
                            else
                              match unbound_vars scope with
                              | v :: _ ->
                                  err "PASC-EP-E007" prog.at
                                    (Printf.sprintf
                                       "var '%s' is never bound by a \
                                        checked cast"
                                       v)
                              | [] -> (
                                  (* Assemble the checked program. *)
                                  let spending_var, datum_var, datum_record,
                                      purpose, datum_span =
                                    collect_bindings scope prog
                                  in
                                  match
                                    ( spending_var,
                                      datum_var,
                                      datum_record,
                                      purpose )
                                  with
                                  | ( Some sv,
                                      Some dv,
                                      Some dr,
                                      Some (p, pspan) ) ->
                                      Ok
                                        {
                                          name = prog.name.text;
                                          ctx_var = pname.text;
                                          ctx_span = pname.at;
                                          purpose = p;
                                          purpose_span = pspan;
                                          spending_var = sv;
                                          datum_var = dv;
                                          datum_record = dr;
                                          datum_span;
                                          legs = !legs;
                                        }
                                  | _ ->
                                      err "PASC-EP-E007" prog.at
                                        "the locked surface binds a \
                                         spending script and a datum")))))))

and stmt_span : stmt -> span = function
  | Assign a -> a.at
  | Require r -> r.at
  | Accept s -> s

and collect_bindings scope prog :
    string option
    * string option
    * Ep_units.record_shape option
    * (Ep_units.purpose * span) option
    * span =
  let spending_var = ref None in
  let datum_var = ref None in
  let datum_record = ref None in
  let datum_span = ref prog.at in
  List.iter
    (fun (name, kind) ->
      match kind with
      | V_spending _ when !spending_var = None ->
          spending_var := Some name
      | V_datum record when !datum_var = None ->
          datum_var := Some name;
          datum_record := Some record
      | _ -> ())
    scope.bound;
  List.iter
    (fun (stmt : stmt) ->
      match stmt with
      | Assign { target; at = span; _ } -> (
          match !datum_var with
          | Some dv when String.equal (canon dv) (canon target.text) ->
              datum_span := span
          | _ -> ())
      | _ -> ())
    prog.body;
  (!spending_var, !datum_var, !datum_record, scope.purpose, !datum_span)
