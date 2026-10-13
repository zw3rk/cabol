(* EP-PASCARD — program type names, the in-file section and consts.

   Split out of [Ep_check] in M4 (which must not grow past budget):
   dotted/bare type resolution against the units and schema, the
   in-file LD-P2 section, and LD-P3 typed constants. The checker owns
   casts, the policy and assembly; everything here is environment
   plumbing shared by those. *)

open Ep_syntax

type error = { code : string; message : string; at : span }

let err code at message = Error { code; message; at }

let canon s = String.lowercase_ascii s

let find_unit units head =
  List.find_opt
    (fun (name, _) -> String.equal (canon name) (canon head))
    units

(* --- Type names: dotted (unit member) or bare (in-file). --- *)

type typename =
  | T_purpose of (Ep_units.purpose * Ep_schema.case_shape)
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

let resolve_typename ~units ~(schema : Ep_schema.t option) (d : dotted) :
    (typename, error) result =
  let schema_unit =
    match schema with
    | None -> None
    | Some s -> Some s.Ep_schema.unit_name
  in
  let is_schema_unit head =
    match schema_unit with
    | None -> false
    | Some u -> String.equal (canon head) (canon u)
  in
  match d.segments with
  | [ name ] -> scalar_of_bare name d.at
  | [ head; member ] -> (
      match find_unit units head with
      | None ->
          err "PASC-EP-E003" d.at
            (Printf.sprintf "unit '%s' is not in the uses clause" head)
      | Some _ when is_schema_unit head -> (
          let schema =
            match schema with
            | Some s -> s
            | None -> failwith "schema unit without a schema"
          in
          (* Schema-unit members: script-info cases are purposes;
             scalars stay for const types. *)
          match Ep_schema.find_case schema member with
          | Some case -> (
              match Ep_units.purpose_of_type_name member with
              | Some p -> Ok (T_purpose (p, case))
              | None ->
                  err "PASC-EP-E005" d.at
                    (Printf.sprintf "unit '%s' has no purpose type '%s'" head
                       member))
          | None -> (
              match scalar_of_bare member d.at with
              | Ok s -> Ok s
              | Error _ ->
                  err "PASC-EP-E005" d.at
                    (Printf.sprintf "unit '%s' has no type '%s'" head member)))
      | Some (_, env) -> (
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
      routines = [];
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

let check_consts ~schema units (infile : Ep_units.unit_env)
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
          (fun (_, env) ->
            List.find_map
              (fun (n, bounds) ->
                if String.equal (canon n) (canon name) then Some bounds
                else None)
              env.Ep_units.subranges)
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
            | _ -> resolve_typename ~units ~schema c.const_type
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
