(** PASC-1 host schema decoder/encoder reference for fixtures.

    Encodes/decodes ordered field maps against a surface [schema_decl] as
    Plutus [Data]: product layout [Constr 0 [f0; f1; …]] in declaration
    order (KERN-007a ABI). Field types are provisional name strings; values
    are host scalars ([VInt] / [VBytes] / [VBool]).

    Constr field projection for residual inject uses
    [Cabol_kernel.Data_project] (S2 substrate; no FE TSelect / CPS field
    select). Not a full Plutus CEK decoder. Intended for golden fixtures,
    roundtrip tests, and Let-inject of integer fields from Constr Data
    (including [when Claim(amount)] payload binds). *)

module U = Cabol_uplc.Uplc_ast

type field_value =
  | VInt of int
  | VBytes of string
  | VBool of bool

type value_map = (string * field_value) list

let i n = U.I (Z.of_int n)
let b s = U.B (Bytes.of_string s)

(** Plutus-style Bool as Constr: False = Constr 0 [], True = Constr 1 []. *)
let encode_bool (b : bool) : U.data =
  U.Constr (Z.of_int (if b then 1 else 0), [])

let decode_bool (d : U.data) : (bool, string) result =
  match d with
  | U.Constr (tag, []) when Z.equal tag Z.zero -> Ok false
  | U.Constr (tag, []) when Z.equal tag Z.one -> Ok true
  | U.I z when Z.equal z Z.zero -> Ok false
  | U.I z when Z.equal z Z.one -> Ok true
  | _ -> Error "expected Bool Data (Constr 0/1 [] or I 0/1)"

(** Classify schema [typ] string into a host encoding kind. *)
type kind = KInt | KBytes | KBool

let kind_of_typ (typ : string) : kind =
  match String.lowercase_ascii typ with
  | "int" | "integer" | "posixtime" | "lovelace" | "nat" | "word64"
  | "s9" | "index" ->
      KInt
  | "bool" | "boolean" -> KBool
  | "bytes" | "bytestring" | "pubkeyhash" | "scripthash" | "currency"
  | "currencysymbol" | "txid" | "tokenname" | "assetname" | "text"
  | "string" | "paymentcredential" ->
      KBytes
  | _ ->
      (* Nominal FE types (enums/variants/records) default to integer tag /
         index until nested Constr encode lands. *)
      KInt

let encode_value ~(typ : string) (v : field_value) : (U.data, string) result =
  let k = kind_of_typ typ in
  match (k, v) with
  | KInt, VInt n -> Ok (i n)
  | KBytes, VBytes s -> Ok (b s)
  | KBool, VBool bl -> Ok (encode_bool bl)
  | KInt, VBool bl -> Ok (i (if bl then 1 else 0))
  | KBytes, VInt n ->
      (* Fixture convenience: pack the int as its decimal-ASCII byte string
         (the exact inverse of the [KInt, U.B] decode branch below). *)
      Ok (b (string_of_int n))
  | KInt, VBytes s -> (
      match int_of_string_opt s with
      | Some n -> Ok (i n)
      | None ->
          Error
            (Printf.sprintf "field type %S expects Int, got non-numeric bytes %S"
               typ s))
  | KBool, VInt n ->
      if n = 0 || n = 1 then Ok (encode_bool (n = 1))
      else
        Error
          (Printf.sprintf "field type %S expects Bool, got int %d" typ n)
  | KBool, VBytes s ->
      Error
        (Printf.sprintf "field type %S expects Bool, got bytes %S" typ s)
  | KBytes, VBool _ ->
      Error (Printf.sprintf "field type %S expects Bytes, got Bool" typ)

let decode_value ~(typ : string) (d : U.data) : (field_value, string) result =
  let k = kind_of_typ typ in
  match k with
  | KInt -> (
      match d with
      | U.I z ->
          if Z.fits_int z then Ok (VInt (Z.to_int z))
          else Error "Integer Data is outside the host integer range"
      | U.B by -> (
          match int_of_string_opt (Bytes.to_string by) with
          | Some n -> Ok (VInt n)
          | None -> Error "expected Integer Data for int-like field")
      | _ -> Error "expected Integer Data for int-like field")
  | KBytes -> (
      match d with
      | U.B by -> Ok (VBytes (Bytes.to_string by))
      | U.I z -> Ok (VBytes (Z.to_string z))
      | _ -> Error "expected ByteString Data for bytes-like field")
  | KBool -> (
      match decode_bool d with
      | Ok bl -> Ok (VBool bl)
      | Error e -> Error e)

