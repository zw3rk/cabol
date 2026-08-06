(** S2 — Constr field projection from Plutus [Data] (host substrate).

    FE CPS remains [No_fields] / no TSelect. Controllers and FEs pre-project
    Constr fields into residual integer/bytes lets via this API (or inject
    after host decode). Not a full CEK unConstrData builtin — host-side
    projection for fixtures and residual inject. *)

module U = Cabol_uplc.Uplc_ast

type error = string

let unconstr (d : U.data) : (Z.t * U.data list, error) result =
  match d with
  | U.Constr (tag, fields) -> Ok (tag, fields)
  | _ -> Error "Data_project.unconstr: expected Constr"

let field_at (d : U.data) ~(index : int) : (U.data, error) result =
  if index < 0 then Error "Data_project.field_at: negative index"
  else
    match unconstr d with
    | Error e -> Error e
    | Ok (_tag, fields) -> (
        match List.nth_opt fields index with
        | Some f -> Ok f
        | None ->
            Error
              (Printf.sprintf
                 "Data_project.field_at: index %d out of range (arity %d)" index
                 (List.length fields)))

let field_int (d : U.data) ~(index : int) : (int, error) result =
  match field_at d ~index with
  | Error e -> Error e
  | Ok (U.I z) -> (
      try Ok (Z.to_int z)
      with Z.Overflow -> Error "Data_project.field_int: Z overflow")
  | Ok _ -> Error "Data_project.field_int: field is not Integer Data"

let field_bytes (d : U.data) ~(index : int) : (string, error) result =
  match field_at d ~index with
  | Error e -> Error e
  | Ok (U.B b) -> Ok (Bytes.to_string b)
  | Ok _ -> Error "Data_project.field_bytes: field is not ByteString Data"

let tag_of (d : U.data) : (int, error) result =
  match unconstr d with
  | Error e -> Error e
  | Ok (tag, _) -> (
      try Ok (Z.to_int tag)
      with Z.Overflow -> Error "Data_project.tag_of: tag overflow")

(** VestingDatum [Constr 0 [B beneficiary; I deadline]] — field projections. *)
let vesting_deadline_ms (d : U.data) : (int, error) result = field_int d ~index:1

let vesting_beneficiary (d : U.data) : (string, error) result =
  field_bytes d ~index:0