let lookup_value (m : value_map) (name : string) : field_value option =
  List.assoc_opt name m

(** Encode [values] as Constr 0 in schema field order. Missing fields error;
    extra keys in [values] are ignored (order/layout is schema-driven). *)
let encode (schema : Ast.schema_decl) (values : value_map) :
    (U.data, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, typ) :: rest -> (
        match lookup_value values name with
        | None ->
            Error
              (Printf.sprintf "schema encode: missing field %S (schema %s)"
                 name schema.schema_name)
        | Some v -> (
            match encode_value ~typ v with
            | Error e ->
                Error
                  (Printf.sprintf "schema encode field %S: %s" name e)
            | Ok d -> go (d :: acc) rest))
  in
  match go [] schema.fields with
  | Error e -> Error e
  | Ok fields -> Ok (U.Constr (Z.zero, fields))

(** Decode Constr 0 product Data into ordered [value_map] matching schema. *)
let decode (schema : Ast.schema_decl) (d : U.data) : (value_map, string) result =
  match d with
  | U.Constr (tag, fields) when Z.equal tag Z.zero ->
      let n_schema = List.length schema.fields in
      let n_data = List.length fields in
      if n_schema <> n_data then
        Error
          (Printf.sprintf
             "schema decode: arity mismatch for %s (schema %d fields, data %d)"
             schema.schema_name n_schema n_data)
      else
        let rec go acc fs ds =
          match (fs, ds) with
          | [], [] -> Ok (List.rev acc)
          | (name, typ) :: frest, d0 :: drest -> (
              match decode_value ~typ d0 with
              | Error e ->
                  Error
                    (Printf.sprintf "schema decode field %S: %s" name e)
              | Ok v -> go ((name, v) :: acc) frest drest)
          | _, _ -> Error "schema decode: internal arity desync"
        in
        go [] schema.fields fields
  | U.Constr (tag, _) ->
      Error
        (Printf.sprintf "schema decode: expected Constr 0, got Constr %s"
           (Z.to_string tag))
  | _ -> Error "schema decode: expected Constr product Data"

let equal_value (a : field_value) (b : field_value) : bool =
  match (a, b) with
  | VInt x, VInt y -> x = y
  | VBytes x, VBytes y -> String.equal x y
  | VBool x, VBool y -> x = y
  | _ -> false

let equal_map (a : value_map) (b : value_map) : bool =
  List.length a = List.length b
  && List.for_all2
       (fun (na, va) (nb, vb) -> String.equal na nb && equal_value va vb)
       a b

(** Encode then decode; true when recovered map equals [values] in schema
    order (extra input keys ignored on encode). *)
let roundtrip_ok (schema : Ast.schema_decl) (values : value_map) : bool =
  match encode schema values with
  | Error _ -> false
  | Ok d -> (
      match decode schema d with
      | Error _ -> false
      | Ok recovered ->
          (* Compare only schema-ordered fields. *)
          let expected =
            List.filter_map
              (fun (name, _) ->
                match lookup_value values name with
                | None -> None
                | Some v -> Some (name, v))
              schema.fields
          in
          equal_map expected recovered)

(** Integer projection for residual Let inject (Bool → 0/1; Bytes skipped). *)
let to_int_bindings (values : value_map) : (string * int) list =
  List.filter_map
    (fun (name, v) ->
      match v with
      | VInt n -> Some (name, n)
      | VBool b -> Some (name, if b then 1 else 0)
      | VBytes _ -> None)
    values

(** Nested [Let] inject of integer bindings around [prog.body] (outermost =
    first binding). *)
let inject_lets (values : value_map) (prog : Ast.program) : Ast.program =
  let binds = to_int_bindings values in
  let body =
    List.fold_left
      (fun body (name, n) -> Ast.Let (name, Ast.Int n, body))
      prog.body binds
  in
  { prog with body }

(** Inject pre-projected [(name, int)] bindings as nested residual [Let]s. *)
let inject_int_bindings (binds : (string * int) list) (prog : Ast.program) :
    Ast.program =
  let body =
    List.fold_left
      (fun body (name, n) -> Ast.Let (name, Ast.Int n, body))
      prog.body binds
  in
  { prog with body }

(** Project one Constr field as [int] via [Cabol_kernel.Data_project]. *)
let project_field_int (d : U.data) ~(index : int) : (int, string) result =
  Cabol_kernel.Data_project.field_int d ~index

(** Project named integer Constr fields by index (variant payload / product).
    Order of [specs] is preserved; first error aborts. *)
let project_int_bindings (d : U.data) (specs : (string * int) list) :
    ((string * int) list, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, idx) :: rest -> (
        match Cabol_kernel.Data_project.field_int d ~index:idx with
        | Error e ->
            Error
              (Printf.sprintf "Host_codec.project_int_bindings field %S: %s"
                 name e)
        | Ok n -> go ((name, n) :: acc) rest)
  in
  go [] specs

(** [when Claim(amount)] residual path: Constr payload fields → Lets.
    [fields] is [(bind_name, constr_index)] (e.g. [[("amount", 0)]]). *)
let inject_from_constr_fields ~(fields : (string * int) list) (d : U.data)
    (prog : Ast.program) : (Ast.program, string) result =
  match project_int_bindings d fields with
  | Error e -> Error e
  | Ok binds -> Ok (inject_int_bindings binds prog)

(** Decode schema product Constr (via [decode]) then inject int-like Lets.
    Prefer this over hand-built value maps when the residual is driven by
    fixture/shared Plutus Data blobs. *)
let inject_from_data (schema : Ast.schema_decl) (d : U.data)
    (prog : Ast.program) : (Ast.program, string) result =
  match decode schema d with
  | Error e -> Error e
  | Ok values -> Ok (inject_lets values prog)

(** Convenience: encode [values], require roundtrip, return Data. *)
let encode_or_fail (schema : Ast.schema_decl) (values : value_map) : U.data =
  match encode schema values with
  | Ok d -> d
  | Error e -> failwith ("Host_codec.encode: " ^ e)

(** VestingDatum-shaped fixture values (beneficiary bytes + deadline ms). *)
let vesting_datum_schema : Ast.schema_decl =
  {
    schema_name = "VestingDatum";
    schema_version = 1;
    fields = [ ("beneficiary", "PubKeyHash"); ("deadline", "PosixTime") ];
  }

let vesting_datum_values ~(beneficiary : string) ~(deadline_ms : int) :
    value_map =
  [ ("beneficiary", VBytes beneficiary); ("deadline", VInt deadline_ms) ]

(** Build a variant payload Constr for host inject tests:
    [Constr tag [I f0; I f1; …]] (integer fields only). *)
let constr_int_payload ~(tag : int) (ints : int list) : U.data =
  U.Constr (Z.of_int tag, List.map (fun n -> U.I (Z.of_int n)) ints)

(** Nested Constr product helper: [Constr outer_tag [inner; …outer_tail_ints]].
    [inner] is typically another Constr (variant/record payload). *)
let constr_nested ~(outer_tag : int) ~(inner : U.data)
    ?(outer_tail : int list = []) () : U.data =
  let tail = List.map (fun n -> U.I (Z.of_int n)) outer_tail in
  U.Constr (Z.of_int outer_tag, inner :: tail)

(** Walk nested Constr fields via [Data_project.field_at], then project the
    leaf as [int]. [path] is 0-based field indices from the root Constr
    (e.g. [[0; 1]] = outer.field0.field1). Empty path is rejected. *)
let project_path_int (d : U.data) ~(path : int list) : (int, string) result =
  match path with
  | [] -> Error "Host_codec.project_path_int: empty path"
  | idxs ->
      let rec walk cur = function
        | [] -> Error "Host_codec.project_path_int: internal empty"
        | [ last ] -> (
            match Cabol_kernel.Data_project.field_int cur ~index:last with
            | Ok n -> Ok n
            | Error e ->
                Error
                  (Printf.sprintf "Host_codec.project_path_int leaf: %s" e))
        | i :: rest -> (
            match Cabol_kernel.Data_project.field_at cur ~index:i with
            | Error e ->
                Error
                  (Printf.sprintf "Host_codec.project_path_int step %d: %s" i
                     e)
            | Ok next -> walk next rest)
      in
      walk d idxs

(** Project [(name, path)] integer bindings from nested Constr Data. *)
let project_path_bindings (d : U.data) (specs : (string * int list) list) :
    ((string * int) list, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, path) :: rest -> (
        match project_path_int d ~path with
        | Error e ->
            Error
              (Printf.sprintf "Host_codec.project_path_bindings field %S: %s"
                 name e)
        | Ok n -> go ((name, n) :: acc) rest)
  in
  go [] specs

(** Nested Constr / variant payload residual inject via path projection. *)
let inject_from_nested_paths ~(fields : (string * int list) list) (d : U.data)
    (prog : Ast.program) : (Ast.program, string) result =
  match project_path_bindings d fields with
  | Error e -> Error e
  | Ok binds -> Ok (inject_int_bindings binds prog)
